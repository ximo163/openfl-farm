package;

import openfl.display.Sprite;

/**
 * VersionUtil —— Master2 根包 VersionUtil.as 的签名面 stub（issue #93
 * write-tests；真身归本 issue「牧场主界面与入口接线」片）。构建号右键
 * 菜单串装配：内嵌 version.xml 的 build 日期去横线 + count 的 36 进制
 * 大写，拼进 "Build @build" 模板挂上右键菜单。
 * legacy/decompiled/Master2_v_142/scripts/VersionUtil.as。
 *
 * 注意与 main3 的 common.misc.VersionUtil 区分：同名异源（农场 swf 内
 * 一份、牧场 swf 内一份），Master2 这份**没有 versionString 静态位**、
 * 不导出构建串——行为面只有右键菜单载体。
 * PORT-NOTE: openfl 没有 flash.ui.ContextMenu/ContextMenuItem，真身的
 * 菜单装配走 shim（common.misc.VersionUtil 的 RightMenu 先例）。
 */
@:keep
class VersionUtil {
	// VersionUtil.as:11（static versionXml:Class = VersionUtil_versionXml）
	private static final versionXml:Class<Dynamic> = VersionUtil_versionXml;

	public function new() {}

	// VersionUtil.as:18-30
	public static function setRightMenu(param1:Sprite, param2:String = "Build @build"):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
