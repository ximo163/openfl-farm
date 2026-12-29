package shim;

import com.qzone.qui.managers.PopUpLayer;
import common.view.window.BaseWindow;
import openfl.Lib;
import openfl.display.DisplayObjectContainer;
import openfl.display.Sprite;
import shim.DiagLog;
import shim.PopUpShadowPadRuntime;
import support.FakeStage;
import utest.Assert;

/**
 * 阴影垫的 **alpha 跟随**契约（// issue #442 的垫层半边——「阴影垫的
 * alpha 跟随开/关窗的窗口 alpha、与窗口一起淡入淡出」）。write-tests 阶段
 * 双红面：手写 alpha 的跟随用例对**现行** PopUpShadowPadRuntime 失败
 * （syncPad 只同步显隐（#439），从不写 alpha，pad.alpha 恒 1）；真链联动
 * 用例对 shim.PopUpRealMove 的 throw stub 失败。
 *
 * —— 为什么 #442 要给垫层加 alpha 跟随（issue 根因与 #439 的衔接）——
 *
 * #439 让垫层显隐跟随窗口：原版动画期间真窗被 TweenEffect.setSnap 藏起
 * （visible=false，Move.as:30/:62），垫层跟随隐藏即可。#442 换掉快照动画
 * 后**真窗全程可见**（PopUpRealMove 类头「不用快照顶替正是本实现的存在
 * 理由」）——若垫层仍恒满 alpha，开关窗的 0.3 秒里 60% 黑矩形会以满强度
 * 抢先于近零 alpha 的窗口出现（#439 现象语言的 alpha 通道版）。跟随面从
 * visible 转到 alpha：垫层透明度逐扫等于窗口透明度。显隐跟随（#439）
 * 原样保留——真窗可见期间它就是稳态恒真。
 *
 * —— 测法与布景 ——
 *
 * 手写面：PopUpShadowPadVisibilityTest 同套（其类头有 eval 陷阱全记录：
 * FakeStage 补钉 stage 物理字段 + 先摸 openfl.Lib.current 钉活 get_root，
 * issue #138 容器内实证）——真 PopUpLayer 直 new、真 addPopUp 挂阴影
 * （PopUpLayer.hx:112 无条件挂）、替身窗口 disableAnimation=true 让开窗
 * 直走 addedEffectEnd（PopUpLayer.hx:119-123），手写 win.alpha 复刻
 * PopUpRealMove 动画各相位的真窗形态——只测垫层跟随面不测动画。
 *
 * 真链联动面：真 BaseWindow + effect 预置 PopUpRealMove（接入面
 * maybeSwapEffect 的产物——install 的 ADDED 挂点 eval 上不可驱动，闸判据
 * 另钉在 PopUpRealMoveRuntimeTest）+ 真 addPopUp（挂阴影→EffectManager.In
 * →PopUpRealMove.In）/真 removePopUp（EffectManager.Out→removedEffectEnd
 * 同步摘树，PopUpLayer.hx:87-94），advance 合成拍逐帧推、每帧 scanTree
 * 断言垫层与窗口逐相位同 alpha。BaseWindow 构造有 SymbolClass 容忍式缺库
 * trace 噪声，与断言无关（PopUpShadowPadLifecycleTest 同款噪声面）。
 *
 * 期望值出处：垫层机制（载体判据/插入位/剪除/偏移 (3,3)＝shadowOffset
 * 5px/45° Std.int 截断）——PopUpShadowPadVisibilityTest 同值锚（#329/
 * #439）；alpha 跟随语义——// issue #442（平台胶水，原版无此物）；动画
 * 相位值——PopUpRealMove 契约（easeOutQuad，TweenLite.as:183-186）。
 * 受控钟/合成拍/不读真实时间的纪律声明同 PopUpRealMoveTest 类头。
 */
class PopUpShadowPadAlphaFollowTest {
	public function new() {}

