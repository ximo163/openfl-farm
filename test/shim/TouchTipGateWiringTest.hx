package shim;

import common.Consts;
import common.view.tip.TipControl;
import events.CursorEvent;
import events.TipEvent;
import framework.layers.FarmLayer;
import module.FarmApplication;
import module.FarmStage;
import module.mainScene.farmLand.widgets.LandItemRender;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * shim.TouchInputRuntime 悬停提示准入闸的**接线级契约**（// issue #484 要
 * 做什么第 1 条：「没有手指按着屏幕时，不显示由 ROLL_OVER 带出的说明……
 * 触屏层以更高优先级监听 TipEvent.TIP_SHOW，没有手指按着、又不是触屏层
 * 自己合成的，就拦下」+ 测试节四条原文的实现化）。write-tests 阶段对
 * 「闸不存在」的 pre-fix 形态失败（红面分解见各用例行注——透传面在
 * pre-fix 平凡绿是「不许误伤」的稳定性契约，类头「红/绿分解」节）。
 *
 * —— 被测链的组成（哪些是真件、为什么是）——
 * 替身 stage 上真实 TouchInputRuntime + 真实 FarmLayer + 商店替身叶两片
 * （leafA/leafB——替身监听 = 商店翻译后的出 Tip 监听形态，spec hover-tip
 * 条 sites=208：ROLL_OVER → TipControl.show / ROLL_OUT → hide，与
 * TouchTipPlacementWiringTest 同款替身选型——监听不在被测面，它只是链的
 * 触发器）+ 真实 LandItemRender（#440 常显链的解析面，TouchLandInfoWiring
 * Test rig 同形）。TIP_SHOW 总线是 rig.app 本体——生产上 TipControl 的
 * msgCenter 就是 FarmApplication 本身（FarmStage.hx:110 `cast this.owner`
 * → :127 `new TipControl(_loc2_)`，FarmApplication implements IMsgCenter
 * 转发 m_dispatcher，FarmApplication.hx:417-421/:510-513），rig 的空实例
 * 注 m_dispatcher 即全真派发（priority 语义是 openfl EventDispatcher 真件
 * ——闸要抢在 TipLayer 之前拦截，只能靠 priority > 0：install 晚于
 * TipLayer 注册（FarmApplication.startup 末尾），同优先级按注册序派发
 * 闸会落在 TipLayer 后面失去拦截面——本测试的记账监听钉在 priority 0
 * 与 TipLayer 同位（TipLayer.hx:111），闸不以更高优先注册即拦不住）。
 *
 * —— 原生 ROLL_OVER 的复刻（为什么用 __dispatchEvent 不用 dispatchEvent）——
 * openfl 原生 roll 走 Stage.__onMouse 的 __dispatchTarget——直接在 item 上
 * __dispatchEvent，只 at-target、**没有捕获阶段**（TouchInput.hx 类头拦截
 * 设计第 1 条「不可拦截」的结构性出处）。公开 dispatchEvent 会走捕获阶段，
 * 撞上 wiring 在 stage 捕获位的拦截器——原生形态根本到不了那里，用它复刻
 * 会把链走歪。复刻 = `@:privateAccess leaf.__dispatchEvent(ev)`——与
 * __dispatchTarget 同一调用面、同一目标语义（2027-01-01 eval 探针实证：
 * at-target 非捕获监听收到、target==叶）。
 *
 * —— 时钟纪律（合成钟锻造，不 sleep）——
 * 逐字沿用 TouchTipPlacementWiringTest 类头同款：@:access(shim.As3) 直写
 * timerBase 锻造合成钟（t≈0 按下、t=600 心跳 ≥ LONG_PRESS_MS=500），毫秒
 * 级确定性；每测试开头归位 NaN（伪造泄漏幂等收口）。地块轻点链不需要锻
 * 造——#440 常显支无到点判定。
 *
 * —— 红/绿分解（write-tests 阶段的预期失败面）——
 * pre-fix（闸不存在）红：①窗口关闭穿透 show 被记账（test_window_close…
 * 主断言）+ 无 TIP_HIDE 联动；②常显收起后的穿透 show 被记账
 * （test_land_detail… 尾段）；③手指态的喂入不存在的所有「拦下」断言。
 * pre-fix 平凡绿：按下期穿透放行、长按到点放行、抬起收编、常显授权期放
 * 行——「不许误伤」的稳定性契约，implement 的闸一旦误拦即红。
 *
 * 归 implement 不进本测试的面：闸的具体拦截手段（stopImmediatePropagation
 * 选型——断言面是「TipLayer 同位的 priority-0 监听收不到」的净效果）、
 * TIP_HIDE 联动的实现通道、#484 工具栏读写合一（ToolBarTipTextTest 受测）、
 * TouchInput.hx 类头更正（文档面）、html5/桌面不变（install 目标闸）。
 */
