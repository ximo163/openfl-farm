package shim;

import shim.DiagLog;
import utest.Assert;

/**
 * shim.TouchGestureAuditModel（// issue #382：触屏手势审计判定核）的纯逻辑
 * 契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：把 TouchInputRuntime 拦截链上的手势/CLICK 观测喂进去、产出
 * 可区分 issue #382 四候选的日志行三元组 {level, category, message} 的
 * 判定核。原版没有此层（平台胶水，// issue #382），行为需求以 issue 正文
 * 「日志行设计 agent 自决+登记，判据完备性进测试」为准——本测试就是那个
 * 「判据完备性」：四候选各构造一个手势序列（验收 1 原文），断言日志行
 * 两两可区分。
 *
 * 四候选（issue #382 要做什么节的原文四条）：
 *  C1 长按吞灭配对（#231 设计内行为）——判据：手势时长超阈 + tip=1 +
 *     吞灭来源=long-press；
 *  C2 武装残留吞下一发——判据：noPairedClick 预警行（长按后抬起落点
 *     偏出，配对 CLICK 未到）+ 吞灭来源=armed-residue；
 *  C3 工具按钮那一下被吞→工具实际未选中——判据：吞灭来源=armed-residue
 *     + cursor 仍是箭头 + 命中链含工具栏按钮；
 *  C4 命中面分叉——判据：CLICK 放行 + 命中叶子是作物 clip。
 *  另钉 C5 列表闸（#324——旧包无此闸、新包同打）与双闸来源行（来源词
 *  以 "+" 连接、顺序手势闸在前列表闸在后，裁决登记）。
 *
 * 夹具词汇的出处（真名照抄，不用编造值）：
 *  - cursor 名 "CursorHand"/"CursorArrow"：// src/common/Consts.hx
 *    （CURSOR_STYLE_HAND / CURSOR_STYLE_ARROW）；收获手按钮 setCursor
 *    (CURSOR_STYLE_HAND) 在 // src/module/uitools/widgets/ToolBar.hx:294
 *    ——C3 的判据段「cursor 仍是箭头」即引用这条换装链。
 *  - 地块手名 "__FarmlandItem__2.3"：// src/module/mainScene/farmLand/
 *    FarmLandsView.hx:145（"__FarmlandItem__"+行+"."+列）；路由门只认
 *    currentTarget.name 含 __FarmlandItem__ 在 :846-858——C4 的叶子
 *    "__crop__"（// handbook/architecture/touch-input.md 拦截设计第 2 条，
 *    命中叶子是 __crop__ 素材实例）过不了门即候选 4 的形态。
 *  - 工具栏段 "module.uitools.widgets.ToolBar"/"ToolHand"：链段构造
 *    chainSegment 的类名支（openfl 自动名不可辨识，// openfl/display/
 *    DisplayObject.hx:1151 的 "instance"+N）——按钮实例经符号绑定类
 *    ToolHand 构造（// src/shim/TouchInput.hx 的 TOOLS 表设计）。
 *  - 列表闸链段 "module.warehouse.house.widgets.PlantsPage"/"TileList"：
 *    // src/shim/TouchListScrollModel.hx 头注（仓库花束页 Canvas 套
 *    TileList）——本测试只钉来源判词与行格式，不钉具体窗口链。
 *  - 长按时长 600ms：> TouchGestureModel.LONG_PRESS_MS=500（// spec/
 *    interaction-map.json hover-tip 条；audit 不重算阈值，onTipFired
 *    回报的即 TouchGestureModel 的判定结果——单一裁决面）。
 *  - 分级 DEBUG/INFO/WARN：// handbook/architecture/diag-log.md 既有
 *    惯例（issue「事件量控制：正常手势一行、被吞/异常手势详行（DiagLog
 *    既有分级惯例）」原文）；unknown 渲染 // DiagLog.writeSessionHeader
 *    的 device=unknown 先例。
 *
 * 归 implement、不进单测的面：TouchInputRuntime 喂入/落盘接线、cursor 名
 * 与命中链的显示树构造、android 目标闸、真机复现与日志导出（issue 验收 3，
 * 所有者侧——本容器无真机）。时钟全喂合成 timerMs，不读真实时间不 sleep
 * （TouchGestureModelTest 同款纪律）。
 */
