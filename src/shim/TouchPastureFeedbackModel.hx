package shim;

/**
 * shim.TouchPastureFeedbackModel —— 牧场触屏工具反馈的判定核（// issue #292
 * 的纯逻辑面；write-tests 阶段立契约，implement 原地填实）。
 *
 * 为什么存在：#291 在农场落地所有者 2026-12-20 修订的 spec hover-cursor 条
 *（动作瞬间显示 + 工具栏按钮高亮），牧场当时停在 #231 的「整层隐藏」——点
 * 工具没反馈、动作动画看不见。本单把牧场补齐：同一套规则接上牧场
 * CursorLayer（mc.view.main.cursor，Master2_v_142 那套，与农场
 * framework/layers/CursorLayer 撞名不同族——handbook/architecture/
 * pasture-cursor.md 开篇的警告）。牧场与农场有两个结构性差异，判定核不能
 * 直接复用 TouchCursorFeedbackModel：
 *
 * 1. 动作由各光标类自己的 click 覆写承载，不是统一 gotoAndPlay(2)：
 *    - Cursor_ClearBB/Cursor_Flapper/Cursor_Fly/Cursor_ShengChan/Cursor_Theft
 *      的 click() 是 `_cursor.gotoAndPlay(2)`（Master2_v_142/scripts/
 *      mc/view/main/cursor/Cursor_Fly.as:19-23 等，五者同文）；
 *    - CursorAPI/CursorTool 的 click() 同为 gotoAndPlay(2)
 *      （CursorAPI.as:19-22、CursorTool.as:17-20）；
 *    - Cursor_ShouHuo/Cursor_ShouHuoAll 只有 down()/up() 的
 *      gotoAndStop(3)/(1) 姿态切换（Cursor_ShouHuoAll.as:20-28），click 是
 *      基类空钩子（BaseCursor.as:26-29）；
 *    - Cursor_Donate 的 down/up 也是空体重写（Cursor_Donate.as:20-28）；
 *    - CursorArrow 只有 down/up（CursorArrow.as:19-27）；
 *    - Cursor_Tanabata 无任何覆写。
 * 2. 牧场光标素材**第 1 帧没有 stop() 帧脚本**（与农场全部工具光标相反——
 *    农场是「播完绕回第 1 帧被 stop() 停住」）：commonui_v_12 的 CursorFly
 *    frameCount=7（swf.xml:10571）/CursorFlapper=4（:12184）/CursorClearBB=15
 *    （:6462）均无 DoAction（swf.xml 逐块核过），多帧剪辑常态循环播放；
 *    而 CursorPesticide（生产光标的素材，名字错位但原文如此）frameCount=1
 *    （:7001）、CursorHoe（偷窃光标的素材）frameCount=1（:8290）、
 *    CursorShouHuoAll frameCount=1（:530）——单帧剪辑的 gotoAndPlay(2) 落
 *    不进任何帧，播放头永远停在第 1 帧。于是农场模型的「帧回 1＝播完」
 *    在牧场两种形态下都失真：循环剪辑第 1 帧也是「路过」不是「停住」；
 *    单帧/无动作剪辑帧从来没离开过 1，按帧判会首帧即收——瞬显永远不可见。
 *
 * 偏差候选点名（spec/deviations.json 由所有者代登，agent 不写 spec/）：
 * 「动作瞬间显示」「工具栏按钮高亮」的牧场落地（含下述按帧迹分流的裁决）。
 *
 * 本类只装纯逻辑：显示状态机 + 光标名→工具栏按钮类键映射（单测受测面，
 * 契约由 test/shim/TouchPastureFeedbackModelTest.hx 钉死）。以下归
 * implement 的 src/shim/TouchInput.hx + CI 场景/真机验收，不进单测：
 * - 触发 CLICK 的监听位置必须在 stage **非捕获**位——牧场工具栏 toolClick
 *   末尾 stopPropagation（ToolBar.as:160，翻译侧 mc/view/farm/ToolBar.hx:140），
 *   选工具那一下的 CLICK 到不了 stage（与农场同形，issue #291 已核实「选
 *   工具那一下原版也不播动作段」）；非捕获位所见 CLICK 与牧场
 *   CursorLayer.stageClick 严格同集（CursorLayer.as:139-150，stage 非捕获
 *   监听在 CursorLayer.as:83）。
 * - 牧场光标层 visible 的实际拨动（从 #231 整层常隐改为「常态隐 + 显示窗口
 *   开」）、Cursor.name 静态位读取（Cursor.as:20-21，牧场无 CursorControl）、
 *   ViewControl 上 CursorEvent.CURSOR/API 两路的接线（CursorLayer 同两路，
 *   CursorLayer.as:80-81，装载时补喂一次现值——事件只对未来发生）、光标
 *   实例内层素材剪辑帧号的观察通道（牧场 BaseCursor 是 Sprite 无时间轴，
 *   帧号要读光标实例的子剪辑——与农场「层的唯一子件即光标剪辑」不同形，
 *   选型归 implement 登记）。
 * - 牧场工具栏实例发现与「类键→按钮实例」解析（mc.view.farm.ToolBar 唯一
 *   实例，按钮是 mc/view/farm/toolBar/Tool_* 符号绑定类的实例，
 *   ToolBar.as:335-411 addTool 逐件装配——showMe setter 只拨 visible 不
 *   增删子件，按类型即时解析对显隐不敏感）、高亮视觉样式落地（#291 农场
 *   同款 GlowFilter 黄辉光，取值已登记在 TouchInput.hx 类头，牧场复用）。
 * - 触点定位补位（牧场 cursorMove 一律 stageX/stageY 原点落位，
 *   CursorLayer.as:111-124，无居中特例，不需要补位规则函数）。
 * - #if android 目标闸（TouchInput.install 同款整段闸，html5/桌面逐字节
 *   不变）。
 *
 * —— 显示状态机（两只钟均由 wiring 喂，模型不读真实时间）——
 * timerMs＝As3.getTimer() 运行毫秒同钟（TouchCursorFeedbackModel 同款先例，
 * 测试喂合成值）；cursorFrame＝牧场当前光标实例内层素材剪辑的 currentFrame，
 * 0＝无剪辑哨兵（空名/未注册名经 setCursorHandler 回 Mouse.show 并
 * removeChild 后层上无光标，CursorLayer.as:35-70）。
 *
 * - onClick(cursorName, suppressed, timerMs)：到达 stage 的 CLICK（光标名
 *   由 wiring 读 Cursor.name 传入）。suppressed 语义与农场同款：被长按吞灭
 *   的那发对光标层不存在——不触发显示、不打断进行中的动作段、连 deadline
 *   都不碰（裁决登记同 #291）。未被吞时：箭头名/空名/null → 收层（spec
 *   「箭头光标始终隐藏」——牧场箭头名是字符串字面量 "CursorArrow"，牧场
 *   无 Consts 常量族；通频道 API 光标 "Cursor_Wild_Arrow"（Pasture.as:309
 *   changeCursor 设，materialName "CursorWildArrow" 字面带 Arrow）按裁决
 *   登记并入箭头集——野外场景的导航中性光标，spec 例外只给非箭头工具）；
 *   其余非空名 → 显示并重置计时（deadline 锚本发 CLICK，动画中再点计时
 *   重置，#291 issue 原文行同款）。
 * - onCursorChange(cursorName)：CursorEvent.CURSOR 或 API 到达。语义＝换
 *   了新光标实例——setCursorHandler/setAPICursorHandler 无条件 new 新实例
 *   挂层（同名也重建：无名字比较早退，CursorLayer.as:35-70/:152-184 逐行
 *   核过），新实例停在首帧，保持显示＝残留在最后触点，违反 spec「播完自动
 *   回到隐藏」→ 一律终止进行中的动作显示（裁决登记同 #291：不看新旧名
 *   是否相同）；同时刷新高亮映射的当前光标名。换光标本身不触发显示。
 * - tick(cursorFrame, timerMs)：wiring 的 ENTER_FRAME 心跳。**按帧迹分流**
 *   （issue「终止信号按牧场各光标 click 覆写的实际行为定，无明确终止的
 *   怎么收尾 agent 自决并登记」的自决项，本模型登记为统一自适应规则）：
 *   显示中——
 *   ①帧离开过第 1 帧之后又回到第 1 帧 → 收层。「播完」的判别：多帧剪辑
 *     无 stop() 帧脚本、常态循环（见类头差异 2）——gotoAndPlay(2) 之后的
 *     第一次绕回第 1 帧就是动作段播完一整圈（一圈即「那一段」，loop 素材
 *     的段界本来就在第 1 帧）；帧从没离开过 1 的「回 1」不算播完（见③）。
 *   ②无剪辑哨兵 cursorFrame==0 → 收层（无条件优先，层上没有可显示的东西）。
 *   ③帧从未离开过第 1 帧（click 空钩子/单帧素材/gotoAndStop 姿态光标——
 *     没有动作段可播）→ 不看帧号，固定窗口 noSegmentWindowMs 到期收层
 *     （timerMs >= noSegmentEndMs；到点即收 >= 判定，BootRetryModel 看门狗
 *     同款先例）。裁决登记：spec「播完自动回到隐藏」对这些光标没有可对应
 *     的原版行为（它们的「动作」不是 CLICK 时播的——姿态光标的换帧发生在
 *     MOUSE_DOWN/UP、CLICK 到达时已回第 1 帧姿态；单帧/空钩子光标本来就没
 *     有任何帧变化），「无明确终止的怎么收尾」按固定窗口给触屏用户一个
 *     统一的点击确认闪显；时长是实现参数，经构造注入，注册值与推导归
 *     implement 在 TouchInput 头注登记。
 *   ④超时上限 flashTimeoutMs（timerMs >= deadline）只在固定窗口之外生效
 *     ——安全网，兜「帧离开过 1 却再回不来」（剪辑卡死）的病态；固定窗口内
 *     超时不收，否则单帧/姿态光标的闪显会被更长的超时与更短的固定窗
 *     倒挂截断（注册值推导保证 flashTimeoutMs 盖过最长动作段 CursorClearBB
 *     15 帧@24fps≈625ms，swf.xml:6462——与农场 2000ms 同款余量逻辑）。
 *   隐藏中：无动作（显示严格由 CLICK 触发，tick 不复活——裁决登记同 #291）。
 *   重 CLICK 重置：deadline/noSegmentEnd 锚到最后一发被接受的 CLICK，
 *   「帧离开过 1」帧迹也随新动作归零（新动作从 gotoAndPlay(2) 重新起播，
 *   旧帧迹属于上一段）。
 *
 * —— 光标名→工具栏按钮类键（静态映射 buttonKeysForCursor）——
 * 高亮候选＝mc/view/farm/toolBar/Tool_* 符号绑定类的类键字符串（牧场
 * 工具栏无农场式 TOOL_* 下标表，按钮即类实例；wiring 按类型即时解析）。
 * 对应关系按 toolClick 的 setCursor 行（Master2_v_142/scripts/mc/view/farm/
 * ToolBar.as）："Cursor_ShengChan"→["Tool_ShengChan"]（:93）、"Cursor_Theft"
 * →["Tool_Theft"]（:104）、"Cursor_Fly"→["Tool_Fly"]（:120）、"Cursor_Flapper"
 * →["Tool_Flapper"]（:131）、"Cursor_ClearBB"→["Tool_ClearBB"]（:140）、
 * "Cursor_ShouHuoAll"→["Tool_ShouHuoAll"]（:148）。
 * 无候选（回空表不回 null，形态统一调用方免判）：
 * - "CursorArrow"（裁决登记同 #291：箭头＝中性态——Tool_Pack/Tool_Tools/
 *   Tool_Wild/Tool_Arrow 点完都回箭头（ToolBar.as:87/:113/:156），高亮箭头
 *   会把「刚点了背包」表达成「选中移动工具」）；
 * - "Cursor_ShouHuo"：CursorClassLib 注册（CursorClassLib.as:11）但牧场业务
 *   代码无一处 setCursor("Cursor_ShouHuo")（src/mc 全树 grep 核实），工具栏
 *   无对应按钮（裁决登记）；
 * - "Cursor_Donate"（道具包拖出捐赠，ToolsPack.as:108——不在工具栏）/
 *   "CursorTool"（动物/道具参数光标，AnimalManager 经 CURSOR 事件驱动）/
 *   "Cursor_Tanabata"（七夕特殊光标）/"Cursor_Wild_Arrow"/"Wild_Cursor"
 *   （野外场景 API 光标）/null/空名/表外名（裁决登记：均无牧场工具栏按钮）。
 *
 * —— 高亮查询 highlightButtonKeys ——
 * 当前光标名（onCursorChange 最近喂入；初始未喂入按 null 名）的候选表
 * **拷贝**（bootReport/#291 拷贝语义同款：调用方改动不得串进后续返回）。
 * 高亮跟光标名走、显示跟 CLICK 走，两路互不拖累（换光标取消动作显示但不
 * 取消高亮）。
 */
