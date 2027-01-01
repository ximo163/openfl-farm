package shim;

/**
 * shim.TouchGestureModel —— 触屏「悬停→长按」手势判定的纯状态机（// issue #231
 * 的纯逻辑面；write-tests 阶段立契约，implement 原地填实）。
 *
 * 为什么在 shim/：原版桌面 Flash 的悬停语义（ROLL_OVER/MOUSE_OVER 出 Tip、
 * ROLL_OUT/MOUSE_OUT 收 Tip）在触屏上没有指针载体——lime/openfl 把触摸合成
 * 鼠标事件后，按下即 over、抬起后虚拟指针停在原位不再产生 out，于是 Tip 残留、
 * 长按地块看详情会顺带收获/播种（issue #231 所有者 2026-12-07 真机截图现象）。
 * 三条已批准的触屏映射（spec/interaction-map.json hover-tip/hover-detect/
 * hover-cursor，所有者 2026-12-08 裁决）里前两条共享同一套手势判定，按 spec
 * conventions「实现位置＝src/shim 输入适配层」落成 shim——原版没有此逻辑，
 * 属 deviation 候选「悬停→长按 500ms」（连同「触屏隐藏工具光标层」，登记在
 * implement 交付的 src/shim/TouchInput.hx 头注，本模型只是被它消费的判定核，
 * 头注不重复点名）。
 *
 * 本类只装纯逻辑：手势状态机 + 合成指令队列 + 点击吞灭闸（单测受测面，契约
 * 由 test/shim/TouchGestureModelTest.hx 钉死）。事件拦截/抑制原生 over、命中
 * 测试取 target、Timer/ENTER_FRAME 心跳、合成事件上显示树派发、光标层隐藏与
 * install 接线归 implement 的 src/shim/TouchInput.hx + CI 场景/真机验收，
 * 不进单测。
 *
 * —— 输入（wiring 喂，模型不读真实时间、不做命中测试）——
 * - onDown(x, y, target, timerMs)：触摸按下。target = 命中链上实际的子目标
 *   （wiring 取法归 implement；spec hover-detect 条「长按落在哪个子目标，
 *   就以该子目标为 target」）。手势进行中又来的 down（多指）如何处理是
 *   implement 自决面（契约不钉——长按语义是单指手势，多指滚轮映射是
 *   interaction-map 另一条未批准条目，与本模型无关）。
 * - onMove(x, y, timerMs)：触点移动。onUp(timerMs)：抬起。tick(timerMs)：
 *   wiring 的计时心跳——按住不动时到点全靠它（无 move/up 事件进来）。
 * - consumeClickSuppression()：wiring 在 CLICK 到达时调，true = 吞掉这次
 *   点击（吞的手段 implement 自决）。
 * - 时钟 timerMs 由调用方喂（getTimer() 运行毫秒同钟，src/FarmLite.hx:408
 *   先例）——运行毫秒量级小，Int 装得下；测试喂合成值，不读真实时间不
 *   sleep（BootRetryModel 同款纪律）。
 * - 容差/时长经构造参数注入：tolerancePx 的注册值是 issue 明示的 agent
 *   自决项，由 implement 在 TouchInput.hx 头注登记取值与理由，本模型与
 *   测试都不钉数值；位移度量（欧氏/切比雪夫/曼哈顿）同为 implement 自由
 *   面——测试只喂轴对齐位移（三种常见度量同值），契约不钉度量。
 *
 * —— 输出 ——
 * - drainActions()：自上次调用以来累积的合成指令，按发生序返回并清空。
 *   SynthOver(target)/SynthOut(target) 各代表一对事件（ROLL_OVER +
 *   MOUSE_OVER / ROLL_OUT + MOUSE_OUT，即 spec hover-tip/hover-detect 两
 *   条 legacy_events 的全集）；wiring 以 action 携带的 target 为事件目标
 *   经显示树正常派发路径合成——捕获阶段必经（spec conventions「事件合成」
 *   原文「含捕获阶段」+ hover-detect 条「父级捕获监听照译后自然收到」；
 *   FarmLandsView.hx:247-248 的 useCapture=true 监听依赖它）。
 *
 * —— 状态机语义（t = 按下时长 = timerMs − downMs；d = 距按下点的位移）——
 * - IDLE →(onDown)→ PENDING。onDown 时若旧手势残留的吞灭武装还在（上一次
 *   长按后 CLICK 没到达——抬起在目标外原生不产生 click），立即清除：武装
 *   严格绑定「本次抬起配对的下一次点击」，不得泄漏进下一次手势（裁决登记）。
 * - 到点判定在每个输入事件入口（onMove/onUp/tick 共用，裁决登记）：PENDING
 *   下 t >= longPressMs → 先发 SynthOver 转 HOVER，再处理该事件本身。为
 *   什么必须这样：按住满 500ms 后抬起，即使 tick 因帧饿没来得及跑，也绝不
 *   能当一次点击放行——「长按不能同时触发 CLICK」是 spec 硬要求（长按地块
 *   看详情不得顺带收获/播种）；桌面语义对照：按住时间一到提示就该算出过，
 *   之后的松开不是点。
 * - PENDING 下 d > tolerancePx（严格大于——「容差」读作允许量，恰等于仍算
 *   不动，裁决登记）→ CANCELLED，无输出。
 * - PENDING 下抬起（未到点的普通点击）：发一条 SynthOut（spec hover-tip
 *   原文「抬起后必须补发 out——不得残留 Tip」；目标＝按下目标，见下「目标
 *   钉死」节）→ IDLE，点击照常放行（consumeClickSuppression false）。
 * - HOVER 下抬起：发 SynthOut → IDLE，并武装点击吞灭一次（spec：长按不能
 *   同时触发 CLICK）。武装是一次性的，第一个到达的 CLICK 消费后解除。
 * - HOVER 下 d > tolerancePx：发 SynthOut 转 CANCELLED（隐藏 Tip——spec
 *   「手指移出目标合成 out」；本模型以「移出按下点容差」为「移出目标」的
 *   保守代理，issue #231 测试要求原文「长按中移出容差 → 取消或隐藏」），
 *   点击吞灭照样武装——出过 Tip 的手势剩余部分永不触发点击（裁决登记：
 *   指尖拖回来再抬也不能点，出 Tip 已证明用户意图是查看不是操作）。
 * - CANCELLED 下后续 move/tick 无输出；抬起 → IDLE 无输出、点击照常放行
 *   （裁决登记：取消发生在出 Tip 之前，手势退化回普通触摸——drag 类的
 *   冲突消解 spec 未批准，本模型不吞）。
 * - IDLE 下 onMove/onUp/tick 无输出，consumeClickSuppression 恒 false。
 *   （// changed for #469：常显 held 保持中、位置变化的 IDLE onMove 是
 *   唯一例外——按 held 冲账同一路径收详情，见「#469 移动冲账支」节；同位
 *   移动与无 held 的移动仍零输出，本行其余口径不动）
 *
 * —— 目标钉死（裁决登记）——
 * 合成 over/out 的 target 恒为按下时的命中子目标，移动/抬起不更新（spec
 * hover-detect「长按落在哪个子目标，就以该子目标为 target」）。成对配对
 * 是硬约束：ToolTipLayer 把 ROLL_OUT 监听注册在 over 命中的目标本体上
 *（src/com/qzone/qui/managers/ToolTipLayer.hx:64，原版 ToolTipLayer.as:47），
 * out 若不是同一对象，监听器收不到、Tip 残留——正是本单要修的真机症状
 *（issue #231 现象 2）；同理 FarmLandsView 的 loseMouse 走 ROLL_OUT 配对
 *（legacy FarmLandsView.as:928-934）。
 *
 * —— 常量 ——
 * LONG_PRESS_MS = 500：spec/interaction-map.json hover-tip 条（所有者
 * 2026-12-08 裁决原文「按住不动约 500ms」）；「约」的实现化按 >= 判定
 * （恰 500ms 出 Tip——BootRetryModel 看门狗同款「setTimeout 到点即发」
 * 语义先例，src/shim/BootRetryModel.hx 类头）。
 *
 * —— #440 常显支（点击常显目标，spec hover-detect 条所有者 2026-12-28
 * 修订：「农场地块……改为点击显示」）——
 * onDown 的第 5 参 persistentTarget=true 时本手势走常显支，与长按支的分叉
 * 全部由 spec 修订条原文驱动（契约钉死在 test/shim/TouchGesturePersistent
 * Test.hx）：
 * - 无 500ms 到点判定——「地块不再响应长按：按住多久松开都算一次点击」，
 *   tick/onMove/onUp 入口的到点复检对常显手势整条不适用；
 * - 不武装点击吞灭——「点击原有的工具动作（收获/播种/铲地等）照常执行，
 *   不被吞掉」；
 * - 容差内抬起 → 恰一条 SynthOverPersistent(target)，无配对 out——「抬起
 *   后不消失」；目标本体记入 held；
 * - 下一次 onDown（不论什么目标、常显与否）先为 held 冲账恰一条
 *   SynthOut(held)——「下一次在任意位置按下时合成 out 收起（点到另一块地
 *   则换成那块地的详情）」；冲账只一次，held 随之清空；
 * - 移出容差 → CANCELLED（「按住地块后拖动｜算拖动，不显示详情」），取消
 *   发生在出详情之前：无输出、不记 held、点击照常放行——与既有普通手势
 *   出 Tip 前取消同形；
 * - held 的冲账口唯一＝下一次 onDown：IDLE 下的杂散 move/up/tick 不冲账
 *   （裁决登记，测试 test_held_survives_stray_idle_inputs_until_next_down
 *   钉死）；重按同一块地也先冲账（判定核不做目标身份比较——「任意位置」
 *   的字面读法）。（// changed for #469：冲账口扩为两处——按下前的归位
 *   移动（IDLE 态位置变化的 onMove）与按下同一条路径先收，见下「#469
 *   移动冲账支」节；本条「冲账口唯一」是 #440 落地时的口径）
 * 独立指令构造 SynthOverPersistent（不复用 SynthOver）的唯一理由：pump 是
 * 全仓唯一的指令消费方，#382 审计把 SynthOver 记 tip=1（含义「配对 CLICK
 * 会被吞」），常显不吞点击不得误记——构造分立，审计回报路才能分立
 * （tip=persist，TouchGestureAuditModel.onPersistentTipFired）。
 *
 * —— #469 移动冲账支（常显详情「移动时收起」，// issue #469：触屏按下前
 * 必有一次归位 MOUSE_MOVE 把常显详情挪到新触点，详情先跳到手指位置才消失——
 * 应在原地直接消失；契约钉死在 test/shim/TouchGestureMoveDismissTest.hx）——
 * 实现方向原文「手指没有按着（m_gestureActive == false），且有正在保持的详情
 * （模型的 held 不为空）时，收到位置与上次触点不同的 MOUSE_MOVE，就立即按
 * held 冲账的同一条路径收起……这个判断写进纯模型 TouchGestureModel」：
 * - **IDLE 态 onMove 是新分支唯一落点**——模型态 IDLE ⇔ 接线侧手指未按住
 *   （手势进行中 held 恒为空：onDown 不是先冲账就是本无 held，两个不动量
 *   合起来使「手势期移动」与「非手势期移动」在模型侧无需第二通道区分，
 *   write-tests 契约类头的裁决登记照录）；手势期路径一字不动；
 * - IDLE + held 非空 + 位置与「上次触点」严格不等（任一轴变即算不同，
 *   裁决登记：触屏上非手势期移动唯一来源就是按下前的归位移动，无需容差）
 *   → 与按下冲账同一路径：恰一条 SynthOut(held)、held 清空、不武装点击
 *   吞灭（移动不是手势事件，#440 常显支从头到尾不武装的纪律不动）；冲账
 *   只一次，随后杂散 IDLE move/up/tick 与紧接着的 onDown 都不再产出第二条；
 * - 「上次触点」实现化 = 最近一次喂入的坐标 lastFedX/lastFedY（onDown 与
 *   每次 onMove 都更新；onUp 不携坐标是既有签名，抬起位置由「手势内最后
 *   一次移动」近似——拖动收尾的场景里它就是手指离开前的最后位置。对照
 *   锚若用按下点，「点按带小拖动后在原按下点重按」会把详情挪过去再收，
 *   违反 issue「详情显示后位置固定不动」——write-tests 契约类头裁决登记
 *   照录）。
 */
