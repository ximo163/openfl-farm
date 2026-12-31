package shim;

import common.Consts;
import common.Session;
import entities.StartupData;
import events.CommonEvent;
import interfaces.IMsgCenter;
import module.FarmApplication;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;

/**
 * shim.RefreshButton —— 农场状态刷新按钮（// issue #143 / #120）。
 *
 * 为什么存在（port 层有意偏差，原版没有此 UI）：所有者要一个不退出重进就
 * 能看到农场最新状态的悬浮刷新按钮（好友使坏的草虫、浇水、服务器时间重对
 * 齐等——issue #120）。查证 legacy/decompiled/main3_v_221/scripts/ 全量
 * grep 无农场刷新按钮，只有好友列表的 refresh_btn（刷好友列表）——本类是
 * shim 新文件，不是翻译；翻译类不许为此加任何原版没有的成员。deviation
 * 候选 `refresh-button-overlay`（按钮本体存在/固定占位/好友农场刷新=原地
 * 重进好友家而非回家），spec/deviations.json 由人维护，agent 不写。
 *
 * 点击语义（// issue #143 机制事实，不重新调研；单测 test/shim/
 * RefreshButtonTest.hx 表驱动钉死）：
 *  - 在家（Session.me==true）→ 经 m_app 派发 MSG_SWITCH_USER + null：null
 *    载荷经 onSwitchUser 尾分支落 switchUser(null) 预置 m_switchUser=null +
 *    m_backToHost=true 再 reloadGameData("0")（src/module/FarmApplication.hx
 *    :737-740/:234-242，原版 FarmApplication.as:218-249）；冷启动态直接
 *    reload（m_backToHost=false 且 m_switchUser=null）会被
 *    onReloadGameSuccess 的 null-player 分支静默丢弃（:651-654）。
 *  - 在好友农场（me==false）→ MSG_SWITCH_USER + {"__reload__": true}
 *    （载荷字面出处 module/load/UserChangingBar.as:80）——onSwitchUser 首
 *    分支在 cast Friend 之前拦截（FarmApplication.hx:731，原版 .as:810）
 *    原地重进好友农场；此时发 null 会把人带回自己家。
 *  - 频道必须直发 MSG_SWITCH_USER（活频道，FarmApplication.hx:960 监听注
 *    册）而不是 UserChangingBar.as:80 的 MSG_USER_SWITCH_FLAG——那条是原
 *    版死链（发的是 FLAG 频道、监听在 MSG_SWITCH_USER），UserChangingBar
 *    照译保留原样，本按钮不抄它。
 *  - 派发经 m_app（FarmApplication 的 IMsgCenter 面）：IMsgCenter 的
 *    addEventListener/dispatchEvent 走 FarmApplication 自带 m_dispatcher
 *    转发、不经 openfl EventDispatcher 继承链（src/interfaces/
 *    IMsgCenter.hx 头注），在按钮本体上 dispatchEvent 冒泡到不了监听者
 *    ——UserChangingBar.m_app 同款约定（module/load/UserChangingBar.hx:32）。
 *  - 重载在飞期间（MSG_USER_SWITCH_FLAG showLoading:true 到 false 之间；
 *    派发点 FarmApplication.hx:827，收口 :619/:580/:445/:428）忽略点击，
 *    防连点刷请求。
 *
 * 刷新回填金币（// issue #230，port 层扩展行为——deviation 候选
 * `refresh-button-overlay` 的待登记扩展「刷新回填金币」，原版重载链
 * onReloadGameSuccess 回家分支只回填 _pf/_healthMode/_moralExp/_exp、从不
 * 赋 _money，FarmApplication.hx:640-649 对应原版 FarmApplication.as:669-770；
 * 服务器应答 user 块带 money——legacy/deploy/QFarmFlash/source/core/source/
 * nc/mod/user_run.php:276，Player.hx:101 解析进 _money）：在家分支点击置
 * 「待回填」标志，监听 MSG_RELOAD_GAME_RESULT（FarmApplication.hx:677 派发，
 * data 即 StartupData，回家分支回填完成后才派——农场控制器同款监听先例
 * FarmLandController.hx:791）时按服务器 money 与本地 host._money 的差值走
 * Session.updateHostAccount（先例 FarmApplication.hx:394），顶栏经
 * MSG_HOST_CHANGED 刷新（钱条 NumAnimation 与「±N」飘字都由它起，
 * Session.hx:320-324 头注）。翻译类不动，全部逻辑在本类。
 *  - 自决登记（// issue #230 第 4 条留给 implement 的面）：FB（元宝，
 *    updateHostAccount 第三参）**一并差值同步**——它和 money 同盲区（原版
 *    重载链不回填、跨端消费后真机看不到新账；issue 现象原文是「没有刷新
 *    金币等信息」），差值数学与 money 同款精确落齐、消费即清的一次性语义
 *    天然限定了影响面；_exp/_moralExp 原版已回填不再重复加。重载应答链
 *    里没有任何道德值支出在飞（消费/偷菜等应答都先落账），快照即为权威。
 *  - 「只回填一次」语义：标志被其后**第一条** MSG_RELOAD_GAME_RESULT 消费
 *    即清——连点各发一发的双应答形态下第二条会把账改飞；被在飞闸吞掉的
 *    点击不置标志（吞掉的是无效点击，置了会污染下一次不相干的回家重载，
 *    单测 test_backfillOnlyOnceAcrossInFlightGateAndDoubleResult 表驱动
 *    钉死全序列）。好友农场分支点击不置标志（应答 user 块是好友账户，
 *    回填它会拿好友的钱改 host 的账）。
 *
 * 农场图标同步金币（// issue #465，deviation 候选「点农场图标同步金币」
 * 在本类头点名、由人登记，agent 不写 spec/；本条不限 android，html5 一
 * 起生效）：顶栏农场图标的 "farm" 分支与在家点本按钮派发的是同一个
 * MSG_SWITCH_USER + null（src/module/uitools/UIController.hx:271-273），
 * 按钮在 android 上本体隐藏（AndroidHiddenUi）后在家的刷新触发面只剩图
 * 标，而此前「待回填」标志只有按钮点击一个置位点——没人置标志，图标刷
 * 新的金币/元宝不回填，#230 在 android 上等于失效。本类补挂第二个置位
 * 点：监听 MSG_SWITCH_USER，按 shouldArmBackfillOnSwitchUser（在飞闸开 +
 * 在家 + 载荷 null 三条件）武装标志；标志的消费与「只回填一次」语义复用
 * #230 的 onGameDataReloaded，一处不改。载荷 null 的派发点不止图标一个
 * （Session 狗/狗粮道具使用 Session.hx:287/:295、扩建成功 farmLand/
 * FarmLandController.hx:291、狗买入 shop/ShopController.hx:111、免费装饰
 * shop/widgets/BuyDiyWindow.hx:292、UIController decorate 回家分支
 * :278）——按 issue 原文口径「载荷为 null 且当时在自己农场」判，不按派
 * 发点白名单；好友列表行点击（FriendsView.hx:438）与 Main.hx:377
 * express 的载荷是 Friend，不武装。
 *
 * 显示面（本类即显示对象，持 List_Refresh_btn 符号实例）：
 *  - 挂到 Consts.LAYER_TOPMOST（UserChangingBar 同层，遮罩亮起期间点击被
 *    在飞闸兜住——按钮 z 序在遮罩之上，防护不靠遮罩挡输入，见 handbook/
 *    architecture/refresh-button.md）；name = "__refresh__"（tools/
 *    scenario.mjs clickRefresh 执行器与探针的定位键）。
 *  - 位置锚定右下、底部工具条上方：x = stageWidth - width - 38（issue
 *    参考值 12 + 好友列表收起态条宽 24 + 2px 缓冲——参考值原样会压进
 *    收起态条带 13px，adjustPosition 里有探针实测注）、
 *    y = stageHeight - height - 72（860×500 视口不压好友列表面板收起态与
 *    ToolBar，按截图微调须保持这两条）；ADDED_TO_STAGE 首锚 + 听
 *    Event.RESIZE 重锚（ToolBar.adjustPosition/FriendsView.onResized 同款
 *    模式）+ afterAttach 重锚补按需加载窗口（库拉起前 width==0 锚偏右下，
 *    见 adjustPosition 注）。
 */
