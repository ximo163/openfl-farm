package shim;

import shim.BootRetryModel.BootRetryDecision;
import utest.Assert;

/**
 * shim.BootRetryModel（issue #185：启动失败/卡住不再黑屏）的纯逻辑契约：
 * 触发判定（六个错误分支即亮）、看门狗状态机（T 到点亮/场景装配解除/重试
 * 重武装）、重试闸（原版防雪崩 snowSlide 照常约束重试）。write-tests 阶段，
 * 对 throw stub 失败。
 *
 * 被测是谁：shim 自建的启动看门狗状态机——原版没有此逻辑（原版对启动失败
 * 只有「预加载器 _text 写一行错误文案」，重试＝用户在浏览器刷新页面，手机上
 * 不存在），行为需求以 issue #185 为准（所有者 2026-12-04 裁决），出处标
 * // issue #185；重试闸的谓词、阈值、拦截文案是原版行为，出处标 legacy。
 * 显示层（提示 TextField + 重试按钮盖最上层、(a) 类触发时保留下层原版错误
 * 文案）、FarmLite 六分支的一行钩子、真实计时器归 implement 的
 * src/shim/BootRetry.hx + CI 场景/所有者真机验收，不进单测。
 *
 * nodeboot 场景（tools/scenarios/boot-fail.json）不做，理由（issue 明示
 * 「夹具能力不够时……跳过，不强求」，PR 说明登记）：夹具是静态文件分档应答
 * （tools/nodeboot/nodeboot.mjs:128-164），无 5xx/不应答/中途恢复语义；且
 * 失败启动永不置 __openflFarmReady（就绪标记，nodeboot.mjs:532-544），场景
 * 运行器「先就绪再驱动」的前提（handbook/architecture/scenario-runner.md）
 * 不成立——补齐要新造失败注入 + 就绪旁路 + 提示层观察通道 + 夹具恢复一整套
 * 协议，动的是全部现存场景与 CI 门禁共用的驱动基建。真机链路（断开后端启动
 * → 提示层出现 → 恢复后端点重试 → 能进农场）由所有者按 issue 验收。
 *
 * 两只钟（模型不读真实时间，全部由本测试喂合成值——测试不 sleep）：
 * - onBootStart/tick 的 timerMs＝As3.getTimer() 运行毫秒（启动链自身计时
 *   同源，src/FarmLite.hx:408）——运行毫秒量级小，Int 装得下；
 * - requestRetry 的 wallMs＝Date 墙钟 epoch 毫秒——snowslide cookie 的 time
 *   字段同源（legacy FarmLite.as:245/:250 的 Date.getTime()，翻译侧
 *   src/FarmLite.hx:297 写入 Float epoch），10s 窗比较必须同钟。**Float 通道**：
 *   epoch 毫秒现今 ~1.78e12，cpp 的 32 位 Int 装不下——窄化静默回绕后
 *   `wallMs - time` 恒负、10s 窗永不成立，count>=7 即永久锁死（原版是 10 秒，
 *   行为偏离恰落在本 shim 存在的唯一目标 android/cpp 上）。教训
 *   handbook/lessons/index.md「epoch 毫秒不过 Int32」条（:3102），同族先例
 *   shim.DiagLog.formatLine 的 tsMs:Float（src/shim/DiagLog.hx:170）。本测试
 *   一律喂真实量级 epoch 值（EPOCH_2026_01_01）钉死数值域——玩具量级在 eval
 *   上宽窄都过，测不出窄化陷阱。
 */
class BootRetryModelTest {
	public function new() {}

	/** 真实量级 epoch 毫秒（Float，2026-01-01T00:00:00Z）——snowslide cookie 的
	 * time/wallMs 数值域钉死用（见类头两只钟节）；double 53 位尾数下毫秒级精确，
	 * ±11000 等窗内偏移无舍入。 */
	private static final EPOCH_2026_01_01:Float = 1767225600000.0;

	// —— 常量词表（模型承载、显示/打点侧共用防拼写漂移，DiagLog 词表同款纪律）——

	// issue #185 所有者裁决的提示层文案原文（「网络异常，请检查网络后重试」+
	// 「重试」按钮）
	public function test_prompt_and_button_wording() {
		Assert.equals("网络异常，请检查网络后重试", BootRetryModel.RETRY_PROMPT_TEXT);
		Assert.equals("重试", BootRetryModel.RETRY_BUTTON_TEXT);
	}

