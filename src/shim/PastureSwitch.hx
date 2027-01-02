package shim;

import com.qzone.qui.managers.PopUpLayer;
import com.qzone.qui.managers.PopUpManager;
import common.CommonData;
import common.Consts;
import common.view.Loading;
import entities.Friend;
import events.CommonEvent;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.main.shield.InitLoading;
import module.FarmApplication;
import module.Master2;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.utils.Timer;

/**
 * shim.PastureSwitch —— issue #516「[牧场入口 6/7] 点木牌进牧场、点「农场」
 * 回来」的布线半边（判定核 shim.PastureSwitchModel，本类做显示与钩子）。
 * 原版没有这层：农场/牧场是两个独立 swf 进程、进出走 QQ 空间 toApp 页面跳
 * 转；移植版同进程共存、QQOutlets.available 恒 false，两个 toApp 空操作。
 * 本类在 QzoneJSAPI/JSProxy 的 toApp 各接一行分流（358 进、353 回，分流行
 * 本身在那两个文件里），把双向跳转落成同进程内的显示/输入/共享位切换。
 *
 * 装配：FarmApplication.startup 末尾一行 install(this)（RefreshButton/
 * TouchInput 同款先例）。install 解析出农场根（module.Main——
 * FarmApplication.view 的父）与进程根容器（向上走到顶，FarmLite）；牧场根
 * 是 FarmWorld 实例（mcloader 文档类的移植身——原版它是自己进程的舞台根
 * 孩子，移植版与 module.Main 同层挂进程根下）。
 *
 * ============================ 切换的显示纪律 ============================
 *
 * - 两侧实例常驻不销毁：离开侧 visible=false（**不是** removeChild——翻译
 *   代码里有 REMOVED_FROM_STAGE 处理器，摘树会触发它们；visible=false 在
 *   openfl 整子树关掉命中测试（DisplayObjectContainer.__hitTest 首行
 *   visible 门），对象级鼠标事件自然全灭）。
 * - 装载期间（STATE_ENTERING）农场画面留作背景（issue 裁决），牧场的
 *   Loading/InitLoading 盖在上面；此时两侧输入都关（inputEnabled 双 false
 *   ——原版此刻页面已跳转，用户什么都点不到）。
 * - mouseChildren 随 inputEnabled 翻转：离开侧的对象级事件双重死亡
 *   （visible 门 + 容器递归门），原值在 install/起机时捕获、回来恢复。
 * - 弹窗层（PopUpManager 单例）随侧迁移：gameStart 装配里 Master2.
 *   addWindowLayer 把它挂进牧场（原版两进程各自一个；台账 popupLayer 键
 *   整体捕获/恢复——见下）。失败回程时装配没跑过，popup 还在农场树上，
 *   恢复写是无操作，自洽。
 *
 * ====================== 共享位台账端口（七键读写） ======================
 *
 * readShared/writeShared 按 PastureSwitchModel.SHARED_KEYS 七键实现：
 *   popupLayer —— 捕获三元组 {PopUpManager._stage, instance, 父容器+子位}；
 *     恢复时写回 _stage 并把单例层挂回原父原位（addChildAt 钳位）。
 *   root/rslLoader/rslManager/applicationDomain/getKey —— CommonData 静态
 *     位直读直写（root 走存取器；serverTime 走 getter/setter 对——setter 在
 *     差超 1 秒时重锚 _clientTime，模型头注台账节裁决：回到前台两侧都会用
 *     自己的数据回包重新对时，恢复旧锚至多是短暂估值）。
 *
 * ====================== 隐藏侧暂停（帧循环 + 计时器） ======================
 *
 * openfl 的帧广播（ENTER_FRAME/EXIT_FRAME/RENDER/FRAME_CONSTRUCTED/
 * ACTIVATE/DEACTIVATE）不走显示树——Stage.__broadcastEvent 派给
 * `stage == this || stage == null` 的一切注册对象，visible=false、摘树都
 * 拦不住。暂停只能对注册表（DisplayObject.__broadcastEvents）动手术：
 * 按隐藏根做子树归属判定，把在册对象从六个广播数组里请出去（数组**原位**
 * 重建——替换数组对象对晚注册是安全的（注册走 map.get 取现行数组），但
 * openfl 内部另有按引用持有处，原位 splice/push 更稳；顺序精确保留：暂停
 * 时快照原数组，恢复时按「原数组元素 ∪ 暂停期间新注册」重排——隐藏侧没
 * 有可见行为，顺序意义只在恢复后与暂停前逐帧一致）。
 *
 * 计时器（issue「帧循环 + 计时器停」）：openfl.utils.Timer 没有全局注册表
 * （html5 上是原生 setInterval），全覆盖必须 patch openfl 或翻译代码——不
 * 做。本类做两件**能做的**并登记残余：① 隐藏侧显示树全树反射扫描
 * （Type.getInstanceFields + Reflect.field，存取器读不到自然跳过）把显示
 * 对象自己持有的 Timer 停掉（stop() 保 currentCount、start() 续跑剩余次
 * 数，正是暂停语义）；② 农场心跳 FarmApplication.m_mainLoop 显式停/启
 * （非显示对象持有，扫描摸不到，@:privateAccess 只读不写）。恢复时只重启
 * 「暂停时被停的」那些。残余（普查登记，不构成 BLOCKED——理由逐条）：
 *   - As3.setTimeout/haxe.Timer 一次性延时：无注册表、不可停。在隐藏期间
 *     到点即跑——跑的是 UI 收尾/提示自摘一类（LiteUI 摘除、setCursor），
 *     视觉不可见、不改服务器账，**无害**；
 *   - 非显示对象持有的循环 Timer（framework FarmLandModel 400ms 生长循环、
 *     Master2 构造的 120s gc 心跳——后者 gc 本体是 LocalConnection 空操作
 *     shim）：反射扫描摸不到容器外对象。继续跑的代价是隐藏侧模型数据翻
 *     新（不可见）与微量 CPU；生长走服务器时间，作物不赔时。**无害**；
 *   - 网络超时计时器（HttpOperationEx 1000ms 一族）：应答在飞的一过性计
 *     时器，停了反而吃掉超时保护。**不应停**。
 *
 * ==================== stage 输入监听的剥离/恢复 ====================
 *
 * visible=false 杀不掉**挂在 stage 上**的监听器——广播/冒泡到 stage 的事
 * 件照派（issue 第 4 项点名的农场 CursorLayer/FarmLayer/TipLayer/ToolBar/
 * PopUpLayer 与牧场 CursorLayer/FloatingLayer/TipLayer/WindowLayer 全是
 * 这类）。本类在离开侧把鼠标/键盘族（INPUT_TYPES 13 种）的 stage 监听从
 * stage.__eventMap 里扫出来下架入册（弱引用监听经 weakRefCallback.deref()
 * 解析——js/html5 限定通道，其余目标 callback 直存），回侧时原样注册回
 * （type/callback/capture/priority/useWeakReference 五元组）。机制不变式：
 * **扫的时候台上只有离开侧的监听在册**——装载期农场监听已下架而牧场监听
 * 尚未注册（它们全部生在 gameStart 装配里；装配与「主场景显示」检测同在
 * RUN_COMP 一次派发内同步完成，中间没有输入事件能插进来），回农场时农场
 * 的在架上、牧场的在册。幸存豁免（共用件，剥离即永久残废）：
 *   - TouchInputRuntime 的 9 条鼠标族 stage 监听（输入适配层，两侧共用，
 *     牧场侧走牧场分支——回调名册 TouchInputRuntime.STAGE_INPUT_CALLBACKS，
 *     PORT-NOTE 在该类）；
 *   - PopUpLayer.stageKeyUp（共用弹窗单例的 Enter 派发——实例唯一，挂在
 *     stage 上不属于任何一侧；弹窗全关时它读 items 空数组是空转，无害）。
 * 比对走 Reflect.compareMethods（js/eval 双目标实测：方法闭包身份稳定、
 * 跨实例同源方法判等正确）。
 * 恢复的注册序说明：openfl 按 priority 排序插入，同优先级内**后注册靠后**
 * ——下架再注册会损失同优先级的原始相对次序。输入族内同优先级同型监听
 * 之间没有已知的同帧写依赖（光标/提示/点击响应各管各的显示件），裁决为
 * 可接受残余，登记于此。
 * 残余风险（登记）：隐藏侧代码在隐藏期间**新注册**stage 输入监听（数据回
 * 包驱动的迟注册）会直接活到台上。现状普查无实例（两侧的 stage 输入监听
 * 全部在装配期同步注册——农场 startup 链、牧场 gameStart 装配），登记为
 * 已知边界。
 *
 * ============================ 起机链钩子 ============================
 *
 * 模型五个通知的接法（通知全部带代数，过代不作用——模型内闸）：
 *   - onConfigLoaded/onMainAdded：farmWorld 上**捕获段** Event.ADDED 监听
 *     （openfl 的 ADDED/REMOVED 只走捕获下行 + AT_TARGET，祖先观察必须
 *     useCapture=true），目标分流：common.view.Loading 入树 = 配置步完；
 *     module.Master2 入树 = 素材步完。
 *   - onSceneShown：同监听位看 Event.REMOVED——InitLoading 在 gameStart
 *     装配里 removeChild（Master2.hx:233），装配完成即主场景显示。
 *   - onLoadFailed：farmWorld 的 LOAD_ERROR（issue #513 登记型偏差）。
 *   - onDataFailed：MData.getInstance().mainData 的 RUN_ERROR（install 时
 *     永久挂一条——Master2 自己不摘，多一条无害）。
 *   - 看门狗：根容器常挂 ENTER_FRAME 喂 model.onTick(As3.getTimer())。
 *   代数在 onEnterRequested 返回后立即读 currentAttempt() 存 hookAttempt，
 *   钩子回调全部读这个字段（不靠闭包捕获——START 失败后再点木牌是新一轮
 *   START，闭包里的旧代数会让新轮通知全灭）。
 *   RESUME 续跑：重发 Command.getInstance().mainCommand.run()（RUN_COMP/
 *   RUN_ERROR 监听 Master2 从不摘，仍在册；双闸 dataComp=false/addComp=
 *   true 未复位，装配会正确跑完——推导见模型头注）。
 *   START 再起（前一轮 scrap）：旧 farmWorld 摘钩 + 离树 + 丢弃其暂停册/
 *   输入架（scrap 的物件永不复活）。
 *
 * ============================ 回程与失败 ============================
 *
 * 回农场（model.onReturnRequested 之后）：
 *   RETURN_OWN_FARM → theApp 派 MSG_SWITCH_USER+null——RefreshButton 在家
 *     点击的同一通道（FarmApplication.onSwitchUser 落 switchUser(null) →
 *     reloadGameData("0")；RefreshButton 的优先级 1 监听在 inFlight==
 *     false && me==true && payload==null 时武装金币回填，重载落地经
 *     MSG_RELOAD_GAME_RESULT 差值同步金币——issue 要的「金币同步」白拿）。
 *   RETURN_FRIEND_FARM → new Friend(model.returnFriendUser()) 作载荷派发
 *     ——农场侧原版串门语义（legacy/decompiled/main3_v_221/scripts/
 *     module/Main.as:346-351 的 startGame 直达支同款）。
 * 失败回程：模型 failTransition 内部已恢复农场七键 + 弹提示窗（
 * showFailureNoticePort → 农场现有 AlertWindow，文案「牧场没有加载成功，
 * 请稍后再试」——提示在恢复完之后弹，弹窗落在农场树上）；布线检测到
 * entering→farm 跳变后做显示/输入/暂停的反向装配（牧场 scrap 隐藏暂停、
 * 农场恢复）+ DiagLog 失败行（步 + 原因取 failureInfo()）。
 *
 * ============ issue 第 5 项普查：七键之外的双侧写静态量/单件 ============
 *
 * 方法：正则扫 src/（CommonData|LocalData|MaterialLib|INI|Version|JSProxy|
 * EventRecorder|CatchError|PopUpManager）.字段= 的写入点，按 farm 树/mc
 * 树分侧取交集，再人工核读侧。分类：
 *   【已处理（七键台账）】CommonData.root/serverTime/getKey/rslLoader/
 *     rslManager/applicationDomain + popupLayer 单例——捕获/恢复见上。
 *   【已处理（本类机制）】stage 输入族监听注册（剥离/恢复）、帧广播注册
 *     （暂停/恢复手术）、openfl.utils.Timer 显示件持有者（扫描暂停）。
 *   【共用无害】
 *     - CommonData.APP_DOMAIN：两侧写同一个对象（ApplicationDomain.
 *       currentDomain 进程唯一——FarmLite:500/Main:243/FarmWorld:171）；
 *     - MaterialLib.getInstance() 域栈：两侧 addMain 各 push 一次域——
 *       原版两进程各自一份、移植版累计不清；openfl 符号取件走 Assets 库
 *       不消费该栈，读侧只有 push 没有 pop 语义依赖，累积无害；
 *     - JSProxy.addCallBackProxy 与 CommonData.addCallBackProxy：两个不
 *       同静态位，牧场写前者（FarmWorld:89）、农场写后者（FarmLite:501）
 *       互不覆盖；QQOutlets 恒 no-op 下两闭包同为死通道；
 *     - PopUpLayer.stageKeyUp 的 stage 注册：见上幸存豁免，弹窗全关即空转；
 *     - stage.scaleMode/align/showDefaultContextMenu：两侧写同值
 *       （NO_SCALE/TOP_LEFT/false）；
 *     - Font.registerFont（两本嵌入字体互不冲突）、Security.allowDomain
 *       （openfl html5 空操作）、CatchError 全局钩子（进程级单份）、
 *       shim.LocalConnection（gc hack 空操作 shim）；
 *     - LocalData.mode/xymode：仅牧场链写读（FarmWorld:429-430 写；
 *       common.INI.getPostUrl 与 mc GetCropID 读——INI 是牧场域配置类，
 *       农场链全程不读这两位），农场侧无消费面，牧场独占；
 *     - 帧率：牧场链原版 22fps（mcloader 头）对农场 24fps——FrameRateGlue
 *       钉死 24 不归本类翻（spec/modules/pasture-boot.json open_decisions
 *       未获批的属主裁决），按 issue 冲突条款保持 24 并登记偏差候选。
 *   【不在册（扫不到/不该停，理由见「隐藏侧暂停」节）】As3.setTimeout 一
 *     过性延时、非显示对象持有的循环 Timer（FarmLandModel 生长循环、
 *     Master2 gc 心跳）、网络超时计时器。
 */
