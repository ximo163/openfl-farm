package mc.control;

import com.adobe.utils.StringUtil;
import com.qzone.corelib.js.JSProxy;
import common.INI;
import common.LocalData;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import shim.As3;

/**
 * mc.control.DiyItemCommand —— DiyItemCommand.as 逐句对应（issue #88 牧场
 * 命令层真身）：装饰（DIY）的 QB 验价/FB 下单/DNA 重发与购买应答文案分派。
 * 原类不继承 EventDispatcher（DiyItemCommand.as:14）。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/DiyItemCommand.as。
 */
@:keep
class DiyItemCommand {
	// DiyItemCommand.as:16
	private var _targetWindow:BaseWindow;

	// DiyItemCommand.as:18
	private var mainData:MainData;

	// DiyItemCommand.as:20
	private var fr:FRequest;

	// DiyItemCommand.as:22（字段初值 {}）
	private var _postValue:Dynamic = {};

	// DiyItemCommand.as:24
	private var _preBuyDiyType:Int;

	// DiyItemCommand.as:26
	private var _pending:Bool;

	// DiyItemCommand.as:29-38
	public function new() {
		this.fr = FRequest.getInstance();
		this._pending = false;
		this._preBuyDiyType = 0;
		this._targetWindow = null;
		this.mainData = MData.getInstance().mainData;
	}

	// DiyItemCommand.as:40-66（verifyQBRequest——postUrl.@verifyRequest 验价；
	// _postValue 八键缓存，请求体仅 payitem 一键三段拼接）
	public function verifyQBRequest(param1:Int, param2:Int, param3:Bool = false, param4:String = "", param5:Int = 0,
			param6:BaseWindow = null, param7:Int = 0, param8:Int = 1):Void {
		var _loc9_:String = "";
		var postUrl:Xml = childNamed(xmlNormalize(INI.getInstance().data), "postUrl");
		_loc9_ = postUrl == null ? "" : attrStr(postUrl.get("verifyRequest"));
		this._postValue = null;
		this._postValue = {
			"itemID": param1,
			"type": param2,
			"userFB": param3,
			"diyName": param4,
			"FBPrice": param5,
			"win": param6,
			"exp": param7,
			"number": param8
		};
		var _loc10_:Dynamic = {};
		Reflect.setField(_loc10_, "payitem", param2 * 10000 + param1 + "-" + param8 + "-" + param4);
		this.fr.postRequest(_loc9_, _loc10_, this.diyBuyVerifyFn);
	}

