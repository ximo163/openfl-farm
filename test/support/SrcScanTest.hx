package support;

import utest.Assert;

/**
 * support.SrcScan.stripComments 的直接单元钉（issue #526【要做什么】点名：
 * 合并成单份共享实现后，行注释/块注释/字符串内的 `//`/转义引号/单引号
 * 字符串/未闭合块注释六类形态必须有直接单测——此前该状态机只在
 * SymbolShimCoverageTest 系门的端到端扫描里被间接覆盖，合并单份后任何
 * 一处手滑会让五扇门的剥注释语义同时漂移而没有一门单独红出原因）。
 *
 * 期望值出处：被测状态机本身的语义定义（test/support/SrcScan.hx 头注与
 * 函数体——该实现与 2026-12-31 前散落在五个测试类里的私有拷贝逐字节
 * 一致，对拍证据见 issue #526 PR 说明）；钉的是「剥注释后换行保留、
 * 字符串内容原样、注释内容消失」这组公开约定。
 */
class SrcScanTest {
	public function new() {}

	// 行注释：内容消失、换行保留（行号对齐是下游判定的前提——扫描器按
	// 剥后文本数行号与源文件一致，SrcScan.hx:41-42 约定）
	public function test_line_comments_are_stripped_but_newline_kept() {
		Assert.equals("a \nb", SrcScan.stripComments("a //comment\nb"));
		// 文件末尾无换行的行注释：注释剥掉即 EOF（line 状态没等到换行）
		Assert.equals("a ", SrcScan.stripComments("a //comment"));
	}

	// 块注释：内容消失、内部换行逐个保留（多行块注释剥后行数不变——换行
	// 一对一保留是行号对齐的前提；输入里只有一个 \n 即只留一个）
	public function test_block_comments_are_stripped_but_inner_newlines_kept() {
		Assert.equals("a \nb", SrcScan.stripComments("a /*x\ny*/b"));
		Assert.equals("a \n\nb", SrcScan.stripComments("a /*x\ny\nz*/b"));
		// 单行块注释无换行可留
		Assert.equals("ab", SrcScan.stripComments("a/*x*/b"));
	}

	// 双引号字符串里的 `//` 与 `/*` 不是注释——字符串内容原样拷贝
	//（dq 状态只吃配对引号与转义对，SrcScan.hx:99 约定）
	public function test_comment_markers_inside_strings_survive() {
		var input = 'var s = "http://x /* not comment";';
		Assert.equals(input, SrcScan.stripComments(input));
		// 字符串结束之后的真注释照剥
		Assert.equals('var s = "http://x"; ', SrcScan.stripComments('var s = "http://x"; //tail'));
	}

	// 转义引号：`\"` 是字符串内容不是出串点——误判出串会把串内余下内容
	// 当代码剥掉注释标记，shim 类头注释引述防护全失效
	public function test_escaped_quotes_do_not_close_strings() {
		var input = 'var s = "a\\"//not-comment";';
		Assert.equals(input, SrcScan.stripComments(input));
		// 转义对里的反斜杠自身（\\）：第二字符是被转义内容，不重新开始转义
		var input2 = 'var s = "a\\\\" + x; //tail';
		Assert.equals('var s = "a\\\\" + x; ', SrcScan.stripComments(input2));
	}

	// 单引号字符串：与双引号同规则（sq 状态），内容原样、串内注释标记不剥
	public function test_single_quote_strings_are_kept_verbatim() {
		var input = "var s = '//not a comment';";
		Assert.equals(input, SrcScan.stripComments(input));
		Assert.equals("var s = 'x'; ", SrcScan.stripComments("var s = 'x'; /*tail*/"));
	}

	// 未闭合块注释：吞到文件末尾（内层换行照留）——EReg 方案在此形态下
	// 行为各异，状态机的「吞到 EOF」是仓内五拷贝一致的既有语义，钉死不漂移
	public function test_unterminated_block_comment_consumes_to_eof() {
		Assert.equals("a \n", SrcScan.stripComments("a /*x\ny"));
		// 无换行的未闭合块注释：剥后只剩注释前的代码
		Assert.equals("a ", SrcScan.stripComments("a /*x"));
	}
}
