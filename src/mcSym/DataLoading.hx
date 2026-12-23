package mcSym;

import openfl.display.MovieClip;
import shim.SymbolClass;

// DataLoading —— farmui1_v_42.swf 的 SymbolClass 导出符号（char#201，
// DefineSprite 剪辑符号，纯符号绑定（CanPickIcon 先例））。 消费点
// src/mc/view/common/DataLoading.hx:26
// MaterialLib.getMaterial("DataLoading")（issue #305 普查枚举）。
// MaterialLib.searchClass → ApplicationDomain.hasDefinition →
// Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白（issue
// #289 故障形态本体）。原版 Loader 装载 swf 即注册符号类；移植版类编译期注册
// ，素材库由 SymbolClass.bind 按需拉起（帧脚本/九宫格补偿随 attach 漏斗自动
// 挂，见该 shim 头注）。 PORT-NOTE: 类落 mcSym 包而非 root——test/ 树已有同名
// 假面类（test/DataLoading.hx，eval 单测素材假面），root 包模块路径撞名（
// scan_module_paths 跨树重复模块路径门）；@:native("DataLoading") 把 js 运行
// 时注册键改回原符号名，反射调用点一字不动（CanPickIcon 改键 +
// wild.com.shell 大写包段钉名先例）。
// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。
@:native("DataLoading")
@:keep
class DataLoading extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui1_v_42", "DataLoading");
	}
}
