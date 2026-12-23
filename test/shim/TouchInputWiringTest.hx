package shim;

import common.Consts;
import common.view.cursor.CursorControl;
import events.CursorEvent;
import framework.layers.CursorLayer;
import framework.layers.FarmLayer;
import mc.control.ViewControl;
import mc.view.farm.RollCollection;
import module.FarmApplication;
import module.FarmStage;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * shim.TouchInputRuntime 的接线级契约（// issue #321 验收原文：「新增接线级
 * 测试：把被 #if android 挡住的事件处理提成各目标可调用的入口，用真实的
 * FarmLayer + CursorLayer 走『按下 → 抬起 → CLICK』，断言 CLICK 之后剪辑
 * visible == true 且已进入动作段。该测试在修复前必须是红的」）。write-tests
 * 阶段对 not-implemented stub 失败。
 *
 * 被测缺陷链（issue #321 根因 1，逐环节出处）：
 * 触屏抬起 → TouchGestureModel PENDING 支产 SynthOut → wiring 的合成
 * ROLL_OUT 逐层派给命中链**每一个祖先**（含 FarmLayer）→ 真实 FarmLayer.
 * onRollOut 调 useSystemCursor(true)（// legacy/decompiled/main3_v_221/
 * scripts/framework/layers/FarmLayer.as:140-146）→ CursorControl.useSystem
 * 派 SWITCH_CURSOR "system"（// 同目录 scripts/common/view/cursor/
 * CursorControl.as:101-113）→ 真实 CursorLayer.onSwitchCursor 把
 * m_currentCursor.visible 置 false（CursorLayer.as:84-104 支）→ 合成 ROLL_OUT
 * 在 MOUSE_UP 的 pump 内同步派发、先于 lime 紧跟的 CLICK（TouchInput.hx:473-482
 * onTouchUp 内联 pump 的既有形态，接线提取不改变此序）→ CLICK 到达时真实
 * CursorLayer.stageClick 在 visible==false 上早退（// legacy/decompiled/
 * main3_v_221/scripts/framework/layers/CursorLayer.as:106-121），
 * gotoAndPlay(2) 永不触发——铲子/收获手/种子光标看不见、动作段不播（issue
 * 所有者 2026-12-23 真机反馈）。修复：普通点击收尾的合成 ROLL_OUT 不派给
 * FarmLayer，链上其余对象照收（issue 原文；「Tip 不残留」#231 不回退——
 * #231 依赖的是叶子/中层容器照收 ROLL_OUT，本测试同场景钉死）。
 *
 * 牧场同形缺陷核对（issue 验收第 2 条「牧场侧核对有没有同形缺陷（合成
 * ROLL_OUT 触发 Cursor.useSystem(true)），有就同单修」）：有——真实
 * RollCollection 构造即注册 ROLL_OVER/ROLL_OUT（// legacy/decompiled/
 * Master2_v_142/scripts/mc/view/farm/RollCollection.as:44），onRollOut
 * 调 Cursor.useSystem(true)（同文件 :170-172），Cursor.useSystem 在
 * ViewControl 总线上派 USE_TYPE "system"（// 同目录 scripts/mc/view/main/
 * cursor/Cursor.as:28-40）——牧场光标剪辑同被切走，根因同形，issue 指定
 * 同单修。牧场侧断言面＝USE_TYPE "system" 不出现（观察通道即原版事件本身，
 * 零侵入）。
 *
 * eval 舞台替身（本文件的测试基建，首个消费者——仓内此前无真实 Stage 的
 * wiring 先例，HelpGuideWiringTest 的「openfl 实例当纯数据用」不需要事件
 * 派发链）：`Type.createEmptyInstance(Stage)` 拿**真 Stage 类布局**的实例、
 * 按 openfl 9.5.2 构造链（EventDispatcher→DisplayObject→InteractiveObject→
 * DisplayObjectContainer→Stage，逐层 new() 体的字段初始化）手工补字段。
 * 为什么不能用 Sprite 冒充：eval 对象是固定类布局的记录，Sprite 实例没有
 * Stage 专有字段槽——wiring 链路上 CursorLayer.setCurrentCursor 读
 * `mouseX` → DisplayObject.get_mouseX 读 `stage.__mouseX`（openfl 9.5.2
 * DisplayObject.hx:2212-2218），Sprite 冒充的 stage 在此以 VM 级
 * Invalid_argument(index out of bounds) 崩死且 try/catch 拦不住（eval 的
 * 数组越界不是 Haxe 异常）。为什么不能用真构造：`new Stage(window, color)`
 * 的 window 是 lime.ui.Window，eval 里建不出。inject 清单取舍：只补事件
 * 派发/显示树/本测试路径读到的字段；渲染专有（__drawableType 等 openfl
 * 内部 enum 不可注入）与 window 耦合字段不补——补不到的崩溃在探针期已
 * 逐个排完（2026-12-23 eval 探针：addChild/ADDED_TO_STAGE/捕获-冒泡序/
 * at-target roll 语义/setCursor 全链全绿）。
 * 事件语义保真面（探针实证，非假设）：捕获→at-target→冒泡次序正确；
 * 非冒泡事件 dispatch 在叶子上时祖先只见捕获位监听（openfl roll 语义——
 * 合成派发逐层各发一发的设计正为此存，TouchInput.hx:635-660 头注）；
 * ADDED/ADDED_TO_STAGE 在挂树时正常触发（BaseLayer.init 的注册通道）。
 *
 * 计数替身 RecordingCursor：eval 的 openfl MovieClip 无资产时间轴
 * （totalFrames 恒 1，gotoAndPlay(2) 是 no-op），「已进入动作段」的观察
 * 通道是覆写记录 gotoAndPlay 调用——断言行是「gotoAndPlay(2) 被调用」
 * 而非帧号推进（帧序列推进归 CI 时间轴比对，单测纪律不碰）。RecordingCursor
 * 经 ctrl.register(Consts.CURSOR_STYLE_HOE, ...) 注册替换真 CursorHoe——
 * 真身属 swf 素材符号（eval 无库不可实例化），register 通道即原版注册表
 * 本身（CursorControl.as:45-52），零侵入。
 *
 * 时钟纪律：接线级测试不喂合成帧号/时钟（那是模型单测的纪律，见
 * TouchCursorFixedWindowTest）——本测试只驱动事件序列「按下 → 抬起 →
 * CLICK」，wiring 内部读 As3.getTimer() 真时钟无碍：tap 全程毫秒级，
 * 手势模型长按判定（500ms）与瞬显超时（秒级）都不会在断言前到期，
 * 无 sleep 无等待。
 *
 * 归 implement 不进本测试的面：FarmLayer 排除的具体实现选型（synthRoll
 * 类型过滤/捕获位拦截等——issue 允许「能找到更小的修法也行」，本测试只
 * 钉行为面）、html5/桌面不变（目标闸归 install，CI web 冒烟负责）、
 * 工具栏/背包高亮接线、固定窗心跳的 tick 语义（模型单测覆盖）。
 */
