package support;

import common.misc.QzoneJSAPI;
import shim.QQOutlets;

/**
 * QzoneJSAPI.openWindow / QQOutlets.call 的持久捕获缝（issue #264
 * write-tests 探针实证后的唯一可行形态）。
 *
 * 为什么必须是「注册期一次性换装、永不复原」：eval 目标的类是**首次
 * 使用即整类 JIT 编译**——静态调用在编译时固化为当时读到的字段引用。
 * 探针实证（write-tests P5-P9）：同一个进程里，某类一旦被任何代码触碰
 * （哪怕只是同类的另一个方法，如 UpgradeBlackWindowTest 跑 formatNumber
 * 就把 UpgradeBlackWindow 整类编译掉、onShare 体内的
 * QzoneJSAPI.openWindow 引用随之固化），之后再 Reflect.setField 换装
 * 静态方法对该类永久无效；而「换装在先、首用在后」时固化进去的恰恰
 * 是换装闭包，捕获对之后所有调用永久生效。因此：
 *
 * 1. 换装必须在整个测试进程里**先于** QzoneJSAPI/QQOutlets 及其调用方
 *    的首次使用——TestMain 注册段的installer用例（构造即 install）保证
 *    这一点：注册表达式求值早于任何测试执行；
 * 2. 换装后**永不复原**——复原再换装会换进新闭包，而已编译调用方固化
 *    的是旧闭包，二次捕获静默落空（探针实证 round1 捕获 round2 归零）；
 * 3. 永不复原的安全性：QzoneJSAPI.openWindow 与 QQOutlets.call 的真身
 *    在 QQOutlets.available=false 下本来就是无观测面无副作用的空转
 *    （QQOutlets.hx:31-33 恒返 null、不发送；openWindow 转发到同一出口），
 *    换装闭包只多记一行日志、返回值与行为逐字一致——对套件内其他测试
 *    语义透明。
 *
 * 消费方式：测试用 mark/since 增量读槽（槽是全进程共享累积的，其他测试
 * 触发的外联也会进槽——mark 隔离），不要在用例内自行换装/复原。
 *
 * 原版没有的东西（测试基建），出处 // issue #264。
 */
class QQOutletCapture {
	/** QzoneJSAPI.openWindow 的入参串（农场侧分享链终点）。 */
	public static var openWindowSink:Array<String> = [];

	/** QQOutlets.call 的 (method, 第一参)——牧场侧分享链终点
	 * （ResearchModel.shareHandler 直调 window.open）。 */
	public static var callSink:Array<{method:String, arg1:Dynamic}> = [];

	static var installed:Bool = false;

	/** 注册期一次性换装；重复调用空转。 */
	public static function install():Void {
		if (installed) {
			return;
		}
		installed = true;
		// openWindow 真身（QzoneJSAPI.as:281-291）：空串/null 早退 + 转发
		// window.open；换装只记入参、保持早退形
		Reflect.setField(QzoneJSAPI, "openWindow", function(s:String):Void {
			if (s == "" || s == null) {
				return;
			}
			openWindowSink.push(s);
		});
		Reflect.setField(QQOutlets, "call", function(m:String, a1:Dynamic = null, a2:Dynamic = null, a3:Dynamic = null, a4:Dynamic = null,
				a5:Dynamic = null):Dynamic {
			callSink.push({method: m, arg1: a1});
			return null;
		});
	}

	// ---- 增量读槽助手：mark 取当前槽长、since 取 mark 之后的新条目 ----

	public static function markOpenWindow():Int {
		return openWindowSink.length;
	}

	public static function sinceOpenWindow(mark:Int):Array<String> {
		return openWindowSink.slice(mark);
	}

	public static function markCall():Int {
		return callSink.length;
	}

	public static function sinceCall(mark:Int):Array<{method:String, arg1:Dynamic}> {
		return callSink.slice(mark);
	}
}
