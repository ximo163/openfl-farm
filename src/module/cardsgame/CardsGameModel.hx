package module.cardsgame;

import com.qzone.qfa.events.CommandEvent;
import common.Session;
import common.Settings;
import common.misc.QzoneJSAPI;
import events.CommonEvent;
import framework.net.CommandDefs;
import framework.net.NetHelper;
import framework.net.vo.ServiceResultVOHelper;
import openfl.events.EventDispatcher;
import report.EventRecorder;
import shim.As3;

/**
 * module.cardsgame.CardsGameModel —— CardsGameModel.as 逐句对应（issue #245
 * 功能 swf 翻译：签到翻牌）。签到板数据模型：cardsGameQuery 拉签到板
 * （cgi_farm_login_home）、翻牌领奖与连续签到礼包同走 cgi_pasture_signin
 * 仅参数不同（spec note 6）、实物卡 ActivityClickGet 发 cgi_farm_login_draw
 * （不在 mync.php 白名单、服务端不可达，客户端行为照译，spec note 3）。
 *
 * PORT-NOTE：Dynamic 回包键读全 Reflect；`int(x)`/int 槽位强转（`_lastRewardID
 * = _loc2_["id"]` 无显式 int() 但 int 槽同义强转）→ As3.intOf（undefined→0）；
 * `code == 1` 的宽松相等 → As3.floatOf 双转再比（回包 code 是 JSON 数字）；
 * loginDays 的 String 槽位强转（days 数字进 String 槽得字符串形）→ Std.string
 * 显式化（WarehouseModel.hx:1002 同款先例）——缺位/显式 null 时 AS3 分别得
 * null/null，Std.string(null) 得 "null"，判空分支先拦；
 * `_loc2_.hasOwnProperty("code")` → As3.hasProp。
 */
@:keep
class CardsGameModel extends EventDispatcher {
	// CardsGameModel.as:17
	public static final GET_CARDSGAME_DATA:String = "CardsGameInitialized";

	// :19
	public static final CARDSGAME_LOADED:String = "CardsGameRewardLoaded";

	// :21
	public static final CARDSGAME_REFRESHED:String = "CardsGameRefreshed";

	// :23
	public static final CARDSGAME_BONUS:String = "CardsGameBonus";

	// :25
	public static final CARDSGAME_ACTIVITY:String = "CARDSGAME_ACTIVITY";

	// :27
	private static final E_SUCCEED:Int = 1;

	// :29
	public var loginDays:String = "";

	// :31
	public var isGetDraw:Array<Dynamic> = [0, 0, 0];

	// :33
	public var remainPlays:Int = 0;

	// :35
	public var cardGameBonus:Int = 0;

	// :37
	private var _lastRewardID:Int = 0;

	// :39-42（ctor 全文即 super()）
	public function new() {
		super();
	}

	// :44-47（cgi_farm_login_home：CommandDefs.as:92 CMD_GET_CARDSGAME_DATA=58
	// → ServerServices.as:138 mod=cgi_farm_login_home）
	public function cardsGameQuery():Void {
		NetHelper.sendRequest(CommandDefs.CMD_GET_CARDSGAME_DATA, null, this.onCardsGameQueryed, this.onNetError);
	}

	// :49-52（cgi_farm_login_click：CMD_REFRESH_CARDSGAME_DATA=60）
	public function refreshCardsGameData():Void {
		NetHelper.sendRequest(CommandDefs.CMD_REFRESH_CARDSGAME_DATA, null, this.onRefresh, this.onRefresh);
	}

	// :54-61（cgi_pasture_signin 领奖：{flag:2, pid:_lastRewardID.toString(),
	// yellow:_yellowstatus==0?0:1}，CMD_GET_CARDSGAME_REWARD=59）
	public function getReward():Void {
		var _loc1_:Dynamic = {};
		Reflect.setField(_loc1_, "flag", 2);
		Reflect.setField(_loc1_, "pid", Std.string(this._lastRewardID));
		Reflect.setField(_loc1_, "yellow", Session.getInstance().host._yellowstatus == 0 ? 0 : 1);
		NetHelper.sendRequest(CommandDefs.CMD_GET_CARDSGAME_REWARD, _loc1_, this.onReward, this.onReward);
	}

	// :63-75（`param1.body["cmdID"] as int`：int 强转显式化；拉取签到板数据
	// 出错的上报路径——QzoneJSAPI.reportError 在 shim 收口下不外发）
	private function onNetError(param1:CommandEvent):Void {
		if (param1 == null || param1.body == null) {
			return;
		}
		var _loc2_:Int = As3.intOf(Reflect.field(param1.body, "cmdID"));
		if (_loc2_ == CommandDefs.CMD_GET_CARDSGAME_DATA) {
			QzoneJSAPI.reportError("拉取签到板数据出错。", 2);
			EventRecorder.recordErrorEvent("160841", null, 4);
		}
	}

	// :77-82（cgi_farm_login_draw：{t}，CMD_GET_CARDSGAME_ACTIVITY=652；
	// 本 mod 不在 mync.php:33-35 白名单，服务端不可达——客户端照发，spec note 3）
	public function ActivityClickGet(param1:Int):Void {
		var _loc2_:Dynamic = {};
		Reflect.setField(_loc2_, "t", param1);
		NetHelper.sendRequest(CommandDefs.CMD_GET_CARDSGAME_ACTIVITY, _loc2_, this.onCardsGameActivity, this.onCardsGameActivity);
	}

