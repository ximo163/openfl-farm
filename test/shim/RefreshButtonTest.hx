package shim;

import common.Consts;
import common.Session;
import entities.Friend;
import entities.Player;
import entities.StartupData;
import events.CommonEvent;
import module.FarmApplication;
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
 * stub 阶段失败点：#143 的点击分支/在飞闸原有测试已绿（implement 已交付）；
 * #230 的 decideReloadMoneyBackfill/onGameDataReloaded 是 throw stub，
 * 追加测试全部红。
 *
 * ---- issue #230（write-tests 阶段追加：刷新回填金币，红）----
 *
 * 根因事实链（// issue #230 机制事实，不再调研）：重载应答 user 块带
 * money（legacy/deploy/QFarmFlash/source/core/source/nc/mod/user_run.php
 * :276，Player.hx:101 解析进 _money），但 onReloadGameSuccess 回家分支只
 * 回填 _pf/_healthMode/_moralExp/_exp、从不赋 host._money
 *（src/module/FarmApplication.hx:640-649，原版
 * legacy/decompiled/main3_v_221/scripts/module/FarmApplication.as:669-770
 * 同盲区）——跨端（PC）花金币后真机刷新看不到新账，只有杀进程重进才更新。
 * 回填走 Session.updateHostAccount 的差值语义（src/common/Session.hx:325
 * /:342 `_money += param1`，先例 FarmApplication.hx:394 用服务器应答的
 * money 走 updateHostAccount）——它派 MSG_HOST_CHANGED，顶栏钱条与「±N」
 * 飘字都由它起（Session.hx:320-324 头注）。监听点：MSG_RELOAD_GAME_RESULT
 * 在回填完成后派发（FarmApplication.hx:675-677，data 即 StartupData）。
 *
 * 决策面契约（// issue #230「测试与验收」四条逐字对应）：
 * - 点击刷新（在家）→ 收到重载应答 → 回填，差值 = 服务器 money − 本地
 *   money，含负差、零差（零差仍算「调用」，decideReloadMoneyBackfill 返回
 *   0 而非 null）；
 * - 没有刷新点击的重载（普通回家）→ 不回填，保持原版行为；
 * - 好友农场分支（__reload__ 原地重进，应答 user 块是好友账户）→ 不回填
 *   host._money；
 * - 在飞闸挡住的连点 + 同一逻辑的第二条应答：只回填一次。
 *
 * 钉法分两层：decideReloadMoneyBackfill 纯函数表驱动钉「回填与否 + 差值」
 *（server/local 都是 Float——Player._money 是 Number 直译 Float，
 * updateHostAccount 形参是 Int，转换先例 FarmLandController.hx:289 /
 * ShopController.hx:73 的 int 形参 ToInt32 语义，测试输入全部整数值不钉
 * 截断族）；onGameDataReloaded 实例层走真 Session 单例钉端到端（点击置
 * 标志 → 应答消费标志 → host._money 精确落服务器值），并钉「调用
 * updateHostAccount」的机制面：给 Session 装真 FarmApplication（ctor
 * 初始化 m_dispatcher，FarmApplication.hx:126；addEventListener 转发
 * :510-512；Session.set_app 是纯存字段——DecorateModelTest/NPCModelTest
 * 同款钉法，setup/teardown 存还）捕获 MSG_HOST_CHANGED——updateHostAccount
 * 在 money 差值非零时恰派一条、data 即 m_host（Session.hx:380-384），直接
 * 赋值 `host._money = …` 的实现终值算式完全相同却一条都不派：顶栏不重绘、
 * 「±N」飘字不起，正是 #230 真机症状本身，终值断言拦不住它。零差的派发
 * 语义在实例层不可观测（updateHostAccount(0,…) 自带 param1 != 0 闸、什么
 * 都不派，Session.hx:342-345/:380-384），零差由纯函数行的「返回 0 而非
 * null」钉，实例层不做零差行的派发断言。FB/元宝等其它账户字段是否一并
 * 同步是 // issue #230 留给 implement 自决的面，不钉——实例断言只看
 * _money。
 */
@:access(shim.RefreshButton)
class RefreshButtonTest {
	public function new() {}

	// Session 单例跨用例共享：app 存还（DecorateModelTest setup/teardown
	// 同款先例）——updateHostAccount 的 MSG_HOST_CHANGED 经 Session.m_app
	// 派发（Session.hx:380-384），要捕获就得装真 FarmApplication；
	// host/currentUser 各用例重钉，本来就逐用例覆写
	var savedApp:FarmApplication;

	// 捕获的 MSG_HOST_CHANGED 事件序列（data 即 m_host，Session.hx:383）
	var hostChangedEvents:Array<Dynamic>;

	public function setup() {
		savedApp = Session.getInstance().app;
		var app = new FarmApplication();
		Session.getInstance().app = app;
		hostChangedEvents = [];
		app.addEventListener(Consts.MSG_HOST_CHANGED, function(e) hostChangedEvents.push(e));
	}

