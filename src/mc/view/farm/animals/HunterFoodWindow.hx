package mc.view.farm.animals;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.MaterialProxyBig;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.farm.animals.HunterFoodWindow —— HunterFoodWindow.as 逐句
 * 对应（issue #91 implement 充真身）。猎人工资卡购买窗 126 loc：
 * 工资维持时间的 天/小时 html 拼装 + Tool_5_101 素材位。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/HunterFoodWindow.as。
 */
@:keep
class HunterFoodWindow extends BaseWindow {
	// HunterFoodWindow.as:25（confirmFn——购买确认回调，公共普通字段）
	public var confirmFn:Dynamic;

	// HunterFoodWindow.as:21-29（backing——titleText/materialProxy/
	// confirmButton 私有字段）
	private var titleText:TextField;
	private var materialProxy:MaterialProxyBig;
	private var confirmButton:LipiButton;

	// HunterFoodWindow.as:32-41（ctor——宽 380 高 280 titleIMG
	// BuyTinItemTitle windowName "ShopTinWindow" 模态）
	public function new() {
		super();
		width = 380;
		height = 280;
		titleIMG = MaterialLib.getInstance().getClass("BuyTinItemTitle");
		windowName = "ShopTinWindow";
		mode = true;
	}

	// HunterFoodWindow.as:43-58（setData——剩余工资 t/3600 天/小时分段
	// html + "记得及时给<name>发工资，<br>不然他会消极怠工的哦！" 文案
	// 逐字 + Tool_5_101 素材 x46 y80）
	private function setData():Void {
		var _loc1_:MainData = MData.getInstance().mainData;
		var _loc2_:Float = As3.floatOf(Reflect.field(_loc1_.hunter, "t")) / 3600;
		var _loc3_:String = "<font color='#FF6600'><b>" + As3.intOf(_loc2_ / 24) + "</b></font> 天 <font color='#FF6600'><b>" + As3.intOf(_loc2_ % 24)
			+ "</b></font> 小时";
		var _loc4_:String = "剩余工资还可以维持" + Reflect.field(_loc1_.hunter, "name") + "工作<br><br>";
		_loc4_ = _loc4_ + _loc3_;
		_loc4_ = _loc4_ + ("<br><br>记得及时给" + Reflect.field(_loc1_.hunter, "name") + "发工资，<br>不然他会消极怠工的哦！");
		this.titleText.htmlText = _loc4_;
		var _loc5_:Sprite = cast MaterialLib.getInstance().getMaterial("Tool_5_101");
		addChild(_loc5_);
		_loc5_.x = 46;
		_loc5_.y = 80;
	}

	// HunterFoodWindow.as:60-102（init 覆写——MaterialProxyBig x10 y50 +
	// titleText TextFormat(null,14,8999699,false) autoSize CENTER x100
	// y70 width 280 multiline + confirmButton ButtonOrange 80×25
	// x width/2-w-10 y height-44 label "购买工资卡" + cancel ButtonBlue
	// 64×25 x width/2+10 label "取消" + setData()）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc1_:LipiButton = null;
		this.materialProxy = new MaterialProxyBig();
		this.materialProxy.x = 10;
		this.materialProxy.y = 50;
		addChild(this.materialProxy);
		this.titleText = new TextField();
		this.titleText.defaultTextFormat = new TextFormat(null, 14, 8999699, false);
		this.titleText.selectable = false;
		this.titleText.autoSize = TextFieldAutoSize.CENTER;
		this.titleText.x = 100;
		this.titleText.y = 70;
		this.titleText.multiline = true;
		this.titleText.width = 280;
		addChild(this.titleText);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 80;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 44;
		this.confirmButton.label = "购买工资卡";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.MOUSE_DOWN, this.confirmWindowClick);
		addChild(this.confirmButton);
		_loc1_ = new LipiButton();
		_loc1_.bgAlpha = 0;
		_loc1_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		_loc1_.width = 64;
		_loc1_.height = 25;
		_loc1_.x = width / 2 + 10;
		_loc1_.y = height - 44;
		_loc1_.label = "取消";
		_loc1_.textColor = 16777215;
		_loc1_.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(_loc1_);
		this.setData();
	}

	// HunterFoodWindow.as:104-108（data 覆写——super 写入 + setData()）
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// HunterFoodWindow.as:110-114（confirmWindowClick——confirmFn() +
	// closeMe）
	private function confirmWindowClick(param1:MouseEvent):Void {
		this.confirmFn();
		this.closeMe();
	}

	// HunterFoodWindow.as:116-119（keyEnter 覆写——confirmWindowClick
	// (null) 直通）
	override public function keyEnter():Void {
		this.confirmWindowClick(null);
	}

	// HunterFoodWindow.as:121-124（cancelButtonClick——closeMe 直通）
	private function cancelButtonClick(param1:MouseEvent):Void {
		this.closeMe();
	}

	// HunterFoodWindow.as:126-130（closeMe——WindowEvent.CLOSE window=
	// this 经 ViewControl 派发）
	private function closeMe():Void {
		var _loc1_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc1_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc1_);
	}
}
