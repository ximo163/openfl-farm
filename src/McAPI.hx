package;

import common.INI;
import mc.api.WildCommand;
import mc.api.WildData;
import mc.control.MainCommand;
import mc.fBridge.FRequest;
import mc.model.FarmData;
import mc.model.MainData;
import mc.model.ProductData;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.EventDispatcher;
import openfl.system.ApplicationDomain;

/**
 * McAPI —— McAPI.as 的签名面 stub（issue #93 write-tests；真身归本 issue
 * 「牧场主界面与入口接线」片）。牧场对活动模块（野外/野兽）的 API 门面：
 * INI postUrl 三通道请求路由（commonFarm/commonNc/url）、moduleList2
 * 野生物件 URL 拼装、MainData 三个变更事件向 EvtAPI 常量的改名转发、
 * WControl/TipControl/Cursor/MaterialLib 的 UI 委托面。
 * legacy/decompiled/Master2_v_142/scripts/McAPI.as。
 *
 * PORT-NOTE：原文 `implements IGameAPI`（mc/api/IGameAPI.as）——IGameAPI
 * 属 activities 切割模块（spec/modules/activities.json，未移植，见
 * inventory-ui.json 注「翻译本模块时如需请按 deviations 流程提请裁决」），
 * 本 stub 不声明 implements；真身落地时的接口归属须经 deviations 裁决。
 * 原文 import 的 mc.api.EmptyWindow/mc.view.main.cursor.Cursor 等同属
 * 该委托面，签名保留原样。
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

	// McAPI.as:59-85（ctor——原文装 INI postUrl 三通道、MData/Command/
	// Wild 单例群、MainData 三个变更事件的 EvtAPI 改名转发监听）
	public function new() {
		super();
	}

	// McAPI.as:87-94
	public static function getInstance():McAPI {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:96-99
	public function hideTip():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:101-104（AS3 get cursorName）
	public var cursorName(get, never):String;

	private function get_cursorName():String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:106-109
	public function useSystemCurosr(param1:Bool):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:111-114
	public function getFriendByFid(param1:Int):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:116-119
	public function close(param1:Sprite):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:121-124
	public function jsonDecode(param1:String):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:126-129（AS3 set reloadUserSeed——**恒写 true**，参数不读）
	public var reloadUserSeed(never, set):Bool;

	private function set_reloadUserSeed(param1:Bool):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:131-134
	public function requestClass(param1:String, param2:Dynamic, param3:String = null, param4:Dynamic = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:136-139（AS3 get hostFid）
	public var hostFid(get, never):String;

	private function get_hostFid():String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:141-144（AS3 get cursorArgument）
	public var cursorArgument(get, never):Dynamic;

	private function get_cursorArgument():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:146-166
	public function getURL(param1:String, param2:Dynamic = null):String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:168-171
	public function openForName(param1:String, param2:Dynamic = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:173-176
	public function setUser(param1:Dynamic):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:178-181
	public function setCursor(param1:String, param2:Dynamic = null, param3:String = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:183-186/:269-272（AS3 set/get iniData 对）
	public var iniData(get, set):Xml;

	private function set_iniData(param1:Xml):Xml {
		throw new openfl.errors.Error("not implemented");
	}

	private function get_iniData():Xml {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:188-191
	public function showTip(param1:String, param2:Dynamic):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:193-198
	public function open(param1:Sprite, param2:String, param3:String = "", param4:Dynamic = null, param5:Dynamic = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:200-203
	public function openShop(param1:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:205-208（AS3 set reloadUserCrop——**写参数**，与
	// reloadUserSeed 的恒 true 不对称是原文形态）
	public var reloadUserCrop(never, set):Bool;

	private function set_reloadUserCrop(param1:Bool):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:210-213
	public function pushToMaterialLib(param1:ApplicationDomain):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:215-218
	public function isMe():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:220-223
	public function alertWindow(param1:String, param2:String, param3:Bool = false):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:225-228（AS3 get friendFid）
	public var friendFid(get, never):String;

	private function get_friendFid():String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:230-233（AS3 get swfUrl）
	public var swfUrl(get, never):String;

	private function get_swfUrl():String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:235-238
	public function floatWindow(param1:String, param2:String = "info"):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:240-243
	public function setExpressUser(param1:Dynamic):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:245-248
	public function addPrefix(param1:String):String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:250-253
	public function getMaterial(param1:String):DisplayObject {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:255-258
	public function addMoney(param1:Dynamic):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:260-267
	public function openConfirmWindow(param1:Dynamic, param2:Dynamic, param3:Dynamic, param4:Bool = true):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:274-277（AS3 get host）
	public var host(get, never):Dynamic;

	private function get_host():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:279-282（AS3 get serverTime）
	public var serverTime(get, never):Float;

	private function get_serverTime():Float {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:284-287（AS3 get hostLevel）
	public var hostLevel(get, never):Int;

	private function get_hostLevel():Int {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:289-303
	public function postRequest(param1:String, param2:Dynamic, param3:Dynamic, param4:String = null, param5:String = "farm"):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:305-308
	public function userSystemCursor(param1:Bool):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:310-313
	public function getMaterialClass(param1:String):Class<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:315-318（AS3 get version）
	public var version(get, never):String;

	private function get_version():String {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:320-323
	public function closeForName(param1:String, param2:Dynamic = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:325-328（AS3 get currentUser）
	public var currentUser(get, never):Dynamic;

	private function get_currentUser():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:330-333
	public function getMaterialMC(param1:String):MovieClip {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:335-338
	public function refreshFriendsList(param1:Bool):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// McAPI.as:340-343（AS3 get appCurrentDomain）
	public var appCurrentDomain(get, never):ApplicationDomain;

	private function get_appCurrentDomain():ApplicationDomain {
		throw new openfl.errors.Error("not implemented");
	}
}
