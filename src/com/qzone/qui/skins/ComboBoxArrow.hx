package com.qzone.qui.skins;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 下拉框箭头符号（farmui_full_v_40.swf，char#664）。原工程无同名脚本类，
// AS3 侧 ComboBoxDefaultSkin.arrowSkin 表引用（ListItemOverSkin 先例）。
@:keep
class ComboBoxArrow extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "com.qzone.qui.skins.ComboBoxArrow");
	}
}