class PastureSwitch {
	// toApp 应用号：358=牧场（QzoneJSAPI 农场侧入口）、353=农场（JSProxy
	// 牧场侧回程）——原版 QQ 空间应用 id，分流判据字面量
	public static inline var APP_ID_PASTURE:Int = 358;
	public static inline var APP_ID_FARM:Int = 353;

	// Master2.executeRun 挂在 stage 上的串门直达事件名（Master2.as:407）
	static inline var EXPRESS_USER_EVENT:String = "expressUser";

	// 输入族清扫面：鼠标十型 + 键盘两型 + MOUSE_LEAVE（issue 第 4 项点名
	// 件与 Master2.hx:238-239 的注册面全覆盖）
	static final INPUT_TYPES:Array<String> = [
		MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_UP, MouseEvent.MOUSE_MOVE, MouseEvent.CLICK,
		MouseEvent.DOUBLE_CLICK, MouseEvent.MOUSE_OVER, MouseEvent.MOUSE_OUT, MouseEvent.ROLL_OVER,
		MouseEvent.ROLL_OUT, MouseEvent.MOUSE_WHEEL,
		KeyboardEvent.KEY_DOWN, KeyboardEvent.KEY_UP,
		Event.MOUSE_LEAVE
	];

	// 帧广播六型（DisplayObject.addEventListener 的注册表推送面，openfl
	// 9.5.2 DisplayObject.hx:1166）
	static final BROADCAST_TYPES:Array<String> = [
		Event.ACTIVATE, Event.DEACTIVATE, Event.ENTER_FRAME, Event.EXIT_FRAME, Event.FRAME_CONSTRUCTED, Event.RENDER
	];

