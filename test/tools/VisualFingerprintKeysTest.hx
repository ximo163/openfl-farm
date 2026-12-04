package tools;

import tools.VisualFingerprintKeys;
import utest.Assert;

/**
 * 视觉环境指纹键集纯逻辑（tools.VisualFingerprintKeys）的契约门
 *（// issue #113，write-tests 阶段对 stub 失败）。
 *
 * 被测的是 T1 门禁「键漂移静默」防呆的两个纯逻辑件：scenario.mjs 源码
 * 里声明常量（采集侧键集的机器可读形态）的最小提取，与键集差集判定。
 * 仓内活体一致性（声明常量↔登记账↔入库基线三方）归
 * test/ScenarioRunnerContractTest.hx 的新增契约断言（// issue #113 原文
 * 点名的落点），本文件只钉判式本身的语义。
 *
 * 期望值出处（原版没有的工具，全部 // issue #113）：
 * - 登记账键集：issue「基线记录的视觉环境指纹键集与 scenario.mjs 当前
 *   采集键集一致」——当前采集键集以 tools/scenario.mjs visualMeta 构造
 *   处为准（顶层 frameStepMs/settleShot/settleBurstPre/bootIdleStreak/
 *   realIdleBeforePumpMs/pumpedFrames/coverage 七键，coverage 子键
 *   png/jpg/decodeFail/fillTextCalls/fallbackImageSources 五件，
 *   ScenarioVisual.stats() 的覆盖计数面）；
 * - 防呆语义：issue「防『键漂移静默』」——键的增删必须显式登记
 *   （CANONICAL_*）+ 基线重采，不许在 --update-record 里静默换键集。
 */
class VisualFingerprintKeysTest {
	public function new() {}

	// ----------------------------------------------------------------
	// 登记账常量：当前采集键集逐字钉死（scenario.mjs visualMeta 构造处，
	// 2026-12-02 在库形态）

	function test_canonical_top_keys_match_current_scenario_mjs_collection() {
		// 顶层七键逐字钉（// issue #113；scenario.mjs 写记录 visual 段的
		// visualMeta 构造：frameStepMs/settleShot/settleBurstPre/
		// bootIdleStreak/realIdleBeforePumpMs 是协议常量，pumpedFrames/
		// coverage 是 stats() 计数面）
		Assert.same([
			"frameStepMs",
			"settleShot",
			"settleBurstPre",
			"bootIdleStreak",
			"realIdleBeforePumpMs",
			"pumpedFrames",
			"coverage",
		], VisualFingerprintKeys.CANONICAL_TOP_KEYS);
	}

	function test_canonical_coverage_keys_match_current_scenario_mjs_collection() {
		// coverage 五子键逐字钉（// issue #113；scenario.mjs visualMeta 的
		// coverage 构造 + ScenarioVisual.stats() 计数键：
		// png/jpg/decodeFail/fillTextCalls/fallbackImageSources）
		Assert.same([
			"png",
			"jpg",
			"decodeFail",
			"fillTextCalls",
			"fallbackImageSources",
		], VisualFingerprintKeys.CANONICAL_COVERAGE_KEYS);
	}

	function test_declared_const_names_are_the_contract_pair() {
		// scenario.mjs 侧声明常量名契约（// issue #113 防呆机制：采集键集
		// 必须有机器可读的声明形态，utest 不能跑 node、只能从源码文本提取）
		Assert.equals("VISUAL_FINGERPRINT_KEYS", VisualFingerprintKeys.DECLARED_TOP_CONST);
		Assert.equals("VISUAL_FINGERPRINT_COVERAGE_KEYS", VisualFingerprintKeys.DECLARED_COVERAGE_CONST);
	}

	// ----------------------------------------------------------------
	// extractDeclaredKeys：JS 声明常量的最小提取

	function test_extract_single_line_declaration() {
		var src = 'const VISUAL_FINGERPRINT_KEYS = ["frameStepMs", "settleShot", "coverage"];';
		Assert.same(["frameStepMs", "settleShot", "coverage"],
			VisualFingerprintKeys.extractDeclaredKeys(src, "VISUAL_FINGERPRINT_KEYS"));
	}

	function test_extract_multiline_declaration_in_declaration_order() {
		// 多行数组元素按声明序返回（契约：数组内只有字符串字面/逗号/空白，
		// 单行多行等价）
		var src = "const VISUAL_FINGERPRINT_COVERAGE_KEYS = [\n"
			+ "  \"png\",\n"
			+ "  \"jpg\",\n"
			+ "  \"decodeFail\",\n"
			+ "  \"fillTextCalls\",\n"
			+ "  \"fallbackImageSources\",\n"
			+ "];\n";
		Assert.same(["png", "jpg", "decodeFail", "fillTextCalls", "fallbackImageSources"],
			VisualFingerprintKeys.extractDeclaredKeys(src, "VISUAL_FINGERPRINT_COVERAGE_KEYS"));
	}

	function test_extract_missing_const_returns_null() {
		// 声明缺位返回 null（与「声明了但提取到 0 个键」严格区分——前者是
		// implement 没接线，后者是声明了空数组，判红消息要分得开）
		var src = "const OTHER = [\"a\"];\n";
		Assert.isTrue(VisualFingerprintKeys.extractDeclaredKeys(src, "VISUAL_FINGERPRINT_KEYS") == null,
			"常量声明缺位必须返回 null");
	}

