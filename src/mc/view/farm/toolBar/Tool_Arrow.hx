package mc.view.farm.toolBar;

import common.MaterialLib;
import openfl.display.SimpleButton;

/**
 * mc.view.farm.toolBar.Tool_Arrow —— Tool_Arrow.as 逐句对应（issue #92
 * implement 充真身）。ctor 只取 "Cursor" 素材挂身，无逻辑面。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolBar/Tool_Arrow.as。
 */
@:keep
class Tool_Arrow extends ToolBase {
	// Tool_Arrow.as:10-15（ctor——"Cursor" 素材挂身）
	public function new() {
		super();
		var _loc1_:SimpleButton = cast MaterialLib.getInstance().getMaterial("Cursor");
		addChild(_loc1_);
	}
}