class TouchGestureModel {
	/** 长按时长（spec/interaction-map.json hover-tip 条，所有者 2026-12-08
	 * 裁决）。 */
	public static final LONG_PRESS_MS:Int = 500;

	// 状态机四态（语义见类头「状态机语义」节）：IDLE 无手势；PENDING 按下
	// 未到点；HOVER 长按已出 over；CANCELLED 移出容差后既出不了 Tip 也不再
	// 有任何输出（粘性，直到抬起回 IDLE）
	private static inline var IDLE:Int = 0;
	private static inline var PENDING:Int = 1;
	private static inline var HOVER:Int = 2;
	private static inline var CANCELLED:Int = 3;

	private var longPressMs:Int;

	private var tolerancePx:Float;

	private var state:Int;

	// 按下锚：位移度量只对这对锚算（d = 距按下点，移动不更新锚——类头
	// 「目标钉死」节的位移面）
	private var downX:Float;
	private var downY:Float;
	private var downMs:Int;

	// 本次手势的命中子目标（onDown 注入，over/out 全携它，见「目标钉死」节）
	private var target:Dynamic;

	// 本手势是否常显支（onDown 第 5 参注入，#440——true 时到点判定整条不
	// 适用、抬起产 SynthOverPersistent、不武装吞灭）
	private var persistent:Bool;

