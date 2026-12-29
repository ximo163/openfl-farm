package shim;

import utest.Assert;

/**
 * shim.TouchGestureAuditModel 常显回报（onPersistentTipFired，// issue #440）
 * 的纯逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：#382 手势审计核新增的常显 Tip 回报路——wiring 在泵出
 * SynthOverPersistent 时调 onPersistentTipFired（长按的 onTipFired 在泵出
 * SynthOver 时调，TouchInputRuntime.pump 两 case）。需求源 // issue #440
 * 审计行：「#382 现词表把 SynthOver 记 tip=1——含义『长按出过提示，点击会被
 * 吞』。常显目标不吞点击，不得误记长按。常显手势的判据行格式 agent 自选，
 * 需登记」——词表裁决登记在测试注释与模型侧 stub 头注：
 *  - 手势行 tip 段记 `persist`（长按记 1）：`gesture down=(xi,yi) up=(xu,yu)
 *    dur=<ms>ms tip=persist chain=<链>`，行分级 INFO（与长按 Tip 手势同级
 *    ——值得注意的一次用户操作，TouchGestureAuditModel.hx 类头「分级」节
 *    net 收口行同位惯例）；
 *  - 不武装配对账（pending 恒 null）：常显手势的配对 CLICK 不被吞
 *    （spec/interaction-map.json hover-detect 修订条原文「点击原有的工具动作
 *    （收获/播种/铲地等）照常执行，不被吞掉」）且可能压根不来（落点偏出
 *    目标原生不产 CLICK），下一发 fed 事件冲出 noPairedClick 是假预警——
 *    该 WARN 行的判据面是 #382 候选 2「长按吞灭配对」，被常显手势触发就是
 *    误导四候选裁决；
 *  - 配对 CLICK 到达 = 普通 DEBUG click 行（gestureSwallowed 恒 false）——
 *    模型类头「未吞的消费是静默的（原生不可达）」的登记自常显起过时：未吞
 *    的配对消费成为常态路径，静默行为照旧（行本就完整）；
 *  - 无 open 手势的杂散回报静默弃（防御位与 onTipFired 同形，类头「防御位」
 *    节）。
 *
 * 链/坐标词表沿用 TouchGestureAuditModelTest 同源形态（__FarmlandItem__<r>.<c>
 * 是 FarmLandsView.hx:145 的手名段、__crop__ 是地块子件段——#382 候选 4 的
 * 判据面）；时钟喂合成值不读真实时间（TouchGestureModelTest 同款纪律）。
 * onPersistentTipFired 是**增量**方法——既有 onTipFired/tip=1 行为一字不
 * 动（test/shim/TouchGestureAuditModelTest.hx 既有全绿为证），长按的
 * noPairedClick WARN 机械不在本文件重钉。
 */
class TouchGestureAuditPersistentTest {
	// 根→叶命中链令牌（renderChain join("/")，段格式见 chainSegment）
	private static final LAND_CHAIN:Array<String> = ["Stage", "FarmLayer", "__FarmlandItem__1.1"];
	private static final LAND_JOINED:String = "Stage/FarmLayer/__FarmlandItem__1.1";
	private static final CROP_CHAIN:Array<String> = ["Stage", "FarmLayer", "__FarmlandItem__1.1", "__crop__"];
	private static final CROP_JOINED:String = "Stage/FarmLayer/__FarmlandItem__1.1/__crop__";
	private static final OTHER_CHAIN:Array<String> = ["Stage", "FarmLayer", "instance17"];

	public function new() {}

	// —— 手势行词表（// issue #440「格式 agent 自选，需登记」的登记面）——