	public function teardown() {
		Session.getInstance().app = savedApp;
	}

	// 空实例 + 显式钉两字段（Type.createEmptyInstance 不跑 ctor，eval 上未
	// 赋值基元是 null 不是 false——UserChangingBarTest.makeBar 同款纪律）。
	// 注意按钮自己的 m_app 仍是 FakeMsgCenter（MSG_SWITCH_USER 派发面不变）；
	// MSG_HOST_CHANGED 不走这条总线——它由 Session.updateHostAccount 经
	// Session.m_app（setup 注入的真 FarmApplication）派发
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

	// ---- issue #230：刷新回填金币（全红——decideReloadMoneyBackfill /
	// onGameDataReloaded 是 throw stub）----

	// 在家 + 指定本地金币（Player({}) 的 _money 初值是 NaN——As3.floatOf 对
	// 缺键的 parseFloat 语义，Player.hx:101——必须显式钉）
	private function pinOwnFarmWithMoney(money:Float):Player {
		var host = new Player({});
		host._money = money;
		var s = Session.getInstance();
		s.host = host;
		s.currentUser = host;
		return host;
	}

	// MSG_RELOAD_GAME_RESULT 的 data 是 StartupData（FarmApplication.hx:677
	// `dispatchEvent(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, _loc2_))`，
	// _loc2_ = NetHelper.getVOData 的 StartupData）——user 块的 money 由
	// user_run.php:276 下发（Player.hx:101 解析进 _money）
	private function makeStartupData(userMoney:Float):StartupData {
		var data = new StartupData();
		data._user = new Player({});
		data._user._money = userMoney;
		return data;
	}

	// decideReloadMoneyBackfill 纯函数表驱动（// issue #230「先把判定写成
	// 纯函数」）：输入 = 待回填标志 pending × 在家 me × 服务器/本地金币，
	// 输出 = updateHostAccount 的 money 差值（null = 不调用）。差值语义
	// = 服务器 − 本地（Session.hx:342 `_money += param1` 的增量口径，
	// 服务器值经本地加法精确落齐）；负差/零差两行逐字对应 issue 的「含
	// 负差、零差两种情况」——零差仍返回 0 不是 null
	public function test_decideReloadMoneyBackfillTable() {
		var rows:Array<{label:String, pending:Bool, me:Bool, server:Float, local:Float, want:Null<Int>, src:String}> = [
			{
				// issue #230 账目表：真机 123948（本地卖果实 +1634 后的正确值），
				// PC 两次购买后服务器 121706，差值 121706 − 123948 = −2242
				label: "负差（PC 花金币，服务器低于本地）",
				pending: true, me: true, server: 121706, local: 123948, want: -2242,
				src: "// issue #230 账目表：起始 122314 → +1634 → −1467 → −775"
			},
			{
				// issue #230 现象反转面：真机卖果实那笔 +1634 本地已正确入账，
				// 若服务器值更高（PC 端卖果实/任务奖励），正差同样要补
				label: "正差（服务器高于本地）",
				pending: true, me: true, server: 123948, local: 122314, want: 1634,
				src: "// issue #230：+1634 是「真机卖果实」一笔的正差口径"
			},
			{
				label: "零差（账户本就一致）",
				pending: true, me: true, server: 123948, local: 123948, want: 0,
				src: "// issue #230「含负差、零差两种情况」：零差仍算调用，返回 0 不是 null"
			},
			{
				label: "无刷新点击（pending==false）",
				pending: false, me: true, server: 121706, local: 123948, want: null,
				src: "// issue #230「没有刷新点击的重载不回填，保持原版行为」——原版 onReloadGameSuccess 从不赋 _money（FarmApplication.as:669-770）"
			},
			{
				label: "不在在家位（me==false）",
				pending: true, me: false, server: 121706, local: 123948, want: null,
				src: "// issue #230「标志置位且在家时」——好友农场应答的 user 块是好友账户，回填它会把 host 金币改错"
			},
			{
				label: "pending==false 且 me==false",
				pending: false, me: false, server: 121706, local: 123948, want: null,
				src: "普通的好友农场往返：两条件都不满足，不回填（// issue #230）"
			}
		];
		for (row in rows) {
			var got:Null<Int> = RefreshButton.decideReloadMoneyBackfill(row.pending, row.me, row.server, row.local);
			Assert.equals(row.want, got,
				'decideReloadMoneyBackfill(${row.pending}, ${row.me}, server=${row.server}, local=${row.local}) —— ${row.label}（${row.src}）');
		}
	}

