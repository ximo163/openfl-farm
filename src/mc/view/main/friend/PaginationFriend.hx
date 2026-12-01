package mc.view.main.friend;

import com.minutes.ui.collections.LipiCanvas;
import com.minutes.ui.control.ToggleButton;
import com.qzone.qui.makers.TipInputMaker;
import mc.view.common.DataLoading;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.TimerEvent;
import openfl.text.TextField;
import openfl.utils.Timer;
import mc.view.ViewEvent;

/**
 * mc.view.main.friend.PaginationFriend —— PaginationFriend.as 的签名面
 * stub（issue #93 write-tests；真身归本 issue「牧场主界面与入口接线」片）。
 * 好友栏分页主体：ctor 非 Friend 类掷错（"参数错误，只能是
 * hf.view.main.Friend"）、page/countPage setter 的页码文本与翻页钮
 * 使能/显隐逻辑、next/back/nextEnd/backEnd 四闸（页到边早退）派
 * ViewEvent 挂 searchInputer.text 载荷、show 拷列后 10 上限逐条 add
 * （y=numChildren*32 密排、sort 分档换 levelBg 皮肤）、shrinkage 的
 * friendListFlag 拦窗支路。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/PaginationFriend.as。
 */
@:keep
class PaginationFriend extends Sprite {
	// PaginationFriend.as:30-46
	public static var NEXT:String = "next";
	public static var BACK:String = "back";
	public static var SEARCH:String = "search";
	public static var REFURBISH:String = "refurbish";
	public static var REFURBISH2:String = "refurbish2";
	public static var SHRINKAGE:String = "shrinkage";
	public static var FRIEND:String = "friend";
	public static var SORT_BY_GOLD:String = "sortByGold";
	public static var SORT_BY_EXP:String = "sortByExp";

	// PaginationFriend.as:48-118
	private var nextButton:MovieClip;
	private var level_me_skin:BitmapData;
	private var searchTextField:TextField;
	private var currentlyTimer:Timer = null;
	private var VipL1:BitmapData;
	private var VipL2:BitmapData;
	private var level_3_skin:BitmapData;
	private var VipL4:BitmapData;
	private var VipL5:BitmapData;
	private var VipL6:BitmapData;
	private var shrinkageButton:ToggleButton;
	private var VipL3:BitmapData;
	private var searchInputer:TipInputMaker;
	private var VipL7:BitmapData;
	private var _pageData:Array<Dynamic>;
	private var leftContainer:LipiCanvas;
	private var loading:DataLoading;
	private var level_0_skin:BitmapData;
	private var refurbishButton2:MovieClip;
	private var _page:Int = 0;
	private var pageTextShow:TextField;
	private var level_2_skin:BitmapData;
	private var close_btn:MovieClip;
	private var refurbishButton:MovieClip;
	private var listUI:Sprite;
	private var _countPage:Int = 0;
	private var childContainer:LipiCanvas;
	private var childCache:Array<Dynamic>;
	private var backEndButton:SimpleButton;
	private var ChildClass:Class<Dynamic>;
	private var level_1_skin:BitmapData;
	private var open_btn:MovieClip;
	private var sortByExpButtonA:MovieClip;
	private var backButton:MovieClip;
	private var searchButton:MovieClip;
	private var _friendList:Array<Dynamic> = [];

	// PaginationFriend.as:120-144（ctor——null 落 Friend、Friend 类 10 件
	// 预填缓存 + UIinit、否则掷错；stub 期 ctor 空，装配链随 implement
	// 充真身——但**非 Friend 掷错支路不进 UIinit**，测试直钉该支路）
	public function new(param1:Class<Dynamic> = null) {
		super();
	}

	// PaginationFriend.as:146-163
	private function del():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:165-168
	private function rollOut_search(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:170-173
	private function rollOut_refurbish(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:175-191/:326-328（AS3 get/set page 对——setter
	// 写页码文本 "P / C" + 首页闸 backButton/backEndButton）
	public var page(get, set):Int;

	private function set_page(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function get_page():Int {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:193-196
	private function eplay2(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:198-201
	private function eplay1(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:203-206
	private function eplay3(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:208-211/:291-305（AS3 get/set countPage 对——
	// setter 同写页码文本 + 末页闸 nextButton）
	public var countPage(get, set):Int;

	private function get_countPage():Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_countPage(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:213-219
	public function sortByExp(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:221-233
	private function refurbish(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:235-238
	private function dataLoaded(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:240-262
	private function shrinkage(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:264-267（AS3 get seachText——原文拼写 seach）
	public var seachText(get, never):String;

	private function get_seachText():String {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:269-272
	private function friendListErr(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:274-284
	public function backEnd(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:286-289
	private function rollOver_back(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:307-316
	private function rollOver_refurbish(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:318-321
	private function rollOver_next(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:329-338
	private function resetSeleted(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:340-387
	private function add(param1:TimerEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:389-456
	private function UIinit():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:458-478
	private function initSkin():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:480-488
	private function linkClick(param1:ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:490-497
	private function search(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:499-502
	private function rollOver_search(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:504-507
	private function onRollOut(param1:openfl.events.MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:509-512/:514-517（AS3 get/set pageData 对——
	// 纯存取）
	public var pageData(get, set):Array<Dynamic>;

	private function set_pageData(param1:Array<Dynamic>):Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	private function get_pageData():Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:519-522
	private function rollOut_next(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:524-527
	private function rollOut_back(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:529-539
	public function nextEnd(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:541-544
	private function onRollOver(param1:openfl.events.MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:546-556
	public function next(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:558-590
	public function show(param1:Array<Dynamic>, param2:Int, param3:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// PaginationFriend.as:592-602
	public function back(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
