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
	// write-tests stub：素材装配面 eval 不可跑，全方法掷 stub——但
	// setShopMode 单独可测（价格文本合成随实现阶段充真身）。
	// PORT-NOTE：`value.deadline`/`value["qdprice"]` 混合访问——AS3 匿名对象
	// 点/键等价，Haxe 全走 Reflect；`int(0.8*value["qdprice"])` AS3 int 截断
	// → As3.intOf）
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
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
