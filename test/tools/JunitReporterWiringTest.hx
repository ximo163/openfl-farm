package tools;

import sys.io.File;
import sys.FileSystem;
import utest.Assert;
import utest.Runner;

/**
 * issue #356：junit 报告器 runner 接线的契约门（write-tests 阶段对空体
 * stub 失败）。被测 tools.JunitReporter.install 只做两件接线事——订阅
 * runner 进度事件收集逐测试 TestResult、onComplete 时把
 * JunitXml.serialize 的产物落盘（序列化判式本身的契约在 JunitXmlTest，
 * 这里只锁接线面：install 真的接上了 runner、文件真的落了盘、内容是
 * serialize 的形态）。stub 在 tools/tools/JunitReporter.hx（空体 stub
 * 非 throw——原因见该类头「stub 说明」节；「stub 归树」规矩，implement
 * 原地填充）。
 *
 * 为什么必须钉接线面而不是只钉序列化判式：#83/#95 的教训就是「判式交付、
 * 接线悬空」（判式全绿在 main 躺两天、CI 零调用）。junit 报告器同理——
 * serialize 再对，TestMain 里那行 install 不生效，`haxe test.hxml` 跑完
 * 就没有 test-report.xml，expect:fail 的逐测试判定依旧回落退出码，
 * // issue #356 要解决的事一件没发生。本测试锁的四个不可让渡面：
 *
 * 1. install 后跑完的 runner 在 path 落出 junit XML（文件存在）。
 * 2. 内容是 serialize 形态：testsuite/testcase 命名可读（// issue #356
 *    验收 1）、计数按 testcase 归账（验收 2）、time 属性在接线路径上
 *    真实出现（install 记墙钟——序列化纯逻辑面测的是 null/参数化形态，
 *    接线面锁的是 install 真的把墙钟喂进去了）。
 * 3. 时序契约：XML 落盘发生在「install 之后才订阅 onComplete 的处理器」
 *    之前（utest.Dispatcher 按订阅序派发）——这是 junit 报告能活着写出来
 *    的结构性前提：utest PlainTextReport 在 eval 目标的 onComplete 里
 *    直接 Sys.exit（utest/ui/text/PlainTextReport.hx complete()），订阅
 *    比它晚的报告器连执行机会都没有。TestMain 里 install 排在
 *    Report.create 之前的行序就是这个契约的落点。
 * 4. 覆写语义：preexisting 垃圾内容被替换（saveContent 覆写不追加）。
 *
 * 探针面：嵌套 Runner + support.JunitProbe{Pass,Fail,Error} 老风格用例
 * 同步跑完（非 ITest、无异步，Runner.run() 同步收尾——onComplete 在
 * run() 返回前已派发完）。外层 Assert.results 的现场保护见 withNest
 * 注释——utest.TestHandler.unbindHandler 会把静态 Assert.results 置
 * null，外层用例的后续断言没有恢复手段就会「out of context」假红，
 * 这是嵌套跑法的已知坑（utest 库内机制，非本仓代码）。
 *
 * 文件面：沙盒在 export/tmp-junitwire-*（SwfInventoryMergeRunTest 同款
 * 先例），用完即清。
 */
class JunitReporterWiringTest {
	public function new() {}

	/** 嵌套 runner 跑法的外层现场保护：utest 的 TestHandler 收尾时
	 * unbindHandler() 把静态 Assert.results 置 null（utest/TestHandler.hx:131），
	 * 嵌套跑完后外层用例再断言就会抛 'out of context'。捕获/恢复是嵌套
	 * 测试的必经通道（Assert.results 是 public API 面）。 */
	static function runNested(runner:Runner):Void {
		var savedResults = Assert.results;
		try {
			runner.run();
		} catch (e:Dynamic) {
			Assert.results = savedResults;
			throw e;
		}
		Assert.results = savedResults;
	}

	static function makeSandbox(name:String):String {
		var dir = "export/tmp-junitwire-" + name;
		if (FileSystem.exists(dir)) wipe(dir);
		FileSystem.createDirectory(dir);
		return dir;
	}

	static function wipe(dir:String):Void {
		for (n in FileSystem.readDirectory(dir)) {
			var p = dir + "/" + n;
			if (FileSystem.isDirectory(p)) wipe(p); else FileSystem.deleteFile(p);
		}
		FileSystem.deleteDirectory(dir);
	}

