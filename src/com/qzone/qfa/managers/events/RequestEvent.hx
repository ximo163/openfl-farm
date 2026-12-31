package com.qzone.qfa.managers.events;

import openfl.events.Event;

// com.qzone.qfa.managers.events.RequestEvent —— RequestEvent.as 逐句对应。
// PORT-NOTE: AS3 构造器里 _data 在 super() 之前赋值，Haxe 要求 super 先行，
// 赋值语句顺序对观察者不可见，等价。
class RequestEvent extends Event {
	// RequestEvent.as:8
	public static final FAULT:String = "RequestFault";

	// RequestEvent.as:10
	public static final RESULT:String = "RequestResult";

	// RequestEvent.as:12/:21-28（_data 存储字段与 data 访问器对）。用 @:isVar
	// 让 data 有物理字段、访问器直操作它（CommonEvent 同款先例）：AS3 的动态
	// 访问 e.data 会走访问器拿到载荷，Haxe 普通 property 在 eval/js 上经
	// Dynamic 读是 null（Reflect.field 只认物理字段、不触发 getter）——
	// @:isVar 才同语义；类型化读写仍走 get_data/set_data，对外形态不变
	@:isVar
	public var data(get, set):Dynamic;

	public function new(param1:String, param2:Dynamic = null, param3:Bool = false, param4:Bool = false) {
		super(param1, param3, param4);
		this.data = param2;
	}

	private function get_data():Dynamic {
		return this.data;
	}

	private function set_data(param1:Dynamic):Dynamic {
		this.data = param1;
		return param1;
	}
}
