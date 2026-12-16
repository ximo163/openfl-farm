package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// CameraShootWindow —— farmui_full_v_40.swf 的 SymbolClass 导出符号
// （char#168）。「快照预览」窗的素材剪辑（tfName/tfDesc/tfNum1/tfNum2/
// tfInfo 时间轴具名子件）：QuickShootWindow 经 Utils.getMaterial(
// "CameraShootWindow") 反射取类实例化；swf 无同名脚本类——纯符号绑定
// （ButtonGreen 先例）。
@:keep
class CameraShootWindow extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "CameraShootWindow");
	}
}
