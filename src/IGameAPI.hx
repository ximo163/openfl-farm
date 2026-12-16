package;

import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.IEventDispatcher;
import openfl.system.ApplicationDomain;

/**
 * IGameAPI —— IGameAPI.as 逐句对应（issue #247 write-tests：宿主契约编译
 * 闭环的接口依赖物化）。legacy/decompiled/main3_v_221/scripts/IGameAPI.as
 * （包级顶级接口，98 loc）——IBeastAPI.as:5 `extends IGameAPI` 的编译前提。
 * 归属 activities 切割保留批（spec/modules/activities.json 已登记，该模块
 * 移植时并轨）；本单为 wild-shell-ui 16 类的编译闭环物化最小面——接口无
 * 函数体，成员全集逐字照录即「最小」。
 * AS3 `Object` → Dynamic、`XML` → Xml（E4X 取值由消费方手译遍历 haxe.Xml，
 * 仓库先例 McAPI.hx 头注）、`Function` → Dynamic、`Number` → Float。
 */
interface IGameAPI extends IEventDispatcher {
	// IGameAPI.as（成员全集，按原文逐行；注释行号是 FFDec 导出文件行序）
	function hideTip():Void;

	function requestClass(param1:String, param2:Dynamic, param3:String = null, param4:Dynamic = null):Void;

	var cursorArgument(get, never):Dynamic;

	var friendFid(get, never):String;

	function useSystemCurosr(param1:Bool):Void;

	var hostFid(get, never):String;

	function open(param1:Sprite, param2:String, param3:String = "", param4:Dynamic = null, param5:Dynamic = null):Void;

	var appCurrentDomain(get, never):ApplicationDomain;

	var swfUrl(get, never):String;

	function postRequest(param1:String, param2:Dynamic, param3:Dynamic, param4:String = null, param5:String = "farm"):Void;

	var cursorName(get, never):String;

	function openForName(param1:String, param2:Dynamic = null):Void;

	function addPrefix(param1:String):String;

	function setUser(param1:Dynamic):Void;

	var version(get, never):String;

	function setExpressUser(param1:Dynamic):Void;

	function getMaterialClass(param1:String):Class<Dynamic>;

	var iniData(get, set):Xml;

	function getMaterial(param1:String):DisplayObject;

	function showTip(param1:String, param2:Dynamic):Void;

	function addMoney(param1:Dynamic):Void;

	function openShop(param1:Int):Void;

	function isMe():Bool;

	function closeForName(param1:String, param2:Dynamic = null):Void;

	var currentUser(get, never):Dynamic;

	function openConfirmWindow(param1:Dynamic, param2:Dynamic, param3:Dynamic, param4:Bool = true):Void;

	function setCursor(param1:String, param2:Dynamic = null, param3:String = null):Void;

	var reloadUserCrop(never, set):Bool;

	function pushToMaterialLib(param1:ApplicationDomain):Void;

	var reloadUserSeed(never, set):Bool;

	function alertWindow(param1:String, param2:String, param3:Bool = false):Void;

	var host(get, never):Dynamic;

	var serverTime(get, never):Float;

	function floatWindow(param1:String, param2:String = "info"):Void;

	function jsonDecode(param1:String):Dynamic;

	function close(param1:Sprite):Void;

	function getURL(param1:String, param2:Dynamic = null):String;

	function getMaterialMC(param1:String):MovieClip;

	var hostLevel(get, never):Int;

	function getFriendByFid(param1:Int):Dynamic;

	function refreshFriendsList(param1:Bool):Void;
}
