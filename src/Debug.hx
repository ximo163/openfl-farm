package;

import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.system.System;

/**
 * Debug —— 根包 Debug.as（Arthropod 远程调试器）的翻译真身。
 * legacy/decompiled/Master2_v_142/scripts/Debug.as。
 *
 * PORT-NOTE: openfl 的 LocalConnection 支持不完整（9.5.2 无该类），
 * send 链的 lc 落 src/shim/LocalConnection 无操作等价物——独立部署没有
 * Arthropod 宿主监听，上报通道无路可去，原语义无对等实现（调用形态
 * 由 DebugTest 注入记录型替身验证）。
 * PORT-NOTE: openfl 无 StatusEvent（仅 draft-api 存），STATUS 监听按
 * 类型串 "status" 登记（与 openfl.events.StatusEvent.STATUS 同值），
 * 处理器形参落 Event——两私有处理器不读事件载荷（ignore 全空、
 * status 只 trace），无信息损失。
 * PORT-NOTE: lc 的 null 惰性重建是 harness 语义胶——DebugTest teardown
 * 把静态 lc 置 null（原文恒非 null：静态初始化后无人写），同进程后续
 * 测试若经 send 会在域许可一步炸 Null Access；重建走同一 shim 构造，
 * 与静态初始化路径同值。生产路径不触发（无人写 null）。
 */
@:keep
class Debug {
	// Debug.as:14-16
	public static final NAME:String = "Debug";
	public static final VERSION:String = "0.74";

	// Debug.as:18-38
	public static var password:String = "CDC309AF";
	public static var RED:UInt = 13369344;
	public static var GREEN:UInt = 52224;
	public static var BLUE:UInt = 6710988;
	public static var PINK:UInt = 13369548;
	public static var YELLOW:UInt = 13421568;
	public static var LIGHT_BLUE:UInt = 52428;
	public static var ignoreStatus:Bool = true;
	public static var secure:Bool = false;
	public static var secureDomain:String = "*";
	public static var allowLog:Bool = true;

	// Debug.as:40-62
	private static final DOMAIN:String = "com.carlcalderon.Arthropod";
	private static final CHECK:String = ".161E714B6C1A76DE7B9865F88B32FCCE8FABA7B5.1";
	private static final TYPE:String = "app";
	private static final CONNECTION:String = "arthropod";
	private static final LOG_OPERATION:String = "debug";
	private static final ERROR_OPERATION:String = "debugError";
	private static final WARNING_OPERATION:String = "debugWarning";
	private static final ARRAY_OPERATION:String = "debugArray";
	private static final BITMAP_OPERATION:String = "debugBitmapData";
	private static final OBJECT_OPERATION:String = "debugObject";
	private static final MEMORY_OPERATION:String = "debugMemory";
	private static final CLEAR_OPERATION:String = "debugClear";

	// Debug.as:64-66
	// 字段类型 Dynamic（非 shim.LocalConnection）：测试经 @:access 注入
	// 记录型匿名结构替身，结构类型不服从 shim 类的名义类型
	private static var lc:Dynamic = new shim.LocalConnection();
	private static var hasEventListeners:Bool = false;

	public function new() {}

	// Debug.as:73-76
	public static function memory():Bool {
		return send(MEMORY_OPERATION, System.totalMemory, null);
	}

	// Debug.as:78-81
	public static function error(param1:Dynamic):Bool {
		return send(ERROR_OPERATION, Std.string(param1), 13369344);
	}

	// Debug.as:83-86
	public static function warning(param1:Dynamic):Bool {
		return send(WARNING_OPERATION, Std.string(param1), 13421568);
	}

	// Debug.as:88-126
	private static function send(param1:String, param2:Dynamic, param3:Dynamic):Bool {
		var operation:String = param1;
		var value:Dynamic = param2;
		var prop:Dynamic = param3;
		// PORT-NOTE 见类头：harness teardown 置 null 后的惰性重建
		if (lc == null) {
			lc = new shim.LocalConnection();
		}
		if (!secure) {
			lc.allowInsecureDomain("*");
		} else {
			lc.allowDomain(secureDomain);
		}
		if (!hasEventListeners) {
			if (ignoreStatus) {
				lc.addEventListener("status", ignore); // PORT-NOTE: StatusEvent.STATUS 的类型串（openfl 无该类）
			} else {
				lc.addEventListener("status", status);
			}
			hasEventListeners = true;
		}
		if (!allowLog) {
			return false;
		}
		try {
			lc.send(TYPE + "#" + DOMAIN + CHECK + ":" + CONNECTION, operation, password, value, prop);
			return true;
		} catch (e:Dynamic) {
			return false;
		}
	}

	// Debug.as:128-140
	public static function bitmap(param1:Dynamic, param2:String = null):Bool {
		var _loc3_:BitmapData = new BitmapData(100, 100, true, 16777215);
		var _loc4_:Matrix = new Matrix();
		var _loc5_:Float = 100 / (param1.width >= param1.height ? param1.width : param1.height);
		_loc4_.scale(_loc5_, _loc5_);
		_loc3_.draw(param1, _loc4_, null, null, null, true);
		var _loc6_:Rectangle = new Rectangle(0, 0, Math.floor(param1.width * _loc5_), Math.floor(param1.height * _loc5_));
		return send(BITMAP_OPERATION, _loc3_.getPixels(_loc6_), {
			"bounds": _loc6_,
			"lbl": param2
		});
	}

	// Debug.as:142-145
	public static function object(param1:Dynamic):Bool {
		return send(OBJECT_OPERATION, param1, null);
	}

	// Debug.as:147-150
	public static function clear():Bool {
		return send(CLEAR_OPERATION, 0, 0);
	}

	// Debug.as:152-154（StatusEvent 形参注记见类头）
	private static function ignore(param1:openfl.events.Event):Void {}

	// Debug.as:156-159
	public static function log(param1:Dynamic, param2:UInt = 16711422):Bool {
		return send(LOG_OPERATION, Std.string(param1), param2);
	}

	// Debug.as:161-164
	public static function array(param1:Array<Dynamic>):Bool {
		return send(ARRAY_OPERATION, param1, null);
	}

	// Debug.as:166-173
	public static function snapshot(param1:openfl.display.Stage, param2:String = null):Bool {
		if (param1 != null) {
			return bitmap(param1, param2);
		}
		return false;
	}

	// Debug.as:175-178（StatusEvent 形参注记见类头）
	private static function status(param1:openfl.events.Event):Void {
		trace("Arthropod status:\n" + param1.toString());
	}
}