class RefreshButton extends Sprite {
	// 派发总线：install(app) 注入的 FarmApplication（UserChangingBar.m_app
	// 同款约定，module/load/UserChangingBar.hx:32）
	private var m_app:IMsgCenter;

	// 重载在飞闸：MSG_USER_SWITCH_FLAG 最新 showLoading 值（Bool 才收、缺位
	// 落 false——同频道同键的 UserChangingBar onUserSwitchResult 读法，
	// module/load/UserChangingBar.hx:80-86；UserChangingBar.as:80 的
	// {"__reload__":true} 重试载荷真实落在本频道、无 showLoading 键）。
	// true 到 false 之间 onRefreshClicked 早退忽略点击。
	private var m_reloadInFlight:Bool;

	// 「待回填」标志（// issue #230）：在家分支点击置位，其后第一条
	// MSG_RELOAD_GAME_RESULT 消费即清（消费语义见类头「只回填一次」节）。
	// 不放进 m_reloadInFlight：闸管点击忽略，标志管应答回填，正交
	private var m_pendingMoneyBackfill:Bool;

	// install 幂等闸（重复调不挂第二个）
	private static var m_installed:Bool = false;

	public function new(param1:IMsgCenter) {
		super();
		this.m_app = param1;
		this.m_reloadInFlight = false;
		this.m_pendingMoneyBackfill = false;
		this.name = "__refresh__";
		var view:List_Refresh_btn = new List_Refresh_btn();
		this.addChild(view);
		// 符号时间轴挂上后重锚一次（adjustPosition 的 width==0 异步窗口注）；
		// 已挂好的同步路径 afterAttach 立即执行，锚定幂等收敛
		SymbolClass.afterAttach(view, function(mc:MovieClip):Void {
			this.adjustPosition();
		});
		addEventListener(MouseEvent.CLICK, this.onRefreshClicked);
		addEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
	}

