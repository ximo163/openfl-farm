package wild.com.shell.business.analyzer.setup;

import openfl.errors.Error;
import wild.com.shell.business.analyzer.IParser;

/**
 * wild.com.Shell.business.analyzer.setup.ParserBeast —— write-tests stub
 * （issue #247）。真身 1:1 出自 legacy/decompiled/WildShellNc_v_5/scripts/
 * wild/com/Shell/business/analyzer/setup/ParserBeast.as（30 行），规格
 * spec/modules/wild-shell-ui.json「解析器：beastBase Object → BeastBase
 * （info/return/drop 三段）」。
 *
 * 测试面（test/wild/com/shell/business/analyzer/setup/ParserBeastTest.hx）：
 * - parse（:14-21）三段分派——param1["info"]→info.parse、param1["return"]
 *   →bReturn.parse、param1["drop"]→drop.parse，返回同一个 BeastBase；
 * - 三段 parse 逐项保序（dynamic Array 子类的数组契约）；
 * - msgName（:23-26）恒 "ParserBeast"。
 */
@:native("wild.com.Shell.business.analyzer.setup.ParserBeast")
@:keep
class ParserBeast implements IParser {
	// ParserBeast.as:9-12（ctor 原文 super()——无字段）
	public function new() {}

	// ParserBeast.as:14-21（write-tests stub：真身随 implement）
	public function parse(param1:Dynamic):Dynamic {
		throw new Error("not implemented");
	}

	// ParserBeast.as:23-26（write-tests stub：真身随 implement）
	public var msgName(get, never):String;

	private function get_msgName():String {
		throw new Error("not implemented");
	}
}
