package mc.view.main.friend;

import com.adobe.utils.StringUtil;
import common.LocalData;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.fBridge.FeartureManager;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import shim.As3;

/**
 * mc.view.main.friend.FriendLayer —— FriendLayer.as 逐句对应（issue #93）。
 * 好友栏容器：PaginationFriend 的懒建与十路事件转发（分页/搜索/刷新/
 * 串门/排序各调 mainCommand 对应方法，翻页参经 data.toString() 转串），
 * 伸缩滑动的 ENTER_FRAME 缓动（目标位 stageWidth-24/-206，步进
 * floor((目标-x)*0.4)，零停帧），展开首拉 getFriendList(false,true)
 * 门闩，刷新节流（getFriendListDelay 3000ms/limitedTimes 3 次重置——
 * 超限额走 else 双位重置、本次不发帖；type 两不沾仍计数不发帖，原文
 * quirks 逐字），灰度拦窗（friendListMod 命中时 setTimeout alertWindow
 * 后早退），滚轮 delta>0 回卷否则前进（delta==0 落 next，原文无下界）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/FriendLayer.as。
 *
 * PORT-NOTE（setTimeout rest 参）：:118 `setTimeout(this.alertWindow,
 * 120,"tip",is403)` 的 AS3 rest 参 → 闭包捕获（As3.setTimeout 无 rest），
 * ShopView:196 同款先例。
 * PORT-NOTE（toString 转串）：五路翻页/搜索委托的 `param1.data.toString()`
 * ——AS3 Object.toString 对 String 原样、数值转十进制串；Std.string 同义
 * （friend 委托 data 原样不转串，与五路不同形逐字保留）。
 */
@:keep
class FriendLayer extends Sprite {
	// FriendLayer.as:21-37（hideRight 24/showRight 206/easing 0.4 是原文
	// 行内初值逐字；getFriendListTime 字段初始化器读 getTimer()——原文
	// 声明处即初始化；getFriendListClick 是 int 隐式 0 初值照补）
	private var hideRight:Float = 24;
	private var mainData:MainData;
	private var getFriend:Bool = false;
	private var getFriendListClick:Int = 0;
	private var paginationFriend:PaginationFriend;
	private var showRight:Float = 206;
	private var offsetValue:Int = 0;
	private var easing:Float = 0.4;
	private var getFriendListTime:Int = shim.As3.getTimer();

	// FriendLayer.as:39-44
	public function new() {
		super();
		addEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.mainData = MData.getInstance().mainData;
	}

	// FriendLayer.as:46-59
	private function alertWindow(param1:String, param2:String):Void {
		var _loc3_:WindowEvent = null;
		if (StringUtil.trim(param2) != "") {
			_loc3_ = new WindowEvent(WindowEvent.OPEN);
			_loc3_.windowName = "AlertWindow";
			_loc3_.windowArgument = {
				"type": param1,
				"text": param2
			};
			ViewControl.getInstance().dispatchEvent(_loc3_);
		}
	}

	// FriendLayer.as:61-78（effHandler 缓动：offsetValue>0 目标
	// stageWidth-hideRight 否则 stageWidth-showRight；步进
	// floor((目标-x)*easing) 逐字——负数 floor 向 -inf，远离方向也成立；
	// 零步进摘 ENTER_FRAME 停帧）
	private function effHandler(param1:Event):Void {
		var _loc2_:Float = std.Math.NaN;
		if (this.offsetValue > 0) {
			_loc2_ = stage.stageWidth - this.hideRight;
		} else {
			_loc2_ = stage.stageWidth - this.showRight;
		}
		var _loc3_:Float = Math.floor((_loc2_ - this.paginationFriend.x) * this.easing);
		this.paginationFriend.x += _loc3_;
		if (_loc3_ == 0) {
			removeEventListener(Event.ENTER_FRAME, this.effHandler);
		}
	}

	// FriendLayer.as:80-83
	private function sortByExp(param1:Event):Void {
		Command.getInstance().mainCommand.sortBy("exp");
	}

	// FriendLayer.as:85-107（外层严格小于时间窗——窗关整段不进、点击不
	// 计数；内层限额内分流后 **无条件** ++getFriendListClick（type 两不
	// 沾也计数、不发帖）；超限额 else 双位重置本次不发帖——行序逐字）
	private function refurbish(param1:Event):Void {
		if (this.getFriendListTime + LocalData.getFriendListDelay < shim.As3.getTimer()) {
			if (this.getFriendListClick < LocalData.limitedTimes) {
				if (param1.type == PaginationFriend.REFURBISH) {
					Command.getInstance().mainCommand.getFriendList(true);
				} else if (param1.type == PaginationFriend.REFURBISH2) {
					Command.getInstance().mainCommand.getFriendStatus();
				}
				++this.getFriendListClick;
			} else {
				this.getFriendListTime = shim.As3.getTimer();
				this.getFriendListClick = 0;
			}
		}
	}

