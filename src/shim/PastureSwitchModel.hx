package shim;

import com.adobe.serialization.json.JSON;
import common.LocalData;

// PastureSwitchModel —— issue #516「[牧场入口 6/7] 点木牌进牧场、点「农场」回来」
// 的纯状态机半边（write-tests 阶段交付 stub + 测试；本类当前全部方法 throw，
// 实现阶段按下述契约充真身）。原版没有这层：农场/牧场是两个独立 swf 进程，
// 进出走 QQ 空间 toApp 页面跳转，而移植版没有 QQ web——
// src/common/misc/QzoneJSAPI.hx:132-138 的 toApp 被 available 恒 false 罩死、
// src/com/qzone/corelib/js/JSProxy.hx:109 的 toApp 同理空操作，所以两侧的
// 进/回入口（农场木牌 onEnterPasture、牧场顶栏「农场」navigateClick）点下去
// 什么都不发生。切换单元因此按 BootProgressModel 先例拆两层：本类是不碰显示
// 树、不读真实时间的决策半边（时间全由调用方喂）；布线半边（implement 阶段，
// 接进 QzoneJSAPI/JSProxy 的 toApp 各一行 PORT-NOTE 分流）做显示与钩子。
//
// ========================== 决策表（布线半边的唯一依据） ==========================
//
// 进（toApp(358, payload) → onEnterRequested；payload 形态见
// src/module/FarmApplication.hx:198-227：同宿主空串、好友 JSON.encode(param1)）：
//   state==STATE_PASTURE  → ENTER_IGNORED。已在牧场再收 358（真实来源：
//     cgi_register 的 openVipToMcFn，src/mc/control/MainCommand.hx:3136-3139）
//     不得重复建牧场/重复切换。
//   state==STATE_ENTERING → ENTER_IGNORED。装载中反复点木牌只起一次。
//   state==STATE_FARM：
//     主场景显示过（实例常驻不销毁）        → ENTER_SWITCH_INSTANT 直接复用；
//     实例已在树、场景未显示过（数据步失败）→ ENTER_RESUME_BOOT 断点续跑
//       （布线重发 mainCommand.run，不重跑 config/materials）；
//     从未起机                              → ENTER_START_BOOT（布线起 FarmWorld 链）。
//
// 回（toApp(353, payload) → onReturnRequested；payload 形态见
// src/mc/control/MainCommand.hx:3533-3539：自家 navigateClick 空串——
// src/mc/view/main/head/HeadBar.hx:162-165；好友条 nc_btn 好友 JSON——
// src/mc/view/main/friend/Friend.hx:481）：
//   state!=STATE_PASTURE  → RETURN_IGNORED；
//   空串载荷 → RETURN_OWN_FARM（布线复用 RefreshButton 现用的重载流程）；
//   JSON 载荷 → RETURN_FRIEND_FARM（布线 new Friend(解码结果) 派发
//     MSG_SWITCH_USER——农场侧原版语义：legacy/decompiled/main3_v_221/
//     scripts/module/Main.as:346-351，解码结果从 returnFriendUser() 取）。
//
// ==================== 端口调用时刻（次序由调用结构原子保障） ====================
//
// 构造时注入五个副作用口（InGamePayModel 注入口先例），模型在转移内部按下述
// 时刻调用；布线不得在外部补调、不得重排：
//   closeWindows —— 每次真实切换前恰一次（issue「切换前先关掉打开着的窗口」；
//     进：关农场开着的窗，回：关牧场开着的窗，失败回程：关牧场半途开的窗。
//     两侧共用 PopUpManager 单例——Master2.addWindowLayer 走
//     PopUpManager.init(this) + addChild(getInstance())（src/module/Master2.hx:560-565），
//     不关就带进另一侧）。
//   readShared(键) —— 每次进/回转移先逐键读「离开侧」的活值入台账（SHARED_KEYS
//     七键）。进的捕获必须先于 FarmWorld 构造器写共享位（src/FarmWorld.hx 构造器
//     写 CommonData.rslLoader/applicationDomain、装配面写 getKey），由调用结构
//     保障：onEnterRequested 返回后布线才起机。
//   writeShared(键, 值) —— 每次回/失败回程/复用进把「到达侧」的捕获值逐键写回
//     共享位；首次进入不写（牧场侧尚无捕获值，启动链自己写）。
//   dispatchExpressUserChange —— 仅复用进（SWITCH_INSTANT）恰一次：派发 stage
//     "expressUser" 让 Master2.expressUserChange 跑（src/module/Master2.hx:568：
//     useExpressUser 时 setUser + 清标志）。START_BOOT 不派发：fresh 起机的
//     好友载荷由 runFn 内联消费（src/mc/control/MainCommand.hx:1838-1841；原版
//     FarmWorld.addCallback 置位 → runFn 消费，legacy/decompiled/mcloader_v_53/
//     scripts/FarmWorld.as:178-190 + scripts/common/LocalData.as:49/51）。
//     RESUME_BOOT 同理不派发：续跑重入 runFn 自会消费，再派发反而 setUser 双跑。
//   showFailureNotice —— 三种失败每次恰一次：布线用农场现有提示窗弹
//     FAILURE_NOTICE_TEXT；失败 DiagLog 行的「停在哪一步 + 原因」取 failureInfo()。
//
// ======================= 共享位台账（issue 第 1~3 项） =======================
//
// 双边都写的静态量恰七键（common.CommonData 是农场(happyfarm3)与
// 牧场(mcloader)两份反编译类的合并单类——原版两个进程各自的静态位，移植版
// 一个进程同一批位）：
//   popupLayer —— 弹窗层（PopUpManager._stage + instance 单例，Master2.hx:560-565）
//   root       —— CommonData.root（Master2.hx:276 onAddedToStage 写 this）
//   rslLoader / rslManager / applicationDomain / getKey —— 两边各写各的
//     （FarmWorld 构造/装配与 src/module/Master2.hx:168）
//   serverTime —— 两边各自维护的时间锚（CommonData.hx:145-173 getter/setter 对）
// 捕获/恢复规则（issue 要求的裁决都写理由）：
//   农场侧：每次「进」转移（含 RESUME）都捕获——起机代码随时覆写全局位、
//     失败回程要还农场原值；重复捕获到同值无害。
//   牧场侧：仅正常回程捕获（主场景显示过的实例才算有「自己的值」）。失败回程
//     不捕获：半途写进去的是启动残值，留着只会让下次进恢复一堆垃圾；恢复
//     牧场时 cgi_enter/runFn 会重写 serverTime、装配面会重给 getKey。
//   serverTime 裁决：按「保存 getter 值、恢复走 setter」通道取还（
//     src/common/CommonData.hx:145-173：setter 在 |差|>1 秒时重锚 _clientTime），
//     隐藏期间的时间估算自行衔接；回到前台两侧都会用自己的数据回包重新对时
//     （农场 mync 重载、牧场 cgi_enter 的 setServerTime），恢复旧锚至多是短暂
//     估值、随即被覆盖——不需要更重的全局对时机制。
//   ignoreError（牧场 Master2.hx:168 置 true）不单列：它是 RSLLoader 实例上的
//     字段，rslLoader 键整体捕获/恢复已连带处理。
//
// ============================ 侧翻与皮肤路由 ============================
//
// SkinRoute.setSide 在「进」的转移内部即翻 SIDE_PASTURE（不等场景显示）：
// mc 树类的皮肤绑定发生在类初始化/Master2 构造期，bind 漏斗走 SkinRoute.route()
// 按当前侧取库（src/shim/SkinRoute.hx:21-22 注明切换单元负责 setSide），起机期间
// 就得按牧场侧取。回/失败回程在转移内部翻回 SIDE_FARM。进程默认 SIDE_FARM。
//
// ============================ 看门狗与尝试代 ============================
//
// ENTER_TIMEOUT_MS=45000 自点击时刻计（issue「45 秒还没显示主场景」），只在
// STATE_ENTERING 计时，onSceneShown 即停。三失败渠道：onLoadFailed（FarmWorld
// LOAD_ERROR——issue #513 为切换单接住而加的登记型偏差，配置/素材装载错）、
// onDataFailed（RUN_ERROR/数据回包错——runError 原版把玩家晾在 InitLoading
// 错误文案上（src/module/Master2.hx:362），这就是要自动回农场的原因）、
// onTick 超时。每次起机型进入 attempt+1，通知带代数：过代通知（上一轮迟到的
// 失败/完成）一律不作用（#474 BootProgress 教训——失败后重进的一轮不能被
// 上一轮的迟到回调打掉）。
//
// ====================== 布线半边的职责（不在本类、不进单测） ======================
//
// · toApp 分流各一行 PORT-NOTE：QzoneJSAPI.toApp 的 358 → onEnterRequested、
//   JSProxy.toApp 的 353 → onReturnRequested，其余编号照旧。
// · 显示切换随 activeSide()：隐藏离开侧、显示到达侧；装载期间农场画面留作
//   背景。隐藏侧暂停：帧循环 + 计时器停（作物走服务器时间，暂停不赔时）。
//   inputEnabled() 是两侧 stage 监听的总门（issue 第 4 项：农场
//   CursorLayer(:145)/FarmLayer(:78)/TipLayer(:114)/ToolBar(:246)/ToolBoxBar
//   (:190/:269)/ToolTipLayer(:123)/PopUpLayer(:110)，牧场 mc/view/main/cursor/
//   CursorLayer(:83)/FloatingLayer(:92)/TipLayer(:64)/WindowLayer(:132)——
//   在一边操作另一边不得有任何动作）。裁决：装载中两侧都不吃输入（农场画面
//   虽在，用户已点击离开——原版此刻页面已跳转）。
// · 农场浮层（RefreshButton、弹窗垫、newIconTip）不得盖到牧场画面。
// · 失败提示窗用农场现有提示窗；回农场重载走 RefreshButton 现用 MSG_SWITCH_USER
//   流程并带金币同步；好友载荷回程走 new Friend + MSG_SWITCH_USER。
// · TouchInputRuntime 在牧场走牧场分支，切换后存活（不重建）。
// · 帧率仍归 FrameRateGlue：牧场 22（legacy/decompiled/mcloader_v_53/scripts/
//   FarmWorld.as:37 [SWF frameRate=22]）、回农场 24。22/24 的取舍是
//   spec/modules/pasture-boot.json open_decisions 里未获批的属主裁决，本类不钉
//   帧率；确有冲突则保持 24 并写成偏差候选（issue 原文的冲突条款）。
// · DiagLog：进牧场开始/每步完成/成功/失败（步 + 原因，取 failureInfo()）/
//   回农场逐条记。
// · 实现阶段还须脚本普查七键之外其余双边写过的静态量/单例，逐个分类
//   （共用无害/切换时恢复/已处理）写进布线类头（issue 第 5 项）；完成机制
//   说明补进 handbook/architecture/pasture-mainframe.md。
//
// 实现面补充（真身落成的裁决，测试面已钉）：
//   · 串门位写在本类（镜像原版 FarmWorld.addCallback 通道——移植版没有第二个
//     进程的装载回调可挂，onEnterRequested 内联置位/清位，空串只清标志不动
//     expressUser：原版 非空才写（legacy/decompiled/mcloader_v_53/scripts/
//     FarmWorld.as:184-189），消费端只看标志（MainCommand.runFn :1838-1841），
//     残值无害）。
//   · 失败不重置内部步（_step 跨失败保留）：断点续跑「步不倒退」由 RESUME 不
//     改步、START_BOOT 重置到 CONFIG 实现；currentStep() 在 entering 态外
//     恒报 STEP_NONE（对外不暴露跨失败残步）。
//   · 失败记录 failureInfo 跨成功不清（「最近一次失败」语义，DiagLog/提示窗
//     读了就用，不回写）。
class PastureSwitchModel {
	// —— 进决策（onEnterRequested 返回值）——
	public static inline var ENTER_START_BOOT:String = "start_boot";
	public static inline var ENTER_RESUME_BOOT:String = "resume_boot";
	public static inline var ENTER_SWITCH_INSTANT:String = "switch_instant";
	public static inline var ENTER_IGNORED:String = "enter_ignored";

