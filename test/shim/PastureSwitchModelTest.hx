package shim;

import common.LocalData;
import utest.Assert;

// PastureSwitchModelTest —— issue #516「[牧场入口 6/7] 点木牌进牧场、点「农场」
// 回来」write-tests 阶段。被测 src/shim/PastureSwitchModel 本单交付的是 stub
//（全部方法 throw "not implemented"）：本文件对实现前状态失败，实施阶段按
// stub 类头的决策表/端口调用时刻/台账规则充真身后转绿。
//
// 测试形态：纯逻辑——不碰显示树、不联网、不读真实时间（时间全由调用方喂，
// BootProgressModel 先例）。共享位走注入口（InGamePayModel 先例）：LedgerTape
// 充当读写口的替身（live 模拟七个共享位的「现值」——布线侧真身才碰
// CommonData/PopUpManager），writePort 既回写 live 又留痕，「回农场后 live 里
// 是农场自己的值」就是 issue 第 1~3 项的机器面。
//
// 期望值出处：切换单元原版不存在（两侧本是两个 swf 进程、QQ 页面跳转在移植
// 版是空操作），行为面大头标 // issue #516（决策表、45 秒看门狗、失败文案、
// 台账七键、尝试代）；有原版对应的逐处锚 legacy/反编译（各用例内注）。
//
// 全局卫生：SkinRoute.setSide 与 LocalData 串门位是进程级静态——本类注册在
// shim.SkinRouteTest（其首个用例断言进程默认侧=农场）之后，且 setup/tearDown
// 逐用例钉回进程默认，先后序用例互不影响。
class PastureSwitchModelTest {
	public function new() {}

	static final FRIEND_JSON:String = '{"uId":10001,"uName":"visitor"}';

	public function setup() {
		// 前序用例类（如 SkinRouteTest）可能动过进程侧/串门位：逐用例钉回进程默认
		SkinRoute.setSide(SkinRoute.SIDE_FARM);
		LocalData.useExpressUser = false;
		LocalData.expressUser = null;
	}

	public function tearDown() {
		SkinRoute.setSide(SkinRoute.SIDE_FARM);
		LocalData.useExpressUser = false;
		LocalData.expressUser = null;
	}

	// ================================================================
	// 状态机（issue 测试清单：正常进、正常回）
	// ================================================================

