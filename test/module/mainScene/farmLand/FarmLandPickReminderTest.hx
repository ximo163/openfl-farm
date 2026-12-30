package module.mainScene.farmLand;

import com.qzone.qfa.events.CommandEvent;
import com.qzone.qfa.model.AppData;
import common.CommonData;
import common.Consts;
import common.GetCropID;
import common.Session;
import common.Settings;
import common.misc.Utils;
import common.view.cursor.CursorControl;
import entities.FarmLand;
import entities.Player;
import events.CommonEvent;
import framework.base.BaseLayer;
import framework.net.CommandDefs;
import framework.net.vo.ServiceResultVO;
import interfaces.IModule;
import module.FarmApplication;
import module.FarmStage;
import module.mainScene.farmLand.widgets.LandItemRender;
import module.mainScene.farmLand.widgets.LandPickIcon;
import support.DiagLogCapture;
import support.FakeConfigModel;
import utest.Assert;

/**
 * 产量回包后重扫放收获提醒的集成契约（issue #497 write-tests 阶段：
 * 对修复前实现失败——onReGetOutput/onGetOutput 只刷新地块数据，从不
 * 触发重扫，星标只能靠 PC 鼠标移动碰巧带出）。
 *
 * 出处：
 * - 缺陷面：legacy/decompiled/main3_v_221/scripts/module/mainScene/farmLand/
 *   FarmLandModel.as:1690-1711（onReGetOutput）/:1908-1934（onGetOutput）——
 *   copyFrom 后只派 EVENT_LAND_CHANGED，没有 showPickIcon()；PC 上靠
 *   FarmLayer 鼠标划过（FarmLayer.as 的 ROLL_OVER → MSG_SET_LAND_CURSOR →
 *   FarmLandController.as:71-79 onSetLandCursor → showPickIcon）补偿，
 *   触屏无鼠标移动，星标长时间不出现（issue #497 现象本身）
 * - 扫描判定（不改的既有规则）：FarmLandsView.as:458-542 showPickIcon——
 *   扫描序 :487 列优先 [0,3,6,9,12,15,1,4,7,…]，候选 :505 `_step==5 &&
 *   非健康模式`，偷取闸 :511 thief 无 hostId 键，产量闸 :512
 *   `_left>0 && (_left>_min || me)`，放置 :513-514 moveTo+play 首个命中即返，
 *   welcomeMode 闸 :523 只挡 setHandCursor 不挡放置
 * - 光标切换既有规则：FarmLandController.as:400-423 setHandCursor——
 *   一键模式或访客 → ONEHAND（除非已是 ONEHAND/HAND/HOE），否则 HAND
 *   （除非已是 HAND/HOE）
 * - 请求身份源：farmlandstatus_getoutput.php:4-6 按 $_REQUEST['ownerId']
 *   查的是**被看农场主**的库（ownerId=currentUser._uId，FarmLandModel.as
 *   buildCommonPostParams :307）；响应本体 {farmlandIndex, status} 不带
 *   ownerId，陈旧判定只能以请求体 __body 为身份载体（// issue #497
 *   验收 5 点名「切农场或重载」两场景：切农场 ownerId 比对可判，重载
 *   需代际类戳记——机制未指定，测试的请求体一律经
 *   buildCommonPostParams 现场戳取，保持机制中立）
 * - 作物档：nc_data.php:6021（id 2 白萝卜 cropGrow
 *   "7200,14400,25200,36000,36000,2000000000"）——serverTime=1794915896
 *   （uid1 user_run 快照值）、plantTime 提前 36030 秒 → elapsed 36030 ≥
 *   36000 → _step 5 成熟（GetCropIDTest 同组出处）
 *
 * 期望值出处：行为契约全部是 // issue #497（新行为——原版没有这层触发，
 * 属「PC 鼠标移动掩盖」的移动端正补）；扫描/光标/门槛的既有规则引上行
 * legacy 行号。
 *
 * eval 环境说明（Probe 实证，见各用例注释）：
 * - onDataInitialized 在 eval 走不完：updateLandItem 的素材链对空地分支
 *   在 LandTile.updateLandStatus 抛 "Can not get land res!"（作物分支在
 *   createCrop 链 Null Access），瓦片逐个循环在第一块即中断——入场扫描
 *   端到端归 web-smoke/画面比对。本测试在扫描层钉等价契约：初始化零产量
 *   时直接调 view.showPickIcon(true)（入场扫描就是这一口，
 *   FarmLandsView.as:790），回包后则必须走「回包 → EVENT_SHOW_PICK_ICON →
 *   重扫」的修复链。地块 index 不入循环就恒 -1，手工逐块钉（index 是
 *   public get/set，LandItemRender.as:80-88）。
 * - 监听接线选择性复刻 registerListeners（:234-250）：只接
 *   EVENT_SHOW_PICK_ICON → onShowPickIcon——EVENT_LAND_CHANGED 的
 *   onFarmLandChanged 会进 updateLandItem 的素材抛链，接上它回包处理在
 *   派发处中断、修复代码永不可达；强引用接线免弱听者在 eval 的 GC 不确定
 *   性（FarmLandsViewHarvestFloatTest 先例同款立场）。
 * - LandPickIcon 在 eval 恒无实体（getMaterial("canPickIcon")==null，
 *   LandPickIconTest 的金丝雀钉死了这一点——本文件不得引用 CanPickIcon），
 *   moveTo/play/stop/remove 全是空安全 no-op，无观测面。注入 SpyPickIcon
 *   子类（先 super 后记账——super 链对 implement 在 LandPickIcon 上加的
 *   任何「已放置」状态保持忠诚，记账只读不写）。
 * - setHandCursor 的一键模式读 serverTime 时辰（6-10 点窗口）：本套件
 *   serverTime=1794915896 为 UTC 11 时档，容器 TZ=UTC（实测 date 输出），
 *   不在窗口内，自访农场确定性走 HAND 分支。
 * - 诊断行观测：DiagLogCapture 注册期持久换装（install 先于一切 debug
 *   调用点首执行），DEBUG 级 pickCall/pickPlaced/getOutput 行经
 *   DiagLog.debug→log 入槽（Probe2 实证）；按 category=="landpick" 过滤
 *   掉其它子系统噪音。
 * - Session/AppData/Settings/NetHelper 是进程级单例：每用例世界自建、
 *   setup/teardown 复位（NetHelper.theApp 钉 null 保证 reGetOutput 网络
 *   轮静默——eval 无后端，发请求即 NetHelper.sendRequest 的 theApp==null
 *   早退）。
 */
