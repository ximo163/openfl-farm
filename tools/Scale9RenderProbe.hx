package;

import haxe.Json;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.geom.Matrix;
import swf.exporters.animate.AnimateLibrary;
import swf.exporters.animate.AnimateSpriteSymbol;

/**
 * issue #107 implement 第一步的实证探针（issue 原文：「implement 第一步必须
 * 先用 node 探针确认 copyFrom 进本体的 graphics 在软画布通道是否产出像素」）。
 *
 * 背景（issue #107 引用）：swf 3.4.0 AnimateTimeline.enterFrame 在
 * `__sprite.scale9Grid != null` 分支把 shape 子件 graphics copyFrom 进剪辑
 * 本体后 removeChild（AnimateTimeline.hx:269-287）——PanelSkin/ButtonOrange/
 * ButtonSkin/ButtonBlue（farmui_full_v_40，DefineSprite{1帧+PlaceObject2}
 * + DefineScalingGrid 结构）实例 numChildren=0、矢量长在本体 graphics 上。
 * 本探针回答两个问题：
 *
 * 1. 这份 copyFrom 进本体的 graphics 在软画布通道（SoftCanvas，RenderProbe
 *    同款 BitmapData.draw → CanvasRenderer → 软栅格化器）是否产出像素——
 *    产出则空白根因不在 copyFrom 本身，不盲修；
 * 2. 拉伸到 qui 实写尺寸（Panel.setSize `_skin.width/height`，Panel.hx:92-93；
 *    Button.setSize 同款，Button.hx:68-69）后像素如何分布——粗粒度占用栅格
 *    用来判「九宫格正确重铺（边条宽不变）/ 无九宫格硬拉 / 完全不渲染」。
 *
 * 实例化走 spriteSym.__createObject(lib)（Sprite.__constructor 钩挂时间轴
 * + scale9Grid，与 Assets.getMovieClip 同通道；不经 shim 类，探针不编
 * SymbolClass）。对照组 PanelCloseButton（char#649，无 DefineScalingGrid，
 * issue #107 probe 实测 kids=1 正常）——无九宫格符号的既有行为基线。
 *
 * 单行 JSON 出结果（TimelineProbe/RenderProbe 同款 stdout 契约）。退出码
 * 0 跑完 / 2 基建错误。判定不看退出码看 JSON 的 cases 数组。
 *
 * 用法（编译 defines 按 HelpRealFlowProbe.hx 头注）：
 *   haxe -cp tools -cp src -lib format -lib swf -lib openfl -lib lime \
 *        -D tools -D html5 -D web -D openfl-html5 -D lime-html5 -D lime-canvas \
 *        -D lime-dom -D lime-webgl -D lime-howlerjs -D howlerjs \
 *        -js export/scale9-probe/scale9-probe.js -main Scale9RenderProbe
 *   node tools/run-openfl-node.js <绝对路径>/scale9-probe.js \
 *        <绝对路径>/export/html5/bin/lib/farmui_full_v_40.zip
 */
class Scale9RenderProbe {
	private static var consoleLog:Array<String> = js.Syntax.code(
		"typeof globalThis.__s9ConsoleLog != 'undefined' ? globalThis.__s9ConsoleLog : (globalThis.__s9ConsoleLog = [])");

