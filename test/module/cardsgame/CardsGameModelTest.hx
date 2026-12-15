package module.cardsgame;

import com.qzone.qfa.control.Application;
import com.qzone.qfa.events.CommandEvent;
import common.Consts;
import common.Session;
import common.Settings;
import common.misc.Utils;
import entities.Player;
import events.CommonEvent;
import framework.net.CommandDefs;
import framework.net.NetHelper;
import framework.net.vo.ServiceResultVO;
import module.FarmApplication;
import support.FakeConfigModel;
import support.RecordingApp;
import utest.Assert;

/**
 * CardsGameModel 纯逻辑（issue #245 write-tests，对 stub 失败——实现前
 * 全部用例红，ctor 声明形状与事件常量条除外）。出处逐条在用例注释：
 * legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameModel.as
 * （行号按 FFDec 导出文件）+ legacy/deploy/QFarmFlash 的 PHP 回包形状。
 *
 * 请求侧经 support.RecordingApp 截获 theApp.run 的入参（buildRequest 产物
 * {cmdID,__body,__method:"POST",__format:"text"}——Utils.hx:33-45），应答侧
 * 直接喂构造好的 CommandEvent（voEvent 同构，ShopModelTest 先例）。spec
 * note 6 的「同 mod 不同参数」：getReward/getBonusGift 同走
 * CMD_GET_CARDSGAME_REWARD=59（cgi_pasture_signin）仅参数不同。
 *
 * unverified（不在单测，见收尾 JSON）：onNetError 两上报点的内容
 * （EventRecorder.DISABLED/QzoneJSAPI 双保险下 eval 无观测面）、
 * _lastRewardID/remainPlays 在 AS3 是 int 槽的 undefined→0 coerce 边界
 * （正常回包恒有 id/canNum，只钉缺位形状一条）。
 */
@:access(module.cardsgame.CardsGameModel)
class CardsGameModelTest {
	public function new() {}

	var savedTheApp:Application;
	var savedHost:Player;
	var savedApp:FarmApplication;

	public function setup() {
		savedTheApp = NetHelper.theApp;
		NetHelper.theApp = null;
		savedHost = Session.getInstance().host;
		savedApp = Session.getInstance().app;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().setConfigDataModel(null);
	}

	public function teardown() {
		NetHelper.theApp = savedTheApp;
		Session.getInstance().host = savedHost;
		Session.getInstance().app = savedApp;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().setConfigDataModel(null);
	}

	// 应答事件同构（ShopModelTest voEvent 先例）：body 装 buildRequest 产物、
	// result 装 ServiceResultVO（m_extra 载荷）——onCardsGameQueryed 走
	// NetHelper.getVOData、其余走 ServiceResultVOHelper.getVOData，两者都是
	// m_extra 分支
	static function voEvent(cmd:Int, reqParams:Dynamic, payload:Dynamic):CommandEvent {
		var vo = new ServiceResultVO();
		vo.m_extra = payload;
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		ev.body = Utils.buildRequest(cmd, reqParams);
		ev.result = vo;
		return ev;
	}

	// 宿主替身：yellowstatus/money 指定位（Player.hx:24/:27 的实体槽，
	// _money 默认 NaN——钱断言前必须钉）
	function hostWith(yellow:Int, money:Float):Player {
		var p = new Player({});
		p._yellowstatus = yellow;
		p._money = money;
		return p;
	}

	// 卡池配置：id "3" 金币行（nc_addon.php:209——type "6"/num "100"/store
	// "金币帐户"/per "个"），id "15" 晚香玉种子行（:215——连续登录 3 天礼包，
	// type "1"/cId "174"），键形 = 奖励 id 字串
	function configWithRewards():FakeConfigModel {
		return new FakeConfigModel({
			cardsGameRewards: {
				"3": {bid: "3", cId: "1", type: "6", name: "金币", num: "100", store: "金币帐户", per: "个"},
				"15": {bid: "15", cId: "174", type: "1", name: "晚香玉种子", num: "1", store: "农场物品包", per: "个"}
			}
		});
	}

