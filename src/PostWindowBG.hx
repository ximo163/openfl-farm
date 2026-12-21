package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// PostWindowBG —— 系统公告窗背景符号（farmui_full_v_40.swf 的 SymbolClass 导出，
// char#151，tag 实测 DefineSprite 单帧）。PostWindow 构造器经
// Utils.getClass("PostWindowBG")（PostWindow.as:50-53 = PostWindow.hx:65）反射
// 取用——shim 缺席时 Type.resolveClass 恒 null，_defaultSkin 保持 true、公告窗
// 背景空白（issue #289 同族）。原 swf 无同名脚本类（FFDec 只导出编译器壳）；
// 时间轴由 SymbolClass.bind 补挂（Weed 先例）。
@:keep
class PostWindowBG extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "PostWindowBG");
	}
}
