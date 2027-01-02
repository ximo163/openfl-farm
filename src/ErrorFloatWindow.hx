package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// ErrorFloatWindow —— farmui2_v_44.swf 的 SymbolClass 导出符号（char#239，
// DefineSprite 剪辑符号，纯符号绑定（ScrollBarIcon 先例））。消费点
// src/mc/control/MainCommand.hx:3250 floatWindow(param1, "Exclamation") 路
// 经 getFloatTip(param1, "ErrorFloatWindow") 间接取材（=
// legacy/decompiled/Master2_v_142/scripts/mc/control/MainCommand.as:3515；
// 真正取材点 getFloatTip:541 的 MaterialLib.getMaterial(param2)——
// getFloatTipHunter/getFloatTipActivity 同款参数直传形态）。#305 字面量普查
// 只认 getMaterial/getClass 直接字面量，本名字漏网（issue #515 普查枚举）；
// MaterialLib.searchClass → ApplicationDomain.hasDefinition →
// Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白
// （issue #289 故障形态本体）。非机械生成：tools/gen_pasture_symbol_shims.py
// 的 census 拿不到间接取材，按它的做法手写补（头注/绑定形态同款，#515）。
@:keep
class ErrorFloatWindow extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui2_v_44", "ErrorFloatWindow");
	}
}
