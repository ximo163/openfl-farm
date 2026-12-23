package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// Weapon_Icon_Small_7 —— weapon7.swf 的 SymbolClass 导出符号
//（char#12，DefineSprite）：武器小图标。MaterialProxy ITEM_TYPE_WEAPON
// 经 requestClass(getWeaponName("Small", id), …, "weapon7.swf") →
// setWeapon 的 setMaterialByName 反射取图（MaterialProxy.hx:133/:264-268）
// ——该路无 Sprite 空回落，shim 缺席即武器页图标静默空白（issue #322 现象）。
// #249 帧脚本清查本符号零登记（武器 swf 的帧脚本只在 Action_Gun_7）。
@:keep
class Weapon_Icon_Small_7 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "weapon7", "Weapon_Icon_Small_7");
	}
}