@:access(module.mainScene.farmLand.FarmLandsView)
@:access(module.mainScene.farmLand.FarmLandModel)
@:access(framework.base.Controller)
@:access(module.FarmStage)
@:access(common.Settings)
class FarmLandPickReminderTest {
	// uid1 user_run 快照时钟（GetCropIDTest 同组）；UTC 11 时档不在一键
	// 模式 6-10 窗口内（容器 TZ=UTC）
	static inline var NOW:Int = 1794915896;

	// 白萝卜成熟余量：elapsed 36030 ≥ 档线 36000 → step 5；距 2e9 顶档极远，
	// serverTime 活钟 ±1s 漂移单调安全（GetCropIDTest 类头同款口径）
	static inline var MATURE_AGE:Int = 36030;

	public function new() {}

	var savedConfig:Dynamic;

	public function setup() {
		savedConfig = Settings.getInstance().m_configDataModel;
		Settings.getInstance().m_configDataModel = new FakeConfigModel({});
		// 进程级单例状态复位：健康模式/新手引导/荒野门是扫描判定面，
		// 用例间不得携带
		var s = Session.getInstance();
		s.healthModeValid = false;
		s.currentFarmHealthModeValid = false;
		s.m_welcomeMode = false;
		s.isInWildStage = false;
		// eval 无后端：钉死 null（其它用例若钉过 app，reGetOutput 的网络轮
		// 会走 theApp.run 的真分支—— NetHelper.as:46-48 的 null 早退是这里
		// 要的静默语义）
		framework.net.NetHelper.theApp = null;
		GetCropID.theApp = new FarmApplication();
		AppData.gi().setData("crops", [
			{
				"id": 2,
				"cropGrow": "7200,14400,25200,36000,36000,2000000000",
				"insect": "0,0,0,0,0,0|74,8,92,2,109,33|74,8,92,2,109,33|0,0,0,0,0,0"
			}
		]);
		CommonData.serverTime = NOW;
	}

	public function teardown() {
		Settings.getInstance().m_configDataModel = savedConfig;
		AppData.gi().setData("crops", null); // GetCropIDTest 同款复位纪律
		var s = Session.getInstance();
		s.healthModeValid = false;
		s.currentFarmHealthModeValid = false;
		s.m_welcomeMode = false;
		s.isInWildStage = false;
		framework.net.NetHelper.theApp = null;
	}

	// Session 钉装（语义见类头：currentUser＝被看农场主、host＝登录玩家，
	// me＝host 自访）。Player.me 是 setHandCursor 的一键/访客判定输入
	//（FarmLandController.as:407 `!currentUser.me`）
	static function pinSession(ownerUId:UInt, hostUId:UInt):Void {
		var owner = new Player({});
		owner._uId = ownerUId;
		owner._userName = "owner" + ownerUId;
		owner.me = ownerUId == hostUId;
		var host = new Player({});
		host._uId = hostUId;
		host._userName = "host" + hostUId;
		var s = Session.getInstance();
		s.currentUser = owner;
		s.host = host;
	}

