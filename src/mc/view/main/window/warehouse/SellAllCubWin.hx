package mc.view.main.window.warehouse;

import com.adobe.utils.StringUtil;
import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.Command;
import mc.control.MainCommand;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.model.MData;
import mc.view.common.BaseWindow;
import mc.view.main.windowControl.WControl;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.warehouse.SellAllCubWin —— SellAllCubWin.as 逐句对应
 * （issue #90 write-tests 签名面 stub，implement 充真身）。全部幼仔回收
 * 确认窗（360x210，windowName "SellCubSureWin"——原版与单只窗同名的
 * 怪癖照抄）：confirmButtonClick 在 confirmButton.enable 门内发
 * FRequest.postRequest("cgi_sale_cub",{type:0},saleComplete)——与
 * SellCubSureWin 的单只 type:1 相对；saleComplete errorType 分支同型但
 * **无 404/501 特判**（原版差异：SellCubSureWin 有、本类无）；成功面
 * direction 缺省拼"成功卖出所有幼仔，获得金币<font color='#D18160'>"+
 * money+"</font>"；saleComplete **不调 _confirmFn**（与 SellCubSureWin
 * 差异，原版如此）；提示文案固定"您确定要以原价的一半卖出全部幼仔？"）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellAllCubWin.as。
 *
 * PORT-NOTE：`StringUtil.trim` 形参 String——应答值 Dynamic 经
 * Std.string 化；`_tipTxt.errorTxt`/`_tipTxt.bg` 时间轴具名件读写 →
 * As3.childOf 取出 cast 类型化（scan_dyn_writes 禁令）；data 键读经
 * Reflect。
 */
@:keep
class SellAllCubWin extends BaseWindow {
	// SellAllCubWin.as:24-35（字段声明逐字——cancelButton 声明即初始化
	// 照抄；_tipTxt AS3 类型 MovieClip 照翻，具名件经 childOf 通道）
	private var _confirmFn:Dynamic;
	private var alertText:TextField;
	private var cancelButton:LipiButton = new LipiButton();
	private var confirmButton:LipiButton;
	private var _tipTxt:MovieClip;

	// SellAllCubWin.as:34-43
	public function new(param1:Float = 360) {
		super();
		this.width = param1;
		height = 210;
		titleIMG = MaterialLib.getInstance().getClass("SellCubWindowTitle");
		windowName = "SellCubSureWin";
		mode = true;
		this.init();
	}

	// SellAllCubWin.as:45-84（saleComplete——errorType 三分支 validateCode/
	// errorContent（**无 404/501 特判**，与 SellCubSureWin 差异）/网络系
	// 弹窗；成功面 addMoney+reloadUserSeed=true+getUserCub()，direction
	// trim 非空用之否则拼"成功卖出所有幼仔，获得金币<font color='#D18160'>
	// "+money+"</font>"，floatWindow 后 WControl.close(this)——**不调
	// _confirmFn**）
	private function saleComplete(param1:Dynamic):Void {
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc2_:MainCommand = Command.getInstance().mainCommand;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160958", 0, 14);
			_loc4_ = Reflect.field(param1, "errorType");
			if (_loc4_ == "validateCode") {
				return;
			}
			if (As3.hasProp(param1, "errorContent") && StringUtil.trim(Std.string(Reflect.field(param1, "errorContent"))) != "") {
				_loc2_.alertWindow("error", Std.string(Reflect.field(param1, "errorContent")));
				return;
			}
			if (_loc4_ == "IOError" || _loc4_ == "httpStatus" || _loc4_ == "timeOut") {
				_loc2_.alertWindow("error", "请求超时，稍后再试");
				return;
			}
			return;
		}
		EventRecorder.recordSueecssEvent("160958", 0);
		_loc2_.addMoney(param1);
		MData.getInstance().farmData.reloadUserSeed = true;
		_loc2_.getUserCub();
		if (As3.hasProp(param1, "direction") && StringUtil.trim(Std.string(Reflect.field(param1, "direction"))) != "") {
			_loc3_ = Std.string(Reflect.field(param1, "direction"));
		} else {
			_loc3_ = "成功卖出所有幼仔，获得金币<font color='#D18160'>" + Reflect.field(param1, "money") + "</font>";
		}
		_loc2_.floatWindow(_loc3_);
		WControl.close(this);
	}

	// SellAllCubWin.as:86-90
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// SellAllCubWin.as:92-116（setData——alertText htmlText 拼 income；
	// ErrorTips 素材固定文案"您确定要以原价的一半卖出全部幼仔？"——无
	// cId 分支（与 SellCubSureWin 差异）。视觉参数逐字照抄）
	private function setData():Void {
		this.alertText = new TextField();
		this.alertText.selectable = false;
		var _loc1_:TextFormat = new TextFormat("Arial", 14, 8999699, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc1_.leading = 8;
		this.alertText.defaultTextFormat = _loc1_;
		this.alertText.width = width - 40;
		this.alertText.x = (width - this.alertText.width) / 2;
		this.alertText.y = 50;
		this.alertText.wordWrap = true;
		this.alertText.multiline = true;
		this.alertText.autoSize = TextFieldAutoSize.CENTER;
		this.alertText.htmlText = "<p>当前幼仔回收总价：</p><p><font color='#ff6600'><b>" + Reflect.field(this.data, "income") + "</b></font>金币</p>";
		addChild(this.alertText);
		this._tipTxt = cast MaterialLib.getInstance().getMaterial("ErrorTips");
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).selectable = false;
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).autoSize = TextFieldAutoSize.LEFT;
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).defaultTextFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, TextFormatAlign.LEFT);
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).text = "您确定要以原价的一半卖出全部幼仔？";
		cast(As3.childOf(this._tipTxt, "bg"), DisplayObject).width = 260;
		cast(this._tipTxt, DisplayObject).x = (width - cast(this._tipTxt, DisplayObject).width) / 2;
		cast(this._tipTxt, DisplayObject).y = this.height - 80;
		addChild(this._tipTxt);
	}

	// SellAllCubWin.as:118-121
	public var confirmFn(get, set):Dynamic;

	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	// SellAllCubWin.as:123-146（init——确认/取消钮装配。视觉参数逐字照抄）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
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
		this.cancelButton.bgAlpha = 0;
		this.cancelButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		this.cancelButton.width = 64;
		this.cancelButton.height = 25;
		this.cancelButton.x = width / 2 + 10;
		this.cancelButton.y = height - 45;
		this.cancelButton.label = "取消";
		this.cancelButton.textColor = 16777215;
		this.cancelButton.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(this.cancelButton);
	}

	// SellAllCubWin.as:148-158（confirmButtonClick——confirmButton.enable
	// ==true 门内拼 {"type":0} 经 FRequest.postRequest("cgi_sale_cub",...,
	// saleComplete) 发出——type 0 是全部卖出，区别于 SellCubSureWin 的 1）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:FRequest = null;
		if (this.confirmButton.enable == true) {
			_loc2_ = {"type": 0};
			_loc3_ = FRequest.getInstance();
			_loc3_.postRequest("cgi_sale_cub", _loc2_, this.saleComplete);
		}
	}

	// SellAllCubWin.as:160-163
	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}

	// SellAllCubWin.as:165-172（width setter——alertText 在则随宽调）
	override private function set_width(param1:Float):Float {
		super.set_width(param1);
		if (this.alertText != null) {
			this.alertText.width = param1 - 60;
		}
		return param1;
	}

	// SellAllCubWin.as:174-177
	private function cancelButtonClick(param1:MouseEvent):Void {
		WControl.close(this);
	}
}
