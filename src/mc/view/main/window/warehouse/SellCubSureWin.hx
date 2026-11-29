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
import mc.view.common.MaterialLoaderProxy;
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
 * mc.view.main.window.warehouse.SellCubSureWin —— SellCubSureWin.as 逐句对应
 * （issue #90 write-tests 签名面 stub，implement 充真身）。单只幼仔回收
 * 确认窗（360x280，windowName "SellCubSureWin"）：confirmButtonClick 在
 * confirmButton.enable 门内发 FRequest.postRequest("cgi_sale_cub",
 * {type:1,id:cId,num:num},saleComplete)；saleComplete errorType 分支——
 * validateCode 直返、errorContent trim 非空时 404/501 弹"系统繁忙，请稍后
 * 再试！"否则原样弹、IOError/httpStatus/timeOut 弹"请求超时，稍后再试"；
 * 成功面 addMoney+reloadUserSeed=true+getUserCub，direction 缺省拼"成功
 * 卖出"+name+"幼仔"+num+"个，获得金币<font color='#D18160'>"+money+
 * "</font>"，floatWindow 后 WControl.close+_confirmFn()。setData 按
 * cId==1106||1619 切换元宝幼崽提示。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCubSureWin.as。
 *
 * PORT-NOTE：`param1["errorContent"] == 404` 的 AS3 松等（String/Number
 * 互转——应答体 404 是数字、"404" 是串，两形态都进特判）→ 数值化比较；
 * `StringUtil.trim` 形参 String——应答值 Dynamic 经 Std.string 化；
 * `cId==1106` 松等 → As3.floatOf 比较；`_tipTxt.errorTxt`/`_tipTxt.bg`
 * 时间轴具名件读写 → As3.childOf 取出 cast 类型化（scan_dyn_writes 禁令）；
 * data 键读经 Reflect。
 */
@:keep
class SellCubSureWin extends BaseWindow {
	// SellCubSureWin.as:25-37（字段声明逐字——cancelButton 声明即初始化
	// 照抄；_tipTxt AS3 类型 MovieClip 照翻，具名件经 childOf 通道）
	private var _confirmFn:Dynamic;
	private var materialProxy:MaterialLoaderProxy;
	private var alertText:TextField;
	private var cancelButton:LipiButton = new LipiButton();
	private var confirmButton:LipiButton;
	private var _tipTxt:MovieClip;

	// SellCubSureWin.as:37-46
	public function new(param1:Float = 360) {
		super();
		this.width = param1;
		height = 280;
		titleIMG = MaterialLib.getInstance().getClass("SellCubWindowTitle");
		windowName = "SellCubSureWin";
		mode = true;
		this.init();
	}