	// 成熟零产出地（reGetOutput 网络轮目标形态：_step==5 && _output==0，
	// FarmLandModel.as:129）：产量未回前 _left=0 → 扫描产量闸 (:512) 不过
	static function matureZeroLand():FarmLand {
		var land = new FarmLand({});
		land._cId = 2;
		land._plantTime = NOW - MATURE_AGE;
		land._cropStatus = 6;
		land._step = 5;
		land._output = 0;
		land._left = 0;
		land._min = 10;
		land._humidity = 1;
		land._bitmap = 0;
		return land;
	}

	// 空地（湿度 1 避免 needWater 噪音——needWater 是 `_humidity==0 &&
	// _step<5`（FarmLand.as:56-60），空地湿度 0 会把扫描尾 setNextAction
	// 的光标切到 WATER，污染光标断言面）
	static function emptyLand():FarmLand {
		var land = new FarmLand({});
		land._humidity = 1;
		return land;
	}

	// 世界装配：app/stage/cursorCtrl 真链 + FakeModule + 控制器/模型/视图 +
	// 手工瓦片 index + spy 星标 + 选择性接线（类头 eval 说明）
	static function makeWorld(ownerUId:UInt, hostUId:UInt):PickWorld {
		pinSession(ownerUId, hostUId);
		var app = new FarmApplication();
		var stage = new FarmStage(app);
		app.view = stage;
		var ctrl = new CursorControl(app);
		stage.m_cursorCtrl = ctrl;
		var fm = new PickFakeModule();
		fm.fApp = app;
		var controller = new FarmLandController(fm);
		var model = new FarmLandModel();
		controller.m_model = model;
		var view = new FarmLandsView(controller);
		view.createLandTiles(6, 3); // onAddedToStage 的真实参数（FarmLandsView.as:99）
		for (i in 0...24) {
			var item:LandItemRender = view.m_items[i];
			item.index = i; // onDataInitialized 在 eval 走不完（类头），手工补钉
		}
		var spy = new SpyPickIcon(view, 0, 0);
		view.m_pickIcon = spy;
		// 选择性复刻 registerListeners 的 EVENT_SHOW_PICK_ICON 一路（类头）
		model.addEventListener(FarmLandModel.EVENT_SHOW_PICK_ICON, view.onShowPickIcon);
		var w = new PickWorld();
		w.app = app;
		w.ctrl = ctrl;
		w.controller = controller;
		w.model = model;
		w.view = view;
		w.spy = spy;
		return w;
	}

	// 24 块地：emptyLand 铺底，mature 下标换成熟零产出地，经
	// setUserFarmData 入场（真实入口——顺带驱动 reGetOutput 网络轮记账，
	// eval 网络静默）
	static function loadFarm(w:PickWorld, matureIndices:Array<Int>):Void {
		var lands:Array<Dynamic> = [];
		for (i in 0...24) {
			lands.push(emptyLand());
		}
		for (idx in matureIndices) {
			lands[idx] = matureZeroLand();
		}
		w.model.setUserFarmData(lands);
	}

	// 产量回包 fabrication（farmlandstatus_getoutput.php:36-56 的响应形态：
	// {farmlandIndex, status{…}}；status 用 copyFrom 的长键——cId/cropStatus/
	// output/min/leavings/thief/plantTime/bitmap）。leavings 26 > min 10 →
	// 自访/访客产量闸同过；plantTime 成熟余量同 fixture → copyFrom 重算
	// _step 仍 5。
	// 请求体经 model.buildCommonPostParams 现场戳取（生产同款路径
	// FarmLandModel.as:129/:136——reGetOutput/getOutput 的请求体就是它拼
	// 的）：ownerId＝戳取时刻的被看农场主，且 implement 为陈旧判定加的
	// 任何代际戳记都随戳取自动在场——陈旧用例的「在途请求体」按发请求
	// 时刻戳取、切农场/重载后才投递，检测机制（ownerId 比对或代际戳记
	// 比对，// issue #497 未指定机制）无论哪种都被忠实模拟。
	static function fireReGetOutput(w:PickWorld, landIdx:Int, paramsOverride:Dynamic = null):Void {
		var vo = new ServiceResultVO();
		vo.m_extra = {
			"farmlandIndex": landIdx,
			"status": {
				"action": [], "cId": 2, "cropStatus": 6, "fertilize": 0, "harvestTimes": 0, "health": 3,
				"humidity": 1, "leavings": 26, "min": 10, "output": 32, "pest": 0,
				"plantTime": NOW - MATURE_AGE, "thief": {}, "updateTime": NOW, "weed": 0, "bitmap": 0, "pId": 0
			}
		};
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		ev.result = vo;
		var params:Dynamic = paramsOverride != null ? paramsOverride : w.model.buildCommonPostParams(Std.string(landIdx));
		ev.body = Utils.buildRequest(CommandDefs.CMD_GET_OUTPUT, params);
		w.model.onReGetOutput(ev);
	}