	// 防雪闸命中时改显的原版 boot 拦截文案逐字（legacy FarmLite.as:344、
	// src/FarmLite.hx:379）
	public function test_snowslide_block_text_is_original_verbatim() {
		Assert.equals("尊敬的用户：由于当前网络请求失败次数过多，建议您过一段时间后再试。",
			BootRetryModel.SNOWSLIDE_BLOCK_TEXT);
	}

	// T 登记处（issue #185：agent 自决，建议 20~30s、须大于真机正常启动耗时）
	// 取中值 25s；边界语义与 test_watchdog_trips_at_deadline_not_before 同判
	public function test_registered_watchdog_T_is_25s_mid_of_suggested_range() {
		Assert.equals(25000, BootRetryModel.WATCHDOG_MS);
		var model = new BootRetryModel(BootRetryModel.WATCHDOG_MS);
		model.onBootStart(0);
		model.tick(24999);
		Assert.isFalse(model.shouldShowRetryLayer());
		model.tick(25000);
		Assert.isTrue(model.shouldShowRetryLayer());
	}

	// —— (b) 看门狗状态机 ——

	// 未起跑不亮、未武装的 tick 不亮（防御位：deadline 只由 onBootStart 武装）
	public function test_fresh_model_never_shows_layer_and_unarmed_tick_cannot_trip() {
		var model = new BootRetryModel(10000);
		Assert.isFalse(model.shouldShowRetryLayer());
		model.tick(999999999);
		Assert.isFalse(model.shouldShowRetryLayer());
	}

	// (b) 到点判定：T-1 不亮、恰 T 亮（>=；setTimeout 到点即发同款，
	// src/FarmLite.hx:410 第一步 7s 超时先例）
	public function test_watchdog_trips_at_deadline_not_before() {
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.tick(9999);
		Assert.isFalse(model.shouldShowRetryLayer());
		model.tick(10000);
		Assert.isTrue(model.shouldShowRetryLayer());
	}

	// 正常启动全程不亮（issue 完成标准）：场景装配完成（startMain 调 startGame，
	// src/FarmLite.hx:435）即解除看门狗，之后任何 tick 不亮
	public function test_scene_ready_disarms_watchdog() {
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.tick(5000); // 启动途中对时，未到点
		Assert.isFalse(model.shouldShowRetryLayer());
		model.onSceneReady();
		model.tick(100000000);
		Assert.isFalse(model.shouldShowRetryLayer());
	}

	// 迟到就绪让路（agent 裁决）：挂住的请求拖过 T 才回来、boot 真完成了——
	// 游戏已在装配，提示层必须让路，之后的 tick 也不许再亮
	public function test_late_scene_ready_after_watchdog_trip_dismisses_layer() {
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.tick(10000);
		Assert.isTrue(model.shouldShowRetryLayer());
		model.onSceneReady();
		Assert.isFalse(model.shouldShowRetryLayer());
		model.tick(20000);
		Assert.isFalse(model.shouldShowRetryLayer());
	}

	// —— (a) 错误分支触发 ——

	// issue #185 触发清单六个分支，任一进入即亮、不等 tick（分支出处：
	// legacy FarmLite.as:85(-1)/:92(-2)/:96-98(ecode)/:120(-3)/:183(-5)/
	// :113(-6)，翻译侧 src/FarmLite.hx:106/:113/:118/:144/:231/:136）；亮后
	// 到点 tick 不收层
	public function test_each_boot_error_branch_shows_layer_immediately() {
		for (code in ["-1", "-2", "-3", "-5", "-6", "ecode"]) {
			var model = new BootRetryModel(10000);
			model.onBootStart(0);
			model.onBootError(code);
			Assert.isTrue(model.shouldShowRetryLayer(), 'code=${code} 应即亮提示层');
			model.tick(99999); // 已亮后到点 tick 不收层
			Assert.isTrue(model.shouldShowRetryLayer(), 'code=${code} 亮后 tick 不得收层');
		}
	}

	// 范围边界（issue：只管启动期，进农场之前）：场景装配完成后的错误不归
	// 本单（进农场后的网络失败原版有自己的弹窗），不亮层
	public function test_error_after_scene_ready_is_out_of_scope() {
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.onSceneReady();
		model.onBootError("-3");
		Assert.isFalse(model.shouldShowRetryLayer());
	}

	// —— 重试闭环 ——

