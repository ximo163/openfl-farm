package support;

import utest.Assert;

/**
 * issue #356 的接线探针：恒红老风格用例（形态同 JunitProbePass 类头）。
 * 固定失败消息 "intentional probe failure"——test/tools/JunitReporterWiringTest.hx
 * 断言 junit XML 里 `<testcase name="testProbeFails" ...>` 下挂 `<failure>` 元素
 * 且含该消息、failures="1"。
 */
class JunitProbeFail {
	public function new() {}

	public function testProbeFails() {
		Assert.isTrue(false, "intentional probe failure");
	}
}
