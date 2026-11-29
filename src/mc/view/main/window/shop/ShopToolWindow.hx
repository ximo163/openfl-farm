package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import com.qzone.qui.controls.CheckBox;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.Version;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.Language;
import mc.view.common.MaterialProxyBig;
import mc.view.common.MoneyIcon;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.window.shop.ShopToolWindow —— ShopToolWindow.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。食物购买窗（445x328，
 * windowName "ShopToolWindow"）：getRealPrice 黄钻半价（param1/2 int 截断），
 * overflow 按金币/元宝余量与牧草上限（MAX_FOOD）门禁 confirmButton/
 * errorText，numChange 合成金币价/特惠价文本，confirmButtonClick 按
 * yellowstatus 分派 buyTool(tId,num,type,price==0,tName,YFBPrice|FBPrice,
 * cb.selected)。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopToolWindow.as。
 *
 * write-tests stub：init/setData 依赖素材 ShopToolForm/Gaojia/cbSkin 与
 * MaterialProxyBig（eval 不可跑）掷 stub；getRealPrice/overflow/numChange/
 * confirmButtonClick/createDashedLine 为忠实直译（纯逻辑钉面，测试经
 * @:access 注入私有件驱动）。
 * PORT-NOTE(qq-outlet)：ExternalInterface.call → QQOutlets.call。
 * PORT-NOTE：`data["price"] != 0`/`data["tId"] == 1`/`yellowstatus >= 1`
 * 等 AS3 松等 → As3.floatOf；data/host 键经 Reflect（scan_dyn_writes
 * 禁令）；`param1 / 2` 赋 int 是 AS3 int 截断 → As3.intOf；`Math.min` 返回
 * Number 赋 int 同。
 */
@:keep
class ShopToolWindow extends BaseWindow {
	// ShopToolWindow.as:34-64
	private var materialProxy:MaterialProxyBig;
	private var realPrice:Int;
	private var directionText:TextField;
	private var confirmButton:LipiButton;
	private var halfMoneyText:TextField;
	private var errorText:ErrorText;
	private var priceText:TextField;
	private var userFB:Int = 10000;
	private var diamondMoneyIcon:MoneyIcon;
	private var cb:CheckBox = new CheckBox();
	private var tipText:TextField;
	private var diamondPriceText:TextField;
	private var QpTip:TextField;
	private var numbericStepper:NumbericStepper;
	private var _shopToolForm:Dynamic;
	private var userMoney:Float = 500000;

	// ShopToolWindow.as:66-74
	public function new() {
		super();
		width = 445;
		height = 328;
		titleIMG = MaterialLib.getInstance().getClass("BuyFoodTitle");
		windowName = "ShopToolWindow";
		mode = true;
	}

	// ShopToolWindow.as:76-79
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// ShopToolWindow.as:81-164（overflow——price!=0：userMoney<realPrice*
	// param1→禁+"对不起，您的金币不足。"否则放+清；tId==1&&cb.selected&&
	// param1+host.animalFood>MAX_FOOD→禁+loc3==0?"饲料丰足，无需添加。":
	// "牧场最多需要添加"+loc3+"棵牧草"。price==0&&(userFB>0||SNS!=QQ)：
	// userFB<FBPrice*param1→禁+"您的元宝不足。"否则放+清。纯逻辑钉面。
	// PORT-NOTE：`param1 + host["animalFood"] > MAX_FOOD`——animalFood 数值化
	// → As3.floatOf；MAX_FOOD 是 Float 静态位）
	private function overflow(param1:Int):Void {
		var _loc2_:MainData = null;
		var _loc3_:Float = Math.NaN;
		if (As3.floatOf(Reflect.field(this.data, "price")) != 0) {
			_loc2_ = MData.getInstance().mainData;
			if (this.userMoney < this.realPrice * param1) {
				if (this.confirmButton != null) {
					this.confirmButton.enable = false;
				}
				if (this.errorText != null) {
					this.errorText.text = "对不起，您的金币不足。";
					this.errorText.x = Math.floor((this.width - this.errorText.width) / 2);
					this.errorText.visible = true;
					return;
				}
			} else {
				if (this.confirmButton != null) {
					this.confirmButton.enable = true;
				}
				if (this.errorText != null) {
					this.errorText.text = "";
					this.errorText.visible = false;
				}
			}
			if (As3.floatOf(Reflect.field(this.data, "tId")) == 1 && this.cb.selected && param1 + As3.floatOf(Reflect.field(_loc2_.host, "animalFood")) > MainData.MAX_FOOD) {
				if (this.confirmButton != null) {
					this.confirmButton.enable = false;
				}
				if (this.errorText != null) {
					_loc3_ = MainData.MAX_FOOD - As3.floatOf(Reflect.field(_loc2_.host, "animalFood"));
					if (_loc3_ == 0) {
						this.errorText.text = "饲料丰足，无需添加。";
					} else {
						this.errorText.text = "牧场最多需要添加" + Std.string(_loc3_) + "棵牧草";
					}
					this.errorText.x = Math.floor((this.width - this.errorText.width) / 2);
					this.errorText.visible = true;
				}
			}
		} else if (this.userFB > 0 || Version.SNS != Version.QQ) {
			if (this.userFB < As3.floatOf(Reflect.field(this.data, "FBPrice")) * param1) {
				if (this.confirmButton != null) {
					this.confirmButton.enable = false;
				}
				if (this.errorText != null) {
					this.errorText.text = "您的元宝不足。";
					this.errorText.x = Math.floor((this.width - this.errorText.width) / 2);
					this.errorText.visible = true;
				}
			} else {
				if (this.confirmButton != null) {
					this.confirmButton.enable = true;
				}
				if (this.errorText != null) {
					this.errorText.text = "";
					this.errorText.visible = false;
				}
			}
		}
	}

