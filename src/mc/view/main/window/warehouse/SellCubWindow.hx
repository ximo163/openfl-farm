package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.Language;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import mc.view.main.windowControl.WControl;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.window.warehouse.SellCubWindow —— SellCubWindow.as 逐句对应
 * （issue #90 write-tests 签名面 stub，implement 充真身）。幼仔回收窗
 * （400x300，windowName "SellCubWindow"）：半价语义——numChange/setData
 * 全走 int(sprice|price/2)*get_num 或 int(price/2)*get_num（int() 截断
 * 发生在单价半价上再乘数量）；confirmButtonClick 开 SellCubSureWin 喂
 * {cId,income:int(_form.income.text),num:get_num}、confirmFn=SellSureFn
 * （本窗自身不发卖出帖，cgi_sale_cub 在 SellCubSureWin 里）；keyEnter 非
 * lock/isLock 时等效确认；updateLockStatus 同 SellCropWindow 四件同步。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCubWindow.as。
 *
 * PORT-NOTE(qq-outlet)：`ExternalInterface.call("window.open",...)` →
 * QQOutlets.call（linkHandler，:246-249——仓内 ShopSeedWindow 同先例）。
 * PORT-NOTE：`int(data["price"] / 2)` 的 AS3 int() 强转（先除后截）→
 * As3.intOf 内层包 As3.floatOf 除法；`int(this._form.income.text)` 文本
 * 回读截断同通道；`Boolean(data["sprice"])` 动态真值 → As3.truthy；
 * `data["type"] == "11"` 松等 → As3.eqString；`_form.xxx` 时间轴具名件
 * 写 → As3.childOf 取出 cast TextField 类型化写（scan_dyn_writes 禁令）。
 */
@:keep
class SellCubWindow extends BaseWindow {
	// SellCubWindow.as:28-38（字段声明逐字——_form 是 WarehouseForm2 素材
	// 剪辑本体，AS3 类型 Object 照翻 Dynamic）
	private var _form:Dynamic;
	private var materialProxy:MaterialLoaderProxy;
	private var tipText:TextField;
	private var directionText:TextField;
	private var confirmButton:LipiButton;
	private var numbericStepper:NumbericStepper;

	// SellCubWindow.as:40-48
	public function new() {
		super();
		width = 400;
		height = 300;
		titleIMG = MaterialLib.getInstance().getClass("SellCubWindowTitle");
		windowName = "SellCubWindow";
		mode = true;
	}

	// SellCubWindow.as:50-52（原文即空方法体）
	private function onLoadCompete(param1:Event):Void {}

	// SellCubWindow.as:54-58
	private function delayUpdateLockStatus(param1:Event = null):Void {
		removeEventListener(Event.ENTER_FRAME, this.delayUpdateLockStatus, false);
		this.updateLockStatus();
	}

	// SellCubWindow.as:60-65
	private function cancelButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// SellCubWindow.as:67-84（updateLockStatus——_form.gotoAndStop
	// lock||isLock?"lock":"unlock" + confirmButton enable/mouseEnabled/
	// mouseChildren/useHandCursor 四件同步真假）
	private function updateLockStatus():Void {
		cast(this._form, openfl.display.MovieClip).gotoAndStop(As3.truthy(Reflect.field(this.data, "lock"))
			|| As3.truthy(Reflect.field(this.data, "isLock")) ? "lock" : "unlock");
		if (As3.truthy(Reflect.field(this.data, "lock")) || As3.truthy(Reflect.field(this.data, "isLock"))) {
			this.confirmButton.enable = false;
			this.confirmButton.mouseEnabled = false;
			this.confirmButton.mouseChildren = false;
			this.confirmButton.useHandCursor = false;
		} else {
			this.confirmButton.enable = true;
			this.confirmButton.mouseEnabled = true;
			this.confirmButton.mouseChildren = true;
			this.confirmButton.useHandCursor = true;
		}
	}

	// SellCubWindow.as:86-89（SellSureFn——仅调 cancelButtonClick() 关窗，
	// 真正的卖出请求在 SellCubSureWin.confirmButtonClick 直发 cgi_sale_cub）
	private function SellSureFn():Void {
		this.cancelButtonClick();
	}

