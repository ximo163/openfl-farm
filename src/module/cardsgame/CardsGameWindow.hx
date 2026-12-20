package module.cardsgame;

import com.qzone.corelib.net.RSLManager;
import common.Consts;
import common.Session;
import common.Settings;
import common.misc.Utils;
import common.view.MaterialProxy;
import common.view.cursor.CursorControl;
import common.view.window.BaseWindow;
import events.CommonEvent;
import events.ViewEvent;
import interfaces.IMsgCenter;
import openfl.display.DisplayObject;
import openfl.display.InteractiveObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import shim.As3;
import shim.ClipProps;
import shim.NavigateToURL;
import shim.QQOutlets;
import shim.SymbolClass;

/**
 * module.cardsgame.CardsGameWindow —— CardsGameWindow.as 逐句对应（issue #245
 * 功能 swf 翻译：签到翻牌）。九宫格翻牌窗口：addWindow 装载素材窗（常规
 * CardsGameWindow_v_0.swf / 活动期 CardsGameWindowActivity_v_0.swf，经
 * RSLManager.requestClass + Settings.getSecondUrl 两路），loginDays/黄钻
 * 文案/三礼包图标落位后 9 格瓦上按钮；翻牌 onReward 翻面揭示、翻尽后其余
 * 格随机补揭；活动期实物卡区（giftBtn1-3 里程碑 30/60/100 天）点击
 * ActivityClickGet 领兑换码，ActivityDHWindow 展示 CD-KEY（复制/外链）。
 *
 * PORT-NOTE：原版构造器 `super(this._mc)` 不在首行（先落 m_controller/_mc
 * 再 super）——Haxe super() 必须先行，实参内联 param1.module.app 求值
 * （m_module 装配链在 new 之前已由基类 setter 落位，求值结果同形，
 * SellFishWindow 同款先例）；素材窗/兑换窗的时间轴具名子件（loginDays/
 * yellowText/yellowBtn/giftText1-3/Activity/giftBtn1-3/hd_btn/giftNameMc1-2/
 * giftMc/dhNum/copyBtn/dhBtn/closeBtn）→ As3.childOf 取出再按真类型 cast
 * 读写；#274 同族——addWindow 的 _window 子件接线经 SymbolClass.afterAttach
 * （requestClass 的等待闸被编译期壳短路：shim 类恒解析命中即同步回调，
 * 库拉取只在首个 shell 构造的 bind 里才真正发起；10ms 定时器远短于
 * swf 拉取，壳态裸取子件恒 null 链式硬崩——接线重放到 attach 完成即
 * 还原原版时序，详注见 addWindow 方法体）；素材剪辑动态属性 `.ID`/`.type`（giftBtn 里程碑位与三态标记）→
 * shim.ClipProps 侧表（读写同通道）；`int(x)`/`parseInt` → As3.intOf/
 * As3.parseInt（int 槽位组合 As3.intOf(As3.parseInt(...))，MyBagController
 * 先例）；`code == 1` 宽松相等 → As3.floatOf 双转再比；`direction || "…"`
 * → As3.or；`hasOwnProperty` → As3.hasProp；flash.utils.setTimeout/
 * clearTimeout → As3.setTimeout/clearTimeout；flash.net.navigateToURL ×3
 * （blog.qq.com 两篇公告、_ActivityLinks 三条 photo.qq.com 兑换页）→
 * shim.NavigateToURL（spec/deviations.json feature-ui-swfs-external-links
 * 已登记）；ExternalInterface.call("window.open", url) 开黄钻页 →
 * shim.QQOutlets.call（no-qzone-jsapi 族 no-op 出口）；`getMaterial(...) as
 * MovieClip/Sprite` 的 AS3 as 强转 → Std.isOfType 门 + 直取。
 */
@:keep
class CardsGameWindow extends BaseWindow {
	// CardsGameWindow.as:28
	private static final cardsGameWindowClass:String = "CardsGameWindow";

	// :30
	private static final closeCardsGameWindow:String = "closeCardsGameWindow";

