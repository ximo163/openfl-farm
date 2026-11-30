package mc.view.main.window.tool;

import com.adobe.utils.StringUtil;
import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.ToolData;
import mc.view.common.BaseWindow;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import mc.view.main.window.shop.ErrorText;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.FocusEvent;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.tool.WhistleToolWindow —— WhistleToolWindow.as
 * 逐句对应（issue #92 implement 充真身）。欢迎队形设置窗：checkAnimalNum
 * 的只数闸链（p1/p2≥5、p3∈{6,10,15}、p4∈{9,16}、p5∈{8,12,16}）+ 生产闸
 * + 欢迎语空/18 字闸 + selectWhistle==0 尾覆写，onClick 的 btn1-5 选形
 * 往返，confirm 的 setWhistle 发帖，view 的 CancelViewWindow 预览链。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/tool/WhistleToolWindow.as。
 *
 * PORT-NOTE(whistleMc 具名子件)：`this.whistleMc.infoTxt`/`numTxt`/`btn1`..
 * `btn5` 是素材剪辑 WhistleList 的时间轴具名子件——Dynamic 接收者裸字段
 * 通道禁令（cpp Invalid field）下走 shim.As3.childOf 取出再 cast
 * TextField/比较（ErrorText 同款先例）。
 * PORT-NOTE(switch 动态 case 标签)：onClick 的 `switch(param1.target)
 * case this.whistleMc.btnN` case 标签是运行时对象引用，Haxe switch 不接
 * 受动态 case 标签——改 if/else-if 引用等值链（AVM2 switch 本也按序求值
 * 各 case 标签直到命中），分支体逐字照抄。
 * PORT-NOTE(数值前置串接)：`infoTxt.text.length + "/18"` 是 Int+String，
 * Haxe 串接要求 String 在左——length 侧包 Std.string，语义不变。
 */
@:keep
class WhistleToolWindow extends BaseWindow {
	// WhistleToolWindow.as:28-36
	private var whistleMc:MovieClip;
	private var confirmButton:LipiButton;
	private var errorText:ErrorText;
	private var selectWhistle:Float = 1;
	private var viewButton:LipiButton = new LipiButton();

	// WhistleToolWindow.as:38-46
	public function new() {
		super();
		width = 482;
		height = 400;
		titleIMG = MaterialLib.getInstance().getClass("WhistleWindowTitle");
		windowName = "WhistleToolWindow";
		mode = true;
	}

