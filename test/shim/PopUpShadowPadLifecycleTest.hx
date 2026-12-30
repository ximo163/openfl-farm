package shim;

import com.qzone.qui.managers.PopUpLayer;
import com.qzone.qui.managers.ToolTipLayer;
import com.qzone.qui.styles.Style;
import openfl.Lib;
import openfl.display.DisplayObjectContainer;
import openfl.display.Sprite;
import shim.PopUpShadowPadRuntime;
import support.FakeStage;
import utest.Assert;

/**
 * shim.PopUpShadowPadRuntime 的**载体生命周期与载体甄别**契约（// issue
 * #329 review-impl round 1 驳回补缺——两条经反编译原文核实的代码级缺陷
 * 在现有套件零覆盖，本文件对 implement attempt 1 的现行实现即红）：
 *
 * - 缺陷 1「垫层永不清除」：原版清理链不认识垫层——removePopUp 只删
 *   modal（PopUpLayer.hx:60）与弹窗本体（:87-94 removedEffectEnd 的
 *   parent.removeChild），ToolTipLayer 收尾只删提示本体（ToolTipLayer.hx
 *   :148-155 removeEffectEnd 的 DisplayUtil.removeChild）。shim 私插的
 *   垫层是层里多出来的第三个兄弟子件，没有任何 removeChild 路径——每
 *   次关窗都把 60% 黑、窗口原尺寸的方块永久留在画面上，逐次累积。
 * - 缺陷 2「值元组匹配假阳性」：Style.getShadowFilter 同值元组在移植
 *   代码有**三处**挂点——PopUpLayer.hx:112（addPopUp，唯一该垫的点）、
 *   ToolTip.hx:81（QUI 工具提示 setSkin，真机经 #291 长按悬停合成真实
 *   显示）、FarmLandController.hx:324（PlaneWindow 直挂 stage）——值
 *   匹配器无法区分，tooltip 底下被塞进全包围盒黑方块是在没有病灶的
 *   地方制造 Artifact，违 issue 验收「现有不变差」。
 *
 * 修复方向（review-impl round 1「必须改什么」）：垫层随载体离树移除
 * （扫描对账：载体不在树/上方邻居不再是匹配载体即 removeChild 垫层）；
 * 载体甄别收窄到「父容器确为 PopUpLayer」。本套钉死这两条，外加「非
 * modal 弹窗同样是载体」的甄别锚——ComboBox.hx:251 的
 * `PopUpManager.addPopUp(this._dropdwon, false, false, _loc1_)` 无 modal
 * 兄弟也进 PopUpLayer 挂同值阴影（:112 无条件挂），甄别不得改用
 * 「modal 兄弟在场」的结构特征收窄。
 *
 * 需求出处一律 // issue #329（正文验收「现有不变差」+ review-impl
 * round 1 驳回理由）；驱动替身契约（scene 代 stage 根、替身窗口）同源。
 *
 * 测法（eval 陷阱全有先例实证）：
 * - 真 PopUpLayer 直 new（ctor 无素材依赖——PopUpLayerTest 同款，issue
 *   #138 容器内实证）；真开窗走 addPopUp（:112 是真实 filters 挂点）、
 *   真关窗走 removePopUp——替身窗口 disableAnimation (get,never)=true
 *   让开关窗直走 addedEffectEnd/removedEffectEnd（PopUpLayer.hx:77-81/
 *   :119-123），EffectManager 补间链不进（PopUpLayerTest.NoAnimWindow
 *   同款）；
 * - addPopUp 读 this.stage（:110 stage.addEventListener）→ FakeStage +
 *   Reflect 补钉 stage 物理字段；removePopUp 读 this.root（:75
 *   root.tabChildren 写）→ 先摸一次 openfl.Lib.current 把 get_root 钉活
 *   ——PopUpLayerTest.makeLayer 逐字同款，机制注释见其类头；
 * - ToolTip 不直构造：setSkin → new ToolTipSkin → SymbolClass.bind 拽
 *   farmui_full_v_40 资产库，eval 无库——用 Sprite 挂同值元组
 *   （ToolTip.hx:81 的真实挂法）、父级用真 ToolTipLayer 实例
 *   （ToolTipLayer.hx:140-141 `addChild(this._toolTip)` 同构）。甄别面
 *   要的是**父容器身份**，不是载体类型：父级是哪个类决定垫不垫。
 *
 * —— write-tests 回炉（// issue #451）——
 *
 * #451 起垫层启用条件在父容器身份之上再加「底板皮肤是 WindowBg」
 * （issue 要做什么 3），本文件替身 CloseSyncWindow 补 WindowBg 皮肤
 * （// changed for #451 注）——生命周期/父容器甄别契约全数保留不受
 * 影响；皮肤甄别的新契约与负例在 PopUpShadowPadOpaqueTest。
 */
