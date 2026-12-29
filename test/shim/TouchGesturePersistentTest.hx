package shim;

import shim.TouchGestureModel.TouchGestureAction;
import utest.Assert;

/**
 * shim.TouchGestureModel 常显支（// issue #440：触屏点击地块显示详情并保持，
 * 取代长按）的纯逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：onDown 的第 5 参 persistentTarget（默认 false——默认参数行为一
 * 字不动，既有 test/shim/TouchGestureModelTest.hx 全绿为证）标记「点击常显
 * 目标」后的手势判定分叉。需求源：spec/interaction-map.json hover-detect 条
 * 所有者修订（2026-12-28，approved:true）原文——「农场地块（LandItemRender，
 * 作物详情 LandInfoTip）改为点击显示——轻点地块即合成 over 调出详情，抬起后
 * 不消失；下一次在任意位置按下时合成 out 收起（点到另一块地则换成那块地的
 * 详情）。地块不再响应长按：按住多久松开都算一次点击。点击原有的工具动作
 * （收获/播种/铲地等）照常执行，不被吞掉。荒地与扩建牌不适用本例外」+
 * // issue #440 行为表。行为出处标 // issue #440 或 // spec；spec/issue 沉默
 * 的边角语义按 write-tests 惯例作裁决登记，逐条标「裁决登记」。
 *
 * 归 implement、不进单测的面（模型侧能钉的只有指令序列）：SynthOverPersistent
 * 的显示树派发形态（与 SynthOver 逐字同——ROLL_OVER + MOUSE_OVER 捕获必经，
 * // issue #231 拦截设计）、wiring 的 findLandInfoTarget 解析与 stage==null
 * 兜底、审计回报（#382 词表 tip=persist，接线见 TouchInputRuntime pump 与
 * TouchGestureAuditPersistentTest）。常显 over 用独立指令构造
 * SynthOverPersistent（而非复用 SynthOver）是本单裁决登记：#382 的手势行
 * tip=1 含义「长按出过提示，配对 CLICK 会被吞」，常显不吞点击——派发同形、
 * 构造分立，pump（全仓唯一 TouchGestureAction 消费方）才能不持第二份手势
 * 状态区分两条审计回报路。
 *
 * 时钟通道与既有纪律同（TouchGestureModelTest 类头）：合成 timerMs，不读真
 * 实时间不 sleep；target 用小匿名对象令牌，模型对 target 只存取与成对搬运。
 */
class TouchGesturePersistentTest {
	public function new() {}

	// —— 轻点生命周期（issue #440 行为表行 1/2/3）——

