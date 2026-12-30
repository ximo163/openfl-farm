package shim;

import common.view.cursor.CursorControl;
import module.FarmApplication;
import module.FarmStage;
import openfl.display.DisplayObject;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.EventDispatcher;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * TouchInput 固定窗**注册值**契约（// issue #452 现象 2：播种时种子图消失
 * 得慢）。write-tests 阶段立契约，红/绿分布见文末。
 *
 * #321 立农场固定窗时取值 600（issue 原文「时长沿用牧场的 600ms」，
 * TouchInput.hx 类头「#321 实现参数登记」节）；#452 现象 2 把农场侧收紧
 * 到 250：种子光标（CursorCropSeed 内层是静态 Sprite 无动作段、外层恒 1
 * 帧）点地后闪显 600ms 太拖沓（≈14 帧 @24fps，所有者真机反馈「种子图
 * 消失得慢」）；收紧到 250（≈6 帧）——「点中了闪一下」仍然成立（与人类
 * 可辨闪光下限拉开距离），又不拖沓。牧场 PASTURE_NO_SEGMENT_WINDOW_MS
 * 不动（#292 推导未变：对齐牧场最长真实动作段 CursorClearBB ≈625ms 的
 * 量级）。
 *
 * **行为面不在此钉**：固定窗的收层规则（帧从未离 1 → 固定窗到期收、
 * 播完优先于固定窗、超时不抢窗、frame==0 中性、重 CLICK 帧迹归零）由
 * TouchCursorFixedWindowTest 以注入值钉死（// issue #452「这条既有测试已
 * 覆盖，不用重写——它用的是注入值不钉注册值」）；「有动作段的光标照旧
 * 播完收层」同归该文件（TOOL 族四个动作段用例，注入值下不变）。本文件
 * 只钉两件事：
 * 1. **注册值本体**（改动的落点在 TouchInput.hx 的注册常量）：农场 250
 *    （// issue #452 原文「FARM_NO_SEGMENT_WINDOW_MS 600 → 250」）、牧场
 *    600 不变、倒挂保证（TouchInput.hx 类头注册节「注册值保证之」——
 *    模型契约「超时不抢固定窗」只在 window<=timeout 下有行为意义，
 *    test/shim/TouchCursorFixedWindowTest.hx 类头同款要求）；
 * 2. **接线**（TouchInputRuntime.hx:302-303 直接引用注册常量构造两反馈
 *    模型）：钉住防「改常量 + 接线面另写死数值」的半吊子修法（模型构造
 *    收到什么值才是行为值——纯逻辑时钟不读真时间，这是注册值能进单测
 *    的最强接线面）。
 *
 * 期望值出处：
 * - 250：// issue #452（农场固定窗 600 → 250）；
 * - 600（牧场窗）/2000（两侧超时上限）：TouchInput.hx:368/:364/:360 现行
 *   注册值（#292/#291 推导，不受 #452 牵连）；
 * - 倒挂：TouchInput.hx 类头 :332-335 注册节原文。
 *
 * 红/绿纪律：
 * - 红（现状必红）：农场窗注册值 250（现状 600）与农场模型接线 250
 *  （现状喂 600）——现象 2 的修复面；
 * - 恒绿回归钉（修复前后都必须绿）：牧场 600 不变、两侧倒挂保证、两侧
 *   超时上限接线与牧场窗接线——#452 不牵连的面。
 *
 * eval 基建：makeStage/makeRig 照搬 TouchGlowCacheHiResTest（真 Stage 类
 * 布局空实例 + 逐层构造体字段补齐——Sprite 冒充会在 mouseX 读 __mouseX
 * 处 VM 级崩死）；m_cursorFeedback/m_pastureFeedback 是私有字段，
 * @:privateAccess 观察面（TouchGlowCacheHiResTest 直推 __children 同款
 * 先例）。
 */
class TouchCursorFixedWindowRegisteredTest {
	public function new() {}

	// —— 注册值本体（红面 = 现象 2 修复点）——

	// // issue #452 原文「FARM_NO_SEGMENT_WINDOW_MS 600 → 250」——
	// 现状红（注册值 600）
	public function test_farm_no_segment_window_registered_value_is_250() {
		Assert.equals(250, TouchInput.FARM_NO_SEGMENT_WINDOW_MS,
			"农场固定窗注册值 250（// issue #452：种子图 250ms ≈6 帧 @24fps 即收，不再拖沓 600ms ≈14 帧）");
	}

	// 恒绿钉：牧场注册值不动（issue 原文「PASTURE_NO_SEGMENT_WINDOW_MS
	// 不动」——#292 推导未变，TouchInput.hx:368）
	public function test_pasture_no_segment_window_registered_value_stays_600() {
		Assert.equals(600, TouchInput.PASTURE_NO_SEGMENT_WINDOW_MS, "牧场固定窗注册值不变（#292 原值——对齐 CursorClearBB ≈625ms 量级）");
	}

