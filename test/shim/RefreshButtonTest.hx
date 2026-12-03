package shim;

import common.Consts;
import common.Session;
import entities.Player;
import events.CommonEvent;
import openfl.events.MouseEvent;
import support.FakeMsgCenter;
import utest.Assert;

/**
 * shim.RefreshButton 的点击分支与重载在飞闸（issue #143 write-tests 阶段，
 * 对 stub 失败）。
 *
 * 被测是谁：农场状态刷新按钮——port 层有意偏差，原版没有此 UI（issue #120
 * 查证：legacy/decompiled/main3_v_221/scripts/ 全量 grep 无农场刷新按钮，
 * 只有好友列表的 refresh_btn 刷好友列表）。按钮本体/挂载/锚定归 implement
 * 的显示面 + CI 场景对拍，不进单测；本文件只钉纯决策面：两条 dispatch 分支
 * 的频道与载荷、在飞闸的开合（UserChangingBarTest 钉 onUserSwitchResult
 * 分支的同款口径：Type.createEmptyInstance 钉实例、FakeMsgCenter 收派发；
 * Session 的 me 用 RedUpWindowTest/HarvestAnimationPlusTest 的钉法先例）。
 *
 * 分支期望值出处（// issue #143 机制事实，不再调研）：
 * - 在家（me==true）→ MSG_SWITCH_USER + null：null 载荷经 onSwitchUser 尾
 *   分支 cast param1.data（src/module/FarmApplication.hx:737-740）落
 *   switchUser(null) → 预置 m_switchUser=null + m_backToHost=true 再
 *   reloadGameData("0")（FarmApplication.hx:234-242，原版
 *   FarmApplication.as:218-249）。冷启动态直接 reload（m_backToHost=false
 *   且 m_switchUser=null）会被 onReloadGameSuccess 的 null-player 分支静默
 *   丢弃（FarmApplication.hx:651-654）——为什么在家必须发 null。
 * - 好友农场（me==false）→ MSG_SWITCH_USER + {"__reload__": true}：
 *   onSwitchUser 首分支在 cast Friend 之前拦截（FarmApplication.hx:731，
 *   原版 FarmApplication.as:810 hasOwnProperty/__reload__ 双查）→ 原地
 *   重进好友农场；此时发 null 会经 switchUser(null) 把人带回自己家
 *   （:234 首支）。载荷字面 {"__reload__":true} 的 legacy 出处
 *   module/load/UserChangingBar.as:80。
 * - 频道必须是 MSG_SWITCH_USER（活频道：FarmApplication.hx:960 监听注册）
 *   而非 UserChangingBar.as:80 的 MSG_USER_SWITCH_FLAG——那条是原版死链
 *   （发的是 FLAG 频道、监听在 MSG_SWITCH_USER），UserChangingBar 照译
 *   保留，按钮直发活频道（// issue #143）。
 * - 在飞闸：MSG_USER_SWITCH_FLAG 的 showLoading:true（reloadGameData 派发
 *   FarmApplication.hx:827，原版 .as:924）到 false（收口 :619
 *   onReloadGameSuccess / :580 onReloadGameFailed / :445
 *   onCheckRequestError / :428 processNetException）之间忽略点击（防连点
 *   刷请求）；showLoading 缺位落 false——同频道同键的 UserChangingBar
 *   onUserSwitchResult 读法（module/load/UserChangingBar.hx:80-86 的
 *   Std.isOfType Bool 才收）。缺位不是假设输入：UserChangingBar.as:80 的
 *   __reload__ 重试载荷就真实落在本频道且无 showLoading 键。
 *
 * stub 阶段失败点：onRefreshClicked/onUserSwitchFlag 是 throw stub。
 */
@:access(shim.RefreshButton)
class RefreshButtonTest {
	public function new() {}

	// 空实例 + 显式钉两字段（Type.createEmptyInstance 不跑 ctor，eval 上未
	// 赋值基元是 null 不是 false——UserChangingBarTest.makeBar 同款纪律）
	private function makeButton():{button:RefreshButton, bus:FakeMsgCenter} {
		var button = Type.createEmptyInstance(RefreshButton);
		var bus = new FakeMsgCenter();
		Reflect.setField(button, "m_app", bus);
		Reflect.setField(button, "m_reloadInFlight", false);
		return {button: button, bus: bus};
	}

	// Session.me：currentUser._uId == host._uId（src/common/Session.hx:59-68，
	// 原版 Session.as:108-118）——同一 Player 实例即在家
	private function pinOwnFarm():Void {
		var host = new Player({});
		var s = Session.getInstance();
		s.host = host;
		s.currentUser = host;
	}

	// 异 _uId 即好友农场（HarvestAnimationPlusTest.pinGuestOnHostFarm 同款）
	private function pinFriendFarm():Void {
		var host = new Player({});
		host._uId = 1;
		var guest = new Player({});
		guest._uId = 2;
		var s = Session.getInstance();
		s.host = host;
		s.currentUser = guest;
	}

	private function click():MouseEvent {
		return new MouseEvent(MouseEvent.CLICK);
	}