	// 轻点常显目标：抬起恰一条 SynthOverPersistent、无配对 out（「抬起后不
	// 消失」），点击不吞（spec 修订条原文「点击原有的工具动作（收获/播种/
	// 铲地等）照常执行，不被吞掉」——常显手势从头到尾不武装吞灭）；
	// spec/interaction-map.json hover-detect 修订条原文「轻点地块即合成 over
	// 调出详情，抬起后不消失」
	public function test_persistent_tap_up_emits_only_over_and_releases_click() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000, true);
		Assert.same([], model.drainActions(), "按下本身无输出");
		model.onUp(1050);
		Assert.same([SynthOverPersistent(target)], model.drainActions(),
			"轻点抬起恰一条常显 over（恰 = 无配对 out，详情保持）");
		Assert.isFalse(model.consumeClickSuppression(), "常显手势的点击不吞——工具动作照常执行");
		Assert.isFalse(model.consumeClickSuppression(), "二次查恒 false（从未武装）");
		Assert.same([], model.drainActions(), "抬起后无后续输出");
	}

	// 常显详情保持到下一次按下：下一次 onDown 先为记住的目标冲恰一条
	// SynthOut（issue #440 行为表行 2「之后任意 onDown：先产生旧目标的
	// SynthOut，且只有一次」），随后新手势照旧判定不串台
	public function test_any_next_down_flushes_exactly_one_out_for_held_target() {
		var landA = {};
		var other = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "先轻点出详情");
		// 下一次按下：目标不是常显（别处的普通目标）也要先收旧详情
		//（spec 修订条原文「下一次在任意位置按下时合成 out 收起」）
		model.onDown(300, 100, other, 2000);
		Assert.same([SynthOut(landA)], model.drainActions(), "任意下一次 onDown 先冲恰一条 SynthOut(旧目标)");
		Assert.isFalse(model.consumeClickSuppression(), "新手势自身未吞灭");
		model.onUp(2100);
		Assert.same([SynthOut(other)], model.drainActions(), "新手势是普通短点：自己的补发 out 照旧（先旧后新不串）");
		// 只有一次：held 冲账已消费，第三次按下不重复发
		model.onDown(300, 100, other, 3000);
		Assert.same([], model.drainActions(), "held 已消费——不再重复 SynthOut(旧目标)");
	}

	// 两块地序列（issue #440 行为表行 3）：轻点 A 出详情 → 按下 B 先收 A →
	// B 抬起换成 B 的详情 → held 转移到 B（下一次任意按下冲的是 B 不是 A）
	public function test_two_lands_tap_sequence_over_out_over() {
		var landA = {};
		var landB = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "A: 轻点出 A 详情");
		model.onDown(300, 100, landB, 2000, true);
		Assert.same([SynthOut(landA)], model.drainActions(), "B 按下先收 A 详情");
		model.onUp(2100);
		Assert.same([SynthOverPersistent(landB)], model.drainActions(), "B: 抬起换成 B 详情");
		// held 已是 B：下一次任意按下冲 B 不冲 A
		var anywhere = {};
		model.onDown(50, 50, anywhere, 3000);
		Assert.same([SynthOut(landB)], model.drainActions(), "held 转移到 B——下一次按下冲 SynthOut(B)");
		model.onUp(3100);
		Assert.same([SynthOut(anywhere)], model.drainActions(), "收尾普通短点自己的 out");
	}

	// —— 常显支不设 500ms 到点判定（issue #440 行为表行 4）——

	// 按住常显目标 800ms：期间无输出（spec 修订条原文「地块不再响应长按：
	// 按住多久松开都算一次点击」——常显手势无到点判定，恰 500ms 的 tick 不
	// 触发任何东西），松开仍是一条常显 over、点击不吞
	public function test_persistent_hold_has_no_deadline_and_up_still_over() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000, true);
		model.tick(1400); // t=400 未到点
		Assert.same([], model.drainActions(), "t=400 tick 无输出");
		model.tick(1500); // t=500 恰到点——长按支在此出 over，常显支不得出
		Assert.same([], model.drainActions(), "t=500 恰到点 tick 无输出（常显无到点判定，不响应长按）");
		model.tick(1800); // t=800 远超
		Assert.same([], model.drainActions(), "t=800 tick 仍无输出");
		model.onUp(2000);
		Assert.same([SynthOverPersistent(target)], model.drainActions(), "t=1000 松开仍是一条常显 over");
		Assert.isFalse(model.consumeClickSuppression(), "按住再松的点击同样不吞");
	}

	// 帧饿变体（既有长按支的到点复检语义——onMove/onUp 入口先结 500ms 的账
	// ——对常显支必须整条不适用）：无任何 tick、容差内移动在 t=600 也无补发，
	// 长拖后松开只有一条常显 over，绝无长按支的 over+out 同批补发
	public function test_persistent_deadline_recheck_does_not_apply_at_any_entry() {
		// (a) 容差内移动 t=600：长按支会先补发 over，常显支无输出
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000, true);
		model.onMove(105, 100, 1600);
		Assert.same([], model.drainActions(), "t=600 容差内移动无补发（常显支 move 入口无到点复检）");
		model.onUp(1650);
		Assert.same([SynthOverPersistent(target)], model.drainActions(), "随后松开一条常显 over");
		// (b) 帧饿长拖：无 tick 直拖到 t=1100 才抬起
		var model2 = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model2.onDown(100, 100, target, 1000, true);
		model2.onUp(2100);
		Assert.same([SynthOverPersistent(target)], model2.drainActions(),
			"帧饿 t=1100 松开只有常显 over——不是长按支的 over+out 同批");
	}

	// —— 常显手势的拖动取消（issue #440 行为表行 5）——

	// 按住常显目标移出容差：算拖动（spec 修订条原文「按住地块后拖动 | 算拖
	// 动，不显示详情」）——取消无输出、不记住目标（无 over 发出即无可收，
	// 裁决登记：取消在出详情之前，与既有普通手势出 Tip 前取消同形）；其后
	// tick 粘性无补发、抬起无输出、下一次按下也无 SynthOut 冲账；点击放行
	public function test_persistent_move_beyond_tolerance_cancels_without_hold() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000, true);
		model.onMove(111, 100, 1100); // 11px > 容差 10px
		Assert.same([], model.drainActions(), "移出容差取消无输出");
		model.tick(1500);
		Assert.same([], model.drainActions(), "取消后到点 tick 不补发 over（粘性取消）");
		model.onUp(1600);
		Assert.same([], model.drainActions(), "取消后抬起无输出");
		Assert.isFalse(model.consumeClickSuppression(), "取消手势的点击照常放行（拖动不吞不显）");
		var next = {};
		model.onDown(50, 50, next, 2500);
		Assert.same([], model.drainActions(), "未记住该目标——下一次 onDown 无 SynthOut 冲账");
		model.onUp(2600);
		Assert.same([SynthOut(next)], model.drainActions(), "后续是普通短点、原样判定");
	}

	// —— 既有纪律对常显支的延伸 ——

	// 常显 onDown 同样清旧手势的吞灭武装残留（既有纪律「武装严格绑定本次抬
	// 起配对的下一次点击」——TouchGestureModel.hx:141 onDown 清 armed，常显
	// down 也是 onDown；裁决登记：长按出 Tip 后 CLICK 未达（抬起落点偏出目标
	// 原生不产 click）的残留武装不得吞掉随后的常显轻点）
	public function test_persistent_down_clears_long_press_armed_residue() {
		var button = {};
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, button, 1000);
		model.tick(1500);
		Assert.same([SynthOver(button)], model.drainActions(), "先来一次普通长按");
		model.onUp(1600);
		model.drainActions(); // out 取走，吞灭武装故意不消费（模拟 CLICK 未到达——残留由此存活）
		model.onDown(100, 100, landA, 2000, true);
		Assert.same([], model.drainActions(), "常显按下本身无输出（前一手势无 held、armed 清除无输出）");
		model.onUp(2100);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "常显轻点照常出详情");
		Assert.isFalse(model.consumeClickSuppression(), "长按残留的吞灭武装不得吞掉常显点击（裁决登记）");
	}

	// held 详情对杂散输入免疫（防御位延伸：既有 IDLE 下杂散 move/up/tick 无
	// 输出的防线不动，held 的冲账口唯一 = 下一次 onDown——裁决登记：wiring
	// 拦截链上无配对 down 的杂散 up/move/tick 常见，若杂散 up 冲账，详情在
	// 手指拖回原位的一瞬被收掉，与「保持到下一次按下」的 spec 原文相抵）
	public function test_held_survives_stray_idle_inputs_until_next_down() {
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "先轻点出详情");
		model.onMove(500, 500, 1200);
		Assert.same([], model.drainActions(), "IDLE 杂散 move 不冲账");
		model.onUp(1300);
		Assert.same([], model.drainActions(), "IDLE 杂散 up 不冲账");
		model.tick(99999);
		Assert.same([], model.drainActions(), "IDLE 杂散 tick 不冲账");
		var next = {};
		model.onDown(50, 50, next, 2000);
		Assert.same([SynthOut(landA)], model.drainActions(), "held 只在下一次 onDown 冲账");
	}

	// 重按同一块地也先冲账（spec 修订条原文「下一次在**任意**位置按下」的
	// 字面读法——同一块地也在「任意位置」内，裁决登记：不按目标身份豁免，
	// 判定核不做身份比较，语义与既有「目标钉死」节一致）
	public function test_retap_same_persistent_target_flushes_then_reshows() {
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "第一次轻点出详情");
		model.onDown(100, 100, landA, 2000, true);
		Assert.same([SynthOut(landA)], model.drainActions(), "重按同一块地也先 SynthOut 收起");
		model.onUp(2100);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "再换成同块地的详情");
		model.onDown(100, 100, landA, 3000, true);
		Assert.same([SynthOut(landA)], model.drainActions(), "第三次同样先冲账");
		model.onUp(3100);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "再显示");
	}

	// 常显 held 与长按链互不干扰（混合序列）：held 的详情先被长按的按下冲
	// 走，长按链的到点判定/吞灭武装照常成立（裁决登记：冲账不是 fed 事件
	// 之外的隐藏输入，不得扰动长按手势自身的 500ms 判定）
	public function test_long_press_after_held_engages_normally() {
		var landA = {};
		var button = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "先轻点出 A 详情");
		model.onDown(300, 100, button, 2000);
		Assert.same([SynthOut(landA)], model.drainActions(), "长按的按下先收 A 详情");
		model.tick(2500);
		Assert.same([SynthOver(button)], model.drainActions(), "长按链照常到点出 over");
		model.onUp(2600);
		Assert.same([SynthOut(button)], model.drainActions(), "长按抬起照常收 Tip");
		Assert.isTrue(model.consumeClickSuppression(), "长按吞灭武装照常成立");
		Assert.isFalse(model.consumeClickSuppression(), "吞灭一次性消费即解除");
		model.onDown(300, 100, button, 3000);
		Assert.same([], model.drainActions(), "A 已冲过——这次按下无残留 SynthOut(A)");
		model.onUp(3100);
		Assert.same([SynthOut(button)], model.drainActions(), "后续普通短点原样判定");
	}
}
