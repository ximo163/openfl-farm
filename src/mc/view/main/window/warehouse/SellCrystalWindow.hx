package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import common.MaterialLib;
import mc.api.WildCommand;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.view.common.BaseWindow;
import mc.view.common.Language;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.window.warehouse.SellCrystalWindow —— SellCrystalWindow.as
 * 逐句对应（issue #90 write-tests 签名面 stub，implement 充真身）。水晶
 * 卖出窗（400x300，windowName "SellCrystalWindow"——野生动物掉落材料）：
 * numChange income.text=data["price"]*get_num（**无半价、无 sprice 分支**
 * ——与 SellCropWindow/SellCubWindow 两族相异）；confirmButtonClick 走
 * WildCommand.getInstance().saleCrystal(cId,get_num)（**非 mainCommand**
 * ——野生动物独立命令线），派 WindowEvent.CLOSE；keyEnter 无锁判直确认
 * （与两族区别）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCrystalWindow.as。
 *
 * PORT-NOTE(qq-outlet)：`ExternalInterface.call("window.open",...)` →
 * QQOutlets.call（linkHandler，:183-186——仓内 ShopSeedWindow 同先例）。
 * PORT-NOTE：`_form` 是 SellCrystalForm 素材剪辑（AS3 类型 MovieClip
 * 照翻）；`_form.xxx` 时间轴具名件写 → As3.childOf 取出 cast TextField
 * 类型化写（scan_dyn_writes 禁令）；data 键读经 Reflect；`data["price"]
 * * get_num` 数值化乘法 → As3.floatOf。
 */
@:keep
class SellCrystalWindow extends BaseWindow {
	// SellCrystalWindow.as:27-37（字段声明逐字）
	private var _form:MovieClip;
	private var _material:MaterialLoaderProxy;
	private var tipText:TextField;
	private var directionText:TextField;
	private var numbericStepper:NumbericStepper;
	private var confirmButton:LipiButton;

	// SellCrystalWindow.as:39-47
	public function new() {
		super();
		width = 400;
		height = 300;
		titleIMG = MaterialLib.getInstance().getClass("SellCropWindowTitle");
		windowName = "SellCrystalWindow";
		mode = true;
	}

