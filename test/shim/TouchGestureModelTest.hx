package shim;

import shim.TouchGestureModel.TouchGestureAction;
import utest.Assert;

/**
 * shim.TouchGestureModel（issue #231：触屏输入适配层的手势判定核）的纯逻辑
 * 契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：触屏「悬停→长按」手势判定状态机——原版桌面 Flash 没有此逻辑
 *（桌面有真指针，悬停/out 天然成对；触屏上 lime/openfl 合成鼠标事件后按下
 * 即 over、抬起不产生 out，Tip 残留——issue #231 所有者 2026-12-07 真机
 * 截图现象 2）。行为需求以 issue #231 与 spec/interaction-map.json 两条已
 * 批准映射（hover-tip/hover-detect，所有者 2026-12-08 裁决，approved:true）
 * 为准，出处标 // spec 或 // issue #231。spec 沉默的边角语义按 write-tests
 * 惯例作裁决登记，测试注释逐条标「裁决登记」。
 *
 * 归 implement 不进单测的面：事件拦截/抑制原生 over、命中测试取 target、
 * Timer/ENTER_FRAME 心跳喂 tick、合成事件上显示树派发（捕获阶段）、
 * consumeClickSuppression 的吞点击手段、光标层隐藏（hover-cursor 条）、
 * install 接线与 android 目标闸——全在 src/shim/TouchInput.hx + CI 场景/
 * 真机验收。容差注册值与位移度量是 issue 明示的 agent 自决项，本测试只用
 * 注入参数驱边界、不钉注册值，位移只喂轴对齐量（欧氏/切比雪夫/曼哈顿三种
 * 常见度量同值），契约不钉度量。
 *
 * 时钟通道 Int（timerMs = getTimer() 运行毫秒同钟，src/FarmLite.hx:408
 * 先例——量级小不过 Int32），测试一律喂合成值，不读真实时间不 sleep
 *（BootRetryModelTest 同款纪律）。
 *
 * 测试里的 target 用小匿名对象当令牌：模型对 target 只做存取与成对搬运，
 * 不做身份比较（spec 未要求跨目标分辨，见模型类头「目标钉死」节）。
 */
class TouchGestureModelTest {
	public function new() {}

	// —— 常量词表 ——

	// 长按时长 500ms（spec/interaction-map.json hover-tip 条：「按住不动约
	// 500ms」，所有者 2026-12-08 裁决原文；hover-detect 条「时长/补发 out
	// 规则同 hover-tip」）
	public function test_long_press_ms_is_500_per_spec() {
		Assert.equals(500, TouchGestureModel.LONG_PRESS_MS);
	}

	// —— 时长边界（表驱动）——

	// 时长分界表：t < 500 抬起 = 普通点击 → 恰一条 SynthOut、点击放行；
	// t >= 500 抬起 = 长按 → over+out 同批补发（到点判定在 up 入口，裁决
	// 登记见模型类头「为什么必须这样」）、点击吞灭。
	// 出处：spec/interaction-map.json hover-tip 条原文「普通点击（按下到
	// 抬起不足 500ms）不调出 Tip，且抬起后必须补发 out——不得残留 Tip」
	// 与「长按目标（按住不动约 500ms）→ 合成 ROLL_OVER/MOUSE_OVER；抬起
	// → 合成 ROLL_OUT/MOUSE_OUT」+ issue #231「长按不能同时触发 CLICK：
	// 长按调出 Tip 后抬起，不应再当一次点击执行」。499/500/501 边界是
	// issue #231 测试要求的原文行（「按下后 499ms 抬起 → 普通点击……按住
	// 500ms → 出 Tip」）；>= 边界语义（恰 500 出 Tip）是「约 500ms」的
	// 实现化，裁决登记（BootRetryModel 看门狗同款到点即发先例）
	public function test_press_duration_boundary_table() {
		var cases:Array<{ms:Int, over:Bool, suppress:Bool, why:String}> = [
			{ms: 0, over: false, suppress: false, why: "ms=0 极短点按是普通点击"},
			{ms: 1, over: false, suppress: false, why: "ms=1 普通点击"},
			{ms: 499, over: false, suppress: false, why: "ms=499 不足 500ms 是普通点击（issue #231 原文行）"},
			{ms: 500, over: true, suppress: true, why: "ms=500 恰到点是长按出 Tip（裁决登记 >=；issue #231 原文行「按住 500ms → 出 Tip」）"},
			{ms: 501, over: true, suppress: true, why: "ms=501 长按"},
			{ms: 1200, over: true, suppress: true, why: "ms=1200 长按"}
		];
		for (c in cases) {
			var target = {};
			var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
			model.onDown(100, 100, target, 1000);
			model.onUp(1000 + c.ms);
			var actions = model.drainActions();
			if (c.over) {
				Assert.same([SynthOver(target), SynthOut(target)], actions, c.why + "——长按抬起恰 over+out 一对");
			} else {
				Assert.same([SynthOut(target)], actions, c.why + "——普通点击抬起恰一条补发 out");
			}
			Assert.same([], model.drainActions(), c.why + "——drain 一次性取空");
			Assert.equals(c.suppress, model.consumeClickSuppression(), c.why + "——点击吞灭闸首查");
			Assert.isFalse(model.consumeClickSuppression(), c.why + "——吞灭是一次性的，第二查已解除");
		}
	}

