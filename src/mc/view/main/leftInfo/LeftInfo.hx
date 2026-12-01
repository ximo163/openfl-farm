package mc.view.main.leftInfo;

import common.CatchError;
import mc.control.ViewControl;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.view.ViewEvent;
import mc.view.farm.toolBar.ToolBase;
import mc.view.main.head.Level;
import openfl.display.Sprite;
import openfl.events.Event;
import shim.As3;

/**
 * mc.view.main.leftInfo.LeftInfo —— LeftInfo.as 逐句对应（issue #93）。
 * 左下信息区容器：MyIconBar（本人）与 FriendInfo（串门）按 mainData.me
 * 互斥挂摘，currentUserChange 时向 FriendInfo 转发 url/黄钻/昵称/经验/
 * 金币/元宝六件；unreadData 的 a/b/c/d 四键**原值**转发 iconBar 的
 * information/post/msg/gift（d 路经 Boolean() 化并或上 vipReturnGift）；
 * ViewControl "addIconToLeftInfo" 通道向 iconBar 加件。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/LeftInfo.as。
 *
 * PORT-NOTE（currentUser 动态键读）：`_loc2_["headPic"]` 等 Object 动态
 * 键 → Reflect.field；yellowstatus 三态判定（无键/==0/==null 皆落 BLUE）
 * 逐字保留——原文 null 与 0 双判是 AS3 弱类型的冗余写法，照抄。
 */
@:keep
class LeftInfo extends Sprite {
	// LeftInfo.as:17-19
	private var iconBar:MyIconBar;
	private var friendInfo:FriendInfo;

	// LeftInfo.as:21-34
	public function new() {
		super();
		CatchError.catchError(this.onUncaughtError, null, this.loaderInfo);
		this.iconBar = new MyIconBar();
		this.iconBar.y = 5;
		addChild(this.iconBar);
		this.friendInfo = new FriendInfo();
		MData.getInstance().mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.currentUserChange);
		MData.getInstance().mainData.addEventListener(MainData.UNREAD_DATA, this.setIconState);
		MData.getInstance().mainData.addEventListener(MainData.VIPRETURN_GIFT_PACKAGE, this.setVipReturnIconState);
		ViewControl.getInstance().addEventListener("addIconToLeftInfo", this.addIconToIconBarHandler);
		this.setIconState();
	}

	// LeftInfo.as:36-71（me 真值双支互斥挂摘；串门支六件转发——vip 取
	// "VipL" + yellowlevel 直拼，yellowstatus 缺失/0/null 落 BLUE+空串）
	private function currentUserChange(param1:ModelEvent):Void {
		var _loc2_:Dynamic = null;
		if (MData.getInstance().mainData.me) {
			addChild(this.iconBar);
			if (contains(this.friendInfo)) {
				removeChild(this.friendInfo);
			}
		} else {
			if (contains(this.iconBar)) {
				removeChild(this.iconBar);
			}
			addChild(this.friendInfo);
			_loc2_ = MData.getInstance().mainData.currentUser;
			this.friendInfo.url = Reflect.field(_loc2_, "headPic");
			if (!As3.hasProp(_loc2_, "yellowstatus") || As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) == 0 || Reflect.field(_loc2_, "yellowstatus") == null) {
				this.friendInfo.color = Level.BLUE;
				this.friendInfo.vip = "";
			} else {
				this.friendInfo.color = Level.YELLOW;
				this.friendInfo.vip = "VipL" + Reflect.field(_loc2_, "yellowlevel");
			}
			this.friendInfo.userName = Reflect.field(_loc2_, "userName");
			this.friendInfo.exp = Reflect.field(_loc2_, "exp");
			this.friendInfo.goldValue = Reflect.field(_loc2_, "money");
			this.friendInfo.rpValue = Reflect.field(_loc2_, "moralexp");
		}
	}

	// LeftInfo.as:73-80（`as ToolBase` → isOfType 门 + cast，类型不符落
	// null 跳过）
	private function addIconToIconBarHandler(param1:ViewEvent):Void {
		var _loc2_:ToolBase = cast(Std.isOfType(param1.data, ToolBase) ? param1.data : null, ToolBase);
		if (_loc2_ != null) {
			this.iconBar.addIcon(_loc2_);
		}
	}

	// LeftInfo.as:82-96（unreadData 四键原值转发——a/b/c 不转 Boolean，
	// 唯 d 路经 Boolean() 化再或 vipReturnGift，原文不对称逐字）
	private function setIconState(param1:Event = null):Void {
		if (this.iconBar == null) {
			return;
		}
		var _loc2_:Dynamic = MData.getInstance().mainData.unreadData;
		if (_loc2_ != null) {
			this.iconBar.information = Reflect.field(_loc2_, "a");
			this.iconBar.post = Reflect.field(_loc2_, "b");
			this.iconBar.msg = Reflect.field(_loc2_, "c");
			this.iconBar.gift = As3.truthy(Reflect.field(_loc2_, "d")) || MainData.vipReturnGift;
		}
	}

	// LeftInfo.as:98-101
	private function onUncaughtError(param1:Dynamic):Void {
		param1.preventDefault();
	}

	// LeftInfo.as:103-110
	private function setVipReturnIconState(param1:Event = null):Void {
		if (this.iconBar == null) {
			return;
		}
		this.iconBar.gift = MainData.vipReturnGift;
	}
}