	// —— 手写 alpha 的跟随面（对现行实现即红：syncPad 不写 alpha）——

	// 窗口半透明在屏的形态（PopUpRealMove 动画期间真窗的常态）：垫层必须
	// 同 alpha，且计入变更返回；稳态重扫幂等（防每帧重触发的 churn）；
	// 几何不因 alpha 面破坏（#439 的位置同步原样）
	public function test_pad_alpha_follows_window_alpha() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		win.x = 50;
		win.y = 30;
		layer.addPopUp(win, layer); // 真开窗链：PopUpLayer.hx:112 无条件挂 Style 同值阴影
		Assert.isTrue(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "前置：首扫插入垫层");
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.floatEquals(1, pad.alpha, 1e-9, "前置：窗口满 alpha 的稳态下垫层同满（跟随面的零点）");
		win.alpha = 0.5; // 动画期间真窗半透明的形态（#442 起真窗不再被 setSnap 藏起）
		var changed = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.floatEquals(0.5, pad.alpha, 1e-9, "垫层透明度跟随窗口 alpha——不以满强度抢先/独留（issue 根因的 alpha 通道版）");
		Assert.isTrue(changed, "alpha 变化计入「是否有变更」返回（#439 显隐同款契约面）");
		Assert.isFalse(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "稳态重扫幂等——alpha 同步不每帧重触发");
		Assert.floatEquals(53, pad.x, 1e-9, "几何不破坏：垫层 x = 窗 50 + 偏移 3");
		Assert.floatEquals(33, pad.y, 1e-9, "几何不破坏：垫层 y = 窗 30 + 偏移 3");
	}

	// —— 真链联动：开窗动画逐帧推、垫层逐相位同 alpha（对 throw stub 红）——

	// 真开窗链起动画后逐帧 advance+scan：近零起点、半途、完成三相位垫层
	// 都等于窗口 alpha；#439 的显隐面恒稳（真窗全程可见，垫层不再有显隐
	// 翻转）；收尾垫层随窗口归满 alpha
	public function test_open_animation_drives_pad_alpha_up_frame_by_frame() {
		var layer = makeLayer();
		var win = new BaseWindow(null);
		win.effect = PopUpRealMove; // 接入面换好的形态（maybeSwapEffect 的产物，eval 不接 ADDED 挂点故手动预置）
		PopUpRealMove.pinClock(1000);
		layer.addPopUp(win, layer); // 挂阴影（PopUpLayer.hx:112）→ EffectManager.In → PopUpRealMove.In PENDING
		Assert.isTrue(win.alpha > 0 && win.alpha < 1, "前置：动画 PENDING，真窗近零 alpha 在屏");
		Assert.isTrue(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "前置：垫层插入");
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.floatEquals(win.alpha, pad.alpha, 1e-9, "首扫即同相：垫层随近零起点插入、不抢先满强度");
		PopUpRealMove.advance(1010); // prime 拍：只铺首帧渲染、不起表（// changed for #442 round 2：两拍制，见 PopUpRealMoveTest 类头）
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.floatEquals(win.alpha, pad.alpha, 1e-9, "prime 相位垫层同 alpha——近零相位的窗口旁垫层不独留满强度");
		PopUpRealMove.advance(1020); // 起表拍 t0=1020
		PopUpRealMove.advance(1170); // p=0.5
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.floatEquals(win.alpha, pad.alpha, 1e-9, "半途相位垫层同 alpha——窗口爬到哪垫层跟到哪");
		Assert.isTrue(pad.visible, "新动画真窗全程可见：#439 的显隐面恒稳，跟随面全在 alpha");
		PopUpRealMove.advance(1320); // p=1 → 完成
		Assert.floatEquals(1, win.alpha, 1e-9, "窗口归满 alpha");
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.floatEquals(1, pad.alpha, 1e-9, "垫层随窗口归满——开窗收尾无残影");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms"], "联动用例同样把动画推到完成并取空行池（隔离卫生，PopUpRealMoveTest 类头同款）");
	}

	// —— 真链联动：关窗动画垫层随之淡下、窗口摘树后垫层照旧剪除 ——

	public function test_close_animation_fades_pad_down_then_prunes_with_window() {
		var layer = makeLayer();
		var win = new BaseWindow(null);
		win.effect = PopUpRealMove;
		PopUpRealMove.pinClock(1000);
		layer.addPopUp(win, layer);
		PopUpRealMove.advance(1010); // prime 拍（// changed for #442 round 2：两拍制）
		PopUpRealMove.advance(1020); // 起表拍
		PopUpRealMove.advance(1170);
		PopUpRealMove.advance(1320); // 开窗完成（布景）
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(1, countPads(layer), "前置：开窗完成后垫层在场");
		PopUpRealMove.pinClock(5000);
		layer.removePopUp(win); // 真关窗链：EffectManager.Out → PopUpRealMove.Out PENDING
		Assert.equals(layer, win.parent, "前置：动画期间窗口仍在树上（垫层载体不剪）");
		PopUpRealMove.advance(5010); // 关窗首拍即起表（无 prime——起步态就是已渲染已缓存的可见态，见 PopUpRealMoveTest 类头）
		PopUpRealMove.advance(5160); // p=0.5 → win.alpha=0.25
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.floatEquals(win.alpha, pad.alpha, 1e-9, "关窗半途垫层同 alpha——黑矩形不独留满强度（#439 现象的 alpha 版收口）");
		PopUpRealMove.advance(5310); // p=1 → 完成 → removedEffectEnd 同步摘树
		Assert.isNull(win.parent, "关窗收尾窗口离树（PopUpLayer.hx:87-94）");
		Assert.floatEquals(1, win.alpha, 1e-9, "离树窗口 alpha 恢复 1（复用硬约束，离树后不可见但状态须归还）");
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(0, countPads(layer), "窗口摘树后垫层照旧剪除（pruneOrphanPads 判据不动，#439 契约不破）");
		Assert.equals(0, layer.numChildren, "层内无残留");
		assertDrain([
			"open frames=4 maxFrame=150ms firstShow=20ms",
			"close frames=3 maxFrame=150ms firstShow=10ms"
		], "开→关两轮各恰一行、按完成顺序");
	}

	// —— 工具（PopUpShadowPadVisibilityTest 同款，eval 陷阱出处见其类头）——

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

	// 期望行构造（PopUpRealMoveTest.line 同款）：category 钉死 "popupmove"
	static function line(message:String):{level:String, category:String, message:String} {
		return {level: DiagLog.LEVEL_DEBUG, category: "popupmove", message: message};
	}

	/** drain 期望 + 取空（PopUpRealMoveTest.assertDrain 同款）：联动用例把
	 * 动画推到完成，行池必须当场取走——PopUpRealMoveTest 的 drain 断言才
	 * 不会被本套件串味。 */
	static function assertDrain(msgs:Array<String>, why:String):Void {
		var expected = [for (m in msgs) line(m)];
		Assert.same(expected, PopUpRealMove.drainLines(), why);
		Assert.same([], PopUpRealMove.drainLines(), why + "——drain 一次性取空");
	}
}

/**
 * addPopUp/removePopUp 的最小窗口替身（PopUpShadowPadVisibilityTest.
 * CloseSyncWindow 逐字同款）：disableAnimation (get,never)=true 让开窗直
 * 走 addedEffectEnd（PopUpLayer.hx:119-123），EffectManager 补间链不进——
 * 手写 alpha 用例只关心垫层跟随面。替身必须能过 As3.hasProp/propOf 的
 * 存取器探测两关。
 */
private class CloseSyncWindow extends Sprite {
	public var disableAnimation(get, never):Bool;

	public function new() {
		super();
	}

	private function get_disableAnimation():Bool {
		return true;
	}
}
