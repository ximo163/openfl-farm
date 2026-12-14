package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 刷新回填金币场景（refresh-money）的数据契约门（// issue #230 implement
 * 阶段交付——append-only 新文件，RefreshScenarioContractTest 同款口径：
 * 场景声明是判定输入、基线记录是判定输出，两侧同构；判定语义不改，只加
 * 场景与 hostMoney 词表键）。
 *
 * 为什么不塞进 refresh.json（本场景的存在理由，写清防误并）：
 * RefreshScenarioContractTest 钉死三步 enter→plant→refresh（// issue #143
 * 合同门，test/ 定稿区不可改），而种植应答 echo 无 money 键
 *（legacy/deploy/QFarmFlash/source/core/source/nc/mod/
 * farmlandstatus_planting.php:79 尾行只有 cId/exp/levelUp——种植耗种子
 * 不耗金币）——三步形态下任何金币检查点都恒真空转（判了也证明不了回填
 * 机制）。「本地扣金币 → 点刷新 → 金币回到快照值」（// issue #230 验收
 * 原话）需要金币变动步，只能开独立场景 refresh-money.json。
 *
 * 判定链出处（issue #230 修复机制的机器证据）：
 * - nodeboot 对 mod=user/act=run 恒发共享 fixtures/mync-user-run.json
 *   初始快照（tools/nodeboot/nodeboot.mjs:109/:146-154）——快照
 *   user.money=0（uid=1 初始账）；卖出后本地 0+3729=3729 与服务器 0
 *   背离，刷新回填差值 0−3729=−3729 落回 0。
 * - 卖出应答 fixtures/mync-repertory-saleAll.json 按 repertory_saleall.php
 *   echo 形状 {"code":1,"direction":"","money":<总额>}（:47 尾行）：
 *   money=3729 = 6 件可卖果实 price×amount 逐项乘和
 *   （17×64+23×33+24×5+25×40+26×21+27×8——7crops 夹具 price 与
 *   legacy/deploy/QFarmFlash/source/core/config/nc/cropstype.php 的 sale
 *   逐项相符）。胡萝卜（21×12=252）不计入：nc_data 作物配置胡萝卜带
 *   isLock:"1"（legacy/deploy/QFarmFlash/source/core/source/xml/mod/
 *   nc_data.php:6022），onCropsLoaded 合进 _isLock=1
 *   （WarehouseModel.hx:943-946）过不了 collectNotLockedIDs 的
 *   _isLock<=0 门（:455），cIds 实发 2,4,5,6,7,8——7crops 夹具里它是
 *   锁仓对照件，原版「锁仓果实不进全部卖出」顺带被本场景钉住
 *   （首跑实测记录 cIds=2,4,5,6,7,8 证实）。
 * - 落地链：WarehouseModel.onSellAllSuccess code==1 → EVENT_SELLALL_SUCCESS
 *   （WarehouseModel.hx:714-727）→ WarehouseController.onSellAllSuccess →
 *   Session.updateHostAccount(money,0,0)（WarehouseController.hx:181-190）
 *   ——本地增量链（issue 真机卖出 +1634 同机制），背离由此产生。
 * - 回填链（// issue #230 修复）：点击在家分支置「待回填」标志 →
 *   MSG_RELOAD_GAME_RESULT（FarmApplication.hx:677，回家回填完成后派发）
 *   消费标志按服务器 money − 本地 money 走 updateHostAccount
 *   （src/shim/RefreshButton.hx 类头）。无修复时 hostMoney 滞留 3729 判红。
 *
 * hostMoney 词表键（#141 先例的扩词表面）：state.hostMoney = host._money
 * 标量，读取通道是 harness 注入的 readHostMoney 窄口（src/shim/Harness.hx
 * 类头注——Session 单例非显示对象沿树走不到；host 是 Haxe 存取器、js
 * 产物裸读恒 undefined，#144 acc() 同款坑）。0 是合法金币值，声明存在性
 * 判定必须 hasOwnProperty——真值判会把 hostMoney:0（本场景 enter/refresh
 * 两步的期望值正是 0）当未声明静默丢键，检查点被偷空。
 */
class RefreshMoneyScenarioContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/refresh-money.json";
	static final RECORD_PATH:String = "tools/scenarios/refresh-money.record.json";
	static final RUNNER_PATH:String = "tools/scenario.mjs";
	static final HARNESS_PATH:String = "src/shim/Harness.hx";
	static final FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-repertory-saleAll.json";

	public function new() {}

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			Assert.fail('${what}缺失：${path}（// issue #230 场景对拍交付物）');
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

	static function hostMoneyOf(st:Dynamic):Dynamic {
		if (st == null) {
			return null;
		}
		var state:Dynamic = Reflect.field(Reflect.field(st, "checkpoint"), "state");
		if (state == null) {
			state = Reflect.field(st, "state");
		}
		if (state == null || !Reflect.hasField(state, "hostMoney")) {
			return null;
		}
		return Reflect.field(state, "hostMoney");
	}

	// ---------------------------------------------------------------- 场景声明侧

	// 五步序列 enter→openWarehouse→sellAllClick→confirmSell→refresh：金币
	// 背离（卖出增值）与回填（刷新回落）的最小非真空形态（类头「为什么不
	// 塞进 refresh.json」）
	public function test_scenario_declares_five_step_sequence() {
		var scenario = loadJson(SCENARIO_PATH, "refresh-money 场景");
		if (scenario == null) {
			return;
		}
		Assert.equals("refresh-money", Std.string(Reflect.field(scenario, "name")), "场景 name == refresh-money");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps, "steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(5, steps.length, '五步 enter→openWarehouse→sellAllClick→confirmSell→refresh，got ${steps.length}');
		if (steps.length != 5) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")), "第一步 enter（等启动链）");
		Assert.equals("openWarehouse", Std.string(Reflect.field(steps[1], "name")), "第二步 openWarehouse（仓库有货可卖的前提）");
		Assert.equals("sellAllClick", Std.string(Reflect.field(steps[2], "name")), "第三步 sellAllClick（点全部卖出开确认窗）");
		Assert.equals("confirmSell", Std.string(Reflect.field(steps[3], "name")), "第四步 confirmSell（确认发出 saleAll 请求）");
		Assert.equals("refresh", Std.string(Reflect.field(steps[4], "name")), "第五步 refresh（回填判定步）");
		Assert.equals("waitForReady", Std.string(Reflect.field(Reflect.field(steps[0], "action"), "type")), "enter 等启动链（plant.json 同款）");
		Assert.equals("openWindow", Std.string(Reflect.field(Reflect.field(steps[1], "action"), "type")), "openWarehouse 走 openWindow 原语（warehouse.json 同款）");
		Assert.equals(5, Reflect.field(Reflect.field(steps[1], "action"), "index"),
			"openWindow index=5（NavigationBar BUTTONS[5]=\"ButtonWarehouse\"，NavigationBar.hx:76）");
		Assert.equals("clickSymbol", Std.string(Reflect.field(Reflect.field(steps[2], "action"), "type")), "sellAllClick 走 clickSymbol 原语");
		Assert.equals("clickSymbol", Std.string(Reflect.field(Reflect.field(steps[3], "action"), "type")), "confirmSell 走 clickSymbol 原语");
		Assert.equals("clickRefresh", Std.string(Reflect.field(Reflect.field(steps[4], "action"), "type")),
			"refresh 步执行器原语 clickRefresh（// issue #143 交付物 3 点名）");
	}

	// 卖出点击链的两个符号目标：PlantsPage._sellBtn（卖出钮，
	// PlantsPage.hx:101-111）与 ConfirmWindow._confirmButton（确认钮——
	// guide.json 点 WelcomeTaskWindow._confirmButton 同款先例；confirmFn
	// 链 PlantsPage.sellAll → WINDOW_NAME_CONFIRM → onOK → model.sellAll，
	// PlantsPage.hx:414-441/:146）
	public function test_sell_chain_click_targets() {
		var scenario = loadJson(SCENARIO_PATH, "refresh-money 场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null || steps.length != 5) {
			return;
		}
		var sellClick:Dynamic = Reflect.field(steps[2], "action");
		Assert.equals("module.warehouse.house.widgets.PlantsPage", Std.string(Reflect.field(sellClick, "className")),
			"sellAllClick 类名 PlantsPage（仓库默认 tab 0 = 蔬果页，WarehouseView.hx:269）");
		var sellPath:Array<Dynamic> = cast Reflect.field(sellClick, "path");
		Assert.notNull(sellPath, "sellAllClick 有 path");
		if (sellPath != null) {
			Assert.equals(1, sellPath.length, "sellAllClick path 一段");
			Assert.equals("_sellBtn", Std.string(sellPath[0]), "path[0]==_sellBtn（PlantsPage.hx:101 建钮字段，CLICK 监听 :110）");
		}
		var confirmClick:Dynamic = Reflect.field(steps[3], "action");
		Assert.equals("common.view.window.ConfirmWindow", Std.string(Reflect.field(confirmClick, "className")),
			"confirmSell 类名 ConfirmWindow（PlantsPage.sellAll 恒开 WINDOW_NAME_CONFIRM，PlantsPage.hx:441）");
		var confirmPath:Array<Dynamic> = cast Reflect.field(confirmClick, "path");
		Assert.notNull(confirmPath, "confirmSell 有 path");
		if (confirmPath != null) {
			Assert.equals(1, confirmPath.length, "confirmSell path 一段");
			Assert.equals("_confirmButton", Std.string(confirmPath[0]),
				"path[0]==_confirmButton（ConfirmWindow.hx:27；confirmButtonClick enabled 门 → close → _confirmFn）");
		}
	}

	// confirmSell 步的 saleAll 请求与金币增值检查点：cIds 六件升序
	//（collectNotLockedIDs 按 m_crops 序收集——WarehouseModel.sort
	// :552-558 对已序表恒等，夹具 (level,cId) 升序预排；胡萝卜被
	// nc_data 配置锁仓排除见类头）+ 增值 3729
	//（repertory_saleall.php:47 echo 的 money 总额，逐项乘和见类头）
	public function test_confirm_step_declares_saleall_and_money_divergence() {
		var scenario = loadJson(SCENARIO_PATH, "refresh-money 场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null) {
			return;
		}
		var st = stepByName(steps, "confirmSell");
		Assert.notNull(st, "场景有 confirmSell 步");
		if (st == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(Reflect.field(st, "checkpoint"), "requests");
		Assert.notNull(reqs, "confirmSell checkpoint.requests 是数组");
		if (reqs == null || reqs.length != 1) {
			Assert.fail("confirmSell 恰一条 saleAll 请求");
			return;
		}
		Assert.equals("repertory", Std.string(Reflect.field(reqs[0], "mod")),
			"mod=repertory（cmdMap[CMD_SELL_ALL_PLANTS=80]，ServerServices.hx:84）");
		Assert.equals("saleAll", Std.string(Reflect.field(reqs[0], "act")), "act=saleAll（同上）");
		var params:Dynamic = Reflect.field(reqs[0], "params");
		Assert.notNull(params, "saleAll 请求有 params");
		if (params != null) {
			Assert.equals("2,4,5,6,7,8", Std.string(Reflect.field(params, "cIds")),
				'cIds="2,4,5,6,7,8"（7crops 夹具胡萝卜被 nc_data.php:6022 isLock:"1" 锁仓排除——onCropsLoaded 合并 _isLock=1 过不了 _isLock<=0 门，WarehouseModel.hx:943-946/:455；其余六件按已序表收集，:445-460/:1016-1028）');
			Assert.equals("1", Std.string(Reflect.field(params, "hw")), 'hw="1"（sellAll body 字面）');
		}
		Assert.equals(3729, hostMoneyOf(st),
			"confirmSell hostMoney==3729（本地增值落地 = 回填判定前提：快照 0 + 卖出 3729；17×64+23×33+24×5+25×40+26×21+27×8 六件乘和——胡萝卜锁仓不计，repertory_saleall.php:47 echo 总额）");
	}

	// hostMoney 三处锚：enter 0（快照初始）→ confirmSell 3729（增值背离）
	// → refresh 0（回填回落）。中间锚不可少：缺了它 refresh 的 0 从 boot
	// 起就成立，检查点恒真空转（判了证明不了回填机制——与「不塞进
	// refresh.json」同一立场）
	public function test_hostmoney_anchors_enter_confirm_refresh() {
		var scenario = loadJson(SCENARIO_PATH, "refresh-money 场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null) {
			return;
		}
		Assert.equals(0, hostMoneyOf(stepByName(steps, "enter")),
			"enter hostMoney==0（uid=1 快照初始金币，mync-user-run.json user.money=0——增值起算锚）");
		Assert.equals(3729, hostMoneyOf(stepByName(steps, "confirmSell")),
			"confirmSell hostMoney==3729（背离锚——见上一测试）");
		Assert.equals(0, hostMoneyOf(stepByName(steps, "refresh")),
			"refresh hostMoney==0（// issue #230 核心判定：回填差值 0−3729=−3729 落回快照值；无修复滞留 3729 判红）");
	}

	// refresh 步沿用 #143 的 reload 判别键（ownerId="0"+flag="1"）——
	// 与 refresh.json 同一条重载链，回填就挂在它的落地事件上
	public function test_refresh_step_declares_reload_request() {
		var scenario = loadJson(SCENARIO_PATH, "refresh-money 场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "refresh");
		if (st == null) {
			Assert.fail("场景有 refresh 步");
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(Reflect.field(st, "checkpoint"), "requests");
		if (reqs == null || reqs.length != 1) {
			Assert.fail("refresh 恰一条 reload 请求（重载单发，FarmApplication.hx:819-831）");
			return;
		}
		Assert.equals("user", Std.string(Reflect.field(reqs[0], "mod")), "mod=user（cmdMap[1]，ServerServices.hx:54）");
		Assert.equals("run", Std.string(Reflect.field(reqs[0], "act")), "act=run（同上）");
		var params:Dynamic = Reflect.field(reqs[0], "params");
		if (params == null) {
			Assert.fail("refresh 请求有 params");
			return;
		}
		Assert.equals("0", Std.string(Reflect.field(params, "ownerId")), 'ownerId="0"（reloadGameData("0") body，FarmApplication.hx:820）');
		Assert.equals("1", Std.string(Reflect.field(params, "flag")), 'flag="1"（ownerId=="0" 时补，:821-822）');
	}

	// 场景级 modFixtures 覆盖：非空果实夹具（uid=1 快照 fruit=NULL →
	// crop:[] 没有可卖之物——判定前提要非空数据，#228 warehouse.json 同款
	// 立场）+ 不声明 userRunFixture（刷新应答 = 共享快照原样是回填的判定
	// 前提，覆盖会把「服务器 money==0」偷空）
	public function test_modfixtures_override_and_no_user_run_override() {
		var scenario = loadJson(SCENARIO_PATH, "refresh-money 场景");
		if (scenario == null) {
			return;
		}
		var overrides:Dynamic = Reflect.field(scenario, "modFixtures");
		Assert.notNull(overrides,
			"场景声明顶层 modFixtures（// issue #228 整名覆盖口）——cgi_farm_getusercrop 必须吃到 7 件非空果实夹具，否则仓库无货可卖、sellAll 收集空表直接早退（WarehouseModel.hx:1019-1021）");
		if (overrides != null) {
			Assert.equals("mync-cgi_farm_getusercrop-7crops.json",
				Std.string(Reflect.field(overrides, "cgi_farm_getusercrop")),
				"modFixtures.cgi_farm_getusercrop 指向 7crops 变体（warehouse.json 同款夹具，price 与 cropstype.php sale 逐项相符）");
		}
		Assert.isNull(Reflect.field(scenario, "userRunFixture"),
			"不声明 userRunFixture：刷新应答必须 = 共享 fixtures/mync-user-run.json 原样（money=0 是回填目标值，nodeboot.mjs:109 恒发共享件）");
	}

	// 卖出应答 fixture 形状对 PHP echo（repertory_saleall.php:47 尾行）：
	// {"code":1,"direction":"","money":<总额>}——code==1 是
	// WarehouseModel.onSellAllSuccess 的 EVENT_SELLALL_SUCCESS 分支门
	//（WarehouseModel.hx:723-727），money 是 updateHostAccount 的增量
	public function test_saleall_fixture_matches_php_echo_shape() {
		var fixture = loadJson(FIXTURE_PATH, "saleAll 应答 fixture");
		if (fixture == null) {
			return;
		}
		Assert.equals(1, Reflect.field(fixture, "code"),
			'fixture code==1（repertory_saleall.php:47 echo 恒 code:1——成功路径；code!=1 走 direction 错误分支不增值）');
		Assert.equals(3729, Reflect.field(fixture, "money"),
			"fixture money==3729（6 件可卖 price×amount 乘和：17×64+23×33+24×5+25×40+26×21+27×8——夹具 price 与 cropstype.php sale 逐项相符；repertory_saleall.php:20-37 同式累加，服务器按实收 cIds 计价、锁仓胡萝卜不在其中）");
		Assert.isTrue(Reflect.hasField(fixture, "direction"),
			"fixture 有 direction 键（echo 形状逐字——Controller 侧 openFloat 读它，WarehouseController.hx:183-186）");
	}

	// 读取通道存在性（#141 扩词表的机制面）：harness 注入 readHostMoney
	// 窄口 + 运行器收编 hostMoney 键——两源串断言沿
	// RefreshScenarioContractTest 的 loadRunner idiom（词表归属各侧、
	// 该门只要求存在，不钉实现形态）
	public function test_harness_and_runner_declare_hostmoney_channel() {
		if (!FileSystem.exists(HARNESS_PATH)) {
			Assert.fail('${HARNESS_PATH} 缺失');
			return;
		}
		var harnessSrc = File.getContent(HARNESS_PATH);
		Assert.isTrue(harnessSrc.indexOf("readHostMoney") >= 0,
			"Harness.hx 注入 readHostMoney（// issue #230：Session 单例非显示对象沿树走不到、host 是存取器裸读 undefined——hostMoney 词表键的读取通道只能由 harness 窄口提供）");
		if (!FileSystem.exists(RUNNER_PATH)) {
			Assert.fail('${RUNNER_PATH} 缺失：场景运行器本体');
			return;
		}
		var runnerSrc = File.getContent(RUNNER_PATH);
		Assert.isTrue(runnerSrc.indexOf("hostMoney") >= 0,
			"scenario.mjs 收编 hostMoney 状态键（// issue #230 扩词表；snapshot() 按声明落键——hasOwnProperty 判定，0 是合法金币值不能真值判）");
	}

	// ---------------------------------------------------------------- 基线记录侧

	// 记录五步全绿 + hostMoney 实测锚（enter 0 → confirmSell 3729 →
	// refresh 0）落盘——自录基线（--update-record 首录）后此门转绿，
	// 后续回归跑不齐即红
	public function test_record_all_steps_green_with_money_anchors() {
		var record = loadJson(RECORD_PATH, "refresh-money 基线记录");
		if (record == null) {
			return;
		}
		Assert.equals("refresh-money", Std.string(Reflect.field(record, "scenario")), "基线 scenario == refresh-money");
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(5, steps.length, '基线判定清单五步一判，got ${steps.length}');
		if (steps.length != 5) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")));
		Assert.equals("openWarehouse", Std.string(Reflect.field(steps[1], "name")));
		Assert.equals("sellAllClick", Std.string(Reflect.field(steps[2], "name")));
		Assert.equals("confirmSell", Std.string(Reflect.field(steps[3], "name")));
		Assert.equals("refresh", Std.string(Reflect.field(steps[4], "name")));
		for (st in steps) {
			Assert.isTrue(Reflect.field(st, "pass") == true,
				'step ${Std.string(Reflect.field(st, "name"))} pass == true（请求/状态全命中）');
		}
		Assert.equals(0, hostMoneyOf(steps[0]),
			"enter 实测 hostMoney==0（快照初始账——readHostMoney 通道机器证据：harness 窄口读得到 host._money）");
		Assert.equals(3729, hostMoneyOf(steps[3]),
			"confirmSell 实测 hostMoney==3729（本地增量落地：updateHostAccount(money,0,0)，WarehouseController.hx:188——背离真实发生，非真空转）");
		Assert.equals(0, hostMoneyOf(steps[4]),
			"refresh 实测 hostMoney==0（// issue #230 修复的机器证据：回填差值 −3729 落回快照值——无修复时滞留 3729，此断言即红）");
	}

	// 请求序列：整份记录 user/run 恰两发（boot + 点击刷新——
	// RefreshScenarioContractTest 同款口径）；saleAll 恰一发（在飞闸
	// 防连点的镜像：确认窗 close 后 _confirmFn 只跑一回）
	public function test_record_journal_counts() {
		var record = loadJson(RECORD_PATH, "refresh-money 基线记录");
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
		var saleAllCount = 0;
		for (r in reqs) {
			var mod = Std.string(Reflect.field(r, "mod"));
			var act = Std.string(Reflect.field(r, "act"));
			if (mod == "user" && act == "run") {
				userRunCount++;
				var params:Dynamic = Reflect.field(r, "params");
				if (params != null && Std.string(Reflect.field(params, "flag")) == "1") {
					reloadCount++;
				}
			}
			if (mod == "repertory" && act == "saleAll") {
				saleAllCount++;
			}
		}
		Assert.equals(2, userRunCount,
			'user/run 整份记录恰 2 次（boot 一发 + 点击刷新一发——RefreshScenarioContractTest 同款口径），got ${userRunCount}');
		Assert.equals(1, reloadCount,
			'带 flag="1" 的 reload 形态恰 1 次，got ${reloadCount}');
		Assert.equals(1, saleAllCount,
			'repertory/saleAll 恰 1 次（确认窗 close → _confirmFn 单跑，WarehouseModel.sellAll 单发），got ${saleAllCount}');
	}
}
