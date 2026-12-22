package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// Update.denShedPanel —— levelUpUI_v_1.swf 的 SymbolClass 导出符号（char#64，
// legacy/decompiled/levelUpUI_v_1/symbolclass/symbols.csv:64;"Update.denShedPanel"）。
// 符号名是「大写包段.小写类段」点路径：Haxe 点路径把大写开头段当模块名，
// 原路径声明不了（deviations monthend-package-lowercase 同因），@:native 把
// 运行时注册键改回原符号名，mc 树 LevelUpWindow 经 MaterialLib.getMaterial
// ("Update.denShedPanel") 的反射字符串一字不动（src/UpdateBigPanel.hx 同款）。
// 缺壳即 getMaterial → Type.resolveClass 恒 null：牧场升级窗 ONLY_DEN_SHED 形
// _panelUI 整块缺位（// issue #300 根因链，本壳收口）。@:keep + dceAnchor 锚住。
@:keep
@:native("Update.denShedPanel")
class UpdateDenShedPanel extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "levelUpUI_v_1", "Update.denShedPanel");
	}
}