	static var installed:Bool = false;
	static var model:PastureSwitchModel;
	static var theApp:FarmApplication;
	static var stageRef:DisplayObjectContainer;
	static var farmRoot:DisplayObjectContainer;
	static var rootContainer:DisplayObjectContainer;
	static var farmWorld:FarmWorld;

	// mouseChildren 原值（恢复不写死 true——原值是什么还什么）
	static var farmMouseChildrenOrig:Bool = true;
	static var worldMouseChildrenOrig:Bool = true;

	// 起机钩子的当代代数（-1 = 无在飞起机；钩子回调读它不用闭包捕获，见类头）
	static var hookAttempt:Int = -1;
	static var hooksAttached:Bool = false;

	// 输入架：下架监听五元组 + 原下标（恢复序参照）；按侧分册
	static var farmInputShelf:Array<ShelfEntry> = [];
	static var pastureInputShelf:Array<ShelfEntry> = [];
	static var farmInputStripped:Bool = false;
	static var pastureInputStripped:Bool = false;

	// 帧暂停册：type → 暂停时原数组快照（按侧）
	static var farmFrames:Map<String, Array<DisplayObject>> = new Map();
	static var pastureFrames:Map<String, Array<DisplayObject>> = new Map();

	// 暂停时被停掉的 Timer（恢复只重启这些）；按侧
	static var farmPausedTimers:Array<Timer> = [];
	static var pasturePausedTimers:Array<Timer> = [];

