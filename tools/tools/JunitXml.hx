package tools;

import utest.Assertation;
import utest.TestResult;

/**
 * issue #356：utest 结果的 junit XML 序列化纯逻辑（implement 阶段填充，
 * 契约由 test/tools/JunitXmlTest.hx 钉死）。
 *
 * 为什么存在：编排器的 write-tests 判定（.orchestrator/pipeline.yaml 的
 * `{ suite: test, expect: fail }`）需要 junit XML 做**逐测试**红形态判定
 * ——「哪条新测试红了」。本仓此前没有报告器，expect:fail 一直回落整包
 * 退出码（pipeline.yaml:80 注释「test 无 junit，靠退出码做 expect: fail
 * 基线」，docs/diagnosis/issue-302.md:61 同款 follow-up 记录），#244/#250
 * 的 junit+baseline 逐测试判定机制在本仓从未生效。本类只产出 XML 文本
 * 这一个纯逻辑面；落盘与 runner 接线归 tools.JunitReporter（契约由
 * test/tools/JunitReporterWiringTest.hx 钉死）。
 *
 * 契约（// issue #356；schema 为 junit XML 事实标准方言——Maven Surefire /
 * jenkins xunit / python junitparser 通吃的单 testsuite 根形态；编排器
 * junit 消费面的内部细节不可读（.orchestrator/ 保护、docs/pipeline/
 * suites.md 在引擎仓非公开），按最大公约数方言交付）：
 *
 * serialize(results, suiteName, elapsedSeconds) 输出形态：
 *   - 根元素 `<testsuite>`（单套件无 testsuites 包裹——Surefire 原始方言）；
 *     name=入参 suiteName，tests/failures/errors/skipped 计数，
 *     time=总耗时秒三位小数（elapsedSeconds 为 null 时整个 time 属性不出现）。
 *   - `<testcase>` 一条测试一个，**输入数组序原样保留**（不打乱、不重新
 *     分组——utest 的派发序就是注册序，人读对照最直观）：name=测试方法名
 *     （TestResult.method），classname=pack 为空/null 时就是 cls 本身，
 *     否则 `pack.cls`；无 time 属性（utest 不产出逐测试耗时，不给假数据）。
 *   - 计数（// issue #356 验收 2「计数与 utest 汇总一致」的机器面）：
 *     tests=testcase 数；failures=至少一条 Failure 断言的测试**条数**
 *     （不是断言数——junit 计数语义按 testcase 归账，与 utest 红绿形态
 *     对齐）；errors=至少一条 Error/SetupError/TeardownError/TimeoutError/
 *     AsyncError 断言的测试条数；skipped=「无红且无错但含 Ignore」的
 *     测试条数（红/错优先于跳过——又红又被忽略的测试按红归账不计 skipped）。
 *     failures 与 errors 互不排斥（一条测试又有断言红又有异常时两边都计，
 *     junit 方言允许同 testcase 下 failure+error 并存）。
 *   - 失败面：一条测试的所有 Failure 断言合成**至多一个** `<failure>`
 *     元素（部分 junit 解析器只读第一个失败元素，多条断言摊开就丢信息——
 *     message 属性取第一条 entry 全文，正文放全部 entries 按序以换行拼接）。
 *     单条 entry 形态：`{fileName}:{lineNumber}: {msg}`（PosInfos 非空时），
 *     pos 为 null 退化为裸 msg。
 *   - 错误面同理至多一个 `<error>` 元素。entry 形态 `Error: {detail}` /
 *     `SetupError: {detail}` / `TeardownError: {detail}` / `AsyncError: {detail}` /
 *     `TimeoutError: missed async calls: {n}`（kind 名前缀区分五族，
 *     detail=Std.string(e)，不附堆栈——机器判定只要红形态，真机栈归
 *     本地复跑看）。failure 元素排 error 元素之前。
 *   - 跳过分流：无红无错的测试含 Ignore(reason) → `<skipped/>`；
 *     reason 非空非 null 时带 message=reason 属性。
 *   - Warning 在 junit 无对应物：不影响红绿（// issue #356 验收 3「退出码
 *     语义不变」的推论——utest 全 Warning 的跑法是 isOk=false 非零退出码，
 *     junit 侧不引入 utest 专有语义）。只有 Warning/Success 或零断言的
 *     测试 → 自闭合裸 `<testcase/>`。
 *   - 转义（XML 1.0 良构硬保证——单条坏消息不得毁掉整份报告）：
 *     属性值 `& < > " '` 五字符实体转义 + `\n→&#10;` `\t→&#9;` `\r→&#13;`
 *     （属性值规范化会吃裸空白，数值引用保真）；正文只转义 `& < >`
 *     （裸换行直排可读）；两侧 XML 1.0 非法字符（\x00-\x08、\x0B、\x0C、
 *     \x0E-\x1F）一律替换成 U+FFFD——XML 1.0 根本承载不了这些字符，写进
 *     去严格解析器整份文件拒读，报告器反而把全部测试的红形态一起吞掉。
 *     \x7F 合法不处理；非 ASCII（中文消息）直排不转义（encoding=UTF-8）。
 *   - 缩进两个空格层级；testcase 无子元素时自闭合 `<testcase .../>`；
 *     文件以 `<?xml version="1.0" encoding="UTF-8"?>` 起手，
 *     `</testsuite>` 收尾、无末尾换行。
 *   - formatElapsed：秒 → 三位小数字符串，四舍五入含进位
 *     （0.9999 → "1.000"、0 → "0.000"）。
 */
