package shim;

import shim.DiagLog;
import utest.Assert;

/**
 * shim.LandPickAuditModel（// issue #383：入场收获提醒审计判定核）的纯逻辑
 * 契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：把 FarmLandsView.onDataInitialized 三门闸 / showPickIcon 调用
 * 与放置结果 / reGetOutput-onReGetOutput 网络轮的观测喂进去、产出可区分
 * issue #383 四态的日志行三元组 {level, category, message} 的判定核。
 * 原版没有此层（平台胶水，// issue #383），行为需求以 issue 正文
 * 「日志行设计 agent 自决+登记，判据完备性进测试」为准——本测试就是
 * 那个「判据完备性」：三门各构造一种输入（验收 1 原文），断言日志行可
 * 区分「门吃了 / 早退了 / 数据晚到 / 放置失败」四态。
 *
 * 四态（issue #383 候选机制与判据的对应）：
 *  早退 候选 2（m_items 空判）——判据：entryEarlyExit 行（dataLands>0 且
 *    items=0 ＝数据先于瓦片到达的机器证据），门闸/调用/放置行全缺席
 *    （:715 return 后 :745-751 全不可达——缺席即证据）；
 *  门吃了 候选 1（首要嫌疑：hitTestPoint 触屏错配）——判据：
 *    entryGates swallowed gate=hitTest 行 + 当下 mouse 坐标（触屏＝最后
 *    一次触点，落进工具层命中区即吞——坐标就是错配证据本体）；wild 闸
 *    同族行 gate=wild 区分；两吞闸形态都无 pickCall 行；
 *  数据晚到 候选 3（get-output 网络轮）——判据：过闸 + 放置行
 *    count=0 mature>0 + getOutput req/rsp 行的时间对照（issue 原文
 *    「请求/响应时间戳 + onDataInitialized 的门结果对照」——rsp 行的
 *    dur 是迟到时长的单行读数）；
 *  放置失败 剩余形态（门全过、icon 仍未挂上）——判据：过闸 +
 *    count=0 mature>0 的 WARN 放置行、**无**网络轮行（数据不缺、轮不在
 *    途——与数据晚到同形不同因，区分全靠网络行在场与否）。
 *  另钉对照两行：正常放置（count=1）与无成熟地（count=0 mature=0 ——
 *  正确无提醒，DEBUG 不狼叫：狼叫会让真异常行失去信号量）。
 *
 * 夹具词汇的出处（真名照抄，不用编造值）：
 *  - items=18：// src/module/mainScene/farmLand/FarmLandsView.hx:567
 *    createLandTiles(6, 3) 的 6×3＝18 块瓦（m_items 长度的真值）。
 *  - 放置层类名 "module.mainScene.farmLand.FarmLandsView"：//
 *    FarmLandsView.hx:570 `new LandPickIcon(this, …)` —— 挂载父即视图
 *    实例；实例名是 openfl 自动名（// openfl/display/DisplayObject.hx:1151
 *    "instance"+N，attachLayer 换类名）。
 *  - 三门闸语义：// FarmLandsView.hx:745-750（_loc8_＝getLayerByName
 *    (LAYER_TOOLS) 的 hitTestPoint(mouseX, mouseY) 吞闸 + isInWildStage
 *    同判）——门闸行的字段面逐字对应这两行代码的观测值。
 *  - 早退两口：// FarmLandsView.hx:712-714（载荷空）/ :715-717（瓦片
 *    未建）——dataLands/items 两值齐带才能区分两形。
 *  - 网络轮 feed 顺序（数据晚到场景）：// FarmLandModel.hx:900-904
 *    setUserFarmData 先派 EVENT_INITIALZED（同步走完 onDataInitialized
 *    的门闸+调用+放置）再 reGetOutput 发请求——放置行在前、req 行在后
 *    是真实时序，不是测试任意排序。
 *  - dur 值与 timerMs：合成值（单测不读真实时间的既有纪律，wiring 喂
 *    As3.getTimer()）；地块号 3/5/7/9 同为合成值。
 *  - 分级 DEBUG/WARN：// handbook/architecture/diag-log.md 既有惯例
 *    （issue「事件量按 DiagLog 分级惯例」原文）——常态观测 DEBUG、
 *    吞闸/早退/缺位 WARN。
 *  - 类别与判词登记在 DiagLog（CAT_LANDPICK + GATE_HITTEST/GATE_WILD
 *    两词，本单新增）；na/unknown 渲染 // DiagLog.writeSessionHeader 的
 *    device=unknown 先例。
 *
 * 归 implement、不进单测的面：FarmLandsView/FarmLandModel 汇聚点接线
 * （每处一行 PORT-NOTE 打点 + feed 后即 drain）、mature 在扫描遍历里的
 * 计数实现、真机复现与日志导出（issue 验收 2，所有者侧——本容器无真机）。
 * 时钟全喂合成 timerMs，不读真实时间不 sleep（TouchGestureAuditModelTest
 * 同款纪律）。
 */