	/**
	 * 接线入口：FarmApplication.startup 末尾调（RefreshButton/TouchInput
	 * 同款先例）。幂等。装配内容：模型（五个端口）+ 看门狗心跳 +
	 * RUN_ERROR 永久监听 + 根容器解析。
	 */
	public static function install(app:FarmApplication):Void {
		if (installed) {
			return;
		}
		if (app == null || app.view == null || app.view.parent == null) {
			return;
		}
		var stage = app.view.stage;
		if (stage == null) {
			return;
		}
		installed = true;
		theApp = app;
		stageRef = stage;
		// 农场根 = module.Main 实例（view 的直接父——Application ctor
		// param2.addChild(_view)；整棵农场子树含弹窗层都挂在它下面）
		farmRoot = app.view.parent;
		farmMouseChildrenOrig = farmRoot.mouseChildren;
		// 进程根容器（FarmLite/文档根）：向上走到顶——farmWorld 与 module.Main
		// 同层挂它下面（原版 FarmWorld 是 mcloader 文档类、自身即根孩子）
		var walk:DisplayObjectContainer = farmRoot;
		while (walk.parent != null) {
			walk = walk.parent;
		}
		rootContainer = walk;
		model = new PastureSwitchModel(readShared, writeShared, closeWindows, dispatchExpressUserChange, showFailureNotice);
		// 看门狗心跳：根容器永不在隐藏子树内（它是两侧的公共祖先），帧广播
		// 手术摸不到它
		rootContainer.addEventListener(Event.ENTER_FRAME, onWatchTick);
		// RUN_ERROR 永久挂（Master2 自己不摘这条，多一条监听无害；过代/过态
		// 由模型 isLiveAttempt 闸掉）
		MData.getInstance().mainData.addEventListener(MainData.RUN_ERROR, onDataErrorEvent);
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "pastureSwitch installed"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
	}

	// —— toApp 分流入口（QzoneJSAPI/JSProxy 各一行调进来）——

