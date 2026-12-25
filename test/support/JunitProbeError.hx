package support;

/**
 * issue #356 的接线探针：抛异常老风格用例（形态同 JunitProbePass 类头）。
 * 方法体抛字符串 "intentional probe error"——utest 捕获后记 Error(e, stack)
 * 断言，test/tools/JunitReporterWiringTest.hx 断言 junit XML 里
 * `<testcase name="testProbeErrors" ...>` 下挂 `<error>` 元素且含
 * `Error: intentional probe error` 形态、errors="1"。不用 utest.Assert——
 * 异常路径不经过断言通道，Assert.results 在异常下的状态不沾边。
 */
class JunitProbeError {
	public function new() {}

	public function testProbeErrors() {
		throw "intentional probe error";
	}
}
