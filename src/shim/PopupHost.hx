package shim;

import openfl.Lib;

/**
 * 弹层宿主可弹出性探测（平台差异薄胶水）。
 *
 * 原版 Flash 恒有 stage：PopUpManager.init 在 FarmStage 启动链注入
 * `_stage`（src/module/FarmStage.hx:220），addPopUp/removePopUp 的
 * `_stage.addChild`/`centerPopUp`（`_stage.stage.stageWidth`）与
 * PopUpLayer 内 `this.stage.stageWidth`/`stage.addEventListener` 全链
	 * 都假定 stage 在。无头 eval（haxe test.hxml 解释器）没有 lime 窗口、
 * `Lib.current.stage` 为 null、FarmStage 启动链不跑——PopUpManager
 * 的 `_stage` 恒缺位，任何 addPopUp/removePopUp 在 stage 链上抛
 * "field access on null"/"Null Access"。
 *
 * 这里集中一处探测「当前环境是否存在可弹出显示宿主」：以
 * `Lib.current.stage` 非空为据（生产 html5/android 进棚后恒非空；
 * eval 恒 null）。MainCommand.floatWindow/onFloatWindowComplete 的
 * 弹出/收尾显示壳据它跳过——纯视觉降级，不动任何命令逻辑态。
 * 生产路径 stage 恒在、显示逐字不变。
 *
 * 为什么不开放在 PopUpManager 内部自判：PopUpManager 是已译共享真身，
 * 原版无 null-stage 概念（Flash 恒有），在其内加闸属于改动翻译类行为；
 * 宿主探测归 shim 层、调用方按可用性走原逻辑或跳过，符合 CLAUDE.md
 * 「平台差异薄胶水只进 src/shim」。
 */
class PopupHost {
	/** 当前环境是否存在可弹出显示宿主（stage 在=true，无头 eval=false）。 */
	public static var available(get, never):Bool;

	private static function get_available():Bool {
		return Lib.current != null && Lib.current.stage != null;
	}
}
