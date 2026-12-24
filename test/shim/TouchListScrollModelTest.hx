package shim;

import com.qzone.qui.controls.scrollClasses.ScrollBar;
import com.qzone.qui.controls.scrollClasses.ScrollBarMode;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import utest.Assert;

/**
 * shim.TouchListScrollModel（issue #324：商店/仓库触屏「按住内容区直接
 * 拖动滚动」的纯判定核）的纯逻辑契约。write-tests 阶段，对 throw stub
 * 失败。
 *
 * 被测是谁：触屏按住列表内容区拖动直接滚动的判定状态机——原版 qui 列表
 * 滚动只响应滚动条拖拽与滚轮（// legacy/decompiled/Master2_v_142/scripts/
 * com/qzone/qui/controls/scrollClasses/ScrollBase.as:144-158 _MOUSE_WHEEL
 * 写 thumbPosition），触屏没有滚轮、按住内容区拖动没有反应（issue #324
 * 所有者 2026-12-23 现状节）。行为需求以 issue #324 正文（所有者直接
 * 提出即批准依据）为准，出处逐条标 // issue #324。spec 沉默的边角语义
 * 按 write-tests 惯例作裁决登记，测试注释逐条标「裁决登记」。
 *
 * 替身树基建：宿主解析（findScrollBase/isScrollbarHit）的实现选型（类型
 * 判断/属性读法）是 implement 自决面（模型类头登记），测试喂**合成替身
 * 显示对象树**：标准 Sprite 父子结构 + ClipProps 侧表的 vScrollBar 令牌
 * （ClipProps 是 shim 侧的既定动态属性通道，handbook/lessons「素材剪辑
 * 动态属性」条——测试与生产同一通道才有语义等价）。替身树上的容器不
 * 用真 TileList/Canvas：ScrollBase 构造链在 eval 上因 null 算术不可建
 * （2026-12-23 eval 探针 Probe3/Probe4 实证——反编译原文构造器
 * `new Rectangle(0,0,this._width - this._scrollW - ...)` 对未初始化
 * Int 字段做算术，eval 读 null 抛 Invalid operation），替身树恰是
 * 「宿主解析通道对类型不可知」的契约钉法。
 *
 * 时钟纪律：本模型无时间面（模型类头裁决登记三证——拖动判定空间化、
 * Tip 抑制靠 wiring 手部冻结、时长归 TouchGestureModel），测试无合成
 * 时钟可喂。tolerancePx 构造注入，测试一律喂注入值驱边界、不钉注册值
 * （注册值 issue 原文「沿用 TOLERANCE_PX = 12」归 implement 在
 * TouchInput 头注登记）。
 *
 * 归 implement 不进单测的面：事件拦截/命中测试取 target、
 * vScrollBar.scrollPosition 的实际写入与起始位置折叠、吞 CLICK 的派发面
 * （stopImmediatePropagation）、android 目标闸、wiring 的「拖动中冻结
 * TouchGestureModel 喂养」手部——全在 TouchInputRuntime 接线 + 接线级
 * 测试（test/shim/TouchListScrollWiringTest.hx）+ CI 场景/真机验收。
 */
class TouchListScrollModelTest {
	public function new() {}

	// 注入容差（注册值自决归 implement，本测试不钉数值本身——12 是 issue
	// 原文的注册值出处，注入用它只是让位移量好算）
	private static inline var TOL:Float = 12;

	// —— 替身树基建（出处与选型见类头注「替身树基建」节）——

	// 滚动宿主令牌：Sprite 容器 + ClipProps 侧表挂 vScrollBar 替身。
	// barVisible/barEnabled 即替身滚动条的两属性读数（可见且可用＝真
	// 滚动条 visible/enabled 双读——ScrollBar.contentChange 按
	// maxScrollPosition<=pageSize 反写 enabled，内容不足一屏即禁用整控，
	// ScrollBar.hx:115-122）
	private static function makeHost(parent:Sprite, barVisible:Bool, barEnabled:Bool):Sprite {
		var host = new Sprite();
		var bar = new Sprite();
		ClipProps.set(host, "vScrollBar", bar);
		ClipProps.set(host, "vScrollBarVisible", barVisible);
		ClipProps.set(host, "vScrollBarEnabled", barEnabled);
		if (parent != null) {
			parent.addChild(host);
		}
		return host;
	}

