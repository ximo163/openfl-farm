package shim;

import com.qzone.qui.effects.Move;
import com.qzone.qui.managers.PopUpLayer;
import common.view.window.BaseWindow;
import openfl.display.DisplayObject;
import openfl.display.Stage;
import openfl.events.Event;

/**
 * shim.PopUpRealMoveRuntime —— shim.PopUpRealMove 的接入面（// issue #442，
 * write-tests 阶段立契约、implement 原地填实；平台胶水，原版无此物，行为
 * 需求出处一律 // issue #442）。契约钉死在 test/shim/
 * PopUpRealMoveRuntimeTest.hx。
 *
 * —— 为什么需要单独的接入面（issue「边界」节）——
 *
 * 翻译类不动一个字（Move、TweenEffect、EffectManager、PopUpLayer、
 * BaseWindow 全不碰——本仓翻译不重写的硬规矩）。替换借的是 TitleWindow
 * 的 effect 物理字段（src/com/qzone/qui/containers/TitleWindow.hx:26
 * `public var effect:Dynamic`、BaseWindow.hx:41 ctor 赋 `effect = Move`）：
 * PopUpLayer.addPopUp 先 addChild 再 EffectManager.In
 * （legacy/decompiled/main3_v_221/scripts/com/qzone/qui/managers/
 * PopUpLayer.as:111-118），EffectManager.playEffect 读的就是这个字段、按
 * 名静态派发（EffectManager.as:33-36）——窗口进弹窗层的一瞬把字段从 Move
 * 换成 PopUpRealMove，playEffect 的派发一字不改就走了新实现；html5 软件
 * 路不换，照走原版 Move。
 *
 * install(stage)（生产挂点，启动时调一次；调用位随 #329/#439 的 shim 布线
 * 家族放——implement 裁决：Main 构造链 CacheHiResRuntime 之后、
 * FrameRateGlue 之前，见 Main.hx 该行注释）：
 *  - 渲染路判据与阴影垫同源：isGpuPath(stage)＝stage.context3D != null
 *   （PopUpShadowPadRuntime.isGpuPath，issue 原文「同 PopUpShadowPadRuntime
 *   的判据」）——启动时算一次，运行期渲染路不切换。android 的 Context3D
 *   在窗口创建时已落位（openfl Stage.__createRenderer 跑在
 *   Application.createWindow 链、早于 Main 构造），此刻判非空即已定；
 *   html5 canvas 恒 null → 软件路 install 到此为止：零监听、行为零差；
 *  - stage.addEventListener(Event.ADDED, …, true)（捕获段）：ADDED 在
 *    addChild 内同步派发（openfl DisplayObjectContainer.addChild 先落
 *    child.parent 再派 ADDED，捕获链直达 stage），故挂点时刻
 *    window.parent 已就位、且必然早于 addPopUp 随后的 EffectManager.In
 *    ——换字段抢在派发读它之前；
 *  - stage.addEventListener(Event.ENTER_FRAME, …) →
 *    PopUpRealMove.advance(As3.getTimer()) + drainLines 落盘：帧驱动照旧
 *    （画面保真「帧驱动的不许改成时间驱动」——原版补间逐帧取 getTimer，见
 *    com/greensock/core/TweenCore.as:91）；落盘分流走
 *    TouchInputRuntime.flushAuditLines 同款（DEBUG → DiagLog.debug，
 *    其余 → DiagLog.log）。
 *  install 需要真 stage/真帧循环，eval 上不可驱动——不在单测覆盖面里
 *  （登记进收尾 unverified），可测的判定全部收口在下一条纯函数。
 *
 * maybeSwapEffect(window, gpuPath):Bool —— 纯判定核（单测钉的就是它；
 * gpuPath 由调用方喂进来，判定核不碰 stage）。「只替换」四条全中才换
 * （issue 原文：父级是 PopUpLayer + effect == Move + 是 BaseWindow，
 * 外加渲染路闸）：
 *  1. gpuPath == true——html5 软件路原版 Move 原样保留；
 *  2. Std.isOfType(window, common.view.window.BaseWindow)——受影响的窗
 *     是 BaseWindow 族（issue「受影响的弹窗」节）；tips/浮层不是
 *     BaseWindow，此条天然不中；
 *  3. window.parent 是 PopUpLayer——「进了弹窗层」的机器判据（挂在
 *     其他容器上的浮层/tip 不换）；
 *  4. win.effect == Move——只换原版 Move 形态；null（plain TitleWindow
 *     未赋形态）与已是 PopUpRealMove（ADDED 因重挂树重派的重入）在此
 *     一并落 false，字段不动。
 *  全中 → win.effect = PopUpRealMove 并返回 true（类型闸先过、收窄成
 *  BaseWindow 静态收发，effect 是 TitleWindow.hx:26 声明的物理字段——
 *  不经 Dynamic 接收者，scan_dyn_writes 的规矩）；任一不中返回 false。
 *
 *  disableAnimation 窗不在判据里（implement 核对：src 里 disableAnimation
 *  恒真的是 MessageView/WelcomeTaskWindow/ContentWindow 三类；商店/仓库/
 *  购买/确认窗反而是**不带** disableAnimation 的 BaseWindow 动画窗，正是
 *  issue「受影响的弹窗」列的集合——write-tests 头注曾把两类写串，此处
 *  更正）：PopUpLayer 的 disableAnimation 分支（PopUpLayer.as:63-70/
 *  :111-118，移植版 PopUpLayer.hx:77/:119）先于 EffectManager 派发短路，
 *  这类窗口永远走不到 playEffect——effect 字段换不换不可观测，判定核
 *  保持 issue 原文的三条不动。
 */
