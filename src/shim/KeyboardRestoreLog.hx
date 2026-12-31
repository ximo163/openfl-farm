package shim;

/**
 * shim.KeyboardRestoreLog —— 键盘/全屏诊断日志的**行渲染单源**（// issue
 * #461 write-tests 阶段立契约，throw stub，真身随 implement 原地填实；契约
 * 钉死在 test/shim/KeyboardRestoreLogTest.hx）。
 *
 * 为什么存在（issue #461 要做什么 1 原文）：「先加日志：文本框获得和失去
 * 焦点、窗口大小变化时，各写一行诊断日志，包含窗口宽高、舞台宽高。没有
 * 这些数据就无法确认上面的推断。」——推断指「键盘弹出时系统退出全屏、
 * 收起后没恢复，导航栏盖在画面上」，证实/证伪全靠这些行的窗口尺寸读数。
 * 渲染与落盘分离：本类只产**消息文本与级别/类别词表**（纯函数，单测受测
 * 面），runtime 采集事件时逐条 DiagLog.log 落盘（时机、ioOn 闸、android
 * 目标闸归 implement，不进单测——LandPickAuditModel「只产行不落盘」
 * 同款纪律）。
 *
 * —— 类别与级别（裁决登记：issue 只点名要素，格式 agent 自决）——
 * - CAT = "keyboard"：DiagLog 类别词表新成员（九类别词表见 handbook/
 *   architecture/diag-log.md——implement 接线时同步该页与 DiagLog 的
 *   CAT_* 登记）。
 * - LEVEL_EVENT = DEBUG：focusIn/focusOut/winResize 是常态诊断行（低频：
 *   每次焦点变化/尺寸变化一行，审计行「验收链可观测点全在 DEBUG 级」既
 *   有惯例，DiagLog.debugEnabled 默认开）。
 * - LEVEL_RESTORE = INFO：恢复触发是状态变迁行（bootRetry armed 等同款
 *   INFO 先例）。
 *
 * —— 行格式（期望值逐字钉在测试里）——
 * - `focusIn win=<W>x<H> stage=<W>x<H>`
 * - `focusOut win=<W>x<H> stage=<W>x<H>`
 * - `winResize win=<W>x<H> stage=<W>x<H>`
 * - `restore reason=<focusOut|windowFocus> win=<W>x<H> stage=<W>x<H>`
 * 窗口宽高 = 物理像素（openfl Stage.__resize 同口径 window.width *
 * window.scale，PlayerBox 类头同款）；舞台宽高 = 逻辑像素（stageWidth/
 * stageHeight）。小数截断（Std.int，LandPickAuditModel 坐标截断同款裁
 * 决——小数噪点无判据价值）。四参类型统一 Float 收（Int 隐式升格，
 * window 侧读数本是 Float——window.scale 参与）。
 *
 * —— 归 implement、不进单测的面 ——
 * 采集点接线（焦点事件的 win/stage 读数时机、resize 事件的 lime/openfl
 * 映射）、逐条 DiagLog.log 落盘、handbook 画面适配页的日志格式节。
 */
class KeyboardRestoreLog {
	/** DiagLog 类别词（keyboard 全屏/键盘诊断族）。 */
	public static final CAT:String = "keyboard";

	/** 常态诊断行级别（focusIn/focusOut/winResize——DEBUG 级既有惯例）。 */
	public static final LEVEL_EVENT:String = "DEBUG";

	/** 恢复触发行级别（状态变迁行，INFO——bootRetry armed 同款先例）。 */
	public static final LEVEL_RESTORE:String = "INFO";

	/** 文本框获得焦点行：`focusIn win=<W>x<H> stage=<W>x<H>`（小数截断）。 */
	public static function focusInLine(winW:Float, winH:Float, stageW:Float, stageH:Float):String {
		throw new openfl.errors.Error("not implemented");
	}

	/** 文本框失去焦点行：`focusOut win=<W>x<H> stage=<W>x<H>`。 */
	public static function focusOutLine(winW:Float, winH:Float, stageW:Float, stageH:Float):String {
		throw new openfl.errors.Error("not implemented");
	}

	/** 窗口大小变化行：`winResize win=<W>x<H> stage=<W>x<H>`。 */
	public static function resizeLine(winW:Float, winH:Float, stageW:Float, stageH:Float):String {
		throw new openfl.errors.Error("not implemented");
	}

	/** 恢复触发行：`restore reason=<reason> win=<W>x<H> stage=<W>x<H>`，
	 * reason 取 KeyboardRestoreModel.REASON_* 词表原样透传。 */
	public static function restoreLine(reason:String, winW:Float, winH:Float, stageW:Float, stageH:Float):String {
		throw new openfl.errors.Error("not implemented");
	}
}