class TouchPastureFeedbackModel {
	// 超时上限与无动作段光标的固定显示窗口（毫秒，构造注入；注册值推导归
	// TouchInput 头注）
	private var m_flashTimeoutMs:Int;

	private var m_noSegmentWindowMs:Int;

	// 动作瞬显窗口开着（显示状态机唯一被写状态位）
	private var m_showing:Bool;

	// 隐藏截止钟（锚在最后一发被接受的 CLICK，毫秒；BootRetryModel 看门狗
	// 同款到点即收 >= 判定）——只兜「帧离开过 1 却回不来」的病态
	private var m_deadlineMs:Int;

	// 无动作段光标的固定窗口终点（同锚最后一发被接受的 CLICK）——帧从未
	// 离开过第 1 帧时的终止线
	private var m_noSegmentEndMs:Int;

	// 帧迹：本段显示期内播放头离开过第 1 帧（随每发被接受的 CLICK 归零——
	// 重播从 gotoAndPlay(2) 重新起播，旧帧迹属于上一段）
	private var m_leftFrame1:Bool;

	// 高亮映射的当前光标名（onCursorChange 最近喂入；初始 null）
	private var m_cursorName:String;

	/** 动作瞬显的超时上限与无动作段光标的固定显示窗口（毫秒，语义见类头
	 * 「显示状态机」节；注册值推导归 implement 在 TouchInput 头注登记，
	 * 测试只注入合成值驱边界）。 */
	public function new(flashTimeoutMs:Int, noSegmentWindowMs:Int) {
		this.m_flashTimeoutMs = flashTimeoutMs;
		this.m_noSegmentWindowMs = noSegmentWindowMs;
		this.m_showing = false;
		this.m_deadlineMs = 0;
		this.m_noSegmentEndMs = 0;
		this.m_leftFrame1 = false;
		this.m_cursorName = null;
	}