	// onGetOutput 变体（growLoop 单块成熟轮询的处理器，FarmLandModel.as:1908-1934）
	static function fireGetOutput(w:PickWorld, landIdx:Int, paramsOverride:Dynamic = null):Void {
		var vo = new ServiceResultVO();
		vo.m_extra = {
			"farmlandIndex": landIdx,
			"status": {
				"action": [], "cId": 2, "cropStatus": 6, "fertilize": 0, "harvestTimes": 0, "health": 3,
				"humidity": 1, "leavings": 26, "min": 10, "output": 32, "pest": 0,
				"plantTime": NOW - MATURE_AGE, "thief": {}, "updateTime": NOW, "weed": 0, "bitmap": 0, "pId": 0
			}
		};
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		ev.result = vo;
		var params:Dynamic = paramsOverride != null ? paramsOverride : w.model.buildCommonPostParams(Std.string(landIdx));
		ev.body = Utils.buildRequest(CommandDefs.CMD_GET_OUTPUT, params);
		w.model.onGetOutput(ev);
	}

	// EVENT_SHOW_PICK_ICON 计数耳（修复链的第一环：issue 指定经
	// EVENT_SHOW_PICK_ICON → showPickIcon）
	static function countPickEvents(w:PickWorld):Void {
		w.pickEvents = 0;
		w.model.addEventListener(FarmLandModel.EVENT_SHOW_PICK_ICON, function(e) w.pickEvents++);
	}

	// ---- 用例 ----

	// 现状即绿护网（修复前后都应绿）：初始化零产量时扫描不放任何东西——
	// 产量闸 `_left>0`（FarmLandsView.as:512）把两块成熟零产出地全挡在
	// 候选外。这钉住了「星标不可能在产量返回前出现」的下界（issue 禁忌：
	// 不许在产量未知时提前放提醒），mature=2 的 WARN 行同时证明扫描确实
	// 跑完且两块地都进了成熟候选计数
	public function test_init_scan_with_zero_output_places_nothing() {
		var w = makeWorld(1, 1);
		loadFarm(w, [0, 3]);
		countPickEvents(w);
		// 入场扫描就是这同一口（FarmLandsView.as:790 showPickIcon(true)）——
		// eval 走不完 onDataInitialized（类头），在扫描层钉等价契约
		w.view.showPickIcon(true);
		Assert.equals(0, w.spy.moves.length, "零产量不得放置（产量闸 :512）// issue #497 禁忌：不许提前放");
		Assert.equals(0, w.spy.plays, "无放置即无起播");
		Assert.equals(1, w.spy.stops, "扫描失败路径 stop 淡出一次（:530-532）");
	}

	// issue #497 验收 1 主链：两块成熟零产出地（0、3），入场扫描无提醒；
	// 第一块（3）产量回包 → 必须触发 EVENT_SHOW_PICK_ICON 重扫并放置在
	// 第一块可摘地上。扫描序列优先 [0,3,6,…]（:487）里 0 在 3 前，但此刻
	// 0 仍零产出（闸不过）→ 落在 3。修复前红：onReGetOutput 只派
	// EVENT_LAND_CHANGED，pickEvents/放置全 0
	public function test_first_regetoutput_response_triggers_rescan_and_places() {
		var w = makeWorld(1, 1);
		loadFarm(w, [0, 3]);
		countPickEvents(w);
		fireReGetOutput(w, 3);
		var land3:FarmLand = w.model.m_farmlandData[3];
		Assert.equals(26, land3._left, "回包数据先落（copyFrom 既译行为）");
		Assert.equals(1, w.pickEvents, "回包必须触发恰好一次 EVENT_SHOW_PICK_ICON // issue #497 验收 1");
		Assert.equals(1, w.spy.moves.length, "重扫必须放置一次");
		Assert.equals(3, w.spy.moves[0], "落在第一块可摘地（0 仍零产出，3 是扫描序里首个命中）");
		Assert.equals(1, w.spy.plays, "放置后起播（:513-514 moveTo+play）");
	}

	// issue #497 验收 2（对抗性扫描序）：land3 先回包 → 星标落 3；land0
	// 再回包——0 在扫描序里**先于** 3（:487 序列 0 是首位、3 是次位），
	//  naive 重扫会把星标滑到 0。契约：已有提醒时第二块回包不得重放，
	//  moveTo 总数恒 1、目标恒 3。修复前红在第一次放置（恒 0）
	public function test_second_response_never_replaces_existing_reminder() {
		var w = makeWorld(1, 1);
		loadFarm(w, [0, 3]);
		countPickEvents(w);
		fireReGetOutput(w, 3);
		Assert.equals(1, w.spy.moves.length, "前提：第一块回包已放置（修复前此处即红）");
		Assert.equals(3, w.spy.moves[0], "前提：落 3");
		fireReGetOutput(w, 0);
		var land0:FarmLand = w.model.m_farmlandData[0];
		Assert.equals(26, land0._left, "第二块的数据照样落（产量刷新本身不受限）");
		Assert.equals(1, w.spy.moves.length,
			"已有提醒时回包不得再触发重放——moveTo 恒 1 // issue #497 验收 2「多块地先后返回，提醒不来回换」");
		Assert.equals(3, w.spy.moves[0], "星标目标恒为首次放置的地块");
		Assert.equals(1, w.spy.plays, "起播同样不重复");
	}