	function test_extract_empty_source_returns_null() {
		Assert.isTrue(VisualFingerprintKeys.extractDeclaredKeys("", "VISUAL_FINGERPRINT_KEYS") == null);
		Assert.isTrue(VisualFingerprintKeys.extractDeclaredKeys(null, "VISUAL_FINGERPRINT_KEYS") == null,
			"null 源码视同无声明（读文件失败的上游形态，不炸、按缺位判红）");
	}

	function test_extract_declared_but_empty_array_is_not_null() {
		// `const X = [];`：声明在、键 0 个——返回空数组而非 null（调用方
		// 据此区分「没接线」与「接了空表」，两种红的消息不同）
		var src = 'const VISUAL_FINGERPRINT_KEYS = [];';
		var got = VisualFingerprintKeys.extractDeclaredKeys(src, "VISUAL_FINGERPRINT_KEYS");
		Assert.isTrue(got != null, "声明在就必须非 null");
		if (got != null) {
			Assert.equals(0, got.length);
		}
	}

	function test_extract_longer_identifier_prefix_does_not_match() {
		// VISUAL_FINGERPRINT_KEYS_EXTRA 不是 VISUAL_FINGERPRINT_KEYS 的声
		// 明——名字后紧跟标识符字符不算命中（名字后必须是空白或直接 `=`）
		var src = 'const VISUAL_FINGERPRINT_KEYS_EXTRA = ["bogus"];';
		Assert.isTrue(VisualFingerprintKeys.extractDeclaredKeys(src, "VISUAL_FINGERPRINT_KEYS") == null,
			"更长标识符的前缀误配必须不命中");
	}

	function test_extract_first_declaration_wins() {
		// 重复声明属畸形输入，不设语义——但提取必须确定：取首个匹配，
		// 不许把两个声明的键混成一份
		var src = 'const K = ["a"];\nconst K = ["b"];';
		Assert.same(["a"], VisualFingerprintKeys.extractDeclaredKeys(src, "K"));
	}

	function test_extract_ignores_strings_after_closing_bracket() {
		// 数组闭包之外的双引号字符串不属于声明（最小提取的边界：首个 `]` 截止）
		var src = 'const K = ["a"];\nconst other = ["not-in-K"];';
		Assert.same(["a"], VisualFingerprintKeys.extractDeclaredKeys(src, "K"));
	}

	function test_extract_arbitrary_const_name() {
		// constName 是参数不是写死的两个字面——提取判式对任意常量名同构
		var src = 'const FOO_BAR = ["x", "y"];';
		Assert.same(["x", "y"], VisualFingerprintKeys.extractDeclaredKeys(src, "FOO_BAR"));
	}

	function test_extract_tolerates_whitespace_around_equals() {
		// `const  K   =\n  [ … ]`：const/名字/等号/开括号之间的空白不认死
		var src = "const  K\t=\n  [\"a\"];";
		Assert.same(["a"], VisualFingerprintKeys.extractDeclaredKeys(src, "K"));
	}

	// ----------------------------------------------------------------
	// keysetDiff：集合语义的差集判定

	function test_keyset_diff_equal_sets_empty_gap_regardless_of_order() {
		// 顺序无关：记录 JSON 对象键序与声明数组序不同不是漂移（集合语义）
		var gap = VisualFingerprintKeys.keysetDiff(["a", "b", "c"], ["c", "a", "b"]);
		Assert.equals(0, gap.missing.length);
		Assert.equals(0, gap.extra.length);
	}

	function test_keyset_diff_missing_keys_sorted() {
		// expected 有 actual 无 = missing（维度丢了——防呆的核心命中面）；
		// 输出字典序去重（报告可 diff 对拍）
		var gap = VisualFingerprintKeys.keysetDiff(["fillTextCalls", "jpg", "png"], ["png"]);
		Assert.same(["fillTextCalls", "jpg"], gap.missing);
		Assert.equals(0, gap.extra.length);
	}

	function test_keyset_diff_extra_keys_sorted() {
		// actual 有 expected 无 = extra（烤进了不再采集/未登记的键）
		var gap = VisualFingerprintKeys.keysetDiff(["png"], ["png", "zebra", "apple"]);
		Assert.equals(0, gap.missing.length);
		Assert.same(["apple", "zebra"], gap.extra);
	}

	function test_keyset_diff_both_directions() {
		var gap = VisualFingerprintKeys.keysetDiff(["a", "b"], ["b", "c"]);
		Assert.same(["a"], gap.missing);
		Assert.same(["c"], gap.extra);
	}

	function test_keyset_diff_duplicates_are_set_semantics() {
		// 重复键不构成差异（提取端不去重，比较端按集合——重复声明不放大
		// 报告噪音）
		var gap = VisualFingerprintKeys.keysetDiff(["a", "a", "b"], ["b", "a", "a"]);
		Assert.equals(0, gap.missing.length);
		Assert.equals(0, gap.extra.length);
	}

	function test_keyset_diff_empty_expected_all_actual_is_extra() {
		var gap = VisualFingerprintKeys.keysetDiff([], ["x"]);
		Assert.equals(0, gap.missing.length);
		Assert.same(["x"], gap.extra);
	}

	function test_keyset_diff_empty_inputs_empty_gap() {
		var gap = VisualFingerprintKeys.keysetDiff([], []);
		Assert.equals(0, gap.missing.length);
		Assert.equals(0, gap.extra.length);
	}
}
