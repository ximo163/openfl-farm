package mc.view.main.leftInfo;

import openfl.display.MovieClip;
import mc.view.farm.toolBar.ToolBase;

/**
 * mc.view.main.leftInfo.InformationIcon —— InformationIcon.as 的签名面
 * stub（issue #93 write-tests；真身归本 issue「牧场主界面与入口接线」片）。
 * 消息图标：ctor 取 "InformationIcon" 素材 gotoAndStop(1) 挂树 +
 buttonMode/useHandCursor；playIcon/stopIcon 播停素材。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/InformationIcon.as。
 */
@:keep
class InformationIcon extends ToolBase {
	// InformationIcon.as:10
	private var _icon:MovieClip;

	// InformationIcon.as:12-20（ctor——素材装配，stub 期 ctor 空）
	public function new() {
		super();
	}

	// InformationIcon.as:22-25
	public function stopIcon():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// InformationIcon.as:27-30
	public function playIcon():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