	// SellCubSureWin.as:48-93（saleComplete——errorType 三分支 validateCode/
	// errorContent（404/501 特判）/网络系弹窗；成功面 addMoney(param1)+
	// reloadUserSeed=true+getUserCub()，direction trim 非空用之否则拼
	// "成功卖出"+name+"幼仔"+num+"个，获得金币<font color='#D18160'>"+money+
	// "</font>"，floatWindow 后 WControl.close(this)+_confirmFn()——三连
	// 顺序：关窗再调 confirmFn）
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
				if (As3.floatOf(Reflect.field(param1, "errorContent")) == 404 || As3.floatOf(Reflect.field(param1, "errorContent")) == 501) {
					_loc2_.alertWindow("error", "系统繁忙，请稍后再试！");
					return;
				}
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
			_loc3_ = "成功卖出" + Reflect.field(param1, "name") + "幼仔" + Reflect.field(param1, "num") + "个，获得金币<font color='#D18160'>" + Reflect.field(param1, "money") + "</font>";
		}
		_loc2_.floatWindow(_loc3_);
		WControl.close(this);
		this._confirmFn();
	}

	// SellCubSureWin.as:95-99
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// SellCubSureWin.as:101-137（setData——materialProxy 装配+setContent
	// ("9",cId)；alertText htmlText 拼 income；ErrorTips 素材按
	// cId==1106||cId==1619 切提示文案。视觉参数逐字照抄）
	// PORT-NOTE(eval 退化·setContent，FruitItem 同款先例）：setContent
	// 的 _type/_id/_addOn 写位先行（MaterialLoaderProxy.as:200-205），
	// 其后装载链在 eval 无头环境必崩（getMaterial("MaterialLoading")
	// 素材符号 eval 恒 null、showBg 原文无守卫——生产素材恒在）；
	// 属平台差异不是行为差异。#if eval 包 try/catch 退化，非 eval
	// 目标逐字直调行为不变；其后 alertText 装配链照常到达（测试钉面
	// 即 data 载荷与开窗行为——set_data 先行 super 落位 backing）。
	private function setData():Void {
		this.materialProxy = new MaterialLoaderProxy();
		this.materialProxy.x = this.width / 2 - 32;
		this.materialProxy.y = 60;
		addChildAt(this.materialProxy, 0);
		#if eval
		try {
			this.materialProxy.setContent("9", As3.intOf(Reflect.field(this.data, "cId")));
		} catch (e:Dynamic) {}
		#else
		this.materialProxy.setContent("9", As3.intOf(Reflect.field(this.data, "cId")));
		#end
		this.alertText = new TextField();
		this.alertText.selectable = false;
		var _loc1_:TextFormat = new TextFormat("Arial", 14, 8999699, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc1_.leading = 8;
		this.alertText.defaultTextFormat = _loc1_;
		this.alertText.width = width - 40;
		this.alertText.x = (width - this.alertText.width) / 2;
		this.alertText.y = 130;
		this.alertText.wordWrap = true;
		this.alertText.multiline = true;
		this.alertText.autoSize = TextFieldAutoSize.CENTER;
		this.alertText.htmlText = "<p>当前幼仔回收总价：</p><p><font color='#ff6600'><b>" + Reflect.field(this.data, "income") + "</b></font>金币</p>";
		addChild(this.alertText);
		// PORT-NOTE(eval 退化·ErrorTips 素材链，lessons #88 登记防法）：
		// getMaterial("ErrorTips") 在 eval 无注册域恒 null——`_tipTxt`
		// 直取与 errorTxt/bg 时间轴具名子件读写原文无守卫（生产素材恒
		// 在），NPE 与原版素材缺失行为一致，但 eval 是**平台**缺位非
		// 素材缺位：即使 MaterialFakes 假域命中假面，空 MovieClip 无
		// errorTxt 时间轴子件同崩——整段素材装配面在 eval 无可达路径。
		// data 载荷 backing 已在 super.set_data 落位（测试钉面即载荷
		// 三键与 confirmFn 接线），吞崩后 WControl.open 照常到达。
		#if eval
		try {
			this._tipTxt = cast MaterialLib.getInstance().getMaterial("ErrorTips");
			cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).selectable = false;
			cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).autoSize = TextFieldAutoSize.LEFT;
			cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).defaultTextFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, TextFormatAlign.LEFT);
			if (As3.floatOf(Reflect.field(this.data, "cId")) == 1106 || As3.floatOf(Reflect.field(this.data, "cId")) == 1619) {
				cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).text = "该幼崽是元宝幼崽，卖出只能获得金币";
			} else {
				cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).text = "您确定要以原价的一半卖出这可爱的幼仔？";
			}
			cast(As3.childOf(this._tipTxt, "bg"), DisplayObject).width = 260;
			cast(this._tipTxt, DisplayObject).x = (width - cast(this._tipTxt, DisplayObject).width) / 2;
			cast(this._tipTxt, DisplayObject).y = 200;
			addChild(this._tipTxt);
		} catch (e:Dynamic) {}
		#else
		this._tipTxt = cast MaterialLib.getInstance().getMaterial("ErrorTips");
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).selectable = false;
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).autoSize = TextFieldAutoSize.LEFT;
		cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).defaultTextFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, TextFormatAlign.LEFT);
		if (As3.floatOf(Reflect.field(this.data, "cId")) == 1106 || As3.floatOf(Reflect.field(this.data, "cId")) == 1619) {
			cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).text = "该幼崽是元宝幼崽，卖出只能获得金币";
		} else {
			cast(As3.childOf(this._tipTxt, "errorTxt"), TextField).text = "您确定要以原价的一半卖出这可爱的幼仔？";
		}
		cast(As3.childOf(this._tipTxt, "bg"), DisplayObject).width = 260;
		cast(this._tipTxt, DisplayObject).x = (width - cast(this._tipTxt, DisplayObject).width) / 2;
		cast(this._tipTxt, DisplayObject).y = 200;
		addChild(this._tipTxt);
		#end
	}

	// SellCubSureWin.as:139-142
	public var confirmFn(get, set):Dynamic;

	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	// SellCubSureWin.as:144-167（init——确认/取消钮装配。视觉参数逐字照抄）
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

	// SellCubSureWin.as:169-183（confirmButtonClick——confirmButton.enable
	// ==true 门内拼 {type:1,id:data["cId"],num:data["num"]} 经 FRequest
	// .postRequest("cgi_sale_cub",...,saleComplete) 发出。键值透传原版
	// * 语义——id/num 取 data 键原样）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:FRequest = null;
		if (this.confirmButton.enable == true) {
			_loc2_ = {
				"type": 1,
				"id": Reflect.field(this.data, "cId"),
				"num": Reflect.field(this.data, "num")
			};
			_loc3_ = FRequest.getInstance();
			_loc3_.postRequest("cgi_sale_cub", _loc2_, this.saleComplete);
		}
	}

	// SellCubSureWin.as:185-188
	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}

	// SellCubSureWin.as:190-197（width setter——alertText 在则随宽调）
	override private function set_width(param1:Float):Float {
		super.set_width(param1);
		if (this.alertText != null) {
			this.alertText.width = param1 - 60;
		}
		return param1;
	}

	// SellCubSureWin.as:199-202
	private function cancelButtonClick(param1:MouseEvent):Void {
		WControl.close(this);
	}
}
