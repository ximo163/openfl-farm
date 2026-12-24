package shim;

import com.qzone.qui.controls.scrollClasses.ScrollBarMode;
import com.qzone.qui.controls.scrollClasses.ScrollBase;
import openfl.display.DisplayObject;

/**
 * shim.TouchListScrollModel —— 触屏「按住列表内容区直接拖动滚动」的纯判定核
 *（// issue #324 的纯逻辑面；write-tests 阶段立契约，implement 原地填实）。
 *
 * 为什么在 shim/：原版 qui 列表滚动只响应滚动条拖拽与滚轮（// legacy/
 * decompiled/Master2_v_142/scripts/com/qzone/qui/controls/scrollClasses/
 * ScrollBase.as:144-158 _MOUSE_WHEEL 写 thumbPosition），触屏没有滚轮、
 * 按住内容区拖动没有反应（issue #324 现状节）。这是原版没有的触屏交互，
 * 所有者 2026-12-23 直接提出（issue 正文即批准依据，明示「不构成『缺映射』
 * BLOCKED」；spec/interaction-map.json 与 spec/deviations.json 由所有者
 * 合并后代登，agent 不写 spec/）。按 issue 原文「只在 src/shim/ 实现，
 * 仅 android 激活，不改 qui 和各窗口的翻译类」与「判定逻辑写成可单测的
 * 纯模型，与 TouchGestureModel 同样的结构」落成 shim 纯判定核——事件
 * 拦截/命中测试/vScrollBar.scrollPosition 的写入/吞 CLICK 的派发面归
 * implement 的 TouchInputRuntime 接线，不进本模型。
 *
 * —— 静态纯函数（命中解析面，契约由 test/shim/TouchListScrollModelTest.hx
 * 钉死；实现选型——类型判断/属性读法——是 implement 自决面，测试只喂
 * 合成替身显示对象树、断言结论）——
 *
 * - findScrollBase(target)：从命中目标沿父链找**最近的、纵向滚动条可见且
 *   可用的 ScrollBase**（issue 原文第 1 条），找不到回 null＝本层不介入
 *  （起点不在滚动列表内——农场场景拖动平移不受影响、普通点击照常）。
 *   嵌套时内层没有可用滚动条继续往外找（issue 原文第 1 条第 2 款——仓库
 *   花束页 Canvas 套 TileList，src/module/warehouse/house/widgets/
 *   PlantsPage.hx:319/:553/:585：TileList 全尺寸撑满内容高度自身不出
 *   滚动条，滚动条长在外层 Canvas 上）。「可用」＝纵向滚动条可见且可用
 *   未禁用（visible/enabled 判定通道由 implement 选型——真滚动条上
 *   enabled 由 ScrollBar.contentChange 按 maxScrollPosition<=pageSize
 *   反写，内容不足一屏即禁用整控，ScrollBar.as:118-129）。
 * - isScrollbarHit(target, scrollBase)：起点落在滚动条自身（滑块/轨道/
 *   箭头——vScrollBar 的子树）上时 true＝不介入，走原有滑块拖动（issue
 *   原文第 1 条第 3 款）。
 * - clampContentPosition(pos, delta, maxScrollPosition, pageSize)：内容
 *   滚动位置的钳制纯公式——折叠 delta 后的目标位置钳到
 *   [0, maxScrollPosition - pageSize]。出处 issue 原文第 2 条第 3 款：
 *   「位置写 vScrollBar.scrollPosition……该 setter 只在下界钳零，上界
 *   由 shim 钳到 maxScrollPosition - pageSize」（下界 0 与 setter 语义
 *   对齐，ScrollBar.hx:303-309 scrollChange 负值钳零；上界钳制 shim
 *   承担）。maxScrollPosition - pageSize 为负时上界坍缩到 0（裁决登记：
 *   内容不足一屏时没有可滚动区间）。
 *
 * —— 手势状态机（与 TouchGestureModel 同轨的构造注入/输入入口/输出
 * 队列结构；tolerancePx 构造注入，注册值归 implement 在 TouchInput
 * 头注登记——注册值 issue 原文「沿用 TOLERANCE_PX = 12」；复用而非另立
 * 常量是行为要求：onset 判据必须与长按链移出容差同源同值，「拖动期间
 * 不触发长按 Tip」才在喂养照常下自洽，推导全文在 TouchInputRuntime
 * 头注「#324 长按链喂养裁决」节）——
 *
 * - onDown(x, y, target)：按下。target = 命中链上实际子目标（wiring
 *   喂 MouseEvent.target 原样）——模型自己经 findScrollBase 求滚动宿主
 *   （wiring 不代算：宿主解析与手势判定同写一个模型是「同一处逻辑」
 *   的机器面，wiring 只搬事件）。宿主为 null 或起点落滚动条自身 →
 *   本手势全程不介入（无输出不吞点击）。吞灭残留武装在 onDown 清除
 *   （TouchGestureModel 同款裁决先例）。宿主解析的实现通道是 implement
 *   自决面（测试替身树喂标准 DisplayObject 父子结构 + ClipProps 侧表
 *   的 vScrollBar 令牌，生产替身同理——ClipProps 正是 shim 侧的既定
 *   动态属性通道，handbook/lessons「素材剪辑动态属性」条）。
 * - onMove(x, y)：移动。位移分量判定（|v|/|h| 分量大小比较——无欧氏/
 *   切比雪夫选型面：契约只比分量，主导/容差边界对任何正度量同读，
 *   测试喂轴对齐/45° 对角量即钉死）。
 * - onUp()：抬起。本模型无时间面——无 longPressMs/tick/timerMs（裁决
 *   登记，三证：第 4 条「拖动期间不触发长按 Tip」的机器面是时序上
 *   不可能——进入拖动在 12px ≈ 百毫秒内发生，远早于 500ms 长按到点，
 *   Tip 还根本没出；wiring 的手部即「DRAGGING 期间不向 TouchGestureModel
 *   喂 move/up」——模型的长按链就此冻结、无被动屏蔽之需（write-tests 期
 *   登记的手部，implement 期核实机械上不可用、落地为喂养照常——裁决更正
 *   见下「implement 增补」末条，推导全文在 TouchInputRuntime 头注「#324
 *   长按链喂养裁决」节）；唯一时序
 *   交叠面是「长按已出 Tip 再转拖动」——此时 Tip 已显示、该收，而
 *   收起 Tip 的合成 ROLL_OUT 由 TouchGestureModel 的移出容差支照常
 *   产出，与本模型无关）。
 * - consumeClickSuppression()：CLICK 到达时 true＝吞掉这次点击（一次
 *   性，消费后解除——issue 原文第 3 条「进入过内容拖动的手势，抬起时
 *   吞掉配对的 CLICK，否则松手会误开购买窗。复用 TouchGestureModel
 *   现有的一次性吞灭机制」）。
 * - drainDeltas()：内容滚动增量队列（Float，正＝内容上移/scrollPosition
 *   增大——「手指上移则内容上移」issue 原文第 2 条），按发生序取走并
 *   清空，返回数组归调用方所有（拷贝语义，TouchGestureModel drainActions
 *   同款纪律）。wiring 折叠进「按下时读到的起始位置」、经
 *   clampContentPosition 钳制后写 vScrollBar.scrollPosition（不写
 *   thumbPosition——滑块行程远小于内容高度，按滑块写会一跳一跳，
 *   issue 原文第 2 条第 2 款）。为什么折叠是 wiring 的手不是模型的事：
 *   写路径上 scrollPosition 会经 scrollChange 的滑块占比反推**窄化
 *   回读**（ScrollBar.hx:345-361 floor(percent*(max-pageSize))——2026-
 *   12-24 eval 探针实证写 250 读回 254），模型若自己折叠（读回起点
 *   再加增量）会把窄化误差滚进后续每条增量；「起始位置 × 1 次 + 全量
 *   位移」的折叠形态天然免疫——起始位置在按下时读一次（此时无窄化
 *   往返），逐条全量位移是纯几何量。
 * - inContentDrag()：拖动中观察面（write-tests 期登记的手部「true 期间
 *   wiring 不向 TouchGestureModel 喂 move/up」经 implement 裁决更正为
 *   喂养照常——生产无消费者，本面保留为单测生命周期契约与未来观察位；
 *   更正全文见下「implement 增补」末条与 TouchInputRuntime 头注「#324
 *   长按链喂养裁决」节）。
 *
 * —— 状态机语义（v = 手指距按下点的纵向位移、h = 横向位移，符号：
 * 手指上移 v 为负、内容上移增量为正——符号方向契约见测试）——
 *
 * - IDLE →(onDown 且宿主可介入)→ PENDING；宿主 null/滚动条起点 → 留
 *   IDLE（全程无输出）。
 * - PENDING 下 |v| 严格大于 tolerancePx 且 |v| >= |h| → 进入内容拖动
 *   （DRAGGING）：纵向位移（自按下点量）超过容差且纵向主导。严格 >
 *   （「超过容差」原文实现化，TouchGestureModel 同款先例）；|v| >= |h|
 *   的主导判定（含 45° 对角算纵向主导）是裁决登记——issue 验收原文
 *   「横向移动不触发」只钉横向不触发，对角/斜向的归属 spec 沉默。
 * - 横向主导（|h| > |v|）的移动：不进入内容拖动、不取消手势、无输出
 *   （裁决登记：横向位移可能是斜向拖动的起手，手指随后转纵向应无缝
 *   接上；issue 验收「横向移动不触发」的机器面只有「无增量产出」）。
 * - DRAGGING 是粘性的：进入后手指哪怕移回容差内也继续跟手，直到抬起
 *   （裁决登记——原生触屏列表同款：滚动一旦开始不因回到起点而脱手）。
 * - DRAGGING 下每个 move 产一条增量＝手指距按下点的纵向位移全量取负
 *   （手指上移 dy 为负 → 增量为正＝内容上移/scrollPosition 增大，issue
 *   原文第 2 条「手指上移则内容上移」；换向符号自然翻转）。**位移
 *   从按下点全量起算、容差内的位移也折算进第一条增量**（裁决登记：
 *   内容在「按下原点」起算跟手——一次性跳变量是容差量级（12 单位
 *   ≈ 半行高内），比抵扣实现的「进入瞬间内容静止、随后突跳」更贴近
 *   原生触屏列表手感）；wiring 把每条增量折叠进「按下时的起始位置」
 *   再钳写（钳制自幂等，逐条照写无累积漂移）。位移为 0 的 move 也产
 *   条目（队列即 move 流的忠实回声，wiring 逐条照写——折叠后同值
 *   写是自幂等 no-op）。
 * - DRAGGING 下抬起：武装吞灭一次（issue 第 3 条），回 IDLE；无其他
 *   输出。
 * - PENDING 下抬起（未进内容拖动）：无输出、点击照常放行（issue 验收
 *   原文「未超容差时点击照常」）——时长判定与 Tip 合成全归
 *   TouchGestureModel 既有链，本模型不重复。
 *
 * 惯性滚动与回弹本期不做（issue 原文末节）。
 *
 * —— implement 增补（2026-12-24，原地填实时登记）——
 *
 * - 宿主解析双通道（类头「实现自决面」的落地）：真 qui 宿主走
 *   `Std.isOfType(node, ScrollBase)` 的公共字段 vScrollBar 双读
 *   （openfl visible + qui enabled，enabled 由 ScrollBar.contentChange 按
 *   maxScrollPosition<=pageSize 反写）；替身树走 ClipProps 令牌通道
 *   （vScrollBar/vScrollBarVisible/vScrollBarEnabled 三令牌——测试与生产
 *   同一 shim 侧动态属性通道）。先类型后令牌择一：生产树上无人写令牌
 *   （grep 实证），替身树无类型身份，两通道不交叠。
 * - LINE 模式排除闸（2026-12-24 review-impl 驳回点收口，review 的裁决
 *   登记照录）：「可用」追加 scrollMode 读——scrollMode ==
 *   ScrollBarMode.LINE 的纵向宿主不算可用，像素级内容拖动不介入。机器
 *   依据三行：①LINE 宿主 scrollPosition 的单位是**行**不是像素
 *   （legacy/decompiled/Master2_v_142/scripts/com/qzone/qui/controls/
 *   scrollClasses/ScrollBase.as:341-353 _scroll 的 LINE 支写
 *   _scrollPositionV、pixel 支写 _scrollRect.y；行重排走 ListBase.
 *   as:473-475 onScrollChange→rebuild 按行换页），像素位移按行写入不是
 *   issue 第 2 条的「内容跟手」（13px 即跳约 81% 的行表可滚动全程）；
 *   ②每个 move 写 scrollPosition 同步触发 SCROLL→宿主 onScrollChange，
 *   ListBase 子类（List）该回调是 removeAll+重建全部行渲染器的**整表
 *   rebuild**（ListBase.as:130-188，起手 removeAll），命中条目在手势中途
 *   被销毁、点击链与 hitTest 全断；③本单批准面只有商店/仓库列表（issue「要做什么」
 *   原文），LINE 列表（ComboBox 下拉件 new List——quickshoot_v_0/scripts/
 *   com/qzone/qui/controls/ComboBox.as:188，健康模式窗小时/分钟两下拉，
 *   HealthView）在批准面外，接入即越权改动。真滚动条读公共字段
 *   scrollMode（ListBase 构造置 LINE、showVScroll 拷进滚动条——
 *   ListBase.hx:82/ScrollBase.hx:130；TileList/Canvas 私储恒 null＝
 *   pixel 缺省形态）；替身读 vScrollBarScrollMode 令牌。排除严格绑定
 *   LINE 相等：null（pixel 缺省形态）/未来新值照常介入，未来新模式的
 *   归属由新 issue 裁决。
 * - 类头 onUp 节登记的 wiring 手部（「DRAGGING 期间不向 TouchGestureModel
 *   喂 move/up」）在 implement 期核实为**机械上不可用**，落地改为喂养照常
 *   （裁决更正，推导全文在 TouchInputRuntime 头注「#324 长按链喂养裁决」
 *   节）：onset 判据 |v| 严格 > tolerancePx 与 TouchGestureModel 的移出容差
 *   同源同值（wiring 两核都注 TouchInput.TOLERANCE_PX），其欧氏度量 ≥ |v|
 *   ——onset 那一 move 必然同时把长按链 PENDING→CANCELLED（无输出；tick 的
 *   到点判定只看 PENDING），「拖动期间不触发长按 Tip」由判据同源于容差
 *   自洽达成。字面冻结反而两条路都坏：PENDING 冻结下 ENTER_FRAME tick 照
 *   跑，500ms 到点在拖动中途补发 SynthOver＝拖动中出 Tip（正是 issue 第 4
 *   条禁止的）；长按已出 Tip 再转拖动的交叠面（类头 onUp 节自己点名的
 *   「该收」面）拿不到移出容差支的 SynthOut＝Tip 卡死不收。
 *   inContentDrag 观察面保留（单测生命周期契约与本节喂养照常下的观察位）。
 */
