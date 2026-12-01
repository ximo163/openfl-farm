package mc.view.main.leftInfo;

import common.MaterialLib;
import mc.view.farm.toolBar.ToolBase;
import openfl.display.MovieClip;

/**
 * mc.view.main.leftInfo.InformationIcon —— InformationIcon.as 逐句对应
 * （issue #93）。消息图标：ctor 取 "InformationIcon" 素材 gotoAndStop(1)
 * 挂树 + buttonMode/useHandCursor；playIcon/stopIcon 播停素材。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/InformationIcon.as。
 */
@:keep
class InformationIcon extends ToolBase {
	// InformationIcon.as:10
	private var _icon:MovieClip;

	// InformationIcon.as:12-20
	public function new() {
		super();
		this._icon = cast MaterialLib.getInstance().getMaterial("InformationIcon");
		this._icon.gotoAndStop(1);
		addChild(this._icon);
		buttonMode = true;
		useHandCursor = true;
	}

	// InformationIcon.as:22-25
	public function stopIcon():Void {
		this._icon.gotoAndStop(1);
	}

	// InformationIcon.as:27-30
	public function playIcon():Void {
		this._icon.play();
	}
}