class TouchGestureAuditModelTest {
	public function new() {}

	// —— 夹具（链段数组根→叶，join "/" 后即行内 chain 字段）——

	static var LAND_CHAIN:Array<String> = ["Stage", "FarmLayer", "FarmLandsView", "__FarmlandItem__2.3"];
	static var LAND_CHAIN_B:Array<String> = ["Stage", "FarmLayer", "FarmLandsView", "__FarmlandItem__1.1"];
	static var CROP_CHAIN:Array<String> = ["Stage", "FarmLayer", "FarmLandsView", "__FarmlandItem__2.3", "__crop__"];
	static var TOOL_CHAIN:Array<String> = ["Stage", "FarmLayer", "module.uitools.widgets.ToolBar", "ToolHand"];
	static var LIST_CHAIN:Array<String> = ["Stage", "FarmLayer", "module.warehouse.house.widgets.PlantsPage", "TileList"];

	static inline var LAND_JOINED:String = "Stage/FarmLayer/FarmLandsView/__FarmlandItem__2.3";
	static inline var LAND_B_JOINED:String = "Stage/FarmLayer/FarmLandsView/__FarmlandItem__1.1";
	static inline var CROP_JOINED:String = "Stage/FarmLayer/FarmLandsView/__FarmlandItem__2.3/__crop__";
	static inline var TOOL_JOINED:String = "Stage/FarmLayer/module.uitools.widgets.ToolBar/ToolHand";
	static inline var LIST_JOINED:String = "Stage/FarmLayer/module.warehouse.house.widgets.PlantsPage/TileList";

	/** 期望行构造：category 恒 CAT_GESTURE（词表消费，防拼写漂移面同 DiagLog 各汇聚点）。 */
	static function line(level:String, message:String):{level:String, category:String, message:String} {
		return {level: level, category: DiagLog.CAT_GESTURE, message: message};
	}

	// —— 常量词表 ——

	// 手势审计类别 + 吞灭来源三词（// issue #382：判据面主判词，登记在
	// DiagLog 与 HOOK_ 同位——打点侧不许手拼；"armed-residue" 命中即
	// 坐实「存在绕过 onDown 的按下路径」，正确代码里不可达）
	public function test_vocabulary_gesture_category_and_swallow_sources() {
		Assert.equals("gesture", DiagLog.CAT_GESTURE);
		Assert.equals("long-press", DiagLog.SWALLOW_LONG_PRESS);
		Assert.equals("armed-residue", DiagLog.SWALLOW_ARMED_RESIDUE);
		Assert.equals("list-scroll", DiagLog.SWALLOW_LIST_SCROLL);
	}

	// —— 四候选序列（issue 验收 1：四候选各构造一个手势序列）——

	// C1 长按配对（候选 1，#231 设计内行为）：按住地块 600ms（>500 阈）出
	// Tip，抬起后原生配对 CLICK 被吞。坐标带小数是刻意的——钉 Std.int 截断
	// 渲染（512.4→512，小数噪点无判据价值）
	static function feedC1LongPressPairedClick(a:TouchGestureAuditModel):Void {
		a.onDown(512.4, 300.2, LAND_CHAIN, 1000);
		a.onTipFired();
		a.onUp(512.4, 300.2, 1600);
		a.onClick("CursorHand", LAND_CHAIN, true, false);
	}