	// —— 回决策（onReturnRequested 返回值）——
	public static inline var RETURN_OWN_FARM:String = "return_own";
	public static inline var RETURN_FRIEND_FARM:String = "return_friend";
	public static inline var RETURN_IGNORED:String = "return_ignored";

	// —— 状态（state()）——
	public static inline var STATE_FARM:String = "farm";
	public static inline var STATE_ENTERING:String = "entering";
	public static inline var STATE_PASTURE:String = "pasture";

	// —— 失败原因（failureInfo().reason）——
	public static inline var FAIL_LOAD:String = "load";
	public static inline var FAIL_TIMEOUT:String = "timeout";
	public static inline var FAIL_DATA:String = "data";

	// —— 起机步（currentStep()/failureInfo().step）——
	public static inline var STEP_NONE:String = "none";
	public static inline var STEP_CONFIG:String = "config";
	public static inline var STEP_MATERIALS:String = "materials";
	public static inline var STEP_DATA:String = "data";

	// —— 共享位台账七键（捕获/恢复的键表，见类头「共享位台账」节）——
	public static inline var SHARED_POPUP_LAYER:String = "popupLayer";
	public static inline var SHARED_ROOT:String = "root";
	public static inline var SHARED_RSL_LOADER:String = "rslLoader";
	public static inline var SHARED_RSL_MANAGER:String = "rslManager";
	public static inline var SHARED_APPLICATION_DOMAIN:String = "applicationDomain";
	public static inline var SHARED_GET_KEY:String = "getKey";
	public static inline var SHARED_SERVER_TIME:String = "serverTime";
	public static final SHARED_KEYS:Array<String> = [
		SHARED_POPUP_LAYER, SHARED_ROOT, SHARED_RSL_LOADER, SHARED_RSL_MANAGER,
		SHARED_APPLICATION_DOMAIN, SHARED_GET_KEY, SHARED_SERVER_TIME
	];

