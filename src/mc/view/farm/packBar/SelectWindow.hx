package mc.view.farm.packBar;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import com.qzone.corelib.js.JSProxy;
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
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.filters.ColorMatrixFilter;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.farm.packBar.SelectWindow —— SelectWindow.as 逐句对应（issue
 * #92 implement 充真身）。牧草数量选择窗：步进封顶（me 假按 amount/
 * MAX_FOOD、me 真再受饲料余量封）、amount==0 归零灰化与购买钮显隐链、
 * 饲料丰足门、confirm 的 confirmFn(get_num) 回调。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/SelectWindow.as。
 *
 * PORT-NOTE(WControl 包名)：原文 import 是 `mc.view.main.WindowControl.
 * WControl`（段首大写）——本仓该类落在 `mc.view.main.windowControl`
 * （小写段，仓库先例），import 指向仓内真实包路径。
 * PORT-NOTE(动态键访问)：`data.data["amount"]`/`data["text"]`/`host[
 * "animalFood"]` 的字符串键动态读走 Reflect.field；`int(...)` 强转走
 * As3.intOf；`Number` 隐转（`_loc1_.host["animalFood"]` 参与减法）走
 * As3.floatOf——eval 的 Dynamic null 直算抛 Invalid operation（原版
 * AVM2 得 NaN），数值化封装同语义兜 NaN。
 * PORT-NOTE(购买钮净效果，:145-160)：amount==0 非 me 支先 buy 显挂
 * buyButtonClick、else 支 buy 显挂 buyButtonClick2，再后
 * `if(amount != 0) buyButton.visible = false` 无条件压隐——净效果 buy
 * 只在 amount==0 显（两写一压原文如此，照抄不合并）。
 * PORT-NOTE(Debug 顶层包)：Debug 是根包类，原文与 Haxe 都不需 import。
 */
@:keep
class SelectWindow extends BaseWindow {
	// SelectWindow.as:31-59
	private var farmData:FarmData;
	private var cancelButton:LipiButton = new LipiButton();
	private var buyMucaoPic:Sprite;
	private var wl:Sprite;
	private var buyButton:LipiButton;
	private var confirmButton:LipiButton;
	private var errorText:ErrorText;
	private var mucaoPic:Sprite;
	private var infoTxt:TextField = new TextField();
	private var alertText:TextField;
	private var numbericStepper:NumbericStepper;
	private var dataLoading:DataLoading = new DataLoading();
	private var _confirmFn:Dynamic;
	private var _confirmEnable:Bool = true;
	private var yellowBuyText:TextField;

	// SelectWindow.as:61-69
	public function new() {
		super();
		width = 376;
		height = 345;
		titleIMG = MaterialLib.getInstance().getClass("AlertWindowTitle");
		windowName = "selectWindow";
		mode = true;
	}

	// SelectWindow.as:71-74
	private function userSeedErr(param1:Event):Void {
		this.dataLoading.errorText = this.farmData.userSeedErr;
	}

