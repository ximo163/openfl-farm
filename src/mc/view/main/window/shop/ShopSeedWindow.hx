package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import com.qzone.qfa.events.LoaderEvent;
import com.qzone.qfa.managers.LoadManager;
import common.MaterialLib;
import mc.fBridge.EventRecorder;
import mc.control.Command;
import mc.control.LimitSaleCommand;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.ConfirmWindow;
import mc.view.common.Language;
import mc.view.common.MoneyIcon;
import mc.view.farm.GetCropID;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import module.weekendSale.WeekendSaleHelper;
import openfl.display.Bitmap;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.media.Sound;
import openfl.media.SoundChannel;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;
import shim.NavigateToURL;
import shim.QQOutlets;

/**
 * mc.view.main.window.shop.ShopSeedWindow —— ShopSeedWindow.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。幼仔购买窗（510x420，
 * windowName "ShopSeedWindow"）：initBuyNumber 按等级/金币/窝棚余位
 * 定购买数上限与提示文案，numChange 合成价格 htmlText，buySomeThing
 * 限时特卖走 LimitSaleCommand.verifyPrice、常规走 buySeed。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopSeedWindow.as。
 *
 * write-tests stub：init/setData 依赖素材 ShopSeedForm 与位图加载
 * （eval 不可跑）掷 stub；initBuyNumber/numChange/isLimitSales/
 * buySomeThing/canNotBuy/getDataPrice 为忠实直译（纯逻辑钉面，
 * 测试经 @:access 注入 numbericStepper/errorText 等私有件驱动）。
 * PORT-NOTE(navigateToURL)：→ shim.NavigateToURL；
 * PORT-NOTE(qq-outlet)：ExternalInterface.call → QQOutlets.call。
 * PORT-NOTE：`data["cType"] == 6`/`data["cId"] == 1028` 等 AS3 松等
 * → As3.floatOf；data/host 键经 Reflect（scan_dyn_writes 禁令）；
 * `parseFloat` → Std.parseFloat；`int(...)` 截断 → As3.intOf。
 */
@:keep
class ShopSeedWindow extends BaseWindow {
	// ShopSeedWindow.as:45-88
	private var buyTipText:TextField;
	private var sound2:Sound;
	private var sound1:Sound;
	private var confirmButton:LipiButton;
	private var sFeedTxt2:TextField = new TextField();
	private var cropPrice:TextField;
	private var sFeedTxt1:TextField = new TextField();
	private var numbericStepper:NumbericStepper;
	private var vipButton:Sprite;
	private var userMoney:Float = 0;
	private var money:MoneyIcon;
	private var isinit:Bool = false;
	private var _vipBg:Sprite;
	private var _shopSeedForm:Dynamic;
	private var directionText:TextField;
	private var levelText:TextField;
	private var _confirmBuyPop:ConfirmWindow;
	private var errorText:ErrorText;
	private var sc:SoundChannel;
	private var _loadManger:LoadManager;
	private var cLevel:Int = 99;
	private var tipText:TextField;
	private var _isFull:Bool = false;

	// ShopSeedWindow.as:90-98
	public function new() {
		super();
		width = 510;
		height = 420;
		titleIMG = MaterialLib.getInstance().getClass("ShopSeedWindowTitle");
		windowName = "ShopSeedWindow";
		mode = true;
	}