	// issue #516：自点击起 45 秒还没显示主场景判失败回农场
	public static inline var ENTER_TIMEOUT_MS:Int = 45000;
	// issue #516 原文文案：失败回农场时布线用农场现有提示窗弹的提示
	public static inline var FAILURE_NOTICE_TEXT:String = "牧场没有加载成功，请稍后再试";

	// —— 注入的副作用口（构造时绑定，见类头「端口调用时刻」节）——
	private var readSharedPort:String->Dynamic;
	private var writeSharedPort:String->Dynamic->Void;
	private var closeWindowsPort:Void->Void;
	private var dispatchExpressUserChangePort:Void->Void;
	private var showFailureNoticePort:Void->Void;

	// —— 状态机位 ——
	private var _state:String = STATE_FARM;
	// 起机链内部步：START_BOOT 重置到 CONFIG、链通知推进、跨失败保留（断点续
	// 跑不倒退）；对外经 currentStep() 只在 entering 态暴露
	private var _step:String = STEP_NONE;
	private var _attempt:Int = 0;
	private var _bootCount:Int = 0;
	// Master2 是否已挂树过（FarmWorld.addMain 跑过）：true 时再进走断点续跑
	private var _mainEverAdded:Bool = false;
	// 主场景是否显示过（gameStart 双门齐过）：true 时再进直接复用
	private var _sceneEverShown:Bool = false;
	// 看门狗锚（起机型进入时的点击时刻；仅 entering 态计时）
	private var _anchorMs:Int = 0;
	private var _failure:{reason:String, step:String} = null;
	private var _returnFriendUser:Dynamic = null;

