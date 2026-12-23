package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// CursorTool_7_31 —— farmui2_v_44.swf 的 SymbolClass 导出符号（char#155，
// DefineSprite 剪辑符号，纯符号绑定（CanPickIcon 先例））。 消费点 运行时拼
// 名：src/mc/view/main/cursor/CursorTool.hx:42-43
// MaterialLib.getMaterial("CursorTool_"+type+"_"+tId)（白名单 CursorTool_ 条
// 登记；条目理由写八件、导出全域实测 11 件，本表按导出表全建）（issue #305
// 普查枚举）。 MaterialLib.searchClass → ApplicationDomain.hasDefinition →
// Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白（issue
// #289 故障形态本体）。原版 Loader 装载 swf 即注册符号类；移植版类编译期注册
// ，素材库由 SymbolClass.bind 按需拉起（帧脚本/九宫格补偿随 attach 漏斗自动
// 挂，见该 shim 头注）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:keep
class CursorTool_7_31 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui2_v_44", "CursorTool_7_31");
	}
}