@:access(shim.As3)
class TouchTipGateWiringTest {
	public function new() {}

	// —— issue #484 测试节第 1 条原文：「按下格子 A、抬起、窗口关闭、格子 B
	// 收到 ROLL_OVER：不显示说明」——
	// 窗口关闭露格穿透的复刻（issue 原因节：点「确定」→ 窗口关闭 → 手指位置
	// 底下露出商店的格子 → openfl 给它派发原生 ROLL_OVER → onTileItemOver 调
	// showTip；「抬起之后补的鼠标移动」一行同款——抬起事件的 over/out 过渡
	// 在主事件派发**之后**跑，到达闸时手指状态已就位是捕获优先位喂入的机器
	// 面）。pre-fix 红面：showLog 记账 +1、无 TIP_HIDE 联动
	public function test_window_close_roll_over_without_finger_shows_no_tip() {
		freeClock();
		var rig = buildGateRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		// 按下格子 A、抬起（issue 原文序——轻点手势完整走完，手指已离屏）
		tapLeaf(rig.leafA);
		var showBefore = rig.showLog.length;
		var hideBefore = rig.hideLog.length;
		// 窗口关闭 → 格子 B 收到原生 ROLL_OVER（at-target 复刻，类头「复刻」节）
		nativeRollOver(rig.leafB);
		Assert.equals(showBefore, rig.showLog.length,
			"格子 B 的 ROLL_OVER 带出的 show 被闸拦下——没有手指按着、又不是触屏层自己合成的（// issue #484 测试节第 1 条「不显示说明」；TipLayer 同位 priority-0 监听收不到即拦截生效）");
		Assert.equals(hideBefore + 1, rig.hideLog.length,
			"拦下的同时派一发 TIP_HIDE——商店、仓库等窗口关闭时若它带出的说明还在也要收掉（// issue #484 要做什么第 1 条末行；TIP_HIDE 幂等——TipLayer.onTipHide 对空表/无提示 no-op，TipLayer.hx:97-104，无提示时无害）");
	}

	// —— issue #484 测试节第 2 条原文：「长按格子满 500 毫秒：显示；抬起后
	// 收掉」——锻造钟到点的全链（t≈0 按下 → t=600 心跳 → SynthOver 派发
	// → 替身 show 到达闸）。显示段 pre-fix 平凡绿（稳定性契约——闸不得拦
	// 触屏层自己合成的 show）；收掉段补 issue 原文的完整行为钉：配对 out
	// 带出的 hide 照达（#231 的收编机制不因本闸回退）
	public function test_long_press_tip_shows_then_hides_on_release() {
		freeClock();
		var rig = buildGateRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		forgeClockMs(0);
		touchDown(rig.leafA);
		forgeClockMs(600);
		rig.stage.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals(1, countShow(rig, Consts.TIP_NAME_MOUSE),
			"长按满 500ms 到点显示说明（// issue #484 测试节第 2 条「显示」——闸放行触屏层自己合成的 show；合成派发先于 show 到达、授权/手指通道已就位）");
		var hideBefore = rig.hideLog.length;
		touchUp(rig.leafA);
		Assert.equals(hideBefore + 1, rig.hideLog.length,
			"抬起后收掉（// issue #484 测试节第 2 条后半——配对 SynthOut → 替身 ROLL_OUT → hide 的 #231 收编机制照常，闸不拦 TIP_HIDE）");
		freeClock();
	}

