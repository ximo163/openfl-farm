package;

import openfl.display.MovieClip;
import openfl.errors.Error;

// Update.denShedRender —— levelUpUI_v_1.swf 的 SymbolClass 导出符号（char#59，
// legacy/decompiled/levelUpUI_v_1/symbolclass/symbols.csv:59;"Update.denShedRender"）。
// 符号名是「大写包段.小写类段」点路径：Haxe 点路径把大写开头段当模块名，
// 原路径声明不了（deviations monthend-package-lowercase 同因），@:native 把
// 运行时注册键改回原符号名，DenShedItemRender ctor 经 MaterialLib.getMaterial
// ("Update.denShedRender") 的反射字符串一字不动（src/UpdateBigPanel.hx 同款）。
// 缺壳即 getMaterial → Type.resolveClass 恒 null → _ui 缺位 null 后 setData 裸
// 取子件硬崩（issue #300 根因链）。
//
// write-tests stub（// issue #300）：实现阶段按此契约交付——ctor 补
// SymbolClass.bind(this, "levelUpUI_v_1", "Update.denShedRender")，并把本类
// 加进 src/shim/SymbolClass.hx 的 dceAnchor 表（UpdateBigPanel 同组位置：
// 零编译期引用的 @:keep 类不进产物，反射照样 null，机制见 SymbolClass.hx
// :65-72 头注）。
@:keep
@:native("Update.denShedRender")
class UpdateDenShedRender extends MovieClip {
	public function new() {
		super();
		throw new Error("not implemented");
	}
}
