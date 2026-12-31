package shim;

/**
 * shim.KeyboardRestoreModel —— 软键盘 episode 结束后恢复动作的**触发判定核**（// issue
 * #461 write-tests 阶段立契约，implement 原地填实；契约钉死在
 * test/shim/KeyboardRestoreModelTest.hx）。
 *
 * 为什么存在（issue #461 现象，自动测试 2026-12-29 run 52441963576，
 * Android 14 模拟器）：输入框弹出软键盘 → 按返回键收起键盘后，屏幕底部留一
 * 条与系统导航栏同高的黑边盖住工具栏下半截，等一分钟/切桌面回来都不恢复，
 * 只能重开游戏。推断（issue 标明未证实）：键盘弹出时系统退出了沉浸式全屏，
 * 收起后无人重新进入——SDL 自带的恢复（SDLActivity.onSystemUiVisibilityChange
 * 2 秒后重隐系统栏，lime 8.3.2 模板 SDLActivity.java:1636）依赖已弃用的系
 * 统回调，可能不触发。本类只装「何时触发一次恢复」的纯判定：状态机 +
 * 指令队列（单测受测面）。事件接线（openfl FocusEvent / lime window 事件
 * 采集）、tick 心跳、恢复动作的执行（输入结束后按当前窗口尺寸重算一次
 * 画面——PlayerBox.remapToWindow；#533 起不碰 window.fullscreen，见执行器
 * 类头）、诊断日志落盘、android 目标闸全归 implement 的
 * runtime 层，不进单测。
 *
 * —— 输入（wiring 喂；本类不读真实时间、不碰显示对象、不碰 window）——
 * - onTextFocusIn(target)：文本输入框获得焦点（openfl FocusEvent.FOCUS_IN
 *   的冒泡，wiring 只对**输入型 TextField** 喂——焦点在按钮等不可输入对象
 *   上不会弹键盘，喂进来会把「没弹过键盘」误判成 episode，违 issue 测试节
 *   第 3 条；过滤归属 wiring 契约，本类不判 target 类型）。target 是令牌，
 *   本类只做存取与同一性比较（== 引用比较），wiring 必须喂真实事件目标
 *   （契约要求非 null；null 是 wiring 违约，行为不钉）。
 * - onTextFocusOut(target, timerMs)：文本输入框失去焦点（FocusEvent.
 *   FOCUS_OUT）。openfl 9.5.2 set_focus（Stage.hx:3979-4004）的焦点切换
 *   序列是先对旧目标派 FOCUS_OUT、再对新目标派 FOCUS_IN，切输入框是
 *   「out(A) → in(B)」连续一对——这是防抖存在的理由（见下「为什么防抖」）。
 *   但反向序列（in 先于 out 到达，或其它派发源的乱序）也必须安全：
 *   target 不是当前焦点的 out 视为**过时**忽略（裁决登记）。
 * - onWindowFocus(timerMs)：应用窗口重新获得焦点（issue 要做什么 2 点名的
 *   第二结束信号「窗口重新获得焦点」；lime window 的具体事件映射——
 *   onFocusIn / onActivate——归 implement 取证，本类只认语义）。返回键收
 *   起键盘时 openfl 侧焦点常仍挂在输入框上（FOCUS_OUT 未必派发——SDL 的
 *   IME 收起不改 openfl 的焦点簿记），此时本信号可能是唯一结束信号。
 * - tick(timerMs)：wiring 的心跳（ENTER_FRAME 或 Timer），到点判定的唯一
 *   通道。时钟 timerMs 由调用方喂（As3.getTimer() 运行毫秒同钟），测试喂
 *   合成值，不读真实时间不 sleep（TouchGestureModel 同款纪律）。
 * - 时钟不倒流契约：wiring 喂单调非减序列（getTimer 同源），倒流是违约，
 *   行为不钉。
 *
 * —— 输出 ——
 * - drainActions()：自上次调用以来累积的恢复指令，按发生序返回并清空，
 *   返回数组归调用方所有（拷贝语义，TouchGestureModel.drainActions 同款
 *   纪律）。指令只有 Restore(reason) 一种；reason 取词表常量
 *   REASON_FOCUS_OUT / REASON_WINDOW_FOCUS（谁先武装 PENDING 记谁——
 *   两个结束信号都到达时只有第一信号起决定作用，日志据此归因）。
 *
 * —— 判定规则（issue #461 测试节原文三条的实现化）——
 * 状态机三态：IDLE（无键盘 episode）→ INPUT（输入中）→ PENDING（结束
 * 信号已到、防抖窗内）→ 触发即回 IDLE。
 *  1. 「没弹过键盘不触发」（issue 原文）：IDLE 态的 onTextFocusOut /
 *      onWindowFocus / tick 一律无输出——恢复只在 episode 内存在。
 *  2. 「失去焦点触发一次」（issue 原文）：INPUT 态收到结束信号
 *      （onTextFocusOut 当前目标 / onWindowFocus 任一）→ 进 PENDING 并
 *      以该时刻 + restoreDelayMs 武装 deadline；PENDING 态 tick 到点
 *      （>=，BootRetryModel 看门狗同款到点即发先例）产出恰一条
 *      Restore(首信号 reason) 并回 IDLE——一个 episode 全程至多一条恢复
 *      指令，第二结束信号在 PENDING 中被忽略（不重武装、不改 reason）。
 *  3. 「连续切换输入框不重复触发」（issue 原文）：PENDING 态在 deadline
 *      之前收到 onTextFocusOut 任意目标（防抖窗内输入未真正结束——openfl
 *      的 out(A)→in(B) 序列里 in 紧跟 out，切框不产生恢复）。超时后才
 *      focusIn 的已是新一轮输入（用户停下半秒又点回输入框），恢复照发、
 *      新 episode 独立计——「不重复触发」只针对连续切换，不抑制后续独立
 *      episode 各自的正当恢复（裁决登记）。
 *
 * 为什么必须防抖（裁决登记，issue 三条原文的逻辑必然）：若 focusOut 立即
 * 触发，「连续切换输入框」out(A)→恢复→in(B)→out(B)→恢复 必然重复触发，
 * 与 issue 第 2/3 条直接冲突；唯一同时满足三条的形态是「结束信号先武装、
 * 防抖窗内 focusIn 取消」。防抖时长 restoreDelayMs 是 issue 未指定的
 * agent 自决项：**构造参数注入**，注册值由 implement 在 runtime 类头登记
 * 取值与理由，本模型与测试都不钉数值（TouchGestureModel 容差同款先例）。
 * INPUT 态收到 onWindowFocus 也照武装（裁决登记）：恢复只是重算视口
 * （窗口没变时结果不变）、不打断输入，而「episode 内被消费的早到信号若
 * 忽略，之后 focusOut 不来的路径（返回键收键盘）就永远没有触发」——后者
 * 是 issue 的核心场景。
 *
 * —— 归 implement、不进单测的面 ——
 * runtime 接线（#if android 闸——html5/桌面行为不变是 issue 硬要求；
 * FocusEvent 采集点与输入型过滤；lime window onFocusIn/onActivate 映射取
 * 证；tick 心跳；Restore 的执行——视口重算，#533 起不碰 window.fullscreen，
 * 依据写进执行器类头；恢复失败/无效果的降级；诊断日志经
 * shim.KeyboardRestoreLog 渲染落 DiagLog；handbook 画面适配页补节；
 * 真机/模拟器复测归所有者侧自动测试）。
 *
 * —— implement 补录（2026-12-31 落地；三态机 + 每态逐输入的处置表）——
 * 状态用三枚 Int 常量存（IDLE/INPUT/PENDING），currentTarget/pendingReason/
 * deadlineMs 随态存取。逐态处置：IDLE 只认 onTextFocusIn（开 INPUT），
 * 其余全忽略（「没弹过键盘不触发」）；INPUT 认 onTextFocusIn（换当前焦点，
 * 无输出——含同目标重复派发的幂等）、onTextFocusOut（target==current 才
 * arm；否则是乱序过时信号，忽略）、onWindowFocus（照 arm——类头「为什么
 * 必须防抖」节的裁决）；PENDING 只认 onTextFocusIn（防抖窗内输入未真正
 * 结束——取消回 INPUT，deadline 丢弃，此后新结束信号重新计时，不继承），
 * onTextFocusOut/onWindowFocus 一律忽略（第二结束信号不重武装不改 reason）。
 * tick 只在 PENDING 到点产出；drainActions 返回 actions.copy() 后换新数组
 * 交出（拷贝语义——旧数组归调用方，内部缓冲不复用）。
 */