	// 常显详情保持中的目标本体（#440——容差内抬起记入，下一次 onDown 冲账
	// 恰一条 SynthOut 后清空；#469 起冲账口两处——下一次 onDown 与 IDLE 态
	// 变位移动，同一条路径同一次消费，杂散同位移动/up/tick 仍不冲）
	private var held:Dynamic;

	// #469「上次触点」锚：最近一次喂入的坐标——onDown 与每次 onMove 都更新
	//（onUp 无坐标是既有签名，类头「#469 移动冲账支」节裁决）；与容差锚
	// downX/downY 分工不同——容差锚只管本手势位移（移动不更新），本锚是
	// IDLE 移动冲账的「位置是否变化」对照，每次喂入都跟着走
	private var lastFedX:Float;

	private var lastFedY:Float;

	// 点击吞灭武装：仅 HOVER 态退出（抬起/移出）时置位，consumeClickSuppression
	// 首查消费即清；下一次 onDown 清残留（类头「武装不泄漏」裁决）
	private var armed:Bool;

	private var actions:Array<TouchGestureAction>;

	public function new(longPressMs:Int, tolerancePx:Float) {
		this.longPressMs = longPressMs;
		this.tolerancePx = tolerancePx;
		this.state = IDLE;
		this.downX = 0;
		this.downY = 0;
		this.downMs = 0;
		this.target = null;
		this.persistent = false;
		this.held = null;
		this.lastFedX = 0;
		this.lastFedY = 0;
		this.armed = false;
		this.actions = [];
	}

