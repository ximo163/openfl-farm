package mc.view.main.friend;

import com.minutes.ui.collections.LipiCanvas;
import com.minutes.ui.constant.ScrollPolicy;
import com.minutes.ui.control.ToggleButton;
import com.qzone.qui.makers.TipInputMaker;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.Version;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.text.TextField;
import openfl.utils.Timer;
import shim.As3;
import shim.ClipProps;

/**
 * mc.view.main.friend.PaginationFriend —— PaginationFriend.as 逐句对应
 * （issue #93）。好友栏分页主体：ctor 非 Friend 类掷错（"参数错误，只能是
 * hf.view.main.Friend"）、page/countPage setter 的页码文本与翻页钮
 * 使能/显隐逻辑、next/back/nextEnd/backEnd 四闸（页到边早退）派
 * ViewEvent 挂 searchInputer.text 载荷、show 拷列后 10 上限逐条 add
 * （y=numChildren*32 密排、sort 分档换 levelBg 皮肤）、shrinkage 的
 * friendListFlag 拦窗支路。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/PaginationFriend.as。
 *
 * 动态写注记（CLAUDE.md 禁裸写三选一）：
 * - backButton/nextButton 的 enabled 与 sortByExpButtonA 的 selected 是
 *   时间轴 expando（两钮类型 MovieClip，SimpleButton 才有真 enabled）
 *   → ClipProps 侧表（读写同通道，PaginationFriendTest 同通道断言）。
 * - buttonMode/visible 是 openfl 真属性，cast 强类型直写。
 * - _loc3_（好友数据对象）的 me/sort/headPic 读写是普通数据对象的
 *   动态字段 → Reflect 通道。
 * `as Friend`/`as MovieClip` 等 as 强转 → isOfType 门 + cast（仓内先例）。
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

	// PaginationFriend.as:120-144（Friend 类闸先于 UIinit 装配——非
	// Friend 掷错支路不进 UIinit，素材链不可达可钉）
	public function new(param1:Class<Dynamic> = null) {
		var _loc2_:Int = 0;
		var _loc3_:Friend = null;
		super();
		if (param1 == null) {
			param1 = Friend;
		}
		this.childCache = new Array<Dynamic>();
		if (param1 == Friend) {
			this.ChildClass = param1;
			_loc2_ = 0;
			while (_loc2_ < 10) {
				_loc3_ = cast Type.createInstance(param1, []);
				this.childCache.push(_loc3_);
				_loc2_++;
			}
			this.UIinit();
			return;
		}
		throw new openfl.errors.Error("参数错误，只能是 hf.view.main.Friend");
	}

	// PaginationFriend.as:146-163（`xxx is Friend` → isOfType 门）
	private function del():Void {
		if (this.currentlyTimer != null) {
			this.currentlyTimer.stop();
		}
		var _loc1_:Int = this.childContainer.numChildren;
		var _loc2_:Int = 0;
		while (_loc2_ < _loc1_) {
			if (Std.isOfType(this.childContainer.getChildAt(0), Friend)) {
				cast(this.childContainer.getChildAt(0), Friend).clear();
			}
			this.childContainer.removeChildAt(0);
			_loc2_++;
		}
	}

	// PaginationFriend.as:165-168
	private function rollOut_search(param1:Event):Void {
		TipControl.hide();
	}

	// PaginationFriend.as:170-173
	private function rollOut_refurbish(param1:Event):Void {
		TipControl.hide();
	}

	// PaginationFriend.as:175-191/:326-328
	public var page(get, set):Int;

	private function set_page(param1:Int):Int {
		this._page = param1;
		this.pageTextShow.text = Std.string(this._page) + " / " + Std.string(this._countPage);
		if (this._page == 1) {
			ClipProps.set(this.backButton, "enabled", false);
			this.backButton.buttonMode = false;
			this.backEndButton.visible = false;
		} else {
			ClipProps.set(this.backButton, "enabled", true);
			this.backButton.buttonMode = true;
			this.backEndButton.visible = true;
		}
		return param1;
	}

	private function get_page():Int {
		return this._page;
	}

	// PaginationFriend.as:193-196
	private function eplay2(param1:Event):Void {
		this.sortByExpButtonA.gotoAndStop(2);
	}

	// PaginationFriend.as:198-201
	private function eplay1(param1:Event):Void {
		this.sortByExpButtonA.gotoAndStop(1);
	}

	// PaginationFriend.as:203-206
	private function eplay3(param1:Event):Void {
		this.sortByExpButtonA.gotoAndStop(3);
	}

	// PaginationFriend.as:208-211/:291-305
	public var countPage(get, set):Int;

	private function get_countPage():Int {
		return this._countPage;
	}

	private function set_countPage(param1:Int):Int {
		this._countPage = param1;
		this.pageTextShow.text = Std.string(this._page) + " / " + Std.string(this._countPage);
		if (this._page == this._countPage) {
			ClipProps.set(this.nextButton, "enabled", false);
			this.nextButton.buttonMode = false;
		} else {
			ClipProps.set(this.nextButton, "enabled", true);
			this.nextButton.buttonMode = true;
		}
		return param1;
	}

	// PaginationFriend.as:213-219
	public function sortByExp(param1:Event):Void {
		ClipProps.set(this.sortByExpButtonA, "selected", true);
		var _loc2_:ViewEvent = new ViewEvent("sortByExp");
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:221-233（param1.target 是 DisplayObject——
	// 读 name 经 cast 强类型通道；refresh/refresh2 键名比对原文逐字）
	private function refurbish(param1:Event):Void {
		var _loc2_:ViewEvent = null;
		MData.getInstance().mainData.showFriendPage = 1;
		if (cast(param1.target, openfl.display.DisplayObject).name == "refresh_btn") {
			_loc2_ = new ViewEvent(PaginationFriend.REFURBISH);
		} else if (cast(param1.target, openfl.display.DisplayObject).name == "refresh2_btn") {
			_loc2_ = new ViewEvent(PaginationFriend.REFURBISH2);
		}
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:235-238
	private function dataLoaded(param1:Event):Void {
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:240-262
	private function shrinkage(param1:Event):Void {
		if (LocalData.friendListFlag == false) {
			Command.getInstance().mainCommand.alertWindow("error", LocalData.friendTxt);
			return;
		}
		var _loc2_:ViewEvent = new ViewEvent(PaginationFriend.SHRINKAGE);
		if (param1.target == this.open_btn) {
			this.open_btn.visible = false;
			this.close_btn.visible = true;
		} else {
			this.open_btn.visible = true;
			this.close_btn.visible = false;
		}
		_loc2_.data = this.close_btn.visible;
		this.dispatchEvent(_loc2_);
	}

	// PaginationFriend.as:264-267（原文拼写 seach）
	public var seachText(get, never):String;

	private function get_seachText():String {
		return this.searchTextField.text;
	}

	// PaginationFriend.as:269-272
	private function friendListErr(param1:Event):Void {
		this.loading.errorText = MData.getInstance().mainData.getFriendListErr;
	}

	// PaginationFriend.as:274-284
	public function backEnd(param1:Event):Void {
		if (this._page == 1) {
			return;
		}
		var _loc2_:ViewEvent = new ViewEvent("backEnd");
		_loc2_.data = this.searchInputer.text;
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:286-289
	private function rollOver_back(param1:Event):Void {
		TipControl.show("MouseTip", "上一页");
	}

	// PaginationFriend.as:307-316
	private function rollOver_refurbish(param1:Event):Void {
		if (cast(param1.target, openfl.display.DisplayObject).name == "refresh_btn") {
			TipControl.show("MouseTip", "刷新好友列表");
		} else if (cast(param1.target, openfl.display.DisplayObject).name == "refresh2_btn") {
			TipControl.show("MouseTip", "点击即可快速显示好友列表中所有好友\n牧场的可收取、可赶去生产、可拍蚊子状态。");
		}
	}

	// PaginationFriend.as:318-321
	private function rollOver_next(param1:Event):Void {
		TipControl.show("MouseTip", "下一页");
	}

	// PaginationFriend.as:329-338（`(xxx as Friend).selected` —— as 强转
	// 原文照抄通道（成员都是 Friend 实例，isOfType 门恒真）
	private function resetSeleted(param1:Event):Void {
		var _loc2_:Int = this.childContainer.numChildren;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_) {
			(Std.isOfType(this.childContainer.getChildAt(_loc3_), Friend) ? cast(this.childContainer.getChildAt(_loc3_), Friend) : null).selected = MData.getInstance().mainData.currentUserId;
			_loc3_++;
		}
	}

	// PaginationFriend.as:340-387（_loc3_ 好友数据对象的 me/sort/headPic
	// 走 Reflect 通道；`Boolean(_loc3_.me)` → truthy）
	private function add(param1:TimerEvent):Void {
		var _loc2_:Friend = null;
		var _loc3_:Dynamic = null;
		if (this.childCache.length > 0) {
			_loc2_ = cast this.childCache.pop();
		} else {
			_loc2_ = new Friend();
		}
		_loc3_ = this._friendList[0];
		this._friendList = this._friendList.splice(1, this._friendList.length - 1);
		if (As3.truthy(Reflect.field(_loc3_, "me")) && LocalData.mode == "qzone") {
			Reflect.setField(_loc3_, "headPic", LocalData.getInstance().getObject("OwnerHead"));
		}
		_loc2_.friendData = _loc3_;
		if (!As3.truthy(Reflect.field(_loc3_, "me"))) {
			if (As3.floatOf(Reflect.field(_loc3_, "sort")) > 3) {
				_loc2_.levelBg = this.level_0_skin;
			} else if (As3.floatOf(Reflect.field(_loc3_, "sort")) == 1) {
				_loc2_.levelBg = this.level_1_skin;
			} else if (As3.floatOf(Reflect.field(_loc3_, "sort")) == 2) {
				_loc2_.levelBg = this.level_2_skin;
			} else if (As3.floatOf(Reflect.field(_loc3_, "sort")) == 3) {
				_loc2_.levelBg = this.level_3_skin;
			}
		} else {
			_loc2_.levelBg = this.level_me_skin;
		}
		_loc2_.selected = MData.getInstance().mainData.currentUserId;
		_loc2_.x = 0;
		_loc2_.y = this.childContainer.numChildren * 32;
		this.childContainer.addChildAt(_loc2_, 0);
		this.resetSeleted(null);
	}

	// PaginationFriend.as:389-456
	private function UIinit():Void {
		this.childContainer = new LipiCanvas();
		this.loading = new DataLoading();
		var _loc1_:MaterialLib = MaterialLib.getInstance();
		this.listUI = cast _loc1_.getMaterial("List_UI");
		this.listUI.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.listUI.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.close_btn = cast this.listUI.getChildByName("close_btn");
		this.open_btn = cast this.listUI.getChildByName("open_btn");
		this.backButton = cast this.listUI.getChildByName("prev_btn");
		this.nextButton = cast this.listUI.getChildByName("next_btn");
		this.backEndButton = cast this.listUI.getChildByName("prev_end_btn");
		this.searchTextField = cast this.listUI.getChildByName("search_txt");
		this.pageTextShow = cast this.listUI.getChildByName("page_txt");
		this.sortByExpButtonA = cast this.listUI.getChildByName("sortA_btn");
		this.refurbishButton = cast this.listUI.getChildByName("refresh_btn");
		this.refurbishButton2 = cast this.listUI.getChildByName("refresh2_btn");
		this.searchButton = cast this.listUI.getChildByName("search_btn");
		this.close_btn.visible = false;
		addChild(this.listUI);
		this.childContainer.horizontalScrollPolicy = ScrollPolicy.OFF;
		this.childContainer.verticalScrollPolicy = ScrollPolicy.OFF;
		this.close_btn.addEventListener("mouseDown", this.shrinkage);
		this.open_btn.addEventListener("mouseDown", this.shrinkage);
		this.searchTextField.addEventListener("change", this.search);
		this.searchInputer = new TipInputMaker();
		if (Version.value == Version.QZONE) {
			this.searchInputer.tipText = "按昵称或号码查找";
		} else {
			this.searchInputer.tipText = "按好友名字查找";
		}
		this.searchInputer.target = this.searchTextField;
		this.searchTextField.maxChars = 10;
		this.searchButton.addEventListener("mouseDown", this.search);
		this.searchButton.addEventListener(MouseEvent.ROLL_OVER, this.rollOver_search);
		this.searchButton.addEventListener(MouseEvent.ROLL_OUT, this.rollOut_search);
		this.sortByExpButtonA.addEventListener(MouseEvent.MOUSE_UP, this.sortByExp);
		ClipProps.set(this.sortByExpButtonA, "selected", true);
		this.refurbishButton.addEventListener("mouseDown", this.refurbish);
		this.refurbishButton.addEventListener(MouseEvent.ROLL_OVER, this.rollOver_refurbish);
		this.refurbishButton.addEventListener(MouseEvent.ROLL_OUT, this.rollOut_refurbish);
		this.refurbishButton2.addEventListener("mouseDown", this.refurbish);
		this.refurbishButton2.addEventListener(MouseEvent.ROLL_OVER, this.rollOver_refurbish);
		this.refurbishButton2.addEventListener(MouseEvent.ROLL_OUT, this.rollOut_refurbish);
		this.childContainer.x = 30;
		this.childContainer.y = 55;
		this.childContainer.width = 172;
		this.childContainer.height = 320;
		this.childContainer.bgAlpha = 0;
		addChild(this.childContainer);
		this.backButton.addEventListener(MouseEvent.CLICK, this.back);
		this.backEndButton.addEventListener(MouseEvent.CLICK, this.backEnd);
		this.pageTextShow.text = "0 / 0";
		this.nextButton.addEventListener(MouseEvent.CLICK, this.next);
		this.initSkin();
		this.loading.x = 110;
		this.loading.y = 200;
		this.loading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
		addChild(this.loading);
		MData.getInstance().mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.resetSeleted);
		MData.getInstance().mainData.addEventListener(MainData.GET_FRIEND_LIST_LOADING, this.dataLoaded);
		MData.getInstance().mainData.addEventListener(MainData.GET_FRIEND_LIST_ERR, this.friendListErr);
	}

	// PaginationFriend.as:458-478
	private function initSkin():Void {
		var _loc1_:MaterialLib = MaterialLib.getInstance();
		if (Version.value == Version.QZONE) {
			this.close_btn.gotoAndStop(2);
			this.open_btn.gotoAndStop(2);
		}
		this.VipL1 = _loc1_.getCachedBitmapData("VipL1", 16, 13);
		this.VipL2 = _loc1_.getCachedBitmapData("VipL2", 16, 13);
		this.VipL3 = _loc1_.getCachedBitmapData("VipL3", 16, 13);
		this.VipL4 = _loc1_.getCachedBitmapData("VipL4", 16, 13);
		this.VipL5 = _loc1_.getCachedBitmapData("VipL5", 16, 13);
		this.VipL6 = _loc1_.getCachedBitmapData("VipL6", 16, 13);
		this.VipL7 = _loc1_.getCachedBitmapData("VipL7", 16, 13);
		this.level_0_skin = _loc1_.getCachedBitmapData("Sort0", 24, 24);
		this.level_1_skin = _loc1_.getCachedBitmapData("Sort1", 24, 24);
		this.level_2_skin = _loc1_.getCachedBitmapData("Sort2", 24, 24);
		this.level_3_skin = _loc1_.getCachedBitmapData("Sort3", 24, 24);
		this.level_me_skin = _loc1_.getCachedBitmapData("SortMe", 24, 24);
	}

	// PaginationFriend.as:480-488
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = null;
		if (param1.data == "reload") {
			_loc2_ = new ViewEvent("refurbish");
			dispatchEvent(_loc2_);
		}
	}

	// PaginationFriend.as:490-497
	private function search(param1:Event):Void {
		var _loc2_:ViewEvent = new ViewEvent("search");
		_loc2_.data = this.searchInputer.text;
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:499-502
	private function rollOver_search(param1:Event):Void {
		TipControl.show("MouseTip", "查找");
	}

	// PaginationFriend.as:504-507
	private function onRollOut(param1:openfl.events.MouseEvent):Void {
		Cursor.useSystem(false);
	}

	// PaginationFriend.as:509-512/:514-517
	public var pageData(get, set):Array<Dynamic>;

	private function set_pageData(param1:Array<Dynamic>):Array<Dynamic> {
		this._pageData = param1;
		return param1;
	}

	private function get_pageData():Array<Dynamic> {
		return this._pageData;
	}

	// PaginationFriend.as:519-522
	private function rollOut_next(param1:Event):Void {
		TipControl.hide();
	}

	// PaginationFriend.as:524-527
	private function rollOut_back(param1:Event):Void {
		TipControl.hide();
	}

	// PaginationFriend.as:529-539
	public function nextEnd(param1:Event):Void {
		if (this._page == this._countPage) {
			return;
		}
		var _loc2_:ViewEvent = new ViewEvent("nextEnd");
		_loc2_.data = this.searchInputer.text;
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:541-544（`Cursor.useSystem()` 原文缺省参——
	// Cursor.useSystem 缺省 true）
	private function onRollOver(param1:openfl.events.MouseEvent):Void {
		Cursor.useSystem();
	}

	// PaginationFriend.as:546-556
	public function next(param1:Event):Void {
		if (this._page == this._countPage) {
			return;
		}
		var _loc2_:ViewEvent = new ViewEvent("next");
		_loc2_.data = this.searchInputer.text;
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}

	// PaginationFriend.as:558-590（page/countPage 两 setter 先于 null 判
	// ——throw 时页码文本已写）
	public function show(param1:Array<Dynamic>, param2:Int, param3:Int):Void {
		this.page = param2;
		this.countPage = param3;
		if (param1 == null) {
			throw new openfl.errors.Error("show(参数) --> 参数错误!");
		}
		this.del();
		this.childContainer.vScrollPosition = 0;
		this._friendList = [];
		var _loc4_:Int = 0;
		while (_loc4_ < param1.length) {
			this._friendList.push(param1[_loc4_]);
			_loc4_++;
		}
		if (this.currentlyTimer != null) {
			this.currentlyTimer.stop();
			this.currentlyTimer = null;
		}
		var _loc5_:Int = 10;
		if (this._friendList.length < 10) {
			_loc5_ = As3.intOf(this._friendList.length);
		}
		var _loc6_:Int = 0;
		while (_loc6_ < _loc5_) {
			this.add(null);
			_loc6_++;
		}
	}

	// PaginationFriend.as:592-602
	public function back(param1:Event):Void {
		if (this._page == 1) {
			return;
		}
		var _loc2_:ViewEvent = new ViewEvent("back");
		_loc2_.data = this.searchInputer.text;
		this.dispatchEvent(_loc2_);
		this.loading.visible = MData.getInstance().mainData.getFriendListLoading;
	}
}
