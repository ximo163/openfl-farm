package tools;

import utest.Runner;

/**
 * issue #356：junit XML 报告器的 runner 接线（write-tests 阶段 stub，
 * 契约由 test/tools/JunitReporterWiringTest.hx 钉死，implement 原地填充）。
 *
 * 为什么存在：序列化纯逻辑在 tools.JunitXml（契约 test/tools/JunitXmlTest.hx），
 * 本类只做两件接线事：
 *   1. install(runner, path)：install **调用时刻**订阅 runner 的进度/完成
 *      事件，收集逐测试 TestResult（派发序保留），在 runner.onComplete
 *      触发时把 JunitXml.serialize 的产物经 sys.io.File.saveContent
 *      落盘到 path（覆写语义，不追加）。
 *   2. 时序契约：XML 落盘必须发生在「install 之后才订阅 onComplete 的
 *      处理器」之前（utest.Dispatcher 按订阅序派发）——这是 junit 报告
 *      能活着写出来的结构性前提：utest 的 PlainTextReport 在 eval 目标
 *      的 onComplete 里直接 Sys.exit（utest/ui/text/PlainTextReport.hx
 *      complete()），订阅比它晚的报告器连执行机会都没有。TestMain 里
 *      install 一行因此必须排在 Report.create(runner) 之前，且**不许
 *      换序**（implement 阶段 test/** append-only 也改不了这个顺序，
 *      write-tests 落定的行即终态）。
 *   3. time 语义：install 用 haxe.Timer.stamp() 记起跑时刻，onComplete
 *      时以差值喂 serialize 的 elapsedSeconds——junit time 属性是真实
 *      墙钟（单测不校验具体值，只校验属性存在与三位小数形态）。
 *   4. suiteName 固定为 "test"——与 .orchestrator/pipeline.yaml 的 suite
 *      id 对齐（消费面按套件归属分拣，yaml 接线由所有者/Claude 手工 PR
 *      随后落地，// issue #356 要做什么节第 2 条）。
 *
 * 退出码语义（// issue #356 验收 3）：本报告器**只读不写**——不碰
 * Sys.exit、不碰 runner 的红绿归账，PlainTextReport 的 isOk 退出码
 * 原样保留（红仍非零）。写文件失败不吞异常、不转译——报告器坏了
 * 应当红在明处（静默丢报告 = 机器面回到退出码回落态却无人知晓）。
 *
 * stub 说明：write-tests 阶段 install 是**空体 stub**（不是 throw-stub）。
 * 破例原因逐字记录：TestMain 的接线行 `tools.JunitReporter.install(runner,
 * "test-report.xml");` 必须由本阶段落定（implement 的 append-only 窄门
 * 只许 runner.addCase(...) 形态的插入，这行进不去）——接线行在**启动
 * 路径**上，install 若抛 not implemented，haxe test.hxml 的每次运行
 * 都在第一条测试执行前炸掉，「失败只因新测试」的验收形态不成立。
 * 同理 install 不能半实现（调 stub 的 JunitXml.serialize 会在收尾炸，
 * PlainTextReport 的完整报告被截断）。空体 = 本阶段零行为变化、implement
 * 原地填充即活。本类**不进** test/（「stub 放它完工后所属的树」规矩，
 * #56 教训），scan_test_stubs.py 只扫 test/**，空体 stub 不触发机器门。
 */
class JunitReporter {
	public static function install(runner:Runner, path:String):Void {
		// 空体 stub（非 throw）——原因见类头「stub 说明」节。implement 在此
		// 填充：订阅 runner.onProgress 收集 TestResult、记起跑时刻、
		// onComplete 时 JunitXml.serialize(...) → sys.io.File.saveContent(path, xml)。
	}
}
