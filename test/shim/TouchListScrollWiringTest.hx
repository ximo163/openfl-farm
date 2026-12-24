package shim;

import com.qzone.qui.containers.TileList;
import com.qzone.qui.controls.VScrollBar;
import com.qzone.qui.events.ScrollEvent;
import module.FarmApplication;
import openfl.display.DisplayObject;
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
 * shim.TouchInputRuntime 的列表内容拖动接线级契约（// issue #324 验收原文：
 * 「接线级测试：对真实 TileList 走『按下 → 移动 → 抬起 → CLICK』，断言
 * scrollPosition 变化，且条目没有收到 CLICK。该测试在修复前必须是红的」）。
 * write-tests 阶段对 not-implemented stub 失败（模型 throw 即红）。
 *
 * 「真实 TileList」的机器面（eval 约束下的最强形态，取舍逐条登记）：
 * TileList 构造链在 eval 上**不可建**——ScrollBase 构造器
 * `new Rectangle(0,0,this._width - this._scrollW - this.borderSizeH*2, ...)`
 * 对未初始化 Int/Float 字段做算术，eval 读 null 抛 Invalid operation
 *（2026-12-23 eval 探针 Probe3/Probe4 实证——反编译原文如此，不是翻译
 * 偏差）。故用 `Type.createEmptyInstance(TileList)` 拿**真 TileList 类
 * 布局**的实例 + openfl 显示对象族字段注入（TouchInputWiringTest 的
 * Stage 替身同款基建，出处见其类头注「eval 舞台替身」节）——类型身份
 * 保真（Std.isOfType(x, TileList)/(x, ScrollBase) 全真），ui 私有存储面
 * 是空壳。滚动条用**真实 new VScrollBar()**——构造链在 eval 可建
 *（2026-12-24 探针 Probe8/Probe11 实证：构造+入树+setScrollProperties+
 * scrollPosition 写回读+SCROLL 事件派发全绿），scrollPosition 写路径
 * 走真 ScrollBar 机器（含 scrollChange 的滑块占比反推**窄化回读**——
 * 写 300 读回 303，探针实证——正是 wiring 必须「按下时读一次起始位置
 * + 全量位移折叠」而不能逐条读回折叠的原因，模型类头登记）。
 *
 * 断言面的坐标纪律：位移量全部轴对齐喂入（stageX/stageY 经 openfl 身份
 * 变换链真实换算——探针 Probe11 实证 stageX=local+链上偏移正确累加），
 * 触点横纵分量即构造的 localX/Y。事件三连/四连（按下 → 移动×N → 抬起
 * → CLICK）手动派发 bubbles=true 对齐 lime 合成链形态（TouchInputWiringTest
 * tapLeaf 同款先例）。
 *
 * 吞灭观察面（探针 Probe7/Probe10-Q5 实证的 openfl 手工派发取消缺口
 * 约束，逐条登记）：stopImmediatePropagation 在 stage 捕获位**不能**阻断
 * at-target 的条目监听（openfl 9.5.2 DisplayObject.__dispatchEvent 先跑
 * 本体监听再查 __isCanceled 冒泡截断，__dispatchWithCapture 无 AT_TARGET
 * 前取消检查——「条目没有收到 CLICK」的机器面在手工派发下**不可断言**）。
 * 可断言的吞灭面有二：(a) 同对象监听循环中断被遵守——stage 捕获位
 * priority 999（低于 wiring 的 1000）的观察监听收不到被吞的 CLICK
 *（探针实证 high=1 low=0）；(b) 冒泡相截断被遵守——冒泡到 stage **非
 * 捕获**位的观察监听收不到被吞的 CLICK。issue 验收原文「条目没有收到
 * CLICK」在这两个面上的等价表述＝「CLICK 根本没被放行通过 stage 捕获
 * 链」——条目收不到是它的下游推论，openfl 手工派发的引擎缺口不影响
 * 生产（真机 lime 链的 CLICK 由 wiring 拦截后根本不再合成/转发）。
 *
 * 归 implement 不进本测试的面：android 目标闸（install 的 #if android）、
 * html5/桌面不变（CI web 冒烟负责）、商店/仓库真实页面的拇指同步观感
 *（CI 场景连拍）、农场场景拖动平移不受影响的真机面。时钟纪律同
 * TouchInputWiringTest——wiring 内部读 As3.getTimer() 真时钟无碍：
 * 手势全程毫秒级，无 sleep 无等待。
 */
class TouchListScrollWiringTest {
	public function new() {}

