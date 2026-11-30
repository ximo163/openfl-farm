package mc.view.farm.toolBar;

import common.MaterialLib;
import mc.model.MainData;
import mc.model.MData;
import mc.model.ModelEvent;
import openfl.display.DisplayObject;
import openfl.display.SimpleButton;
import openfl.display.Sprite;

/**
 * mc.view.farm.toolBar.Tool_Tools —— Tool_Tools.as 逐句对应（issue #92
 * implement 充真身）。ctor 取 "ToolsButton"+"NewIcon" 素材挂身；
 * currentUserChange 是原版的死尾（原文取 newIcon 后无后续行为），
 * 照抄。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolBar/Tool_Tools.as。
 */
@:keep
class Tool_Tools extends ToolBase {
	// Tool_Tools.as:15-35（ctor——ToolsButton 挂身 + newIcon 角标
	// x28/y5/禁鼠标/命名/初始隐藏 + CURRENT_USER_CHANGE 弱监听）
	public function new() {
		var _loc2_:Sprite = null;
		super();
		var _loc1_:SimpleButton = cast MaterialLib.getInstance().getMaterial("ToolsButton");
		addChild(_loc1_);
		_loc2_ = cast MaterialLib.getInstance().getMaterial("NewIcon");
		_loc2_.x = 28;
		_loc2_.y = 5;
		_loc2_.mouseChildren = false;
		_loc2_.mouseEnabled = false;
		_loc2_.name = "newIcon";
		addChild(_loc2_);
		_loc2_.visible = false;
		var _loc3_:MainData = MData.getInstance().mainData;
		_loc3_.addEventListener(MainData.CURRENT_USER_CHANGE, this.currentUserChange, false, 0, true);
	}

	// Tool_Tools.as:37-48（原版死尾——取 newIcon 判空后读 mainData 进
	// 局部无消费，逐句照抄）
	private function currentUserChange(param1:ModelEvent):Void {
		var _loc2_:DisplayObject = getChildByName("newIcon");
		if (_loc2_ == null) {
			return;
		}
		var _loc3_:MainData = MData.getInstance().mainData;
	}
}
