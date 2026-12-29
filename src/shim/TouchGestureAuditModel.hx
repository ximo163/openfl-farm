package shim;

/**
 * shim.TouchGestureAuditModel —— 触屏手势审计的纯判定核（// issue #382
 * write-tests 阶段立契约，implement 原地填实；接线归 TouchInputRuntime，
 * 本类只产日志行三元组，不落盘、不碰显示对象、不读真实时间）。
 *
 * 为什么存在（issue #382 现象）：所有者真机反馈「选收获手后点地块无反应，
 * 多点几次/刷新/重新选工具才恢复」（旧包 2026-12-25）。四个候选机制互斥、
 * 静态排查裁决不了，需要真机会话日志的判据面：
 *  1. 长按吞灭配对（#231 设计内行为）：地块按住 ≥500ms 出详情 Tip + 配对
 *     CLICK 被吞——日志显示手势时长超阈 + tip=1 + 吞灭来源=long-press 即
 *     此条（修复方向=交互再裁决，不是 bug）。
 *  2. 武装位残留吞下一发：长按后抬起落在目标外 → 原生不产 CLICK → 吞灭
 *     武装未经配对消费存活（TouchGestureModel.hx:52 登记的已知形态）——
 *     吞灭来源=armed-residue 命中即坐实「存在绕过 onDown 的按下路径」
 *     （onDown 清武装在 :141-149 且 test/shim/TouchGestureModelTest.hx
 *     的 test_tap_after_unconsumed_long_press_clicks_normally 钉死——正确
 *     代码里该来源不可达，这正是它的判据价值）。
 *  3. 工具按钮那一下被吞 → 工具实际未选中：ToolBar.onToolClick 没收到 →
 *     光标仍箭头——判据=点按钮那发 CLICK 的吞灭记录 + 时刻的 cursor 名
 *     （仍是 CursorArrow）+ 命中链含工具栏按钮；与「重新点选一下收获手
 *     才恢复」的现象最贴合。
 *  4. 命中面分叉：点击落在地块子件（作物 clip）上、路由门未过——判据=
 *     每次 CLICK 的命中目标链（FarmLandsView.hx:846-858 的路由门只认
 *     currentTarget.name 含 __FarmlandItem__，叶面若是 __crop__ 就没过门）。
 *
 * —— 输入（wiring 喂；与 TouchGestureModel 同一份事件流的镜像 + 模型判定
 * 结果的回报。本类不重算长按时长/容差——那是指定模型的判定面，重算=第二
 * 份判式，违单一裁决面纪律）——
 *  - onDown(x, y, hitChain, timerMs)：按下（stageX/Y + 按下命中链）。
 *  - onTipFired()：wiring 在泵出 SynthOver 时回报——「Tip 已出」是
 *    TouchGestureModel 的判定结果，本类只记账不推导。
 *  - onUp(x, y, timerMs)：抬起（补 up 坐标；手势行在此结账）。不带链
 *    参数是刻意的：手势行的链恒为按下链，up 侧坐标+noPairedClick 行已
 *    够承载候选 2 的前提证据（up 落点偏出按下点）。
 *  - onClick(cursorName, hitChain, gestureSwallowed, listSwallowed)：CLICK
 *    派发时刻。cursor 名农场读 farmView.cursorCtrl.name、牧场读 Cursor.name
 *    （wiring 的事，词汇见 Consts.CURSOR_STYLE_*）；两个吞灭布尔 =
 *    onTouchClick 闸上两个 consumeClickSuppression 的原样回报——吞灭仍由
 *    那两处决定，本类只观测，不改行为（issue 明令）。不带 timerMs：CLICK
 *    行无时长可算、来源判是结构性的，行时间戳由 DiagLog.log 落行时自加，
 *    判据用不到的参数不过手（参数面=测试面）。
 *
 * —— 输出 ——
 * drainLines()：累积的日志行三元组 {level, category, message}（category 恒
 * DiagLog.CAT_GESTURE），按发生序返回并清空，返回数组归调用方（拷贝语义，
 * TouchGestureModel.drainActions 同款纪律——实现若图省事交内部缓冲，后续
 * 手势的行会串进已交付数组）。wiring 逐条 DiagLog.log(level, category,
 * message) 落盘——本类不直接调 DiagLog.log（单测可观测、不碰 I/O 闸，
 * DiagLog.hx ioOn=false 会把整条观测吞掉）。
 *
 * —— 行格式（裁决登记：issue 只给「每吞 CLICK 一行/每 CLICK 记 cursor/每
 * 手势记 down-up+时长+命中链」的要素，格式 agent 自决；期望值钉死在
 * test/shim/TouchGestureAuditModelTest.hx）——
 *  - 手势行（每次 onUp 一行）：`gesture down=(<xi>,<yi>) up=(<xu>,<yu>)
 *    dur=<ms>ms tip=<0|1|persist> chain=<链>`。坐标 Std.int 截断（小数噪点
 *    无判据价值）；dur = 两 timerMs 差值（时钟由 wiring 喂 getTimer()，测试喂
 *    合成值——单测不读真实时间的既有纪律）。#440 起 tip 段三值：1＝长按出
 *    过提示（配对 CLICK 会被吞）；persist＝常显轻点（spec hover-detect
 *    修订条的点击常显——不吞点击，不武装配对账，见 onPersistentTipFired）；
 *    0＝无提示。
 *  - CLICK 行（每次 onClick 一行）：未吞 `click cursor=<名> chain=<链>`；
 *    被吞 `click swallowed src=<来源[+来源…]> cursor=<名> chain=<链>`。
 *    吞灭行必带 cursor 与链——issue 候选 3/4 的判据全在这两段上，只报
 *    来源不报命中面 = 候选 2 与候选 3（同来源、不同命中面）不可区分。
 *  - 残留预警行：Tip 手势的配对 CLICK 没来、下一发 fed 事件先到 →
 *    `noPairedClick down=(x,y) up=(x,y) dur=<ms>ms chain=<链>`——候选 2
 *    的前提形态（「抬起落在目标外→原生不产 CLICK→武装残留」）直接留痕。
 *  - 链渲染：段以 "/" 连接、根→叶；null/空链渲染 unknown（cursor 名空/
 *    null 同渲染 unknown——DiagLog.writeSessionHeader 的 device=unknown
 *    先例）。段构造走 chainSegment：name 为 instanceN 形态时记类名——
 *    openfl DisplayObject 构造自动起名 "instance<N>"
 *    （openfl/display/DisplayObject.hx:1151），工具栏按钮实例多无手名，
 *    裸记 name 会把候选 3 的判据段记成 instance17（不可辨识）。
 *
 * —— 吞灭来源判（本类唯一的判定面，裁决登记）——
 * gestureSwallowed=true 时按「结构配对」归类：
 *  - 该 CLICK 紧跟 Tip 手势的 up（中间无任何 fed 事件）→ long-press：
 *    原生 CLICK 紧跟 MOUSE_UP 于同一次 Stage.__onMouse 泵派发，配对是
 *    结构性的、不需要时间窗（加时间窗=第二份时序判式）。
 *  - 否则 → armed-residue：吞灭武装非本 CLICK 所属手势所置——先经过了
 *    新的 down（武装穿过 onDown 存活=绕过路径坐实）或 CLICK 脱钩于任何
 *    Tip 手势的 up。已知误归面（登记）：紧邻 up 的合成 CLICK（无 fed
 *    事件间隔）会被归 long-press——src/ 全树无 new MouseEvent(CLICK)
 *    派发方（grep 核实），误归需游戏外注入事件；读日志侧可用「手势行链
 *    vs CLICK 行链」与时间戳互证。来源词表在 DiagLog（SWALLOW_*），本类
 *    归类不手拼。
 *  正确代码里 armed-residue 不可达（onDown 清武装有测试钉死）——真机
 *  日志出现即候选 2/3 命中，这正是本类存在的目的。
 *
 * —— 分级（DiagLog 既有惯例，handbook/architecture/diag-log.md）——
 * 普通手势/普通 CLICK → DEBUG（常态观测点）；Tip 手势 → INFO（值得注意的
 * 一次用户操作，net 收口行同级）；被吞 CLICK 与 noPairedClick → WARN
 * （吞灭即本 issue 的异常类，看门狗 WARN 同位）。
 *
 * —— 事件量（issue「事件量控制：正常手势一行、被吞/异常手势详行」的读法，
 * 裁决登记）——
 * 「正常手势一行」读作：每个手势一行汇总（move/tick 不喂本类，不逐事件
 * 打点）；CLICK 行是 issue 另一条独立要求（「每次 CLICK 派发时刻的 cursor
 * 名」）的落点。普通点按共两行（手势行 + CLICK 行），~2 行/次点按，
 * DiagLog.MAX_SESSION_CHARS=512K 会话上限下量级可忽略。
 *
 * —— 防御位 ——
 * 无手势的杂散 up/tip/click 不炸：杂散 up 若有待冲账的 Tip 手势先冲
 * noPairedClick 再弃；无 open 手势的 tip 静默弃；down 未 up 又来 down
 * （原生不可达）= 未完成手势静默替换、不出手势行；onClick 无论吞灭与否
 * 都消费配对记账（未吞的消费是静默的——原生不可达，防御性定死）。缺口
 * （登记）：noPairedClick 冲账是延迟的（等下一发 fed 事件），会话尾最后
 * 一次未配对 Tip 手势可能永不冲账——手势行已留痕，可接受。
 *
 * —— 归 implement、不进单测的面 ——
 * TouchInputRuntime 接线（onTouchDown/Up/Click 喂入 + cursor 名读取 +
 * hitChain 构造的显示树遍历 + drainLines 落 DiagLog）、android 目标闸、
 * handbook touch-input.md/diag-log.md 行更新（边实现边补归接线 commit）。
 * 真机验收路径见 issue #382 验收节（装新包 → 复现 → 按 handbook/
 * architecture/diag-log.md:18 导出 → 四候选裁决）。
 *
 * —— implement 补录（2026-12-26 落地；与上方契约逐条对齐的实现载体）——
 * - 「CLICK 紧跟 Tip 手势的 up（中间无任何 fed 事件）」的结构标记＝onClick
 *   入口时 pending 仍在账上——先取标记再消费记账，来源判不立第二份时钟。
 *   pending 的清账口恰是「下一发 fed 事件」的全集（onDown/onUp 冲账、
 *   onClick 消费），结构配对由此闭合。
 * - 手势账/配对账用扁平字段（TouchGestureModel 同款纪律）；pending 记一笔
 *   完整手势用匿名结构（noPairedClick 行四要素的载体，不造 typedef）。
 * - chain 数组存引用不拷贝：wiring 每事件新建链、测试喂静态数组不改动，
 *   拷贝是无消费方的成本（drainLines 的拷贝语义只对返回数组承诺）。
 */
