package shim;

import openfl.utils.Dictionary;
import utest.Assert;

/**
 * As3.arrayIndex：AS3 的方括号取值 `receiver[key]`（receiver 无类型（*）或
 * 键为运行期字符串时；issue #18 实现复审驳回返工）。
 *
 * changed for #228: 原类头把动机记成 TileList.as:134
 * `_loc1_[dataField] = _data[_loc2_ + _loc3_ * this.maxGrop];` 的「拼接键
 * 取值链」——已证伪：groupChild 的键 TileList.as:92 按 int 写入，AVM2 的
 * for-in 键保持写入时的 int 形态，`+` 是数值加（行主序平铺绑定；PC 原版
 * 商店/仓库完整有序画面即行为证据，真机全格沙漏恰是拼接误译的形态）。
 * TileList.hx:151 改走 As3.intOf + As3.arrAt、不经本函数——本函数只服务
 * 真字符串键/无类型 receiver 的调用点：
 * - legacy/decompiled/Master2_v_142/scripts/mc/control/FarmCommand.as:311
 *   `Number(itemData[0]) <= 0`（itemData 无类型，应答元素按字面量数字串键
 *   读）→ src/mc/control/FarmCommand.hx:315 起多处；
 * - legacy/decompiled/main3_v_221/scripts/module/friend/FriendsModel.as:428
 *   `param1[_loc3_][0]`（外层值无类型，String 分支之外按数组 [0] 取）→
 *   src/module/friend/FriendsModel.hx:430/:445；
 * - legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/profile/
 *   ProfileMsg.as:271 `_loc10_[param1["domain"]]`（Array receiver，键为
 *   运行期值的字串化）→ src/mc/view/main/window/profile/ProfileMsg.hx:246、
 *   ProfileLog.hx:143、ProfileCost.hx:126。
 *
 * 语义（issue #18 复审定稿，AVM2 数组下标规则）：键是正则无符号整数字串
 * （无前导零、≤ 2^32-2）就按下标访问（越界 undefined→null）；其余字串走
 * 动态属性——数组上没人挂过这类属性，等价 undefined→null。
 * - Dictionary 混键种：legacy/decompiled/main3_v_221/scripts/com/qzone/qui/
 *   containers/ViewStack.as:25-28——读门按 name 字符串键（`!this._childObject
 *   [param1.name]`）、写入按对象键（`this._childObject[param1] = true`），
 *   字符串键从未写入 → 读门恒过（去重从未生效），ViewStack.hx 照译死门。
 */
class As3ArrayIndexTest {
	public function new() {}

	// changed for #228: 原名 testTileListConcatKeyBinding，键集沿 TileList.as:134
	// 拼接链推导（已证伪，见类头）——断言本体保留（七个键→期望原样，键改
	// 直写字面量）：AVM2 数组下标规则（issue #18）在多位数字串形态下的
	// 行为表。24 元素数据：多位正则串（"10","20"）仍按下标取（规则不限
	// 位数，只卡前导零与 2^32-2）；越界（"230","112","912" ≥ length）与
	// 多字符前导零（"00","012"）→ undefined
	public function testMultiDigitStringKeyLookup() {
		var data:Array<Dynamic> = [];
		for (i in 0...24) {
			data[i] = "elem" + i;
		}
		Assert.equals(null, As3.arrayIndex(data, "00"), "多字符前导零非正则 → undefined");
		Assert.equals("elem10", As3.arrayIndex(data, "10"), "多位正则串按下标：data[10]");
		Assert.equals("elem20", As3.arrayIndex(data, "20"), "多位正则串按下标：data[20]");
		Assert.equals(null, As3.arrayIndex(data, "230"), "多位正则串越界 → undefined");
		Assert.equals(null, As3.arrayIndex(data, "012"), "多字符前导零非正则 → undefined");
		Assert.equals(null, As3.arrayIndex(data, "112"), "多位正则串越界 → undefined");
		Assert.equals(null, As3.arrayIndex(data, "912"), "多位正则串越界 → undefined");
	}

	// 正则数字串 = 下标访问的边界表
	public function testCanonicalIndexLookup() {
		var data:Array<Dynamic> = ["a", "b", "c"];
		Assert.equals("a", As3.arrayIndex(data, "0"), "单字 0 正则");
		Assert.equals("c", As3.arrayIndex(data, "2"), "末位");
		Assert.equals(null, As3.arrayIndex(data, "3"), "越界 undefined");
		Assert.equals(null, As3.arrayIndex(data, "00"), "前导零非正则");
		Assert.equals(null, As3.arrayIndex(data, "01"), "前导零非正则");
		Assert.equals(null, As3.arrayIndex(data, ""), "空串动态属性");
		Assert.equals(null, As3.arrayIndex(data, "1.5"), "小数串动态属性");
		Assert.equals(null, As3.arrayIndex(data, "1e2"), "指数串动态属性");
		Assert.equals(null, As3.arrayIndex(data, "-1"), "带符号串动态属性");
		Assert.equals(null, As3.arrayIndex(data, "2x"), "非数串动态属性");
		Assert.equals(null, As3.arrayIndex(data, "9999999999"), "超 2^32-2 按属性名");
		Assert.equals(null, As3.arrayIndex(null, "0"), "null 数组");
	}

	// ViewStack.as:25-28 的死门机制：同一 Dictionary 对象键写入后，name
	// 字符串键读恒 miss（undefined）——去重从未生效，addView 重复入列照译
	public function testViewStackDictionaryMixedKeys() {
		var dict:Dictionary<{}, Bool> = new Dictionary<{}, Bool>();
		var child:Dynamic = {"name": "view0"};
		dict.set(child, true);
		Assert.equals(null, dict.get("view0"), "name 键从未写入恒 miss");
		Assert.equals(true, dict.get(child), "对象键照常读回");
	}
}
