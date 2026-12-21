package shim;

import utest.Assert;

/**
 * shim.TouchPastureFeedbackModel（issue #292：牧场触屏工具反馈判定核）的纯
 * 逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：#291 在农场落地所有者 2026-12-20 修订的 hover-cursor 规则后，
 * 牧场仍停在 #231「整层隐藏」——点工具没反馈、动作动画看不见。本单把牧场
 * 接上同一套规则：①动作瞬间显示——非箭头工具光标在到达 stage 的 CLICK 时
 * 于触点显示、播原版点击动作、播完回隐藏；②工具选中态由牧场工具栏按钮
 * 高亮表达。牧场的终止信号不能照抄农场「帧回 1＝播完」：牧场动作由各光标
 * 类自己的 click 覆写承载（不统一），且素材第 1 帧没有 stop() 帧脚本——
 * 判定改为按帧迹分流（issue 原文「终止信号按牧场各光标 click 覆写的实际
 * 行为定，无明确终止的怎么收尾 agent 自决并登记」），模型类头有完整登记。
 *
 * 规则出处：spec/interaction-map.json hover-cursor 条（所有者 2026-12-20
 * 修订，PR #288，approved:true——按表实现）；click 覆写行为出处
 * // legacy/decompiled/Master2_v_142/scripts/mc/view/main/cursor/CursorLayer.as:139-150
 * （stageClick 转发 currentCursor.click()）与各光标类覆写（逐条标在用例内）；
 * 素材帧结构出处 // legacy/decompiled/commonui_v_12/swf.xml（帧数逐条标在
 * 用例内）；工具栏映射出处 // legacy/decompiled/Master2_v_142/scripts/
 * mc/view/farm/ToolBar.as（setCursor 行逐条标在用例内）。spec 沉默的边角
 * 按 write-tests 惯例作裁决登记，测试注释逐条标「裁决登记」，模型类头
 * （implement 原地填实）同文登记。
 *
 * 归 implement 不进单测的面：stage 监听位置（触发 CLICK 必须挂 stage 非捕获
 * 位——牧场工具栏 toolClick 末尾 stopPropagation（ToolBar.as:160），选工具
 * 那一下到不了 stage）、光标层 visible 的实际拨动与复扫、Cursor.name 读取与
 * ViewControl 上 CURSOR/API 两路接线（装载时点补喂现值）、光标实例内层素材
 * 剪辑帧号的观察通道选型、工具栏实例发现与类键→按钮实例解析、高亮样式落地
 * （#291 农场同款 GlowFilter 复用）、触点定位补位、#if android 目标闸——全在
 * src/shim/TouchInput.hx + CI 场景/真机验收。
 *
 * flashTimeoutMs/noSegmentWindowMs 注册值是 issue 明示的 agent 自决项：本测试
 * 只注入合成值驱边界、不钉注册值（TouchGestureModel/TouchCursorFeedbackModel
 * 同款纪律）；时钟 timerMs 喂合成 getTimer 毫秒、cursorFrame 喂合成帧号，
 * 不读真实时间不 sleep。
 */
class TouchPastureFeedbackModelTest {
	// 注入用合成值（毫秒；注册值自决归 implement，本测试不钉）
	private static inline var T_MS:Int = 1000;

	private static inline var T_WIN:Int = 400;

	// 另一档注入值，避免把「超时=1000 / 固定窗=400」当常量误钉（契约只看相对语义）
	private static inline var T_MS_WIDE:Int = 2000;

	private static inline var T_WIN_WIDE:Int = 600;

	public function new() {}

	// —— 初始态与空闲防御位 ——