	// :32
	private static final openVipLink:String = "openVipLink";

	// :34
	private static final E_SUCCESSD:Int = 1;

	// :36
	private static final LENGTHID:String = "9999";

	// :38
	private var _itemNow:Int = -1;

	// :40
	private final _ActivityDays:Array<Dynamic> = [30, 60, 100];

	// :42
	private var itemArray:Array<Dynamic> = new Array();

	// :44
	private var _window:MovieClip;

	// :46
	private var dhWindow:MovieClip;

	// :48
	private var dhID:Int;

	// :50
	private var _itemNow2:Int = -1;

	// :52
	private var _gift3IDMaterialProxy:MaterialProxy;

	// :54
	private var _tempArr:Array<Dynamic>;

	// :56
	private var _cursorControl:CursorControl;

	// :58
	private var _mc:IMsgCenter;

	// :60
	private var m_controller:CardsGameController;

	// :62-89（常规 3×3 网格坐标，逐字）
	private var itemPos:Array<Dynamic> = [
		{x: -213, y: -46},
		{x: -119, y: -46},
		{x: -25, y: -46},
		{x: -213, y: 42},
		{x: -119, y: 42},
		{x: -25, y: 42},
		{x: -213, y: 128},
		{x: -119, y: 128},
		{x: -25, y: 128}
	];

	// :91
	private var _timer:Int = -1;

	// :93
	private var _gift2IDMaterialProxy:MaterialProxy;

	// :95
	private final _ActivityLinks:Array<Dynamic> = [
		"http://app.photo.qq.com/cgi-bin/app/cgi_redict_kadang?from=hd-farmOne-120229",
		"http://app.photo.qq.com/cgi-bin/app/cgi_redict_kadang?from=hd-farmTwo-120229",
		"http://app.photo.qq.com/cgi-bin/app/cgi_redict_kadang?from=hd-farmThree-120229"
	];

	// :97
	private final _ActivityNames:Array<Dynamic> = ["飞行棋鼠标垫", "创意纸巾包装盒", "微盆栽"];

	// :99
	private var _gift1IDMaterialProxy:MaterialProxy;

	// :101
	private var _clickLocked:Bool = false;

	// :103
	private var _cursorMc:Sprite;

	// :105-118
	public function new(param1:CardsGameController) {
		super(param1.module.app);
		this.m_controller = param1;
		this._mc = this.m_controller.module.app;
		this._cursorControl = new CursorControl(this._mc);
		windowName = Consts.WINDOW_NAME_CARDSGAME_WINDOW;
		this.title = "";
		this.width = 0;
		this.height = 0;
		this.mode = true;
		this.showCloseButton = false;
		this.m_controller.model.addEventListener(CardsGameModel.CARDSGAME_ACTIVITY, this.cardsgameActivity, false, 0, true);
	}

	// :120-141（实物卡领奖应答：code==1 开兑换码窗，有 direction 飘原文，
	// 否则飘 "系统繁忙"）
	private function cardsgameActivity(param1:CommonEvent):Void {
		var _loc2_:Dynamic = param1.data;
		if (As3.floatOf(Reflect.field(_loc2_, "code")) == 1) {
			this.ActivityDHWindow(_loc2_);
		} else if (As3.hasProp(_loc2_, "direction")) {
			this.m_controller.openFloat(Consts.FLOAT_TYPE_TEXTTIP, {
				"text": Reflect.field(_loc2_, "direction"),
				"parent": this.stage
			});
		} else {
			this.m_controller.openFloat(Consts.FLOAT_TYPE_TEXTTIP, {
				"text": "系统繁忙",
				"parent": this.stage
			});
		}
	}