class PopUpRealMoveRuntime {
	/** 幂等闸（PopUpShadowPadRuntime.install 同款）：重复调用不叠监听。 */
	static var installed:Bool = false;

	/**
	 * 生产布线（见类头）：渲染路闸 → ADDED 捕获换 effect 字段 →
	 * ENTER_FRAME 驱动 advance + 诊断行落盘。eval 单测不可驱动（真
	 * stage/真帧循环），判定核走 maybeSwapEffect。
	 */
	public static function install(stage:Stage):Void {
		if (installed) {
			return;
		}
		// 渲染路判据与阴影垫同源、启动时算一次（issue「边界」）。软件路
		//（html5 canvas）到此为止：零监听、原版 Move 照走、行为零差
		var gpuPath = PopUpShadowPadRuntime.isGpuPath(stage);
		if (!gpuPath) {
			return;
		}
		installed = true;
		// ADDED 捕获段（挂点时序论证见类头）：e.target 是 addChild 落进
		// 树的显示对象（Event.hx:742 target:Object——untyped cast 收窄到
		// 判定核形参；非 BaseWindow 的目标在类型闸自然落 false）
		stage.addEventListener(Event.ADDED, function(e:Event) {
			maybeSwapEffect(cast e.target, gpuPath);
		}, true);
		// 帧驱动照旧：原版补间逐帧取 getTimer（TweenCore.as:91），本类
		// 同钟同拍；每拍后把 PopUpRealMove 攒下的诊断行落盘
		//（TouchInputRuntime.flushAuditLines 同款分流）
		stage.addEventListener(Event.ENTER_FRAME, function(_) {
			PopUpRealMove.advance(As3.getTimer());
			flushLines();
		});
	}

	/**
	 * 纯判定核（见类头四条）：全中把 window.effect 换成 PopUpRealMove 返回
	 * true，任一不中不动返回 false；已换的幂等 false。
	 */
	public static function maybeSwapEffect(window:DisplayObject, gpuPath:Bool):Bool {
		if (!gpuPath) {
			return false;
		}
		if (!Std.isOfType(window, BaseWindow)) {
			return false;
		}
		if (!Std.isOfType(window.parent, PopUpLayer)) {
			return false;
		}
		// 类型闸已过——收窄成 BaseWindow 静态收发（effect 是
		// TitleWindow.hx:26 的物理字段，不经 Dynamic 接收者）
		var win:BaseWindow = cast window;
		if (win.effect != Move) {
			return false;
		}
		win.effect = PopUpRealMove;
		return true;
	}

	/** PopUpRealMove 诊断行落盘（TouchInputRuntime.flushAuditLines 同款
	 * 分流：DEBUG → debug 捷径（带 debugEnabled 闸），其余 → log）。 */
	static function flushLines():Void {
		for (line in PopUpRealMove.drainLines()) {
			if (line.level == DiagLog.LEVEL_DEBUG) {
				DiagLog.debug(line.category, line.message);
			} else {
				DiagLog.log(line.level, line.category, line.message);
			}
		}
	}
}
