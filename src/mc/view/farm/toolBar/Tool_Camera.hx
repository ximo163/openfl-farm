package mc.view.farm.toolBar;

import common.MaterialLib;
import openfl.display.SimpleButton;

/**
 * mc.view.farm.toolBar.Tool_Camera —— Tool_Camera.as 逐句对应（跨切
 * 依赖充真身：不在 spec/modules/pasture.json 工具栏子系统清单——清单
 * 未收，但 ToolsPack.as:50 ctor 直接引用）。ctor 只取 "CameraButton"
 * 素材挂身，无逻辑面。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolBar/Tool_Camera.as。
 */
@:keep
class Tool_Camera extends ToolBase {
	// Tool_Camera.as:10-15（ctor——"CameraButton" 素材挂身）
	public function new() {
		super();
		var _loc1_:SimpleButton = cast MaterialLib.getInstance().getMaterial("CameraButton");
		addChild(_loc1_);
	}
}
