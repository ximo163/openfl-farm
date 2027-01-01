package shim;

/**
 * shim.ViewportRemapModel —— 窗口尺寸变化后**何时重算一次画面**的判定核
 *（// issue #483 write-tests 阶段立契约，implement 原地填实；契约钉死在
 * test/shim/ViewportRemapModelTest.hx）。
 *
 * —— 为什么存在（// issue #483 现象，自动测试 run 52522446062，2026-12-29，
 * Android 14 模拟器，偶发）——重开游戏后画面整体变矮、屏幕底部留一条约
 * 125 像素高的白边（屏幕高 1080），工具栏被抬到白边上方，切桌面再回来
 * 不恢复，只能重开；那次会话没弹过键盘。原因：PlayerBox.install 只在启动
 * 读一次窗口宽高，算出画面高度后不再更新——启动时系统状态栏/导航栏还没
 * 隐藏，读到的窗口高度约 954（白边 125 ≈ 上下两栏 24dp×2×密度 2.625=126，
 * 推断、无日志证实），随后系统栏隐藏窗口变 1080，画面高度停在旧值。宽度
 * 同理不可假定固定（同一台模拟器有黑边时画面宽 2273、无黑边时 2400，
 * run 52565440145）。
 *
 * —— 判定核要补的行为（// issue #483 要做什么 1/2/3）——平时（没有键盘）
 * 的窗口尺寸变化也要按当前窗口重算画面（PlayerBox.remapToWindow，#461 起
 * 的第二个重入口，公式 viewportHeightFor 单源），但有三道门：
 *  a. **稳定窗防抖**：不能一收到变化就重算——切桌面再回来时窗口高度短暂
 *     变小（1080→954→1080，中间 0.3~0.6 秒，三次里有两次，run 53036685643
 *     的诊断日志），立刻重算会让画面缩一下再弹回。要等尺寸稳定约 1 秒没
 *     有再变，才按**最后**的尺寸重算。时长 stableMs 构造注入（issue 原文
 *     「时长做成构造参数，便于测试」），注册值由 implement 在 runtime 类头
 *     登记取值与理由，测试注入驱边界、不钉注册值。
 *  b. **键盘期间不算**（issue 原文「键盘弹出不能触发重新计算，否则画面会
 *     被压扁」）：输入期间窗口若真被键盘压矮（adjustResize 机型；#533 实测
 *     本机键盘弹出/收起全程窗口尺寸不变，别的机型没验证，保护照留），重算
 *     会把画面压扁。**判定方法（issue 要做什么 2 要求写进类头的 agent 自决
 *     项）**：以「键盘 episode」为界——wiring 把 episode 起止喂进来
 *     （onKeyboardOpen = 输入型 TextField 焦点落下、onKeyboardClose =
 *     KeyboardRestoreModel 的 Restore 执行点，即输入真正结束；不是
 *     focusOut——防抖窗内 focusIn 会取消那次 Restore，输入其实没结束）。
 *     episode 期间的 resize 一律不触发重算、只记账；episode 结束时若窗口
 *     尺寸与已应用的不同，**立即补算一次**（issue 原文「结束后尺寸若有
 *     变化，补算一次」；不等稳定窗——窗口若没变补算天然不发生，「尺寸没
 *     变就什么都不做」）。
 *  c. **没变不动**（issue 原文「尺寸没变就什么都不做，避免反复触发」）：
 *     模型记「已应用尺寸」（install 基准或上次重算），通知尺寸与它相同
 *     （含一去一回的 transient 终态）就不产出——这也是 1080→954→1080
 *     全程零重算的判据。
 *
 * —— 在系统里的位置（issue 原文「在现有接线上改，不要另起一套监听」）——
 * 事件采集全在 KeyboardRestoreRuntime 既有的监听（window.onResize /
 * FocusEvent / ENTER_FRAME）上扩：runtime 把 episode 起止与 resize 喂本核，
 * 取走 Remap 动作后调 PlayerBox.remapToWindow()（先读数落行、后执行动作，
 * KeyboardRestoreLog 同款纪律）。episode 门内**旧有的**「收到 resize 即
 * remapToWindow」路径（#461 的宽限接线）在改接本核时应让位——键盘期间
 * 不许重算是 issue #483 要做什么 2，与旧路径冲突。判定与执行分离：本类
 * 只做「何时重算一次」的纯判定（单测受测面），不读 window、不读真实时间
 *（timerMs 由调用方喂，As3.getTimer 运行毫秒同钟，单调非减——倒流是
 * wiring 违约，行为不钉）、不碰显示对象。
 *
 * —— 状态与规则（逐条；wiring 喂入，本类自持）——
 * - appliedW/appliedH：已应用尺寸——install 基准（onInstalled 喂）或上次
 *   产出 Remap 的通知尺寸。pending := 最新通知尺寸 ≠ applied（是否挂着
 *   待重算的变化）。
 * - onInstalled(winW, winH)：wiring 在 PlayerBox.install 之后、窗口现读数
 *   喂一次（install 刚按这个尺寸应用了视口；本核由 runtime 构造，构造在
 *   install 之后——PlayerBox 类头 #461 节的既有序）。喂其它输入之前没喂
 *   过它，是 wiring 违约，行为不钉；再喂是 wiring 违约，行为不钉。
 * - onWindowResize(winW, winH, timerMs)：
 *   1. 宽度不大于 860（// issue #483 测试节「宽度不大于 860（不处理）」；
 *      remapHeightFor 返回 null）——桌面固定盒子的门，通知**整体忽略**，
 *      不记账（记账会让「已应用」漂到从没应用过的尺寸上）。PlayerBox.
 *      install/remapToWindow 的现行同门在执行侧不动，这里重判一遍是判定
 *      核自身的账本需要，公式不抄第二份（见 remapHeightFor）。
 *   2. 与最新记账尺寸相同（重复通知）：什么都不做，**不重置稳定钟**——
 *      「没有再变」的判据是尺寸真的变了，重复通知不是变化（否则每条
 *      重复都把重算往后推）。
 *   3. 真变了：记账为最新尺寸、稳定钟起点 := timerMs。若新尺寸等于
 *      applied，pending 随之消失（一去一回的终态——切桌面 transient 收尾，
 *      无事可做）。
 * - onKeyboardOpen()：键盘 episode 开始。幂等（重复喂不重置什么）。
 * - onKeyboardClose()：episode 结束。pending（最新记账 ≠ applied）则**立即**
 *   产出恰一条 Remap 并把 applied 记到该尺寸——补算一次；没变不产出。
 * - tick(timerMs)：episode 外、pending 且 timerMs >= 钟起点 + stableMs
 *   （到点即发，BootRetryModel 看门狗 / KeyboardRestoreModel 同款 >= 先例）
 *   时产出恰一条 Remap 并把 applied 记到该尺寸。episode 内到点**不发**
 *   （键盘期间不算），钟不销——等 episode 结束由 onKeyboardClose 补算。
 * - drainActions()：取走自上次调用以来累积的指令（发生序），队列清空；
 *   返回数组归调用方（拷贝语义，KeyboardRestoreModel.drainActions 同款
 *   纪律）。
 *
 * —— 归 implement、不进单测的面 ——
 * KeyboardRestoreRuntime 接线改造（现有监听喂本核、旧宽限路径让位、
 * Restore 动作执行 remapToWindow 改经本核补算口）、remapToWindow 执行与
 * #if android 闸、日志落盘（shim.ViewportRemapLog 渲染 + DiagLog）、
 * install 行（PlayerBox.install 内的落盘点）、Event.RESIZE 未监听者的
 * 通知面（issue 要做什么 4：工具栏/背包栏/右上角图标/窗口居中/场景可
 * 拖动范围——不改它们的定位公式）、rasterScale 宽度变化面（issue 要做
 * 什么 5，可按 issue 写成范围外）、handbook 画面适配页（assets.md「画面
 * 适配与键盘 episode」节）与 diag-log.md 类别词表/计数、真机连续重开
 * 10 次铺满归所有者侧自动测试（issue 验收：不阻塞合并）。
 *
 * —— implement 补录（2027-01-01 落地；实现裁决与不可达分支的钉法）——
 * - pending 是派生值（latest ≠ applied），不另设标志——emit 后 applied :=
 *   latest，pending 随之消失，「补算一次/到点恰一条」不靠计数器。
 * - emit 处调 remapHeightFor 拿画面高：latest 恒 > 860（≤860 的通知被
 *   规则 1 挡在记账外），null 分支不可达；显式判掉再入载荷，不把
 *   Null<Int> 裸传给 Remap（静态目标 null 不当 Int 的门）。
 * - onKeyboardClose 无 episode 时 no-op：wiring 恒成对喂（restore 只从
 *   有 episode 的状态机产出），这条只是防御，行为不钉。
 * - 稳定钟只在真变化时重置（规则 2/3），tick 到点发一次后钟自然失效
 *   （applied == latest），下一次真变化重起。
 */