	// 现状即绿护网：初始化产量已知的成熟地（_left 已 >0）入场扫描当场
	// 放置——既有行为（:512 闸过）不得被修复破坏。扫序对抗：候选放 1、6
	// 两块（扫描序里 6 的位置 2 先于 1 的位置 6），首中必须是 6
	public function test_scan_places_immediately_when_output_already_known() {
		var w = makeWorld(1, 1);
		loadFarm(w, []);
		// 直接钉产量已知态（_step/_left/_min 是 public 字段直排，
		// FarmLandModelTest bareLand 先例）
		for (idx in [1, 6]) {
			var land:FarmLand = w.model.m_farmlandData[idx];
			land._cId = 2;
			land._plantTime = NOW - MATURE_AGE;
			land._cropStatus = 6;
			land._step = 5;
			land._output = 32;
			land._left = 26;
			land._min = 10;
		}
		w.view.showPickIcon(true);
		Assert.equals(1, w.spy.moves.length, "产量已知即放置（:512 闸过）");
		Assert.equals(6, w.spy.moves[0], "扫描序列优先：6 先于 1（:487 序列）");
	}

	// issue #497 测试清单第三条后半：「初始化时已有一块有产量……之后的
	// 回包不改变它」的直钉。fixture：land6 入场即产量已知（扫描序槽位 2，
	// 星标落 6）；land3 成熟零产出（扫描序槽位 1——排在 6 **前面**）。
	// land3 回包后 naive 重扫会把星标从 6 滑到 3（3 是此时扫描序里首个
	// 命中）。契约：星标恒 6、moveTo 总数恒 1。修复前绿（无重扫机制即
	// 无滑动）——本用例是不许放错地方的护网，负半「提醒至少会出现」
	// 由 test_first_regetoutput_response_triggers_rescan_and_places 等
	// 主链用例的红担保（与验收 2 的 test_second_response_never_replaces
	// 互补：那里首场放置由回包触发，这里由入场扫描触发，已放置判定对
	// 两条路径须一视同仁）
	public function test_response_after_init_placement_never_moves_reminder() {
		var w = makeWorld(1, 1);
		loadFarm(w, [3]); // land3 成熟零产出，入场扫描闸不过
		// land6 直接钉产量已知态（test_scan_places_immediately 同款手法）
		var land6:FarmLand = w.model.m_farmlandData[6];
		land6._cId = 2;
		land6._plantTime = NOW - MATURE_AGE;
		land6._cropStatus = 6;
		land6._step = 5;
		land6._output = 32;
		land6._left = 26;
		land6._min = 10;
		w.view.showPickIcon(true);
		Assert.equals(1, w.spy.moves.length, "前提：入场扫描已放置");
		Assert.equals(6, w.spy.moves[0], "前提：落在产量已知的 6");
		fireReGetOutput(w, 3);
		var land3:FarmLand = w.model.m_farmlandData[3];
		Assert.equals(26, land3._left, "回包数据照样落（产量刷新不受已放置状态限制）");
		Assert.equals(1, w.spy.moves.length,
			"已放置状态下回包不得重扫重放——moveTo 恒 1 // issue #497 测试清单第三条「之后的回包不改变它」");
		Assert.equals(6, w.spy.moves[0], "星标恒在首次放置的 6，不得滑向扫描序更靠前的 3");
		Assert.equals(1, w.spy.plays, "起播不重复");
	}

	// issue #497 验收 4：局中成熟（growLoop 轮询链）——onGetOutput 回包
	// 同样必须触发重扫。fixture：land2 在种（_step 2 生长期），其余空地；
	// 回包 copyFrom 重算 _step → 5（成熟）。修复前红同主链。onGetOutput
	// 尾部 reGetOutput()（:1930）在 eval 网络静默（NetHelper.theApp==null）
	public function test_getoutput_response_triggers_rescan_and_places() {
		var w = makeWorld(1, 1);
		loadFarm(w, []);
		var land2:FarmLand = w.model.m_farmlandData[2];
		land2._cId = 2;
		land2._step = 2; // 生长期钉态（copyFrom 前客户端尚未重算）
		w.view.showPickIcon(true);
		Assert.equals(0, w.spy.moves.length, "生长期不得放置（:505 _step==5 候选闸）");
		countPickEvents(w);
		fireGetOutput(w, 2);
		Assert.equals(5, land2._step, "copyFrom 依 plantTime/配置重算成熟（FarmLand.as:131）");
		Assert.equals(1, w.pickEvents, "onGetOutput 回包必须触发 EVENT_SHOW_PICK_ICON // issue #497 验收 4");
		Assert.equals(1, w.spy.moves.length, "重扫必须放置");
		Assert.equals(2, w.spy.moves[0], "落在成熟的那块");
	}

