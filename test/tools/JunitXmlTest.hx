package tools;

import utest.Assert;
import utest.Assertation;
import utest.TestResult;

/**
 * issue #356：junit XML 序列化纯逻辑契约（write-tests 阶段对 stub 失败）。
 * 被测 tools.JunitXml.serialize 只做 Array<TestResult> → XML 文本的纯逻辑，
 * 不碰文件/进程/真实时间（落盘与 runner 接线归 tools.JunitReporter，
 * 契约由 JunitReporterWiringTest 钉死）。stub 在 tools/tools/JunitXml.hx
 * （「stub 归树」规矩，implement 原地填充）。
 *
 * 期望值出处（原版没有的工具，全部 // issue #356；schema 方言为 junit XML
 * 事实标准——Maven Surefire 单 testsuite 根形态，jenkins xunit / python
 * junitparser / VS Code 系消费者通吃。编排器 junit 消费面的内部读法不可读
 * ——.orchestrator/ 保护路径、docs/pipeline/suites.md 在引擎仓且非公开
 * （write-tests 容器内实测 raw.githubusercontent 与 github.com 双 404）——
 * 按最大公约数方言交付，yaml 接线侧如有 testsuites 包裹等定制需要，一行
 * 改动 + 本文件常数修订即可，// issue #356 来源节）。
 *
 * 契约要点（// issue #356 验收 1-3）：
 * - testsuite/testcase 命名可读：name=测试方法名、classname=pack.cls——
 *   「机器看到哪条新测试红了」靠的就是这对键（issue 验收 1「testsuite/
 *   testcase 命名可读」）。
 * - 计数与 utest 汇总一致（issue 验收 2）：tests/failures/errors/skipped
 *   按 testcase 归账（junit 方言），不是按断言条数。
 * - 报告器只读不写（issue 验收 3 的机器面）：序列化输出只取决于输入
 *   三件，无全局态。
 */
class JunitXmlTest {
	public function new() {}

	// ---- 语料构造助手 ----

	static function pos(file:String, line:Int):haxe.PosInfos {
		return {fileName: file, lineNumber: line, className: "", methodName: ""};
	}

	static function result(pack:String, cls:String, method:String, assertations:Array<Assertation>):TestResult {
		var r = new TestResult();
		r.pack = pack;
		r.cls = cls;
		r.method = method;
		r.setup = null;
		r.setupAsync = null;
		r.teardown = null;
		r.teardownAsync = null;
		r.assertations = new List();
		for (a in assertations) r.assertations.add(a);
		return r;
	}

	static function passResult(cls:String, method:String):TestResult {
		return result("pack", cls, method, [Assertation.Success(pos("src/x.hx", 1))]);
	}

	// ---- 绿面：全绿单条的逐字输出（#356 验收 1「testsuite/testcase 命名可读」） ----

	function test_passing_case_exact_output() {
		// // issue #356 验收 1：junit XML 产出形态——单条恒绿用例的逐字锚：
		// XML 声明、testsuite 五属性、自闭合 testcase、缩进两格、无末尾换行。
		// 全绿面必须「无 failure/error/skipped 任何子元素」（junit 通过形态）。
		var xml = JunitXml.serialize([passResult("SanityTest", "testSanity")], "test", 0.0);
		var expected = '<?xml version="1.0" encoding="UTF-8"?>\n'
			+ '<testsuite name="test" tests="1" failures="0" errors="0" skipped="0" time="0.000">\n'
			+ '  <testcase name="testSanity" classname="pack.SanityTest"/>\n'
			+ '</testsuite>';
		Assert.equals(expected, xml, "全绿单条输出逐字不符（schema 方言锚）");
	}

	function test_case_order_follows_input_order() {
		// // issue #356：输入数组序原样保留——utest 派发序就是注册序，报告与
		// 控制台输出对照可读；交错包/同类乱序都不重排、不分组
		var xml = JunitXml.serialize([
			passResult("Beta", "testB"),
			passResult("Alpha", "testZ"),
			passResult("Alpha", "testA")
		], "test", 1.0);
		var ib = xml.indexOf('name="testB"');
		var iz = xml.indexOf('name="testZ"');
		var ia = xml.indexOf('name="testA"');
		Assert.isTrue(ib >= 0 && iz > ib && ia > iz, "testcase 顺序必须保持输入序（Beta/佐/Z-A 不重排）；实际： " + xml);
	}