	/** 点木牌进牧场（QzoneJSAPI.toApp 的 358 分流）。payload 原文透传。 */
	public static function enterPasture(payload:String):Void {
		if (!installed) {
			return;
		}
		var decision:String = model.onEnterRequested(payload, As3.getTimer());
		if (decision == PastureSwitchModel.ENTER_IGNORED) {
			DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "pastureSwitch enter ignored state=" + model.state()); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			return;
		}
		hookAttempt = model.currentAttempt();
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE,
			"pastureSwitch enter start decision=" + decision + " attempt=" + hookAttempt
			+ (payload == null || payload == "" ? " self" : " friend")); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		// 进转移公共前置：农场输入下台（装载期两侧都不吃输入——issue 裁决）
		// + 输入门翻转。模型的 closeWindows/捕获/侧翻已在 onEnterRequested 内
		// 同步完成
		stripInputFor(farmInputShelf);
		farmInputStripped = true;
		if (decision == PastureSwitchModel.ENTER_START_BOOT) {
			scrapOldWorld();
			startBootChain();
		} else if (decision == PastureSwitchModel.ENTER_RESUME_BOOT) {
			// 断点续跑：钩子是失败回程时摘掉的，重挂；RUN_COMP/RUN_ERROR 监听
			// Master2 从不摘，重发 run() 即续（装配双闸推导见类头）
			attachBootHooks();
			Command.getInstance().mainCommand.run();
		} else {
			// SWITCH_INSTANT：恢复写与 expressUser 派发已在模型内完成，直接落
			// 终态显示
			showPastureTerminal();
		}
		applyMouseChildrenGates();
	}

	/** 点顶栏「农场」回农场（JSProxy.toApp 的 353 分流）。payload 原文透传。 */
	public static function returnToFarm(payload:String):Void {
		if (!installed) {
			return;
		}
		var decision:String = model.onReturnRequested(payload);
		if (decision == PastureSwitchModel.RETURN_IGNORED) {
			return;
		}
		hookAttempt = -1;
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE,
			"pastureSwitch return decision=" + decision); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		showFarmTerminal();
		if (decision == PastureSwitchModel.RETURN_OWN_FARM) {
			// RefreshButton 在家点击的同一通道：onSwitchUser 落 switchUser(null)
			// → reloadGameData("0")；RefreshButton 的优先级 1 监听武装金币回填
			//（inFlight==false && me==true && payload==null），重载落地差值同步
			theApp.dispatchEvent(new CommonEvent(Consts.MSG_SWITCH_USER, null));
		} else {
			// 好友载荷回程：农场侧原版串门语义（module/Main.as:346-351
			// startGame 直达支）——new Friend(解码) 作 MSG_SWITCH_USER 载荷
			theApp.dispatchEvent(new CommonEvent(Consts.MSG_SWITCH_USER, new Friend(model.returnFriendUser())));
		}
	}

	// —— 模型五个副作用端口 ——

	// 七键读（popupLayer 捕三元组，余者 CommonData 直读；serverTime 走
	// getter——模型台账节裁决的「保存 getter 值」通道）
	static function readShared(key:String):Dynamic {
		switch (key) {
			case PastureSwitchModel.SHARED_POPUP_LAYER:
				var inst:PopUpLayer = @:privateAccess PopUpManager.instance;
				if (inst == null) {
					return null;
				}
				var parent:DisplayObjectContainer = inst.parent;
				return {
					stage: @:privateAccess PopUpManager._stage,
					layer: inst,
					parent: parent,
					index: parent != null ? parent.getChildIndex(inst) : -1
				};
			case PastureSwitchModel.SHARED_ROOT:
				return CommonData.root;
			case PastureSwitchModel.SHARED_RSL_LOADER:
				return CommonData.rslLoader;
			case PastureSwitchModel.SHARED_RSL_MANAGER:
				return CommonData.rslManager;
			case PastureSwitchModel.SHARED_APPLICATION_DOMAIN:
				return CommonData.applicationDomain;
			case PastureSwitchModel.SHARED_GET_KEY:
				return CommonData.getKey;
			case PastureSwitchModel.SHARED_SERVER_TIME:
				return CommonData.serverTime;
		}
		return null;
	}

	// 七键写回（serverTime 走 setter——差超 1 秒重锚 _clientTime，隐藏期间
	// 的估值自行衔接，随即被数据回包覆盖）
	static function writeShared(key:String, value:Dynamic):Void {
		switch (key) {
			case PastureSwitchModel.SHARED_POPUP_LAYER:
				if (value == null) {
					return;
				}
				var popv:PopupCapture = cast value;
				@:privateAccess PopUpManager._stage = popv.stage;
				var layer:PopUpLayer = popv.layer;
				var parent:DisplayObjectContainer = popv.parent;
				if (layer != null && parent != null) {
					var idx:Int = popv.index;
					if (layer.parent != parent) {
						if (idx < 0 || idx > parent.numChildren) {
							idx = parent.numChildren;
						}
						parent.addChildAt(layer, idx);
					} else if (idx >= 0 && idx < parent.numChildren) {
						parent.setChildIndex(layer, idx);
					}
				}
			case PastureSwitchModel.SHARED_ROOT:
				CommonData.root = value;
			case PastureSwitchModel.SHARED_RSL_LOADER:
				CommonData.rslLoader = value;
			case PastureSwitchModel.SHARED_RSL_MANAGER:
				CommonData.rslManager = value;
			case PastureSwitchModel.SHARED_APPLICATION_DOMAIN:
				CommonData.applicationDomain = value;
			case PastureSwitchModel.SHARED_GET_KEY:
				CommonData.getKey = value;
			case PastureSwitchModel.SHARED_SERVER_TIME:
				CommonData.serverTime = value;
		}
	}

	// 切换前关窗（模型每次真实切换前恰一次）。两侧窗系统独立：农场 qui
	// 弹窗走 PopUpManager.items 快照逐个派 Event.CLOSE（与 X 钮同一漏斗
	// ——PopUpLayer._CLOSE → EffectManager.Out → 摘出）；牧场窗是 mc
	// WindowLayer 里的 BaseWindow 子件，经 ViewControl 总线派
	// WindowEvent.CLOSE（windowClose 注册在 addedToStage，弱引用但宿主
	// 常驻）。两路都关——模型在 entering 态分不清「进关农场」与「失败关
	// 牧场」，幂等双关是裁定（模型头注端口节）
	static function closeWindows():Void {
		var inst:PopUpLayer = @:privateAccess PopUpManager.instance;
		if (inst != null) {
			var items:Array<Dynamic> = PopUpManager.items.copy();
			for (it in items) {
				var pop:Dynamic = Reflect.field(it, "popUp");
				if (Std.isOfType(pop, DisplayObject)) {
					cast(pop, DisplayObject).dispatchEvent(new Event(Event.CLOSE));
				}
			}
		}
		var wl = ViewControl.getInstance().windowsLayer;
		if (wl != null) {
			var wins:Array<BaseWindow> = [];
			var i:Int = 0;
			while (i < wl.numChildren) {
				var child = wl.getChildAt(i);
				if (Std.isOfType(child, BaseWindow)) {
					wins.push(cast child);
				}
				i++;
			}
			for (w in wins) {
				var ev = new WindowEvent(WindowEvent.CLOSE);
				ev.window = w;
				ViewControl.getInstance().dispatchEvent(ev);
			}
		}
	}

	// 仅复用进（SWITCH_INSTANT）：派发 stage "expressUser"——Master2.
	// expressUserChange 消费 useExpressUser（setUser + 清标志）。START/
	// RESUME 不派：fresh/续跑的载荷由 runFn 内联消费（模型头注端口节）
	static function dispatchExpressUserChange():Void {
		stageRef.dispatchEvent(new Event(EXPRESS_USER_EVENT));
	}

	// 失败提示：农场现有 AlertWindow（type=error），文案 issue 原文。
	// 模型在恢复完农场七键后才调本口——弹窗落在农场树上、立即可见
	static function showFailureNotice():Void {
		theApp.openWindowByName(Consts.WINDOW_NAME_ALERT, {
			"type": Consts.ALERT_TYPE_ERROR,
			"text": PastureSwitchModel.FAILURE_NOTICE_TEXT
		});
	}

	// —— 起机链 ——

	// START_BOOT：建 FarmWorld 挂进程根（z 序在 module.Main 之上——装载期
	// 牧场装载条盖农场背景）。 FarmWorld ctor 同步跑 setup/entry/loadIniXML
	// （配置拉取异步出发），共享位写在 ctor 内——农场的值模型已捕获入台账
	static function startBootChain():Void {
		farmWorld = new FarmWorld();
		worldMouseChildrenOrig = farmWorld.mouseChildren;
		attachBootHooks();
		rootContainer.addChild(farmWorld);
		farmWorld.visible = true;
	}

	// 前一轮 scrap（START 失败后再点）：摘钩 + 丢弃其暂停册/输入架（scrap
	// 物件永不复活）+ 离树。不离树会留下第二个 FarmWorld 抢 INI 单例——
	// scrap 无 REMOVED_FROM_STAGE 处理器（半途树只有 Loading/InitLoading/
	// 错误文本），removeChild 安全
	static function scrapOldWorld():Void {
		if (farmWorld == null) {
			return;
		}
		detachBootHooks();
		pastureFrames = new Map();
		pasturePausedTimers = [];
		pastureInputShelf = [];
		pastureInputStripped = false;
		if (farmWorld.parent != null) {
			farmWorld.parent.removeChild(farmWorld);
		}
		farmWorld = null;
	}

	static function attachBootHooks():Void {
		if (hooksAttached || farmWorld == null) {
			return;
		}
		hooksAttached = true;
		farmWorld.addEventListener(Event.ADDED, onBootAddedRemoved, true);
		farmWorld.addEventListener(Event.REMOVED, onBootAddedRemoved, true);
		farmWorld.addEventListener(FarmWorld.LOAD_ERROR, onBootLoadError);
	}

	static function detachBootHooks():Void {
		if (!hooksAttached || farmWorld == null) {
			return;
		}
		hooksAttached = false;
		farmWorld.removeEventListener(Event.ADDED, onBootAddedRemoved, true);
		farmWorld.removeEventListener(Event.REMOVED, onBootAddedRemoved, true);
		farmWorld.removeEventListener(FarmWorld.LOAD_ERROR, onBootLoadError);
	}

	// 捕获段 ADDED/REMOVED 合并钩子（openfl 只走捕获下行 + AT_TARGET——
	// 祖先观察必须 capture；目标分流：Loading 入树=配置步完、Master2 入树
	// =素材步完、InitLoading 出树=主场景显示）
	static function onBootAddedRemoved(param1:Event):Void {
		if (hookAttempt < 0) {
			return;
		}
		var target = param1.target;
		if (param1.type == Event.ADDED) {
			if (Std.isOfType(target, Loading)) {
				model.onConfigLoaded(hookAttempt);
				if (model.state() == PastureSwitchModel.STATE_ENTERING) {
					DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "pastureSwitch step config done"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
				}
			} else if (Std.isOfType(target, Master2)) {
				model.onMainAdded(hookAttempt);
				if (model.state() == PastureSwitchModel.STATE_ENTERING) {
					DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "pastureSwitch step materials done"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
				}
			}
		} else if (param1.type == Event.REMOVED) {
			if (Std.isOfType(target, InitLoading)) {
				var before:String = model.state();
				model.onSceneShown(hookAttempt);
				if (before == PastureSwitchModel.STATE_ENTERING && model.state() == PastureSwitchModel.STATE_PASTURE) {
					enterTerminalOps();
				}
			}
		}
	}

	// LOAD_ERROR（配置/素材装载错——#513 登记型偏差的三出错路径）
	static function onBootLoadError(param1:Event):Void {
		var before:String = model.state();
		model.onLoadFailed(hookAttempt);
		if (before == PastureSwitchModel.STATE_ENTERING && model.state() == PastureSwitchModel.STATE_FARM) {
			enterFailureOps();
		}
	}

	// RUN_ERROR（数据回包错——install 时永久挂在 mainData 上）
	static function onDataErrorEvent(param1:Event):Void {
		if (!installed || hookAttempt < 0) {
			return;
		}
		var before:String = model.state();
		model.onDataFailed(hookAttempt);
		if (before == PastureSwitchModel.STATE_ENTERING && model.state() == PastureSwitchModel.STATE_FARM) {
			enterFailureOps();
		}
	}

	// 看门狗心跳（根容器常挂——永不在隐藏子树内）
	static function onWatchTick(param1:Event):Void {
		var before:String = model.state();
		model.onTick(As3.getTimer());
		if (before == PastureSwitchModel.STATE_ENTERING && model.state() == PastureSwitchModel.STATE_FARM) {
			enterFailureOps();
		}
	}

	// 主场景显示（entering→pasture）：摘钩 + 终态显示 + 成功行
	static function enterTerminalOps():Void {
		detachBootHooks();
		hookAttempt = -1;
		showPastureTerminal();
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "pastureSwitch enter success"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
	}

	// 失败回程（entering→farm）：模型的恢复写与提示窗已在 failTransition
	// 内完成，这里做显示/输入/暂停反向装配 + 失败行（步 + 原因）
	static function enterFailureOps():Void {
		detachBootHooks();
		hookAttempt = -1;
		showFarmTerminal();
		var info = model.failureInfo();
		DiagLog.log(DiagLog.LEVEL_ERROR, DiagLog.CAT_LIFECYCLE,
			"pastureSwitch enter fail reason=" + (info != null ? info.reason : "?")
			+ " step=" + (info != null ? info.step : "?")); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
	}

	// —— 终态显示装配 ——

	// 牧场终态（SWITCH_INSTANT 与 scene-shown 共用）：农场隐藏 + 暂停；牧场
	// 显示 + 输入恢复 + 帧/计时器恢复。expressUser/恢复写已在模型内完成
	static function showPastureTerminal():Void {
		farmRoot.visible = false;
		pauseSideFrames(farmRoot, farmFrames);
		pauseSideTimers(farmRoot, true, farmPausedTimers);
		if (farmWorld != null) {
			farmWorld.visible = true;
			resumeSideFrames(pastureFrames);
			resumeSideTimers(pasturePausedTimers);
			restoreInputFor(pastureInputShelf);
			pastureInputStripped = false;
		}
		applyMouseChildrenGates();
	}

	// 农场终态（回程与失败回程共用）：牧场 scrap/实例隐藏 + 暂停 + 输入下架；
	// 农场显示 + 帧/计时器恢复 + 输入回架
	static function showFarmTerminal():Void {
		if (farmWorld != null) {
			stripInputFor(pastureInputShelf);
			pastureInputStripped = true;
			farmWorld.visible = false;
			pauseSideFrames(farmWorld, pastureFrames);
			pauseSideTimers(farmWorld, false, pasturePausedTimers);
		}
		farmRoot.visible = true;
		resumeSideFrames(farmFrames);
		resumeSideTimers(farmPausedTimers);
		if (farmInputStripped) {
			restoreInputFor(farmInputShelf);
			farmInputStripped = false;
		}
		applyMouseChildrenGates();
	}

	// mouseChildren 随 inputEnabled 翻转（对象级事件的容器递归门；visible
	// 门之外的双保险——装载期两侧都关，见类头显示纪律）
	static function applyMouseChildrenGates():Void {
		farmRoot.mouseChildren = farmMouseChildrenOrig && model.inputEnabled(SkinRoute.SIDE_FARM);
		if (farmWorld != null) {
			farmWorld.mouseChildren = worldMouseChildrenOrig && model.inputEnabled(SkinRoute.SIDE_PASTURE);
		}
	}

	// —— stage 输入监听剥离/恢复（机制不变式与幸存豁免见类头） ——

	static function stripInputFor(shelf:Array<Dynamic>):Void {
		// 幂等：架上还有存货说明已经剥过（失败回程前的双剥防护）
		if (shelf.length > 0) {
			return;
		}
		var survivors:Array<Dynamic->Void> = resolveSurvivors();
		var eventMap = @:privateAccess stageRef.__eventMap;
		if (eventMap == null) {
			return;
		}
		for (type in INPUT_TYPES) {
			if (!eventMap.exists(type)) {
				continue;
			}
			var list = eventMap.get(type);
			var i:Int = 0;
			while (i < list.length) {
				var listener = list[i];
				var cb:Dynamic->Void = resolveCallback(listener);
				if (cb == null || isSurvivor(cb, survivors)) {
					i++;
					continue;
				}
				// Listener 是 openfl 模块私有类、类型不可名——字段经 Reflect
				// 通道读（主仓 Dynamic 键读同款机械件），值域确定：Bool/Int
				var capture:Bool = Reflect.field(listener, "useCapture") == true;
				var prio:Int = Std.int(Reflect.field(listener, "priority"));
				var weak:Bool = Reflect.field(listener, "useWeakReference") == true;
				shelf.push({
					type: type,
					callback: cb,
					useCapture: capture,
					priority: prio,
					useWeakReference: weak,
					index: i
				});
				stageRef.removeEventListener(type, cb, capture);
				// removeEventListener 就地 splice——同下标复扫，不递增
			}
		}
	}

	static function restoreInputFor(shelf:Array<Dynamic>):Void {
		if (shelf.length == 0) {
			return;
		}
		var entries = shelf.copy();
		while (shelf.length > 0) {
			shelf.pop();
		}
		for (entry in entries) {
			if (listenerPresent(entry.type, entry.callback, entry.useCapture)) {
				continue;
			}
			stageRef.addEventListener(entry.type, entry.callback, entry.useCapture, entry.priority, entry.useWeakReference);
		}
	}

	// 幸存豁免册：TouchInputRuntime 鼠标族回调名册 + 共用弹窗单例的
	// stageKeyUp（Enter 派发给顶层弹窗；实例唯一、弹窗全关即空转——
	// compareMethods 对同源方法闭包判等，js/eval 实测，见类头）
	static function resolveSurvivors():Array<Dynamic->Void> {
		var survivors:Array<Dynamic->Void> = TouchInputRuntime.STAGE_INPUT_CALLBACKS.copy();
		var inst:PopUpLayer = @:privateAccess PopUpManager.instance;
		if (inst != null) {
			survivors.push(@:privateAccess inst.stageKeyUp);
		}
		return survivors;
	}

	static function isSurvivor(cb:Dynamic->Void, survivors:Array<Dynamic->Void>):Bool {
		for (s in survivors) {
			if (Reflect.compareMethods(cb, s)) {
				return true;
			}
		}
		return false;
	}

	static function listenerPresent(type:String, cb:Dynamic->Void, useCapture:Bool):Bool {
		var eventMap = @:privateAccess stageRef.__eventMap;
		if (eventMap == null || !eventMap.exists(type)) {
			return false;
		}
		var list = eventMap.get(type);
		for (listener in list) {
			var existing:Dynamic->Void = resolveCallback(listener);
			if (existing != null && Reflect.field(listener, "useCapture") == useCapture && Reflect.compareMethods(existing, cb)) {
				return true;
			}
		}
		return false;
	}

	// 弱引用监听解析：js/html5 上 weakRef 监听 callback 是 null、真身经
	// weakRefCallback.deref() 取（已死的返 null——不必下架，它本来就再也
	// 不触发，恢复也没意义）；其余目标 callback 直存。Listener 私有类、
	// 类型不可名，字段全经 Reflect 通道读
	static function resolveCallback(listener:Dynamic):Dynamic->Void {
		var cb:Dynamic->Void = Reflect.field(listener, "callback");
		#if (js && html5)
		if (cb == null) {
			var weakRef:Dynamic = Reflect.field(listener, "weakRefCallback");
			if (weakRef != null) {
				// Reflect.callMethod 通道（Dynamic 裸方法调用在 cpp 上按类
				// 字段表查找落空；deref 是 JS WeakRef 原型方法）
				cb = Reflect.callMethod(weakRef, Reflect.field(weakRef, "deref"), []);
			}
		}
		#end
		return cb;
	}

	// —— 帧广播暂停/恢复（注册表手术，原理见类头） ——

	static function pauseSideFrames(rootObj:DisplayObject, store:Map<String, Array<DisplayObject>>):Void {
		if (!storeIsEmpty(store)) {
			return;
		}
		var events = @:privateAccess DisplayObject.__broadcastEvents;
		if (events == null) {
			return;
		}
		for (type in BROADCAST_TYPES) {
			if (!events.exists(type)) {
				continue;
			}
			var live = events.get(type);
			var orig = live.copy();
			var stripped:Bool = false;
			var i:Int = 0;
			while (i < live.length) {
				if (inSubtree(live[i], rootObj)) {
					live.splice(i, 1);
					stripped = true;
				} else {
					i++;
				}
			}
			if (stripped) {
				store.set(type, orig);
			}
		}
	}

	static function resumeSideFrames(store:Map<String, Array<DisplayObject>>):Void {
		if (storeIsEmpty(store)) {
			return;
		}
		var events = @:privateAccess DisplayObject.__broadcastEvents;
		for (type in store.keys()) {
			var orig = store.get(type);
			var live = events != null && events.exists(type) ? events.get(type) : null;
			if (live == null) {
				continue;
			}
			// 精确重建：原数组序（含被请出的）∪ 暂停期间新注册（追加尾）；
			// 原位写回保留数组身份（openfl 内部分发循环按引用迭代）
			var rebuilt:Array<DisplayObject> = [];
			for (obj in orig) {
				if (rebuilt.indexOf(obj) < 0) {
					rebuilt.push(obj);
				}
			}
			for (obj in live) {
				if (rebuilt.indexOf(obj) < 0) {
					rebuilt.push(obj);
				}
			}
			while (live.length > 0) {
				live.pop();
			}
			for (obj in rebuilt) {
				live.push(obj);
			}
		}
		clearStore(store);
	}

	static function storeIsEmpty(store:Map<String, Array<DisplayObject>>):Bool {
		return !store.keys().hasNext();
	}

	static function clearStore(store:Map<String, Array<DisplayObject>>):Void {
		// keys() 是活视图——先快照再删，边迭代边删在 js 上会跳键
		var types:Array<String> = [];
		for (type in store.keys()) {
			types.push(type);
		}
		for (type in types) {
			store.remove(type);
		}
	}

	static function inSubtree(obj:DisplayObject, rootObj:DisplayObject):Bool {
		var walk:DisplayObject = obj;
		while (walk != null) {
			if (walk == rootObj) {
				return true;
			}
			walk = walk.parent;
		}
		return false;
	}

	// —— 计时器暂停/恢复（能力与残余见类头「隐藏侧暂停」节） ——

	// 扫描隐藏侧显示树（显示对象自持的 Timer 字段——Type.getInstanceFields
	// 含继承字段，方法不是 Timer 自然跳过；存取器经 Reflect.field 读不到
	// 自然跳过）+ farm 侧加农场心跳 m_mainLoop（非显示对象持有的显式件）
	static function pauseSideTimers(rootObj:DisplayObject, isFarm:Bool, paused:Array<Timer>):Void {
		if (paused.length > 0) {
			return;
		}
		var candidates:Array<Timer> = [];
		collectTimers(rootObj, candidates);
		if (isFarm) {
			var mainLoop:Timer = @:privateAccess theApp.m_mainLoop;
			if (mainLoop != null && candidates.indexOf(mainLoop) < 0) {
				candidates.push(mainLoop);
			}
		}
		for (t in candidates) {
			if (t.running) {
				t.stop();
				paused.push(t);
			}
		}
	}

	static function resumeSideTimers(paused:Array<Timer>):Void {
		while (paused.length > 0) {
			var t = paused.pop();
			// stop() 保 currentCount、start() 续跑剩余次数（openfl 文档语义）
			// ——正是暂停；隐藏期间被游戏逻辑停掉的计时器不在此册（暂停时它
			// 不在 running 态），不会误复活
			t.start();
		}
	}

	static function collectTimers(obj:DisplayObject, acc:Array<Timer>):Void {
		scanTimerFields(obj, acc);
		if (Std.isOfType(obj, DisplayObjectContainer)) {
			var container = cast(obj, DisplayObjectContainer);
			var i:Int = 0;
			while (i < container.numChildren) {
				collectTimers(container.getChildAt(i), acc);
				i++;
			}
		}
	}

	static function scanTimerFields(obj:DisplayObject, acc:Array<Timer>):Void {
		var cls = Type.getClass(obj);
		if (cls == null) {
			return;
		}
		for (fieldName in Type.getInstanceFields(cls)) {
			var value:Dynamic = null;
			try {
				value = Reflect.field(obj, fieldName);
			} catch (e:Dynamic) {
				continue;
			}
			if (Std.isOfType(value, Timer) && acc.indexOf(value) < 0) {
				acc.push(value);
			}
		}
	}
}

// 下架监听的五元组 + 原下标（输入架条目——typed 通道，字段读不过 Dynamic 门）
private typedef ShelfEntry = {
	type:String,
	callback:Dynamic->Void,
	useCapture:Bool,
	priority:Int,
	useWeakReference:Bool,
	index:Int
}

// popupLayer 键的台账捕获值（PopUpManager 单例的 _stage/实例/父容器/子位
// ——恢复时写回 _stage 并把实例挂回原父原位）
private typedef PopupCapture = {
	stage:DisplayObjectContainer,
	layer:PopUpLayer,
	parent:DisplayObjectContainer,
	index:Int
}