	// 放行（重走 boot）即清层并丢弃旧 deadline：重试后、新 boot 起跑前的 tick
	// 拿不到旧 deadline（不得误亮）；看门狗从新 onBootStart 重新武装
	public function test_allowed_retry_clears_layer_and_rearms_from_new_boot_start() {
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.onBootError("-1");
		Assert.isTrue(model.shouldShowRetryLayer());
		Assert.equals(BootRetryDecision.RelaunchBoot, model.requestRetry(EPOCH_2026_01_01, null));
		Assert.isFalse(model.shouldShowRetryLayer());
		model.tick(50000); // 旧 deadline(0+10000) 已丢弃，未重新起跑不得亮
		Assert.isFalse(model.shouldShowRetryLayer());
		model.onBootStart(60000); // 重走 boot
		model.tick(69999);
		Assert.isFalse(model.shouldShowRetryLayer());
		model.tick(70000); // 新 deadline 60000+10000
		Assert.isTrue(model.shouldShowRetryLayer());
	}

	// 重走 boot 后再失败：(a) 触发照常生效（新一轮失败重新亮层）
	public function test_error_after_reboot_triggers_layer_again() {
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.onBootError("-6");
		Assert.isTrue(model.shouldShowRetryLayer());
		Assert.equals(BootRetryDecision.RelaunchBoot, model.requestRetry(EPOCH_2026_01_01, null));
		model.onBootStart(1000);
		model.onBootError("-3");
		Assert.isTrue(model.shouldShowRetryLayer());
	}

	// —— 重试闸：原版防雪崩 snowSlide 照常约束（issue 硬要求）——

	// 谓词逐字照抄 legacy FarmLite.as:316-329（阈值 7、10s 窗、cookie 缺位
	// 放行、严格 > 的恰 10s 边界）；复位 cookie 的 counter 键名坑与复位后
	// ++undefined=NaN 坑都是原版自带，照抄不修。wallMs/cookie.time 一律真实
	// 量级 epoch 毫秒（见类头：Float 数值域钉死，玩具量级测不出 Int32 窄化陷阱）
	public function test_snowslide_gate_table() {
		var wall:Float = EPOCH_2026_01_01; // 墙钟 epoch 毫秒（与 cookie.time 同钟）
		var cases:Array<{cookie:Null<Dynamic>, expected:BootRetryDecision, why:String}> = [
			{cookie: null, expected: BootRetryDecision.RelaunchBoot, why: "cookie 缺位放行（legacy FarmLite.as:318-320）"},
			{cookie: {"count": 1, "time": wall}, expected: BootRetryDecision.RelaunchBoot, why: "count=1<7 放行"},
			{cookie: {"count": 6, "time": wall}, expected: BootRetryDecision.RelaunchBoot, why: "count=6<7，阈值 7 前一路放行"},
			{cookie: {"count": 7, "time": wall}, expected: BootRetryDecision.SnowslideBlocked, why: "count=7 且 10s 窗内，拦"},
			{cookie: {"count": 99, "time": wall}, expected: BootRetryDecision.SnowslideBlocked, why: "超阈值照拦"},
			{cookie: {"count": 7, "time": wall - 9999}, expected: BootRetryDecision.SnowslideBlocked, why: "距上次失败 9999ms，10s 窗内拦"},
			{cookie: {"count": 7, "time": wall - 10000}, expected: BootRetryDecision.SnowslideBlocked, why: "恰 10s 边界：原版是严格 > 10*1000（legacy FarmLite.as:324），仍拦"},
			{cookie: {"count": 7, "time": wall - 10001}, expected: BootRetryDecision.RelaunchBoot, why: "窗外放行"},
			// 成功启动的复位形状（legacy FarmLite.as:101-105）：键名 counter ≠ 闸读的
			// count → count 缺位＝undefined：NaN<7 假、time=0 → wall-0>10000 真 → 放行
			{cookie: {"counter": 0, "time": 0}, expected: BootRetryDecision.RelaunchBoot, why: "成功复位的原版坑形状放行"},
			// 复位后一次失败：++undefined＝NaN（legacy FarmLite.as:249-250；翻译侧
			// src/FarmLite.hx:296 As3.floatOf(missing)+1）→ NaN<7 假 + 窗内 → 拦。
			// 原版真实行为：成功启动过一次之后，一次失败 + 10s 内刷新即被拦，照抄
			{cookie: {"counter": 0, "count": Math.NaN, "time": wall - 1000}, expected: BootRetryDecision.SnowslideBlocked, why: "复位后 count 毒化为 NaN，一次失败即拦（原版坑照抄）"}
		];
		for (c in cases) {
			var model = new BootRetryModel(10000);
			model.onBootStart(0);
			model.onBootError("-1");
			Assert.equals(c.expected, model.requestRetry(wall, c.cookie), c.why);
		}
	}

