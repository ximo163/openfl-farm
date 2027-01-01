package shim;

import shim.ViewportRemapModel.ViewportRemapAction;
import utest.Assert;

/**
 * shim.ViewportRemapModel（issue #483：平时窗口尺寸变化后的视口重算判定
 * 核）的纯逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：「窗口变了之后**何时**按**哪个尺寸**重算一次画面」的纯判定
 *（稳定窗防抖、键盘 episode 门、没变不动），不含执行——执行归
 * PlayerBox.remapToWindow（#461 起的第二重入口），画面高度公式单源是
 * PlayerBox.viewportHeightFor（// issue #461 从 install 逐字提取），本
 * 测试用它的现行实现当「直接算」的对照基准，正对应 issue 测试节原文
 * 「最后的画面高度等于直接用 1080 算的结果」。行为需求出处逐条标
 * // issue #483；issue 未指定的边角语义按 write-tests 惯例裁决登记在
 * shim/ViewportRemapModel.hx 类头（裁决单源），注释逐条指回。
 *
 * 归 implement 不进单测的面：KeyboardRestoreRuntime 接线改造（issue 原文
 * 「在现有接线上改，不要另起一套监听」——episode 起止/resize 从既有监听
 * 喂本核）、Remap 动作执行（PlayerBox.remapToWindow）、#if android 闸、
 * 日志落盘（shim.ViewportRemapLog + DiagLog）、install 行落盘点
 *（PlayerBox.install 内）、Event.RESIZE 对 UI 跟随者的通知（issue 要做
 * 什么 4：工具栏/背包栏/右上角图标/窗口居中/场景可拖范围）、rasterScale
 * 宽度变化面（issue 要做什么 5，implement 可按 issue 写成范围外）、真机
 * 连续重开 10 次铺满归所有者侧自动测试（issue 验收：不阻塞合并）。
 *
 * 时钟通道 Int（timerMs = As3.getTimer() 运行毫秒同钟），测试一律喂合成
 * 值，不读真实时间不 sleep（KeyboardRestoreModelTest 同款纪律）。
 */
class ViewportRemapModelTest {
	// 注入的稳定窗时长。issue 原文「等尺寸稳定约 1 秒没有再变化」——具体
	// 注册值是 issue 未指定的 agent 自决项（模型类头），runtime 的取值与
	// 理由归 implement 登记；测试注入 1000 只为驱边界（且让 issue 测试节
	// 「0.6 秒内」的 transient 间距能按原数字镜像），不钉 runtime 注册值
	//（KeyboardRestoreModelTest 注入 DELAY 同款纪律）
	static inline var STABLE:Int = 1000;

	public function new() {}

	// —— 纯函数表驱动（// issue #483 测试节第 1 条原文「纯函数表驱动：
	// 2400×954、2400×1080、2340×1080、1920×1080、宽度不大于 860（不处
	// 理）、高度封顶 800」）——

	// remapHeightFor 表：期望值出处 = PlayerBox.viewportHeightFor 现行公式
	//（// issue #461 从 install 逐字提取的单源，round(windowH/(windowW/
	// 1024))、上限 SCENE_HEIGHT 800）+ install/remapToWindow 现行同门
	// windowW > 860（宽度不大于 860 → null）；门与各行算术注在 why
	public function test_remap_height_table() {
		var cases:Array<{ww:Float, wh:Float, h:Null<Int>, why:String}> = [
			{ww: 2400, wh: 954, h: 407, why: "启动时系统栏未隐藏的读数（issue 现象：屏幕 1080 高、启动读到约 954）：954×1024/2400=407.04→round 407"},
			{ww: 2400, wh: 1080, h: 461, why: "系统栏隐藏后的整屏（1080×1024/2400=460.8→round 461）——954 装了 407 之后窗口变 1080 应重算到此值（白边消失）"},
			{ww: 2340, wh: 1080, h: 473, why: "2340×1080 实机读数（PlayerBox 类头「473 vs 500」同款数字；1080×1024/2340=472.615→round 473）"},
			{ww: 1920, wh: 1080, h: 576, why: "1920×1080 16:9（1080×1024/1920=576 整除）"},
			{ww: 860, wh: 500, h: null, why: "宽度不大于 860（不处理）（issue 表行）——html5/桌面固定盒子 860×500 本身（PlayerBox 类头 PublishSettings），现行门 windowW > 860 恰把它关在门外"},
			{ww: 861, wh: 500, h: 595, why: "门外第一档（现行门 windowW > 860 是开区间，860 不处理而 861 处理）：500×1024/861=594.66→round 595"},
			{ww: 2400, wh: 2000, h: 800, why: "高度封顶 800（issue 表行）：2000×1024/2400=853.33→round 853→cap SCENE_HEIGHT 800"}
		];
		for (c in cases) {
			Assert.equals(c.h, ViewportRemapModel.remapHeightFor(c.ww, c.wh), c.why);
		}
	}

