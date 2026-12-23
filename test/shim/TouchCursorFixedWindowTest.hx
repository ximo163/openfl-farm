package shim;

import common.Consts;
import utest.Assert;

/**
 * shim.TouchCursorFeedbackModel 的固定显示窗口契约（// issue #321 根因 2：
 * 种子/道具光标即使可见也只显示一帧）。write-tests 阶段，对未实现的分流失败。
 *
 * 被测是谁：#291 的「帧回 1 即收层」对 CURSOR_STYLE_CROPSEED/CURSOR_STYLE_TOOL
 * 失真——这两个光标的**外层 MovieClip 恒 1 帧**（它们是纯代码类 extends
 * MovieClip、无资产时间轴，素材挂在子件里：// legacy/decompiled/main3_v_221/
 * scripts/common/view/cursor/CursorCropSeed.as:21-55 内层是 Utils.getMaterial
 * 取的静态 Sprite、// 同目录 CursorTool.as:34-61 内层是 CursorTool2<id>/
 * CursorTool3<id-1000>/Cursor_FishFood_<id> 素材剪辑），wiring 读外层帧号
 * 恒为 1，于是 CLICK 显示的
 * 下一帧 tick 即收层——种子/化肥光标闪显不可见（issue 所有者 2026-12-23 真机
 * 反馈）。修复：对这两名光标按牧场同款帧迹分流——有动作段播完收（内层素材
 * 确有动作段：Fertilizer_v_7 的 CursorTool2<id> 等十二件 frameCount=10
 * 且 frame1=stop()，// legacy/decompiled/Fertilizer_v_7/swf.xml spriteId 65
 * 等十二件逐个核过、scripts/CursorTool21.as:12-18 帧脚本），无动作段走固定
 * 窗口到期收（时长沿用牧场 600ms，issue 原文）。
 *
 * 本测试只钉两名的行为（issue「适用 CURSOR_STYLE_CROPSEED 和
 * CURSOR_STYLE_TOOL」）；其余光标的行为不在这里钉——既有
 * TouchCursorFeedbackModelTest 的「动作段播完帧回 1 即收层」行为不变
 * （issue 原文；该钉法与「按帧迹分流」或「按光标名分流」两种实现读法都
 * 相容，分流选型是 implement 自决面）。帧号语义：cursorFrame 是动作段承载
 * 剪辑的帧号——CursorTool 的动作段在内层子件（CursorTool.as:18-32 的
 * gotoAndPlay/gotoAndStop 全量转发内层 m_cursor），wiring 须读内层帧号
 * （issue 原文「CursorTool 的动作段在内层子件上，要播完再收，应读内层
 * 帧号」）；读法归 implement，本测试只喂合成帧号。
 *
 * 裁决登记（spec/issue 沉默的边角，逐条标在用例内）：
 * - 帧迹分流的判定规则与牧场 TouchPastureFeedbackModel 同文（issue「时长
 *   沿用牧场的 600ms」——窗口值沿用即规则同源的最简读法）：帧离开过 1 再
 *   回 1＝播完即收（播完优先于固定窗）；帧从未离 1＝无动作段，固定窗到期
 *   收（>= 判定）；超时上限只兜「离开过 1 却回不来」的病态；重 CLICK 计时
 *   与帧迹一并归零。
 * - frame==0（无剪辑/无内层可读的哨兵）在固定窗光标上**不收层不离 1**：
 *   种子光标的内层是静态 Sprite 无时间轴（CursorCropSeed.as:47 的
 *   `as Sprite`——本来就不存在「动作段帧号」可读），若 0 即收则种子闪显
 *   永不成立（正是 issue 根因 2 要修的症状）；换光标/真无剪辑的收层已由
 *   onCursorChange 与「显示严格由 CLICK 触发」的既有防线覆盖。
 *
 * 归 implement 不进单测的面：内层帧号的观察通道（外层恒 1 帧不可读）、
 * fixed<=timeout 注册值保证（注册值 600/2000 倒挂检查归 TouchInput 头注
 * 登记）、光标层 visible 的实际拨动、ENTER_FRAME 心跳接线。
 *
 * 时钟/帧号全喂合成值（BootRetryModel/TouchPastureFeedbackModel 同款纪律）；
 * flashTimeoutMs/noSegmentWindowMs 只注入合成值驱边界、不钉注册值——注册值
 * 推导归 implement 在 TouchInput 头注登记（noSegmentWindowMs 注册值 issue
 * 原文已钉 600ms＝牧场 PASTURE_NO_SEGMENT_WINDOW_MS 同值）。
 */