	/**
	 * 挂载 hook：FarmApplication.startup 末尾一行调（// PORT-UI: issue #120，
	 * 模块注册之后、setTimeout 族之前——farmView 此时已建，LAYER_TOPMOST 的
	 * GameGuide 挂载同处先例）。幂等：重复调不挂第二个。
	 */
	public static function install(app:FarmApplication):Void {
		if (m_installed == true) {
			return;
		}
		if (app == null || app.farmView == null) {
			return;
		}
		var layer = app.farmView.getLayerByName(Consts.LAYER_TOPMOST);
		if (layer == null) {
			return;
		}
		m_installed = true;
		layer.addChild(new RefreshButton(app));
	}

	// 点击分支（// issue #143）：在飞 → 忽略；Session.me==true →
	// MSG_SWITCH_USER+null；否则 → MSG_SWITCH_USER+{"__reload__": true}。
	// 在家分支在派发前武装「待回填」标志（// issue #230）：dispatchEvent 同步
	// 走完 onSwitchUser 全链、应答总是经网络异步回来，前后置等价；前置是先
	// 武装后触发的直觉序。被在飞闸吞掉的点击走不到这里——吞掉的是无效点击，
	// 武装了会污染下一次不相干的回家重载。好友农场分支不武装：应答 user 块
	// 是好友账户，回填它会拿好友的钱改 host 的账
	private function onRefreshClicked(param1:MouseEvent):Void {
		if (this.m_reloadInFlight == true) {
			return;
		}
		if (Session.getInstance().me == true) {
			this.m_pendingMoneyBackfill = true;
			this.m_app.dispatchEvent(new CommonEvent(Consts.MSG_SWITCH_USER, null));
		} else {
			this.m_app.dispatchEvent(new CommonEvent(Consts.MSG_SWITCH_USER, {"__reload__": true}));
		}
	}

	// 在飞闸喂给方：听 MSG_USER_SWITCH_FLAG，读 showLoading 更新闸（Bool 才
	// 收、缺位落 false，UserChangingBar.hx:80-86 同款读法）
	private function onUserSwitchFlag(param1:CommonEvent):Void {
		if (param1 == null || param1.data == null) {
			return;
		}
		var v:Dynamic = Reflect.field(param1.data, "showLoading");
		if (Std.isOfType(v, Bool)) {
			this.m_reloadInFlight = cast v;
		} else {
			this.m_reloadInFlight = false;
		}
	}

