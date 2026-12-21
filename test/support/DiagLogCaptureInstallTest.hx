package support;

import shim.DiagLog;
import utest.Assert;

/**
 * DiagLogCapture 捕获缝的安装器与自检看门狗（issue #275 write-tests）。
 *
 * 本用例必须注册在 TestMain 前部（QQOutlet/Attach 两安装器旁）——构造器在
 * 注册段求值时执行 install()（先于任何测试方法运行），保证换装先于一切
 * DiagLog.log 调用点的首次执行（eval 首次执行即固化——机制与实证见
 * DiagLogCapture.hx / AttachCapture.hx 类头）。
 *
 * 自检的意义：如果换装顺序被未来改动破坏（或类内静态调用点在换装前已被
 * 执行固化），DiagLogCrashTest 的漏斗断言会以「捕获为空」静默全红、归因
 * 困难——看门狗直接驱动捕获缝自证活着（直调 log 进槽 + mark/since 增量
 * 隔离），红在这里一眼定位是缝的问题而不是断言的问题。本用例与实现无关，
 * 修复前后都应绿。
 *
 * 原版没有的东西（测试基建），出处 // issue #275。
 */
class DiagLogCaptureInstallTest {
	public function new() {
		DiagLogCapture.install();
	}

	public function test_diaglog_capture_seam_alive() {
		var mark = DiagLogCapture.mark();
		// 直调 log：eval 原语意 no-op（ioOn=false 早退），换装后唯一观测面
		// 就是捕获槽——mirror 默认参走第四参，验证换装签名的可选位不炸
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "seam-selfcheck");
		var got = DiagLogCapture.since(mark);
		Assert.equals(1, got.length, "直调 log 恰一条进捕获槽（顺序破坏时此处红——归因看 DiagLogCapture.hx 类头）");
		Assert.equals(DiagLog.LEVEL_INFO, got[0].level, "级别三元组原样进槽");
		Assert.equals(DiagLog.CAT_LIFECYCLE, got[0].category, "类别三元组原样进槽");
		Assert.equals("seam-selfcheck", got[0].message, "消息三元组原样进槽");
		// mark/since 隔离：前序条目不影响增量读
		var mark2 = DiagLogCapture.mark();
		Assert.equals(0, DiagLogCapture.since(mark2).length, "空增量窗口读零条（mark/since 隔离语义）");
	}
}
