package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.common.Language;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import module.weekendSale.WeekendSaleHelper;
import openfl.display.Bitmap;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.window.warehouse.SellCropWindow —— SellCropWindow.as 逐句对应
 * （issue #90 write-tests 签名面 stub，implement 充真身）。动物产品/材料
 * 卖出窗（400x300，windowName "SellCropWindow"）：numChange 按
 * data.sprice&&MainData.sPrice 时 income=sprice*get_num 否则
 * getDataPrice(data)*get_num；confirmButtonClick 按 data.type=="11" 走
 * saleMaterial 否则 sale，派 WindowEvent.CLOSE；keyEnter 非 lock/isLock
 * 时等效确认；updateLockStatus 按 lock||isLock 切 lock/unlock 帧 +
 * confirmButton enable/mouseEnabled/mouseChildren/useHandCursor 四件同步；
 * getDataPrice 走 WeekendSaleHelper 闸。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCropWindow.as。
 *
 * PORT-NOTE(qq-outlet)：`ExternalInterface.call("window.open",...)` →
 * QQOutlets.call（linkHandler，:273-276——仓内 ShopSeedWindow 同先例）。
 * PORT-NOTE：`data["type"] == "11"` 的 AS3 松等（String/Number 互转）→
 * As3.eqString；`Boolean(data["sprice"])` 动态真值 → As3.truthy；
 * `data["lock"]`/`data["isLock"]` 键读经 Reflect（scan_dyn_writes 禁令）；
 * `_form.income.text = x` 时间轴具名子件写 → As3.childOf 取出 cast
 * TextField 写（lessons 素材剪辑动态属性条）；`_form` 的 x/y 是 openfl
 * 真属性 → cast DisplayObject 类型化写。
 */
@:keep
class SellCropWindow extends BaseWindow {
	// SellCropWindow.as:32-48（字段声明逐字——_form 是 WarehouseForm 素材
	// 剪辑本体，AS3 类型 Object 照翻 Dynamic）
	private var materialProxy:MaterialLoaderProxy;
	private var directionText:TextField;
	private var confirmButton:LipiButton;
	private var _form:Dynamic;
	private var tipText:TextField;
	private var numbericStepper:NumbericStepper;
	private var _9txt:TextField;
	private var _exText:TextField;
	private var alertTxt2:TextField;

	// SellCropWindow.as:50-58
	public function new() {
		super();
		width = 400;
		height = 300;
		titleIMG = MaterialLib.getInstance().getClass("SellCropWindowTitle");
		windowName = "SellCropWindow";
		mode = true;
	}

	// SellCropWindow.as:60-62（原文即空方法体）
	private function onLoadCompete(param1:Event):Void {}

	// SellCropWindow.as:64-68
	private function delayUpdateLockStatus(param1:Event = null):Void {
		removeEventListener(Event.ENTER_FRAME, this.delayUpdateLockStatus, false);
		this.updateLockStatus();
	}

	// SellCropWindow.as:70-74
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// SellCropWindow.as:76-89（confirmButtonClick——data["type"]=="11" 走
	// mainCommand.saleMaterial(cId,get_num)，否则 mainCommand.sale(cId,
	// get_num)；末段恒派 WindowEvent.CLOSE。cId 直传——sale/saleMaterial
	// 形参 Int，data 里字符串键值经调用点数值化（As3.intOf））
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		if (As3.eqString(Reflect.field(this.data, "type"), "11")) {
			Command.getInstance().mainCommand.saleMaterial(As3.intOf(Reflect.field(this.data, "cId")), As3.intOf(this.numbericStepper.get_num));
		} else {
			Command.getInstance().mainCommand.sale(As3.intOf(Reflect.field(this.data, "cId")), As3.intOf(this.numbericStepper.get_num));
		}
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// SellCropWindow.as:91-101（onButtonClick——target.name 按 unlock_btn/
	// lock_btn 分流 unLockCrop/lockCrop。cId/type 直传——两命令形参 String，
	// data 里数值键值经 Std.string 字符串化（AS3 * 透传语义：原版参数类型
	// 是 *，透传什么是什么；测试 cId 喂字符串 "1"/"3001" 逐字落帖））
	private function onButtonClick(param1:MouseEvent):Void {
		if (cast(param1.target, openfl.display.DisplayObject).name == "unlock_btn") {
			Command.getInstance().mainCommand.unLockCrop(Std.string(Reflect.field(this.data, "cId")), Std.string(Reflect.field(this.data, "type")));
		} else if (cast(param1.target, openfl.display.DisplayObject).name == "lock_btn") {
			Command.getInstance().mainCommand.lockCrop(Std.string(Reflect.field(this.data, "cId")), Std.string(Reflect.field(this.data, "type")));
		}
	}

