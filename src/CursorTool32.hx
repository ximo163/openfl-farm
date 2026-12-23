package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// CursorTool32 —— Fertilizer_v_7.swf 的 SymbolClass 导出符号（char#59，
// DefineSprite 剪辑符号，纯符号绑定（CanPickIcon 先例））。 消费点 运行时拼
// 名：src/common/view/cursor/CursorTool.hx:54/:59
// Utils.getMaterial("CursorTool3"+(fid-ORGANIC_FERTILIZER_ID))（白名单
// CursorTool3 条登记）（issue #305 普查枚举）。 MaterialLib.searchClass →
// ApplicationDomain.hasDefinition → Type.resolveClass 只看编译期类表：shim
// 缺席即恒 null、素材静默空白（issue #289 故障形态本体）。原版 Loader 装载
// swf 即注册符号类；移植版类编译期注册，素材库由 SymbolClass.bind 按需拉起（
// 帧脚本/九宫格补偿随 attach 漏斗自动挂，见该 shim 头注）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:keep
class CursorTool32 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Fertilizer_v_7", "CursorTool32");
	}
}
