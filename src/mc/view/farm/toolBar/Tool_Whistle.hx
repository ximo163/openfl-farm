package mc.view.farm.toolBar;

import common.MaterialLib;
import openfl.display.SimpleButton;

/**
 * mc.view.farm.toolBar.Tool_Whistle —— Tool_Whistle.as 逐句对应（issue
 * #92 implement 充真身）。ctor 只取 "WhistleButton" 素材挂身，无逻辑面。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolBar/Tool_Whistle.as。
 */
@:keep
class Tool_Whistle extends ToolBase {
	// Tool_Whistle.as:10-15（ctor——"WhistleButton" 素材挂身）
	public function new() {
		super();
		var _loc1_:SimpleButton = cast MaterialLib.getInstance().getMaterial("WhistleButton");
		addChild(_loc1_);
	}
}