	// :17-25 事件常量 + :29-37 声明位初值（本条对 stub 即绿——声明形状）
	public function test_event_constants_and_ctor_field_defaults() {
		Assert.equals("CardsGameInitialized", CardsGameModel.GET_CARDSGAME_DATA); // :17
		Assert.equals("CardsGameRewardLoaded", CardsGameModel.CARDSGAME_LOADED); // :19
		Assert.equals("CardsGameRefreshed", CardsGameModel.CARDSGAME_REFRESHED); // :21
		Assert.equals("CardsGameBonus", CardsGameModel.CARDSGAME_BONUS); // :23
		Assert.equals("CARDSGAME_ACTIVITY", CardsGameModel.CARDSGAME_ACTIVITY); // :25
		var raw = new CardsGameModel();
		Assert.equals("", raw.loginDays); // :29
		Assert.equals(3, raw.isGetDraw.length); // :31 [0,0,0]
		Assert.equals(0, raw.isGetDraw[0]);
		Assert.equals(0, raw.remainPlays); // :33
		Assert.equals(0, raw.cardGameBonus); // :35
		Assert.equals(0, raw._lastRewardID); // :37
	}

	// :46-48 cardsGameQuery：cmd 58（CommandDefs.hx:52 CMD_GET_CARDSGAME_DATA
	// → ServerServices.as:138 mod=cgi_farm_login_home），参数 null
	public function test_cardsGameQuery_sends_cmd58_with_null_body() {
		var model = new CardsGameModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.cardsGameQuery();
		Assert.equals(1, app.requests.length);
		Assert.equals(CommandDefs.CMD_GET_CARDSGAME_DATA, Reflect.field(app.requests[0], "cmdID"));
		Assert.isNull(Reflect.field(app.requests[0], "__body"));
	}

	// :51-53 refreshCardsGameData：cmd 60（CommandDefs.hx:54
	// CMD_REFRESH_CARDSGAME_DATA → ServerServices.as:139 cgi_farm_login_click）、
	// 参数 null（签到板刷新无参数）
	public function test_refreshCardsGameData_sends_cmd60_with_null_body() {
		var model = new CardsGameModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.refreshCardsGameData();
		Assert.equals(1, app.requests.length);
		Assert.equals(60, Reflect.field(app.requests[0], "cmdID"));
		Assert.isNull(Reflect.field(app.requests[0], "__body"));
	}

	// :56-60 getReward 与 :160-166 getBonusGift 同走 CMD_GET_CARDSGAME_REWARD
	// =59（cgi_pasture_signin）仅参数不同——spec/modules/cards-game-ui.json
	// note 6：翻牌领奖 {flag:2, pid, yellow}、连续登录礼包 {flag:1, days}
	public function test_getReward_and_getBonusGift_share_cmd59_with_different_args() {
		Session.getInstance().host = hostWith(0, 0);
		var model = new CardsGameModel();
		model.loginDays = "5"; // onCardsGameQueryed 装载后的形态（days 数字进 String 槽）
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.getReward();
		model.getBonusGift();
		Assert.equals(2, app.requests.length);
		Assert.equals(CommandDefs.CMD_GET_CARDSGAME_REWARD, Reflect.field(app.requests[0], "cmdID"));
		Assert.equals(CommandDefs.CMD_GET_CARDSGAME_REWARD, Reflect.field(app.requests[1], "cmdID"));
		// getReward 参数面（:56-59）
		var claim:Dynamic = Reflect.field(app.requests[0], "__body");
		Assert.equals(2, Reflect.field(claim, "flag"));
		Assert.equals("0", Reflect.field(claim, "pid")); // :58 _lastRewardID.toString()，初值 0
		Assert.equals(0, Reflect.field(claim, "yellow")); // :59 非黄钻 → 0
		Assert.equals(3, Reflect.fields(claim).length);
		// getBonusGift 参数面（:162-164）
		var gift:Dynamic = Reflect.field(app.requests[1], "__body");
		Assert.equals(1, Reflect.field(gift, "flag"));
		Assert.equals("5", Reflect.field(gift, "days")); // loginDays 原样（不做数值化）
		Assert.equals(2, Reflect.fields(gift).length);
	}

	// :59 yellow 位与 :58 pid 位的取值表：_yellowstatus == 0 → 0、非 0 → 1
	// （== 0 判式，1/2 同归 1）；pid 随 _lastRewardID 推进且经 toString
	public function test_getReward_yellow_and_pid_table() {
		var cases:Array<{yellow:Int, lastID:Int, pid:String, yv:Int, why:String}> = [
			{yellow: 0, lastID: 0, pid: "0", yv: 0, why: "非黄钻、初位"},
			{yellow: 1, lastID: 3, pid: "3", yv: 1, why: "黄钻 1、上次奖励位 3"},
			{yellow: 2, lastID: 17, pid: "17", yv: 1, why: "黄钻位非 0 非 1 同归 1（== 0 判式）"}
		];
		for (c in cases) {
			Session.getInstance().host = hostWith(c.yellow, 0);
			var model = new CardsGameModel();
			model._lastRewardID = c.lastID;
			var app = new RecordingApp();
			NetHelper.theApp = app;
			model.getReward();
			Assert.equals(1, app.requests.length, c.why);
			var body:Dynamic = Reflect.field(app.requests[0], "__body");
			Assert.equals(2, Reflect.field(body, "flag"), c.why);
			Assert.equals(c.pid, Reflect.field(body, "pid"), c.why);
			Assert.equals(c.yv, Reflect.field(body, "yellow"), c.why);
		}
	}

