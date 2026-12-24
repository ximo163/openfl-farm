package tools;

import sys.io.File;
import utest.Runner;
import utest.TestResult;

/**
 * issue #356：junit XML 报告器的 runner 接线（implement 阶段填充，
 * 契约由 test/tools/JunitReporterWiringTest.hx 钉死）。
 *
 * 为什么存在：序列化纯逻辑在 tools.JunitXml（契约 test/tools/JunitXmlTest.hx），
 * 本类只做两件接线事：
 *   1. install(runner, path)：install **调用时刻**订阅 runner 的进度/完成
 *      事件，收集逐测试 TestResult（派发序保留），在 runner.onComplete
 *      触发时把 JunitXml.serialize 的产物经 sys.io.File.saveContent
 *      落盘到 path（覆写语义，不追加）。
 *   2. 时序契约：XML 落盘必须发生在「install 之后才订阅 onComplete 的
 *      处理器」之前（utest.Dispatcher 按订阅序派发——handlers.push 后
 *      按数组序逐个调用，utest/Dispatcher.hx:29-40）——这是 junit 报告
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
 */
class JunitReporter {
	public static function install(runner:Runner, path:String):Void {
		var results:Array<TestResult> = [];
		var startedAt = haxe.Timer.stamp();
		runner.onProgress.add(function(e) {
			results.push(e.result);
		});
		runner.onComplete.add(function(_) {
			var elapsed = haxe.Timer.stamp() - startedAt;
			File.saveContent(path, JunitXml.serialize(results, "test", elapsed));
		});
	}
}
