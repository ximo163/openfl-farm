package;

import haxe.Json;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import swf.exporters.animate.AnimateLibrary;

/**
 * issue #290 implement 第一步「定量核验」的测量探针：窗口标题栏（WindowBg
 * 金色渐变带）的实际高度与中线，供「标题行盒/基线 vs 标题栏中线」的定量
 * 比对。测量方法（issue 点名 #137 同款）：Scale9RenderProbe 的真实链复刻
 * ——shim 类直 new（Type.createInstance，Panel.setSkin 的形态）→ width/
 * height 写实写尺寸 → 手动派一帧 ENTER_FRAME（#107 补偿重排的驱动相位）
 * → 恒等父级包装 + BitmapData.draw → 软画布像素直读。
 *
 * 量什么（issue 原文「WindowBg 标题栏的实际高度与中线」）：
 * - WindowBg @ 360×240（TaskOverWindow.hx:30-31 实写尺寸）与 @ 320×240
 *   对照：逐行扫描水平中线（x = 宽度一半）的颜色，输出 y 0..40 的逐行
 *   十六进制色 + 「金色带」命中列。标题栏在九宫格 split 的固定区
 *   （swf.xml DefineScalingGrid characterId=552 Y 540..5920twips=
 *   27..296px，带在 27px 之上）→ 带高与中线不随窗口宽度变，两档宽度
 *   是交叉验证。实测结论（2026-12-21 本探针量出）：标题带是**蓝青渐变**
 *   不是金——y=0 深蓝边 #28AEDD、y=1 白高光、y=2..25 渐变填充
 *   （#38C8F6→#3AC0FB）、y=26 白线，带+边恰占 0..26 行 = 九宫格固定区
 *   顶 27px 逐行吻合；金色命中列对 WindowBg 恒 0，它服务的是 ButtonOrange
 *   对照组（#137 按钮几何回套，y=1..23 金色渐变、中线≈12）。issue 里
 *   「金色渐变带」的措辞按实测更正为蓝青。
 * - ButtonOrange @ 64×25：#137 按钮几何回套的像素面佐证（行盒中心 vs
 *   按钮中心 12.5 的算术在 PR 推导里，探针只落像素行档）。
 *
 * 字形中线半不在此测：软画布把文本画成纯色实心盒（lessons #111），glyph
 * ink 分布与真机 Cairo/FreeType 无关；行盒几何（offsetY/ascent/基线）已由
 * test/shim/DeviceFontLinkTest.hx 在 eval 上按 setLineMetrics 消费链钉死
 * ——探针补的是资产侧（标题栏）几何，文本侧几何走测试链。半像素内的
 * 光栅化残差属容器内不可验证（issue 口径），只验带边界整数行。
 *
 * 单行 JSON 出结果（Scale9RenderProbe/TimelineProbe 同款 stdout 契约）。
 * 退出码 0 跑完 / 2 基建错误。判定不看退出码看 JSON。
 *
 * 用法（编译 defines 按 HelpRealFlowProbe.hx 头注）：
 *   haxe -cp tools -cp src -lib format -lib swf -lib openfl -lib lime \
 *        -D tools -D html5 -D web -D openfl-html5 -D lime-html5 -D lime-canvas \
 *        -D lime-dom -D lime-webgl -D lime-howlerjs -D howlerjs \
 *        -js export/fontlink-probe/fontlink-probe.js -main FontLinkTitleProbe
 *   node tools/run-openfl-node.js <绝对路径>/fontlink-probe.js \
 *        <绝对路径>/export/html5/bin/lib/farmui_full_v_40.zip
 */
class FontLinkTitleProbe {
	private static var consoleLog:Array<String> = js.Syntax.code(
		"typeof globalThis.__flConsoleLog != 'undefined' ? globalThis.__flConsoleLog : (globalThis.__flConsoleLog = [])");

	// shim 类引用锚（Scale9RenderProbe 同款——编译期零引用的类不进产物）
	private static var shimAnchors:Array<Class<Dynamic>> = [
		WindowBg,
		ButtonOrange
	];

	static function main() {
		haxe.Log.trace = function(v:Dynamic, ?infos:haxe.PosInfos):Void {
			if (consoleLog.length < 200) {
				var s = Std.string(v);
				consoleLog.push("trace: " + (s.length > 300 ? s.substr(0, 300) + "…" : s));
			}
		};
		captureConsole();
		var out:Dynamic = {};
		var code = 2;
		try {
			var a = args();
			if (a.length < 1) {
				println("用法: fontlink-probe.js <lib.zip>");
				exitNow(2);
				return;
			}
			SoftCanvas.installNode();
			DecodingImage.install();
			var lib = loadLib(a[0]);
			lime.utils.Assets.registerLibrary("farmui_full_v_40", lib);
			out.windowBg360 = probeRows("WindowBg", 360, 240);
			out.windowBg320 = probeRows("WindowBg", 320, 240);
			out.buttonOrange = probeRows("ButtonOrange", 64, 25);
			code = 0;
		} catch (e:Dynamic) {
			out.error = "异常: " + e + "\n" + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
			code = 2;
		}
		if (consoleLog.length > 0) out.scriptLog = consoleLog;
		println(Json.stringify(out));
		exitNow(code);
	}