	// ShopToolWindow.as:166-184（numChange——price!=0→loc2=price*num 否则
	// FBPrice*num + diamondPriceText YFB 节省行；priceText "金币价：…金币"；
	// halfMoneyText "特惠价：VIP …/2 金币 (节省 …/2 金币)"；overflow(num)。
	// 纯逻辑钉面。
	// PORT-NOTE：`_loc2_ / 2` 是 Int 除法——AS3 int/int 得 Number（不截断），
	// Haxe Int/Int 得 Float 同语义，照抄；`data["YFBPrice"] * get_num` 数值化
	// 乘法 → As3.floatOf）
	private function numChange(param1:UIEvent = null):Void {
		var _loc2_:Int = 0;
		if (As3.floatOf(Reflect.field(this.data, "price")) != 0) {
			_loc2_ = As3.intOf(As3.floatOf(Reflect.field(this.data, "price")) * As3.floatOf(this.numbericStepper.get_num));
		} else {
			_loc2_ = As3.intOf(As3.floatOf(Reflect.field(this.data, "FBPrice")) * As3.floatOf(this.numbericStepper.get_num));
			if (this.diamondPriceText != null) {
				this.diamondPriceText.htmlText = "" + As3.floatOf(Reflect.field(this.data, "YFBPrice")) * As3.floatOf(this.numbericStepper.get_num) + "</b></font> 元宝 (节省 <font size=\"11\" color=\"#FF6600\"><b>" + (As3.floatOf(Reflect.field(this.data, "FBPrice")) * As3.floatOf(this.numbericStepper.get_num) - As3.floatOf(Reflect.field(this.data, "YFBPrice")) * As3.floatOf(this.numbericStepper.get_num)) + "</b></font> 元宝)";
			}
		}
		this.priceText.htmlText = "金币价：<font color='#FF6600'><b>" + Std.string(_loc2_) + "</b></font> 金币";
		this.halfMoneyText.htmlText = "<font color='#895313'>特惠价：VIP </font><font color='#FF6600'><b>" + _loc2_ / 2 + "</b></font><font color='#895313'> 金币 (节省 </font><font color='#FF6600'><b>" + _loc2_ / 2 + "</b></font><font color='#895313'> 金币)</font>";
		this.overflow(As3.intOf(this.numbericStepper.get_num));
	}