class LandPickAuditModelTest {
	public function new() {}

	// —— 夹具 ——

	/** 挂载父类名（attachLayer 的类名支——FarmLandsView.hx:570 的真实挂载父）。 */
	static inline var VIEW_TYPE:String = "module.mainScene.farmLand.FarmLandsView";

	/** 期望行构造：category 恒 CAT_LANDPICK（词表消费，防拼写漂移面同 DiagLog 各汇聚点）。 */
	static function line(level:String, message:String):{level:String, category:String, message:String} {
		return {level: level, category: DiagLog.CAT_LANDPICK, message: message};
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

	/** 行集里是否存在含 needle 的行（缺席即证据类断言用）。 */
	static function hasLineContaining(lines:Array<{level:String, category:String, message:String}>, needle:String):Bool {
		return firstMessageContaining(lines, needle) != "";
	}

	// —— 常量词表 ——

	// 入场提醒类别 + 三门吞闸两判词（// issue #383：判据面主判词，登记在
	// DiagLog 与 SWALLOW_ 同位——打点侧不许手拼；"hitTest" 是首要嫌疑
	// 闸的名、"wild" 是同族闸的名，拼写漂移=判据失效）
	public function test_vocabulary_landpick_category_and_gate_words() {
		Assert.equals("landpick", DiagLog.CAT_LANDPICK);
		Assert.equals("hitTest", DiagLog.GATE_HITTEST);
		Assert.equals("wild", DiagLog.GATE_WILD);
	}

	// —— 四态场景 feed（验收 1：三门各构造一种输入 + 网络轮 + 放置两对照）——

	// 早退·候选 2（数据先于瓦片到达）：EVENT_INITIALZED 派发时 m_items
	// 还是空表（瓦片 :567-570 在 ADDED_TO_STAGE 才建）→ :715 静默 return。
	// dataLands=12>0 且 items=0 ＝该候选的机器证据
	static function feedEarlyExitDataBeforeTiles(a:LandPickAuditModel):Void {
		a.onEntryEarlyExit(12, 0);
	}

	// 早退·:712 形态（瓦片已建、事件载荷空）：items=18 但 dataLands=na
	// （载荷推不出地块数）——与候选 2 形态同行不同值，须可区分
	static function feedEarlyExitNullPayload(a:LandPickAuditModel):Void {
		a.onEntryEarlyExit(-1, 18);
	}

	// 门吃了·候选 1（首要嫌疑：hitTestPoint 触屏错配）：触屏上 mouseX/Y＝
	// 最后一次触点，此处落进 LAYER_TOOLS 命中区（hit=1）→ _loc7_=false →
	// showPickIcon 不被调。坐标带小数是刻意的——钉 Std.int 截断渲染
	// （512.9→512，小数噪点无判据价值）
	static function feedGateSwallowedByHitTest(a:LandPickAuditModel):Void {
		a.onEntryGates(18, true, 512.9, 700.4, false);
	}

	// 门吃了·wild 闸（同族、设计内但须留痕才能与 hitTest 闸区分）：
	// 负坐标同截断（-3.7→-3）
	static function feedGateSwallowedByWild(a:LandPickAuditModel):Void {
		a.onEntryGates(18, false, -3.7, 89.9, true);
	}

	// 数据晚到·候选 3（get-output 网络轮）：入场时成熟地 _output==0、
	// 放置行 count=0 mature=3（该在不在）；网络轮回包（rsp dur=312ms）
	// 后某条路径重跑扫描、icon 姗姗挂上。feed 顺序＝FarmLandModel.hx:
	// 900-904 的真实时序（EVENT_INITIALZED 同步走完放置才发请求）
	static function feedDataLateViaGetOutputRound(a:LandPickAuditModel):Void {
		a.onEntryGates(18, false, 512.9, 300.2, false);
		a.onPickIconCall(true);
		// mature=3：三块成熟地（_step==5），扫描完整跑完无一可摘
		a.onPickIconPlaced(0, 3, null, null);
		a.onGetOutputSent(5, 4100);
		a.onGetOutputResponse(5, 4412);
		// 网络轮落地后的重扫：count=1 早退路径的 mature 是前缀计数
		// （契约：无判据用途、照喂照记）
		a.onPickIconCall(true);
		a.onPickIconPlaced(1, 1, "instance12", VIEW_TYPE);
	}

	// 放置失败（门全过、数据不缺、轮不在途、icon 仍未挂）：无任何
	// getOutput 行是它与「数据晚到」的全部区分——真机日志里这行组合
	// 出现即坐实放置机构本身失灵（素材/挂载通道），修复另立项
	static function feedPlacementFailed(a:LandPickAuditModel):Void {
		a.onEntryGates(18, false, 512, 300, false);
		a.onPickIconCall(true);
		a.onPickIconPlaced(0, 3, null, null);
	}

	// 对照 1：正常放置（门过、第一块可摘地挂上、行全 DEBUG 不狼叫）
	static function feedNormalPlacement(a:LandPickAuditModel):Void {
		a.onEntryGates(18, false, 512, 300, false);
		a.onPickIconCall(true);
		a.onPickIconPlaced(1, 1, "instance12", VIEW_TYPE);
	}

	// 对照 2：无成熟地（count=0 mature=0——正确无提醒，DEBUG；狼叫会让
	// WARN 行失去信号量，真机日志里 WARN＝该在而不在）
	static function feedNothingMature(a:LandPickAuditModel):Void {
		a.onEntryGates(18, false, 512, 300, false);
		a.onPickIconCall(true);
		a.onPickIconPlaced(0, 0, null, null);
	}

	// 场景→完整行集（判据完备性测试的观测面）
	static function runFeed(feed:LandPickAuditModel->Void):Array<{level:String, category:String, message:String}> {
		var a = new LandPickAuditModel();
		feed(a);
		return a.drainLines();
	}

	// 表驱动：七行（早退两形 / 三门后两门各一吞 / 四态 / 两对照），每行
	// 断言完整行集（级别、顺序、逐字格式都钉——格式是 agent 自决+登记面，
	// 登记值即此表）
	public function test_four_state_scenario_table() {
		var cases:Array<{name:String, feed:LandPickAuditModel->Void, expected:Array<{level:String, category:String, message:String}>}> = [
			{
				name: "早退·候选 2：数据先于瓦片到达——恰一行 WARN，门闸/调用/放置全缺席",
				feed: feedEarlyExitDataBeforeTiles,
				expected: [
					line(DiagLog.LEVEL_WARN, "entryEarlyExit dataLands=12 items=0")
				]
			},
			{
				name: "早退·:712 形态：瓦片已建但载荷空——dataLands=na 与候选 2 可区分",
				feed: feedEarlyExitNullPayload,
				expected: [
					line(DiagLog.LEVEL_WARN, "entryEarlyExit dataLands=na items=18")
				]
			},
			{
				name: "门吃了·hitTest 闸（首要嫌疑）：WARN + 当下触点坐标（错配证据本体），无 pickCall",
				feed: feedGateSwallowedByHitTest,
				expected: [
					line(DiagLog.LEVEL_WARN, "entryGates swallowed gate=hitTest items=18 hit=1 mouse=(512,700) wild=0")
				]
			},
			{
				name: "门吃了·wild 闸：gate=wild 与 hitTest 闸区分；负坐标同截断",
				feed: feedGateSwallowedByWild,
				expected: [
					line(DiagLog.LEVEL_WARN, "entryGates swallowed gate=wild items=18 hit=0 mouse=(-3,89) wild=1")
				]
			},
			{
				name: "数据晚到·候选 3：过闸 + count=0 mature=3 WARN + 网络轮行 + 迟到挂上",
				feed: feedDataLateViaGetOutputRound,
				expected: [
					line(DiagLog.LEVEL_DEBUG, "entryGates pass items=18 hit=0 mouse=(512,300) wild=0"),
					line(DiagLog.LEVEL_DEBUG, "pickCall show=1"),
					line(DiagLog.LEVEL_WARN, "pickPlaced count=0 mature=3 layer=na"),
					line(DiagLog.LEVEL_DEBUG, "getOutput req land=5"),
					line(DiagLog.LEVEL_DEBUG, "getOutput rsp land=5 dur=312ms"),
					line(DiagLog.LEVEL_DEBUG, "pickCall show=1"),
					line(DiagLog.LEVEL_DEBUG, "pickPlaced count=1 mature=1 layer=" + VIEW_TYPE)
				]
			},
			{
				name: "放置失败：过闸 + count=0 mature=3 WARN，无网络行（与数据晚到的全部区分）",
				feed: feedPlacementFailed,
				expected: [
					line(DiagLog.LEVEL_DEBUG, "entryGates pass items=18 hit=0 mouse=(512,300) wild=0"),
					line(DiagLog.LEVEL_DEBUG, "pickCall show=1"),
					line(DiagLog.LEVEL_WARN, "pickPlaced count=0 mature=3 layer=na")
				]
			},
			{
				name: "对照·正常放置：全 DEBUG，放置行带层名",
				feed: feedNormalPlacement,
				expected: [
					line(DiagLog.LEVEL_DEBUG, "entryGates pass items=18 hit=0 mouse=(512,300) wild=0"),
					line(DiagLog.LEVEL_DEBUG, "pickCall show=1"),
					line(DiagLog.LEVEL_DEBUG, "pickPlaced count=1 mature=1 layer=" + VIEW_TYPE)
				]
			},
			{
				name: "对照·无成熟地：count=0 mature=0 是正确无提醒（DEBUG 不狼叫）",
				feed: feedNothingMature,
				expected: [
					line(DiagLog.LEVEL_DEBUG, "entryGates pass items=18 hit=0 mouse=(512,300) wild=0"),
					line(DiagLog.LEVEL_DEBUG, "pickCall show=1"),
					line(DiagLog.LEVEL_DEBUG, "pickPlaced count=0 mature=0 layer=na")
				]
			}
		];
		for (c in cases) {
			var a = new LandPickAuditModel();
			c.feed(a);
			Assert.same(c.expected, a.drainLines(), c.name);
			Assert.same([], a.drainLines(), c.name + "——drain 一次性取空");
		}
	}

	// 判据完备性（issue 验收 1 的「断言日志行可区分四态」本体）：四态行集
	// 两两可区分——早退行独占、两吞闸行靠 gate 判词区分、吞闸态无调用行
	// （缺席即证据）、数据晚到与放置失败同形不同因靠网络行在场区分
	public function test_four_state_lines_discriminate() {
		var early = runFeed(feedEarlyExitDataBeforeTiles);
		var hit = runFeed(feedGateSwallowedByHitTest);
		var wild = runFeed(feedGateSwallowedByWild);
		var late = runFeed(feedDataLateViaGetOutputRound);
		var failed = runFeed(feedPlacementFailed);

		// 早退：早退行在场；门闸/调用/放置全缺席（:715 return 后
		// :745-751 全不可达——缺席即证据）
		Assert.isTrue(hasLineContaining(early, "entryEarlyExit"), "早退判据行在场");
		Assert.isFalse(hasLineContaining(early, "entryGates"), "早退不评估后两门");
		Assert.isFalse(hasLineContaining(early, "pickCall"), "早退不调 showPickIcon（缺席即证据）");
		Assert.isFalse(hasLineContaining(early, "pickPlaced"), "早退无放置行");

		// 门吃了：吞闸行在场且两闸靠 gate 判词区分；坐标段在场（触屏错配
		// 的证据本体——真机日志对照 LAYER_TOOLS 命中区读它）；无调用行
		// （showPickIcon 不被调是「被门吃了」与「放置失败」的分界）
		var hitLine = firstMessageContaining(hit, "entryGates");
		var wildLine = firstMessageContaining(wild, "entryGates");
		Assert.isTrue(hitLine.indexOf("swallowed gate=hitTest") != -1, "hitTest 闸判词");
		Assert.isTrue(wildLine.indexOf("swallowed gate=wild") != -1, "wild 闸判词");
		Assert.isFalse(hitLine == wildLine, "两吞闸行靠 gate 判词区分（判词缺席则此断言红）");
		Assert.isTrue(hitLine.indexOf("mouse=(512,700)") != -1, "hitTest 吞闸行带当下触点坐标（候选 1 判据值）");
		Assert.isFalse(hasLineContaining(hit, "pickCall"), "吞闸不调 showPickIcon（与放置失败的分界）");
		Assert.isFalse(hasLineContaining(wild, "pickCall"), "wild 吞闸同样不调");

		// 数据晚到 vs 放置失败：两行集同有「过闸 + count=0 mature>0 的
		// WARN 放置行」，区分全靠网络轮行在场与否（issue 原文判据
		// 「请求/响应时间戳 + 门结果对照」的测试面）
		Assert.isTrue(hasLineContaining(late, "pickPlaced count=0 mature=3"), "数据晚到：该在而不在的放置行");
		Assert.isTrue(hasLineContaining(failed, "pickPlaced count=0 mature=3"), "放置失败：同形放置行");
		Assert.isTrue(hasLineContaining(late, "getOutput rsp land=5 dur=312ms"), "数据晚到：网络轮行在场（迟到时长单行读数）");
		Assert.isFalse(hasLineContaining(failed, "getOutput"), "放置失败：无网络行——与数据晚到的全部区分");
		Assert.isTrue(hasLineContaining(late, "entryGates pass"), "数据晚到：门结果行在场（对照的另一半）");
		Assert.isTrue(hasLineContaining(failed, "entryGates pass"), "放置失败：门结果行在场");
	}

	// —— getOutput 网络轮的 dur 配对 ——

	// 表驱动：单块 / 多块乱序回包各配各的 / 同块重发覆盖配对（reGetOutput
	// 可重入——FarmLandModel.hx:1630 onGetOutput 应答后再发一轮）/ 脱钩
	// 回包 dur=na（防御位：无前导 req 不炸）
	public function test_get_output_round_pairing_table() {
		var cases:Array<{name:String, feed:LandPickAuditModel->Void, expected:Array<{level:String, category:String, message:String}>}> = [
			{
				name: "单块：dur＝rsp 与 req 的 timerMs 差",
				feed: function(a:LandPickAuditModel):Void {
					a.onGetOutputSent(5, 1000);
					a.onGetOutputResponse(5, 1312);
				},
				expected: [
					line(DiagLog.LEVEL_DEBUG, "getOutput req land=5"),
					line(DiagLog.LEVEL_DEBUG, "getOutput rsp land=5 dur=312ms")
				]
			},
			{
				name: "多块乱序回包：各配各的 req（成熟地多时是一串网络轮）",
				feed: function(a:LandPickAuditModel):Void {
					a.onGetOutputSent(3, 1000);
					a.onGetOutputSent(9, 1000);
					a.onGetOutputResponse(9, 1140);
					a.onGetOutputResponse(3, 1500);
				},
				expected: [
					line(DiagLog.LEVEL_DEBUG, "getOutput req land=3"),
					line(DiagLog.LEVEL_DEBUG, "getOutput req land=9"),
					line(DiagLog.LEVEL_DEBUG, "getOutput rsp land=9 dur=140ms"),
					line(DiagLog.LEVEL_DEBUG, "getOutput rsp land=3 dur=500ms")
				]
			},
			{
				name: "同块重发：最近一发覆盖配对（刷新重入 reGetOutput 形态）",
				feed: function(a:LandPickAuditModel):Void {
					a.onGetOutputSent(5, 1000);
					a.onGetOutputSent(5, 2000);
					a.onGetOutputResponse(5, 2100);
				},
				expected: [
					line(DiagLog.LEVEL_DEBUG, "getOutput req land=5"),
					line(DiagLog.LEVEL_DEBUG, "getOutput req land=5"),
					line(DiagLog.LEVEL_DEBUG, "getOutput rsp land=5 dur=100ms")
				]
			},
			{
				name: "脱钩回包：无前导 req 渲染 dur=na（防御位不炸）",
				feed: function(a:LandPickAuditModel):Void {
					a.onGetOutputResponse(7, 900);
				},
				expected: [
					line(DiagLog.LEVEL_DEBUG, "getOutput rsp land=7 dur=na")
				]
			}
		];
		for (c in cases) {
			var a = new LandPickAuditModel();
			c.feed(a);
			Assert.same(c.expected, a.drainLines(), c.name);
		}
	}

	// —— showPickIcon 的 show 参数渲染（非入场调用位同口过——health 模式
	// :591 的 show=false 形态行不误读为入场）——
	public function test_pick_call_renders_show_flag() {
		var a = new LandPickAuditModel();
		a.onPickIconCall(false);
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, "pickCall show=0")
		], a.drainLines(), "show=false 照记（// FarmLandsView.hx:591 onShowPickIcon 的 healthMode=false 形态）");
	}

	// —— 放置层名构造（wiring 的静态纯函数面）——

	// 表驱动：手名照抄 / openfl 自动名（DisplayObject.hx:1151）换类名 /
	// 皆缺 unknown——TouchGestureAuditModel.chainSegment 同规则同款
	public function test_attach_layer_table() {
		var cases:Array<{name:String, typeName:String, expected:String, why:String}> = [
			{name: "FarmLandsLayer", typeName: "module.mainScene.farmLand.FarmLandsView", expected: "FarmLandsLayer", why: "手名可辨识 → 照抄"},
			{name: "instance12", typeName: VIEW_TYPE, expected: VIEW_TYPE, why: "openfl 自动名不可辨识 → 类名（DisplayObject.hx:1151）——FarmLandsView 实例的真实形态"},
			{name: "instance007", typeName: "T", expected: "T", why: "instance+数字（含前导零）按自动名形态 → 类名"},
			{name: "instanceX", typeName: "T", expected: "instanceX", why: "instance 后非纯数字不是自动名形态 → 保留 name"},
			{name: "instance", typeName: "T", expected: "instance", why: "无数字后缀不是自动名形态 → 保留 name"},
			{name: null, typeName: VIEW_TYPE, expected: VIEW_TYPE, why: "无名 → 类名"},
			{name: "", typeName: VIEW_TYPE, expected: VIEW_TYPE, why: "空名 → 类名"},
			{name: null, typeName: null, expected: "unknown", why: "两者皆缺 → unknown"},
			{name: "", typeName: null, expected: "unknown", why: "空名无类名 → unknown"}
		];
		for (c in cases) {
			Assert.equals(c.expected, LandPickAuditModel.attachLayer(c.name, c.typeName), c.why);
		}
	}

	// —— 拷贝语义 ——

	// drainLines 返回数组归调用方：已交付的首批不得被后续 feed 串进
	// （TouchGestureAuditModel.drainLines 同款纪律——实现若图省事交内部
	// 缓冲，消费方的「恰 N 行」对拍全乱）
	public function test_drain_returns_caller_owned_copy() {
		var a = new LandPickAuditModel();
		a.onGetOutputSent(5, 1000);
		var batch = a.drainLines();
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, "getOutput req land=5")
		], batch, "首批恰一行");
		a.onGetOutputSent(9, 2000);
		a.drainLines(); // 第二批产生并取走
		Assert.same([
			line(DiagLog.LEVEL_DEBUG, "getOutput req land=5")
		], batch, "已交付的首批不得被后续 feed 串进（拷贝语义）");
	}
}
