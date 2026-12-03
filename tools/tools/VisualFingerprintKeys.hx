package tools;

/**
 * T1 场景视觉门禁「键漂移静默」防呆的纯逻辑（// issue #113；write-tests
 * 阶段为 stub，契约由 test/tools/VisualFingerprintKeysTest.hx 与
 * test/ScenarioRunnerContractTest.hx 钉死，implement 原地填充）。
 *
 * 为什么这门存在：场景基线重采（run --update-record）跳过新旧比对直接
 * 重写基线——采集侧键集若在历次改动里悄悄变了（新增/删除/改名一个指纹
 * 键），重采会把变化后的键集**静默烤进新基线**：基线与采集侧永远一致、
 * 运行期深比永远绿，被丢掉的监控维度无人察觉（issue #113「防『键漂移
 * 静默』」）。本类把「scenario.mjs 当前采集的键集」与「入库基线记录的
 * 键集」的一致性变成可判定的纯逻辑。
 *
 * 职责边界：本类只做 源码文本/键集 → 判定 的纯逻辑，不读文件——
 * scenario.mjs 源码文本与记录 JSON 由调用方读入喂进来。
 *
 * 键集两处形态（出处：tools/scenario.mjs 驱动侧写记录 visual 段，
 * 2026-12-02 在库形态——visualMeta 构造处，见 test 类头引用）：
 * - 顶层键：frameStepMs/settleShot/settleBurstPre/bootIdleStreak/
 *   realIdleBeforePumpMs/pumpedFrames/coverage（协议常量 + stats() 计数，
 *   scenario.mjs 头注「两侧同构」节）；
 * - coverage 子键：png/jpg/decodeFail/fillTextCalls/fallbackImageSources
 *   （解码覆盖与文本通道计数，ScenarioVisual.stats()）。
 * CANONICAL_* 两组常量是本 issue 钉死的登记账：采集侧指纹键的**增删**
 * 必须同步改这里 + 重采基线，否则契约门红——这正是防呆的触发点。
 *
 * scenario.mjs 侧的声明契约（implement 接线，写进该文件头注）：
 * - `const VISUAL_FINGERPRINT_KEYS = [ "…", … ];`（顶层键全量）与
 *   `const VISUAL_FINGERPRINT_COVERAGE_KEYS = [ "…", … ];`（coverage 子键
 *   全量）两条独立语句，数组内**只有双引号字符串字面、逗号与空白**（单行
 *   或多行均可），元素无注释、无表达式、无嵌套、键名不含 `]`；
 * - 这两个常量是 visualMeta 构造的驱动源（采集键集从这出，杜绝「声明一套
 *   采集另一套」）。
 * 提取判式按此契约最小解析：定位 `const <名> = [` 后首个 `]` 之前的全部
 * 双引号字符串，按声明序返回（不去重——重复声明本身由 keysetDiff 的
 * 集合语义盖住，不影响判定）。
 */
class VisualFingerprintKeys {
	/** 视觉环境指纹顶层键登记账（// issue #113；scenario.mjs visualMeta
	 * 构造处——frameStepMs/settleShot/settleBurstPre/bootIdleStreak/
	 * realIdleBeforePumpMs/pumpedFrames/coverage 七键）。增删指纹键必须
	 * 同步改这里并全量重采基线，否则契约门红。 */
	public static final CANONICAL_TOP_KEYS:Array<String> = [
		"frameStepMs",
		"settleShot",
		"settleBurstPre",
		"bootIdleStreak",
		"realIdleBeforePumpMs",
		"pumpedFrames",
		"coverage",
	];

	/** coverage 子键登记账（ScenarioVisual.stats() 的覆盖计数五件：
	 * png/jpg/decodeFail/fillTextCalls/fallbackImageSources）。 */
	public static final CANONICAL_COVERAGE_KEYS:Array<String> = [
		"png",
		"jpg",
		"decodeFail",
		"fillTextCalls",
		"fallbackImageSources",
	];

	/** scenario.mjs 侧的声明常量名（issue #113 契约，implement 接线）。 */
	public static final DECLARED_TOP_CONST:String = "VISUAL_FINGERPRINT_KEYS";
	public static final DECLARED_COVERAGE_CONST:String = "VISUAL_FINGERPRINT_COVERAGE_KEYS";