	function test_null_and_empty_pack_classname_fallback() {
		// // issue #356：classname 拼装——pack 为空字符串或 null（utest 顶层包
		// 用例两形态都可能出现）时都退化为裸类名，不得产出 ".SanityTest"
		var xmlEmpty = JunitXml.serialize([result("", "SanityTest", "testX", [Assertation.Success(pos("a.hx", 1))])], "test", 0.0);
		Assert.isTrue(xmlEmpty.indexOf('classname="SanityTest"') >= 0, "空 pack 须退化为裸类名；实际： " + xmlEmpty);
		var xmlNull = JunitXml.serialize([result(null, "SanityTest", "testX", [Assertation.Success(pos("a.hx", 1))])], "test", 0.0);
		Assert.isTrue(xmlNull.indexOf('classname="SanityTest"') >= 0, "null pack 须退化为裸类名；实际： " + xmlNull);
		Assert.isTrue(xmlNull.indexOf('classname=".') < 0, "null pack 不得产出点前缀 classname；实际： " + xmlNull);
	}

	function test_time_attribute_omitted_when_null() {
		// // issue #356：elapsedSeconds 为 null 时整个 time 属性不出现——
		// 不给假数据（部分 junit 解析器对 time 做数值解析，null 语义是缺位）
		var xml = JunitXml.serialize([passResult("A", "testA")], "test", null);
		Assert.isTrue(xml.indexOf(" time=") < 0, "null 耗时须省略 time 属性；实际： " + xml);
	}

	function test_time_attribute_three_decimals() {
		// // issue #356：time 三位小数（Surefire 方言形态），含进位
		var xml = JunitXml.serialize([passResult("A", "testA")], "test", 1.5);
		Assert.isTrue(xml.indexOf('time="1.500"') >= 0, "1.5 秒须渲染 1.500；实际： " + xml);
		var xml2 = JunitXml.serialize([passResult("A", "testA")], "test", 59.9999);
		Assert.isTrue(xml2.indexOf('time="60.000"') >= 0, "59.9999 须四舍五入进位为 60.000；实际： " + xml2);
	}

	function test_format_elapsed_basic_rounding() {
		// // issue #356：formatElapsed 纯函数锚——零、常规、进位三态
		Assert.equals("0.000", JunitXml.formatElapsed(0.0));
		Assert.equals("1.500", JunitXml.formatElapsed(1.5));
		Assert.equals("60.000", JunitXml.formatElapsed(59.9999));
		Assert.equals("0.001", JunitXml.formatElapsed(0.0009));
	}

	function test_zero_results_empty_suite() {
		// // issue #356：零测试面（utest 的 no-tests 合成结果不在本函数管辖——
		// 真跑时它是一条 Error 结果的 testcase，见接线测试；serialize 收到空
		// 数组只须良构输出 tests="0"）
		var xml = JunitXml.serialize([], "test", 0.25);
		var expected = '<?xml version="1.0" encoding="UTF-8"?>\n'
			+ '<testsuite name="test" tests="0" failures="0" errors="0" skipped="0" time="0.250">\n'
			+ '</testsuite>';
		Assert.equals(expected, xml, "零用例输出逐字不符");
	}

	// ---- 失败面（#356 验收 2「计数与 utest 汇总一致」+ 命名可读） ----

