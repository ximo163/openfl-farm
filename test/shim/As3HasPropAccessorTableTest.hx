package shim;

import utest.Assert;

/**
 * As3.hasProp 的 __properties__ 存取器表感知（issue #144 write-tests，
 * 表项判真各行对现行实现失败）。
 *
 * 背景（issue #144 根因 3 + 本 bundle 实证）：haxe js 生成器把 (get,never)/
 * (get,set) 存取器编译成 __properties__ 表 + get_/set_ 方法。本仓 html5
 * bundle（export/html5/bin/OpenflFarm.js，openfl 9.5.2）的 DisplayObject
 * 原型持有：
 *   $extend(EventDispatcher.prototype, { ..., get_x: function(){...},
 *     ..., __properties__: {set_y:"set_y",...,get_x:"get_x",...} })
 * 表项值是「方法名字串」；haxe js std 的 Reflect.getProperty/setProperty
 * 消费的正是这张表（`o.__properties__["get_"+f]` / `["set_"+f]` 命中才经
 * 方法名调 get_/set_，OpenflFarm.js 内 Reflect.getProperty 原文核对）。
 * #138 给 hasProp 补的 get_/set_ 闭包关在本 bundle 上恰好可见（微探针实证
 * 现行 As3.hasProp(sprite,"x") 已 true——issue #144 的「恒 false」是 #138
 * 落地前的旧态），但「存取器登记进 __properties__」这条 canonical 通道对
 * hasProp 仍是盲区：闭包可见是生成器/DCE 的副产品（dce full 下无 typed
 * 引用的闭包与表同被裁，#138 lesson），登记面本身只在表里。issue #144
 * 要求 hasProp 补表感知——与 getProperty/setProperty 同源的通道补齐存在性
 * 判定（仓库弹窗幽灵位图的断点链：hasProp 恒假 → copyProperties 静默跳过
 * x/y）。
 *
 * 期望值出处：
 * - // issue #144 测试要求原文：「hasProp 对『携带 __properties__ 存取器
 *   表的合成对象』判真、对缺位属性判假、值为 null 的真字段两侧判真
 *   （AS3 hasOwnProperty 不看值，shim 头注已载）、纯数据对象/原型方法
 *   路径语义不变」+ 修复方案「查 __properties__["get_"+name]/["set_"+name]」
 *   ——get_/set_ 任一半边在册即判有（set-only 存取器在 AS3 是合法 trait，
 *   lesson #138 LipiScrollBar 段）。
 * - 合成对象形状 = html5 bundle 实测（上引 OpenflFarm.js）：表项值为方法
 *   名字串；**表挂在原型层**——探针实证 `Reflect.hasField(o,"__properties__")`
 *   为 false、`Reflect.field(o,"__properties__")` 非空。eval 合成不出「原型
 *   层、非自有」的字段（eval 无用户可见原型），只能把表做成自有字段，所以
 *   「表必须经 Reflect.field 通道查、不能用 hasField」这条 eval 侧测不到，
 *   由本头注钉住——implement 按本 bundle 实证选通道，别用 hasField 查表。
 * - 值为 null 的真字段判真：AS3 hasOwnProperty 是 trait 查询不看值
 *   （shim/As3.hx hasProp 头注既有声明，#18 立、#138 沿用；本文件在
 *   「携带表」语境再钉一遍——表感知只补不吞，物理字段判定保持优先）。
 *
 * 现状红绿：表项判真各行为红（现行 hasProp 只查物理字段与 get_/set_ 闭包，
 * 不认 __properties__ 表）；缺位判假、坏表值不判有、null 值真字段、纯数据
 * 对象、原型方法、#138 闭包通路、null 对象各行现行已绿，是修复的回归护网
 * （全仓 394 处 hasProp 调用面绝大多数是 JSON/CGI 下发纯数据对象，修复后
 * 这些路径判定不变）。nodeboot 开窗探针的修复前后对拍按 issue 走 implement
 * 阶段的验收证据。
 */
class As3HasPropAccessorTableTest {
	public function new() {}

	// 核心红行：携带 __properties__ 表的接收者，get_X/set_X 任一半边在册
	// 即判有（issue #144 查法）；匿名合成（bundle 原型表的 eval 等价：表做
	// 成自有字段）与类载体合成同组。
	public function test_hasProp_accessor_table_rows() {
		var anon:Dynamic = {
			"__properties__": {
				"get_x": "get_x",
				"set_x": "set_x",
				"get_visible": "get_visible",
				"set_height": "set_height"
			}
		};
		var subject = new TableSubject();
		// [对象, 名, 期望, 行说明]
		var rows:Array<Array<Dynamic>> = [
			[anon, "x", true, "(get,set) 成对表项判有——issue #144 核心红行"],
			[anon, "visible", true, "get_ 半边单独在册判有（get-only 存取器）"],
			[anon, "height", true, "set_ 半边单独在册判有（set-only 存取器）"],
			[subject, "x", true, "类载体表项判有——表经类实例可达"],
			[subject, "visible", true, "类载体 get_ 半边判有"],
			[subject, "height", true, "类载体 set_ 半边判有"],
			[anon, "noSuchTrait", false, "缺位属性判假——在册表不等于无限判有"],
			[subject, "noSuchTrait", false, "类载体缺位判假"],
		];
		for (row in rows) {
			Assert.equals(row[2], As3.hasProp(row[0], row[1]), row[3]);
		}
	}