	/** 触摸按下：target = 命中链上实际子目标（见类头输入节）。
	 *
	 * persistentTarget = true（// issue #440，契约见 test/shim/
	 * TouchGesturePersistentTest.hx 与类头「#440 常显支」节）：按下的是
	 * 「点击常显目标」（农场地块 LandItemRender——spec/interaction-map.json
	 * hover-detect 条所有者修订原文「农场地块……改为点击显示」）。
	 * wiring 侧由 TouchInputRuntime.findLandInfoTarget 解析命中落在哪种目标
	 * 上、以目标本体（不是命中叶子）喂进来，本模型不做树解析。 */
	public function onDown(x:Float, y:Float, target:Dynamic, timerMs:Int, persistentTarget:Bool = false):Void {
		// #440：held 冲账（唯一冲账口）——上一次常显轻点保持的详情目标，不论
		// 本次按下的是什么目标（普通/常显、同一块地与否）都先收：恰一条
		// SynthOut(held)，只一次（spec 修订条「下一次在任意位置按下时合成 out
		// 收起」）。先于新手势入账——冲账动作按发生序排在最前
		if (this.held != null) {
			this.actions.push(SynthOut(this.held));
			this.held = null;
		}
		// 旧手势残留的吞灭武装立即清除：武装严格绑定「本次抬起配对的下一次
		// 点击」（类头 IDLE→PENDING 迁移语义，测试 test_tap_after_unconsumed_
		// long_press_clicks_normally 钉死）
		this.armed = false;
		this.downX = x;
		this.downY = y;
		this.downMs = timerMs;
		// #469：按下即触点——「上次触点」锚随之复位（与容差锚同刻同值起手，
		// 两者此后分工：容差锚不随移动更新、本锚随每次喂入走）
		this.lastFedX = x;
		this.lastFedY = y;
		this.target = target;
		this.persistent = persistentTarget;
		this.state = PENDING;
	}