	// :84-108（翻牌应答：_lastRewardID/remainPlays 的 int 槽位强转、
	// CARDSGAME_LOADED 载荷透传先于 code 分支、code==1 时按 Settings 配置
	// 入账 addReward——eNum 经 parseInt 数值化）
	private function onReward(param1:CommandEvent):Void {
		var _loc3_:Dynamic = null;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Dynamic = null;
		var _loc2_:Dynamic = ServiceResultVOHelper.getVOData(param1);
		this._lastRewardID = As3.intOf(Reflect.field(_loc2_, "id"));
		this.remainPlays = As3.intOf(Reflect.field(_loc2_, "canNum"));
		dispatchEvent(new CommonEvent(CARDSGAME_LOADED, _loc2_));
		if (As3.intOf(Reflect.field(_loc2_, "code")) == E_SUCCEED) {
			_loc3_ = Settings.getInstance().getCardsGameReward(Std.string(Reflect.field(_loc2_, "id")));
			_loc4_ = new Array();
			_loc5_ = {};
			Reflect.setField(_loc5_, "eType", Reflect.field(_loc3_, "type"));
			Reflect.setField(_loc5_, "eNum", As3.parseInt(Reflect.field(_loc3_, "num")));
			_loc4_.push(_loc5_);
			Session.getInstance().addReward(_loc4_);
			EventRecorder.recordSueecssEvent("160842", null);
		} else {
			EventRecorder.recordErrorEvent("160842", null, 4);
		}
	}

	// :110-128（签到板应答：code 键在且 ==1 才动 loginDays/cardGameBonus/
	// remainPlays（黄钻 2-number、普通 1-number）；loginDays 赋 String 槽——
	// 回包 days 数字经 Std.string 显式化同一强转，缺位时 AS3 得 null（判空
	// 先拦，不走 Std.string(null)="null" 串）；派发 GET_CARDSGAME_DATA 载荷
	// 为 remainPlays>0 || cardGameBonus>0）
	private function onCardsGameQueryed(param1:CommandEvent):Void {
		var _loc2_:Dynamic = NetHelper.getVOData(param1);
		if (As3.hasProp(_loc2_, "code") && As3.floatOf(Reflect.field(_loc2_, "code")) == 1) {
			var _loc3_:Dynamic = Reflect.field(_loc2_, "days");
			this.loginDays = _loc3_ == null ? null : Std.string(_loc3_);
			this.cardGameBonus = As3.intOf(Reflect.field(_loc2_, "bonus"));
			if (Session.getInstance().host._yellowstatus != 0) {
				this.remainPlays = 2 - As3.intOf(Reflect.field(_loc2_, "number"));
			} else {
				this.remainPlays = 1 - As3.intOf(Reflect.field(_loc2_, "number"));
			}
			dispatchEvent(new CommonEvent(GET_CARDSGAME_DATA, this.remainPlays > 0 || this.cardGameBonus > 0));
			EventRecorder.recordSueecssEvent("160841", null);
		}
	}

	// :130-134（实物卡应答：CARDSGAME_ACTIVITY 载荷透传，无 code 门）
	private function onCardsGameActivity(param1:CommandEvent):Void {
		var _loc2_:Dynamic = ServiceResultVOHelper.getVOData(param1);
		this.dispatchEvent(new CommonEvent(CARDSGAME_ACTIVITY, _loc2_));
	}

	// :136-158（连续签到礼包应答：CARDSGAME_BONUS 载荷透传先于 code 分支，
	// code==1 入账——与 onReward 同构）
	private function onBonus(param1:CommandEvent):Void {
		var _loc3_:Dynamic = null;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Dynamic = null;
		var _loc2_:Dynamic = ServiceResultVOHelper.getVOData(param1);
		this.dispatchEvent(new CommonEvent(CARDSGAME_BONUS, _loc2_));
		if (As3.intOf(Reflect.field(_loc2_, "code")) == E_SUCCEED) {
			_loc3_ = Settings.getInstance().getCardsGameReward(Std.string(Reflect.field(_loc2_, "id")));
			_loc4_ = new Array();
			_loc5_ = {};
			Reflect.setField(_loc5_, "eType", Reflect.field(_loc3_, "type"));
			Reflect.setField(_loc5_, "eNum", As3.parseInt(Reflect.field(_loc3_, "num")));
			_loc4_.push(_loc5_);
			Session.getInstance().addReward(_loc4_);
			EventRecorder.recordSueecssEvent("160849", null);
		} else {
			EventRecorder.recordErrorEvent("160849", null, 4);
		}
	}

	// :160-166（连续签到礼包：{flag:1, days:loginDays}，loginDays 原样不数值化）
	public function getBonusGift():Void {
		var _loc1_:Dynamic = {};
		Reflect.setField(_loc1_, "flag", 1);
		Reflect.setField(_loc1_, "days", this.loginDays);
		NetHelper.sendRequest(CommandDefs.CMD_GET_CARDSGAME_REWARD, _loc1_, this.onBonus, this.onBonus);
	}

	// :168-172（签到板刷新应答：CARDSGAME_REFRESHED 载荷透传，无 code 门）
	private function onRefresh(param1:CommandEvent):Void {
		var _loc2_:Dynamic = ServiceResultVOHelper.getVOData(param1);
		this.dispatchEvent(new CommonEvent(CARDSGAME_REFRESHED, _loc2_));
	}
}
