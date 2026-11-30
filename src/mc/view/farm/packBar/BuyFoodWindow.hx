package mc.view.farm.packBar;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import common.MaterialLib;
import mc.control.Command;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.DataLoading;
import mc.view.farm.GetCropID;
import mc.view.main.windowControl.WControl;
import mc.view.main.window.shop.ErrorText;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.farm.packBar.BuyFoodWindow —— BuyFoodWindow.as 逐句对应
 * （issue #92 implement 充真身）。高价买牧草窗：setData 的 floor(money/60)
 * 封顶/保底 1、numChange 的 60 倍价串与「金币不足」提示、半价串、confirm
 * 的 addFood(num,2) 类型位。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/BuyFoodWindow.as。
 *
 * PORT-NOTE(WControl 包名)：原文 import 是 `mc.view.main.WindowControl.
 * WControl`（段首大写）——本仓该类落在 `mc.view.main.windowControl`
 * （小写段，仓库先例），import 指向仓内真实包路径。
 * PORT-NOTE(动态键读/数值化)：`host["money"]`/`currentUser.userName` 的
 * 字符串键动态读走 Reflect.field，`Number(...)`/`int(...)` 强转走
 * As3.floatOf/As3.intOf。
 * PORT-NOTE(windowName)：ctor 里 windowName 赋值是 "selectWindow"（类名
 * 对不上——原版笔误），照抄不「修好」。
 */
@:keep
class BuyFoodWindow extends BaseWindow {
	// BuyFoodWindow.as:27-57
	private var farmData:FarmData;
	private var price:TextField = new TextField();
	private var cancelButton:LipiButton = new LipiButton();
	private var buyMucaoPic:Sprite;
	private var price2:TextField = new TextField();
	private var errorText:ErrorText;
	private var buyButton:LipiButton;
	private var halfMoneyText:TextField = new TextField();
	private var mucaoPic:Sprite;
	private var infoTxt:TextField = new TextField();
	private var alertText:TextField;
	private var numbericStepper:NumbericStepper;
	private var dataLoading:DataLoading = new DataLoading();
	private var _confirmFn:Dynamic;
	private var _confirmEnable:Bool = true;
	private var confirmButton:LipiButton;

	// BuyFoodWindow.as:59-67
	public function new() {
		super();
		width = 376;
		height = 358;
		titleIMG = MaterialLib.getInstance().getClass("BuyFoodWindowTitle");
		windowName = "selectWindow";
		mode = true;
	}

	// BuyFoodWindow.as:69-76
	public var confirmEnable(get, set):Bool;

	private function set_confirmEnable(param1:Bool):Bool {
		if (this.confirmButton != null) {
			this.confirmButton.enable = param1;
		}
		this._confirmEnable = param1;
		return param1;
	}

	// BuyFoodWindow.as:78-82
	override public function set_data(param1:Dynamic):Dynamic {
		super.data = param1;
		this.setData();
		return param1;
	}

	// BuyFoodWindow.as:84-102（numChange——「购买共需:」无空格价串 +
	// 金币不足提示 + visible 支禁确认键 + 尾段半价串）
	private function numChange(param1:UIEvent = null):Void {
		var _loc2_:Float = As3.floatOf(Reflect.field(MData.getInstance().mainData.host, "money"));
		this.price2.htmlText = "<font color='#cc3300'>购买共需:</font><font color='#047d20'><b>金币" + this.numbericStepper.get_num * 60 + "</b></font>";
		if (this.numbericStepper.get_num * 60 > _loc2_) {
			this.errorText.text = "对不起，您的金币不足";
		} else {
			this.errorText.text = "";
		}
		if (this.errorText.visible) {
			this.errorText.x = (width - this.errorText.width) / 2;
			this.confirmButton.enable = false;
		}
		this.setHalfMoney();
	}