class ViewportRemapModel {
	/** 稳定窗时长（毫秒），构造注入（类头「稳定窗防抖」）。 */
	var stableMs:Int;

	/** 已应用尺寸宽（物理像素）：install 基准或上次产出 Remap 的通知尺寸。 */
	var appliedW:Float;

	/** 已应用尺寸高（物理像素），与 appliedW 同源同记。 */
	var appliedH:Float;

	/** 最新记账尺寸宽（物理像素）；≤860 门内的通知不记账（规则 1）。 */
	var latestW:Float;

	/** 最新记账尺寸高（物理像素），与 latestW 同源同记。 */
	var latestH:Float;

	/** 稳定钟起点（最近一次真变化的 timerMs；重复通知不重置，规则 2）。 */
	var clockStartMs:Int;

	/** 键盘 episode 活跃（onKeyboardOpen 起、onKeyboardClose 毕）。 */
	var episodeActive:Bool;

	/** 已产出未取走的重算指令（发生序）。 */
	var actions:Array<ViewportRemapAction>;

	/**
	 * 重映射判定纯函数（// issue #483 测试节「纯函数表驱动」的被测本体）：
	 * 这个窗口尺寸要不要重映射、重映射到多高。宽度不大于 860 返回 null
	 *（桌面固定盒子不处理——install/remapToWindow 调用侧现行同门）；
	 * 其余返回 PlayerBox.viewportHeightFor(windowW, windowH)——**公式不抄
	 * 第二份**（viewportHeightFor 是 // issue #461 从 install 逐字提取的
	 * 单源，本函数只装门 + 转发）。参数是物理像素（window.width *
	 * window.scale，PlayerBox 同口径）。
	 */
	public static function remapHeightFor(windowW:Float, windowH:Float):Null<Int> {
		// 门在这里重判一遍是判定核自身账本的需要（规则 1：门内通知整体
		// 忽略不记账）；公式本体不抄第二份（viewportHeightFor 单源）
		if (windowW <= 860) {
			return null;
		}
		return PlayerBox.viewportHeightFor(windowW, windowH);
	}

