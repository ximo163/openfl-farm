package shim;

/**
 * shim.TouchTipGateModel —— 触屏「悬停提示准入闸」的纯判定核（// issue #484
 * 的纯逻辑面；TIP_SHOW 的监听/拦截/抑制、TIP_HIDE 联动收编、事件接线全归
 * TouchInputRuntime（#321 以来触屏层接线的唯一实例入口），不进单测）。
 *
 * 为什么在 shim/：桌面 Flash 有真指针，悬停出 Tip 的配对（ROLL_OVER 出、
 * ROLL_OUT 收）天然完备；触屏上 openfl 的原生 ROLL_OVER 不可拦截
 *（TouchInput.hx 类头拦截设计第 1 条——__dispatchTarget 只 at-target
 * 派发、无捕获阶段），于是**没有手指按着时**窗口关闭露出底下控件也会收到
 * 原生 ROLL_OVER → showTip 出说明，而手指早已抬起、永不产生配对的
 * ROLL_OUT——说明一直残留（issue #484 现象 1，所有者 2026-12-29 自动测试
 * run 52522446062：商店买完东西关窗后「幸运数字3 预计所得：340」等说明
 * 不再消失）。原版没有此逻辑（桌面无此形态），属 deviation 候选，登记在
 * implement 交付的 TouchInput.hx 头注，本模型只是被它消费的判定核。
 *
 * 本类只装纯逻辑：准入判定（单测受测面，契约由 test/shim/
 * TouchTipGateModelTest.hx 钉死）。
 *
 * —— 输入（wiring 喂，模型不读事件、不读真实时间）——
 * - onFingerDown()/onFingerUp()：手指按下/抬起。wiring 在 stage 捕获优先位
 *   的 MOUSE_DOWN/MOUSE_UP 入口喂（m_gestureActive 的镜像面——捕获位先于
 *   同事件后段的 over/out 过渡跑，原生穿透 show 到达闸时手指状态已就位）。
 *   单指语义与手势判定核同款（多指是 spec 未批准面，与 TouchGestureModel
 *   类头同纪律不钉）。
 * - onSynthOver()/onSynthOut()：触屏层 pump 泵出合成 over/out 时喂
 *   （SynthOver 与 #440 的 SynthOverPersistent 同喂 onSynthOver——准入语义
 *   不区分长按支与常显支）。**必须在派发前喂**：合成派发链上的监听同步
 *   showTip 时准入状态须已就位（m_tipFollowWindow 置位先于派发的同款纪律，
 *   TouchInputRuntime.hx pump 先例）。离树兜底跳过的冲账 SynthOut 照样喂
 *   ——hideTip 兜底已收详情，授权不能跟着悬案残留。
 *
 * —— 查询 ——
 * - allowTipShow()：wiring 在 TIP_SHOW 拦截点 consult。true = 放行；
 *   false = 拦下（拦下的接线动作——stopImmediatePropagation 与 TIP_HIDE
 *   联动——归 implement，模型只产判定）。
 *
 * —— 准入规则（// issue #484 要做什么第 1 条原文的机器化）——
 * issue 原文：「触屏层以更高优先级监听 TipEvent.TIP_SHOW，**没有手指按着、
 * 又不是触屏层自己合成的**，就拦下」。机器面两通道或允：
 * 1. **手指按着**（onFingerDown 后、onFingerUp 前）→ 放行。按下期的原生
 *    穿透瞬态提示是结构上无法避免的桌面语义保留面（TouchInput.hx 类头
 *    拦截设计第 1 条净效果登记「提示随按即出、随抬/随移即收」——抬起/
 *    移出的配对 out 收编它，不属本闸要灭的对象）。
 * 2. **合成授权开着**（onSynthOver 后、配对的 onSynthOut 前）→ 放行。
 *    授权必须**在手指抬起后仍然有效**：FarmLandsView 的详情链是异步的—
 *    —合成 ROLL_OVER 的捕获监听只启动 100ms 延时器（FarmLandsView.hx:948
 *    capture → :659 `new Timer(100, 1)` → :906 onMouseOverTimer 才
 *    showTip），TIP_SHOW 到达闸时手指已抬起、合成派发早已结束——没有这条
 *    通道，#440 的轻点常显详情会被本闸亲手掐死（issue 原文「不能误伤：
 *    点地块显示并保持的详情」）。
 *    授权冲账点＝配对的合成 out：out 之后到达的 show 反正已被配对的
 *    ROLL_OUT → hideTip 收编（重显的是死提示），拦下无损——长按支在
 *    抬起的同一 pump 内 over 授权即被 out 关闭、常显支在下一次按下的
 *    冲账 out 关闭，两支的机器面统一。
 * 两通道皆否 → 拦下：没有手指、又不是触屏层自己合成的——窗口关闭露出
 * 底下控件收到的原生 ROLL_OVER 带出的 show 正落此格（issue 现象 1 的
 * 缺陷链末端）。
 *
 * —— 实现形态（implement 登记）——
 * 两个布尔即足：m_fingerDown（手指通道）与 m_synthAuthorized（合成授权）。
 * 授权是**配对口**语义不是计数器——配对的生产/消费面在 TouchGestureModel
 * 的合成指令队列（over 唯一产出点、out 唯一冲账点），重复喂入（杂散
 * down/up/over/out）不改变语义，幂等防御位契约钉在测试
 * test_idempotent_inputs_do_not_corrupt_state。
 */
class TouchTipGateModel {
	// 手指通道（规则 1）：onFingerDown 置真、onFingerUp 置假——按下期的原生
	// 穿透瞬态提示放行（它的收编归配对 out，不属本闸要灭的对象）
	private var m_fingerDown:Bool;

	// 合成授权（规则 2）：onSynthOver 置真、配对的 onSynthOut 置假——授权在
	// 手指抬起后仍然有效（#440 常显的异步详情链，TIP_SHOW 晚于整次手势到达）
	private var m_synthAuthorized:Bool;

	public function new() {
		m_fingerDown = false;
		m_synthAuthorized = false;
	}

	/** 手指按下（wiring 在 stage 捕获优先位的 MOUSE_DOWN 入口喂）。 */
	public function onFingerDown():Void {
		m_fingerDown = true;
	}

	/** 手指抬起（MOUSE_UP 入口喂；先于同次 pump 的合成派发——合成 out 的
	 * buttonDown=false 与原生「抬后的 out」同形的既有纪律镜像）。 */
	public function onFingerUp():Void {
		m_fingerDown = false;
	}

	/** pump 泵出合成 over（SynthOver/SynthOverPersistent 同喂），**派发前**喂。 */
	public function onSynthOver():Void {
		m_synthAuthorized = true;
	}

	/** pump 泵出合成 out，**派发前**喂；离树兜底跳过的冲账 out 照样喂。 */
	public function onSynthOut():Void {
		m_synthAuthorized = false;
	}

	/** TIP_SHOW 拦截点的准入判定（规则见类头）：true = 放行，false = 拦下。 */
	public function allowTipShow():Bool {
		return m_fingerDown == true || m_synthAuthorized == true;
	}
}
