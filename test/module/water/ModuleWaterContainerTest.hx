package module.water;

import common.Consts;
import common.Settings;
import common.Session;
import entities.Player;
import framework.base.BaseLayer;
import module.FarmApplication;
import module.FarmStage;
import openfl.display.DisplayObject;
import utest.Assert;

/**
 * ModuleWater 容器时序纯逻辑（issue #482）：模块注册时容器传 null
 * （FarmApplication.as:1055 `m.loadLater([Consts.MSG_LOAD_WATER],null)`），
 * 容器平时只由 onGameLoop 补（ModuleWater.as:38-40），而加载成功
 * （onModuleLoadSuccess，ModuleWater.as:75-92）里 WaterController.initialze
 * 直接拿 m_module.container 挂 view（WaterController.as:390 守卫、:394
 * addChild）——原版素材走网络、必晚于主循环第一次 tick，这个先后永远
 * 成立；移植后素材本地化，加载成功可能抢在主循环 tick 之前，容器还是
 * null → addChild 被静默跳过 → 鱼塘永不出现（issue #482 现象）。
 * 修复（// issue #482）：onModuleLoadSuccess 在创建控制器之前补取场景层，
 * 与 onGameLoop 的同一句 getLayerByName(LAYER_SCENE_CONTENT)。
 *
 * 三个用例对应 issue #482 验收三条：
 * 1) 容器为空时直接走加载成功：view 已加到 LAYER_SCENE_CONTENT 上
 *   （修复前红）。
 * 2) 主循环先补好容器、再加载成功（正常顺序，原版即此路径）：结果相同
 *   ——view 只加了一次，占位加载动画被移除。
 * 3) 加载成功之后再调 onGameLoop：不重建加载动画，终态与 1/2 相同。
 *
 * 环境口径（同 WaterModelTest）：
 * - NetHelper.sendRequest 在 theApp == null 时 no-op（测试进程不跑 Main，
 *   恒 null）——initialze → onInitialized → checkWhiteList/loadFishes 的
 *   cgi_fish_index 不出网；Session 注入 host/currentUser 同 uId 1（me=true
 *   → checkWhiteList → loadFishes），否则 loadFishes 组 {"ownerId":
 *   currentUser._uId} 时直接 NPE（#37 write-tests 踩过）。
 * - 素材缺位安全：根包 PoolMap shim 不进 eval 类表（SymbolClass dceAnchor
 *   整段 #if !eval），PoolMap.createPoolMap 的 _pool == null 全跳、
 *   initializeCalculations 不进；Settings.m_configDataModel == null →
 *   WaterPool.loadRes 的 getSecondUrl("water") 得 "" 早退——WaterPool 在
 *   eval 构造安全，view 是无素材时间轴的空壳，够断言挂层关系。
 * - FarmStage ctor 只清字段不建层（FarmStage.as:76-84），getLayerByName
 *   只查 m_layers（:312-331）——fixture 手工压入 name=
 *   LAYER_SCENE_CONTENT 的 BaseLayer，再把 app.view 指向它，farmView 的
 *   getLayerByName 才有解（app.farmView 取 `view as FarmStage`，
 *   FarmApplication.as:976-979）。
 *
 * 出处：
 * - legacy/decompiled/main3_v_221/scripts/module/FarmApplication.as:1055
 *   （loadLater([Consts.MSG_LOAD_WATER],null)——容器传 null；:1071 500ms
 *   派 MSG_LOAD_WATER；移植同文 src/module/FarmApplication.hx:960/:984）
 * - legacy/decompiled/main3_v_221/scripts/module/water/ModuleWater.as
 *   （:27-58 onGameLoop：_waterCtrl null 支 :38-40 补 m_container、:42-56
 *   建 FarmLoading 占位且仅 m_container != null 才挂层；:75-92
 *   onModuleLoadSuccess：:75-87 反射装配控制器、:88-91 占位移除）
 * - legacy/decompiled/pool_v_13/scripts/module/water/WaterController.as
 *   （:378-398 initialze：:390 `m_module != null && m_module.container !=
 *   null` 守卫、:394 addChild——容器空即静默跳过，本 issue 根因）
 * - 容器为空时加载成功补取场景层：// issue #482（原版不需要：素材走网络
 *   必晚于主循环；素材本地化后先后顺序会反过来，主循环不一定先到）
 */
@:access(module.water.ModuleWater)
@:access(framework.base.Module)
@:access(module.FarmStage)
@:access(common.Settings)
class ModuleWaterContainerTest {
	public function new() {}

	var savedHost:Player;
	var savedCurrentUser:Player;