	// C2 武装残留吞下一发（候选 2）：长按后抬起落点偏出按下点（目标外
	// 形态，TouchGestureModel.hx:52）→ 配对 CLICK 未到；下一发在地块 2.3
	// 上的点按报 gestureSwallowed=true。正确代码里该布尔不可达（onDown
	// 清武装有测试钉死）——本行钉的是「接线若报上来，日志必须归
	// armed-residue」：真机日志出现该词即候选 2/3 坐实，这正是审计存在的
	// 目的
	static function feedC2ArmedResidueSwallowsNextTap(a:TouchGestureAuditModel):Void {
		a.onDown(512, 300, LAND_CHAIN, 1000);
		a.onTipFired();
		a.onUp(560, 300, 1600);
		a.onDown(400, 200, LAND_CHAIN_B, 3000);
		a.onUp(400, 200, 3100);
		a.onClick("CursorHand", LAND_CHAIN_B, true, false);
	}

	// C3 工具按钮那一下被吞（候选 3）：同 C2 的残留源头（地块上长按后
	// 抬起落点偏出），但被吞的下一发是**收获手工具栏按钮**的 CLICK——
	// 判据段全在这行上：src=armed-residue + cursor 仍是箭头（工具没换上）
	// + 链段是 ToolBar/ToolHand
	static function feedC3ToolButtonClickSwallowed(a:TouchGestureAuditModel):Void {
		a.onDown(512, 300, LAND_CHAIN, 1000);
		a.onTipFired();
		a.onUp(560, 300, 1600);
		a.onDown(50, 700, TOOL_CHAIN, 3000);
		a.onUp(50, 700, 3060);
		a.onClick("CursorArrow", TOOL_CHAIN, true, false);
	}

	// C4 命中面分叉（候选 4）：收获手已选中（CursorHand），点按落在地块
	// 子件 __crop__ 上——CLICK 放行（gestureSwallowed=false）、路由门
	// （FarmLandsView.hx:846-858 只认 __FarmlandItem__）没过，点按
	// 「无反应」。判据：click 行放行 + 链叶子 __crop__
	static function feedC4HitFaceForkOnCropClip(a:TouchGestureAuditModel):Void {
		a.onDown(512, 300, CROP_CHAIN, 4000);
		a.onUp(512, 300, 4090);
		a.onClick("CursorHand", CROP_CHAIN, false, false);
	}

	// 候选序列→完整行集（判据完备性测试的观测面）
	static function runFeed(feed:TouchGestureAuditModel->Void):Array<{level:String, category:String, message:String}> {
		var a = new TouchGestureAuditModel();
		feed(a);
		return a.drainLines();
	}

	/** 行集里第一条含 needle 的 message（找不到回 ""——判据段缺席即断言红）。 */
	static function firstMessageContaining(lines:Array<{level:String, category:String, message:String}>, needle:String):String {
		for (l in lines) {
			if (l.message.indexOf(needle) != -1) {
				return l.message;
			}
		}
		return "";
	}

