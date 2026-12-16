package wild.com.shell.business.analyzer.setup;

import wild.com.shell.business.analyzer.IParser;
import wild.com.shell.model.beast.BeastBase;

/**
 * wild.com.Shell.business.analyzer.setup.ParserBeast —— 1:1 翻译
 * （issue #247）。出自 legacy/decompiled/WildShellNc_v_5/scripts/
 * wild/com/Shell/business/analyzer/setup/ParserBeast.as（30 行），规格
 * spec/modules/wild-shell-ui.json「解析器：beastBase Object → BeastBase
 * （info/return/drop 三段）」。
 *
 * 键读取走 Reflect.field：原文 param1["info"] 式字符串键下标在 cpp 上
 * 是 Dynamic 下标访问险点（CLAUDE.md 分流），且 "return" 是 Haxe 关键字
 * 必须经反射通道——语义不变（Object 键读）。
 */
@:native("wild.com.Shell.business.analyzer.setup.ParserBeast")
@:keep
class ParserBeast implements IParser {
	// ParserBeast.as:9-12（ctor 原文 super()——无字段）
	public function new() {}

	// ParserBeast.as:14-21（三段分派原文：info→info.parse、return→
	// bReturn.parse、drop→drop.parse，返回同一个 BeastBase）
	public function parse(param1:Dynamic):Dynamic {
		var base:BeastBase = new BeastBase();
		base.info.parse(Reflect.field(param1, "info"));
		base.bReturn.parse(Reflect.field(param1, "return"));
		base.drop.parse(Reflect.field(param1, "drop"));
		return base;
	}

	// ParserBeast.as:23-26
	public var msgName(get, never):String;

	private function get_msgName():String {
		return "ParserBeast";
	}
}