class PopUpShadowPadLifecycleTest {
	public function new() {}

	// —— 载体甄别：非 PopUpLayer 父级的挂阴影对象零干预（缺陷 2）——

	// ToolTip 路径：同值元组挂在 ToolTipLayer 的提示本体上，扫描不得插
	// 垫——tooltip 的外圈阴影在 GPU 路本来就画得对（review-impl round 1）
	public function test_tooltip_carrier_zero_intervention() {
		var layer = new ToolTipLayer();
		var tip = new Sprite();
		tip.filters = cast Style.getShadowFilter(); // ToolTip.hx:81 同款挂法
		layer.addChild(tip); // ToolTipLayer.hx:140-141 同构（提示本体的父级）
		var scene = new Sprite(); // 代 stage 根（// issue #329）
		scene.addChild(layer); // ToolTipLayer 是挂 stage 的常驻层
		var changed = PopUpShadowPadRuntime.scanTree(scene, true, 1.0);
		Assert.isFalse(changed, "ToolTip 载体不触发插入");
		Assert.equals(1, layer.numChildren, "ToolTipLayer 内不插垫层（tooltip 底下不垫黑方块）");
		Assert.equals(0, countPads(layer), "ToolTip 载体零垫层");
		Assert.equals(1, scene.numChildren, "ToolTipLayer 同级不插垫层");
	}

	// PlaneWindow 路径：FarmLandController.hx:318-319 先往 stage 挂 modal
	// 遮罩、:324 挂同值元组、:325 直挂 stage——**modal 兄弟在场**，故
	// 「modal 兄弟存在」不能当甄别特征（否则 PlaneWindow 仍被垫）
	public function test_planewindow_carrier_zero_intervention() {
		var stageRoot = new Sprite(); // 代 stage（FarmLandController.hx:325 的 _loc2_）
		var modal = new Sprite();
		stageRoot.addChild(modal); // :318-319 modal 先挂
		var plane = new Sprite();
		plane.filters = cast Style.getShadowFilter(); // :324
		stageRoot.addChild(plane); // :325 直挂 stage
		var changed = PopUpShadowPadRuntime.scanTree(stageRoot, true, 1.0);
		Assert.isFalse(changed, "PlaneWindow 载体不触发插入");
		Assert.equals(2, stageRoot.numChildren, "stage 直挂件之间不插垫层");
		Assert.equals(0, countPads(stageRoot), "PlaneWindow 载体零垫层");
	}

	// —— 载体甄别锚：非 modal 弹窗同样是载体 ——

