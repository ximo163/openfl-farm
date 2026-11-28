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
import mc.model.TinItemsData;
import mc.view.common.BaseWindow;
import shim.As3;

/**
 * mc.control.TinItemCommand —— TinItemCommand.as 逐句对应（issue #88 牧场
 * 命令层真身）：罐头/道具商店（扩展栏）的验价（QB/FB 双通道）、下单与
 * 应答文案分派。原类 final、不继承 EventDispatcher（TinItemCommand.as:14-16）。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/TinItemCommand.as。
 */
@:keep
final class TinItemCommand {
	// TinItemCommand.as:18（m_pending 闸——getTinsInfo 发帖后置位、
	// getTinsInfoFn 应答复位；单例跨用例共享，测试经 @:access 复位）
	private var m_pending:Bool = false;

	// TinItemCommand.as:20
	private var m_preBuyToolType:Int;

	// TinItemCommand.as:22
	private var fr:FRequest;

	// TinItemCommand.as:24
	private var m_mainData:MainData;

	// TinItemCommand.as:26
	private var m_tinsData:TinItemsData;

	// TinItemCommand.as:28（m_targetWinddow——原文即拼错，照抄）
	private var m_targetWinddow:BaseWindow;

	// TinItemCommand.as:30（字段初值 {}）
	private var _postValue:Dynamic = {};

	// TinItemCommand.as:33-43
	public function new() {
		this.fr = FRequest.getInstance();
		this.m_tinsData = MData.getInstance().tinData;
		this.m_mainData = MData.getInstance().mainData;
		this.m_pending = false;
		this.m_preBuyToolType = 0;
		this.m_targetWinddow = null;
	}

	// TinItemCommand.as:46-58（getTinsInfo——m_pending 闸先请求后置位）
	public function getTinsInfo():Void {
		if (this.m_pending == true) {
			return;
		}
		var _loc1_:MainData = MData.getInstance().mainData;
		this.fr.postRequest2("cgi_get_toollist", {
			"ystatus": Reflect.field(_loc1_.host, "yellowstatus"),
			"ylv": Reflect.field(_loc1_.host, "yellowlevel"),
			"plv": _loc1_.expToGrade(Reflect.field(_loc1_.host, "exp"))
		}, this.getTinsInfoFn);
		this.m_pending = true;
		this.m_tinsData.loadingData = true;
	}