	// spec hover-cursor「触屏上游戏自绘光标常态隐藏」：无 CLICK 就不显示；
	// 高亮初始无光标名喂入 → 无候选。隐藏中杂散 tick 不驱动显示（裁决登记
	// 同 #291：显示严格由 CLICK 触发，防帧驱动复活——牧场的多帧光标素材
	// 常态循环播放（无 stop() 帧脚本，见下），杂散帧观察比农场更密，这条
	// 防线在牧场更不能松）
	public function test_initial_state_is_hidden_with_no_highlight() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		Assert.isFalse(model.shouldShowCursorLayer(), "初始未点击不显示");
		Assert.same([], model.highlightButtonKeys(), "初始无光标名喂入 → 无高亮候选");
		model.tick(3, 500);
		Assert.isFalse(model.shouldShowCursorLayer(), "隐藏中 tick 不复活显示（显示严格由 CLICK 触发）");
		model.tick(1, 542);
		Assert.isFalse(model.shouldShowCursorLayer(), "隐藏中回第 1 帧的 tick 也无动作");
	}

	// —— 多帧动作段光标的瞬显主生命周期（拍蚊/放蚊/清便一族）——

	// 拍子全生命周期：选工具那一下不显示（牧场 toolClick 末尾 stopPropagation
	// // legacy/decompiled/Master2_v_142/scripts/mc/view/farm/ToolBar.as:160，
	// 选工具的 CLICK 冒不到 stage——与农场同形，选中反馈靠按钮高亮）；点动物
	// CLICK → 显示；CursorFlapper 素材 4 帧（commonui_v_12/swf.xml:12184）
	// 无 stop() 帧脚本、常态循环——click() 的 gotoAndPlay(2)（// legacy/
	// decompiled/Master2_v_142/scripts/mc/view/main/cursor/Cursor_Flapper.as:20-23）
	// 起播后帧序列 2,3,4 播放中保持显示；第一次绕回第 1 帧＝动作段播完一整圈
	//（loop 素材的段界在第 1 帧）→ 隐藏。规则 // spec/interaction-map.json
	// hover-cursor（所有者 2026-12-20 修订，PR #288）例外①「动作瞬间显示……
	// 播完自动回到隐藏」；stageClick 转发链 // legacy/decompiled/Master2_v_142/
	// scripts/mc/view/main/cursor/CursorLayer.as:139-150
	public function test_flapper_click_shows_until_loop_wraps_back_to_frame_1() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onCursorChange("Cursor_Flapper");
		Assert.isFalse(model.shouldShowCursorLayer(), "选工具（CURSOR 事件）那一下不显示——点按钮的 CLICK 被 stopPropagation 挡在 stage 外");
		model.onClick("Cursor_Flapper", false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "拍子光标下点蚊子 → 显示");
		// stageClick 已 gotoAndPlay(2)（wiring/时间轴面）；4 帧剪辑从第 2 帧播起，逐帧心跳观察
		var frame = 2;
		while (frame <= 4) {
			model.tick(frame, 1000 + frame * 42);
			Assert.isTrue(model.shouldShowCursorLayer(), '第 ${frame} 帧动作段播放中保持显示');
			frame++;
		}
		model.tick(1, 1300);
		Assert.isFalse(model.shouldShowCursorLayer(), "帧离开过 1 之后绕回第 1 帧＝动作段播完一整圈 → 隐藏（spec「播完自动回到隐藏」）");
		model.tick(2, 1342);
		Assert.isFalse(model.shouldShowCursorLayer(), "隐藏后杂散帧观察不复活显示");
		model.onClick("Cursor_Flapper", false, 2000);
		Assert.isTrue(model.shouldShowCursorLayer(), "隐藏后再点 → 状态复位干净，重新显示");
	}

	// 「帧从没离开过 1 的回 1」不算播完：固定窗口内 tick(1) 不收层（裁决登记
	// ——与农场模型「帧回 1 即收」的分道点。牧场单帧素材 CursorPesticide
	// frameCount=1（commonui_v_12/swf.xml:7001）/CursorHoe frameCount=1
	//（:8290）的 gotoAndPlay(2) 落不进任何帧，帧恒为 1；若首帧即收，生产/
	// 偷窃两大主工具的瞬显永远不可见）。先证多帧剪辑首 tick 帧为 1（时间轴
	// 尚未前进的竞态观察）也不收，再证它离开 1 之后回 1 才收
	public function test_frame_1_without_leaving_is_not_finished() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onClick("Cursor_Fly", false, 1000);
		model.tick(1, 1042);
		Assert.isTrue(model.shouldShowCursorLayer(), "首 tick 帧仍为 1（帧迹未离 1）→ 不收层——固定窗口内帧号不参与终止");
		model.tick(2, 1084);
		Assert.isTrue(model.shouldShowCursorLayer(), "帧离 1 播放中保持显示");
		model.tick(1, 1126);
		Assert.isFalse(model.shouldShowCursorLayer(), "帧离开过 1 之后回 1 ＝播完 → 隐藏");
	}

	// spec hover-cursor 例外①原文「箭头光标始终隐藏」。牧场箭头名是字符串
	// 字面量 "CursorArrow"（牧场无 Consts 常量族，ToolBar.as:87/… 直接写字面
	// 量）；stageClick 对箭头同样转发 click()，但 CursorArrow 无 click 覆写
	//（基类空钩子 BaseCursor.as:26-29）——箭头本就没有 CLICK 动作段。
	// "Cursor_Wild_Arrow" 并入箭头集（裁决登记：Pasture.as:309 changeCursor
	// 经 API 通道设的光标，materialName "CursorWildArrow" 字面带 Arrow，
	// 是野外场景的导航中性光标——spec 例外只给非箭头工具；arrow 判定按名
	// 不按素材，登记即冻结）。防御位：显示中来一发箭头 CLICK 也收层
	public function test_arrow_click_never_shows() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onCursorChange("CursorArrow");
		model.onClick("CursorArrow", false, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "箭头光标 CLICK 不显示");
		model.tick(2, 1042);
		Assert.isFalse(model.shouldShowCursorLayer(), "箭头素材 2 帧（commonui_v_12/swf.xml:6683）被 down() 播到第 2 帧，帧观察不改变结论");
		model.onClick("Cursor_Wild_Arrow", false, 1100);
		Assert.isFalse(model.shouldShowCursorLayer(), "野外导航箭头 CLICK 不显示（裁决登记并入箭头集）");
		var model2 = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model2.onClick("Cursor_Fly", false, 1000);
		Assert.isTrue(model2.shouldShowCursorLayer(), "前置：放蚊光标显示中");
		model2.onClick("CursorArrow", false, 1100);
		Assert.isFalse(model2.shouldShowCursorLayer(), "显示中箭头 CLICK → 收层（spec「箭头光标始终隐藏」的防御位）");
	}

	// 长按吞灭的那发 CLICK 对光标层不存在（spec hover-tip「长按不能同时触发
	// CLICK」的机器面，TouchGestureModel 的长按武装在捕获位掐死，stageClick
	// 同样收不到；语义与 #291 农场同款逐字对齐）：1) 隐藏中被吞 CLICK 不触发
	// 显示；2) 显示中被吞 CLICK 不打断进行中的动作段、也不重置隐藏计时
	//（裁决登记：被吞＝整发不存在——恰在首发锚的 deadline 收层即证；若被吞
	// 那发把计时推走，恰点收层的两条断言翻转红）
	public function test_suppressed_click_is_invisible_to_the_flash() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onClick("Cursor_Fly", true, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "被吞的 CLICK 不触发显示");
		model.onClick("Cursor_Fly", false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "随后的正常 CLICK 照常显示（deadline 锚首发=1000，+2000 → 3000）");
		model.onClick("Cursor_Fly", true, 1100); // 显示中来了一发被吞的
		Assert.isTrue(model.shouldShowCursorLayer(), "显示中被吞的 CLICK 不打断进行中的动作段（裁决登记）");
		model.tick(5, 2999);
		Assert.isTrue(model.shouldShowCursorLayer(), "动作段照常播到帧 5 仍显示（恰在原 deadline 前）");
		model.tick(5, 3000);
		Assert.isFalse(model.shouldShowCursorLayer(), "恰在首发锚的 deadline(3000) 收层＝被吞那发没把计时推走（不存在＝连 deadline 都不碰）");
	}

	// 空名/null 光标的 CLICK 不显示且收层：setCursorHandler 对空名/未注册名
	// 回 Mouse.show 并 removeChild（// legacy/decompiled/Master2_v_142/scripts/
	// mc/view/main/cursor/CursorLayer.as:35-70），层上无光标实例可显示
	public function test_empty_or_null_cursor_click_keeps_layer_hidden() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onClick(null, false, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "null 光标名（Cursor.name 初值 \"\" 之外的防御形态）不显示");
		model.onClick("", false, 1100);
		Assert.isFalse(model.shouldShowCursorLayer(), "空名不显示");
		var model2 = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model2.onClick("Cursor_Fly", false, 1000);
		Assert.isTrue(model2.shouldShowCursorLayer(), "前置：放蚊光标显示中");
		model2.onClick("", false, 1100);
		Assert.isFalse(model2.shouldShowCursorLayer(), "显示中空名 CLICK 收层（无光标实例可显示的防御位）");
	}

	// —— 计时重置与超时上限 ——

	// #291 issue 原文行「动画中再次 CLICK：照原版 stageClick 会从第 2 帧重播；
	// shim 的隐藏计时跟着重置」在牧场同形：deadline 锚最后一发被接受的 CLICK，
	// 帧迹也随新动作归零（裁决登记：重播从 gotoAndPlay(2) 重新起播，旧帧迹属于
	// 上一段——不归零的话，重点击后第一次回 1 会被旧「已离 1」帧迹误判成播完，
	// 其实新一段才刚开始）。注入 T_MS=1000/T_WIN=400 驱边界
	public function test_click_during_animation_resets_deadline_and_frame_trace() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model.onClick("Cursor_Fly", false, 1000);
		model.tick(3, 1200);
		Assert.isTrue(model.shouldShowCursorLayer(), "帧 3 播放中显示");
		model.onClick("Cursor_Fly", false, 1950); // 动作中又点了一下（重播起帧 2）
		model.tick(2, 2000);
		Assert.isTrue(model.shouldShowCursorLayer(), "计时重置后：旧 deadline(2000) 已到点、新 deadline(2950) 未到 → 仍显示");
		model.tick(3, 2949);
		Assert.isTrue(model.shouldShowCursorLayer(), "新 deadline 前保持显示");
		model.tick(3, 2950);
		Assert.isFalse(model.shouldShowCursorLayer(), "到新 deadline → 隐藏（>= 到点即收，BootRetryModel 看门狗同款先例）");
		var model2 = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model2.onClick("Cursor_Fly", false, 1000);
		model2.tick(3, 1100); // 帧迹：离开过 1
		model2.onClick("Cursor_Fly", false, 1100); // 重播——帧迹归零
		model2.tick(1, 1150);
		Assert.isTrue(model2.shouldShowCursorLayer(), "重点击后第一次回 1 不收层：帧迹已随新动作归零，新一段还没离开过 1（裁决登记）");
		model2.tick(2, 1192);
		model2.tick(1, 1234);
		Assert.isFalse(model2.shouldShowCursorLayer(), "新一段离开 1 再回 1 → 收层");
	}

	// 超时上限（issue 自决项：帧离开过 1 却再回不来——剪辑卡死——的收口）：
	// 帧停在 >1 永不回 1 → deadline 收层；恰点边界（deadline-1 显示 / 恰
	// deadline 隐藏）。超时只在固定窗口外生效：T_WIN=400 先于 deadline=2000
	// 到期，其后帧迹已离 1 的显示由帧回 1 或超时终止
	public function test_timeout_caps_animation_that_never_returns_to_frame_1() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model.onClick("Cursor_ClearBB", false, 1000);
		model.tick(8, 1500);
		model.tick(8, 1999);
		Assert.isTrue(model.shouldShowCursorLayer(), "deadline(2000) 前一直显示（固定窗 1400 已过，帧迹离 1 的显示由帧/超时管）");
		model.tick(8, 2000);
		Assert.isFalse(model.shouldShowCursorLayer(), "恰到 deadline → 隐藏（超时安全网）");
		model.tick(8, 2100);
		Assert.isFalse(model.shouldShowCursorLayer(), "超时收层后不再复活");
	}

	// —— 换光标 ——

	// 换光标＝终止动作显示（裁决登记同 #291，不看新旧名是否相同）：牧场
	// setCursorHandler 对同名也无条件 new 新实例挂层（无名字比较早退，
	// // legacy/decompiled/Master2_v_142/scripts/mc/view/main/cursor/CursorLayer.as:35-70
	// 逐行核过；API 通道 setAPICursorHandler :152-184 同形），新实例停在
	// 首帧，保持显示＝残留在最后触点，违反 spec「播完自动回到隐藏，不残留
	// 在最后触点」
	public function test_cursor_change_cancels_flash_even_with_same_name() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onClick("Cursor_Fly", false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "前置：放蚊动作段显示中");
		model.onCursorChange("Cursor_Flapper"); // 动画中换了拍子
		Assert.isFalse(model.shouldShowCursorLayer(), "换光标即收层");
		model.onClick("Cursor_Fly", false, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "再点又显示");
		model.onCursorChange("Cursor_Fly");
		Assert.isFalse(model.shouldShowCursorLayer(), "同名 CURSOR 也是新实例停首帧——同样收层（setCursorHandler 同名无条件重建）");
	}

	// 无剪辑哨兵 cursorFrame=0：显示中观察到 0（层上无光标实例——空名/未
	// 注册名经 setCursorHandler 回 Mouse.show 并 removeChild 后）→ 收层，
	// 没有可显示的东西。无条件优先：固定窗口内也一样
	public function test_no_clip_sentinel_hides_flash() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onClick("Cursor_Fly", false, 1000);
		model.tick(0, 1042);
		Assert.isFalse(model.shouldShowCursorLayer(), "cursorFrame=0（无剪辑哨兵）→ 隐藏");
		var model2 = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model2.onClick("Cursor_ShouHuoAll", false, 1000); // 固定窗口型光标
		model2.tick(0, 1100);
		Assert.isFalse(model2.shouldShowCursorLayer(), "固定窗口内无剪辑哨兵同样即收（没有可显示的东西，无条件优先）");
	}

	// —— 固定窗口：无动作段光标（帧从未离 1）的终止（issue「无明确终止的
	// 怎么收尾 agent 自决并登记」的登记面）——

	// 一键收获光标：click 是基类空钩子（BaseCursor.as:26-29——Cursor_ShouHuoAll
	// 只覆写 down/up 的 gotoAndStop(3)/(1)，// legacy/decompiled/Master2_v_142/
	// scripts/mc/view/main/cursor/Cursor_ShouHuoAll.as:20-28），素材
	// CursorShouHuoAll 单帧（commonui_v_12/swf.xml:530）——CLICK 时没有任何
	// 帧变化，「播完」无对应物。终止＝固定窗口到期（timerMs >= noSegmentEndMs，
	// 到点即收 >= 判定）；窗口内帧恒 1 的 tick 不收（「帧从没离开过 1 的回 1
	// 不算播完」）。T_WIN=400 驱边界
	public function test_pose_cursor_uses_fixed_window() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model.onCursorChange("Cursor_ShouHuoAll");
		model.onClick("Cursor_ShouHuoAll", false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "一键收获光标下 CLICK → 显示");
		model.tick(1, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "帧恒 1（CLICK 无动作段）窗口内不收——「帧从没离开过 1 的回 1 不算播完」");
		model.tick(1, 1399);
		Assert.isTrue(model.shouldShowCursorLayer(), "固定窗口(1400)前保持显示");
		model.tick(1, 1400);
		Assert.isFalse(model.shouldShowCursorLayer(), "恰固定窗到点 → 隐藏（>= 判定）");
		// 另一档注入值复核相对语义（不误钉 400）
		var model2 = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model2.onClick("Cursor_ShouHuoAll", false, 1000);
		model2.tick(1, 1599);
		Assert.isTrue(model2.shouldShowCursorLayer(), "T_WIN_WIDE=600 注入下窗口(1600)前显示");
		model2.tick(1, 1600);
		Assert.isFalse(model2.shouldShowCursorLayer(), "恰 1600 到点收层");
	}

	// 单帧素材的 play 型光标同归固定窗：生产光标的 click() 是 gotoAndPlay(2)
	//（// legacy/decompiled/Master2_v_142/scripts/mc/view/main/cursor/
	// Cursor_ShengChan.as:20-23），但素材 CursorPesticide 单帧
	//（commonui_v_12/swf.xml:7001，名字与「生产」错位但原文如此）——gotoAndPlay(2)
	// 落不进任何帧，帧恒为 1，行为面上与空钩子同形（issue「逐个读覆写」后
	// 的按帧迹分流正为此设：不问 click 写了什么，问帧迹走了什么）
	public function test_single_frame_material_cursor_uses_fixed_window() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model.onClick("Cursor_ShengChan", false, 1000);
		model.tick(1, 1200);
		Assert.isTrue(model.shouldShowCursorLayer(), "单帧素材：帧恒 1 窗口内不收");
		model.tick(1, 1400);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗到点收层");
		// 偷窃光标素材 CursorHoe 同单帧（commonui_v_12/swf.xml:8290）同形态
		var model2 = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model2.onClick("Cursor_Theft", false, 1000);
		model2.tick(1, 1399);
		Assert.isTrue(model2.shouldShowCursorLayer(), "偷窃光标窗口内显示");
		model2.tick(1, 1400);
		Assert.isFalse(model2.shouldShowCursorLayer(), "固定窗到点收层");
	}

	// 固定窗不续命已播完的动作段（裁决登记）：多帧剪辑帧离开过 1 再回 1 即收，
	// 哪怕固定窗还没到期——「播完」优先于窗口；窗口只兜底「没有段可播」的光标。
	// 反例钉死：若窗口续命，4 帧的 CursorFlapper 播完一圈(~167ms@24fps)后会
	// 多挂到固定窗末，违反 spec「播完自动回到隐藏」
	public function test_finished_segment_hides_even_inside_fixed_window() {
		var model = new TouchPastureFeedbackModel(T_MS_WIDE, T_WIN_WIDE);
		model.onClick("Cursor_Flapper", false, 1000);
		model.tick(2, 1042);
		model.tick(3, 1084);
		model.tick(4, 1126);
		model.tick(1, 1168);
		Assert.isFalse(model.shouldShowCursorLayer(), "播完一整圈回 1 → 即收，不等固定窗(1600)——播完优先于窗口");
	}

	// 完全无动作的非箭头光标同归固定窗（裁决登记）：捐赠光标的 down/up 是空
	// 体重写、click 是基类空钩子（// legacy/decompiled/Master2_v_142/scripts/
	// mc/view/main/cursor/Cursor_Donate.as:20-28 与 BaseCursor.as:26-29），
	// 七夕光标无任何覆写——CLICK 时帧永不变。spec 例外①给的是「非箭头工具
	// 光标」全集（捐赠/七夕不是箭头），闪显即触屏上唯一的点击确认；终止无
	// 对应物 → 固定窗到期收层
	public function test_actionless_non_arrow_cursor_shows_for_fixed_window() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model.onClick("Cursor_Donate", false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "捐赠光标非箭头 → CLICK 显示（spec 例外①全集）");
		model.tick(1, 1399);
		Assert.isTrue(model.shouldShowCursorLayer(), "帧恒 1 窗口内保持");
		model.tick(1, 1400);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗到点收层");
		model.onClick("Cursor_Tanabata", false, 2000);
		Assert.isTrue(model.shouldShowCursorLayer(), "七夕光标同形态显示");
	}

	// 固定窗口内重 CLICK：窗口锚最后一发被接受的 CLICK 重置（与 deadline 同
	// 规则——issue 原文行「动画期间来了新点击……shim 的隐藏计时跟着重置」
	// 对无段光标同形适用）
	public function test_fixed_window_resets_on_reclick() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model.onClick("Cursor_ShouHuoAll", false, 1000);
		model.tick(1, 1300);
		model.onClick("Cursor_ShouHuoAll", false, 1350); // 窗口内又点了一下
		model.tick(1, 1749);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口重置后：旧窗口(1400)已过、新窗口(1750)未到 → 仍显示");
		model.tick(1, 1750);
		Assert.isFalse(model.shouldShowCursorLayer(), "到新窗口到点 → 隐藏");
	}

	// 固定窗口内超时上限不截断（裁决登记）：flashTimeoutMs 只兜「帧离开过 1
	// 却回不来」的病态；无段光标的闪显由固定窗独立终止。注入 T_MS < T_WIN
	// 的病态组合驱边界——若超时不分帧迹先生效，本用例即红
	public function test_timeout_does_not_preempt_fixed_window() {
		var model = new TouchPastureFeedbackModel(300, 400);
		model.onClick("Cursor_ShengChan", false, 1000);
		model.tick(1, 1300);
		Assert.isTrue(model.shouldShowCursorLayer(), "帧从未离 1：deadline(1300) 到点不收——超时只兜离 1 不回的病态");
		model.tick(1, 1400);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗(1400)到点收层");
	}

	// —— 光标名 → 工具栏按钮类键（issue 测试要求原文行「光标名 → 按钮的映射
	// 写成纯函数」）——

	// 类键＝mc/view/farm/toolBar/Tool_* 符号绑定类（牧场工具栏无农场式 TOOL_*
	// 下标表，按钮即类实例，ToolBar.as:335-411 addTool 逐件装配）。对应关系按
	// toolClick 的 setCursor 行（// legacy/decompiled/Master2_v_142/scripts/
	// mc/view/farm/ToolBar.as）：ShengChan :93 / Theft :104 / Fly :120 /
	// Flapper :131 / ClearBB :140 / ShouHuoAll :148。无按钮光标的归属是
	// issue 明示自决项，裁决登记见各行注释
	public function test_button_keys_table() {
		var cases:Array<{name:Null<String>, expected:Array<String>, why:String}> = [
			{name: "Cursor_ShengChan", expected: ["Tool_ShengChan"], why: "生产→Tool_ShengChan（ToolBar.as:93）"},
			{name: "Cursor_Theft", expected: ["Tool_Theft"], why: "偷取→Tool_Theft（ToolBar.as:104）"},
			{name: "Cursor_Fly", expected: ["Tool_Fly"], why: "放蚊→Tool_Fly（ToolBar.as:120）"},
			{name: "Cursor_Flapper", expected: ["Tool_Flapper"], why: "拍蚊→Tool_Flapper（ToolBar.as:131）"},
			{name: "Cursor_ClearBB", expected: ["Tool_ClearBB"], why: "清便→Tool_ClearBB（ToolBar.as:140）"},
			{name: "Cursor_ShouHuoAll", expected: ["Tool_ShouHuoAll"], why: "一键收获→Tool_ShouHuoAll（ToolBar.as:148）"},
			{name: "CursorArrow", expected: [], why: "箭头＝中性态无高亮（裁决登记同 #291：Tool_Pack/Tool_Tools/Tool_Wild/Tool_Arrow 点完都回箭头 ToolBar.as:87/:113/:156，高亮箭头会把「刚点了背包」表达成「选中移动工具」）"},
			{name: "Cursor_ShouHuo", expected: [], why: "CursorClassLib 注册（CursorClassLib.as:11）但业务代码无一处 setCursor 它（src/mc 全树核实），工具栏无对应按钮（裁决登记）"},
			{name: "Cursor_Donate", expected: [], why: "捐赠光标从道具包拖出（ToolsPack.as:108），不在工具栏（裁决登记）"},
			{name: "CursorTool", expected: [], why: "动物/道具参数光标（AnimalManager 经 CURSOR 事件驱动），无工具栏按钮（裁决登记）"},
			{name: "Cursor_Tanabata", expected: [], why: "七夕特殊光标，无工具栏按钮（裁决登记）"},
			{name: "Cursor_Wild_Arrow", expected: [], why: "野外导航 API 光标，无工具栏按钮且并入箭头集（裁决登记）"},
			{name: "Wild_Cursor", expected: [], why: "野外交互 API 光标（WildAnimal 经 McAPI.setCursor 设），无牧场工具栏按钮（裁决登记）"},
			{name: null, expected: [], why: "null 无高亮"},
			{name: "", expected: [], why: "空名（setCursorHandler 回系统光标）无高亮"},
			{name: "Cursor_NoSuchThing", expected: [], why: "表外名回空表不回 null（形态统一，调用方免判）"}
		];
		for (c in cases) {
			Assert.same(c.expected, TouchPastureFeedbackModel.buttonKeysForCursor(c.name), c.why);
		}
	}

	// 高亮跟光标名走（wiring 监听 ViewControl 的 CursorEvent.CURSOR/API 喂
	// onCursorChange）、显示跟 CLICK 走，两路互不拖累：换光标取消动作显示但
	// 不取消高亮；返回表是拷贝（bootReport/#291 同款纪律：调用方改动不得串进
	// 后续返回）
	public function test_highlight_follows_cursor_changes() {
		var model = new TouchPastureFeedbackModel(T_MS, T_WIN);
		Assert.same([], model.highlightButtonKeys(), "初始（无喂入）无高亮");
		model.onCursorChange("Cursor_ShengChan");
		Assert.same(["Tool_ShengChan"], model.highlightButtonKeys(), "生产光标 → 高亮生产按钮");
		model.onCursorChange("CursorArrow");
		Assert.same([], model.highlightButtonKeys(), "回箭头 → 无高亮");
		model.onCursorChange("Cursor_ClearBB");
		Assert.same(["Tool_ClearBB"], model.highlightButtonKeys(), "清便光标 → 高亮清便按钮");
		var borrowed = model.highlightButtonKeys();
		borrowed.push("Tool_Bogus");
		Assert.same(["Tool_ClearBB"], model.highlightButtonKeys(), "返回表是拷贝，调用方改动不串进后续返回");
		// 显示与高亮互不拖累：同名重发收了显示，高亮仍在（清便还是当前工具）
		var model2 = new TouchPastureFeedbackModel(T_MS, T_WIN);
		model2.onCursorChange("Cursor_ClearBB");
		model2.onClick("Cursor_ClearBB", false, 1000);
		model2.tick(5, 1100);
		Assert.isTrue(model2.shouldShowCursorLayer(), "前置：清便动作段显示中");
		model2.onCursorChange("Cursor_ClearBB");
		Assert.isFalse(model2.shouldShowCursorLayer(), "同名 CURSOR 取消动作显示");
		Assert.same(["Tool_ClearBB"], model2.highlightButtonKeys(), "但高亮不受显示取消影响");
	}
}