	/** 嵌套 runner 工厂：安装报告器 → 注册探针（顺序有意——install 在前是
	 * 时序契约的验证形态之一：install 订阅在先才能收齐全部进度事件）。 */
	static function wiredRunner(path:String, probes:Array<Dynamic>):Runner {
		var runner = new Runner();
		JunitReporter.install(runner, path);
		for (p in probes) runner.addCase(p);
		return runner;
	}

	// ---- 接线面一：全绿探针的文件落盘与内容形态 ----

	function test_pass_probe_writes_junit_xml_file() {
		// // issue #356 验收 1：junit XML 产出——install 接线后嵌套 runner
		// 跑完，path 上必须有良构 XML：声明行、testsuite 五属性、命名可读的
		// testcase（name=方法名、classname=包.类名）、全绿面裸自闭合
		var dir = makeSandbox("pass");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, [new support.JunitProbePass()]);
			runNested(runner);
			Assert.isTrue(FileSystem.exists(path), "install 接线后跑完必须落出 junit XML 文件——这是 #356 存在的意义本身");
			var xml = File.getContent(path);
			Assert.isTrue(xml.indexOf('<?xml version="1.0" encoding="UTF-8"?>') == 0, "XML 声明须起手；实际： " + xml);
			Assert.isTrue(xml.indexOf('<testsuite name="test" tests="1" failures="0" errors="0" skipped="0"') >= 0,
				"testsuite 头与计数不符；实际： " + xml);
			Assert.isTrue(xml.indexOf('<testcase name="testProbePasses" classname="support.JunitProbePass"/>') >= 0,
				"全绿探针须裸自闭合 testcase 且命名可读；实际： " + xml);
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	function test_time_attribute_present_and_shaped_on_wired_path() {
		// // issue #356：time 语义——接线面上 install 把真实墙钟喂进序列化，
		// time 属性必须出现且是三位小数形态（具体值不可测——纯逻辑面已钉
		// null 省略/参数化渲染，这里锁的是「接线没把 time 弄丢」）
		var dir = makeSandbox("time");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, [new support.JunitProbePass()]);
			runNested(runner);
			var xml = File.getContent(path);
			var re = ~/time="[0-9]+\.[0-9]{3}"/;
			Assert.isTrue(re.match(xml), "接线面 time 属性必须出现且三位小数形态；实际： " + xml);
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	// ---- 接线面二：红/错探针的逐测试形态（#356 的核心动机） ----

	function test_fail_probe_marks_named_testcase_failure() {
		// // issue #356 核心动机「机器看到哪条新测试红了」：失败探针的
		// testcase 名下挂 `<failure>`，failures="1"，消息穿到报告里——
		// expect:fail 的逐测试红形态判定靠的就是这对（classname,name）+ 元素
		var dir = makeSandbox("fail");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, [new support.JunitProbePass(), new support.JunitProbeFail()]);
			runNested(runner);
			var xml = File.getContent(path);
			Assert.isTrue(xml.indexOf('tests="2" failures="1" errors="0" skipped="0"') >= 0,
				"一绿一红计数不符；实际： " + xml);
			Assert.isTrue(xml.indexOf('<testcase name="testProbeFails" classname="support.JunitProbeFail">') >= 0,
				"红探针 testcase 命名不符；实际： " + xml);
			Assert.isTrue(xml.indexOf("<failure") >= 0, "红探针须有 failure 元素；实际： " + xml);
			Assert.isTrue(xml.indexOf("intentional probe failure") >= 0, "红探针消息须穿到报告里；实际： " + xml);
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	function test_error_probe_marks_named_testcase_error() {
		// // issue #356：异常探针（throw 字符串）→ `<error>` 元素 +
		// errors="1" + Error: 前缀形态，红与错分账不归一处
		var dir = makeSandbox("error");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, [new support.JunitProbeError()]);
			runNested(runner);
			var xml = File.getContent(path);
			Assert.isTrue(xml.indexOf('tests="1" failures="0" errors="1" skipped="0"') >= 0,
				"异常探针计数不符；实际： " + xml);
			Assert.isTrue(xml.indexOf('<testcase name="testProbeErrors" classname="support.JunitProbeError">') >= 0,
				"异常探针 testcase 命名不符；实际： " + xml);
			Assert.isTrue(xml.indexOf("<error") >= 0, "异常探针须有 error 元素；实际： " + xml);
			Assert.isTrue(xml.indexOf("Error: intentional probe error") >= 0,
				"异常探针须 Error: 前缀形态；实际： " + xml);
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	// ---- 接线面三：时序契约（onComplete 订阅序） ----