	// issue #497 验收 3 负臂：手里有种子/化肥/道具/铲子（CursorCropSeed/
	// CursorTool/CursorPesticide/CursorHoe）时，回包触发的扫描只许放星标、
	// 光标必须原样——「不抢玩家手中的工具」。HOE 一行同时钉既有例外
	//（setHandCursor 本来就不动 HAND/HOE，FarmLandController.as:415-422），
	// 即原样的铲子在修复前后都不该被换。修复前红在星标放置（恒 0）
	public function test_response_scan_never_steals_held_tool_cursor() {
		var cases = [
			{name: Consts.CURSOR_STYLE_CROPSEED, label: "种子"},
			{name: Consts.CURSOR_STYLE_TOOL, label: "化肥道具"},
			{name: Consts.CURSOR_STYLE_PESTICIDE, label: "农药"},
			{name: Consts.CURSOR_STYLE_HOE, label: "铲子"}
		];
		for (c in cases) {
			var w = makeWorld(1, 1);
			loadFarm(w, [3]);
			w.ctrl.setCursor(c.name, c.name == Consts.CURSOR_STYLE_CROPSEED ? "seed,2" : "tool,1");
			fireReGetOutput(w, 3);
			Assert.equals(1, w.spy.moves.length, c.label + "在手：星标照样放置（修复前此处即红）");
			Assert.equals(c.name, w.ctrl.name,
				c.label + "在手：光标必须原样 // issue #497 验收 3「手里有种子/化肥/道具时星标出现但工具不换」");
		}
	}

	// issue #497 验收 3 正臂：空手（null/""）或箭头光标时，回包触发的扫描
	// 按既有规则换收获手（自访农场非一键窗口 → HAND，
	// FarmLandController.as:415-422）。已持 HAND 保持不动是既有例外
	//（:415-416 else 分支豁免 HAND/HOE）；已持 ONEHAND 的「保持」不是
	// 既有规则——else 分支不豁免 ONEHAND，照搬 setHandCursor 会把它换成
	// HAND。issue 验收 3 的白名单（「空、箭头、收获手、一键收获手才允许
	// 切换」）只圈定可切换面、未指名 ONEHAND 的去向，本用例把「保持」
	// 钉为实现选择（// issue #497：贴合验收 3 不夺玩家手中工具之意——
	// 一键手本身就是收获手变体，换掉它没有收获场景收益）。修复前红在
	// 星标放置
	public function test_response_scan_with_arrow_or_empty_switches_to_harvest_hand() {
		var cases = [
			{preset: null, expect: Consts.CURSOR_STYLE_HAND, label: "空光标 null"},
			{preset: "", expect: Consts.CURSOR_STYLE_HAND, label: "空光标 \"\""},
			{preset: Consts.CURSOR_STYLE_ARROW, expect: Consts.CURSOR_STYLE_HAND, label: "箭头"},
			{preset: Consts.CURSOR_STYLE_HAND, expect: Consts.CURSOR_STYLE_HAND, label: "已持收获手保持"},
			{preset: Consts.CURSOR_STYLE_ONEHAND, expect: Consts.CURSOR_STYLE_ONEHAND, label: "已持一键手保持"}
		];
		for (c in cases) {
			var w = makeWorld(1, 1);
			loadFarm(w, [3]);
			if (c.preset != null) {
				w.ctrl.setCursor(c.preset);
			} else {
				w.ctrl.name = null; // name 是 plain get/set（CursorControl.as:59-67）
			}
			fireReGetOutput(w, 3);
			Assert.equals(1, w.spy.moves.length, c.label + "：星标照样放置（修复前此处即红）");
			Assert.equals(c.expect, w.ctrl.name,
				c.label + "：光标按既有规则 // issue #497 验收 3「空手/箭头按原规则换收获手」");
		}
	}

	// issue #497 验收 4 附带规则（健康模式）：健康模式会话里回包到达也
	// 不得放提醒——扫描候选闸 :505 的既有规则不被动。对照臂（非健康模式
	// 同 fixture 必放置）证明夹具本身有效。修复前两臂全绿（无触发即无
	// 放置）——本用例是纯护网，红靠主链用例
	public function test_health_mode_response_places_nothing_control_arm_places() {
		var w = makeWorld(1, 1);
		loadFarm(w, [3]);
		Session.getInstance().healthModeValid = true;
		fireReGetOutput(w, 3);
		Assert.equals(0, w.spy.moves.length, "健康模式不得放置（:505 健康闸）// issue #497 验收 4");
		Assert.equals(0, w.spy.plays, "无起播");
		// 对照臂：同 fixture 非健康模式必放——证明上面的零是健康闸的贡献，
		// 不是夹具失效。healthModeValid 是进程级单例字段（Session.as:24），
		// 构造链（FarmApplication/FarmStage/CursorControl 或 pinSession/loadFarm）
		// 无人触碰，不复位就会从第一臂漏进对照臂：候选闸 :456 恒挡、对照臂
		// 永远放不了——utest 的 setup() 只在用例边界跑一次，臂间不跑
		Session.getInstance().healthModeValid = false;
		Session.getInstance().currentFarmHealthModeValid = false;
		var w2 = makeWorld(1, 1);
		loadFarm(w2, [3]);
		fireReGetOutput(w2, 3);
		Assert.equals(1, w2.spy.moves.length, "对照臂必须放置（修复前此处即红，夹具有效性随主链同红同绿）");
	}

