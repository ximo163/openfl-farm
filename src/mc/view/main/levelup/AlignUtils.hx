package mc.view.main.levelup;

import openfl.display.DisplayObject;
import openfl.display.Sprite;
import shim.As3;

/**
 * mc.view.main.levelup.AlignUtils —— AlignUtils.as 逐句对应（issue #90）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/levelup/AlignUtils.as
 * （60 行——升级弹窗的静态对齐/缩放工具族：align_BOTTOM_CENTER/TOP_CENTER/
 * CENTER 三态居中（x/y int 截断）；getPositionX_Line 行位公式
 * param2*param1；scale_TO_Height_D/scale_TO_WIDTH_D 超限时按比例缩到
 * 目标高/宽——**只在 param1.height>param2 或 width>param2 时才缩**，
 * 不超限不动）。
 * PORT-NOTE：`int(...)` 截断 → As3.intOf（Float 向零截断，负值同向）。
 */
@:keep
class AlignUtils {
	public function new() {}

	// AlignUtils.as:14-18
	public static function align_BOTTOM_CENTER(param1:Sprite, param2:DisplayObject):Void {
		param2.x = As3.intOf((param1.width - param2.width) * 0.5);
		param2.y = As3.intOf(param1.height - param2.height);
	}

	// AlignUtils.as:20-23
	public static function align_TOP_CENTER(param1:Sprite, param2:DisplayObject):Void {
		param2.x = As3.intOf((param1.width - param2.width) * 0.5);
	}

	// AlignUtils.as:25-28
	public static function getPositionX_Line(param1:Int, param2:Int):Int {
		return param2 * param1;
	}

	// AlignUtils.as:30-39
	public static function scale_TO_Height_D(param1:DisplayObject, param2:Int):Void {
		var _loc3_:Float = Math.NaN;
		if (param1.height > param2) {
			_loc3_ = param2 / param1.height;
			param1.width *= _loc3_;
			param1.height = param2;
		}
	}

	// AlignUtils.as:41-50
	public static function scale_TO_WIDTH_D(param1:DisplayObject, param2:Int):Void {
		var _loc3_:Float = Math.NaN;
		if (param1.width > param2) {
			_loc3_ = param2 / param1.width;
			param1.height *= _loc3_;
			param1.width = param2;
		}
	}

	// AlignUtils.as:52-56
	public static function align_CENTER(param1:Sprite, param2:DisplayObject):Void {
		param2.x = As3.intOf((param1.width - param2.width) * 0.5);
		param2.y = As3.intOf((param1.height - param2.height) * 0.5);
	}
}
