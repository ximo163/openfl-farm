package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// ExpIcon —— 经验奖励图标符号（farmui_full_v_40.swf 的 SymbolClass 导出，char#24，
// tag 实测 DefineSprite 单帧）。MaterialProxy.setExp 经
// setChildObjectByMaterialName("ExpIcon")（MaterialProxy.as:291-295 =
// MaterialProxy.hx:258-259）→ Utils.getMaterial 反射构造——shim 缺席时
// Type.resolveClass 恒 null，领奖窗经验图标空白（issue #289）。原 swf 无同名
// 脚本类（FFDec 只导出编译器壳）；时间轴由 SymbolClass.bind 补挂（Weed 先例）。
//
// 原版链接类 extends Sprite（符号单帧、无帧脚本——Flash 允许 Sprite 链接基类）；
// 仓内同族单帧 Sprite 链接符号一律取 MovieClip 基类（ExpBlue/GoldIcon/ErrorIcon
// 等 20+ 先例——MovieClip 是 Sprite 子类，对 `as Sprite` 消费兼容；单帧符号的
// 时间轴走 initializeSprite 同路径，无播放语义差异），本符号同式。
@:keep
class ExpIcon extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "ExpIcon");
	}
}
