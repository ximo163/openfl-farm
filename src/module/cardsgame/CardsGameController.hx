package module.cardsgame;

import common.CommonData;
import common.Consts;
import common.Session;
import common.Settings;
import entities.Player;
import events.CommonEvent;
import framework.base.Controller;
import shim.As3;

/**
 * module.cardsgame.CardsGameController —— CardsGameController.as 逐句对应
 * （issue #245 功能 swf 翻译：签到翻牌）。翻牌控制器：initialze 拉签到板
 * 数据并监听 MSG_SHOW_CARDSGAMEWINDOW（工具栏 __cards__ 按钮触发）；
 * openCardsGameWindow 按 code/bonus/remainPlays 分流开窗（bonus>0 先走
 * 连续签到礼包 openCardsGameWindow2 的 GiftWindow 链），iconAddListener
 * 的 setTimeout(500) 延时重挂入口监听；removeIcon 在没牌可翻时向 app 派
 * MSG_REFRESH_CARDSGAME=false 隐藏签到入口。
 *
 * PORT-NOTE：`new Date(串).time` 的美式串解析 → As3.dateOf（解析失败返回
 * null 等价 Invalid Date 的 NaN——NaN 参与 `<` 恒 false，开区间整体 false，
 * 故判空即不比较）；`int(x)` → As3.intOf；flash.utils.setTimeout/clearTimeout
 * → As3.setTimeout/clearTimeout（`this._timer != -1` 的初值哨兵照原样——
 * UInt 句柄从 1 起编，-1 永不撞）；Dynamic 回包键读全 Reflect；loginDays
 * 赋 String 槽（days 数字）→ 判空后 Std.string 显式化（同 CardsGameModel）。
 * `getCardsGameReward(_loc5_)` 的 String 形参收动态 id——Std.string 显式化
 * 同一隐式强转。
 */
@:keep
class CardsGameController extends Controller {
	// CardsGameController.as:16
	private static final E_SUCCEED:Int = 1;

	// :18
	private var _timer:Int = -1;

	// :20-27
	public function new() {
		super(null);
		if (m_model == null) {
			m_model = new CardsGameModel();
		}
	}

	// :29-41（活动时间窗：start < serverTime*1000 < end 严格开区间；
	// 配置缺位/解析失败 → dateOf null（AS3 是 NaN）→ 比较恒 false）
	public function isCardGameActivity():Bool {
		var _loc1_:String = Settings.getInstance().getStringAttribute("cardActivityStart");
		var _loc2_:String = Settings.getInstance().getStringAttribute("cardActivityEnd");
		var _loc6_:Float = Math.NaN;
		var _loc7_:Float = Math.NaN;
		var _loc3d = As3.dateOf(_loc1_);
		if (_loc3d != null) {
			_loc6_ = _loc3d.getTime();
		}
		var _loc4d = As3.dateOf(_loc2_);
		if (_loc4d != null) {
			_loc7_ = _loc4d.getTime();
		}
		// PORT-NOTE: *1000.0 而非 *1000——eval 解释器对 Int 表示的 Float
		// 值乘 Int 字面量会按 Int32 回绕（FarmLand.hx:201 同款先例），
		// *1000.0 强制 double 乘；AS3 Number 本就是 double，语义不变
		var _loc5_:Float = CommonData.serverTime * 1000.0;
		if (_loc6_ < _loc5_ && _loc5_ < _loc7_) {
			return true;
		}
		return false;
	}

	// :43-48
	private function refreshCardsGameData(param1:CommonEvent):Void {
		this.module.app.removeEventListener(Consts.MSG_SHOW_CARDSGAMEWINDOW, this.refreshCardsGameData);
		this.model.addEventListener(CardsGameModel.CARDSGAME_REFRESHED, this.openCardsGameWindow);
		this.model.refreshCardsGameData();
	}

	// :50-53（`m_model as CardsGameModel`：m_model 是基类 Dynamic 槽，
	// 构造器里落的就是 CardsGameModel——`as` 恒真路径，直取）
	public var model(get, never):CardsGameModel;

	private function get_model():CardsGameModel {
		return cast this.m_model;
	}

	// :55-61
	private function onDataInitialized(param1:CommonEvent):Void {
		if (param1 != null && param1.data != null) {
			module.app.dispatchEvent(new CommonEvent(Consts.MSG_REFRESH_CARDSGAME, param1.data));
		}
	}

	// :63-71
	override public function initialze():Void {
		if (this.module != null) {
			this.module.app.addEventListener(Consts.MSG_SHOW_CARDSGAMEWINDOW, this.refreshCardsGameData);
		}
		m_model.addEventListener(CardsGameModel.GET_CARDSGAME_DATA, this.onDataInitialized, false, 0, true);
		m_model.cardsGameQuery();
	}