class KeyboardRestoreModel {
	/** 触发归因词表：恢复由文本框失焦信号武装（日志 reason 词）。 */
	public static final REASON_FOCUS_OUT:String = "focusOut";

	/** 触发归因词表：恢复由窗口重获焦点信号武装（日志 reason 词）。 */
	public static final REASON_WINDOW_FOCUS:String = "windowFocus";

	// —— 状态机（implement 补录：IDLE → INPUT → PENDING → 触发回 IDLE）——

	static final STATE_IDLE:Int = 0;

	static final STATE_INPUT:Int = 1;

	static final STATE_PENDING:Int = 2;

	/** 防抖时长（毫秒），构造注入。 */
	var restoreDelayMs:Int;

	/** 当前状态（STATE_* 词表）。 */
	var state:Int;

	/** INPUT 态的当前焦点令牌（过时 focusOut 的同一性判据）。 */
	var currentTarget:Dynamic;

	/** PENDING 态的归因词（REASON_* 词表，武装它的首个结束信号）。 */
	var pendingReason:String;

	/** PENDING 态的到点毫秒（武装时刻 + restoreDelayMs）。 */
	var deadlineMs:Int;

	/** 已产出未取走的恢复指令（发生序）。 */
	var actions:Array<KeyboardRestoreAction>;