	// :143-149（悬停提示：已翻两格（_itemNow/_itemNow2）用真值位文案，
	// 其余格用假值位）
	private function onItemOver(param1:ViewEvent):Void {
		var _loc2_:CardsGameWindowItem = Std.isOfType(param1.currentTarget, CardsGameWindowItem) ? cast(param1.currentTarget,
			CardsGameWindowItem) : null;
		var _loc3_:Int = this.itemArray.indexOf(_loc2_);
		var _loc4_:Bool = _loc3_ == this._itemNow || _loc3_ == this._itemNow2 ? true : false;
		this.m_controller.showTip(Consts.TIP_NAME_MOUSE, _loc2_.returnTips(_loc4_));
	}

	// :151-161（实物卡三态悬停提示：`.type` 动态属性读 → ClipProps 侧表）
	private function ActivityGiftRollOver(param1:MouseEvent):Void {
		if (ClipProps.get(param1.currentTarget, "type") == "has") {
			this.m_controller.showTip(Consts.TIP_NAME_MOUSE, "已兑换");
		} else if (ClipProps.get(param1.currentTarget, "type") == "noin") {
			this.m_controller.showTip(Consts.TIP_NAME_MOUSE, "连续签到天数不足");
		}
	}

	// :163-175（黄钻开通/续费页：ExternalInterface.call("window.open",url) →
	// QQOutlets no-op 出口，deviations feature-ui-swfs-external-links 已登记）
	private function onOpenVipLink(param1:Event):Void {
		var _loc2_:String = "";
		if (Session.getInstance().host._yellowstatus != 0) {
			_loc2_ = Settings.getInstance().getStringAttribute("CardsGameRenewalVip");
		} else {
			_loc2_ = Settings.getInstance().getStringAttribute("CardsGameOpenVip");
		}
		QQOutlets.call("window.open", _loc2_);
	}

	// :177-180
	private function ActivityGiftRollOut(param1:MouseEvent):Void {
		this.m_controller.hideTip();
	}

	// :182-204
	private function onCloseWindow(param1:Event):Void {
		var _loc2_:Int = 0;
		while (_loc2_ < 9) {
			if (this.itemArray[_loc2_] != null) {
				removeChild(cast(this.itemArray[_loc2_], DisplayObject));
			}
			this.itemArray[_loc2_] = null;
			_loc2_++;
		}
		removeChild(this._gift3IDMaterialProxy);
		this._gift3IDMaterialProxy = null;
		removeChild(this._gift2IDMaterialProxy);
		this._gift2IDMaterialProxy = null;
		removeChild(this._gift1IDMaterialProxy);
		this._gift1IDMaterialProxy = null;
		removeChild(this._window);
		this.m_controller.model.removeEventListener(CardsGameModel.CARDSGAME_LOADED, this.onReward);
		this.m_controller.removeIcon();
		close();
	}

	// :206-258（活动期 itemPos 覆写为左移 100 网格——spec note 5；9×
	// drawItems + resetTempArray + CARDSGAME_LOADED 监听后，按活动态选
	// 素材 swf 的 secondUrl 经 requestClass 异步取窗类）
	override public function initalize(param1:Event):Void {
		super.initalize(param1);
		if (this.m_controller.isCardGameActivity()) {
			this.itemPos = [
				{x: -313, y: -46},
				{x: -219, y: -46},
				{x: -125, y: -46},
				{x: -313, y: 42},
				{x: -219, y: 42},
				{x: -125, y: 42},
				{x: -313, y: 128},
				{x: -219, y: 128},
				{x: -125, y: 128}
			];
		}
		this._tempArr = new Array();
		var _loc2_:Int = 0;
		while (_loc2_ < 9) {
			this.drawItems(_loc2_);
			_loc2_++;
		}
		this.resetTempArray();
		this.m_controller.model.addEventListener(CardsGameModel.CARDSGAME_LOADED, this.onReward);
		var _loc3_:RSLManager = RSLManager.getInstance();
		if (this.m_controller.isCardGameActivity()) {
			_loc3_.requestClass(cardsGameWindowClass, this.addWindowTimer, Settings.getInstance().getSecondUrl("CardsGameActivityWindow"));
		} else {
			_loc3_.requestClass(cardsGameWindowClass, this.addWindowTimer, Settings.getInstance().getSecondUrl("CardsGameWindow"));
		}
	}