	// 常显 Tip 手势行记 tip=persist、INFO 级；长按对照行记 tip=1（既有词表，
	// // issue #382 行格式节）。坐标 Std.int 截断、dur=两 timerMs 差值——行
	// 的其余段与既有手势行逐字同形（TouchGestureAuditModel.hx:190-197）
	public function test_persistent_tip_gesture_line_renders_persist() {
		var cases:Array<{report:String, tip:String, why:String}> = [
			{report: "long", tip: "1", why: "长按出 Tip 的手势行 tip=1、INFO（既有词表对照行——常显不得占用 tip=1）"},
			{report: "persist", tip: "persist", why: "常显轻点的手势行 tip=persist（// issue #440 登记词表——不吞点击不得误记长按）"}
		];
		for (c in cases) {
			var model = new TouchGestureAuditModel();
			model.onDown(120.4, 80.9, LAND_CHAIN, 1000);
			if (c.report == "long") {
				model.onTipFired();
			} else {
				model.onPersistentTipFired();
			}
			model.onUp(125.2, 82.7, 1150);
			Assert.same([{level: DiagLog.LEVEL_INFO, category: DiagLog.CAT_GESTURE,
				message: "gesture down=(120,80) up=(125,82) dur=150ms tip=" + c.tip
					+ " chain=" + LAND_JOINED}],
				model.drainLines(), c.why);
		}
	}

	// —— 不武装配对账 ——

	// 常显 Tip 手势不武装 pending：下一发 fed 事件（新按下）不冲 noPairedClick
	// WARN——常显的配对 CLICK 不被吞、可能压根不来（落点偏出目标原生不产
	// CLICK），预警行属于长按（#382 候选 2 的前提形态），被常显触发即假预警。
	// 对照：长按的 noPairedClick 冲账已由 test/shim/
	// TouchGestureAuditModelTest.hx 钉死，不在本文件重钉
	public function test_persistent_tip_does_not_arm_no_paired_click_pending() {
		var model = new TouchGestureAuditModel();
		model.onDown(120, 80, LAND_CHAIN, 1000);
		model.onPersistentTipFired();
		model.onUp(125, 82, 1150);
		Assert.equals(1, model.drainLines().length, "常显手势恰一行手势行——无配对账");
		// 下一发 fed 事件先到（未配对的 CLICK 没来也不算异常）：只出新手势
		// 自己的手势行，无 noPairedClick
		model.onDown(50, 50, OTHER_CHAIN, 2000);
		model.onUp(60, 55, 2100);
		var second = model.drainLines();
		Assert.equals(1, second.length, "后续手势恰一行——无 noPairedClick 冲账");
		Assert.equals(DiagLog.LEVEL_DEBUG, second[0].level, "后续普通手势是 DEBUG 手势行");
		Assert.isTrue(StringTools.startsWith(second[0].message, "gesture "), "后续行是手势行不是预警行");
		Assert.isTrue(second[0].message.indexOf("tip=0") >= 0, "后续手势 tip=0（常显未污染它）");
	}

	// 常显手势的配对 CLICK 到达＝普通未吞 DEBUG click 行（gestureSwallowed
	// 恒 false）——模型类头「未吞的消费是静默的（原生不可达）」自常显起过时
	// 的登记面：这条路径是常态，行照旧静默完整
	public function test_persistent_tip_paired_click_is_plain_unswallowed_line() {
		var model = new TouchGestureAuditModel();
		model.onDown(120, 80, LAND_CHAIN, 1000);
		model.onPersistentTipFired();
		model.onUp(125, 82, 1150);
		Assert.equals(1, model.drainLines().length, "先结常显手势行");
		model.onClick("CursorHand", CROP_CHAIN, false, false);
		Assert.same([{level: DiagLog.LEVEL_DEBUG, category: DiagLog.CAT_GESTURE,
			message: "click cursor=CursorHand chain=" + CROP_JOINED}],
			model.drainLines(), "配对 CLICK 未吞——普通 DEBUG click 行，不带 swallowed 段");
	}

	// —— 防御位 ——

	// 无 open 手势的杂散常显回报静默弃（防御位与 onTipFired 同形——wiring
	// 拦截链上无配对 down 的回报不可达、单测钉静默不炸），不留痕：后续手势
	// 行照常 tip=0
	public function test_stray_persistent_tip_without_open_gesture_is_dropped() {
		var model = new TouchGestureAuditModel();
		model.onPersistentTipFired();
		Assert.same([], model.drainLines(), "无 open 手势的杂散常显回报静默弃");
		model.onDown(120, 80, LAND_CHAIN, 1000);
		model.onUp(125, 82, 1150);
		var lines = model.drainLines();
		Assert.equals(1, lines.length, "后续手势恰一行");
		Assert.isTrue(lines[0].message.indexOf("tip=0") >= 0, "杂散回报不留痕——后续手势行 tip=0");
	}
}