	var app:FarmApplication;
	var stage:FarmStage;
	var sceneLayer:BaseLayer;
	var water:ModuleWater;

	public function setup() {
		var s = Session.getInstance();
		savedHost = s.host;
		savedCurrentUser = s.currentUser;

		// Session 注入（WaterModelTest 同款）：me=true，initialze →
		// onInitialized → checkWhiteList → loadFishes 不出网也不 NPE
		var mePlayer = new Player({});
		mePlayer._uId = 1;
		s.host = mePlayer;
		s.currentUser = mePlayer;

		// WaterPool.loadRes 早退前提：无 secondList 配置（getSecondUrl
		// 在 m_configDataModel == null 时得 ""，Settings.hx:152-160）
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().m_configDataModel = null;

		// 场景层：注册后 getLayerByName(LAYER_SCENE_CONTENT) 才有解
		app = new FarmApplication();
		stage = new FarmStage(app);
		sceneLayer = new BaseLayer(app);
		sceneLayer.name = Consts.LAYER_SCENE_CONTENT;
		stage.m_layers.push(sceneLayer);
		app.view = stage;

		// 模块按 FarmApplication.as:1055 同款注册：容器传 null
		water = new ModuleWater(app);
		water.loadLater([Consts.MSG_LOAD_WATER], null);
	}

	public function teardown() {
		var s = Session.getInstance();
		s.host = savedHost;
		s.currentUser = savedCurrentUser;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().m_configDataModel = null;
	}

	// initialze 建的控制器 view（m_view，WaterPool）；_waterCtrl 在
	// onModuleLoadSuccess 反射装配后非空
	private function waterView():DisplayObject {
		return cast(water._waterCtrl, WaterController).view;
	}

	// issue #482 验收 1：容器为空时直接走加载成功——控制器的 view 已加到
	// LAYER_SCENE_CONTENT 上。修复前红：onModuleLoadSuccess 不补容器，
	// WaterController.as:390 守卫看到 null 静默跳过 :394 的 addChild。
	public function test_load_success_before_first_game_loop_puts_view_on_scene_layer() {
		// 注册容器传 null（FarmApplication.as:1055）
		Assert.isNull(water.container);
		// 素材已本地化：加载成功先于主循环第一次 tick 到达（issue #482）
		water.onModuleLoadSuccess();
		// 修复：加载成功时补取场景层（与 onGameLoop 同一句，ModuleWater.as:38-40）
		Assert.equals(sceneLayer, water.container);
		// view 已加到场景层上（WaterController.as:394 的 addChild 生效）
		Assert.isTrue(sceneLayer.contains(waterView()));
		// 只挂一次：场景层上只有 view 一个子件
		Assert.equals(1, sceneLayer.numChildren);
	}

	// issue #482 验收 2：主循环先补好容器、再加载成功（正常顺序，原版靠
	// 网络慢于主循环恒走此路径）——结果与验收 1 相同：view 只加了一次，
	// 占位加载动画被移除。
	public function test_game_loop_before_load_success_adds_view_once_and_removes_placeholder() {
		// 主循环第一次 tick：补容器 + 建 FarmLoading 占位
		//（ModuleWater.as:38-56）
		water.onGameLoop(100);
		Assert.equals(sceneLayer, water.container);
		Assert.isTrue(sceneLayer.contains(water.m_loading));

		water.onModuleLoadSuccess();
		// 结果与验收 1 相同：view 在场景层上、容器同层
		Assert.equals(sceneLayer, water.container);
		Assert.isTrue(sceneLayer.contains(waterView()));
		// view 只加了一次：占位移除后场景层上只剩 view
		Assert.equals(1, sceneLayer.numChildren);
		// 加载动画被移除（ModuleWater.as:88-91）
		Assert.isFalse(sceneLayer.contains(water.m_loading));
	}

	// issue #482 验收 3：加载成功之后再调 onGameLoop——_waterCtrl 非空走
	// 转发支（ModuleWater.as:29-35），不再建加载动画；终态与验收 1/2 相同。
	public function test_game_loop_after_load_success_never_rebuilds_placeholder() {
		// bug 顺序：加载成功先到（容器为空，与验收 1 同态）
		water.onModuleLoadSuccess();
		// 主循环第一个 tick 才到：不许再建占位
		water.onGameLoop(100);
		Assert.isNull(water.m_loading);
		// 终态与验收 1/2 相同
		Assert.equals(sceneLayer, water.container);
		Assert.isTrue(sceneLayer.contains(waterView()));
		Assert.equals(1, sceneLayer.numChildren);
	}
}