	/** 触点移动。 */
	public function onMove(x:Float, y:Float, timerMs:Int):Void {
		if (this.state == IDLE) {
			// #469 移动冲账支（类头节）：手指未按着（IDLE）+ 常显详情保持中
			//（held 非空）+ 位置与上次触点严格不等（任一轴变即算——归位移动
			// 无需容差）→ 与按下冲账同一路径：恰一条 SynthOut(held) 一次消费、
			// 不武装吞灭。触屏按下前必有一次归位移动，收起抢在按下之前，详情
			// 不再跟手跳位；同位移动/无 held 的移动仍零输出（原 IDLE 静默口径
			// 不动）。锚更新在比较之后——先比后更，同一条移动不会把自己吃掉
			if (this.held != null && (x != this.lastFedX || y != this.lastFedY)) {
				this.actions.push(SynthOut(this.held));
				this.held = null;
			}
			this.lastFedX = x;
			this.lastFedY = y;
			return;
		}
		// 手势期的移动同样喂进「上次触点」锚——抬起位置由「手势内最后一次
		// 移动」近似（onUp 无坐标是既有签名，类头「#469」节裁决）；手势期
		// 路径其余一字不动
		this.lastFedX = x;
		this.lastFedY = y;
		// 到点判定在每个输入事件入口（类头裁决：帧饿时 move 也要先把满
		// 500ms 的账结了——先补发 over 转 HOVER，再处理本事件）
		this.checkDeadline(timerMs);
		if (this.state == CANCELLED) {
			return;
		}
		var dx:Float = x - this.downX;
		var dy:Float = y - this.downY;
		// 位移度量自决面（类头输入节）：欧氏距离；测试只喂轴对齐量，与
		// 切比雪夫/曼哈顿同值，契约不钉度量
		if (Math.sqrt(dx * dx + dy * dy) > this.tolerancePx) {
			if (this.state == PENDING) {
				// 出 Tip 前取消：无输出、点击照常放行（类头 CANCELLED 语义）
				this.state = CANCELLED;
			} else {
				// HOVER 移出容差 = 隐藏 Tip + 武装吞灭（出过 Tip 的手势
				// 剩余部分永不触发点击，类头裁决）
				this.actions.push(SynthOut(this.target));
				this.armed = true;
				this.state = CANCELLED;
			}
		}
	}

