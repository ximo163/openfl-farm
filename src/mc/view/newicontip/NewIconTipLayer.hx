package mc.view.newicontip;

import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.TimerEvent;

/**
 * mc.view.NewIconTip.NewIconTipLayer —— NewIconTipLayer.as 的签名面 stub
 * （issue #93 write-tests；真身归本 issue「牧场主界面与入口接线」片）。
 * 新功能提示显示层：监听 NewIconTipModel 的 "NewIconTip" 事件，按
 * tipType 取内嵌 NewActivityTip 类或 "newIconTip" 素材，写 tipMc.tip
 * 文本链、按 newPoint 落位，registTip 用 Dictionary 挂 Timer 回收
 * （带跟随目标 Timer(1000,6) 走 __tick 重定位，否则 Timer(5000,1)）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipLayer.as。
 * PORT-NOTE(命名)：原包 `mc.view.NewIconTip` 含大写开头包段，Haxe 把大写开头
 * 的 dot-path 段解析成模块名——任一引用形态全编译红（lessons #9
 * 「大写开头的包段」条、windowControl 同例）。包段整段小写，类名/
 * 文件名不动。
 */
@:keep
class NewIconTipLayer extends Sprite {
	// NewIconTipLayer.as:42（static const NewActivityTip:Class）
	public static final NewActivityTip:Class<Dynamic> = NewIconTipLayer_NewActivityTip;

	// NewIconTipLayer.as:44/46
	public static final OLD_ACTIVITY_TIP:String = "oldActivityTip";
	public static final NEW_ACTIVITY_TIP:String = "newActivityTip";

	// NewIconTipLayer.as:48
	private var tipDic:Dynamic;

	// NewIconTipLayer.as:50-54（ctor——只挂模型监听，无装配）
	public function new() {
		super();
	}

	// NewIconTipLayer.as:56-76
	public function newIconTip(param1:mc.view.ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// NewIconTipLayer.as:78-83
	private function updatePosion(param1:MovieClip, param2:DisplayObject):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// NewIconTipLayer.as:85-107
	private function registTip(param1:MovieClip, param2:DisplayObject):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// NewIconTipLayer.as:109-120
	private function __removeTip(param1:TimerEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// NewIconTipLayer.as:122-133
	private function __tick(param1:TimerEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