	// SelectWindow.as:76-179（setData——me 顶排 280/步进封顶两面式/归零
	// 灰化/购买钮显隐两写一压/饲料丰足门/yellowBuyText 串）
	private function setData():Void {
		var _loc2_:Float = Math.NaN;
		var _loc1_:MainData = MData.getInstance().mainData;
		if (_loc1_.me && As3.truthy(this.confirmButton)) {
			this.height = 280;
			this.errorText.y = 180;
			this.confirmButton.y = this.height - 55;
			this.cancelButton.y = this.height - 55;
			this.infoTxt.visible = false;
			this.mucaoPic.visible = false;
			this.numbericStepper.y = 100;
		}
		if (As3.truthy(this.buyButton)) {
			this.buyButton.y = height - 55;
		}
		if (this.alertText != null && data != null) {
			this.errorText.text = "";
			this.confirmButton.enable = true;
			if (!_loc1_.me) {
				this.infoTxt.visible = true;
				this.wl.visible = true;
			} else {
				this.infoTxt.visible = false;
				this.wl.visible = false;
			}
			if (As3.hasProp(data, "text")) {
				this.alertText.htmlText = GetCropID.formatString(Reflect.field(data, "text"));
			}
			if (!_loc1_.me) {
				this.numbericStepper.max_num = Reflect.field(Reflect.field(data, "data"), "amount") < MainData.MAX_FOOD ? As3.intOf(Reflect.field(Reflect.field(data, "data"), "amount")) : As3.intOf(MainData.MAX_FOOD);
				this.numbericStepper.get_num = Reflect.field(Reflect.field(data, "data"), "amount") < 10 ? Reflect.field(Reflect.field(data, "data"), "amount") : 10;
			} else {
				_loc2_ = MainData.MAX_FOOD - As3.floatOf(Reflect.field(_loc1_.host, "animalFood"));
				this.numbericStepper.max_num = Reflect.field(Reflect.field(data, "data"), "amount") < MainData.MAX_FOOD ? As3.intOf(Reflect.field(Reflect.field(data, "data"), "amount")) : As3.intOf(MainData.MAX_FOOD);
				this.numbericStepper.get_num = Reflect.field(Reflect.field(data, "data"), "amount") < _loc2_ ? Reflect.field(Reflect.field(data, "data"), "amount") : _loc2_;
			}
			if (Reflect.field(Reflect.field(data, "data"), "amount") == 0) {
				this.numbericStepper.min_num = 0;
				this.numbericStepper.get_num = 0;
				this.numbericStepper.leftButton.filters = [new ColorMatrixFilter([
					0.3, 0.7, 0.11, 0, 0, 0.3, 0.7, 0.11, 0, 0, 0.3, 0.7, 0.11, 0, 0, 0, 0, 0, 1, 0
				])];
				this.numbericStepper.rightButton.filters = [new ColorMatrixFilter([
					0.3, 0.7, 0.11, 0, 0, 0.3, 0.7, 0.11, 0, 0, 0.3, 0.7, 0.11, 0, 0, 0, 0, 0, 1, 0
				])];
				if (_loc1_.me) {
					this.errorText.text = "对不起，您物品包中没有牧草了。";
					this.confirmEnable = false;
				} else {
					this.errorText.text = "对不起，您物品包中的牧草存量为0。您可以去农场\n种植，或通过高价购买来赠送。";
					this.confirmEnable = false;
				}
			} else {
				this.numbericStepper.leftButton.filters = [];
				this.numbericStepper.rightButton.filters = [];
			}
			if (Reflect.field(Reflect.field(data, "data"), "amount") == 0 && !_loc1_.me) {
				this.buyButton.visible = true;
				this.confirmButton.visible = false;
				this.buyButton.addEventListener(MouseEvent.CLICK, this.buyButtonClick);
			} else {
				this.buyButton.visible = true;
				this.buyButton.addEventListener(MouseEvent.CLICK, this.buyButtonClick2);
				this.confirmButton.visible = true;
			}
			if (Reflect.field(Reflect.field(data, "data"), "amount") != 0) {
				this.buyButton.visible = false;
			}
			if (As3.truthy(this.farmData) && this.farmData.animalFood == MainData.MAX_FOOD) {
				this.numbericStepper.min_num = 0;
				this.numbericStepper.get_num = 0;
				this.buyButton.enable = false;
				this.confirmEnable = false;
				this.errorText.text = "饲料丰足，无需添加。";
			}
			this.errorText.x = (width - this.errorText.width) / 2;
		}
		if (this.confirmButton != null) {
			this.confirmButton.enable = this.confirmEnable;
		}
		if (_loc1_.me && this.yellowBuyText != null) {
			this.yellowBuyText.htmlText = "VIP半价买牧草 ";
		}
	}

	// SelectWindow.as:181-188
	public var confirmEnable(get, set):Bool;

	private function set_confirmEnable(param1:Bool):Bool {
		if (this.confirmButton != null) {
			this.confirmButton.enable = param1;
		}
		this._confirmEnable = param1;
		return param1;
	}

	// SelectWindow.as:190-193
	private function userSeedLoading(param1:Event):Void {
		this.setVisible();
	}

