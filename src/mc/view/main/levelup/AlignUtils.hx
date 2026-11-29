package mc.view.main.levelup;

import openfl.display.DisplayObject;
import openfl.display.Sprite;

/**
 * mc.view.main.levelup.AlignUtils —— AlignUtils.as 的签名面 stub
 * （issue #90 write-tests 立，implement 充真身）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/levelup/AlignUtils.as
 * （60 行——升级弹窗的静态对齐/缩放工具族：align_BOTTOM_CENTER/TOP_CENTER/
 * CENTER 三态居中（x/y int 截断）；getPositionX_Line 行位公式
 * param2*param1；scale_TO_Height_D/scale_TO_WIDTH_D 超限时按比例缩到
 * 目标高/宽——**只在 param1.height>param2 或 width>param2 时才缩**，
 * 不超限不动）。
 */
@:keep
class AlignUtils {
	public function new() {}

	// AlignUtils.as:14-18（align_BOTTOM_CENTER——x=int((w1-w2)*0.5)、
	// y=int(h1-h2)）
	public static function align_BOTTOM_CENTER(param1:Sprite, param2:DisplayObject):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AlignUtils.as:20-23（align_TOP_CENTER——只写 x=int((w1-w2)*0.5)，y 不动）
	public static function align_TOP_CENTER(param1:Sprite, param2:DisplayObject):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AlignUtils.as:25-28（getPositionX_Line——param2*param1）
	public static function getPositionX_Line(param1:Int, param2:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	// AlignUtils.as:30-39（scale_TO_Height_D——param1.height>param2 时
	// 比率 param2/height、width 乘比率、height 直写 param2）
	public static function scale_TO_Height_D(param1:DisplayObject, param2:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AlignUtils.as:41-50（scale_TO_WIDTH_D——param1.width>param2 时
	// 比率 param2/width、height 乘比率、width 直写 param2）
	public static function scale_TO_WIDTH_D(param1:DisplayObject, param2:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AlignUtils.as:52-56（align_CENTER——x/y 各 int((w1-w2)*0.5)/int((h1-h2)*0.5)）
	public static function align_CENTER(param1:Sprite, param2:DisplayObject):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
