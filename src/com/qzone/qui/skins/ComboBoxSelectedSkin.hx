package com.qzone.qui.skins;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 下拉框选中皮肤符号（farmui_full_v_40.swf，char#662）。原工程无同名脚本
// 类，AS3 侧 ComboBoxDefaultSkin.selectedSkin 表引用（ListItemSelectedSkin
// 先例）。
@:keep
class ComboBoxSelectedSkin extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "com.qzone.qui.skins.ComboBoxSelectedSkin");
	}
}
