package mc.control;

import common.LocalData;
import common.MaterialLib;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.model.FarmData;
import mc.model.MData;
import mc.view.common.ConfirmWindow;
import mc.view.farm.GetCropID;
import mc.view.farm.animals.Animal;
import mc.view.farm.land.Pasturelands;
import mc.view.main.windowControl.WControl;
import openfl.events.Event;
import shim.As3;

/**
 * mc.control.DonateAnimalCommand —— DonateAnimalCommand.as 逐句对应
 * （issue #88 牧场命令层真身）：爱心捐赠——状态守卫 + 确认窗 +
 * cgi_donate_animal 请求与应答分派。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/DonateAnimalCommand.as。
 */
@:keep
class DonateAnimalCommand {
	// DonateAnimalCommand.as:18
	private static var _instance:DonateAnimalCommand = null;

	// DonateAnimalCommand.as:22
	private var _targetAnimal:Animal;

	// DonateAnimalCommand.as:24
	private var _donate_confirm:ConfirmWindow;

	// DonateAnimalCommand.as:26
	private var _fr:FRequest;

	// DonateAnimalCommand.as:27
	private var _isDonating:Bool;

	// DonateAnimalCommand.as:29
	private var _farmData:FarmData;

	public function new() {
		// DonateAnimalCommand.as:33-41
		this._donate_confirm = null;
		this._fr = FRequest.getInstance();
		this._isDonating = false;
		this._targetAnimal = null;
		this._farmData = MData.getInstance().farmData;
	}

	// DonateAnimalCommand.as:43-48（懒单例——无实例化守卫，原文如此）
	public static function getInstance():DonateAnimalCommand {
		if (_instance != null) {
			return _instance;
		}
		_instance = new DonateAnimalCommand();
		return _instance;
	}

	// DonateAnimalCommand.as:51-60
	private function donateRequest(param1:Int):Void {
		if (this._isDonating) {
			return;
		}
		var _loc2_:Dynamic = {"serial": param1};
		this._fr.postRequest("cgi_donate_animal", _loc2_, this.donateResponse);
		this._isDonating = true;
	}

	// DonateAnimalCommand.as:62-120
	public function donateAnimal(param1:Animal):Void {
		var _loc3_:String = null;
		var _loc4_:Dynamic = null;
		// PORT-NOTE：原文 `param1.data` 是 AS3 动态成员访问；Animal 真身
		// 归场景片（stub 的 data getter 是签名面空壳），eval 单测以匿名
		// 对象注入 data 物理字段——Reflect 通道两侧通吃（AS3 成员查找本
		// 就是动态的）
		if (param1 == null || Reflect.field(param1, "data") == null) {
			return;
		}
		this._targetAnimal = param1;
		var _loc2_:Int = As3.intOf(Reflect.field(Reflect.field(param1, "data"), "status"));
		if (_loc2_ == FarmData.ANIMAL_SHENGCHAN) {
			this._farmData.farmOperate = {
				"text": "生产中动物不能操作！",
				"type": "animal",
				"serial": Reflect.field(Reflect.field(param1, "data"), "serial")
			};
		} else if (_loc2_ == FarmData.ANIMAL_SHOUHUO) {
			this._farmData.farmOperate = {
				"text": "成熟动物请收获！",
				"type": "animal",
				"serial": Reflect.field(Reflect.field(param1, "data"), "serial")
			};
		} else {
			_loc4_ = GetCropID.getAnimalInfo(Reflect.field(Reflect.field(param1, "data"), "cId"));
			// E4X `.@price / 2`：属性串数值 coercion 后减半（price="700"
			// → 350），拼串走 AS3 String(Number) 整值无小数点
			_loc3_ = "动物还没有成熟，爱心捐赠将获得感谢金<b><font color=\"#4DA337\">"
				+ Std.string(As3.floatOf(cast(_loc4_, Xml).get("price")) / 2)
				+ "</font></b>金币。<BR/>您确定要这么做吗？<BR/>温馨提示：爱心捐赠不获得经验。";
			if (this._donate_confirm == null) {
				this._donate_confirm = new ConfirmWindow();
				this._donate_confirm.width = 440;
				this._donate_confirm.titleIMG = MaterialLib.getInstance().getClass("DonateTitle");
			}
			this._donate_confirm.data = {"text": _loc3_};
			this._donate_confirm.confirmFn = this.onConfirmDonate;
			this._donate_confirm.confirmEnable = true;
			WControl.open(this._donate_confirm);
		}
	}

	// DonateAnimalCommand.as:105-126
	private function donateResponse(param1:Dynamic):Void {
		this._isDonating = false;
		if (param1 == null) {
			return;
		}
		var _loc2_:MainCommand = Command.getInstance().mainCommand;
		if (As3.hasProp(param1, "errorCode") && As3.hasProp(param1, "errorContent")) {
			_loc2_.floatWindow(Reflect.field(param1, "errorContent"));
			EventRecorder.recordErrorEvent("160934", 0, 14);
			return;
		}
		if (As3.hasProp(param1, "cId") && As3.hasProp(param1, "direction") && As3.hasProp(param1, "money")) {
			EventRecorder.recordSueecssEvent("160934", 0);
			_loc2_.addMoney(param1);
			_loc2_.floatWindow(Reflect.field(param1, "direction"));
			this.onDonateSuccess(Reflect.field(param1, "cId"), Reflect.field(param1, "serial"));
		}
	}

	// DonateAnimalCommand.as:128-139
	private function onConfirmDonate():Void {
		if (this._donate_confirm == null) {
			return;
		}
		if (this._targetAnimal == null || Reflect.field(this._targetAnimal, "data") == null) {
			return;
		}
		this.donateRequest(As3.intOf(Reflect.field(Reflect.field(this._targetAnimal, "data"), "serial")));
	}

	// DonateAnimalCommand.as:141-161
	private function onDonateSuccess(param1:Int, param2:Int):Void {
		if (param1 == 0 || param2 == 0) {
			return;
		}
		if (this._targetAnimal == null || Reflect.field(this._targetAnimal, "data") == null) {
			return;
		}
		if (param1 != Reflect.field(Reflect.field(this._targetAnimal, "data"), "cId")
			|| param2 != Reflect.field(Reflect.field(this._targetAnimal, "data"), "serial")) {
			return;
		}
		var _loc3_:Pasturelands = cast LocalData.plands;
		if (_loc3_ != null) {
			_loc3_.removeAnimal(this._targetAnimal);
		}
		ViewControl.getInstance().dispatchEvent(new Event("animal_change"));
	}
}
