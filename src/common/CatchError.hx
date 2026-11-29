package common;

import openfl.display.Loader;
import openfl.display.LoaderInfo;

/**
 * common.CatchError —— CatchError.as 逐句对应（issue #91 充真身，mcloader
 * 与 Master2 同应用域共享）。Loader/LoaderInfo 的 uncaughtErrorEvents
 * 监听挂载工具：宿主属性缺失时静默早退。
 * legacy/decompiled/mcloader_v_53/scripts/common/CatchError.as。
 *
 * PORT-NOTE（动态键）：`param2["uncaughtErrorEvents"]` 是 AS3 对 Loader
 * 实例动态面下标取——openfl Loader 上有真属性 uncaughtErrorEvents
 * （openfl.display.Loader.uncaughtErrorEvents），hasOwnProperty 守门后
 * 直取真属性等价原文语义；eval/js 的 LoaderInfo 同有真属性。
 */
@:keep
class CatchError {
	public function new() {}

	// CatchError.as:14-31
	public static function catchError(param1:Dynamic = null, param2:Loader = null, param3:LoaderInfo = null):Void {
		if (param2 != null) {
			if (!shim.As3.hasProp(param2, "uncaughtErrorEvents")) {
				return;
			}
			param2.uncaughtErrorEvents.addEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, param1);
		} else if (param3 != null) {
			if (!shim.As3.hasProp(param3, "uncaughtErrorEvents")) {
				return;
			}
			param3.uncaughtErrorEvents.addEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, param1);
		}
	}
}
