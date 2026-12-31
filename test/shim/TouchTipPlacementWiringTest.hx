package shim;

import common.Consts;
import common.view.tip.CropInfoTip;
import common.view.tip.DiyMouseTip;
import common.view.tip.LandInfoTip;
import common.view.tip.MouseTip;
import common.view.tip.TipControl;
import framework.layers.FarmLayer;
import framework.layers.TipLayer;
import module.FarmApplication;
import module.FarmStage;
import module.mainScene.farmLand.widgets.LandItemRender;
import module.messages.widgets.HistoryItemTip;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import support.MaterialFakes;
import utest.Assert;

/**
 * shim.TouchTipPlacement 摆放改写的**接线级契约**（// issue #462 测试节
 * 原文「接线：长按出现提示时，第一次可见的位置就是新位置；移动后仍符合
 * 规则；抬起后再次长按别的目标，位置重新计算。LandInfoTip 的位置不变」）。
 * write-tests 阶段对 throw stub / 无改写接线失败（红面分解见尾注）。
 *
 * 需求源：spec/interaction-map.json hover-tip 条（approved:true，所有者
 * 2026-12-29 修订）「长按调出、跟随手指的 Tip 显示在手指左上方……任何情
 * 况都不放在手指右下方（会被手挡住）」+ // issue #462 实现方向「在
 * TipLayer 写完位置之后、同帧渲染之前改写 tip 的 x/y（入口自选，如
 * EXIT_FRAME——PopUpShadowPadRuntime.install 先例）；位置计算提成纯函数
 * （入参：手指位置、提示宽高、舞台宽高；出参：左上角坐标）；首次可见位置
 * 不能闪一帧旧位置」「只管跟随手指的提示：MouseTip、CropInfoTip、
 * DiyMouseTip、HistoryItemTip 这一族……LandInfoTip 的位置不变」。
 *
 * —— 被测链的组成（哪些是真件、为什么是）——
 * 替身 stage 上真实 TouchInputRuntime + 真实 FarmLayer + 真实 TipLayer
 * + 真派发 msgCenter（DispatchMsgCenter）+ 真 TipControl（注册表逐字照
 * FarmStage.hx:128-132 五名注册的生产形态）+ MaterialFakes 假域下的真
 * MouseTip/LandInfoTip。事件链逐环节：
 *  1. 长按链全真驱动：按下 → 锻造合成钟（见「时钟纪律」节）到 500ms
 *     到点 → 心跳 tick → SynthOver → pump 的 synthRoll/synthMouse 全
 *     真派发（TouchInputRuntime.hx:762-799）；
 *  2. 商店替身叶上的 ROLL_OVER/ROLL_OUT 替身监听 = 商店翻译后的出 Tip
 *     监听形态（spec hover-tip 条 sites=208 的监听形态——替身只保留
 *     「ROLL_OVER → TipControl.show / ROLL_OUT → hide」事件面，商店窗件
 *     本体与数据载荷不复制——监听不在被测面，它只是链的触发器）；
 *  3. ctrl.show → TipEvent.TIP_SHOW **真派发**（FakeMsgCenter 只记账不
 *     派发，本测试必须真到达才成链——DispatchMsgCenter 是 test root 的
 *     真派发 IMsgCenter 替身，派发语义 = openfl 同步按注册序逐个调）；
 *  4. TipLayer.onTipShow 暂存 + 300ms Timer（eval 静默，见「时钟纪律」节）
 *     → 测试直调 onTimer——提示装载、data/tX/tY/mX/mY 写点全真
 *     （TipLayer.as:126-146：mX = mouseX/mY = mouseY 的桌面定位写）；
 *  5. 帧钩子两入口覆盖：ENTER_FRAME/EXIT_FRAME 各派一发（「入口自选」
 *     是 implement 自决面——两入口生产上都在同帧渲染之前，断言的是帧末
 *     落点 = 首次可见位）。
 *
 * rig 基建出处：makeStage 逐字复制自 test/shim/TouchInputWiringTest.hx
 * （append-only 纪律不抽共享基类——两文件的注入清单必须同源演化；探针
 * 实证语义见该文件类头「eval 舞台替身」节）。本 rig 增量件：stageWidth/
 * stageHeight 注入（openfl 9.5.2 Stage.hx 的 (default, null):Int 裸字段，
 * 2026-12-31 eval 探针实证可写：MouseTip.set_mX 的舞台钳位与摆放纯函数的
 * 舞台输入都读它）、替身 stage 的 __mouseX/__mouseY 随触点同步（lime
 * 触摸 → 鼠标合成链的 rig 等价面：触点即虚拟指针位——TipLayer.onTimer
 * 读 layer.mouseX/mouseY 定位（DisplayObject.get_mouseX 读
 * stage.__mouseX，DisplayObject.hx:2212-2218），探针实证替身可注入）。
 * 定位叶 stageX 保真（探针实证：x=512/y=300 的叶子派发 localX/Y=0 的
 * 事件，stageX/stageY 恰为 512/300）。
 *
 * —— 时钟纪律（合成钟锻造，不 sleep）——
 * 长按 500ms 到点需要时钟推进，wiring 内部读 As3.getTimer() 真时钟
 * （eval 上是 haxe.Timer.stamp 差值，As3.hx:524-537）——测试经
 * @:access(shim.As3) 直写私有静态 timerBase 锻造合成钟（timerBase =
 * stamp − ms/1000 即 getTimer() 报 ms）：按下在 t≈0、心跳在 t=600（≥
 * LONG_PRESS_MS=500，// spec「约 500ms」），毫秒级确定性，无 sleep 无
 * 真实时间依赖。每测试开头归位 NaN（伪造泄漏幂等收口——stub 阶段断
 * 言/异常中断跳过结尾归位时，下一测试的开头归位保证互不沾）。地块轻
 * 点链不需要锻造——#440 常显支无到点判定（TouchGestureModel.hx 类头
 * 「#440 常显支」节），tap 全程毫秒级真时钟无妨（TouchInputWiringTest
 * 类头时钟纪律同款）。300ms Timer 在 eval 上构造/start 安全但永不触发
 * （haxe.Timer 无事件循环，2026-12-31 探针实证），延时显示面由直调
 * onTimer 接管（TipLayerTest 类头同款接管先例：直调私有方法钉住被测面，
 * 延时本身归 CI 时间轴比对）。
 *
 * —— 观察通道的选型 ——
 * 断言对象是 TipLayer.m_tip 的 displayObject（@:access 直读——提示本体
 * 即 layer 子件）的 x/y/width/height。摆放严格位＝摆放纯函数输出
 * （TouchTipPlacement.place 以**测量到的**提示宽高喂入——eval 的
 * TextField 量宽退化（4px，探针实证）但确定非 NaN，宽高是 rig 事实不是
 * 期望出处；宽度写入空 MovieClip 是 eval no-op 桌面公式不展开，不影响
 * 对拍——接线消费同一函数同一输入，逐位相等成立）。约束断言（下边 ≤
 * fy − 45 / 右边 ≤ fx）先行——stub 阶段的红落在它们上（旧摆位 y = mY
 * + 20 在手指下方，// legacy MouseTip.as set_mY :69-88），严格位断言
 * 随后（stub 阶段 place 即抛 not implemented，红面双重成立）。
 * LandInfoTip 用例在 stub 阶段平凡绿（无改写接线时无人动它）——它是
 * 稳定性契约不是红面：implement 一旦把改写面扩出跟随族即红。套件整体
 * 在 stub 阶段红由其余用例承担。
 *
 * 归 implement 不进本测试的面：帧钩子的具体入口（两入口覆盖——本测试
 * 不钉哪个）、摆放改写如何发现提示/判定跟随族（issue 未给机制话，行为
 * 面已钉）、提示宽高在真机上的真实量值（eval 退化不影响对拍）、html5/
 * 桌面不变（目标闸归 TouchInput.install，CI web 冒烟）、牧场族 scope、
 * 画面渲染像素级保真（CI 场景比对/真机）。
 */
