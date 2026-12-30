package shim;

import com.qzone.qui.managers.PopUpLayer;
import openfl.Lib;
import openfl.display.DisplayObjectContainer;
import openfl.display.Sprite;
import shim.PopUpShadowPadRuntime;
import support.FakeStage;
import utest.Assert;

/**
 * shim.PopUpShadowPadRuntime 的**垫层显隐跟随**契约（// issue #439——
 * [真机关窗残影] 弹窗开关动画期间阴影垫单独留在屏幕上）。平台胶水，
 * 原版无此物，需求出处一律 // issue #439；显隐机制出处是反编译原文的
 * 移植件：
 *
 * - 关窗走 Move.Out（src/com/qzone/qui/effects/Move.hx:61 调
 *   TweenEffect.setSnap）：setSnap 把真窗口设为 `visible = false`
 *   （src/com/qzone/qui/effects/TweenEffect.hx:28-29 `param3.visible=true;
 *   param2.visible=false`），换一张快照位图用 0.3 秒（TweenEffect.duration
 *   = 300）上浮淡出，结束后才把窗口移出显示树（PopUpLayer.hx:87-94
 *   removedEffectEnd）。这 0.3 秒里窗口仍在树上、仍挂着 Style 同值阴影
 *   ——isCarrier 照样判真、垫层不会被剪除，而 syncPad 只同步位置尺寸不看
 *   visible，60% 黑的矩形以全强度独留屏幕（issue「根因」节原文）。
 * - 开窗的 Move.In（Move.hx:31）同构：快照位图淡入的 0.3 秒里真窗
 *   visible=false——若垫层插入即满强度可见，黑矩形先于窗口出现。
 *
 * issue 契约（要做什么节，逐条对应本套用例）：
 * 1. 窗口 visible=false 时垫层也隐藏——垫层仍在树上（isCarrier /
 *    pruneOrphanPads 判据不动、不靠删建垫层实现显隐）；
 * 2. 恢复 visible=true 时垫层同步恢复，几何正确；
 * 3. 首扫时窗口就不可见（Move.In 形态）：垫层插入即不可见；
 * 4. 显隐变化计入「是否有变更」返回值；状态不变时重复扫描返回 false；
 * 5. 窗口移出显示树后垫层照旧被剪除。
 * 过渡期阴影由快照位图自带，垫层不做淡入淡出（issue 原文）。
 *
 * 测法与 PopUpShadowPadLifecycleTest 同套（其类头有 eval 陷阱全记录：
 * FakeStage 补钉 stage 物理字段 + 先摸 openfl.Lib.current 钉活 get_root，
 * issue #138 容器内实证）——真 PopUpLayer 直 new、真 addPopUp 挂阴影
 * （PopUpLayer.hx:112 无条件挂）、真 removePopUp 走关窗路径；替身窗口
 * disableAnimation=true 让开关窗直走 addedEffectEnd/removedEffectEnd
 * （PopUpLayer.hx:77-81/:119-123），EffectManager 补间链不进——本套手动
 * 写 visible 复刻 TweenEffect.setSnap 的显隐形态，只测树形态不测动画。
 * scanTree 显式传 gpuPath=true（eval 无真 GPU 渲染器，靠显式 true 模拟
 * 真机路——scanTree 类头契约）。
 *
 * —— write-tests 回炉（// issue #451）——
 *
 * #451 改垫层画法（不透明灰、只垫底板皮肤范围、皮肤甄别 WindowBg），
 * 本文件两处手术（各 // changed for #451 注）：替身 CloseSyncWindow 补
 * WindowBg 底板皮肤（无皮肤替身不再命中新甄别、本套显隐跟随全部
 * 失靶）；恢复用例尾部「窗位 + 偏移 3」两行几何断言作废（偏移已去，
 * 几何新契约在 PopUpShadowPadOpaqueTest）。显隐跟随语义（#439）全数
 * 保留、不受 #451 影响。
 */
class PopUpShadowPadVisibilityTest {
	public function new() {}

	// —— issue 契约 1：窗口 hidden 后垫层隐藏、仍在树上（修复前红）——

