package com.qzone.qui.controls;

import openfl.events.Event;
import support.FakeStage;
import utest.Assert;

/**
 * UIComponent.delayCall/delayCallFn 的 RENDER 帧重放去重语义（issue #239，
 * write-tests 阶段对现有实现红）。
 *
 * 被测行为（AS3 语义就是需求）：UIComponent.as:48-66 的 delayCall 把
 * `this.renderCalls[param1] = rest`（:56）存进以**方法闭包**为键的
 * flash.utils.Dictionary（:24）——同键二次赋值即覆盖：同帧同方法只重放一次
 * （去重）且 rest 后写覆盖。AS3/AVM2 里同一方法两次提取的方法闭包相等，
 * Flash 侧 Dictionary 天然去重；本仓翻译的 renderCalls 用 openfl Dictionary
 * （函数键落 ObjectMap，按对象身份存键）——html5 的 $bind 按对象缓存方法
 * 闭包同样去重（CI 画面比对恒绿的原因），hxcpp 每次提取闭包都是新对象、
 * 身份各异不去重（真机「卖出果实」确认框正文整块下移 44px 压按钮，issue
 * #239 根因）。delayCallFn 的重放（:156-159）for-in 每键 apply 一次后
 * delete：每帧每键恰一次、跨帧不残留。
 *
 * 失败现场链路（这个语义为什么值一张单）：ConfirmWindow.as:48-91 的
 * setSize 先在 :75 算 `_alertText.y = _confirmIcon.y + _confirmIcon.height
 * + 50`（读到的是上次值 0），后才在 :90 放 `_confirmIcon.y = 40`——setSize
 * 每帧跑一次时正文落在 0+iconH+50（PC 形态），同帧跑第二次读到图标 y=40、
 * 正文下移 40（真机形态）。setData 连写三次尺寸（ConfirmWindow.hx setData
 * 的 height/width/height 三段赋值，set_width/set_height 各
 * delayCall(this.setSize)）——Flash 里三写去重成一次，hxcpp 上全部重放。
 *
 * eval 先红条件（issue 预留的取舍，write-tests 容器内实测后自决）：eval
 * 解释器上方法闭包两次提取 `==` 为假、Reflect.compareMethods 为真——与
 * hxcpp 同形态，直接先红；issue 预留的「可注入比较器 / 独立纯函数」构造
 * 不需要。
 *
 * 测法：DelayCallProbe extends UIComponent 覆写 setSize/setEnabled 计数；
 * support.FakeStage（issue #44 的无窗口 Stage）+ 反射写 DisplayObject.stage
 * 物理位（(default,null)，TaskTest 先例）——delayCall 走真 stage 分支
 * （stage 挂 Event.RENDER 监听 + stage.invalidate()，UIComponent.hx:65-67），
 * 测试手动派发一次 Event.RENDER 走 delayCallFn 真身重放。FakeStage 空实例
 * 需补钉 `__children=[]`：delayCallFn 的
 * `param1.currentTarget.removeEventListener(...)` 里 currentTarget 的类型
 * 是 openfl.utils.Object 动态代理，eval 上 hasField 见不到方法名（方法不在
 * 物理字段表）→ 落 DisplayObjectContainer 分支 getChildByName（Object.hx:
 * 114-117）→ 遍历 __children（DisplayObjectContainer.hx:390），空实例缺该
 * 字段会 Null Access。另注：eval 上 removeEventListener 按闭包身份比对、
 * 摘不净监听——多挂的 delayCallFn 重放空表是 no-op，不影响计数断言（首个
 * 到达的监听把 renderCalls 应用即清）；每用例全新 rig 隔离。
 *
 * 期望值出处：应用次数 = UIComponent.as:56（Dictionary 同键覆盖=同帧同方法
 * 一次 + rest 后写覆盖）+ :156-159（每帧每键 apply 一次后 delete）；
 * 「方法闭包两次提取相等」是 AVM2 语义（Flash/html5 去重），hxcpp 差异由
 * issue #239 真机现象反推核实。setNote 的 a1/b1/a2/b2 是测试自造载荷，
 * 无 legacy 出处；带参路径的依据是 delayCall 泛化签名
 * `param1:Function, ...rest`（UIComponent.as:48），仓内调用点全是无参方法
 * （setSize/setEnabled/layout/scrollChange/rebuild），eval 不容忍实参多于
 * 形参（Flash 静默忽略），故 setNote 固定吃满 2 元 rest。
 *
 * 当前实现失败点（红位，write-tests 实跑 5 断言红）：同帧同方法两次
 * delayCall → renderCalls 以闭包身份存两条 → 一次 RENDER 重放两次。
 * 四条用例红：单方法两写（setSize 跑 2 次）、带参两写（setNote 跑 2 次）、
 * 混合方法组的 setSize 半边（2 次）、跨帧用例的帧内去重断言（每帧 2 次）。
 * 恒绿的防回归面：不同方法不误并（setEnabled 恰一次）、共享舞台不同组件
 * 不互串、匿名闭包同值去重/异值不并。显示层（真机正文与按钮间距）不进
 * 单测，归 CI 画面比对与真机验收。
 */