	// 表在而项不在/表值坏：判假且不崩（issue #144「对缺位属性判假」；表值
	// 非对象时 Reflect.field(字串/null, 键) 得 null——防修复把表查写成
	// 「有 __properties__ 键就判有」或裸下标炸）
	public function test_hasProp_table_present_but_no_entry_or_bad_value() {
		var emptyTable:Dynamic = {"__properties__": {}};
		Assert.isFalse(As3.hasProp(emptyTable, "x"), "空表无表项判假");
		Assert.isTrue(As3.hasProp(emptyTable, "__properties__"), "表键自身是真字段判有——物理字段语义不因表内容改变");
		var stringTable:Dynamic = {"__properties__": "not-a-table"};
		Assert.isFalse(As3.hasProp(stringTable, "x"), "表值为字串（非表）不判有");
		var nullTable:Dynamic = {"__properties__": null};
		Assert.isFalse(As3.hasProp(nullTable, "x"), "表值 null 不判有");
	}

	// 值为 null 的真字段两侧判真（issue #144：AS3 hasOwnProperty 不看值，
	// shim/As3.hx hasProp 头注既有声明）：纯数据对象语境 + 携带表语境两侧
	// 都照旧判有——表感知只补不吞，物理字段的 hasField 判定保持优先。
	public function test_hasProp_null_valued_real_field_both_contexts() {
		var plain:Dynamic = {"nullKey": null, "a": 1};
		Assert.isTrue(As3.hasProp(plain, "nullKey"), "纯数据对象 null 值键判有");
		var withTable:Dynamic = {
			"__properties__": {"get_x": "get_x"},
			"nullKey": null
		};
		Assert.isTrue(As3.hasProp(withTable, "nullKey"), "携带表对象上的 null 值真字段照旧判有");
		Assert.isFalse(As3.hasProp(withTable, "missing"), "携带表对象缺位照旧判假");
		Assert.isTrue(As3.hasProp(new TableSubject(), "nullField"), "类载体 null 值真字段判有");
	}

	// 纯数据对象/原型方法/闭包通路语义不变（issue #144 要求；#18 既有语义 +
	// #138 闭包关的回归护网——Haxe 类真存取器在 eval 上无 __properties__ 表
	// [探针实证 Reflect.field(f,"__properties__")==null]，只能经 get_ 闭包关
	// 判有，表感知不得使该通路回退）
	public function test_hasProp_data_object_and_closure_paths_unchanged() {
		var data:Dynamic = {"a": 1};
		Assert.isTrue(As3.hasProp(data, "a"), "纯数据对象真键判有");
		Assert.isFalse(As3.hasProp(data, "missing"), "纯数据对象缺位判假");
		// 键名撞车 get_x 但值非函数：闭包关（isFunction 假）与表关（无表）
		// 都不认——数据对象上没人声明存取器
		var coincident:Dynamic = {"get_x": "notAFunction"};
		Assert.isFalse(As3.hasProp(coincident, "x"), "get_x 形键名撞车（值非函数）不判有");
		// 函数值 get_x 键：#138 闭包关照旧判有
		var closure:Dynamic = {};
		Reflect.setField(closure, "get_x", function():Int {
			return 1;
		});
		Assert.isTrue(As3.hasProp(closure, "x"), "#138 闭包关（get_ 函数可见）回归护网");
		// 类载体：物理字段/原型方法照旧
		var subject = new TableSubject();
		Assert.isTrue(As3.hasProp(subject, "plainField"), "物理字段判有");
		Assert.isTrue(As3.hasProp(subject, "protoMethod"), "原型方法判有");
		// Haxe 真存取器经闭包关照旧（WelcomeTaskWindow.disableAnimation 形状）
		var accessor = new AccessorSubject();
		Assert.isTrue(As3.hasProp(accessor, "disableAnimation"), "(get,never) Haxe 存取器照旧判有——表关不能使其回退");
		Assert.isTrue(As3.hasProp(accessor, "toolTip"), "(get,set) Haxe 存取器照旧判有");
		Assert.isFalse(As3.hasProp(null, "anything"), "null 对象判无");
	}
}

/**
 * 表载体：__properties__ 做成实例字段（eval 合成不出原型层表，见类头注），
 * 表项值为方法名字串（bundle 实测形态），不带 get_/set_ 闭包——把
 * 「登记面」与「闭包可见」两条通道分开钉。物理字段/值为 null 的物理字段/
 * 原型方法三件是既有语义的对照行。
 */
private class TableSubject {
	public var __properties__:Dynamic;
	public var plainField:String = "v";
	public var nullField:String = null;

	public function new() {
		__properties__ = {
			"get_x": "get_x",
			"set_x": "set_x",
			"get_visible": "get_visible",
			"set_height": "set_height"
		};
	}

	public function protoMethod():Void {}
}

/** Haxe 真存取器载体（#138 闭包关的回归护网，WelcomeTaskWindow/UIComponent 形状）。 */
private class AccessorSubject {
	public var disableAnimation(get, never):Bool;
	public var toolTip(get, set):String;

	public function new() {}

	private function get_disableAnimation():Bool {
		return true;
	}

	private function get_toolTip():String {
		return "tip";
	}

	private function set_toolTip(value:String):String {
		return value;
	}
}
