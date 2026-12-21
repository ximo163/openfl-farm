package shim;

import common.Consts;
import utest.Assert;

/**
 * shim.TouchCursorFeedbackModel（issue #291：触屏工具反馈判定核）的纯逻辑
 * 契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：#231 整层隐藏吞掉原版只由光标承载的两种反馈（选中反馈 + 动作
 * 动画，issue #291 所有者 2026-12-19 真机反馈「点铲子没反应、铲地没动画」）
 * 之后的重建判定核——①动作瞬间显示：非箭头工具光标在到达 stage 的 CLICK 时
 * 于触点显示、播 CursorLayer.stageClick 的 gotoAndPlay(2) 那一段、播完回
 * 隐藏；②工具选中态由工具栏按钮高亮表达（原版工具栏无选中态）。
 *
 * 规则出处：spec/interaction-map.json hover-cursor 条（所有者 2026-12-20
 * 修订，PR #288，approved:true——按表实现）；动作段帧号出处
 * // legacy/decompiled/main3_v_221/scripts/framework/layers/CursorLayer.as:106-121
 * （stageClick gotoAndPlay(2) 在 :120）与各光标剪辑的帧数/帧脚本（如
 * CursorHoe＝farmui_full_v_40 char 398 frameCount=10，swf.xml:53807，
 * scripts/CursorHoe.as frame1=stop()）；工具栏结构出处
 * // legacy/decompiled/main3_v_221/scripts/module/uitools/widgets/ToolBar.as
 * （TOOL_* 下标 :30-56、setCursor 行与高亮归属裁决逐行标在用例内）。spec
 * 沉默的边角按 write-tests 惯例作裁决登记，测试注释逐条标「裁决登记」，
 * 模型类头（implement 原地填实）同文登记。
 *
 * 归 implement 不进单测的面：stage 监听位置（触发 CLICK 必须挂 stage 非捕获
 * 位——点工具栏按钮的 CLICK 被 ToolBar.onToolClick 末尾的 stopPropagation
 * 挡在 stage 之外（ToolBar.hx:332，issue 核实），挂捕获位会连选工具那一下也
 * 闪光）、光标层 visible 的实际拨动与复扫、CursorControl.name 读取与
 * SET_CURSOR 接线（装载时点补喂现值）、工具栏实例发现与下标→按钮实例解析、
 * 高亮视觉样式（实现参数，implement 在 TouchInput 头注登记）、触点定位的
 * lime 合成链实测与补位调用、#if android 目标闸、牧场半边不动（另单）——
 * 全在 src/shim/TouchInput.hx + CI 场景/真机验收。
 *
 * flashTimeoutMs 注册值是 issue 明示的 agent 自决项：本测试只注入合成值驱
 * 边界、不钉注册值（TouchGestureModel 容差同款纪律）；时钟 timerMs 喂合成
 * getTimer 毫秒、cursorFrame 喂合成帧号，不读真实时间不 sleep
 * （BootRetryModel 同款纪律）。
 */
class TouchCursorFeedbackModelTest {
	// 注入用超时上限合成值（毫秒；注册值自决归 implement，本测试不钉）
	private static inline var T_MS:Int = 1000;

	// 另一档注入值，避免把「超时=1000」当常量误钉（契约只看相对语义）
	private static inline var T_MS_WIDE:Int = 2000;

	public function new() {}

	// —— 初始态与空闲防御位 ——

	// spec hover-cursor「触屏上游戏自绘光标常态隐藏」：无 CLICK 就不显示；
	// 高亮初始无光标名喂入 → 无候选。隐藏中杂散 tick（场景里挂着的光标剪辑
	// 停在任意帧）不驱动显示（裁决登记：显示严格由 CLICK 触发，防帧驱动复活）
	public function test_initial_state_is_hidden_with_no_highlight() {
		var model = new TouchCursorFeedbackModel(T_MS);
		Assert.isFalse(model.shouldShowCursorLayer(), "初始未点击不显示");
		Assert.same([], model.highlightButtonIndices(), "初始无光标名喂入 → 无高亮候选");
		model.tick(2, 500);
		Assert.isFalse(model.shouldShowCursorLayer(), "隐藏中 tick 不复活显示（显示严格由 CLICK 触发）");
		model.tick(1, 542);
		Assert.isFalse(model.shouldShowCursorLayer(), "隐藏中回第 1 帧的 tick 也无动作");
	}

	// —— 动作瞬间显示主生命周期（issue 现象 2：铲子铲地的动画）——