class TouchGestureAuditModel {
	// —— 手势账（open：按下已入账未结；未完成手势的静默替换＝覆盖这组字段）——
	private var open:Bool;

	private var openX:Float;

	private var openY:Float;

	private var openMs:Int;

	private var openTip:Bool;

	// #440 常显回报标记（onPersistentTipFired 置位）：手势行 tip 段据此记
	// persist（长按记 1）且不武装配对账——tip/persist 两词表互斥（产出面的
	// 指令构造分立，wiring 泵出哪个回报哪个），两标记不会同时为真
	private var openPersist:Bool;

	private var openChain:Array<String>;

	// —— 配对账（pending：Tip 手势已结、其配对 CLICK 未到；null＝无账）——
	private var pending:{downX:Float, downY:Float, upX:Float, upY:Float, durMs:Int, chain:Array<String>};

	private var lines:Array<{level:String, category:String, message:String}>;

	/** 构造无参：无阈值注册面——长按时长/容差由 TouchGestureModel 独裁，本类不持第二份。 */
	public function new():Void {
		this.open = false;
		this.openX = 0;
		this.openY = 0;
		this.openMs = 0;
		this.openTip = false;
		this.openPersist = false;
		this.openChain = null;
		this.pending = null;
		this.lines = [];
	}

	/** 按下：hitChain 根→叶，段构造见 chainSegment。 */
	public function onDown(x:Float, y:Float, hitChain:Array<String>, timerMs:Int):Void {
		// 延迟冲账口（fed 事件侧）：前一笔 Tip 手势的配对 CLICK 没来、新事件
		// 先到 → noPairedClick（类头「防御位」节）
		this.flushPending();
		// 未完成手势静默替换（原生不可达防御位）：不出手势行
		this.open = true;
		this.openX = x;
		this.openY = y;
		this.openMs = timerMs;
		this.openTip = false;
		this.openPersist = false;
		this.openChain = hitChain;
	}

