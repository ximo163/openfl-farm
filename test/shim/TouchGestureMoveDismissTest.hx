package shim;

import shim.TouchGestureModel.TouchGestureAction;
import utest.Assert;

/**
 * shim.TouchGestureModel 常显详情「移动时收起」支（// issue #469：触屏按下前
 * 必有一次 MOUSE_MOVE 把常显详情挪到新触点，详情要先跳过去再消失——应在原地
 * 直接消失）的纯逻辑契约。write-tests 阶段，对未实现该分支的现行模型失败。
 *
 * 需求源（原版没有此逻辑——触屏适配层 shim，出处全标 // issue #469）：
 * - 原因节：触屏按下时鼠标事件的顺序是先 MOUSE_MOVE（移到新触点）再
 *   MOUSE_DOWN（openfl Stage.__onLimeMouseDown 先执行
 *   __dispatchPendingMouseEvent() 派发积压的移动）。MOUSE_MOVE 到达
 *   TipLayer.stageMove 把还在显示的详情移到新触点，MOUSE_DOWN 才由
 *   TouchGestureModel.onDown 的 held 冲账产出 SynthOut 收起——两个事件之间
 *   详情被挪动。
 * - 实现方向原文：「手指没有按着（m_gestureActive == false），且有正在保持
 *   的详情（模型的 held 不为空）时，收到位置与上次触点不同的 MOUSE_MOVE，
 *   就立即按 held 冲账的同一条路径收起……这个判断写进纯模型
 *   TouchGestureModel，接线处只转发」「不要对 MOUSE_MOVE 调用
 *   stopPropagation / stopImmediatePropagation」。
 * - 要什么节：详情显示后位置固定不动直到收起；点任何别的地方详情在原来的
 *   位置消失；点另一块地旧详情在原位消失、新详情在新地块处出现，中间不出现
 *   旧内容移到新位置的画面；#440 的其他行为不变。
 *
 * 受测面是模型的 IDLE 态 onMove 分支（现行模型 IDLE 下 onMove 第一行即
 * return——本契约的全部「收起」断言在此红）。归 implement、不进单测的面：
 * wiring 的 m_gestureActive 判读（模型态 IDLE ⇔ 接线侧手指未按住——手势
 * 进行中 held 恒为空：onDown 不是先冲账就是本无 held，两个不动量合起来使
 * 「手势期移动」与「非手势期移动」在模型侧无需第二通道区分，裁决登记）、
 * pump 的离树 hideTip 兜底对移动批的适配、MOUSE_MOVE 不拦截（接线级契约
 * 归 test/shim/TouchLandInfoMoveDismissWiringTest.hx）。
 *
 * —— 裁决登记（issue 文字沉默、按「要什么」逐条反推的边角语义）——
 * - 「位置与上次触点不同」读作严格不等（任一轴变即算不同）：触屏上非手势期
 *   的 MOUSE_MOVE 唯一来源就是按下前的归位移动（桌面悬停移动在 android 上
 *   不存在），「不同」无需容差——且收起判据只在「同一点重按」这一角落案例
 *   里与 onDown 冲账有可见差别，按字面从严。
 * - 「上次触点」在模型侧的实现化 = 最近一次喂入的坐标（onDown/onMove 都更新
 *   ——onUp 不携坐标是既有签名，抬起位置由「手势内最后一次移动」近似，拖动
 *   收尾的场景里它就是手指离开前的最后位置）。对照锚若用按下点，「点按带
 *   小拖动后在原按下点重按」会把详情挪过去再收，违反「要什么」第 1 条。
 * - 移动冲账与按下冲账同一路径：恰一条 SynthOut(held)、held 清空、不武装
 *   点击吞灭（#440 常显支从头到尾不武装——移动不是手势事件，更无从武装）。
 * - 冲账后 held 已空：后续杂散 IDLE move/up/tick 与紧接着的 onDown 都不再
 *   产出第二条 SynthOut（与 #440「冲账只一次」同纪律）。
 *
 * 时钟通道与既有纪律同（TouchGestureModelTest 类头）：合成 timerMs，不读真
 * 实时间不 sleep；target 用小匿名对象令牌。常显支的建立（轻点 →
 * SynthOverPersistent）在每条用例里作前提铺设，其契约本体由
 * TouchGesturePersistentTest 钉死，此处不重钉。
 */
class TouchGestureMoveDismissTest {
	public function new() {}