	// 「公式不抄第二份」（模型类头 remapHeightFor 契约）：门外尺寸全部与
	// PlayerBox.viewportHeightFor 现行单源逐值相等——implement 若自写公
	// 式（舍入口径/上限口径任何漂移）即红
	public function test_remap_height_forwards_viewport_formula() {
		var rows:Array<{ww:Float, wh:Float}> = [
			{ww: 2400, wh: 954}, {ww: 2400, wh: 1080}, {ww: 2340, wh: 1080},
			{ww: 1920, wh: 1080}, {ww: 861, wh: 500}, {ww: 2400, wh: 2000},
			{ww: 2273, wh: 1080}
		];
		for (r in rows) {
			Assert.equals(PlayerBox.viewportHeightFor(r.ww, r.wh),
				ViewportRemapModel.remapHeightFor(r.ww, r.wh),
				"remapHeightFor 只装门+转发 viewportHeightFor（" + r.ww + "×" + r.wh + "）");
		}
	}

	// —— issue 测试节第 2 条原文「先 954 后 1080：最后的画面高度等于直接
	// 用 1080 算的结果」——启动按 954 装视口（白边场景的起点），窗口变
	// 1080 后按**最后**的尺寸重算：Remap 载荷三元组逐字钉，画面高度 461
	// 与「直接用 1080 算」（viewportHeightFor 单源）相等
	public function test_954_then_1080_remaps_with_direct_height() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 954);
		model.onWindowResize(2400, 1080, 1000);
		Assert.same([], model.drainActions(), "变化瞬间不重算——稳定窗内不做事（防抖，模型类头 a）");
		model.tick(1999);
		Assert.same([], model.drainActions(), "稳定窗差一毫秒不发（>= 到点边界前一毫秒）");
		model.tick(2000);
		Assert.same([Remap(2400, 1080, 461)], model.drainActions(),
			"稳定满时长按最后尺寸 2400×1080 重算恰一条；画面高度 461=round(1080×1024/2400)——等于直接用 1080 算的结果（issue 测试节第 2 条）");
		Assert.equals(461, PlayerBox.viewportHeightFor(2400, 1080), "对照：直接用 1080 算的结果就是 461（公式单源 viewportHeightFor）");
		model.tick(3000);
		Assert.same([], model.drainActions(), "重算一次后不再重复（已应用=通知尺寸，pending 消失）");
	}

	// —— issue 测试节第 3 条原文「键盘期间的变化不触发；结束后尺寸若有变
	// 化，补算一次」——

	// episode 内的窗口变化只记账：稳定窗到点也不发（episode 内不发、钟不
	// 销——模型类头 b）；episode 结束（onKeyboardClose）时尺寸与已应用不
	// 同，**立即**补算恰一条——不等稳定窗（episode 已把变化护送到结束，
	// 此刻的尺寸就是稳定尺寸）
	public function test_keyboard_episode_blocks_until_close() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onKeyboardOpen();
		model.onWindowResize(2400, 954, 1000);
		model.tick(2000); // 稳定窗早已满——episode 内不发
		model.tick(5000);
		Assert.same([], model.drainActions(), "键盘期间的变化不触发（issue 测试节第 3 条前半）");
		model.onKeyboardClose();
		Assert.same([Remap(2400, 954, 407)], model.drainActions(),
			"结束后尺寸有变化：立即补算恰一次，按记账的最后尺寸 2400×954（画面高度 407 同公式表首行）");
		model.tick(10000);
		Assert.same([], model.drainActions(), "补算一次后不再重复");
	}

	// episode 全程窗口没变：结束后不补算（issue 要做什么 3「尺寸没变就
	// 什么都不做」在 episode 边界的形态）；episode 后的正常变化照常走
	// 稳定窗（补算不是从此直通）
	public function test_keyboard_close_without_change_no_remap() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onKeyboardOpen();
		model.tick(2000);
		model.onKeyboardClose();
		Assert.same([], model.drainActions(), "episode 全程窗口没变：结束不补算");
		model.onWindowResize(2400, 954, 3000);
		model.tick(3999);
		Assert.same([], model.drainActions(), "episode 后的变化照常等稳定窗");
		model.tick(4000);
		Assert.same([Remap(2400, 954, 407)], model.drainActions(), "到点恰一条——补算口不改平时路径的节奏");
	}

	// —— issue 测试节第 4 条原文「相同尺寸重复通知：只算一次」——

	// 同一新尺寸的重复通知（openfl/lime 的 resize 常一串多条同读数）只算
	// 一次；且重复通知**不重置稳定钟**（模型类头规则 2——「没有再变」的
	// 判据是尺寸真变了；若每条重复都重置钟，重算会被无限推迟）
	public function test_duplicate_notifications_remap_once_no_clock_reset() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 954);
		model.onWindowResize(2400, 1080, 1000);
		model.onWindowResize(2400, 1080, 1100); // 重复通知
		model.onWindowResize(2400, 1080, 1900); // 窗尾再来一条重复——若重置钟 deadline 会变 2900
		model.tick(2000);
		Assert.same([Remap(2400, 1080, 461)], model.drainActions(),
			"重复通知不重置稳定钟：deadline 仍是最初变化 t=1000+STABLE——只算一次（issue 测试节第 4 条）");
		model.tick(3000);
		model.tick(10000);
		Assert.same([], model.drainActions(), "之后不再重算");
	}

	// 通知尺寸 == 已应用尺寸（一去一回的终态/重复派发）：全程零产出
	//（issue 要做什么 3「尺寸没变就什么都不做，避免反复触发」）
	public function test_unchanged_size_notification_never_remaps() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 954);
		model.tick(5000);
		Assert.same([], model.drainActions(), "install 基准后无通知：怎么 tick 都零产出");
		model.onWindowResize(2400, 954, 1000); // 与 install 基准相同
		model.onWindowResize(2400, 954, 2000);
		model.tick(3000);
		model.tick(100000);
		Assert.same([], model.drainActions(), "尺寸没变：零产出");
	}

	// —— issue 测试节第 5 条原文「1080 → 954 → 1080 在 0.6 秒内发生：一次
	// 都不重算。954 之后稳定不变：等满时长后重算一次」——

	// 切桌面再回来的 transient（run 53036685643 诊断日志：窗口高 0.3~0.6
	// 秒走 1080→954→1080 一趟）：全程零重算——稳定窗没满就变了，终态又
	// 等于已应用。间距镜像 issue 原文：954 在 t=1000，回 1080 在 t=1600
	//（0.6 秒后）
	public function test_transient_roundtrip_no_remap() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onWindowResize(2400, 954, 1000);
		model.onWindowResize(2400, 1080, 1600);
		model.tick(2600); // 954 的 deadline(2000) 已过、1080 的钟也到点——但终态==已应用，pending 早已消失
		model.tick(10000);
		Assert.same([], model.drainActions(), "1080→954→1080 在 0.6 秒内：一次都不重算（issue 测试节第 5 条前半）");
	}

	// 954 之后稳定不变：等满时长后重算一次（>= 到点即发，KeyboardRestore
	// Model/BootRetryModel 看门狗同款到点语义）
	public function test_954_stable_remaps_once() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onWindowResize(2400, 954, 1000);
		model.tick(1999);
		Assert.same([], model.drainActions(), "等满时长前不重算");
		model.tick(2000);
		Assert.same([Remap(2400, 954, 407)], model.drainActions(),
			"954 稳定满时长：按最后尺寸重算恰一次（issue 测试节第 5 条后半；画面高度 407 同公式表）");
		model.tick(5000);
		Assert.same([], model.drainActions(), "重算一次后不再重复");
	}

	// —— 宽度也不可假定固定（issue 现象第二条线索：同一台模拟器有黑边时
	// 窗口宽 2273、无黑边时 2400，run 52565440145）——

	// 判定核把 (宽,高) 当一个尺寸对：只宽变也算变，重算按**新宽度**算画面
	// 高度（同时也保证日志 win= 读数与 Event.RESIZE 通知面拿到的是新宽度）
	public function test_width_only_change_remaps() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2273, 1080); // 启动避让打孔读到的窄窗
		model.onWindowResize(2400, 1080, 1000); // 避让结束：宽度变、高度没变
		model.tick(2000);
		Assert.same([Remap(2400, 1080, 461)], model.drainActions(),
			"宽度变化也算尺寸变化——按 2400 宽重算，画面高度 461（此前 2273 宽装的是 487=round(1080×1024/2273)，不再有效）");
	}

	// —— 门内宽度（不大于 860）的通知整体忽略（模型类头规则 1：不记账——
	// 记账会让「已应用」漂到从没应用过的尺寸上）。可观察面：被忽略的通知
	// 在键盘 episode 结束时也**无从补算**（若记了账，close 会按 860×500
	// 补算一次 viewportH=null 的荒谬重算）
	public function test_gate_width_notification_ignored_entirely() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onWindowResize(860, 500, 1000); // html5/桌面盒子尺寸的通知——门内
		model.onKeyboardOpen();
		model.onKeyboardClose();
		Assert.same([], model.drainActions(), "门内宽度的通知没记过账：episode 结束也无从补算");
		model.onWindowResize(2400, 954, 2000); // 之后的真实变化照常
		model.tick(2999);
		Assert.same([], model.drainActions(), "到点前一毫秒不发");
		model.tick(3000);
		Assert.same([Remap(2400, 954, 407)], model.drainActions(), "忽略不毒账本：后续变化照常到点重算");
	}

	// —— 稳定钟细节（模型类头规则 3 的另一半，与「重复通知不重置」对照）——

	// 稳定窗内的下一次**真**变化把钟从它自己起算，旧 deadline 不诈尸——
	// 「等没有再变满时长」的时长从最后那次变化起算
	public function test_real_change_restarts_stable_clock() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onWindowResize(2400, 954, 1000); // deadline 2000
		model.onWindowResize(2400, 900, 1500); // 真变了：deadline 应重起为 2500
		model.tick(2000);
		Assert.same([], model.drainActions(), "旧 deadline 2000 不诈尸——真变化重新计时");
		model.tick(2499);
		Assert.same([], model.drainActions(), "新 deadline 前一毫秒不发");
		model.tick(2500);
		Assert.same([Remap(2400, 900, 384)], model.drainActions(),
			"按最后的尺寸 2400×900 重算恰一条：画面高度 384（900×1024/2400=384 整除）");
	}

	// —— episode 幂等（模型类头：wiring 喂 KeyboardRestoreModel 的 episode
	// 起止，输入型 TextField 重复 focusIn 会重复开——重复开不重置什么）——

	public function test_keyboard_open_idempotent() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 1080);
		model.onKeyboardOpen();
		model.onKeyboardOpen(); // 重复派发
		model.onWindowResize(2400, 954, 1000);
		model.onKeyboardClose();
		Assert.same([Remap(2400, 954, 407)], model.drainActions(), "重复开不影响：一次 close 补算恰一条");
		Assert.same([], model.drainActions(), "取空");
	}

	// —— drain 语义（KeyboardRestoreModel.drainActions 同款纪律）——

	// 拷贝语义 + 发生序：两次重算的指令在同一次 drain 里按发生序交付；已
	// 交付的数组不被后续动作串入（实现若返回内部缓冲，后续变化的指令会
	// 串进已交付的数组，消费方的「恰一条」对拍全乱）
	public function test_drain_copy_semantics_and_order() {
		var model = new ViewportRemapModel(STABLE);
		model.onInstalled(2400, 954);
		model.onWindowResize(2400, 1080, 1000);
		model.tick(2000); // 第一条：954→1080
		model.onWindowResize(2400, 900, 2500); // 第二次变化（此时已应用=上一条的 1080）
		model.tick(3500); // 第二条
		var batch = model.drainActions();
		Assert.same([Remap(2400, 1080, 461), Remap(2400, 900, 384)], batch, "按发生序交付两条");
		model.onWindowResize(2400, 1080, 4000);
		model.tick(5000); // 第三条
		model.drainActions(); // 取走
		Assert.same([Remap(2400, 1080, 461), Remap(2400, 900, 384)], batch, "已交付数组不被后续串入（拷贝语义）");
		Assert.same([], model.drainActions(), "一次性取空——不重复交付");
	}
}
