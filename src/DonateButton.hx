package;

import openfl.display.SimpleButton;
import shim.SymbolClass;

// DonateButton —— farmui2_v_44.swf 的 SymbolClass 导出符号（char#96，
// DefineButton2 按钮符号：AnimateButtonSymbol.__constructor 往实例写四态，基
// 类 SimpleButton、走 bindButton（#9；MovieClip 基类在 js 上炸
// set_downState））。 消费点 src/mc/view/farm/toolBar/Tool_Donate.hx:16
// MaterialLib.getMaterial("DonateButton") as SimpleButton（issue #305 普查枚
// 举）。 MaterialLib.searchClass → ApplicationDomain.hasDefinition →
// Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白（issue
// #289 故障形态本体）。原版 Loader 装载 swf 即注册符号类；移植版类编译期注册
// ，素材库由 SymbolClass.bindButton 按需拉起（帧脚本/九宫格补偿随 attach 漏
// 斗自动挂，见该 shim 头注）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:keep
class DonateButton extends SimpleButton {
	public function new() {
		super();
		SymbolClass.bindButton(this, "farmui2_v_44", "DonateButton");
	}
}
