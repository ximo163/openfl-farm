package shim;

// —— issue #185：启动失败/卡住不再黑屏——启动看门狗 + 「网络异常，请重试」
// 层的纯状态机 ——
// 为什么在 shim/：真机后端无响应时启动链黑屏（2026-12-04 所有者实测），所有者
// 裁决「应该提示网络异常并让用户重试」。原版对启动失败只有一种处理：预加载器
// _text 写一行错误文案，重试＝用户在浏览器里刷新页面——手机上没有刷新动作，
// 请求挂住（lime/curl 网络栈，无浏览器兜底超时）也无人收口，于是黑屏。原版
// 没有此逻辑，属登记型 deviation 候选（issue #185 所有者已裁决允许，由
// Claude 代登 spec/deviations.json）。
//
// 本类只装纯逻辑：触发判定 + 看门狗状态机 + 重试闸（单测受测面）。显示层
// （「网络异常」TextField + 重试按钮盖舞台最上层；(a) 类触发时保留下层原版
// 错误文案便于诊断）与计时器/钩子接线归 src/shim/BootRetry.hx（implement
// 交付），不进单测——显示面由 CI 场景与所有者真机验收（断开后端启动 →
// 提示层出现 → 恢复后端点重试 → 能进农场）。
//
// 触发（issue #185 两类，任一即亮提示层）：
// (a) FarmLite 错误分支钩子 onBootError：issue 点名的六个分支
//     -1/-2/-3/-5/-6/ecode（legacy FarmLite.as:85/:92/:96/:120/:183/:113，
//     翻译侧 src/FarmLite.hx:106/:113/:118/:144/:231/:136）各加一行调用并
//     标 PORT-NOTE（issue #185 启动重试 shim 钩子），原版文案与 setSnowslide
//     调用照写不改。-7/-8 不在触发集（issue 未列，且二者不写 _text）：这些
//     形态由 (b) 看门狗兜底——没有 onSceneReady 就到点亮层。
// (b) 看门狗：onBootStart 起 watchdogMs 内没到 onSceneReady 视为卡住；到点
//     判定 >=（恰 T 亮——原版 setTimeout 到点即发同款，src/FarmLite.hx:410
//     第一步 7s 超时先例）。
//
// 两只钟（模型不取真值，一律调用方喂——单测喂合成值，不 sleep）：
// - timerMs（onBootStart/tick）＝As3.getTimer() 运行毫秒（启动链自身计时
//   同源，src/FarmLite.hx:408）——运行毫秒量级小，Int 装得下；
// - wallMs（requestRetry）＝Date 墙钟 epoch 毫秒——snowslide cookie 的 time
//   字段同源（legacy FarmLite.as:245/:250 的 Date.getTime()，翻译侧
//   src/FarmLite.hx:297 写入 Float epoch），10s 窗比较必须同钟。**必须
//   Float**：epoch 毫秒现今 ~1.78e12，cpp 的 32 位 Int 装不下、窄化静默
//   回绕后 `wallMs - time` 恒负、10s 窗永不成立——count>=7 即永久锁死
//   （行为偏离原版且恰落在本 shim 存在的唯一目标 android/cpp 上）。教训
//   见 handbook/lessons/index.md「epoch 毫秒不过 Int32」条（:3102），
//   同族先例 shim.DiagLog.formatLine 的 tsMs:Float（src/shim/DiagLog.hx:170）。
//
// onSceneReady＝场景装配完成（startMain 调 startGame，src/FarmLite.hx:435、
// legacy FarmLite.as:396）：解除看门狗并收层——启动期到此为止，之后的错误/
// 超时不归本单（issue 范围边界：进农场后的网络失败原版有自己的弹窗处理）。
//
// 重试闸 requestRetry：重试按钮＝原版的「刷新页面」，必须受原版防雪崩约束
// （issue 硬要求）。谓词逐字照抄 snowSlide（legacy FarmLite.as:316-329、
// src/FarmLite.hx:355-365）：cookie 缺位放行；count<7 或距上次失败超 10s
// 放行；否则拦——命中不重走 boot、层保持显示改显 SNOWSLIDE_BLOCK_TEXT
// （原版 boot 拦截文案逐字，legacy FarmLite.as:344）。两个原版自带的坑照抄
// 不修（偏差不经 agent 顺手裁决）：
// - 成功启动的复位 cookie 键名是 counter、闸读的是 count
//   （legacy FarmLite.as:101-105 vs :324）→ count 缺位＝undefined：NaN<7 假、
//   time=0 → now-0>10000 真 → 放行；
// - 复位后一次失败走 ++undefined＝NaN（legacy FarmLite.as:249-250；翻译侧
//   src/FarmLite.hx:296 的 As3.floatOf(missing)=NaN 再 +1）→ NaN<7 假 + 窗内
//   → 拦（原版真实行为：成功启动过一次之后，一次失败 + 10s 内刷新即被拦）。
// snowslideCookie 参数是 Cookies.getObject("snowslide") 的快照——模型不碰
// Cookies/SharedObject（单测无 I/O）。静态目标上缺位字段经 As3.floatOf 读
// （NaN 语义），不做 Dynamic 裸比较。
//
// agent 裁决项（PR 说明登记，test/shim/BootRetryModelTest.hx 钉死）：
// - T＝WATCHDOG_MS 25s：issue 建议 20~30s 取中值，须大于真机正常启动耗时，
//   变更须带真机证据（#184 诊断日志落地后可复核）；
// - 迟到就绪让路：看门狗亮起后 boot 若真完成了（挂住的请求拖过 T 才回来），
//   onSceneReady 照样收层——游戏已在装配，盖着「网络异常」违背本单目标；
// - 放行即清层并丢弃旧 deadline：新 deadline 只由下一次 onBootStart 武装
//   （重试后、重走 boot 前的 tick 拿不到旧 deadline，不得误亮）；
// - onBootStart 挂 boot 链真正起跑处（openByFlashVar/snowSlide 两道早退闸
//   之后，src/FarmLite.hx:385 起）：openByFlashVar 停走是原版的正常形态不该
//   配「重试」，snowSlide 早退本就由闸拦、重走 boot 也会在原版闸前被拦。
//
// 状态机内核（implement 落地）：sceneDone 是终点态——场景装配完成后启动期
// 永久结束，此后一切事件不再影响输出（迟到就绪让路裁决的对偶：就绪之后
// 没有「重启中的 boot」可言，重试入口本身只在层亮时可点、层亮又要求
// !sceneDone，闭环）。watchdog 到点只置层、不消费武装——层亮是粘性的，
// 唯一收口是 onSceneReady 或 requestRetry 放行。
class BootRetryModel {
	// —— 常量词表（显示/打点侧与测试共用，防拼写漂移；DiagLog 词表同款纪律）——