	/** 单个符号真实链实例化 → 拉伸 → 逐行像素扫描。rows 扫描 y 0..scanRows，
	 *  每行落：中线色、四分位色（x=W/4、W/2、3W/4 三点十六进制）与金色带
	 *  命中列数（x 从 margin 到 W-margin 逐列，色相在金色渐变范围内的计数）。 */
	static function probeRows(className:String, targetW:Int, targetH:Int):Dynamic {
		var result:Dynamic = {symbol: className, target: targetW + "x" + targetH};
		var cls = Type.resolveClass(className);
		if (cls == null) {
			result.error = "shim 类不在编译产物中";
			return result;
		}
		var clip:MovieClip = cast Type.createInstance(cls, []);
		clip.width = targetW;
		clip.height = targetH;
		clip.dispatchEvent(new openfl.events.Event(openfl.events.Event.ENTER_FRAME));
		// 恒等父级包装（Scale9RenderProbe.shootFixed 同款——draw 摘掉的是
		// 父级变换，clip 自身 scale 在量测里与真实舞台一致）
		var wrapper = new Sprite();
		wrapper.addChild(clip);
		var w = Math.ceil(targetW * 1.2);
		var h = Math.ceil(targetH * 1.2);
		var bd = new BitmapData(w, h, true, 0);
		bd.draw(wrapper);
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		var px:haxe.io.Bytes = ctx.readPixelsStraight();

		var scanRows = targetH > 60 ? 44 : targetH + 4;
		var rows:Array<Dynamic> = [];
		for (y in 0...scanRows) {
			if (y >= h) break;
			var row:Dynamic = {y: y};
			row.center = hexAt(px, w, h, Std.int(targetW / 2), y);
			row.quarter = hexAt(px, w, h, Std.int(targetW / 4), y);
			row.threeQuarter = hexAt(px, w, h, Std.int(targetW * 3 / 4), y);
			// 金色带命中：x 5..targetW-5 逐列，判色相在金/橙范围
			//（R>180 且 G 110..230 且 B<R-40 且 alpha>200）。实测该列服务的
			// 是 ButtonOrange 对照组——WindowBg 标题带是蓝青渐变（类头实测
			// 结论），金色命中恒 0；列保留供按钮几何交叉验证
			var hits = 0;
			var firstX = -1;
			var lastX = -1;
			for (x in 5...(targetW - 5)) {
				if (x >= w) break;
				var i = (y * w + x) * 4;
				var r = px.get(i);
				var g = px.get(i + 1);
				var b = px.get(i + 2);
				var alpha = px.get(i + 3);
				if (alpha > 200 && r > 180 && g >= 110 && g <= 230 && r - b > 40) {
					hits++;
					if (firstX < 0) firstX = x;
					lastX = x;
				}
			}
			row.goldHits = hits;
			row.goldFirstX = firstX;
			row.goldLastX = lastX;
			rows.push(row);
		}
		result.rows = rows;
		return result;
	}

	static function hexAt(px:haxe.io.Bytes, w:Int, h:Int, x:Int, y:Int):String {
		if (x < 0 || y < 0 || x >= w || y >= h) return "out";
		var i = (y * w + x) * 4;
		return "#" + hex2(px.get(i)) + hex2(px.get(i + 1)) + hex2(px.get(i + 2)) + "/" + px.get(i + 3);
	}

	static function hex2(v:Int):String {
		var s = StringTools.hex(v, 2);
		return s.length > 2 ? s.substr(s.length - 2) : s;
	}

	static function loadLib(zip:String):AnimateLibrary {
		if (@:privateAccess AnimateLibrary.instances == null) {
			@:privateAccess AnimateLibrary.instances = new Map();
		}
		var lib:AnimateLibrary = null;
		var loadError:String = null;
		AnimateLibrary.loadFromBytes(cast getBytes(zip)).onComplete(function(l) {
			lib = cast l;
		}).onError(function(e) {
			loadError = Std.string(e);
		});
		if (lib == null) throw "AnimateLibrary 加载失败: " + loadError;
		return lib;
	}

	// ---- node 环境 plumbing（Scale9RenderProbe 同款契约）----

	static function captureConsole():Void {
		js.Syntax.code("
			(function(){
				var g = globalThis;
				if (g.__flConsolePatched) return;
				g.__flConsolePatched = true;
				var buf = (typeof g.__flConsoleLog != 'undefined') ? g.__flConsoleLog : (g.__flConsoleLog = []);
				['log','warn','error','info'].forEach(function(k){
					var orig = console[k];
					console[k] = function(){
						if (buf.length < 400) {
							try { buf.push(k + ': ' + Array.prototype.slice.call(arguments).join(' ').slice(0, 300)); } catch (e) {}
						}
					};
				});
			})();
		");
	}

	static function args():Array<String> {
		var arr:Array<String> = cast js.Syntax.code("typeof process !== 'undefined' ? process.argv.slice(2) : []");
		return arr != null ? arr : [];
	}

	static function println(s:String):Void {
		js.Syntax.code("process.stdout.write({0} + '\\n')", s);
	}

	static function exitNow(code:Int):Void {
		js.Syntax.code("process.exit({0})", code);
	}

	static function getBytes(path:String):haxe.io.Bytes {
		var buf:Dynamic = js.Syntax.code("require('fs').readFileSync({0})", path);
		return haxe.io.Bytes.ofData(buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength));
	}
}