	// —— 台账（捕获值按侧存；牧场侧仅正常回程捕获，见类头台账规则）——
	private var farmLedger:Map<String, Dynamic> = new Map<String, Dynamic>();
	private var pastureLedger:Map<String, Dynamic> = new Map<String, Dynamic>();

	/**
	 * 副作用注入口（构造时绑定，见类头「端口调用时刻」节）：
	 * readShared(键) 读一侧共享位现值；writeShared(键, 值) 写回；
	 * closeWindows() 关即将离开一侧开着的窗；dispatchExpressUserChange() 派发
	 * stage "expressUser"；showFailureNotice() 弹 FAILURE_NOTICE_TEXT 提示窗。
	 */
	public function new(readShared:String->Dynamic, writeShared:String->Dynamic->Void,
			closeWindows:Void->Void, dispatchExpressUserChange:Void->Void,
			showFailureNotice:Void->Void) {
		this.readSharedPort = readShared;
		this.writeSharedPort = writeShared;
		this.closeWindowsPort = closeWindows;
		this.dispatchExpressUserChangePort = dispatchExpressUserChange;
		this.showFailureNoticePort = showFailureNotice;
	}

	/** 点木牌进牧场（载荷 "" = 自己，好友 JSON = 串门）。返回进决策常量。 */
	public function onEnterRequested(payload:String, nowMs:Int):String {
		// 牧场里再收 358 / 装载中反复点：忽略，零端口调用、不写串门位
		//（在飞的第一次点击决定串门位）
		if (_state != STATE_FARM) {
			return ENTER_IGNORED;
		}
		var decision:String;
		if (_sceneEverShown) {
			decision = ENTER_SWITCH_INSTANT;
		} else if (_mainEverAdded) {
			decision = ENTER_RESUME_BOOT;
		} else {
			decision = ENTER_START_BOOT;
		}
		// 真实切换前置：关离开侧（农场）开着的窗 → 捕获农场 7 键入台账
		//（捕获先于 FarmWorld 构造器写共享位，由「返回后才起机」保障）
		closeWindowsPort();
		for (key in SHARED_KEYS) {
			farmLedger.set(key, readSharedPort(key));
		}
		applyEnterPayload(payload);
		// 侧翻在转移内部即完成（不等场景显示：mc 树皮肤绑定在类初始化期）
		SkinRoute.setSide(SkinRoute.SIDE_PASTURE);
		if (decision == ENTER_START_BOOT) {
			_bootCount++;
			_attempt++;
			_step = STEP_CONFIG;
			_anchorMs = nowMs;
			_state = STATE_ENTERING;
		} else if (decision == ENTER_RESUME_BOOT) {
			_attempt++;
			// 断点步不倒退：_step 保留（实例已在树上，续跑从 data 步收尾）
			_anchorMs = nowMs;
			_state = STATE_ENTERING;
		} else {
			// SWITCH_INSTANT：恢复牧场自己的共享位（恢复写在派发前——
			// expressUserChange 里的牧场代码取到的是自己的位）
			for (key in SHARED_KEYS) {
				writeSharedPort(key, pastureLedger.get(key));
			}
			dispatchExpressUserChangePort();
			_state = STATE_PASTURE;
		}
		return decision;
	}

