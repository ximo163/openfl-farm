package shim;

import common.Consts;

/**
 * shim.ViewportRemapLog —— 视口重算诊断日志的**行渲染单源**（// issue #483
 * write-tests 阶段立契约，implement 原地填实；契约钉死在
 * test/shim/ViewportRemapLogTest.hx）。
 *
 * 为什么存在（// issue #483 要做什么 6 原文）：「install 和每次重算各一行
 * 诊断日志：窗口宽高、缩放、画面高度。」——#483 的归因（启动时系统栏未
 * 隐藏、窗口读数 ≈954，随后系统栏隐藏窗口变 1080 而画面没跟）之所以拖到
 * 自动测试 run 52522446062 才浮出，就是因为这两行不存在：install 的读数、
 * 重算的产出全是黑盒。**宽度必须在行里**（issue 现象第二条线索：同一台
 * 模拟器窗口宽 2273/2400 也会漂，run 52565440145——issue 原文「日志也要
 * 有宽度」）。渲染与落盘分离：本类只产**消息文本与级别/类别词表**（纯函
 * 数，单测受测面，LandPickAuditModel「只产行不落盘」同款纪律），落盘归
 * implement——install 行在 PlayerBox.install 内（重映射生效路径，即
 * android；html5/桌面固定盒子无重映射不落本行），重算行在 runtime 执行
 * Remap 动作处（先读数落行、后执行动作，KeyboardRestoreLog 同款纪律）。
 *
 * —— 类别与级别（裁决登记：issue 只点名要素，格式 agent 自决）——
 * - CAT = DiagLog.CAT_KEYBOARD：**复用**既有类别，不加新成员——重算判定
 *   核（shim.ViewportRemapModel）就长在键盘 episode 的接线上（issue 原文
 *   「在现有接线上改，不要另起一套监听」），winResize 诊断行本就是
 *   keyboard 族；diag-log.md 十类别计数不动（单列 viewport 类别是词表变
 *   更，implement/所有者若要，走 handbook + deviations 流程，不在本单）。
 *   值 "keyboard" 由本类测试逐字钉死，与 DiagLog 词表两处漂移即红。
 * - LEVEL_INSTALL/LEVEL_REMAP = INFO：都是状态变迁行（视口被应用/被改），
 *   KeyboardRestoreLog.LEVEL_RESTORE「恢复触发是状态变迁行」同款先例；
 *   常态事件行（winResize/focusIn/focusOut）仍归 KeyboardRestoreLog 的
 *   DEBUG 级，不在此重复。
 *
 * —— 行格式（期望值逐字钉在测试里）——
 * - `install win=<W>x<H> scale=<S> stage=1024x<H>`
 * - `remap win=<W>x<H> scale=<S> stage=1024x<H>`
 * 窗口宽高 = 物理像素（window.width * window.scale，PlayerBox/
 * KeyboardRestoreLog 同口径），小数截断 Std.int（同款裁决：小数噪点无判据
 * 价值）。缩放 = winW / Consts.SCENE_WIDTH **全精度**（viewportHeightFor
 * 公式里用的真 scale；不四舍五入、也不拿截断后的 winW 算——整数/1024 是
 * 二进制精确值，Std.string 出最短精确表示，尾数恰是诊断价值：一眼读出
 * 「窗口多大、按多大面积铺」）。画面高度 = viewportH（Remap 动作载荷/
 * install 应用结果，逻辑像素）；stage 宽恒 Consts.SCENE_WIDTH（install 与
 * remapToWindow 都只改逻辑高，PlayerBox 类头「终态」节）。两行尾段同名
 * 同序、只事件名不同——对拍日志时 grep `install|remap` 即可分「启动装
 * 的」与「后来重算的」。
 *
 * —— 归 implement、不进单测的面 ——
 * 落盘时机与 DiagLog.log 接线（install 行在 PlayerBox.install、重算行在
 * runtime 执行 Remap 处）、#if android 目标闸、ioOn 闸、handbook 画面
 * 适配页（assets.md 日志格式节）与 diag-log.md 行示例。
 */
class ViewportRemapLog {
	/** DiagLog 类别词（复用 keyboard 全屏/键盘诊断族，裁决见类头）——引用
	 * DiagLog.CAT_KEYBOARD 词表单源，不抄第二份字面量；值 "keyboard" 由
	 * 本类测试钉死。 */
	public static final CAT:String = DiagLog.CAT_KEYBOARD;

	/** install 行级别（状态变迁行：视口已按启动读数应用——INFO，
	 * KeyboardRestoreLog.LEVEL_RESTORE 同款先例）。引用 DiagLog.LEVEL_INFO
	 * 词表单源。 */
	public static final LEVEL_INSTALL:String = DiagLog.LEVEL_INFO;

	/** 重算行级别（状态变迁行：视口按稳定尺寸/键盘结束后补算被改——INFO
	 * 同款先例）。引用 DiagLog.LEVEL_INFO 词表单源。 */
	public static final LEVEL_REMAP:String = DiagLog.LEVEL_INFO;

	/** install 行：`install win=<W>x<H> scale=<S> stage=1024x<H>`——win
	 * 两键 Std.int 截断、scale 全精度（类头裁决）、viewportH 是 install
	 * 应用出的画面高度（PlayerBox.install 的 viewportHeightFor 结果）。 */
	public static function installLine(winW:Float, winH:Float, viewportH:Int):String {
		return dimsLine("install", winW, winH, viewportH);
	}

	/** 重算行：`remap win=<W>x<H> scale=<S> stage=1024x<H>`——与 install
	 * 行同尾段，只有事件名不同（类头）；viewportH 是 Remap 动作载荷里的
	 * 画面高度，runtime 先落行后执行 remapToWindow。 */
	public static function remapLine(winW:Float, winH:Float, viewportH:Int):String {
		return dimsLine("remap", winW, winH, viewportH);
	}

	/** `<事件名> win=<W>x<H> scale=<S> stage=1024x<H>` 公共尾段（两行共用，
	 * 三要素同名同序、只事件名不同——对拍日志 grep `install|remap` 即分
	 * 「启动装的」与「后来重算的」）。win 两键 Std.int 截断、scale 取未截断
	 * winW 的全精度（Std.string 出最短精确表示，类头裁决）、stage 宽恒
	 * Consts.SCENE_WIDTH（install/remapToWindow 都只改逻辑高，PlayerBox
	 * 类头「终态」节）。 */
	private static function dimsLine(event:String, winW:Float, winH:Float, viewportH:Int):String {
		return event + " win=" + Std.int(winW) + "x" + Std.int(winH)
			+ " scale=" + Std.string(winW / Consts.SCENE_WIDTH)
			+ " stage=" + Consts.SCENE_WIDTH + "x" + viewportH;
	}
}
