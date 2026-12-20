package support;

import openfl.display.MovieClip;
import shim.SymbolClass;
import utest.Assert;

/**
 * AttachCapture 捕获缝的安装器与自检看门狗（issue #274 write-tests）。
 *
 * 本用例必须紧跟 QQOutletCaptureInstallTest 注册在 TestMain 前部——构造器
 * 在注册段求值时执行 install()（先于任何测试方法运行），保证换装先于一切
 * SymbolClass.afterAttach 调用点的首次执行（eval 首次执行即固化——机制与
 * 实证见 AttachCapture.hx / QQOutletCapture.hx 类头）。
 *
 * 自检的意义：如果换装顺序被未来改动破坏（其他测试先执行了调用点），
 * LevelUpWindow 的「afterAttach 登记」断言会以「捕获为空」静默全红、归因
 * 困难——看门狗直接驱动捕获缝自证活着（登记入槽 + eval 立即执行语义 +
 * 重放仿真三件套），红在这里一眼定位是缝的问题而不是断言的问题。本用例
 * 与实现无关，修复前后都应绿。
 *
 * 原版没有的东西（测试基建），出处 // issue #274。
 */
class AttachCaptureInstallTest {
	public function new() {
		AttachCapture.install();
	}

	public function test_afterAttach_capture_seam_alive() {
		var mc = new MovieClip();
		var ran = 0;
		var mark = AttachCapture.mark();
		SymbolClass.afterAttach(mc, function(target:MovieClip):Void {
			ran++;
			Assert.equals(mc, target, "fn 收到的 target 即登记目标");
		});
		// eval 立即执行语义逐字保持（SymbolClass.hx:586-590 原分支）——
		// 换装体若把 fn 吞掉不执行，Crop/MaterialProxy 等既有消费方全灭
		Assert.equals(1, ran, "登记即执行一次（eval 原语意）");
		var got = AttachCapture.since(mark);
		Assert.equals(1, got.length, "登记进捕获槽（顺序破坏时此处红——归因看 AttachCapture.hx 类头）");
		Assert.equals(mc, got[0].target, "捕获条目 target 即登记目标");
		// 重放仿真：测试侧手动再调 fn(target) 等价生产 attach 后的冲刷
		// （SymbolClass.hx:510-512 fn(cast entry.target)）
		got[0].fn(mc);
		Assert.equals(2, ran, "捕获的 fn 可被测试重放（attach 仿真通道活着）");
	}
}
