package shim;

import com.qzone.qui.effects.Move;
import com.qzone.qui.managers.PopUpLayer;
import common.view.window.BaseWindow;
import openfl.display.Sprite;
import utest.Assert;

/**
 * shim.PopUpRealMoveRuntime.maybeSwapEffect 的替换闸契约（// issue #442，
 * write-tests 阶段对 throw stub 失败——每用例第一处 stub 调用掷 not
 * implemented）。契约全文在 src/shim/PopUpRealMoveRuntime.hx 类头。平台
 * 胶水，原版无此物：行为需求出处一律 // issue #442；判据里每个名词的原版
 * 出处：
 *
 * - BaseWindow：src/common/view/window/BaseWindow.hx:41 ctor `effect = Move`
 *  （legacy/decompiled/main3_v_221/scripts/common/view/window/BaseWindow.as
 *   同语句）——受影响弹窗族（issue「受影响的弹窗」节）；
 * - effect 物理字段：src/com/qzone/qui/containers/TitleWindow.hx:26
 *  `public var effect:Dynamic`；
 * - tips/浮层带同名字段但不是 BaseWindow：src/common/view/floating/
 *  TextTipFloating.hx:37（TextTipFloating.as:28 `public var effect:*`）；
 * - 父级 PopUpLayer：addPopUp 在 addChild 之后才调 EffectManager.In
 *  （PopUpLayer.as:111-118），且 openfl 的 addChild 先落 child.parent 再
 *  派 ADDED（挂点时刻 parent 已就位——runtime 类头）。
 *
 * 测法：真 BaseWindow 直 new（eval 可构造，素材 SymbolClass 容忍式缺库
 * 只发 trace 不掷——PopUpShadowPadLifecycleTest 同款噪声面）、真
 * PopUpLayer 直 new（ctor 无素材依赖，PopUpLayerTest 实证）+ 手动
 * addChild 布父子形态——**不**走 addPopUp/不补钉 stage：闸判定不碰
 * stage（gpuPath 由参数喂入，runtime 类头「判定核不碰 stage」），
 * addPopUp 才需要 stage。BaseWindow 构造有 SymbolClass trace 噪声，
 * 与断言无关。
 *
 * install(stage) 的接入面（ADDED 捕获挂点、ENTER_FRAME 驱动、真帧循环）
 * 在 eval 上不可驱动——不在单测覆盖面里（write-tests 阶段 unverified
 * 登记），本套件钉的是接入面要调的判定核。
 *
 * 结构注记（PopUpRealMoveTest 类头同款）：stub 调用全部在用例方法体内，
 * 无 setup/teardown——本套件不改任何全局静态位，无需存取复原。
 */
class PopUpRealMoveRuntimeTest {
	public function new() {}

	// 四条全中 → 换（issue「只替换」：父级 PopUpLayer + effect==Move +
	// 是 BaseWindow，外加 GPU 路闸）
	public function test_gpu_path_base_window_in_popup_layer_swaps_effect() {
		var layer = new PopUpLayer();
		var win = new BaseWindow(null);
		Assert.isTrue(win.effect == Move, "前置：BaseWindow.hx:41 ctor 赋 effect = Move");
		layer.addChild(win); // PopUpLayer.addPopUp 的父子形态（挂点时刻 parent 已落位）
		var swapped = PopUpRealMoveRuntime.maybeSwapEffect(win, true);
		Assert.isTrue(swapped, "GPU 路 + BaseWindow + 父级 PopUpLayer + effect==Move → 换");
		Assert.isTrue(win.effect == PopUpRealMove, "effect 物理字段被换成 PopUpRealMove（TitleWindow.hx:26 的槽）");
	}

	// 渲染路闸：html5 软件路（gpuPath=false）原版 Move 原样保留
	public function test_software_path_keeps_original_move() {
		var layer = new PopUpLayer();
		var win = new BaseWindow(null);
		layer.addChild(win);
		Assert.isFalse(PopUpRealMoveRuntime.maybeSwapEffect(win, false), "非 GPU 路不换");
		Assert.isTrue(win.effect == Move, "照走原版 Move（issue 边界：html5 保持原状）");
	}

	// effect 值闸：null（plain TitleWindow 的 popUpEffect 未赋形态，
	// EffectManager.hx:27 恒 null）不换——playEffect 自己也会把它路由到
	// 无 effect 分支（EffectManager.hx:48 truthy 判）
	public function test_null_effect_not_swapped() {
		var layer = new PopUpLayer();
		var win = new BaseWindow(null);
		win.effect = null;
		layer.addChild(win);
		Assert.isFalse(PopUpRealMoveRuntime.maybeSwapEffect(win, true), "effect=null 不换");
		Assert.isNull(win.effect, "字段不动");
	}

	// 幂等：已换的窗口再过闸不重换（ADDED 会因重挂树重派，重入必须无害）
	public function test_already_swapped_is_idempotent_false() {
		var layer = new PopUpLayer();
		var win = new BaseWindow(null);
		layer.addChild(win);
		Assert.isTrue(PopUpRealMoveRuntime.maybeSwapEffect(win, true), "前置：首换成功");
		Assert.isFalse(PopUpRealMoveRuntime.maybeSwapEffect(win, true), "已换幂等 false——不重入");
		Assert.isTrue(win.effect == PopUpRealMove, "字段保持已换态");
	}

	// 父级闸：不是 PopUpLayer 的容器不换（tips/浮层挂别处）
	public function test_non_popup_layer_parent_not_swapped() {
		var other = new Sprite();
		var win = new BaseWindow(null);
		other.addChild(win);
		Assert.isFalse(PopUpRealMoveRuntime.maybeSwapEffect(win, true), "父级不是 PopUpLayer 不换");
		Assert.isTrue(win.effect == Move, "字段不动");
	}

	// 类型闸：带同名字段的非 BaseWindow（TextTipFloating.hx:37 形态）不换
	// ——effect==Move 单独成立不足以替换，issue 的「是 BaseWindow」条
	public function test_non_base_window_with_move_effect_not_swapped() {
		var layer = new PopUpLayer();
		var tip = new TipLikeSprite();
		tip.effect = Move;
		layer.addChild(tip);
		Assert.isFalse(PopUpRealMoveRuntime.maybeSwapEffect(tip, true), "不是 BaseWindow 不换（tips/浮层不动）");
		Assert.isTrue(tip.effect == Move, "字段不动");
	}
}

/**
 * 带物理 effect 字段的非 BaseWindow 替身（TextTipFloating.hx:37 同款形状，
 * 源头 TextTipFloating.as:28 `public var effect:*`）：钉「effect==Move +
 * 父级 PopUpLayer」两条单独成立仍不换——类型闸是真条件，不是摆设。
 */
private class TipLikeSprite extends Sprite {
	public var effect:Dynamic;

	public function new() {
		super();
	}
}