	// :77-82 ActivityClickGet：{t} 单参数，cmd 652（CommandDefs.hx:117
	// CMD_GET_CARDSGAME_ACTIVITY → cgi_farm_login_draw——不在 mync.php:33-35
	// 白名单、服务端不可达，客户端照发，spec note 3）
	public function test_ActivityClickGet_sends_cmd652_with_t_only() {
		var model = new CardsGameModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.ActivityClickGet(2);
		Assert.equals(1, app.requests.length);
		Assert.equals(652, Reflect.field(app.requests[0], "cmdID"));
		var body:Dynamic = Reflect.field(app.requests[0], "__body");
		Assert.equals(2, Reflect.field(body, "t"));
		Assert.equals(1, Reflect.fields(body).length);
	}

	// :110-128 onCardsGameQueryed：code 门 + 黄钻 2-number/普通 1-number
	// （:117-124）+ loginDays 的 String 槽装载（:115——cgi_farm_login_home.php:38
	// echo 的 days 是 JSON 数字）+ cardGameBonus=int(bonus)（:116）+ 派发载荷
	// 为 remainPlays>0 || cardGameBonus>0 的 Boolean（:125）
	public function test_onCardsGameQueryed_play_count_and_dispatch_payload_table() {
		// 回包形状逐字段照 cgi_farm_login_home.php:38 的 echo
		var cases:Array<{
			yellow:Int, payload:Dynamic, days:String, remain:Int, bonus:Int, dispatched:Bool, why:String
		}> = [
			{
				yellow: 1,
				payload: {bonus: 0, code: 1, days: 5, ecode: 0, is_playing: 1, number: 0, timestamp: 1332650000},
				days: "5", remain: 2, bonus: 0, dispatched: true, why: "黄钻 2-0=2 张"
			},
			{
				yellow: 0,
				payload: {bonus: 0, code: 1, days: 3, ecode: 0, is_playing: 1, number: 0, timestamp: 1332650000},
				days: "3", remain: 1, bonus: 0, dispatched: true, why: "普通 1-0=1 张"
			},
			{
				yellow: 1,
				payload: {bonus: 0, code: 1, days: 3, ecode: 0, is_playing: 1, number: 2, timestamp: 1332650000},
				days: "3", remain: 0, bonus: 0, dispatched: true, why: "黄钻翻尽 2-2=0 仍派发、载荷 false"
			},
			{
				yellow: 0,
				payload: {bonus: 1, code: 1, days: 3, ecode: 0, is_playing: 1, number: 1, timestamp: 1332650000},
				days: "3", remain: 0, bonus: 1, dispatched: true, why: "bonus>0 抬起载荷 true（:125 的 ||）"
			}
		];
		for (c in cases) {
			Session.getInstance().host = hostWith(c.yellow, 0);
			var model = new CardsGameModel();
			var count = 0;
			var data:Dynamic = null;
			model.addEventListener(CardsGameModel.GET_CARDSGAME_DATA, function(e:CommonEvent) {
				count++;
				data = e.data;
			});
			model.onCardsGameQueryed(voEvent(CommandDefs.CMD_GET_CARDSGAME_DATA, null, c.payload));
			Assert.equals(c.remain, model.remainPlays, c.why);
			Assert.equals(c.bonus, model.cardGameBonus, c.why);
			Assert.equals(c.days, model.loginDays, c.why + "（days 数字 → String 槽）");
			Assert.equals(1, count, c.why);
			Assert.isTrue(Std.isOfType(data, Bool), c.why + "（载荷是 Boolean 不是回包本体）");
			Assert.equals(c.remain > 0 || c.bonus > 0, data, c.why);
		}
	}

