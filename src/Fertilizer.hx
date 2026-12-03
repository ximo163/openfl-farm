package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// Fertilizer —— Fertilizer_v_7.swf 的 SymbolClass 导出符号（char#76，
// DefineSprite）：化肥道具图。MaterialProxy ITEM_TYPE_TOOL 系经
// requestClass("Fertilizer",…, getSecondUrl("Fertilizer")) 按需构造
//（MaterialProxy.as 的 TOOL 路由；FishFood_1 同库同款先例）。（#124）
@:keep
class Fertilizer extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Fertilizer_v_7", "Fertilizer");
	}
}