	// shim 类引用锚：probeRealChain 走 Type.resolveClass/createInstance，
	// 编译期零引用的类不进产物（SymbolClass dceAnchor 同理）。解析名是符号
	// 导出名（PanelSkin 包名 com.qzone.qui.skins.PanelSkin、ButtonOrange 根包）。
	private static var shimAnchors:Array<Class<Dynamic>> = [
		com.qzone.qui.skins.PanelSkin,
		ButtonOrange,
		ButtonBlue,
		WindowBg,
		com.qzone.qui.skins.ButtonSkin,
		com.qzone.qui.skins.PanelCloseButton,
		ExpBlue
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
				println("用法: scale9-probe.js <lib.zip>");
				exitNow(2);
				return;
			}
			SoftCanvas.installNode();
			DecodingImage.install();
			DecodingImage.resetCounters();
			var lib = loadLib(a[0]);
			out.cases = [
				probeCase(lib, "com.qzone.qui.skins.PanelSkin", 320, 240),
				probeCase(lib, "com.qzone.qui.skins.PanelSkin", 360, 240),
				probeCase(lib, "WindowBg", 360, 240),
				probeCase(lib, "WindowBg", 320, 240),
				probeCase(lib, "ButtonOrange", 64, 25),
				probeCase(lib, "ButtonOrange", 120, 25),
				probeCase(lib, "com.qzone.qui.skins.ButtonSkin", 120, 25),
				probeCase(lib, "ButtonBlue", 64, 25),
				probeCase(lib, "com.qzone.qui.skins.PanelCloseButton", 64, 64),
				probeCase(lib, "ExpBlue", 6, 12),
				probeCase(lib, "ExpBlue", 30, 12)
			];
			// 对照实验（量测语义锚点，不是修复对象）：
			// 1. plainRectScale2——裸 Sprite 手绘矩形 scaleX=2 进 draw：
			//    draw 是否应用对象自身 scale（extent 翻倍 = 应用）
			// 2. plainRectNoScale——同矩形不缩放的基线
			out.controls = {
				plainRectNoScale: analyze(shootFixed(plainRect(false), 60, 60)),
				plainRectScale2: analyze(shootFixed(plainRect(true), 60, 60))
			};
			// 真实游戏链复刻：库注册进 lime Assets（registerLibrary 与
			// HelpRealFlowProbe.hx:125 同款）→ shim 类 Type.createInstance
			// 直 new（Panel.setSkin:131 的形态）→ width/height 写
			//（Panel.setSize:92-93 的形态）。直 new 在库已注册时是同步
			// 绑定（SymbolClass.bind 走 Assets.getLibrary 命中分支）。
			lime.utils.Assets.registerLibrary("farmui_full_v_40", lib);
			out.realChain = [
				probeRealChain("com.qzone.qui.skins.PanelSkin", 320, 240),
				probeRealChain("com.qzone.qui.skins.PanelSkin", 360, 240),
				probeRealChain("WindowBg", 360, 240),
				probeRealChain("WindowBg", 320, 240),
				probeRealChain("ButtonOrange", 64, 25),
				probeRealChain("ButtonOrange", 120, 25)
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

	/** 单个符号 × 单个目标尺寸的完整证据链：素材态（尺寸/子件数/grid/
	 * 未拉伸像素）与拉伸后（scaleX/scaleY/像素/占用栅格）。 */
	static function probeCase(lib:AnimateLibrary, className:String, targetW:Float, targetH:Float):Dynamic {
		var result:Dynamic = {symbol: className, target: targetW + "x" + targetH};
		// symbols 表里有 null 值（未解析类型的符号，AnimateLibrary 加载时
		// set(id, null)）——迭代先碰 className 会抛；symbolsByClassName 直查
		// 与 AnimateLibrary.bind 同通道
		var sym:AnimateSpriteSymbol = null;
		var raw = @:privateAccess lib.symbolsByClassName.get(className);
		if (raw != null && Std.isOfType(raw, AnimateSpriteSymbol)) {
			sym = cast raw;
		}
		if (sym == null) {
			result.error = "符号不在库中";
			return result;
		}
		result.symbolScale9Grid = sym.scale9Grid != null ?
			[sym.scale9Grid.x, sym.scale9Grid.y, sym.scale9Grid.width, sym.scale9Grid.height] : null;

		var clip:MovieClip = cast @:privateAccess sym.__createObject(lib);
		if (!Std.isOfType(clip, MovieClip)) {
			result.error = "实例化产物不是 MovieClip";
			return result;
		}
		result.natural = {
			width: clip.width,
			height: clip.height,
			numChildren: clip.numChildren,
			scale9Grid: clip.scale9Grid != null ?
				[clip.scale9Grid.x, clip.scale9Grid.y, clip.scale9Grid.width, clip.scale9Grid.height] : null
		};
		var shotNatural = shoot(clip);
		result.naturalShot = analyze(shotNatural);

		clip.width = targetW;
		clip.height = targetH;
		result.scaled = {
			width: clip.width,
			height: clip.height,
			scaleX: clip.scaleX,
			scaleY: clip.scaleY,
			numChildren: clip.numChildren
		};
		// #107 补偿的重排在真实游戏里由帧循环驱动；探针无舞台无帧循环，
		// 走 shim 的显式重排入口（issue #478：离屏实例不再挂 ENTER_FRAME
		// 监听——登记只在舞台期间，手动派帧对离屏实例不再收敛；relayoutNow
		// 与帧触发同一收敛数学，探针结果不变）。className 符号的
		// __createObject 内部就经 shim 构造器（Type.createInstance 解析链），
		// 补偿已接线，无补偿实例上这是无操作
		shim.Scale9Skin.relayoutNow(clip);
		// 固定窗口（目标尺寸的 1.2 倍）：crop 不跟对象缩放，scale9 拉伸的
		// 全幅输出与「无九宫格硬拉/不拉伸」在占用栅格上可分辨
		var scaledRaw = shootFixed(clip, Math.ceil(targetW * 1.2), Math.ceil(targetH * 1.2));
		result.scaledShot = analyze(scaledRaw);
		// 九宫格语义判别：四角不缩放是 scale9 与硬拉的唯一像素级差别
		// （两者都填满目标 extent）。四角 3×3 采样与素材天然图逐像素比对：
		// 全同 = 角片未重采样（正确重铺）；系统性偏差 = 硬拉/重采样
		result.cornerCheck = cornerCheck(shotNatural, scaledRaw, targetW, targetH);
		result.gfx = graphicsInternals(clip);
		return result;
	}

	/** 真实游戏链复刻单例：shim 类直 new（Type.createInstance——Panel.
	 * setSkin:131 的形态；构造器内 SymbolClass.bind 走 Assets.getLibrary
	 * 命中分支、同步挂时间轴）→ width/height 写 → 固定窗口截图分析。
	 * 与 probeCase 的差别只在实例化通道（shim 类 vs __createObject 裸
	 * MovieClip）——两通道终态同为 scale9Grid+enterFrame(1) 已跑，本函数
	 * 用证据验证这点。 */
	static function plainRect(scaled:Bool):MovieClip {
		var mc = new MovieClip();
		mc.graphics.beginFill(0xFF6600);
		mc.graphics.drawRect(0, 0, 20, 20);
		mc.graphics.endFill();
		if (scaled) {
			mc.scaleX = 2;
			mc.scaleY = 2;
		}
		return mc;
	}

	static function probeRealChain(className:String, targetW:Float, targetH:Float):Dynamic {
		var result:Dynamic = {symbol: className, target: targetW + "x" + targetH};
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
			scale9Grid: clip.scale9Grid != null ?
				[clip.scale9Grid.x, clip.scale9Grid.y, clip.scale9Grid.width, clip.scale9Grid.height] : null
		};
		clip.width = targetW;
		clip.height = targetH;
		result.scaled = {
			width: clip.width,
			height: clip.height,
			scaleX: clip.scaleX,
			scaleY: clip.scaleY
		};
		// #107 补偿的重排在真实游戏里由 ENTER_FRAME/RENDER 帧循环驱动；
		// 探针无舞台无帧循环，走 shim 的显式重排入口（issue #478：离屏
		// 实例不再挂帧监听，relayoutNow 与帧触发同一收敛数学）。无补偿
		// 的实例上这是无操作
		shim.Scale9Skin.relayoutNow(clip);
		result.shot = analyze(shootFixed(clip, Math.ceil(targetW * 1.2), Math.ceil(targetH * 1.2)));
		return result;
	}

