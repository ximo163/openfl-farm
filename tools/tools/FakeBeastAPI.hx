package tools;

import com.adobe.serialization.json.JSON;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.EventDispatcher;
import openfl.system.ApplicationDomain;

/**
 * FakeBeastAPI —— issue #247 wild-shell-ui 测试的宿主替身（验证基建，
 * 非产品类；按「stub 归树」规矩放 tools/，implement 阶段可调）。
 *
 * 为什么必须全量实现：Haxe 接口是编译期契约，IBeastAPI extends IGameAPI
 * （main3 IBeastAPI.as:5）两级成员全集都要落地才能赋给 CmdAPI.api。
 * 被测消费面做成可配/可记录：
 * - serverTime/ISFARM/currentUser/iniData 直接写字段（checkUpdate 时间
 *   窗、updateServer/getNick 参数面、getWildIcon URL 拼装各取所需）；
 * - postRequest 只记录不进网（{cmd,params,callback,act,common} 入 calls）；
 * - addPrefix 恒等透传（BeastAPI.as:475-477 委托 Utils.addPrefix——
 *   Utils.hx:121-132 在 appImgPrefix="" 默认下原样返回，恒等即原文行为；
 *   另记次数/参数供「经 addPrefix」断言）；
 * - jsonDecode 与宿主同构委托 com.adobe.serialization.json.JSON.decode
 *   （BeastAPI.as:558-561 原文一行透传）——weapon rect 的 JSON 数组文本
 *   链经此驱动（wild_v_37.xml beast/info/p/weapon）。
 * 其余成员空体/默认值（壳 16 类的纯逻辑测试面不消费它们）。
 */
class FakeBeastAPI extends EventDispatcher implements IBeastAPI {
	// —— 可配输入面 ——
	public var fakeServerTime:Float = 0;
	public var fakeISFARM:Int = 1;
	public var fakeCurrentUser:Dynamic = {};
	public var fakeIniData:Xml = null;

	// —— 记录面 ——
	public var calls:Array<{cmd:String, params:Dynamic, callback:Dynamic, act:String, common:String}> = [];
	public var addPrefixCalls:Array<String> = [];

	public function new() {
		super();
	}

	// —— IGameAPI 消费面（被测路径用）——
	public var iniData(get, set):Xml;

	private function get_iniData():Xml {
		return this.fakeIniData;
	}

	private function set_iniData(param1:Xml):Xml {
		this.fakeIniData = param1;
		return param1;
	}

	public var serverTime(get, never):Float;

	private function get_serverTime():Float {
		return this.fakeServerTime;
	}

	public var currentUser(get, never):Dynamic;

	private function get_currentUser():Dynamic {
		return this.fakeCurrentUser;
	}

	public function postRequest(param1:String, param2:Dynamic, param3:Dynamic, param4:String = null, param5:String = "farm"):Void {
		this.calls.push({cmd: param1, params: param2, callback: param3, act: param4, common: param5});
	}

	public function addPrefix(param1:String):String {
		this.addPrefixCalls.push(param1);
		return param1;
	}

	public function jsonDecode(param1:String):Dynamic {
		return JSON.decode(param1);
	}

	// —— IBeastAPI 消费面 ——
	public var ISFARM(get, never):Int;

	private function get_ISFARM():Int {
		return this.fakeISFARM;
	}

	public var beastConfigUrl(get, set):String;

	private var _beastConfigUrl:String = "";

	private function get_beastConfigUrl():String {
		return this._beastConfigUrl;
	}

	private function set_beastConfigUrl(param1:String):String {
		this._beastConfigUrl = param1;
		return param1;
	}

	public var beastBase(get, set):Dynamic;

	private var _beastBase:Dynamic;

	private function get_beastBase():Dynamic {
		return this._beastBase;
	}

	private function set_beastBase(param1:Dynamic):Dynamic {
		this._beastBase = param1;
		return param1;
	}

	// —— 以下为契约全集的默然实现（测试面不消费）——
	public function hideTip():Void {}

	public function requestClass(param1:String, param2:Dynamic, param3:String = null, param4:Dynamic = null):Void {}

	public var cursorArgument(get, never):Dynamic;

	private function get_cursorArgument():Dynamic {
		return null;
	}

	public var friendFid(get, never):String;

	private function get_friendFid():String {
		return "";
	}

	public function useSystemCurosr(param1:Bool):Void {}

	public var hostFid(get, never):String;

	private function get_hostFid():String {
		return "";
	}

	public function open(param1:Sprite, param2:String, param3:String = "", param4:Dynamic = null, param5:Dynamic = null):Void {}

	public var appCurrentDomain(get, never):ApplicationDomain;

	private function get_appCurrentDomain():ApplicationDomain {
		return null;
	}