	// —— issue #484 测试节第 3 条原文：「点地块出详情并保持：不受影响」——
	// #440 常显链的授权面：轻点抬起后手指已离屏，异步详情链（FarmLandsView
	// .hx:948 capture 启动 100ms 延时器 → :659 `new Timer(100, 1)` → :906
	// onMouseOverTimer 才 showTip）的 TIP_SHOW 晚于整次手势到达闸——授权必须
	// 在手指抬起后仍有效（复刻 = 抬起后直调 tipCtrl.show，载荷/通道与生产同，
	// 只是省掉 100ms 延时——延时本身归 CI 时间轴比对，单测纪律不读真实时间）。
	// 收起链：下一次任意位置按下的冲账 out 关闭授权——此后穿透 show 落回拦
	// 下面（pre-fix 红面：尾段 show 被记账 +1）
	public function test_land_detail_persistent_show_passes_gate_until_next_press() {
		freeClock();
		var rig = buildGateRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		// 轻点地块（常显支：抬起瞬 pump SynthOverPersistent，无配对 out）
		tapLeaf(rig.cropLeaf);
		var showBefore = rig.showLog.length;
		// 异步详情链的 TIP_SHOW 到达——手指已抬起、合成派发早已结束
		rig.tipCtrl.show(Consts.TIP_NAME_LAND_INFOR, {});
		Assert.equals(showBefore + 1, rig.showLog.length,
			"点地块出详情：手指抬起后到达的 TIP_SHOW 照放行（// issue #484 测试节第 3 条「不受影响」——授权独立于手指态，#440 常显不被本闸掐死）");
		// 下一次在任意位置按下（冲账 out 在按下瞬产出）+ 抬起走完手势
		tapLeaf(rig.leafB);
		var showBefore2 = rig.showLog.length;
		rig.tipCtrl.show(Consts.TIP_NAME_MOUSE, {itemName: "迟到的穿透"});
		Assert.equals(showBefore2, rig.showLog.length,
			"详情收起后穿透 show 落回拦下面（// issue #484 测试节第 1 条的授权期对照——冲账 out 已关闭授权，迟到的 show 是死提示：配对的 ROLL_OUT 收编早已落地，重显即残留）");
	}

	// —— 手指通道的接线钉（// issue #484 原文公式「没有手指按着、又不是触屏
	// 层自己合成的，就拦下」的机器化另一半）：按下期的原生穿透 show 放行——
	// 穿透瞬态提示是结构上无法避免的桌面语义保留面（TouchInput.hx 类头拦截
	// 设计第 1 条净效果「提示随按即出、随抬/随移即收」），闸若连按下期也
	// 拦就把这条保留面灭了。pre-fix 平凡绿（稳定性契约）
	public function test_native_penetration_show_passes_while_finger_down() {
		freeClock();
		var rig = buildGateRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		touchDown(rig.leafA);
		var showBefore = rig.showLog.length;
		// 按下期的穿透：按下事件后段的 over 过渡把原生 ROLL_OVER 送到命中
		// 目标（本手势的按下目标 leafA 本体——生产形态的复刻，不是跨目标错位）
		nativeRollOver(rig.leafA);
		Assert.equals(showBefore + 1, rig.showLog.length,
			"手指按着时穿透 show 放行（// issue #484 原文公式——「没有手指按着」才拦，按下期不在拦下面；瞬态提示的收编归配对 out 不归本闸）");
		touchUp(rig.leafA);
	}

	// —— rig 基建（makeStage 逐字复制自 TouchInputWiringTest，出处与探针
	// 语义见该文件类头「eval 舞台替身」节；append-only 纪律不抽共享件）——