	// 无滚动条替身的普通容器（嵌套内层：TileList 全尺寸撑满不出滚动条
	// 的形态——PlantsPage.hx:319/:553/:585 的机器面）
	private static function makePlain(parent:Sprite):Sprite {
		var node = new Sprite();
		if (parent != null) {
			parent.addChild(node);
		}
		return node;
	}

	// 在宿主内部挂一片内容叶（命中目标）——返回叶子
	private static function makeLeaf(host:Sprite):Sprite {
		var leaf = new Sprite();
		host.addChild(leaf);
		return leaf;
	}

	// 取宿主的滚动条替身（isScrollbarHit 的子树目标构造用）
	private static function barOf(host:Sprite):Sprite {
		return cast ClipProps.get(host, "vScrollBar");
	}

	// —— 静态纯函数：findScrollBase ——

	// 命中链上最近的可见且可用纵向滚动宿主被找到（issue #324 第 1 条
	// 原文「从按下点沿父链找最近的、纵向滚动条可见且可用的 ScrollBase」）：
	// 叶→宿主直挂链上解析到宿主本体
	public function test_find_scroll_base_finds_nearest_usable_host() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		Assert.isTrue(host == TouchListScrollModel.findScrollBase(leaf), "叶子沿父链解析到最近的可用宿主");
		Assert.isTrue(host == TouchListScrollModel.findScrollBase(host), "命中宿主本体同样解析到自身");
	}

	// 找不到可用宿主回 null＝本层不介入（issue #324 第 1 条原文「找不到
	// 就不介入」——起点不在滚动列表内：农场场景拖动平移不受影响、普通
	// 点击照常）
	public function test_find_scroll_base_null_when_no_host_in_chain() {
		var plain = makePlain(null);
		var leaf = makeLeaf(plain);
		Assert.isNull(TouchListScrollModel.findScrollBase(leaf), "父链无宿主 → null（农场场景平移不受影响的面）");
		Assert.isNull(TouchListScrollModel.findScrollBase(null), "null 目标 → null（防御位）");
	}

	// 嵌套解析（issue #324 第 1 条第 2 款原文「嵌套时如果内层没有可用
	// 滚动条，继续往外找」——仓库花束页 Canvas 套 TileList，
	// src/module/warehouse/house/widgets/PlantsPage.hx:319/:553/:585：
	// TileList 全尺寸撑满内容高度自身不出滚动条，滚动条长在外层 Canvas
	// 上）：内层无滚动条替身 → 跳过解析到外层宿主
	public function test_find_scroll_base_nested_skips_inner_without_bar() {
		var outer = makeHost(null, true, true);
		var inner = makePlain(outer); // 内层容器无 vScrollBar 令牌
		var leaf = makeLeaf(inner);
		Assert.isTrue(outer == TouchListScrollModel.findScrollBase(leaf), "内层无滚动条 → 继续往外解析到外层宿主（嵌套条款）");
	}

	// 「可用」的双读钉（issue #324 第 1 条原文「纵向滚动条可见且可用」）：
	// 不可见/被禁用/无滚动条三种形态都不可介入——enabled 的机器出处：
	// ScrollBar.contentChange 按 maxScrollPosition<=pageSize 反写 enabled
	// （ScrollBar.hx:115-122，内容不足一屏即禁用整控——此时列表没有可
	// 滚动区间，拖动介入只会空甩）
	public function test_find_scroll_base_requires_visible_and_enabled_bar() {
		var invisible = makeHost(null, false, true);
		var leafA = makeLeaf(invisible);
		Assert.isNull(TouchListScrollModel.findScrollBase(leafA), "滚动条不可见 → 不介入");

		var disabled = makeHost(null, true, false);
		var leafB = makeLeaf(disabled);
		Assert.isNull(TouchListScrollModel.findScrollBase(leafB), "滚动条被禁用（内容不足一屏）→ 不介入");

		// 嵌套形态下内层不可用时外层可用 → 越过内层（双读同样参与
		// 「可用」判定——嵌套条款与可用判定的复合面）
		var outer = makeHost(null, true, true);
		var innerDisabled = makeHost(outer, true, false);
		var leafC = makeLeaf(innerDisabled);
		Assert.isTrue(outer == TouchListScrollModel.findScrollBase(leafC), "内层滚动条被禁用 → 越过解析到外层可用宿主");
	}

	// 就近原则：嵌套两层都可用时解析到**最近的**内层（issue #324 第 1
	// 条原文「最近的」——外层让位）
	public function test_find_scroll_base_nearest_wins_when_both_usable() {
		var outer = makeHost(null, true, true);
		var inner = makeHost(outer, true, true);
		var leaf = makeLeaf(inner);
		Assert.isTrue(inner == TouchListScrollModel.findScrollBase(leaf), "两层都可用 → 最近内层优先");
	}

	// 内容拖动的 LINE 模式三闸（write-tests 登记裁决，review-impl #324
	// 2026-12-24 驳回点收口——机器依据三行：①LINE 宿主 scrollPosition 的
	// 单位是**行**不是像素（// legacy/decompiled/Master2_v_142/scripts/com/
	// qzone/qui/controls/scrollClasses/ScrollBase.as:345-353 _scroll 的
	// LINE 支写 _scrollPositionV、pixel 支写 _scrollRect.y；行重排走
	// ListBase.as:478-481 onScrollChange→rebuild 按行换页），像素位移按行
	// 写入不是「内容跟手」（issue 第 2 条）；②每个 move 写 scrollPosition
	// 同步触发 contentChange→scrollChange→SCROLL→宿主 onScrollChange——
	// LINE 宿主（ListBase 子类）该回调是**整表重建**（removeAll+重建全部
	// 行渲染器，ListBase.as:145-203），命中条目在手势中途被销毁，点击链与
	// hitTest 全断；③本单批准面只有商店/仓库列表（issue 正文「要做什么」
	// 原文），LINE 列表（ComboBox 下拉件 new List，ComboBox.hx:225——健康
	// 模式窗小时/分钟两下拉，HealthView.hx:199-205）在批准面外，接入即
	// 越权改动。故像素级内容拖动严格三闸：vScrollBar 在场且 visible 且
	// enabled **且 scrollMode != ScrollBarMode.LINE**。替身令牌通道同义
	//（vScrollBarScrollMode 令牌——令牌宿主只在单测出现，行宿主无像素单位
	// 面可钉）。本表即钳制表同形的分流枚举：LINE → null（不介入），
	// pixel/null/未来新值 → 照常（为真 ScrollBar 读数三态——vScrollMode
	// 私储 null 照拷进 scrollMode 的机器面 ScrollBase.hx:130、构造默认
	// "pixel" ScrollBar.hx:50）
	public function test_find_scroll_base_line_mode_exclusion_table() {
		var cases:Array<{mode:Dynamic, found:Bool, why:String}> = [
			{mode: ScrollBarMode.LINE, found: false, why: "LINE 模式 → 不介入（行单位表——像素位移按行写不是内容跟手+rebuild 风暴+批准面外，裁决登记）"},
			{mode: ScrollBarMode.PIXEL, found: true, why: "pixel 模式 → 照常介入（商店/仓库 TileList/Canvas 的机器面——vScrollMode 从未赋值走 ScrollBar 构造默认）"},
			{mode: null, found: true, why: "scrollMode 为 null → 照常介入（真 ScrollBase 的机器面：vScrollMode 私储恒 null 照拷进 vScrollBar.scrollMode（ScrollBase.hx:130），pixel 语义的缺省形态）"},
			{mode: "future", found: true, why: "未知新值 → 照常介入（LINE 严格相等排除——排除的是「按行」模式不是「非 pixel」集合，未来新模式出现时该归属由新 issue 裁决）"}
		];
		for (c in cases) {
			var host = makeHost(null, true, true);
			ClipProps.set(host, "vScrollBarScrollMode", c.mode);
			var leaf = makeLeaf(host);
			if (c.found) {
				Assert.isTrue(host == TouchListScrollModel.findScrollBase(leaf), c.why);
			} else {
				Assert.isNull(TouchListScrollModel.findScrollBase(leaf), c.why);
			}
		}
	}

	// LINE 排除的手势面（裁决登记的机器回声）：替身宿主持 LINE 令牌时大位
	// 移纵向拖动手势全程不介入（无增量、不进拖动、不吞点击）——「走原有
	// 滑块拖动」与列表外手势同形
	public function test_line_mode_host_gesture_is_fully_inert() {
		var host = makeHost(null, true, true);
		ClipProps.set(host, "vScrollBarScrollMode", ScrollBarMode.LINE);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 40); // 大位移纵向
		model.onMove(100, 10);
		Assert.same([], model.drainDeltas(), "LINE 宿主内大位移拖动无增量产出（裁决登记——走原有滑块拖动）");
		Assert.isFalse(model.inContentDrag(), "LINE 宿主内不进入内容拖动");
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "LINE 宿主内手势不吞点击");
	}

	// —— 静态纯函数：isScrollbarHit ——

	// 起点落在滚动条自身（滑块/轨道/箭头——vScrollBar 的子树）上时 true
	// ＝不介入、走原有滑块拖动（issue #324 第 1 条第 3 款原文「起点落在
	// 滚动条自身上时不介入，走原有滑块拖动」）
	public function test_is_scrollbar_hit_detects_bar_subtree() {
		var host = makeHost(null, true, true);
		var bar = barOf(host);
		host.addChild(bar); // 滚动条替身入宿主子树（生产形态：ScrollBase.showVScroll 的 super.addChild）
		var thumb = new Sprite();
		bar.addChild(thumb); // 滑块是滚动条子件（ScrollBar.setSkin 的 addChild(thumb)，ScrollBar.hx:109-110）
		Assert.isTrue(TouchListScrollModel.isScrollbarHit(bar, host), "命中滚动条本体 → true");
		Assert.isTrue(TouchListScrollModel.isScrollbarHit(thumb, host), "命中滑块（滚动条子件）→ true");
		var contentLeaf = makeLeaf(host);
		Assert.isFalse(TouchListScrollModel.isScrollbarHit(contentLeaf, host), "命中内容区 → false（不拦截，内容拖动可介入）");
		Assert.isFalse(TouchListScrollModel.isScrollbarHit(null, host), "null 目标 → false（防御位）");
	}

	// —— 静态纯公式：clampContentPosition ——

	// 钳制表（出处 // issue #324 第 2 条第 3 款原文「该 setter 只在下界
	// 钳零，上界由 shim 钳到 maxScrollPosition - pageSize」——下界 0 与
	// ScrollBar.hx:345-361 scrollChange 负值钳零对齐；上界坍缩裁决见
	// 模型类头）：折叠后目标位置钳到 [0, maxScrollPosition - pageSize]，
	// 上界为负时坍缩到 0
	public function test_clamp_content_position_table() {
		var cases:Array<{pos:Float, delta:Float, max:Float, page:Float, want:Float, why:String}> = [
			{pos: 100, delta: 50, max: 1000, page: 100, want: 150, why: "界内折叠原值"},
			{pos: 100, delta: -30, max: 1000, page: 100, want: 70, why: "界内负增量原值"},
			{pos: 100, delta: -200, max: 1000, page: 100, want: 0, why: "越过下界钳 0（setter 语义对齐）"},
			{pos: 0, delta: -5, max: 1000, page: 100, want: 0, why: "下界上再向下仍 0"},
			{pos: 850, delta: 100, max: 1000, page: 100, want: 900, why: "越过上界钳 max-pageSize=900（issue 原文上界公式）"},
			{pos: 900, delta: 1, max: 1000, page: 100, want: 900, why: "上界上再向上仍 900"},
			{pos: 100, delta: 0, max: 1000, page: 100, want: 100, why: "零增量恒等（自幂等 no-op 写）"},
			{pos: 50, delta: 20, max: 80, page: 100, want: 0, why: "max-pageSize 为负 → 上界坍缩 0（裁决登记：内容不足一屏无可滚动区间）"},
			{pos: 0, delta: 0, max: 100, page: 100, want: 0, why: "max==pageSize 恰一屏 → 恒 0"}
		];
		for (c in cases) {
			Assert.floatEquals(c.want, TouchListScrollModel.clampContentPosition(c.pos, c.delta, c.max, c.page), c.why);
		}
	}

	// —— 手势状态机：点击面（容差内不介入）——

	// 未超容差的轻点：无增量产出、不吞点击（issue #324 验收原文「未超
	// 容差时点击照常」——轻点照样开购买窗的面）
	public function test_tap_within_tolerance_passes_click_unsuppressed() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(105, 108); // 位移远小于容差
		model.onUp();
		Assert.same([], model.drainDeltas(), "容差内轻点无增量产出");
		Assert.isFalse(model.consumeClickSuppression(), "容差内轻点点击照常放行（购买窗照开的面）");
		Assert.isFalse(model.consumeClickSuppression(), "再查仍放行（无武装残留）");
	}

	// 恰在容差边界的移动不触发（严格 > 的实现化，TouchGestureModel 同款
	// 先例——「容差」读作允许量）：纵向位移恰等于容差时手势仍在 PENDING，
	// 抬起后点击放行
	public function test_exactly_at_tolerance_does_not_drag() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 100 + TOL); // 纵向位移恰 = 容差
		Assert.same([], model.drainDeltas(), "恰等于容差不触发（严格 > 裁决）");
		Assert.isFalse(model.inContentDrag(), "未进入拖动");
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "恰容差手势的点击照常放行");
	}

	// —— 手势状态机：纵向拖动 ——

	// 纵向拖动 onset（issue #324 第 2 条原文「手指按住内容区，垂直位移
	// 超过容差后进入内容拖动状态，内容跟随手指移动；手指上移则内容上
	// 移」）：手指上移 13px（>12 容差）→ 进入拖动，第一条增量＝从容差
	// 起点全量起算的纵向位移取负＝+13（裁决登记：不抵扣容差，模型类头
	// 「一次性跳变量是容差量级」节）；inContentDrag 转 true
	public function test_vertical_drag_onset_first_delta_is_full_displacement() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 87); // 手指上移 13px（v=-13，|v|>12 且 |v|>=|h|）
		var deltas = model.drainDeltas();
		Assert.equals(1, deltas.length, "进入拖动的第一动恰产一条增量");
		Assert.floatEquals(13, deltas[0], "第一条增量＝纵向位移全量取负＝+13（手指上移 → 内容上移，issue 原文；容差不抵扣裁决登记）");
		Assert.isTrue(model.inContentDrag(), "进入拖动后观察面 true");
	}

	// 拖动中后续 move 增量＝距按下点纵向位移全量取负（不是逐动差分——
	// wiring 折叠进按下起始位置的形态天然免疫 scrollPosition 窄化回读，
	// 模型类头「为什么折叠是 wiring 的手」节）：方向反转符号自然翻转，
	// 序列忠实反映全量位移流
	public function test_drag_deltas_are_total_displacement_stream() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 87); // onset: v=-13 → +13
		model.drainDeltas();
		model.onMove(100, 80); // v=-20 → +20
		model.onMove(100, 90); // v=-10 → +10（方向反转：手指回移，增量变小变号趋势——值仍是从按下点量的全量）
		model.onMove(100, 105); // v=+5 → -5（手指移过按下点向下 → 内容回滚增量为负）
		var deltas = model.drainDeltas();
		Assert.equals(3, deltas.length, "三动三条增量（队列即 move 流忠实回声）");
		Assert.floatEquals(20, deltas[0], "第二动：v=-20 → +20（全量非差分——差分会是 +7）");
		Assert.floatEquals(10, deltas[1], "第三动：v=-10 → +10（方向反转自然回落——差分会是 -10）");
		Assert.floatEquals(-5, deltas[2], "第四动：v=+5 → -5（手指越过按下点向下 → 内容向下回滚）");
	}

	// 位移为 0 的拖动中 move 也产条目（裁决登记，模型类头「队列即 move
	// 流的忠实回声」——wiring 逐条照写，折叠后同值写是自幂等 no-op）
	public function test_zero_displacement_move_in_drag_produces_entry() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 87); // onset +13
		model.drainDeltas();
		model.onMove(100, 100); // 回到按下点：v=0
		var deltas = model.drainDeltas();
		Assert.equals(1, deltas.length, "回按下点的 move 仍产一条");
		Assert.floatEquals(0, deltas[0], "位移为 0 → 增量 0（内容回到起始位置——粘性跟手的机器面）");
	}

	// 拖动粘性（裁决登记——原生触屏列表同款：滚动一旦开始不因回到
	// 起点/容差内而脱手）：进入拖动后手指移回容差内，手势仍在 DRAGGING，
	// 继续产增量直到抬起
	public function test_drag_is_sticky_once_engaged() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 87); // onset
		model.drainDeltas();
		model.onMove(100, 98); // 移回容差内（v=-2）
		Assert.isTrue(model.inContentDrag(), "移回容差内仍在拖动（粘性）");
		var deltas = model.drainDeltas();
		Assert.equals(1, deltas.length, "粘性拖动继续产增量");
		Assert.floatEquals(2, deltas[0], "v=-2 → +2（容差内位移照样跟手）");
	}

	// 横向移动不触发（issue #324 验收原文「横向移动不触发」）：纯横向
	// 位移无论多大都不进入拖动、无增量产出、点击照常放行；裁决登记：
	// 横向位移不取消手势（可能是斜向拖动的起手——随后转纵向无缝接上）
	public function test_horizontal_movement_never_triggers() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(140, 100); // 纯横向 40px
		Assert.same([], model.drainDeltas(), "纯横向移动无增量产出（issue 验收原文）");
		Assert.isFalse(model.inContentDrag(), "未进入拖动");
		model.onMove(200, 100); // 继续横向
		Assert.same([], model.drainDeltas(), "持续横向仍无产出");
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "横向手势的点击照常放行（裁决登记：横向不吞）");
	}

	// 横后纵无缝衔接（裁决登记：横向位移是斜向拖动的起手，手指随后转
	// 纵向应无缝接上——onset 的位移判定**自按下点量**，不是自转纵向那
	// 一刻量）：先横 20px 再斜到（+20,+13)——v=-13>12 且 |v|>=|h| 不成立
	// （h=-20 更大）→ 不触发；继续到 (+5,-30)：v=-30、|v|>|h| → onset，
	// 第一条增量是**全量** +30（从按下点算，含已走的横向并行段）
	public function test_horizontal_then_vertical_seamless_onset_from_press_point() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(120, 100); // 纯横向 20px：无产出
		model.onMove(120, 87); // h=+20、v=-13：|v|=13>12 但 |h|=20>|v| → 横向主导不触发
		Assert.same([], model.drainDeltas(), "横向主导的斜移不触发");
		model.onMove(105, 70); // h=+5、v=-30：|v|=30>|h|=5 纵向主导 → onset
		var deltas = model.drainDeltas();
		Assert.equals(1, deltas.length, "转纵向后 onset 产第一条");
		Assert.floatEquals(30, deltas[0], "第一条增量＝距按下点全量 +30（不是从转向点起算——裁决登记）");
	}

	// 对角归属表（裁决登记——issue 验收原文「横向移动不触发」只钉横向
	// 不触发，对角/斜向归属 spec 沉默；|v|>=|h| 算纵向主导含 45° 对角）：
	// 表驱动——45° 对角触发、更平的斜向不触发
	public function test_diagonal_dominance_table() {
		var cases:Array<{dx:Float, dy:Float, drag:Bool, why:String}> = [
			{dx: 0, dy: -13, drag: true, why: "纯纵向 13px 触发"},
			{dx: -13, dy: -13, drag: true, why: "45° 对角（|v|==|h|）算纵向主导触发（裁决登记）"},
			{dx: -12, dy: -13, drag: true, why: "略陡于 45°（|v|>|h|）触发"},
			{dx: -14, dy: -13, drag: false, why: "略平于 45°（|h|>|v|）横向主导不触发"},
			{dx: -30, dy: -13, drag: false, why: "明显横向主导不触发"},
			{dx: 0, dy: 13, drag: true, why: "纯纵向下拉 13px 同样触发（方向无关，判定只看位移量）"}
		];
		for (c in cases) {
			var host = makeHost(null, true, true);
			var leaf = makeLeaf(host);
			var model = new TouchListScrollModel(TOL);
			model.onDown(100, 100, leaf);
			model.onMove(100 + c.dx, 100 + c.dy);
			Assert.equals(c.drag, model.inContentDrag(), c.why);
		}
	}

	// —— 吞灭闸（issue 第 3 条）——

	// 进入过内容拖动的手势抬起吞掉配对 CLICK（issue #324 第 3 条原文
	// 「进入过内容拖动的手势，抬起时吞掉配对的 CLICK，否则松手会误开
	// 购买窗」）：一次性——consumeClickSuppression 首查 true 消费后解除，
	// 第二查 false（复用 TouchGestureModel 一次性吞灭机制的同款纪律）
	public function test_click_swallowed_exactly_once_after_drag() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 80); // onset 并拖动
		model.onMove(100, 60);
		model.drainDeltas();
		model.onUp();
		Assert.isTrue(model.consumeClickSuppression(), "拖动后抬起 → 配对 CLICK 吞掉（issue 第 3 条）");
		Assert.isFalse(model.consumeClickSuppression(), "吞灭是一次性的，第二查已解除");
		Assert.isFalse(model.consumeClickSuppression(), "第三查仍 false（无重复武装）");
	}

	// 吞灭不泄漏进下一次手势（TouchGestureModel 同款裁决先例——武装严格
	// 绑定「本次抬起配对的下一次点击」；抬起落在条目外原生不产生 click
	// 时武装残留，下一次按下必须清账）：拖动后不消费直接开始新手势，
	// 新手势轻点的点击照常放行
	public function test_suppression_does_not_leak_into_next_gesture() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 80);
		model.onUp();
		// 故意不消费（模拟 click 未到达——抬起在条目外原生不产生 click）
		model.onDown(100, 100, leaf); // 下一次按下清残留武装
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "上一次拖动的吞灭不得吞掉本次轻点（裁决登记）");
	}

	// 拖动后抬起无增量产出、inContentDrag 归 false（状态收尾面：DRAGGING
	// → IDLE，之后杂散输入静默）
	public function test_state_settles_after_drag_up() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 80);
		model.drainDeltas();
		model.onUp();
		Assert.isFalse(model.inContentDrag(), "抬起后观察面归 false");
		model.consumeClickSuppression(); // 消费吞灭
		model.onMove(100, 40); // IDLE 下杂散 move
		Assert.same([], model.drainDeltas(), "IDLE 下杂散 move 无产出");
		model.onUp(); // IDLE 下杂散 up
		Assert.isFalse(model.consumeClickSuppression(), "IDLE 下杂散 up 无武装");
	}

	// —— 宿主不可介入的面 ——

	// 起点不在可用宿主内（null 解析）→ 全程不介入（issue #324 第 1 条
	// 原文「找不到就不介入」——农场场景拖动平移不受影响：大位移纵向
	// 拖动也无增量、不吞点击）
	public function test_gesture_outside_scrollable_host_is_fully_inert() {
		var plain = makePlain(null);
		var leaf = makeLeaf(plain);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 40); // 大位移纵向
		model.onMove(100, 10);
		Assert.same([], model.drainDeltas(), "宿主外大位移拖动无增量产出（农场场景平移不受影响的面）");
		Assert.isFalse(model.inContentDrag(), "不进入拖动");
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "不吞点击");
	}

	// null target 全程静默（防御位：wiring 拦截链上可能见到非常规
	// target，模型不炸不介入）
	public function test_null_target_is_inert() {
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, null);
		model.onMove(100, 40);
		Assert.same([], model.drainDeltas(), "null target 无产出");
		Assert.isFalse(model.inContentDrag(), "null target 不进拖动");
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "null target 不吞点击");
	}

	// 起点落在滚动条自身上不介入（issue #324 第 1 条第 3 款原文「起点
	// 落在滚动条自身上时不介入，走原有滑块拖动」）：大位移纵向拖动无
	// 增量、点击照常——滑块拖动语义原样保留
	public function test_press_on_scrollbar_itself_does_not_intervene() {
		var host = makeHost(null, true, true);
		var bar = barOf(host);
		host.addChild(bar);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, bar); // 起点在滚动条本体上
		model.onMove(100, 40);
		Assert.same([], model.drainDeltas(), "滚动条起点大位移无增量产出（走原有滑块拖动）");
		Assert.isFalse(model.inContentDrag(), "不进入拖动");
		model.onUp();
		Assert.isFalse(model.consumeClickSuppression(), "不吞点击");
	}

	// 嵌套场景的手势面（issue 第 1 条第 2 款机器面）：内层无滚动条、
	// 外层可用——起点在内层叶子上照样进入拖动（宿主解析越过内层），
	// 增量产出与吞灭与平铺场景无别
	public function test_nested_host_drags_through_outer_resolution() {
		var outer = makeHost(null, true, true);
		var inner = makePlain(outer);
		var leaf = makeLeaf(inner);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 85);
		var deltas = model.drainDeltas();
		Assert.equals(1, deltas.length, "嵌套场景照样 onset 产增量");
		Assert.floatEquals(15, deltas[0], "v=-15 → +15");
		model.onUp();
		Assert.isTrue(model.consumeClickSuppression(), "嵌套场景拖动后吞点击");
	}

	// —— drainDeltas 拷贝语义 ——

	// drain 返回数组归调用方所有（拷贝语义钉，TouchGestureModel 同款纪律
	// ——实现若图省事返回内部缓冲，后续手势的增量会串进已交付的数组，
	// 消费方的「恰 N 条」对拍全乱）
	public function test_drain_returns_caller_owned_copy() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 87);
		var batch = model.drainDeltas();
		Assert.equals(1, batch.length, "首批恰一条");
		model.onMove(100, 80);
		model.drainDeltas(); // 第二批产生并取走
		Assert.equals(1, batch.length, "已交付的首批数组不得被后续 move 串入（拷贝语义）");
		Assert.same([], model.drainDeltas(), "drain 一次性取空——无存量时回空数组");
	}

	// —— inContentDrag 观察面 ——

	// 观察面全生命周期（wiring 手部判定的契约钉：true 期间 wiring 不向
	// TouchGestureModel 喂 move/up——模型类头「拖动期间不触发长按 Tip」
	// 的机器面）：PENDING false → onset true → 粘性保持 true → 抬起 false
	public function test_in_content_drag_lifecycle() {
		var host = makeHost(null, true, true);
		var leaf = makeLeaf(host);
		var model = new TouchListScrollModel(TOL);
		Assert.isFalse(model.inContentDrag(), "构造即 false");
		model.onDown(100, 100, leaf);
		Assert.isFalse(model.inContentDrag(), "按下未进拖动 false");
		model.onMove(100, 95); // 容差内
		Assert.isFalse(model.inContentDrag(), "容差内移动仍 false");
		model.onMove(100, 87); // onset
		Assert.isTrue(model.inContentDrag(), "onset 后 true");
		model.onMove(100, 99); // 回容差内
		Assert.isTrue(model.inContentDrag(), "粘性保持 true");
		model.onUp();
		Assert.isFalse(model.inContentDrag(), "抬起归 false");
	}

	// 宿主不可介入的手势观察面恒 false（inContentDrag 严格绑定 DRAGGING
	// 态——宿主外的手势物理上不可能进入内容拖动）
	public function test_in_content_drag_never_true_outside_host() {
		var plain = makePlain(null);
		var leaf = makeLeaf(plain);
		var model = new TouchListScrollModel(TOL);
		model.onDown(100, 100, leaf);
		model.onMove(100, 30);
		Assert.isFalse(model.inContentDrag(), "宿主外大位移仍 false");
		model.onUp();
		Assert.isFalse(model.inContentDrag(), "抬起后仍 false");
	}
}