	public var swfUrl(get, never):String;

	private function get_swfUrl():String {
		return "";
	}

	public var cursorName(get, never):String;

	private function get_cursorName():String {
		return "";
	}

	public function openForName(param1:String, param2:Dynamic = null):Void {}

	public function setUser(param1:Dynamic):Void {}

	public var version(get, never):String;

	private function get_version():String {
		return "";
	}

	public function setExpressUser(param1:Dynamic):Void {}

	public function getMaterialClass(param1:String):Class<Dynamic> {
		return null;
	}

	public function getMaterial(param1:String):DisplayObject {
		return null;
	}

	public function showTip(param1:String, param2:Dynamic):Void {}

	public function addMoney(param1:Dynamic):Void {}

	public function openShop(param1:Int):Void {}

	public function isMe():Bool {
		return false;
	}

	public function closeForName(param1:String, param2:Dynamic = null):Void {}

	public function openConfirmWindow(param1:Dynamic, param2:Dynamic, param3:Dynamic, param4:Bool = true):Void {}

	public function setCursor(param1:String, param2:Dynamic = null, param3:String = null):Void {}

	public var reloadUserCrop(never, set):Bool;

	private function set_reloadUserCrop(param1:Bool):Bool {
		return param1;
	}

	public function pushToMaterialLib(param1:ApplicationDomain):Void {}

	public var reloadUserSeed(never, set):Bool;

	private function set_reloadUserSeed(param1:Bool):Bool {
		return param1;
	}

	public function alertWindow(param1:String, param2:String, param3:Bool = false):Void {}

	public var host(get, never):Dynamic;

	private function get_host():Dynamic {
		return null;
	}

	public function floatWindow(param1:String, param2:String = "info"):Void {}

	public function close(param1:Sprite):Void {}

	public function getURL(param1:String, param2:Dynamic = null):String {
		return null;
	}

	public function getMaterialMC(param1:String):MovieClip {
		return null;
	}

	public var hostLevel(get, never):Int;

	private function get_hostLevel():Int {
		return 0;
	}

	public function getFriendByFid(param1:Int):Dynamic {
		return null;
	}

	public function refreshFriendsList(param1:Bool):Void {}

	// —— IBeastAPI 其余成员 ——
	public function addMoralexp(param1:Int):Void {}

	public function updateWildStatus(param1:Float):Void {}

	public function openControlisOpen(param1:String):Bool {
		return false;
	}

	public var beastPackContainer(get, set):DisplayObjectContainer;

	private var _beastPackContainer:DisplayObjectContainer;

	private function get_beastPackContainer():DisplayObjectContainer {
		return this._beastPackContainer;
	}

	private function set_beastPackContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._beastPackContainer = param1;
		return param1;
	}

	public var animalContainer(get, set):DisplayObjectContainer;

	private var _animalContainer:DisplayObjectContainer;

	private function get_animalContainer():DisplayObjectContainer {
		return this._animalContainer;
	}

	private function set_animalContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._animalContainer = param1;
		return param1;
	}

	public function showReward(param1:String):Void {}

	public var wildStageContainer(get, set):DisplayObjectContainer;

	private var _wildStageContainer:DisplayObjectContainer;

	private function get_wildStageContainer():DisplayObjectContainer {
		return this._wildStageContainer;
	}

	private function set_wildStageContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._wildStageContainer = param1;
		return param1;
	}

	public function getProductName2(param1:Dynamic):String {
		return "";
	}

	public function steal(param1:Dynamic):Void {}

	public function tipString(param1:String):String {
		return param1;
	}

	public function showWildStage():Void {}

	public function showBeastPack():Void {}

	public function getAnimalURL(param1:String, param2:Int):String {
		return "";
	}

	public var wildToolBarContainer(get, set):DisplayObjectContainer;

	private var _wildToolBarContainer:DisplayObjectContainer;

	private function get_wildToolBarContainer():DisplayObjectContainer {
		return this._wildToolBarContainer;
	}

	private function set_wildToolBarContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._wildToolBarContainer = param1;
		return param1;
	}

	public var canUserHunter(get, never):Bool;

	private function get_canUserHunter():Bool {
		return false;
	}

	public function getShopIconUrl(param1:Float, param2:Bool = false):String {
		return "";
	}

	public function showFarmStage():Void {}

	public function getOpenExpLv(param1:String):Int {
		return 0;
	}

	public var reloadCrystal(never, set):Bool;

	private function set_reloadCrystal(param1:Bool):Bool {
		return param1;
	}

	public var hunterId(get, never):Int;

	private function get_hunterId():Int {
		return 0;
	}

	public function hideBeastPack():Void {}

	public function getOpenYellowLv(param1:String):Int {
		return 0;
	}
}
