package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// researchAnimationFront —— farmui2_v_44.swf 的 SymbolClass 导出符号（
// char#334，DefineSprite 剪辑符号，纯符号绑定（CanPickIcon 先例））。 消费点
// src/mc/view/farm/DiyScene.hx:675
// MaterialLib.getMaterial("researchAnimationFront")（issue #305 普查枚举）。
// MaterialLib.searchClass → ApplicationDomain.hasDefinition →
// Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白（issue
// #289 故障形态本体）。原版 Loader 装载 swf 即注册符号类；移植版类编译期注册
// ，素材库由 SymbolClass.bind 按需拉起（帧脚本/九宫格补偿随 attach 漏斗自动
// 挂，见该 shim 头注）。 PORT-NOTE: 原符号名小写开头（
// researchAnimationFront）——Haxe 跨模块引用小写类是编译错，等价物：类名首字
// 母大写 ResearchAnimationFront，@:native("researchAnimationFront") 把 js 运
// 行时注册键改回原符号名（canPickIcon→CanPickIcon 先例；eval 单测不解析显示
// 符号、cpp/android 门只编译不跑场景，均不受影响）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:native("researchAnimationFront")
@:keep
class ResearchAnimationFront extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui2_v_44", "researchAnimationFront");
	}
}
