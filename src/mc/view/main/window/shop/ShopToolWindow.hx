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
		if (As3.floatOf(Reflect.field(data, "price")) != 0) {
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
			if (As3.floatOf(Reflect.field(data, "tId")) == 1
				&& this.cb.selected
				&& param1 + As3.floatOf(Reflect.field(_loc2_.host, "animalFood")) > MainData.MAX_FOOD) {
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
			if (this.userFB < As3.floatOf(Reflect.field(data, "FBPrice")) * param1) {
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
		if (As3.floatOf(Reflect.field(data, "price")) != 0) {
			_loc2_ = As3.intOf(As3.floatOf(Reflect.field(data, "price")) * this.numbericStepper.get_num);
		} else {
			_loc2_ = As3.intOf(As3.floatOf(Reflect.field(data, "FBPrice")) * this.numbericStepper.get_num);
			if (this.diamondPriceText != null) {
				this.diamondPriceText.htmlText = "" + As3.floatOf(Reflect.field(data, "YFBPrice")) * this.numbericStepper.get_num + "</b></font> 元宝 (节省 <font size=\"11\" color=\"#FF6600\"><b>" + (As3.floatOf(Reflect.field(data, "FBPrice")) * this.numbericStepper.get_num - As3.floatOf(Reflect.field(data, "YFBPrice")) * this.numbericStepper.get_num) + "</b></font> 元宝)";
			}
		}
		this.priceText.htmlText = "金币价：<font color='#FF6600'><b>" + Std.string(_loc2_) + "</b></font> 金币";
		this.halfMoneyText.htmlText = "<font color='#895313'>特惠价：VIP </font><font color='#FF6600'><b>" + _loc2_ / 2 + "</b></font><font color='#895313'> 金币 (节省 </font><font color='#FF6600'><b>" + _loc2_ / 2 + "</b></font><font color='#895313'> 金币)</font>";
		this.overflow(this.numbericStepper.get_num);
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
			if (As3.floatOf(Reflect.field(data, "price")) == 0) {
				_loc3_ = true;
			}
			if (As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) >= 1) {
				Command.getInstance().mainCommand.buyTool(As3.intOf(Reflect.field(data, "tId")), this.numbericStepper.get_num,
					As3.intOf(Reflect.field(data, "type")), _loc3_, Reflect.field(data, "tName"), As3.intOf(Reflect.field(data, "YFBPrice")),
					this.cb.selected);
			} else {
				Command.getInstance().mainCommand.buyTool(As3.intOf(Reflect.field(data, "tId")), this.numbericStepper.get_num,
					As3.intOf(Reflect.field(data, "type")), _loc3_, Reflect.field(data, "tName"), As3.intOf(Reflect.field(data, "FBPrice")),
					this.cb.selected);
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
		throw new openfl.errors.Error("not implemented");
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
		this.overflow(this.numbericStepper.get_num);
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
		throw new openfl.errors.Error("not implemented");
	}
}