	/** CursorEvent.CURSOR/API 到达：换光标实例＝终止进行中的动作显示 + 刷新
	 * 高亮当前名（语义见类头「显示状态机」节；同名重发同样收层——牧场
	 * setCursorHandler 同名也无条件新建实例）。 */
	public function onCursorChange(cursorName:String):Void {
		// 换实例＝新实例停首帧，保持显示＝残留在最后触点（违反 spec「播完
		// 自动回到隐藏」）——一律终止，不看新旧名是否相同（裁决登记见类头）；
		// 高亮跟光标名走、显示跟 CLICK 走——只收显示，不抹高亮名
		this.m_cursorName = cursorName;
		this.m_showing = false;
	}

	/** 到达 stage 的 CLICK：非箭头非空且未被吞 → 显示并重置计时（帧迹归零）；
	 * 箭头名（"CursorArrow"/"Cursor_Wild_Arrow"）/空名/null → 收层；被吞 →
	 * 对光标层不存在（语义见类头）。 */
	public function onClick(cursorName:String, suppressed:Bool, timerMs:Int):Void {
		if (suppressed == true) {
			// 长按吞灭的那发对光标层不存在：不触发显示，也不打断进行中的
			// 动作段、连 deadline 都不碰（整发不存在，裁决登记见类头）
			return;
		}
		if (cursorName == null || cursorName == "" || cursorName == "CursorArrow" || cursorName == "Cursor_Wild_Arrow") {
			// spec 例外①原文「箭头光标始终隐藏」（"Cursor_Wild_Arrow" 并入
			// 箭头集的裁决登记见类头）；空名/null 时层上无光标实例可显示
			//（setCursorHandler 回 Mouse.show 并 removeChild）——防御位收层
			this.m_showing = false;
			return;
		}
		// 非箭头光标的 stage CLICK：显示（已在显示中则保持）、计时锚到本发
		// 被接受的 CLICK（动画期间再点计时重置，issue 原文行）；帧迹归零——
		// 重播从 gotoAndPlay(2) 重新起播，旧帧迹属于上一段
		this.m_showing = true;
		this.m_deadlineMs = timerMs + this.m_flashTimeoutMs;
		this.m_noSegmentEndMs = timerMs + this.m_noSegmentWindowMs;
		this.m_leftFrame1 = false;
	}

