package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// Update.denShedRender —— levelUpUI_v_1.swf 的 SymbolClass 导出符号（char#59，
// legacy/decompiled/levelUpUI_v_1/symbolclass/symbols.csv:59;"Update.denShedRender"）。
// 符号名是「大写包段.小写类段」点路径：Haxe 点路径把大写开头段当模块名，
// 原路径声明不了（deviations monthend-package-lowercase 同因），@:native 把
// 运行时注册键改回原符号名，DenShedItemRender ctor 经 MaterialLib.getMaterial
// ("Update.denShedRender") 的反射字符串一字不动（src/UpdateBigPanel.hx 同款）。
// 缺壳即 getMaterial → Type.resolveClass 恒 null → _ui 缺位 null 后 ctor 直调
// setData 裸取子件硬崩（// issue #300 根因链，本壳收口；ctor 接线守卫在
// DenShedItemRender.hx 同单落地）。@:keep + dceAnchor 锚住。
@:keep
@:native("Update.denShedRender")
class UpdateDenShedRender extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "levelUpUI_v_1", "Update.denShedRender");
	}
}