	// SellCrystalWindow.as:49-52（keyEnter——无条件 confirmButtonClick()
	// ——无 lock/isLock 判，与 SellCropWindow/SellCubWindow 两族区别）
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// SellCrystalWindow.as:54-59
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// SellCrystalWindow.as:61-65
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// SellCrystalWindow.as:67-70（numChange——income.text=data["price"]*
	// numbericStepper.get_num——无半价、无 sprice 分支。数值乘积写进
	// TextField.text 隐式 toString——Std.string 等价）
	private function numChange(param1:UIEvent):Void {
		cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.floatOf(Reflect.field(this.data, "price")) * As3.floatOf(this.numbericStepper.get_num));
	}

	// SellCrystalWindow.as:72-135（init——SellCrystalForm 素材装配、
	// stepper/方向/提示文本群、确认/取消钮。视觉参数逐字照抄；素材面
	// eval 不可跑，行为备录同 stub 文件头）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc2_:LipiButton = null;
		var _loc1_:String = "SellCrystalForm";
		this._form = cast MaterialLib.getInstance().getMaterial(_loc1_);
		cast(this._form, DisplayObject).x = 190;
		cast(this._form, DisplayObject).y = 55;
		addChild(Std.isOfType(this._form, Sprite) ? cast(this._form, Sprite) : null);
		this._material = new MaterialLoaderProxy();
		this._material.x = 75;
		this._material.y = 80;
		addChild(this._material);
		this.numbericStepper = new NumbericStepper();
		this.numbericStepper.addEventListener(UIEvent.TEXT_CHANGE, this.numChange);
		this.numbericStepper.x = 60;
		this.numbericStepper.y = 165;
		addChild(this.numbericStepper);
		this.directionText = new TextField();
		this.directionText.mouseEnabled = false;
		this.directionText.selectable = false;
		this.directionText.x = 51;
		this.directionText.y = 200;
		this.directionText.autoSize = TextFieldAutoSize.LEFT;
		this.directionText.defaultTextFormat = new TextFormat("Verdana", 12, 8999699);
		this.directionText.text = Language.replaceText("sellNum", {
			"minNum": 1,
			"maxNum": 99
		});
		addChild(this.directionText);
		this.tipText = new TextField();
		this.tipText.width = 175;
		this.tipText.wordWrap = true;
		this.tipText.multiline = true;
		this.tipText.autoSize = TextFieldAutoSize.LEFT;
		this.tipText.selectable = false;
		this.tipText.mouseWheelEnabled = false;
		addChild(this.tipText);
		this.tipText.x = 195;
		this.tipText.y = 210;
		this.setData();
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 50;
		this.confirmButton.label = "确定";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.name = "confirm_btn";
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		_loc2_ = new LipiButton();
		_loc2_.bgAlpha = 0;
		_loc2_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		_loc2_.width = 64;
		_loc2_.height = 25;
		_loc2_.x = width / 2 + 10;
		_loc2_.y = height - 50;
		_loc2_.label = "取消";
		_loc2_.textColor = 16777215;
		_loc2_.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(_loc2_);
	}

	// SellCrystalWindow.as:137-173（setData——materialProxy.setContent
	// ("wild_drop",cId,data)、_material.y=55/stepper.y=140/directionText.y
	// =175 三键改位、stepper max/get 喂 amount、price/income 直乘无半价、
	// directionText Language.replaceText("sellNum",{minNum:1,maxNum:amount})
	// 、小贴士 htmlText+TextFormat）
	private function setData():Void {
		var _loc1_:String = null;
		var _loc2_:TextFormat = null;
		if (this.data == null) {
			return;
		}
		if (this._material != null) {
			this._material.setContent("wild_drop", As3.intOf(Reflect.field(this.data, "cId")), this.data);
			this._material.y = 55;
			this.numbericStepper.y = 140;
			this.directionText.y = 175;
		}
		if (this._form != null) {
			this.numbericStepper.max_num = As3.intOf(Reflect.field(this.data, "amount"));
			this.numbericStepper.get_num = Reflect.field(this.data, "amount");
			var _cn:TextField = cast(As3.childOf(this._form, "cropName"), TextField);
			_cn.text = Std.string(Reflect.field(this.data, "cName"));
			_cn.width = 240;
			cast(As3.childOf(this._form, "initialPrice"), TextField).text = "";
			cast(As3.childOf(this._form, "price"), TextField).text = Std.string(Reflect.field(this.data, "price"));
			cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.floatOf(Reflect.field(this.data, "price")) * As3.floatOf(this.numbericStepper.get_num));
			this.directionText.text = Language.replaceText("sellNum", {
				"minNum": 1,
				"maxNum": Reflect.field(this.data, "amount")
			});
			_loc1_ = GetCropID.getProductTip(Std.string(Reflect.field(this.data, "cId")));
			this.tipText.htmlText = _loc1_;
			this.tipText.addEventListener(TextEvent.LINK, this.linkHandler);
			_loc2_ = new TextFormat();
			_loc2_.leading = 4;
			_loc2_.color = 8999699;
			this.tipText.setTextFormat(_loc2_);
		}
	}

	// SellCrystalWindow.as:175-181（confirmButtonClick——WildCommand
	// .getInstance().saleCrystal(data["cId"],numbericStepper.get_num)，
	// 派 WindowEvent.CLOSE。cId 数值化经 As3.intOf——saleCrystal 形参 Int）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		WildCommand.getInstance().saleCrystal(As3.intOf(Reflect.field(this.data, "cId")), As3.intOf(this.numbericStepper.get_num));
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// SellCrystalWindow.as:183-186。PORT-NOTE(qq-outlet)：
	// ExternalInterface → QQOutlets（见类头）
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}
}