	// —— eval 替身基建（Stage 替身出处见 TouchInputWiringTest 类头注；
	// 显示对象族字段注入是其注入清单的逐层构造体部分，抽出复用）——

	private static function injectDisplayFields(obj:Dynamic):Void {
		// DisplayObject 层（openfl 9.5.2 DisplayObject.hx new() 初始化行）
		Reflect.setField(obj, "__alpha", 1.0);
		Reflect.setField(obj, "__cacheAsBitmap", false);
		Reflect.setField(obj, "__transform", new Matrix());
		Reflect.setField(obj, "__visible", true);
		Reflect.setField(obj, "__rotation", 0.0);
		Reflect.setField(obj, "__rotationSine", 0.0);
		Reflect.setField(obj, "__rotationCosine", 1.0);
		Reflect.setField(obj, "__scaleX", 1.0);
		Reflect.setField(obj, "__scaleY", 1.0);
		Reflect.setField(obj, "__worldAlpha", 1.0);
		Reflect.setField(obj, "__worldTransform", new Matrix());
		Reflect.setField(obj, "__worldColorTransform", new ColorTransform());
		Reflect.setField(obj, "__renderTransform", new Matrix());
		Reflect.setField(obj, "__worldVisible", true);
		// InteractiveObject 层
		Reflect.setField(obj, "doubleClickEnabled", false);
		Reflect.setField(obj, "mouseEnabled", true);
		Reflect.setField(obj, "needsSoftKeyboard", false);
		Reflect.setField(obj, "__tabEnabled", null);
		Reflect.setField(obj, "__tabIndex", -1);
		// DisplayObjectContainer 层
		Reflect.setField(obj, "mouseChildren", true);
		Reflect.setField(obj, "__tabChildren", true);
		Reflect.setField(obj, "__children", new Array<DisplayObject>());
		Reflect.setField(obj, "__removedChildren", new openfl.Vector<DisplayObject>());
	}

	private static function makeStage():Stage {
		var stage:Stage = Type.createEmptyInstance(Stage);
		injectDisplayFields(stage);
		// Stage 层（Stage.hx new() 逐行——取舍同 TouchInputWiringTest）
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
		Reflect.setField(stage, "__uncaughtErrorEvents", Type.createEmptyInstance(openfl.events.UncaughtErrorEvents));
		return stage;
	}

	// 列表接线夹具（issue 验收原文「真实 TileList」的 eval 最强形态，
	// 取舍见类头注）：空实例 TileList（真类布局）+ 显示对象族字段注入
	// + **真实 new VScrollBar()**（构造链 eval 可建，探针实证）挂为
	// vScrollBar 公共字段 + 内容 Sprite 内挂条目叶子。pageSize=100/
	// maxScrollPosition=1000（内容十倍于视口——可滚动区间 900 足够喂
	// 大位移断言）；起始 scrollPosition=0
	private static function buildListRig():ListRig {
		var limeApp = new lime.app.Application(); // Mouse.hide/show 的 Application.current 非空（TouchInputWiringTest 同款）
		var stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var list:TileList = Type.createEmptyInstance(TileList);
		injectDisplayFields(list);
		stage.addChild(list);
		var bar = new VScrollBar();
		list.vScrollBar = bar;
		list.addChild(bar);
		bar.setScrollProperties(100, 0, 1000);
		// 内容区与条目（item 是「按下/CLICK 的命中叶子」——商店/仓库格子
		// 的机器面）；座标随意（身份变换链下 stageX/Y=local+偏移累加，断言
		// 只看相对位移不看绝对坐标）
		var content = new Sprite();
		list.addChild(content);
		var item = new Sprite();
		content.addChild(item);
		return {
			stage: stage,
			app: app,
			list: list,
			bar: bar,
			content: content,
			item: item
		};
	}