	// :73-111（bonus 礼包回环：先再开一窗（还有牌可翻的话），code==1 时清
	// cardGameBonus 并按配置拼装 GiftWindow 数据——"以资鼓励!" 是半角叹号，
	// 逐字照抄）
	private function openCardsGameWindow2(param1:CommonEvent):Void {
		var _loc4_:CardsGameWindow = null;
		var _loc5_:String = null;
		var _loc6_:String = null;
		var _loc7_:String = null;
		var _loc8_:String = null;
		var _loc9_:Dynamic = null;
		var _loc10_:Dynamic = null;
		if (this.model.remainPlays > 0) {
			_loc4_ = new CardsGameWindow(this);
			this.module.app.farmView.winCtrl.open(_loc4_);
		}
		var _loc2_:Dynamic = param1.data;
		var _loc3_:Int = As3.intOf(Reflect.field(_loc2_, "code"));
		if (_loc3_ == E_SUCCEED) {
			this.model.cardGameBonus = 0;
			var _loc2id:Dynamic = Reflect.field(_loc2_, "id");
			_loc5_ = _loc2id == null ? null : Std.string(_loc2id);
			_loc6_ = Reflect.field(Settings.getInstance().getCardsGameReward(_loc5_), "name");
			_loc7_ = Reflect.field(Settings.getInstance().getCardsGameReward(_loc5_), "num");
			_loc8_ = "您已连续登录" + this.model.loginDays + "天，农场村委会特向您赠送" + _loc6_ + _loc7_ + "个，以资鼓励!";
			_loc9_ = Settings.getInstance().getCardsGameReward(_loc5_);
			_loc10_ = {
				"item": [
					{
						"eType": Reflect.field(_loc9_, "type"),
						"eNum": Reflect.field(_loc9_, "num"),
						"eParam": Reflect.field(_loc9_, "cId")
					}
				],
				"title": "温馨提示",
				"direction": _loc8_,
				"cardsGameGift": true,
				"giftID": _loc5_,
				"confirmHandler": this.removeIcon
			};
			this.module.app.openWindowByName(Consts.WINDOW_NAME_GIFT, _loc10_);
		}
	}

	// :113-155（签到板/刷新回环主门：code==1 装载 loginDays/isGetDraw/
	// remainPlays；bonus>0 转礼包链（监听 CARDSGAME_BONUS + getBonusGift +
	// 500ms 后重挂入口监听）并 return；否则清 cardGameBonus，有牌开窗、
	// 无牌 removeIcon；code≠1 也走 500ms 重挂）
	private function openCardsGameWindow(param1:CommonEvent):Void {
		var _loc4_:Player = null;
		var _loc5_:CardsGameWindow = null;
		var _loc2_:Dynamic = param1.data;
		var _loc3_:Int = As3.intOf(Reflect.field(_loc2_, "code"));
		if (_loc3_ == E_SUCCEED) {
			var _loc2days:Dynamic = Reflect.field(_loc2_, "days");
			this.model.loginDays = _loc2days == null ? null : Std.string(_loc2days);
			this.model.isGetDraw = [Reflect.field(_loc2_, "draw1"), Reflect.field(_loc2_, "draw2"), Reflect.field(_loc2_, "draw3")];
			_loc4_ = Session.getInstance().host;
			if (_loc4_._yellowstatus != 0) {
				this.model.remainPlays = 2 - As3.intOf(Reflect.field(_loc2_, "number"));
			} else {
				this.model.remainPlays = 1 - As3.intOf(Reflect.field(_loc2_, "number"));
			}
			if (As3.intOf(Reflect.field(_loc2_, "bonus")) > 0) {
				this.model.addEventListener(CardsGameModel.CARDSGAME_BONUS, this.openCardsGameWindow2);
				this.model.getBonusGift();
				this._timer = As3.setTimeout(this.iconAddListener, 500);
				return;
			}
			this.model.cardGameBonus = 0;
			if (this.model.remainPlays > 0) {
				_loc5_ = new CardsGameWindow(this);
				this.module.app.farmView.winCtrl.open(_loc5_);
				this._timer = As3.setTimeout(this.iconAddListener, 500);
			} else {
				this.removeIcon();
			}
		} else {
			this._timer = As3.setTimeout(this.iconAddListener, 500);
		}
	}

	// :157-164
	private function iconAddListener():Void {
		if (this._timer != -1) {
			As3.clearTimeout(this._timer);
		}
		this.module.app.addEventListener(Consts.MSG_SHOW_CARDSGAMEWINDOW, this.refreshCardsGameData);
	}

	// :166-172
	public function removeIcon():Void {
		if (this.model.remainPlays <= 0) {
			this.module.app.dispatchEvent(new CommonEvent(Consts.MSG_REFRESH_CARDSGAME, false));
		}
	}

	// :174-178
	override public function finalize():Void {
		m_model = null;
		super.finalize();
	}
}