	// FriendLayer.as:109-138（灰度拦截包在 try 里逐字——friendListMod
	// 抛错视为未拦截放行主体；is403 真值判定：null/"" 皆不拦截）
	private function shrinkage(param1:ViewEvent):Void {
		var is403:String = null;
		var e:ViewEvent = param1;
		try {
			is403 = FeartureManager.friendListMod();
			if (As3.truthy(is403)) {
				// PORT-NOTE 见类头：rest 参 → 闭包捕获
				var tips:String = is403;
				As3.setTimeout(function():Void {
					this.alertWindow("tip", tips);
				}, 120);
				return;
			}
		} catch (e:openfl.errors.Error) {}
		if (e.data == true) {
			if (this.getFriend == false) {
				Command.getInstance().mainCommand.getFriendList(false, true);
				this.getFriend = true;
			}
			this.effStart(-1);
		} else {
			this.effStart(1);
		}
	}

	// FriendLayer.as:140-143
	private function friend(param1:ViewEvent):Void {
		Command.getInstance().mainCommand.setUser(param1.data);
	}

	// FriendLayer.as:145-150
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.createPaginationFriend();
		this.addEventListener(MouseEvent.MOUSE_WHEEL, this.MOUSE_WHEEL_);
	}

	// FriendLayer.as:152-155
	private function back(param1:ViewEvent):Void {
		Command.getInstance().mainCommand.friendBackPage(Std.string(param1.data));
	}

	// FriendLayer.as:157-162
	private function friendChange(param1:Event):Void {
		var _loc2_:Int = this.mainData.showFriendPage;
		var _loc3_:Int = this.mainData.showFriendSum;
		this.paginationFriend.show(MData.getInstance().mainData.showFriendList, _loc2_, _loc3_);
	}

	// FriendLayer.as:164-167
	private function nextEnd(param1:ViewEvent):Void {
		Command.getInstance().mainCommand.friendNextEndPage(Std.string(param1.data));
	}

	// FriendLayer.as:169-172
	private function next(param1:ViewEvent):Void {
		Command.getInstance().mainCommand.friendNextPage(Std.string(param1.data));
	}

	// FriendLayer.as:174-177
	private function backEnd(param1:ViewEvent):Void {
		Command.getInstance().mainCommand.friendBackEndPage(Std.string(param1.data));
	}

	// FriendLayer.as:179-182
	private function search(param1:ViewEvent):Void {
		Command.getInstance().mainCommand.searchFriend(Std.string(param1.data));
	}

	// FriendLayer.as:184-212（十路监听逐字——backEnd/nextEnd 两个是
	// 字面串不是常量引用，原文即此不对称；showFriendList 非空时立即首刷）
	private function createPaginationFriend():Void {
		var _loc1_:Int = 0;
		var _loc2_:Int = 0;
		if (this.paginationFriend == null) {
			this.paginationFriend = new PaginationFriend();
			this.paginationFriend.addEventListener(PaginationFriend.SHRINKAGE, this.shrinkage);
			this.paginationFriend.addEventListener(PaginationFriend.BACK, this.back);
			this.paginationFriend.addEventListener(PaginationFriend.NEXT, this.next);
			this.paginationFriend.addEventListener("backEnd", this.backEnd);
			this.paginationFriend.addEventListener("nextEnd", this.nextEnd);
			this.paginationFriend.addEventListener(PaginationFriend.SEARCH, this.search);
			this.paginationFriend.addEventListener(PaginationFriend.REFURBISH, this.refurbish);
			this.paginationFriend.addEventListener(PaginationFriend.REFURBISH2, this.refurbish);
			this.paginationFriend.addEventListener(PaginationFriend.FRIEND, this.friend);
			this.paginationFriend.addEventListener(PaginationFriend.SORT_BY_EXP, this.sortByExp);
			this.paginationFriend.x = stage.stageWidth - this.hideRight;
			this.paginationFriend.y = 80;
			addChild(this.paginationFriend);
			if (MData.getInstance().mainData.showFriendList != null) {
				_loc1_ = this.mainData.showFriendPage;
				_loc2_ = this.mainData.showFriendSum;
				this.paginationFriend.show(MData.getInstance().mainData.showFriendList, _loc1_, _loc2_);
			}
			this.mainData.addEventListener(MainData.FRIEND_CHANGE, this.friendChange);
		}
	}

	// FriendLayer.as:214-218
	private function effStart(param1:Int):Void {
		this.offsetValue = param1;
		addEventListener(Event.ENTER_FRAME, this.effHandler);
	}

	// FriendLayer.as:220-230（delta>0 回卷；else 无下界——delta 负与
	// delta==0 同落 next，原文逐字）
	private function MOUSE_WHEEL_(param1:MouseEvent):Void {
		if (param1.delta > 0) {
			this.paginationFriend.back(null);
		} else {
			this.paginationFriend.next(null);
		}
	}
}
