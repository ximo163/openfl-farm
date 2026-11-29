package mc.view.farm.research;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.Language;
import mc.view.common.MoneyIcon;
import mc.view.farm.GetCropID;
import mc.view.main.windowControl.WControl;
import mc.view.main.window.shop.ErrorText;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Loader;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;
import shim.NavigateToURL;
import shim.QQOutlets;

/**
 * mc.view.farm.Research.ResearchAnimalWin —— ResearchAnimalWin.as 逐句
 * 对应（issue #91 implement 充真身）。科研动物详情/买入窗 419 loc：
 * ResearchMsgForm 素材装配 + 可买数推算（等级闸、金币限 × 窝/棚空位限
 * 双闸）+ 小贴士 html。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchAnimalWin.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 * PORT-NOTE(navigateToURL/ExternalInterface)：vipButtonClick 的
 * navigateToURL → shim.NavigateToURL、linkHandler 的
 * `ExternalInterface.call("window.open",...)` → shim.QQOutlets（openfl
 * 支持不完整/独立部署无宿主不发送——ShopSeedWindow/ResearchModel 同款
 * 先例）。
 * PORT-NOTE(动态键/具名子件)：data/host 动态对象键读经 Reflect.field；
 * `_shopSeedForm.time2`/`.price` 等是素材剪辑时间轴具名子件——
 * As3.childOf 取出 cast 类型化读写（scan_dyn_writes 禁令）；`_shopSeedForm`
 * 自身的 x/y 是 openfl 真属性——cast(…, DisplayObject) 类型化写
 * （ShopSeedWindow.hx 同款先例）。
 * PORT-NOTE(eval 退化·ResearchMsgForm 素材链，SellCubSureWin 同款先例）：
 * getMaterial("ResearchMsgForm") 在 eval 无注册域恒 null——素材装配与
 * 具名子件文本写原文无守卫（生产素材恒在），NPE 与原版素材缺失行为
 * 一致，但 eval 是**平台**缺位非素材缺位。#if eval 包 try/catch 退化，
 * 非 eval 目标逐字直调行为不变；initBuyNumber 是纯逻辑（不触素材），
 * 保持原文位置在素材装配之后、try 之外——eval 上照常到达（测试钉面
 * 即可买数推算）。
 */
@:keep
class ResearchAnimalWin extends BaseWindow {
	// ResearchAnimalWin.as:30-48（私有件声明逐字——_shopSeedForm 原文
	// Object 型照翻 Dynamic；cLevel 99/userMoney 0 初值照抄）
	private var buyTipText:TextField;
	private var _shopSeedForm:Dynamic;
	private var directionText:TextField;
	private var levelText:TextField;
	private var confirmButton:LipiButton;
	private var errorText:ErrorText;
	private var cropPrice:TextField;
	private var cLevel:Int = 99;
	private var tipText:TextField;
	private var userMoney:Float = 0;

	// ResearchAnimalWin.as:50-59（ctor——宽 510 高 420 titleIMG
	// ShopSeedWindowTitle windowName "ResearchAnimalWin" 模态 + init()）
	public function new() {
		super();
		width = 510;
		height = 420;
		titleIMG = MaterialLib.getInstance().getClass("ShopSeedWindowTitle");
		windowName = "ResearchAnimalWin";
		mode = true;
		this.init();
	}

