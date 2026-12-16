package com.qzone.qui.skins;

/**
 * com.qzone.qui.skins.ComboBoxDefaultSkin —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/com/qzone/qui/skins/
 * ComboBoxDefaultSkin.as（19 行；行号注释指该文件）。下拉框默认/选中/箭头
 * 皮肤类表——skin 引 ComboBoxSkin 符号、selectedSkin 引
 * ComboBoxSelectedSkin、arrowSkin 引 ComboBoxArrow（ListItemDefaultSkin
 * 先例，纯表类无时间轴；三符号是 farmui_full_v_40.swf 的导出剪辑，无同名
 * 脚本类——符号 shim 直引）。
 */
class ComboBoxDefaultSkin {
	// ComboBoxDefaultSkin.as:6
	public static var skin:Class<Dynamic> = ComboBoxSkin;

	// ComboBoxDefaultSkin.as:8
	public static var selectedSkin:Class<Dynamic> = ComboBoxSelectedSkin;

	// ComboBoxDefaultSkin.as:10
	public static var arrowSkin:Class<Dynamic> = ComboBoxArrow;

	// ComboBoxDefaultSkin.as:12-15
	public function new() {}
}