	// TinItemCommand.as:60-80（diyBuyVerifyFn——验价应答归并）
	private function diyBuyVerifyFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = {};
		if (As3.hasProp(param1, "code")) {
			EventRecorder.recordSueecssEvent("160944", 0);
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "postValue", this._postValue);
			if (As3.hasProp(param1, "open") && As3.eqString(Reflect.field(param1, "open"), "1")) {
				Reflect.setField(_loc2_, "open", Reflect.field(param1, "open"));
			}
		} else if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160944", 0, 14);
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "errorType", Reflect.field(param1, "errorType"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "errorContent"));
		}
		this.returnFn(_loc2_);
	}

	// TinItemCommand.as:82-101（buyToolFn2——**public** 原文如此；cgi 通道
	// 直购应答：成功弹窗 + 猎手登记 + 重拉）
	public function buyToolFn2(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (Command.getInstance().mainCommand.checkErrorReturn(param1)) {
			return;
		}
		if (Reflect.field(param1, "ecode") == 0) {
			EventRecorder.recordSueecssEvent("160945", 0);
			this.alertWindow("success", "购买成功！");
			Command.getInstance().mainCommand.addMoney(param1);
			_loc2_ = Reflect.field(param1, "post_data");
			if (As3.truthy(Reflect.field(_loc2_, "type")) && Reflect.field(_loc2_, "type") == 106) {
				MData.getInstance().mainData.hunter = {
					"id": Reflect.field(param1, "id"),
					"name": Reflect.field(param1, "name"),
					"t": Reflect.field(param1, "striketime"),
					"used": 1
				};
			}
			MData.getInstance().farmData.reloadUserSeed = true;
			MData.getInstance().mainData.reloadUserMaterial = true;
			this.getTinsInfo();
		} else {
			EventRecorder.recordErrorEvent("160945", 0, 14);
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"), "Exclamation");
		}
	}

	// TinItemCommand.as:115-131（forDNA——DNA 浮层 JS 回调重发上一请求）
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

	// TinItemCommand.as:117-159（returnFn——open=="1" 按 appid 分叉两支付
	// 通道；code==1 转 buyTool；logic/system 弹错）
	private function returnFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.eqString(Reflect.field(param1, "open"), "1")) {
			_loc2_ = {};
			if (As3.intOf(Reflect.field(Reflect.field(param1, "postValue"), "appid")) != 353) {
				Reflect.setField(_loc2_, "payitem", As3.intOf(Reflect.field(Reflect.field(param1, "postValue"), "type")) * 10000
					+ As3.intOf(Reflect.field(Reflect.field(param1, "postValue"), "itemID"))
					+ "-" + Reflect.field(Reflect.field(param1, "postValue"), "number")
					+ "-" + Reflect.field(Reflect.field(param1, "postValue"), "itemName"));
				Reflect.setField(_loc2_, "payType", 1);
				this.fr.postRequest("cgi_pasture_shop_pay", _loc2_, Command.getInstance().mainCommand.onInGamePreCheckSuccess);
			} else {
				Reflect.setField(_loc2_, "shopType", 10);
				Reflect.setField(_loc2_, "itemType", Reflect.field(Reflect.field(param1, "postValue"), "type"));
				Reflect.setField(_loc2_, "itemId", Reflect.field(Reflect.field(param1, "postValue"), "itemID"));
				Reflect.setField(_loc2_, "itemNum", Reflect.field(Reflect.field(param1, "postValue"), "number"));
				Reflect.setField(_loc2_, "payType", 1);
				this.fr.postRequest("cgi_farm_shop_pay", _loc2_, Command.getInstance().mainCommand.onInGamePreCheckSuccess);
			}
			MainData.inGameBuyType = "Item";
			Reflect.setField(MainData.inGameBuyObject, "itemType", Reflect.field(Reflect.field(param1, "postValue"), "type"));
			return;
		}
		if (Reflect.field(param1, "code") == 1) {
			this.buyTool(Reflect.field(Reflect.field(param1, "postValue"), "itemID"), Reflect.field(Reflect.field(param1, "postValue"), "number"),
				Reflect.field(Reflect.field(param1, "postValue"), "type"), Reflect.field(Reflect.field(param1, "postValue"), "userFB"),
				Reflect.field(Reflect.field(param1, "postValue"), "itemName"), Reflect.field(Reflect.field(param1, "postValue"), "FBPrice"),
				Reflect.field(Reflect.field(param1, "postValue"), "win"));
		} else if (Reflect.field(param1, "errorType") == "logic" || Reflect.field(param1, "errorType") == "system") {
			this.alertWindow("error", Reflect.field(param1, "direction"));
		}
	}

	// TinItemCommand.as:161-172（closeBuyWindow——关下单来源窗）
	private function closeBuyWindow():Void {
		if (this.m_targetWinddow == null) {
			return;
		}
		var _loc1_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc1_.window = this.m_targetWinddow;
		ViewControl.getInstance().dispatchEvent(_loc1_);
		this.m_targetWinddow = null;
	}

	// TinItemCommand.as:196-232（verifyQBRequest——appid 353 走农场验价
	// 四键、缺省 358 走 verifyRequest payitem 通道）
	public function verifyQBRequest(param1:Int, param2:Int, param3:Bool = false, param4:String = "", param5:Int = 0, param6:BaseWindow = null,
			param7:Int = 1, param8:Int = 358):Void {
		var _loc9_:String = "";
		var postUrl:Xml = childNamed(xmlNormalize(INI.getInstance().data), "postUrl");
		_loc9_ = postUrl == null ? "" : attrStr(postUrl.get("verifyRequest"));
		this._postValue = null;
		this._postValue = {
			"itemID": param1,
			"type": param2,
			"userFB": param3,
			"itemName": param4,
			"FBPrice": param5,
			"win": param6,
			"number": param7,
			"appid": param8
		};
		var _loc10_:Dynamic = {};
		if (param8 != 353) {
			Reflect.setField(_loc10_, "payitem", param2 * 10000 + param1 + "-" + param7 + "-" + param4);
			this.fr.postRequest(_loc9_, _loc10_, this.diyBuyVerifyFn);
		} else {
			Reflect.setField(_loc10_, "shopType", 10);
			Reflect.setField(_loc10_, "itemType", param2);
			Reflect.setField(_loc10_, "itemId", param1);
			Reflect.setField(_loc10_, "itemNum", param7);
			this.fr.postRequest("cgi_farm_shop_verify", _loc10_, this.diyBuyVerifyFn);
		}
	}

	// TinItemCommand.as:211-269（buyToolFn——FB 下单应答收口，**public**
	// 原文如此；与 DiyItemCommand.buyDiyFn 同构但**无** errorType 尾段）
	public function buyToolFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		var _loc3_:Bool = false;
		if (Reflect.field(param1, "code") == 1) {
			MData.getInstance().farmData.reloadUserSeed = true;
			MData.getInstance().mainData.reloadUserMaterial = true;
			Reflect.setField(param1, "money", -As3.floatOf(Reflect.field(param1, "money")));
			Command.getInstance().mainCommand.addMoney(param1);
			if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
				_loc2_ = Reflect.field(param1, "direction");
			} else {
				_loc2_ = "购买成功";
			}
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
				return;
			}
			if (Reflect.hasField(param1, "direction") && Reflect.field(param1, "direction") != null
				&& StringUtil.trim(Reflect.field(param1, "direction")) != "") {
				this.alertWindow("error", Reflect.field(param1, "direction"));
				return;
			}
		}
	}

	// TinItemCommand.as:272-316（qqBuyToolFn——FB 通道应答归并：code==0
	// 成功块（checkUpdateType==5 触发重进、353 武器长文案）、errorType
	// 网络系超时弹窗、其余透传 code/msg/dnaurl）
	private function qqBuyToolFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		var _loc2_:Dynamic = {};
		if (Reflect.field(param1, "code") == 0) {
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "direction", "购买成功");
			Reflect.setField(_loc2_, "type", this.m_preBuyToolType);
			Reflect.setField(_loc2_, "post_data", Reflect.field(param1, "post_data"));
			MData.getInstance().farmData.reloadUserSeed = true;
			if (Reflect.field(Reflect.field(param1, "post_data"), "checkUpdateType") == 5) {
				Command.getInstance().mainCommand.getCropStatus("0", false);
			}
			if (Reflect.field(Reflect.field(param1, "post_data"), "type") == 10
				&& As3.eqString(Reflect.field(Reflect.field(param1, "post_data"), "appid"), "353")) {
				Reflect.setField(_loc2_, "direction",
					"购买成功+<br>驱赶武器放在扩展场景->武器背包中，<a href='event:gotoWild'><font color='#ff6600'>去查看。</font></a>");
			}
			EventRecorder.recordSueecssEvent("160946", 0);
		} else {
			if (As3.hasProp(param1, "errorType")) {
				_loc3_ = Reflect.field(param1, "errorType");
				if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
					this.alertWindow("error", "请求超时，稍后再试");
				}
			} else {
				Reflect.setField(_loc2_, "code", Reflect.field(param1, "code"));
				Reflect.setField(_loc2_, "direction", Reflect.field(param1, "msg"));
				Reflect.setField(_loc2_, "dnaurl", Reflect.field(param1, "dnaurl"));
			}
			EventRecorder.recordErrorEvent("160946", 0, 14);
		}
		this.buyToolFn(_loc2_);
	}

	// TinItemCommand.as:318-340（getTinsInfoFn——闸复位；网络系错重试链
	// 模板；成功装载罐头表）
	private function getTinsInfoFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		this.m_pending = false;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160943", 0, 14);
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.m_tinsData.shopTinInfoErr = "请求超时，"
					+ "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
		}
		EventRecorder.recordSueecssEvent("160943", 0);
		// AS3 `param1 as Array`——Dynamic 直赋（JSON 数组应答恒命中）
		var _loc2_:Array<Dynamic> = param1;
		this.m_tinsData.addTinItems(_loc2_);
		this.m_tinsData.loadingData = false;
	}

	// TinItemCommand.as:342-370（alertWindow——空文案不弹；url 有值时三键）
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

	// ToolCommand.as:386-427（buyTool——!userFB 走 cgi 直购（猎手 106 /
	// 农场武器 353），userFB 走 fbRequest 12 键）
	public function buyTool(param1:Int, param2:Int, param3:Int, param4:Bool = false, param5:String = "", param6:Int = 0,
			param7:Dynamic = null):Void {
		var _loc8_:Dynamic = null;
		var _loc9_:String = null;
		var _loc10_:Dynamic = null;
		// PORT-NOTE：原文 `param7.data["appid"]` 是动态成员访问——param7 是
		// BaseWindow（真身在窗口片，#88 测试以匿名对象注入 data 物理字段），
		// Reflect 通道在 eval 注入物与 js 真身两侧通吃（DonateAnimalCommand
		// 的 Animal.data 同款）
		if (!param4) {
			if (param3 == 106) {
				_loc8_ = {"id": param1, "type": param3, "number": param2};
				this.fr.postRequest("cgi_buy_guard", _loc8_, this.buyToolFn2);
			}
			if (param3 == 10 && As3.eqString(Reflect.field(Reflect.field(param7, "data"), "appid"), "353")) {
				this.fr.postRequest(INI.getInstance().getPostUrl() + "cgi_farm_buyweapon", {
					"tId": param1,
					"type": param3,
					"number": param2
				}, this.buyToolFn2);
			}
		} else {
			this.m_preBuyToolType = param3;
			_loc9_ = "";
			var postUrl:Xml = childNamed(xmlNormalize(INI.getInstance().data), "postUrl");
			_loc9_ = postUrl == null ? "" : attrStr(postUrl.get("fbRequest"));
			_loc10_ = {};
			if (As3.eqString(Reflect.field(Reflect.field(param7, "data"), "appid"), "353")) {
				Reflect.setField(_loc10_, "app_key", "happyfarm");
			} else {
				Reflect.setField(_loc10_, "app_key", "QQMCZZ");
			}
			Reflect.setField(_loc10_, "payitem", param3 * 10000 + param1 + "-" + param2 + "-" + param5);
			Reflect.setField(_loc10_, "payvalue", 10 * param6 * param2);
			Reflect.setField(_loc10_, "paytype", 0);
			Reflect.setField(_loc10_, "accttype", 4);
			Reflect.setField(_loc10_, "dnatime", 0);
			Reflect.setField(_loc10_, "payinfo", param5);
			Reflect.setField(_loc10_, "dnakey", 0);
			Reflect.setField(_loc10_, "format", "JSON");
			Reflect.setField(_loc10_, "appid", Reflect.field(Reflect.field(param7, "data"), "appid"));
			Reflect.setField(_loc10_, "checkUpdateType", param3);
			this.fr.postRequest(_loc9_, _loc10_, this.qqBuyToolFn);
		}
		this.m_targetWinddow = param7;
	}

	// ----------------------------------------------------------------
	// E4X 等价查询助手（GetCropID 同款模式）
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