	// SelectWindow.as:195-305（init——alert/error/牧草图/三键/步进器/
	// 分隔线/经验提示/黄钻半价行装配 + 数据面直铺或取种链）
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
		this.errorText.y = 214;
		addChild(this.errorText);
		this.mucaoPic = cast MaterialLib.getInstance().getMaterial("Mucao");
		this.mucaoPic.x = (width - this.mucaoPic.width) / 2;
		this.mucaoPic.y = 75;
		addChild(this.mucaoPic);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 55;
		this.confirmButton.label = "确定";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		this.buyButton = new LipiButton();
		this.buyButton.bgAlpha = 0;
		this.buyButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.buyButton.width = 64;
		this.buyButton.height = 25;
		this.buyButton.x = width / 2 - this.confirmButton.width - 10;
		this.buyButton.y = height - 55;
		this.buyButton.label = "去购买";
		this.buyButton.textColor = 16777215;
		this.buyButton.visible = false;
		addChild(this.buyButton);
		this.cancelButton.bgAlpha = 0;
		this.cancelButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		this.cancelButton.width = 64;
		this.cancelButton.height = 25;
		this.cancelButton.x = width / 2 + 10;
		this.cancelButton.y = height - 55;
		this.cancelButton.label = "关闭";
		this.cancelButton.textColor = 16777215;
		this.cancelButton.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(this.cancelButton);
		this.numbericStepper = new NumbericStepper();
		this.numbericStepper.addEventListener(UIEvent.TEXT_CHANGE, this.numChange);
		this.numbericStepper.x = 140;
		this.numbericStepper.y = 190;
		this.numbericStepper.min_num = 1;
		addChild(this.numbericStepper);
		addChild(this.dataLoading);
		this.dataLoading.x = width / 2;
		this.dataLoading.y = 80;
		this.wl = cast MaterialLib.getInstance().getMaterial("WindowLine");
		this.wl.x = Math.floor((width - this.wl.width) / 2);
		this.wl.y = 256;
		this.wl.visible = false;
		addChild(this.wl);
		this.infoTxt.htmlText = "<font color='#666666'>每赠送10棵牧草奖励1点经验</font>";
		this.infoTxt.autoSize = TextFieldAutoSize.LEFT;
		this.infoTxt.x = (width - this.infoTxt.width) / 2;
		this.infoTxt.selectable = false;
		this.infoTxt.y = 262;
		this.infoTxt.visible = false;
		addChild(this.infoTxt);
		this.yellowBuyText = new TextField();
		this.yellowBuyText.selectable = false;
		this.yellowBuyText.defaultTextFormat = new TextFormat("Verdana", 12, 16737792);
		this.yellowBuyText.x = (width - this.yellowBuyText.width) / 2 - 20;
		this.yellowBuyText.autoSize = TextFieldAutoSize.LEFT;
		this.yellowBuyText.y = 140;
		this.yellowBuyText.width = 168;
		this.yellowBuyText.htmlText = "";
		this.yellowBuyText.addEventListener(TextEvent.LINK, this.linkHandler);
		addChild(this.yellowBuyText);
		this.farmData = MData.getInstance().farmData;
		var _loc2_:MainData = MData.getInstance().mainData;
		if (!this.farmData.reloadUserSeed && As3.truthy(this.farmData.animalPackFood)) {
			if (_loc2_.me) {
				this.data = {
					"text": "请选择给自己添加牧草的数量",
					"data": this.farmData.animalPackFood
				};
			} else {
				this.data = {
					"text": "请选择赠送给【" + Reflect.field(_loc2_.currentUser, "userName") + "】的牧草数量",
					"data": this.farmData.animalPackFood
				};
			}
			return;
		}
		Command.getInstance().farmCommand.getUserSeed();
		this.farmData.addEventListener(FarmData.USER_SEED_LOADING, this.userSeedLoading, false, 0, true);
		this.farmData.addEventListener(FarmData.USER_SEED_ERR, this.userSeedErr, false, 0, true);
		this.farmData.addEventListener(FarmData.PACKAGE_FOOD, this.userSeedChange, false, 0, true);
	}

	// SelectWindow.as:307-311
	override public function set_data(param1:Dynamic):Dynamic {
		super.data = param1;
		this.setData();
		return param1;
	}

	// SelectWindow.as:313-315（numChange——原文空体照译）
	private function numChange(param1:UIEvent):Void {}

	// SelectWindow.as:317-326（buyButtonClick——开 BuyFoodWindow + 关己）
	private function buyButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:BaseWindow = null;
		if (this.buyButton.enable == true) {
			_loc2_ = new BuyFoodWindow();
			WControl.open(_loc2_);
			WControl.close(this);
		}
	}

	// SelectWindow.as:328-335（confirmButtonClick——先关窗后
	// confirmFn(get_num)）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		if (this.confirmButton.enable == true) {
			WControl.close(this);
			this.confirmFn(this.numbericStepper.get_num);
		}
	}

	// SelectWindow.as:337-340
	public var confirmFn(get, set):Dynamic;

	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}

	// SelectWindow.as:342-365（userSeedChange——刷新 data 两面文案）
	private function userSeedChange(param1:Event):Void {
		if (this.farmData.userSeed != null) {
			this.setVisible();
		}
		Debug.log(this.farmData.animalPackFood);
		var _loc2_:MainData = MData.getInstance().mainData;
		if (_loc2_.me) {
			this.data = {
				"text": "请选择给自己添加牧草的数量",
				"data": this.farmData.animalPackFood
			};
		} else {
			this.data = {
				"text": "请选择赠送给【" + Reflect.field(_loc2_.currentUser, "userName") + "】的牧草数量",
				"data": this.farmData.animalPackFood
			};
		}
		this.setData();
	}

	// SelectWindow.as:367-370
	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	// SelectWindow.as:372-375
	private function cancelButtonClick(param1:MouseEvent):Void {
		WControl.close(this);
	}

	// SelectWindow.as:377-380
	private function linkHandler(param1:TextEvent):Void {
		JSProxy.openWindow("tools.php?mod=vip");
	}

	// SelectWindow.as:382-392（setVisible——loading 显/取到数隐）
	private function setVisible():Void {
		if (this.farmData.userSeedLoading == true) {
			this.dataLoading.visible = true;
		} else if (this.farmData.userSeed != null) {
			this.dataLoading.visible = false;
		}
	}

	// SelectWindow.as:394-397
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// SelectWindow.as:399-406（buyButtonClick2——开商店 tab1 + 关己）
	private function buyButtonClick2(param1:MouseEvent = null):Void {
		if (this.buyButton.enable == true) {
			WControl.openForName("shop", {"tabSelected": 1});
			WControl.close(this);
		}
	}

	// SelectWindow.as:408-411
	private function get_confirmEnable():Bool {
		return this._confirmEnable;
	}
}
