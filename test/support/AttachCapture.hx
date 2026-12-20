package support;

import openfl.display.MovieClip;
import shim.SymbolClass;

/**
 * SymbolClass.afterAttach 的持久捕获缝（issue #274 write-tests，eval 可驱动
 * 「待绑窗口 → attach 重放」仿真的唯一可行形态，机制与实证见下）。
 *
 * 为什么存在：#274 的被测行为是「素材壳处 pending 态（时间轴未挂）时
 * createPanel 的子件接线经 SymbolClass.afterAttach 登记、attach 后重放」。
 * 但 eval 无库（test.hxml 无 -lib swf）：SymbolClass.bind 只留痕不绑定，
 * pending 队列恒空，afterAttach 的 eval 分支恒立即执行（SymbolClass.hx:
 * 586-590）——生产上「登记、attach 后重放」的时序在 eval 上没有任何天然
 * 对应物。要把「去掉包裹即红」钉进单测，测试必须拿到两个观测面：
 *   ① 接线有没有登记进 afterAttach（捕获登记本身——裸调不登记的实现
 *     无捕获记录，红）；
 *   ② attach 时刻重放同一 fn 后接线生效（捕获的 fn 由测试在注入具名
 *     子件后手动重放——生产 onComplete 的冲刷序 fn(cast entry.target)
 *     （SymbolClass.hx:510-512）的 eval 仿真）。
 *
 * 为什么必须是「注册期一次性换装、永不复原」：eval 目标的类是**首次
 * 使用即编译**——静态方法调用点首次执行时按当时读到的字段值取目标，
 * 之后再 Reflect.setField 换装对该调用点无效（QQOutletCapture.hx 类头
 * 的探针实证，#264；write-tests 容器内 Probe2/Probe10 复验：换装在先、
 * 调用点首执行在后时固化进去的就是换装闭包）。因此：
 *
 * 1. 换装必须在整个测试进程里**先于**一切 afterAttach 调用点的首次
 *    执行——TestMain 注册段的 installer 用例（构造即 install，
 *    AttachCaptureInstallTest）保证这一点；
 * 2. 换装后**永不复原**——复原再换装会让二次捕获静默落空（#264 实证）。
 * 3. 换装体必须逐字复刻 eval 原语意「立即执行 fn(target)」再外加记录
 *    ——Crop/MaterialProxy/FarmInfoPlus/RedUpWindow/RefreshButton 等
 *    既有消费方在 eval 上的既有行为（立即生效）一个比特都不能变，
 *    换装对全套件语义透明。
 *
 * 消费方式：mark/since 增量读槽（槽是全进程共享累积的，其他测试触发的
 * afterAttach 登记也会进槽——mark 隔离），不要用例内自行换装/复原。
 *
 * 原版没有的东西（测试基建），出处 // issue #274。
 */
class AttachCapture {
	/** 捕获的登记条目：target 是 afterAttach 第一参（素材壳），fn 是登记
	 * 的接线闭包——测试在注入具名子件后调 fn(target) 即「attach 重放」仿真。 */
	public static var entries:Array<{target:MovieClip, fn:MovieClip->Void}> = [];

	static var installed:Bool = false;

	/** 注册期一次性换装；重复调用空转。 */
	public static function install():Void {
		if (installed) {
			return;
		}
		installed = true;
		// 真身 eval 分支（SymbolClass.hx:586-590）：立即执行 fn(target)。
		// 换装只多记一行，执行语义逐字保持——立即执行在前、记录在后无差
		// （fn 抛错时条目不进槽：接线体自身炸掉的实现照样红，不靠捕获兜底）
		Reflect.setField(SymbolClass, "afterAttach", function(target:MovieClip, fn:MovieClip->Void):Void {
			fn(target);
			entries.push({target: target, fn: fn});
		});
	}

	// ---- 增量读槽助手：mark 取当前槽长、since 取 mark 之后的新条目 ----

	public static function mark():Int {
		return entries.length;
	}

	public static function since(mark:Int):Array<{target:MovieClip, fn:MovieClip->Void}> {
		return entries.slice(mark);
	}
}