	// :260-282（兑换码窗：按 isGetDraw[dhID-1] 选 giftNameMc1（未兑，
	// 内层 giftNameMc gotoAndStop(dhID) 定品名帧）/giftNameMc2（已兑）
	// 两态，giftMc 同帧定品图，dhNum 落 cdkey，三按钮挂监听）
	private function ActivityDHWindow(param1:Dynamic):Void {
		var _loc1dh:Dynamic = Utils.getMaterial("CardsGameActivityDH");
		this.dhWindow = Std.isOfType(_loc1dh, MovieClip) ? cast(_loc1dh, MovieClip) : null;
		addChild(this.dhWindow);
		cast(As3.childOf(As3.childOf(this.dhWindow, "giftNameMc1"), "loginDays"), TextField).htmlText = this.m_controller.model.loginDays;
		var _loc2_:MovieClip = cast(As3.childOf(this.dhWindow, "giftNameMc1"), MovieClip);
		var _loc3_:MovieClip = cast(As3.childOf(this.dhWindow, "giftNameMc2"), MovieClip);
		if (As3.floatOf(As3.arrAt(this.m_controller.model.isGetDraw, this.dhID - 1)) == 0) {
			_loc2_.visible = true;
			_loc3_.visible = false;
			cast(As3.childOf(_loc2_, "giftNameMc"), MovieClip).gotoAndStop(this.dhID);
		} else {
			_loc2_.visible = false;
			_loc3_.visible = true;
			_loc3_.gotoAndStop(this.dhID);
		}
		cast(As3.childOf(this.dhWindow, "giftMc"), MovieClip).gotoAndStop(this.dhID);
		cast(As3.childOf(this.dhWindow, "dhNum"), TextField).htmlText = Reflect.field(param1, "cdkey");
		cast(As3.childOf(this.dhWindow, "copyBtn"), InteractiveObject).addEventListener(MouseEvent.CLICK, this.copyDHNumHandler);
		cast(As3.childOf(this.dhWindow, "dhBtn"), InteractiveObject).addEventListener(MouseEvent.CLICK, this.dhBtnHandler);
		cast(As3.childOf(this.dhWindow, "closeBtn"), InteractiveObject).addEventListener(MouseEvent.CLICK, this.closeDHHandler);
	}

	// :284-290（翻尽后补揭的随机奖位：从 _tempArr 抽一个并挖掉）
	private function getRandomReward():String {
		var _loc1_:Int = Math.floor(Math.random() * this._tempArr.length);
		var _loc2_:Int = As3.intOf(As3.arrAt(this._tempArr, _loc1_));
		this._tempArr.splice(_loc1_, 1);
		return Std.string(_loc2_);
	}

	// :292-295（navigateToURL → shim.NavigateToURL，deviations 已登记）
	private function showShopHandler(param1:MouseEvent):Void {
		NavigateToURL.navigateToURL(new URLRequest("http://blog.qq.com/qzone/1006666001/1312167689.htm"), "_blank");
	}

	// :297-302（实物卡点击：`.ID` 动态属性读 → ClipProps 侧表）
	private function ActivityGiftClick(param1:MouseEvent):Void {
		var _loc2_:Int = As3.intOf(ClipProps.get(param1.currentTarget, "ID"));
		this.dhID = _loc2_;
		this.m_controller.model.ActivityClickGet(_loc2_);
	}

	// :304-307
	private function addWindowTimer():Void {
		this._timer = As3.setTimeout(this.addWindow, 10);
	}

	// :309-315（卡池挖掉三张连续登录礼包位——Consts.as:548-552 的
	// "15"/"16"/"17"；concat 复制后 splice 原位挖除）
	private function resetTempArray():Void {
		this._tempArr = Settings.getInstance().getCardsGameRewardIDs().concat([]);
		this._tempArr.splice(this._tempArr.indexOf(As3.parseInt(Consts.CARDS_GAME_GIFT_1)), 1);
		this._tempArr.splice(this._tempArr.indexOf(As3.parseInt(Consts.CARDS_GAME_GIFT_2)), 1);
		this._tempArr.splice(this._tempArr.indexOf(As3.parseInt(Consts.CARDS_GAME_GIFT_3)), 1);
	}

