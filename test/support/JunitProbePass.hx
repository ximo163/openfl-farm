package support;

import utest.Assert;

/**
 * issue #356 的接线探针：恒绿老风格用例（不 extends utest.Test——走
 * Runner.addCaseOld 路径，避开 ITest 宏面，探针要的是最小的确定性形态）。
 * test/tools/JunitReporterWiringTest.hx 拿它在嵌套 Runner 里实跑，断言
 * junit XML 里的 `<testcase name="testProbePasses" classname="support.JunitProbePass"/>`
 * （方法名须 test 前缀——utest Runner.addCaseOld 的默认前缀过滤）。
 * 元数据面：无 setup/teardown 函数时 utest 自动置 null（addCaseOld 的
 * isMethod 检查），junit 侧零影响。
 */
class JunitProbePass {
	public function new() {}

	public function testProbePasses() {
		Assert.isTrue(true, "probe pass 恒绿");
	}
}
