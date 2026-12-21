package support;

import shim.DiagLog;

/**
 * DiagLog.log 的持久捕获缝（issue #275 write-tests，eval 可观测「崩溃漏斗
 * 有没有把 CAT_CRASH 行送进写盘通道」的唯一可行形态，机制与实证见下）。
 *
 * 为什么存在：#275 验收核心是「各挂点的异常注入后 CAT_CRASH 落盘」。但
 * eval 上 DiagLog 整体关停 I/O（ioOn=false 编译期常量，DiagLog.hx:311-315
 * 的 log() 首行即早退）——真落盘通道（sys 的 files/diag 写、html5 的
 * console 镜像）在 eval 里一个字都不执行，测试无从观测「漏斗调没调 log」。
 * 而 reportCrash → log(LEVEL_ERROR, CAT_CRASH, msg) 这条路由恰恰是要钉的
 * 脊椎：崩溃记录必须走与平时日志**同一条**每行 open-write-flush-close 的
 * 写盘通道，同步 flush 才有 #184「进程死前几行已在盘上」的保证。绕过 log
 * 另起写法的实现在这缝前露馅。
 *
 * 为什么是「注册期一次性换装、永不复原」（与 AttachCapture/QQOutletCapture
 * 同机制同证据）：eval 目标的静态方法调用点按首次执行时读到的字段值固化
 * 目标，之后再 Reflect.setField 对该调用点无效（write-tests 容器内
 * Probe.hx 实证：类内静态互调同样遵循——funnel 内调 realLog，先换装后
 * 首执行即捕获）。因此：
 *
 * 1. 换装必须先于一切 DiagLog.log 调用点的首次执行——TestMain 注册段的
 *    DiagLogCaptureInstallTest（构造即 install）保证；
 * 2. 换装后永不复原；
 * 3. 语义透明：eval 原语意里 log 是纯 no-op（ioOn=false 首行早退，连
 *    formatLine 都不跑），换装只外加记录、照样无任何副作用——对全套件
 *    一个比特都不变。
 *
 * 附带收益（eval 上意外干净的观测面）：netBegin/netEnd/assetPending 等
 * 其余打点入口各自带 ioOn 早退，eval 里根本走不到 log——捕获槽里只会
 * 出现「特意不设 ioOn 闸」的调用（崩溃漏斗即此设计——崩溃记录不该被
 * 单测关停闸掉，它本来就不产生 I/O 副作用之外的任何行为）。
 *
 * 消费方式：mark/since 增量读槽，不要用例内自行换装/复原。
 *
 * 原版没有的东西（测试基建），出处 // issue #275。
 */
class DiagLogCapture {
	/** 捕获的写盘三元组（log 的前三个形参；mirror 只影响 html5 镜像，
	 * 与「是否落盘」无关，不进槽）。 */
	public static var records:Array<{level:String, category:String, message:String}> = [];

	static var installed:Bool = false;

	/** 注册期一次性换装；重复调用空转。 */
	public static function install():Void {
		if (installed) {
			return;
		}
		installed = true;
		// eval 原语意（DiagLog.hx ioOn=false）：纯 no-op。换装只多记一行——
		// 记录在后无差（log 自身若抛错……eval 原身永不抛；换装体也不许抛，
		// push 是内存操作）
		Reflect.setField(DiagLog, "log", function(level:String, category:String, message:String, mirror:Bool = true):Void {
			records.push({level: level, category: category, message: message});
		});
	}

	// ---- 增量读槽助手：mark 取当前槽长、since 取 mark 之后的新条目 ----

	public static function mark():Int {
		return records.length;
	}

	public static function since(mark:Int):Array<{level:String, category:String, message:String}> {
		return records.slice(mark);
	}
}