	// 触发来源独立（agent 裁决，钉死闸与触发解耦）：纯看门狗卡住到点亮的层，
	// 点重试同样受原版防雪闸约束——重试按钮＝原版的「刷新页面」（issue 硬要求），
	// 不论层是 (a) 错误分支还是 (b) 看门狗亮的
	public function test_watchdog_only_trigger_is_also_gated_by_snowslide() {
		var wall:Float = EPOCH_2026_01_01;
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.tick(10000); // 纯看门狗触发：无错误分支钩子
		Assert.isTrue(model.shouldShowRetryLayer());
		Assert.equals(BootRetryDecision.SnowslideBlocked,
			model.requestRetry(wall, {"count": 7, "time": wall - 1000}));
		Assert.isTrue(model.shouldShowRetryLayer()); // 命中保持，与 (a) 触发同待遇
		Assert.equals(BootRetryDecision.RelaunchBoot,
			model.requestRetry(wall, {"count": 6, "time": wall - 1000}));
		Assert.isFalse(model.shouldShowRetryLayer());
	}

	// issue 的原话「7 次失败内 10 秒」端到端：cookie 按 setSnowslide 逐字演进
	// （legacy FarmLite.as:243-260：无记录 {count:1,time:now}，有记录 ++count、
	// time=now——真实演进在 FarmLite.setSnowslide/src/FarmLite.hx:292-305，本
	// 测试侧复刻只为喂闸），7 连败后第 7 次重试被拦
	public function test_seven_rapid_failures_block_the_seventh_retry() {
		var model = new BootRetryModel(60000); // 看门狗不参与本判（T 放大，无 tick）
		var cookie:Null<Dynamic> = null;
		for (i in 1...8) {
			var wall:Float = EPOCH_2026_01_01 + i * 1000; // 每轮 +1s，7 轮全程在 10s 窗内
			cookie = evolveSnowslide(cookie, wall); // 本轮失败分支的 setSnowslide（同 wall）
			model.onBootStart(0); // 上一轮重试放行后重走 boot（对时值不参与本判）
			model.onBootError("-1"); // 本轮失败
			var decision = model.requestRetry(wall + 100, cookie);
			if (i < 7) {
				Assert.equals(BootRetryDecision.RelaunchBoot, decision, '第${i}次失败后的重试应放行（count=${i}<7）');
			} else {
				Assert.equals(BootRetryDecision.SnowslideBlocked, decision, "第 7 次失败后 count=7 且窗内，应拦");
			}
		}
	}

	// 拦截不永久：命中不重走 boot、层保持显示，等过 10s 窗再点放行并清层——
	// 原版拦截文案「过一段时间后再试」的机器面
	public function test_blocked_retry_keeps_layer_until_window_expires_then_allows() {
		var wall:Float = EPOCH_2026_01_01;
		var model = new BootRetryModel(10000);
		model.onBootStart(0);
		model.onBootError("-1");
		Assert.equals(BootRetryDecision.SnowslideBlocked,
			model.requestRetry(wall, {"count": 7, "time": wall - 1000}));
		Assert.isTrue(model.shouldShowRetryLayer()); // 命中不重走 boot、层保持
		Assert.equals(BootRetryDecision.RelaunchBoot,
			model.requestRetry(wall + 11000, {"count": 7, "time": wall - 1000})); // 窗外
		Assert.isFalse(model.shouldShowRetryLayer()); // 放行即清层
	}

	// setSnowslide 的测试侧复刻（喂闸用；time 字段是 Date.getTime() epoch 毫秒
	// ——legacy FarmLite.as:245/:250 写入、src/FarmLite.hx:297 写入 Float，故本
	// 通道 Float；NaN 语义与翻译侧 src/FarmLite.hx:296 的 As3.floatOf(missing)+1
	// 一致）
	private static function evolveSnowslide(cookie:Null<Dynamic>, wallMs:Float):Dynamic {
		if (cookie != null) {
			return {"count": As3.floatOf(Reflect.field(cookie, "count")) + 1, "time": wallMs};
		}
		return {"count": 1, "time": wallMs};
	}
}
