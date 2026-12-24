package shim;

import com.qzone.qui.containers.TileList;
import com.qzone.qui.controls.VScrollBar;
import com.qzone.qui.controls.scrollClasses.ScrollBarMode;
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
 * scrollPosition 变化，且条目没有收到 CLICK」）。
 *
 * —— 修复前必红纪律（attempt 1 驳回教训，review 2026-12-24）——
 * 修复前状态＝当前分支：TouchInputRuntime 尚未接 TouchListScrollModel
 *（stub 无人调用），拖动零滚动、CLICK 零吞灭。attempt 1 的 6 个对照/钳制
 * 用例在该状态下恒绿（假护栏）被驳回。本轮规则：每个用例必须自带修复前
 * 必假的断言——对照组（轻点/横向/滚动条起点/列表外）先在同 rig 锚定
 * 「拖动确实改变了 scrollPosition」（建立基线敏感性），钳制用例从非零
 * 网格位起步（修复前停在读回位、断言钳制目标值必红）。
 *
 * —— rig 量化网格（本文件一切精确断言的取值依据）——
 * rig 的真 VScrollBar 写路径自带窄化回读，这不是测试误差而是 ScrollBar 机器
 * 的一部分：set_scrollPosition（ScrollBar.hx:297-303）同步跑 contentChange →
 * setThumbSize 把滑块位按 ceil(X/(max-pageSize)*bounds.len)+bounds.pos 回推
 *（ScrollBar.hx:282），scrollChange 再按滑块占比反推
 * floor((thumb[posProp]-bounds[posProp])/bounds.len*(max-pageSize)) 写回
 * _scrollPosition（ScrollBar.hx:347-357）。本 rig 的 bounds.len=92：VScrollBar
 * 构造 _height=100（VScrollBar.hx:15）、eval 无库箭头皮肤 height 0 →
 * setThumbSize 的 _loc3_=100、_loc4_=max(floor(100*100/1000),
 * Style.ScrollBarMinSize=8)=10（Style.hx:71）→ bounds.len=100-10+2=92
 *（ScrollBar.hx:275-277）。故写 X 读回 floor(ceil(X*92/900)/92*900)——
 * 不动点网格 0,9,19,29,39,48,58,…,303,…,802,…,900，步长 900/92≈9.78
 *（2026-12-24 eval 探针对本 rig 全扫 [0,900] 实证；attempt 1 的 ==50 断言
 * 在该网格上永不可达——任何写入值都读不回 50——被驳回）。本文件精确断言
 * 一律取「序列净位移的写入值在网格上的读回不动点」：写 50 读回 58、写 20
 * 读回 29、写 300 读回 303、写 800 读回 802、写 900/1202/2000 都读回 900
 *（越界写被 setThumbSize 的滑块钳位压到轨道顶端 → percent 1 → 900。
 * attempt 1 注释称「setter 写 2000 原样收」与探针实证不符——写 2000 读回
 * 900——本轮更正）。这些网格值对合法实现形态稳健：探针实证「按下起始位×1
 * 次+全量位移」折叠写 40→48、再写 50→58，与逐条读回折叠（写 40 读 48，
 * 48+(50-40)=58 再写）都落 58。
 *
 * —— LINE 模式网格（本 visit 新增，2026-12-24 eval 探针逐值实证）——
 * scrollMode=="line"、pageSize=9/maxScrollPosition=25（健康模式窗小时
 * ComboBox 的机器面：24 项小时表、rowCount 9 页 9 行——// issue #324
 * review-impl 2026-12-24 驳回点登记的用户可达面）下：页占比 9/25 → 滑块
 * 长 max(floor(100*0.36),8)=36 → bounds.len=100-36+2=66、上界
 * max-pageSize=16 行。实测网格（探针逐值）：写 0-16 原样读回（窄化分式
 * 在此区间恒落恒等——thumb 初位经 setSize 零点挪位留 -1 偏置的复利）、
 * **写 ≥17 一律读回 16**（窄化+滑块钳位把任何越界与近界写都压到顶行——
 * 行单位下可写区间只有 0..16 共 17 行，整条轨道 66px 对 16 行：手指上移
 * 13px 若按像素写入 13 行＝一秒跳完列表全程的 81%，「内容跟手」（issue
 * 第 2 条）在行单位表上结构性不成立——这正是 review-impl 驳回点第 (1)
 * 条的数值证据）。本 visit 用例的锚面只依赖「介入则 pos 偏离 0」这一
 * 粗判，不依赖逐值网格（与 pixel 用例的精确不动点断言不同形——LINE 面
 * 的合格行为是**零写入**，网格仅服务于「未排除实现必红」的红点推导）。
 *
 * —— 吞灭观察面（「条目没有收到 CLICK」的可断言机器面）——
 * openfl 9.5.2 手工派发的取消缺口（2026-12-24 探针实证）：
 * DisplayObject.__dispatchWithCapture（DisplayObject.hx:1538-1577）在捕获相
 * 与 at-target 之间**不查** event.__isCanceled——stage 捕获位的
 * stopImmediatePropagation 挡不住条目 at-target 监听（探针：捕获位 1000
 * 拦截后 atItem=1）。所以 at-target 计数不可断言（吞没吞都收 1），attempt 1
 * 却断言了它（恒红面）。可断言面有二（探针实证）：
 * (a) 同对象监听循环中断——EventDispatcher.__dispatchEvent 每个监听器后查
 *     __isCanceledNow 即 break（EventDispatcher.hx:481-484）→ stage 捕获位
 *     priority 999 观察监听（低于 wiring 吞灭闸的 1000）收不到被吞 CLICK；
 * (b) 冒泡相截断——DisplayObject.__dispatchEvent 在本体监听后查
 *     __isCanceled 早退（DisplayObject.hx:1518-1521）→ 冒泡到 stage **非
 *     捕获**位的观察监听收不到被吞 CLICK。
 * issue 验收原文「条目没有收到 CLICK」＝「CLICK 未被放行通过 wiring」在
 * (a)+(b) 上的等价表述。生产对照：真机 lime 原生链走 Stage.__dispatchStack
 *（Stage.hx:1511/:1521/:1535——捕获段每对象后、at-target 前、冒泡段每对象
 * 后都查 __isCanceled），捕获位吞灭在真机上确实挡住条目 CLICK——缺口是
 * eval 手工派发形态独有，不影响生产行为。
 *
 * —— 已删用例（attempt 1 的 test_no_longpress_tip_rollup_during_content_drag，
 * review 裁决）——
 * 「拖动期间不触发长按 Tip」需要 500ms 到点判定，eval 无合成时钟可喂、真时钟
 * 驱动违反无 sleep 纪律——该用例的事件序列毫秒级不到点，断言修复前后恒绿
 *（假护栏），删除。判定面归模型层契约：TouchListScrollModelTest.
 * test_in_content_drag_lifecycle 钉死 inContentDrag 生命周期（wiring 的手部
 * 判定合同——true 期间不向 TouchGestureModel 喂 move/up，模型类头登记），
 * 真机 Tip 面归 CI 场景/真机验收。
 *
 * 「真实 TileList」的机器面（eval 约束下的最强形态，attempt 1 已获审原样保留）：
 * TileList 构造链在 eval 上**不可建**——ScrollBase 构造器
 * `new Rectangle(0,0,this._width - this._scrollW - this.borderSizeH*2, ...)`
 * 对未初始化 Int/Float 字段做算术，eval 读 null 抛 Invalid operation
 *（2026-12-23 eval 探针 Probe3/Probe4 实证——反编译原文如此，不是翻译
 * 偏差）。故用 `Type.createEmptyInstance(TileList)` 拿**真 TileList 类布局**
 * 的实例 + openfl 显示对象族字段注入（TouchInputWiringTest 的 Stage 替身同款
 * 基建，出处见其类头注「eval 舞台替身」节）——类型身份保真
 *（Std.isOfType(x, TileList)/(x, ScrollBase) 全真），ui 私有存储面是空壳。
 * 滚动条用**真实 new VScrollBar()**——构造链在 eval 可建（探针实证：构造+
 * 入树+setScrollProperties+scrollPosition 写回读+SCROLL 事件派发全绿），
 * scrollPosition 写路径走真 ScrollBar 机器（即上文量化网格）。
 *
 * 坐标纪律：位移量轴对齐喂入（stageX/Y 经 openfl 身份变换链真实换算，rig 全
 * 树零平移零缩放故 stageX=localX，探针实证）；事件三连/四连（按下 → 移动×N
 * → 抬起 → CLICK）手动派发 bubbles=true 对齐 lime 合成链形态
 *（TouchInputWiringTest tapLeaf 同款先例）。
 *
 * 归 implement 不进本测试的面：android 目标闸（install 的 #if android）、
 * html5/桌面不变（CI web 冒烟负责）、商店/仓库真实页面的拇指同步观感（CI
 * 场景连拍）、长按 Tip 真机面。时钟纪律同 TouchInputWiringTest——wiring 内部
 * 读 As3.getTimer() 真时钟无碍：手势全程毫秒级，无 sleep 无等待。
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

	// 列表接线夹具（issue 验收原文「真实 TileList」的 eval 最强形态，取舍见
	// 类头注）：空实例 TileList（真类布局）+ 显示对象族字段注入 + **真实
	// new VScrollBar()** 挂为 vScrollBar 公共字段 + 内容 Sprite 内挂条目叶子。
	// pageSize=100/maxScrollPosition=1000（内容十倍于视口——可滚动区间
	// 900=max-pageSize 足够喂钳制断言）；起始 scrollPosition=0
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
		// 内容区与条目（item 是「按下/CLICK 的命中叶子」——商店/仓库格子的
		// 机器面）；座标随意（rig 全树零平移，stageX/Y=localX/Y，断言只看
		// 相对位移不看绝对坐标）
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

	// LINE 模式行表接线夹具（本 visit 新增）：空实例 TileList 宿主（与
	// buildListRig 同基建——真类布局+显示字段注入，ScrollBase 类型身份保真）
	// + 真实 new VScrollBar()（**scrollMode="line"**、pageSize=9/maxScrollPosition=
	// 25 的健康模式窗小时表形态——类头「LINE 模式网格」节）。宿主用真类布局
	// 替身而非 ClipProps 令牌宿主是刻意选型：wiring 写入面（beginListScrollWrite）
	// 只走真 ScrollBase 的公共字段通道（TouchInputRuntime.hx:351——令牌宿主
	// 在生产树不存在，写入面天然空），替身宿主的 rig 机械上永远零写入，钉
	// 不住「LINE 排除在接线端到端生效」；真 ScrollBase 宿主上写入面完备，
	// 排除生效与否的唯一差集就是判定核的 scrollMode 闸——红点归位（行表
	// rebuild 风暴面在 eval 替身不可现，机制链登记在模型测试 LINE 表注释）
	private static function buildLineHostRig():{stage:Stage, app:FarmApplication, list:TileList, bar:VScrollBar, item:Sprite} {
		var limeApp = new lime.app.Application();
		var stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var list:TileList = Type.createEmptyInstance(TileList);
		injectDisplayFields(list);
		stage.addChild(list);
		var bar = new VScrollBar();
		list.vScrollBar = bar;
		list.addChild(bar);
		bar.scrollMode = ScrollBarMode.LINE;
		bar.setScrollProperties(9, 0, 25); // pageSize 9 行 / max 25 行（上界 16 行，类头「LINE 模式网格」节）
		var content = new Sprite();
		list.addChild(content);
		var item = new Sprite();
		content.addChild(item);
		return {stage: stage, app: app, list: list, bar: bar, item: item};
	}

	// 在命中目标上顺序派发一触序列（按下 → 逐移动 → 抬起 → CLICK，
	// bubbles=true 对齐 lime 合成链形态——TouchInputWiringTest tapLeaf 同款
	// 先例；localX/localY 逐点喂入，rig 零平移下 stageX/Y=localX/Y）
	private static function dispatchTouchSequence(target:Sprite, points:Array<{x:Float, y:Float}>):Void {
		target.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, points[0].x, points[0].y));
		var i = 1;
		while (i < points.length) {
			target.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, points[i].x, points[i].y));
			i++;
		}
		var last = points[points.length - 1];
		target.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, last.x, last.y));
		target.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, last.x, last.y));
	}

	// 吞灭观察面挂载（类头「吞灭观察面」节的两面）：(a) stage 捕获位
	// priority 999（低于 wiring 吞灭闸的 1000——同对象监听循环中断被遵守则
	// 它收不到被吞 CLICK）；(b) stage 非捕获位（冒泡相截断被遵守则它收不到）。
	// CLICK 被放行时两面各 +1，被吞时两面都是 +0——「CLICK 没有被放行通过
	// wiring」即两面计数不增
	private static function observeClicks(stage:Stage):ClickObs {
		var obs:ClickObs = {cap: 0, bubble: 0};
		stage.addEventListener(MouseEvent.CLICK, function(e) obs.cap++, true, 999);
		stage.addEventListener(MouseEvent.CLICK, function(e) obs.bubble++, false, 0);
		return obs;
	}

	// —— issue #324 验收主测试 ——

	// 验收原文逐字对应：对真实 TileList 走「按下 → 移动 → 抬起 → CLICK」，
	// 断言 scrollPosition 变化且条目没有收到 CLICK（机器面＝类头「吞灭观察
	// 面」节的两面计数零增——CLICK 未被放行通过 wiring）。手指上移 50px
	//（> 容差 12，issue 第 2 条「手指上移则内容上移」）：wiring 折叠形态＝
	// 按下时读起始位 0 × 1 次 + 全量位移（模型契约，TouchListScrollModel
	// 类头「为什么折叠是 wiring 的手」节）→ 终值写 50，经 rig 量化网格读回
	// **58**（写 50 → setThumbSize ceil(50/900*92)=6 → scrollChange
	// floor(6/92*900)=58；50 不在不动点网格上永不可达——attempt 1 的 ==50
	// 断言因此被驳回，本轮按「序列净位移落点的网格不动点」改，2026-12-24
	// 探针实证）。修复前：pos 恒 0、SCROLL 零发、CLICK 零吞——四组断言全红。
	public function test_content_drag_scrolls_and_swallows_click() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		var scrollEvents:Array<Dynamic> = [];
		rig.bar.addEventListener(ScrollEvent.SCROLL, function(e:ScrollEvent) scrollEvents.push(e.position));

		// 按下 (200,300) → 上移 (200,260)（全量位移 40）→ 上移 (200,250)
		//（全量位移 50）→ 抬起 → CLICK。坐标取大数值避开负局部坐标边角
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 260},
			{x: 200, y: 250}
		]);

		Assert.equals(58, rig.bar.scrollPosition, "scrollPosition 恰＝净位移写入值 50 在 rig 量化网格上的读回不动点 58（issue 验收原文「scrollPosition 变化」+第 2 条「手指上移则内容上移」；窄化回读与网格推导见类头「量化网格」节——修复前 pos 恒 0 本断言必红；实现若把增量流累计（40+50 写 90）则读回 97、方向翻转则钳 0，都红）");
		Assert.isTrue(scrollEvents.length > 0, "SCROLL 事件随写派发（滚动条拇指同步的机器面——ScrollBar 写路径同步 scrollChange 派发，探针实证每写一发；修复前零写零发必红）");
		Assert.equals(0, obs.cap, "stage 捕获低位观察面收不到 CLICK（吞灭面 (a)——同对象监听循环中断；＝「条目没有收到 CLICK」的放行面证据，类头「吞灭观察面」节。修复前 CLICK 照放行计数 1 必红）");
		Assert.equals(0, obs.bubble, "stage 非捕获位观察面收不到 CLICK（吞灭面 (b)——冒泡相截断；同上。修复前必红）");
	}

	// —— 钳制接线面（issue 第 2 条第 3 款）——

	// 上界：issue 第 2 条第 3 款原文「上界由 shim 钳到 maxScrollPosition -
	// pageSize」＝1000-100=900。从高位起大位移上拖：直接写 800 经窄化回读
	// 起始位是 **802**（网格不动点，探针实证），上移 400 → 折叠目标 802+400
	// =1202 越上界 → 钳 900 → 写 900 读回 900（网格不动点）。修复前拖动零
	// 介入、pos 停 802——==900 必红（attempt 1 的 `<=900`/`>=800` 双过形式
	// 在修复前全绿被驳回：`<=900` 在本 rig 结构性恒真，本轮改等值断言）
	public function test_drag_clamps_to_upper_bound_minus_page_size() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		rig.bar.scrollPosition = 800;
		var startPos = rig.bar.scrollPosition;
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 500},
			{x: 200, y: 100} // 手指上移 400px——802+400=1202 越上界
		]);
		Assert.equals(802, startPos, "起始位读数＝写 800 的窄化回读 802（rig 量化网格不动点，探针实证——本断言钉 rig 网格假设，网格漂移时在此先红给出诊断）");
		Assert.equals(900, rig.bar.scrollPosition, "越上界钳 maxScrollPosition-pageSize=900（issue 原文上界公式；900 是网格不动点——修复前 pos 停 802 本断言必红。注：越界写不经 shim 钳也被滑块钳位压回 900（写 1202/2000 同读回 900，探针实证——attempt 1 的「setter 原样收 2000」注释有误已更正），shim 钳制公式的责任面在模型测试 clampContentPosition 表）");
	}

	// 下界：issue 第 2 条第 3 款原文「该 setter 只在下界钳零」对齐
	//（ScrollBar.hx:352-354 scrollChange 负值钳零）。从滚动过的非零位起向下
	// 猛拖：直接写 300 经窄化回读起始位是 **303**（网格不动点），下移 400 →
	// 折叠目标 303-400 越下界 → 钳 0 → 写 0 读回 0。修复前拖动零介入、pos
	// 停 303——==0 必红（attempt 1 从 0 起步时 ==0 恒绿被驳回，本轮从非零
	// 网格位起步）
	public function test_drag_clamps_to_zero_lower_bound() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		rig.bar.scrollPosition = 300;
		var startPos = rig.bar.scrollPosition;
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 100},
			{x: 200, y: 500} // 手指下移 400px——303-400 越下界
		]);
		Assert.equals(303, startPos, "起始位读数＝写 300 的窄化回读 303（rig 量化网格不动点，探针实证——同上界用例的网格钉）");
		Assert.equals(0, rig.bar.scrollPosition, "越下界钳 0（与 setter 负值钳零语义对齐，issue 原文；0 是网格不动点——修复前 pos 停 303 本断言必红）");
	}

	// —— 对照组（先锚定接线已激活，再验对照面——修复前必红纪律见类头）——

	// 轻点对照（issue 验收原文「轻点商品仍能打开购买窗」）：先在同 rig 拖动
	// 上移 20px 锚定「拖动确实滚了」——终值写 20 经网格读回 **29**（不动点，
	// 探针实证），配对 CLICK 被吞（吞灭面两面零增）；随后容差内 4px 轻点：
	// scrollPosition 不变、CLICK 照常放行（购买窗照开的事件面）。修复前锚
	// 断言全红（pos 恒 0、CLICK 恒放行）——attempt 1 无锚版本两断言恒绿被驳回
	public function test_light_tap_does_not_scroll_and_click_passes() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		// 锚：上移 20 > 容差 12 → 进入内容拖动（issue 第 2 条）
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "锚：拖动确实滚了（写 20 经网格读回 29——不动点，类头「量化网格」节；修复前 pos 恒 0 本用例的红点）");
		Assert.equals(0, obs.cap, "锚：拖动配对的 CLICK 被吞（吞灭面 (a) 零增——修复前 CLICK 放行计数 1 必红）");
		Assert.equals(0, obs.bubble, "锚：拖动配对的 CLICK 被吞（吞灭面 (b) 零增——同上）");
		// 对照：轻点（位移 4 << 容差 12，issue 验收原文「未超容差时点击照常」）
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 296}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "轻点后 scrollPosition 不变（未超容差不介入——实现若把容差内微移也当拖动，写入后 pos 偏离 29 即红）");
		Assert.equals(1, obs.cap, "轻点 CLICK 照常放行（吞灭面 (a) 计数 +1＝1——「轻点商品仍能打开购买窗」的放行面证据；锚的 CLICK 已被吞不计入）");
		Assert.equals(1, obs.bubble, "轻点 CLICK 冒泡照常穿透到 stage（吞灭面 (b) 计数 +1＝1——同上）");
	}

	// 横向对照（issue 验收原文「横向移动不触发」）：同 rig 先锚定拖动滚了
	//（写 20 读回 29、配对 CLICK 被吞），随后纯横向 100px 大位移：
	// scrollPosition 不变、CLICK 照常放行（横向不触发也不吞——模型契约，
	// TouchListScrollModelTest.test_horizontal_movement_never_triggers）。
	// 修复前锚断言全红；attempt 1 无锚版本 pos 不变/CLICK 照收恒绿被驳回
	public function test_horizontal_drag_does_not_scroll() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "锚：拖动确实滚了（写 20 读回 29——网格不动点；修复前 pos 恒 0 本用例的红点）");
		Assert.equals(0, obs.cap, "锚：拖动配对的 CLICK 被吞（吞灭面 (a) 零增——修复前计数 1 必红）");
		// 对照：纯横向 100px——横向分量主导不进入内容拖动
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 300, y: 300}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "纯横向大位移 scrollPosition 不变（issue 验收原文「横向移动不触发」——实现若横向也介入，写入后 pos 偏离 29 即红）");
		Assert.equals(1, obs.cap, "横向手势 CLICK 照常放行（横向不触发即不武装吞灭——吞灭面 (a) 计数 +1＝1；修复前锚的 CLICK 也放行、此处计数 2 必红）");
		Assert.equals(1, obs.bubble, "横向手势 CLICK 冒泡照常（吞灭面 (b) 计数 +1＝1——同上）");
	}

	// 滚动条起点对照（issue 第 1 条第 3 款原文「起点落在滚动条自身上时不介
	// 入，走原有滑块拖动」）：同 rig 先锚定拖动滚了，随后在**真实 VScrollBar
	// 本体**上派大纵向位移序列——内容拖动不介入（pos 不动）、CLICK 照常放行。
	// 滑块拖动语义归滚动条自身事件链，本测试只钉「内容拖动不介入」不驱动其
	// 拖动（rig 零平移下驱动不了 startDrag 命中链，真机面归 CI）。修复前锚
	// 断言全红；attempt 1 无锚版本 pos 不变恒绿被驳回
	public function test_press_on_scrollbar_does_not_content_drag() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "锚：拖动确实滚了（写 20 读回 29——网格不动点；修复前 pos 恒 0 本用例的红点）");
		Assert.equals(0, obs.cap, "锚：拖动配对的 CLICK 被吞（吞灭面 (a) 零增——修复前计数 1 必红）");
		// 对照：在滚动条本体上派一触序列（大纵向位移 100px）——事件冒泡经
		// list→stage 到 wiring 捕获位，target＝滚动条本体
		dispatchTouchSequence(rig.bar, [
			{x: 5, y: 300},
			{x: 5, y: 200}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "滚动条起点大拖不触发内容拖动（issue 第 1 条第 3 款——宿主解析撞上滚动条子树判定即不介入，走原有滑块拖动；实现若介入则写入后 pos 偏离 29 即红）");
		Assert.equals(1, obs.cap, "滚动条上的 CLICK 照常放行（不介入即不吞灭——吞灭面 (a) 计数 +1＝1；修复前锚的 CLICK 也放行、此处计数 2 必红）");
		Assert.equals(1, obs.bubble, "滚动条上的 CLICK 冒泡照常（吞灭面 (b) 计数 +1＝1——同上）");
	}

	// 列表外对照（issue 验收原文「农场场景的拖动平移不受影响」+ 第 1 条
	//「找不到就不介入」的接线面）：同 rig 先锚定拖动滚了，随后在挂在 stage
	// 上的普通 Sprite（列表外——宿主解析沿父链无可用 ScrollBase → null →
	// 全程不介入）上派大纵向位移序列：列表 scrollPosition 不动、CLICK 照常
	// 放行。本对照钉死「介入严格限定在列表内」——实现若对宿主外手势也武装
	// 吞灭，此处即红；修复前的红点全在锚断言上（修复前列表外同样不吞，属
	// 非回归面）
	public function test_drag_outside_scrollable_list_leaves_click_alone() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280}
		]);
		Assert.equals(29, rig.bar.scrollPosition, "锚：拖动确实滚了（写 20 读回 29——网格不动点；修复前 pos 恒 0 本用例的红点）");
		Assert.equals(0, obs.cap, "锚：拖动配对的 CLICK 被吞（吞灭面 (a) 零增——修复前计数 1 必红）");
		// 对照：普通 Sprite 直接挂 stage（列表的兄弟节点——父链上没有
		// ScrollBase，农场场景拖动平移的机器面同形）
		var outside = new Sprite();
		rig.stage.addChild(outside);
		dispatchTouchSequence(outside, [
			{x: 100, y: 400},
			{x: 100, y: 300} // 上移 100px 大位移
		]);
		Assert.equals(29, rig.bar.scrollPosition, "列表外大位移拖动不改变列表 scrollPosition（宿主解析 null 不介入——农场场景平移不受影响的面）");
		Assert.equals(1, obs.cap, "列表外拖动的 CLICK 照常放行（宿主外手势不吞灭——吞灭面 (a) 计数 +1＝1；修复前锚的 CLICK 也放行、此处计数 2 必红）");
		Assert.equals(1, obs.bubble, "列表外拖动的 CLICK 冒泡照常（吞灭面 (b) 计数 +1＝1——同上）");
	}

	// 连续手势隔离（issue 第 3 条「吞掉配对 CLICK……一次性吞灭机制」的接线
	// 回声）：拖动手势吞掉配对 CLICK 后，紧接着的轻点 CLICK 照收——吞灭严格
	// 绑定配对的那一发，不泄漏进下一次手势。观察面＝吞灭面 (a)/(b) 计数：
	// 拖动后零增（吞）、轻点后 +1（放行）。修复前拖动的 CLICK 照放行、
	// (a) 计数 1 即红
	public function test_tap_after_drag_clicks_normally() {
		var rig = buildListRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		// 第一手势：拖动上移 20（CLICK 被吞）
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280}
		]);
		Assert.equals(0, obs.cap, "拖动手势的 CLICK 被吞（吞灭面 (a) 零增——修复前 CLICK 照放行计数 1 必红）");
		Assert.equals(0, obs.bubble, "拖动手势的 CLICK 被吞（吞灭面 (b) 零增——同上）");
		// 第二手势：轻点（位移 2 << 容差）——CLICK 照收，吞灭不泄漏
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 202, y: 298}
		]);
		Assert.equals(1, obs.cap, "拖动后紧接着的轻点 CLICK 照收（吞灭严格绑定配对的那一发不泄漏——吞灭面 (a) 计数 +1＝1）");
		Assert.equals(1, obs.bubble, "同上冒泡面（吞灭面 (b) 计数 +1＝1）");
	}

	// —— LINE 模式行表不介入（review-impl #324 2026-12-24 驳回点收口）——

	// 行单位列表（ComboBox 下拉件 new List——健康模式窗小时/分钟两下拉，
	// HealthView.hx:199-205 的机器面）上按住拖动**不触发像素级内容拖动**：
	// 三条机器依据逐行登记在模型测试 LINE 表（行单位写入不是「内容跟手」+
	// 每 move 一次全量 rebuild 销毁命中条目+批准面只有商店/仓库），接线面
	// 的红点形态：实现若未按 scrollMode 排除 LINE 宿主，拖动序列会把像素
	// 位移写进真实 LINE 滚动条——上移 100px 折叠写 100 行，窄化钳位后读回
	// 16（顶行，类头「LINE 模式网格」节探针实证）——pos 必偏离 0；且配对
	// CLICK 被吞（模型已 onset 武装）。
	//
	// —— 修复前必红锚（write-tests review 2026-12-24 驳回点收口，驳回原文：
	// 「该用例缺锚……先用 buildListRig（pixel 宿主）跑一段拖动、断言
	// scrollPosition 到达网格不动点（如写 20 读回 29）以钉死『接线已激活』，
	// 再切到 LINE rig 断言恒 0 与 CLICK 放行——修复前锚断言必红，用例才成
	// 护栏」）——
	// 修复前（wiring 未接拖动核）本用例的 LINE 面断言**恒绿**（无实现时
	// pos 同样恒 0、CLICK 同样放行——零介入与正确排除不可区分，实验实测
	// 该用例在修复前全程通过、failures 总数恰与其余 9 用例逐颗吻合），恒绿
	// 即假护栏。锚面选型：buildListRig 与 buildLineHostRig 共用真 VScrollBar
	// 写路径、dispatchTouchSequence 同一事件链、观察面同形——pixel rig 上
	// 「上移 20px → 写 20 读回网格不动点 29、配对 CLICK 被吞（两面零增）」
	// 的可介入性演示即接线激活的端到端证据；这套通道在修复前零写零吞，锚
	// 断言必红。锚过后切换 LINE rig（同一 rig 基建、同一序列形态）断言
	// 「唯一差集＝scrollMode==LINE」的面恒 0/放行——「pixel 介入而 LINE 不
	// 介入」的差集才是排除生效的直接证据，且修复前锚红钉死护栏。
	public function test_line_mode_list_does_not_content_drag() {
		// 锚：pixel rig 上同一序列形态介入照常被演示（写 20 读回 29——92 轨
		// 量化网格不动点，类头「量化网格」节；修复前 pos 恒 0、CLICK 恒放行，
		// 两断言必红）
		var pixelRig = buildListRig();
		var pixelRuntime = new TouchInputRuntime(pixelRig.stage, pixelRig.app);
		var pixelObs = observeClicks(pixelRig.stage);
		dispatchTouchSequence(pixelRig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280} // 上移 20px > 容差 12
		]);
		Assert.equals(29, pixelRig.bar.scrollPosition, "锚：pixel rig 上接线已激活——拖动确实滚了（写 20 经网格读回 29，不动点；修复前 pos 恒 0 本用例的红点）");
		Assert.equals(0, pixelObs.cap, "锚：pixel rig 拖动的配对 CLICK 被吞（吞灭面 (a) 零增——修复前 CLICK 放行计数 1 必红）");
		Assert.equals(0, pixelObs.bubble, "锚：pixel rig 拖动的配对 CLICK 被吞（吞灭面 (b) 零增——同上）");
		// 对照：LINE rig 同一序列形态、更大位移（上移全量 100px——像素语义下
		// 100 行远超 16 行上界）恒不介入
		var rig = buildLineHostRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		var startPos = rig.bar.scrollPosition;
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 250},
			{x: 200, y: 200} // 手指上移全量 100px——像素语义下 100 行远超 16 行上界
		]);
		Assert.equals(0, startPos, "rig 起始位 0（行表机器面——锚定 rig 假设，网格漂移时在此先红给出诊断）");
		Assert.equals(0, rig.bar.scrollPosition, "LINE 模式行表大位移拖动后 scrollPosition 恒 0（review-impl 驳回点收口——像素级内容拖动不介入行单位表：未排除的实现写 100 行窄化读回 16 必红；按行换算的实现 100px÷rowHeight 行照样非 0 必红——本断言对「排除」与「换算」两选型分流，裁决登记＝排除；锚已证 pixel 面介入，此处恒 0 即排除生效的端到端差集证据）");
		Assert.equals(1, obs.cap, "LINE 行表拖动的 CLICK 照常放行（不介入即不吞灭——吞灭面 (a) 计数 +1＝1；未排除的实现 onset 武装吞灭、计数 0 必红）");
		Assert.equals(1, obs.bubble, "LINE 行表拖动的 CLICK 冒泡照常（吞灭面 (b) 计数 +1＝1——同上）");
	}

	// LINE 排除不外溢（驳回点收口的反面钉）：排除严格绑定 scrollMode==LINE，
	// pixel 形态内容拖动照常介入——「修 LINE 误介入」不能把商店/仓库的批准
	// 面一起修死。scrollMode 显式 "pixel"（ScrollBar 构造默认原值，ScrollBar.
	// hx:50——商店/仓库 TileList/Canvas 的 vScrollMode 私储恒 null，经
	// showVScroll 拷贝后 scrollMode 读数**也是 null**（ScrollBase.hx:130），
	// null 与 "pixel" 都是放行面，模型测试 LINE 表逐值钉死；本案取显式
	// "pixel" 一支），大位移上移后真实滚动条收到写入即证明介入照常。修复前
	// wiring 未接拖动核、pos 恒 0 必红；把 LINE 排除写成「非 pixel 值一律
	// 排除」/「scrollMode 非 null 即排除」等过宽形态的实现同样可能误伤
	// null 面——模型测试 LINE 表 null 行才是该形态的直接钉，本案钉「排除
	// 生效后 pixel 面不回退」的端到端回声
	public function test_line_exclusion_does_not_block_pixel_mode_drag() {
		var rig = buildListRig();
		rig.bar.scrollMode = ScrollBarMode.PIXEL; // 构造默认原值显式化（读数面钉——生产商店/仓库 null 面归模型测试 LINE 表）
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var obs = observeClicks(rig.stage);
		dispatchTouchSequence(rig.item, [
			{x: 200, y: 300},
			{x: 200, y: 280} // 上移 20px > 容差 12
		]);
		Assert.equals(29, rig.bar.scrollPosition, "pixel 形态内容拖动照常介入（写 20 读回 29——92 轨量化网格不动点，类头「量化网格」节；修复前 pos 恒 0 必红，排除外溢到 pixel 的实现同红——LINE 排除严格不外溢的反面钉）");
		Assert.equals(0, obs.cap, "pixel 形态拖动的配对 CLICK 被吞（吞灭面 (a) 零增——介入照常的吞灭回声；修复前 CLICK 放行计数 1 必红）");
		Assert.equals(0, obs.bubble, "pixel 形态拖动的配对 CLICK 被吞（吞灭面 (b) 零增——同上）");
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

// 吞灭观察面计数（挂载见 observeClicks；字段语义见类头「吞灭观察面」节：
// cap＝stage 捕获位 priority 999 观察监听收到的 CLICK 数（吞灭面 (a)——
// 被吞 CLICK 不达），bubble＝stage 非捕获位观察监听收到的 CLICK 数
//（吞灭面 (b)——被吞 CLICK 的冒泡在条目层就被截断不达））
typedef ClickObs = {
	cap:Int,
	bubble:Int
}
