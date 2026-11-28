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
		throw new openfl.errors.Error("not implemented");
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
		throw new openfl.errors.Error("not implemented");
	}

	// ShopSeedWindow.as:490-509（openConfirmPopup——ConfirmWindow 440 宽，
	// content "由于您的窝/棚已经住满，购买的幼仔不会直接放入牧场，而会放入
	// 物品包。是否确定购买？"，confirmFn 闭包调 buySomeThing，WControl.open。
	// 依赖 ConfirmWindow 构造与 WControl——窗类 eval 可构造，忠实直译）
	private function openConfirmPopup():Void {
		var content:String;
		var onConfirmDonate:Void->Void = null;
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

	// ShopSeedWindow.as:516-529（onSoundClick2——音效 swf 加载/播放，非纯
	// 逻辑面，write-tests 掷 stub）
	private function onSoundClick2(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopSeedWindow.as:531-548
	private function playSound(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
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
		var _loc3_:Int = As3.intOf(_loc1_.expToGrade(As3.intOf(As3.floatOf(Reflect.field(_loc2_, "exp")))));
		if (this.isLimitSales()) {
			this.numbericStepper.get_num = 1;
			return;
		}
		if (this.errorText.text == "") {
			if (_loc3_ < As3.intOf(Reflect.field(data, "cLevel"))) {
				this.errorText.text = "对不起，您的等级不足。";
				this.errorText.visible = true;
				this.errorText.x = Math.floor(this.width - this.errorText.width) / 2 - 145;
				this.directionText.visible = false;
				this.canNotBuy();
				return;
			}
		}
		this.userMoney = Std.parseFloat(Std.string(Reflect.field(_loc2_, "money")));
		var _loc4_:Float = Std.parseFloat(Std.string(Reflect.field(data, "price")));
		if (_loc4_ <= 0) {
			this.canNotBuy();
			return;
		}
		var _loc5_:Int = As3.intOf(Math.min(MainData.MAX_SEEDS, Math.floor(this.userMoney / _loc4_)));
		var _loc6_:Int = 0;
		if (GetCropID.getHouse(Std.string(Reflect.field(data, "cId"))) == "窝") {
			_loc7_ = As3.intOf(_loc1_.getAnimalNum(As3.floatOf(Reflect.field(_loc2_, "house1")), "窝"));
			_loc6_ = _loc7_ - As3.intOf(Reflect.field(_loc2_, "animal1"));
		} else if (As3.floatOf(Reflect.field(_loc2_, "house2")) == 0) {
			_loc6_ = 0;
		} else {
			_loc7_ = As3.intOf(_loc1_.getAnimalNum(As3.floatOf(Reflect.field(_loc2_, "house2")), "棚"));
			_loc6_ = _loc7_ - As3.intOf(Reflect.field(_loc2_, "animal2"));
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
						if (As3.truthy(Reflect.field(data, "isvip"))) {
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
						if (As3.truthy(Reflect.field(data, "isvip"))) {
							this.buyTipText.y = 270;
						} else {
							this.buyTipText.y = 235;
						}
					}
					if (GetCropID.getHouse(Std.string(Reflect.field(data, "cId"))) == "窝") {
						this.buyTipText.text = "当前窝最多可住" + _loc6_ + "只";
					} else {
						this.buyTipText.text = "当前棚最多可住" + _loc6_ + "只";
					}
					this.buyTipText.visible = true;
				}
				this.confirmButton.enable = true;
				if (this.numbericStepper.get_num > 1) {
					this.numbericStepper.disable(true, 1);
					this.numbericStepper.disable(false, 0);
				} else if (this.numbericStepper.get_num == 1) {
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
					if (GetCropID.getHouse(Std.string(Reflect.field(data, "cId"))) == "窝") {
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
			_loc2_ = As3.intOf(Reflect.field(data, "qdprice"));
			this.cropPrice.htmlText = "<font color='#895313'>VIP价</font><b>" + As3.intOf(0.8 * _loc2_) * this.numbericStepper.get_num + "元宝</b> <font color='#895313'>原价</font><b>" + _loc2_ * this.numbericStepper.get_num + "元宝</b>";
		} else {
			_loc2_ = As3.intOf(Reflect.field(data, "price"));
			this.cropPrice.htmlText = "<b>" + Std.string(_loc2_ * this.numbericStepper.get_num) + "</b>";
		}
	}

	// ShopSeedWindow.as:763-769
	private function completeHandler(param1:LoaderEvent):Void {
		if (param1.type == LoaderEvent.COMPLETE) {
			this._vipBg.addChild(cast(param1.item.data, Bitmap));
		}
	}

	// ShopSeedWindow.as:771-778（isLimitSales——cType 存在且==6。纯逻辑钉面）
	private function isLimitSales():Bool {
		if (As3.truthy(Reflect.field(data, "cType")) && As3.floatOf(Reflect.field(data, "cType")) == 6) {
			return true;
		}
		return false;
	}

	// ShopSeedWindow.as:780-797
	private function playSound2(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopSeedWindow.as:799-802
	private function onRollOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "播放动物声音");
	}

	// ShopSeedWindow.as:804-817
	private function onSoundClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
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
			_loc2_ = (270000 + As3.intOf(Reflect.field(data, "cId"))) + "-" + this.numbericStepper.get_num + "-" + Reflect.field(data, "cName");
			_loc1_.verifyPrice(_loc2_, "1");
		} else {
			Command.getInstance().mainCommand.buySeed(As3.intOf(Reflect.field(data, "cId")), this.numbericStepper.get_num, this._isFull);
		}
	}
}
