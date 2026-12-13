package shim;

import common.Consts;
import common.Session;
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
 * data 即 StartupData）时按服务器 money 与本地 host._money 的差值走
 * Session.updateHostAccount（先例 FarmApplication.hx:394），顶栏经
 * MSG_HOST_CHANGED 刷新。翻译类不动，全部逻辑在本类。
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

	// install 幂等闸（重复调不挂第二个）
	private static var m_installed:Bool = false;

	public function new(param1:IMsgCenter) {
		super();
		this.m_app = param1;
		this.m_reloadInFlight = false;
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
	// MSG_SWITCH_USER+null；否则 → MSG_SWITCH_USER+{"__reload__": true}
	private function onRefreshClicked(param1:MouseEvent):Void {
		if (this.m_reloadInFlight == true) {
			return;
		}
		if (Session.getInstance().me == true) {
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
	// 同层同寿命）+ 经 m_app 接在飞频道
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.adjustPosition();
		stage.addEventListener(Event.RESIZE, this.onStageResized);
		this.m_app.addEventListener(Consts.MSG_USER_SWITCH_FLAG, this.onUserSwitchFlag);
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

	// write-tests（// issue #230）钉下的决策纯函数与 MSG_RELOAD_GAME_RESULT
	// 监听签名——实现阶段按 test/shim/RefreshButtonTest.hx 的表驱动契约填充：
	// decideReloadMoneyBackfill 只算「回填与否 + money 差值」，pending/在家
	// 判定与差值一出，updateHostAccount 的调用与标志开合全在
	// onGameDataReloaded 一侧。返回 null = 不回填；0 = 零差仍调用（// issue
	// #230「含负差、零差两种情况」）
	private static function decideReloadMoneyBackfill(pending:Bool, me:Bool, serverMoney:Float, localMoney:Float):Null<Int> {
		throw new openfl.errors.Error("not implemented");
	}

	private function onGameDataReloaded(param1:CommonEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

}