	// ComboBox.hx:251 `PopUpManager.addPopUp(this._dropdwon, false, false,
	// _loc1_)`——param3=false 无 modal 兄弟，但下拉照样进 PopUpLayer 并在
	// addPopUp:112 挂同值阴影。甄别按父容器身份，不按 modal 兄弟结构
	public function test_nonmodal_popup_is_still_a_carrier() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		layer.addPopUp(win, layer); // 真实链：PopUpLayer.hx:112 无条件挂阴影
		Assert.isTrue(PopUpShadowPadRuntime.isShadowedPopUpAtK(win, 1.0), "前置：真 addPopUp 挂上了 Style 同值元组");
		Assert.equals(1, layer.numChildren, "前置：非 modal 开窗层内无遮罩兄弟");
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(1, countPads(layer), "非 modal 弹窗同样有垫层（父容器甄别，不靠 modal 兄弟）");
	}

	// —— 垫层生命周期：随载体离树移除（缺陷 1）——

	// 主判例：真开窗 → 垫层在场 → 真关窗（removePopUp → removedEffectEnd
	// 同帧 parent.removeChild，PopUpLayer.hx:87-94）→ 重扫后垫层必须消失。
	// 原版清理链只删 modal（:60）与弹窗本体（:93）——垫层的移除只能由本
	// shim 的扫描对账承担，否则关窗留下永久黑块
	public function test_removePopUp_prunes_pad() {
		var layer = makeLayer();
		var win = new CloseSyncWindow();
		layer.addPopUp(win, layer);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(1, countPads(layer), "前置：开窗后垫层在场");
		layer.removePopUp(win); // 真关窗路径
		Assert.isNull(win.parent, "前置：弹窗本体同帧离树（PopUpLayer.hx:92-94）");
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(0, countPads(layer), "关窗后垫层必须消失（不随载体离树移除即永久黑块）");
		Assert.equals(0, layer.numChildren, "层内无残留");
	}

	// 反复开关不累积：issue 验收场景（两层弹窗）走完关窗就留两块黑——
	// 逐次累积是缺陷 1 的直接放大形态
	public function test_open_close_cycles_do_not_accumulate() {
		var layer = makeLayer();
		for (_ in 0...2) {
			var win = new CloseSyncWindow();
			layer.addPopUp(win, layer);
			PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
			Assert.equals(1, countPads(layer), "开窗周期内恰一枚垫层");
			layer.removePopUp(win);
			PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
			Assert.equals(0, countPads(layer), "关窗后垫层清零（不累积）");
		}
		Assert.equals(0, layer.numChildren, "两轮开关后层全空");
	}

	// issue 验收场景「两层弹窗」：关掉最上层后，顶层孤儿垫必须消失、
	// 底层弹窗的垫层不误剪继续垫底
	public function test_close_top_popup_prunes_only_its_pad() {
		var layer = makeLayer();
		var win1 = new CloseSyncWindow();
		var win2 = new CloseSyncWindow();
		layer.addPopUp(win1, layer);
		layer.addPopUp(win2, layer);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(2, countPads(layer), "前置：两层弹窗两层垫");
		layer.removePopUp(win2); // 关顶层
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(1, countPads(layer), "只剩底层窗的垫（顶层孤儿垫被剪，底层垫不误剪）");
		Assert.equals(2, layer.numChildren, "层内恰 [垫1, 窗1]");
		Assert.equals(1, layer.getChildIndex(win1), "底层窗上方邻居仍是其垫层");
		Assert.isTrue(shim.ClipProps.has(layer.getChildAt(0), PopUpShadowPadRuntime.PAD_FLAG), "窗 1 正下方是带标记的垫层");
	}

	// —— 工具 ——

	static function countPads(container:DisplayObjectContainer):Int {
		var n = 0;
		for (i in 0...container.numChildren) {
			if (shim.ClipProps.has(container.getChildAt(i), PopUpShadowPadRuntime.PAD_FLAG)) n++;
		}
		return n;
	}

	// PopUpLayerTest.makeLayer 逐字同款（issue #138 容器内实证的 eval 陷阱
	// 两件：stage 物理字段补钉 + get_root 钉活——机制注释见其类头）
	static function makeLayer():PopUpLayer {
		var root:Dynamic = Lib.current;
		var layer = new PopUpLayer();
		Reflect.setField(layer, "stage", FakeStage.make());
		return layer;
	}
}

/**
 * addPopUp/removePopUp 的最小窗口替身（PopUpLayerTest.NoAnimWindow 同款，
 * issue #138 容器内实证）：disableAnimation (get,never)=true 让开/关窗直走
 * addedEffectEnd/removedEffectEnd（PopUpLayer.hx:77-81/:119-123），
 * EffectManager 补间链不进——本套只测开关窗后的树形态，不关心动画。
 * 真窗口形状：替身必须能过 As3.hasProp/propOf 的存取器探测两关。
 */
// changed for #451: 替身补 WindowBg 底板皮肤（板内容画板事实 0xF8FDFF、
// 234/255——PopUpShadowPad.boardFill，真 WindowBg 子 shape #551 同值）
// ——#451 起垫层只对「底板皮肤是 WindowBg」的窗口启用（issue 要做什么
// 3），无皮肤替身不再命中新甄别、本套生命周期用例全部失靶。皮肤照
// Panel.setSkin 的真实形态挂 child 0（Panel.hx:157-158）。
// test_nonmodal_popup_is_still_a_carrier 的甄别锚继续成立（钉父容器
// 身份、不靠 modal 兄弟）；真 ComboBox 下拉是 List（ComboBox.hx:50
// _dropdwon:List）、底板皮肤非 WindowBg，按 #451 规则不再垫（issue
// 「下拉框等不垫」）——那面的机器面在 PopUpShadowPadOpaqueTest 的
// 负例，本替身不替真下拉表态。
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
