package shim;

import utest.Assert;

/**
 * issue #478：ClipProps 语义不变门（**全绿门**——这些用例在 #478 前后
 * 都必须绿，红了即回归，不是失败判据）。
 *
 * 为什么有这个门：#478 指定 ClipProps 的对象键侧表「按目标允许改弱键
 * 存法」（泄漏治理的配套；eval 无 WeakMap，按 issue 允许做不到的目标保持
 * 现状 Map 存法）。存法迁移不得改变读写/覆盖/删除/存在性/对象隔离的
 * 现有语义——ClipPropsTest 钉了读写/覆盖/隔离/多字段，但 remove 一条
 * 空缺（src/shim/ClipProps.hx:45-50 的删除语义与「没挂过也是无操作」，
 * issue #20 FriendItemRender.updateStatusFlag 起手删 status_mc["s_name"]
 * 起用）。期望值出处：ClipProps.hx 现行实现语义逐条照钉（// issue #478
 * 指认它们是 #478 迁移的行为不变量）。
 */
class ClipPropsSemanticsTest {
	public function new() {}

	// issue #478：删键后取值回 null、存在性归 false（ClipProps.hx:45-50；
	// 等价 AS3 `delete clip["name"]` 后点取）
	function testRemoveDeletesKey() {
		var a:Dynamic = {};
		ClipProps.set(a, "tipText", "浇水");
		Assert.isTrue(ClipProps.has(a, "tipText"));
		ClipProps.remove(a, "tipText");
		Assert.isFalse(ClipProps.has(a, "tipText"), "删键后 has=false");
		Assert.isNull(ClipProps.get(a, "tipText"), "删键后 get=null");
	}

	// issue #478：没挂过的对象上删键是无操作（ClipProps.hx:43 头注语义），
	// 且不得把该对象的侧表条目搞坏——随后照常挂值
	function testRemoveOnNeverSetObjectIsNoOp() {
		var a:Dynamic = {};
		ClipProps.remove(a, "tipText");
		Assert.isFalse(ClipProps.has(a, "tipText"), "未挂过删键：无操作");
		ClipProps.set(a, "tipText", "锄地");
		Assert.equals("锄地", ClipProps.get(a, "tipText"), "删空后照常挂值");
	}

	// issue #478：删一个键不动同对象的兄弟键（同对象多字段语义，
	// ClipPropsTest.testMultipleFieldsOnSameObject 的删除半边）
	function testRemoveKeepsSiblingKeys() {
		var a:Dynamic = {};
		ClipProps.set(a, "tipText", "浇水");
		ClipProps.set(a, "effect", "Move");
		ClipProps.remove(a, "tipText");
		Assert.isFalse(ClipProps.has(a, "tipText"));
		Assert.equals("Move", ClipProps.get(a, "effect"), "删 tipText 不动 effect");
	}

	// issue #478：删后重挂走全新值——不得有僵尸旧值复活
	//（弱键迁移若丢/串条目，这里最先现形）
	function testRemoveThenSetAgainRestoresValue() {
		var a:Dynamic = {};
		ClipProps.set(a, "tipText", "浇水");
		ClipProps.remove(a, "tipText");
		ClipProps.set(a, "tipText", "收获");
		Assert.equals("收获", ClipProps.get(a, "tipText"), "删后重挂取新值");
		Assert.isTrue(ClipProps.has(a, "tipText"), "删后重挂存在性恢复");
	}

	// issue #478：对象隔离的删除半边——A 上删键不碰 B 的同名键
	//（ClipPropsTest.testObjectsDoNotLeakIntoEachOther 的删除版）
	function testRemoveDoesNotTouchOtherObjects() {
		var a:Dynamic = {};
		var b:Dynamic = {};
		ClipProps.set(a, "tipText", "浇水");
		ClipProps.set(b, "tipText", "收获");
		ClipProps.remove(a, "tipText");
		Assert.isFalse(ClipProps.has(a, "tipText"), "A 删净");
		Assert.equals("收获", ClipProps.get(b, "tipText"), "B 同名键不受牵连");
	}
}
