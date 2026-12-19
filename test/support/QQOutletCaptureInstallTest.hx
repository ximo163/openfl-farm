package support;

import common.misc.QzoneJSAPI;
import shim.QQOutlets;
import utest.Assert;

/**
 * QQOutletCapture 捕获缝的安装器与自检看门狗（issue #264）。
 *
 * 本用例必须注册在 TestMain 全部用例**最前**——构造器在注册段求值时
 * 执行 install()（先于任何测试方法运行），保证换装先于 QzoneJSAPI/
 * QQOutlets 及其调用方的首次使用（eval 首次使用即整类 JIT 编译、静态
 * 引用随之固化——机制与实证见 QQOutletCapture.hx 类头）。
 *
 * 自检的意义：如果换装顺序被未来改动破坏（其他测试先触发了类编译），
 * 四处分享链测试会以「捕获为空」静默全红、归因困难——看门狗直接驱动
 * 两个出口自证捕获缝活着，红在这里一眼定位是缝的问题而不是断言的问题。
 * 本用例与实现无关，修复前后都应绿。
 *
 * 原版没有的东西（测试基建），出处 // issue #264。
 */
class QQOutletCaptureInstallTest {
	public function new() {
		QQOutletCapture.install();
	}

	public function test_openWindow_capture_seam_alive() {
		var mark = QQOutletCapture.markOpenWindow();
		QzoneJSAPI.openWindow("seam-selfcheck");
		var got = QQOutletCapture.sinceOpenWindow(mark);
		Assert.equals(1, got.length, "openWindow 捕获缝活着（顺序破坏时此处红——归因看 QQOutletCapture.hx 类头）");
		Assert.equals("seam-selfcheck", got[0]);
		// 空串早退形保持（QzoneJSAPI.as:282-284）
		var mark2 = QQOutletCapture.markOpenWindow();
		QzoneJSAPI.openWindow("");
		Assert.equals(0, QQOutletCapture.sinceOpenWindow(mark2).length, "空串早退不入槽");
	}

	public function test_qqoutlets_call_capture_seam_alive() {
		var mark = QQOutletCapture.markCall();
		var ret = QQOutlets.call("window.open", "seam-selfcheck-2");
		var got = QQOutletCapture.sinceCall(mark);
		Assert.equals(1, got.length, "QQOutlets.call 捕获缝活着");
		Assert.equals("window.open", got[0].method);
		Assert.equals("seam-selfcheck-2", got[0].arg1);
		Assert.isTrue(ret == null, "返回值与真身一致（QQOutlets.hx:31-33 恒 null）");
	}
}