	// WhistleToolWindow.as:48-149（checkAnimalNum——生产闸/只数闸/欢迎语
	// 闸/selectWhistle==0 尾覆写；计数只数真值项）
	private function checkAnimalNum():Void {
		var _loc1_:Float = 0;
		this.errorText.text = "";
		this.errorText.visible = false;
		var _loc2_:Array<Dynamic> = MData.getInstance().mainData.animalData;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_.length) {
			if (As3.truthy(_loc2_[_loc3_]) && Reflect.field(_loc2_[_loc3_], "status") == FarmData.ANIMAL_SHENGCHAN) {
				this.errorText.text = "动物生产中，请等待生产结束。";
			}
			if (As3.truthy(_loc2_[_loc3_])) {
				_loc1_++;
			}
			_loc3_++;
		}
		if (this.selectWhistle == 1) {
			if (_loc1_ < 5) {
				this.errorText.text = "对不起，该队形需要5只及以上动物（已饲养" + _loc1_ + "只）";
			}
		}
		if (this.selectWhistle == 2) {
			if (_loc1_ < 5) {
				this.errorText.text = "对不起，该队形需要5只及以上动物（已饲养" + _loc1_ + "只）";
			}
		}
		if (this.selectWhistle == 3) {
			if (_loc1_ != 6 && _loc1_ != 10 && _loc1_ != 15) {
				this.errorText.text = "对不起，该队形仅适合6/10/15只动物（已饲养" + _loc1_ + "只）";
			}
		}
		if (this.selectWhistle == 4) {
			if (_loc1_ != 9 && _loc1_ != 16) {
				this.errorText.text = "对不起，该队形仅适合9/16只动物（已饲养" + _loc1_ + "只）";
			}
		}
		if (this.selectWhistle == 5) {
			if (_loc1_ != 8 && _loc1_ != 12 && _loc1_ != 16) {
				this.errorText.text = "对不起，该队形仅适合8/12/16只动物（已饲养" + _loc1_ + "只）";
			}
		}
		if (this.errorText.text != "") {
			this.errorText.visible = true;
			this.errorText.x = Math.floor((width - this.errorText.width) / 2);
			this.confirmButton.enable = false;
			this.viewButton.enable = false;
		} else if (StringUtil.trim(cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text) == "") {
			this.errorText.visible = true;
			this.errorText.text = "请输入欢迎语！";
			this.errorText.x = Math.floor((width - this.errorText.width) / 2);
			this.confirmButton.enable = false;
			this.viewButton.enable = false;
		} else if (cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text.length > 18) {
			this.errorText.text = "对不起，欢迎语最多定义18字";
			this.errorText.visible = true;
			this.errorText.x = Math.floor((width - this.errorText.width) / 2);
			this.confirmButton.enable = false;
			this.viewButton.enable = false;
		} else {
			this.confirmButton.enable = true;
			this.viewButton.enable = true;
		}
		if (this.selectWhistle == 0) {
			this.errorText.text = "没选中任何队形";
			this.confirmButton.enable = true;
			this.viewButton.enable = false;
			this.errorText.visible = true;
			this.errorText.x = Math.floor((width - this.errorText.width) / 2);
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).type = TextFieldType.DYNAMIC;
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).removeEventListener(FocusEvent.FOCUS_IN, this.onFocusIn);
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).selectable = false;
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).setTextFormat(new TextFormat(null, null, 11184810));
		} else {
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).selectable = true;
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).type = TextFieldType.INPUT;
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).setTextFormat(new TextFormat(null, null, 0));
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).addEventListener(FocusEvent.FOCUS_IN, this.onFocusIn);
		}
	}

	// WhistleToolWindow.as:151-154
	private function onWhistleChange(param1:Event):Void {
		this.data = MData.getInstance().toolData.whistleDate;
	}

	// WhistleToolWindow.as:156-177（viewButtonClick——开 CancelViewWindow
	// 预览、布 viewWhistleData、关己）
	private function viewButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = null;
		var _loc3_:CancelViewWindow = null;
		if (this.viewButton.enable == true) {
			_loc3_ = new CancelViewWindow();
			_loc2_ = new WindowEvent(WindowEvent.OPEN);
			_loc2_.window = _loc3_;
			_loc2_.startY = 220;
			_loc2_.startX = stage.stageWidth - 360;
			ViewControl.getInstance().dispatchEvent(_loc2_);
			MData.getInstance().toolData.viewWhistleData = {
				"v": 1,
				"p": this.selectWhistle,
				"i": cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text
			};
			_loc2_ = new WindowEvent(WindowEvent.CLOSE);
			_loc2_.window = this;
			ViewControl.getInstance().dispatchEvent(_loc2_);
		}
	}

	// WhistleToolWindow.as:179-183
	override public function set_data(param1:Dynamic):Dynamic {
		super.data = param1;
		this.setData();
		return param1;
	}

	// WhistleToolWindow.as:185-199（confirmButtonClick——复检后 setWhistle
	// 发帖 + CLOSE 关己）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:WindowEvent = null;
		this.checkAnimalNum();
		if (this.confirmButton.enable == true) {
			Command.getInstance().toolCommand.setWhistle({
				"pid": this.selectWhistle,
				"pinfo": cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text
			});
			_loc2_ = new WindowEvent(WindowEvent.CLOSE);
			_loc2_.window = this;
			ViewControl.getInstance().dispatchEvent(_loc2_);
		}
	}

	// WhistleToolWindow.as:201-240（init——错误条/WhistleList 素材/双键装配
	// + setData）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.errorText = new ErrorText();
		this.errorText.visible = false;
		this.errorText.y = 312;
		addChild(this.errorText);
		this.whistleMc = cast MaterialLib.getInstance().getMaterial("WhistleList");
		cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).addEventListener(FocusEvent.FOCUS_IN, this.onFocusIn);
		cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).addEventListener(Event.CHANGE, this.onInfoChange);
		this.whistleMc.addEventListener(MouseEvent.CLICK, this.onClick, false, 0, true);
		this.whistleMc.addEventListener(MouseEvent.MOUSE_OVER, this.toolRollOver, false, 0, true);
		this.whistleMc.addEventListener(MouseEvent.MOUSE_OUT, this.toolRollOut, false, 0, true);
		addChild(this.whistleMc);
		this.whistleMc.x = 48;
		this.whistleMc.y = 78;
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = 250;
		this.confirmButton.y = height - 50;
		this.confirmButton.label = "保存设置";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		this.viewButton.bgAlpha = 0;
		this.viewButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		this.viewButton.width = 64;
		this.viewButton.height = 25;
		this.viewButton.x = 150;
		this.viewButton.y = height - 50;
		this.viewButton.label = "预览";
		this.viewButton.textColor = 16777215;
		this.viewButton.addEventListener(MouseEvent.CLICK, this.viewButtonClick);
		addChild(this.viewButton);
		this.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.setData();
	}

	// WhistleToolWindow.as:242-245
	private function toolRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// WhistleToolWindow.as:247-252（cancelButtonClick——原文即无引用的死尾，
	// 照译）
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// WhistleToolWindow.as:254-319（onClick——btn1-5 选形往返：命中项
	// toggle selectWhistle N↔0 + gotoAndStop(1/N+1)，再复检）
	private function onClick(param1:MouseEvent):Void {
		if (param1.target == As3.childOf(this.whistleMc, "btn1")) {
			if (this.selectWhistle == 1) {
				this.selectWhistle = 0;
				this.whistleMc.gotoAndStop(1);
			} else {
				this.selectWhistle = 1;
				this.whistleMc.gotoAndStop(2);
			}
		} else if (param1.target == As3.childOf(this.whistleMc, "btn2")) {
			if (this.selectWhistle == 2) {
				this.selectWhistle = 0;
				this.whistleMc.gotoAndStop(1);
			} else {
				this.selectWhistle = 2;
				this.whistleMc.gotoAndStop(3);
			}
		} else if (param1.target == As3.childOf(this.whistleMc, "btn3")) {
			if (this.selectWhistle == 3) {
				this.selectWhistle = 0;
				this.whistleMc.gotoAndStop(1);
			} else {
				this.selectWhistle = 3;
				this.whistleMc.gotoAndStop(4);
			}
		} else if (param1.target == As3.childOf(this.whistleMc, "btn4")) {
			if (this.selectWhistle == 4) {
				this.selectWhistle = 0;
				this.whistleMc.gotoAndStop(1);
			} else {
				this.selectWhistle = 4;
				this.whistleMc.gotoAndStop(5);
			}
		} else if (param1.target == As3.childOf(this.whistleMc, "btn5")) {
			if (this.selectWhistle == 5) {
				this.selectWhistle = 0;
				this.whistleMc.gotoAndStop(1);
			} else {
				this.selectWhistle = 5;
				this.whistleMc.gotoAndStop(6);
			}
		}
		this.checkAnimalNum();
	}

	// WhistleToolWindow.as:321-343（toolRollOver——五钮各挂 MouseTip）
	private function toolRollOver(param1:MouseEvent):Void {
		if (param1.target == As3.childOf(this.whistleMc, "btn1")) {
			TipControl.show("MouseTip", "适合5只及以上动物");
		}
		if (param1.target == As3.childOf(this.whistleMc, "btn2")) {
			TipControl.show("MouseTip", "适合5只及以上动物");
		}
		if (param1.target == As3.childOf(this.whistleMc, "btn3")) {
			TipControl.show("MouseTip", "仅适合6、10、15只动物");
		}
		if (param1.target == As3.childOf(this.whistleMc, "btn4")) {
			TipControl.show("MouseTip", "仅适合9、16只动物");
		}
		if (param1.target == As3.childOf(this.whistleMc, "btn5")) {
			TipControl.show("MouseTip", "仅适合8、12、16只动物");
		}
	}

	// WhistleToolWindow.as:345-348
	private function onRollOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
	}

	// WhistleToolWindow.as:350-353
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// WhistleToolWindow.as:355-376（setData——缺数取哨挂监听；默认欢迎语；
	// 素材落帧/回填/字数标）
	private function setData():Void {
		if (data == null) {
			Command.getInstance().toolCommand.getWhistle();
			MData.getInstance().toolData.addEventListener(ToolData.WHISTLE_CHANGE, this.onWhistleChange);
			return;
		}
		if (Reflect.field(data, "i") == "") {
			Reflect.setField(data, "i", "您可以定义好友访问时动物的欢迎语");
		}
		if (As3.truthy(this.whistleMc)) {
			this.whistleMc.gotoAndStop(As3.intOf(Reflect.field(data, "p")) + 1);
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text = Reflect.field(data, "i");
			cast(As3.childOf(this.whistleMc, "numTxt"), TextField).text = Std.string(cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text.length) + "/18";
			this.selectWhistle = As3.floatOf(Reflect.field(data, "p"));
			this.checkAnimalNum();
		}
		Cursor.useSystem(true);
	}

	// WhistleToolWindow.as:378-383（onInfoChange——字数标随输入 + 复检）
	private function onInfoChange(param1:Event):Void {
		var _loc2_:TextField = cast As3.childOf(this.whistleMc, "infoTxt");
		cast(As3.childOf(this.whistleMc, "numTxt"), TextField).text = Std.string(_loc2_.text.length) + "/18";
		this.checkAnimalNum();
	}

	// WhistleToolWindow.as:385-391（onFocusIn——默认欢迎语占位清空）
	private function onFocusIn(param1:FocusEvent):Void {
		if (cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text == "您可以定义好友访问时动物的欢迎语") {
			cast(As3.childOf(this.whistleMc, "infoTxt"), TextField).text = "";
		}
	}

	// WhistleToolWindow.as:393-396
	private function onRollOver(param1:MouseEvent):Void {
		Cursor.useSystem(true);
	}
}