class TouchListScrollModel {
	// 状态机三态（语义见类头「状态机语义」节）：IDLE 无手势或本手势不可介入；
	// PENDING 按下在可介入宿主内、未超容差；DRAGGING 内容拖动中（粘性直到抬起）
	private static inline var IDLE:Int = 0;
	private static inline var PENDING:Int = 1;
	private static inline var DRAGGING:Int = 2;

	private var tolerancePx:Float;

	private var state:Int;

	// 按下锚（位移全量自这对锚起算，移动不更新——类头「位移从按下点全量
	// 起算」节）
	private var downX:Float;
	private var downY:Float;

	// 点击吞灭武装：仅 DRAGGING 抬起置位，consumeClickSuppression 首查消费
	// 即清；下一次 onDown 清残留（TouchGestureModel 同款「武装不泄漏」纪律）
	private var armed:Bool;

	private var deltas:Array<Float>;

	public function new(tolerancePx:Float) {
		this.tolerancePx = tolerancePx;
		this.state = IDLE;
		this.downX = 0;
		this.downY = 0;
		this.armed = false;
		this.deltas = [];
	}

	/** 命中目标解析：父链上最近的纵向可滚动宿主（null＝不介入）。 */
	public static function findScrollBase(target:DisplayObject):DisplayObject {
		var node:DisplayObject = target;
		while (node != null) {
			if (usableVBar(node) != null) {
				return node;
			}
			node = node.parent;
		}
		return null;
	}