class JunitXml {
	public static function serialize(results:Array<TestResult>, suiteName:String, elapsedSeconds:Null<Float>):String {
		var failures = 0;
		var errors = 0;
		var skipped = 0;
		var caseLines:Array<String> = [];
		for (r in results) {
			var failureEntries:Array<String> = [];
			var errorEntries:Array<String> = [];
			var hasIgnore = false;
			var ignoreReason:Null<String> = null;
			for (a in r.assertations) {
				switch (a) {
					case Assertation.Failure(msg, pos):
						failureEntries.push(entryText(msg, pos));
					case Assertation.Error(e, _):
						errorEntries.push("Error: " + Std.string(e));
					case Assertation.SetupError(e, _):
						errorEntries.push("SetupError: " + Std.string(e));
					case Assertation.TeardownError(e, _):
						errorEntries.push("TeardownError: " + Std.string(e));
					case Assertation.TimeoutError(missed, _):
						errorEntries.push("TimeoutError: missed async calls: " + missed);
					case Assertation.AsyncError(e, _):
						errorEntries.push("AsyncError: " + Std.string(e));
					case Assertation.Ignore(reason):
						if (!hasIgnore) ignoreReason = reason;
						hasIgnore = true;
					default:
				}
			}
			var hasFailure = failureEntries.length > 0;
			var hasError = errorEntries.length > 0;
			if (hasFailure) failures++;
			if (hasError) errors++;
			var isSkipped = !hasFailure && !hasError && hasIgnore;
			if (isSkipped) skipped++;

			var classname = (r.pack == null || r.pack == "") ? r.cls : r.pack + "." + r.cls;
			var head = '  <testcase name="' + escapeAttr(r.method) + '" classname="' + escapeAttr(classname) + '"';
			if (!hasFailure && !hasError && !isSkipped) {
				caseLines.push(head + '/>');
				continue;
			}
			caseLines.push(head + '>');
			if (hasFailure) {
				caseLines.push('    <failure message="' + escapeAttr(failureEntries[0]) + '">'
					+ escapeBody(failureEntries.join("\n")) + '</failure>');
			}
			if (hasError) {
				caseLines.push('    <error message="' + escapeAttr(errorEntries[0]) + '">'
					+ escapeBody(errorEntries.join("\n")) + '</error>');
			}
			if (isSkipped) {
				if (ignoreReason == null || ignoreReason == "") {
					caseLines.push('    <skipped/>');
				} else {
					caseLines.push('    <skipped message="' + escapeAttr(ignoreReason) + '"/>');
				}
			}
			caseLines.push('  </testcase>');
		}
		var out = '<?xml version="1.0" encoding="UTF-8"?>\n'
			+ '<testsuite name="' + escapeAttr(suiteName) + '" tests="' + results.length
			+ '" failures="' + failures + '" errors="' + errors + '" skipped="' + skipped + '"'
			+ (elapsedSeconds == null ? "" : ' time="' + formatElapsed(elapsedSeconds) + '"')
			+ '>\n';
		for (line in caseLines) out += line + "\n";
		out += '</testsuite>';
		return out;
	}

	public static function formatElapsed(seconds:Float):String {
		var msTotal = Math.round(seconds * 1000);
		var secs = Std.int(msTotal / 1000);
		var ms = msTotal - secs * 1000;
		var frac = Std.string(ms);
		while (frac.length < 3) frac = "0" + frac;
		return secs + "." + frac;
	}

	/** Failure entry 形态：`{fileName}:{lineNumber}: {msg}`，pos 为 null 退化为裸 msg。 */
	static function entryText(msg:String, pos:haxe.PosInfos):String {
		if (pos == null) return msg;
		return pos.fileName + ":" + pos.lineNumber + ": " + msg;
	}

	/** XML 1.0 非法字符（\x00-\x08 \x0B \x0C \x0E-\x1F）→ U+FFFD。合法的
	 * \x09/\x0A/\x0D 与 \x7F 不动；替换串逐字符链式（纯 ASCII 键无 UTF-8
	 * 码元歧义，eval/cpp/js 三目标行为一致）。& 必须在所有实体转义之前
	 * 先行，非法字符替换产生的 U+FFFD 不含元字符，放在转义前后等价——
	 * 这里统一放最前，读起来就是「先清洗、再转义」。 */
	static function stripInvalid(s:String):String {
		var out = s;
		for (code in [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31]) {
			out = StringTools.replace(out, String.fromCharCode(code), "\u{FFFD}");
		}
		return out;
	}

	static function escapeAmp(s:String):String {
		return StringTools.replace(s, "&", "&amp;");
	}

	/** 属性值转义：五字符实体 + 空白数值引用（属性值规范化会吃裸空白）。 */
	static function escapeAttr(s:String):String {
		var out = escapeAmp(stripInvalid(s));
		out = StringTools.replace(out, "<", "&lt;");
		out = StringTools.replace(out, ">", "&gt;");
		out = StringTools.replace(out, "\"", "&quot;");
		out = StringTools.replace(out, "'", "&apos;");
		out = StringTools.replace(out, "\t", "&#9;");
		out = StringTools.replace(out, "\n", "&#10;");
		out = StringTools.replace(out, "\r", "&#13;");
		return out;
	}

	/** 正文转义：只转义 & < > 三字符，换行/制表符/引号直排保真。 */
	static function escapeBody(s:String):String {
		var out = escapeAmp(stripInvalid(s));
		out = StringTools.replace(out, "<", "&lt;");
		out = StringTools.replace(out, ">", "&gt;");
		return out;
	}
}