	// 正常进全链：点击木牌起机 → config → materials → data → 场景显示入牧场。
	// 进入口形态：BackgroundScreen.onNavBtnClicked → FarmApplication.
	// onEnterPasture（src/module/FarmApplication.hx:221）→ setExpressUser
	//（:198-202：同宿主 toApp(358, "")、好友 toApp(358, JSON)）→ 布线把 358
	// 转进本模型（issue #516）
	public function test_normal_enter_walks_config_materials_data_to_pasture() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.equals(PastureSwitchModel.STATE_FARM, m.state());
		Assert.equals(SkinRoute.SIDE_FARM, SkinRoute.getSide());
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested("", 1000));
		Assert.equals(1, m.bootCount());
		Assert.equals(1, m.currentAttempt());
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state());
		Assert.equals(PastureSwitchModel.STEP_CONFIG, m.currentStep());
		// 侧翻发生在点击（进决策）内而不是场景显示时：mc 树类的皮肤绑定在
		// 类初始化/Master2 构造期走 SkinRoute.route() 按当前侧取库
		//（src/shim/SkinRoute.hx:21-22——切换单元负责 setSide）
		Assert.equals(SkinRoute.SIDE_PASTURE, SkinRoute.getSide());
		// 首次进的端口形态：关一次农场开着的窗 + 捕获农场 7 键（捕获必须先于
		// FarmWorld 构造器写共享位，由调用结构保障）；牧场侧尚无捕获值，不发生
		// 恢复写、不派发 expressUserChange（fresh 起机的好友载荷由 runFn 内联
		// 消费，src/mc/control/MainCommand.hx:1838-1841）
		Assert.equals(1, t.closeWindowsCalls);
		Assert.equals(7, t.reads.length);
		Assert.equals(0, t.writes.length);
		Assert.equals(0, t.expressChangeCalls);
		Assert.equals(0, t.failureNoticeCalls);
		// 空串 = 进自己的牧场（原版 FarmWorld.addCallback 非空才置位，
		// legacy/decompiled/mcloader_v_53/scripts/FarmWorld.as:184-189）
		Assert.isFalse(LocalData.useExpressUser);
		// 装载期间：农场画面仍是背景（activeSide 不变），两侧都不吃输入
		//（原版此刻页面已跳转——stub 类头裁决）
		Assert.equals(SkinRoute.SIDE_FARM, m.activeSide());
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_FARM));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		Assert.isNull(m.failureInfo());
		// 三步推进（FarmWorld 配置装载 → 素材队列+Master2 挂树 → 玩家数据）
		m.onConfigLoaded(1);
		Assert.equals(PastureSwitchModel.STEP_MATERIALS, m.currentStep());
		m.onMainAdded(1);
		Assert.equals(PastureSwitchModel.STEP_DATA, m.currentStep());
		m.onTick(30000);
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state(), "中途 tick 不判超时");
		// 主场景显示（Master2 gameStart 双门齐，src/module/Master2.hx:212/:338）
		m.onSceneShown(1);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
		Assert.equals(SkinRoute.SIDE_PASTURE, m.activeSide());
		Assert.equals(PastureSwitchModel.STEP_NONE, m.currentStep());
		Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_FARM));
		// 链上通知不产生端口调用
		Assert.equals(0, t.writes.length);
		Assert.equals(1, t.closeWindowsCalls);
		// 场景显示后看门狗停：任意 tick 不再判超时
		m.onTick(1000000);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
	}

	// 正常回：点顶栏「农场」（HeadBar.navigateClick → setExpressUser(currentUser,
	// true) → 空串，src/mc/view/main/head/HeadBar.hx:162-165 → MainCommand.
	// setExpressUser → toApp(353, "")，src/mc/control/MainCommand.hx:3533-3539）
	// → 恢复农场自己的共享位（issue #516）
	public function test_normal_return_restores_farm() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		bootToScene(m, t);
		var readsBefore = t.reads.length;
		Assert.equals(PastureSwitchModel.RETURN_OWN_FARM, m.onReturnRequested(""));
		Assert.equals(PastureSwitchModel.STATE_FARM, m.state());
		Assert.equals(SkinRoute.SIDE_FARM, SkinRoute.getSide());
		Assert.equals(SkinRoute.SIDE_FARM, m.activeSide());
		Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_FARM));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		Assert.isNull(m.returnFriendUser(), "自家回程不带好友");
		// 回程端口形态：关一次牧场开着的窗 + 捕获牧场 7 键 + 恢复农场 7 键
		Assert.equals(2, t.closeWindowsCalls);
		Assert.equals(readsBefore + 7, t.reads.length);
		Assert.equals(7, t.writes.length);
		Assert.equals(0, t.failureNoticeCalls, "正常回不弹失败提示");
		// 回农场后七个共享位都是农场自己的值（issue 第 1~3 项的「回」半边）
		assertLiveAllFarm(t);
	}

	// 装载中反复点木牌：只起一次机（issue 测试清单第 3 条）
	public function test_repeated_enter_clicks_during_loading_start_only_one_boot() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested("", 1000));
		var readsAfterFirst = t.reads.length;
		var writesAfterFirst = t.writes.length;
		// 第二次点击载荷不同也一样忽略：已在飞的第一次点击决定串门位
		Assert.equals(PastureSwitchModel.ENTER_IGNORED, m.onEnterRequested(FRIEND_JSON, 1500));
		Assert.equals(PastureSwitchModel.ENTER_IGNORED, m.onEnterRequested("", 1600));
		Assert.equals(1, m.bootCount());
		Assert.equals(1, m.currentAttempt());
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state());
		Assert.equals(readsAfterFirst, t.reads.length);
		Assert.equals(writesAfterFirst, t.writes.length);
		Assert.equals(1, t.closeWindowsCalls);
		// 忽略的点击不得覆盖在飞的载荷（第一次点击的空串决定已在跑）
		Assert.isFalse(LocalData.useExpressUser);
		Assert.isNull(LocalData.expressUser);
	}

	// ================================================================
	// 失败（issue 测试清单第 4 条：三种失败都回农场）
	// ================================================================

	// 配置/素材装载错（FarmWorld.LOAD_ERROR——issue #513 为切换单接住而加的
	// 登记型偏差）、玩家数据请求失败（RUN_ERROR——原版把玩家晾在 InitLoading
	// 错误文案上，src/module/Master2.hx:362，所以要自动回农场）：都回农场、
	// 弹「牧场没有加载成功，请稍后再试」（issue 原文文案）、恢复农场共享位
	public function test_all_three_failure_kinds_return_to_farm_with_reason_and_step() {
		var cases:Array<{why:String, drive:PastureSwitchModel->LedgerTape->Void,
				reason:String, step:String}> = [
			{why: "配置装载出错", drive: failAtConfig,
				reason: PastureSwitchModel.FAIL_LOAD, step: PastureSwitchModel.STEP_CONFIG},
			{why: "素材装载出错", drive: failAtMaterials,
				reason: PastureSwitchModel.FAIL_LOAD, step: PastureSwitchModel.STEP_MATERIALS},
			{why: "玩家数据请求失败", drive: failAtData,
				reason: PastureSwitchModel.FAIL_DATA, step: PastureSwitchModel.STEP_DATA}
		];
		for (c in cases) {
			var t = new LedgerTape();
			setFarmLiveValues(t);
			var m = t.newModel();
			m.onEnterRequested("", 1000);
			c.drive(m, t);
			Assert.equals(PastureSwitchModel.STATE_FARM, m.state(), c.why);
			Assert.equals(SkinRoute.SIDE_FARM, SkinRoute.getSide(), c.why);
			Assert.equals(SkinRoute.SIDE_FARM, m.activeSide(), c.why);
			Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_FARM), c.why);
			Assert.equals(c.reason, m.failureInfo().reason, c.why);
			Assert.equals(c.step, m.failureInfo().step, c.why);
			// 失败提示恰一次，文案常量逐字（布线用它开农场现有提示窗）
			Assert.equals(1, t.failureNoticeCalls, c.why);
			Assert.equals("牧场没有加载成功，请稍后再试", PastureSwitchModel.FAILURE_NOTICE_TEXT, c.why);
			// 失败回程恢复农场 7 键；失败路径不捕获牧场（半途写进去的是启动
			// 残值，回牧场时 cgi_enter/装配面会重写——stub 类头台账规则）
			Assert.equals(7, t.writes.length, c.why);
			assertLiveAllFarm(t, c.why);
			Assert.equals(2, t.closeWindowsCalls, c.why);
		}
	}

	// 45 秒看门狗：自点击时刻计（issue「从点击算起 45 秒还没显示主场景」），
	// 边界逐字：44999 不判、恰 45000 判；判停在哪一步（此时停 data 步）
	public function test_watchdog_fires_exactly_at_45_seconds_from_click() {
		Assert.equals(45000, PastureSwitchModel.ENTER_TIMEOUT_MS);
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		m.onConfigLoaded(1);
		m.onMainAdded(1);
		setPastureLiveValues(t);
		m.onTick(1000 + 44999);
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state(), "44.999 秒不判失败");
		Assert.equals(0, t.failureNoticeCalls);
		m.onTick(1000 + 45000);
		Assert.equals(PastureSwitchModel.STATE_FARM, m.state(), "恰 45 秒判失败回农场");
		Assert.equals(PastureSwitchModel.FAIL_TIMEOUT, m.failureInfo().reason);
		Assert.equals(PastureSwitchModel.STEP_DATA, m.failureInfo().step);
		Assert.equals(1, t.failureNoticeCalls);
		assertLiveAllFarm(t);
		// 超时同数据失败：实例已在树上，再进走断点续跑
		Assert.equals(PastureSwitchModel.ENTER_RESUME_BOOT, m.onEnterRequested("", 46000));
	}

	// ================================================================
	// 失败后再进（issue 测试清单第 5 条）
	// ================================================================

	// 配置/素材失败时 Master2 尚未挂树（FarmWorld.addMain 未跑）：实例不存在，
	// 再进重新起机
	public function test_after_load_failure_reenter_starts_fresh_boot() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		m.onLoadFailed(1);
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested("", 2000));
		Assert.equals(2, m.bootCount());
		Assert.equals(2, m.currentAttempt());
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state());
		Assert.equals(PastureSwitchModel.STEP_CONFIG, m.currentStep());
		// 失败恢复 7 写之外，新起机照常重捕农场 7 键（同值重捕无害）
		Assert.equals(14, t.reads.length);
		Assert.equals(7, t.writes.length);
		bootToScene(m, t);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
	}

	// 数据失败时实例已在树上、场景未显示过：再进走断点续跑（重发
	// mainCommand.run），config/materials 不重跑
	public function test_after_data_failure_reenter_resumes_existing_boot() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		m.onConfigLoaded(1);
		m.onMainAdded(1);
		m.onDataFailed(1);
		Assert.equals(PastureSwitchModel.ENTER_RESUME_BOOT, m.onEnterRequested("", 2000));
		Assert.equals(1, m.bootCount(), "续跑不起第二次机");
		Assert.equals(2, m.currentAttempt());
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state());
		Assert.equals(PastureSwitchModel.STEP_DATA, m.currentStep(), "断点步不倒退");
		// 失败恢复 7 写之外，续跑重捕农场 7 键（续跑的 runFn 会再写 serverTime）
		Assert.equals(14, t.reads.length);
		Assert.equals(7, t.writes.length);
		// 续跑不派发 expressUserChange：重入的 runFn 自会消费 useExpressUser
		//（src/mc/control/MainCommand.hx:1838-1841），派发反而 setUser 双跑
		Assert.equals(0, t.expressChangeCalls);
		// 续跑从 data 步收尾
		setPastureLiveValues(t);
		m.onSceneShown(2);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
	}

	// 带好友载荷的续跑：换人重访好友牧场，串门位照常解码置位
	public function test_resume_after_data_failure_carries_friend_payload() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested(FRIEND_JSON, 1000));
		Assert.isTrue(LocalData.useExpressUser);
		m.onConfigLoaded(1);
		m.onMainAdded(1);
		m.onDataFailed(1);
		Assert.equals(PastureSwitchModel.ENTER_RESUME_BOOT, m.onEnterRequested(FRIEND_JSON, 2000));
		Assert.isTrue(LocalData.useExpressUser);
		Assert.same(friendUser(), LocalData.expressUser);
		m.onSceneShown(2);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
	}

	// ================================================================
	// 复用（issue 测试清单第 6 条：再进复用同一份）
	// ================================================================

	// 显示过主场景的实例常驻不销毁：再进不起机、直接切换，且要让
	// Master2.expressUserChange 跑（issue 原文；src/module/Master2.hx:568）
	public function test_reentry_reuses_built_pasture_without_new_boot() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		bootToScene(m, t);
		m.onReturnRequested("");
		var writesBefore = t.writes.length;
		var readsBefore = t.reads.length;
		Assert.equals(PastureSwitchModel.ENTER_SWITCH_INSTANT, m.onEnterRequested("", 5000));
		Assert.equals(1, m.bootCount(), "复用不起第二次机");
		Assert.equals(1, m.currentAttempt(), "复用不换尝试代（没有起机链通知要绑定）");
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
		Assert.equals(SkinRoute.SIDE_PASTURE, m.activeSide());
		Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		// 复用进的端口形态：关一次窗 + 重捕农场 7 键 + 恢复牧场 7 键 + 派发
		// 一次 expressUserChange（恢复写在前——牧场代码取到的是自己的共享位）
		Assert.equals(writesBefore + 7, t.writes.length);
		Assert.equals(readsBefore + 7, t.reads.length);
		Assert.equals(1, t.expressChangeCalls);
		// 复用后看门狗不计时
		m.onTick(10000000);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
	}

	// 已在牧场时再收 358（真实来源：cgi_register 的 openVipToMcFn 会在牧场里
	// 再发，src/mc/control/MainCommand.hx:3136-3139）：忽略，不重复建不重复
	// 切换（issue 测试清单第 7 条）
	public function test_enter_request_while_in_pasture_is_ignored() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		bootToScene(m, t);
		var readsBefore = t.reads.length;
		var writesBefore = t.writes.length;
		var closesBefore = t.closeWindowsCalls;
		Assert.equals(PastureSwitchModel.ENTER_IGNORED, m.onEnterRequested("", 2000));
		Assert.equals(PastureSwitchModel.ENTER_IGNORED, m.onEnterRequested(FRIEND_JSON, 2100));
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
		Assert.equals(1, m.bootCount());
		Assert.equals(readsBefore, t.reads.length);
		Assert.equals(writesBefore, t.writes.length);
		Assert.equals(closesBefore, t.closeWindowsCalls);
		Assert.isFalse(LocalData.useExpressUser, "忽略的进请求不写串门位");
	}

	// ================================================================
	// 共享位台账（issue 第 1~3 项：进、回之后，各值等于那一边自己的值）
	// ================================================================

	// 全往返：首次进不还（启动链自己写）→ 回还农场 → 复用进还牧场 → 再回还
	// 农场。七键逐键对值——键漏一个就红
	public function test_shared_ledger_round_trips_each_side_values() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		Assert.equals(0, t.writes.length, "首次进不发生恢复写（牧场侧尚无捕获值）");
		bootToScene(m, t);
		m.onReturnRequested("");
		assertLiveAllFarm(t, "回农场后七个键都是农场自己的值");
		m.onEnterRequested("", 2000);
		assertLiveAllPasture(t, "复用进恢复牧场自己的值");
		m.onReturnRequested("");
		assertLiveAllFarm(t, "再回农场仍恢复农场自己的值");
	}

	// 键表恰七键、与逐键常量一一对应（多、少、重复都红）——issue 第 5 项普查
	// 落进类头的机器面：七键是「双边都写」的普查结果，实现阶段普查到新键必须
	// 同 commit 扩表并扩本用例
	public function test_shared_key_list_is_exactly_the_seven_census_keys() {
		Assert.equals(7, PastureSwitchModel.SHARED_KEYS.length);
		Assert.same([
			PastureSwitchModel.SHARED_POPUP_LAYER, PastureSwitchModel.SHARED_ROOT,
			PastureSwitchModel.SHARED_RSL_LOADER, PastureSwitchModel.SHARED_RSL_MANAGER,
			PastureSwitchModel.SHARED_APPLICATION_DOMAIN, PastureSwitchModel.SHARED_GET_KEY,
			PastureSwitchModel.SHARED_SERVER_TIME
		], PastureSwitchModel.SHARED_KEYS);
		// 行为面：捕获循环按本表逐键读（多读、少读、读错键都红）——表数据是
		// stub 里已真实存在的常量，只有这条行为面保证本用例对实现前状态失败
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		Assert.same(PastureSwitchModel.SHARED_KEYS, t.reads, "进转移的捕获读恰走本表");
	}

	// ================================================================
	// 第 4 项：在一边操作，另一边没有任何动作
	// ================================================================

	// inputEnabled 总门：布线用它过滤两侧 stage 监听（农场 CursorLayer(:145)/
	// FarmLayer(:78)/TipLayer(:114)/ToolBar(:246)/ToolBoxBar(:190/:269)/
	// ToolTipLayer(:123)/PopUpLayer(:110)，牧场 mc/view/main/cursor/CursorLayer
	// (:83)/FloatingLayer(:92)/TipLayer(:64)/WindowLayer(:132)——issue 原文）
	public function test_input_gate_fires_only_for_the_visible_side() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_FARM));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		m.onEnterRequested("", 1000);
		// 装载中两侧都不吃输入（农场画面虽在，用户已点击离开——stub 类头裁决）
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_FARM));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		bootToScene(m, t);
		Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_PASTURE));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_FARM));
		m.onReturnRequested("");
		Assert.isTrue(m.inputEnabled(SkinRoute.SIDE_FARM));
		Assert.isFalse(m.inputEnabled(SkinRoute.SIDE_PASTURE));
	}

	// 10 往返不增长（issue 测试清单：来回 10 次监听器/计时器/牧场实例数不
	// 增长）：模型面钉「调用形态恒定 + 零起机」；真机监听器/计时器计数由合并
	// 期模拟器核（stub 类头「布线半边的职责」）
	public function test_ten_round_trips_do_not_grow_calls_boots_or_instances() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		bootToScene(m, t);
		var reads0 = t.reads.length;
		var writes0 = t.writes.length;
		var closes0 = t.closeWindowsCalls;
		var dispatch0 = t.expressChangeCalls;
		for (i in 0...10) {
			Assert.equals(PastureSwitchModel.RETURN_OWN_FARM, m.onReturnRequested(""), '第 ${i} 次回程');
			Assert.equals(PastureSwitchModel.ENTER_SWITCH_INSTANT, m.onEnterRequested("", 2000 + i), '第 ${i} 次复用进');
		}
		Assert.equals(1, m.bootCount(), "十次往返不新增起机（牧场实例常驻复用）");
		// 每往返恒定 +2 关窗（回程关牧场、进关农场）+14 读（两侧各捕 7）+14 写
		//（两侧各还 7）+1 派发；任何随次数增长的位都会在这里现形
		Assert.equals(reads0 + 140, t.reads.length);
		Assert.equals(writes0 + 140, t.writes.length);
		Assert.equals(closes0 + 20, t.closeWindowsCalls);
		Assert.equals(dispatch0 + 10, t.expressChangeCalls);
	}

	// ================================================================
	// 串门载荷（issue：空载荷进自己 / 有载荷进好友牧场）
	// ================================================================

	// 空载荷：进自己的牧场，标志为 false（原版 FarmWorld.addCallback 非空才
	// 置位，legacy/decompiled/mcloader_v_53/scripts/FarmWorld.as:184-189；
	// 农场侧同宿主分支发空串，src/module/FarmApplication.hx:198-201）
	public function test_enter_payload_empty_is_own_pasture_flag_false() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested("", 1000));
		Assert.isFalse(LocalData.useExpressUser);
		Assert.isNull(LocalData.expressUser);
	}

	// 好友载荷：JSON 解码入 LocalData.expressUser、标志置 true
	//（legacy/decompiled/mcloader_v_53/scripts/FarmWorld.as:186-189 的移植版
	// 通道；载荷来源 src/module/FarmApplication.hx:202 JSON.encode(param1)）
	public function test_enter_payload_friend_decodes_into_express_user() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested(FRIEND_JSON, 1000));
		Assert.isTrue(LocalData.useExpressUser);
		Assert.same(friendUser(), LocalData.expressUser);
	}

	// ================================================================
	// 好友载荷回程（真实来源：牧场好友条 nc_btn → setExpressUser(fiendData)，
	// src/mc/view/main/friend/Friend.hx:481 + src/mc/control/MainCommand.hx:3537）
	// ================================================================

	// 回程带好友载荷：回的是好友农场——布线 new Friend(解码结果) 派发
	// MSG_SWITCH_USER（农场侧原版语义 legacy/decompiled/main3_v_221/scripts/
	// module/Main.as:346-351）；共享位照常先恢复农场自己的。随后再进自己
	// 牧场：空串重写串门位（issue「从好友牧场回、再进自己牧场时标志要清」）
	public function test_return_with_friend_payload_switches_farm_to_friend() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		bootToScene(m, t);
		Assert.equals(PastureSwitchModel.RETURN_FRIEND_FARM, m.onReturnRequested(FRIEND_JSON));
		Assert.equals(PastureSwitchModel.STATE_FARM, m.state());
		Assert.same(friendUser(), m.returnFriendUser(), "解码结果交布线层 new Friend(...)");
		assertLiveAllFarm(t, "带好友回程同样先恢复农场自己的共享位");
		Assert.equals(PastureSwitchModel.ENTER_SWITCH_INSTANT, m.onEnterRequested("", 3000));
		Assert.isFalse(LocalData.useExpressUser, "再进自己：空串把标志清回 false");
	}

	// ================================================================
	// 过代通知（#474 BootProgress 教训：上一次的迟到回调不能推进/打掉新一轮）
	// ================================================================

	public function test_stale_attempt_notifications_are_ignored() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		m.onConfigLoaded(1);
		m.onLoadFailed(1);
		var writesAfterFail = t.writes.length;
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested("", 2000));
		// 上一轮迟到的失败/完成/推进：不得把第二次尝试打失败、不得推进它的步
		m.onDataFailed(1);
		m.onSceneShown(1);
		m.onLoadFailed(1);
		m.onConfigLoaded(1);
		Assert.equals(PastureSwitchModel.STATE_ENTERING, m.state());
		Assert.equals(PastureSwitchModel.STEP_CONFIG, m.currentStep(), "迟到 onSceneShown(1) 不推进第 2 次尝试");
		Assert.equals(writesAfterFail, t.writes.length, "迟到失败不产生恢复写");
		Assert.equals(1, t.failureNoticeCalls, "迟到失败不再弹提示");
		Assert.equals(PastureSwitchModel.FAIL_LOAD, m.failureInfo().reason, "失败记录仍是第一次尝试的真实失败");
		// 第 2 次尝试自己的链照常走
		m.onConfigLoaded(2);
		m.onMainAdded(2);
		m.onSceneShown(2);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
	}

	// RUN_COMP 重触发形态（runCompHandler 再次走到 gameStart 前的监听）：
	// 场景已显示后再收 onSceneShown 是空操作，不破坏牧场态、不影响后续回程
	public function test_scene_shown_refire_is_a_noop() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		m.onEnterRequested("", 1000);
		bootToScene(m, t);
		var readsBefore = t.reads.length;
		m.onSceneShown(1);
		Assert.equals(PastureSwitchModel.STATE_PASTURE, m.state());
		Assert.equals(readsBefore, t.reads.length);
		Assert.equals(PastureSwitchModel.RETURN_OWN_FARM, m.onReturnRequested(""));
	}

	// 牧场态外收不到回程（原版牧场 app 没起来就不会发 353）：防御性忽略，
	// 不产生任何端口调用
	public function test_return_request_outside_pasture_is_ignored() {
		var t = new LedgerTape();
		setFarmLiveValues(t);
		var m = t.newModel();
		Assert.equals(PastureSwitchModel.RETURN_IGNORED, m.onReturnRequested(""));
		Assert.equals(0, t.closeWindowsCalls);
		Assert.equals(0, t.reads.length);
		Assert.equals(0, t.writes.length);
		Assert.equals(PastureSwitchModel.ENTER_START_BOOT, m.onEnterRequested("", 1000));
		Assert.equals(PastureSwitchModel.RETURN_IGNORED, m.onReturnRequested(FRIEND_JSON), "装载中也收不到回程");
		Assert.equals(0, t.writes.length);
	}

	// ================================================================
	// 替身与推进工具
	// ================================================================

	// 好友载荷解码后的期望对象（FRIEND_JSON 的真身）
	private function friendUser():Dynamic {
		return {uId: 10001, uName: "visitor"};
	}

	// 布线侧真身的七个共享位现值替身：F_* = 农场侧、P_* = 牧场侧各自写过的活值
	private function setFarmLiveValues(t:LedgerTape):Void {
		for (key in PastureSwitchModel.SHARED_KEYS) {
			t.live.set(key, "F_" + key);
		}
	}

	private function setPastureLiveValues(t:LedgerTape):Void {
		for (key in PastureSwitchModel.SHARED_KEYS) {
			t.live.set(key, "P_" + key);
		}
	}

	private function assertLiveAllFarm(t:LedgerTape, ?why:String):Void {
		for (key in PastureSwitchModel.SHARED_KEYS) {
			Assert.equals("F_" + key, t.live.get(key), why == null ? key : why + "：" + key);
		}
	}

	private function assertLiveAllPasture(t:LedgerTape, ?why:String):Void {
		for (key in PastureSwitchModel.SHARED_KEYS) {
			Assert.equals("P_" + key, t.live.get(key), why == null ? key : why + "：" + key);
		}
	}

	// 起机链推进到主场景显示。含模拟启动代码自写共享位（FarmWorld 构造器的
	// rslLoader/applicationDomain、Master2 的 root/rslManager/弹窗层/serverTime/
	// getKey——翻译代码的写，不经模型端口）
	private function bootToScene(m:PastureSwitchModel, t:LedgerTape):Void {
		setPastureLiveValues(t);
		m.onConfigLoaded(m.currentAttempt());
		m.onMainAdded(m.currentAttempt());
		m.onSceneShown(m.currentAttempt());
	}

	// 失败注入口的表驱动驱动器：各步先模拟启动代码已写共享位再失败
	private function failAtConfig(m:PastureSwitchModel, t:LedgerTape):Void {
		setPastureLiveValues(t);
		m.onLoadFailed(1);
	}

	private function failAtMaterials(m:PastureSwitchModel, t:LedgerTape):Void {
		m.onConfigLoaded(1);
		setPastureLiveValues(t);
		m.onLoadFailed(1);
	}

	private function failAtData(m:PastureSwitchModel, t:LedgerTape):Void {
		m.onConfigLoaded(1);
		m.onMainAdded(1);
		setPastureLiveValues(t);
		m.onDataFailed(1);
	}
}

// 读写口替身：live 充七个共享位的「现值」，writePort 既回写 live 又留痕——
// 往返断言「回农场后 live 是农场自己的值」直接钉 issue 第 1~3 项；计数器留
// 端口调用形态（10 往返不增长用例的消费面）
private class LedgerTape {
	public var live:Map<String, Dynamic> = new Map<String, Dynamic>();
	public var reads:Array<String> = [];
	public var writes:Array<{key:String, value:Dynamic}> = [];
	public var closeWindowsCalls:Int = 0;
	public var expressChangeCalls:Int = 0;
	public var failureNoticeCalls:Int = 0;

	public function new() {}

	public function readPort(key:String):Dynamic {
		reads.push(key);
		return live.get(key);
	}

	public function writePort(key:String, value:Dynamic):Void {
		live.set(key, value);
		writes.push({key: key, value: value});
	}

	public function newModel():PastureSwitchModel {
		return new PastureSwitchModel(readPort, writePort, function() {
			closeWindowsCalls++;
		}, function() {
			expressChangeCalls++;
		}, function() {
			failureNoticeCalls++;
		});
	}
}