	/** 看门狗时长 T（issue #185 agent 自决登记处：建议 20~30s 取中值）。 */
	public static final WATCHDOG_MS:Int = 25 * 1000;

	/** 提示层主文案（issue #185 所有者裁决的文案原文）。 */
	public static final RETRY_PROMPT_TEXT:String = "网络异常，请检查网络后重试";

	/** 提示层重试按钮文案（issue #185）。 */
	public static final RETRY_BUTTON_TEXT:String = "重试";

	/** 防雪闸命中时改显的原版 boot 拦截文案（逐字：legacy FarmLite.as:344、
	 * src/FarmLite.hx:379）。 */
	public static final SNOWSLIDE_BLOCK_TEXT:String = "尊敬的用户：由于当前网络请求失败次数过多，建议您过一段时间后再试。";

	// —— 状态机（事件进、查询出；时序由调用方喂，见类头两只钟）——

	private var _watchdogMs:Int;

	// 看门狗武装位与死线（deadline 只在 armed==true 时有意义）
	private var _armed:Bool;
	private var _deadline:Int;

	// 提示层可见性（唯一的输出之一；亮是粘性的，见类头）
	private var _layer:Bool;

	// 终点态：场景装配完成过，启动期永久结束（见类头 sceneDone 节）
	private var _sceneDone:Bool;

