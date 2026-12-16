package wild.com.scene;

import utest.Assert;

/**
 * DataScene 纯逻辑（issue #247 write-tests，对 stub 失败）。出处逐条在
 * 用例注释：legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Scene/
 * DataScene.as（行号按 FFDec 导出文件）。
 * 实例用 `new DataScene()` 直造（ctor :73-76 原文全文 super(param1)，
 * 无单例态污染）。
 */
class DataSceneTest {
	public function new() {}

	// DataScene.as:14-19 ATTACK_TYPE 常量表：Fight/Dog/Hunter/Gun → 1/2/4/8
	// （攻击类型位值——WildScene 侧消费，spec/modules/wild-shell-ui.json
	// 「攻击类型/武器/掉落/奖励事件总线」；本条对 stub 即绿——声明形状钉板）
	public function test_attack_type_constant_table() {
		Assert.equals(1, Reflect.field(DataScene.ATTACK_TYPE, "Fight"));
		Assert.equals(2, Reflect.field(DataScene.ATTACK_TYPE, "Dog"));
		Assert.equals(4, Reflect.field(DataScene.ATTACK_TYPE, "Hunter"));
		Assert.equals(8, Reflect.field(DataScene.ATTACK_TYPE, "Gun"));
	}

	// DataScene.as:21-43 事件常量串（"manimal_change" 带 m 前缀、"weapons_
	// errror"/"crystal_errror" 三 r 拼写都是原文原样——照抄不改）
	public function test_event_constant_strings_verbatim() {
		Assert.equals("manimal_change", DataScene.ANIMAL_CHANGE); // :21
		Assert.equals("attack_action", DataScene.ATTACK_ACTION); // :23
		Assert.equals("get_weapons", DataScene.WEAPONS_CHANGE); // :25
		Assert.equals("weapons_loading", DataScene.WEAPONS_LOADING); // :27
		Assert.equals("weapons_errror", DataScene.WEAPONS_ERROR); // :29 三 r 原文
		Assert.equals("reward_change", DataScene.REWARD_CHANGE); // :31
		Assert.equals("crystal_change", DataScene.CRYSTAL_CHANGE); // :33
		Assert.equals("crystal_loading", DataScene.CRYSTAL_LOADING); // :35
		Assert.equals("crystal_errror", DataScene.CRYSTAL_ERROR); // :37 三 r 原文
		Assert.equals("attack_drops_change", DataScene.ATTACK_DROPS_CHANGE); // :39
		Assert.equals("attack_drops_add", DataScene.ATTACK_DROPS_ADD); // :41
		Assert.equals("pick_return", DataScene.PICK_RETURN); // :43
	}

	// DataScene.as:114-122 set addDrops：truthy 输入 concat 进 _drops
	// （累加不清空）+ _addDrops 暂存本批 + ATTACK_DROPS_ADD 派发
	public function test_adddrops_concatenates_and_dispatches() {
		var ds = new DataScene();
		var dispatched = 0;
		ds.addEventListener(DataScene.ATTACK_DROPS_ADD, function(_) dispatched++);
		var first:Array<Dynamic> = [{id: 1}];
		var second:Array<Dynamic> = [{id: 2}, {id: 3}];
		ds.addDrops = first;
		Assert.equals(1, dispatched, ":120 每批派发一次");
		Assert.isTrue(first == ds.addDrops, ":119 _addDrops 暂存本批引用");
		Assert.equals(1, ds.drops.length, ":118 concat 进总长");
		ds.addDrops = second;
		Assert.equals(2, dispatched);
		Assert.isTrue(second == ds.addDrops);
		Assert.equals(3, ds.drops.length, "concat 累加不清空");
	}

	// DataScene.as:116 `if(param1)`：null 输入不进 concat、不派发、
	// _drops 原样（AS3 空 Array 是 truthy——`if([])` 为 true，空批照常
	// concat/派发，不做空批特判）
	public function test_adddrops_null_is_noop() {
		var ds = new DataScene();
		var dispatched = 0;
		ds.addEventListener(DataScene.ATTACK_DROPS_ADD, function(_) dispatched++);
		ds.addDrops = null;
		Assert.equals(0, dispatched, "null 不派发");
		Assert.equals(0, ds.drops.length, "null 不进 concat");
	}

	// DataScene.as:146-153 set drops：truthy 输入整体置换 _drops +
	// ATTACK_DROPS_CHANGE 派发；null 不置换不派发
	public function test_drops_setter_replaces_and_dispatches() {
		var ds = new DataScene();
		var dispatched = 0;
		ds.addEventListener(DataScene.ATTACK_DROPS_CHANGE, function(_) dispatched++);
		ds.addDrops = [{id: 1}];
		var replacement:Array<Dynamic> = [{id: 9}];
		ds.drops = replacement;
		Assert.equals(1, dispatched, ":151 置换派发");
		Assert.isTrue(replacement == ds.drops, ":149 整体置换不是 concat");
		Assert.equals(1, ds.drops.length, "置换后只有新批");
		ds.drops = null;
		Assert.equals(1, dispatched, "null 不派发");
		Assert.isTrue(replacement == ds.drops, "null 不置换");
	}
}