	// issue #497 验收 5（切农场）：在好友农场发出的产量请求在途，玩家已
	// 切回自己农场，迟到的回包不得触发放置。流程忠实模拟：先装好友农场
	//（owner 2）并戳取在途请求体（ownerId=2），切回自己农场（owner 1，
	// setUserFarmData 换槽——生产同款，Model 实例跨切换复用）后投递。
	// 陈旧判定的身份面 ownerId 2 ≠ 1（检测机制不限于此，见 fireReGetOutput
	// 注）；对照臂：当前农场身份吻合的同内容回包必须正常触发——证明契约
	// 臂的零是陈旧判定的贡献而非夹具失效。修复前无触发机制：契约臂绿、
	// 对照臂红（随主链同红）
	public function test_stale_response_after_farm_switch_places_nothing_fresh_does() {
		// 第一阶段：在好友 2 的农场，发出去的产量请求在途
		var w = makeWorld(2, 1);
		loadFarm(w, [3]);
		var inflight:Dynamic = w.model.buildCommonPostParams("3");
		Assert.equals(2, Reflect.field(inflight, "ownerId"), "在途请求戳的是好友农场主（buildCommonPostParams :307）");
		// 第二阶段：切回自己的农场——同一 Model/View 实例（生产复用同一
		// FarmLandModel 跨切换，onStartupData→setUserFarmData 只换数据槽），
		// Session 重钉 + 数据整换
		pinSession(1, 1);
		loadFarm(w, [3]);
		countPickEvents(w);
		fireReGetOutput(w, 3, inflight); // 迟到的在途回包
		Assert.equals(0, w.pickEvents, "切农场后的陈旧回包不得触发 EVENT_SHOW_PICK_ICON // issue #497 验收 5");
		Assert.equals(0, w.spy.moves.length, "陈旧回包不得放置");
		// 对照臂：自己农场的在途请求正常回来
		fireReGetOutput(w, 3);
		Assert.equals(1, w.pickEvents, "对照臂必须触发（修复前此处即红）");
		Assert.equals(1, w.spy.moves.length, "对照臂必须放置");
	}

	// issue #497 验收 5（重载）：同一农场重载后，重载前发出的在途回包
	// 同样不得触发——ownerId 在重载前后不变，这条只能靠代际类戳记判定
	//（issue 点名「切农场或重载」两个场景，机制未指定；本用例把重载场景
	// 的契约钉在行为面上：在途请求体重载前戳取、重载后投递，任何忠实
	// 实现都能过）。修复前对照臂红（随主链同红）
	public function test_stale_response_after_same_farm_reload_places_nothing_fresh_does() {
		var w = makeWorld(1, 1);
		loadFarm(w, [3]);
		var inflightBeforeReload:Dynamic = w.model.buildCommonPostParams("3");
		// 重载：同一农场（owner 不变）数据槽整换（setUserFarmData 真实路径）
		loadFarm(w, [3]);
		countPickEvents(w);
		fireReGetOutput(w, 3, inflightBeforeReload);
		Assert.equals(0, w.pickEvents, "重载前的在途回包不得触发 EVENT_SHOW_PICK_ICON // issue #497 验收 5「重载」");
		Assert.equals(0, w.spy.moves.length, "陈旧回包不得放置");
		// 对照臂：重载后新发出的请求正常回来
		fireReGetOutput(w, 3);
		Assert.equals(1, w.pickEvents, "对照臂必须触发（修复前此处即红）");
		Assert.equals(1, w.spy.moves.length, "对照臂必须放置");
	}

	// issue 验收 4 附带规则（新手引导）：welcomeMode 只挡光标切换、不挡
	// 星标放置（:523 `m_welcomeMode == false` 才 setHandCursor）——既有
	// 规则不被动。修复前红在星标放置
	public function test_welcome_mode_places_star_but_keeps_cursor() {
		var w = makeWorld(1, 1);
		loadFarm(w, [3]);
		Session.getInstance().m_welcomeMode = true;
		fireReGetOutput(w, 3);
		Assert.equals(1, w.spy.moves.length, "引导模式星标照样放置（:523 只挡光标）");
		Assert.isTrue(w.ctrl.name == null || w.ctrl.name == "",
			"引导模式光标不动（:523 welcomeMode 闸）// issue #497 验收 4 既有规则");
	}

