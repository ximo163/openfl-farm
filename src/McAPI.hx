package;

import com.qzone.corelib.net.RSLManager;
import common.CommonData;
import common.INI;
import common.MaterialLib;
import mc.api.EmptyWindow;
import mc.api.WildCommand;
import mc.api.WildData;
import mc.control.Command;
import mc.control.MainCommand;
import mc.control.Version;
import mc.fBridge.FRequest;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ProductData;
import mc.view.common.BaseWindow;
import mc.view.common.ConfirmWindow;
import mc.view.farm.GetCropID;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.system.ApplicationDomain;

/**
 * McAPI —— McAPI.as 逐句对应（issue #93）。牧场对活动模块（野外/野兽）
 * 的 API 门面：INI postUrl 三通道请求路由（commonFarm/commonNc/url）、
 * moduleList2 野生物件 URL 拼装、MainData 三个变更事件向 EvtAPI 常量的
 * 改名转发、WControl/TipControl/Cursor/MaterialLib 的 UI 委托面。
 * legacy/decompiled/Master2_v_142/scripts/McAPI.as。
 *
 * PORT-NOTE：原文 `implements IGameAPI`（mc/api/IGameAPI.as）——IGameAPI
 * 属 activities 切割模块（spec/modules/activities.json，未移植，见
 * inventory-ui.json 注「翻译本模块时如需请按 deviations 流程提请裁决」），
 * 不声明 implements；接口归属须经 deviations 裁决。
 * PORT-NOTE(E4X)：ctor 的 INI data.postUrl.@commonFarm/@commonNc/@url
 * 三属性读是 E4X——手译为 xmlNormalize/childNamed/attrStr 链
 * （INI.getPostUrl/MainCommand.getModule2Url 同款元件）；E4X 空 XMLList
 * 的 String 化落空串（缺失属性=""）。
 * PORT-NOTE（ctor 序）：原文在 super() 之前赋值 fr/三通道串（AS3 允许，
 * 不触碰 this 的显示链）；Haxe super() 必须首句，顺移到 super 后——
 * 四个赋值不依赖 super 完成的状态，语义不变。
 */
@:keep
class McAPI extends EventDispatcher {
	// McAPI.as:33
	private static var instance:McAPI;

	// McAPI.as:35-57
	private var _wildData:WildData;
	private var _commonMc:String;
	private var _farmData:FarmData;
	private var _commonNc:String;
	private var _fr:FRequest;
	private var _iniData:Xml;
	private var _productData:ProductData;
	private var _mainData:MainData;
	private var _mainCommand:MainCommand;
	private var _commurl:String;
	private var fr:FRequest;
	private var _wildCmd:WildCommand;

