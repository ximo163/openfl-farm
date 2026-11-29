package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiListChild;
import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.INI;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.MaterialLoaderProxy;
import mc.view.common.MoneyIcon;
import mc.view.farm.GetCropID;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.Bitmap;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.filters.GlowFilter;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.shop.CropItem —— CropItem.as 逐句对应（issue #89
 * write-tests 签名面 stub）。幼仔条目瓦件：setShopMode 按 data.isvip==1 /
 * cType==6 三态（vipAnimal/limitSales/normal）定 houseLoc/leveltxtLoca/
 * isGetVipPic/isSWF 四参数；set data 重装素材并按模式铺价格/限时信息。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/CropItem.as。
 *
 * write-tests stub：setShopMode 忠实直译（纯逻辑钉面：三态四参数表）；
 * set data 涉及素材/位图装配——模式分发前的素材重置段保留直译，模式分支
 * 内大量显示装配对 eval 不可跑，但价格文本合成（limitSales 的
 * int(0.8*qdprice) 元宝+原价、normal 金币价）为忠实直译。
 * PORT-NOTE：`data["isvip"] == 1`/`data["cType"] == 6` AS3 松等 → As3.floatOf；
 * data 键经 Reflect（scan_dyn_writes 禁令）。
 */
@:keep
class CropItem extends LipiListChild {
	// CropItem.as:27-33
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// CropItem.as:35-55
	private var _material:MaterialLoaderProxy;
	private var houseLoc:Point = new Point(46, 46);
	private var isGetVipPic:Bool;
	private var _shopMode:String;
	private var house:MovieClip;
	private var vipIconClass:Class<Dynamic> = CropItem_vipIconClass;
	private var LimitIconClass:Class<Dynamic> = CropItem_LimitIconClass;
	private var leveltxt:TextField;
	private var leveltxtLoca:Point = new Point(1, 44);
	private var CautionIconClass:Class<Dynamic> = CropItem_CautionIconClass;
	private var isSWF:Bool;

	// CropItem.as:57-68
	public function new() {
		super();
		this.buttonMode = true;
		this.useHandCursor = true;
		this._material = new MaterialLoaderProxy();
		addChild(this._material);
		this._material.addEventListener(MouseEvent.CLICK, this.onClick);
		this._material.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		this._material.addEventListener(MouseEvent.ROLL_OUT, this.onOut);
	}