	// ShopToolWindow.as:186-191
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopToolWindow.as:193-218（confirmButtonClick——enable==true：
	// loc3=(price==0)；yellowstatus>=1→buyTool(tId,num,type,loc3,tName,
	// YFBPrice,cb.selected) 否则 FBPrice；再派 CLOSE。派单参数纯逻辑钉面）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:Bool = false;
		var _loc4_:WindowEvent = null;
		if (this.confirmButton.enable == true) {
			_loc2_ = MData.getInstance().mainData.host;
			_loc3_ = false;
			if (As3.floatOf(Reflect.field(this.data, "price")) == 0) {
				_loc3_ = true;
			}
			if (As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) >= 1) {
				Command.getInstance().mainCommand.buyTool(As3.intOf(Reflect.field(this.data, "tId")), As3.intOf(this.numbericStepper.get_num), As3.intOf(Reflect.field(this.data, "type")), _loc3_, Reflect.field(this.data, "tName"), As3.intOf(Reflect.field(this.data, "YFBPrice")), this.cb.selected);
			} else {
				Command.getInstance().mainCommand.buyTool(As3.intOf(Reflect.field(this.data, "tId")), As3.intOf(this.numbericStepper.get_num), As3.intOf(Reflect.field(this.data, "type")), _loc3_, Reflect.field(this.data, "tName"), As3.intOf(Reflect.field(this.data, "FBPrice")), this.cb.selected);
			}
			_loc4_ = new WindowEvent(WindowEvent.CLOSE);
			_loc4_.window = this;
			ViewControl.getInstance().dispatchEvent(_loc4_);
		}
	}

	// ShopToolWindow.as:220-224
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// ShopToolWindow.as:226-344（init——MaterialProxyBig/priceText/
	// halfMoneyText/diamondPriceText/虚线/Gaojia/cb 复选框「全部放入饲料机」/
	// numbericStepper(max MAX_FOOD)/ShopToolForm/errorText/directionText/
	// 确定取消钮/tipText 装配。素材装配面 write-tests 掷 stub）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var line:Sprite = null;
		var gaojia:MovieClip = null;
		var cancelButton:LipiButton = null;
		this.materialProxy = new MaterialProxyBig();
		this.materialProxy.x = 30;
		this.materialProxy.y = 50;
		addChild(this.materialProxy);
		this.priceText = new TextField();
		this.priceText.selectable = false;
		this.priceText.defaultTextFormat = new TextFormat("Verdana", 12, 8999699);
		this.priceText.width = 155;
		this.priceText.height = 22;
		this.priceText.x = 160;
		this.priceText.y = 83;
		addChild(this.priceText);
		this.halfMoneyText = new TextField();
		this.halfMoneyText.selectable = false;
		this.halfMoneyText.defaultTextFormat = new TextFormat("Verdana", 12);
		this.halfMoneyText.autoSize = TextFieldAutoSize.LEFT;
		this.halfMoneyText.x = 160;
		this.halfMoneyText.y = 105;
		addChild(this.halfMoneyText);
		this.diamondPriceText = new TextField();
		this.diamondPriceText.x = 155;
		this.diamondPriceText.y = 98;
		this.diamondPriceText.selectable = false;
		this.diamondPriceText.defaultTextFormat = new TextFormat("Verdana", 12, 3355443, false, null, null, null, null, TextFormatAlign.LEFT);
		this.diamondPriceText.styleSheet = LocalData.YD_SHEET;
		this.diamondPriceText.text = "";
		this.diamondPriceText.width = 220;
		this.diamondPriceText.height = 22;
		this.diamondPriceText.visible = false;
		addChild(this.diamondPriceText);
		line = this.createDashedLine(16103542, 396, 2, 2, 4);
		addChild(line);
		line.x = (this.width - line.width) / 2;
		line.y = 210;
		var _gj:Dynamic = MaterialLib.getInstance().getMaterial("Gaojia");
		gaojia = Std.isOfType(_gj, MovieClip) ? cast _gj : null;
		addChild(gaojia);
		gaojia.x = 372;
		gaojia.y = 32;
		this.cb.defaultSkin = MaterialLib.getInstance().getClass("cbSkin");
		this.cb.selectedSkin = MaterialLib.getInstance().getClass("cbSkin2");
		this.cb.addEventListener(Event.CHANGE, this.cbChange);
		this.cb.textDefaultFormat.color = 8999699;
		this.cb.textDefaultFormat.bold = true;
		this.cb.x = 20;
		this.cb.y = 260;
		this.cb.text = "全部放入饲料机";
		addChild(this.cb);
		this.cb.selected = true;
		this.cb.useHandCursor = true;
		this.numbericStepper = new NumbericStepper();
		this.numbericStepper.max_num = Std.int(MainData.MAX_FOOD);
		this.numbericStepper.x = 40;
		this.numbericStepper.y = 160;
		this.numbericStepper.addEventListener(UIEvent.TEXT_CHANGE, this.numChange);
		addChild(this.numbericStepper);
		var _sf:Dynamic = MaterialLib.getInstance().getMaterial("ShopToolForm");
		this._shopToolForm = _sf;
		// x/y 是 openfl 真属性——cast 后类型化写（同 ShopSeedWindow 分流）
		cast(this._shopToolForm, openfl.display.DisplayObject).x = 156;
		cast(this._shopToolForm, openfl.display.DisplayObject).y = 60;
		addChild(Std.isOfType(_sf, Sprite) ? cast _sf : null);
		this.errorText = new ErrorText();
		this.errorText.visible = false;
		this.errorText.y = 254;
		addChild(this.errorText);
		this.directionText = new TextField();
		this.directionText.selectable = false;
		this.directionText.x = 30;
		this.directionText.y = 185;
		this.directionText.width = 150;
		this.directionText.height = 50;
		this.directionText.defaultTextFormat = new TextFormat("Verdana", 12, 8999699);
		this.directionText.text = Language.replaceText("buyNum", {
			"minNum": 1,
			"maxNum": MainData.MAX_FOOD
		});
		this.directionText.multiline = true;
		addChild(this.directionText);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 40;
		this.confirmButton.label = "确定";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		cancelButton = new LipiButton();
		cancelButton.bgAlpha = 0;
		cancelButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		cancelButton.width = 64;
		cancelButton.height = 25;
		cancelButton.x = width / 2 + 10;
		cancelButton.y = height - 40;
		cancelButton.label = "取消";
		cancelButton.textColor = 16777215;
		cancelButton.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(cancelButton);
		this.tipText = new TextField();
		this.tipText.width = 394;
		this.tipText.wordWrap = true;
		this.tipText.multiline = true;
		this.tipText.autoSize = TextFieldAutoSize.LEFT;
		this.tipText.x = (this.width - this.tipText.width) / 2;
		this.tipText.selectable = false;
		this.tipText.mouseWheelEnabled = false;
		addChild(this.tipText);
		this.tipText.y = 216;
		this.tipText.addEventListener(TextEvent.LINK, this.linkHandler);
		this.setData();
	}

	// ShopToolWindow.as:346-360（createDashedLine——纯几何绘制，忠实直译）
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

	// ShopToolWindow.as:362-371（getRealPrice——yellowstatus 存在且>=1→
	// param1/2 int 截断，否则原值。纯逻辑钉面。
	// PORT-NOTE：`param1 / 2` 赋 int——AS3 int 除法截断（5/2=2）→ As3.intOf）
	private function getRealPrice(param1:Int):Int {
		var _loc2_:Int = param1;
		var _loc3_:MainData = MData.getInstance().mainData;
		if (Reflect.field(_loc3_.host, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc3_.host, "yellowstatus")) >= 1) {
			_loc2_ = As3.intOf(param1 / 2);
		}
		return _loc2_;
	}

	// ShopToolWindow.as:373-376
	private function cbChange(param1:Event):Void {
		this.overflow(As3.intOf(this.numbericStepper.get_num));
	}

	// ShopToolWindow.as:378-381
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", "tools.php?mod=vip");
	}

	// ShopToolWindow.as:383-461（setData——directionText buyNum minNum 1
	// maxNum MAX_FOOD；tipText "VIP半价买牧草，每天罐头送不停！"；priceText/
	// halfMoneyText 首刷；materialProxy.setContent("2525",tId)；userMoney/
	// realPrice=getRealPrice(price)/userFB；overflow(1)；toolName/depict/
	// consume 文本；get_num=min(MAX_FOOD-animalFood, userMoney/realPrice)
	// floor 1。素材装配面 write-tests 掷 stub；get_num 计算式在注释备录）
	private function setData():Void {
		var _loc2_:TextFormat = null;
		var _loc3_:Float = Math.NaN;
		var _loc4_:Int = 0;
		var _loc5_:Float = Math.NaN;
		if (this.data == null) {
			return;
		}
		if (this.directionText != null) {
			this.directionText.text = Language.replaceText("buyNum", {
				"minNum": 1,
				"maxNum": MainData.MAX_FOOD
			});
		}
		if (this.tipText != null) {
			_loc2_ = new TextFormat();
			_loc2_.leading = 4;
			_loc2_.color = 16737792;
			this.tipText.htmlText = "VIP半价买牧草，每天罐头送不停！";
			this.tipText.setTextFormat(_loc2_);
		}
		if (this.priceText != null) {
			if (As3.floatOf(Reflect.field(this.data, "price")) != 0) {
				this.priceText.defaultTextFormat = new TextFormat("Verdana", 12, 8999699);
				this.priceText.htmlText = "金币价：<font color='#FF6600'><b>" + Reflect.field(this.data, "price") + "</b></font> 金币";
				this.halfMoneyText.htmlText = "<font color='#895313'>特惠价：VIP </font><font color='#FF6600'><b>" + As3.floatOf(Reflect.field(this.data, "price")) / 2 + "</b></font><font color='#895313'> 金币 (节省 </font><font color='#FF6600'><b>" + As3.floatOf(Reflect.field(this.data, "price")) / 2 + "</b></font><font color='#895313'> 金币)</font>";
				if (this.diamondPriceText != null) {
					this.diamondPriceText.visible = false;
				}
			} else {
				this.priceText.defaultTextFormat = new TextFormat("Verdana", 11, 16737792, true);
				this.priceText.text = Std.string(Reflect.field(this.data, "FBPrice"));
				if (this.diamondPriceText != null) {
					this.diamondPriceText.visible = true;
					this.diamondPriceText.htmlText = "" + As3.floatOf(Reflect.field(this.data, "YFBPrice")) * As3.floatOf(this.numbericStepper.get_num) + "</b></font> 元宝 (节省 <font size=\"11\" color=\"#FF6600\"><b>" + (As3.floatOf(Reflect.field(this.data, "FBPrice")) * As3.floatOf(this.numbericStepper.get_num) - As3.floatOf(Reflect.field(this.data, "YFBPrice")) * As3.floatOf(this.numbericStepper.get_num)) + "</b></font> 元宝)";
				}
			}
		}
		if (this.materialProxy != null) {
			this.materialProxy.setContent("2525", As3.intOf(Reflect.field(this.data, "tId")));
		}
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		this.userMoney = As3.floatOf(Reflect.field(_loc1_, "money"));
		this.realPrice = this.getRealPrice(As3.intOf(Reflect.field(this.data, "price")));
		this.userFB = As3.intOf(Reflect.field(_loc1_, "FB"));
		this.overflow(1);
		if (this._shopToolForm != null) {
			var _tn:TextField = cast(As3.childOf(this._shopToolForm, "toolName"), TextField);
			_tn.defaultTextFormat = new TextFormat("Verdana", 26, 3381555, true);
			_tn.text = Reflect.field(this.data, "tName");
			_tn.y -= 20;
			cast(As3.childOf(this._shopToolForm, "depict"), TextField).htmlText = Reflect.field(this.data, "depict");
			cast(As3.childOf(this._shopToolForm, "consume"), TextField).htmlText = Reflect.field(this.data, "consume");
			_loc3_ = MainData.MAX_FOOD - As3.floatOf(Reflect.field(_loc1_, "animalFood"));
			_loc4_ = As3.intOf(Math.min(_loc3_, this.userMoney / this.realPrice));
			this.numbericStepper.get_num = _loc4_;
			if (As3.floatOf(this.numbericStepper.get_num) < 1) {
				this.numbericStepper.get_num = 1;
			}
		}
		if (this.priceText != null) {
			_loc5_ = As3.floatOf(Reflect.field(this.data, "price")) * As3.floatOf(this.numbericStepper.get_num);
			this.priceText.htmlText = "金币价：<font color='#FF6600'><b>" + Std.string(_loc5_) + "</b></font> 金币";
			this.halfMoneyText.htmlText = "<font color='#895313'>特惠价：VIP </font><font color='#FF6600'><b>" + _loc5_ / 2 + "</b></font><font color='#895313'> 金币 (节省 </font><font color='#FF6600'><b>" + _loc5_ / 2 + "</b></font><font color='#895313'> 金币)</font>";
		}
	}
}
