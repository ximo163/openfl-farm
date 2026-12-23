package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// GoldBigIcon —— farmui1_v_42.swf 的 SymbolClass 导出符号（char#50，
// DefineSprite 剪辑符号，纯符号绑定（CanPickIcon 先例））。 消费点
// src/mc/view/common/MaterialProxy.hx:200 setChildObject("GoldBigIcon")（内
// 部走 getMaterial）（issue #305 普查枚举）。 多库同导（task_v_1 亦导）：按
// mc_main.php moduleList 先到绑 farmui1_v_42。 MaterialLib.searchClass →
// ApplicationDomain.hasDefinition → Type.resolveClass 只看编译期类表：shim
// 缺席即恒 null、素材静默空白（issue #289 故障形态本体）。原版 Loader 装载
// swf 即注册符号类；移植版类编译期注册，素材库由 SymbolClass.bind 按需拉起（
// 帧脚本/九宫格补偿随 attach 漏斗自动挂，见该 shim 头注）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:keep
class GoldBigIcon extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui1_v_42", "GoldBigIcon");
	}
}