	// 保持详情时收到非手势期的移动 → 恰一条 SynthOut(held)（// issue #469
	// 测试节原文第一条）；随后同一位移再来一条移动不再产出（held 已消费）、
	// 杂散 up/tick 不产出（#440 防御面延伸）、点击吞灭从头到尾不武装
	public function test_idle_move_flushes_held_exactly_once_and_stays_silent() {
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "先轻点出详情（前提铺设）");
		// 手指没有按着 + held 非空 + 位置不同（100,100 → 300,200）的移动：
		// 立即按 held 冲账同一路径收起
		model.onMove(300, 200, 1200);
		Assert.same([SynthOut(landA)], model.drainActions(),
			"非手势期移动恰一条 SynthOut(held)（// issue #469——先MOVE后DOWN的原生序里详情不能跟手跳位）");
		model.onMove(400, 200, 1250);
		Assert.same([], model.drainActions(), "冲账只一次——held 已清空，再移动不产出");
		model.onUp(1300);
		Assert.same([], model.drainActions(), "杂散 IDLE up 不产出（#440 防御面不动）");
		model.tick(99999);
		Assert.same([], model.drainActions(), "杂散 IDLE tick 不产出");
		Assert.isFalse(model.consumeClickSuppression(), "移动冲账不武装吞灭——#440 常显支不吞点击的纪律不动");
	}

	// 接着 onDown 不再产出第二条（// issue #469 测试节原文「随后的 onDown
	// 因为 held 已清空，不会再收一次」）：移动已冲账的序列里，下一次按下
	//（任意目标）零冲账产出，新手势自己的判定照旧
	public function test_down_after_move_flush_does_not_flush_again() {
		var landA = {};
		var other = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "先轻点出详情");
		model.onMove(300, 200, 1200);
		Assert.same([SynthOut(landA)], model.drainActions(), "移动已冲账");
		model.onDown(300, 200, other, 1300);
		Assert.same([], model.drainActions(),
			"接着的 onDown 不再产出第二条 SynthOut(held)（// issue #469 测试节原文）");
		model.onUp(1400);
		Assert.same([SynthOut(other)], model.drainActions(), "新手势是普通短点：自己的补发 out 照旧（与 #440 形态不串）");
	}

	// 坐标没变的移动不收起（// issue #469 测试节原文）：详情保持到下一次
	// 按下才由 onDown 冲账（#440 原路径不动——同一点重按的原生序里没有归位
	// 移动或有移动但坐标不变，收起仍归按下）。本用例前半是负断言（移动不
	// 产出），修复前的模型 IDLE move 本就零产出——前半在两态下皆绿，红面
	// 由同文件其余用例承担；它不是回归守卫，是「同位不收」的规格钉
	public function test_same_position_idle_move_does_not_flush_but_down_still_does() {
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "先轻点出详情");
		model.onMove(100, 100, 1200);
		Assert.same([], model.drainActions(),
			"坐标没变的移动不收起（// issue #469 测试节原文——「位置与上次触点不同」才收）");
		model.onDown(100, 100, landA, 2000, true);
		Assert.same([SynthOut(landA)], model.drainActions(), "详情保持到按下——onDown 冲账路径不动");
		model.onUp(2100);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "重按同一块地再显（#440 重按形态不串）");
	}

	// 「上次触点」的实现化锚（类头裁决登记）：点按带容差内小拖动（100,100
	// 按下、拖到 105,102 抬起）后，「上次触点」是最后的移动位 105,102 不是
	// 按下点 100,100——移到 105,102 不收；移回 100,100 反而收（位移虽小但
	// 严格不等，收起在按下之前，详情全程不挪位——「要什么」第 1 条）。本
	// 用例后段（移回按下点冲出 SynthOut）修复前必红
	public function test_anchor_is_last_fed_position_not_down_position() {
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onMove(105, 102, 1040); // 容差内（欧氏 ≈ 5.4 < 10），手势不取消
		model.onUp(1050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "带小拖动的轻点照常出详情");
		model.onMove(105, 102, 1200);
		Assert.same([], model.drainActions(), "移到「上次触点」（最后的移动位）不收");
		model.onMove(100, 100, 1250);
		Assert.same([SynthOut(landA)], model.drainActions(),
			"移回按下点反而收——锚是最后喂入位不是按下点（类头裁决登记，红面在此）");
	}

	// 没有保持详情时移动不产出任何动作（// issue #469 测试节原文）：两情形
	// ——全新模型（从未有点按）与常显详情已被按下冲账消费后。负断言性质：
	// 修复前 IDLE move 零产出同样满足——它不是回归守卫（红面在同文件其余
	// 用例），是「无 held 不收」的规格钉
	public function test_idle_move_without_held_produces_nothing() {
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onMove(300, 200, 1000);
		Assert.same([], model.drainActions(), "从未有点按：IDLE 移动无输出");
		var landA = {};
		var other = {};
		model.onDown(100, 100, landA, 2000, true);
		model.onUp(2050);
		Assert.same([SynthOverPersistent(landA)], model.drainActions(), "轻点出详情");
		model.onDown(300, 200, other, 3000);
		Assert.same([SynthOut(landA)], model.drainActions(), "按下冲账消费 held（#440 原路径）");
		model.onUp(3100);
		model.drainActions(); // 普通短点自己的 out 取走
		model.onMove(500, 500, 3200);
		Assert.same([], model.drainActions(), "held 已被按下消费后：IDLE 移动同样无输出");
	}

	// 按下后的移动照旧走原来的分支（// issue #469 测试节原文）：常显手势
	// 内容差内移动静默、移出容差取消无输出且不记 held（拖动不显示详情，
	// #440 行为表行 5 不动）；普通长按手势的容差内移动与 HOVER 判定同样
	// 不串。本用例是稳定性钉——新分支只许长在 IDLE 态上，手势期路径一字
	// 不动（修复前后皆绿；若 implement 把冲账分支错放到手势期路径上，由
	// 既有 TouchGesturePersistentTest/TouchGestureModelTest 的全绿把守，
	// 本条做本issue语境内的点名钉）
	public function test_in_gesture_moves_keep_original_branches() {
		var landA = {};
		var model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, 10);
		model.onDown(100, 100, landA, 1000, true);
		model.onMove(105, 102, 1040); // 容差内
		Assert.same([], model.drainActions(), "手势期容差内移动静默（原分支不动）");
		model.onMove(115, 100, 1100); // 15 > 容差 10，移出取消
		Assert.same([], model.drainActions(), "手势期移出容差：取消无输出（拖动不显示详情，#440 不动）");
		model.onUp(1200);
		Assert.same([], model.drainActions(), "取消后抬起无输出");
		var next = {};
		model.onDown(50, 50, next, 2000);
		Assert.same([], model.drainActions(), "未记 held——下一次按下无冲账（#440 取消形态不串）");
	}
}