	/** 点顶栏「农场」（载荷 "" = 回自家，好友 JSON = 去好友农场）。返回回决策常量。 */
	public function onReturnRequested(payload:String):String {
		// 牧场态外收不到回程（原版牧场 app 没起来就不会发 353）：防御性忽略
		if (_state != STATE_PASTURE) {
			return RETURN_IGNORED;
		}
		// 关牧场开着的窗 → 捕获牧场 7 键（先捕获后恢复，否则捕到的是刚写回的
		// 农场值）→ 恢复农场 7 键
		closeWindowsPort();
		for (key in SHARED_KEYS) {
			pastureLedger.set(key, readSharedPort(key));
		}
		for (key in SHARED_KEYS) {
			writeSharedPort(key, farmLedger.get(key));
		}
		SkinRoute.setSide(SkinRoute.SIDE_FARM);
		_state = STATE_FARM;
		if (payload == null || payload == "") {
			_returnFriendUser = null;
			return RETURN_OWN_FARM;
		}
		_returnFriendUser = JSON.decode(payload);
		return RETURN_FRIEND_FARM;
	}

	/** 起机链配置步完成（FarmWorld 配置 XML 装载完，代数须匹配且在 entering 态）。 */
	public function onConfigLoaded(attempt:Int):Void {
		if (!isLiveAttempt(attempt)) {
			return;
		}
		_step = STEP_MATERIALS;
	}

	/** 主程序已挂树（FarmWorld addMain 后：materials 步完，停到 data 步）。 */
	public function onMainAdded(attempt:Int):Void {
		if (!isLiveAttempt(attempt)) {
			return;
		}
		_step = STEP_DATA;
		_mainEverAdded = true;
	}