	/** 抬起。 */
	public function onUp(timerMs:Int):Void {
		if (this.state == IDLE) {
			return;
		}
		this.checkDeadline(timerMs);
		switch (this.state) {
			case PENDING:
				if (this.persistent) {
					// #440 常显支：容差内抬起 = 一次轻点——恰一条常显 over
					//（无配对 out，「抬起后不消失」）、目标本体记入 held 等下
					// 一次 onDown 冲账；点击不吞（spec 修订条「照常执行，不被
					// 吞掉」——armed 从头到尾不置位）。常显支无到点判定，
					// 按住多久松开都落在本分支（「按住多久松开都算一次点击」）
					this.actions.push(SynthOverPersistent(this.target));
					this.held = this.target;
				} else {
					// 普通点击：补发一条 out（spec hover-tip「抬起后必须补发
					// out——不得残留 Tip」）、点击放行
					this.actions.push(SynthOut(this.target));
				}
				this.state = IDLE;
			case HOVER:
				this.actions.push(SynthOut(this.target));
				this.armed = true;
				this.state = IDLE;
			case CANCELLED:
				this.state = IDLE;
			case IDLE:
		}
	}

	/** wiring 的计时心跳（按住不动时到点全靠它）。 */
	public function tick(timerMs:Int):Void {
		if (this.state == IDLE) {
			return;
		}
		this.checkDeadline(timerMs);
	}

	// 到点判定（各输入入口共用）：PENDING 下 t >= longPressMs 先发
	// SynthOver 转 HOVER——「按住满 500ms 后松开绝不当点击放行」的机器面
	//（spec 硬要求「长按不能同时触发 CLICK」，类头「为什么必须这样」节）。
	// #440：常显支无到点判定（spec 修订条「地块不再响应长按」）——按住多久
	// 松开都算一次点击，任何入口都不为它补发任何东西
	private function checkDeadline(timerMs:Int):Void {
		if (this.state != PENDING || this.persistent) {
			return;
		}
		if (timerMs - this.downMs >= this.longPressMs) {
			this.actions.push(SynthOver(this.target));
			this.state = HOVER;
		}
	}

	/** CLICK 到达时 wiring 调用：true = 吞掉这次点击（一次性，消费后解除）。 */
	public function consumeClickSuppression():Bool {
		if (this.armed != true) {
			return false;
		}
		this.armed = false;
		return true;
	}

	/** 取走自上次调用以来累积的合成指令（按发生序），队列清空。返回的数组
	 * 归调用方所有（拷贝语义，bootReport 同款纪律——不得返回内部缓冲让后续
	 * 手势的动作串进已交付的数组）。 */
	public function drainActions():Array<TouchGestureAction> {
		var delivered:Array<TouchGestureAction> = this.actions;
		this.actions = [];
		return delivered;
	}
}

/** 手势判定产出的合成指令。各代表一对事件：SynthOver = ROLL_OVER +
 * MOUSE_OVER，SynthOut = ROLL_OUT + MOUSE_OUT（spec/interaction-map.json
 * hover-tip/hover-detect 两条 legacy_events 全集）；target 恒为按下时的
 * 命中子目标（见类头「目标钉死」节）。wiring 以 target 为事件目标经显示树
 * 正常路径派发，捕获阶段必经。 */
enum TouchGestureAction {
	SynthOver(target:Dynamic);
	SynthOut(target:Dynamic);
	/** （// issue #440）常显支的 over——农场地块轻点调出详情。独立构造
	 * 存在的唯一理由是让
	 * pump 单点消费方能区分审计回报：#382 里 SynthOver 的手势行记 tip=1，
	 * 含义「长按出过提示，配对 CLICK 会被吞」——常显不吞点击，不得误记
	 * 长按（审计词表 tip=persist，见 TouchGestureAuditModel.onPersistentTip
	 * Fired 契约）。派发形态与 SynthOver 逐字同（ROLL_OVER + MOUSE_OVER，
	 * 捕获阶段必经）；target 恒为常显目标本体（不是命中叶子——叶子常在
	 * 收获后离树，out 就派不到 FarmLandsView 的 useCapture 监听）。 */
	SynthOverPersistent(target:Dynamic);
}