	/** 固定窗口截图：clip 包进一个恒等父级 Sprite 再 draw——BitmapData.
	 * draw 不带矩阵时把**被绘对象自身**的变换求逆摘掉（plainRect 对照
	 * 实证），直 draw 拉伸后的 clip 量到的是「摘掉 scale 的世界」，
	 * scale9 重铺的父子级合成语义（父级空间位置 = 内容坐标 × scaleX）
	 * 在量测里失真；真实舞台渲染里 clip 的变换照常作用于子件。包一层
	 * 恒等父级后 draw 摘掉的是父级的恒等变换，clip 自身 scale 在量测
	 * 里的作用与真实舞台一致。clip 在原点，窗口 = 目标尺寸 × 1.2。 */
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

	/** 探针内部量测：scale9 分支到底有没有跑、画布位图尺寸、合成变换——
	 * openfl CanvasGraphics.render 只在 hasScale9Grid 为真时把
	 * graphics.__bitmapScaleX 置成 owner.scaleX（CanvasGraphics.hx:2002-2006），
	 * 这个值就是分支是否执行的铁证；__width/__height 是软画布位图分配尺寸，
	 * __worldTransform/__renderTransform 是合成矩阵的两半。 */
	static function graphicsInternals(clip:MovieClip):Dynamic {
		var g = @:privateAccess clip.__graphics;
		if (g == null) return null;
		var wt = @:privateAccess g.__worldTransform;
		var rt = @:privateAccess g.__renderTransform;
		return {
			bitmapScaleX: @:privateAccess g.__bitmapScaleX,
			bitmapScaleY: @:privateAccess g.__bitmapScaleY,
			canvasW: @:privateAccess g.__width,
			canvasH: @:privateAccess g.__height,
			boundsW: @:privateAccess g.__bounds != null ? @:privateAccess g.__bounds.width : -1,
			boundsH: @:privateAccess g.__bounds != null ? @:privateAccess g.__bounds.height : -1,
			worldTransform: [wt.a, wt.b, wt.c, wt.d, wt.tx, wt.ty],
			renderTransform: [rt.a, rt.b, rt.c, rt.d, rt.tx, rt.ty],
			ownerWorldScale9: @:privateAccess clip.__worldScale9Grid != null
		};
	}

