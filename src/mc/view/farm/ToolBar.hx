package mc.view.farm;

import com.minutes.ui.collections.SimpleCollection;
import common.MaterialLib;
import mc.api.BeastAPI;
import mc.model.FarmData;
import mc.model.MainData;
import mc.view.common.Tool_Wild;
import mc.view.farm.toolBar.ToolBase;
import mc.view.farm.toolBar.Tool_Arrow;
import mc.view.farm.toolBar.Tool_ClearBB;
import mc.view.farm.toolBar.Tool_Flapper;
import mc.view.farm.toolBar.Tool_Fly;
import mc.view.farm.toolBar.Tool_Pack;
import mc.view.farm.toolBar.Tool_ShengChan;
import mc.view.farm.toolBar.Tool_ShouHuoAll;
import mc.view.farm.toolBar.Tool_Theft;
import mc.view.farm.toolBar.Tool_Tools;
import openfl.events.Event;
import openfl.events.MouseEvent;

/**
 * mc.view.farm.ToolBar —— ToolBar.as 的签名面 stub（原类 401 loc，牧场
 * 「场景」片充真身——spec/modules/pasture.json 场景子系统条目，issue
 * #92 write-tests 立）。主工具条：toolClick 的光标路由（toolBar 头注
 * 面——箭頭/生产/偷取/背包/放蚊/拍蚊/清便/更多/一键收/野兽槽）、
 * showMe 显隐、setPosition 步进布局、changeBarVisible/onHostChange 的
 * 开放闸。成员签名逐字取自反编译原文，方法体随场景片充真身。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/ToolBar.as。
 */
@:keep
class ToolBar extends SimpleCollection {
	// ToolBar.as:36-64
	private var farmData:FarmData;
	private var aTool_Flapper:Tool_Flapper;
	private var aTool_Arrow:Tool_Arrow;
	private var lib:MaterialLib;
	private var aTool_Theft:Tool_Theft;
	private var aTool_ClearBB:Tool_ClearBB;
	private var _showMe:Bool = true;
	private var aTool_ShengChan:Tool_ShengChan;
	private var aTool_Wild:Tool_Wild;
	private var aTool_Pack:Tool_Pack;
	private var aTool_ShouHuoAll:Tool_ShouHuoAll;
	private var maindata:MainData;
	private var aTool_Tools:Tool_Tools;
	private var aTool_Fly:Tool_Fly;
	private var wildOpen:Bool = false;

	// ToolBar.as:66-81
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:83-161（toolClick——光标路由主链）
	private function toolClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:163-166
	private function toolRollOut(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:168-185
	private function checkWildOpen():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:187-190
	private function onAddedToStage(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:192-195
	private function toolRollOver(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:197-204（showMe setter——Fly/ShengChan/Theft 显隐）
	public var showMe(get, set):Bool;

	private function set_showMe(param1:Bool):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:206-230（setPosition——15 起 52 步进、width=+12）
	private function setPosition():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:232-252
	private function farmOperate(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:254-257
	private function hideFn():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:259-262
	private function get_showMe():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:264-289
	public function changeBarVisible():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:291-329
	private function onHostChange(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:331-393
	private function addTool():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ToolBar.as:395-398
	private function onRewardChange(param1:EvtAPI):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
