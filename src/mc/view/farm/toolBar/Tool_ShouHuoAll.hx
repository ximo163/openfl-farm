package mc.view.farm.toolBar;

import common.MaterialLib;
import openfl.display.SimpleButton;

/**
 * mc.view.farm.toolBar.Tool_ShouHuoAll —— Tool_ShouHuoAll.as 逐句对应
 * （issue #92 implement 充真身）。ctor 只取 "ShouHuoAllButton" 素材挂身，
 * 无逻辑面。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolBar/Tool_ShouHuoAll.as。
 */
@:keep
class Tool_ShouHuoAll extends ToolBase {
	// Tool_ShouHuoAll.as:10-15（ctor——"ShouHuoAllButton" 素材挂身）
	public function new() {
		super();
		var _loc1_:SimpleButton = cast MaterialLib.getInstance().getMaterial("ShouHuoAllButton");
		addChild(_loc1_);
	}
}
