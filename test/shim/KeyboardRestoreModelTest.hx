package shim;

import shim.KeyboardRestoreModel.KeyboardRestoreAction;
import utest.Assert;

/**
 * shim.KeyboardRestoreModel（issue #461：android 软键盘收起后恢复全屏的
 * 触发判定核）的纯逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：键盘 episode 状态机——「何时触发一次恢复全屏」的纯判定。
 * 原版没有此逻辑（桌面 Flash 无软键盘/沉浸式全屏问题），属 shim 平台胶水，
 * 行为需求以 issue #461 原文为准，出处逐条标 // issue #461；issue 未指定
 * 的边角语义按 write-tests 惯例作裁决登记，注释逐条标明。
 *
 * 归 implement 不进单测的面：openfl FocusEvent / lime window 事件采集与
 * 输入型过滤、tick 心跳、Restore 的执行（window.fullscreen 重申或等价物）、
 * android 目标闸、日志落盘——全在 runtime 层 + CI/真机验收。防抖时长
 * restoreDelayMs 是 issue 未指定的 agent 自决项：构造参数注入，本测试
 * 一律注入小值（100ms）驱边界、不钉注册值（TouchGestureModelTest 容差
 * 同款纪律）。
 *
 * 时钟通道 Int（timerMs = As3.getTimer() 运行毫秒同钟），测试一律喂合成
 * 值，不读真实时间不 sleep（BootRetryModelTest 同款纪律）。target 用小
 * 匿名对象当令牌：模型对 target 只做存取与 == 引用比较（TouchGestureModel
 * Test 同款）。
 */
class KeyboardRestoreModelTest {
	// 注入的防抖时长（issue #461 未指定数值——agent 自决项，测试不钉注册值，
	// 只以小值驱边界；TouchGestureModelTest 注入容差同款纪律）
	static inline var DELAY:Int = 100;

	public function new() {}

	// —— 词表常量 ——

	// 触发归因词表（// issue #461 要做什么 2 点名的两个结束信号原文：
	// 「文本框失去焦点、窗口重新获得焦点」——日志 reason 词取信号名，
	// 裁决登记取蛇形小写，行格式契约见 KeyboardRestoreLogTest）
	public function test_reason_vocabulary() {
		Assert.equals("focusOut", KeyboardRestoreModel.REASON_FOCUS_OUT);
		Assert.equals("windowFocus", KeyboardRestoreModel.REASON_WINDOW_FOCUS);
	}

	// —— issue 测试节三条原文的逐字实现化 ——