	/** Tip 已出的回报（wiring 在泵出 SynthOver 时调——只记账，不重算 500ms）。 */
	public function onTipFired():Void {
		if (!this.open) {
			// 无 open 手势的杂散 tip 静默弃（类头防御位——不冲账：配对账由
			// onDown/onUp/onClick 三口清，tip 不是冲账口）
			return;
		}
		this.openTip = true;
	}

	/** 常显 Tip 已出的回报（wiring 在泵出 SynthOverPersistent 时调，// issue
	 * #440，契约见 test/shim/TouchGestureAuditPersistentTest.hx）。
	 *
	 * 与 onTipFired 的分叉（#382 词表不失真——tip=1 的判据含义是「长按出过
	 * 提示，配对 CLICK 会被吞」，常显手势恰恰不吞点击）：
	 * - 手势行 tip 段记 `persist`（长按记 1）：常显轻点是值得注意的一次用户
	 *   操作，行同级 INFO；
	 * - **不武装配对账**（pending 恒 null）：常显手势的配对 CLICK 不被吞、
	 *   照常执行工具动作（spec/interaction-map.json hover-detect 修订条原文
	 *   「点击原有的工具动作（收获/播种/铲地等）照常执行，不被吞掉」），下一
	 *   发 fed 事件不得因此冲出 noPairedClick——那行 WARN 属于长按（候选 2
	 *   的前提形态），常显手势冲出来就是假预警、直接误导 #382 的四候选裁决；
	 * - 配对 CLICK 到达 = 普通 DEBUG click 行（gestureSwallowed 恒 false）。
	 *   类头「未吞的消费是静默的（原生不可达）」的登记自常显起过时：未吞
	 *   的配对消费成为常态路径，静默照旧（行本就完整，无需增量）；
	 * - 无 open 手势的杂散回报静默弃（防御位与 onTipFired 同形）。 */
	public function onPersistentTipFired():Void {
		if (!this.open) {
			// 防御位与 onTipFired 同形：拦截链上无配对 down 的回报不可达，静默弃
			return;
		}
		this.openPersist = true;
	}