class UIComponentDelayCallTest {
	public function new() {}

	// —— 驱动台：probe + FakeStage（见类头注的测法说明） ——

	function newRig():RenderRig {
		return new RenderRig();
	}

	// UIComponent.as:56 + AVM2 方法闭包相等：同帧同方法两次 delayCall
	// （set_width :81 与 set_height :107 各提取一次 this.setSize），
	// 一次 RENDER 只应用一次——ConfirmWindow.setData 连写三次尺寸后
	// setSize 只跑一次的 Flash 形态
	public function test_same_method_delayed_twice_runs_once_per_render() {
		var rig = newRig();
		rig.probe.width = 100; // set_width → delayCall(this.setSize)（UIComponent.as:81）
		rig.probe.height = 120; // set_height → delayCall(this.setSize)（UIComponent.as:107）
		Assert.equals(0, rig.probe.sizeCalls); // RENDER 帧前不应用（帧节流，非修复面）
		rig.renderOnce();
		Assert.equals(1, rig.probe.sizeCalls); // Dictionary 同闭包键只存一条（当前实现跑 2 次，红）
	}

	// UIComponent.as:56 的同键后写覆盖：同帧同方法两次 delayCall 各带不同
	// rest，重放恰一次且拿到最后一次的参数
	public function test_same_method_delayed_twice_keeps_last_rest() {
		var rig = newRig();
		rig.probe.delay(rig.probe.exSetNote(), ["a1", "b1"]);
		rig.probe.delay(rig.probe.exSetNote(), ["a2", "b2"]); // 再提取一次：身份各异的闭包（被测形态）
		rig.renderOnce();
		Assert.equals(1, rig.probe.noteCalls); // 同键只重放一次（当前实现跑 2 次，红）
		Assert.equals("a2", rig.probe.noteA); // rest 后写覆盖
		Assert.equals("b2", rig.probe.noteB);
	}

	// 去重不得扩大化：同帧同对象的不同方法各自成键（param1 是方法闭包，
	// setSize 与 setEnabled 不是同一个键），各重放一次
	public function test_distinct_methods_on_same_component_each_run_once() {
		var rig = newRig();
		rig.probe.width = 10; // delayCall(this.setSize)（UIComponent.as:81）
		rig.probe.height = 20; // delayCall(this.setSize)（UIComponent.as:107）——与上同键去重
		rig.probe.enabled = false; // set_enabled → delayCall(this.setEnabled)（UIComponent.as:97）
		rig.renderOnce();
		Assert.equals(1, rig.probe.sizeCalls); // setSize 两写去重成一次
		Assert.equals(1, rig.probe.enabledCalls); // setEnabled 恰一次（不同键不被吞）
	}

	// 去重不得跨对象合并：共享同一 stage 的两个组件（真实形态：一个舞台
	// 一堆窗口），各自的 renderCalls 是实例字段（UIComponent.as:12），一次
	// RENDER 双双各重放一次、互不串扰
	public function test_distinct_components_same_method_not_merged_on_shared_stage() {
		var rig = newRig();
		var other = rig.spawn();
		rig.probe.width = 5;
		other.width = 7;
		rig.renderOnce();
		Assert.equals(1, rig.probe.sizeCalls);
		Assert.equals(1, other.sizeCalls);
	}

	// UIComponent.as:159 的 delete 语义：第一帧重放后 renderCalls 清空，
	// 第二帧再次 delayCall 必须再次应用——去重状态只活在帧内，修复不允许
	// 用跨帧残留的「已见方法」表吞掉后续帧的调用
	public function test_delayed_method_runs_again_on_next_render() {
		var rig = newRig();
		rig.probe.width = 1;
		rig.probe.height = 2;
		rig.renderOnce();
		Assert.equals(1, rig.probe.sizeCalls); // 帧内去重（当前实现跑 2 次，红）
		rig.probe.width = 3;
		rig.probe.height = 4;
		rig.renderOnce();
		Assert.equals(2, rig.probe.sizeCalls); // 跨帧重新去重，第二帧照常恰一次
	}

