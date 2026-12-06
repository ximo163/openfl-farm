package mc.view.main.head;

import openfl.utils.Timer;
import utest.Assert;

/**
 * mc.view.main.head.NumAnimation 纯逻辑（issue #93 write-tests，对 stub
 * 失败）：数值滚动动画的 execute 收敛公式与三态写入、distory 强停写值。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/NumAnimation.as
 * —— execute :50-64（`currentValue += (endValue - currentValue) * 0.2`
 *   每跳收敛 20% :53-55；**动画中写 `currentValue.toFixed(0)` 的字符串**
 *   到目标属性 :56；`|endValue - currentValue| < 1` 收敛：改写
 *   **endValue 原数值**（非串）:57-58、timer.stop + 摘监听、aObject/
 *   aAttr 双引用置 null :59-62）；
 * —— distory :66-80（timer 非 null 且 aObject 非 null → 写 endValue
 *   原数值 + 双引用置 null + stop + 摘监听 + timer=null；aObject 已
 *   null（收敛后）时**不写值**——timer 停与置 null 仍执行 :67-77 的
 *   嵌套序：外层判 timer、内层判 aObject）。
 *
 * 驱动说明：ctor 存参即 start() 起 Timer（:21-29）——测试经
 * Type.createEmptyInstance 跳过 ctor，@:access 注入四字段与一枚
 * **真构造未启动**的 Timer（openfl Timer 无头可构造——probe 实证；
 * 不 start 则零真实时间依赖，execute 经私有面 @:access 直驱）。目标
 * 对象两种靶：值语义用匿名结构（原文 `aObject[aAttr]` 方括号写走
 * Reflect.setProperty——匿名结构无存取器、落物理字段，断言直读）；
 * 派发语义用 AccessorTarget（(get,set) 存取器——AS3 方括号写对
 * sealed 类存取器照样派发 setter，eval 实证 setField 不派发/
 * setProperty 派发，绕过型回归在本目标钉红）。Timer 用例间不复用。
 */
@:access(mc.view.main.head.NumAnimation)
class NumAnimationTest {
	public function new() {}

	/** 空实例 + 注入。aObject 用匿名结构，attr 键 "v"。 */
	function makeAnim(start:Float, end:Float):{anim:NumAnimation, target:Dynamic} {
		var target:Dynamic = {v: null};
		var anim:NumAnimation = cast Type.createEmptyInstance(NumAnimation);
		anim.aObject = target;
		anim.aAttr = "v";
		anim.startValue = start;
		anim.endValue = end;
		anim.currentValue = start;
		anim.timer = new Timer(50);
		return {anim: anim, target: target};
	}

	/** 存取器靶版本：aObject 用 AccessorTarget，attr 键 "rec"（(get,set)）。 */
	function makeAccessorAnim(target:AccessorTarget, start:Float, end:Float):{anim:NumAnimation, target:AccessorTarget} {
		var anim:NumAnimation = cast Type.createEmptyInstance(NumAnimation);
		anim.aObject = target;
		anim.aAttr = "rec";
		anim.startValue = start;
		anim.endValue = end;
		anim.currentValue = start;
		anim.timer = new Timer(50);
		return {anim: anim, target: target};
	}

	// execute 收敛一跳（:53-56——0→100：0+(100-0)*0.2=20，写串 "20"）
	public function test_execute_first_step_writes_string_of_rounded_value() {
		var m = makeAnim(0, 100);
		m.anim.execute();
		Assert.equals(20, m.anim.currentValue);
		Assert.equals("20", m.target.v);
		// 动画中写入是 **字符串**（toFixed(0) 返回串——:56 逐字）
		Assert.isTrue(Std.isOfType(m.target.v, String));
	}

	// 连跳收敛序列（:53——20→36→48.8→59.04：每跳补上剩余的 20%）
	public function test_execute_converges_twenty_percent_per_step() {
		var m = makeAnim(0, 100);
		m.anim.execute();
		m.anim.execute();
		Assert.floatEquals(36, m.anim.currentValue);
		m.anim.execute();
		Assert.floatEquals(48.8, m.anim.currentValue);
		m.anim.execute();
		Assert.floatEquals(59.04, m.anim.currentValue);
	}

	// 分数值取整非截断（:56 toFixed(0) 四舍五入——48.8 落 "49"：若误译
	// 成 int 截断会落 "48"，此用例分流）
	public function test_execute_rounds_fraction_up() {
		var m = makeAnim(0, 100);
		m.anim.execute();
		m.anim.execute();
		m.anim.execute();
		Assert.floatEquals(48.8, m.anim.currentValue);
		Assert.equals("49", m.target.v);
	}