	// Move.Out 的 0.3 秒形态：TweenEffect.hx:29 setSnap 把真窗设为
	// visible=false，窗口仍在 PopUpLayer 里、阴影滤镜还挂着——isCarrier
	// 判真故垫层不剪，但显隐必须跟随，否则 60% 黑矩形满强度独留屏幕
	// （issue 现象节）。修复前 syncPad 不看 visible，pad.visible 恒 true 即红
	public function test_pad_hides_with_window_when_visible_false() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		layer.addPopUp(win, layer); // 真开窗链：PopUpLayer.hx:112 无条件挂 Style 同值阴影
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(1, countPads(layer), "前置：开窗后垫层在场");
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.isTrue(pad.visible, "前置：垫层插入时可见");
		win.visible = false; // TweenEffect.hx:29 setSnap 同款——Move.Out 期间的真窗形态
		var changed = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.isFalse(pad.visible, "垫层跟随窗口隐藏（否则关窗动画全程黑矩形独留屏幕）");
		Assert.isTrue(changed, "显隐变化计入 scanTree 变更返回（issue 要做什么节）");
		Assert.equals(1, countPads(layer), "垫层仍在树上——显隐不靠删建垫层实现（issue 硬约束）");
		Assert.equals(2, layer.numChildren, "层内仍是 [垫, 窗] 两件");
	}

	// —— issue 契约 2：恢复可见时垫层同步恢复、几何正确 ——

	// 恢复方向同样计入变更返回（issue「显隐变化计入函数的『是否有变更』
	// 返回值」——双向）。
	// changed for #451: 尾部两行「垫层 x/y = 窗位 + 偏移 3」的几何断言
	// 作废——(3,3) 偏移已去、垫层改按底板皮肤范围四边内收落位（几何新
	// 契约在 PopUpShadowPadOpaqueTest）；显隐/恢复面本套继续钉，不受
	// #451 影响
	public function test_pad_restored_when_window_visible_again() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		win.x = 50;
		win.y = 30;
		layer.addPopUp(win, layer);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pad = cast(layer.getChildAt(0), Sprite);
		win.visible = false;
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		win.visible = true; // Move.Out 被取消/重用回树的恢复形态
		var changed = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.isTrue(pad.visible, "窗口恢复可见后垫层同步恢复");
		Assert.isTrue(changed, "恢复方向的显隐变化同样计入变更返回");
	}

	// —— issue 契约 3：首扫时窗口就不可见，垫层插入即不可见（修复前红）——

	// Move.In 的 0.3 秒形态（Move.hx:31 In 路径同样过 setSnap）：快照位图
	// 淡入期间真窗 visible=false。若垫层插入即满强度可见，开窗动画一开始
	// 黑矩形已经满强度出现（issue 根因节「开窗的 Move.In 同理」）。修复前
	// syncPad 从不写 visible、Sprite 默认 true——pad.visible 恒 true 即红
	public function test_pad_inserted_invisible_when_window_hidden_at_first_scan() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		layer.addPopUp(win, layer);
		win.visible = false; // Move.In 期间形态：TweenEffect.setSnap 已把真窗隐藏
		var changed = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.isTrue(changed, "首扫发生插入");
		Assert.equals(1, countPads(layer), "垫层插入在场");
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.isFalse(pad.visible, "垫层插入即不可见——开窗动画期间黑矩形不抢先出现");
	}

	// —— issue 契约 4：状态不变时重复扫描返回 false ——

	// 「显隐变化计入返回值」的反面锚：变化只报一次，稳定后重扫幂等——
	// 可见态与隐藏态两个稳态都要钉（后者防显隐同步每帧重触发造成 churn）。
	// 隐藏稳态必须先断言前提（pad 确实已隐藏）再钉幂等——否则修复前
	// 垫层恒可见、「隐藏稳态」场景从未发生，幂等断言空洞地绿（review-impl
	// 驳回点：重扫返回 false 在修复前后以完全相同路径通过，不证任何事；
	// 前提断言修复前即红——syncPad 不看 visible，pad.visible 恒 true）
	public function test_repeat_scan_returns_false_when_nothing_changed() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		layer.addPopUp(win, layer);
		var first = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.isTrue(first, "前置：首扫发生插入");
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.isFalse(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "可见稳态重扫幂等（既有契约不破）");
		win.visible = false;
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0); // 显隐同步落定（返回值在 test 1 钉过，这里只铺稳态）
		Assert.isFalse(pad.visible, "隐藏稳态前提：垫层已随窗口隐藏——此前提不成立则下面的幂等断言无所指（修复前垫层恒可见，本断言即红）");
		Assert.isFalse(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "隐藏稳态重扫同样幂等——显隐同步不每帧重触发");
	}

	// —— issue 契约 5：隐藏窗口移出显示树后垫层照旧被剪除 ——

	// Move.Out 的完整收尾链：0.3 秒里窗口 hidden 在树（垫层隐藏），补间
	// 结束 removedEffectEnd 同帧 parent.removeChild（PopUpLayer.hx:87-94）
	// ——垫层失去载体，重扫必须由 pruneOrphanPads 剪掉（判据不动，
	// issue 硬约束）。这条钉「显隐跟随」不与「生命周期剪除」互相踩：
	// 隐藏不是离树，隐藏期间不剪（test 1）、真离树照剪（本条）。
	// 「隐藏窗口」前提必须先断言成立（关窗前垫层确实处于隐藏态）——
	// 剪除判据根本不看 visible，修复前后本测试会以完全相同路径通过，
	// 不断言前提则修复前 pad 恒可见、命名的场景从未发生（review-impl
	// 驳回点）；前提断言修复前即红——syncPad 不看 visible，pad.visible
	// 恒 true
	public function test_hidden_window_removed_still_prunes_pad() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		layer.addPopUp(win, layer);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(1, countPads(layer), "前置：开窗后垫层在场");
		var pad = cast(layer.getChildAt(0), Sprite);
		win.visible = false; // Move.Out 进行中
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.isFalse(pad.visible, "「隐藏窗口」前提：关窗前垫层已随窗口隐藏（修复前垫层恒可见，本断言即红）");
		layer.removePopUp(win); // 补间结束后的真关窗收尾（CloseSyncWindow 直走 removedEffectEnd）
		Assert.isNull(win.parent, "前置：弹窗本体离树（PopUpLayer.hx:92-94）");
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(0, countPads(layer), "隐藏窗口离树后垫层照旧剪除");
		Assert.equals(0, layer.numChildren, "层内无残留");
	}

	// —— 工具（PopUpShadowPadLifecycleTest 同款，eval 陷阱出处见其类头）——

	static function countPads(container:DisplayObjectContainer):Int {
		var n = 0;
		for (i in 0...container.numChildren) {
			if (shim.ClipProps.has(container.getChildAt(i), PopUpShadowPadRuntime.PAD_FLAG)) n++;
		}
		return n;
	}

	// PopUpShadowPadLifecycleTest.makeLayer 逐字同款（issue #138 容器内实证
	// 的 eval 陷阱两件：stage 物理字段补钉 + get_root 钉活）
	static function makeLayer():PopUpLayer {
		var root:Dynamic = Lib.current;
		var layer = new PopUpLayer();
		Reflect.setField(layer, "stage", FakeStage.make());
		return layer;
	}
}