	// 端到端实例层：在家点击刷新 → 收到重载应答 → host._money 经差值增量
	// 精确落服务器值（负差/正差两行；// issue #230「调用 updateHostAccount，
	// 差值 = 服务器 money − 本地 money」——增量链 Session.hx:342 的正确性
	// 终判是 host._money == server），且机制面钉死：恰一条 MSG_HOST_CHANGED、
	// data 即 host——updateHostAccount 非零 money 差值的派发契约
	//（Session.hx:380-384）；只直接赋值 host._money 的实现终值相同却零派发
	//（顶栏不重绘、「−N」飘字不起，正是本 issue 的真机症状），两行断言合
	// 起来才钉住「调用 updateHostAccount」。零差在实例层不可观测（差 0
	// 加不加结果一样，updateHostAccount(0,…) 也不派发），零差语义由纯函数行钉
	public function test_refreshClickAtOwnFarmBackfillsServerMoneyOnReloadResult() {
		var rows:Array<{label:String, local:Float, server:Float}> = [
			{label: "负差（PC 花金币后服务器更低，issue 账目 121706 vs 123948）", local: 123948, server: 121706},
			{label: "正差（服务器更高）", local: 122314, server: 123948}
		];
		for (row in rows) {
			var host = pinOwnFarmWithMoney(row.local);
			var t = makeButton();
			t.button.onRefreshClicked(click());
			t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(row.server)));
			Assert.equals(row.server, host._money,
				'${row.label}：点击刷新后收到重载应答，host._money 精确落服务器值 ${row.server}（差值 ${row.server - row.local} 经 updateHostAccount 增量，Session.hx:342；// issue #230）');
			Assert.equals(1, hostChangedEvents.length,
				'${row.label}：恰派发一条 MSG_HOST_CHANGED——updateHostAccount 的派发契约（Session.hx:380-384 非零 money 差值恰派一条）；直接赋值的实现零派发，顶栏与「±N」飘字不起（// issue #230 真机验收要点）');
			Assert.isTrue(hostChangedEvents.length == 1 && hostChangedEvents[0].data == host,
				'${row.label}：MSG_HOST_CHANGED 的 data 即 host Player 实例（Session.hx:383 `dispatchEvent(new CommonEvent(Consts.MSG_HOST_CHANGED, this.m_host))`）');
			hostChangedEvents = [];
		}
	}

	// 没有刷新点击的重载（普通回家/往返好友）：不回填，host._money 原样、
	// 零条 MSG_HOST_CHANGED——保持原版行为（原版 onReloadGameSuccess 回家
	// 分支从不赋 _money，FarmApplication.as:669-770；// issue #230「没有
	// 刷新点击的重载（例如普通回家）：不回填」）
	public function test_reloadResultWithoutRefreshClickDoesNotBackfill() {
		var host = pinOwnFarmWithMoney(123948);
		var t = makeButton();
		// 不点击，直接喂重载应答（普通回家的 MSG_RELOAD_GAME_RESULT）
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(121706)));
		Assert.equals(123948, host._money,
			"无刷新点击的重载应答不回填：host._money 保持 123948 原样（原版重载链盲区原样保留，只在刷新点击后才扩展回填；// issue #230）");
		Assert.equals(0, hostChangedEvents.length,
			"无刷新点击的重载应答零条 MSG_HOST_CHANGED——账户未被触碰（// issue #230「保持原版行为」：原版重载链整条不动 host 账户）");
	}

	// 好友农场分支：点击发的是 __reload__ 原地重进（应答 user 块是好友
	// 账户——onReloadGameSuccess 非回家分支建的是好友 Player，
	// FarmApplication.hx:651-674），不回填 host._money、零条
	// MSG_HOST_CHANGED（// issue #230「好友农场分支：不回填」——「仅在家
	// 分支」点击才置标志）
	public function test_friendFarmRefreshDoesNotBackfillHostMoney() {
		pinFriendFarm();
		var host = Session.getInstance().host;
		host._money = 123948;
		var t = makeButton();
		t.button.onRefreshClicked(click());
		// 好友农场重载应答：user 块是好友账户的账（example 88888，不是 host 的）
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(88888)));
		Assert.equals(123948, host._money,
			"好友农场刷新应答的 user 块是好友账户，回填它会拿好友的钱改 host 的账——不回填（// issue #230「好友农场分支：不回填」）");
		Assert.equals(0, hostChangedEvents.length,
			"好友农场刷新应答零条 MSG_HOST_CHANGED——host 账户未被触碰（// issue #230「好友农场分支：不回填」）");
	}

	// 在飞闸与连点 + 同一逻辑的第二条应答：只回填一次（// issue #230「在
	// 飞闸与连点：只回填一次」）。序列（同一实例）：
	//  1) 在飞闸关闭时连点两下：都被吞、零派发、标志不置——其后的应答不回填
	//     （被闸吞掉的点击是无效点击，置了标志会污染下一次不相干的回家重载）
	//  2) 一次有效点击 + 应答：回填一次，host._money 落服务器值、恰一条
	//     MSG_HOST_CHANGED
	//  3) 同一逻辑的第二条应答（未再点击）：标志已消费，不再回填——
	//     正好盖住「连点各发了一发请求、两条应答先后回来」的双应答形态
	//  4) 再次有效点击重新武装：应答照常回填（可重复刷新的产品语义）
	public function test_backfillOnlyOnceAcrossInFlightGateAndDoubleResult() {
		var host = pinOwnFarmWithMoney(123948);
		var t = makeButton();

		// 1) 在飞期间连点两下（showLoading:true 到 false 之间，闸已绿测试钉死）
		Reflect.setField(t.button, "m_reloadInFlight", true);
		t.button.onRefreshClicked(click());
		t.button.onRefreshClicked(click());
		Assert.equals(0, t.bus.events.length, "在飞期间连点零派发（#143 在飞闸语义的前置 sanity）");
		Reflect.setField(t.button, "m_reloadInFlight", false);
		// 在飞重载（非本次刷新发起）的应答回来：被吞的点击不置标志，不回填
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(100000)));
		Assert.equals(123948, host._money,
			"在飞闸吞掉的点击不武装回填标志——其后应答（非刷新发起）不回填（// issue #230「在飞闸与连点：只回填一次」的连点面）");
		Assert.equals(0, hostChangedEvents.length,
			"被吞点击不武装：其后应答零条 MSG_HOST_CHANGED（账户未被触碰）");

		// 2) 一次有效点击 + 应答：回填，落 121706，恰一条派发
		t.button.onRefreshClicked(click());
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(121706)));
		Assert.equals(121706, host._money, "有效点击后的第一条应答回填一次（121706 − 123948 = −2242，// issue #230 账目）");
		Assert.equals(1, hostChangedEvents.length,
			"有效点击后的第一条应答恰派一条 MSG_HOST_CHANGED（updateHostAccount 增量 −2242 非零，Session.hx:380-384）");
		Assert.isTrue(hostChangedEvents[0].data == host,
			"MSG_HOST_CHANGED 的 data 即 host Player 实例（Session.hx:383）");

		// 3) 第二条应答（同一逻辑的重复落地/连点各一发的第二发）：标志已消费
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(100000)));
		Assert.equals(121706, host._money,
			"第二条应答不再回填（标志消费即清，// issue #230「只回填一次」——连点各发一发的双应答形态下第二条会把账改飞）");
		Assert.equals(1, hostChangedEvents.length,
			"第二条应答不再派发（仍累计 1 条）——「只回填一次」在派发面上的镜像：多派一条顶栏会多跳一次「±N」飘字");

		// 4) 再次有效点击重新武装：应答照常回填
		t.button.onRefreshClicked(click());
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupData(100000)));
		Assert.equals(100000, host._money, "再次点击重新武装后应答照常回填（刷新可重复使用的产品语义，// issue #230）");
		Assert.equals(2, hostChangedEvents.length,
			"重新武装后的应答恰再派一条（累计 2 条）——每次有效点击的回填各派一条，不多不少");
		Assert.isTrue(hostChangedEvents[1].data == host,
			"第二条 MSG_HOST_CHANGED 的 data 同为 host Player 实例（Session.hx:383）");
	}

	// ---- issue #465（write-tests 阶段追加：点农场图标时一并同步金币元宝，
	// 全红——shouldArmBackfillOnSwitchUser/onSwitchUserMessage 是 throw
	// stub）----
	//
	// 需求（// issue #465「要点农场图标时一并同步金币元宝」）：顶栏农场图标
	// 的 "farm" 分支与刷新按钮在家点击派发的是同一个 MSG_SWITCH_USER + null
	//（src/module/uitools/UIController.hx:271-273），按钮在 android 隐藏后
	//（本 issue 的界面隐藏面）在家刷新的触发面只剩图标，而「待回填」标志此
	// 前只有按钮点击一个置位点（onRefreshClicked 在家分支，#230）——没人置
	// 标志，图标刷新的金币/元宝不回填，#230 在 android 上等于失效。补挂第
	// 二个置位点：RefreshButton 监听 MSG_SWITCH_USER（经 m_app），按
	// shouldArmBackfillOnSwitchUser 三条件武装；消费/「只回填一次」/FB 差值
	// 全部复用 #230 的 onGameDataReloaded。本条不限 android，html5 一起生效
	//（// issue #465 实现方向）。
	//
	// #465 与 #230 断言面的差异：#230 头注写明「FB/元宝不钉——实例断言只看
	// _money」那是 #230 测试的口径（仍在原样保留）；#465 把「金币、元宝也
	// 同步成服务器的数」写成需求原文（// issue #465 行为表），本节的实例断
	// 言金币与元宝都钉。应答 user 块的 FB 下发出处 user_run.php:276
	//（`"FB":' . $list['yb']` 与 money 同行），Player.hx:102 解析进 _fb。
	//
	// 「两处不能重复处理」（// issue #465）：按钮自己点击时 onRefreshClicked
	// 先武装（#230 语义）再派发，同一条派发也会流到自己的新监听——两处武装
	// 同一个 Bool 标志幂等，消费即清的「只回填一次」不变。

	// #465：应答 user 块带 FB（user_run.php:276 `"FB":' . $list['yb']` 与
	// money 同 echo 行，Player.hx:102 解析进 _fb，makeStartupData 只钉了
	// money）——金币、元宝都要等于服务器的数
	private function makeStartupDataWithFb(userMoney:Float, userFb:Int):StartupData {
		var data = makeStartupData(userMoney);
		data._user._fb = userFb;
		return data;
	}

	// shouldArmBackfillOnSwitchUser 纯函数表驱动（// issue #465）：输入 =
	// 在飞闸 inFlight × 在家 me × MSG_SWITCH_USER 载荷，输出 = 是否武装
	// 「待回填」标志。行逐条对应 issue 测试节原文：
	//  - 在家 + null 载荷 → 武装（唯一武装行）——顶栏农场图标 "farm" 分支
	//    （UIController.hx:271-273）正是这个形态；
	//  - 在好友农场 → 不武装（issue「从好友农场点图标回家时，me 为 false，
	//    不置标志，与现在一致」——currentUser 要到应答落地才换，
	//    FarmApplication.hx:675，派发时 me 还是好友位）；
	//  - 载荷是好友 → 不武装（issue 测试节逐字行）——好友列表行点击
	//    （FriendsView.hx:438）去好友农场，不是回家的全量重载；
	//  - 载荷是 {"__reload__": true} → 不武装（issue 测试节逐字行）——
	//    好友农场原地重进（载荷字面出处 module/load/UserChangingBar.as:80）。
	//    另加 me==true 变体行：载荷门独立于在家位成立，防实现只判 me；
	//  - 在飞闸关 → 不武装（issue「重载进行中的重复点击不能让第二次应答把
	//    金币改错（现有的在飞判断要同样覆盖）」——#230 被闸吞掉的点击不置
	//    标志同款纪律）
	public function test_shouldArmBackfillOnSwitchUserTable() {
		var rows:Array<{label:String, inFlight:Bool, me:Bool, payload:Dynamic, want:Bool, src:String}> = [
			{
				label: "在家 + null 载荷 + 闸开（农场图标在家点击的唯一武装行）",
				inFlight: false, me: true, payload: null, want: true,
				src: "// issue #465「载荷为 null 且当时在自己农场（Session.me == true）时，置『待回填』标志」——UIController.hx:271-273 \"farm\" 分支的派发形态"
			},
			{
				label: "在好友农场 + null 载荷（点图标回家）",
				inFlight: false, me: false, payload: null, want: false,
				src: "// issue #465「从好友农场点图标回家时，me 为 false，不置标志，与现在一致」——派发时 currentUser 还没换（FarmApplication.hx:675）"
			},
			{
				label: "在家 + Friend 载荷（好友列表行点击）",
				inFlight: false, me: true, payload: new Friend(null), want: false,
				src: "// issue #465「载荷是好友：不置标志」——FriendsView.hx:438 去好友农场，非回家全量重载"
			},
			{
				label: "在好友农场 + __reload__ 载荷（按钮好友农场分支原地重进）",
				inFlight: false, me: false, payload: {"__reload__": true}, want: false,
				src: "// issue #465「载荷是 {\"__reload__\": true}：不置标志」——载荷字面出处 UserChangingBar.as:80"
			},
			{
				label: "在家 + __reload__ 载荷（载荷门独立于在家位）",
				inFlight: false, me: true, payload: {"__reload__": true}, want: false,
				src: "// issue #465 载荷条件独立于 me 判——防实现只判在家位漏判载荷"
			},
			{
				label: "在飞 + 在家 + null 载荷（重载进行中的重复点击）",
				inFlight: true, me: true, payload: null, want: false,
				src: "// issue #465「重载进行中的重复点击不能让第二次应答把金币改错（现有的在飞判断要同样覆盖）」——#230 被闸吞掉的点击不置标志同款纪律"
			},
			{
				label: "在飞 + 在好友农场 + null 载荷（两门皆关）",
				inFlight: true, me: false, payload: null, want: false,
				src: "// issue #465 在飞与不在家两条件任一即不武装"
			}
		];
		for (row in rows) {
			var got:Bool = RefreshButton.shouldArmBackfillOnSwitchUser(row.inFlight, row.me, row.payload);
			Assert.equals(row.want, got,
				'shouldArmBackfillOnSwitchUser(inFlight=${row.inFlight}, me=${row.me}, payload=${row.payload}) —— ${row.label}（${row.src}）');
		}
	}

	// 端到端实例层（// issue #465 测试节第 1 条逐字）：在家收到
	// MSG_SWITCH_USER + null（农场图标触发）→ 下一次重载应答后金币、元宝
	// 等于服务器值（// issue #465 行为表「并且金币、元宝也同步成服务器的
	// 数」——应答 user 块两键同行下发 user_run.php:276，差值经
	// updateHostAccount 增量精确落齐，Session.hx:342/:369）；第二次应答不
	// 再改（「只回填一次」消费即清，#230 语义不变——// issue #465 实现
	// 方向第 3 条）。收尾再触发一次重新武装照常回填（可重复刷新的产品语义，
	// 镜像 #230 序列测试第 4 步）
	public function test_farmIconSwitchUserAtOwnFarmBackfillsMoneyAndFbOnce() {
		var host = pinOwnFarmWithMoney(123948);
		host._fb = 20;
		var t = makeButton();
		// 农场图标触发：MSG_SWITCH_USER + null（UIController.hx:273 同款派发）
		t.button.onSwitchUserMessage(new CommonEvent(Consts.MSG_SWITCH_USER, null));
		// 重载应答：金币 121706（issue #230 账目「PC 两次购买后」）、元宝 15
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(121706, 15)));
		Assert.equals(121706, host._money,
			"图标触发后第一次应答：host._money 精确落服务器值 121706（差值 121706 − 123948 = −2242 经 updateHostAccount 增量；// issue #465「金币……同步成服务器的数」）");
		Assert.equals(15, host._fb,
			"图标触发后第一次应答：host._fb 精确落服务器值 15（差值 15 − 20 = −5 同一次 updateHostAccount 第三参；// issue #465「元宝也同步成服务器的数」）");
		Assert.equals(1, hostChangedEvents.length,
			"金币元宝同一次 updateHostAccount 调用恰派一条 MSG_HOST_CHANGED（Session.hx:380-384 单口派发——四参任一非零置 _loc5_ 派一条）；只赋值/拆开两次调用的实现都要么零派发要么双派发");
		Assert.isTrue(hostChangedEvents[0].data == host,
			"MSG_HOST_CHANGED 的 data 即 host Player 实例（Session.hx:383）");
		// 第二次应答（同一逻辑双落地/连点各一发）：不再改，「只回填一次」
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(100000, 999)));
		Assert.equals(121706, host._money,
			"第二次应答不再改金币（标志消费即清——// issue #465「第二次应答不再改」，#230「只回填一次」语义不变）");
		Assert.equals(15, host._fb,
			"第二次应答不再改元宝（同一条消费即清语义覆盖 FB——FB 与 money 同一次 updateHostAccount 调用同生共死）");
		Assert.equals(1, hostChangedEvents.length,
			"第二次应答不再派发（仍累计 1 条）——多派一条顶栏会多跳一次「±N」飘字");
		// 再点图标重新武装：应答照常回填（可重复刷新的产品语义）
		t.button.onSwitchUserMessage(new CommonEvent(Consts.MSG_SWITCH_USER, null));
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(100000, 30)));
		Assert.equals(100000, host._money,
			"重新触发重新武装后应答照常回填金币（100000 − 121706 = −21706；图标刷新可重复使用的产品语义，// issue #465「现在我可以直接点击农场图标进行刷新」）");
		Assert.equals(30, host._fb, "重新武装后应答照常回填元宝（30 − 15 = +15）");
		Assert.equals(2, hostChangedEvents.length,
			"重新武装后的应答恰再派一条（累计 2 条）——每次有效触发各派一条，不多不少");
	}

	// 金币零差不挡元宝差（// issue #465「金币、元宝也同步成服务器的数」）：
	// PC 端只花过元宝的场景——应答 money 与本地一致（decide 零差仍算调用，
	// 返回 0 非 null，#230 纯函数表「零差」行），FB 差值经同一次
	// updateHostAccount 落齐；money 原样不动（0 增量）。
	// 实现反面教材：money 零差时整条 return 的写法会把元宝差漏掉
	public function test_farmIconBackfillSyncsFbWhenMoneyUnchanged() {
		var host = pinOwnFarmWithMoney(123948);
		host._fb = 20;
		var t = makeButton();
		t.button.onSwitchUserMessage(new CommonEvent(Consts.MSG_SWITCH_USER, null));
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(123948, 15)));
		Assert.equals(123948, host._money,
			"金币零差：host._money 原样 123948（0 增量等价于不动，decide 零差仍算调用——#230 表驱动行「零差仍算调用，返回 0 不是 null」）");
		Assert.equals(15, host._fb,
			"金币零差下元宝照常同步：host._fb 落服务器值 15（差值 −5 经 updateHostAccount 第三参；// issue #465「元宝也同步成服务器的数」——money 零差不许把 FB 差值漏掉）");
		Assert.equals(1, hostChangedEvents.length,
			"FB 差值非零：updateHostAccount 恰派一条 MSG_HOST_CHANGED（Session.hx:369-372 param3 != 0 置 _loc5_）——顶栏元宝要重绘");
	}

	// 非武装行实例层（// issue #465 测试节第 2 条逐字）：在好友农场（null
	// 载荷回家）与载荷是好友两种触发都不置标志——其后应答（哪怕应答 user
	// 块带 host/好友的账）金币元宝原样、零条 MSG_HOST_CHANGED。在家位行的
	// 应答钉的是「不置标志」本身（me==true 时标志一旦被置，好友账户的应答
	// 会把 host 的账改飞——纯函数表行同判据）；好友农场行的应答带回家的
	// host 账户但 me==false 决定不回填——与现在一致（// issue #465 原文），
	// 不钉标志本身（me 门在 onGameDataReloaded 的 decide 里同样挡着）
	public function test_switchUserNonArmingRowsLeaveHostAccountUntouched() {
		var rows:Array<{label:String, atHome:Bool, payload:Dynamic, serverMoney:Float, serverFb:Int, src:String}> = [
			{
				// 回家应答的 user 块是 host 自己的账（122314——issue #230 账目
				// 起始值，非本地 123948），也不回填——#465 把同步面限定在
				//「在自己农场时」的触发
				label: "在好友农场点图标回家（null 载荷，me==false）",
				atHome: false, payload: null, serverMoney: 122314, serverFb: 15,
				src: "// issue #465「从好友农场点图标回家时，me 为 false，不置标志，与现在一致」——派发时 currentUser 是好友（FarmApplication.hx:675 应答落地才换）"
			},
			{
				// 应答 user 块是好友账户（88888/777 非 host 的账）——若标志被
				// 置，decide(true, true,…) 会把 host._money 改成 88888
				label: "在家点好友列表行（Friend 载荷）",
				atHome: true, payload: new Friend(null), serverMoney: 88888, serverFb: 777,
				src: "// issue #465「载荷是好友：不置标志」——FriendsView.hx:438 去好友农场的导航；应答是好友账户，回填会拿好友的钱改 host 的账"
			}
		];
		for (row in rows) {
			var host:Player;
			if (row.atHome) {
				host = pinOwnFarmWithMoney(123948);
			} else {
				pinFriendFarm();
				host = Session.getInstance().host;
				host._money = 123948;
			}
			host._fb = 20;
			var t = makeButton();
			t.button.onSwitchUserMessage(new CommonEvent(Consts.MSG_SWITCH_USER, row.payload));
			t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(row.serverMoney, row.serverFb)));
			Assert.equals(123948, host._money,
				'${row.label}：触发不置标志，应答不回填——host._money 保持 123948（${row.src}）');
			Assert.equals(20, host._fb,
				'${row.label}：host._fb 保持 20——元宝与金币同一「待回填」标志同一消费面');
			Assert.equals(0, hostChangedEvents.length,
				'${row.label}：零条 MSG_HOST_CHANGED——host 账户未被触碰');
			hostChangedEvents = [];
		}
	}

	// 按钮自己点击 + 总线回声（// issue #465 测试节第 3 条「直接点刷新按钮：
	// 行为与现在一致，不会回填两次」与实现方向「按钮自己点击时也会发这个
	// 消息，两处不能重复处理」）：真接线里按钮自己的派发也会流到自己的
	// MSG_SWITCH_USER 监听（监听与派发同一条 m_app 总线；监听先于
	// FarmApplication.onSwitchUser 同步链执行——高优先级注册的接线契约，
	// 读到的是派发前的闸值）。测试把 onRefreshClicked 实际派出去的事件原
	// 样喂回 onSwitchUserMessage（字面回声）：在家点击 → 两处武装同一个
	// Bool 标志幂等 → 应答只回填一次；好友农场点击 → 载荷 __reload__ 且
	// me==false，两处都不武装 → 应答不碰 host 的账
	public function test_refreshClickWithOwnBusEchoBackfillsOnce() {
		var host = pinOwnFarmWithMoney(123948);
		host._fb = 20;
		var t = makeButton();
		t.button.onRefreshClicked(click());
		Assert.equals(1, t.bus.events.length, "在家点击恰派发一条（#143 语义前置 sanity）");
		// 回声：onRefreshClicked 派出的正是这条事件，原样喂回自己的新监听
		var echo = cast(t.bus.events[0], CommonEvent);
		t.button.onSwitchUserMessage(echo);
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(121706, 15)));
		Assert.equals(121706, host._money,
			"按钮点击 + 回声：应答照常回填一次（onRefreshClicked 的 #230 置位不变，// issue #465「行为与现在一致」）");
		Assert.equals(15, host._fb, "按钮点击 + 回声：元宝照常回填一次");
		Assert.equals(1, hostChangedEvents.length,
			"两处触发不重复处理：点击置位 + 回声置位幂等，一次应答恰派一条 MSG_HOST_CHANGED（// issue #465「两处不能重复处理」）");
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(100000, 999)));
		Assert.equals(121706, host._money,
			"第二条应答不再回填（// issue #465「不会回填两次」——双置位没有把「只回填一次」的双应答纪律冲掉）");
		Assert.equals(1, hostChangedEvents.length, "第二条应答零新增派发（仍累计 1 条）");

		// 好友农场点击 + 回声：两处都不武装，应答（好友账户）不碰 host 的账
		hostChangedEvents = [];
		pinFriendFarm();
		host = Session.getInstance().host;
		host._money = 123948;
		host._fb = 20;
		var t2 = makeButton();
		t2.button.onRefreshClicked(click());
		Assert.equals(1, t2.bus.events.length, "好友农场点击恰派发一条（#143 语义前置 sanity）");
		var echo2 = cast(t2.bus.events[0], CommonEvent);
		t2.button.onSwitchUserMessage(echo2);
		t2.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(88888, 777)));
		Assert.equals(123948, host._money,
			"好友农场点击 + __reload__ 回声：应答（user 块是好友账户 88888）不回填——onRefreshClicked 好友分支本就不置位（#230），回声载荷 __reload__ 亦非 null（// issue #465「载荷是 {\"__reload__\": true}：不置标志」）");
		Assert.equals(20, host._fb, "好友农场点击 + 回声：元宝同样不被触碰");
		Assert.equals(0, hostChangedEvents.length, "好友农场点击 + 回声：零条 MSG_HOST_CHANGED");
		hostChangedEvents = [];
	}

	// 在飞闸同样覆盖图标触发（// issue #465「重载进行中的重复点击不能让第
	// 二次应答把金币改错（现有的在飞判断要同样覆盖）」——镜像 #230
	// test_backfillOnlyOnceAcrossInFlightGateAndDoubleResult 的闸纪律，触发
	// 从按钮点击换成 MSG_SWITCH_USER 监听）。序列（同一实例）：
	//  1) 重载在飞（经真实 MSG_USER_SWITCH_FLAG 频道关闸，showLoading:true
	//     派发点 FarmApplication.hx:828）期间的图标触发：不置标志
	//  2) 第一条应答（先前去好友农场导航那条重载的应答，user 块是好友账户
	//     88888——switchUser(null) 已把 m_backToHost 覆写成 true，
	//     FarmApplication.hx:234-242，原版重载链按回家分支处理 :640-649、
	//     MSG_RELOAD_GAME_RESULT 照派 :677）：标志没武装，回填不了，host
	//     的账不被改成好友的钱——闸门挡的正是这一笔
	//  3) 第二条应答（在飞那次触发自己的重载应答，host 的账 100000/50）：
	//     在飞触发是无效触发（#230 被吞点击同款），同样不回填
	//  4) 闸开后（收口 showLoading:false，FarmApplication.hx:620/:581/:429/
	//     :446）再触发：照常武装回填
	//  5) 其后第二条应答不再改（「只回填一次」消费即清）
	public function test_switchUserDuringInFlightReloadCannotCorruptHostAccount() {
		var host = pinOwnFarmWithMoney(123948);
		host._fb = 20;
		var t = makeButton();

		// 1) 在飞关闸 + 图标触发
		t.button.onUserSwitchFlag(new CommonEvent(Consts.MSG_USER_SWITCH_FLAG, {"showLoading": true}));
		t.button.onSwitchUserMessage(new CommonEvent(Consts.MSG_SWITCH_USER, null));

		// 2) 第一条应答拟「先前好友导航重载的应答」：user 块是好友账户
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(88888, 777)));
		Assert.equals(123948, host._money,
			"在飞期间的触发不置标志：第一条应答（先前重载的应答、好友账户 88888）不把 host 金币改成好友的钱（// issue #465「不能让第二次应答把金币改错（现有的在飞判断要同样覆盖）」）");
		Assert.equals(20, host._fb,
			"第一条应答：host._fb 同样保持 20——元宝账与金币同闸同护");
		Assert.equals(0, hostChangedEvents.length,
			"第一条应答零条 MSG_HOST_CHANGED——host 账户未被触碰");

		// 3) 第二条应答（在飞那次触发自己的重载应答，host 的账）也不回填
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(100000, 50)));
		Assert.equals(123948, host._money,
			"在飞期间触发自己的重载应答也不回填（在飞触发是无效触发——#230 被闸吞掉的点击不置标志同款纪律，否则应答顺序错位时第一条应答先消费、第二条落空）");
		Assert.equals(20, host._fb, "第二条应答：host._fb 保持 20");
		Assert.equals(0, hostChangedEvents.length, "第二条应答仍零条 MSG_HOST_CHANGED");

		// 4) 闸开后再触发：照常武装回填
		t.button.onUserSwitchFlag(new CommonEvent(Consts.MSG_USER_SWITCH_FLAG, {"showLoading": false}));
		t.button.onSwitchUserMessage(new CommonEvent(Consts.MSG_SWITCH_USER, null));
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(100000, 50)));
		Assert.equals(100000, host._money,
			"闸开后触发照常回填金币（100000 − 123948 = −23948；// issue #465「载荷为 null 且当时在自己农场时，置『待回填』标志」）");
		Assert.equals(50, host._fb, "闸开后触发照常回填元宝（50 − 20 = +30）");
		Assert.equals(1, hostChangedEvents.length, "闸开后触发：一次应答恰派一条 MSG_HOST_CHANGED");

		// 5) 第二条应答不再改（「只回填一次」消费即清）
		t.button.onGameDataReloaded(new CommonEvent(Consts.MSG_RELOAD_GAME_RESULT, makeStartupDataWithFb(77777, 7)));
		Assert.equals(100000, host._money,
			"闸开后触发的第二条应答不再改（// issue #465「第二次应答不再改」）");
		Assert.equals(1, hostChangedEvents.length, "第二条应答零新增派发（仍累计 1 条）");
	}
}