	/** 抬起：手势行在此结账；dur=timerMs 与按下 timerMs 的差值。 */
	public function onUp(x:Float, y:Float, timerMs:Int):Void {
		if (!this.open) {
			// 杂散 up：有待冲账的 Tip 手势先冲 noPairedClick 再弃，不出手势行
			// （类头防御位——wiring 在拦截链上会看到无配对 down 的 up）
			this.flushPending();
			return;
		}
		var durMs:Int = timerMs - this.openMs;
		// 坐标 Std.int 截断（小数噪点无判据价值）；Tip/常显手势 INFO、普通手势
		// DEBUG。#440 词表：常显记 persist（不吞点击不得占用 tip=1），persist 优先
		// 位只是防御性表达——产出面两构造分立，两标记生产上互斥
		var tipWord:String = this.openPersist ? "persist" : (this.openTip ? "1" : "0");
		this.lines.push({
			level: (this.openTip || this.openPersist) ? DiagLog.LEVEL_INFO : DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_GESTURE,
			message: "gesture down=(" + Std.int(this.openX) + "," + Std.int(this.openY)
				+ ") up=(" + Std.int(x) + "," + Std.int(y) + ") dur=" + durMs + "ms tip="
				+ tipWord + " chain=" + renderChain(this.openChain)
		});
		// Tip 手势的配对 CLICK 记账：等下一发 fed 事件冲账/消费（延迟冲账，
		// 类头登记缺口——会话尾最后一笔可能永不冲，手势行已留痕）。#440 常显
		// 手势**不武装**（openPersist 不进本支）：配对 CLICK 不被吞且可能压根
		// 不来，noPairedClick WARN 是长按（候选 2 前提形态）的判据面，常显
		// 冲出来即假预警
		if (this.openTip) {
			this.pending = {downX: this.openX, downY: this.openY, upX: x, upY: y, durMs: durMs, chain: this.openChain};
		}
		this.open = false;
	}