	// 表驱动：六行（四候选 + 列表闸 + 双闸），每行断言完整行集（级别、
	// 顺序、逐字格式都钉——格式是 agent 自决+登记面，登记值即此表）
	public function test_candidate_sequence_table() {
		var cases:Array<{name:String, feed:TouchGestureAuditModel->Void, expected:Array<{level:String, category:String, message:String}>}> = [
			{
				name: "C1 长按配对：Tip 手势行 INFO + 被吞 CLICK 行 WARN",
				feed: feedC1LongPressPairedClick,
				expected: [
					line(DiagLog.LEVEL_INFO, 'gesture down=(512,300) up=(512,300) dur=600ms tip=1 chain=${LAND_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'click swallowed src=long-press cursor=CursorHand chain=${LAND_JOINED}')
				]
			},
			{
				name: "C2 武装残留：noPairedClick 预警行 + 下一发点按归 armed-residue",
				feed: feedC2ArmedResidueSwallowsNextTap,
				expected: [
					line(DiagLog.LEVEL_INFO, 'gesture down=(512,300) up=(560,300) dur=600ms tip=1 chain=${LAND_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'noPairedClick down=(512,300) up=(560,300) dur=600ms chain=${LAND_JOINED}'),
					line(DiagLog.LEVEL_DEBUG, 'gesture down=(400,200) up=(400,200) dur=100ms tip=0 chain=${LAND_B_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'click swallowed src=armed-residue cursor=CursorHand chain=${LAND_B_JOINED}')
				]
			},
			{
				name: "C3 工具按钮被吞：残留来源 + cursor 仍是箭头 + 命中链是工具栏按钮",
				feed: feedC3ToolButtonClickSwallowed,
				expected: [
					line(DiagLog.LEVEL_INFO, 'gesture down=(512,300) up=(560,300) dur=600ms tip=1 chain=${LAND_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'noPairedClick down=(512,300) up=(560,300) dur=600ms chain=${LAND_JOINED}'),
					line(DiagLog.LEVEL_DEBUG, 'gesture down=(50,700) up=(50,700) dur=60ms tip=0 chain=${TOOL_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'click swallowed src=armed-residue cursor=CursorArrow chain=${TOOL_JOINED}')
				]
			},
			{
				name: "C4 命中面分叉：CLICK 放行 + 命中叶子是作物 clip（两行皆 DEBUG）",
				feed: feedC4HitFaceForkOnCropClip,
				expected: [
					line(DiagLog.LEVEL_DEBUG, 'gesture down=(512,300) up=(512,300) dur=90ms tip=0 chain=${CROP_JOINED}'),
					line(DiagLog.LEVEL_DEBUG, 'click cursor=CursorHand chain=${CROP_JOINED}')
				]
			},
			{
				name: "C5 列表闸（#324，旧包无此闸、新包同打）：来源=list-scroll",
				feed: function(a:TouchGestureAuditModel):Void {
					a.onDown(100, 200, LIST_CHAIN, 5000);
					a.onUp(100, 260, 5600);
					a.onClick("CursorArrow", LIST_CHAIN, false, true);
				},
				expected: [
					line(DiagLog.LEVEL_DEBUG, 'gesture down=(100,200) up=(100,260) dur=600ms tip=0 chain=${LIST_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'click swallowed src=list-scroll cursor=CursorArrow chain=${LIST_JOINED}')
				]
			},
			{
				name: "双闸：手势闸来源在前、列表闸在后，'+' 连接（裁决登记）",
				feed: function(a:TouchGestureAuditModel):Void {
					a.onDown(512, 300, LIST_CHAIN, 8000);
					a.onTipFired();
					a.onUp(560, 300, 8700);
					a.onClick("CursorArrow", LIST_CHAIN, true, true);
				},
				expected: [
					line(DiagLog.LEVEL_INFO, 'gesture down=(512,300) up=(560,300) dur=700ms tip=1 chain=${LIST_JOINED}'),
					line(DiagLog.LEVEL_WARN, 'click swallowed src=long-press+list-scroll cursor=CursorArrow chain=${LIST_JOINED}')
				]
			}
		];
		for (c in cases) {
			var a = new TouchGestureAuditModel();
			c.feed(a);
			Assert.same(c.expected, a.drainLines(), c.name);
			Assert.same([], a.drainLines(), c.name + "——drain 一次性取空");
		}
	}

	// 判据完备性（issue 验收 1 的「断言日志行能区分四者」本体）：四候选的
	// CLICK 行两两不同，且各自的判据段在场。C2/C3 对是最紧的一对——同来源
	// armed-residue，区分全靠 cursor 名 + 命中链：吞灭行若不带这两段
	//（模型类头「吞灭行必带 cursor 与链」），此对即不可区分、断言红
	public function test_candidate_log_lines_discriminate_four_mechanisms() {
		var lines1 = runFeed(feedC1LongPressPairedClick);
		var lines2 = runFeed(feedC2ArmedResidueSwallowsNextTap);
		var lines3 = runFeed(feedC3ToolButtonClickSwallowed);
		var lines4 = runFeed(feedC4HitFaceForkOnCropClip);
		var c1 = firstMessageContaining(lines1, "click ");
		var c2 = firstMessageContaining(lines2, "click ");
		var c3 = firstMessageContaining(lines3, "click ");
		var c4 = firstMessageContaining(lines4, "click ");

		// 两两可区分（六对全钉——缺任何一对即判据不完备）
		Assert.isFalse(c1 == c2, "C1/C2 靠吞灭来源判词区分（long-press vs armed-residue）");
		Assert.isFalse(c1 == c3, "C1/C3 区分");
		Assert.isFalse(c1 == c4, "C1/C4 区分");
		Assert.isFalse(c2 == c3, "C2/C3 同来源——区分全靠 cursor 名+命中链（吞灭行不带这两段则此断言红）");
		Assert.isFalse(c2 == c4, "C2/C4 区分");
		Assert.isFalse(c3 == c4, "C3/C4 靠吞灭位区分（被吞 vs 放行）");

		// 各候选判据段在场（issue 四候选的判据原文逐条对应）
		Assert.isTrue(c1.indexOf("src=long-press") != -1, "C1 判据：吞灭来源=长按配对");
		var g1 = firstMessageContaining(lines1, "gesture down=");
		Assert.isTrue(g1.indexOf("dur=600ms") != -1 && g1.indexOf("tip=1") != -1,
			"C1 判据：手势时长超阈（600ms > LONG_PRESS_MS=500）+ Tip 已出");
		Assert.isTrue(c2.indexOf("src=armed-residue") != -1, "C2 判据：吞灭来源=武装残留");
		Assert.isTrue(firstMessageContaining(lines2, "noPairedClick") != "",
			"C2 判据：noPairedClick 预警行在场（长按后配对 CLICK 未到的留痕）");
		Assert.isTrue(c3.indexOf("src=armed-residue") != -1 && c3.indexOf("cursor=CursorArrow") != -1 && c3.indexOf(TOOL_JOINED) != -1,
			"C3 判据：残留吞灭 + 光标仍是箭头（ToolBar.hx:294 的换装链没走到）+ 命中链是工具栏按钮");
		Assert.equals('click cursor=CursorHand chain=${CROP_JOINED}', c4,
			"C4 判据：CLICK 放行 + 命中叶子是作物 clip（路由门 FarmLandsView.hx:846-858 没过）");
	}

	// —— 事件量与分级 ——

	// 普通点按恰两行（手势行 + CLICK 行，皆 DEBUG）——issue「事件量控制：
	// 正常手势一行」的读法（裁决登记见模型类头：手势汇总一行 + CLICK 行
	// 是 issue 另一条独立要求的落点，~2 行/次点按）。坐标/时长渲染：小数
	// Std.int 截断、负坐标同截断、dur=up-down 毫秒差
	public function test_plain_tap_volume_and_coord_duration_rendering() {
		var a = new TouchGestureAuditModel();
		a.onDown(512.9, -3.7, LAND_CHAIN, 1000);
		a.onUp(1024.2, 89.9, 1090);
		a.onClick("CursorHand", LAND_CHAIN, false, false);
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, 'gesture down=(512,-3) up=(1024,89) dur=90ms tip=0 chain=${LAND_JOINED}'),
			line(DiagLog.LEVEL_DEBUG, 'click cursor=CursorHand chain=${LAND_JOINED}')
		], a.drainLines(), "普通点按恰两行，皆 DEBUG；坐标 Std.int 截断（512.9→512、-3.7→-3）");
	}

	// Tip 手势行 INFO（值得注意的一次用户操作，net 收口行同级——//
	// handbook/architecture/diag-log.md 分级惯例）；配对 CLICK 未到时**不**
	// 即时冲账（延迟冲账：等下一发 fed 事件——登记缺口在模型类头）
	public function test_tip_gesture_line_is_info_and_flush_is_deferred() {
		var a = new TouchGestureAuditModel();
		a.onDown(512, 300, LAND_CHAIN, 1000);
		a.onTipFired();
		a.onUp(512, 300, 1600);
		Assert.same([
			line(DiagLog.LEVEL_INFO, 'gesture down=(512,300) up=(512,300) dur=600ms tip=1 chain=${LAND_JOINED}')
		], a.drainLines(), "Tip 手势恰一行 INFO；无后续 fed 事件时不冲 noPairedClick（延迟冲账登记）");
	}

	// —— noPairedClick 的两个冲账口 ——

	// 冲账口 1（正常路径）：下一发**按下**先到——C2/C3 表行已钉，此处钉
	// 冲账口 2：杂散 up（无 open 手势）也冲账——防御位（wiring 在拦截链上
	// 会看到无配对 down 的 up），先冲 noPairedClick 再弃、不出手势行
	public function test_stray_up_flushes_pending_no_paired_click() {
		var a = new TouchGestureAuditModel();
		a.onDown(512, 300, LAND_CHAIN, 1000);
		a.onTipFired();
		a.onUp(560, 300, 1600);
		a.drainLines();
		a.onUp(999, 999, 2000);
		Assert.same([
			line(DiagLog.LEVEL_WARN, 'noPairedClick down=(512,300) up=(560,300) dur=600ms chain=${LAND_JOINED}')
		], a.drainLines(), "杂散 up 先冲 noPairedClick 再弃，不出手势行");
	}

	// —— 杂散/防御位 ——

	// 无 open 手势的杂散 tip/up 静默弃；无前导手势的 CLICK 照常一行（无吞
	// 灭即普通 CLICK 行）；脱钩吞灭 CLICK（无任何 Tip 手势前导、
	// gestureSwallowed 却为 true）归 armed-residue——「否则」支（// issue
	// #382 裁决登记：正确代码不可达，真机报上来即候选 2/3 形态）
	public function test_stray_inputs_are_inert() {
		var a = new TouchGestureAuditModel();
		a.onTipFired();
		a.onUp(10, 10, 100);
		a.onClick("CursorHand", LAND_CHAIN, false, false);
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, 'click cursor=CursorHand chain=${LAND_JOINED}')
		], a.drainLines(), "杂散 tip/up 静默弃；无前导手势的未吞 CLICK 恰一行");

		var b = new TouchGestureAuditModel();
		b.onClick("CursorHand", LAND_CHAIN, true, false);
		Assert.same([
			line(DiagLog.LEVEL_WARN, 'click swallowed src=armed-residue cursor=CursorHand chain=${LAND_JOINED}')
		], b.drainLines(), "脱钩吞灭 CLICK 归 armed-residue（CLICK 行吞灭与否都消费配对记账，此处无账可配）");
	}