class TouchInputWiringTest {
	public function new() {}

	// —— eval 舞台替身基建（出处与取舍见类头注「eval 舞台替身」节）——

	// 真 Stage 类布局 + 逐层构造体字段补齐。返回类型即 Stage——wiring 构造
	// 形参（TouchInputRuntime.new(stage:Stage, app)）与业务代码的 stage
	// 读取都拿真型，无 cast 伪装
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

	// 农场接线夹具：真实 FarmLayer + 真实 CursorLayer（issue 验收原文指定）
	// 挂在替身 stage 下，FarmApplication/FarmStage 空实例注入最小私有面
	//（m_dispatcher/_view/m_cursorCtrl/m_layers——wiring 的读取通道
	// farmView/cursorCtrl/getLayerByName 由此闭合）。叶子场景树
	// stage→farmLayer→mid→leaf：命中链必经 FarmLayer（缺陷链成立的前提，
	// 缺了它本测试验不出根因 1）
	private static function buildFarmRig():FarmRig {
		// lime Application 实例化只为 Mouse.hide/show 的 Application.current
		// 非空（CursorLayer.setCurrentCursor 首行即 Mouse.hide()，openfl ui
		// Mouse 经 lime window 存取——eval 无真 window，但 current 非空即
		// 越过空引用崩溃点，副作用为零）
		var limeApp = new lime.app.Application();
		var stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		var ctrl = new CursorControl(app);
		Reflect.setField(farmStage, "m_cursorCtrl", ctrl);
		var layersArr = new Array<Dynamic>();
		Reflect.setField(farmStage, "m_layers", layersArr);
		// Application._view 是 view 属性的 backing field（com/qzone/qfa/
		// control/Application.hx:48-60 get_view/set_view）；farmView getter
		// 以 Std.isOfType(this.view, FarmStage) 判定（FarmApplication.hx:877-881）
		Reflect.setField(app, "_view", farmStage);
		var farmLayer = new FarmLayer(app);
		var cursorLayer = new CursorLayer(ctrl);
		stage.addChild(farmLayer);
		stage.addChild(cursorLayer);
		// wiring 的 applyFarmCursorVisible 经 getLayerByName(Consts.LAYER_CURSOR)
		// 找层（FarmStage.hx getLayerByName 遍历 m_layers）——层不入表则拨动
		// 无处可落，缺陷的可见性面验不出
		layersArr.push(cursorLayer);
		var mid = new Sprite();
		farmLayer.addChild(mid);
		var leaf = new Sprite();
		mid.addChild(leaf);
		return {
			stage: stage,
			app: app,
			ctrl: ctrl,
			farmLayer: farmLayer,
			cursorLayer: cursorLayer,
			mid: mid,
			leaf: leaf
		};
	}