	private static function makeStage():Stage {
		var stage:Stage = Type.createEmptyInstance(Stage);
		// DisplayObject 层（openfl 9.5.2 DisplayObject.hx new() 的初始化行；
		// __blendMode/__drawableType 是内部 enum 不可注入，eval 未写字段读
		// 为 null——渲染面才读它们，事件/布局路径不读）
		Reflect.setField(stage, "__alpha", 1.0);
		Reflect.setField(stage, "__cacheAsBitmap", false);
		Reflect.setField(stage, "__transform", new Matrix());
		Reflect.setField(stage, "__visible", true);
		Reflect.setField(stage, "__rotation", 0.0);
		Reflect.setField(stage, "__rotationSine", 0.0);
		Reflect.setField(stage, "__rotationCosine", 1.0);
		Reflect.setField(stage, "__scaleX", 1.0);
		Reflect.setField(stage, "__scaleY", 1.0);
		Reflect.setField(stage, "__worldAlpha", 1.0);
		Reflect.setField(stage, "__worldTransform", new Matrix());
		Reflect.setField(stage, "__worldColorTransform", new ColorTransform());
		Reflect.setField(stage, "__renderTransform", new Matrix());
		Reflect.setField(stage, "__worldVisible", true);
		// InteractiveObject 层（InteractiveObject.hx new()）
		Reflect.setField(stage, "doubleClickEnabled", false);
		Reflect.setField(stage, "mouseEnabled", true);
		Reflect.setField(stage, "needsSoftKeyboard", false);
		Reflect.setField(stage, "__tabEnabled", null);
		Reflect.setField(stage, "__tabIndex", -1);
		// DisplayObjectContainer 层（DisplayObjectContainer.hx new()）
		Reflect.setField(stage, "mouseChildren", true);
		Reflect.setField(stage, "__tabChildren", true);
		Reflect.setField(stage, "__children", new Array<DisplayObject>());
		Reflect.setField(stage, "__removedChildren", new openfl.Vector<DisplayObject>());
		// Stage 层（Stage.hx new() 逐行；stage3Ds 的 Stage3D 构造回读 stage
		// 不可注入、window 耦合的 __resize/application 不补——本测试路径不读）
		Reflect.setField(stage, "__color", 0xFFFFFFFF);
		Reflect.setField(stage, "__colorSplit", [0xFF, 0xFF, 0xFF]);
		Reflect.setField(stage, "__colorString", "#FFFFFF");
		Reflect.setField(stage, "__contentsScaleFactor", 1.0);
		Reflect.setField(stage, "__currentTabOrderIndex", 0);
		Reflect.setField(stage, "__deltaTime", 0);
		Reflect.setField(stage, "__mouseX", 0.0);
		Reflect.setField(stage, "__mouseY", 0.0);
		Reflect.setField(stage, "__untransformedMouseX", 0.0);
		Reflect.setField(stage, "__untransformedMouseY", 0.0);
		Reflect.setField(stage, "__lastClickTime", 0);
		Reflect.setField(stage, "__logicalWidth", 0);
		Reflect.setField(stage, "__logicalHeight", 0);
		Reflect.setField(stage, "__displayMatrix", new Matrix());
		Reflect.setField(stage, "__displayRect", new Rectangle());
		Reflect.setField(stage, "__renderDirty", true);
		Reflect.setField(stage, "stage", stage);
		Reflect.setField(stage, "align", StageAlign.TOP_LEFT);
		Reflect.setField(stage, "allowsFullScreen", true);
		Reflect.setField(stage, "allowsFullScreenInteractive", true);
		Reflect.setField(stage, "__quality", StageQuality.HIGH);
		Reflect.setField(stage, "__scaleMode", StageScaleMode.NO_SCALE);
		Reflect.setField(stage, "showDefaultContextMenu", true);
		Reflect.setField(stage, "softKeyboardRect", new Rectangle());
		Reflect.setField(stage, "stageFocusRect", true);
		Reflect.setField(stage, "__clearBeforeRender", true);
		Reflect.setField(stage, "__forceRender", false);
		Reflect.setField(stage, "__stack", []);
		Reflect.setField(stage, "__rollOutStack", []);
		Reflect.setField(stage, "__mouseOutStack", []);
		Reflect.setField(stage, "__touchData", new Map<Int, Dynamic>());
		// Stage.__dispatchEvent 首行就读它（Stage.hx:1430 判 __enabled 决定
		// 是否包 try/catch）——空实例的 __enabled 未写字段读 null 即 falsy，
		// 走裸 dispatch（生产行为同：非异常路径两分支同结果）
		Reflect.setField(stage, "__uncaughtErrorEvents", Type.createEmptyInstance(openfl.events.UncaughtErrorEvents));
		return stage;
	}

