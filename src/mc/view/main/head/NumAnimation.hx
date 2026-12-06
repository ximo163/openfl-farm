package mc.view.main.head;

import openfl.events.TimerEvent;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.main.head.NumAnimation —— NumAnimation.as 逐句对应（issue #93）。
 * 数值滚动动画：Timer(50) 心跳驱动 execute，每跳 currentValue 向 endValue
 * 收敛 20%（+=(end-current)*0.2），写目标对象属性时用 toFixed(0) 的
 * **字符串**（动画中），|end-current|<1 收敛时写 endValue **原数值**
 * 并停表清引用；distory 强停时同写 endValue 原值。注意与农场侧
 * common.view.NumAnimation 区分（同名异源，那边是 int 截断写值、
 * 2100000000 超界闸与 stop/end 公开面——两边原文不同，各自逐字）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/NumAnimation.as。
 *
 * `aObject[aAttr]` 方括号写走 Reflect.setProperty 通道（#189 校正：
 * 原头注「setField 在 openfl 属性上走 setter」已被 #177 像素级证据证伪
 * ——AS3 方括号写对 sealed 类存取器照样派发 setter，Reflect.setField
 * 全目标只写物理字段、静默绕过（js 落影子字段、hxcpp paccNever 旁路），
 * 生产目标 PersonInfo 的 goldValue/rpValue (get,set) 上文本刷新链会断；
 * setProperty 才是 obj[attr] 的 Haxe 对应，js std 经
 * __properties__["set_"+field] 派发；匿名结构目标无存取器、照旧落
 * 物理字段，测试面不受影响）。
 */
@:keep
class NumAnimation {
	// NumAnimation.as:9-19
	private var aObject:Dynamic;
	private var timer:Timer;
	private var startValue:Float = 0;
	private var aAttr:String;
	private var endValue:Float = 0;
	private var currentValue:Float = 0;

	// NumAnimation.as:21-29（ctor——存参后即 start()：计时器装配在构造里
	// 起跑）
	public function new(param1:Dynamic, param2:String, param3:Float, param4:Float) {
		this.aObject = param1;
		this.aAttr = param2;
		this.startValue = param3;
		this.endValue = param4;
		this.start();
	}

	// NumAnimation.as:31-43
	private function start():Void {
		if (this.timer != null) {
			this.timer.stop();
			this.timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.timer = null;
		}
		this.timer = new Timer(50);
		this.timer.addEventListener(TimerEvent.TIMER, this.onTimer);
		this.timer.start();
		this.currentValue = this.startValue;
	}

	// NumAnimation.as:45-48
	private function onTimer(param1:TimerEvent):Void {
		this.execute();
	}

	// NumAnimation.as:50-64
	private function execute():Void {
		var _loc1_:Float = this.currentValue;
		_loc1_ += (this.endValue - _loc1_) * 0.2;
		this.currentValue = _loc1_;
		Reflect.setProperty(this.aObject, this.aAttr, As3.toFixed(_loc1_, 0));
		if (Math.abs(this.endValue - _loc1_) < 1) {
			Reflect.setProperty(this.aObject, this.aAttr, this.endValue);
			this.timer.stop();
			this.timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.aObject = null;
			this.aAttr = null;
		}
	}

	// NumAnimation.as:66-80
	public function distory():Void {
		if (this.timer != null) {
			if (this.aObject != null) {
				Reflect.setProperty(this.aObject, this.aAttr, this.endValue);
				this.aObject = null;
				this.aAttr = null;
			}
			this.timer.stop();
			this.timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.timer = null;
		}
	}
}
