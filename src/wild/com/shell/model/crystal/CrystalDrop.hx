package wild.com.shell.model.crystal;

import openfl.errors.Error;

/**
 * wild.com.Shell.model.crystal.CrystalDrop —— write-tests stub（issue #247）。
 * 真身 1:1 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * model/crystal/CrystalDrop.as（22 行），规格 spec/modules/wild-shell-ui.json
 * 「模型：水晶掉落列表（dynamic Array 子类）」。
 * PORT-NOTE(Array 子类) 与签名面说明同 BeastInfo.hx 类头。
 */
@:forward(length, push, pop, iterator, concat, shift, unshift, indexOf, slice, splice, reverse, join, toString)
abstract CrystalDrop(Array<Dynamic>) from Array<Dynamic> to Array<Dynamic> {
	// CrystalDrop.as:6-9（ctor 原文 super()——数组初态即空列）
	public function new() {
		this = [];
	}

	@:arrayAccess
	private inline function arrGet(param1:Int):Dynamic {
		return this[param1];
	}

	@:arrayAccess
	private inline function arrSet(param1:Int, param2:Dynamic):Dynamic {
		this[param1] = param2;
		return param2;
	}

	// CrystalDrop.as:11-18（write-tests stub：真身随 implement）
	public function parse(param1:Array<Dynamic>):Void {
		throw new Error("not implemented");
	}
}
