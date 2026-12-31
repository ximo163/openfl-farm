package shim;

import utest.Assert;

/**
 * shim.KeyboardRestoreLog（issue #461：键盘/全屏诊断日志的行渲染单源）
 * 的纯逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：诊断行的**文本渲染与类别/级别词表**——纯函数，不产日志只产
 * 字符串。行为需求出处 // issue #461 要做什么 1 原文：「文本框获得和失去
 * 焦点、窗口大小变化时，各写一行诊断日志，包含窗口宽高、舞台宽高」；
 * 行格式细节（词形/分隔/截断/级别）是 issue 未指定的 agent 自决项，按
 * write-tests 惯例裁决登记在 shim/KeyboardRestoreLog.hx 类头，本测试逐字
 * 钉死。归 implement 不进单测的面：事件采集、落盘时机、DiagLog 接线。
 *
 * 尺寸语义（issue 「窗口宽高、舞台宽高」原文的实现化，裁决登记）：
 * 窗口宽高 = 物理像素（openfl Stage.__resize 同口径 window.width *
 * window.scale——PlayerBox.hx 类头同款）；舞台宽高 = 逻辑像素
 *（stageWidth/stageHeight）。两值并排才能读出「窗口没变但导航栏盖上
 * 来了」（issue 推断的证实/证伪判据：黑边=导航栏高而 win 读数不变 →
 * 窗口未缩小、是全屏状态丢失；win 读数变过又变回 → 窗口真缩放，PlayerBox
 * 需要跟着恢复）。
 */
class KeyboardRestoreLogTest {
	public function new() {}

	// —— 类别与级别词表 ——

	// 类别词（裁决登记：DiagLog 九类别词表的新成员——handbook/architecture/
	// diag-log.md 词表惯例，蛇形小写单词；implement 接线时同步该页）
	public function test_category_is_keyboard() {
		Assert.equals("keyboard", KeyboardRestoreLog.CAT);
	}

	// 级别词表（裁决登记：常态诊断行 DEBUG——审计行「验收链可观测点全在
	// DEBUG 级」既有惯例（LandPickAuditModel 类头）；恢复触发是状态变迁行
	// INFO——bootRetry armed 同款先例，BootRetry.hx:109）
	public function test_level_vocabulary() {
		Assert.equals("DEBUG", KeyboardRestoreLog.LEVEL_EVENT);
		Assert.equals("INFO", KeyboardRestoreLog.LEVEL_RESTORE);
	}

	// —— 行格式（逐字钉；要素出处 // issue #461 要做什么 1，词形裁决登记）——

	// 焦点获得/失去/窗口尺寸变化三行：`<事件名> win=<W>x<H> stage=<W>x<H>`
	// ——窗口宽高在前（物理像素，全屏状态的判据读数），舞台宽高在后（逻辑
	// 像素，PlayerBox 重映射的产出读数）；两对 x 分隔与 DiagLog 行内键值
	// 风格（entryGates pass items=<n> hit=0 mouse=(<x>,<y>)）同族
	public function test_focus_in_line_format() {
		// issue #461 现象的机器读数形态：2340×1080 物理屏 + 重映射逻辑视口
		// 1024×473（PlayerBox.hx 类头「2340×1080 上 473 vs 500」同款数字）
		Assert.equals("focusIn win=2340x1080 stage=1024x473", KeyboardRestoreLog.focusInLine(2340, 1080, 1024, 473));
	}

	public function test_focus_out_line_format() {
		Assert.equals("focusOut win=2340x1080 stage=1024x473", KeyboardRestoreLog.focusOutLine(2340, 1080, 1024, 473));
	}

	public function test_resize_line_format() {
		// 键盘弹出把窗口压矮的形态（adjustResize 假说成立时的读数）：win 高
		// 从 1080 缩到 600，stage 逻辑高随 PlayerBox 公式变 263（600/（2340/
		// 1024）= 262.56 → round 263）——若真机日志出现此行即证实「窗口真缩
		// 放」、PlayerBox 必须跟恢复（issue 要做什么 3）
		Assert.equals("winResize win=2340x600 stage=1024x263", KeyboardRestoreLog.resizeLine(2340, 600, 1024, 263));
	}

	// 恢复触发行：`restore reason=<reason> win=<W>x<H> stage=<W>x<H>`——
	// reason 是 KeyboardRestoreModel.REASON_* 词表原样透传（归因出处：
	// issue 要做什么 2 的两个结束信号，日志必须能区分是哪条路径触发的）
	public function test_restore_line_format() {
		Assert.equals("restore reason=focusOut win=2340x1080 stage=1024x473",
			KeyboardRestoreLog.restoreLine(KeyboardRestoreModel.REASON_FOCUS_OUT, 2340, 1080, 1024, 473));
		Assert.equals("restore reason=windowFocus win=2340x1080 stage=1024x473",
			KeyboardRestoreLog.restoreLine(KeyboardRestoreModel.REASON_WINDOW_FOCUS, 2340, 1080, 1024, 473));
	}

	// —— 数值截断 ——

	// 小数截断（Std.int，裁决登记——LandPickAuditModel 类头「坐标 Std.int
	// 截断：小数噪点无判据价值」同款）：window.width * window.scale 是
	// Float（scale 参与），物理像素读数常带小数尾；stageWidth/stageHeight
	// 本是 Int（隐式升格 Float 入参）不受影响
	public function test_fractional_dims_truncated() {
		Assert.equals("winResize win=2340x1079 stage=1024x472",
			KeyboardRestoreLog.resizeLine(2340.0, 1079.9, 1024.0, 472.9));
		Assert.equals("focusIn win=1080x2340 stage=473x1024",
			KeyboardRestoreLog.focusInLine(1080.4, 2340.6, 473.5, 1024.4));
	}
}
