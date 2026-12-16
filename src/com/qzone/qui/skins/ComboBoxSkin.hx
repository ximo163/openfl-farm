package com.qzone.qui.skins;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 下拉框默认皮肤符号（farmui_full_v_40.swf，char#661）。原工程无同名脚本
// 类，AS3 侧 ComboBoxDefaultSkin.skin 表引用（ListItemOverSkin 先例）。
@:keep
class ComboBoxSkin extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "com.qzone.qui.skins.ComboBoxSkin");
	}
}
