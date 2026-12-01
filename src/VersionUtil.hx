package;

import openfl.display.Sprite;
import openfl.utils.ByteArray;
import shim.As3;
import shim.ClipProps;

/**
 * VersionUtil —— Master2 根包 VersionUtil.as 逐句对应（issue #93）。
 * 构建号右键菜单串装配：内嵌 version.xml 的 build 日期去横线 + count
 * 的 36 进制大写，拼进 "Build @build" 模板挂上右键菜单。
 * legacy/decompiled/Master2_v_142/scripts/VersionUtil.as。
 *
 * 注意与 main3 的 common.misc.VersionUtil 区分：同名异源（农场 swf 内
 * 一份、牧场 swf 内一份），Master2 这份**没有 versionString 静态位**、
 * 不导出构建串——行为面只有右键菜单载体。
 * PORT-NOTE: openfl 没有 flash.ui.ContextMenu/ContextMenuItem
 * （InteractiveObject.contextMenu 属性行是注释——shim/ContextMenu.hx
 * 头注），右键菜单装配走 shim.ContextMenu/ContextMenuItem，菜单本体经
 * ClipProps 侧表挂到 sprite（contextMenu 不是 openfl 真属性，裸写 cpp
 * 抛 Invalid field）。
 */
@:keep
class VersionUtil {
	// VersionUtil.as:11（static versionXml:Class = VersionUtil_versionXml）
	private static final versionXml:Class<Dynamic> = VersionUtil_versionXml;

	public function new() {}

	// VersionUtil.as:18-30
	public static function setRightMenu(param1:Sprite, param2:String = "Build @build"):Void {
		var _loc3_:ByteArray = cast Type.createInstance(versionXml, []);
		var _loc4_:Xml = Xml.parse(_loc3_.readUTFBytes(_loc3_.length)).firstElement();
		// `_loc4_.build.@time` → build 元素的 time 属性
		var buildNode:Xml = findChild(_loc4_, "build");
		var _loc5_:Array<Dynamic> = Std.string(buildNode.get("time")).split(" ");
		var _loc6_:String = Std.string(_loc5_[0]).split("-").join("");
		var _loc7_:Float = As3.floatOf(buildNode.get("count"));
		var _loc8_:String = toUpperBase36(Std.int(_loc7_));
		// AS3 String.replace(字符串模式) 只替换首次出现——StringTools.replace
		// 是全量替换，param2 是公开入参（调用方可传含多个 @build 的模板），
		// 必须走 As3.replaceFirst 保形
		param2 = As3.replaceFirst(param2, "@build", _loc6_ + "." + _loc8_);
		// `param1.contextMenu = param1.contextMenu || new ContextMenu()`：
		// contextMenu 读不到就建新菜单挂回（对象真值即非 null）
		var _loc9_:Dynamic = ClipProps.get(param1, "contextMenu");
		if (_loc9_ == null) {
			_loc9_ = new shim.ContextMenu();
		}
		ClipProps.set(param1, "contextMenu", _loc9_);
		cast(_loc9_, shim.ContextMenu).hideBuiltInItems();
		cast(_loc9_, shim.ContextMenu).customItems.push(new shim.ContextMenuItem(param2, false, false));
	}

	private static function findChild(param1:Xml, param2:String):Xml {
		for (child in param1.elements()) {
			if (child.nodeName == param2) {
				return child;
			}
		}
		return null;
	}

	// Number(n).toString(36).toLocaleUpperCase()——Haxe 没有内建 36 进制串，
	// 按位展开后大写（common.misc.VersionUtil 同款先例）
	private static function toUpperBase36(param1:Int):String {
		var _loc2_:String = "0123456789abcdefghijklmnopqrstuvwxyz";
		if (param1 == 0) {
			return "0";
		}
		var _loc3_:String = "";
		var _loc4_:Int = param1;
		while (_loc4_ > 0) {
			_loc3_ = _loc2_.charAt(_loc4_ % 36) + _loc3_;
			_loc4_ = Std.int(_loc4_ / 36);
		}
		return _loc3_.toUpperCase();
	}
}