	function test_xml_written_before_later_oncomplete_handlers() {
		// // issue #356 时序契约：install 之后订阅 runner.onComplete 的处理器
		// 触发时文件**已经存在**——这是 PlainTextReport Sys.exit 抢跑形态的
		// 可测替身（真实 Sys.exit 一进测试进程就没了，不可在进程内钉；
		// 订阅序派发机制是同一个 utest.Dispatcher 语义）。TestMain 里
		// install 排在 Report.create 之前的行序由本契约背书，注释面见
		// TestMain.hx 接线行上方
		var dir = makeSandbox("order");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, [new support.JunitProbePass()]);
			var markerSawFile = false;
			runner.onComplete.add(function(_) {
				markerSawFile = FileSystem.exists(path);
			});
			runNested(runner);
			Assert.isTrue(markerSawFile,
				"install 之后订阅的 onComplete 处理器触发时 XML 必须已落盘——订阅晚于报告器就是 PlainTextReport Sys.exit 的位置");
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	// ---- 接线面四：覆写语义与多次安装隔离 ----

	function test_preexisting_file_content_overwritten() {
		// // issue #356：覆写不追加——test-report.xml 每次跑是全新基线，
		// 追加语义会让历史的红测试混进新一轮判定（junit baseline 消费面
		// 按「这一轮」读文件）
		var dir = makeSandbox("overwrite");
		try {
			var path = dir + "/junit.xml";
			File.saveContent(path, "garbage from a previous run\n");
			var runner = wiredRunner(path, [new support.JunitProbePass()]);
			runNested(runner);
			var xml = File.getContent(path);
			Assert.isTrue(xml.indexOf("garbage") < 0, "旧内容必须被覆写清掉；实际： " + xml);
			Assert.isTrue(xml.indexOf("<?xml version=") == 0, "覆写后须是完整新 XML；实际： " + xml);
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	function test_zero_cases_writes_wellformed_empty_suite() {
		// // issue #356：零用例 runner 的收口面——不写垃圾、不崩，空 testsuite
		// 良构落盘（真跑里 utest 用合成 no-tests Error 结果兜底，那是 runner
		// 的语义不是报告器的；报告器只对「收到什么写什么」负责）
		var dir = makeSandbox("empty");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, []);
			runNested(runner);
			Assert.isTrue(FileSystem.exists(path), "零用例也须落盘（消费面按文件存在分拣）");
			var xml = File.getContent(path);
			Assert.isTrue(xml.indexOf('tests="0"') >= 0, "零用例须 tests=0；实际： " + xml);
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}

	// ---- 验收 2 的接线面：计数与 utest 汇总一致 ----

	function test_counts_match_utest_totals_on_mixed_probes() {
		// // issue #356 验收 2「全部现有测试出现在报告里（计数与 utest 汇总
		// 一致）」的接线面形态：三探针混跑——utest 侧 runner.length=3 条用例
		// 全数出现在报告里（tests="3"），红绿错逐名归账
		var dir = makeSandbox("counts");
		try {
			var path = dir + "/junit.xml";
			var runner = wiredRunner(path, [
				new support.JunitProbePass(),
				new support.JunitProbeFail(),
				new support.JunitProbeError()
			]);
			runNested(runner);
			var xml = File.getContent(path);
			Assert.isTrue(xml.indexOf('tests="3" failures="1" errors="1" skipped="0"') >= 0,
				"三探针聚合计数不符（tests=3 failures=1 errors=1）；实际： " + xml);
			for (named in ["testProbePasses", "testProbeFails", "testProbeErrors"]) {
				Assert.isTrue(xml.indexOf('name="' + named + '"') >= 0,
					"每条用例都须按名出现在报告里（验收 2「全部现有测试出现在报告里」的探针形态）：" + named + "；实际： " + xml);
			}
		} catch (e:Dynamic) {
			wipe(dir);
			throw e;
		}
		wipe(dir);
	}
}