	// 铲子全生命周期：选工具那一下不显示（原版点按钮的 CLICK 被 stopPropagation
	// 挡在 stage 外，stageClick 收不到——issue 核实「选工具那一下原版也不播
	// 动作动画」，选中反馈靠按钮高亮）；点地 CLICK → 显示；帧序列 2..10 播放
	// 中保持；绕回第 1 帧被帧脚本 stop() 停住 → 隐藏；之后再点重新显示。
	// 规则 // spec/interaction-map.json hover-cursor（所有者 2026-12-20 修订，
	// PR #288）例外①「动作瞬间显示……播完自动回到隐藏」；帧号
	// // legacy/decompiled/main3_v_221/scripts/framework/layers/CursorLayer.as:106-121
	//（gotoAndPlay(2) 在 :120）＋ farmui_full_v_40 char 398 frameCount=10
	// // legacy/decompiled/farmui_full_v_40/swf.xml:53807、第 1 帧 stop()
	// // legacy/decompiled/farmui_full_v_40/scripts/CursorHoe.as
	public function test_hoe_click_shows_until_clip_parks_back_on_frame_1() {
		var model = new TouchCursorFeedbackModel(T_MS_WIDE);
		model.onCursorChange(Consts.CURSOR_STYLE_HOE);
		Assert.isFalse(model.shouldShowCursorLayer(), "选工具（SET_CURSOR）那一下不显示——原版点按钮的 CLICK 冒不到 stage");
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "铲子光标下点地 → 显示");
		// stageClick 已 gotoAndPlay(2)（wiring/时间轴面）；10 帧剪辑从第 2
		// 帧播起，逐帧心跳观察
		var frame = 2;
		while (frame <= 10) {
			model.tick(frame, 1000 + frame * 42);
			Assert.isTrue(model.shouldShowCursorLayer(), '第 ${frame} 帧动作段播放中保持显示');
			frame++;
		}
		model.tick(1, 1500);
		Assert.isFalse(model.shouldShowCursorLayer(), "绕回第 1 帧被 stop() 停住＝动作段播完 → 隐藏（spec「播完自动回到隐藏」）");
		model.tick(2, 1542);
		Assert.isFalse(model.shouldShowCursorLayer(), "隐藏后杂散帧观察不复活显示（显示严格由 CLICK 触发）");
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 2000);
		Assert.isTrue(model.shouldShowCursorLayer(), "隐藏后再点铲地 → 状态复位干净，重新显示");
	}

	// spec hover-cursor 例外①原文「箭头光标始终隐藏」：当前光标是箭头 → CLICK
	// 不显示。stageClick 对箭头也早退（legacy CursorLayer.as:113-115 的
	// name==CURSOR_STYLE_ARROW return——箭头只有按下/抬起的 gotoAndStop 换帧，
	// 没有动作段）。防御位：显示中来一发箭头 CLICK 也收层（可达路径上
	// SET_CURSOR(ARROW) 已先取消显示，此处钉「接线形态漂移时不残留」）
	public function test_arrow_click_never_shows() {
		var model = new TouchCursorFeedbackModel(T_MS_WIDE);
		model.onCursorChange(Consts.CURSOR_STYLE_ARROW);
		model.onClick(Consts.CURSOR_STYLE_ARROW, false, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "箭头光标 CLICK 不显示");
		model.tick(2, 1042);
		Assert.isFalse(model.shouldShowCursorLayer(), "箭头剪辑按下被 gotoAndStop(2)（stageDown），帧观察不改变结论");
		model.tick(1, 1084);
		Assert.isFalse(model.shouldShowCursorLayer(), "回第 1 帧也仍隐藏");
		var model2 = new TouchCursorFeedbackModel(T_MS_WIDE);
		model2.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		Assert.isTrue(model2.shouldShowCursorLayer(), "前置：铲子显示中");
		model2.onClick(Consts.CURSOR_STYLE_ARROW, false, 1100);
		Assert.isFalse(model2.shouldShowCursorLayer(), "显示中箭头 CLICK → 收层（spec「箭头光标始终隐藏」的防御位）");
	}

	// spec hover-tip 硬要求「长按不能同时触发 CLICK」的机器面：被吞灭的那发
	// CLICK 对光标层不存在（TouchGestureModel 的长按武装在捕获位
	// stopImmediatePropagation 掐死，stageClick 同样收不到）。1) 隐藏中被吞
	// CLICK 不触发显示；2) 显示中被吞 CLICK 不打断进行中的动作段、也**不重置
	// 隐藏计时**（裁决登记：被吞＝整发不存在——不「顺手」收层，长按看地块
	// 详情不该掐掉上一击还在播的水壶动画；连 deadline 都不碰，恰在首发锚的
	// deadline 收层即证：若被吞那发把计时推走，恰点收层的两条断言就翻转红了）
	public function test_suppressed_click_is_invisible_to_the_flash() {
		var model = new TouchCursorFeedbackModel(T_MS_WIDE);
		model.onClick(Consts.CURSOR_STYLE_HOE, true, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "被吞的 CLICK 不触发显示");
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "随后的正常 CLICK 照常显示（deadline 锚首发=1000，+2000 → 3000）");
		model.onClick(Consts.CURSOR_STYLE_HOE, true, 1100); // 显示中来了一发被吞的
		Assert.isTrue(model.shouldShowCursorLayer(), "显示中被吞的 CLICK 不打断进行中的动作段（裁决登记）");
		model.tick(5, 2999);
		Assert.isTrue(model.shouldShowCursorLayer(), "动作段照常播到帧 5 仍显示（恰在原 deadline 前）");
		model.tick(5, 3000);
		Assert.isFalse(model.shouldShowCursorLayer(), "恰在首发锚的 deadline(3000) 收层＝被吞那发没把计时推走（不存在＝连 deadline 都不碰）");
	}

	// 空名/null 光标的 CLICK 不显示且收层：CursorLayer.onSetCursor 对空名/未
	// 注册名回落系统光标并 remove()（legacy CursorLayer.as:161-199），stageClick
	// 对 m_currentCursor==null 早退（:107-109）——层上无剪辑可显示
	public function test_empty_or_null_cursor_click_keeps_layer_hidden() {
		var model = new TouchCursorFeedbackModel(T_MS_WIDE);
		model.onClick(null, false, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "null 光标名（CursorControl 初值）不显示");
		model.onClick("", false, 1100);
		Assert.isFalse(model.shouldShowCursorLayer(), "空名不显示");
		var model2 = new TouchCursorFeedbackModel(T_MS_WIDE);
		model2.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		Assert.isTrue(model2.shouldShowCursorLayer(), "前置：铲子显示中");
		model2.onClick("", false, 1100);
		Assert.isFalse(model2.shouldShowCursorLayer(), "显示中空名 CLICK 收层（无剪辑可显示的防御位）");
	}

	// —— 计时重置与超时上限 ——

	// issue 原文行「动画中再次 CLICK：照原版 stageClick 会从第 2 帧重播；shim
	// 的隐藏计时跟着重置」：重播归时间轴（wiring 面），模型面＝保持显示、
	// deadline 锚到最后一发被接受的 CLICK。注入 T_MS=1000 驱边界
	public function test_click_during_animation_resets_deadline() {
		var model = new TouchCursorFeedbackModel(T_MS);
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		model.tick(5, 1950);
		Assert.isTrue(model.shouldShowCursorLayer(), "距首发 950ms 未到超时，保持显示");
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1950); // 动作中又点了一下
		model.tick(5, 2949);
		Assert.isTrue(model.shouldShowCursorLayer(), "计时重置后：旧 deadline(2000) 已过、新 deadline(2950) 未到 → 仍显示");
		model.tick(5, 2950);
		Assert.isFalse(model.shouldShowCursorLayer(), "到新 deadline → 隐藏（>= 到点即收，BootRetryModel 看门狗同款先例）");
	}

	// 超时上限（issue 自决项：第 1 帧信号因故永不出现时的收口）——帧卡在 >1
	// 永不回 1 → deadline 收层；恰点边界（deadline-1 显示 / 恰 deadline 隐藏）
	public function test_timeout_caps_animation_that_never_returns_to_frame_1() {
		var model = new TouchCursorFeedbackModel(T_MS);
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		model.tick(5, 1500);
		model.tick(5, 1999);
		Assert.isTrue(model.shouldShowCursorLayer(), "deadline(2000) 前一直显示");
		model.tick(5, 2000);
		Assert.isFalse(model.shouldShowCursorLayer(), "恰到 deadline → 隐藏（超时安全网）");
		model.tick(5, 2100);
		Assert.isFalse(model.shouldShowCursorLayer(), "超时收层后不再复活");
	}

	// —— 换光标 ——

	// 换光标＝终止动作显示（裁决登记，不看新旧名是否相同）：SET_CURSOR 无条件
	// 新建剪辑挂层（同名也重挂——src/module/water/WaterPool.hx:756 从
	// _mouseState 重发同名的实证），新剪辑停在第 1 帧，保持显示＝残留在最后
	// 触点，违反 spec「播完自动回到隐藏，不残留在最后触点」
	public function test_cursor_change_cancels_flash_even_with_same_name() {
		var model = new TouchCursorFeedbackModel(T_MS_WIDE);
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "前置：铲子动作段显示中");
		model.onCursorChange(Consts.CURSOR_STYLE_WATER); // 动画中选了水壶
		Assert.isFalse(model.shouldShowCursorLayer(), "换光标即收层");
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "再点又显示");
		model.onCursorChange(Consts.CURSOR_STYLE_HOE);
		Assert.isFalse(model.shouldShowCursorLayer(), "同名 SET_CURSOR 也是新剪辑停第 1 帧——同样收层（WaterPool.hx:756 同名重挂实证）");
	}

	// 无剪辑哨兵 cursorFrame=0：显示中观察到 0（层上无光标剪辑——空名/未注册
	// 名经 onSetCursor 回落系统光标并 remove() 后）→ 收层，没有可显示的东西
	public function test_no_clip_sentinel_hides_flash() {
		var model = new TouchCursorFeedbackModel(T_MS_WIDE);
		model.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		model.tick(0, 1042);
		Assert.isFalse(model.shouldShowCursorLayer(), "cursorFrame=0（无剪辑哨兵）→ 隐藏");
	}

	// —— 光标名 → 工具栏按钮下标（issue 测试要求原文行，含无对应按钮的光标）——

	// 下标＝ToolBar._tools 槽位（// legacy/decompiled/main3_v_221/scripts/
	// module/uitools/widgets/ToolBar.as:30-56），对应关系按 onToolClick 的
	// setCursor 行：HOE :299 / ONEHAND :333 / INSET :294 / WEED :289 /
	// FISHNET :365 / FISHNET_ALL :377 / HAND :327 与 :346（TOOL_HAND 与
	// TOOL_THEFT 同设 CursorHand，addTools 按 myHome 互斥不同时在场）。箭头/
	// 水壶/杀虫剂/钩子/种子/道具/野场的高亮归属是 issue 明示自决项，裁决登记
	// 见各行注释（野场四光标按 FarmStage.as:141-144 注册名入表钉「无」）
	public function test_button_indices_table() {
		var cases:Array<{name:Null<String>, expected:Array<Int>, why:String}> = [
			{name: Consts.CURSOR_STYLE_HOE, expected: [3], why: "铲子→TOOL_HOE（ToolBar.as:299）"},
			{name: Consts.CURSOR_STYLE_HAND, expected: [1, 7], why: "CursorHand→TOOL_HAND(:327)+TOOL_THEFT(:346) 双候选（自己农场收获/好友农场偷摘，myHome 互斥，wiring 取在场者）"},
			{name: Consts.CURSOR_STYLE_ONEHAND, expected: [2], why: "一键摘取→TOOL_ONECLICK（ToolBar.as:333）"},
			{name: Consts.CURSOR_STYLE_INSET, expected: [4], why: "放虫→TOOL_INSECT（ToolBar.as:294）"},
			{name: Consts.CURSOR_STYLE_WEED, expected: [9], why: "放草→TOOL_WEED（ToolBar.as:289）"},
			{name: Consts.CURSOR_STYLE_FISHNET, expected: [11], why: "捞鱼→TOOL_FISHNET（ToolBar.as:365）"},
			{name: Consts.CURSOR_STYLE_FISHNET_ALL, expected: [12], why: "一键捞鱼→TOOL_FISHNET_ALL（ToolBar.as:377）"},
			{name: Consts.CURSOR_STYLE_ARROW, expected: [], why: "箭头＝中性态无高亮（裁决登记：PACK/TOOLBOX/WILD 点完都回箭头 :272/:305/:312/:351，高亮箭头会把「刚点了背包」表达成「选中移动工具」）"},
			{name: Consts.CURSOR_STYLE_WATER, expected: [], why: "水壶从工具箱浮条（ToolBoxBar.as:214-220）或键盘 Q（ToolBar.as:398-399）选，工具栏无对应按钮（裁决登记）"},
			{name: Consts.CURSOR_STYLE_HOOK, expected: [], why: "钩子从工具箱浮条或键盘 W（ToolBar.as:401-402）选，工具栏无对应按钮（裁决登记）"},
			{name: Consts.CURSOR_STYLE_PESTICIDE, expected: [], why: "杀虫剂从工具箱浮条或键盘 E（ToolBar.as:404-405）选，工具栏无对应按钮（裁决登记）"},
			{name: Consts.CURSOR_STYLE_CROPSEED, expected: [], why: "背包种子光标无工具栏按钮（裁决登记）"},
			{name: Consts.CURSOR_STYLE_TOOL, expected: [], why: "道具光标无工具栏按钮（裁决登记）"},
			{name: Consts.CURSOR_WILD_GUN, expected: [], why: "野场光标无农场工具栏按钮"},
			{name: Consts.CURSOR_WILD_TOOL, expected: [], why: "野场光标无农场工具栏按钮"},
			{name: Consts.CURSOR_WILD_ARROW, expected: [], why: "野场光标无农场工具栏按钮"},
			{name: Consts.CURSOR_WILD_HAND, expected: [], why: "野场光标无农场工具栏按钮"},
			{name: null, expected: [], why: "null（CursorControl 初值，CursorControl.hx:30）无高亮"},
			{name: "", expected: [], why: "空名（onSetCursor 回落系统光标）无高亮"}
		];
		for (c in cases) {
			Assert.same(c.expected, TouchCursorFeedbackModel.buttonIndicesForCursor(c.name), c.why);
		}
	}

	// 高亮跟光标名走（wiring 监听 SET_CURSOR 喂 onCursorChange）、显示跟
	// CLICK 走，两路互不拖累：换光标取消动作显示但不取消高亮；返回表是拷贝
	//（bootReport 同款纪律：调用方改动不得串进后续返回）
	public function test_highlight_follows_cursor_changes() {
		var model = new TouchCursorFeedbackModel(T_MS);
		Assert.same([], model.highlightButtonIndices(), "初始（无喂入）无高亮");
		model.onCursorChange(Consts.CURSOR_STYLE_HOE);
		Assert.same([3], model.highlightButtonIndices(), "铲子光标 → 高亮铲子按钮");
		model.onCursorChange(Consts.CURSOR_STYLE_ARROW);
		Assert.same([], model.highlightButtonIndices(), "回箭头 → 无高亮");
		model.onCursorChange(Consts.CURSOR_STYLE_HAND);
		Assert.same([1, 7], model.highlightButtonIndices(), "收获光标 → 收获/偷摘双候选（在场者加高亮归 wiring）");
		var borrowed = model.highlightButtonIndices();
		borrowed.push(99);
		Assert.same([1, 7], model.highlightButtonIndices(), "返回表是拷贝，调用方改动不串进后续返回");
		// 显示与高亮互不拖累：同名重发收了显示，高亮仍在（铲子还是当前工具）
		var model2 = new TouchCursorFeedbackModel(T_MS);
		model2.onClick(Consts.CURSOR_STYLE_HOE, false, 1000);
		model2.onCursorChange(Consts.CURSOR_STYLE_HOE);
		Assert.isFalse(model2.shouldShowCursorLayer(), "同名 SET_CURSOR 取消动作显示");
		Assert.same([3], model2.highlightButtonIndices(), "但高亮不受显示取消影响");
	}

	// —— 补位规则（落点：显示前确认剪辑已在触点，不够由 shim 补一次定位）——

	// 定位规则照译 CursorLayer.setPosition（// legacy/decompiled/main3_v_221/
	// scripts/framework/layers/CursorLayer.as:123-139，翻译侧
	// CursorLayer.hx:116-127）：CROPSEED 按自身宽高居中（:129-132 的
	// x=param1-width*0.5 / y=param2-height*0.5），其余光标原点落位（:136-137）
	public function test_cursor_position_rule() {
		var seedPos = TouchCursorFeedbackModel.cursorPositionAt(Consts.CURSOR_STYLE_CROPSEED, 100, 200, 40, 60);
		Assert.equals(80.0, seedPos.x, "CROPSEED 按 width*0.5 居中");
		Assert.equals(170.0, seedPos.y, "CROPSEED 按 height*0.5 居中");
		var hoePos = TouchCursorFeedbackModel.cursorPositionAt(Consts.CURSOR_STYLE_HOE, 100, 200, 40, 60);
		Assert.equals(100.0, hoePos.x, "其余光标 x 原点落位");
		Assert.equals(200.0, hoePos.y, "其余光标 y 原点落位");
		var nullPos = TouchCursorFeedbackModel.cursorPositionAt(null, 100, 200, 40, 60);
		Assert.equals(100.0, nullPos.x, "null 名不走居中分支（==CROPSEED 判假），防御位");
		Assert.equals(200.0, nullPos.y, "null 名 y 同样原点落位");
	}
}