	public function new(watchdogMs:Int) {
		this._watchdogMs = watchdogMs;
		this._armed = false;
		this._deadline = 0;
		this._layer = false;
		this._sceneDone = false;
	}

	/** boot 链起跑（含重试后的重走）：清失败态，按 timerMs+watchdogMs 武装
	 * 看门狗。挂点见类头裁决项（两道早退闸之后）。 */
	public function onBootStart(timerMs:Int):Void {
		if (this._sceneDone) {
			return;
		}
		this._layer = false;
		this._armed = true;
		this._deadline = timerMs + this._watchdogMs;
	}

	/** (a) 触发：FarmLite 错误分支的钩子（code 仅作诊断标签；触发集由挂点
	 * 定，见类头）。 */
	public function onBootError(code:String):Void {
		if (this._sceneDone) {
			return;
		}
		this._layer = true;
	}

	/** 场景装配完成（startMain 调 startGame）：解除看门狗、收层（含看门狗
	 * 亮后的迟到完成）；启动期到此为止。 */
	public function onSceneReady():Void {
		this._sceneDone = true;
		this._armed = false;
		this._layer = false;
	}

	/** 看门狗对时（implement 用 Timer/ENTER_FRAME 喂 getTimer()）。 */
	public function tick(timerMs:Int):Void {
		if (this._sceneDone) {
			return;
		}
		if (this._armed && timerMs >= this._deadline) {
			this._layer = true;
		}
	}

	/** 提示层是否该显示。 */
	public function shouldShowRetryLayer():Bool {
		return this._layer;
	}

	/** 重试闸。放行＝清层、等下一次 onBootStart 重走 boot；命中＝层保持
	 * 显示改显 SNOWSLIDE_BLOCK_TEXT、不重走。谓词语义见类头（snowSlide 逐字
	 * 照抄）。wallMs 是 epoch 毫秒，必须 Float（Int32 装不下，见类头两只钟节）。 */
	public function requestRetry(wallMs:Float, snowslideCookie:Null<Dynamic>):BootRetryDecision {
		// snowSlide 谓词逐字照抄（legacy FarmLite.as:316-329、翻译侧
		// src/FarmLite.hx:355-365）：cookie 缺位放行；count<7 或距上次失败
		// 超 10s 放行；否则拦。缺位字段经 As3.floatOf 读（NaN 语义——原版
		// undefined 参与比较照抄的两个坑见类头；静态目标不做 Dynamic 裸比较）。
		var allow:Bool = true;
		if (snowslideCookie != null) {
			var count:Float = As3.floatOf(Reflect.field(snowslideCookie, "count"));
			var time:Float = As3.floatOf(Reflect.field(snowslideCookie, "time"));
			if (count < 7 || wallMs - time > 10 * 1000) {
				allow = true;
			} else {
				allow = false;
			}
		}
		if (allow) {
			// 放行即清层并丢弃旧 deadline：新死线只由下一次 onBootStart
			// 武装（agent 裁决，见类头）
			this._layer = false;
			this._armed = false;
			return BootRetryDecision.RelaunchBoot;
		}
		return BootRetryDecision.SnowslideBlocked;
	}
}

/** 重试闸裁决。 */
enum BootRetryDecision {
	/** 放行：重走启动链（进程内重来或重启 Activity，implement 裁决并在 PR 说明
	 * 登记理由；无论哪种，防雪闸与看门狗语义不变）。 */
	RelaunchBoot;
	/** 防雪闸命中：不重试，层改显 BootRetryModel.SNOWSLIDE_BLOCK_TEXT。 */
	SnowslideBlocked;
}