class TouchCursorFixedWindowTest {
	// 注入用合成值（毫秒；注册值自决归 implement，本测试不钉数值本身）
	private static inline var T_TIMEOUT:Int = 2000;

	private static inline var T_WIN:Int = 600;

	// 另一档注入值（窗口更短），避免把「窗口=600」当常量误钉（契约只看相对语义）
	private static inline var T_TIMEOUT_WIDE:Int = 3000;

	private static inline var T_WIN_WIDE:Int = 450;

	public function new() {}

	// —— 种子光标（CROPSEED）：无动作段 → 固定显示窗口 ——

	// issue #321 根因 2 的核心修复：种子光标外层恒 1 帧（纯代码类无资产
	// 时间轴），帧从未离 1 ≠ 播完——#291 的「帧回 1 即收层」在 CLICK 后第一
	// 次心跳就收层，闪显不可见（所有者真机反馈「点地直接落下通用的种子堆，
	// 不知道种的是什么」——光标从未画出来过）。修复后：点地 CLICK → 显示、
	// 帧号恒 1 保持显示到固定窗终点、到点即收（>= 判定）、再点重新显示。
	// 规则 // issue #321「农场侧给无动作段的光标加固定显示窗口，适用
	// CURSOR_STYLE_CROPSEED 和 CURSOR_STYLE_TOOL，时长沿用牧场的 600ms」
	public function test_cropseed_click_shows_for_fixed_window_when_frame_never_leaves_1() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onCursorChange(Consts.CURSOR_STYLE_CROPSEED);
		Assert.isFalse(model.shouldShowCursorLayer(), "选种子（SET_CURSOR）那一下不显示——与工具光标同款纪律");
		model.onClick(Consts.CURSOR_STYLE_CROPSEED, false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "种子光标下点地 → 显示");
		model.tick(1, 1042);
		Assert.isTrue(model.shouldShowCursorLayer(), "外层帧恒 1 不等于播完——不首帧即收（issue 根因 2 的修复面，#291 旧规则在此处收层）");
		model.tick(1, 1200);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口中段保持显示");
		model.tick(1, 1599);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口终点（1000+600=1600）前一刻仍显示");
		model.tick(1, 1600);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗到点即收（>= 判定，BootRetryModel/牧场同款先例）");
		model.tick(1, 1642);
		Assert.isFalse(model.shouldShowCursorLayer(), "收层后杂散帧观察不复活（显示严格由 CLICK 触发，既有裁决不变）");
		model.onClick(Consts.CURSOR_STYLE_CROPSEED, false, 2000);
		Assert.isTrue(model.shouldShowCursorLayer(), "隐藏后再点地 → 重新显示");
	}

	// 裁决登记：frame==0（无剪辑/无内层可读的哨兵）在固定窗光标上不收层——
	// 种子光标的内层是静态 Sprite 无时间轴（// legacy/decompiled/main3_v_221/
	// scripts/common/view/cursor/CursorCropSeed.as:47 `as Sprite`），本来就不
	// 存在动作段帧号可读；wiring 读不到内层剪辑帧号时喂 0，若 0 即收则种子
	// 闪显被哨兵吞掉（正是根因 2 的另一形态）。0 既不算「播完」也不算「离开
	// 过 1」——中性读数，窗口独立走到期。用宽档注入值驱边界（窗口 450ms）
	public function test_cropseed_frame_zero_is_neutral_inside_fixed_window() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT_WIDE, T_WIN_WIDE);
		model.onClick(Consts.CURSOR_STYLE_CROPSEED, false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "前置：种子光标显示中");
		model.tick(0, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "frame==0 哨兵不收层（裁决登记：种子素材静态无帧号，0 是常态读数不是病态）");
		model.tick(0, 1449);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口终点（1000+450=1450）前一刻仍显示");
		model.tick(0, 1450);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗照常到点即收——0 只豁免帧判，不豁免时间判");
	}

	// —— 道具光标（TOOL）：内层素材有动作段 → 播完再收 ——

	// CursorTool 的动作段在内层子件（// legacy/decompiled/main3_v_221/scripts/
	// common/view/cursor/CursorTool.as:18-32 gotoAndPlay/gotoAndStop 全量转发
	// 内层 m_cursor）；内层素材确有动作段——Fertilizer_v_7 的 CursorTool21 等
	// 十二件 frameCount=10（// legacy/decompiled/Fertilizer_v_7/swf.xml
	// spriteId 65/69/67/75/63/61/59/57/31/28/21/18 逐个核过）且 frame1=stop()
	//（scripts/CursorTool21.as:12-18，十二件同文）。播完（帧离开过 1 再回 1）
	// 优先于固定窗：段在窗口终点前播完 → 即收，不多占窗口余量
	public function test_tool_inner_segment_completion_hides_before_window_end() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onClick(Consts.CURSOR_STYLE_TOOL, false, 1000);
		Assert.isTrue(model.shouldShowCursorLayer(), "前置：化肥光标显示中");
		model.tick(2, 1050);
		Assert.isTrue(model.shouldShowCursorLayer(), "内层动作段第 2 帧起播，显示中");
		model.tick(10, 1200);
		Assert.isTrue(model.shouldShowCursorLayer(), "内层动作段末帧播放中保持显示");
		model.tick(1, 1300);
		Assert.isFalse(model.shouldShowCursorLayer(), "帧绕回第 1 帧被 stop() 停住＝播完 → 即收（1300 < 窗口终点 1600：播完优先于固定窗）");
	}

	// 段长超过固定窗终点时不被窗口截断（「要播完再收」，issue 原文）：帧离开
	// 过 1 即脱离固定窗管辖，播完才收——CursorTool2<id> 十帧 @24fps≈417ms 虽短于
	// 600ms 窗口，规则本身不依赖段长与窗长的相对关系（素材可能换源，契约只钉
	// 分流不钉时长配比）
	public function test_tool_segment_outlasts_fixed_window_until_played_out() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onClick(Consts.CURSOR_STYLE_TOOL, false, 1000);
		model.tick(2, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "动作段起播");
		model.tick(5, 1599);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口终点前段未播完，显示中");
		model.tick(7, 1700);
		Assert.isTrue(model.shouldShowCursorLayer(), "已过窗口终点（1600）但帧离开过 1——固定窗不截断动作段（issue「要播完再收」）");
		model.tick(1, 1720);
		Assert.isFalse(model.shouldShowCursorLayer(), "段播完绕回第 1 帧 → 收层");
	}

	// 道具光标也可能挂上无动作段的内层（单帧素材/取件失败等）：帧从未离 1 →
	// 回落固定窗到期收，与种子光标同规则（issue「适用 CURSOR_STYLE_CROPSEED
	// 和 CURSOR_STYLE_TOOL」——两名同规则，不细分素材命运）
	public function test_tool_without_segment_uses_fixed_window() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onClick(Consts.CURSOR_STYLE_TOOL, false, 1000);
		model.tick(1, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "帧恒 1 不首帧即收（与种子同规则）");
		model.tick(1, 1599);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口终点前一刻仍显示");
		model.tick(1, 1600);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗到点即收");
	}

	// —— 超时安全网与重点击重置（固定窗族内的边界）——

	// 超时只兜「帧离开过 1 却再回不来」的病态（剪辑卡死）：固定窗内超时不参与
	//（否则单帧/无段素材的闪显会被倒挂截断——注册值 timeout>window 下此面
	// 不可达，规则本身按牧场同文登记）；帧离开过 1 后卡住 → deadline 到点即收
	public function test_tool_timeout_only_caps_segment_that_never_returns() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onClick(Consts.CURSOR_STYLE_TOOL, false, 1000);
		model.tick(3, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "段起播后卡在第 3 帧");
		model.tick(3, 1600);
		Assert.isTrue(model.shouldShowCursorLayer(), "窗口终点不受理——帧离开过 1，归超时管辖不归窗口");
		model.tick(3, 2999);
		Assert.isTrue(model.shouldShowCursorLayer(), "deadline（1000+2000=3000）前一刻仍显示");
		model.tick(3, 3000);
		Assert.isFalse(model.shouldShowCursorLayer(), "超时到点即收（安全网，既有裁决形态不变）");
	}

	// issue #291 原文行「动画期间来了新点击……隐藏计时跟着重置」在固定窗族内
	// 的完整形态：重 CLICK 把 deadline 与窗口终点一并锚到新点击，**帧迹也归零**
	//（新动作从 gotoAndPlay(2) 重新起播，旧帧迹属于上一段——牧场同文规则）。
	// 归零的机器面证明：重置后观察到帧 1 不算「播完」（trace 已清，不是「离开
	// 过 1 再回 1」），窗口从新锚点重新计
	public function test_tool_reclick_resets_window_deadline_and_frame_trace() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onClick(Consts.CURSOR_STYLE_TOOL, false, 1000);
		model.tick(2, 1100);
		Assert.isTrue(model.shouldShowCursorLayer(), "第一段动作播放中");
		model.onClick(Consts.CURSOR_STYLE_TOOL, false, 1150); // 段中再点（重播）
		model.tick(1, 1200);
		Assert.isTrue(model.shouldShowCursorLayer(), "重置后的帧 1 不是播完——帧迹随重 CLICK 归零（若延续旧帧迹此处即收）");
		model.tick(1, 1749);
		Assert.isTrue(model.shouldShowCursorLayer(), "新窗口终点（1150+600=1750）前一刻仍显示");
		model.tick(1, 1750);
		Assert.isFalse(model.shouldShowCursorLayer(), "新锚点的固定窗到点即收（旧锚点 1600 已被重置推走）");
	}

	// 种子光标的换选不复活防线：固定窗收层后再有杂散帧/点击外的输入不重新
	// 显示（既有「显示严格由 CLICK 触发」裁决在固定窗族内不变）；被吞的 CLICK
	//（长按配对）同样不触发固定窗显示——与工具光标同款纪律，此处只在种子名
	// 下补钉一发（既有测试只在 HOE 名下钉过）
	public function test_cropseed_suppressed_click_and_hidden_ticks_stay_hidden() {
		var model = new TouchCursorFeedbackModel(T_TIMEOUT, T_WIN);
		model.onClick(Consts.CURSOR_STYLE_CROPSEED, true, 1000);
		Assert.isFalse(model.shouldShowCursorLayer(), "被吞的 CLICK 不触发固定窗显示（spec「长按不能同时触发 CLICK」的机器面，与工具光标同款）");
		model.onClick(Consts.CURSOR_STYLE_CROPSEED, false, 1000);
		model.tick(1, 1600);
		Assert.isFalse(model.shouldShowCursorLayer(), "固定窗到点收层");
		model.tick(1, 1700);
		model.tick(3, 1750);
		Assert.isFalse(model.shouldShowCursorLayer(), "收层后杂散帧观察（含大于 1 的帧号）不复活显示");
	}
}
