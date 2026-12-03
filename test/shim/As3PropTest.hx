package shim;

import openfl.display.Sprite;
import utest.Assert;

/**
 * As3.hasProp / As3.propOf 的存取器语义矩阵（issue #138 write-tests，
 * 对现行实现失败）。
 *
 * 背景（issue #138 根因，双失守）：Haxe 的 (get,never)/(get,set) 存取器
 * 属性在 js/eval 上没有名为 x 的物理字段，原型链上只有 get_x——
 * `Reflect.hasField` 与 `Reflect.field` 双 null（eval/js 双目标探针实证，
 * 本文件的 PropSubject 形状就是探针的固化）。PopUpLayer.hx:75/:117 探测
 * As3.hasProp 后用 Reflect.field 读 `param1["disableAnimation"]`，于是
 * (get,never)=true 的窗口（WelcomeTaskWindow.hx:208）恒走不进原版的无
 * 动画分支——弹框点确定后闪烁一下再消失。
 *
 * 期望值出处：
 * - AS3 hasOwnProperty 的 trait 语义（AVM2：类定义的成员——方法与 get/set
 *   存取器——不看值一律判有；缺位判无；探测本身不触发 getter 求值）。
 *   原版消费面 legacy/decompiled/main3_v_221/scripts/com/qzone/qui/
 *   managers/PopUpLayer.as:63 与 :111——`param1.hasOwnProperty(
 *   "disableAnimation") == true && param1["disableAnimation"] == true`
 *   （先探测、后方括号读值，读值经 getter 得 true）。
 * - legacy/decompiled/main3_v_221/scripts/module/task/welcome/
 *   WelcomeTaskWindow.as:218-221（`public function get
 *   disableAnimation() : Boolean { return true; }`）。
 * - propOf 契约（shim，原版没有的助手）：// issue #138——语义 = AS3 的
 *   `obj["name"]` 读值：物理字段直读；有 get_<name> 则调 getter 求值；
 *   原型方法返函数本体（PopUpLayer.as:127-129 的 `param1["onEffectEnd"]`
 *   读值链）；缺位/null 对象返 null（AS3 undefined → 本仓 null）。
 * - shim/As3.hx hasProp 既有头注「走原型链与属性 getter」（#18 立的
 *   设计意图，实现只差存取器半边）——本矩阵把漏掉的那半边钉死。
 *
 * 现状红绿：hasProp 的 (get,never)/(get,set) 两行与全部 propOf 用例对
 * 现行实现失败（propOf 尚是 not-implemented stub）；其余行（物理字段/
 * null 值字段/@:isVar/原型方法/缺位/null 对象/匿名对象/openfl 库内属性）
 * 现行已绿，是修复的回归护网。
 */
class As3PropTest {
	public function new() {}

	// hasProp 的 trait 矩阵（AS3 hasOwnProperty 语义）：[名, 期望, 行说明]
	public function test_hasProp_trait_matrix() {
		var s = new PropSubject();
		var rows:Array<Array<Dynamic>> = [
			["plainField", true, "物理字段判有"],
			["nullField", true, "值为 null 的物理字段判有（AS3 hasOwnProperty 不看值——shim/As3.hx hasProp 头注既有声明）"],
			["isVarProp", true, "@:isVar（物理字段 + get_/set_ 方法并存）判有"],
			["disableAnimation", true, "(get,never) 存取器判有——#138 核心红行（WelcomeTaskWindow.as:218-221 形状）"],
			["toolTip", true, "(get,set) 存取器判有——UIComponent.toolTip 形状（UIComponent.hx:118，ToolTipLayer 探测链，issue #138 点名同型受害者）"],
			["protoMethod", true, "原型方法判有（#18 既有语义，回归护网）"],
			["noSuchTrait", false, "缺位判无（回归护网）"],
		];
		for (row in rows) {
			Assert.equals(row[1], As3.hasProp(s, row[0]), row[2]);
		}
		Assert.isFalse(As3.hasProp(null, "anything"), "null 对象判无（回归护网）");
	}

	// openfl 库内 get/set 同病同治：DisplayObject.name 是 openfl 9.5.2 的
	// (get,set)（物理字段是 __name，eval 探针实证 hasField=false、
	// get_name 可见）——ToolTipLayer 对 UIComponent.toolTip 的探测链
	// （issue #138「这些链随本次修复一并恢复原版行为」）；mouseEnabled
	// 是 openfl 物理字段作对照行。
	public function test_hasProp_openfl_library_accessor() {
		var s = new Sprite();
		Assert.notNull(s.name); // 强类型读值正常（ctor 写 "instanceN"）
		Assert.isTrue(As3.hasProp(s, "name"), "openfl (get,set) 属性判有");
		Assert.isTrue(As3.hasProp(s, "mouseEnabled"), "openfl 物理字段判有（对照）");
	}