	// SellCubWindow.as:91-95
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// SellCubWindow.as:97-107（numChange——Boolean(data["sprice"])&&
	// MainData.sPrice==true 时 income.text=int(data["sprice"]/2)*get_num，
	// 否则 int(data["price"]/2)*get_num——int() 截断在单价半价上再乘数量。
	// 数值乘积写进 TextField.text 隐式 toString——Std.string 等价）
	private function numChange(param1:UIEvent):Void {
		if (As3.truthy(Reflect.field(this.data, "sprice")) && MainData.sPrice == true) {
			cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.intOf(As3.floatOf(Reflect.field(this.data, "sprice")) / 2) * As3.floatOf(this.numbericStepper.get_num));
		} else {
			cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.intOf(As3.floatOf(Reflect.field(this.data, "price")) / 2) * As3.floatOf(this.numbericStepper.get_num));
		}
	}

	// SellCubWindow.as:109-172（init——WarehouseForm2 素材装配、stepper/
	// 方向/提示文本群、确认/取消钮。视觉参数逐字照抄；素材面 eval 不可跑，
	// 行为备录同 stub 文件头）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc2_:LipiButton = null;
		var _loc1_:String = "WarehouseForm2";
		this._form = MaterialLib.getInstance().getMaterial(_loc1_);
		cast(this._form, DisplayObject).x = 190;
		cast(this._form, DisplayObject).y = 65;
		addChild(Std.isOfType(this._form, Sprite) ? cast(this._form, Sprite) : null);
		this.materialProxy = new MaterialLoaderProxy();
		this.materialProxy.x = 75;
		this.materialProxy.y = 65;
		addChildAt(this.materialProxy, 0);
		this.numbericStepper = new NumbericStepper();
		this.numbericStepper.addEventListener(UIEvent.TEXT_CHANGE, this.numChange);
		this.numbericStepper.x = 60;
		this.numbericStepper.y = 145;
		addChild(this.numbericStepper);
		this.directionText = new TextField();
		this.directionText.mouseEnabled = false;
		this.directionText.selectable = false;
		this.directionText.x = 51;
		this.directionText.y = 185;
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

	// SellCubWindow.as:174-180（keyEnter——!data["lock"]&&!data["isLock"]
	// 时 confirmButtonClick()）
	override public function keyEnter():Void {
		if (!As3.truthy(Reflect.field(this.data, "lock")) && !As3.truthy(Reflect.field(this.data, "isLock"))) {
			this.confirmButtonClick();
		}
	}

	// SellCubWindow.as:182-232（setData——materialProxy type 分流（"11"→"11"
	// 否则 "9"）、stepper max/get 喂 amount、sprice 分支 price/initialPrice/
	// income 三键全 int(x/2) 半价、directionText Language.replaceText
	// ("sellNum",{minNum:1,maxNum:amount}）、锁帧 ENTER_FRAME 延迟、小贴士）
	private function setData():Void {
		var _loc1_:String = null;
		var _loc2_:TextFormat = null;
		if (this.data == null) {
			return;
		}
		if (this.materialProxy != null) {
			if (As3.eqString(Reflect.field(this.data, "type"), "11")) {
				this.materialProxy.setContent("11", As3.intOf(Reflect.field(this.data, "cId")));
			} else {
				this.materialProxy.setContent("9", As3.intOf(Reflect.field(this.data, "cId")));
			}
		}
		if (this._form != null) {
			this.numbericStepper.max_num = As3.intOf(Reflect.field(this.data, "amount"));
			this.numbericStepper.get_num = Reflect.field(this.data, "amount");
			var _cn:TextField = cast(As3.childOf(this._form, "cropName"), TextField);
			_cn.text = Std.string(Reflect.field(this.data, "cName"));
			_cn.width = 240;
			cast(As3.childOf(this._form, "initialPrice"), TextField).text = "";
			if (As3.truthy(Reflect.field(this.data, "sprice")) && MainData.sPrice == true) {
				cast(As3.childOf(this._form, "price"), TextField).text = Std.string(As3.intOf(As3.floatOf(Reflect.field(this.data, "sprice")) / 2));
				cast(As3.childOf(this._form, "initialPrice"), TextField).text = "(原价：金币 "
					+ As3.intOf(As3.floatOf(Reflect.field(this.data, "price")) / 2) + ")";
				cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.intOf(As3.floatOf(Reflect.field(this.data, "sprice")) / 2) * As3.floatOf(this.numbericStepper.get_num));
			} else {
				cast(As3.childOf(this._form, "price"), TextField).text = Std.string(As3.intOf(As3.floatOf(Reflect.field(this.data, "price")) / 2));
				cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.intOf(As3.floatOf(Reflect.field(this.data, "price")) / 2) * As3.floatOf(this.numbericStepper.get_num));
			}
			this.directionText.text = Language.replaceText("sellNum", {
				"minNum": 1,
				"maxNum": Reflect.field(this.data, "amount")
			});
			addEventListener(Event.ENTER_FRAME, this.delayUpdateLockStatus, false, 0, true);
			_loc1_ = GetCropID.getProductTip(Std.string(Reflect.field(this.data, "cId")));
			this.tipText.htmlText = _loc1_;
			this.tipText.addEventListener(TextEvent.LINK, this.linkHandler);
			_loc2_ = new TextFormat();
			_loc2_.leading = 4;
			_loc2_.color = 8999699;
			this.tipText.setTextFormat(_loc2_);
		}
	}

	// SellCubWindow.as:234-244（confirmButtonClick——new SellCubSureWin()
	// 喂 {cId:data["cId"],income:int(_form.income.text),num:numbericStepper
	// .get_num}、confirmFn=SellSureFn，经 WControl.open 开窗。income 从表单
	// 文本回读再 int()——As3.intOf 截断；cId 透传原版 * 语义（键值原样进
	// 载荷对象，SellCubSureWin 发帖时按其 data 直拼））
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:SellCubSureWin = new SellCubSureWin();
		_loc2_.data = {
			"cId": Reflect.field(this.data, "cId"),
			"income": As3.intOf(cast(As3.childOf(this._form, "income"), TextField).text),
			"num": this.numbericStepper.get_num
		};
		_loc2_.confirmFn = this.SellSureFn;
		WControl.open(_loc2_);
	}

	// SellCubWindow.as:246-249。PORT-NOTE(qq-outlet)：ExternalInterface
	// → QQOutlets（见类头）
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}
}