	// :113 code 门：缺 code 键或 code≠1 都不进——无派发、loginDays/
	// remainPlays/cardGameBonus 全部不动
	public function test_onCardsGameQueryed_code_gate_blocks_everything() {
		Session.getInstance().host = hostWith(1, 0);
		var model = new CardsGameModel();
		var count = 0;
		model.addEventListener(CardsGameModel.GET_CARDSGAME_DATA, function(e:CommonEvent) count++);
		model.onCardsGameQueryed(voEvent(CommandDefs.CMD_GET_CARDSGAME_DATA, null, {days: 5, number: 0, bonus: 1})); // 缺 code
		model.onCardsGameQueryed(voEvent(CommandDefs.CMD_GET_CARDSGAME_DATA, null, {code: 0, days: 5, number: 0, bonus: 1})); // code≠1
		Assert.equals(0, count);
		Assert.equals("", model.loginDays);
		Assert.equals(0, model.remainPlays);
		Assert.equals(0, model.cardGameBonus);
	}

	// :84-108 onReward：_lastRewardID=id（:90 无 int cast 的槽位语义）、
	// remainPlays=int(canNum)（:91）、CARDSGAME_LOADED 先派且载荷是回包原
	// 对象（:92）、code==1 才按 cardsGameRewards 配置入账——金币行 type "6"
	// 经 Session.addReward → updateHostAccount 只动宿主钱（Session.hx:253-318）
	public function test_onReward_dispatches_raw_payload_then_rewards_money() {
		Settings.getInstance().setConfigDataModel(configWithRewards());
		Session.getInstance().host = hostWith(0, 0);
		Session.getInstance().app = new FarmApplication();
		var model = new CardsGameModel();
		var count = 0;
		var captured:Dynamic = null;
		model.addEventListener(CardsGameModel.CARDSGAME_LOADED, function(e:CommonEvent) {
			count++;
			captured = e.data;
		});
		// cgi_pasture_signin.php:117 echo 的翻牌成功回包形状（id/canNum 数字）
		var payload = {code: 1, ecode: 0, id: 3, canNum: 1};
		model.onReward(voEvent(CommandDefs.CMD_GET_CARDSGAME_REWARD, null, payload));
		Assert.equals(3, model._lastRewardID); // :90
		Assert.equals(1, model.remainPlays); // :91 int(canNum)
		Assert.equals(1, count); // :92
		Assert.isTrue(captured == payload); // 载荷是回包原对象不是拷贝
		Assert.equals(100, Session.getInstance().host._money); // 金币行 num "100" → parseInt → +100
	}

	// :104-107 code≠1：仍先派 CARDSGAME_LOADED（载荷原样）但不入账——失败
	// 形状照 cgi_pasture_signin.php:53 echo（code 0 + direction 文案）；缺
	// id/canNum 的回包进 int 槽是 undefined→0 的 coerce 边界（:90/:91）
	public function test_onReward_failed_code_dispatches_without_reward() {
		Settings.getInstance().setConfigDataModel(configWithRewards());
		Session.getInstance().host = hostWith(1, 0);
		Session.getInstance().app = new FarmApplication();
		var model = new CardsGameModel();
		var count = 0;
		var captured:Dynamic = null;
		model.addEventListener(CardsGameModel.CARDSGAME_LOADED, function(e:CommonEvent) {
			count++;
			captured = e.data;
		});
		var payload = {code: 0, ecode: 0, direction: "今天你已经领了，明天再来碰碰运气吧！"};
		model.onReward(voEvent(CommandDefs.CMD_GET_CARDSGAME_REWARD, null, payload));
		Assert.equals(1, count);
		Assert.isTrue(captured == payload);
		Assert.equals(0, model._lastRewardID);
		Assert.equals(0, model.remainPlays);
		Assert.equals(0, Session.getInstance().host._money);
	}

