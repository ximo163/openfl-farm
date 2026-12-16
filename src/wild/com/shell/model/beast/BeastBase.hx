package wild.com.shell.model.beast;

import wild.com.shell.model.crystal.CrystalDrop;

/**
 * wild.com.Shell.model.beast.BeastBase —— write-tests stub（issue #247）。
 * 真身 1:1 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * model/beast/BeastBase.as（24 行），规格 spec/modules/wild-shell-ui.json
 * 「模型：beastBase 三段聚合（info/bReturn/drop）」。
 * ctor 是原文全文（:14-20——三段各 new 一个空模型，没有可省的实现内容），
 * 类内无其它成员。
 */
@:native("wild.com.Shell.model.beast.BeastBase")
@:keep
class BeastBase {
	// BeastBase.as:8
	public var bReturn:BeastReturn;

	// BeastBase.as:10
	public var info:BeastInfo;

	// BeastBase.as:12
	public var drop:CrystalDrop;

	// BeastBase.as:14-20（ctor 原文全文）
	public function new() {
		this.bReturn = new BeastReturn();
		this.info = new BeastInfo();
		this.drop = new CrystalDrop();
	}
}
