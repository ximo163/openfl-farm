package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// CameraShootLogo —— farmui_full_v_40.swf 的 SymbolClass 导出符号
// （char#157）。截屏合成的右下角水印：QuickShootController.buildPreview
// 经 Utils.getMaterial("CameraShootLogo") 反射取类实例化；swf 无同名脚本
// 类——纯符号绑定（ButtonGreen 先例）。
@:keep
class CameraShootLogo extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "CameraShootLogo");
	}
}