	// :317-327
	private function closeDHHandler(param1:MouseEvent):Void {
		if (this.dhWindow != null) {
			cast(As3.childOf(this.dhWindow, "copyBtn"), InteractiveObject).removeEventListener(MouseEvent.CLICK, this.copyDHNumHandler);
			cast(As3.childOf(this.dhWindow, "dhBtn"), InteractiveObject).removeEventListener(MouseEvent.CLICK, this.dhBtnHandler);
			cast(As3.childOf(this.dhWindow, "closeBtn"), InteractiveObject).removeEventListener(MouseEvent.CLICK, this.closeDHHandler);
			removeChild(this.dhWindow);
			this.dhWindow = null;
		}
	}

	// :329-339
	private function onClick(param1:ViewEvent):Void {
		var _loc2_:CardsGameWindowItem = null;
		if (!this._clickLocked) {
			this._clickLocked = true;
			_loc2_ = Std.isOfType(param1.currentTarget, CardsGameWindowItem) ? cast(param1.currentTarget, CardsGameWindowItem) : null;
			this._itemNow = As3.intOf(As3.parseInt(_loc2_.name));
			this.m_controller.model.getReward();
		}
	}

	// :341-393（翻牌应答：成功——挖掉已出奖位、本格翻面装奖励、换挂悬停
	// 监听、飘获奖文案；还有牌可翻则更新剩余文案并解锁（记 _itemNow2），
	// 翻尽则其余格补揭随机奖；失败——飘 direction 或默认文案，解锁）
	private function onReward(param1:CommonEvent):Void {
		var _loc4_:Int = 0;
		var _loc5_:String = null;
		var _loc2_:Dynamic = param1.data;
		var _loc3_:Int = As3.intOf(Reflect.field(_loc2_, "code"));
		if (_loc3_ == E_SUCCESSD) {
			this._tempArr.splice(this._tempArr.indexOf(As3.parseInt(Reflect.field(_loc2_, "id"))), 1);
			cast(this.itemArray[this._itemNow], CardsGameWindowItem).addTurnOverBg(2);
			cast(this.itemArray[this._itemNow], CardsGameWindowItem).setMatetialContent(Std.string(Reflect.field(_loc2_, "id")));
			cast(this.itemArray[this._itemNow], CardsGameWindowItem).removeEventListener(CardsGameWindowItem.CHILD_CLICK, this.onClick);
			cast(this.itemArray[this._itemNow], CardsGameWindowItem).addEventListener(CardsGameWindowItem.CHILD_OVER, this.onItemOver);
			cast(this.itemArray[this._itemNow], CardsGameWindowItem).addEventListener(CardsGameWindowItem.CHILD_OUT, this.onItemOut);
			this.m_controller.openFloat(Consts.FLOAT_TYPE_TEXTTIP, {
				"text": "您获得了" + cast(this.itemArray[this._itemNow], CardsGameWindowItem).returnTips(true),
				"parent": this
			});
			if (this.m_controller.model.remainPlays > 0) {
				if (this._itemNow2 == -1) {
					this._itemNow2 = this._itemNow;
				}
				cast(As3.childOf(this._window, "yellowText"), TextField).htmlText = "您还可以翻<font color = '#FF6600'> "
					+ this.m_controller.model.remainPlays + " </font>张牌哟";
				this._clickLocked = false;
				return;
			}
			cast(As3.childOf(this._window, "yellowText"), TextField).htmlText = "明天再来碰碰运气吧！";
			_loc4_ = 0;
			while (_loc4_ < 9) {
				if (!(_loc4_ == this._itemNow || _loc4_ == this._itemNow2)) {
					cast(this.itemArray[_loc4_], CardsGameWindowItem).removeEventListener(CardsGameWindowItem.CHILD_CLICK, this.onClick);
					cast(this.itemArray[_loc4_], CardsGameWindowItem).addEventListener(CardsGameWindowItem.CHILD_OVER, this.onItemOver);
					cast(this.itemArray[_loc4_], CardsGameWindowItem).addEventListener(CardsGameWindowItem.CHILD_OUT, this.onItemOut);
					cast(this.itemArray[_loc4_], CardsGameWindowItem).addTurnOverBg(1);
					cast(this.itemArray[_loc4_], CardsGameWindowItem).setMatetialContent(this.getRandomReward());
				}
				_loc4_++;
			}
		} else {
			_loc5_ = As3.or(Reflect.field(_loc2_, "direction"), "系统繁忙，请稍后重试");
			this.m_controller.openFloat(Consts.FLOAT_TYPE_TEXTTIP, {
				"text": _loc5_,
				"parent": this
			});
		}
		this._clickLocked = false;
	}