	// issue 验收 4 附带规则（好友农场）：访客规则走扫描同一套闸——
	// `_left>_min`（无 me 宽免，:512）+ 光标按访客规则换 ONEHAND
	//（FarmLandController.as:407-414 `!currentUser.me` 分支）。host=1 登录
	// 玩家、currentUser=2 被访好友 → Session.me=false。修复前红在放置
	public function test_friend_farm_response_places_with_oneclick_hand() {
		var w = makeWorld(2, 1); // 到访好友 2 的农场
		loadFarm(w, [3]);
		fireReGetOutput(w, 3); // ownerId=2（查好友的库，getoutput.php:4-6）
		Assert.equals(1, w.spy.moves.length, "好友农场可偷 surplus（26>10）照样放置");
		Assert.equals(3, w.spy.moves[0], "落好友农场的成熟地");
		Assert.equals(Consts.CURSOR_STYLE_ONEHAND, w.ctrl.name,
			"访客光标规则 → 一键手（FarmLandController.as:407-414）// issue #497 验收 4 既有规则");
	}

	// 审计链行序（issue 验收 1 的判据面，// issue #383 行格式）：第一块
	// 回包后 landpick 类别里 `getOutput rsp land=3` 之后必须依次出现
	// `pickCall`（重扫入口）与 `pickPlaced count=1`（放置成功）——健康
	// 时序「回包→重扫→放置」逐行在案。行序按位置递增判（实现可在行间
	// 插入别的打点，不钉邻接）。修复前红：回包后没有任何扫描行
	public function test_audit_trail_rsp_then_scan_then_placed() {
		var w = makeWorld(1, 1);
		loadFarm(w, [0, 3]);
		var mark = DiagLogCapture.mark();
		fireReGetOutput(w, 3);
		var lines = [for (r in DiagLogCapture.since(mark)) if (r.category == "landpick") r.message];
		function posOf(prefix:String):Int {
			for (i in 0...lines.length) {
				if (StringTools.startsWith(lines[i], prefix)) {
					return i;
				}
			}
			return -1;
		}
		var rsp = posOf("getOutput rsp land=3");
		var call = posOf("pickCall");
		var placed = posOf("pickPlaced count=1");
		Assert.isTrue(rsp >= 0, "回包审计行在案（:383 接线既有）got: " + lines.join(" | "));
		Assert.isTrue(call > rsp, "回包之后必须出现重扫入口行 // issue #497 验收 1；lines=" + lines.join(" | "));
		Assert.isTrue(placed > call, "重扫之后必须出现放置成功行；lines=" + lines.join(" | "));
	}
}

// ---- 测试基建（文件私有） ----

// 世界句柄：强引用链一把抓（控制器/视图/模型互指 + spy）
private class PickWorld {
	public var app:FarmApplication;
	public var ctrl:CursorControl;
	public var controller:FarmLandController;
	public var model:FarmLandModel;
	public var view:FarmLandsView;
	public var spy:SpyPickIcon;
	public var pickEvents:Int = 0;

	public function new() {}
}

// 观测星标：先 super 后记账——super 链在 eval 全是空安全 no-op
//（getMaterial 恒 null），但对 implement 在 LandPickIcon 上加的任何
// 「已放置」状态保持忠诚；记账是唯一的观测面（类头 eval 说明）
private class SpyPickIcon extends LandPickIcon {
	public var moves:Array<Int> = [];
	public var plays:Int = 0;
	public var stops:Int = 0;
	public var removes:Int = 0;

	public function new(parent:FarmLandsView, x:Int, y:Int) {
		super(parent, x, y);
	}

	override public function moveTo(param1:LandItemRender):Void {
		super.moveTo(param1);
		moves.push(param1 == null ? -99 : param1.index);
	}

	override public function play():Void {
		super.play();
		plays++;
	}

	override public function stop():Void {
		super.stop();
		stops++;
	}

	override public function remove():Void {
		super.remove();
		removes++;
	}
}

// IModule 最小实现（QuickShootControllerTest 的 FakeModule 同构）：扫描尾
// MSG_LAND_CAN_PICK/MSG_REFRESH_FRIEND_STATUS 的 module.app 链需要真
// EventDispatcher 落点（无监听、派发无害），光标链需要 farmView.cursorCtrl
private class PickFakeModule implements IModule {
	public var container(get, never):BaseLayer;
	public var loaded(get, never):Bool;
	public var app(get, never):FarmApplication;
	public var name(get, never):String;

	public var fApp:FarmApplication;

	public function new() {}

	private function get_container():BaseLayer {
		return null;
	}

	private function get_loaded():Bool {
		return true;
	}

	private function get_app():FarmApplication {
		return fApp;
	}

	private function get_name():String {
		return "farmland";
	}

	public function onGameLoop(param1:Float):Void {}

	public function loadLater(param1:Array<Dynamic>, param2:BaseLayer):Void {}

	public function onNetRequestStopped():Void {}

	public function load(param1:BaseLayer):Void {}

	public function unload():Void {}
}