	/** 起点落在滚动条自身上（vScrollBar 子树）→ true＝不介入。 */
	public static function isScrollbarHit(target:DisplayObject, scrollBase:DisplayObject):Bool {
		if (target == null || scrollBase == null) {
			return false;
		}
		var bar:DisplayObject = vBar(scrollBase);
		if (bar == null) {
			return false;
		}
		// 子树判定走祖先链回溯：滚动条自身与其子件（滑块/轨道/箭头）的祖先
		// 链必经 bar，内容区叶子的祖先链不经（bar 与内容是宿主下的兄弟分支）
		var node:DisplayObject = target;
		while (node != null) {
			if (node == bar) {
				return true;
			}
			node = node.parent;
		}
		return false;
	}

	/** 内容滚动位置钳制纯公式（出处与坍缩裁决见类头）。 */
	public static function clampContentPosition(pos:Float, delta:Float, maxScrollPosition:Float, pageSize:Float):Float {
		var target:Float = pos + delta;
		// 上界为负（内容不足一屏）时坍缩到 0：无可滚动区间，双向都钳在原点
		var upper:Float = maxScrollPosition - pageSize;
		if (upper < 0) {
			upper = 0;
		}
		if (target < 0) {
			target = 0;
		}
		if (target > upper) {
			target = upper;
		}
		return target;
	}

