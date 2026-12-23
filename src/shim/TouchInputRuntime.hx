package shim;

import module.FarmApplication;
import openfl.display.Stage;
import openfl.errors.Error;

/**
 * shim.TouchInputRuntime —— 触屏输入适配层的可注入运行时（// issue #321）。
 *
 * write-tests 阶段的编译 stub：签名按契约立好，函数体 not implemented——
 * 实现阶段原地填实（TouchInput.install 的 #if android 接线改为委托本类，
 * 见 test/shim/TouchInputWiringTest.hx 类头的契约登记）。
 *
 * 为什么存在：#291/#292 的接线整段包在 TouchInput.install 的 #if android 里，
 * 「按下 → 抬起 → 合成 ROLL_OUT → CLICK」的链路没有任何测试能走——于是
 * 「合成 ROLL_OUT 派给 FarmLayer 触发 useSystemCursor(true) 把光标剪辑藏掉」
 * 这个接线缺陷漏网到真机（issue #321 根因 1）。本类把事件处理提成各目标
 * 可调用的入口：stage/app 由构造注入（android 接线传真实例，测试传
 * eval 内自建的替身链），install 幂等闸与 #if android 目标闸仍归 TouchInput。
 */
class TouchInputRuntime {
	/**
	 * 构造即接线：在 stage 上挂原生合成链的捕获优先位监听（down/move/up/click
	 * 喂手势模型与吞灭闸）+ 非捕获位动作瞬显触发器 + 原生 over/out 拦截 +
	 * ENTER_FRAME 心跳，与 TouchInput.install 现行形态一致。重复构造的语义
	 * （幂等/多实例）归实现自决。
	 */
	public function new(stage:Stage, app:FarmApplication) {
		throw new Error("not implemented");
	}
}
