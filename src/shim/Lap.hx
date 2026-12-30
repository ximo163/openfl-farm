package shim;

// throwaway: adds up milliseconds per name
class Lap {
	static var sums:Map<String, Float> = new Map();
	static var counts:Map<String, Int> = new Map();
	public static inline function now():Float return haxe.Timer.stamp() * 1000;
	public static function add(name:String, from:Float):Void {
		var d = now() - from;
		sums.set(name, (sums.exists(name) ? sums.get(name) : 0.0) + d);
		counts.set(name, (counts.exists(name) ? counts.get(name) : 0) + 1);
	}
	public static function flush(title:String):Void {
		var out = [for (k in sums.keys()) k + "=" + Math.round(sums.get(k)) + "/" + counts.get(k)];
		out.sort(Reflect.compare);
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "lap " + title + " " + out.join(" "));
		sums = new Map();
		counts = new Map();
	}
	static var armed = false;
	static var renderAt:Float = 0;
	// time between ENTER_FRAME (before the render) and EXIT of that frame's render, for the next two frames
	public static function watchFrames():Void {
		var st = openfl.Lib.current.stage;
		var n = 0;
		var last = now();
		var f:openfl.events.Event->Void = null;
		f = function(_) {
			var t = now();
			add("frame" + n, last);
			last = t;
			n++;
			if (n >= 4) { st.removeEventListener(openfl.events.Event.ENTER_FRAME, f); flush("frames"); }
		};
		st.addEventListener(openfl.events.Event.ENTER_FRAME, f);
	}
}
