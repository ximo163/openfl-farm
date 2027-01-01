package shim;

import utest.Assert;

/**
 * shim.TouchTipGateModel 准入判定核的纯逻辑契约（// issue #484 要做什么第 1
 * 条：「没有手指按着屏幕时，不显示由 ROLL_OVER 带出的说明……触屏层以更高
 * 优先级监听 TipEvent.TIP_SHOW，没有手指按着、又不是触屏层自己合成的，就
 * 拦下」）。write-tests 阶段对 not-implemented stub 失败。
 *
 * 需求源：issue #484（触屏新增判定核，原版无对应物——期望值出处一律标
 * // issue #484）。规则的两通道分解与「授权须在手指抬起后仍有效」的推导
 * 在 src/shim/TouchTipGateModel.hx 类头（FarmLandsView.hx:948/:906 的异步
 * 详情链是 #440 不误伤面的结构性依据）。
 *
 * 表驱动纪律：feed 序列回放输入、逐行对拍 allowTipShow()。模型不读真实
 * 时间不联网——输入全是事件语义，毫秒概念在本核不存在（长按时长归
 * TouchGestureModel，本核只消费 pump 的合成产出）。
 */
class TouchTipGateModelTest {
	public function new() {}

	// 回放驱动：输入序列逐条喂给新实例，末尾读 allowTipShow。输入字母表：
	// down/up＝手指按下/抬起；over/out＝pump 的合成 over/out（派发前喂）
	private static function replay(inputs:Array<String>):Bool {
		var model = new TouchTipGateModel();
		for (input in inputs) {
			switch (input) {
				case "down": model.onFingerDown();
				case "up": model.onFingerUp();
				case "over": model.onSynthOver();
				case "out": model.onSynthOut();
			}
		}
		return model.allowTipShow();
	}

	// 准入主表（// issue #484 要做什么第 1 条原文「没有手指按着、又不是触屏
	// 层自己合成的，就拦下」的机器化）：逐行语义在断言行
	public function test_allow_tip_show_rule_table() {
		var cases:Array<{name:String, inputs:Array<String>, expect:Bool}> = [
			{
				// 缺陷链末端落点：窗口关闭后底下控件收到原生 ROLL_OVER 带出的
				// show 到达闸时——无手指、无授权（// issue #484 现象 1）
				name: "初始态（无手指、无授权）拦下——窗口关闭穿透 show 的落点",
				inputs: [],
				expect: false
			},
			{
				// 手指通道：按下期放行——穿透瞬态提示是结构上无法避免的桌面
				// 语义保留面（TouchInput.hx 类头「随按即出、随抬即收」），
				// 它的收编归配对 out 不归本闸
				name: "手指按着放行——按下期穿透瞬态提示不拦",
				inputs: ["down"],
				expect: true
			},
			{
				// 手指通道关：按下又抬起、全程无合成 over——普通轻点后回到
				// 无手指无授权态，窗口关闭穿透 show 落点同初始态
				name: "按下抬起后拦下——普通轻点不留下授权",
				inputs: ["down", "up"],
				expect: false
			},
			{
				// 授权通道：合成 over 开授权——长按到点/常显轻点 pump 派发链
				// 上同步 showTip 的放行面
				name: "合成 over 后放行——触屏层自己合成的 show 不拦",
				inputs: ["over"],
				expect: true
			},
			{
				// 授权冲账：配对的合成 out 关授权——out 之后到达的 show 已被
				// 配对的 ROLL_OUT→hideTip 收编，重显的是死提示，拦下无损
				name: "合成 over 再配对 out 后拦下——授权随配对冲账关闭",
				inputs: ["over", "out"],
				expect: false
			},
			{
				// #440 不误伤面的核心：授权**在手指抬起后仍有效**——常显轻点
				// 的合成 over 在抬起瞬 pump（down 态入内、up 态内产出），异步
				// 详情链的 TIP_SHOW 晚于整次手势到达闸
				name: "按下→抬起→合成 over（常显时序）后放行——授权独立于手指态",
				inputs: ["down", "up", "over"],
				expect: true
			},
			{
				// 常显全程：over 开授权后手指抬起（常显 over 在抬起瞬产出、
				// 之后已无手指事件）——授权不被 onFingerUp 顺手关掉；
				// 直到下一次按下的冲账 out 到来才关
				name: "over 后手指抬起授权仍开——抬起不是冲账点",
				inputs: ["down", "over", "up"],
				expect: true
			},
			{
				// 常显收起全链：下一次按下先产冲账 out——授权关闭，此后到达
				// 的 show 落回拦下面（旧详情已被收编，迟到的 show 是死提示）。
				// 末尾补配对的抬起：终态手指已离屏才是对授权态的无遮蔽查询
				// ——手指仍按着时手指通道恒开，拦下面根本测不到授权已关
				//（review-tests round 1 驳回点：缺这发 up 终态手指按着，
				// 按本表第 2 行钉死的手指通道正确答案恒 true，与 expect
				// false 自相矛盾）
				name: "授权期后冲账 out 关闭——下一次按下的收起是唯一冲账口",
				inputs: ["down", "up", "over", "down", "out", "up"],
				expect: false
			}
		];
		for (c in cases) {
			Assert.equals(c.expect, replay(c.inputs), c.name + "（// issue #484）");
		}
	}

	// 防御位幂等（wiring 喂养的健壮面）：重复 down/up 不改变语义——多指/杂散
	// 事件在 spec 未批准面，本核只钉「不炸、不串态」（输入表自决，裁决登记）
	public function test_idempotent_inputs_do_not_corrupt_state() {
		var model = new TouchTipGateModel();
		model.onFingerDown();
		model.onFingerDown();
		Assert.isTrue(model.allowTipShow(), "重复 down 仍在手指按着态（// issue #484 手指通道）");
		model.onFingerUp();
		model.onFingerUp();
		Assert.isFalse(model.allowTipShow(), "重复 up 后回到拦下面（手指已离屏）");
		model.onSynthOver();
		model.onSynthOver();
		Assert.isTrue(model.allowTipShow(), "重复 over 授权仍开（配对冲账前不重复计）");
		model.onSynthOut();
		Assert.isFalse(model.allowTipShow(), "out 后授权关闭");
		model.onSynthOut();
		Assert.isFalse(model.allowTipShow(), "重复 out 幂等——不产生负账");
	}
}
