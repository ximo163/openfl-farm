package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// GoldCardsGame —— 金币奖励图标符号（farmui_full_v_40.swf 的 SymbolClass 导出，
// char#38，tag 实测 DefineSprite 单帧）。MaterialProxy.setGold 经
// setChildObjectByMaterialName("GoldCardsGame")（MaterialProxy.as:234-238 =
// MaterialProxy.hx:200-201）→ Utils.getMaterial 反射构造——shim 缺席时
// Type.resolveClass 恒 null，领奖窗金币图标空白（issue #289）。原 swf 无同名
// 脚本类（FFDec 只导出编译器壳）；时间轴由 SymbolClass.bind 补挂（Weed 先例）。
@:keep
class GoldCardsGame extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "GoldCardsGame");
	}
}