	// —— 长按生命周期 ——

	// 完整长按时序（spec hover-tip 条原文「长按目标 → 合成 over 调出 Tip；
	// 抬起 → 合成 out 隐藏 Tip」+ issue #231 验收原文「长按『我的物品包』
	// 等按钮约半秒出提示、松手消失」）：到点前 tick 无输出，恰 500ms 的
	// tick 出 SynthOver（tick 是按住不动时唯一的到点通道——不移动就没有
	// move 事件进来），之后不再重复发；抬起恰一条 SynthOut + 吞灭武装
	public function test_long_press_full_lifecycle() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.tick(1200);
		Assert.same([], model.drainActions(), "t=200 未到点无输出");
		model.tick(1499);
		Assert.same([], model.drainActions(), "t=499 未到点无输出");
		model.tick(1500);
		Assert.same([SynthOver(target)], model.drainActions(), "t=500 恰到点 tick 出 over（>= 裁决登记）");
		model.tick(1550);
		Assert.same([], model.drainActions(), "HOVER 后 tick 不再重复发 over");
		model.onUp(1800);
		Assert.same([SynthOut(target)], model.drainActions(), "长按后抬起恰一条 out 收 Tip");
		Assert.isTrue(model.consumeClickSuppression(), "长按抬起后配对的点击必须吞灭（issue #231 硬要求）");
		Assert.isFalse(model.consumeClickSuppression(), "吞灭一次性消费即解除");
	}

	// drain 返回数组归调用方所有（拷贝语义钉，bootReport 同款纪律——
	// 实现若图省事返回内部缓冲，后续手势的动作会串进已交付的数组，消费
	// 方的「恰 N 条」对拍全乱）
	public function test_drain_returns_caller_owned_copy() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.tick(1500);
		var batch = model.drainActions();
		Assert.same([SynthOver(target)], batch, "首批恰一条 over");
		model.onUp(1600);
		model.drainActions(); // 第二批产生并取走
		Assert.same([SynthOver(target)], batch, "已交付的首批数组不得被后续手势串入（拷贝语义）");
	}

	// 到点判定在每个输入事件入口（裁决登记：tick 因帧饿没跑时，移动/抬起
	// 照样先把 t>=500 的账结了再处理本事件——「按住满 500ms 后松开绝不能
	// 当点击放行」是 spec 硬要求的机器面）：
	// (a) 600ms 时 within-tolerance 的微小移动先触发 over；
	// (b) 无 tick 直接 600ms 抬起 → over+out 同批补发 + 吞灭（已在
	// test_press_duration_boundary_table 的 ms=501/1200 行钉，此处钉移动
	// 支与帧饿长拖支）
	public function test_deadline_checked_at_every_input_entry() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.onMove(105, 100, 1600); // t=600 已过点、位移 5px 在容差内——先补发 over
		Assert.same([SynthOver(target)], model.drainActions(), "帧饿期间容差内移动先补发 over（t=600>=500）");
		model.onUp(1650);
		Assert.same([SynthOut(target)], model.drainActions(), "随后抬起收 Tip");

		// 帧饿 + 长按中移出容差：600ms 时一把拖出 20px——先补发 over
		// （按住满 500ms 提示就该算出过），再按 HOVER 的移出规则发 out，
		// 点击吞灭照样武装（出过 Tip 的手势剩余部分永不触发点击）
		var target2 = {};
		var model2 = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model2.onDown(100, 100, target2, 1000);
		model2.onMove(120, 100, 1600);
		Assert.same([SynthOver(target2), SynthOut(target2)], model2.drainActions(),
			"帧饿期间移出容差：先补发 over 再按移出规则发 out（桌面语义对照：提示已算出过）");
		Assert.isTrue(model2.consumeClickSuppression(), "出过 Tip 的手势抬起不触发点击（裁决登记）");
	}

	// —— 移动容差 ——

	// 容差内微移不取消（spec hover-tip 条原文「按住不动约 500ms」——「不动」
	// 由容差实现化，移动容差是 issue 明示的 agent 自决实现参数）：容差注入
	// 10px，轴对齐位移 4px/9px/恰 10px 都不取消、照常在 500ms 出 over。
	// 恰等于容差算「不动」（严格 > 才算移出，裁决登记：「容差」读作允许量）
	public function test_within_tolerance_moves_do_not_cancel() {
		for (px in [4, 9, 10]) {
			var target = {};
			var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
			model.onDown(100, 100, target, 1000);
			model.onMove(100 + px, 100, 1100);
			Assert.same([], model.drainActions(), 'px=${px} 容差内微移无输出');
			model.tick(1500);
			Assert.same([SynthOver(target)], model.drainActions(), 'px=${px}（含恰 10px 边界）容差内照常到点出 over');
		}
	}

	// 到点前移出容差 → 取消（issue #231 测试要求原文行「长按中移出容差 →
	// 取消或隐藏」的「取消」支）：无输出，其后 tick 永不补发 over，其后
	// 抬起也无输出、点击照常放行（裁决登记：取消发生在出 Tip 之前，手势
	// 退化回普通触摸——drag 类冲突消解 spec 未批准，本模型不吞点击）
	public function test_move_beyond_tolerance_before_deadline_cancels() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.onMove(111, 100, 1100); // 11px > 容差 10px
		Assert.same([], model.drainActions(), "取消本身无输出");
		model.tick(1500);
		Assert.same([], model.drainActions(), "取消后到点 tick 永不补发 over（取消是粘性的）");
		model.onMove(200, 100, 1550);
		Assert.same([], model.drainActions(), "取消后后续 move 无输出");
		model.onUp(1600);
		Assert.same([], model.drainActions(), "取消后抬起无输出（补发 out 只属于普通点击，spec 原文限定「普通点击……抬起后必须补发 out」）");
		Assert.isFalse(model.consumeClickSuppression(), "取消在出 Tip 之前，点击照常放行（裁决登记）");
	}

	// 出 Tip 后移出容差 → 隐藏（issue #231 测试要求原文行的「隐藏」支；
	// spec hover-tip 条原文「抬起或手指移出目标 → 合成 ROLL_OUT/MOUSE_OUT
	// 隐藏 Tip」，本模型以移出按下点容差为「移出目标」的保守代理）：立即
	// 发 SynthOut，点击吞灭照样武装——出过 Tip 的手势剩余部分永不触发点击
	//（裁决登记：指尖拖回来再抬也不能点，出 Tip 已证明用户意图是查看不是
	// 操作）；其后抬起无输出
	public function test_move_beyond_tolerance_after_engagement_hides_and_suppresses() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.tick(1500); // t=500 出 Tip
		Assert.same([SynthOver(target)], model.drainActions(), "到点出 over");
		model.onMove(111, 100, 1600); // 11px > 10px 移出
		Assert.same([SynthOut(target)], model.drainActions(), "出 Tip 后移出容差立即发 out 隐藏");
		model.tick(1700);
		Assert.same([], model.drainActions(), "隐藏后无后续输出");
		model.onUp(1800);
		Assert.same([], model.drainActions(), "移出隐藏后抬起无第二条 out（out 已于移出时发）");
		Assert.isTrue(model.consumeClickSuppression(), "出过 Tip 的手势抬起不触发点击（裁决登记）");
		Assert.isFalse(model.consumeClickSuppression(), "吞灭一次性消费即解除");
	}

	// —— 连击与跨手势隔离 ——

	// 连续两次短点（issue #231 测试要求原文行）：各自恰一条 SynthOut、各自
	// 点击放行、互无污染；且第二次抬起后不再发第三条 out（out 严格随抬起
	// 一抬一条）
	public function test_two_consecutive_taps() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.onUp(1100);
		Assert.same([SynthOut(target)], model.drainActions(), "第一次短点抬起恰一条补发 out");
		Assert.isFalse(model.consumeClickSuppression(), "第一次短点点击放行");
		model.onDown(100, 100, target, 1200);
		model.onUp(1290);
		Assert.same([SynthOut(target)], model.drainActions(), "第二次短点抬起恰一条补发 out，无残留无重复");
		Assert.isFalse(model.consumeClickSuppression(), "第二次短点点击放行");
		model.tick(2000);
		Assert.same([], model.drainActions(), "无手势时 tick 无输出");
	}

	// 长按吞灭的残留不得泄漏进下一次手势（裁决登记：武装严格绑定「本次
	// 抬起配对的下一次点击」——抬起落在目标外时原生不产生 click，武装
	// 留着会吞掉下一次正常点击）：长按抬起后不消费（模拟 click 未到达），
	// 下一次按下立即清账，随后的点击照常放行
	public function test_tap_after_unconsumed_long_press_clicks_normally() {
		var target = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, target, 1000);
		model.tick(1500);
		Assert.same([SynthOver(target)], model.drainActions(), "长按出 Tip");
		model.onUp(1600);
		model.drainActions(); // out 取走，但吞灭武装故意不消费（抬起在目标外，原生 click 没到达）
		model.onDown(100, 100, target, 2000); // 下一次按下立即清除残留武装
		model.onUp(2100);
		Assert.same([SynthOut(target)], model.drainActions(), "第二次是普通短点");
		Assert.isFalse(model.consumeClickSuppression(), "上一次长按的吞灭不得吞掉本次点击（裁决登记）");
	}

	// —— 目标配对 ——

	// 合成 over/out 的 target 恒为按下时命中子目标，且 out 与 over 严格同
	// 一对象（spec hover-detect 条原文「长按落在哪个子目标，就以该子目标
	// 为 target 合成 over/out」）。为什么配对是硬约束：ToolTipLayer 把
	// ROLL_OUT 监听注册在 over 命中的目标本体上（src/com/qzone/qui/
	// managers/ToolTipLayer.hx:61，原版 ToolTipLayer.as:47——hideToolTip
	// 的摘监听与收 Tip 都在 _MOUSE_OUT 里，ToolTipLayer.hx:126-130），
	// out 不是同一对象时监听器永远收不到、Tip 残留，正是 issue #231 现象
	// 2 本身；FarmLandsView 的 loseMouse 同样走 ROLL_OUT 配对（legacy
	// FarmLandsView.as:928-934）。事件派发要走捕获阶段（spec conventions
	// 「事件合成」原文「含捕获阶段」；FarmLandsView.hx:247-248 的
	// useCapture=true 监听依赖它）——派发机制归 implement，模型侧能钉的
	// 是 target 载荷本身
	public function test_out_target_pairs_exactly_with_over_target() {
		var targetA = {name: "land4"};
		var targetB = {name: "bagButton"};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, targetA, 1000);
		model.tick(1500);
		model.onUp(1600);
		Assert.same([SynthOver(targetA), SynthOut(targetA)], model.drainActions(),
			"长按链 over/out 同携按下目标 targetA，成对同对象");
		model.onDown(300, 100, targetB, 2000);
		model.onUp(2100);
		Assert.same([SynthOut(targetB)], model.drainActions(),
			"不同手势各携各的按下目标，不串台");
	}

	// —— 空闲防御位 ——

	// 无手势下的杂散输入无输出、吞灭闸恒 false（防御位：wiring 在拦截链上
	// 会看到无配对 down 的 up/move/tick/click，模型必须静默不炸）
	public function test_idle_inputs_are_inert() {
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onMove(50, 50, 100);
		model.onUp(200);
		model.tick(999999);
		Assert.same([], model.drainActions(), "IDLE 下杂散输入无输出");
		Assert.isFalse(model.consumeClickSuppression(), "从未长按过时点击永远放行");
	}
}
