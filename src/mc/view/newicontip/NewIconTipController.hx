package mc.view.newicontip;

import openfl.display.DisplayObject;
import openfl.geom.Point;

/**
 * mc.view.NewIconTip.NewIconTipController —— NewIconTipController.as 逐句
 * 对应（issue #93）。新功能提示的写入门面：show 把点位/文案/类型/跟随
 * 目标打包进 NewIconTipModel.Data（注意原文键名 "tartget" 是 target 的
 * 拼写错误，写侧读侧同键逐字保留）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipController.as。
 * PORT-NOTE(命名)：原包 `mc.view.NewIconTip` 含大写开头包段，Haxe 把大写开头
 * 的 dot-path 段解析成模块名——任一引用形态全编译红（lessons #9
 * 「大写开头的包段」条、windowControl 同例）。包段整段小写，类名/
 * 文件名不动。
 */
@:keep
class NewIconTipController {
	public function new() {}

	// NewIconTipController.as:14-23
	public static function show(param1:Point, param2:String, param3:String = null, param4:DisplayObject = null):Void {
		var _loc5_:NewIconTipModel = NewIconTipModel.gi();
		_loc5_.Data = {
			"newPoint": param1,
			"tipTxt": param2,
			"tipType": param3,
			"tartget": param4
		};
	}
}