	// 倒挂保证（TouchInput.hx 类头注册节：模型契约「超时不抢固定窗」只在
	// window<=timeout 下有行为意义，注册值保证之）——250/600 两值下都须
	// 成立，钉住防未来调值破坏契约前提。恒绿面
	public function test_farm_window_registered_below_flash_timeout() {
		Assert.isTrue(TouchInput.FARM_NO_SEGMENT_WINDOW_MS < TouchInput.FLASH_TIMEOUT_MS,
			"倒挂保证：农场 window（" + TouchInput.FARM_NO_SEGMENT_WINDOW_MS + "）< timeout（" + TouchInput.FLASH_TIMEOUT_MS + "）——「超时不抢固定窗」的契约前提");
	}

	// 牧场同款倒挂保证不因 #452 受牵连（恒绿面）
	public function test_pasture_window_registered_below_pasture_timeout() {
		Assert.isTrue(TouchInput.PASTURE_NO_SEGMENT_WINDOW_MS < TouchInput.PASTURE_FLASH_TIMEOUT_MS,
			"倒挂保证：牧场 window（" + TouchInput.PASTURE_NO_SEGMENT_WINDOW_MS + "）< timeout（" + TouchInput.PASTURE_FLASH_TIMEOUT_MS + "）");
	}

	// —— 接线（模型构造收到的值才是行为值）——

	// TouchInputRuntime.hx:302-303 直接引用注册常量构造两反馈模型——钉住
	// 防半吊子修法（改常量 + 接线面写死数值，或两侧值接反）。农场窗接线
	// 现状红（喂 600）；其余三项恒绿（#291/#292 不受 #452 牵连）
	public function test_runtime_feeds_registered_windows_into_feedback_models() {
		var rig = makeRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		Assert.equals(250, @:privateAccess runtime.m_cursorFeedback.m_noSegmentWindowMs,
			"农场反馈模型收到注册值 250（TouchInputRuntime.hx:302 接 FARM_NO_SEGMENT_WINDOW_MS）");
		Assert.equals(2000, @:privateAccess runtime.m_cursorFeedback.m_flashTimeoutMs,
			"农场超时上限仍接 FLASH_TIMEOUT_MS（#291 不动）");
		Assert.equals(600, @:privateAccess runtime.m_pastureFeedback.m_noSegmentWindowMs,
			"牧场反馈模型收到注册值 600（TouchInputRuntime.hx:303 接 PASTURE_NO_SEGMENT_WINDOW_MS，#292 不动）");
		Assert.equals(2000, @:privateAccess runtime.m_pastureFeedback.m_flashTimeoutMs,
			"牧场超时上限仍接 PASTURE_FLASH_TIMEOUT_MS");
	}

	// —— eval 基建（TouchGlowCacheHiResTest 同款配方）——

	// 最小农场壳：runtime 构造走 applyCursorLayers 首扫（attachCursorFeedback
	// 读 farmView.cursorCtrl.getMsgCenter()——m_dispatcher 派发面）、
	// 空舞台扫不到任何件、两 highlight 早退；私有字段 @:privateAccess 观察
	private static function makeRig():{stage:Stage, app:FarmApplication} {
		var stage:Stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		Reflect.setField(farmStage, "m_cursorCtrl", new CursorControl(app));
		Reflect.setField(farmStage, "m_layers", new Array<Dynamic>());
		Reflect.setField(app, "_view", farmStage);
		return {stage: stage, app: app};
	}

	// 真 Stage 类布局空实例 + 逐层构造体字段补齐——TouchGlowCacheHiResTest.
	// makeStage 同款（该文件类头注：Sprite 冒充会在 mouseX 读 __mouseX 处
	// VM 级崩死，真构造 eval 建不出 window）
	private static function makeStage():Stage {
		var stage:Stage = Type.createEmptyInstance(Stage);
		// DisplayObject 层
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
		// InteractiveObject 层
		Reflect.setField(stage, "doubleClickEnabled", false);
		Reflect.setField(stage, "mouseEnabled", true);
		Reflect.setField(stage, "needsSoftKeyboard", false);
		Reflect.setField(stage, "__tabEnabled", null);
		Reflect.setField(stage, "__tabIndex", -1);
		// DisplayObjectContainer 层
		Reflect.setField(stage, "mouseChildren", true);
		Reflect.setField(stage, "__tabChildren", true);
		Reflect.setField(stage, "__children", new Array<DisplayObject>());
		Reflect.setField(stage, "__removedChildren", new openfl.Vector<DisplayObject>());
		// Stage 层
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
		// Stage.__dispatchEvent 进门就读它（FakeStage 类头同注）
		Reflect.setField(stage, "__uncaughtErrorEvents", Type.createEmptyInstance(openfl.events.UncaughtErrorEvents));
		return stage;
	}
}
