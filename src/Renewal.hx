package;

import openfl.display.SimpleButton;
import shim.SymbolClass;

// Renewal —— farmui_full_v_40.swf 的 SymbolClass 导出符号（char#244），tag 是
// DefineButton2（按钮符号：AnimateButtonSymbol.__constructor 往实例写四态），
// 所以基类是 SimpleButton、走 bindButton（ToolHand 同款，MovieClip 基类在 js
// 上炸 set_downState）。原版 DoABC2 的 Renewal.as 是空壳（extends SimpleButton
// 无成员）。消费点：GiftWindow.init 的
// `Utils.getMaterial("Renewal") as SimpleButton`（GiftWindow.as:199，
// 新手礼包窗真身，后续 issue）。（#124）
@:keep
class Renewal extends SimpleButton {
	public function new() {
		super();
		SymbolClass.bindButton(this, "farmui_full_v_40", "Renewal");
	}
}