	// 「没弹过键盘不触发」（// issue #461 测试节第 3 条原文）：从未
	// focusIn 过的模型，focusOut / windowFocus / tick 任意序列、任意
	// 时刻都不得产出恢复指令——IDLE 态无 episode 可结束
	public function test_no_keyboard_no_trigger() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusOut(target, 1000);
		model.tick(1100);
		model.tick(5000);
		model.onWindowFocus(6000);
		model.tick(6100);
		model.tick(60000);
		model.onTextFocusOut(target, 61000);
		model.tick(999999);
		Assert.same([], model.drainActions(), "没弹过键盘：focusOut/windowFocus/tick 全序列零触发（issue #461 测试节第 3 条）");
	}

	// 「失去焦点触发一次」（// issue #461 测试节第 1 条原文）：focusIn 开
	// episode → focusOut 武装 → 到点产出**恰一条** Restore(reason=focusOut)。
	// deadline = 武装时刻 + restoreDelayMs；到点语义 >=（裁决登记，
	// BootRetryModel 看门狗同款到点即发先例）——t0+DELAY-1 不发、
	// t0+DELAY 恰发
	public function test_focus_out_triggers_exactly_once() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 1000);
		Assert.same([], model.drainActions(), "focusOut 武装瞬间不立即触发（防抖——见 test_switching_fields_no_restore）");
		model.tick(1050);
		Assert.same([], model.drainActions(), "t+50 未到点不触发");
		model.tick(1099);
		Assert.same([], model.drainActions(), "t+99 未到点不触发（>= 边界前一毫秒）");
		model.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(),
			"t+100 恰到点触发恰一条，reason=focusOut（issue #461 测试节第 1 条；首信号归因）");
		model.tick(1200);
		model.tick(5000);
		Assert.same([], model.drainActions(), "触发后 tick 不再重复——一个 episode 全程至多一条");
	}

	// 「连续切换输入框不重复触发」（// issue #461 测试节第 2 条原文）：
	// openfl 9.5.2 set_focus 的焦点切换序列是先 out(A) 后 in(B)
	//（openfl/display/Stage.hx:3979-4004——out 派在旧目标、in 派在新目标），
	// 防抖窗内的 focusIn 取消本次恢复：全程零触发，新 episode 输入中
	public function test_switching_fields_no_restore() {
		var a = {};
		var b = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(a);
		model.onTextFocusOut(a, 1000); // 切框第一步：out(A) 武装 deadline=1100
		model.onTextFocusIn(b); // 切框第二步：in(B) 在防抖窗内到达——取消
		model.tick(1100);
		model.tick(2000);
		Assert.same([], model.drainActions(), "连续切换输入框：防抖窗内 focusIn 取消恢复，零触发（issue #461 测试节第 2 条）");
		// 用户在第二个框输完真正收起键盘：B 的 focusOut 正常触发（「不重复
		// 触发」不抑制后续正当恢复——裁决登记：取消只针对连续切换那一次）
		model.onTextFocusOut(b, 2000);
		model.tick(2100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(),
			"切换后的第二个框输完照触发一次（一个 episode 一条）");
	}

	// 反向时序安全（裁决登记）：派发源乱序时 in(B) 可能先于 out(A) 到达。
	// in 把当前焦点换成 B 后，A 的 out 是**过时**信号必须忽略——否则切框
	// 会被误判成「输入结束」（过时 out 武装 PENDING 且再无 in 来取消，
	// 输入中途误触发恢复，虽无害但违「连续切换不触发」的判定纯度）
	public function test_stale_focus_out_ignored_inverted_order() {
		var a = {};
		var b = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(a);
		model.onTextFocusIn(b); // 乱序：in(B) 先到，当前焦点换 B
		model.onTextFocusOut(a, 1000); // A 的 out 迟到——对非当前目标，过时
		model.tick(1100);
		model.tick(3000);
		Assert.same([], model.drainActions(), "非当前目标的 focusOut 是过时信号：忽略，零触发（裁决登记）");
		// 当前目标 B 的 out 照常武装触发
		model.onTextFocusOut(b, 3000);
		model.tick(3100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(), "当前目标的 focusOut 不受先前过时信号影响");
	}

	// —— 第二结束信号：窗口重新获得焦点 ——

	// 「窗口重新获得焦点」（// issue #461 要做什么 2 原文点名的第二结束信
	// 号）：返回键收起键盘时 openfl 焦点簿记常仍挂在输入框上、FOCUS_OUT
	// 未必派发（推断见模型类头），windowFocus 可能是唯一结束信号——episode
	// 内到达照武装、照触发，reason=windowFocus
	public function test_window_focus_triggers_when_focus_out_never_comes() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onWindowFocus(1000);
		model.tick(1099);
		Assert.same([], model.drainActions(), "windowFocus 武装后未到点不触发");
		model.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_WINDOW_FOCUS)], model.drainActions(),
			"windowFocus 到点触发恰一条，reason=windowFocus（issue #461 要做什么 2 第二结束信号）");
	}

	// INPUT 态收到 windowFocus 也照武装（裁决登记：恢复只是重申全屏不打断
	// 输入；若 episode 内的早到信号被忽略，之后 focusOut 不来的返回键路径
	// 就永远没有触发——那是 issue 的核心场景，见模型类头）。本用例同时钉
	// 「输入中收到 windowFocus 不立即触发」：武装≠触发，防抖窗照常
	public function test_window_focus_during_input_arms_not_fires() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onWindowFocus(1000); // 输入中 window 重获焦点（如 IME 窗口让出焦点）
		model.tick(1050);
		Assert.same([], model.drainActions(), "输入中 windowFocus 只武装不立即触发");
		model.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_WINDOW_FOCUS)], model.drainActions(), "到点照触发——早到信号不被消费掉");
	}

	// —— 首信号归因与「一个 episode 至多一条」的机器面 ——

	// 两个结束信号都到达（返回键路径上 focusOut 与 windowFocus 可能都派
	// 发）：先到者武装、后到者在 PENDING 中被忽略——不重武装、不改 reason、
	// 不产第二条（issue 测试节第 1 条「触发一次」的组合形态）
	public function test_double_end_signals_single_restore_first_reason() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 1000); // 首信号 focusOut，deadline=1100
		model.onWindowFocus(1050); // 第二信号在 PENDING 中——忽略（裁决：不重武装）
		model.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(),
			"双结束信号只出一条，reason 记首信号 focusOut（日志归因据此）");

		var model2 = new KeyboardRestoreModel(DELAY);
		model2.onTextFocusIn(target);
		model2.onWindowFocus(1000); // 首信号 windowFocus
		model2.onTextFocusOut(target, 1050); // 第二信号 focusOut——忽略
		model2.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_WINDOW_FOCUS)], model2.drainActions(),
			"反序同规则：reason 记首信号 windowFocus，focusOut 不重武装");
	}

	// episode 独立性（裁决登记）：恢复触发后 episode 关闭回到 IDLE——
	// 之前的 focusOut/windowFocus 余波不再产出；下一次 focusIn 开的是全新
	// episode，照常触发自己的一条。「不重复触发」是 episode 内语义，不是
	// 全局一次性闸（否则第二次用键盘就永远不恢复，违 issue 修复目标）
	public function test_episodes_are_independent() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		// episode 1 完整走完
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 1000);
		model.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(), "episode 1 触发一条");
		// episode 1 的余波（触发后才到的 windowFocus）——IDLE 态忽略
		model.onWindowFocus(1150);
		model.tick(2000);
		Assert.same([], model.drainActions(), "触发后的结束信号余波不产出（episode 已关闭）");
		// episode 2：全新一轮，照常触发
		model.onTextFocusIn(target);
		model.tick(3000);
		Assert.same([], model.drainActions(), "episode 2 输入中 tick 无输出");
		model.onWindowFocus(3500);
		model.tick(3600);
		Assert.same([Restore(KeyboardRestoreModel.REASON_WINDOW_FOCUS)], model.drainActions(),
			"episode 2 独立触发自己的一条——恢复不是全局一次性闸");
	}

	// —— 防抖取消的细节边界 ——

	// 慢速切框不取消（裁决登记）：focusIn 在 deadline 之后到达时恢复已发
	// （用户停下半秒又点回输入框——语义上输入已结束过一轮，恢复是正当的），
	// focusIn 照常开新 episode，两 episode 各一条互不干扰
	public function test_slow_switch_does_not_cancel() {
		var a = {};
		var b = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(a);
		model.onTextFocusOut(a, 1000);
		model.tick(1100); // 到点：episode 1 触发并关闭
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(), "到点即发——取消窗已过");
		model.onTextFocusIn(b); // 慢切换：此时才点到第二个框
		model.onTextFocusOut(b, 2000);
		model.tick(2100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(),
			"第二个框是独立 episode，照常一条（裁决登记）");
	}

	// PENDING 中 focusIn 取消后，新 episode 的武装**重新计时**（裁决登记：
	// 取消不是暂停——deadline 不继承，以新结束信号的时刻起算）。切框后第
	// 二框的 focusOut 从自己的 t 起算 DELAY，不受第一框武装时刻影响
	public function test_cancel_rearms_fresh_deadline() {
		var a = {};
		var b = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(a);
		model.onTextFocusOut(a, 1000); // deadline 1100
		model.onTextFocusIn(b); // 取消
		model.onTextFocusOut(b, 1050); // 新武装：deadline 应是 1150 而非 1100
		model.tick(1100);
		Assert.same([], model.drainActions(), "t=1100 是第一框的旧 deadline——取消后不诈尸（重新计时裁决）");
		model.tick(1149);
		Assert.same([], model.drainActions(), "新 deadline 前一毫秒不发");
		model.tick(1150);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(), "新 deadline 恰到点发");
	}

	// 同一目标重聚焦（裁决登记）：PENDING 中 focusIn 回到**同一个**输入框
	// （点出又点回）同样取消——「连续切换输入框不重复触发」的精神是「输入
	// 未真正结束不触发」，重聚焦=输入未结束，不问目标是否同一个
	public function test_refocus_same_target_cancels() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 1000);
		model.onTextFocusIn(target); // 防抖窗内点回同一个框
		model.tick(1100);
		model.tick(3000);
		Assert.same([], model.drainActions(), "重聚焦同目标同样取消——输入未真正结束（裁决登记）");
	}

	// 输入中反复 focusIn（多指/重复派发防御面，裁决登记）：幂等——不重置
	// 什么、不产生输出，episode 照旧
	public function test_focus_in_during_input_is_idempotent() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onTextFocusIn(target);
		model.onTextFocusIn(target);
		model.tick(5000);
		Assert.same([], model.drainActions(), "输入中重复 focusIn 幂等无输出");
		model.onTextFocusOut(target, 5000);
		model.tick(5100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(), "幂等 focusIn 后 episode 照常触发");
	}

	// —— drain 拷贝语义 ——

	// drain 返回数组归调用方所有（拷贝语义钉，TouchGestureModelTest 同款
	// 纪律——实现若返回内部缓冲，后续 episode 的指令会串进已交付的数组，
	// 消费方的「恰一条」对拍全乱）
	public function test_drain_returns_caller_owned_copy() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 1000);
		model.tick(1100);
		var batch = model.drainActions();
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], batch, "首批恰一条");
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 2000);
		model.tick(2100);
		model.drainActions(); // 第二批产生并取走
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], batch, "已交付的首批数组不得被后续 episode 串入（拷贝语义）");
	}

	// drain 一次性取空（队列语义钉，TouchGestureModelTest 同款）
	public function test_drain_empties_queue() {
		var target = {};
		var model = new KeyboardRestoreModel(DELAY);
		model.onTextFocusIn(target);
		model.onTextFocusOut(target, 1000);
		model.tick(1100);
		Assert.same([Restore(KeyboardRestoreModel.REASON_FOCUS_OUT)], model.drainActions(), "首 drain 取到");
		Assert.same([], model.drainActions(), "再 drain 已空——不重复交付");
	}
}
