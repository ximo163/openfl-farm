package wild.com.shell.model.beast;

/**
 * wild.com.Shell.model.beast.BeastInfo —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * model/beast/BeastInfo.as（22 行），规格 spec/modules/wild-shell-ui.json
 * 「模型：放养动物列表（dynamic Array 子类）」。
 *
 * PORT-NOTE(Array 子类)：原文 `dynamic class BeastInfo extends Array`——
 * Haxe 无 Array 继承（class 的 @:arrayAccess 在 4.3.6 不被 typer 承认，
 * 只有 abstract 通道可用），落 `abstract over Array<Dynamic>` + from/to
 * 双向换算 + @:forward 数组面 + @:arrayAccess 读写——下标读写的运行时
 * 语义与 AS3 数组逐字一致（共享同一背衬数组，消费方经 Array<Dynamic>
 * 形态看同一对象）。两处已知偏差（登记候选）：
 * - Std.isOfType/Type.resolveClass 对 abstract 无运行时身份（消费方无
 *   判型/反射点，本子系统实例不跨 ApplicationDomain 反射取用）；
 * - `dynamic` 的动态字段写面无对应物（消费方只读不写子类实例动态字段，
 *   全靠下标项内的 Object 载荷）。
 * 实现阶段如需改翻译形态（组合背衬等）在同改动内同步本条注——测试只
 * 钉数组契约（parse 逐项保序入列/length/下标读），不钉具体形态。
 */
@:forward(length, push, pop, iterator, concat, shift, unshift, indexOf, slice, splice, reverse, join, toString)
abstract BeastInfo(Array<Dynamic>) from Array<Dynamic> to Array<Dynamic> {
	// BeastInfo.as:6-9（ctor 原文 super()——数组初态即空列）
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

	// BeastInfo.as:11-18（for-each 逐项 push 原文语义——追加不清空，
	// 对象按引用入列）
	public function parse(param1:Array<Dynamic>):Void {
		for (item in param1) {
			this.push(item);
		}
	}
}