	// :395-398（navigateToURL → shim.NavigateToURL，deviations 已登记）
	private function hdBtnHandler(param1:MouseEvent):Void {
		NavigateToURL.navigateToURL(new URLRequest("http://blog.qq.com/qzone/1006666001/1331087399.htm"), "_blank");
	}

	// :400-403（实物卡兑换外链：_ActivityLinks[dhID-1] 三条 photo.qq.com）
	private function dhBtnHandler(param1:MouseEvent):Void {
		NavigateToURL.navigateToURL(new URLRequest(As3.arrAt(this._ActivityLinks, this.dhID - 1)), "_blank");
	}

	// :405-408
	private function onItemOut(param1:ViewEvent):Void {
		this.m_controller.hideTip();
	}

	// :410-507（素材窗落位：loginDays/黄钻两文案、按黄钻态摘另一枚 yellowBtn、
	// 三礼包名与图标（x=163 y=-78/20/114）、closeCardsGameWindow/openVipLink
	// 两监听、9 格上按钮；活动期——礼包图标 x=63、窗口 x=-100、giftBtn1-3
	// 按 isGetDraw/签到天数三态（已兑/可兑 gotoAndStop(1)+ID+CLICK，不足
	// gotoAndStop(2)+type="noin"+ROLL_OVER/OUT）与 hd_btn 外链监听）
	// PORT-NOTE(#274 同族)：:432 起的 _window 子件接线整体经
	// SymbolClass.afterAttach——initalize 的 requestClass 等待闸被编译期壳
	// 短路（shim 类恒解析命中即同步回调、库拉取只在下面 getMaterial 首个
	// 壳构造的 bind 里才发起），10ms 定时器（addWindowTimer）远短于 swf
	// 拉取，壳态裸取子件恒 null、null 上链式 htmlText/addEventListener/
	// removeChild 静态目标硬崩。afterAttach 重放到 attach 完成即还原原版
	// 时序（module/levelup/LevelUpWindow 同款修法）；接线值在登记时定型
	// （原版 :432 起同步求值——loginDays/remainPlays/_yellowstatus/
	// isGetDraw 等此刻读定）。永久空壳（库加载失败丢弃待绑条目）上子件
	// 永缺：逐件判空跳过 + 留痕不抛。MaterialProxy 三件构造/定位、
	// addChildAt、_window 自身的两事件监听、9 格 addButton 与壳属性
	// x=-100 均不是具名子件消费——保持同步原位（BoxButton/TurnOverBg
	// 壳实例作 SimpleButton 状态只经 addChild 无 childOf 链，attach 后
	// 渲染自解）。
	private function addWindow():Void {
		var _loc2_:Dynamic = null;
		var _loc3_:Dynamic = null;
		var _loc4_:Dynamic = null;
		var _loc5_:Int = 0;
		if (this._timer != -1) {
			As3.clearTimeout(this._timer);
		}
		var _loc1win:Dynamic = Utils.getMaterial(cardsGameWindowClass);
		this._window = Std.isOfType(_loc1win, MovieClip) ? cast(_loc1win, MovieClip) : null;
		var _loc1_:Int = this.m_controller.model.remainPlays;
		var loginDaysHtml:Dynamic = this.m_controller.model.loginDays;
		var yellowStatus:Dynamic = Session.getInstance().host._yellowstatus;
		var yellowTextHtml:String = null;
		if (yellowStatus != 0 && _loc1_ == 1) {
			yellowTextHtml = "您还可以翻<font color = '#FF6600'> " + _loc1_ + " </font>张牌哟";
		} else {
			yellowTextHtml = "VIP用户可翻<font color = '#FF6600'> 2 </font>张牌哟";
		}
		var isActivity:Bool = this.m_controller.isCardGameActivity();
		var isGetDraw:Array<Dynamic> = this.m_controller.model.isGetDraw;
		var loginDaysNum:Dynamic = this.m_controller.model.loginDays;
		var activityDays:Array<Dynamic> = this._ActivityDays;
		_loc2_ = Settings.getInstance().getCardsGameReward(Consts.CARDS_GAME_GIFT_1);
		_loc3_ = Settings.getInstance().getCardsGameReward(Consts.CARDS_GAME_GIFT_2);
		_loc4_ = Settings.getInstance().getCardsGameReward(Consts.CARDS_GAME_GIFT_3);
		if (this._window != null) {
			SymbolClass.afterAttach(this._window, function(panel:MovieClip):Void {
				if (panel.numChildren == 0) {
					// 留痕不抛：面板壳无子件（库加载失败/缺符号），接线无处落
					trace("CardsGameWindow: 面板子件未挂，接线跳过");
				}
				var _loc6_:Dynamic = As3.childOf(panel, "loginDays");
				if (_loc6_ != null) {
					cast(_loc6_, TextField).htmlText = loginDaysHtml;
				}
				_loc6_ = As3.childOf(panel, "yellowText");
				if (_loc6_ != null) {
					cast(_loc6_, TextField).htmlText = yellowTextHtml;
					cast(_loc6_, TextField).selectable = false;
				}
				if (yellowStatus != 0) {
					_loc6_ = As3.childOf(panel, "yellowBtn");
					if (_loc6_ != null) {
						panel.removeChild(cast(_loc6_, DisplayObject));
					}
				} else {
					_loc6_ = As3.childOf(panel, "yellowBtn_vip");
					if (_loc6_ != null) {
						panel.removeChild(cast(_loc6_, DisplayObject));
					}
				}
				_loc6_ = As3.childOf(panel, "giftText1");
				if (_loc6_ != null) {
					cast(_loc6_, TextField).htmlText = Reflect.field(_loc2_, "name");
					cast(_loc6_, TextField).selectable = false;
				}
				_loc6_ = As3.childOf(panel, "giftText2");
				if (_loc6_ != null) {
					cast(_loc6_, TextField).htmlText = Reflect.field(_loc3_, "name");
					cast(_loc6_, TextField).selectable = false;
				}
				_loc6_ = As3.childOf(panel, "giftText3");
				if (_loc6_ != null) {
					cast(_loc6_, TextField).htmlText = Reflect.field(_loc4_, "name");
					cast(_loc6_, TextField).selectable = false;
				}
				if (isActivity) {
					var _actMc:Dynamic = As3.childOf(panel, "Activity");
					if (_actMc != null) {
						var _btnIdx:Int = 0;
						while (_btnIdx < activityDays.length) {
							_loc6_ = As3.childOf(_actMc, "giftBtn" + (_btnIdx + 1));
							if (_loc6_ != null) {
								if (As3.truthy(As3.arrAt(isGetDraw, _btnIdx))) {
									cast(_loc6_, MovieClip).gotoAndStop(1);
									cast(_loc6_, MovieClip).buttonMode = true;
									ClipProps.set(_loc6_, "ID", _btnIdx + 1);
									cast(_loc6_, MovieClip).addEventListener(MouseEvent.CLICK, this.ActivityGiftClick);
								} else if (As3.floatOf(loginDaysNum) >= As3.floatOf(As3.arrAt(activityDays, _btnIdx))) {
									cast(_loc6_, MovieClip).gotoAndStop(1);
									cast(_loc6_, MovieClip).buttonMode = true;
									ClipProps.set(_loc6_, "ID", _btnIdx + 1);
									cast(_loc6_, MovieClip).addEventListener(MouseEvent.CLICK, this.ActivityGiftClick);
								} else {
									cast(_loc6_, MovieClip).gotoAndStop(2);
									ClipProps.set(_loc6_, "type", "noin");
									cast(_loc6_, MovieClip).addEventListener(MouseEvent.ROLL_OVER, this.ActivityGiftRollOver);
									cast(_loc6_, MovieClip).addEventListener(MouseEvent.ROLL_OUT, this.ActivityGiftRollOut);
								}
							}
							_btnIdx++;
						}
						_loc6_ = As3.childOf(_actMc, "hd_btn");
						if (_loc6_ != null) {
							cast(_loc6_, InteractiveObject).addEventListener(MouseEvent.CLICK, this.hdBtnHandler);
						}
					}
				}
			});
		}
		this._gift1IDMaterialProxy = new MaterialProxy();
		this._gift1IDMaterialProxy.x = 163;
		this._gift1IDMaterialProxy.y = -78;
		this._gift1IDMaterialProxy.setContent(Reflect.field(_loc2_, "type"), As3.intOf(As3.parseInt(Reflect.field(_loc2_, "cId"))));
		addChild(this._gift1IDMaterialProxy);
		this._gift2IDMaterialProxy = new MaterialProxy();
		this._gift2IDMaterialProxy.x = 163;
		this._gift2IDMaterialProxy.y = 20;
		this._gift2IDMaterialProxy.setContent(Reflect.field(_loc3_, "type"), As3.intOf(As3.parseInt(Reflect.field(_loc3_, "cId"))));
		addChild(this._gift2IDMaterialProxy);
		this._gift3IDMaterialProxy = new MaterialProxy();
		this._gift3IDMaterialProxy.x = 163;
		this._gift3IDMaterialProxy.y = 114;
		this._gift3IDMaterialProxy.setContent(Reflect.field(_loc4_, "type"), As3.intOf(As3.parseInt(Reflect.field(_loc4_, "cId"))));
		addChild(this._gift3IDMaterialProxy);
		addChildAt(this._window, 0);
		this._window.addEventListener(closeCardsGameWindow, this.onCloseWindow);
		this._window.addEventListener(openVipLink, this.onOpenVipLink);
		_loc5_ = 0;
		while (_loc5_ < 9) {
			cast(this.itemArray[_loc5_], CardsGameWindowItem).addButton();
			_loc5_++;
		}
		if (this.m_controller.isCardGameActivity()) {
			this._gift1IDMaterialProxy.x = 63;
			this._gift2IDMaterialProxy.x = 63;
			this._gift3IDMaterialProxy.x = 63;
			this._window.x = -100;
		}
	}

	// :509-516
	private function copyDHNumHandler(param1:MouseEvent):Void {
		openfl.system.System.setClipboard(cast(As3.childOf(this.dhWindow, "dhNum"), TextField).text);
		this.m_controller.openFloat(Consts.FLOAT_TYPE_TEXTTIP, {
			"text": "已复制了您的兑换码！",
			"parent": this
		});
	}

	// :518-526
	private function drawItems(param1:Int):Void {
		this.itemArray[param1] = new CardsGameWindowItem();
		cast(this.itemArray[param1], CardsGameWindowItem).name = Std.string(param1);
		cast(this.itemArray[param1], CardsGameWindowItem).x = this.itemPos[param1].x;
		cast(this.itemArray[param1], CardsGameWindowItem).y = this.itemPos[param1].y;
		cast(this.itemArray[param1], CardsGameWindowItem).addEventListener(CardsGameWindowItem.CHILD_CLICK, this.onClick);
		addChild(cast(this.itemArray[param1], CardsGameWindowItem));
	}
}