	// ResearchAnimalWin.as:61-67（confirmButtonClick——enable==true 门内
	// WControl.close）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		if (this.confirmButton.enable == true) {
			WControl.close(this);
		}
	}

	// ResearchAnimalWin.as:69-153（init 覆写——MoneyIcon x67 y155 +
	// cropPrice TextFormat("_sans",11,16737792,true) "300" x95 y155 +
	// directionText x15 y213 autoSize CENTER TextFormat("_sans",12,8999699)
	// buyNum 1~99 + errorText ErrorText(false) 隐 y212 + tipText 宽 460
	// y300 + buyTipText x15 y235 + levelText + 虚线 16103542/466/2/2/4
	// y290 + confirmButton ButtonOrange 64×25 "确定" + cancel ButtonBlue
	// "取消" + setData()。视觉参数逐字照抄）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc3_:LipiButton = null;
		var _loc1_:MoneyIcon = new MoneyIcon();
		this.cropPrice = new TextField();
		this.cropPrice.selectable = false;
		this.cropPrice.defaultTextFormat = new TextFormat("_sans", 11, 16737792, true);
		this.cropPrice.text = "300";
		this.cropPrice.width = 100;
		this.cropPrice.height = 22;
		_loc1_.x = 67;
		_loc1_.y = 155;
		this.cropPrice.x = 95;
		this.cropPrice.y = 155;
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
		this.errorText = new ErrorText(false);
		this.errorText.visible = false;
		this.errorText.y = 212;
		addChild(this.errorText);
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
		this.levelText = new TextField();
		this.levelText.wordWrap = false;
		this.levelText.multiline = false;
		this.levelText.autoSize = TextFieldAutoSize.LEFT;
		this.levelText.selectable = false;
		this.levelText.mouseWheelEnabled = false;
		this.levelText.defaultTextFormat = new TextFormat("_sans", 12, 16737792);
		var _loc2_:Sprite = this.createDashedLine(16103542, 466, 2, 2, 4);
		addChild(_loc2_);
		_loc2_.x = (this.width - _loc2_.width) / 2;
		_loc2_.y = 290;
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 45;
		this.confirmButton.label = "确定";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		_loc3_ = new LipiButton();
		_loc3_.bgAlpha = 0;
		_loc3_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		_loc3_.width = 64;
		_loc3_.height = 25;
		_loc3_.x = width / 2 + 10;
		_loc3_.y = height - 45;
		_loc3_.label = "取消";
		_loc3_.textColor = 16777215;
		_loc3_.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(_loc3_);
		this.setData();
	}

	// ResearchAnimalWin.as:155-159（data 覆写——super 写入 + setData()）
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// ResearchAnimalWin.as:161-166（cancelButtonClick——WindowEvent.CLOSE
	// window=this 经 ViewControl 派发）
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ResearchAnimalWin.as:168-171（vipButtonClick——navigateToURL
	// tools.php?mod=vip _blank；shim 见类头 PORT-NOTE）
	private function vipButtonClick(param1:MouseEvent = null):Void {
		NavigateToURL.navigateToURL(new URLRequest("tools.php?mod=vip"), "_blank");
	}

	// ResearchAnimalWin.as:173-176（canNotBuy——cropPrice 归零示不可买；
	// 全文唯一写入面，原文没有任何代码把 confirmButton.enable 置 false）
	private function canNotBuy():Void {
		this.cropPrice.text = "0";
	}

	// ResearchAnimalWin.as:178-192（createDashedLine——floor(param2/
	// (param4+param5)) 段 lineStyle(param3,param1,1) 逐段 moveTo/lineTo）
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

	// ResearchAnimalWin.as:194-293（setData——ResearchMsgForm 素材装配
	// x225 y30、level 具名子件换 levelText、time2/time/price/cropName/
	// amount/consum/cycle/productPrice/house/researchTime/researchPrice
	// 文本填充、bsprice/msprice 打折 html、小贴士 TextFormat leading 4
	// color 8999699 + LINK 监听。视觉参数逐字照抄；eval 退化分段见类头
	// PORT-NOTE）
	private function setData():Void {
		var _loc2_:String = null;
		var _loc3_:Loader = null;
		var _loc9_:String = null;
		var _loc1_:Dynamic = data;
		if (_loc1_ == null) {
			return;
		}
		if (this._shopSeedForm == null) {
			#if eval
			try {
				#end
				_loc9_ = "";
				this._shopSeedForm = MaterialLib.getInstance().getMaterial("ResearchMsgForm");
				cast(this._shopSeedForm, DisplayObject).x = 225;
				cast(this._shopSeedForm, DisplayObject).y = 30;
				var _lv:Dynamic = As3.childOf(this._shopSeedForm, "level");
				if (_lv != null) {
					this.levelText.x = cast(_lv, DisplayObject).x;
					this.levelText.y = cast(_lv, DisplayObject).y;
					this.levelText.width = cast(_lv, DisplayObject).width;
					cast(this._shopSeedForm, DisplayObjectContainer).removeChild(Std.isOfType(_lv, DisplayObject) ? cast _lv : null);
					cast(this._shopSeedForm, DisplayObjectContainer).addChild(this.levelText);
				}
				addChild(Std.isOfType(this._shopSeedForm, DisplayObject) ? cast this._shopSeedForm : null);
				#if eval
			} catch (e:Dynamic) {}
			#end
		}
		this.initBuyNumber();
		#if eval
		try {
			#end
			cast(As3.childOf(this._shopSeedForm, "time2"), TextField).text = Std.string(As3.floatOf(Reflect.field(_loc1_, "procreation")) / 3600);
			cast(As3.childOf(this._shopSeedForm, "time"), TextField).text = Std.string(As3.floatOf(Reflect.field(_loc1_, "maturingTime")) / 3600);
			_loc2_ = GetCropID.getShopIconUrl(As3.floatOf(Reflect.field(_loc1_, "cId")), true);
			_loc3_ = new Loader();
			_loc3_.load(new URLRequest(_loc2_));
			addChild(_loc3_);
			_loc3_.x = 20;
			_loc3_.y = 100;
			if (As3.hasProp(_loc1_, "bsprice") && As3.intOf(Reflect.field(_loc1_, "bsprice")) > 0) {
				var _pr:TextField = cast(As3.childOf(this._shopSeedForm, "price"), TextField);
				_pr.width += 120;
				if (As3.truthy(Reflect.field(_loc1_, "iscoinexp")) && Reflect.field(_loc1_, "iscoinexp") == 1) {
					_pr.htmlText = Reflect.field(_loc1_, "bsprice") + "经验" + "<font color = \'#895313\'>（原价：经验" + Reflect.field(_loc1_, "byproductprice") + "）</font>";
				} else {
					_pr.htmlText = Reflect.field(_loc1_, "bsprice") + "金币" + "<font color = \'#895313\'>（原价：金币" + Reflect.field(_loc1_, "byproductprice") + "）</font>";
				}
			} else if (As3.truthy(Reflect.field(_loc1_, "iscoinexp")) && Reflect.field(_loc1_, "iscoinexp") == 1) {
				cast(As3.childOf(this._shopSeedForm, "price"), TextField).text = Reflect.field(_loc1_, "byproductprice") + "经验";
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
				_pp.htmlText = Reflect.field(_loc1_, "msprice") + "金币" + "<font color = \'#895313\'>（原价：金币" + Reflect.field(_loc1_, "productprice") + "）</font>";
			} else {
				cast(As3.childOf(this._shopSeedForm, "productPrice"), TextField).text = As3.intOf(Reflect.field(_loc1_, "productprice")) + "金币";
			}
			if (As3.intOf(Reflect.field(_loc1_, "cType")) == 4) {
				var _pp2:TextField = cast(As3.childOf(this._shopSeedForm, "productPrice"), TextField);
				_pp2.text += "×" + As3.intOf(Reflect.field(_loc1_, "expect")) + "份";
				_pp2.width += 40;
			}
			this.levelText.text = Std.string(Reflect.field(_loc1_, "cLevel"));
			cast(As3.childOf(this._shopSeedForm, "house"), TextField).text = GetCropID.getHouse(Std.string(Reflect.field(_loc1_, "cId")));
			cast(As3.childOf(this._shopSeedForm, "researchTime"), TextField).text = As3.floatOf(Reflect.field(_loc1_, "researchtime")) / 60 / 60 + "小时";
			if (As3.truthy(Reflect.field(_loc1_, "iscoinexp")) && (Reflect.field(_loc1_, "iscoinexp") == 1 || Reflect.field(_loc1_, "iscoinexp") == 2)) {
				cast(As3.childOf(this._shopSeedForm, "researchPrice"), TextField).text = Reflect.field(_loc1_, "researchcost") + "元宝";
			} else {
				cast(As3.childOf(this._shopSeedForm, "researchPrice"), TextField).text = Reflect.field(_loc1_, "researchcost") + "金币";
			}
			var _loc4_:String = "小贴士：" + GetCropID.getTipInfo(Std.string(Reflect.field(_loc1_, "cId")));
			var _loc5_:TextFormat = new TextFormat();
			_loc5_.leading = 4;
			_loc5_.color = 8999699;
			this.tipText.htmlText = _loc4_;
			this.tipText.setTextFormat(_loc5_);
			this.tipText.addEventListener(TextEvent.LINK, this.linkHandler);
			// ResearchAnimalWin.as:286-292（`<a href.*?><u>` 匹配——_loc7_
			// 赋后未用是原文死代码照抄；AS3 String.match(正则) 返匹配数组/
			// null，只用 [0].length——EReg.match+matched(0) 等价通道）
			var _loc6_:EReg = ~/<a href.*?><u>/i;
			var _loc7_:Int = 0;
			if (_loc6_.match(this.tipText.htmlText)) {
				_loc7_ = _loc6_.matched(0).length;
			}
			#if eval
		} catch (e:Dynamic) {}
		#end
	}

	// ResearchAnimalWin.as:295-298（linkHandler——ExternalInterface window.
	// open 出口 → QQOutlets，见类头 PORT-NOTE）
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}

	// ResearchAnimalWin.as:300-303（keyEnter 覆写——confirmButtonClick()
	// 直通）
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// ResearchAnimalWin.as:305-417（initBuyNumber——可买数推算：
	// errorText.text=="" 双闸结构（:310 等级闸外闸、:345 文案闸内闸）；
	// expToGrade(host.exp)<cLevel → "对不起，您的等级不足。"+canNotBuy
	// 早退；price=parseInt(data.price)<=0 → canNotBuy 静默早退；
	// _loc5_=floor(userMoney/price) 金币限、_loc6_ 窝/棚空位限
	// （窝 getAnimalNum(house1,"窝")-animal1、house2==0 → 0、否则
	// getAnimalNum(house2,"棚")-animal2）；_loc5_>=1&&_loc6_>=1 三分支
	// （金币限<槽位限 "当前金币最多可买"+n+"只"、槽位独只、槽位文案）
	// + confirmButton.enable=true（:396 全文唯一写 true 位）；_loc5_<1
	// → "您的金币不足"；_loc6_<1 → canNotBuy 静默无文案——两分支不对称
	// 照抄）
	private function initBuyNumber():Void {
		// PORT-NOTE(初值回填)：LipiUIComponent `_width = 100` 字段初始化器
		// 与 ctor `width = 510`（:53）在 createEmptyInstance 真空实例上
		// 双双跳过——eval 上 _width 为 null，下方 :363 等
		// `this.width - this.errorText.width` 算术抛 Invalid operation
		// （null - n）。生产路径 ctor 必写 510，懒回填生产等价物（Animal
		// ._posArray/ResearchWin addNum 同款先例）；Dynamic 读经 null 判
		// ——cpp 上 Float 不可 null 比、0.0 初值本就不崩无需回填。
		var _wprobe:Dynamic = this.width;
		if (_wprobe == null) {
			this.width = 510;
		}
		// PORT-NOTE(类型化属性通道)：原文 `_loc1_:Object`/`_loc2_:Object`
		// （:307-308）——AS3 Object 动态接收者读 `.host` 照常走属性 getter；
		// Haxe Dynamic 接收者读经反射，eval 上私有 get_host 不在实例字段表
		// 返 null（探针实测）——落 MainData 类型化读位是语义等价通道
		// （ShopSeedWindow.hx:552 同款先例）；`.expToGrade`/`.getAnimalNum`
		// 同理走类型化调用。
		var _loc1_:MainData = MData.getInstance().mainData;
		var _loc2_:Dynamic = _loc1_.host;
		var _loc3_:Int = As3.intOf(_loc1_.expToGrade(As3.intOf(Reflect.field(_loc2_, "exp"))));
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
		this.userMoney = As3.parseInt(Reflect.field(_loc2_, "money"));
		var _loc4_:Int = As3.intOf(As3.parseInt(Reflect.field(data, "price")));
		if (_loc4_ <= 0) {
			this.canNotBuy();
			return;
		}
		var _loc5_:Int = Math.floor(this.userMoney / _loc4_);
		var _loc6_:Int = 0;
		if (GetCropID.getHouse(Std.string(Reflect.field(data, "cId"))) == "窝") {
			_loc6_ = As3.intOf(_loc1_.getAnimalNum(As3.floatOf(Reflect.field(_loc2_, "house1")), "窝"));
			_loc6_ = As3.intSub(_loc6_, Reflect.field(_loc2_, "animal1"));
		} else if (Reflect.field(_loc2_, "house2") == 0) {
			_loc6_ = 0;
		} else {
			_loc6_ = As3.intOf(_loc1_.getAnimalNum(As3.floatOf(Reflect.field(_loc2_, "house2")), "棚"));
			_loc6_ = As3.intSub(_loc6_, Reflect.field(_loc2_, "animal2"));
		}
		if (this.errorText.text == "") {
			if (_loc5_ >= 1 && _loc6_ >= 1) {
				if (_loc5_ < _loc6_) {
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
				} else if (_loc6_ == 1) {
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
				this.confirmButton.enable = true;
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
					this.errorText.x = Math.floor(this.width - this.errorText.width) / 2 - 157;
					this.canNotBuy();
					return;
				}
			}
		}
	}
}
