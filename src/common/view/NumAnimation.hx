package common.view;

import openfl.events.TimerEvent;
import openfl.utils.Timer;
import shim.As3;

/**
 * common.view.NumAnimation —— NumAnimation.as 逐句对应（issue #9）。
 * 数值滚动补间：50ms Timer，每步 current += (end-current)*0.2、写回
 * int(current)，收敛 (<1) 即停并直写终值。PersonInfo 的金币/经验数字用。
 */
class NumAnimation {
	// NumAnimation.as:9-19
	private var aObject:Dynamic;
	private var timer:Timer;
	private var startValue:Float = 0;
	private var aAttr:String;
	private var endValue:Float = 0;
	private var currentValue:Float = 0;

	// NumAnimation.as:21-28
	public function new(param1:Dynamic, param2:String, param3:Float, param4:Float) {
		this.aObject = param1;
		this.aAttr = param2;
		this.startValue = param3;
		this.endValue = param4;
	}

	// NumAnimation.as:30-44（startValue 超界直接收敛；表只建一次）
	public function start():Void {
		if (this.startValue > 2100000000) {
			this.stop();
			return;
		}
		if (this.timer == null) {
			this.timer = new Timer(50);
			this.timer.addEventListener(TimerEvent.TIMER, this.onTimer, false, 0, true);
			this.currentValue = this.startValue;
		}
		this.timer.start();
	}

	// NumAnimation.as:46-56（逼近步长 (end-current)*0.2；attr 写 int 截断值）
	private function onTimer(param1:TimerEvent):Void {
		var _loc2_:Float = this.currentValue;
		_loc2_ += (this.endValue - _loc2_) * 0.2;
		this.currentValue = _loc2_;
		// PORT-NOTE(#177)：原版 `this.aObject[this.aAttr] = int(_loc2_)` 是
		// 方括号写，AS3 对 sealed 类的存取器照样派发 setter（生产目标
		// PersonInfo.set_updateGold，PersonInfo.as:148-151——aObject/aAttr
		// 是 Dynamic/String 反射对）。Reflect.setField 只写物理字段、全目标
		// 静默绕过 setter（js 落影子字段、hxcpp paccNever 旁路——openfl 的
		// openfljs JS 存取器救不了 Reflect 通道，钱条动画在 html5 上一并
		// 是坏的，只是场景 fixture 的 harvest 应答不带 money 键、钱条支
		// 没进基线视野），Reflect.setProperty 才是 obj[attr] 的 Haxe 对应；
		// 匿名结构目标无存取器，照旧落物理字段
		Reflect.setProperty(this.aObject, this.aAttr, As3.intOf(_loc2_));
		if (Math.abs(this.endValue - _loc2_) < 1) {
			this.stop();
		}
	}

	// NumAnimation.as:58-68（停表 + 属性直写终值（Number，无 int 截断））
	public function stop():Void {
		if (this.timer != null) {
			this.timer.stop();
		}
		if (this.aObject != null) {
			// 同 onTimer：终值直写也走 setProperty 派发 setter
			Reflect.setProperty(this.aObject, this.aAttr, this.endValue);
		}
	}

	// NumAnimation.as:70-82
	public var end(never, set):Float;

	private function set_end(param1:Float):Float {
		this.endValue = param1;
		if (this.endValue > 2100000000) {
			this.stop();
			return param1;
		}
		if (this.timer != null) {
			this.timer.start();
		}
		return param1;
	}
}