	// 在叶子上顺序派发原版事件形态的三连（按下 → 抬起 → CLICK，issue 验收
	// 原文序）。bubbles=true 对齐 lime 合成链形态（原生触摸/鼠标事件冒泡到
	// stage——stage 捕获/非捕获位监听是 wiring 的全部接线点，不冒泡则根本
	// 到不了）；localX/Y 缺省 0 无碍——断言不看坐标，手势容差在零位移下
	// 不触发移出分支
	private static function tapLeaf(leaf:Sprite):Void {
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		leaf.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
	}

	// —— 农场侧：issue #321 验收原文的接线级测试 ——

	// 验收主测试（issue 原文逐字对应）：真实 FarmLayer + CursorLayer 走
	// 「按下 → 抬起 → CLICK」，断言 CLICK 之后剪辑 visible == true 且已
	// 进入动作段。write-tests 阶段对 not-implemented stub 红；对「接线已
	// 提取但合成 ROLL_OUT 仍派给 FarmLayer」的半途实现也红（2026-12-23
	// eval 探针实证该形态产出 clip.visible=false/playCalls 空/switchLog
	// 含 "system"——恰是 issue 缺陷链机器面，修复形态同探针全绿）
	public function test_farm_tap_click_leaves_cursor_clip_visible_and_in_action_segment() {
		var rig = buildFarmRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		// SWITCH_CURSOR 观察账：useSystemCursor(true) 的事件面（"system"＝藏
		// 剪辑）——正常 tap 不该产生它；ROLL_OVER 合成产生的 "customize"
		//（FarmLayer.onRollOver → useSystemCursor(false)，FarmLayer.as:210-212
		// 支）是桌面悬停语义原样保留面，不判
		var switchLog:Array<String> = [];
		rig.app.addEventListener(CursorEvent.SWITCH_CURSOR, function(e:CursorEvent) {
			switchLog.push(e.cursorName);
		});
		rig.ctrl.register(Consts.CURSOR_STYLE_HOE, RecordingCursor);
		// 光标选定在 wiring 挂载之后——生产序（startup install 在前、用户选
		// 工具在后）；onSetCursor 经 SET_CURSOR 事件真链实例化剪辑挂层
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_HOE, "");
		var clip:RecordingCursor = cast rig.cursorLayer.getChildAt(0);
		tapLeaf(rig.leaf);
		// 断言行逐条出处（// issue #321 验收原文行 + 缺陷链环节出处见类头注）：
		Assert.isTrue(clip.visible, "CLICK 之后光标剪辑 visible == true（issue 验收原文；缺陷链末端 FarmLayer.onRollOut→useSystemCursor(true) 把它藏掉）");
		Assert.equals(1, clip.playCalls.length, "gotoAndPlay 恰被调一次（stageClick 一发 CLICK 一次驱动，CursorLayer.as:106-121）");
		Assert.equals(2, clip.playCalls[0], "已进入动作段＝gotoAndPlay(2)（issue 验收原文「已进入动作段」的机器面——动作段从第 2 帧起，CursorLayer.as 原文行）");
		Assert.isTrue(rig.cursorLayer.visible, "光标层在动作瞬显窗口内可见（#291 动作瞬显：CLICK 到达 stage 非捕获位触发器拨层可见——缺陷修复后剪辑可见层不可见仍是「看不见」）");
		Assert.isFalse(switchLog.indexOf("system") >= 0, "tap 全程不出现 SWITCH_CURSOR \"system\"（＝useSystemCursor(true) 未被触发——FarmLayer 未收到合成 ROLL_OUT 的事件面证据）");
	}

	// #231「Tip 不残留」不回退的回归钉（issue 原文「其余命中链对象仍须照收
	// （#231 的『Tip 不残留』不能回退）」）：修复只许截掉 FarmLayer 那一层，
	// 叶子与中层容器照收合成 ROLL_OUT——收不到则 Tip 随抬起残留（#231 的
	// 修复机制即靠它们收 ROLL_OUT 收尾）。同场景独立用例：与主测试同驱动
	// 序列，断言面不同（事件到达账）
	public function test_farm_tap_rollout_still_reaches_leaf_and_mid_chain_objects() {
		var rig = buildFarmRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		rig.ctrl.register(Consts.CURSOR_STYLE_HOE, RecordingCursor);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_HOE, "");
		var rollLog:Array<String> = [];
		rig.leaf.addEventListener(MouseEvent.ROLL_OUT, function(e) rollLog.push("leaf"));
		rig.mid.addEventListener(MouseEvent.ROLL_OUT, function(e) rollLog.push("mid"));
		tapLeaf(rig.leaf);
		Assert.isTrue(rollLog.indexOf("leaf") >= 0, "合成 ROLL_OUT 照达叶子（#231 不回退——Tip 宿主层/叶子的收尾通道，issue 原文「其余命中链对象仍须照收」）");
		Assert.isTrue(rollLog.indexOf("mid") >= 0, "合成 ROLL_OUT 照达中层容器（同上）");
	}

	// —— 牧场侧：同形缺陷核对（issue 验收第 2 条，有就同单修）——

	// 牧场命中链上的真实 RollCollection：tap 后 ViewControl 总线上不得出现
	// USE_TYPE "system"（＝Cursor.useSystem(true) 未被合成 ROLL_OUT 触发，
	// 出处链见类头注牧场节）。牧场场景树独立于农场层挂 stage（生产同构：
	// 农场/牧场场景同 stage 不同时在场，wiring 单实例共存）；农场层不挂本
	// 场景的命中链——牧场景里点地不经过 FarmLayer，缺陷面只在 RollCollection
	public function test_pasture_tap_rollout_does_not_switch_cursor_to_system() {
		var rig = buildFarmRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		// 牧场场景树：stage→rollCollection→mid→leaf（roll 是真实
		// RollCollection——构造即注册 ROLL_OUT 监听，RollCollection.as:44）
		var roll = new RollCollection();
		rig.stage.addChild(roll);
		var mid = new Sprite();
		roll.addChild(mid);
		var leaf = new Sprite();
		mid.addChild(leaf);
		var useTypeLog:Array<String> = [];
		ViewControl.getInstance().addEventListener(mc.events.CursorEvent.USE_TYPE, function(e:mc.events.CursorEvent) {
			useTypeLog.push(e.cursorName);
		});
		var rollLog:Array<String> = [];
		leaf.addEventListener(MouseEvent.ROLL_OUT, function(e) rollLog.push("leaf"));
		mid.addEventListener(MouseEvent.ROLL_OUT, function(e) rollLog.push("mid"));
		tapLeaf(leaf);
		Assert.isFalse(useTypeLog.indexOf("system") >= 0, "牧场 tap 全程不出现 USE_TYPE \"system\"（＝Cursor.useSystem(true) 未被触发——RollCollection 未收到合成 ROLL_OUT，同形缺陷同单修的行为面）");
		Assert.isTrue(rollLog.indexOf("leaf") >= 0, "合成 ROLL_OUT 照达叶子（#231 同款不回退钉，牧场侧同判）");
		Assert.isTrue(rollLog.indexOf("mid") >= 0, "合成 ROLL_OUT 照达中层容器（同上）");
	}
}

// 农场接线夹具的匿名结构（buildFarmRig 返回形；逐字段用途见该方法内注）
typedef FarmRig = {
	stage:Stage,
	app:FarmApplication,
	ctrl:CursorControl,
	farmLayer:FarmLayer,
	cursorLayer:CursorLayer,
	mid:Sprite,
	leaf:Sprite
}

// eval 计数替身（出处与选型理由见类头注「计数替身」节）：eval 的 openfl
// MovieClip 无资产时间轴，「已进入动作段」以 gotoAndPlay 调用记录为观察
// 通道。覆写签名对齐 openfl 9.5.2 MovieClip.gotoAndPlay(frame:Any,
// scene:String = null)；super 不调——无时间轴可驱动，调了也是 no-op
class RecordingCursor extends MovieClip {
	public var playCalls:Array<Dynamic> = [];

	public function new() {
		super();
	}

	override public function gotoAndPlay(frame:Any, scene:String = null):Void {
		playCalls.push(frame);
	}
}