/**
 * addPopUp/removePopUp 的最小窗口替身（PopUpShadowPadLifecycleTest.
 * CloseSyncWindow 逐字同款，源头 PopUpLayerTest.NoAnimWindow，issue #138
 * 容器内实证）：disableAnimation (get,never)=true 让开/关窗直走
 * addedEffectEnd/removedEffectEnd（PopUpLayer.hx:119-123/:77-81），
 * EffectManager 补间链不进——本套手动写 visible 复刻 TweenEffect.setSnap
 * 的显隐形态，只关心树形态不关心动画。替身必须能过 As3.hasProp/propOf
 * 的存取器探测两关。
 */
// changed for #451: 替身补 WindowBg 底板皮肤（板内容画板事实 0xF8FDFF、
// 234/255——PopUpShadowPad.boardFill，真 WindowBg 子 shape #551 同值）
// ——#451 起垫层只对「底板皮肤是 WindowBg」的窗口启用（issue 要做什么
// 3），无皮肤替身不再命中新甄别、本套显隐跟随全部失靶。皮肤照
// Panel.setSkin 的真实形态挂 child 0（Panel.hx:157-158）。
private class CloseSyncWindow extends Sprite {
	public var disableAnimation(get, never):Bool;

	public function new() {
		super();
		var skin = new WindowBg();
		var board = PopUpShadowPad.boardFill();
		skin.graphics.beginFill(board.color, board.alpha);
		skin.graphics.drawRect(0, 0, 300, 200);
		skin.graphics.endFill();
		addChildAt(skin, 0);
	}

	private function get_disableAnimation():Bool {
		return true;
	}
}