	/** 九宫格语义判别：四角不缩放是 scale9 与硬拉的唯一像素级差别（两者
	 * 都填满目标 extent）。四角 3×3 采样窗逐像素比对素材天然图与拉伸图：
	 * 全同 = 角片未重采样（正确重铺）；系统性偏差 = 硬拉或角片被重采样。
	 * 两图都锚定内容原点（shoot 按 bounds 左上角裁剪、shootFixed 的 clip
	 * 在原点、全部皮肤符号 bounds 原点为 0），坐标直接可比。 */
	static function cornerCheck(natural:{width:Int, height:Int, pixels:Array<Int>},
			scaled:{width:Int, height:Int, pixels:Array<Int>}, targetW:Float, targetH:Float):Dynamic {
		var result:Dynamic = {};
		var corners = [
			{name: "tl", nx: 0, ny: 0, sx: 0, sy: 0},
			{name: "tr", nx: natural.width - 3, ny: 0, sx: Std.int(targetW) - 3, sy: 0},
			{name: "bl", nx: 0, ny: natural.height - 3, sx: 0, sy: Std.int(targetH) - 3},
			{name: "br", nx: natural.width - 3, ny: natural.height - 3, sx: Std.int(targetW) - 3, sy: Std.int(targetH) - 3}
		];
		for (c in corners) {
			var mismatch = 0;
			var compared = 0;
			var samples = [];
			for (dy in 0...3) {
				for (dx in 0...3) {
					var nxp = c.nx + dx;
					var nyp = c.ny + dy;
					var sxp = c.sx + dx;
					var syp = c.sy + dy;
					if (nxp < 0 || nyp < 0 || nxp >= natural.width || nyp >= natural.height) continue;
					if (sxp < 0 || syp < 0 || sxp >= scaled.width || syp >= scaled.height) continue;
					var ni = (nyp * natural.width + nxp) * 4;
					var si = (syp * scaled.width + sxp) * 4;
					compared++;
					var diff = 0;
					for (ch in 0...4) {
						var dd = natural.pixels[ni + ch] - scaled.pixels[si + ch];
						if (dd < 0) dd = -dd;
						if (dd > diff) diff = dd;
					}
					if (diff > 8) {
						mismatch++;
						if (samples.length < 2) {
							samples.push({
								at: [dx, dy],
								nat: [natural.pixels[ni], natural.pixels[ni + 1], natural.pixels[ni + 2], natural.pixels[ni + 3]],
								scaled: [scaled.pixels[si], scaled.pixels[si + 1], scaled.pixels[si + 2], scaled.pixels[si + 3]]
							});
						}
					}
				}
			}
			Reflect.setField(result, c.name, {mismatch: mismatch, compared: compared, samples: samples});
		}
		return result;
	}

