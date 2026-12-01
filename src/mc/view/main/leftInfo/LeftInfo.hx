package mc.view.main.leftInfo;

import mc.model.ModelEvent;
import mc.view.ViewEvent;
import openfl.display.Sprite;
import openfl.events.Event;

/**
 * mc.view.main.leftInfo.LeftInfo —— LeftInfo.as 的签名面 stub（issue #93
 * write-tests；真身归本 issue「牧场主界面与入口接线」片）。左下信息区
 * 容器：MyIconBar（本人）与 FriendInfo（串门）按 mainData.me 互斥挂摘，
 * currentUserChange 时向 FriendInfo 转发 url/黄钻/昵称/经验/金币/元宝
 * 六件；unreadData 的 a/b/c/d 四键**原值**转发 iconBar 的
 * information/post/msg/gift（d 路经 Boolean() 化并或上 vipReturnGift）；
 * ViewControl "addIconToLeftInfo" 通道向 iconBar 加件。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/LeftInfo.as。
 */
@:keep
class LeftInfo extends Sprite {
	// LeftInfo.as:17-19
	private var iconBar:MyIconBar;
	private var friendInfo:FriendInfo;

	// LeftInfo.as:21-34（ctor——CatchError + 双件装配 + 四监听 +
	// setIconState 初始跑；stub 期 ctor 空）
	public function new() {
		super();
	}

	// LeftInfo.as:36-71
	private function currentUserChange(param1:ModelEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// LeftInfo.as:73-80
	private function addIconToIconBarHandler(param1:ViewEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// LeftInfo.as:82-96
	private function setIconState(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// LeftInfo.as:98-101
	private function onUncaughtError(param1:Dynamic):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// LeftInfo.as:103-110
	private function setVipReturnIconState(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
