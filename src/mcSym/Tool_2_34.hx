package mcSym;

import openfl.display.MovieClip;
import shim.SymbolClass;

// Tool_2_34 —— farmui2_v_44.swf 的 SymbolClass 导出符号（char#207，
// DefineSprite 剪辑符号，纯符号绑定（CanPickIcon 先例））。 消费点 运行时拼
// 名：src/mc/view/main/window/shop/ShopTinWindow.hx:337
// MaterialLib.getMaterial("Tool_"+t+"_"+id)（Tool_12_*/Tool_2_* 另有
// PackItem.hx:142/:145——白名单 Tool_/Tool_12_/Tool_2_ 三条登记的逐号族）（
// issue #305 普查枚举）。 MaterialLib.searchClass →
// ApplicationDomain.hasDefinition → Type.resolveClass 只看编译期类表：shim
// 缺席即恒 null、素材静默空白（issue #289 故障形态本体）。原版 Loader 装载
// swf 即注册符号类；移植版类编译期注册，素材库由 SymbolClass.bind 按需拉起（
// 帧脚本/九宫格补偿随 attach 漏斗自动挂，见该 shim 头注）。 PORT-NOTE: 类落
// mcSym 包而非 root——test/ 树已有同名假面类（test/Tool_2_34.hx，eval 单测素
// 材假面），root 包模块路径撞名（scan_module_paths 跨树重复模块路径门）；
// @:native("Tool_2_34") 把 js 运行时注册键改回原符号名，反射调用点一字不动（
// CanPickIcon 改键 + wild.com.shell 大写包段钉名先例）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:native("Tool_2_34")
@:keep
class Tool_2_34 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui2_v_44", "Tool_2_34");
	}
}