	/** 主场景显示（Master2 gameStart 双门齐）。复用进没有此步。 */
	public function onSceneShown(attempt:Int):Void {
		if (!isLiveAttempt(attempt)) {
			return;
		}
		_sceneEverShown = true;
		_state = STATE_PASTURE;
	}

	/** 配置/素材装载错（FarmWorld LOAD_ERROR，issue #513 登记型偏差）。 */
	public function onLoadFailed(attempt:Int):Void {
		if (!isLiveAttempt(attempt)) {
			return;
		}
		failTransition(FAIL_LOAD);
	}

	/** 玩家数据请求失败（RUN_ERROR / 数据回包错）。 */
	public function onDataFailed(attempt:Int):Void {
		if (!isLiveAttempt(attempt)) {
			return;
		}
		failTransition(FAIL_DATA);
	}

	/** 布线帧回调喂时（As3.getTimer() 值；entering 态超 45 秒判超时失败）。 */
	public function onTick(nowMs:Int):Void {
		if (_state != STATE_ENTERING) {
			return;
		}
		if (nowMs - _anchorMs >= ENTER_TIMEOUT_MS) {
			failTransition(FAIL_TIMEOUT);
		}
	}

	/** 当前状态（STATE_*）。 */
	public function state():String {
		return _state;
	}

	/** 当前画面侧（SkinRoute.SIDE_*：farm 态与 entering 态都是农场背景）。 */
	public function activeSide():String {
		return _state == STATE_PASTURE ? SkinRoute.SIDE_PASTURE : SkinRoute.SIDE_FARM;
	}

	/** 侧的输入总门（issue 第 4 项；entering 态两侧都关——见类头裁决）。 */
	public function inputEnabled(side:String):Bool {
		if (_state == STATE_ENTERING) {
			return false;
		}
		return side == activeSide();
	}

	/** 当前尝试代（起机型进入 +1，复用/忽略不变）。 */
	public function currentAttempt():Int {
		return _attempt;
	}

	/** 起机链当前步（STEP_*；entering 态外为 STEP_NONE）。 */
	public function currentStep():String {
		return _state == STATE_ENTERING ? _step : STEP_NONE;
	}

	/** 最近一次失败记录（reason + step，供 DiagLog/提示窗）；无失败为 null。 */
	public function failureInfo():{reason:String, step:String} {
		return _failure;
	}

	/** 实际起机次数（ENTER_START_BOOT 计数——复用/续跑不增，10 往返钉不变）。 */
	public function bootCount():Int {
		return _bootCount;
	}

	/** 好友载荷回程的解码结果（RETURN_FRIEND_FARM 时非空，布线 new Friend(...) 用）。 */
	public function returnFriendUser():Dynamic {
		return _returnFriendUser;
	}

	// 过代/过态通知一律不作用（#474 教训：上一轮迟到的失败/完成打不掉新一轮）
	private function isLiveAttempt(attempt:Int):Bool {
		return attempt == _attempt && _state == STATE_ENTERING;
	}

	// 串门位置位/清位（原版通道：FarmWorld.addCallback 非空才写 expressUser，
	// legacy/decompiled/mcloader_v_53/scripts/FarmWorld.as:184-189；空串清标志
	// 是 issue 原文要求——原版 fresh 进程默认 false，移植版显式清到同一结果）
	private function applyEnterPayload(payload:String):Void {
		if (payload == null || payload == "") {
			LocalData.useExpressUser = false;
			return;
		}
		LocalData.expressUser = JSON.decode(payload);
		LocalData.useExpressUser = true;
	}

	// 失败回农场：关牧场半途开的窗 → 恢复农场 7 键（失败路径不捕获牧场——
	// 半途写进去的是启动残值）→ 侧翻回农场 → 弹失败提示（提示窗开在恢复完的
	// 农场共享位上）
	private function failTransition(reason:String):Void {
		_failure = {reason: reason, step: _step};
		closeWindowsPort();
		for (key in SHARED_KEYS) {
			writeSharedPort(key, farmLedger.get(key));
		}
		SkinRoute.setSide(SkinRoute.SIDE_FARM);
		_state = STATE_FARM;
		showFailureNoticePort();
	}
}
