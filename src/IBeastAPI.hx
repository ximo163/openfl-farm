package;

import openfl.display.DisplayObjectContainer;

/**
 * IBeastAPI —— IBeastAPI.as 逐句对应（issue #247 write-tests：spec note 1
 * 「按 decompiled main3_v_221 的 IBeastAPI.as 原样 1:1 新建（接口成员全集，
 * 不裁剪）」）。legacy/decompiled/main3_v_221/scripts/IBeastAPI.as（包级
 * 顶级接口，72 loc），归属 activities 切割保留批（spec/modules/
 * activities.json 已登记，该模块移植时并轨）。
 * 原文 `interface IBeastAPI extends IGameAPI`——IGameAPI 同步物化
 * （src/IGameAPI.hx，IBeastAPI 的 extends 编译前提；散在 IGameAPI 的成员
 * 如 postRequest/getURL/addPrefix/iniData/serverTime 正是壳 16 类的消费面，
 * spec「宿主契约编译闭环」一节点名）。
 * AS3 `Object` → Dynamic、`Number` → Float、`int` → Int、`Boolean` → Bool；
 * get/set 函数对合为 Haxe 属性声明（单侧声明的用 (get,never)/(never,set)）。
 */
interface IBeastAPI extends IGameAPI {
	// IBeastAPI.as（成员全集，按原文逐行）
	function addMoralexp(param1:Int):Void;

	function updateWildStatus(param1:Float):Void;

	function openControlisOpen(param1:String):Bool;

	var beastPackContainer(get, set):DisplayObjectContainer;

	var animalContainer(get, set):DisplayObjectContainer;

	function showReward(param1:String):Void;

	var wildStageContainer(get, set):DisplayObjectContainer;

	function getProductName2(param1:Dynamic):String;

	function steal(param1:Dynamic):Void;

	var beastBase(get, set):Dynamic;

	function tipString(param1:String):String;

	function showWildStage():Void;

	function showBeastPack():Void;

	var beastConfigUrl(get, set):String;

	function getAnimalURL(param1:String, param2:Int):String;

	var wildToolBarContainer(get, set):DisplayObjectContainer;

	var canUserHunter(get, never):Bool;

	var ISFARM(get, never):Int;

	function getShopIconUrl(param1:Float, param2:Bool = false):String;

	function showFarmStage():Void;

	function getOpenExpLv(param1:String):Int;

	var reloadCrystal(never, set):Bool;

	var hunterId(get, never):Int;

	function hideBeastPack():Void;

	function getOpenYellowLv(param1:String):Int;
}