	// —— 宿主解析双通道（类头 implement 增补节的落地）——

	// 宿主的纵向滚动条本体（不判可用）：真 ScrollBase 走公共字段 vScrollBar；
	// 替身宿主走 ClipProps 令牌。先类型后令牌，两通道不交叠。
	private static function vBar(node:DisplayObject):DisplayObject {
		if (Std.isOfType(node, ScrollBase)) {
			return cast(node, ScrollBase).vScrollBar;
		}
		if (ClipProps.has(node, "vScrollBar")) {
			return cast ClipProps.get(node, "vScrollBar");
		}
		return null;
	}

	// 宿主的纵向滚动条**可用**才非 null（issue 第 1 条「可见且可用」双读 +
	// LINE 排除闸，类头「implement 增补」LINE 节）：真滚动条读 openfl
	// visible + qui enabled + scrollMode；替身读可见/可用两令牌 +
	// vScrollBarScrollMode 令牌（缺令牌＝pixel 缺省语义）。
	// 排除严格绑定 LINE 相等：null/"pixel"/未来新值照常介入——真
	// ScrollBase 的机器面是 vScrollMode 私储恒 null 照拷进 scrollMode
	// （ScrollBase.hx:130；TileList/Canvas 不写它，ScrollBar 构造默认
	// "pixel" ScrollBar.hx:50），LINE 是唯一行单位模式（ScrollBarMode 两值）
	private static function usableVBar(node:DisplayObject):DisplayObject {
		if (Std.isOfType(node, ScrollBase)) {
			var bar = cast(node, ScrollBase).vScrollBar;
			if (bar != null && bar.visible && bar.enabled && bar.scrollMode != ScrollBarMode.LINE) {
				return bar;
			}
			return null;
		}
		if (ClipProps.has(node, "vScrollBar")) {
			if (As3.truthy(ClipProps.get(node, "vScrollBarVisible")) && As3.truthy(ClipProps.get(node, "vScrollBarEnabled"))) {
				if (ClipProps.get(node, "vScrollBarScrollMode") == ScrollBarMode.LINE) {
					return null;
				}
				return cast ClipProps.get(node, "vScrollBar");
			}
		}
		return null;
	}