	/** CLICK 派发时刻：吞灭两布尔原样回报（吞灭决定权在 TouchInputRuntime 闸，本类只归类记账）。 */
	public function onClick(cursorName:String, hitChain:Array<String>, gestureSwallowed:Bool, listSwallowed:Bool):Void {
		// 「CLICK 紧跟 Tip 手势的 up（中间无任何 fed 事件）」的结构标记＝此刻
		// pending 仍在账上（中间任何 fed 事件都会先清它）——先取标记再消费
		var paired:Bool = this.pending != null;
		// CLICK 吞灭与否都消费配对记账：未吞的消费是静默的（原生不可达——出过
		// Tip 的手势其配对 CLICK 必被吞；防御性定死，避免一笔 pending 泄漏给
		// 后续无关 CLICK 误归 long-press）
		this.pending = null;
		// 来源判（类头「吞灭来源判」节）：gestureSwallowed 且配对 → long-press；
		// 否则 → armed-residue（正确代码不可达，命中即候选 2/3 坐实）。双闸
		// 连接序＝手势闸在前、列表闸在后（裁决登记）
		var sources:Array<String> = [];
		if (gestureSwallowed) {
			sources.push(paired ? DiagLog.SWALLOW_LONG_PRESS : DiagLog.SWALLOW_ARMED_RESIDUE);
		}
		if (listSwallowed) {
			sources.push(DiagLog.SWALLOW_LIST_SCROLL);
		}
		// 吞灭行必带 cursor 与链——候选 2/3 同来源、区分全靠这两段（类头行格式节）
		var message:String;
		if (sources.length > 0) {
			message = "click swallowed src=" + sources.join("+") + " cursor=" + renderCursor(cursorName)
				+ " chain=" + renderChain(hitChain);
		} else {
			message = "click cursor=" + renderCursor(cursorName) + " chain=" + renderChain(hitChain);
		}
		this.lines.push({
			level: sources.length > 0 ? DiagLog.LEVEL_WARN : DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_GESTURE,
			message: message
		});
	}

	/** 累积行按发生序取空：返回数组归调用方（拷贝语义，drainActions 同款——交出现役缓冲、续写进新缓冲）。 */
	public function drainLines():Array<{level:String, category:String, message:String}> {
		var delivered:Array<{level:String, category:String, message:String}> = this.lines;
		this.lines = [];
		return delivered;
	}

	/**
	 * 命中链段构造（wiring 用，测试钉判式）：name 为 instanceN 形态
	 * （openfl DisplayObject 自动名，DisplayObject.hx:1151）或空 → 记
	 * typeName（类名可辨识，候选 3 的工具栏按钮判据面）；否则记 name
	 * （FarmLandsView.hx:145 的 __FarmlandItem__<r>.<c> 手名段是候选 4 的
	 * 判据面）。两者皆空 → unknown（writeSessionHeader 先例）。
	 */
	public static function chainSegment(name:String, typeName:String):String {
		// 自动名形态（"instance"+纯数字，含前导零的宽容面）→ 类名；手名照抄
		var segment:String = (name != null && name != "" && isAutoInstanceName(name)) ? typeName : name;
		if (segment == null || segment == "") {
			segment = typeName;
		}
		return (segment == null || segment == "") ? "unknown" : segment;
	}

	// openfl DisplayObject 构造的自动名形态（DisplayObject.hx:1151
	// "instance" + (++__instanceCount)）：instance 前缀 + 至少一位纯数字后缀；
	// 无数字（"instance"）或非数字后缀（"instanceX"）不是自动名，按手名保留
	private static function isAutoInstanceName(name:String):Bool {
		if (!StringTools.startsWith(name, "instance")) {
			return false;
		}
		var digits:String = name.substr("instance".length);
		if (digits.length == 0) {
			return false;
		}
		for (i in 0...digits.length) {
			var code:Int = digits.charCodeAt(i);
			if (code < "0".code || code > "9".code) {
				return false;
			}
		}
		return true;
	}

	// noPairedClick 冲账（onDown/杂散 onUp 两口共用）：行四要素取自 pending 那笔
	// 手势自身——杂散 up 的坐标不进日志（它不是这笔手势的一部分）
	private function flushPending():Void {
		if (this.pending == null) {
			return;
		}
		var p:{downX:Float, downY:Float, upX:Float, upY:Float, durMs:Int, chain:Array<String>} = this.pending;
		this.pending = null;
		this.lines.push({
			level: DiagLog.LEVEL_WARN,
			category: DiagLog.CAT_GESTURE,
			message: "noPairedClick down=(" + Std.int(p.downX) + "," + Std.int(p.downY)
				+ ") up=(" + Std.int(p.upX) + "," + Std.int(p.upY) + ") dur=" + p.durMs
				+ "ms chain=" + renderChain(p.chain)
		});
	}

	// 链渲染：根→叶 join("/")；null/空链 unknown（cursor 名同渲染——类头行格式节）
	private static function renderChain(chain:Array<String>):String {
		if (chain == null || chain.length == 0) {
			return "unknown";
		}
		return chain.join("/");
	}

	private static function renderCursor(name:String):String {
		return (name == null || name == "") ? "unknown" : name;
	}
}