	// 上树后：首锚 + RESIZE 重锚（stage 监听，按钮常驻不摘——UserChangingBar
	// 同层同寿命）+ 经 m_app 接在飞频道与重载落地频道。MSG_RELOAD_GAME_RESULT
	// 弱引用注册（false, 0, true）照抄农场控制器先例（FarmLandController.hx:791
	// /BackgroundController.hx:101/NPCController.hx:115）——派发点在
	// FarmApplication.hx:677，回家分支对 host 的回填已做完，data 即 StartupData
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.adjustPosition();
		stage.addEventListener(Event.RESIZE, this.onStageResized);
		this.m_app.addEventListener(Consts.MSG_USER_SWITCH_FLAG, this.onUserSwitchFlag);
		// 优先级 1：必须排在 FarmApplication.onSwitchUser（优先级 0，
		// FarmApplication.hx:963）之前——否则其同步链先派 MSG_USER_SWITCH_FLAG
		// showLoading:true 把闸关掉，本监听读到的闸恒关、永远不武装（
		// shouldArmBackfillOnSwitchUser 头注的接线契约）。同一优先位再补一条
		// 无碍：本监听只读闸与载荷，不写派发链上的任何状态
		this.m_app.addEventListener(Consts.MSG_SWITCH_USER, this.onSwitchUserMessage, false, 1);
		this.m_app.addEventListener(Consts.MSG_RELOAD_GAME_RESULT, this.onGameDataReloaded, false, 0, true);
	}

	private function onStageResized(param1:Event):Void {
		this.adjustPosition();
	}

	// 右下、底部工具条上方（ToolBar.adjustPosition 同款锚定模式）。width 在
	// 库按需拉起的异步窗口里是 0（子件时间轴未挂）——实例位偏出右下，由
	// afterAttach 的重锚补回（install 路径库已随启动链在 Assets 里，同步绑
	// 定不走这支，但补挂幂等无害）
	private function adjustPosition():Void {
		if (stage == null) {
			return;
		}
		// 右缘总退 38px = issue 参考值 12 + 好友列表收起态条宽 24 + 2px 缓冲：
		// 收起态 FriendsView 条带贴舞台右缘（hideRight=24 布局常量，module/
		// friend/FriendsView 收起链；nodeboot 860×500 实测条带占 x∈[835,860]），
		// 参考值 12 的锚位 x=824 会压进条带 13px（探针实测），违反 issue 的
		// 「不许压好友列表面板」。y 向（[404,428] 落条带 y[79,481] 内）躲不开，
		// 只能横向让；24 是固定像素不是比例，1024 宽视口条带宽度不变、同式
		// 成立。ToolBar x∈[199,710] 横向本就无冲突。
		this.x = stage.stageWidth - this.width - 12 - 24 - 2;
		this.y = stage.stageHeight - this.height - 72;
	}

	// write-tests（// issue #230）钉下的决策纯函数：只算「回填与否 + money
	// 差值」——pending 且在家才回填，差值 = 服务器 − 本地（Session.hx:342
	// `_money += param1` 的增量口径，经本地加法精确落齐）。返回 null = 不
	// 回填（没点刷新的普通重载/好友农场分支，保持原版重载链盲区）；0 = 零差
	// 仍调用（// issue #230「含负差、零差两种情况」——updateHostAccount(0,…)
	// 自带 param1 != 0 闸什么都不派，零差实例层本就不可观测）。Float→Int
	// 经 As3.intOf（FarmLandController.hx:289 同款 int 形参 ToInt32 语义：
	// Number 截断、NaN → 0——服务器的 money 恒整数下发，user_run.php:276）
	private static function decideReloadMoneyBackfill(pending:Bool, me:Bool, serverMoney:Float, localMoney:Float):Null<Int> {
		if (pending != true || me != true) {
			return null;
		}
		return As3.intOf(serverMoney - localMoney);
	}

	// 重载落地监听（// issue #230）：消费「待回填」标志（其后第一条应答即清，
	// 无视在家位与 data 形状——连点各发一发的双应答形态下第二条会把账改飞，
	// 单测表驱动钉死全序列），置位且在家时按 decide 的差值走
	// Session.updateHostAccount。FB（元宝）一并差值同步（自决登记见类头）；
	// _exp 原版已回填不重复加（FarmApplication.hx:646-648）
	private function onGameDataReloaded(param1:CommonEvent):Void {
		if (this.m_pendingMoneyBackfill != true) {
			return;
		}
		this.m_pendingMoneyBackfill = false;
		if (param1 == null) {
			return;
		}
		var data:StartupData = Std.isOfType(param1.data, StartupData) ? cast param1.data : null;
		if (data == null || data._user == null) {
			return;
		}
		var session:Session = Session.getInstance();
		var host = session.host;
		if (host == null) {
			return;
		}
		// data 形状关先挡掉，me 位进 decide（在好友农场的应答落 null 不回填——
		// 走到这里标志已清，staleness 不会活到下一次回家）
		var d:Null<Int> = decideReloadMoneyBackfill(true, session.me == true, data._user._money, host._money);
		if (d == null) {
			return;
		}
		// _fb 是 Int 直译字段（Player.hx:37/:102），差值天然整数；
		// updateHostAccount 入口对四参统一 As3.intOf 强制（Session.hx:334-337）
		session.updateHostAccount(d, 0, data._user._fb - host._fb, 0);
	}

	// ---- issue #465（write-tests 立契约、implement 原地填实；契约钉死在
	// test/shim/RefreshButtonTest.hx 的 #465 节）----

	// write-tests（// issue #465）钉下的决策纯函数：一条 MSG_SWITCH_USER 派发
	// 是否武装「待回填」标志。三条件全真才武装（缺一即不武装）：
	//  - 在飞闸开（inFlight==false）：重载在飞期间的触发是无效触发——#230
	//    被闸吞掉的点击同款纪律（issue「重载进行中的重复点击不能让第二次
	//    应答把金币改错（现有的在飞判断要同样覆盖）」）。置了会被先前发起
	//    的那条重载的应答先消费：先前的重载若是去好友农场的导航，其应答
	//    user 块是好友账户，而 m_backToHost 已被本触发的 switchUser(null)
	//    覆写成 true（FarmApplication.hx:234-242），原版重载链把它按回家
	//    分支处理（:640-649）、MSG_RELOAD_GAME_RESULT 照派（:677）——回填
	//    它会把 host 的账改成好友的钱，闸门挡的正是这一笔。
	//  - 在家（me==true）：从好友农场点图标回家的触发 me==false（currentUser
	//    要到应答落地才换，FarmApplication.hx:675），与现在一致不置标志
	//    （issue「从好友农场点图标回家时，me 为 false，不置标志，与现在
	//    一致」）。
	//  - 载荷为 null：Friend 载荷是去好友农场（好友列表行点击，
	//    FriendsView.hx:438），{"__reload__":true} 是好友农场原地重进
	//    （onRefreshClicked 好友农场分支，载荷字面 UserChangingBar.as:80），
	//    都不是回家的全量重载；null = switchUser(null) 回家全量重载
	//    （FarmApplication.hx:234-242）——顶栏农场图标 "farm" 分支
	//    （UIController.hx:271-273）与本按钮在家点击发的都是它。
	// 接线契约（单测钉不到、implement 承接）：inFlight 读到的必须是**派发前**
	// 的闸值——本消息的监听要以高于 FarmApplication.onSwitchUser（优先级 0，
	// FarmApplication.hx:963）的优先级注册，否则 onSwitchUser 的同步链
	// （switchUser → reloadGameData → MSG_USER_SWITCH_FLAG showLoading:true，
	// :828）先跑完、同优先级后注册的本监听读到的闸恒关，永远不武装
	private static function shouldArmBackfillOnSwitchUser(inFlight:Bool, me:Bool, payload:Dynamic):Bool {
		if (inFlight == true || me != true) {
			return false;
		}
		return payload == null;
	}

	// MSG_SWITCH_USER 监听（// issue #465）：按钮在 android 上本体隐藏后
	//（AndroidHiddenUi），在家刷新的点击面只剩顶栏农场图标，而图标发的正是
	// 本按钮在家分支的同款 MSG_SWITCH_USER + null（UIController.hx:271-273）
	// ——本监听补齐「待回填」标志的第二个置位点，#230 的金币/元宝回填在按
	// 钮隐藏后照常工作。经 m_app 注册（onAddedToStage，与 onUserSwitchFlag/
	// onGameDataReloaded 同处；优先级要求见 shouldArmBackfillOnSwitchUser
	// 注）。本按钮自己点击也派发本消息（onRefreshClicked 在家分支先武装再
	// 派发）——两处武装同一个 Bool 标志幂等，「只回填一次」消费即清不变
	// （issue「按钮自己点击时也会发这个消息，两处不能重复处理」）；android
	// 的隐藏不摘监听，本监听正是隐藏后的金币同步通道
	private function onSwitchUserMessage(param1:CommonEvent):Void {
		if (shouldArmBackfillOnSwitchUser(this.m_reloadInFlight, Session.getInstance().me == true, param1 == null ? null : param1.data) == true) {
			this.m_pendingMoneyBackfill = true;
		}
	}

}
