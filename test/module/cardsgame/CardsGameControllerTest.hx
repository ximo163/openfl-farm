package module.cardsgame;

import common.CommonData;
import common.Consts;
import common.Settings;
import events.CommonEvent;
import module.FarmApplication;
import openfl.Lib;
import utest.Assert;

/**
 * CardsGameController 纯逻辑（issue #245 write-tests，对 stub 失败）。
 * 出处：legacy/decompiled/cards_v_1/scripts/module/cardsgame/
 * CardsGameController.as（行号按 FFDec 导出文件）。
 *
 * 时间窗钉法：CommonData.serverTime（CommonData.hx:153-157）= _serverTime
 * + (floor(getTimer()/1000) - _clientTime)——setter 有 |diff|<=1 早退不能
 * 用，直写两个私有静态位并把 _clientTime 钉当前刻，读数即 _serverTime；
 * 测试值离窗口边界 ≥10 天，秒级漂移无关。活动窗属性用部署真值
 * nc_addon.php:75-76 的 "3/13/2012 00:00:00"/"4/16/2012 00:00:00"。
 *
 * unverified（不在单测，见收尾 JSON）：initialze 的监听装配与首查
 * （:63-71）、openCardsGameWindow/openCardsGameWindow2 的 winCtrl 开窗与
 * setTimeout(500) 计时链（:73-155——真机延时、读 isGetDraw 素材位）、
 * refreshCardsGameData 的监听换挂（:43-48）、iconAddListener 的
 * clearTimeout 幂等（:157-164）、finalize 置空（:174-178）。
 */
@:access(framework.base.Controller)
@:access(common.CommonData)
class CardsGameControllerTest {
	public function new() {}

	var savedServerTime:Float;
	var savedClientTime:Float;

	public function setup() {
		savedServerTime = CommonData._serverTime;
		savedClientTime = CommonData._clientTime;
		Settings.getInstance().loadLocalSettings(null);
	}

	public function teardown() {
		CommonData._serverTime = savedServerTime;
		CommonData._clientTime = savedClientTime;
		Settings.getInstance().loadLocalSettings(null);
	}

	// 读数即 epochSeconds：_clientTime 钉当前刻后 getTimer 增量 ≈ 0
	function pinServerTime(epochSeconds:Float):Void {
		CommonData._serverTime = epochSeconds;
		CommonData._clientTime = Math.floor(Lib.getTimer() / 1000);
	}

	// nc_addon.php:75-76 的部署值原样进 settings
	function loadActivityWindow():Void {
		Settings.getInstance().loadLocalSettings({
			cardActivityStart: "3/13/2012 00:00:00",
			cardActivityEnd: "4/16/2012 00:00:00"
		});
	}

	// :20-27 ctor 懒建 model：每实例各一、m_model 不进 null
	public function test_ctor_lazily_creates_distinct_model_per_instance() {
		var ctrl = new CardsGameController();
		Assert.isTrue(Std.isOfType(ctrl.model, CardsGameModel));
		var ctrl2 = new CardsGameController();
		Assert.isTrue(ctrl.model != ctrl2.model);
	}

	// :29-41 isCardGameActivity：`new Date(串).time` 美式解析（As3.dateOf，
	// Settings.isGiftTime :448-469 同款先例）× serverTime*1000 的严格开区间
	// start < t < end——窗内 true、两侧 false
	// epoch 为 UTC 字面秒值：Haxe 的 Date 无 Date.UTC 静态（review-tests
	// round 1 编译驳回点），用例离窗口边界 ≥10 天，时区无关
	public function test_isCardGameActivity_open_interval_table() {
		loadActivityWindow();
		var ctrl = new CardsGameController();
		var cases:Array<{epoch:Float, expected:Bool, why:String}> = [
			{epoch: 1332676800, expected: true, why: "窗口中段（2012-03-25 正午，距两侧 ≥10 天）"},
			{epoch: 1330560000, expected: false, why: "活动开始前（2012-03-01）"},
			{epoch: 1335830400, expected: false, why: "活动结束后（2012-05-01）"}
		];
		for (c in cases) {
			pinServerTime(c.epoch);
			Assert.equals(c.expected, ctrl.isCardGameActivity(), c.why);
		}
	}

	// :31-32 属性缺位：getStringAttribute 回 ""，AS3 `new Date("").time` 是
	// NaN——NaN < x 恒 false，开区间整体 false（settings 里两键全无）
	public function test_isCardGameActivity_missing_attributes_is_false() {
		Settings.getInstance().loadLocalSettings({});
		pinServerTime(1332676800); // 窗口中段 2012-03-25（UTC 字面秒值，时区无关）
		Assert.isFalse(new CardsGameController().isCardGameActivity());
	}

	// :55-61 onDataInitialized：param1 null / data null 都不动；有 data 时
	// 向 module.app 派 MSG_REFRESH_CARDSGAME（Consts.hx:192，值照
	// Consts.as:402 "CardsGameUpdated"）、载荷原样
	public function test_onDataInitialized_gate_and_passthrough() {
		var app = new FarmApplication();
		var ctrl = new CardsGameController();
		ctrl.m_module = new ModuleCardsGame(app);
		var count = 0;
		var captured:Dynamic = null;
		app.addEventListener(Consts.MSG_REFRESH_CARDSGAME, function(e:CommonEvent) {
			count++;
			captured = e.data;
		});
		ctrl.onDataInitialized(null); // :57 早退
		ctrl.onDataInitialized(new CommonEvent(CardsGameModel.GET_CARDSGAME_DATA, null)); // data null 早退
		Assert.equals(0, count);
		var payload = {loginDays: "3"};
		ctrl.onDataInitialized(new CommonEvent(CardsGameModel.GET_CARDSGAME_DATA, payload));
		Assert.equals(1, count);
		Assert.isTrue(captured == payload); // data 原样透传
	}

	// :166-172 removeIcon：model.remainPlays <= 0 才向 module.app 派
	// MSG_REFRESH_CARDSGAME 且载荷是 false（隐藏签到入口）；> 0 不动
	public function test_removeIcon_dispatches_false_only_when_no_plays_left() {
		var app = new FarmApplication();
		var ctrl = new CardsGameController();
		ctrl.m_module = new ModuleCardsGame(app);
		var count = 0;
		var captured:Dynamic = null;
		app.addEventListener(Consts.MSG_REFRESH_CARDSGAME, function(e:CommonEvent) {
			count++;
			captured = e.data;
		});
		ctrl.model.remainPlays = 1;
		ctrl.removeIcon();
		Assert.equals(0, count); // 还有牌可翻不隐藏
		ctrl.model.remainPlays = 0;
		ctrl.removeIcon();
		Assert.equals(1, count);
		Assert.isTrue(captured == false);
	}
}