	// 在家点击：恰一条 MSG_SWITCH_USER + null 载荷（// issue #143：null
	// 载荷才走 switchUser(null) 预置 m_backToHost=true 的全量重载链）
	public function test_clickAtOwnFarmDispatchesSwitchUserWithNullPayload() {
		pinOwnFarm();
		var t = makeButton();
		t.button.onRefreshClicked(click());
		Assert.equals(1, t.bus.events.length, "在家点击恰派发一条事件");
		var sent = cast(t.bus.events[0], CommonEvent);
		Assert.equals(Consts.MSG_SWITCH_USER, sent.type,
			"频道 == MSG_SWITCH_USER（活频道，FarmApplication.hx:960 监听；不是 UserChangingBar.as:80 的 MSG_USER_SWITCH_FLAG 死链）");
		Assert.isNull(sent.data,
			"载荷 == null：经 onSwitchUser 尾分支 cast null 落 switchUser(null)（FarmApplication.hx:737-740）→ 预置 m_backToHost=true 再 reloadGameData(\"0\")（:234-242）——冷启动态直接 reload 会被 :651-654 null-player 分支静默丢弃");
	}

	// 好友农场点击：恰一条 MSG_SWITCH_USER + __reload__ 载荷（// issue #143：
	// 原地重进好友农场；null 载荷会把人带回自己家）
	public function test_clickAtFriendFarmDispatchesSwitchUserWithReloadPayload() {
		pinFriendFarm();
		var t = makeButton();
		t.button.onRefreshClicked(click());
		Assert.equals(1, t.bus.events.length, "好友农场点击恰派发一条事件");
		var sent = cast(t.bus.events[0], CommonEvent);
		Assert.equals(Consts.MSG_SWITCH_USER, sent.type, "频道 == MSG_SWITCH_USER（同在家分支）");
		Assert.notNull(sent.data, "好友农场载荷非 null（null 会经 switchUser(null) 回家，FarmApplication.hx:234 首支）");
		if (sent.data == null) {
			return;
		}
		Assert.isTrue(Reflect.hasField(sent.data, "__reload__"),
			"载荷有 __reload__ 键——onSwitchUser 首分支的拦截判式（FarmApplication.hx:731，原版 FarmApplication.as:810 hasOwnProperty 双查）");
		Assert.equals(true, Reflect.field(sent.data, "__reload__"),
			"__reload__ == true（载荷字面出处 module/load/UserChangingBar.as:80 的 {\"__reload__\":true}）");
	}

	// 在飞期间点击忽略（表驱动两种农场上下文）：闸开合只看在飞位，不看
	// me——防连点刷请求（// issue #143）
	public function test_clickIgnoredWhileReloadInFlight() {
		var rows:Array<{me:Bool, label:String}> = [
			{me: true, label: "在家"},
			{me: false, label: "好友农场"}
		];
		for (row in rows) {
			if (row.me) {
				pinOwnFarm();
			} else {
				pinFriendFarm();
			}
			var t = makeButton();
			Reflect.setField(t.button, "m_reloadInFlight", true);
			t.button.onRefreshClicked(click());
			Assert.equals(0, t.bus.events.length,
				'${row.label}在飞期间点击零派发（showLoading:true 到 false 之间忽略，防连点刷请求，// issue #143）');
		}
	}

	// 在飞闸开合序列（// issue #143：闸 = MSG_USER_SWITCH_FLAG 最新
	// showLoading 值）。顺序表跑在**同一个**实例上——「缺位」行特意排在
	// 闸关之后：只有关闭态下 showLoading 缺位才区分「落 false 开闸」与
	// 「原样保留」，前者是 UserChangingBar.hx:80-86 的同频道同键读法
	//（Std.isOfType Bool 才收），后者会漏掉 UserChangingBar.as:80 真实
	// 发到本频道的 __reload__ 重试载荷
	public function test_userSwitchFlagTogglesInFlightGate() {
		pinOwnFarm();
		var t = makeButton();
		var rows:Array<{label:String, flag:Dynamic, sends:Bool, src:String}> = [
			{
				label: "初态（未收到任何 flag）",
				flag: null,
				sends: true,
				src: "闸初值 false——尚未 reload 时点击照常派发"
			},
			{
				label: "showLoading:true",
				flag: {"showLoading": true},
				sends: false,
				src: "reloadGameData 派发在飞标记（FarmApplication.hx:827，原版 FarmApplication.as:924）→ 闸关"
			},
			{
				label: "showLoading 缺位（__reload__ 重试载荷）",
				flag: {"__reload__": true},
				sends: true,
				src: "关闭态被缺位载荷打开：非 Bool 落 false（UserChangingBar.hx:80-86 同款读法；UserChangingBar.as:80 真实发过这种载荷到本频道）"
			},
			{
				label: "showLoading:false",
				flag: {"showLoading": false},
				sends: true,
				src: "落地/失败收口保持闸开（FarmApplication.hx:619/:580/:445/:428）"
			}
		];
		for (row in rows) {
			t.bus.events = [];
			if (row.flag != null) {
				t.button.onUserSwitchFlag(new CommonEvent(Consts.MSG_USER_SWITCH_FLAG, row.flag));
			}
			t.button.onRefreshClicked(click());
			Assert.equals(row.sends ? 1 : 0, t.bus.events.length,
				'${row.label} 后点击 ${row.sends ? "照常派发" : "被忽略"}（${row.src}）');
		}
	}
}