	// BuyFoodWindow.as:104-188（init——alert/error/牧草图/双键/步进器/
	// 单价/共需/分隔线/提示行装配 + setData + 首跑 numChange）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.alertText = new TextField();
		this.alertText.selectable = false;
		var _loc1_:TextFormat = new TextFormat("Verdana", 14, 8999699, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc1_.leading = 8;
		this.alertText.defaultTextFormat = _loc1_;
		this.alertText.width = width - 50;
		this.alertText.height = 80;
		this.alertText.x = (width - this.alertText.width) / 2;
		this.alertText.y = 50;
		this.alertText.wordWrap = true;
		this.alertText.multiline = true;
		this.alertText.htmlText = "";
		addChild(this.alertText);
		this.errorText = new ErrorText();
		this.errorText.visible = false;
		this.errorText.y = 248;
		addChild(this.errorText);
		this.mucaoPic = cast MaterialLib.getInstance().getMaterial("MucaoGoumai");
		this.mucaoPic.x = (width - this.mucaoPic.width) / 2;
		this.mucaoPic.y = 75;
		addChild(this.mucaoPic);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 44;
		this.confirmButton.label = "购买";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		this.cancelButton.bgAlpha = 0;
		this.cancelButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		this.cancelButton.width = 64;
		this.cancelButton.height = 25;
		this.cancelButton.x = width / 2 + 10;
		this.cancelButton.y = height - 44;
		this.cancelButton.label = "关闭";
		this.cancelButton.textColor = 16777215;
		this.cancelButton.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(this.cancelButton);
		this.halfMoneyText.selectable = false;
		this.halfMoneyText.defaultTextFormat = new TextFormat("Verdana", 12);
		this.halfMoneyText.x = 90;
		this.halfMoneyText.y = 200;
		this.halfMoneyText.autoSize = TextFieldAutoSize.LEFT;
		addChild(this.halfMoneyText);
		this.numbericStepper = new NumbericStepper();
		this.numbericStepper.addEventListener(UIEvent.TEXT_CHANGE, this.numChange);
		this.numbericStepper.x = 140;
		this.numbericStepper.y = 210 + 12;
		this.numbericStepper.min_num = 0;
		this.numbericStepper.get_num = 10;
		addChild(this.numbericStepper);
		addChild(this.dataLoading);
		this.dataLoading.x = 110;
		this.dataLoading.y = 100;
		this.price.defaultTextFormat = new TextFormat("Verdana", 12);
		this.price.htmlText = "<font color='#cc3300'>单棵售价: </font><font color='#047d20'><b>金币60</b></font>";
		this.price.autoSize = TextFieldAutoSize.LEFT;
		this.price.x = 90;
		this.price.y = 180;
		addChild(this.price);
		this.price2.defaultTextFormat = new TextFormat("Verdana", 12);
		this.price2.htmlText = "<font color='#cc3300'>购买共需: </font><font color='#047d20'><b>金币" + this.numbericStepper.get_num * 60 + "</b></font>";
		this.price2.autoSize = TextFieldAutoSize.LEFT;
		this.price2.x = 190 + 10;
		this.price2.y = 180;
		addChild(this.price2);
		var _loc2_:Sprite = cast MaterialLib.getInstance().getMaterial("WindowLine");
		_loc2_.x = Math.floor((width - _loc2_.width) / 2);
		_loc2_.y = 266 + 12;
		addChild(_loc2_);
		this.infoTxt.htmlText = "<font color='#666666'>购买成功后自动放入好友的饲料机中生产饲料(最多" + MainData.MAX_FOOD + "棵)</font>";
		this.infoTxt.autoSize = TextFieldAutoSize.LEFT;
		this.infoTxt.x = (width - this.infoTxt.width) / 2;
		this.infoTxt.selectable = false;
		this.infoTxt.y = 273 + 12;
		addChild(this.infoTxt);
		this.setData();
		this.numChange();
	}

	// BuyFoodWindow.as:190-193
	private function get_confirmEnable():Bool {
		return this._confirmEnable;
	}

	// BuyFoodWindow.as:195-202（confirmButtonClick——先关窗后 addFood
	// (get_num,2)——type 2 高价购买通道位）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		if (this.confirmButton.enable == true) {
			WControl.close(this);
			Command.getInstance().farmCommand.addFood(As3.intOf(this.numbericStepper.get_num), 2);
		}
	}

	// BuyFoodWindow.as:204-210（buyButtonClick——buyButton 从未装配的
	// 死支，原文如此照译）
	private function buyButtonClick(param1:MouseEvent = null):Void {
		if (this.buyButton.enable == true) {
			WControl.close(this);
		}
	}

	// BuyFoodWindow.as:212-231（setData——floor(money/60) 保底 1 封顶
	// max/get、min 1、问候串、confirmEnable 落键）
	private function setData():Void {
		var _loc2_:Float = Math.NaN;
		var _loc3_:Float = Math.NaN;
		var _loc1_:MainData = MData.getInstance().mainData;
		if (this.alertText != null) {
			_loc2_ = As3.floatOf(Reflect.field(MData.getInstance().mainData.host, "money"));
			_loc3_ = Math.floor(_loc2_ / 60) > 1 ? Math.floor(_loc2_ / 60) : 1;
			this.numbericStepper.max_num = MainData.MAX_FOOD < _loc3_ ? As3.intOf(MainData.MAX_FOOD) : As3.intOf(_loc3_);
			this.numbericStepper.get_num = 10 < _loc3_ ? 10 : _loc3_;
			this.numbericStepper.min_num = 1;
			this.alertText.htmlText = GetCropID.formatString("请选择给【" + Reflect.field(_loc1_.currentUser, "userName") + "】购买牧草的数量");
			this.setHalfMoney();
		}
		if (this.confirmButton != null) {
			this.confirmButton.enable = this.confirmEnable;
		}
	}

	// BuyFoodWindow.as:233-236（setHalfMoney——VIP 半价串：原文尾段
	// `+ ""` 冗余串接照译）
	private function setHalfMoney():Void {
		this.halfMoneyText.htmlText = "<font color='#cc3300'>VIP半价特惠 </font><font color='#047d20'><b>金币" + this.numbericStepper.get_num * 60 / 2 + "  </b></font>" + "";
	}

	// BuyFoodWindow.as:238-241
	public var confirmFn(get, set):Dynamic;

	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	// BuyFoodWindow.as:243-246
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// BuyFoodWindow.as:248-251
	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}

	// BuyFoodWindow.as:253-256
	private function cancelButtonClick(param1:MouseEvent):Void {
		WControl.close(this);
	}
}