	/**
	 * @param stableMs 稳定窗时长（毫秒）：尺寸最后一次变化后没有再变满
	 *   这么久才按最后的尺寸重算（类头「稳定窗防抖」）。issue 未指定数值
	 *   ——agent 自决项，注册值由 implement 在 runtime 类头登记，测试一律
	 *   注入驱边界、不钉注册值。
	 */
	public function new(stableMs:Int) {
		this.stableMs = stableMs;
		this.appliedW = 0;
		this.appliedH = 0;
		this.latestW = 0;
		this.latestH = 0;
		this.clockStartMs = 0;
		this.episodeActive = false;
		this.actions = [];
	}

	/** install 基准：PlayerBox.install 刚按这个窗口尺寸应用了视口，wiring
	 * 在构造后最先喂一次（类头「状态与规则」）。 */
	public function onInstalled(winW:Float, winH:Float):Void {
		this.appliedW = winW;
		this.appliedH = winH;
		this.latestW = winW;
		this.latestH = winH;
	}

	/** 窗口尺寸变化通知（wiring 只在真有 resize 事件时喂；同尺寸的重复
	 * 通知由本核自己消化——类头规则 2/3）。 */
	public function onWindowResize(winW:Float, winH:Float, timerMs:Int):Void {
		// 规则 1：门内宽度整体忽略、不记账——记账会让「已应用」漂到从没
		// 应用过的尺寸上，episode 结束还会按它补算出 viewportH=null 的荒谬重算
		if (winW <= 860) {
			return;
		}
		// 规则 2：重复通知什么都不做、**不重置稳定钟**（「没有再变」的判据
		// 是尺寸真变了；每条重复都重置钟会把重算无限往后推）
		if (winW == this.latestW && winH == this.latestH) {
			return;
		}
		// 规则 3：真变了——记账为最新尺寸、稳定钟从这次变化起算。新尺寸
		// 等于 applied 时 pending 随之消失（一去一回的终态，无事可做）
		this.latestW = winW;
		this.latestH = winH;
		this.clockStartMs = timerMs;
	}