	/** wiring 的 ENTER_FRAME 心跳：帧迹分流终止（帧离开过 1 再回 1/无剪辑
	 * 哨兵 0 → 收层；帧从未离 1 → 固定窗口到期收层；超时上限只在固定窗口
	 * 外生效）；隐藏中无动作（显示严格由 CLICK 触发）。 */
	public function tick(cursorFrame:Int, timerMs:Int):Void {
		if (this.m_showing == false) {
			// 显示严格由 CLICK 触发——隐藏中杂散帧观察不复活（裁决登记见类头；
			// 牧场多帧素材常态循环，杂散帧观察比农场更密，这道防线更不能松）
			return;
		}
		if (cursorFrame == 0) {
			// 无剪辑哨兵：层上没有可显示的东西——无条件优先，固定窗口内也收
			this.m_showing = false;
			return;
		}
		if (cursorFrame != 1) {
			this.m_leftFrame1 = true;
		}
		if (cursorFrame == 1 && this.m_leftFrame1 == true) {
			// 播完：gotoAndPlay(2) 之后第一次绕回第 1 帧＝动作段播完一整圈
			//（loop 素材的段界本来就在第 1 帧）——播完优先于固定窗（窗口只
			// 兜底「没有段可播」的光标）
			this.m_showing = false;
			return;
		}
		if (this.m_leftFrame1 == false && timerMs >= this.m_noSegmentEndMs) {
			// 帧从未离开过第 1 帧（click 空钩子/单帧素材/gotoAndStop 姿态
			// 光标——没有动作段可播）：固定窗口到点即收（>= 判定，
			// BootRetryModel 看门狗同款先例）
			this.m_showing = false;
			return;
		}
		if (this.m_leftFrame1 == true && timerMs >= this.m_deadlineMs) {
			// 超时上限只在固定窗口外生效——安全网只兜「帧离开过 1 却再回
			// 不来」（剪辑卡死）的病态；无段光标的闪显由固定窗独立终止，
			// 不被更短的超时倒挂截断
			this.m_showing = false;
		}
	}