	// 闸场景 rig：替身 stage + 真实 FarmLayer + 商店替身叶两片 + 真实
	// LandItemRender（#440 常显链解析面，landA 挂 __crop__ 作物叶）。TIP
	// 总线 = rig.app 本体（生产同通道，类头「被测链的组成」节）——
	// TipControl 直接以 app 构造（FarmStage.hx:127 生产形态）。观察账：
	// showLog/hideLog 钉 priority 0 与 TipLayer 同位（TipLayer.hx:111-112）
	// ——「收不到 TIP_SHOW」即拦截生效的机器面。注入清单比
	// TouchLandInfoWiringTest.buildLandRig 少 CursorControl 的包装层差异
	// 仅在 m_tipCtrl 注真件（#440 兜底面本测试不走，真件照生产形态）
	private static function buildGateRig():GateRig {
		// lime Application 实例化只为 Application.current 非空（出处同
		// TouchInputWiringTest.buildFarmRig 内注）
		var limeApp = new lime.app.Application();
		var stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		var ctrl = new common.view.cursor.CursorControl(app);
		Reflect.setField(farmStage, "m_cursorCtrl", ctrl);
		Reflect.setField(farmStage, "m_layers", new Array<Dynamic>());
		// farmView getter 以 Std.isOfType(this.view, FarmStage) 判定
		//（FarmApplication.hx:877-881）
		Reflect.setField(app, "_view", farmStage);
		// TipControl 的 msgCenter 直用 app 本体——生产上 FarmApplication 就是
		// 提示总线（类头「被测链的组成」节）；闸若挂到别的通道上，本测试的
		// show 全部漏拦截即红
		var tipCtrl = new TipControl(app);
		Reflect.setField(farmStage, "m_tipCtrl", tipCtrl);
		var farmLayer = new FarmLayer(app);
		stage.addChild(farmLayer);
		var mid = new Sprite();
		farmLayer.addChild(mid);
		// 商店替身叶两片：替身监听 = 商店翻译后的 ROLL_OVER 出 Tip /
		// ROLL_OUT 收 Tip 监听形态（spec hover-tip 条 sites=208——不在被测
		// 面，只是链的触发器，TouchTipPlacementWiringTest 同款替身选型）
		var leafA = new Sprite();
		leafA.name = "shopTileA";
		mid.addChild(leafA);
		leafA.addEventListener(MouseEvent.ROLL_OVER, function(e) tipCtrl.show(Consts.TIP_NAME_MOUSE, {itemName: "白萝卜种子"}));
		leafA.addEventListener(MouseEvent.ROLL_OUT, function(e) tipCtrl.hide());
		var leafB = new Sprite();
		leafB.name = "shopTileB";
		mid.addChild(leafB);
		leafB.addEventListener(MouseEvent.ROLL_OVER, function(e) tipCtrl.show(Consts.TIP_NAME_MOUSE, {itemName: "幸运数字3"}));
		leafB.addEventListener(MouseEvent.ROLL_OUT, function(e) tipCtrl.hide());
		// 地块链（#440 轻点常显）：真实 LandItemRender + __crop__ 作物叶
		var landA = new LandItemRender();
		landA.name = "__FarmlandItem__1.1"; // FarmLandsView.hx:145 同款手名
		mid.addChild(landA);
		var cropLeaf = new Sprite();
		cropLeaf.name = "__crop__";
		landA.addChild(cropLeaf);
		// 观察账：TIP_SHOW/TIP_HIDE 的 priority-0 记账监听——与 TipLayer 同
		// 位同优先级（TipLayer.hx:111-112），闸的拦截生效面 = 本账收不到
		var showLog:Array<String> = [];
		var hideLog:Array<String> = [];
		app.addEventListener(TipEvent.TIP_SHOW, function(e:TipEvent) showLog.push(e.tipType), false, 0);
		app.addEventListener(TipEvent.TIP_HIDE, function(e:TipEvent) hideLog.push(e.type), false, 0);
		return {
			stage: stage,
			app: app,
			farmLayer: farmLayer,
			mid: mid,
			tipCtrl: tipCtrl,
			leafA: leafA,
			leafB: leafB,
			landA: landA,
			cropLeaf: cropLeaf,
			showLog: showLog,
			hideLog: hideLog
		};
	}

	// 在叶子上顺序派发原版事件形态的三连（TouchLandInfoWiringTest.tapLeaf
	// 同款——bubbles=true 对齐 lime 合成链，localX/Y 缺省 0，容差不触发）
	private static function tapLeaf(leaf:Sprite):Void {
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		leaf.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
	}

	private static function touchDown(leaf:Sprite):Void {
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
	}

	private static function touchUp(leaf:Sprite):Void {
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
	}

	// 原生 ROLL_OVER 的 at-target 复刻（类头「复刻」节）：__dispatchEvent 与
	// openfl Stage.__onMouse 的 __dispatchTarget 同一调用面——只 at-target、
	// 无捕获阶段（公开 dispatchEvent 会走捕获阶段撞上 wiring 的 stage 捕获
	// 拦截器，原生形态根本到不了那里）
	private static function nativeRollOver(leaf:Sprite):Void {
		var ev = new MouseEvent(MouseEvent.ROLL_OVER, false);
		@:privateAccess leaf.__dispatchEvent(ev);
	}

	// 合成钟锻造/归位（TouchTipPlacementWiringTest 类头「时钟纪律」节同款；
	// As3.hx:524-537 计时实现——timerBase = stamp − ms/1000 即 getTimer() 报
	// ms，毫秒级确定性无 sleep）
	private static function forgeClockMs(ms:Float):Void {
		As3.timerBase = haxe.Timer.stamp() - ms / 1000.0;
	}

	private static function freeClock():Void {
		As3.timerBase = Math.NaN;
	}

	private static function countShow(rig:GateRig, tipType:String):Int {
		var n:Int = 0;
		for (t in rig.showLog) {
			if (t == tipType) {
				n++;
			}
		}
		return n;
	}
}

// 闸场景 rig 的匿名结构（buildGateRig 返回形；逐字段用途见该方法内注）
typedef GateRig = {
	stage:Stage,
	app:FarmApplication,
	farmLayer:FarmLayer,
	mid:Sprite,
	tipCtrl:TipControl,
	leafA:Sprite,
	leafB:Sprite,
	landA:LandItemRender,
	cropLeaf:Sprite,
	showLog:Array<String>,
	hideLog:Array<String>
}
