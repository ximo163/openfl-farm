package;

import openfl.display.BitmapData;
import shim.SymbolClass;

// up_jiantou —— farmui1_v_42.swf 的 SymbolClass 导出符号（char#1，
// DefineBits 位图符号，像素直拷路径（VipIcon 同款纯符号绑定））。 消费点
// src/mc/view/farm/UpdataDen.hx:337 getClass("up_jiantou") → :348
// Type.createInstance(cls, [144, 14])（issue #305 普查枚举）。
// MaterialLib.searchClass → ApplicationDomain.hasDefinition →
// Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白（issue
// #289 故障形态本体）。原版 Loader 装载 swf 即注册符号类；移植版类编译期注册
// ，素材库由 SymbolClass.bindBitmap 按需拉起（帧脚本/九宫格补偿随 attach 漏
// 斗自动挂，见该 shim 头注）。 PORT-NOTE: 原符号名小写开头（up_jiantou）
// ——Haxe 跨模块引用小写类是编译错，等价物：类名首字母大写 Up_jiantou，
// @:native("up_jiantou") 把 js 运行时注册键改回原符号名（
// canPickIcon→CanPickIcon 先例；eval 单测不解析显示符号、cpp/android 门只编
// 译不跑场景，均不受影响）。 位图类签名照消费点实参（[144, 14]）作宽高缺省参
// ——原 swf 无脚本类，Flash 的 new 无视传入宽高、以图像天然像素为准；底传 0
// 全透明，像素由 bindBitmap 从库图 copyPixels。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:native("up_jiantou")
@:keep
class Up_jiantou extends BitmapData {
	public function new(param1:Int = 144, param2:Int = 14) {
		super(param1, param2, true, 0);
		SymbolClass.bindBitmap(this, "farmui1_v_42", "up_jiantou");
	}
}