	// hasOwnProperty 是 trait 查询：探测不触发 getter 求值（AVM2 语义，
	// 读值侧才求值）。getter 计数器钉「探测零副作用」——修复前 false、
	// 修复后 true，两态都不许调 getter。
	public function test_hasProp_probe_does_not_evaluate_getter() {
		var s = new PropSubject();
		As3.hasProp(s, "disableAnimation");
		Assert.equals(0, s.getterCalls, "探测不调 getter");
	}

	// 匿名数据对象（JSON 下发面）不受存取器语义影响——hasProp 既有通路
	// 的回归护网（hasProp 的大量调用点都是这种形状）。
	public function test_hasProp_anonymous_object() {
		var o:Dynamic = {"a": 1, "b": null};
		Assert.isTrue(As3.hasProp(o, "a"));
		Assert.isTrue(As3.hasProp(o, "b"), "null 值键判有");
		Assert.isFalse(As3.hasProp(o, "c"));
	}

	// propOf 读值：getter 求值——每次读都过 getter，不是读影子字段
	//（WelcomeTaskWindow.as:218-221 的方括号读值在 AS3 走 getter 得 true）
	public function test_propOf_evaluates_getter_each_read() {
		var s = new PropSubject();
		Assert.equals(true, As3.propOf(s, "disableAnimation"));
		Assert.equals(1, s.getterCalls, "读值过 getter");
		Assert.equals(true, As3.propOf(s, "disableAnimation"));
		Assert.equals(2, s.getterCalls, "每次读值都过 getter");
	}

	// (get,set) 的读值过 getter、不触发 setter（UIComponent.toolTip 形状）
	public function test_propOf_getset_reads_via_getter_not_setter() {
		var s = new PropSubject();
		Assert.equals("tip", As3.propOf(s, "toolTip"));
		Assert.equals(1, s.readCalls, "读值过 getter");
		Assert.equals(0, s.writeCalls, "读值不触发 setter");
	}

	// 物理字段直读：普通字段、null 值字段（读值 null——判有归 hasProp）、
	// @:isVar（物理字段 + getter 直通，字段/ getter 两种取法同值，
	// 不钉 propOf 的内部取法）
	public function test_propOf_physical_fields() {
		var s = new PropSubject();
		Assert.equals("v", As3.propOf(s, "plainField"));
		Assert.isNull(As3.propOf(s, "nullField"), "null 值字段读值 null");
		Assert.equals(9, As3.propOf(s, "isVarProp"));
		// 匿名对象（JSON 下发面）照常直读
		var o:Dynamic = {"a": 1, "b": null};
		Assert.equals(1, As3.propOf(o, "a"));
		Assert.isNull(As3.propOf(o, "b"));
	}

	// 缺位/null 对象/原型方法：obj["m"] 对方法返函数本体
	//（PopUpLayer.as:127-129 的 onEffectEnd 读值后 is Function 再调用），
	// 缺位与 null 对象落 null（AS3 undefined → 本仓 null）
	public function test_propOf_missing_method_and_null_object() {
		var s = new PropSubject();
		Assert.isNull(As3.propOf(s, "noSuchTrait"), "缺位读值 null");
		Assert.isNull(As3.propOf(null, "anything"), "null 对象读值 null");
		Assert.isTrue(Reflect.isFunction(As3.propOf(s, "protoMethod")), "原型方法读值返函数本体");
	}
}

/**
 * 矩阵载体：六种成员形状各一枚（物理字段/值为 null 的物理字段/@:isVar/
 * (get,never)/(get,set)/原型方法），三个计数器钉「探测不求值、读值求值」。
 */
private class PropSubject {
	// 物理字段（AS3 实例字段）
	public var plainField:String = "v";

	// 值为 null 的物理字段：AS3 hasOwnProperty 不看值，判有
	public var nullField:String = null;

	// @:isVar（(get,set) + 物理字段并存）：getter 直通物理字段，propOf
	// 无论走字段还是 getter 都得同值——不钉内部取法
	@:isVar public var isVarProp(get, set):Int = 9;

	// (get,never)：WelcomeTaskWindow.as:218-221 的 disableAnimation 形状
	//（Haxe 侧同形 WelcomeTaskWindow.hx:208-211）
	public var disableAnimation(get, never):Bool;

	// (get,set)：UIComponent.toolTip 形状（UIComponent.hx:118）
	public var toolTip(get, set):String;

	// getter 求值计数（hasProp 探测不该碰，propOf 读值每次 +1）
	public var getterCalls:Int = 0;
	public var readCalls:Int = 0;
	public var writeCalls:Int = 0;

	public function new() {}

	// 原型方法（#18 既有语义的载体：Reflect.field 可见）
	public function protoMethod():Void {}

	private function get_disableAnimation():Bool {
		getterCalls++;
		return true;
	}

	private function get_toolTip():String {
		readCalls++;
		return "tip";
	}

	private function set_toolTip(value:String):String {
		writeCalls++;
		return value;
	}

	private function get_isVarProp():Int {
		return isVarProp;
	}

	private function set_isVarProp(value:Int):Int {
		return isVarProp = value;
	}
}