	function test_failure_exact_output() {
		// // issue #356：失败形态锚——`<failure>` 元素的 message 属性 = 第一条
		// entry 全文（`{file}:{line}: {msg}` 形态），正文同文；failures="1"。
		// 机器面逐测试红形态判定的载体就是这个元素
		var r = result("pack", "FooTest", "testBar", [Assertation.Failure("expected 1 got 2", pos("test/FooTest.hx", 42))]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		var expected = '<?xml version="1.0" encoding="UTF-8"?>\n'
			+ '<testsuite name="test" tests="1" failures="1" errors="0" skipped="0" time="0.000">\n'
			+ '  <testcase name="testBar" classname="pack.FooTest">\n'
			+ '    <failure message="test/FooTest.hx:42: expected 1 got 2">test/FooTest.hx:42: expected 1 got 2</failure>\n'
			+ '  </testcase>\n'
			+ '</testsuite>';
		Assert.equals(expected, xml, "失败单条输出逐字不符");
	}

	function test_failure_null_pos_bare_message() {
		// // issue #356：pos 为 null 时 entry 退化为裸 msg——不得产出 ":0: "
		// 这类假位置（合成结果/手工构造的断言可能无位置）
		var r = result("pack", "FooTest", "testBar", [Assertation.Failure("plain failure", null)]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.isTrue(xml.indexOf('message="plain failure"') >= 0, "null pos 须裸消息；实际： " + xml);
		Assert.isTrue(xml.indexOf(": plain failure") < 0, "null pos 不得拼假位置前缀；实际： " + xml);
	}

	function test_multiple_failures_merge_into_one_element() {
		// // issue #356：多条 Failure 断言合成至多一个 `<failure>` 元素——
		// 部分 junit 解析器只读第一个失败元素，摊开就丢信息；属性取第一条，
		// 正文按序换行拼接全量
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Failure("first wrong", pos("test/FooTest.hx", 10)),
			Assertation.Failure("second wrong", pos("test/FooTest.hx", 20))
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.equals(1, countOccurrences(xml, "<failure"), "多断言失败须合成单 failure 元素；实际： " + xml);
		Assert.equals(1, countOccurrences(xml, "</failure>"), "failure 闭合标签也须唯一；实际： " + xml);
		Assert.isTrue(xml.indexOf('message="test/FooTest.hx:10: first wrong"') >= 0, "属性取第一条 entry；实际： " + xml);
		var body = 'test/FooTest.hx:10: first wrong\ntest/FooTest.hx:20: second wrong';
		Assert.isTrue(xml.indexOf(body) >= 0, "正文按序拼接全部 entries（换行分隔）；实际： " + xml);
		// failures 计数按 testcase 归账：两条断言红仍是一条红测试
		Assert.isTrue(xml.indexOf('failures="1"') >= 0, "failures 按 testcase 条数归账（非断言数）；实际： " + xml);
	}

	// ---- 错误面（五族 kind 前缀） ----

	function test_error_kinds_exact_entries() {
		// // issue #356：五族错误断言各归 `<error>`，kind 名前缀区分——Error/
		// SetupError/TeardownError/AsyncError 形态 `{kind}: {detail}`，
		// TimeoutError 形态 `TimeoutError: missed async calls: {n}`（对齐 utest
		// PlainTextReport 的 missed async calls 措辞）
		var cases = [
			{kind: "Error", a: Assertation.Error("boom", []), entry: "Error: boom"},
			{kind: "SetupError", a: Assertation.SetupError("setup boom", []), entry: "SetupError: setup boom"},
			{kind: "TeardownError", a: Assertation.TeardownError("teardown boom", []), entry: "TeardownError: teardown boom"},
			{kind: "AsyncError", a: Assertation.AsyncError("async boom", []), entry: "AsyncError: async boom"},
			{kind: "TimeoutError", a: Assertation.TimeoutError(3, []), entry: "TimeoutError: missed async calls: 3"}
		];
		for (c in cases) {
			var r = result("pack", "FooTest", "testBar", [c.a]);
			var xml = JunitXml.serialize([r], "test", 0.0);
			Assert.isTrue(xml.indexOf('errors="1"') >= 0, c.kind + " 须计 errors=1；实际： " + xml);
			Assert.isTrue(xml.indexOf('failures="0"') >= 0, c.kind + " 不得计 failures；实际： " + xml);
			Assert.isTrue(xml.indexOf("<error") >= 0, c.kind + " 须产出 error 元素；实际： " + xml);
			Assert.isTrue(xml.indexOf('message="' + c.entry + '"') >= 0, c.kind + " 的 entry 形态不符；实际： " + xml);
		}
	}

	function test_mixed_failure_and_error_both_elements_ordered() {
		// // issue #356：一条测试又红又错时 failure+error 两元素并存（junit 方言
		// 允许），failure 排 error 之前，failures/errors 两边都计
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Failure("assert red", pos("test/FooTest.hx", 5)),
			Assertation.Error("then boom", [])
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.isTrue(xml.indexOf('failures="1"') >= 0 && xml.indexOf('errors="1"') >= 0,
			"红错混合须两边都计；实际： " + xml);
		var if_ = xml.indexOf("<failure");
		var ie = xml.indexOf("<error");
		Assert.isTrue(if_ >= 0 && ie > if_, "failure 元素须排 error 之前；实际： " + xml);
	}

	function test_error_detail_multiline_in_attribute_numeric_refs() {
		// // issue #356：detail 内含换行时属性用 &#10; 数值引用保真（属性值
		// 规范化会吃裸换行），正文裸换行直排
		var r = result("pack", "FooTest", "testBar", [Assertation.Error("line1\nline2", [])]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.isTrue(xml.indexOf('message="Error: line1&#10;line2"') >= 0, "属性换行须 &#10; 数值引用；实际： " + xml);
		Assert.isTrue(xml.indexOf(">Error: line1\nline2</error>") >= 0, "正文换行须裸排；实际： " + xml);
	}

	// ---- 跳过分流 ----

	function test_ignore_with_reason_skipped_message() {
		// // issue #356：Ignore(reason) → `<skipped message="reason"/>`；
		// 无红无错时 skipped 计数 +1（utest 的 ignoringInfo 路径实产
		// Ignore("")，手工语料覆盖两形态）
		var r = result("pack", "FooTest", "testBar", [Assertation.Ignore("not now")]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		var expected = '<?xml version="1.0" encoding="UTF-8"?>\n'
			+ '<testsuite name="test" tests="1" failures="0" errors="0" skipped="1" time="0.000">\n'
			+ '  <testcase name="testBar" classname="pack.FooTest">\n'
			+ '    <skipped message="not now"/>\n'
			+ '  </testcase>\n'
			+ '</testsuite>';
		Assert.equals(expected, xml, "带 reason 跳过输出逐字不符");
	}

	function test_ignore_empty_reason_bare_skipped() {
		// // issue #356：reason 为空串或 null（utest ignoringInfo 无 reason 时
		// 实产空串）→ 裸 `<skipped/>` 无 message 属性
		for (reason in ["", null]) {
			var r = result("pack", "FooTest", "testBar", [Assertation.Ignore(reason)]);
			var xml = JunitXml.serialize([r], "test", 0.0);
			Assert.isTrue(xml.indexOf("<skipped/>") >= 0, "空 reason 须裸 skipped；实际： " + xml);
			Assert.isTrue(xml.indexOf('skipped message') < 0, "空 reason 不得带 message 属性；实际： " + xml);
		}
	}

	function test_failing_test_with_ignore_counts_failure_not_skipped() {
		// // issue #356：红/错优先于跳过——又红又含 Ignore 的测试按红归账，
		// skipped 不计（skip 是「没跑成」的语义，跑出了红就得算红）
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Ignore("whatever"),
			Assertation.Failure("still red", pos("test/FooTest.hx", 3))
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.isTrue(xml.indexOf('failures="1"') >= 0, "红优先归账；实际： " + xml);
		Assert.isTrue(xml.indexOf('skipped="0"') >= 0, "红测试不计 skipped；实际： " + xml);
		Assert.isTrue(xml.indexOf("<skipped") < 0, "红测试不得产出 skipped 元素；实际： " + xml);
	}

	// ---- Warning/零断言中性面 ----

	function test_warning_only_case_is_bare_pass() {
		// // issue #356 验收 3 推论：Warning 在 junit 无对应物、不影响红绿——
		// 只有 Warning/Success 或零断言的测试产出裸自闭合 testcase，三项计数
		// 全 0。utest 全 Warning 跑法的非零退出码是 utest 专有语义，junit 侧
		// 不引入（否则「junit 全绿但退出码非零」的错配反过来又是一次误判源）
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Success(pos("a.hx", 1)),
			Assertation.Warning("no assert coverage")
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.isTrue(xml.indexOf('<testcase name="testBar" classname="pack.FooTest"/>') >= 0,
			"Warning 面须裸 testcase；实际： " + xml);
		Assert.isTrue(xml.indexOf('failures="0" errors="0" skipped="0"') >= 0, "Warning 面三计数全 0；实际： " + xml);
		var zero = JunitXml.serialize([result("pack", "FooTest", "testBar", [])], "test", 0.0);
		Assert.isTrue(zero.indexOf('<testcase name="testBar" classname="pack.FooTest"/>') >= 0,
			"零断言面须裸 testcase；实际： " + zero);
	}

	// ---- 计数聚合（#356 验收 2） ----

	function test_counts_aggregate_across_cases() {
		// // issue #356 验收 2「计数与 utest 汇总一致」：混合面聚合一字排开——
		// 绿/红/错/跳各一 + 红错混合一条：tests=5 failures=2 errors=2 skipped=1
		var results = [
			passResult("A", "testPass"),
			result("pack", "B", "testFail", [Assertation.Failure("red", pos("b.hx", 1))]),
			result("pack", "C", "testError", [Assertation.Error("boom", [])]),
			result("pack", "D", "testSkip", [Assertation.Ignore("later")]),
			result("pack", "E", "testMixed", [Assertation.Failure("red2", pos("e.hx", 2)), Assertation.Error("boom2", [])])
		];
		var xml = JunitXml.serialize(results, "test", 1.0);
		Assert.isTrue(xml.indexOf('tests="5" failures="2" errors="2" skipped="1"') >= 0,
			"聚合计数不符（tests=5 failures=2 errors=2 skipped=1）；实际： " + xml);
	}

	// ---- 转义硬保证 ----

	function test_escaping_attributes_five_chars_and_whitespace_refs() {
		// // issue #356：属性值五字符实体 + 空白数值引用——坏消息不得毁掉整份
		// 报告的良构性（解析器拒读 = 全部测试红形态一起吞掉，比没报告更糟）
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Failure("a<b>c&d\"e'f\tg\nh\ri", pos("test/FooTest.hx", 1))
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		var expectedAttr = 'message="test/FooTest.hx:1: a&lt;b&gt;c&amp;d&quot;e&apos;f&#9;g&#10;h&#13;i"';
		Assert.isTrue(xml.indexOf(expectedAttr) >= 0, "属性五字符+空白引用转义不符；实际： " + xml);
	}

	function test_escaping_text_body_only_three_chars_literals_pass() {
		// // issue #356：正文只转义 & < > 三字符——引号/制表符/换行直排保真
		// （人读正文要的是原文，正文没有属性规范化问题）
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Failure("q\"w'e<r&t>\nu", pos("test/FooTest.hx", 1))
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		var expectedBody = '>test/FooTest.hx:1: q"w\'e&lt;r&amp;t&gt;\nu</failure>';
		Assert.isTrue(xml.indexOf(expectedBody) >= 0, "正文三字符转义+直排保真不符；实际： " + xml);
	}

	function test_invalid_xml10_chars_replaced_with_fffd() {
		// // issue #356：XML 1.0 非法字符（\x00-\x08 \x0B \x0C \x0E-\x1F）替换
		// U+FFFD——这些字符 XML 1.0 根本承载不了，写进去严格解析器整份拒读；
		// \x7F(DEL) 合法不处理，非 ASCII（中文）直排。语料用 \xHH 转义书写——
		// 裸控制字符进源文件会触发编辑器/工具链的清洗面，也让 grep 把文件当二进制
		var r = result("pack", "FooTest", "testBar", [
			Assertation.Failure("bad\x00\x01\x08\x0B\x0C\x0E\x1Fok\x7F中文", pos("test/FooTest.hx", 1))
		]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		var expectedBody = "bad�������ok\x7F中文";
		Assert.isTrue(xml.indexOf(expectedBody) >= 0, "7 个非法字符须逐字 U+FFFD 替换、\\x7F 与中文直排；实际： " + xml);
		for (bad in ["\x00", "\x01", "\x08", "\x0B", "\x0C", "\x0E", "\x1F"]) {
			Assert.isTrue(xml.indexOf(bad) < 0, "非法控制字符 U+" + StringTools.hex(bad.charCodeAt(0), 4) + " 不得原样出现在报告里");
		}
	}

	function test_suite_name_attribute_escaped() {
		// // issue #356：suiteName 入参同样过属性转义（yaml suite id 虽然受控，
		// 序列化函数不假设输入洁净——深度防御与正文/属性同规则）
		var xml = JunitXml.serialize([passResult("A", "testA")], 'te"st&x', 0.0);
		Assert.isTrue(xml.indexOf('name="te&quot;st&amp;x"') >= 0, "suiteName 属性转义不符；实际： " + xml);
	}

	function test_case_and_method_names_attribute_escaped() {
		// // issue #356：classname/name 同过属性转义（测试方法名按 Haxe 标识符
		// 约束本不含特殊字符，但函数不假设——坏输入降级为转义输出而非拒读）
		var r = result("pack", "A<B", "test\"x", [Assertation.Success(pos("a.hx", 1))]);
		var xml = JunitXml.serialize([r], "test", 0.0);
		Assert.isTrue(xml.indexOf('name="test&quot;x" classname="pack.A&lt;B"') >= 0,
			"testcase 两属性转义不符；实际： " + xml);
	}

	// ---- 纯逻辑面无全局态（#356 验收 3 的机器面） ----

	function test_serialize_is_pure_repeatable() {
		// // issue #356 验收 3 推论：同一输入两次序列化逐字一致——报告器是
		// 只读面，不靠输出顺序/全局缓冲区分胜负
		var input = [passResult("A", "testA")];
		var first = JunitXml.serialize(input, "test", 1.0);
		var second = JunitXml.serialize(input, "test", 1.0);
		Assert.equals(first, second, "同输入两次序列化必须逐字一致");
	}

	// ---- 助手 ----

	static function countOccurrences(haystack:String, needle:String):Int {
		var count = 0;
		var at = 0;
		while (true) {
			var found = haystack.indexOf(needle, at);
			if (found < 0) break;
			count++;
			at = found + needle.length;
		}
		return count;
	}
}