	// ShopSeedWindow.as:100-103
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}

	// ShopSeedWindow.as:105-265（init——MoneyIcon/cropPrice/numbericStepper/
	// directionText/tipText/buyTipText/errorText 装配 + 确认/取消钮 + vip
	// 分支（yellowstatus<1 时 "对不起，您不是VIP用户！"+canNotBuy）+ 限时
	// 特卖 cId 1107-1110 EventRecorder 埋点。装配面依赖素材与 vipBtn 位图，
	// write-tests 掷 stub；vip 非 VIP 文案/分支在注释备录）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc2_:LipiButton = null;
		var _loc3_:MainData = null;
		var _loc4_:Bitmap = null;
		this.isinit = true;
		this.money = new MoneyIcon();
		addChild(this.money);
		this.money.x = 67;
		this.money.y = 155;
		this.cropPrice = new TextField();
		this.cropPrice.selectable = false;
		this.cropPrice.defaultTextFormat = new TextFormat("_sans", 12, 16737792);
		this.cropPrice.text = "";
		this.cropPrice.width = 120;
		this.cropPrice.height = 22;
		addChild(this.cropPrice);
		this.cropPrice.x = 95;
		this.cropPrice.y = 155;
		this.numbericStepper = new NumbericStepper();
		this.numbericStepper.max_num = 99;
		this.numbericStepper.x = 55;
		this.numbericStepper.y = 185;
		this.numbericStepper.addEventListener(UIEvent.TEXT_CHANGE, this.numChange);
		addChild(this.numbericStepper);
		this.directionText = new TextField();
		this.directionText.mouseEnabled = false;
		this.directionText.selectable = false;
		this.directionText.x = 15;
		this.directionText.y = 213;
		this.directionText.width = 180;
		this.directionText.autoSize = TextFieldAutoSize.CENTER;
		this.directionText.defaultTextFormat = new TextFormat("_sans", 12, 8999699);
		this.directionText.text = Language.replaceText("buyNum", {
			"minNum": 1,
			"maxNum": 99
		});
		addChild(this.directionText);
		this.tipText = new TextField();
		this.tipText.width = 460;
		this.tipText.wordWrap = true;
		this.tipText.multiline = true;
		this.tipText.autoSize = TextFieldAutoSize.LEFT;
		this.tipText.x = (this.width - this.tipText.width) / 2;
		this.tipText.selectable = false;
		this.tipText.mouseWheelEnabled = false;
		addChild(this.tipText);
		this.tipText.y = 300;
		this.buyTipText = new TextField();
		this.buyTipText.wordWrap = false;
		this.buyTipText.multiline = false;
		this.buyTipText.autoSize = TextFieldAutoSize.CENTER;
		this.buyTipText.selectable = false;
		this.buyTipText.mouseWheelEnabled = false;
		this.buyTipText.defaultTextFormat = new TextFormat("_sans", 12, 16737792);
		this.buyTipText.x = 15;
		this.buyTipText.y = 235;
		this.buyTipText.width = 180;
		addChild(this.buyTipText);
		this.levelText = new TextField();
		this.levelText.wordWrap = false;
		this.levelText.multiline = false;
		this.levelText.autoSize = TextFieldAutoSize.LEFT;
		this.levelText.selectable = false;
		this.levelText.mouseWheelEnabled = false;
		this.levelText.defaultTextFormat = new TextFormat("_sans", 12, 16737792);
		this.errorText = new ErrorText(false);
		this.errorText.visible = false;
		this.errorText.y = 212;
		addChild(this.errorText);
		var _loc1_:Sprite = this.createDashedLine(16103542, 466, 2, 2, 4);
		addChild(_loc1_);
		_loc1_.x = (this.width - _loc1_.width) / 2;
		_loc1_.y = 290;
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.height = 25;
		this.confirmButton.y = height - 45;
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		_loc2_ = new LipiButton();
		_loc2_.bgAlpha = 0;
		_loc2_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		_loc2_.width = 64;
		_loc2_.height = 25;
		_loc2_.y = height - 45;
		_loc2_.label = "取消";
		_loc2_.textColor = 16777215;
		_loc2_.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(_loc2_);
		if (As3.truthy(Reflect.field(this.data, "isvip"))) {
			this.money.y = 200;
			this.cropPrice.y = 200;
			this.numbericStepper.y = 230;
			this.directionText.y = 255;
			this.errorText.y = 262;
			this.buyTipText.y = 270;
			this._vipBg = new Sprite();
			this._vipBg.x = 10;
			this._vipBg.y = 35;
			addChildAt(this._vipBg, 0);
			this._loadManger = new LoadManager();
			this._loadManger.add(GetCropID.getVipAnimalURL("VipSeedBuyBg.jpg"));
			this._loadManger.addEventListener(LoaderEvent.COMPLETE, this.completeHandler);
			this._loadManger.start();
			_loc3_ = MData.getInstance().mainData;
			this.confirmButton.width = 88;
			this.confirmButton.x = width / 2 - this.confirmButton.width / 2;
			this.confirmButton.label = "确认购买";
			this.vipButton = new Sprite();
			this.vipButton.buttonMode = true;
			this.vipButton.addEventListener(MouseEvent.CLICK, this.vipButtonClick);
			_loc4_ = new Bitmap(_loc3_.vipBtn.bitmapData);
			this.vipButton.addChild(_loc4_);
			addChild(this.vipButton);
			this.vipButton.x = width / 2 - this.confirmButton.width / 2 - this.vipButton.width - 10;
			this.vipButton.y = height - 51;
			_loc2_.x = this.confirmButton.x + this.confirmButton.width + 10;
			if (As3.floatOf(Reflect.field(_loc3_.host, "yellowstatus")) < 1) {
				this.errorText.text = "对不起，您不是VIP用户！";
				this.errorText.x = Math.floor(this.width - this.errorText.width) / 2 - 145;
				this.directionText.visible = false;
				this.buyTipText.visible = false;
				this.canNotBuy();
			}
		} else {
			this.confirmButton.width = 64;
			this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
			this.confirmButton.label = "购买";
			_loc2_.x = width / 2 + 10;
		}
		if (this.isLimitSales()) {
			this.money.visible = false;
			this.cropPrice.autoSize = TextFieldAutoSize.CENTER;
			this.cropPrice.x = 100;
			if (As3.floatOf(Reflect.field(this.data, "cId")) == 1107) {
				EventRecorder.recordSueecssEvent(EventRecorder.LIMIT_SALES_OPEN_1107, 0, null, 1);
			} else if (As3.floatOf(Reflect.field(this.data, "cId")) == 1108) {
				EventRecorder.recordSueecssEvent(EventRecorder.LIMIT_SALES_OPEN_1108, 0, null, 1);
			} else if (As3.floatOf(Reflect.field(this.data, "cId")) == 1109) {
				EventRecorder.recordSueecssEvent(EventRecorder.LIMIT_SALES_OPEN_1109, 0, null, 1);
			} else if (As3.floatOf(Reflect.field(this.data, "cId")) == 1110) {
				EventRecorder.recordSueecssEvent(EventRecorder.LIMIT_SALES_OPEN_1110, 0, null, 1);
			}
		}
		this.setData();
	}

	// ShopSeedWindow.as:267-269
	private function onLoadCompete(param1:Event):Void {}

	// ShopSeedWindow.as:271-285（confirmButtonClick——enable==true 时
	// _isFull?openConfirmPopup:buySomeThing，再 WControl.close(this)）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		if (this.confirmButton.enable == true) {
			if (this._isFull) {
				this.openConfirmPopup();
			} else {
				this.buySomeThing();
			}
			WControl.close(this);
		}
	}

	// ShopSeedWindow.as:287-292
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopSeedWindow.as:294-300（canNotBuy——cropPrice.text="0"、stepper
	// disable(true,2)、get_num=0、confirmButton.enable=false。纯逻辑钉面）
	private function canNotBuy():Void {
		this.cropPrice.text = "0";
		this.numbericStepper.disable(true, 2);
		this.numbericStepper.get_num = 0;
		this.confirmButton.enable = false;
	}

	// ShopSeedWindow.as:302-305
	private function vipButtonClick(param1:MouseEvent = null):Void {
		NavigateToURL.navigateToURL(new URLRequest("tools.php?mod=vip"), "_blank");
	}

	// ShopSeedWindow.as:307-488（setData——ShopSeedForm 素材装配、七夕
	// cId1028/1029 hostId 奇偶门禁（"七夕活动动物随机派送购买资格，您无法
	// 购买当前动物哦！"/"…您可以购买当前动物！"）、中秋 cId1032/1033 末位
	// [1,2,3,4,5]/[6,7,8,9,0] 门禁、time2/time/price/cropName/amount/consum/
	// cycle/productPrice/house/level 文本填充、小贴士与音效图标。素材装配
	// 面 write-tests 掷 stub；七夕/中秋门禁逻辑在注释备录（implement 充真身
	// 时还原）
	// 备录七夕门禁：hostId=int(mainData.getHostId)；cId1029&&hostId%2==1 或
	// cId1028&&hostId%2==0 → 无法购买+enable=false，否则可购买+enable=true。
	// 备录中秋门禁：末位数字 Number(hostId.toString().substr(-1,1))；
	// cId1032 须属 [1,2,3,4,5]、cId1033 须属 [6,7,8,9,0]，否则无法购买）
	private function setData():Void {
		var _loc2_:String = null;
		var _loc8_:String = null;
		var _loc16_:String = null;
		var _loc17_:ErrorText = null;
		var _loc18_:ErrorText = null;
		var _loc19_:Bitmap = null;
		var _loc20_:Sprite = null;
		var _loc21_:Sprite = null;
		var _loc1_:Dynamic = this.data;
		if (_loc1_ == null) {
			return;
		}
		if (this.isinit == false) {
			return;
		}
		if (this._shopSeedForm == null) {
			_loc16_ = "";
			var _sf:Dynamic = MaterialLib.getInstance().getMaterial("ShopSeedForm");
			this._shopSeedForm = _sf;
			// x/y 是 openfl 真属性——Reflect.setField 走动态通道对 getter
			// 属性无效（写不进），必须 cast 后走类型化写（scan_dyn_writes
			// 禁令分流：openfl 真属性 → cast 真类型）
			cast(this._shopSeedForm, DisplayObject).x = 225;
			cast(this._shopSeedForm, DisplayObject).y = 50;
			// `this._shopSeedForm["level"]` 是时间轴具名子件——As3.childOf
			// 取出（Reflect.field 查不到具名子实例，恒 null）；x/y/width
			// 同为 openfl 真属性，cast 后类型化读
			var _lv:Dynamic = As3.childOf(this._shopSeedForm, "level");
			if (_lv != null) {
				this.levelText.x = cast(_lv, DisplayObject).x;
				this.levelText.y = cast(_lv, DisplayObject).y;
				this.levelText.width = cast(_lv, DisplayObject).width;
				cast(this._shopSeedForm, openfl.display.DisplayObjectContainer).removeChild(Std.isOfType(_lv, DisplayObject) ? cast _lv : null);
				cast(this._shopSeedForm, openfl.display.DisplayObjectContainer).addChild(this.levelText);
			}
			addChild(Std.isOfType(_sf, DisplayObject) ? cast _sf : null);
		}
		this.initBuyNumber();
		this.numChange();
		var _loc3_:Int = As3.intOf(As3.floatOf(MData.getInstance().mainData.getHostId));
		if (As3.floatOf(Reflect.field(_loc1_, "cId")) == 1028 || As3.floatOf(Reflect.field(_loc1_, "cId")) == 1029) {
			if (As3.floatOf(Reflect.field(_loc1_, "cId")) == 1029 && _loc3_ % 2 == 1 || As3.floatOf(Reflect.field(_loc1_, "cId")) == 1028 && _loc3_ % 2 == 0) {
				_loc2_ = "七夕活动动物随机派送购买资格，您无法购买当前动物哦！";
				this.confirmButton.enable = false;
			} else {
				_loc2_ = "七夕活动动物随机派送购买资格，您可以购买当前动物！";
				this.confirmButton.enable = true;
			}
			_loc17_ = new ErrorText();
			_loc17_.text = _loc2_;
			_loc17_.y = 340;
			_loc17_.x = this.width / 2 - _loc17_.width / 2;
			addChild(_loc17_);
		}
		var _loc4_:String = "";
		var _loc5_:Array<Dynamic> = [1, 2, 3, 4, 5];
		var _loc6_:Array<Dynamic> = [6, 7, 8, 9, 0];
		var _loc7_:Float = As3.floatOf(Std.string(_loc3_).substr(-1, 1));
		if (As3.floatOf(Reflect.field(_loc1_, "cId")) == 1032 || As3.floatOf(Reflect.field(_loc1_, "cId")) == 1033) {
			if (As3.floatOf(Reflect.field(_loc1_, "cId")) == 1032 && _loc5_.indexOf(As3.intOf(_loc7_)) == -1 || As3.floatOf(Reflect.field(_loc1_, "cId")) == 1033 && _loc6_.indexOf(As3.intOf(_loc7_)) == -1) {
				_loc4_ = "中秋国庆活动动物随机派送购买资格，您无法购买当前动物哦！";
				this.confirmButton.enable = false;
			} else {
				_loc4_ = "中秋国庆活动动物随机派送购买资格，您可以购买当前动物！";
				this.confirmButton.enable = true;
			}
			_loc18_ = new ErrorText();
			_loc18_.text = _loc4_;
			_loc18_.y = 340;
			_loc18_.x = this.width / 2 - _loc18_.width / 2;
			addChild(_loc18_);
		}
		// 时间轴具名子件文本写——ShopSeedForm 素材内 time2/time/price 等
		// TextField（scan_dyn_writes 禁令：As3.childOf 取出后走类型化写）
		cast(As3.childOf(this._shopSeedForm, "time2"), TextField).text = Std.string(As3.floatOf(Reflect.field(_loc1_, "procreation")) / 3600);
		cast(As3.childOf(this._shopSeedForm, "time"), TextField).text = Std.string(As3.floatOf(Reflect.field(_loc1_, "maturingTime")) / 3600);
		var _loc9_:Loader = new Loader();
		if (As3.truthy(Reflect.field(this.data, "isvip"))) {
			_loc8_ = GetCropID.getShopIconUrl(As3.floatOf(Reflect.field(_loc1_, "cId")), false, true);
			_loc9_.x = 50;
			_loc9_.y = 75;
			_loc19_ = new Bitmap(MData.getInstance().mainData.vipIcon.bitmapData);
			addChild(_loc19_);
			_loc19_.x = _loc9_.x;
			_loc19_.y = _loc9_.y;
		} else {
			_loc8_ = GetCropID.getShopIconUrl(As3.floatOf(Reflect.field(_loc1_, "cId")), true);
			_loc9_.x = 20;
			_loc9_.y = 45;
		}
		addChild(_loc9_);
		_loc9_.addEventListener(Event.COMPLETE, this.onLoadCompete);
		_loc9_.load(new URLRequest(_loc8_));
		if (As3.hasProp(_loc1_, "bsprice") && As3.intOf(Reflect.field(_loc1_, "bsprice")) > 0) {
			var _pr:TextField = cast(As3.childOf(this._shopSeedForm, "price"), TextField);
			_pr.width += 120;
			_pr.htmlText = Reflect.field(_loc1_, "bsprice") + "金币" + "<font color = '#895313'>（原价：金币" + Reflect.field(_loc1_, "byproductprice") + "）</font>";
		} else {
			cast(As3.childOf(this._shopSeedForm, "price"), TextField).text = Reflect.field(_loc1_, "byproductprice") + "金币";
		}
		var _cn:TextField = cast(As3.childOf(this._shopSeedForm, "cropName"), TextField);
		_cn.text = Reflect.field(_loc1_, "cName");
		_cn.width = 180;
		cast(As3.childOf(this._shopSeedForm, "amount"), TextField).text = Std.string(As3.intOf(Reflect.field(_loc1_, "output")));
		cast(As3.childOf(this._shopSeedForm, "consum"), TextField).text = Std.string(As3.intOf(Reflect.field(_loc1_, "consum")));
		cast(As3.childOf(this._shopSeedForm, "cycle"), TextField).text = Std.string(As3.intOf(Reflect.field(_loc1_, "cycle")) / 3600);
		if (As3.hasProp(_loc1_, "msprice") && As3.intOf(Reflect.field(_loc1_, "msprice")) > 0) {
			var _pp:TextField = cast(As3.childOf(this._shopSeedForm, "productPrice"), TextField);
			_pp.width += 120;
			_pp.htmlText = Reflect.field(_loc1_, "msprice") + "金币" + "<font color = '#895313'>（原价：金币" + Reflect.field(_loc1_, "productprice") + "）</font>";
		} else {
			cast(As3.childOf(this._shopSeedForm, "productPrice"), TextField).text = As3.intOf(this.getDataPrice(_loc1_)) + "金币";
		}
		if (As3.intOf(Reflect.field(_loc1_, "cType")) == 4) {
			var _pp2:TextField = cast(As3.childOf(this._shopSeedForm, "productPrice"), TextField);
			_pp2.text += "×" + As3.intOf(Reflect.field(_loc1_, "expect")) + "份";
			_pp2.width += 40;
		}
		this.levelText.text = Std.string(Reflect.field(_loc1_, "cLevel"));
		cast(As3.childOf(this._shopSeedForm, "house"), TextField).text = GetCropID.getHouse(Std.string(Reflect.field(_loc1_, "cId")));
		var _loc10_:String = "小贴士：" + GetCropID.getTipInfo(Std.string(Reflect.field(_loc1_, "cId")));
		var _loc11_:TextFormat = new TextFormat();
		_loc11_.leading = 4;
		_loc11_.color = 8999699;
		this.tipText.htmlText = _loc10_;
		this.tipText.setTextFormat(_loc11_);
		this.tipText.addEventListener(TextEvent.LINK, this.linkHandler);
		if (GetCropID.idToSound(Std.string(Reflect.field(_loc1_, "cId"))) == 1) {
			var _s1:Dynamic = MaterialLib.getInstance().getMaterial("SoundIcon");
			_loc20_ = Std.isOfType(_s1, Sprite) ? cast _s1 : null;
			addChild(_loc20_);
			_loc20_.x = 390;
			_loc20_.y = 65;
			_loc20_.buttonMode = true;
			_loc20_.addEventListener(MouseEvent.CLICK, this.onSoundClick);
			_loc20_.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
			_loc20_.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		}
		this.sFeedTxt1.x = 233;
		this.sFeedTxt1.y = 264;
		this.sFeedTxt1.selectable = false;
		this.sFeedTxt1.autoSize = TextFieldAutoSize.LEFT;
		this.sFeedTxt1.defaultTextFormat = new TextFormat("Verdana", 12, 8999699);
		addChild(this.sFeedTxt1);
		if (Reflect.field(_loc1_, "sinfo") != "") {
			this.sFeedTxt1.text = "特别说明：" + Reflect.field(_loc1_, "sinfo");
		} else {
			this.sFeedTxt1.text = "";
		}
		// PORT-NOTE(RegExp)：AS3 /<a href.*?><u>/i 的 match 取首个匹配长度
		// ——EReg 无懒惰量词语义差异在意的是锚文本长度，照抄匹配形态
		var _loc12_:EReg = ~/<a href.*?><u>/i;
		var _loc13_:Int = 0;
		if (_loc12_.match(this.tipText.htmlText)) {
			_loc13_ = _loc12_.matched(0).length;
		}
		var _loc15_:Float = _loc10_.indexOf("    ");
		if (_loc15_ != -1) {
			var _s2:Dynamic = MaterialLib.getInstance().getMaterial("SoundIcon2");
			_loc21_ = Std.isOfType(_s2, Sprite) ? cast _s2 : null;
			addChild(_loc21_);
			_loc21_.x = this.tipText.getCharBoundaries(As3.intOf(_loc15_) - _loc13_).x + 27;
			_loc21_.y = this.tipText.y + 5;
			_loc21_.buttonMode = true;
			_loc21_.addEventListener(MouseEvent.CLICK, this.onSoundClick2);
			_loc21_.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver2);
			_loc21_.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		}
	}

	// ShopSeedWindow.as:490-509（openConfirmPopup——ConfirmWindow 440 宽，
	// content "由于您的窝/棚已经住满，购买的幼仔不会直接放入牧场，而会放入
	// 物品包。是否确定购买？"，confirmFn 闭包调 buySomeThing，WControl.open。
	// 依赖 ConfirmWindow 构造与 WControl——窗类 eval 可构造，忠实直译）
	private function openConfirmPopup():Void {
		var content:String = null;
		var onConfirmDonate:Dynamic = null;
		onConfirmDonate = function():Void {
			buySomeThing();
		};
		if (this._confirmBuyPop == null) {
			this._confirmBuyPop = new ConfirmWindow();
			this._confirmBuyPop.width = 440;
			this._confirmBuyPop.titleIMG = MaterialLib.getInstance().getClass("AlertWindowTitle");
		}
		content = "由于您的窝/棚已经住满，购买的幼仔不会直接放入牧场，而会放入物品包。是否确定购买？";
		this._confirmBuyPop.data = {"text": content};
		this._confirmBuyPop.confirmFn = onConfirmDonate;
		this._confirmBuyPop.confirmEnable = true;
		WControl.open(this._confirmBuyPop);
	}

	// ShopSeedWindow.as:511-514
	private function onRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// ShopSeedWindow.as:516-529。PORT-NOTE(load-swf)：`new Loader()` →
	// shim.LocalSwfLoader（CLAUDE.md 加载链映射：sound/animal/2/ 声道经
	// loader 的 snd2_ 前缀消歧命中本入库资产库，不走 404 网络路径）
	private function onSoundClick2(param1:MouseEvent):Void {
		var _loc2_:String = null;
		var _loc3_:Loader = null;
		if (MaterialLib.getInstance().getClass("Sound_2_" + Reflect.field(this.data, "cId")) == null) {
			_loc2_ = GetCropID.getSwfUrl() + "main/sound/animal/2/s" + Reflect.field(this.data, "cId") + ".swf";
			_loc3_ = new shim.LocalSwfLoader();
			_loc3_.contentLoaderInfo.addEventListener(Event.COMPLETE, this.playSound2);
			_loc3_.load(new URLRequest(_loc2_));
			return;
		}
		this.playSound2();
	}

	// ShopSeedWindow.as:531-548（playSound——COMPLETE 触发时把加载域
	// 并进 MaterialLib；Sound_1_cId 取 Sound 播放，旧声道先停。
	// PORT-NOTE：`param1.currentTarget.applicationDomain`——contentLoaderInfo
	// 属性，Dynamic 通道读；`as Sound` 失配-null → isOfType 门）
	private function playSound(param1:Event = null):Void {
		var _loc2_:String = null;
		if (param1 != null) {
			MaterialLib.getInstance().push(Reflect.field(param1.currentTarget, "applicationDomain"));
		}
		if (this.sound1 == null) {
			_loc2_ = "Sound_1_" + Reflect.field(this.data, "cId");
			var _m:Dynamic = MaterialLib.getInstance().getMaterial(_loc2_);
			this.sound1 = Std.isOfType(_m, Sound) ? cast _m : null;
		}
		if (this.sc != null) {
			this.sc.stop();
		}
		this.sc = this.sound1.play();
	}

	// ShopSeedWindow.as:550-721（initBuyNumber——limitSales 早退 get_num=1；
	// errorText 空且等级不足 → "对不起，您的等级不足。"+canNotBuy；
	// userMoney=parseFloat(host.money)、price=parseFloat(data.price)<=0→
	// canNotBuy；loc5=min(MAX_SEEDS,floor(userMoney/price))；窝/棚余位
	// loc6=loc7-animal1/animal2（house2==0→0）；loc5>=1&&loc6>=1 分支
	// get_num/max_num/buyTipText/directionText；loc5<1→"您的金币不足"
	// +canNotBuy；loc6<1→窝/棚 未开启/已住满四文案 + _isFull=true，
	// 否则 _isFull=false。纯逻辑钉面（驱动需注入 stepper/errorText 假件）。
	// PORT-NOTE：`parseFloat` → Std.parseFloat（返回 Null<Float>，null 时
	// AS3 为 NaN——测试只喂数值串）；`_loc2_["house2"] == 0`/`animal1` 减法
	// AS3 数值化 → As3.floatOf；`Math.floor(this.width - this.errorText.width)/2`
	// 照抄原式（原版 floor 只作用 width 差、除法在外——运算符优先级原样保留））
	private function initBuyNumber():Void {
		var _loc7_:Int = 0;
		var _loc1_:MainData = MData.getInstance().mainData;
		var _loc2_:Dynamic = _loc1_.host;
		var _loc3_:Int = As3.intOf(_loc1_.expToGrade(As3.intOf(Reflect.field(_loc2_, "exp"))));
		if (this.isLimitSales()) {
			this.numbericStepper.get_num = 1;
			return;
		}
		if (this.errorText.text == "") {
			if (_loc3_ < As3.intOf(Reflect.field(this.data, "cLevel"))) {
				this.errorText.text = "对不起，您的等级不足。";
				this.errorText.visible = true;
				this.errorText.x = Math.floor(this.width - this.errorText.width) / 2 - 145;
				this.directionText.visible = false;
				this.canNotBuy();
				return;
			}
		}
		this.userMoney = As3.floatOf(Reflect.field(_loc2_, "money"));
		var _loc4_:Float = As3.floatOf(Reflect.field(this.data, "price"));
		if (_loc4_ <= 0) {
			this.canNotBuy();
			return;
		}
		var _loc5_:Int = Std.int(Math.min(MainData.MAX_SEEDS, Math.floor(this.userMoney / _loc4_)));
		var _loc6_:Int = 0;
		if (GetCropID.getHouse(Std.string(Reflect.field(this.data, "cId"))) == "窝") {
			_loc7_ = As3.intOf(_loc1_.getAnimalNum(As3.floatOf(Reflect.field(_loc2_, "house1")), "窝"));
			_loc6_ = Std.int(_loc7_ - As3.floatOf(Reflect.field(_loc2_, "animal1")));
		} else if (As3.floatOf(Reflect.field(_loc2_, "house2")) == 0) {
			_loc6_ = 0;
		} else {
			_loc7_ = As3.intOf(_loc1_.getAnimalNum(As3.floatOf(Reflect.field(_loc2_, "house2")), "棚"));
			_loc6_ = Std.int(_loc7_ - As3.floatOf(Reflect.field(_loc2_, "animal2")));
		}
		if (this.errorText.text == "") {
			if (_loc5_ >= 1 && _loc6_ >= 1) {
				if (_loc5_ < _loc6_) {
					this.numbericStepper.get_num = _loc5_;
					this.numbericStepper.max_num = _loc5_;
					this.buyTipText.text = "当前金币最多可买" + _loc5_ + "只";
					this.buyTipText.visible = true;
					if (_loc5_ == 1) {
						this.directionText.visible = false;
						this.buyTipText.y = this.directionText.y;
					} else {
						this.directionText.visible = true;
						this.directionText.text = Language.replaceText("buyNum", {
							"minNum": 1,
							"maxNum": _loc5_
						});
						if (As3.truthy(Reflect.field(this.data, "isvip"))) {
							this.buyTipText.y = 270;
						} else {
							this.buyTipText.y = 235;
						}
					}
				} else {
					this.numbericStepper.get_num = _loc6_;
					this.numbericStepper.max_num = _loc6_;
					if (_loc6_ == 1) {
						this.directionText.visible = false;
						this.buyTipText.y = this.directionText.y;
					} else {
						this.directionText.text = Language.replaceText("buyNum", {
							"minNum": 1,
							"maxNum": _loc6_
						});
						this.directionText.visible = true;
						if (As3.truthy(Reflect.field(this.data, "isvip"))) {
							this.buyTipText.y = 270;
						} else {
							this.buyTipText.y = 235;
						}
					}
					if (GetCropID.getHouse(Std.string(Reflect.field(this.data, "cId"))) == "窝") {
						this.buyTipText.text = "当前窝最多可住" + _loc6_ + "只";
					} else {
						this.buyTipText.text = "当前棚最多可住" + _loc6_ + "只";
					}
					this.buyTipText.visible = true;
				}
				this.confirmButton.enable = true;
				if (As3.floatOf(this.numbericStepper.get_num) > 1) {
					this.numbericStepper.disable(true, 1);
					this.numbericStepper.disable(false, 0);
				} else if (As3.floatOf(this.numbericStepper.get_num) == 1) {
					this.numbericStepper.disable(true, 0);
					this.numbericStepper.disable(true, 1);
				} else {
					this.numbericStepper.disable(true, 0);
					this.numbericStepper.disable(false, 1);
				}
			} else {
				this.directionText.visible = false;
				this.buyTipText.visible = false;
				if (_loc5_ < 1) {
					this.errorText.text = "您的金币不足";
					this.errorText.x = Math.floor(this.width - this.errorText.width) / 2 - 145;
					this.canNotBuy();
					return;
				}
				if (_loc6_ < 1) {
					if (GetCropID.getHouse(Std.string(Reflect.field(this.data, "cId"))) == "窝") {
						if (_loc7_ == 0) {
							this.errorText.text = "您的窝未开启";
						} else {
							this.errorText.text = "您的窝已住满";
						}
					} else if (_loc7_ == 0) {
						this.errorText.text = "您的棚未开启";
					} else {
						this.errorText.text = "您的棚已住满";
					}
					this.errorText.x = Math.floor(this.width - this.errorText.width) / 2 - 157;
					this._isFull = true;
				} else {
					this._isFull = false;
				}
			}
		}
	}

	// ShopSeedWindow.as:723-726
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// ShopSeedWindow.as:728-731
	private function onRollOver2(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "播放英文读音");
	}

	// ShopSeedWindow.as:733-740（getDataPrice——WeekendSaleHelper.avaliable
	// 时走 getProductPrice(param1,param2,0)，否则 param1[param2]。纯逻辑钉面）
	private function getDataPrice(param1:Dynamic, param2:String = "productprice"):Float {
		if (WeekendSaleHelper.avaliable) {
			return WeekendSaleHelper.getProductPrice(param1, param2, 0);
		}
		return As3.floatOf(Reflect.field(param1, param2));
	}

	// ShopSeedWindow.as:742-746
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// ShopSeedWindow.as:748-761（numChange——limitSales：VIP价
	// int(0.8*qdprice)*num+"元宝" + 原价 qdprice*num+"元宝"；normal：
	// "<b>"+price*num+"</b>"。纯逻辑钉面。
	// PORT-NOTE：`int(0.8*_loc2_)` 先截断再乘 get_num——顺序照抄）
	private function numChange(param1:UIEvent = null):Void {
		var _loc2_:Int = 0;
		if (this.isLimitSales()) {
			_loc2_ = As3.intOf(Reflect.field(this.data, "qdprice"));
			this.cropPrice.htmlText = "<font color='#895313'>VIP价</font><b>" + As3.intOf(0.8 * _loc2_) * As3.intOf(this.numbericStepper.get_num) + "元宝</b> <font color='#895313'>原价</font><b>" + _loc2_ * As3.intOf(this.numbericStepper.get_num) + "元宝</b>";
		} else {
			_loc2_ = As3.intOf(Reflect.field(this.data, "price"));
			this.cropPrice.htmlText = "<b>" + Std.string(_loc2_ * As3.intOf(this.numbericStepper.get_num)) + "</b>";
		}
	}

	// ShopSeedWindow.as:763-769
	private function completeHandler(param1:LoaderEvent):Void {
		if (param1.type == LoaderEvent.COMPLETE) {
			var _d:Dynamic = param1.item.data;
			this._vipBg.addChild(Std.isOfType(_d, Bitmap) ? cast _d : null);
		}
	}

	// ShopSeedWindow.as:771-778（isLimitSales——cType 存在且==6。纯逻辑钉面）
	private function isLimitSales():Bool {
		if (As3.truthy(Reflect.field(this.data, "cType")) && As3.floatOf(Reflect.field(this.data, "cType")) == 6) {
			return true;
		}
		return false;
	}

	// ShopSeedWindow.as:780-797（同 playSound，键 Sound_2_cId）
	private function playSound2(param1:Event = null):Void {
		var _loc2_:String = null;
		if (param1 != null) {
			MaterialLib.getInstance().push(Reflect.field(param1.currentTarget, "applicationDomain"));
		}
		if (this.sound2 == null) {
			_loc2_ = "Sound_2_" + Reflect.field(this.data, "cId");
			var _m:Dynamic = MaterialLib.getInstance().getMaterial(_loc2_);
			this.sound2 = Std.isOfType(_m, Sound) ? cast _m : null;
		}
		if (this.sc != null) {
			this.sc.stop();
		}
		this.sc = this.sound2.play();
	}

	// ShopSeedWindow.as:799-802
	private function onRollOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "播放动物声音");
	}

	// ShopSeedWindow.as:804-817。PORT-NOTE(load-swf)：`new Loader()` →
	// shim.LocalSwfLoader（同 onSoundClick2；sound/animal/1/ 声道经 snd1_
	// 前缀消歧）
	private function onSoundClick(param1:MouseEvent):Void {
		var _loc2_:String = null;
		var _loc3_:Loader = null;
		if (MaterialLib.getInstance().getClass("Sound_1_" + Reflect.field(this.data, "cId")) == null) {
			_loc2_ = GetCropID.getSwfUrl() + "main/sound/animal/1/s" + Reflect.field(this.data, "cId") + ".swf";
			_loc3_ = new shim.LocalSwfLoader();
			_loc3_.contentLoaderInfo.addEventListener(Event.COMPLETE, this.playSound);
			_loc3_.load(new URLRequest(_loc2_));
			return;
		}
		this.playSound();
	}

	// ShopSeedWindow.as:819-833（createDashedLine——纯几何绘制，忠实直译）
	private function createDashedLine(param1:Float, param2:Float, param3:Float, param4:Float, param5:Float):Sprite {
		var _loc6_:Sprite = new Sprite();
		var _loc7_:Float = 0;
		var _loc8_:Float = Math.floor(param2 / (param4 + param5));
		var _loc9_:Float = 0;
		while (_loc9_ < _loc8_) {
			_loc6_.graphics.lineStyle(param3, param1, 1);
			_loc6_.graphics.moveTo(_loc9_ * (param4 + param5), 0);
			_loc6_.graphics.lineTo(_loc9_ * (param4 + param5) + param4, 0);
			_loc9_++;
		}
		return _loc6_;
	}

	// ShopSeedWindow.as:835-849（buySomeThing——limitSales：
	// LimitSaleCommand.getCommand().verifyPrice(270000+cId+"-"+get_num+"-"+cName,
	// String(1))；否则 mainCommand.buySeed(cId, get_num, _isFull)。纯逻辑钉面。
	// PORT-NOTE：`270000 + data["cId"]` 是数值加（cId 数值化后再字符串拼接）
	// → As3.floatOf；`String(1)` → "1"）
	private function buySomeThing():Void {
		var _loc1_:LimitSaleCommand = null;
		var _loc2_:String = null;
		if (this.isLimitSales()) {
			_loc1_ = LimitSaleCommand.getCommand();
			_loc2_ = (270000 + As3.floatOf(Reflect.field(this.data, "cId"))) + "-" + this.numbericStepper.get_num + "-" + Reflect.field(this.data, "cName");
			_loc1_.verifyPrice(_loc2_, "1");
		} else {
			Command.getInstance().mainCommand.buySeed(As3.intOf(Reflect.field(this.data, "cId")), As3.intOf(this.numbericStepper.get_num), this._isFull);
		}
	}
}