	/** 触摸按下（target＝命中链上实际子目标，模型自解析宿主）。 */
	public function onDown(x:Float, y:Float, target:Dynamic):Void {
		// 残留武装先清（严格绑定「本次抬起配对的下一次点击」，类头契约——
		// 与宿主可否介入无关，无条件先清）
		this.armed = false;
		// 非显示目标（wiring 拦截链上的非常规 target）视同无宿主，防御位
		var node:DisplayObject = Std.isOfType(target, DisplayObject) ? (cast target : DisplayObject) : null;
		var host:DisplayObject = findScrollBase(node);
		if (host == null || isScrollbarHit(node, host)) {
			// 本手势全程不介入：IDLE 下后续输入静默、不吞点击（类头契约）
			this.state = IDLE;
			return;
		}
		this.downX = x;
		this.downY = y;
		this.state = PENDING;
	}

	/** 触点移动。 */
	public function onMove(x:Float, y:Float):Void {
		if (this.state == IDLE) {
			return;
		}
		var dx:Float = x - this.downX;
		var dy:Float = y - this.downY;
		if (this.state == PENDING) {
			// onset 判据：纵向位移严格超容差且纵向主导（|v| >= |h|，45° 对角
			// 算纵向主导——类头裁决）。不满足即返回：横向主导不取消手势（斜向
			// 拖动起手随后转纵向要无缝接上）、容差内不动作
			var av:Float = Math.abs(dy);
			var ah:Float = Math.abs(dx);
			if (!(av > this.tolerancePx && av >= ah)) {
				return;
			}
			this.state = DRAGGING;
		}
		// DRAGGING 粘性：移回容差内不脱手，每个 move 一条增量＝距按下点纵向
		// 位移全量取负（容差不抵扣、位移 0 也产条目——类头「位移从按下点全量
		// 起算」节，wiring 逐条折叠进按下起始位置，同值写自幂等）
		this.deltas.push(-dy);
	}