	/** RenderProbe.shoot 同款紧裁剪截图（:431-456）：getBounds 矩形 →
	 * BitmapData → draw 平移 → 软画布像素直读。仅用于素材态（未拉伸、
	 * 窗口必够大）；拉伸态一律走 shootFixed。 */
	static function shoot(clip:MovieClip):{width:Int, height:Int, pixels:Array<Int>} {
		var b = clip.getBounds(clip);
		var w = Math.ceil(b.width);
		var h = Math.ceil(b.height);
		if (w < 0) w = 0;
		if (h < 0) h = 0;
		if (w <= 0 || h <= 0) {
			return {width: 0, height: 0, pixels: []};
		}
		var bd = new BitmapData(w, h, true, 0);
		var m = new Matrix();
		m.translate(-Math.floor(b.x), -Math.floor(b.y));
		bd.draw(clip, m);
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		var px:haxe.io.Bytes = ctx.readPixelsStraight();
		var n = w * h * 4;
		var pixels = new Array<Int>();
		for (i in 0...n) {
			pixels.push(px.get(i));
		}
		return {width: w, height: h, pixels: pixels};
	}

	/** 像素面证据：总像素数、非透明像素数（alpha>8）与 12×8 粗粒度占用
	 * 栅格（每格覆盖率 0-15 的 hex 字符）——栅格用来判九宫格语义：角格
	 * 尺寸不变而中心拉伸 = 正确重铺；整幅均匀变形 = 无九宫格硬拉。 */
	static function analyze(shot:{width:Int, height:Int, pixels:Array<Int>}):Dynamic {
		var result:Dynamic = {width: shot.width, height: shot.height};
		if (shot.width <= 0 || shot.height <= 0) {
			result.nonEmpty = 0;
			result.grid = "";
			return result;
		}
		var nonEmpty = 0;
		var alphaSum = 0;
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
					alphaSum += alpha;
					cellCounts[cy * cellsX + cx]++;
				}
			}
		}
		result.nonEmpty = nonEmpty;
		result.alphaSum = alphaSum;
		// 四向精确 extent（最后的非透明像素坐标）：拉伸态的量测锚点——
		// 正确九宫格重铺应延伸到目标宽高附近，无缩放则停在素材天然边界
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

	// ---- node 环境 plumbing（TimelineProbe/RenderProbe 同款契约）----

	static function captureConsole():Void {
		js.Syntax.code("
			(function(){
				var g = globalThis;
				if (g.__s9ConsolePatched) return;
				g.__s9ConsolePatched = true;
				var buf = (typeof g.__s9ConsoleLog != 'undefined') ? g.__s9ConsoleLog : (g.__s9ConsoleLog = []);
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
		// run-openfl-node 把自身入口从 argv 摘掉（splice(2,1)），垫片移交后
		// argv[2] 起就是探针实参（RenderProbe.hx:547 同款）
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