	// 非方法闭包的键不受影响：同一匿名函数对象两次 delayCall 仍按同键去重
	// （ObjectMap 身份）；两个不同匿名函数是两个键、都重放——修复用的
	// 键比较不得把「不同匿名闭包」并成一条（eval 实测 compareMethods 同值
	// 为真、异值为假）
	public function test_anonymous_closures_dedup_by_identity_not_overmerged() {
		// 同一匿名函数对象两次 → 一次
		var rig = newRig();
		var calls = 0;
		var fn:Dynamic = function(a:Dynamic, b:Dynamic):Void {
			calls++;
		};
		rig.probe.delay(fn, [1, 2]);
		rig.probe.delay(fn, [3, 4]);
		rig.renderOnce();
		Assert.equals(1, calls);

		// 两个不同匿名函数 → 各一次
		var rig2 = newRig();
		var callsA = 0;
		var callsB = 0;
		var g1:Dynamic = function(a:Dynamic, b:Dynamic):Void {
			callsA++;
		};
		var g2:Dynamic = function(a:Dynamic, b:Dynamic):Void {
			callsB++;
		};
		rig2.probe.delay(g1, [1, 2]);
		rig2.probe.delay(g2, [3, 4]);
		rig2.renderOnce();
		Assert.equals(1, callsA);
		Assert.equals(1, callsB);
	}
}

/** UIComponent 的仪器化子类：覆写三个被 delayCall 的方法记数/收参。
 * delayCall 泛化契约允许任意函数 + rest，仓内调用点都是无参方法，setNote
 * 是带参钉子（为什么带参见测试类头注）。 */
private class DelayCallProbe extends UIComponent {
	public var sizeCalls:Int = 0;
	public var enabledCalls:Int = 0;
	public var noteCalls:Int = 0;
	public var noteA:Dynamic = null;
	public var noteB:Dynamic = null;

	public function new() {
		super();
	}

	private override function setSize():Void {
		sizeCalls++;
	}

	private override function setEnabled():Void {
		enabledCalls++;
	}

	// rest 恒按 2 元给足：eval 不容忍实参多于形参（Flash 静默忽略）
	private function setNote(a:Dynamic, b:Dynamic):Void {
		noteCalls++;
		noteA = a;
		noteB = b;
	}

	// 每次调用独立提取一次闭包——两次提取身份各异正是被测形态（hxcpp
	// 不去重的形态；Flash 上两次提取相等）
	public function exSetNote():Dynamic {
		return this.setNote;
	}

	public function delay(fn:Dynamic, ?rest:Array<Dynamic>):Void {
		this.delayCall(fn, rest);
	}
}

/** probe + FakeStage 组合台：stage 注入走 delayCall 的真 stage 分支，
 * renderOnce 手动派发一次 Event.RENDER 走 delayCallFn 真身（真实链路上
 * Stage 渲染时派发 RENDER，无窗口测试环境没有渲染循环，FrameTimerTest
 * 手动派 ENTER_FRAME 同款）。 */
private class RenderRig {
	public var probe:DelayCallProbe;
	public var stage:Dynamic;

	public function new() {
		probe = new DelayCallProbe();
		stage = FakeStage.make();
		// delayCallFn 的 `currentTarget.removeEventListener(...)`：Event.currentTarget
		// 的类型是 openfl.utils.Object 动态代理，eval 上 hasField 见不到方法名 →
		// 落 DisplayObjectContainer 分支 getChildByName → 遍历 __children——
		// FakeStage 是跳过 ctor 的空实例，缺该字段会 Null Access，钉一只空数组
		Reflect.setField(stage, "__children", []);
		// DisplayObject.stage 是 (default,null) 物理位（openfl 9.5.2
		// DisplayObject.hx:873），eval 上反射写后 `this.stage` 直读（TaskTest
		// injectStage 同款）
		Reflect.setField(probe, "stage", stage);
	}

	// 共享同一 stage 的第二只 probe（不同组件不互串的用例）
	public function spawn():DelayCallProbe {
		var more = new DelayCallProbe();
		Reflect.setField(more, "stage", stage);
		return more;
	}

	public function renderOnce():Void {
		stage.dispatchEvent(new Event(Event.RENDER));
	}
}
