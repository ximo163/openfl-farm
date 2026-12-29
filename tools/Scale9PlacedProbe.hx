package;

import haxe.Json;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.geom.Matrix;
import swf.exporters.animate.AnimateLibrary;

/**
 * issue #323 运行时探针：scale9 补偿里被吸收 shape 子件的**摆放矩阵恢复**
 * 在真实库数据上的端到端证据（Scale9RenderProbe 的姊妹件——那边探九宫格
 * 重铺语义，这边探摆放后测量/切片）。容器内可跑的最近验收面：issue 的
 * 「补偿后自然尺寸 14×65」「滑块下端帽非退化」「宽度不越窗」三条都能在
 * node 软画布通道定量；「滚动到底钉下箭头」的业务行为面仍归 CI web-smoke。
 *
 * 探法：shim 类 Type.createInstance 直 new（probeRealChain 同通道——构造
 * 器内 SymbolClass.bind 同步挂时间轴、Scale9Skin.compensate 在漏斗里跑）
 * → 量补偿后的素材态尺寸（宽/高/子件结构/九宫格切片退化行）→ 高度拉
 * 伸后固定窗口截图分析（占用栅格 + extent）。
 *
 * 判别逻辑（单源 issue #323 根因链）：
 * - **natW/natH 是决定性的**：VScrollBarThumb 修复前按未变换横条量 65×14、
 *   修复后按摆放后竖条量 14×65；HScrollBarThumb（恒等对照）修复前后都是
 *   65×14。compensateSelf 拿 contentBounds 当 natW/natH（Scale9Skin.hx），
 *   width getter 在补偿结构下量的是宿主反缩放钉回的外型尺寸。
 * - 底行切片退化度：缺陷态 grid 底缘 61 越出内容高 14、底行负跨度钳 0
 *   （「到不了底」的机理所），修复后底行 4px 非退化。经
 *   Scale9Skin.layout 恒等目标直查（与 rasterizeSlices 同一切点）。
 * - 拉伸态 extent：14 宽竖滑块拉到 200 高，正确重铺后像素 extent 宽度
 *   停在 ~14（不越窗——缺陷态 65 宽横条按 14 宽压缩铺出畸形），高度
 *   触 199 附近（下端帽画到底）。
 *
 * 单行 JSON 出结果（Scale9RenderProbe 同款 stdout 契约）。退出码
 * 0 跑完 / 2 基建错误。判定不看退出码看 JSON 的 cases 数组。
 *
 * 用法（编译 defines 按 Scale9RenderProbe.hx 头注）：
 *   haxe -cp tools -cp src -lib format -lib swf -lib openfl -lib lime \
 *        -D tools -D html5 -D web -D openfl-html5 -D lime-html5 -D lime-canvas \
 *        -D lime-dom -D lime-webgl -D lime-howlerjs -D howlerjs \
 *        -js export/scale9-placed-probe/scale9-placed-probe.js -main Scale9PlacedProbe
 *   node tools/run-openfl-node.js <绝对路径>/scale9-placed-probe.js \
 *        <绝对路径>/export/html5/bin/lib/farmui_full_v_40.zip \
 *        <绝对路径>/export/html5/bin/lib/Fertilizer_v_7.zip
 */
class Scale9PlacedProbe {
	private static var consoleLog:Array<String> = js.Syntax.code(
		"typeof globalThis.__spConsoleLog != 'undefined' ? globalThis.__spConsoleLog : (globalThis.__spConsoleLog = [])");