	// CropItem.as:70-75
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = Reflect.field(data, "cName") + "\n动物价值：" + Reflect.field(data, "productprice");
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// CropItem.as:77-84
	private function confirmButtonClick(param1:MouseEvent):Void {
		WindowClassLib.register("ShopSeedWindow", ShopSeedWindow);
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.windowName = "ShopSeedWindow";
		_loc2_.windowArgument = data;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// CropItem.as:86-282（set data——先 super + setShopMode，再清多余子件、
	// material.setContent("1",cId,...,isGetVipPic,false,false,isSWF)，按
	// GetCropID.getHouse 取 HouseIcon1/2 置于 houseLoc，leveltxt 写
	// "<font color='#048020'>cLevel级</font>"（hostLevel<cLevel 时灰色
	// '#666666'），活动动物加 ActivityIcon。模式分支：
	// vipAnimal——vipIcon 位图 + 名/描述居中html；
	// limitSales——limitIcon/cautionIcon、"还剩 <b>deadline</b> 天下架"、
	// 名/desc 居中html、黄钻图标 + "<b>int(0.8*qdprice)元宝</b> 原价qdprice元宝"、
	// 64x25「购买」钮；
	// normal——Verdana 11 294176 价格文本 + 金币图标 (-5,65)。
	// PORT-NOTE：`value.deadline`/`value["qdprice"]` 混合访问——AS3 匿名对象
	// 点/键等价，Haxe 全走 Reflect；`int(0.8*value["qdprice"])` AS3 int 截断
	// → As3.intOf；`GetCropID.getHouse/getActivity` 形参 String——cId 数值化
	// 拼接照原版 `+` 语义（String 拼接）；
	// `_xml.animals.animal.(@id == value["cId"]).@desc` E4X 手译：
	// INI animals 下 animal 子节点按 @id 串比对取 @desc）
	override public function set_data(param1:Dynamic):Dynamic {
		var hostLevel:Int = 0;
		var host:Dynamic = null;
		var child:DisplayObject = null;
		var activityIcon:MovieClip = null;
		var mainData:MainData = null;
		var _sp:Sprite = null;
		var vipTxt:TextField = null;
		var _xml:Xml = null;
		var desc:String = null;
		var vipIcon:Bitmap = null;
		var _sp1:Sprite = null;
		var limitIcon:Bitmap = null;
		var cautionIcon:Bitmap = null;
		var limitTxt:TextField = null;
		var vipTxt1:TextField = null;
		var yellowIcon:Bitmap = null;
		var priceText1:TextField = null;
		var buyButton:LipiButton = null;
		var priceText:TextField = null;
		var goldIcon:MoneyIcon = null;
		var value:Dynamic = param1;
		super.set_data(value);
		this.setShopMode();
		while (this.numChildren > 1) {
			child = this.getChildAt(numChildren - 1);
			if (child == this._material) {
				addChildAt(this._material, 0);
			} else {
				removeChildAt(numChildren - 1);
			}
		}
		if (this._material.numChildren > 1) {
			child = cast(this._material.getChildAt(1), DisplayObject);
			if (Std.isOfType(child, Loader)) {
				cast(child, Loader).unload();
			}
			this._material.removeChild(child);
		}
		this._material.setContent("1", As3.intOf(Reflect.field(value, "cId")), null, this.isGetVipPic, false, false, this.isSWF);
		var _matHouse:Dynamic = null;
		if (GetCropID.getHouse(Std.string(Reflect.field(value, "cId"))) == "窝") {
			_matHouse = MaterialLib.getInstance().getMaterial("HouseIcon1");
		} else {
			_matHouse = MaterialLib.getInstance().getMaterial("HouseIcon2");
		}
		this.house = Std.isOfType(_matHouse, MovieClip) ? cast _matHouse : null;
		addChild(this.house);
		this.house.x = this.houseLoc.x;
		this.house.y = this.houseLoc.y;
		this.leveltxt = new TextField();
		this.leveltxt.autoSize = TextFieldAutoSize.LEFT;
		this.leveltxt.htmlText = "<font color='#048020'>" + Reflect.field(value, "cLevel") + "级</font>";
		this.leveltxt.selectable = false;
		this.leveltxt.mouseEnabled = false;
		addChild(this.leveltxt);
		this.leveltxt.x = this.leveltxtLoca.x;
		this.leveltxt.y = this.leveltxtLoca.y;
		this.leveltxt.filters = [new GlowFilter(16777215, 1, 2, 2, 10, 1, false, false)];
		host = MData.getInstance().mainData.host;
		hostLevel = MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(host, "exp")));
		if (hostLevel < As3.floatOf(Reflect.field(value, "cLevel"))) {
			this.leveltxt.htmlText = "<font color='#666666'>" + Reflect.field(value, "cLevel") + "级</font>";
		}
		if (GetCropID.getActivity(Std.string(Reflect.field(value, "cId")))) {
			var _matAct:Dynamic = MaterialLib.getInstance().getMaterial("ActivityIcon");
			activityIcon = Std.isOfType(_matAct, MovieClip) ? cast _matAct : null;
			addChild(activityIcon);
			activityIcon.x = this.houseLoc.x - 10;
			activityIcon.y = 0;
		}
		if (this._shopMode == "vipAnimal") {
			mainData = MData.getInstance().mainData;
			if (mainData.vipIcon != null) {
				vipIcon = new Bitmap(mainData.vipIcon.bitmapData);
				addChild(vipIcon);
			}
			_sp = new Sprite();
			_sp.graphics.beginFill(0, 0);
			_sp.graphics.drawRect(0, 0, 50, 70);
			_sp.graphics.endFill();
			_sp.y = this.leveltxt.y + this.leveltxt.height;
			addChild(_sp);
			vipTxt = new TextField();
			addChild(vipTxt);
			vipTxt.y = this.leveltxt.y + this.leveltxt.height;
			vipTxt.x = -5;
			vipTxt.multiline = true;
			vipTxt.wordWrap = true;
			vipTxt.width = 140;
			vipTxt.mouseEnabled = false;
			vipTxt.selectable = false;
			vipTxt.autoSize = TextFieldAutoSize.CENTER;
			_xml = INI.getInstance().data;
			desc = "";
			// E4X `_xml.animals.animal.(@id == cId).@desc != null` 手译——
			// 命中元素的 desc 属性缺失（null）时保持 ""（GetCropID.animalEl
			// 同款查询通道；getAnimalInfo 返回命中元素，无命中为 null）
			var _ai:Xml = cast GetCropID.getAnimalInfo(Std.string(Reflect.field(value, "cId")));
			if (_ai != null && _ai.get("desc") != null) {
				desc = _ai.get("desc");
			}
			vipTxt.htmlText = "<p align='center'><font color='#AB834F' size='14' align='center'><B>" + Reflect.field(value, "cName") + "</B></font></p><p align='center'><font color='#CBB142' size='12' align='center'><b>" + desc + "</b></font></p>";
			vipTxt.filters = [new GlowFilter(16777215, 1, 2, 2, 10, 1, false, false)];
		} else if (this._shopMode == "limitSales") {
			_sp1 = new Sprite();
			_sp1.graphics.beginFill(0, 0);
			_sp1.graphics.drawRect(0, 0, 50, 20);
			_sp1.graphics.endFill();
			_sp1.y = 225;
			addChild(_sp1);
			limitIcon = cast Type.createInstance(this.LimitIconClass, []);
			addChild(limitIcon);
			cautionIcon = cast Type.createInstance(this.CautionIconClass, []);
			addChild(cautionIcon);
			cautionIcon.y = 120;
			limitTxt = new TextField();
			addChild(limitTxt);
			limitTxt.x = 22;
			limitTxt.y = 120;
			limitTxt.width = 94;
			limitTxt.mouseEnabled = false;
			limitTxt.htmlText = "<font color='#CC3300'>还剩 <b>" + Reflect.field(value, "deadline") + "</b> 天下架</font>";
			vipTxt1 = new TextField();
			addChild(vipTxt1);
			vipTxt1.x = -4;
			vipTxt1.y = 140;
			vipTxt1.multiline = true;
			vipTxt1.wordWrap = true;
			vipTxt1.width = 126;
			vipTxt1.mouseEnabled = false;
			vipTxt1.selectable = false;
			vipTxt1.autoSize = TextFieldAutoSize.CENTER;
			vipTxt1.htmlText = "<p align='center'><font color='#895313' size='14' align='center'><b>" + Reflect.field(value, "cName") + "</b></font></p><p align='center'><font color='#F39800' size='12' align='center'>" + Reflect.field(value, "desc") + "</font></p>";
			vipTxt1.filters = [new GlowFilter(16777215, 1, 2, 2, 10, 1, false, false)];
			yellowIcon = cast Type.createInstance(this.vipIconClass, []);
			addChild(yellowIcon);
			yellowIcon.x = -4;
			yellowIcon.y = 178;
			priceText1 = new TextField();
			addChild(priceText1);
			priceText1.selectable = false;
			priceText1.width = 130;
			priceText1.height = 23;
			priceText1.x = 12;
			priceText1.y = 174;
			priceText1.htmlText = "<font color='#FF6600' size='14'><b>" + As3.intOf(0.8 * As3.floatOf(Reflect.field(value, "qdprice"))) + "元宝</b></font><font color='#895313' size='12'> 原价" + Reflect.field(value, "qdprice") + "元宝</font>";
			priceText1.autoSize = TextFieldAutoSize.LEFT;
			buyButton = new LipiButton();
			buyButton.bgAlpha = 0;
			buyButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
			buyButton.width = 64;
			buyButton.height = 25;
			buyButton.x = 24;
			buyButton.y = 200;
			buyButton.label = "购买";
			buyButton.textColor = 16777215;
			buyButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
			addChild(buyButton);
		} else {
			priceText = new TextField();
			priceText.defaultTextFormat = new TextFormat("Verdana", 11, 294176, true, null, null, null, null, TextFormatAlign.LEFT);
			priceText.selectable = false;
			priceText.width = 45;
			priceText.height = 23;
			addChild(priceText);
			// price 服务端 JSON 数值——显式 Std.string（同 ToolItem/TinItem）
			priceText.text = Std.string(Reflect.field(value, "price"));
			priceText.x = 27;
			priceText.y = 65;
			goldIcon = new MoneyIcon();
			addChild(goldIcon);
			goldIcon.x = -5;
			goldIcon.y = 65;
		}
		return param1;
	}

	// CropItem.as:284-290
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// CropItem.as:292-297
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// CropItem.as:299-338（setShopMode——isvip==1→vipAnimal；否则 cType==6→
	// limitSales；否则 normal。vipAnimal：houseLoc(105,105) leveltxtLoca(1,103)
	// isGetVipPic=true isSWF=false；limitSales：(102,102)/(1,100)/false/true；
	// normal：(46,46)/(1,44)/false/false。纯逻辑钉面。
	// PORT-NOTE：`Boolean(data["isvip"]) && data["isvip"] == 1` AS3 松等
	// → As3.truthy + As3.floatOf）
	private function setShopMode():Void {
		if (As3.truthy(Reflect.field(data, "isvip")) && As3.floatOf(Reflect.field(data, "isvip")) == 1) {
			this._shopMode = "vipAnimal";
		} else if (As3.truthy(Reflect.field(data, "cType")) && As3.floatOf(Reflect.field(data, "cType")) == 6) {
			this._shopMode = "limitSales";
		} else {
			this._shopMode = "normal";
		}
		if (this._shopMode == "vipAnimal") {
			this.houseLoc = new Point(105, 105);
			this.leveltxtLoca = new Point(1, 103);
			this.isGetVipPic = true;
			this.isSWF = false;
		} else if (this._shopMode == "limitSales") {
			this.houseLoc = new Point(102, 102);
			this.leveltxtLoca = new Point(1, 100);
			this.isGetVipPic = false;
			this.isSWF = true;
		} else {
			this.houseLoc = new Point(46, 46);
			this.leveltxtLoca = new Point(1, 44);
			this.isGetVipPic = false;
			this.isSWF = false;
		}
	}
}