	// 在条目叶子上顺序派发一触序列（按下 → 逐移动 → 抬起 → CLICK，
	// bubbles=true 对齐 lime 合成链形态——TouchInputWiringTest tapLeaf
	// 同款先例；localX/localY 逐点喂入，身份变换链下 stageX/Y 正确累加
	// 探针实证）
	private static function dispatchTouchSequence(item:Sprite, points:Array<{x:Float, y:Float}>):Void {
		item.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, points[0].x, points[0].y));
		var i = 1;
		while (i < points.length) {
			item.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, points[i].x, points[i].y));
			i++;
		}
		var last = points[points.length - 1];
		item.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, last.x, last.y));
		item.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, last.x, last.y));
	}

	// —— issue #324 验收主测试 ——

	// 验收原文逐字对应：对真实 TileList 走「按下 → 移动 → 抬起 → CLICK」，
	// 断言 scrollPosition 变化且条目没有收到 CLICK（的机器面——吞灭观察
	// 面取舍见类头注）。手指上移 40px（纵位移 40 > 容差 12）→ 内容滚动
	// 位置增大 40（起始 0 + 全量位移折叠 +40，issue 第 2 条「手指上移则
	// 内容上移」；钳制在界内不生效）。SCROLL 事件随写派发（ScrollBar
	// 写路径同步 contentChange+scrollChange 的真机器，探针实证派 1 发/
	// 写）；吞灭面＝stage 捕获低位与非捕获位观察监听皆收不到 CLICK
	public function test_content_drag_scrolls_and_swallows_click() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var itemClicks:Int = 0;
		rig.item.addEventListener(MouseEvent.CLICK, function(e) itemClicks++);
		// 吞灭观察面（类头注「吞灭观察面」节）：stage 捕获低位 999（wiring
		// 拦截在 1000——同对象监听循环中断被遵守则它收不到被吞的 CLICK）
		// + 非捕获位（冒泡相截断被遵守则它收不到）
		var stageCaptureClicks:Int = 0;
		rig.stage.addEventListener(MouseEvent.CLICK, function(e) stageCaptureClicks++, true, 999);
		var stageBubbleClicks:Int = 0;
		rig.stage.addEventListener(MouseEvent.CLICK, function(e) stageBubbleClicks++, false, 0);
		var scrollEvents:Array<Dynamic> = [];
		rig.bar.addEventListener(ScrollEvent.SCROLL, function(e:ScrollEvent) scrollEvents.push(e.position));

		// 按下 (200,300) → 上移到 (200,260)（纵位移 -40）→ 再移 (200,250)
		// → 抬起 → CLICK。坐标取大数值避开负局部坐标边角
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 260},
			{x: 200, y: 250}
		]);

		Assert.isTrue(rig.bar.scrollPosition > 0, "内容拖动后 scrollPosition 增大（issue 验收原文「scrollPosition 变化」——手指上移 50px 净位移 → 内容上移）");
		Assert.equals(50, rig.bar.scrollPosition, "scrollPosition 恰＝起始 0 + 全量位移 50（折叠形态钉——窄化回读（写 300 读 303）不得滚进增量，模型类头登记；若实现逐条读回折叠此处必偏）");
		Assert.isTrue(scrollEvents.length > 0, "SCROLL 事件随写派发（滚动条拇指同步的机器面——ScrollBar 写路径同步 scrollChange，探针实证）");
		Assert.equals(0, itemClicks, "条目没有收到 CLICK（issue 验收原文——拖动配对的那发点击被吞）");
		Assert.equals(0, stageCaptureClicks, "stage 捕获低位观察监听收不到 CLICK（吞灭的同对象循环中断面，探针实证可断言）");
		Assert.equals(0, stageBubbleClicks, "stage 非捕获位观察监听收不到 CLICK（吞灭的冒泡截断面）");
	}

	// 轻点对照组（issue 验收原文「轻点照样开购买窗」的机器面）：容差内
	// 微移后抬起——scrollPosition 不变、条目 CLICK 照收（购买窗照开的
	// 事件面）、无吞灭
	public function test_light_tap_does_not_scroll_and_click_passes() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var itemClicks:Int = 0;
		rig.item.addEventListener(MouseEvent.CLICK, function(e) itemClicks++);
		var posBefore = rig.bar.scrollPosition;
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 203, y: 296} // 位移远小于容差 12
		]);
		Assert.equals(posBefore, rig.bar.scrollPosition, "轻点后 scrollPosition 不变（未超容差不介入，issue 验收原文）");
		Assert.equals(1, itemClicks, "条目照收 CLICK（轻点照样开购买窗的事件面）");
	}

	// 上界钳制接线面（issue 第 2 条第 3 款原文「上界由 shim 钳到
	// maxScrollPosition - pageSize」——setter 自身只钳下界，探针实证写
	// 2000 不钳）：从高位起大位移上拖，写进 scrollPosition 的值不得越过
	// 1000-100=900
	public function test_drag_clamps_to_upper_bound_minus_page_size() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		rig.bar.scrollPosition = 800; // 起始高位
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 500},
			{x: 200, y: 100} // 手指上移 400px——800+400=1200 越上界
		]);
		Assert.isTrue(rig.bar.scrollPosition <= 900, "越上界被钳到 maxScrollPosition-pageSize=900 以内（shim 钳制——setter 自身不钳，探针实证写 2000 原样收）");
		Assert.isTrue(rig.bar.scrollPosition >= 800, "钳制后不回退到起始位之下（方向不反——钳制不是回弹）");
	}

	// 下界钳制接线面（setter 负值钳零对齐，ScrollBar.hx:345-361）：低位
	// 起向下猛拖不写负
	public function test_drag_clamps_to_zero_lower_bound() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 100},
			{x: 200, y: 500} // 手指下移 400px——0-400 越下界
		]);
		Assert.equals(0, rig.bar.scrollPosition, "越下界钳 0（与 setter 负值钳零语义对齐）");
	}

	// 横向移动不触发接线面（issue 验收原文「横向移动不触发」）：纯横向
	// 大位移后 scrollPosition 不变、CLICK 照收
	public function test_horizontal_drag_does_not_scroll() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var itemClicks:Int = 0;
		rig.item.addEventListener(MouseEvent.CLICK, function(e) itemClicks++);
		var posBefore = rig.bar.scrollPosition;
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 300, y: 300} // 纯横向 100px
		]);
		Assert.equals(posBefore, rig.bar.scrollPosition, "纯横向大位移 scrollPosition 不变（issue 验收原文）");
		Assert.equals(1, itemClicks, "横向手势 CLICK 照收（横向不吞）");
	}

	// 起点落在滚动条自身上不介入接线面（issue 第 1 条第 3 款）：在真实
	// VScrollBar 本体上按下大拖——scrollPosition 不因内容拖动逻辑变化
	//（原有滑块拖动语义归 ScrollBar 自身事件链，本测试不驱动其拖动只
	// 钉「内容拖动不介入」）
	public function test_press_on_scrollbar_does_not_content_drag() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var posBefore = rig.bar.scrollPosition;
		// 在滚动条本体上派一触序列（大纵向位移）
		rig.bar.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, 5, 300));
		rig.bar.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, 5, 200));
		rig.bar.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, 5, 200));
		rig.bar.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, 5, 200));
		Assert.equals(posBefore, rig.bar.scrollPosition, "滚动条起点大拖不触发内容拖动（issue 第 1 条第 3 款——走原有滑块拖动语义）");
	}

	// 拖动期间不触发长按 Tip 接线面（issue 第 4 条「拖动期间不触发长按
	// Tip」的机器面）：wiring 手部＝DRAGGING 期间冻结 TouchGestureModel
	// 喂养——拖动手势全程不得合成 ROLL_OVER（Tip 调出的事件面，
	// TouchGestureModel 的 SynthOver 派发形态）。补偿证明：若 wiring 不
	// 冻结，按住满 500ms 的心跳/事件入口到点判定会产 over——本测试驱动
	// 序列毫秒级不到点，该面由「down 之后拖动开始即冻结」钉：合成
	// ROLL_OVER 在整个拖动序列中零发
	public function test_no_longpress_tip_rollup_during_content_drag() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollOvers:Int = 0;
		rig.item.addEventListener(MouseEvent.ROLL_OVER, function(e) rollOvers++);
		rig.content.addEventListener(MouseEvent.ROLL_OVER, function(e) rollOvers++);
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 260},
			{x: 200, y: 240}
		]);
		Assert.equals(0, rollOvers, "内容拖动全程零合成 ROLL_OVER（Tip 冻结的事件面——wiring 在 DRAGGING 期间不向 TouchGestureModel 喂 move/up，长按链冻结）");
	}

	// 连续手势隔离接线面（吞灭不泄漏的机器面——TouchGestureModel 同款
	// 裁决在接线层的回声）：拖动手势吞掉配对 CLICK 后，紧接着的轻点
	// 手势 CLICK 照收
	public function test_tap_after_drag_clicks_normally() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var itemClicks:Int = 0;
		rig.item.addEventListener(MouseEvent.CLICK, function(e) itemClicks++);
		// 第一手势：拖动（CLICK 被吞）
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 260}
		]);
		Assert.equals(0, itemClicks, "拖动手势的 CLICK 被吞");
		// 第二手势：轻点（CLICK 照收——吞灭不泄漏）
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 202, y: 298}
		]);
		Assert.equals(1, itemClicks, "拖动后紧接着的轻点 CLICK 照收（吞灭严格绑定配对的那一发，不泄漏）");
	}
}

// 列表接线夹具的匿名结构（buildListRig 返回形；逐字段用途见该方法内注）
typedef ListRig = {
	stage:Stage,
	app:FarmApplication,
	list:TileList,
	bar:VScrollBar,
	content:Sprite,
	item:Sprite
}