	// shim 类引用锚（Scale9RenderProbe 同款——Type.resolveClass 的运行时
	// 解析要求编译期有引用，否则类被裁剪）
	private static var shimAnchors:Array<Class<Dynamic>> = [
		com.qzone.qui.skins.VScrollBarThumb,
		com.qzone.qui.skins.HScrollBarThumb,
		com.qzone.qui.skins.VScrollBarTrackSkin,
		com.qzone.qui.skins.HScrollBarTrackSkin,
		FertilizerFastTin,
		FertilizerVeryFastTin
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
			if (a.length < 2) {
				println("用法: scale9-placed-probe.js <farmui_full_v_40.zip> <Fertilizer_v_7.zip>");
				exitNow(2);
				return;
			}
			SoftCanvas.installNode();
			DecodingImage.install();
			DecodingImage.resetCounters();
			var farmui = loadLib(a[0]);
			var fertilizer = loadLib(a[1]);
			lime.utils.Assets.registerLibrary("farmui_full_v_40", farmui);
			lime.utils.Assets.registerLibrary("Fertilizer_v_7", fertilizer);
			out.cases = [
				probePlaced("com.qzone.qui.skins.VScrollBarThumb", 200, [4, 4, 6, 57]),
				probePlaced("com.qzone.qui.skins.HScrollBarThumb", 200, [4, 4, 57, 6]),
				probePlaced("com.qzone.qui.skins.VScrollBarTrackSkin", 148, [0, 0, 15, 148]),
				probePlaced("com.qzone.qui.skins.HScrollBarTrackSkin", 148, [0, 1, 147.85, 13]),
				probePlaced("FertilizerVeryFastTin", 52, [12.5, 13, 25, 26])
			];
			out.coverage = {
				png: DecodingImage.decodedPng,
				jpg: DecodingImage.decodedJpeg,
				fillTextCalls: SoftCanvasContext.fillTextCalls
			};
			code = 0;
		} catch (e:Dynamic) {
			out.error = "异常: " + e + "\n" + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
			code = 2;
		}
		if (consoleLog.length > 0) out.scriptLog = consoleLog;
		println(Json.stringify(out));
		exitNow(code);
	}

	/** 单符号的摆放后证据链：补偿后素材态尺寸 + 结构 + 切片退化度 +
	 * 拉伸态像素 extent。grid 参数是该符号的 DefineScalingGrid 真值
	 * （Scale9SkinPlacedBoundsTest 常量表同源），用来直查 layout() 的
	 * 切片退化度——实例身上的 scale9Grid 在补偿里已被置 null。 */
	static function probePlaced(className:String, stretchTo:Float, gridArr:Array<Float>):Dynamic {
		var result:Dynamic = {symbol: className};
		var cls = Type.resolveClass(className);
		if (cls == null) {
			result.error = "shim 类不在编译产物中";
			return result;
		}
		var clip:MovieClip = cast Type.createInstance(cls, []);
		result.natural = {
			width: clip.width,
			height: clip.height,
			numChildren: clip.numChildren,
			scale9GridCleared: clip.scale9Grid == null
		};
		// 结构证据：补偿成功的实例只剩反缩放宿主一个子件、宿主内 9 个
		// Bitmap 切片（Scale9Skin.hx 结构改造段）
		var hostInfo:Dynamic = {compensated: false};
		if (clip.numChildren == 1) {
			var hostChild = clip.getChildAt(0);
			if (Std.isOfType(hostChild, openfl.display.Sprite)) {
				var host:openfl.display.Sprite = cast hostChild;
				if (host.numChildren == 9) {
					hostInfo.compensated = true;
					hostInfo.slices = [for (i in 0...9) {
						var b = host.getChildAt(i);
						Std.isOfType(b, openfl.display.Bitmap) ? 1 : 0;
					}];
				}
			}
		}
		result.host = hostInfo;

		// 切片退化度：layout() 恒等目标（rasterizeSlices 的取值形态）——
		// grid 用符号真值。natW/natH/origin 用补偿后实例的量测（缺陷态
		// 与修复态在这分叉：629 缺陷态 65×14 → 底行钳 0）
		var grid = new openfl.geom.Rectangle(gridArr[0], gridArr[1], gridArr[2], gridArr[3]);
		var natW = clip.width;
		var natH = clip.height;
		var li = shim.Scale9Skin.layout(natW, natH, grid, natW, natH, 0, 0, 1.0);
		if (li != null) {
			result.sliceRows = [
				{top: li[0].src.height, mid: li[3].src.height, bottom: li[6].src.height},
			];
			result.bottomRowDegenerate = li[6].src.height <= 0;
		}

		// 拉伸态：竖件拉高度、横件拉宽度（stretchTo 沿件的主轴）；14 宽的
		// 竖滑块横向上不应有像素越过 ~14（缺陷态横条压缩铺出畸形宽）
		var isPortrait = natH > natW;
		if (isPortrait) {
			clip.height = stretchTo;
		} else {
			clip.width = stretchTo;
		}
		// #478 起离屏实例不再挂帧监听（登记只在舞台期间），手动派
		// ENTER_FRAME 对离屏补偿实例不再收敛——改走 shim 提供的显式重排
		// 入口（与 ENTER_FRAME 触发同一 relayout 数学，探针结果不变）
		shim.Scale9Skin.relayoutNow(clip);
		var winW = Math.ceil((isPortrait ? natW : stretchTo) * 1.2) + 4;
		var winH = Math.ceil((isPortrait ? stretchTo : natH) * 1.2) + 4;
		result.stretchTarget = stretchTo;
		result.scaledShot = analyze(shootFixed(clip, winW, winH));
		return result;
	}

	/** Scale9RenderProbe.shootFixed 同款：恒等父级包裹后固定窗口 draw
	 *（draw 摘掉的是父级恒等变换，clip 自身 scale 语义与真实舞台一致）。 */
	static function shootFixed(clip:MovieClip, w:Int, h:Int):{width:Int, height:Int, pixels:Array<Int>} {
		var wrapper = new openfl.display.Sprite();
		if (clip.parent != null) {
			clip.parent.removeChild(clip);
		}
		wrapper.addChild(clip);
		var bd = new BitmapData(w, h, true, 0);
		bd.draw(wrapper);
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		var px:haxe.io.Bytes = ctx.readPixelsStraight();
		var n = w * h * 4;
		var pixels = new Array<Int>();
		for (i in 0...n) {
			pixels.push(px.get(i));
		}
		return {width: w, height: h, pixels: pixels};
	}

	/** Scale9RenderProbe.analyze 同款：非透明像素计数 + 四向 extent +
	 * 12×8 占用栅格。 */
	static function analyze(shot:{width:Int, height:Int, pixels:Array<Int>}):Dynamic {
		var result:Dynamic = {width: shot.width, height: shot.height};
		if (shot.width <= 0 || shot.height <= 0) {
			result.nonEmpty = 0;
			result.grid = "";
			return result;
		}
		var nonEmpty = 0;
		var cellsX = 12;
		var cellsY = 8;
		var cellCounts = [for (_ in 0...cellsX * cellsY) 0];
		var cellTotals = [for (_ in 0...cellsX * cellsY) 0];
		for (y in 0...shot.height) {
			for (x in 0...shot.width) {
				var alpha = shot.pixels[(y * shot.width + x) * 4 + 3];
				var cx = Std.int(Math.min(cellsX - 1, Std.int(x * cellsX / shot.width)));
				var cy = Std.int(Math.min(cellsY - 1, Std.int(y * cellsY / shot.height)));
				cellTotals[cy * cellsX + cx]++;
				if (alpha > 8) {
					nonEmpty++;
					cellCounts[cy * cellsX + cx]++;
				}
			}
		}
		result.nonEmpty = nonEmpty;
		var maxX = -1;
		var maxY = -1;
		var minX = shot.width;
		var minY = shot.height;
		for (y in 0...shot.height) {
			for (x in 0...shot.width) {
				if (shot.pixels[(y * shot.width + x) * 4 + 3] > 8) {
					if (x > maxX) maxX = x;
					if (y > maxY) maxY = y;
					if (x < minX) minX = x;
					if (y < minY) minY = y;
				}
			}
		}
		result.extent = {minX: minX, minY: minY, maxX: maxX, maxY: maxY};
		var hexchars = "0123456789abcdef";
		var buf = new StringBuf();
		for (cy in 0...cellsY) {
			for (cx in 0...cellsX) {
				var idx = cy * cellsX + cx;
				var ratio = cellTotals[idx] > 0 ? cellCounts[idx] / cellTotals[idx] : 0;
				buf.add(hexchars.charAt(Std.int(Math.min(15, Math.floor(ratio * 16)))));
			}
			buf.add("|");
		}
		result.grid = buf.toString();
		return result;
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
				if (g.__spConsolePatched) return;
				g.__spConsolePatched = true;
				var buf = (typeof g.__spConsoleLog != 'undefined') ? g.__spConsoleLog : (g.__spConsoleLog = []);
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