	/** 抬起。 */
	public function onUp():Void {
		if (this.state == DRAGGING) {
			// 进入过内容拖动的手势：武装吞灭配对 CLICK 一次（issue 第 3 条）
			this.armed = true;
		}
		// PENDING 抬起无输出、点击照常（类头契约）；IDLE 抬起静默
		this.state = IDLE;
	}

	/** CLICK 到达时 wiring 调用：true＝吞掉这次点击（一次性，消费后解除）。 */
	public function consumeClickSuppression():Bool {
		if (this.armed != true) {
			return false;
		}
		this.armed = false;
		return true;
	}

	/** 拖动中观察面（生产无消费者：wiring 落地为长按链**喂养照常**，「拖动
	 * 期间不触发长按 Tip」由 onset 判据同源于容差自洽达成——推导全文在
	 * TouchInputRuntime 头注「#324 长按链喂养裁决」节，类头「implement 增补」
	 * 节同记；本面保留为单测生命周期契约与未来观察位）。 */
	public function inContentDrag():Bool {
		return this.state == DRAGGING;
	}

	/** 取走自上次调用以来累积的滚动增量序列（拷贝语义）。 */
	public function drainDeltas():Array<Float> {
		var delivered:Array<Float> = this.deltas;
		this.deltas = [];
		return delivered;
	}
}
