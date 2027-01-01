package shim;

import utest.Assert;

/**
 * shim.ViewportRemapLog（issue #483：视口重算诊断日志的行渲染单源）的纯
 * 逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：install/重算两行的**文本渲染与类别/级别词表**——纯函数，不
 * 产日志只产字符串。行为需求出处 // issue #483 要做什么 6 原文「install
 * 和每次重算各一行诊断日志：窗口宽高、缩放、画面高度」——**宽度必须在
 * 行里**（issue 现象第二条线索：同一台模拟器窗口宽 2273/2400 也会漂，run
 * 52565440145）；行格式细节（词形/分隔/截断/scale 精度/级别）是 issue 未
 * 指定的 agent 自决项，裁决登记在 shim/ViewportRemapLog.hx 类头，本测试
 * 逐字钉死。归 implement 不进单测的面：落盘时机（install 行在 PlayerBox.
 * install 内、重算行在 runtime 执行 Remap 处——先读数落行后执行动作）、
 * DiagLog 接线、#if android 目标闸。
 *
 * 尺寸语义（与 KeyboardRestoreLogTest 同口径）：窗口宽高 = 物理像素
 *（window.width * window.scale）；画面高度 = 逻辑像素（viewportH——Remap
 * 动作载荷/install 应用结果）。缩放 = viewportHeightFor 公式里真用的
 * scale（windowW/1024）——一行读出「窗口多大、按多大面积铺、画面多高」，
 * 白边/黑边归因（窗口变没变 vs 画面跟没跟）的直接判据。
 */
class ViewportRemapLogTest {
	public function new() {}

	// —— 类别与级别词表 ——

	// 类别词复用 keyboard（裁决登记：不加新类别成员——重算判定核长在
	// 键盘 episode 的接线上（issue 原文「在现有接线上改」），winResize
	// 诊断行本就是 keyboard 族，diag-log.md 十类别计数不动）。值逐字钉
	// 死，且与 DiagLog 词表单源互证——两处漂移即红
	public function test_category_is_keyboard() {
		Assert.equals("keyboard", ViewportRemapLog.CAT);
		Assert.equals(DiagLog.CAT_KEYBOARD, ViewportRemapLog.CAT);
	}

	// 级别词表（裁决登记：install/重算都是状态变迁行——视口被应用/被改，
	// INFO，KeyboardRestoreLog.LEVEL_RESTORE 同款先例；常态事件行仍归
	// KeyboardRestoreLog 的 DEBUG）
	public function test_level_vocabulary() {
		Assert.equals("INFO", ViewportRemapLog.LEVEL_INSTALL);
		Assert.equals("INFO", ViewportRemapLog.LEVEL_REMAP);
		Assert.equals(DiagLog.LEVEL_INFO, ViewportRemapLog.LEVEL_INSTALL);
		Assert.equals(DiagLog.LEVEL_INFO, ViewportRemapLog.LEVEL_REMAP);
	}

	// —— 行格式（逐字钉；要素出处 // issue #483 要做什么 6）——

	// install 行：`install win=<W>x<H> scale=<S> stage=1024x<H>`
	public function test_install_line_format() {
		// issue #483 现象的启动读数：窗口 2400×954（系统栏未隐藏，屏幕
		// 高 1080）、scale=2400/1024=2.34375、画面高 407
		//（954×1024/2400=407.04→round 407，公式单源 viewportHeightFor）
		Assert.equals("install win=2400x954 scale=2.34375 stage=1024x407",
			ViewportRemapLog.installLine(2400, 954, 407));
		// 打孔避让的窄窗形态（issue 现象：宽度也会变——2273 vs 2400）：
		// scale=2273/1024=2.2197265625（整数/1024 二进制精确，Std.string
		// 全精度尾）、画面高 487（1080×1024/2273=486.55→round 487）
		Assert.equals("install win=2273x1080 scale=2.2197265625 stage=1024x487",
			ViewportRemapLog.installLine(2273, 1080, 487));
	}

	// 重算行：`remap win=<W>x<H> scale=<S> stage=1024x<H>`——与 install 行
	// 同尾段（窗口宽高、缩放、画面高度三要素同名同序），只事件名不同：
	// 对拍日志时 grep 两词即可分「启动装的」与「后来重算的」
	public function test_remap_line_format() {
		// #483 修复主场景的行形态：启动按 954 装了 407，窗口稳定变 1080
		// 后重算成 461（1080×1024/2400=460.8→round 461）——白边消失的
		// 直接证据行
		Assert.equals("remap win=2400x1080 scale=2.34375 stage=1024x461",
			ViewportRemapLog.remapLine(2400, 1080, 461));
		// 2340 宽机型（PlayerBox 类头实机读数）：scale=2340/1024=2.28515625、
		// 画面高 473（1080×1024/2340=472.615→round 473）
		Assert.equals("remap win=2340x1080 scale=2.28515625 stage=1024x473",
			ViewportRemapLog.remapLine(2340, 1080, 473));
	}

	// —— 数值截断 ——

	// 窗口物理宽高小数截断（Std.int，KeyboardRestoreLog 类头同款裁决——
	// window.width * window.scale 带 scale 尾数）：win 两键截断显示；
	// scale 不截断不四舍五入——取**未截断** winW 的全精度
	//（2400.5/1024=2.34423828125），诊断价值恰在尾数
	public function test_fractional_window_dims_truncate_scale_full_precision() {
		Assert.equals("install win=2400x953 scale=2.34423828125 stage=1024x407",
			ViewportRemapLog.installLine(2400.5, 953.7, 407));
	}
}
