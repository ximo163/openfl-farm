package shim;

import common.Consts;
import common.Session;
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
}