@:access(framework.layers.TipLayer)
@:access(shim.As3)
class TouchTipPlacementWiringTest {
	public function new() {}

	// 长按出现提示：第一次可见的位置就是新位置（// issue #462 测试节
	// 原文）。fx=512/fy=300 全余裕（舞台 1024×600、eval 提示宽退化小）：
	// 桌面旧摆位 y = mY + 20 = 320——手指右下方（// legacy MouseTip.as
	// set_mY :69-88），恰是本 issue 修掉的摆位；新规则 pin 左上
	public function test_long_press_tip_first_visible_position_is_above_left_of_finger() {
		freeClock();
		MaterialFakes.install();
		var rig = buildTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		longPressShow(rig, rig.leafA, 512, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "长按 500ms 到点提示已装载（// issue #462 接线链前提——spec hover-tip 长按链）");
		if (tip == null) {
			freeClock();
			MaterialFakes.reset();
			return;
		}
		Assert.isTrue(tip.y + tip.height <= 300 - 45,
			"下边在手指上方至少 45（bottom=" + (tip.y + tip.height) + " ≤ 255，// spec「下边在手指上方至少 45 个逻辑单位」）");
		Assert.isTrue(tip.x + tip.width <= 512,
			"右边不超过手指位置（right=" + (tip.x + tip.width) + " ≤ 512，// spec「右边不超过手指位置」）");
		var pos = TouchTipPlacement.place(512, 300, tip.width, tip.height, 1024, 600);
		Assert.equals(pos.x, tip.x,
			"首次可见 x ＝ 摆放纯函数输出（// issue #462「第一次可见的位置就是新位置」+「位置计算提成纯函数」）");
		Assert.equals(pos.y, tip.y, "首次可见 y ＝ 摆放纯函数输出（同上）");
		freeClock();
		MaterialFakes.reset();
	}