	// :136-158 onBonus：CARDSGAME_BONUS 先派且载荷原样（:142——在 code 分支
	// 之前），code==1 按配置入账：礼包 id 15 是种子行 type "1"（nc_addon.php:215）
	// → Session.addReward 的 ITEM_TYPE_SEED 分支发 DATA_BAG_RELOAD_FLAG +
	// DATA_CROP_RELOAD_FLAG 两旗（Session.hx:301-318），顺序钉：CARDSGAME_BONUS
	// 先于两旗
	public function test_onBonus_dispatches_first_then_seed_reload_flags() {
		Settings.getInstance().setConfigDataModel(configWithRewards());
		Session.getInstance().host = hostWith(0, 0);
		Session.getInstance().app = new FarmApplication();
		var model = new CardsGameModel();
		var order:Array<String> = [];
		var captured:Dynamic = null;
		model.addEventListener(CardsGameModel.CARDSGAME_BONUS, function(e:CommonEvent) {
			order.push("bonus");
			captured = e.data;
		});
		var app:FarmApplication = Session.getInstance().app;
		app.addEventListener(Consts.DATA_BAG_RELOAD_FLAG, function(e:CommonEvent) order.push("bag"));
		app.addEventListener(Consts.DATA_CROP_RELOAD_FLAG, function(e:CommonEvent) order.push("crop"));
		// cgi_pasture_signin.php:47 echo 的礼包成功回包形状（canNum 恒 0）
		var payload = {code: 1, ecode: 0, id: 15, canNum: 0};
		model.onBonus(voEvent(CommandDefs.CMD_GET_CARDSGAME_REWARD, null, payload));
		Assert.isTrue(captured == payload);
		Assert.equals(0, order.indexOf("bonus")); // :142 派发先于入账
		Assert.isTrue(order.indexOf("bag") != -1);
		Assert.isTrue(order.indexOf("crop") != -1);
	}

	// :154-157 onBonus 的 code≠1：只派 CARDSGAME_BONUS，无重装旗
	public function test_onBonus_failed_code_dispatches_only() {
		Settings.getInstance().setConfigDataModel(configWithRewards());
		Session.getInstance().host = hostWith(0, 0);
		Session.getInstance().app = new FarmApplication();
		var model = new CardsGameModel();
		var bonusCount = 0;
		var flagCount = 0;
		model.addEventListener(CardsGameModel.CARDSGAME_BONUS, function(e:CommonEvent) bonusCount++);
		var app:FarmApplication = Session.getInstance().app;
		app.addEventListener(Consts.DATA_BAG_RELOAD_FLAG, function(e:CommonEvent) flagCount++);
		app.addEventListener(Consts.DATA_CROP_RELOAD_FLAG, function(e:CommonEvent) flagCount++);
		model.onBonus(voEvent(CommandDefs.CMD_GET_CARDSGAME_REWARD, null, {code: 0, ecode: 0}));
		Assert.equals(1, bonusCount);
		Assert.equals(0, flagCount);
	}

	// :168-172 onRefresh：无 code 门、载荷原样透传 CARDSGAME_REFRESHED
	public function test_onRefresh_passes_raw_payload_through() {
		var model = new CardsGameModel();
		var count = 0;
		var captured:Dynamic = null;
		model.addEventListener(CardsGameModel.CARDSGAME_REFRESHED, function(e:CommonEvent) {
			count++;
			captured = e.data;
		});
		var payload = {code: 1, days: 3};
		model.onRefresh(voEvent(60, null, payload));
		Assert.equals(1, count);
		Assert.isTrue(captured == payload);
	}

	// :130-134 onCardsGameActivity：无 code 门、载荷原样透传
	// CARDSGAME_ACTIVITY（code 0 也照派——实物卡兑换错误文案靠窗侧读）
	public function test_onCardsGameActivity_passes_raw_payload_without_code_gate() {
		var model = new CardsGameModel();
		var count = 0;
		var captured:Dynamic = null;
		model.addEventListener(CardsGameModel.CARDSGAME_ACTIVITY, function(e:CommonEvent) {
			count++;
			captured = e.data;
		});
		var payload = {code: 0, direction: "系统繁忙"};
		model.onCardsGameActivity(voEvent(CommandDefs.CMD_GET_CARDSGAME_ACTIVITY, {t: 2}, payload));
		Assert.equals(1, count);
		Assert.isTrue(captured == payload);
	}

	// :63-75 onNetError：null 事件/空 body 早退不抛；cmdID==58 进上报分支
	// （QzoneJSAPI.reportError + EventRecorder.recordErrorEvent——两处在 eval
	// 均不外发无观测，只保不抛，ShopModelTest 同口径）；cmdID 59 不进分支
	public function test_onNetError_guards_and_cmd58_branch_no_throw() {
		var model = new CardsGameModel();
		model.onNetError(null); // :65 早退
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		ev.result = new ServiceResultVO();
		ev.body = null;
		model.onNetError(ev); // :65 body null 早退
		model.onNetError(voEvent(CommandDefs.CMD_GET_CARDSGAME_DATA, null, null)); // cmdID 58 分支
		model.onNetError(voEvent(CommandDefs.CMD_GET_CARDSGAME_REWARD, null, null)); // cmdID 59 不进
		Assert.isTrue(true); // 不抛即过
	}
}