	// 收敛写原数值（:57-62——|100-99.672|<1：写 endValue **数值** 100
	// 非串、stop、aObject/aAttr 置 null）
	public function test_execute_convergence_writes_numeric_end_and_clears_refs() {
		var m = makeAnim(0, 100);
		// 逐跳推到差 <1：0.8^k * 100 < 1 → k=21 时 0.922≈待验——直接
		// 步进循环到收敛（≤40 跳保险），不依赖真实时间
		var steps = 0;
		while (m.anim.aObject != null && steps < 40) {
			m.anim.execute();
			steps++;
		}
		Assert.isNull(m.anim.aObject);
		Assert.isNull(m.anim.aAttr);
		// 收敛前最后一跳 currentValue=99.672...，写入串 "100"（toFixed）
		// 后立即被收敛覆写为数值 100——终态是数值
		Assert.equals(100, m.target.v);
		Assert.isTrue(Std.isOfType(m.target.v, Float) || Std.isOfType(m.target.v, Int));
		Assert.isFalse(Std.isOfType(m.target.v, String));
	}

	// distory 强停写终值（:66-80——动画半途强停：写 endValue 原数值、
	// 双引用 null、timer null）
	public function test_distory_writes_end_value_and_clears() {
		var m = makeAnim(0, 100);
		m.anim.execute();
		Assert.equals("20", m.target.v);
		m.anim.distory();
		Assert.equals(100, m.target.v);
		Assert.isNull(m.anim.aObject);
		Assert.isNull(m.anim.timer);
	}

	// distory 在收敛后不再写（:67-77 嵌套序——aObject 已 null：外层
	// timer 非 null 进、内层 aObject 判否**不写值**；timer 仍置 null）。
	// 用例先行改 target.v 标记位，验证未被覆写
	public function test_distory_after_convergence_does_not_write() {
		var m = makeAnim(0, 100);
		var steps = 0;
		while (m.anim.aObject != null && steps < 40) {
			m.anim.execute();
			steps++;
		}
		m.target.v = "marker";
		m.anim.distory();
		Assert.equals("marker", m.target.v);
		Assert.isNull(m.anim.timer);
	}

	// 下行收敛（:53 公式无方向分支——end<start：100→0 第一跳 100+(0-100)*0.2=80）
	public function test_execute_descending_first_step() {
		var m = makeAnim(100, 0);
		m.anim.execute();
		Assert.equals(80, m.anim.currentValue);
		Assert.equals("80", m.target.v);
	}

	// 写入必须派发目标存取器（:55/:58/:72 `aObject[aAttr]` 是方括号写——
	// AS3 对 sealed 类存取器照样派发 setter：生产目标 mc PersonInfo 的
	// goldValue/rpValue (get,set)（PersonInfo.as:198 set goldValue 起
	// propertyText 文本刷新链）。#177/#189 通道口径：Reflect.setField 只写
	// 物理字段、全目标静默绕过 setter，Reflect.setProperty 才是 obj[attr]
	// 的 Haxe 对应——eval 实证 setField 不派发（与 Reflect.field 读存取器
	// 恒 null 同族），绕过型回归在本目标上就能钉红
	public function test_execute_writes_dispatch_target_setter() {
		var target = new AccessorTarget();
		var m = makeAccessorAnim(target, 0, 100);
		m.anim.execute();
		// 第一跳经 setter 进门：值是 toFixed(0) 字符串 "20"（:55）
		Assert.equals(1, target.hits);
		Assert.equals("20", target.last);
		Assert.isTrue(Std.isOfType(target.last, String));
		var steps = 1;
		while (m.anim.aObject != null && steps < 40) {
			m.anim.execute();
			steps++;
		}
		// 收敛跳先写串、再覆写 endValue 原数值（:58）——经 setter 的
		// 终值是数值 100
		Assert.equals(100, target.last);
		Assert.isTrue(Std.isOfType(target.last, Float) || Std.isOfType(target.last, Int));
	}

	// distory 强停的终值写同样必须经 setter（:72——写 endValue 原数值；
	// 一跳后强停：setter 共进 2 次门，终值数值 100）
	public function test_distory_write_dispatches_target_setter() {
		var target = new AccessorTarget();
		var m = makeAccessorAnim(target, 0, 100);
		m.anim.execute();
		Assert.equals("20", target.last);
		m.anim.distory();
		Assert.equals(100, target.last);
		Assert.equals(2, target.hits);
	}
}

/** 存取器靶：rec 是 (get,set) 存取器——hits 记 setter 进门次数、last 记
 *  最后收值；无 rec 物理字段（写物理字段的绕过通道在此靶上读不到）。
 *  属性面 Dynamic：动画中收 toFixed(0) 字符串、收敛收 Number（:56/:58
 *  两种入参形态都如实进门）。 */
private class AccessorTarget {
	public var hits:Int = 0;
	public var last:Dynamic = null;
	public var rec(get, set):Dynamic;

	public function new() {}

	private function get_rec():Dynamic {
		return this.last;
	}

	private function set_rec(param1:Dynamic):Dynamic {
		this.last = param1;
		this.hits++;
		return param1;
	}
}