	// 移动时跟随（同样的规则）（// spec 修订条原文「移动时跟随（同样的
	// 规则）」+ // issue #462 测试节「移动后仍符合规则」）。移动幅度
	// √(8²+5²) ≈ 9.4 < TOLERANCE_PX=12（// TouchInput.hx 注册值）——
	// 容差窗内手势保持 HOVER（TouchGestureModel.hx 类头：HOVER 下移出容差
	// 才隐藏提示），跟随域即容差窗内；移动后 stageMove 的桌面写（mX/mY =
	// stageX/stageY）先落旧摆位，帧钩子改写回新规则——断言的是帧末落点
	public function test_tip_follows_move_within_tolerance_with_same_rules() {
		freeClock();
		MaterialFakes.install();
		var rig = buildTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		longPressShow(rig, rig.leafA, 512, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "长按后提示已装载（跟随链前提）");
		if (tip == null) {
			freeClock();
			MaterialFakes.reset();
			return;
		}
		var beforeX:Float = tip.x;
		var beforeY:Float = tip.y;
		// 容差内移动：叶子驻 (512,300)，触点挪到 (520,305)——事件 localX/
		// localY 携位移量（stageX = 512+8 = 520、stageY = 305）
		moveVirtualPointer(rig, 520, 305);
		rig.leafA.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, 8, 5));
		pumpFramePair(rig);
		Assert.isTrue(tip.x != beforeX && tip.y != beforeY,
			"移动后提示跟着动（(" + beforeX + "," + beforeY + ") → (" + tip.x + "," + tip.y + ")，// spec「手指移动时提示跟着移动」）");
		Assert.isTrue(tip.y + tip.height <= 305 - 45,
			"移动后下边仍在新触点上方 45（bottom=" + (tip.y + tip.height) + " ≤ 260，// issue #462「移动后仍符合规则」）");
		var pos = TouchTipPlacement.place(520, 305, tip.width, tip.height, 1024, 600);
		Assert.equals(pos.x, tip.x, "移动后 x ＝ 摆放纯函数对新触点的输出");
		Assert.equals(pos.y, tip.y, "移动后 y ＝ 摆放纯函数对新触点的输出");
		freeClock();
		MaterialFakes.reset();
	}

	// 抬起后再次长按别的目标，位置重新计算（// issue #462 测试节原文）：
	// 抬起收尾（// spec hover-tip「抬起或手指移出目标 → 合成 ROLL_OUT/
	// MOUSE_OUT（隐藏 Tip）」）→ 提示移除 → 换一颗种子（leafB）长按 →
	// TipLayer 实例缓存复用同一 MouseTip（生产形态，TipLayer.as:72-88 按
	// 名缓存），摆放按新触点重算
	public function test_after_release_long_pressing_another_target_recomputes() {
		freeClock();
		MaterialFakes.install();
		var rig = buildTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		longPressShow(rig, rig.leafA, 512, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "第一次长按提示已装载");
		if (tip == null) {
			freeClock();
			MaterialFakes.reset();
			return;
		}
		var firstX:Float = tip.x;
		var firstY:Float = tip.y;
		// 抬起 → HOVER 态 SynthOut → 替身 ROLL_OUT → ctrl.hide → TIP_HIDE
		// → 提示移除；配对 CLICK 被吞（// spec「长按不能同时触发 CLICK」，
		// 派发对齐 lime 合成链 UP→CLICK 的生产形态）
		touchUpAt(rig.leafA, rig, 512, 300);
		rig.leafA.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		Assert.isTrue(rig.tipLayer.m_tip == null, "抬起后提示已收起（TIP_HIDE 移除，// spec hover-tip 修订条「隐藏 Tip」）");
		longPressShow(rig, rig.leafB, 700, 250);
		var tip2 = tipObject(rig);
		Assert.notNull(tip2, "换目标长按提示再次装载");
		if (tip2 == null) {
			freeClock();
			MaterialFakes.reset();
			return;
		}
		Assert.isTrue(tip2.x != firstX && tip2.y != firstY,
			"位置按新触点重新计算（(" + firstX + "," + firstY + ") → (" + tip2.x + "," + tip2.y + ")，// issue #462「位置重新计算」）");
		var pos = TouchTipPlacement.place(700, 250, tip2.width, tip2.height, 1024, 600);
		Assert.equals(pos.x, tip2.x, "重算后 x ＝ 摆放纯函数对新触点的输出");
		Assert.equals(pos.y, tip2.y, "重算后 y ＝ 摆放纯函数对新触点的输出");
		freeClock();
		MaterialFakes.reset();
	}

	// LandInfoTip 的位置不变（// issue #462 测试节原文+「LandInfoTip 已是
	// 左上摆放（mX-60/mY-120）且是轻点常显，保持不变」）：#440 轻点常显链
	// （spec hover-detect 修订条「轻点地块即合成 over 调出详情，抬起后不
	// 消失」）调出详情后帧钩子两入口照走——位置恒 (mX−60, mY−120)。本
	// 用例在 stub 阶段平凡绿（无改写接线时无人动它）——稳定性契约，类头
	// 「观察通道的选型」节已登记
	public function test_land_info_tip_position_unchanged() {
		freeClock();
		MaterialFakes.install();
		var rig = buildTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		// 轻点作物叶子：DOWN/UP 毫秒级真时钟（常显支无到点判定——
		// TouchGestureModel.hx 类头「#440 常显支」节），CLICK 照常放行
		touchDownAt(rig.cropLeaf, rig, 640, 400);
		touchUpAt(rig.cropLeaf, rig, 640, 400);
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		rig.tipLayer.onTimer(new TimerEvent(TimerEvent.TIMER));
		pumpFramePair(rig);
		var tip = tipObject(rig);
		Assert.notNull(tip, "轻点地块详情已装载（#440 常显链前提）");
		if (tip == null) {
			freeClock();
			MaterialFakes.reset();
			return;
		}
		Assert.equals(640 - 60, tip.x,
			"LandInfoTip x ＝ mX − 60 锚（// legacy/decompiled/main3_v_221/scripts/common/view/tip/LandInfoTip.as:393-397 set_mX）——轻点常显已避开手指，// issue #462「位置不变」）");
		Assert.equals(400 - 120, tip.y,
			"LandInfoTip y ＝ mY − 120 锚（// legacy/decompiled/main3_v_221/scripts/common/view/tip/LandInfoTip.as:387-391 set_mY）");
		freeClock();
		MaterialFakes.reset();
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

	// 提示场景 rig：替身 stage（注入逻辑尺寸 1024×600——逻辑视口宽对齐
	// TouchInput.hx TOLERANCE_PX 头注的 remap 口径，尺寸本身是测试选型参
	// 数不是规格）+ 真实 FarmLayer + mid（场景层替身容器）+ 商店替身叶
	// 两片（leafA/leafB，替身监听 = 商店出 Tip 监听形态）+ 真实
	// LandItemRender（landA）挂 __crop__ 作物叶（#440 常显链的解析面，
	// TouchLandInfoWiringTest rig 同形）+ 全真实提示链（DispatchMsgCenter
	// 真派发 + TipControl + TipLayer）。FarmApplication/FarmStage 空实例
	// 注入最小私有面（m_dispatcher/_view/m_cursorCtrl/m_layers/m_tipCtrl
	// ——wiring 的读取通道 farmView/cursorCtrl/getLayerByName 由此闭合，
	// TouchLandInfoWiringTest.buildLandRig 同款注入清单；m_tipCtrl 注真
	// 件不用计数替身——#440 兜底 hideTip 面本测试不走，真件注册表才是
	// 提示装载链的一环）
	private static function buildTipRig():TipRig {
		// lime Application 实例化只为 Application.current 非空（出处同
		// TouchInputWiringTest.buildFarmRig 内注）
		var limeApp = new lime.app.Application();
		var stage = makeStage();
		// 舞台逻辑尺寸注入（openfl 9.5.2 Stage.hx 的 (default, null):Int
		// 裸字段，2026-12-31 eval 探针实证可写）——MouseTip.set_mX 的舞台
		// 钳位（MouseTip.as:44-67）与摆放纯函数的舞台输入都读它
		Reflect.setField(stage, "stageWidth", 1024);
		Reflect.setField(stage, "stageHeight", 600);
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		var ctrl = new common.view.cursor.CursorControl(app);
		Reflect.setField(farmStage, "m_cursorCtrl", ctrl);
		Reflect.setField(farmStage, "m_layers", new Array<Dynamic>());
		Reflect.setField(app, "_view", farmStage);
		// 提示链全真实件（类头「被测链的组成」节）；注册表逐字照
		// FarmStage.hx:128-132 的生产形态
		var center = new DispatchMsgCenter();
		var tipCtrl = new TipControl(center);
		tipCtrl.register(Consts.TIP_NAME_MOUSE, MouseTip);
		tipCtrl.register(Consts.TIP_NAME_DIY_MOUSE, DiyMouseTip);
		tipCtrl.register(Consts.TIP_NAME_CROPINFO_MOUSE, CropInfoTip);
		tipCtrl.register(Consts.TIP_NAME_LAND_INFOR, LandInfoTip);
		tipCtrl.register(Consts.TIP_NAME_PROFILE_HISTORY, HistoryItemTip);
		Reflect.setField(farmStage, "m_tipCtrl", tipCtrl);
		var farmLayer = new FarmLayer(app);
		stage.addChild(farmLayer);
		var mid = new Sprite();
		farmLayer.addChild(mid);
		// 商店替身叶：替身监听 = 商店翻译后的 ROLL_OVER 出 Tip /
		// ROLL_OUT 收 Tip 监听形态（spec hover-tip 条 sites=208 的监听形态，
		// ToolTipLayer 链）——不在被测面，只是链的触发器
		var leafA = new Sprite();
		leafA.name = "shopSeedA";
		mid.addChild(leafA);
		leafA.addEventListener(MouseEvent.ROLL_OVER, function(e) tipCtrl.show(Consts.TIP_NAME_MOUSE, {itemName: "南瓜种子"}));
		leafA.addEventListener(MouseEvent.ROLL_OUT, function(e) tipCtrl.hide());
		var leafB = new Sprite();
		leafB.name = "shopSeedB";
		mid.addChild(leafB);
		leafB.addEventListener(MouseEvent.ROLL_OVER, function(e) tipCtrl.show(Consts.TIP_NAME_MOUSE, {itemName: "西瓜种子"}));
		leafB.addEventListener(MouseEvent.ROLL_OUT, function(e) tipCtrl.hide());
		// 地块链（#440 轻点常显）：真实 LandItemRender + __crop__ 作物叶；
		// 替身监听 = FarmLandsView 悬停出详情的出 Tip 事件面（载荷 {} —
		// LandInfoTip.set_data 的非 FarmLand 轻路径，LandInfoTip.as:310-319）
		var landA = new LandItemRender();
		landA.name = "__FarmlandItem__1.1"; // FarmLandsView.hx:145 同款手名
		mid.addChild(landA);
		landA.addEventListener(MouseEvent.ROLL_OVER, function(e) tipCtrl.show(Consts.TIP_NAME_LAND_INFOR, {}));
		var cropLeaf = new Sprite();
		cropLeaf.name = "__crop__";
		landA.addChild(cropLeaf);
		// TipLayer 挂树 → BaseLayer.onAddedToStage → init（注册 center 监听
		// + stage MOUSE_MOVE + 300ms Timer——eval 上 haxe.Timer 静默不响，
		// onTimer 由测试直调驱动，类头「时钟纪律」节）
		var tipLayer = new TipLayer(tipCtrl);
		stage.addChild(tipLayer);
		return {
			stage: stage,
			app: app,
			farmLayer: farmLayer,
			mid: mid,
			tipLayer: tipLayer,
			tipCtrl: tipCtrl,
			leafA: leafA,
			leafB: leafB,
			landA: landA,
			cropLeaf: cropLeaf
		};
	}

	// 长按出提示的全链驱动（类头「被测链的组成」节逐环节）：锻造钟 t≈0
	// 按下 → t=600 心跳（≥ LONG_PRESS_MS=500，// spec「约 500ms」——
	// ENTER_FRAME 的心跳 tick 是唯一到点通道，TouchGestureModel.hx 类头
	// 「tick：按住不动时到点全靠它」）→ 合成 over → 替身监听 show →
	// onTipShow 暂存 → 直调 onTimer（eval 的 300ms Timer 静默——延时面
	// 接管）→ 提示装载于桌面摆位 → 帧钩子两入口派发
	private static function longPressShow(rig:TipRig, leaf:Sprite, x:Float, y:Float):Void {
		forgeClockMs(0);
		touchDownAt(leaf, rig, x, y);
		forgeClockMs(600);
		rig.stage.dispatchEvent(new Event(Event.ENTER_FRAME));
		rig.tipLayer.onTimer(new TimerEvent(TimerEvent.TIMER));
		pumpFramePair(rig);
	}

	// 帧钩子两入口覆盖（类头「被测链的组成」节第 5 环）：入口是 implement
	// 自决面（// issue #462「入口自选」），两帧各派一发——断言帧末落点
	// 即首次可见位（同帧渲染之前完成改写的机器面）
	private static function pumpFramePair(rig:TipRig):Void {
		rig.stage.dispatchEvent(new Event(Event.ENTER_FRAME));
		rig.stage.dispatchEvent(new Event(Event.EXIT_FRAME));
	}

	// 按下：叶定位（替身 stage 的坐标换算走真实变换链——叶子挪到触点、
	// 事件 localX/Y 缺省 0 ⇒ stageX/Y = 触点，2026-12-31 探针实证）+ 虚拟
	// 指针同步 + 原版事件形态派发（bubbles=true，TouchLandInfoWiringTest
	// .tapLeaf 同款）
	private static function touchDownAt(leaf:Sprite, rig:TipRig, x:Float, y:Float):Void {
		leaf.x = x;
		leaf.y = y;
		moveVirtualPointer(rig, x, y);
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
	}

	// 抬起（叶已在触点——UP 不挪叶，事件形态同 tapLeaf）
	private static function touchUpAt(leaf:Sprite, rig:TipRig, x:Float, y:Float):Void {
		moveVirtualPointer(rig, x, y);
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
	}

	// lime 触摸 → 鼠标合成链的 rig 等价面：触点即虚拟指针位——TipLayer.
	// onTimer 读 layer.mouseX/mouseY 定位（DisplayObject.get_mouseX 读
	// stage.__mouseX，openfl 9.5.2 DisplayObject.hx:2212-2218——替身
	// 注入探针实证）
	private static function moveVirtualPointer(rig:TipRig, x:Float, y:Float):Void {
		Reflect.setField(rig.stage, "__mouseX", x);
		Reflect.setField(rig.stage, "__mouseY", y);
	}

	// 合成钟锻造/归位（类头「时钟纪律」节；As3.hx:524-537 计时实现）
	private static function forgeClockMs(ms:Float):Void {
		As3.timerBase = haxe.Timer.stamp() - ms / 1000.0;
	}

	private static function freeClock():Void {
		As3.timerBase = Math.NaN;
	}

	// 提示本体（TipLayer.m_tip 的 displayObject——@:access 直读；提示即
	// layer 子件）
	private static function tipObject(rig:TipRig):DisplayObject {
		if (rig.tipLayer.m_tip == null) {
			return null;
		}
		return rig.tipLayer.m_tip.displayObject;
	}
}

