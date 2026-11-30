package mc.view.farm.packBar;

import com.minutes.ui.collections.SimpleCollection;
import com.minutes.ui.control.LipiButton;
import com.qzone.qui.controls.HList;
import com.qzone.qui.controls.Label;
import com.qzone.qui.events.ScrollEvent;
import common.MaterialLib;
import mc.events.CommonEvent;
import mc.model.FarmData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;

/**
 * mc.view.farm.packBar.PackBar —— PackBar.as 的签名面 stub（原类 601
 * loc，牧场「场景」片充真身——spec/modules/pasture.json 食物/背包条
 * 子系统条目，issue #92 write-tests 立）。物品背包条：normal/tool 双页
 * 过滤（fillterType/fillterData/fillterDenShedData——fillter 拼写原版
 * 即如此）、scrollNum 与 hScrollBar 联动、onUseAnimalCub 的数量递减与
 * 清零摘除、childClick 的 CursorTool/牧草窗分流。成员签名逐字取自反
 * 编译原文，方法体随场景片充真身。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/PackBar.as。
 */
@:keep
class PackBar extends SimpleCollection {
	// PackBar.as:41-81
	private var farmData:FarmData;
	private var mainData:MainData;
	private var lib:MaterialLib;
	private var hlist:HList;
	private var _closeBtnTipsBg:Sprite;
	private var _closeBtn:SimpleButton;
	private var hideTimer:UInt;
	private var dataLoading:DataLoading;
	private var lButton:SimpleButton;
	private var rButton:SimpleButton;
	private var m_mgrLabel:Label;
	private var nullText:TextField;
	private var _tab:MovieClip;
	private var childBar:Sprite;
	private var bakData:Array<Dynamic>;
	private var _selectData:Array<Dynamic>;
	private var _selectType:String = "normal";
	private var _scrollNum:Int;
	private var _showTipsEndTime:String = "7/26/2012 23:59:5";
	private var gotoButton:LipiButton;

	// PackBar.as:83-161
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:163-172（scrollNum setter——hScrollBar 缺位归零）
	public var scrollNum(get, set):Int;

	private function set_scrollNum(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:174-177
	private function hideThis():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:179-194
	private function childOver(param1:ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:196-203（scrollNum getter——maxScrollPosition 截断）
	private function get_scrollNum():Int {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:205-228
	private function selectNormal(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:230-243（fillterDenShedData——type "12" 锁科研提示）
	private function fillterDenShedData(param1:Array<Dynamic>):Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:245-266（fillterData——好友牧场三件锁）
	private function fillterData(param1:Array<Dynamic>):Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:268-287（fillterType——normal "4"/"9"、tool 五件）
	private function fillterType(param1:Array<Dynamic>, param2:String = "normal"):Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:289-294
	private function childOut(param1:ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:296-298
	private function setButtonEnabled():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:300-309（nullTextClick——normal tabSelected 1 /
	// tool tabSelected 2）
	private function nullTextClick(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:311-314
	private function ScrollHandler(param1:ScrollEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:316-330
	private function userSeedChange(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:332-335
	private function rButtonClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:337-376
	private function setVisible():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:378-384
	private function stageClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:386-414
	private function selectTool(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:416-423
	private function linkClick(param1:ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:425-456
	private function showCloseBtnTips():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:458-461
	private function userSeedLoading(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:463-479
	private function onAnimalChange(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:481-521（onUseAnimalCub——数量递减清零摘除）
	private function onUseAnimalCub(param1:CommonEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:523-544（childClick——tId 40 牧草窗/三类 CursorTool）
	private function childClick(param1:ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:546-549
	private function onClose(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:551-554
	private function onOver(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:556-561
	private function onMgrLinkClicked(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:563-566
	private function userSeedErr(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:568-575（visible setter——showCloseBtnTips 挂链）
	private override function set_visible(param1:Bool):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:577-582（selectMuCao——addFood 直通）
	private function selectMuCao(param1:Float):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:584-587
	private function onClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:589-592（visible getter——原文覆写直通 super）
	private override function get_visible():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// PackBar.as:594-598
	private function lButtonClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