	/**
	 * @param restoreDelayMs 防抖时长（毫秒）：结束信号到点前的 focusIn 取消
	 *   本次恢复（连续切输入框不重复触发的实现化，见类头「为什么必须防抖」）。
	 *   issue 未指定数值——agent 自决项，注册值由 implement 在 runtime 类头
	 *   登记，测试一律注入小值驱边界、不钉注册值。
	 */
	public function new(restoreDelayMs:Int) {
		this.restoreDelayMs = restoreDelayMs;
		state = STATE_IDLE;
		currentTarget = null;
		pendingReason = null;
		deadlineMs = 0;
		actions = [];
	}

	/** 武装 PENDING（INPUT 态收到结束信号的唯一出口）。 */
	private function arm(reason:String, timerMs:Int):Void {
		state = STATE_PENDING;
		pendingReason = reason;
		deadlineMs = timerMs + restoreDelayMs;
	}

	/** 文本输入框获得焦点（target 为事件目标令牌，wiring 契约非 null）。 */
	public function onTextFocusIn(target:Dynamic):Void {
		if (state == STATE_IDLE) {
			// 开 episode
			state = STATE_INPUT;
			currentTarget = target;
		} else if (state == STATE_INPUT) {
			// 幂等/换目标：不重置什么、不产生输出（含同目标重复派发）
			currentTarget = target;
		} else {
			// PENDING：防抖窗内输入未真正结束——取消恢复，deadline 丢弃
			//（重新计时裁决）
			state = STATE_INPUT;
			currentTarget = target;
			pendingReason = null;
		}
	}

	/** 文本输入框失去焦点。target 不是当前焦点 = 过时信号忽略（裁决登记）。 */
	public function onTextFocusOut(target:Dynamic, timerMs:Int):Void {
		// PENDING（第二结束信号）与 IDLE（无 episode）都在此静默；INPUT 里
		// target != currentTarget 是乱序过时派发，同静默
		if (state == STATE_INPUT && target == currentTarget) {
			arm(REASON_FOCUS_OUT, timerMs);
		}
	}

	/** 应用窗口重新获得焦点（issue 点名的第二结束信号，语义输入——lime
	 * 事件映射归 implement 取证）。episode 内武装 PENDING；episode 外忽略。 */
	public function onWindowFocus(timerMs:Int):Void {
		// 输入中收到也照武装（类头裁决：早到信号若忽略，之后 focusOut 不
		// 来的返回键路径就永远没有触发——那是 issue 的核心场景）
		if (state == STATE_INPUT) {
			arm(REASON_WINDOW_FOCUS, timerMs);
		}
	}

	/** 心跳：PENDING 态到点（timerMs >= 武装时刻 + restoreDelayMs）产出恰
	 * 一条 Restore 并回 IDLE；其余态无输出。 */
	public function tick(timerMs:Int):Void {
		if (state == STATE_PENDING && timerMs >= deadlineMs) {
			actions.push(Restore(pendingReason));
			state = STATE_IDLE;
			currentTarget = null;
			pendingReason = null;
		}
	}

	/** 取走自上次调用以来累积的恢复指令（按发生序），队列清空。返回的数组
	 * 归调用方所有（拷贝语义——不得返回内部缓冲让后续 episode 的指令串进
	 * 已交付的数组，TouchGestureModel.drainActions 同款纪律）。 */
	public function drainActions():Array<KeyboardRestoreAction> {
		var delivered:Array<KeyboardRestoreAction> = actions.copy();
		actions = [];
		return delivered;
	}
}

/** 恢复判定产出的指令。Restore = 输入结束、按当前窗口尺寸重算一次画面
 *（窗口没变时结果不变）；reason 是武装
 * PENDING 的首个结束信号（KeyboardRestoreModel.REASON_* 词表），供日志
 * 归因（KeyboardRestoreLog.restoreLine）。执行归 implement 的 runtime
 *（#533 起不碰 window.fullscreen——曾经在这里退出再进入全屏，会露出状态
 * 栏闪一下且消不掉黑边，不要加回来；理由与依据写进执行器类头）。 */
enum KeyboardRestoreAction {
	Restore(reason:String);
}
