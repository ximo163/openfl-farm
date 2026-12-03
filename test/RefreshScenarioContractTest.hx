package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 农场状态刷新场景（refresh）的数据契约门（issue #143 write-tests 阶段——
 * tools/scenarios/refresh.json 与 refresh.record.json 都不存在，本文件
 * **预期失败**，implement 按 issue #143 交付物 3/4 落地后转绿。
 * HarvestAllScenarioContractTest 同款口径：场景声明是判定输入、基线记录是
 * 判定输出，两侧同构（tools/scenario.mjs 头注的格式契约）；判定语义不改，
 * 只加场景）。
 *
 * 场景三步（// issue #143 交付物 4）：enter（同 plant）→ 用
 * clickLand+CursorCropSeed 在 land4 种白萝卜（复用 plant.json 的种植步与
 * fixture）→ clickRefresh（交付物 3 点名的执行器新原语）。
 *
 * 检查点 ①（点击后出现新的 mod=user&act=run 请求）出处：
 * - 点击链：刷新按钮（shim.RefreshButton，在家分支）经 m_app 派发
 *   MSG_SWITCH_USER+null（// issue #143）→ onSwitchUser 尾分支 cast null 落
 *   switchUser(null)（src/module/FarmApplication.hx:737-740）→ 预置
 *   m_backToHost=true 再 reloadGameData("0")（:234-242/:819-831）。
 * - wire 形状：CMD_RELOAD_GAME_DATA==CMD_GET_BOOT_DATA==1
 *   （src/framework/net/CommandDefs.hx:12-13）→ cmdMap[1]=mod=user&act=run
 *   （src/framework/net/ServerServices.hx:54）；POST body
 *   {"ownerId":"0","flag":"1"}（FarmApplication.hx:820-822，body 键经
 *   CmdServiceRequest 的 __body 解包进 Protocol，src/framework/commands/
 *   CmdServiceRequest.hx:76）+ Protocol 公共参数 farmKey/farmTime/uIdx/uinY
 *   （src/framework/net/protocol/Protocol.hx:99-116；farmKey/farmTime 是
 *   scenario.mjs 的 VOLATILE_PARAMS，判定侧剔除）——ownerId/flag 是 reload
 *   请求区别于冷启动 boot 请求（无此二键，tools/scenarios/plant.record.json
 *   requests[0]）的判别键：期望参数逐键子序列命中（scenario.mjs:192-196，
 *   额外 wire 公共参数不参与判定），步序游标保证命中的是点击后那条新的。
 *
 * 检查点 ②（刷新落地后 land4 cId==0、land0 cropStatus==6）出处：
 * - nodeboot 对 mod=user/act=run 按 mod/act 键路由恒发共享
 *   fixtures/mync-user-run.json 初始快照（tools/nodeboot/nodeboot.mjs:109
 *   /:146-154）——点击后的重载应答 = 初始快照原样（本地种植不进服务器态，
 *   这正是「看到最新状态」的机制前提：换变体 fixture 会把检查点偷空）。
 * - 快照 uid=1：land4 a=0 空地、land0 a=2 b=6 成熟白萝卜
 *   （legacy/snapshot/initialized.sql:5718 的 farmlandStatus JSON，a→cId、
 *   b→cropStatus 键映射见 entities/FarmLandTest）——land4 本地种的 cId=2
 *   被服务器态覆盖回 0，是「不退出重进就能看到农场最新状态」的机器证据。
 * - 落地面：onReloadGameSuccess 派 MSG_RELOAD_GAME_RESULT
 *   （FarmApplication.hx:676）→ FarmLandController.onGameDataReloaded ==
 *   onStartupData 整建地块模型（src/module/mainScene/farmLand/
 *   FarmLandController.hx:711-715，注册 :791）。
 */
class RefreshScenarioContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/refresh.json";
	static final RECORD_PATH:String = "tools/scenarios/refresh.record.json";
	// 读源断言沿 test/ScenarioRunnerContractTest.hx 的 RUNNER_PATH 同款 idiom
	//（:743-747 loadRunner + indexOf）
	static final RUNNER_PATH:String = "tools/scenario.mjs";

	public function new() {}

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			// utest 的 Assert 记录后不中断方法：返回 null，由调用方的空值守卫收尾
			Assert.fail('${what}缺失：${path}（issue #143 交付物 4，implement 阶段按 issue 生成/自录）');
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

	// 三步序列 enter→plant→refresh 与三个原语：waitForReady 等启动链、
	// clickLand+CursorCropSeed 种植（plant.json:25 同款）、clickRefresh 是
	// // issue #143 交付物 3 点名的执行器新原语（沿 clickTool 模式）
	public function test_scenario_declares_enter_plant_refresh_sequence() {
		var scenario = loadJson(SCENARIO_PATH, "刷新场景");
		if (scenario == null) {
			return;
		}
		Assert.equals("refresh", Std.string(Reflect.field(scenario, "name")), "场景 name == refresh");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps, "steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(3, steps.length, '三步 enter→plant→refresh（// issue #143 交付物 4），got ${steps.length}');
		if (steps.length != 3) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")), "第一步 enter（同 plant）");
		Assert.equals("plant", Std.string(Reflect.field(steps[1], "name")), "第二步 plant（复用 plant.json 的种植步）");
		Assert.equals("refresh", Std.string(Reflect.field(steps[2], "name")), "第三步 refresh");
		Assert.equals("waitForReady", Std.string(Reflect.field(Reflect.field(steps[0], "action"), "type")),
			"enter 步等启动链就绪（plant.json:8 同款原语）");
		var plantAction:Dynamic = Reflect.field(steps[1], "action");
		Assert.notNull(plantAction, "plant 步有 action");
		if (plantAction == null) {
			return;
		}
		Assert.equals("clickLand", Std.string(Reflect.field(plantAction, "type")),
			"plant 步点地块（执行器原语词表，scenario.mjs 头注）");
		Assert.equals(4, Reflect.field(plantAction, "place"),
			"place=4：uid=1 快照仅 land4/5 空地可种（planting.php:12-13 要求 a==0；plant.json:25 同款）");
		var setCursor:Dynamic = Reflect.field(plantAction, "setCursor");
		Assert.notNull(setCursor, "plant 步有 setCursor 前置原语");
		if (setCursor == null) {
			return;
		}
		Assert.equals("CursorCropSeed", Std.string(Reflect.field(setCursor, "name")),
			"光标 CursorCropSeed（背包选种同一入口，plant.json:25 同款）");
		Assert.equals("1,2", Std.string(Reflect.field(setCursor, "args")),
			"args=\"1,2\"：白萝卜 cId=2（cropstype.php:5，plant.json:25 同款）");
		Assert.equals("clickRefresh", Std.string(Reflect.field(Reflect.field(steps[2], "action"), "type")),
			"refresh 步执行器原语 clickRefresh（// issue #143 交付物 3 点名；沿 clickTool 模式）");
	}

	// enter/plant 两步的检查点复用 plant.json 的值：boot 请求与初始地块状态
	//（enter）、种植请求与落地（plant）——「复用 plant.json 的种植步与
	// fixture」的机器面（// issue #143 交付物 4）
	public function test_enter_and_plant_checkpoints_reuse_plant_json_values() {
		var scenario = loadJson(SCENARIO_PATH, "刷新场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null || steps.length != 3) {
			return; // 序列形状由上一个测试报错，这里不重复报
		}
		var enterReqs:Array<Dynamic> = cast Reflect.field(Reflect.field(steps[0], "checkpoint"), "requests");
		Assert.notNull(enterReqs, "enter 步 checkpoint.requests 是数组");
		if (enterReqs == null || enterReqs.length != 1) {
			Assert.fail('enter 步恰一条 boot 请求（plant.json:10-12 同款），got ${enterReqs == null ? "null" : Std.string(enterReqs.length)}');
			return;
		}
		Assert.equals("user", Std.string(Reflect.field(enterReqs[0], "mod")), "enter boot mod=user（mync.php:94 白名单）");
		Assert.equals("run", Std.string(Reflect.field(enterReqs[0], "act")), "enter boot act=run");
		var enterLand0 = landState(Reflect.field(Reflect.field(steps[0], "checkpoint"), "state"), "0");
		Assert.notNull(enterLand0, "enter 步期望状态有 lands.0");
		if (enterLand0 != null) {
			Assert.equals(2, Reflect.field(enterLand0, "cId"),
				"enter lands.0.cId=2 白萝卜（initialized.sql:5718 a=2，plant.json enter 同款——也是刷新步 land0 cropStatus==6 的对照基准）");
			Assert.equals(6, Reflect.field(enterLand0, "cropStatus"),
				"enter lands.0.cropStatus=6 成熟（initialized.sql:5718 b=6）");
		}
		var plantReqs:Array<Dynamic> = cast Reflect.field(Reflect.field(steps[1], "checkpoint"), "requests");
		Assert.notNull(plantReqs, "plant 步 checkpoint.requests 是数组");
		if (plantReqs == null || plantReqs.length != 1) {
			Assert.fail('plant 步恰一条种植请求（plant.json:27-29 同款），got ${plantReqs == null ? "null" : Std.string(plantReqs.length)}');
			return;
		}
		Assert.equals("farmlandstatus", Std.string(Reflect.field(plantReqs[0], "mod")), "plant mod=farmlandstatus（plant.json:28 同款）");
		Assert.equals("planting", Std.string(Reflect.field(plantReqs[0], "act")), "plant act=planting（plant.json:28 同款）");
		var plantParams:Dynamic = Reflect.field(plantReqs[0], "params");
		Assert.notNull(plantParams, "plant 请求有 params");
		if (plantParams == null) {
			return;
		}
		Assert.equals("4", Std.string(Reflect.field(plantParams, "place")), 'plant place="4"（plant.json:29 同款）');
		Assert.equals("2", Std.string(Reflect.field(plantParams, "cId")), 'plant cId="2"（cropstype.php:5 白萝卜）');
		var plantLand4 = landState(Reflect.field(Reflect.field(steps[1], "checkpoint"), "state"), "4");
		Assert.notNull(plantLand4, "plant 步期望状态有 lands.4");
		if (plantLand4 != null) {
			Assert.equals(2, Reflect.field(plantLand4, "cId"),
				"plant lands.4.cId=2（farmlandstatus_planting.php:79 落地 _cId=2——刷新步把它覆盖回 0 的前提）");
		}
	}

	// refresh 步恰声明一条新的 user/run 请求，ownerId="0"+flag="1" 是
	// reloadGameData("0") 的 body 判别键（// issue #143 检查点 ①）
	public function test_refresh_step_declares_new_user_run_reload_request() {
		var scenario = loadJson(SCENARIO_PATH, "刷新场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "refresh");
		Assert.notNull(st, "场景有 refresh 步");
		if (st == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(Reflect.field(st, "checkpoint"), "requests");
		Assert.notNull(reqs, "refresh 步 checkpoint.requests 是数组");
		if (reqs == null) {
			return;
		}
		Assert.equals(1, reqs.length,
			'刷新步恰一条期望请求（// issue #143 检查点 ① 只点 user/run 一条；重载单发，FarmApplication.hx:819-831），got ${reqs.length}');
		if (reqs.length != 1) {
			return;
		}
		var req = reqs[0];
		Assert.equals("user", Std.string(Reflect.field(req, "mod")),
			"mod=user（cmdMap[1] mod=user&act=run，ServerServices.hx:54）");
		Assert.equals("run", Std.string(Reflect.field(req, "act")), "act=run（同上）");
		var params:Dynamic = Reflect.field(req, "params");
		Assert.notNull(params, "refresh 请求有 params");
		if (params == null) {
			return;
		}
		Assert.equals("0", Std.string(Reflect.field(params, "ownerId")),
			'ownerId="0"（reloadGameData("0") body {"ownerId":"0"}，FarmApplication.hx:820——也是区别于冷启动 boot 请求（plant.record.json requests[0] 无此键）的判别键）');
		Assert.equals("1", Std.string(Reflect.field(params, "flag")),
			'flag="1"（ownerId=="0" 时补 flag，FarmApplication.hx:821-822）');
		// 参数值一律字符串字面（plant 场景同款形状门，ScenarioRunnerContractTest）
		for (k in Reflect.fields(params)) {
			Assert.isTrue(Std.isOfType(Reflect.field(params, k), String),
				'params.${k} 是字符串字面（POST body wire 真值，契约 // issue #17）');
		}
	}

	// refresh 步期望状态：land4 cId==0（服务器态覆盖本地种植——机器证据）、
	// land0 cropStatus==6（服务器态全场重载，land0 仍然成熟）（// issue #143
	// 检查点 ②）
	public function test_refresh_step_expects_server_truth_state() {
		var scenario = loadJson(SCENARIO_PATH, "刷新场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "refresh");
		if (st == null) {
			Assert.fail("场景有 refresh 步（序列形状见序列测试）");
			return;
		}
		var state:Dynamic = Reflect.field(Reflect.field(st, "checkpoint"), "state");
		var land4 = landState(state, "4");
		Assert.notNull(land4, "refresh 步期望状态有 lands.4");
		if (land4 != null) {
			Assert.equals(0, Reflect.field(land4, "cId"),
				"lands.4.cId == 0（nodeboot 对 user/run 恒发 fixtures/mync-user-run.json 初始快照，nodeboot.mjs:109/:146-154；land4 快照空地 a=0，initialized.sql:5718——本地种植的 cId=2 被服务器态覆盖，「不退出重进看到最新状态」的机器证据）");
		}
		var land0 = landState(state, "0");
		Assert.notNull(land0, "refresh 步期望状态有 lands.0");
		if (land0 != null) {
			Assert.equals(6, Reflect.field(land0, "cropStatus"),
				"lands.0.cropStatus == 6（重载应答即初始快照：land0 b=6 成熟白萝卜，initialized.sql:5718——服务器态全场重载的对照锚）");
		}
	}

	// 复用共享 boot fixture（// issue #143 交付物 4「enter（同 plant）」的
	// 机器面）：场景**不得**声明 userRunFixture 覆盖——覆盖口只服务「初始态
	// 须偏离快照」的场景（harvest-all.json:4 的多块成熟地，// issue #112
	// 场景级机制）；刷新场景以「应答=共享快照原样」为判定前提（land4 覆盖
	// 证据对照的就是 initialized.sql:5718 的快照），没有偏离需求
	public function test_scenario_reuses_shared_user_run_fixture() {
		var scenario = loadJson(SCENARIO_PATH, "刷新场景");
		if (scenario == null) {
			return;
		}
		Assert.isNull(Reflect.field(scenario, "userRunFixture"),
			"不声明 userRunFixture：走缺省共享 fixtures/mync-user-run.json（nodeboot.mjs:109）——enter 同 plant、刷新应答与 boot 同源");
	}

	// 执行器词表收编 clickRefresh（// issue #143 交付物 3 点名的新原语）：
	// refresh 步 action.type=clickRefresh 需要执行器有对应原语，现状词表只有
	// waitForReady|clickLand（scenario.mjs 对未知 action.type 报「不在执行器
	// 原语词表」）。源串断言沿 ScenarioRunnerContractTest 的 loadRunner idiom
	//（:743-747）——词表归属执行器、该门只要求存在，不钉实现形态
	public function test_runner_declares_clickRefresh_primitive() {
		if (!FileSystem.exists(RUNNER_PATH)) {
			Assert.fail('${RUNNER_PATH} 缺失：场景运行器本体（#17 点名）');
			return;
		}
		var source = File.getContent(RUNNER_PATH);
		Assert.isTrue(source.indexOf("clickRefresh") >= 0,
			"scenario.mjs 收编 clickRefresh 执行器原语（// issue #143 交付物 3：refresh 步 action.type=clickRefresh，现状词表只有 waitForReady|clickLand）");
	}

	// ---------------------------------------------------------------- 基线记录侧

	// 记录三步全绿 + 服务器态覆盖实测落地（判定语义同 plant：期望 ⊆ 实测，
	// scenario.mjs judgeRecord）
	public function test_record_all_steps_green_with_server_truth_recorded() {
		var record = loadJson(RECORD_PATH, "刷新基线记录");
		if (record == null) {
			return;
		}
		Assert.equals("refresh", Std.string(Reflect.field(record, "scenario")), "基线 scenario == refresh");
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(3, steps.length, '基线判定清单三步一判，got ${steps.length}');
		if (steps.length != 3) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")));
		Assert.equals("plant", Std.string(Reflect.field(steps[1], "name")));
		Assert.equals("refresh", Std.string(Reflect.field(steps[2], "name")));
		for (st in steps) {
			Assert.isTrue(Reflect.field(st, "pass") == true,
				'step ${Std.string(Reflect.field(st, "name"))} pass == true（完成标准「场景两绿」：请求/状态全命中）');
		}
		var land4 = landState(Reflect.field(steps[2], "state"), "4");
		Assert.notNull(land4, "refresh 步实测状态里有 lands.4");
		if (land4 != null) {
			Assert.equals(0, Reflect.field(land4, "cId"),
				"refresh 步实测 lands.4.cId == 0（重载应答即初始快照——FarmLandController.onGameDataReloaded == onStartupData 整建模型，FarmLandController.hx:711-715）");
		}
		var land0 = landState(Reflect.field(steps[2], "state"), "0");
		Assert.notNull(land0, "refresh 步实测状态里有 lands.0");
		if (land0 != null) {
			Assert.equals(6, Reflect.field(land0, "cropStatus"),
				"refresh 步实测 lands.0.cropStatus == 6（服务器态全场重载的对照锚）");
		}
	}

	// 请求序列：整份记录 user/run 恰两发——冷启动 boot 一发 + 点击刷新一发
	//（HarvestAllScenarioContractTest「恰好一次」同款驱动链口径：>2 = 按钮
	// 重复派发或重载链重入，1 = 刷新没走到网络）
	public function test_record_journal_has_exactly_two_user_run() {
		var record = loadJson(RECORD_PATH, "刷新基线记录");
		if (record == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组");
		if (reqs == null) {
			return;
		}
		var userRunCount = 0;
		var reloadCount = 0;
		for (r in reqs) {
			if (Std.string(Reflect.field(r, "mod")) == "user" && Std.string(Reflect.field(r, "act")) == "run") {
				userRunCount++;
				var params:Dynamic = Reflect.field(r, "params");
				if (params != null && Std.string(Reflect.field(params, "flag")) == "1") {
					reloadCount++;
				}
			}
		}
		Assert.equals(2, userRunCount,
			'user/run 整份记录恰 2 次（boot 一发 + 点击刷新 reloadGameData 单发一发），got ${userRunCount}');
		Assert.equals(1, reloadCount,
			'带 flag="1" 的 reload 形态恰 1 次（FarmApplication.hx:821-822 只在 reloadGameData("0") 补 flag；boot 请求无此键——plant.record.json requests[0]），got ${reloadCount}');
	}
}