	// DiyItemCommand.as:68-92（diyBuyVerifyFn——验价应答归并成
	// {code, postValue[, open]} 或 {code:0, errorType, direction}）
	private function diyBuyVerifyFn(param1:Dynamic):Void {
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160893", 0, 14);
		}
		var _loc2_:Dynamic = {};
		if (As3.hasProp(param1, "code")) {
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "postValue", this._postValue);
			if (As3.hasProp(param1, "open") && As3.eqString(Reflect.field(param1, "open"), "1")) {
				Reflect.setField(_loc2_, "open", Reflect.field(param1, "open"));
			}
		} else if (As3.hasProp(param1, "errorType")) {
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "errorType", Reflect.field(param1, "errorType"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "errorContent"));
		}
		this.returnFn(_loc2_);
		EventRecorder.recordSueecssEvent("160893", 0);
	}

	// DiyItemCommand.as:94-128（buyDiy——fbRequest 下单 12 键）
	private function buyDiy(param1:Int, param2:Int, param3:Bool = false, param4:String = "", param5:Int = 0,
			param6:BaseWindow = null, param7:Int = 0, param8:Int = 1):Void {
		this._preBuyDiyType = param2;
		var _loc9_:String = "";
		var postUrl:Xml = childNamed(xmlNormalize(INI.getInstance().data), "postUrl");
		_loc9_ = postUrl == null ? "" : attrStr(postUrl.get("fbRequest"));
		var _loc10_:Dynamic = {};
		Reflect.setField(_loc10_, "app_key", "QQMCZZ");
		Reflect.setField(_loc10_, "payitem", param2 * 10000 + param1 + "-" + param8 + "-" + param4);
		Reflect.setField(_loc10_, "payvalue", 10 * param5 * param8);
		Reflect.setField(_loc10_, "paytype", 0);
		Reflect.setField(_loc10_, "accttype", 4);
		Reflect.setField(_loc10_, "dnatime", 0);
		Reflect.setField(_loc10_, "payinfo", param4);
		Reflect.setField(_loc10_, "dnakey", 0);
		Reflect.setField(_loc10_, "format", "JSON");
		Reflect.setField(_loc10_, "itemId", param1);
		Reflect.setField(_loc10_, "exp", param7);
		this.fr.postRequest(_loc9_, _loc10_, this.qqBuyDiyFn);
		this._targetWindow = param6;
	}

	// DiyItemCommand.as:150-178（returnFn——open=="1" 直发 cgi_pasture_shop_pay；
	// code==1 转 buyDiy；logic/system 验价失败弹错）
	private function returnFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.eqString(Reflect.field(param1, "open"), "1")) {
			_loc2_ = {};
			Reflect.setField(_loc2_, "payitem", As3.intOf(Reflect.field(Reflect.field(param1, "postValue"), "type")) * 10000
				+ As3.intOf(Reflect.field(Reflect.field(param1, "postValue"), "itemID"))
				+ "-" + Reflect.field(Reflect.field(param1, "postValue"), "number")
				+ "-" + Reflect.field(Reflect.field(param1, "postValue"), "diyName"));
			Reflect.setField(_loc2_, "payType", 1);
			this.fr.postRequest("cgi_pasture_shop_pay", _loc2_, Command.getInstance().mainCommand.onInGamePreCheckSuccess);
			MainData.inGameBuyType = "DIY";
			Reflect.setField(MainData.inGameBuyObject, "itemID", Reflect.field(Reflect.field(param1, "postValue"), "itemID"));
			Reflect.setField(MainData.inGameBuyObject, "exp", Reflect.field(Reflect.field(param1, "postValue"), "exp"));
			return;
		}
		if (Reflect.field(param1, "code") == 1) {
			this.buyDiy(Reflect.field(Reflect.field(param1, "postValue"), "itemID"), Reflect.field(Reflect.field(param1, "postValue"), "type"),
				Reflect.field(Reflect.field(param1, "postValue"), "userFB"), Reflect.field(Reflect.field(param1, "postValue"), "diyName"),
				Reflect.field(Reflect.field(param1, "postValue"), "FBPrice"), Reflect.field(Reflect.field(param1, "postValue"), "win"),
				Reflect.field(Reflect.field(param1, "postValue"), "exp"), Reflect.field(Reflect.field(param1, "postValue"), "number"));
		} else if (Reflect.field(param1, "errorType") == "logic" || Reflect.field(param1, "errorType") == "system") {
			this.alertWindow("error", Reflect.field(param1, "direction"));
		}
	}

	// DiyItemCommand.as:180-196（forDNA——DNA 浮层 JS 回调重发上一请求，
	// 原位补 dnakey/dnatime）
	public function forDNA(param1:String, param2:String):Void {
		var _loc3_:Dynamic = LocalData.lastRequestValue;
		if (As3.truthy(_loc3_)) {
			Reflect.setField(LocalData.lastRequestValue, "dnakey", param1);
			Reflect.setField(LocalData.lastRequestValue, "dnatime", param2);
		} else {
			LocalData.lastRequestValue = {"dnakey": param1, "dnatime": param2};
		}
		LocalData.lastRequestFn(LocalData.lastRequestUrl, LocalData.lastRequestValue, LocalData.lastRequestHandle);
	}

	// DiyItemCommand.as:198-226（qqBuyDiyFn——FB 下单应答归并：
	// code==0 成功（经验入账 + me 侧 items["1"].id 回写）→ {code:1}，
	// 其余透传 code/msg/dnaurl）
	private function qqBuyDiyFn(param1:Dynamic):Void {
		var _loc3_:Dynamic = null;
		if (As3.hasProp(param1, "160900")) {
			EventRecorder.recordErrorEvent("160900", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160900", 0);
		var _loc2_:Dynamic = {};
		if (Reflect.field(param1, "code") == 0) {
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "direction", "购买成功");
			Reflect.setField(_loc2_, "type", this._preBuyDiyType);
			this.addExp({"addExp": Reflect.field(Reflect.field(param1, "post_data"), "exp")});
			if (this.mainData.me) {
				_loc3_ = this.mainData.items;
				Reflect.setField(Reflect.field(_loc3_, "1"), "id", Reflect.field(Reflect.field(param1, "post_data"), "itemId"));
				this.mainData.items = _loc3_;
				this.mainData.reloadUserItems = true;
			}
		} else {
			Reflect.setField(_loc2_, "code", Reflect.field(param1, "code"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "msg"));
			Reflect.setField(_loc2_, "dnaurl", Reflect.field(param1, "dnaurl"));
		}
		this.buyDiyFn(_loc2_);
	}

	// DiyItemCommand.as:228-256（alertWindow——空文案不弹；url 有值时三键）
	private function alertWindow(param1:String, param2:String, param3:String = null):Void {
		var _loc4_:WindowEvent = null;
		var _loc5_:Dynamic = null;
		if (StringUtil.trim(param2) != "") {
			_loc4_ = new WindowEvent(WindowEvent.OPEN);
			_loc4_.windowName = "AlertWindow";
			_loc5_ = null;
			if (param3 != null && param3.length > 0) {
				_loc5_ = {"type": param1, "text": param2, "url": param3};
			} else {
				_loc5_ = {"type": param1, "text": param2};
			}
			_loc4_.windowArgument = _loc5_;
			ViewControl.getInstance().dispatchEvent(_loc4_);
		}
	}

	// DiyItemCommand.as:209-216（addExp——addExp 键非 0 才入账；
	// `!= 0` 单闸、负值同过，原文如此）
	public function addExp(param1:Dynamic):Void {
		if (As3.hasProp(param1, "addExp") && Reflect.field(param1, "addExp") != 0) {
			Reflect.setField(this.mainData.host, "exp", As3.intOf(Reflect.field(this.mainData.host, "exp")) + As3.intOf(Reflect.field(param1, "addExp")));
			this.mainData.addExp = Reflect.field(param1, "addExp");
		}
	}

	// DiyItemCommand.as:218-344（buyDiyFn——购买应答收口，**public** 原文如此。
	// code==1 成功文案模板；code==100 DNA 浮层早返；code==50 余额不足模板；
	// direction 通道；IOError 系尾段「请求超时，稍后再试」（无句号））
	public function buyDiyFn(param1:Dynamic):Void {
		var _loc4_:String = null;
		var _loc2_:String = null;
		var _loc3_:Bool = false;
		if (Reflect.field(param1, "code") == 1) {
			MData.getInstance().farmData.reloadUserSeed = true;
			Reflect.setField(param1, "money", -As3.floatOf(Reflect.field(param1, "money")));
			Command.getInstance().mainCommand.addMoney(param1);
			if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
				_loc2_ = Reflect.field(param1, "direction");
			} else {
				_loc2_ = "购买成功";
			}
			// `parameters["k"] != undefined` → hasField + 非空双查（AS3
			// null == undefined，值 null 同不进——NPCModel 同款 lessons）
			if (Reflect.hasField(LocalData.parameters, "tinBuySuccessText") && Reflect.field(LocalData.parameters, "tinBuySuccessText") != null) {
				_loc3_ = Reflect.hasField(LocalData.parameters, "tinBuySuccessUrl") && Reflect.field(LocalData.parameters, "tinBuySuccessUrl") != null;
				_loc2_ += "<br>";
				if (_loc3_) {
					_loc2_ += "<a href='event:success'><u>";
				}
				_loc2_ += Reflect.field(LocalData.parameters, "tinBuySuccessText");
				if (_loc3_) {
					_loc2_ += "</u></a>";
				}
			}
			this.alertWindow("success", _loc2_, Reflect.field(LocalData.parameters, "tinBuySuccessUrl"));
			this.closeBuyWindow();
			EventRecorder.recordSueecssEvent("160933", 0);
		} else {
			if (Reflect.field(param1, "code") == 100) {
				JSProxy.showDNA(Reflect.field(param1, "dnaurl"), this.forDNA);
				return;
			}
			if (Reflect.field(param1, "code") == 50) {
				_loc2_ = "余额不足";
				if (Reflect.hasField(LocalData.parameters, "tinBuyQDText") && Reflect.field(LocalData.parameters, "tinBuyQDText") != null) {
					_loc3_ = Reflect.hasField(LocalData.parameters, "tinBuyQDUrl") && Reflect.field(LocalData.parameters, "tinBuyQDUrl") != null;
					_loc2_ += "<br>";
					if (_loc3_) {
						_loc2_ += "<a href='event:addMoney'><u>";
					}
					_loc2_ += Reflect.field(LocalData.parameters, "tinBuyQDText");
					if (_loc3_) {
						_loc2_ += "</u></a>";
					}
				}
				this.alertWindow("error", _loc2_, Reflect.field(LocalData.parameters, "tinBuyQDUrl"));
				EventRecorder.recordErrorEvent("160933", 0, 14);
				return;
			}
			// `param1["direction"] != undefined` → 同上双查
			if (Reflect.hasField(param1, "direction") && Reflect.field(param1, "direction") != null
				&& StringUtil.trim(Reflect.field(param1, "direction")) != "") {
				this.alertWindow("error", Reflect.field(param1, "direction"));
				EventRecorder.recordErrorEvent("160933", 0, 14);
				return;
			}
		}
		if (As3.hasProp(param1, "errorType")) {
			_loc4_ = Reflect.field(param1, "errorType");
			if (_loc4_ == "IOError" || _loc4_ == "httpStatus" || _loc4_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
				EventRecorder.recordErrorEvent("160933", 0, 14);
			}
		}
	}

	// DiyItemCommand.as:346-357（closeBuyWindow——关下单来源窗）
	private function closeBuyWindow():Void {
		if (this._targetWindow == null) {
			return;
		}
		var _loc1_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc1_.window = this._targetWindow;
		ViewControl.getInstance().dispatchEvent(_loc1_);
		this._targetWindow = null;
	}

	// ----------------------------------------------------------------
	// E4X 等价查询助手（GetCropID 同款模式：Document → firstElement 穿透、
	// postUrl 子元素、属性缺失 → 空串）
	// ----------------------------------------------------------------

	private static function xmlNormalize(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	private static function childNamed(parent:Xml, name:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// E4X XMLList→String 的属性上下文：缺失属性 String 化 ""
	private static function attrStr(s:String):String {
		return s == null ? "" : s;
	}
}
