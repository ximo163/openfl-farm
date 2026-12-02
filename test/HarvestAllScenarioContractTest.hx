package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 一键收获场景（harvest-all）扩容三件套的数据契约门（issue #112，
 * write-tests 阶段——三件套都不存在，本文件**预期失败**）：400ms 节拍
 * 逐地连收的多点飘字齐升的场景覆盖。
 *
 * issue #112 点名的三件套：
 * ① fixtures 补一键收获应答——legacy/deploy/QFarmFlash/source/core/
 *   source/nc/mod/farmlandstatus_harvest.php 的多数组回包形态
 *   （$echo_str[] 逐地拼接 :95，count>1 时 `echo '['.implode(',',…).']'`
 *   :111-112 → JSON 数组，单地时裸对象 :113）；
 * ② 执行器原语复用 clickTool——TOOLS 表下标 2 一键摘取 OneClickHand
 *   （legacy/decompiled/main3_v_221/scripts/module/uitools/widgets/
 *   ToolBar.as:34 TOOL_ONECLICK=2、:60 TOOLS[2]="OneClickHand"、
 *   :58 TOOLS_TIP[2]="一键摘取(T)"；点击链 ToolBar.as:333 →
 *   CURSOR_STYLE_ONEHAND；地块点击 FarmLandController.as:246-247
 *   case CURSOR_STYLE_ONEHAND → m_model.operate_harvestAll(index)）；
 * ③ 检查点期望值逐条标出处（assert 消息内联）。
 *
 * 行为出处（400ms 节拍连收链）：
 * - operate_harvestAll：FarmLandModel.as:173-231——getHarvestPlaces()
 *   （:745-769：_step==5 且 _left>0 的成熟地，while 循环升序）join(",")
 *   进 place（:203 buildCommonPostParams(_loc2_.join(","))），
 *   CMD_OPERATE_HARVEST → mod=farmlandstatus&act=harvest（与单收同一
 *   endpoint，spec/protocol.json farmlandstatus_harvest.params.place
 *   "type": "string（逗号分隔的 int 地块索引列表）"）；
 * - 多数组应答进节拍链：FarmLandModel.as:1223-1260 harvestAll()——
 *   param1 is Array && length>1 → harvestAnimationPlaying=true（:1236
 *   锁交互）+ changeHarvestAllSequence（:437-455，seq 表字面 :453
 *   [0,3,6,9,12,15,1,4,…] 视觉序重排）+ 立即 onHarvestAllTimer(null)
 *   首地（:1242）+ Timer(400) 逐地（:1245）；onHarvestAllTimer
 *   :1864-1900 shift() 逐地 harvest()、数组空停表 +
 *   harvestAnimationPlaying=false（:1897）；
 * - 每地 harvest()（:852-942）：copyFrom(status)（:872）→ cropStatus
 *   落地（PHP echo cropStatus=7，farmlandstatus_harvest.php:52-53
 *   j+1==maturingTime（白萝卜=1，cropstype.php:5）→ b=7，echo :95
 *   status.cropStatus）+ harvest>0 时 EVENT_HARVEST_DATA（:874-882）→
 *   地块飘字（FarmLandsViewHarvestFloatTest 已钉的单收链在节拍上逐地
 *   重演——「多点飘字齐升」）。
 *
 * 契约格式：scenario/record 两侧同构沿用 tools/scenario.mjs 头注与
 * test/ScenarioRunnerContractTest.hx（判定语义不改，只加场景）；
 * boot 初始状态走 userRunFixture 键（// issue #112 批准的场景级覆盖：
 * 一键收获要多块成熟地，uid=1 快照只有 land0 一块成熟
 *（initialized.sql:5718 land1-3 b=1 未熟）——初始态必须偏离快照，
 * 偏离按「最小改动」原则：land3 镜像 land0 的成熟态（b=6/m=16 形状逐
 * 字，initialized.sql:5718 land0 行），其余键不动。
 */
class HarvestAllScenarioContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/harvest-all.json";
	static final RECORD_PATH:String = "tools/scenarios/harvest-all.record.json";
	static final USER_FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-user-run-harvestall.json";
	static final HARVEST_FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-farmlandstatus-harvest-0,3.json";

	public function new() {}

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			// utest 的 Assert 记录后不中断方法：返回 null，由调用方的空值守卫收尾
			Assert.fail('${what}缺失：${path}（issue #112 交付物，由实现阶段生成/自录）');
			return null;
		}
		return Json.parse(File.getContent(path));
	}

	static function stepByName(steps:Array<Dynamic>, name:String):Dynamic {
		for (st in steps) {
			if (Std.string(Reflect.field(st, "name")) == name) {
				return st;
			}
		}
		return null;
	}

	// 地块键以数字开头：Dynamic 下标直取在 eval 报 "String should be Int"
	//（handbook/lessons #8），一律 Reflect.field
	static function landState(state:Dynamic, land:String):Dynamic {
		if (state == null) {
			return null;
		}
		var lands:Dynamic = Reflect.field(state, "lands");
		if (lands == null) {
			return null;
		}
		return Reflect.field(lands, land);
	}

	// ---------------------------------------------------------------- 场景声明侧

	// 场景两步（enter→harvestAll）：进农场 + 一键摘取。一键收获是单操作
	// 场景（issue #112「一键收获（operate_harvestAll）时 400ms 节拍逐地
	// 连收」——种/浇步与本场景无关，plant.json 已有覆盖）
	public function test_scenario_declares_enter_then_harvestall_with_oneclick_tool() {
		var scenario = loadJson(SCENARIO_PATH, "一键收获场景");
		if (scenario == null) {
			return;
		}
		Assert.equals("harvest-all", Reflect.field(scenario, "name"), "场景 name == harvest-all");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps, "steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(2, steps.length, '两步 enter→harvestAll（一键收获单操作场景，// issue #112），got ${steps.length}');
		if (steps.length != 2) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")));
		Assert.equals("waitForReady", Std.string(Reflect.field(Reflect.field(steps[0], "action"), "type")),
			"enter 步等启动链就绪（plant.json:8 同款原语）");
		Assert.equals("harvestAll", Std.string(Reflect.field(steps[1], "name")));
		var action:Dynamic = Reflect.field(steps[1], "action");
		Assert.notNull(action, "harvestAll 步有 action");
		if (action == null) {
			return;
		}
		Assert.equals("clickLand", Std.string(Reflect.field(action, "type")),
			"点工具→点地块的操作序列（执行器原语词表，scenario.mjs 头注）");
		var clickTool:Dynamic = Reflect.field(action, "clickTool");
		Assert.notNull(clickTool, "clickTool 前置原语（点工具条按钮）");
		if (clickTool == null) {
			return;
		}
		Assert.equals(2, Reflect.field(clickTool, "index"),
			"clickTool.index=2：TOOLS 表下标 2 一键摘取 OneClickHand（ToolBar.as:34 TOOL_ONECLICK=2、:60 TOOLS[2]；点击链 ToolBar.as:333 → CURSOR_STYLE_ONEHAND → FarmLandController.as:246-247 operate_harvestAll）");
	}

	// 检查点请求：恰好一条 farmlandstatus/harvest、place 是逗号分隔多地
	// "0,3"——与单收同一 endpoint（spec/protocol.json place type「逗号
	// 分隔的 int 地块索引列表」），多地形态由 getHarvestPlaces join(",")
	// 生成（FarmLandModel.as:203）
	public function test_harvestall_checkpoint_declares_single_multi_place_harvest_request() {
		var scenario = loadJson(SCENARIO_PATH, "一键收获场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "harvestAll");
		Assert.notNull(st, "场景有 harvestAll 步");
		if (st == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(Reflect.field(st, "checkpoint"), "requests");
		Assert.notNull(reqs, "checkpoint.requests 是数组");
		if (reqs == null) {
			return;
		}
		Assert.equals(1, reqs.length,
			'一键收获恰好一条请求（operate_harvestAll 单次发送多地列表，FarmLandModel.as:203-207 拼装即发送；不是逐地各发），got ${reqs.length}');
		if (reqs.length != 1) {
			return;
		}
		var req = reqs[0];
		Assert.equals("farmlandstatus", Std.string(Reflect.field(req, "mod")),
			"mod=farmlandstatus（mync.php:39 'farmlandstatus_harvest' 白名单条目）");
		Assert.equals("harvest", Std.string(Reflect.field(req, "act")),
			"act=harvest（与单收同一 endpoint——spec/protocol.json farmlandstatus_harvest.dispatch_query mod=farmlandstatus&act=harvest）");
		var params:Dynamic = Reflect.field(req, "params");
		Assert.equals("0,3", Std.string(Reflect.field(params, "place")),
			'place="0,3" 逗号分隔两地（farmlandstatus_harvest.php:22 explode(",",place)；FarmLandModel.as:203 join(",")——getHarvestPlaces :745-769 while 升序扫出 land0/land3）；字符串字面（POST body wire 真值）');
		// 参数值一律字符串字面（plant 场景同款形状门，ScenarioRunnerContractTest）
		for (k in Reflect.fields(params)) {
			Assert.isTrue(Std.isOfType(Reflect.field(params, k), String),
				'params.${k} 是字符串字面（POST body wire 真值，契约 // issue #17）');
		}
	}

	// 检查点状态：enter 步两块成熟地就位（fixture 偏离快照的最小改动面）、
	// harvestAll 步两块都落 cropStatus=7（PHP echo :95 status.cropStatus，
	// 白萝卜 maturingTime=1 → b=7，farmlandstatus_harvest.php:52-53 +
	// cropstype.php:5；copyFrom 落地 FarmLandModel.as:872）
	public function test_scenario_state_expectations_cover_both_mature_lands() {
		var scenario = loadJson(SCENARIO_PATH, "一键收获场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null) {
			return;
		}
		var rows:Array<{step:String, land:String, field:String, v:Int, src:String}> = [
			{
				step: "enter",
				land: "0",
				field: "cropStatus",
				v: 6,
				src: "land0 成熟：initialized.sql:5718 uid=1 land0 b=6（快照原样；b→cropStatus，entities/FarmLandTest 的键映射）"
			},
			{
				step: "enter",
				land: "3",
				field: "cropStatus",
				v: 6,
				src: "land3 成熟：fixture 最小偏离快照（快照 land3 b=1 未熟，一键收获需两块成熟地，// issue #112——b=6 形状逐字镜像 land0 行）"
			},
			{
				step: "harvestAll",
				land: "0",
				field: "cropStatus",
				v: 7,
				src: "farmlandstatus_harvest.php:52-53 j+1==maturingTime（白萝卜=1，cropstype.php:5）→ b=7；echo :95 status.cropStatus → copyFrom 落地（FarmLandModel.as:872）"
			},
			{
				step: "harvestAll",
				land: "3",
				field: "cropStatus",
				v: 7,
				src: "同 land0——400ms 节拍逐地 harvest()（FarmLandModel.as:1864-1900 onHarvestAllTimer shift() 逐地），第二块地在节拍末同样落地"
			}
		];
		for (row in rows) {
			var st = stepByName(steps, row.step);
			if (st == null) {
				continue; // 缺步由 shape 测试报错，这里不重复报
			}
			var landObj = landState(Reflect.field(Reflect.field(st, "checkpoint"), "state"), row.land);
			Assert.notNull(landObj, 'step ${row.step} 期望状态里有 lands.${row.land}（${row.src}）');
			if (landObj == null) {
				continue;
			}
			Assert.equals(row.v, Reflect.field(landObj, row.field),
				'step ${row.step} 期望 lands.${row.land}.${row.field} == ${row.v}（${row.src}）');
		}
	}

	// 连拍拍法：8 张×200ms（与 plant harvest 步同窗——覆盖两段上浮：
	// 首地 harvest() 立即（harvestAll :1242 onHarvestAllTimer(null) 同步
	// 第一发）+ 第二地 +400ms（Timer(400)，:1245），8×200ms=1400ms 窗
	// 覆盖两地的 23 帧上浮（HarvestAnimation.as:55-64 easingY 0.2 自 59
	// 收敛，约 958ms）——「多点飘字齐升」的连拍覆盖窗
	public function test_harvestall_step_declares_burst_eight_shots_at_200ms() {
		var scenario = loadJson(SCENARIO_PATH, "一键收获场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "harvestAll");
		if (st == null) {
			return;
		}
		var burst:Dynamic = Reflect.field(Reflect.field(st, "checkpoint"), "burst");
		Assert.notNull(burst, "harvestAll 步 checkpoint 必须声明 burst（连拍覆盖 400ms 节拍，// issue #112）");
		if (burst == null) {
			return;
		}
		Assert.equals(200, Reflect.field(burst, "intervalMs"),
			"intervalMs 200（与 plant.json harvest 步同窗；间隔泵 5 帧 framesForMs(200)=5）");
		Assert.equals(8, Reflect.field(burst, "count"),
			"count 8（1400ms 窗覆盖首地立即 + 第二地 +400ms 两连收的上浮，Timer(400) FarmLandModel.as:1245 + HarvestAnimation.as:55-64 约 958ms 上浮）");
	}

	// boot 初始态覆盖：场景声明 userRunFixture 键指向多熟地块的 user_run
	// 变体（// issue #112 批准的场景扩容机制——uid=1 快照只有 land0 一块
	// 成熟地（initialized.sql:5718 land1-3 b=1），一键收获的多地形态
	// 只能由初始态提供；plant 的共享 fixture 不能改——它的单地形态是
	// plant 场景判定前提）
	public function test_scenario_declares_user_run_fixture_override() {
		var scenario = loadJson(SCENARIO_PATH, "一键收获场景");
		if (scenario == null) {
			return;
		}
		var key = Reflect.field(scenario, "userRunFixture");
		Assert.equals("mync-user-run-harvestall.json", key,
			"userRunFixture 指向场景专属 boot fixture（初始态两块成熟地——uid=1 快照只 land0 成熟，initialized.sql:5718）");
	}

	// ---------------------------------------------------------------- fixtures 侧

	// user_run 变体：uid=1 形状（快照基线）+ land0/land3 两块白萝卜成熟
	//（b=6、m=16——m 是剩余产量 leavings，满产 output=16，cropstype.php:5
	// "output"=>16；land3 形状逐字镜像 land0 快照行，// issue #112 的
	// 「最小偏离」原则：只把「未熟」改成「成熟」，不引入快照之外的作物/
	// 产量形态）
	public function test_user_run_fixture_has_two_mature_radish_lands() {
		var fixture = loadJson(USER_FIXTURE_PATH, "一键收获 boot fixture");
		if (fixture == null) {
			return;
		}
		var user:Dynamic = Reflect.field(fixture, "user");
		Assert.equals(1, Reflect.field(user, "uId"), "user.uId=1（uid=1 快照基线，initialized.sql:5718）");
		var fs:Array<Dynamic> = cast Reflect.field(fixture, "farmlandStatus");
		Assert.notNull(fs, "farmlandStatus 是数组");
		if (fs == null) {
			return;
		}
		Assert.isTrue(fs.length >= 6, '至少六块地（uid=1 快照形状，initialized.sql:5718），got ${fs.length}');
		if (fs.length < 4) {
			return;
		}
		for (land in [0, 3]) {
			var row:Dynamic = fs[land];
			Assert.equals(2, Reflect.field(row, "a"),
				'land${land} a=2 白萝卜（cropstype.php:5 cId=2——与快照同作物，不引入快照之外形态）');
			Assert.equals(6, Reflect.field(row, "b"),
				'land${land} b=6 成熟（farmlandstatus_harvest.php:27 守卫 b==6 且 m>=1；land0 initialized.sql:5718 原值，land3 镜像，// issue #112）');
			Assert.equals(16, Reflect.field(row, "m"),
				'land${land} m=16 满产（cropstype.php:5 "output"=>16；快照 land0 m=16 原值，land3 镜像——getHarvestPlaces 的 _left>0 门由此过，FarmLandModel.as:758-761）');
		}
	}

	// 一键收获应答 fixture：PHP 多数组回包形态——JSON 数组长度 2（多块
	// 时 echo '['.implode(',',echo_str).']'，farmlandstatus_harvest.php
	// :111-112；单地时裸对象 :113——多数组形态是本场景的核心输入），
	// 逐地键值按 echo 行 :95 逐字钉
	public function test_harvest_fixture_is_php_multi_echo_array_shape() {
		var fixture:Dynamic = loadJson(HARVEST_FIXTURE_PATH, "一键收获应答 fixture");
		if (fixture == null) {
			return;
		}
		Assert.isTrue(Std.isOfType(fixture, Array),
			"fixture 是 JSON 数组（farmlandstatus_harvest.php:111-112 count(echo_str)>1 → '['.implode(',',…).']'；单地裸对象 :113——多数组形态是一键收获的核心输入）");
		if (!Std.isOfType(fixture, Array)) {
			return;
		}
		var arr:Array<Dynamic> = cast fixture;
		Assert.equals(2, arr.length, "两地两元素（place=\"0,3\" 逐地拼接 echo_str[]，:25 foreach）");
		if (arr.length != 2) {
			return;
		}
		var expected:Array<{index:Int}> = [{index: 0}, {index: 3}];
		for (i in 0...2) {
			var el:Dynamic = arr[i];
			var idx = expected[i].index;
			// echo 元素序 = 请求 place 串序（:25 foreach($$place as $$id) 按
			// explode 顺序逐地拼接）——客户端的 seq 表视觉序重排
			//（changeHarvestAllSequence :437-455，seq 字面 :453）是客户端行为，不改 wire 序
			Assert.equals(1, Reflect.field(el, "code"), '元素 ${i} code=1（:95 echo 行成功路径；code=0 在 :28 die 单品失败形态）');
			Assert.equals(idx, Reflect.field(el, "farmlandIndex"),
				'元素 ${i} farmlandIndex=${idx}（:95 "farmlandIndex":$$id 回显请求地块号）');
			Assert.equals(15, Reflect.field(el, "exp"),
				'元素 ${i} exp=15（:95 echo 行 exp=$$cropstype[cId].cropExp，白萝卜 15，cropstype.php:5 "cropExp"=>15）');
			Assert.equals(16, Reflect.field(el, "harvest"),
				'元素 ${i} harvest=16（:36 harvest=m 剩余产量；fixture 满产 m=16，cropstype.php:5 output=16）');
			Assert.equals(4, Reflect.field(el, "poptype"), '元素 ${i} poptype=4（:95 echo 行字面）');
			Assert.isTrue(Reflect.hasField(el, "levelUp"), '元素 ${i} 有 levelUp 键（:95 "levelUp":$$levelup_arr）');
			var status:Dynamic = Reflect.field(el, "status");
			Assert.notNull(status, '元素 ${i} 有 status 对象（:95 echo 行）');
			if (status == null) {
				continue;
			}
			Assert.equals(2, Reflect.field(status, "cId"), '元素 ${i} status.cId=2（:95 "cId":$$status[$$id]["a"]，白萝卜未变）');
			Assert.equals(7, Reflect.field(status, "cropStatus"),
				'元素 ${i} status.cropStatus=7（:95 echo "cropStatus"——:52-53 j+1==maturingTime（白萝卜=1，cropstype.php:5）→ b=7）');
		}
	}

	// ---------------------------------------------------------------- 基线记录侧

	// 记录两步全绿 + 两块地实测状态落地（判定语义同 plant：期望 ⊆ 实测，
	// scenario.mjs judgeRecord）
	public function test_record_steps_all_green_with_both_lands_harvested() {
		var record = loadJson(RECORD_PATH, "一键收获基线记录");
		if (record == null) {
			return;
		}
		Assert.equals("harvest-all", Std.string(Reflect.field(record, "scenario")), "基线 scenario == harvest-all");
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(2, steps.length, '基线判定清单两步一判，got ${steps.length}');
		if (steps.length != 2) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")));
		Assert.equals("harvestAll", Std.string(Reflect.field(steps[1], "name")));
		for (st in steps) {
			Assert.isTrue(Reflect.field(st, "pass") == true,
				'step ${Std.string(Reflect.field(st, "name"))} pass == true（完成标准「请求序列、状态字段、连拍曲线全部命中」）');
		}
		for (land in ["0", "3"]) {
			var landObj = landState(Reflect.field(steps[1], "state"), land);
			Assert.notNull(landObj, 'harvestAll 步实测状态里有 lands.${land}');
			if (landObj == null) {
				continue;
			}
			Assert.equals(7, Reflect.field(landObj, "cropStatus"),
				'harvestAll 步 lands.${land}.cropStatus == 7（节拍逐地 harvest() 的 copyFrom 落地，FarmLandModel.as:872 + farmlandstatus_harvest.php:52-53）');
		}
	}

	// 请求序列：按步序出现期望的 harvest（place="0,3" 子序列命中，游标
	// 只进不退——judge 语义 scenario.mjs:204-217），且 farmlandstatus/
	// harvest 整份记录恰好一次（一键收获单发多地列表，不是逐地各发——
	// 出两次即驱动链错了）
	public function test_record_request_sequence_hits_multi_place_harvest_exactly_once() {
		var record = loadJson(RECORD_PATH, "一键收获基线记录");
		if (record == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组");
		if (reqs == null) {
			return;
		}
		var hits = 0;
		var harvestCount = 0;
		for (r in reqs) {
			if (Std.string(Reflect.field(r, "mod")) == "farmlandstatus" && Std.string(Reflect.field(r, "act")) == "harvest") {
				harvestCount++;
				var params:Dynamic = Reflect.field(r, "params");
				if (params != null && Std.string(Reflect.field(params, "place")) == "0,3") {
					hits++;
				}
			}
		}
		Assert.equals(1, harvestCount,
			'farmlandstatus/harvest 整份记录恰好 1 次（operate_harvestAll 单次发送多地列表，FarmLandModel.as:203-207——逐地各发即驱动链错），got ${harvestCount}');
		Assert.equals(1, hits,
			'place="0,3" 的多地 harvest 恰好 1 次（farmlandstatus_harvest.php:22 explode 形态；getHarvestPlaces 扫出 land0/land3 join 升序，FarmLandModel.as:745-769/:203）');
	}

	// 连拍基线形状（同 plant 的对齐门：帧数 = count、曲线点数 = count-1，
	// scenario.mjs:73-76）+ 每点 > 0——「多点飘字齐升」的运动性判定：
	// 节拍窗内首地/次地飘字交替上浮（HarvestAnimation.as:55-64 帧驱动
	// 缓升）+ 顶栏附属飘字，8×200ms 窗内必然逐帧有相邻帧差；任何一点
	// 归零 = 冻住的回归形态（#111 同款判定立场，// issue #112 完成标准
	// 「连拍曲线……曲线逐点 >0」）
	public function test_record_harvestall_burst_curve_every_point_positive() {
		var record = loadJson(RECORD_PATH, "一键收获基线记录");
		if (record == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(record, "steps"), "harvestAll");
		Assert.notNull(st, "基线有 harvestAll 步");
		if (st == null) {
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		Assert.notNull(v, "harvestAll 步必须录有 visual 段（缺 = 记录没录上，不许静默绿，scenario.mjs:90-91）");
		if (v == null) {
			return;
		}
		Assert.equals("burst", Reflect.field(v, "kind"), "kind=burst（连拍非单张）");
		Assert.equals(200, Reflect.field(v, "intervalMs"), "intervalMs 与场景声明一致");
		Assert.equals(8, Reflect.field(v, "count"), "count 与场景声明一致");
		var frames:Array<Dynamic> = cast Reflect.field(v, "frames");
		var curve:Array<Dynamic> = cast Reflect.field(v, "curve");
		Assert.notNull(frames, "visual.frames 是数组");
		Assert.notNull(curve, "visual.curve 是数组");
		if (frames == null || curve == null) {
			return;
		}
		Assert.equals(8, frames.length, "帧数 = count（scenario.mjs:73-76 对齐门）");
		Assert.equals(7, curve.length, "曲线点数 = count - 1（同一条规则）");
		if (curve.length != 7) {
			return;
		}
		for (i in 0...curve.length) {
			var point:Float = curve[i];
			Assert.isTrue(point > 0,
				'连拍能量曲线第 $i 点必须 > 0（实际 $point）——400ms 节拍逐地连收的多点飘字齐升在窗内逐帧有动'
				+ '（FarmLandModel.as:1245 Timer(400) + HarvestAnimation.as:55-64 帧驱动缓升；冻住归零即 #111 同款回归形态）');
		}
	}
}