	// McAPI.as:59-85
	public function new() {
		super();
		this.fr = FRequest.getInstance();
		this._commurl = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "postUrl"), "commonFarm");
		this._commonNc = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "postUrl"), "commonNc");
		this._commonMc = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "postUrl"), "url");
		this._fr = FRequest.getInstance();
		this._farmData = MData.getInstance().farmData;
		this._mainData = MData.getInstance().mainData;
		this._productData = MData.getInstance().productData;
		this._mainCommand = Command.getInstance().mainCommand;
		this._wildData = WildData.getInstance();
		this._wildCmd = WildCommand.getInstance();
		this._mainData.addEventListener(MainData.HOST_CHANGE, function(e:Event):Void {
			dispatchEvent(new Event(EvtAPI.HOST_CHANGE));
		});
		this._mainData.addEventListener(MainData.HUNTER_CHANGE, function(e:Event):Void {
			dispatchEvent(new Event(EvtAPI.HUNTER_CHANGE));
		});
		this._mainData.addEventListener(MainData.CURRENT_USER_CHANGE, function(e:Event):Void {
			dispatchEvent(new Event(EvtAPI.CURRENT_USER_CHANGE));
		});
	}

	// McAPI.as:87-94
	public static function getInstance():McAPI {
		if (instance == null) {
			instance = new McAPI();
		}
		return instance;
	}

	// McAPI.as:96-99
	public function hideTip():Void {
		TipControl.hide();
	}

	// McAPI.as:101-104
	public var cursorName(get, never):String;

	private function get_cursorName():String {
		return Cursor.name;
	}

	// McAPI.as:106-109
	public function useSystemCurosr(param1:Bool):Void {
		Cursor.useSystem(param1);
	}

	// McAPI.as:111-114
	public function getFriendByFid(param1:Int):Dynamic {
		return this._mainCommand.getFriendByFid(param1);
	}

	// McAPI.as:116-119（`as BaseWindow` → isOfType 门 + cast，类型不符落
	// null——FarmLite/WelcomeController 同款先例）
	public function close(param1:Sprite):Void {
		WControl.close(Std.isOfType(param1.parent.parent, BaseWindow) ? cast(param1.parent.parent, BaseWindow) : null);
	}

	// McAPI.as:121-124
	public function jsonDecode(param1:String):Dynamic {
		return com.adobe.serialization.json.JSON.decode(param1);
	}

	// McAPI.as:126-129（**恒写 true**，参数不读——与 reloadUserCrop 的
	// 直写不对称是原文形态）
	public var reloadUserSeed(never, set):Bool;

	private function set_reloadUserSeed(param1:Bool):Bool {
		this._farmData.reloadUserSeed = true;
		return param1;
	}

	// McAPI.as:131-134
	public function requestClass(param1:String, param2:Dynamic, param3:String = null, param4:Dynamic = null):Void {
		RSLManager.getInstance().requestClass(param1, param2, param3, param4);
	}

	// McAPI.as:136-139
	public var hostFid(get, never):String;

	private function get_hostFid():String {
		return this._mainData.hostFid;
	}

	// McAPI.as:141-144
	public var cursorArgument(get, never):Dynamic;

	private function get_cursorArgument():Dynamic {
		return Cursor.cursorArgument;
	}

	// McAPI.as:146-166（`xxx["url"]`/`param2["id"]` Dynamic 键取走
	// Reflect.field；String + 值 的拼接依赖左操作数 String 定型）
	public function getURL(param1:String, param2:Dynamic = null):String {
		var _loc3_:String = null;
		if (param1 == "wildanimal") {
			var url:String = Reflect.field(MainCommand.getModule2Url("wildanimal"), "url");
			_loc3_ = url + "wildanimal_" + Reflect.field(param2, "id") + ".swf";
		} else if (param1 == "wildaction") {
			_loc3_ = Reflect.field(MainCommand.getModule2Url("wildaction"), "url");
		} else if (param1 == "wildaweapon") {
			var url:String = Reflect.field(MainCommand.getModule2Url("wildaweapon"), "url");
			_loc3_ = url + "weapon" + Reflect.field(param2, "id") + ".swf";
		} else if (param1 == "drop9") {
			_loc3_ = Reflect.field(MainCommand.getModule2Url("drop9"), "url");
		}
		return _loc3_;
	}

	// McAPI.as:168-171
	public function openForName(param1:String, param2:Dynamic = null):Void {
		WControl.openForName(param1, param2);
	}

	// McAPI.as:173-176
	public function setUser(param1:Dynamic):Void {
		this._mainCommand.setUser(param1);
	}

	// McAPI.as:178-181
	public function setCursor(param1:String, param2:Dynamic = null, param3:String = null):Void {
		Cursor.setAPICurosr(param1, param2, param3);
	}

	// McAPI.as:183-186/:269-272
	public var iniData(get, set):Xml;

	private function set_iniData(param1:Xml):Xml {
		this._iniData = param1;
		return param1;
	}

	private function get_iniData():Xml {
		return this._iniData;
	}

	// McAPI.as:188-191
	public function showTip(param1:String, param2:Dynamic):Void {
		TipControl.show(param1, param2);
	}

	// McAPI.as:193-198（param1.width/height 是 Number——AS3 隐式 int 截断
	// 进 EmptyWindow 的 int 形参；param3/param4/param5 原文收了不用）
	public function open(param1:Sprite, param2:String, param3:String = "", param4:Dynamic = null, param5:Dynamic = null):Void {
		var _loc6_:EmptyWindow = new EmptyWindow(param2, shim.As3.intOf(param1.width), shim.As3.intOf(param1.height));
		_loc6_.setContent(param1);
		WControl.open(_loc6_);
	}

	// McAPI.as:200-203
	public function openShop(param1:Int):Void {
		WControl.openForName("shop", {"tabSelected": param1});
	}

	// McAPI.as:205-208
	public var reloadUserCrop(never, set):Bool;

	private function set_reloadUserCrop(param1:Bool):Bool {
		this._mainData.reloadUserCrop = param1;
		return param1;
	}

	// McAPI.as:210-213
	public function pushToMaterialLib(param1:ApplicationDomain):Void {
		MaterialLib.getInstance().push(param1);
	}

	// McAPI.as:215-218
	public function isMe():Bool {
		return this._mainData.me;
	}

	// McAPI.as:220-223
	public function alertWindow(param1:String, param2:String, param3:Bool = false):Void {
		this._mainCommand.alertWindow(param1, param2, param3);
	}

	// McAPI.as:225-228
	public var friendFid(get, never):String;

	private function get_friendFid():String {
		return this._mainData.currentFid;
	}

	// McAPI.as:230-233
	public var swfUrl(get, never):String;

	private function get_swfUrl():String {
		return GetCropID.getSwfUrl();
	}

	// McAPI.as:235-238
	public function floatWindow(param1:String, param2:String = "info"):Void {
		this._mainCommand.floatWindow(param1, param2);
	}

	// McAPI.as:240-243
	public function setExpressUser(param1:Dynamic):Void {
		this._mainCommand.setExpressUser(param1);
	}

	// McAPI.as:245-248
	public function addPrefix(param1:String):String {
		return GetCropID.addPrefix(param1);
	}

	// McAPI.as:250-253
	public function getMaterial(param1:String):DisplayObject {
		return cast MaterialLib.getInstance().getMaterial(param1);
	}

	// McAPI.as:255-258
	public function addMoney(param1:Dynamic):Void {
		this._mainCommand.addMoney(param1);
	}

	// McAPI.as:260-267
	public function openConfirmWindow(param1:Dynamic, param2:Dynamic, param3:Dynamic, param4:Bool = true):Void {
		var _loc5_:ConfirmWindow = new ConfirmWindow();
		_loc5_.data = param1;
		_loc5_.confirmFn = param2;
		_loc5_.confirmEnable = param4;
		WControl.open(_loc5_);
	}

	// McAPI.as:274-277
	public var host(get, never):Dynamic;

	private function get_host():Dynamic {
		return this._mainData.host;
	}

	// McAPI.as:279-282
	public var serverTime(get, never):Float;

	private function get_serverTime():Float {
		return CommonData.serverTime;
	}

	// McAPI.as:284-287
	public var hostLevel(get, never):Int;

	private function get_hostLevel():Int {
		return this._mainData.hostLevel;
	}

	// McAPI.as:289-303（三频道分流：nc→_commonNc、mc→_commonMc、其余含
	// 缺省 "farm"→_commurl；直拼无分隔符）
	public function postRequest(param1:String, param2:Dynamic, param3:Dynamic, param4:String = null, param5:String = "farm"):Void {
		if (param5 == "nc") {
			this.fr.postRequest(this._commonNc + param1, param2, param3, param4);
		} else if (param5 == "mc") {
			this.fr.postRequest(this._commonMc + param1, param2, param3, param4);
		} else {
			this.fr.postRequest(this._commurl + param1, param2, param3, param4);
		}
	}

	// McAPI.as:305-308
	public function userSystemCursor(param1:Bool):Void {
		Cursor.useSystem(param1);
	}

	// McAPI.as:310-313
	public function getMaterialClass(param1:String):Class<Dynamic> {
		return MaterialLib.getInstance().getClass(param1);
	}

	// McAPI.as:315-318
	public var version(get, never):String;

	private function get_version():String {
		return Version.value;
	}

	// McAPI.as:320-323
	public function closeForName(param1:String, param2:Dynamic = null):Void {
		WControl.closeForName(param1, param2);
	}

	// McAPI.as:325-328
	public var currentUser(get, never):Dynamic;

	private function get_currentUser():Dynamic {
		return this._mainData.currentUser;
	}

	// McAPI.as:330-333
	public function getMaterialMC(param1:String):MovieClip {
		return cast MaterialLib.getInstance().getMaterial(param1);
	}

	// McAPI.as:335-338
	public function refreshFriendsList(param1:Bool):Void {
		this._mainCommand.getFriendList(param1);
	}

	// McAPI.as:340-343
	public var appCurrentDomain(get, never):ApplicationDomain;

	private function get_appCurrentDomain():ApplicationDomain {
		return CommonData.applicationDomain;
	}

	// E4X 手译助手（INI/MainCommand 同款元件）：Document → firstElement 穿透
	private function xmlNormalize(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	private function childNamed(parent:Xml, name:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// E4X `node.@attr`：属性缺失 → 空 XMLList String 化＝空串
	private function attrStr(node:Xml, name:String):String {
		if (node == null || node.get(name) == null) {
			return "";
		}
		return node.get(name);
	}
}