	/** 牧场光标层当前应否可见（动作瞬显窗口开着＝true）。 */
	public function shouldShowCursorLayer():Bool {
		return this.m_showing;
	}

	/** 当前光标名的高亮候选按钮类键（拷贝语义；无喂入/查无＝空表不回 null）。 */
	public function highlightButtonKeys():Array<String> {
		// buttonKeysForCursor 每次新建字面量返回——拷贝语义直接满足
		//（bootReport/#291 同款纪律：调用方改动不得串进后续返回）
		return buttonKeysForCursor(this.m_cursorName);
	}

	/** 光标名 → Tool_* 按钮类键候选（静态映射表，逐项出处与裁决登记见类头
	 * 「光标名→工具栏按钮类键」节）。 */
	public static function buttonKeysForCursor(cursorName:String):Array<String> {
		if (cursorName == null) {
			return [];
		}
		if (cursorName == "Cursor_ShengChan") {
			return ["Tool_ShengChan"]; // ToolBar.as:93
		}
		if (cursorName == "Cursor_Theft") {
			return ["Tool_Theft"]; // ToolBar.as:104
		}
		if (cursorName == "Cursor_Fly") {
			return ["Tool_Fly"]; // ToolBar.as:120
		}
		if (cursorName == "Cursor_Flapper") {
			return ["Tool_Flapper"]; // ToolBar.as:131
		}
		if (cursorName == "Cursor_ClearBB") {
			return ["Tool_ClearBB"]; // ToolBar.as:140
		}
		if (cursorName == "Cursor_ShouHuoAll") {
			return ["Tool_ShouHuoAll"]; // ToolBar.as:148
		}
		// 箭头（中性态）/Cursor_ShouHuo（业务无一处 setCursor）/捐赠（道具包
		// 拖出）/CursorTool（参数光标）/七夕/野外两 API 光标/null/空名/表外名
		// → 无候选（逐项裁决登记见类头「光标名→工具栏按钮类键」节）
		return [];
	}
}