	/** 从 JS 源码文本提取 `const <constName> = [ … ];` 声明的字符串键。
	 * 契约（见类头）：数组内只有双引号字符串字面/逗号/空白；键名不含 `]`。
	 * 返回 null = 常量声明缺位（`const <constName> =` 形态找不到——含
	 * constName 被更长的标识符前缀误配的防护：名字后紧跟非空白非 `=` 的
	 * 字符不算命中）；找到声明则按声明序返回提取到的双引号字符串（0 个
	 * 也照实返回空数组——声明了空数组与没声明是两回事）。constName 按
	 * 字面拼进匹配模式（调用方传的是标识符常量名，本类只做最小提取）。
	 * 首个匹配生效（重复声明属畸形输入，不为其设语义）。 */
	public static function extractDeclaredKeys(source:String, constName:String):Null<Array<String>> {
		if (source == null || constName == null || constName.length == 0) {
			return null;
		}
		var pos = 0;
		while (pos < source.length) {
			// 定位 `const`（词界：前一个字符不能是标识符字符，后一个必须是空白）
			var at = source.indexOf("const", pos);
			if (at < 0) {
				return null;
			}
			pos = at + 5;
			if (at > 0 && isIdentChar(source.charCodeAt(at - 1))) {
				continue; // 名字里的子串（如 myconst）不是 const 关键字
			}
			if (pos >= source.length || !isWhitespace(source.charCodeAt(pos))) {
				continue;
			}
			pos = skipWhitespace(source, pos);
			// 名字逐字匹配；名字后必须是空白或 `=`（VISUAL_FINGERPRINT_KEYS_EXTRA
			// 这类更长标识符的前缀误配防护：`_` 是标识符字符，不算命中）
			var foundName = true;
			for (i in 0...constName.length) {
				if (pos + i >= source.length || source.charAt(pos + i) != constName.charAt(i)) {
					foundName = false;
					break;
				}
			}
			var end = pos + constName.length;
			if (!foundName) {
				continue;
			}
			if (end < source.length) {
				var tail = source.charCodeAt(end);
				if (!isWhitespace(tail) && tail != "=".code) {
					continue; // 名字后紧跟标识符字符（更长名字的前缀误配）
				}
			} else {
				continue; // 文件在名字处戛然而止，等号都没影
			}
			pos = skipWhitespace(source, end);
			if (pos >= source.length || source.charAt(pos) != "=") {
				continue; // 同名声明但不是 `=` 赋值形态——不是本契约的声明
			}
			pos = skipWhitespace(source, pos + 1);
			if (pos >= source.length || source.charAt(pos) != "[") {
				continue; // 赋的不是数组字面
			}
			// 首个 `]` 截止：摘取闭包内全部双引号字符串字面（按声明序，不去重）。
			// 契约只允许字符串/逗号/空白，但提取判式对多余内容不设语义——遇到
			// 非引号字符照跳过，键名按契约不含 `]`，串内转义不属于契约输入
			var keys:Array<String> = [];
			pos++;
			while (pos < source.length) {
				var ch = source.charAt(pos);
				if (ch == "]") {
					break;
				}
				if (ch == "\"") {
					var close = source.indexOf("\"", pos + 1);
					if (close < 0) {
						break; // 串未闭合（畸形输入）：截止已摘到的
					}
					keys.push(source.substring(pos + 1, close));
					pos = close + 1;
				} else {
					pos++;
				}
			}
			return keys; // 声明在（含 0 键空数组/未闭合 `]` 的截断形态）：非 null
		}
		return null;
	}

	static inline function isWhitespace(code:Int):Bool {
		return code == " ".code || code == "\t".code || code == "\n".code || code == "\r".code;
	}

	static inline function isIdentChar(code:Int):Bool {
		return (code >= "a".code && code <= "z".code)
			|| (code >= "A".code && code <= "Z".code)
			|| (code >= "0".code && code <= "9".code)
			|| code == "_".code || code == "$".code;
	}

	static function skipWhitespace(source:String, pos:Int):Int {
		while (pos < source.length && isWhitespace(source.charCodeAt(pos))) {
			pos++;
		}
		return pos;
	}

	/** 键集差集（集合语义：顺序无关、重复无关）。expected 里没出现在
	 * actual 的进 missing（采集/登记里有、记录里没有 = 维度丢了），反之进
	 * extra（记录里有、采集/登记里没有 = 烤进了不再采集的键）。两组键各
	 * 自去重后按字典序返回——报告可 diff 对拍（ModulePathScan 同款立场）。 */
	public static function keysetDiff(expected:Array<String>, actual:Array<String>):KeysetGap {
		var inActual = new Map<String, Bool>();
		for (k in actual) {
			inActual.set(k, true);
		}
		var inExpected = new Map<String, Bool>();
		for (k in expected) {
			inExpected.set(k, true);
		}
		var missing:Array<String> = [];
		for (k in inExpected.keys()) {
			if (!inActual.exists(k)) {
				missing.push(k);
			}
		}
		var extra:Array<String> = [];
		for (k in inActual.keys()) {
			if (!inExpected.exists(k)) {
				extra.push(k);
			}
		}
		missing.sort(Reflect.compare);
		extra.sort(Reflect.compare);
		return {missing: missing, extra: extra};
	}
}

typedef KeysetGap = {
	missing:Array<String>, // expected 有、actual 无（字典序去重）
	extra:Array<String>, // actual 有、expected 无（字典序去重）
};