	/** 键盘 episode 开始（输入型 TextField 焦点落下；wiring 喂，判定方法
	 * 登记见类头「键盘期间不算」节）。幂等。 */
	public function onKeyboardOpen():Void {
		this.episodeActive = true;
	}

	/** 键盘 episode 结束（KeyboardRestoreModel 的 Restore 执行点）——pending
	 * 则立即补算恰一条（类头规则）。 */
	public function onKeyboardClose():Void {
		// 无 episode 的 close 是防御面（wiring 恒成对喂，implement 补录）：
		// no-op 不产出
		if (this.episodeActive == false) {
			return;
		}
		this.episodeActive = false;
		// episode 已把变化护送到结束，此刻的尺寸就是稳定尺寸——立即补算、
		// 不等稳定窗（类头规则 b）
		emitIfPending();
	}

	/** 心跳：稳定窗到点判定（timerMs >= 钟起点 + stableMs，episode 外、
	 * pending 时产出恰一条）。wiring 喂 As3.getTimer() 运行毫秒，测试喂
	 * 合成值。 */
	public function tick(timerMs:Int):Void {
		// episode 内到点不发（键盘期间不算）、钟不销——等 episode 结束由
		// onKeyboardClose 补算（类头规则 b）
		if (this.episodeActive == false && isPending() && timerMs >= this.clockStartMs + this.stableMs) {
			emitIfPending();
		}
	}

	/** 取走自上次调用以来累积的重算指令（按发生序），队列清空。返回的数组
	 * 归调用方所有（拷贝语义，KeyboardRestoreModel.drainActions 同款纪律）。 */
	public function drainActions():Array<ViewportRemapAction> {
		var delivered:Array<ViewportRemapAction> = this.actions.copy();
		this.actions = [];
		return delivered;
	}

	/** 挂着待重算的变化（最新记账 ≠ 已应用，类头 pending 的定义）。 */
	private function isPending():Bool {
		return this.latestW != this.appliedW || this.latestH != this.appliedH;
	}

	/** 产出恰一条 Remap（按记账的最后尺寸）并把已应用账记到该尺寸——
	 * pending 随之消失，同尺寸的后续通知/心跳不再产出。 */
	private function emitIfPending():Void {
		if (isPending() == false) {
			return;
		}
		var viewportH:Null<Int> = remapHeightFor(this.latestW, this.latestH);
		// latest 恒 > 860（规则 1 挡在记账外），null 分支不可达；显式判掉而
		// 不是把 Null<Int> 裸传给 Remap（静态目标 null 不当 Int 的门）
		if (viewportH == null) {
			return;
		}
		this.actions.push(Remap(this.latestW, this.latestH, viewportH));
		this.appliedW = this.latestW;
		this.appliedH = this.latestH;
	}
}

/**
 * 重算判定产出的指令。Remap = 按 winW×winH 的窗口尺寸重算一次画面——执行
 * 归 implement 的 runtime（PlayerBox.remapToWindow，与 install 同门同公式
 * 单源 viewportHeightFor，#533 起不碰 window.fullscreen）。winW/winH 是
 * 触发这次重算的通知尺寸（物理像素，日志「窗口宽高」的数据源），viewportH
 * 是按公式算出的逻辑视口高（日志「画面高度」的数据源——重算后的读数由
 * 随后到达的 winResize 行自证，KeyboardRestoreLog 类头同款纪律）。
 */
enum ViewportRemapAction {
	Remap(winW:Float, winH:Float, viewportH:Int);
}