	// SellCropWindow.as:103-113（numChange——Boolean(data["sprice"])&&
	// MainData.sPrice==true 时 income.text=data["sprice"]*get_num，否则
	// getDataPrice(data)*get_num。数值乘积写进 TextField.text 隐式
	// toString——Std.string 等价）
	private function numChange(param1:UIEvent):Void {
		if (As3.truthy(Reflect.field(this.data, "sprice")) && MainData.sPrice == true) {
			cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.floatOf(Reflect.field(this.data, "sprice")) * As3.floatOf(this.numbericStepper.get_num));
		} else {
			cast(As3.childOf(this._form, "income"), TextField).text = Std.string(this.getDataPrice(this.data) * As3.floatOf(this.numbericStepper.get_num));
		}
	}

	// SellCropWindow.as:115-228（init——WarehouseForm 素材装配、vip 分支
	// 位图、stepper/方向/提示/9 倍/alert 文本群、确认/取消钮。视觉参数
	// 逐字照抄；素材面 eval 不可跑，行为备录同 stub 文件头）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc3_:LipiButton = null;
		var _loc4_:MainData = null;
		var _loc5_:Bitmap = null;
		var _loc1_:String = "WarehouseForm";
		this._form = MaterialLib.getInstance().getMaterial(_loc1_);
		cast(this._form, DisplayObject).x = 190;
		cast(this._form, DisplayObject).y = 55;
		addChild(Std.isOfType(this._form, Sprite) ? cast(this._form, Sprite) : null);
		this.materialProxy = new MaterialLoaderProxy();
		this.materialProxy.x = 75;
		this.materialProxy.y = 65;
		addChildAt(this.materialProxy, 0);
		if (As3.hasProp(this.data, "isvip")) {
			if (Std.string(Reflect.field(this.data, "isvip")) == "1") {
				_loc4_ = MData.getInstance().mainData;
				_loc5_ = new Bitmap(_loc4_.vipIcon.bitmapData);
				_loc5_.scaleX = _loc5_.scaleY = 0.7;
				_loc5_.x = this.materialProxy.x;
				_loc5_.y = this.materialProxy.y;
				addChildAt(_loc5_, 1);
			}
		}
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
		this._exText = new TextField();
		this._exText.mouseEnabled = false;
		this._exText.selectable = false;
		this._exText.x = (this.width - this._exText.width) / 2;
		this._exText.y = height - 75;
		this._exText.autoSize = TextFieldAutoSize.LEFT;
		this._exText.defaultTextFormat = new TextFormat("Verdana", 12, 16731743);
		this._exText.visible = false;
		addChild(this._exText);
		this._9txt = new TextField();
		this._9txt.mouseEnabled = false;
		this._9txt.selectable = false;
		this._9txt.x = this.width - 90;
		this._9txt.y = 180;
		this._9txt.autoSize = TextFieldAutoSize.LEFT;
		this._9txt.defaultTextFormat = new TextFormat("Verdana", 12, 16731743, true);
		this._9txt.visible = false;
		this._9txt.text = "9倍";
		this._9txt.filters = [new GlowFilter(16777215, 1, 4, 4, 30)];
		addChild(this._9txt);
		var _loc2_:TextFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
		this.alertTxt2 = new TextField();
		this.alertTxt2.backgroundColor = 16777176;
		this.alertTxt2.background = true;
		this.alertTxt2.width = 380;
		this.alertTxt2.height = 18;
		this.alertTxt2.x = 10;
		this.alertTxt2.y = 27;
		this.alertTxt2.selectable = false;
		addChild(this.alertTxt2);
		this.alertTxt2.defaultTextFormat = _loc2_;
		addChild(this.alertTxt2);
		this.alertTxt2.visible = false;
		this.alertTxt2.htmlText = "达到99的倍数方可9倍售出，系统默认显示最大收益数！";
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
		_loc3_ = new LipiButton();
		_loc3_.bgAlpha = 0;
		_loc3_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		_loc3_.width = 64;
		_loc3_.height = 25;
		_loc3_.x = width / 2 + 10;
		_loc3_.y = height - 50;
		_loc3_.label = "取消";
		_loc3_.textColor = 16777215;
		_loc3_.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(_loc3_);
		addEventListener(MouseEvent.CLICK, this.onButtonClick, false, 0, true);
		MData.getInstance().mainData.addEventListener(MainData.UNLOCK_LOCK_CROP, this.onLockChange);
	}

	// SellCropWindow.as:230-237（getDataPrice——WeekendSaleHelper.avaliable
	// 真走 getProductPrice(param1)，否则 param1.price）
	private function getDataPrice(param1:Dynamic):Float {
		if (WeekendSaleHelper.avaliable) {
			return WeekendSaleHelper.getProductPrice(param1);
		}
		return As3.floatOf(Reflect.field(param1, "price"));
	}

	// SellCropWindow.as:239-256（updateLockStatus——_form.gotoAndStop
	// lock||isLock?"lock":"unlock" + confirmButton enable/mouseEnabled/
	// mouseChildren/useHandCursor 四件同步真假。gotoAndStop 是 MovieClip
	// 方法——_form 时间轴具名件，cast MovieClip 类型化调）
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

	// SellCropWindow.as:258-271（confirmButtonClick2——与 confirmButtonClick
	// 同体，原版重复死代码照译）
	private function confirmButtonClick2(param1:MouseEvent = null):Void {
		if (As3.eqString(Reflect.field(this.data, "type"), "11")) {
			Command.getInstance().mainCommand.saleMaterial(As3.intOf(Reflect.field(this.data, "cId")), As3.intOf(this.numbericStepper.get_num));
		} else {
			Command.getInstance().mainCommand.sale(As3.intOf(Reflect.field(this.data, "cId")), As3.intOf(this.numbericStepper.get_num));
		}
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// SellCropWindow.as:273-276。PORT-NOTE(qq-outlet)：ExternalInterface
	// → QQOutlets（见类头）
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}

	// SellCropWindow.as:278-283
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// SellCropWindow.as:285-291（keyEnter——!data["lock"]&&!data["isLock"]
	// 时 confirmButtonClick()。AS3 的 ! 动态真值——truthy 取反等价）
	override public function keyEnter():Void {
		if (!As3.truthy(Reflect.field(this.data, "lock")) && !As3.truthy(Reflect.field(this.data, "isLock"))) {
			this.confirmButtonClick();
		}
	}

	// SellCropWindow.as:293-296
	private function onLockChange(param1:Event):Void {
		this.updateLockStatus();
	}

	// SellCropWindow.as:298-356（setData——materialProxy type 分流（"11"→
	// "11"/否则 "2"）、stepper max/get 喂 amount、sprice 分支 price/
	// initialPrice/income 三键、directionText Language.replaceText
	// ("sellNum",{minNum:1,maxNum:amount}）、锁帧 ENTER_FRAME 延迟、
	// 小贴士 htmlText+TextFormat、alertTxt2/_exText 隐）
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
				this.materialProxy.setContent("2", As3.intOf(Reflect.field(this.data, "cId")));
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
				cast(As3.childOf(this._form, "price"), TextField).text = Std.string(Reflect.field(this.data, "sprice"));
				cast(As3.childOf(this._form, "initialPrice"), TextField).text = "(原价：金币 " + this.getDataPrice(this.data) + ")";
				cast(As3.childOf(this._form, "income"), TextField).text = Std.string(As3.floatOf(Reflect.field(this.data, "sprice")) * As3.floatOf(this.numbericStepper.get_num));
			} else {
				cast(As3.childOf(this._form, "price"), TextField).text = Std.string(this.getDataPrice(this.data));
				cast(As3.childOf(this._form, "income"), TextField).text = Std.string(this.getDataPrice(this.data) * As3.floatOf(this.numbericStepper.get_num));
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
			if (this.alertTxt2 != null) {
				this.alertTxt2.visible = false;
			}
			if (this._exText != null) {
				this._exText.visible = false;
			}
		}
	}

	// SellCropWindow.as:358-373（setTextChange——99 倍数 9 倍收益提示线，
	// 原版无人调用的死代码面照译。`int(this.numbericStepper.get_num)` 截断
	// → As3.intOf；`param1 * 9` 数值写文本隐式 toString）
	private function setTextChange(param1:Float):Void {
		var _loc2_:Int = As3.intOf(this.numbericStepper.get_num);
		if (_loc2_ % 99 == 0) {
			cast(As3.childOf(this._form, "income"), TextField).text = Std.string(param1 * 9);
			this._exText.htmlText = "丘比特小9恭喜您：此时符合99的倍数，收入是原来的9倍。";
			this._9txt.visible = true;
		} else {
			this._exText.htmlText = "丘比特小9提醒您：此时不符合99的倍数，无法得到9倍收益。";
			this._9txt.visible = false;
		}
		this._exText.x = (this.width - this._exText.width) / 2;
	}
}