	// onClick 无论吞灭与否都消费配对记账；未吞的消费是静默的（原生不可达
	// 形态——出过 Tip 的手势其配对 CLICK 必被吞；防御性定死，避免一笔
	// pending 泄漏给后续无关 CLICK 误归 long-press）
	public function test_unswallowed_click_silently_consumes_pending() {
		var a = new TouchGestureAuditModel();
		a.onDown(512, 300, LAND_CHAIN, 1000);
		a.onTipFired();
		a.onUp(512, 300, 1600);
		a.drainLines();
		a.onClick("CursorHand", LAND_CHAIN, false, false);
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, 'click cursor=CursorHand chain=${LAND_JOINED}')
		], a.drainLines(), "未吞 CLICK 静默消费配对记账（不出 noPairedClick、不归来源）");
		a.onDown(400, 200, LAND_CHAIN_B, 3000);
		Assert.same([], a.drainLines(), "记账已被消费：新按下不再冲 noPairedClick");
	}

	// down 未 up 又来 down（原生不可达）：未完成手势静默替换、不出手势行
	public function test_incomplete_gesture_is_silently_replaced() {
		var a = new TouchGestureAuditModel();
		a.onDown(10, 10, LAND_CHAIN, 1000);
		a.onDown(20, 20, LAND_CHAIN_B, 2000);
		a.onUp(20, 20, 2050);
		a.onClick("CursorHand", LAND_CHAIN_B, false, false);
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, 'gesture down=(20,20) up=(20,20) dur=50ms tip=0 chain=${LAND_B_JOINED}'),
			line(DiagLog.LEVEL_DEBUG, 'click cursor=CursorHand chain=${LAND_B_JOINED}')
		], a.drainLines(), "只结第二笔手势的账；第一笔未完成不出行");
	}

	// —— unknown 渲染 ——

	// cursor 空/null、链 null/空表 → unknown（// DiagLog.writeSessionHeader
	// 的 device=unknown 先例；防御位：wiring 读不到光标名时 feed null 不炸）
	public function test_unknown_cursor_and_empty_chain_render() {
		var a = new TouchGestureAuditModel();
		a.onDown(10, 10, null, 1000);
		a.onUp(10, 10, 1050);
		a.onClick(null, [], false, false);
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, "gesture down=(10,10) up=(10,10) dur=50ms tip=0 chain=unknown"),
			line(DiagLog.LEVEL_DEBUG, "click cursor=unknown chain=unknown")
		], a.drainLines());
	}

	// —— 命中链段构造（wiring 的静态纯函数面）——

	// 表驱动：name 手名照抄（候选 4 判据段）；instanceN 自动名（openfl
	// DisplayObject.hx:1151）换类名（候选 3 判据段——按钮实例无手名）；皆
	// 缺 unknown
	public function test_chain_segment_table() {
		var cases:Array<{name:String, typeName:String, expected:String, why:String}> = [
			{name: "__FarmlandItem__2.3", typeName: "mc.view.farm.FarmLandItem", expected: "__FarmlandItem__2.3", why: "手名可辨识 → 照抄（FarmLandsView.hx:145 手名段）"},
			{name: "instance17", typeName: "module.uitools.widgets.ToolBar", expected: "module.uitools.widgets.ToolBar", why: "openfl 自动名不可辨识 → 类名（DisplayObject.hx:1151）"},
			{name: "instance007", typeName: "T", expected: "T", why: "instance+数字（含前导零）按自动名形态 → 类名"},
			{name: "instanceX", typeName: "T", expected: "instanceX", why: "instance 后非纯数字不是自动名形态 → 保留 name"},
			{name: "instance", typeName: "T", expected: "instance", why: "无数字后缀不是自动名形态 → 保留 name"},
			{name: null, typeName: "mc.view.common.SomeClip", expected: "mc.view.common.SomeClip", why: "无名 → 类名"},
			{name: "", typeName: "mc.view.common.SomeClip", expected: "mc.view.common.SomeClip", why: "空名 → 类名"},
			{name: null, typeName: null, expected: "unknown", why: "两者皆缺 → unknown"},
			{name: "", typeName: null, expected: "unknown", why: "空名无类名 → unknown"}
		];
		for (c in cases) {
			Assert.equals(c.expected, TouchGestureAuditModel.chainSegment(c.name, c.typeName), c.why);
		}
	}

	// —— 拷贝语义 ——

	// drainLines 返回数组归调用方：已交付的首批不得被后续手势串入
	// （TouchGestureModel.drainActions 同款纪律——实现若图省事交内部缓冲，
	// 消费方的「恰 N 行」对拍全乱）
	public function test_drain_returns_caller_owned_copy() {
		var a = new TouchGestureAuditModel();
		a.onDown(10, 10, LAND_CHAIN, 1000);
		a.onUp(10, 10, 1100);
		var batch = a.drainLines();
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, 'gesture down=(10,10) up=(10,10) dur=100ms tip=0 chain=${LAND_JOINED}')
		], batch, "首批恰一行");
		a.onDown(20, 20, LAND_CHAIN_B, 2000);
		a.onUp(20, 20, 2100);
		a.drainLines(); // 第二批产生并取走
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, 'gesture down=(10,10) up=(10,10) dur=100ms tip=0 chain=${LAND_JOINED}')
		], batch, "已交付的首批不得被后续手势串入（拷贝语义）");
	}
}