// 提示场景 rig 的匿名结构（buildTipRig 返回形；逐字段用途见该方法内注）
typedef TipRig = {
	stage:Stage,
	app:FarmApplication,
	farmLayer:FarmLayer,
	mid:Sprite,
	tipLayer:TipLayer,
	tipCtrl:TipControl,
	leafA:Sprite,
	leafB:Sprite,
	landA:LandItemRender,
	cropLeaf:Sprite
}

// 真派发 IMsgCenter 替身（类头「被测链的组成」节第 3 环）：TIP_SHOW/
// TIP_HIDE 必须真到达 TipLayer 才成链——FakeMsgCenter 只记账不派发
//（TipLayerTest 的直调注入用法），本测试的链是全派发形态。派发语义
// = openfl 同步按注册序逐个调（EventDispatcher 的 useCapture=false 分支
// 语义；TipEvent 链无捕获位监听——TipLayer.init 注册全是 false，
// TipLayer.as:106-115）。test root 平面（support/ 归 install 类，
// 本替身只服务本文件——append-only 纪律不抽共享件，跨文件复用时再议）
class DispatchMsgCenter implements interfaces.IMsgCenter {
	private var listeners:Map<String, Array<Dynamic>>;

	public function new() {
		listeners = new Map<String, Array<Dynamic>>();
	}

	public function addEventListener(param1:String, param2:Dynamic, param3:Bool = false, param4:Int = 0, param5:Bool = false):Void {
		var arr = listeners.get(param1);
		if (arr == null) {
			arr = [];
			listeners.set(param1, arr);
		}
		arr.push(param2);
	}

	public function removeEventListener(param1:String, param2:Dynamic):Void {
		var arr = listeners.get(param1);
		if (arr == null) {
			return;
		}
		arr.remove(param2);
	}

	public function dispatchEvent(param1:Event):Void {
		var arr = listeners.get(param1.type);
		if (arr == null) {
			return;
		}
		// 快照拷贝：监听器内再注册/注销不影响本轮派发（openfl 的迭代快照
		// 同款防御）
		var snapshot = arr.copy();
		for (l in snapshot) {
			l(param1);
		}
	}
}
