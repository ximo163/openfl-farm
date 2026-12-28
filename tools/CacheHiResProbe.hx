package;

import haxe.Json;
import openfl.display.BitmapData;
import openfl.display.CanvasRenderer;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.filters.DropShadowFilter;
import openfl.geom.Matrix;
import openfl.text.TextField;
import shim.CacheHiResRuntime;

/**
 * issue #328 的「等比放大环境」实证探针（issue 原文要求「先在真机或等比
 * 放大的环境确认上述机制，再选方案」——真机不可达，node + SoftCanvas
 * 软光栅通道是仓内唯一的像素级渲染通道，Scale9RenderProbe/RenderProbe
 * 同款；缓存密度逻辑（__pixelRatio → 缓存位图尺寸/摆放）在 Canvas/GL
 * 两族渲染器间共享同一份 DisplayObjectRenderer.__updateCacheBitmap 代码。
 * **「canvas 通道上确认的机制对 GL 同样成立」有一处例外（#436 真机
 * 实锤，#438 更正——旧注把这句写成无条件）**：GL 渲染器给缓存位图的
 * 软件回退子渲染器是 Cairo（openfl 9.5.2 DisplayObjectRenderer.hx:275
 * 的降支，#436 的 openfl_force_gl_cacheasbitmap 关掉它），自身挂滤镜的
 * TextField 在那条路上**放大 k 倍**——CairoTextField.hx:179 写好的
 * graphics.__bitmapScaleX = pixelRatio 被 CairoGraphics.hx:1859 重置为
 * 1 后整面贴图；canvas 路用 drawImage(canvas, 0, 0, width, height)
 * 按目标尺寸贴、缩放自动抵消，**本探针（canvas 通道）看不到这层差异**
 * ——机器面是 test/shim/ProjectXmlGlCacheGuardTest 的 Project.xml
 * haxedef 守卫。GL 专属面（裁剪区除法随附坑）在 shim.CacheHiRes 类头
 * 以引擎源码核实覆盖）。
 *
 * 复刻真机结构：渲染器 __worldTransform = k·I（舞台 SHOW_ALL 放大，
 * Stage.__displayMatrix 同形态，k = 2340/1024 = 2.28515625 即
 * PlayerBox.rasterScale() 真机读数），__pixelRatio 分别取 1（修复前
 * 引擎原生态——shim 的全部作为就是改密度与缩放滤镜，不做这两件事
 * 即是修复前）与 k（修复后 + shim 滤镜扫描）。
 *
 * **参照系**：pcReference = worldTransform 1·I + pixelRatio 1 + 未缩放
 * 滤镜——PC 原版 860 窗 1:1 渲染形态。验收「滤镜粗细与 1 倍时成比例」
 * 的参照是它（post 设备像素剖面 ÷k 后与 PC 剖面逐点比对）。
 *
 * **SoftCanvas 的 drawImage 是最近邻采样**（tools/SoftCanvasContext.hx
 * :993-1000 逐像素 floor 取样，非双线）——1x 缓存放大在本探针里呈
 * 「块状」而非真机 GL 的「糊」，两者都是欠采样退化且最近邻更不偏袒
 * 修复。清晰度量化判据取欠采样的直接证据：①缓存位图尺寸比（密度机制
 * 本身）；②等值 alpha 平台游程（1x 缓存最近邻放大后梯度呈 ≈k 设备
 * 像素宽的阶梯，k 密度缓存呈逐像素平滑梯度）；③边缘/尾巴剖面与 PC
 * 参照的逐逻辑像素比对。真机 GL 双线性放大只会比探针所见更糊——
 * 探针结论是保守方向。
 *
 * 量测面（单行 JSON 出结果，verdicts 全 true 才算修复成立）：
 * - cacheDensityGrew：cacheAsBitmap 位图宽 post ≈ pre × k（密度机制
 *   直接证据）；
 * - positionStable：post 硬墨迹（alpha≥250）bbox 与 uncached 参照
 *   逐边差 ≤1 设备像素（验收行「位置和大小不变」）；
 * - cachePlacementInvariant：cacheAsBitmap 面 pre/post 墨迹逐像素相同
 *   （摆放恒等式的实证——密度只加分辨率不动几何）；
 * - preGradientQuantized / postGradientSmooth：阴影下落剖面 distinct
 *   alpha 值数 pre ≤ 2 / post ≥ 5——1x 缓存的尾巴量化成单档硬边色块
 *   vs k 密度逐像素平滑衰减的直接证据，pre 行同时是「修复前是红的」
 *   自证；
 * - tailNotThinnerThanPC：post 尾巴逻辑长度不短于 PC 参照 −1——验收行
 *   「粗细成比例」的害方向判据（pc 参照尾巴本身是密度 1 量化衰减的
 *   硬切，post 的自然衰减更接近真 Flash 原形，故只判不变细）；
 * - unscaledFilterIsThinner：对照实验——post 但不缩放滤镜，尾巴显著变
 *   窄（滤镜缩放必要性的实证）；
 * - textDensityGrew：TextField 文字位图 backing 宽 post/pre ≈ k；
 * - textInkPresent：post 缓存内文字确实出像素（非空白回归）。
 *
 * 已知坑（probe v1 实测排除的判据）：墨迹 bbox 宽度不能做粗细判据——
 * blur 尾巴在低阈值下延伸到缓存分配边界被裁（pc/pre/post 的 ink bbox
 * 都恰好填满缓存宽），bbox 量的是分配 padding 不是 blur 视觉粗细；
 * padding ∝ 逻辑 blurX 会随 shim 缩放放大，是分配行为不是视觉回归。
 *
 * 滤镜输入锚（弹窗阴影）：new DropShadowFilter(5, 45, 0, 0.6, 5, 5)
 * // legacy/decompiled/main3_v_221/scripts/com/qzone/qui/styles/Style.as:164
 *（legacy PopUpLayer.as:104 给每个弹窗挂的阴影）。
 *
 * 编译/运行（Scale9RenderProbe 同款 defines）：
 *   haxe -cp tools -cp src -lib format -lib swf -lib openfl -lib lime \
 *        -D tools -D html5 -D web -D openfl-html5 -D lime-html5 -D lime-canvas \
 *        -D lime-dom -D lime-webgl -D lime-howlerjs -D howlerjs \
 *        -js export/cachehires-probe/cachehires-probe.js -main CacheHiResProbe
 *   node tools/run-openfl-node.js <绝对路径>/cachehires-probe.js
 */
typedef Shot = {width:Int, height:Int, pixels:haxe.io.Bytes}

class CacheHiResProbe {
	static final K:Float = 2.28515625;
	static final W:Int = 240;
	static final H:Int = 160;

	static function main() {
		var out:Dynamic = {k: K};
		try {
			SoftCanvas.installNode();
			// PC 参照：无放大 1:1（worldTransform 恒等）
			out.pcReference = scenario(true, false, 1.0, 1.0);
			out.uncached = scenario(false, false, 1.0, K);
			// 修复前真机态：放大 k + 密度 1 + 未缩放滤镜（引擎原生态）
			out.preFix = scenario(true, false, 1.0, K);
			// 修复后：放大 k + 密度 k + shim 滤镜扫描
			out.postFix = scenario(true, true, K, K);
			// k=1 零干预端到端证：shim 扫描按 k=1 跑（html5/桌面运行时
			// 形态）后渲染——必须与 pcReference 逐字节相同（验收行
			// 「倍率为 1 的 html5 和桌面逐像素不变」的探针落点）
			out.k1WithShim = scenario(true, true, 1.0, 1.0, 1.0);
			// 对照：放大 k + 密度 k + 不缩放滤镜（验证滤镜缩放必要性）
			out.postNoFilterScale = scenario(true, false, K, K);
			// cacheAsBitmap 无滤镜面（BackgroundScreen.as:54 形态）：
			// pc 参照 + 修复前/后三态
			out.cachePc = scenarioCacheOnly(1.0, 1.0);
			out.cacheAsBitmapPre = scenarioCacheOnly(1.0, K);
			out.cacheAsBitmapPost = scenarioCacheOnly(K, K);
			// 文本面（弹窗内文字：容器挂滤镜，TextField 在缓存内）
			out.textPre = scenarioText(1.0, false);
			out.textPost = scenarioText(K, true);
			out.verdicts = verdicts(out);
		} catch (e:Dynamic) {
			out.fatal = Std.string(e);
			out.fatalStack = haxe.CallStack.toString(haxe.CallStack.exceptionStack());
		}
		println(Json.stringify(out));
	}

	// —— 场景构造 ——

	/** 带竖直边缘的矢量内容（黑矩形 40.25,20 起 40×40 逻辑像素——非整数
	 *  相位是欠采样退化最敏感的摆位）。 */
	static function edgeSprite():Sprite {
		var s = new Sprite();
		s.graphics.beginFill(0x000000);
		s.graphics.drawRect(40.25, 20, 40, 40);
		s.graphics.endFill();
		return s;
	}

	static function filteredSprite():Sprite {
		var s = edgeSprite();
		s.filters = [new DropShadowFilter(5, 45, 0, 0.6, 5, 5)];
		return s;
	}

	/**
	 * 渲染一景：content 包进恒等根（直渲时自身变换被求逆摘掉，
	 * Scale9RenderProbe.shootFixed 同款坑）→ __update 推进变换链 →
	 * 手工 CanvasRenderer（worldScale·I 模拟舞台放大，pixelRatio 模拟
	 * 修复前/后的缓存密度）→ __drawCanvas 进软画布 BitmapData。
	 */
	static function shoot(content:DisplayObject, pixelRatio:Float, worldScale:Float,
			applyShim:Bool, shimK:Float = 0):{shot:Shot, internals:Dynamic} {
		if (applyShim) {
			CacheHiResRuntime.scanObject(content, new Map(), shimK > 0 ? shimK : K, 1);
		}
		var root = new Sprite();
		root.addChild(content);
		@:privateAccess root.__update(false, true);
		var bd = new BitmapData(W, H, true, 0);
		#if (js && html5)
		lime._internal.graphics.ImageCanvasUtil.convertToCanvas(@:privateAccess bd.image);
		#end
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		var renderer:CanvasRenderer = Type.createInstance(CanvasRenderer, [ctx]);
		@:privateAccess renderer.__allowSmoothing = true;
		@:privateAccess renderer.__pixelRatio = pixelRatio;
		@:privateAccess renderer.__worldTransform = new Matrix(worldScale, 0, 0, worldScale, 0, 0);
		@:privateAccess renderer.__worldAlpha = 1;
		@:privateAccess bd.__drawCanvas(root, renderer);
		var cacheW = 0, cacheH = 0;
		var cacheData = @:privateAccess content.__cacheBitmapData;
		if (cacheData != null) {
			cacheW = cacheData.width;
			cacheH = cacheData.height;
		}
		return {
			shot: readShot(bd),
			internals: {cacheW: cacheW, cacheH: cacheH, cacheBitmap: cacheData != null}
		};
	}

	static function scenario(filtered:Bool, applyShim:Bool, pixelRatio:Float, worldScale:Float, shimK:Float = 0):Dynamic {
		var content = filtered ? filteredSprite() : edgeSprite();
		var r = shoot(content, pixelRatio, worldScale, applyShim, shimK);
		return {
			pixelRatio: pixelRatio,
			worldScale: worldScale,
			applyShim: applyShim,
			cacheW: r.internals.cacheW,
			cacheH: r.internals.cacheH,
			cacheBitmap: r.internals.cacheBitmap,
			coreInk: inkStats(r.shot, 250),
			ink16: inkStats(r.shot, 16),
			pixelHash: pixelHash(r.shot),
			// 阴影下落剖面：穿矩形右半的阴影垂直落带（逻辑 x=70 列，
			// y 从矩形底缘 60 逻辑 px 往下 24 逻辑 px）——欠采样游程
			// 与尾巴形状的共用原料
			falloff: falloffProfile(r.shot, worldScale, 70, 60, 24),
			// 左边缘水平剖面：矢量边缘锐度原料（逻辑 y=40 行，
			// x 从 36 到 48 逻辑 px）
			edgeProfile: hProfile(r.shot, worldScale, 40, 36, 12)
		};
	}

	static function scenarioCacheOnly(pixelRatio:Float, worldScale:Float):Dynamic {
		var content = edgeSprite();
		content.cacheAsBitmap = true;
		var r = shoot(content, pixelRatio, worldScale, false);
		return {
			pixelRatio: pixelRatio,
			worldScale: worldScale,
			cacheW: r.internals.cacheW,
			cacheH: r.internals.cacheH,
			cacheBitmap: r.internals.cacheBitmap,
			coreInk: inkStats(r.shot, 250),
			ink16: inkStats(r.shot, 16),
			edgeProfile: hProfile(r.shot, worldScale, 40, 36, 12)
		};
	}

	static function scenarioText(pixelRatio:Float, applyShim:Bool):Dynamic {
		var holder = new Sprite();
		var tf = new TextField();
		tf.text = "AB";
		tf.x = 40;
		tf.y = 20;
		tf.width = 120;
		tf.height = 40;
		var format = new openfl.text.TextFormat();
		format.size = 24;
		format.color = 0;
		tf.setTextFormat(format);
		holder.addChild(tf);
		holder.filters = [new DropShadowFilter(5, 45, 0, 0.6, 5, 5)];
		var r = shoot(holder, pixelRatio, K, applyShim);
		var g = @:privateAccess tf.__graphics;
		var backingW = -1, backingH = -1;
		if (g != null && @:privateAccess g.__canvas != null) {
			backingW = (@:privateAccess g.__canvas : Dynamic).width;
			backingH = (@:privateAccess g.__canvas : Dynamic).height;
		}
		return {
			pixelRatio: pixelRatio,
			applyShim: applyShim,
			cacheW: r.internals.cacheW,
			cacheH: r.internals.cacheH,
			textCanvasW: g != null ? @:privateAccess g.__width : -1,
			backingW: backingW,
			backingH: backingH,
			textBitmapPresent: g != null && @:privateAccess g.__bitmap != null,
			ink16: inkStats(r.shot, 16)
		};
	}

	// —— 量测 ——

	static function readShot(bd:BitmapData):Shot {
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		return {width: bd.width, height: bd.height, pixels: ctx.readPixelsStraight()};
	}

	static function alphaAt(shot:Shot, x:Int, y:Int):Int {
		if (x < 0 || y < 0 || x >= shot.width || y >= shot.height) return 0;
		return shot.pixels.get((y * shot.width + x) * 4 + 3);
	}

	/** 墨迹统计：alpha ≥ threshold 的计数、质心、包围盒。 */
	static function inkStats(shot:Shot, threshold:Int):Dynamic {
		var count = 0, sx = 0.0, sy = 0.0;
		var minX = 1 << 30, minY = 1 << 30, maxX = -1, maxY = -1;
		for (y in 0...shot.height) {
			for (x in 0...shot.width) {
				if (alphaAt(shot, x, y) >= threshold) {
					count++;
					sx += x;
					sy += y;
					if (x < minX) minX = x;
					if (x > maxX) maxX = x;
					if (y < minY) minY = y;
					if (y > maxY) maxY = y;
				}
			}
		}
		return {
			count: count,
			cx: count > 0 ? sx / count : -1,
			cy: count > 0 ? sy / count : -1,
			bbox: count > 0 ? [minX, minY, maxX, maxY] : null,
			bboxW: count > 0 ? maxX - minX + 1 : 0,
			bboxH: count > 0 ? maxY - minY + 1 : 0
		};
	}

	/**
	 * 垂直下落剖面：逻辑坐标 (lx, ly0) 起往下 len 逻辑 px 的 alpha 序列，
	 * 设备像素逐点采样（worldScale 换算）。回报 alpha 数组、等值平台最
	 * 大游程、首个非零点与末个非零点的逻辑偏移（尾巴形状原料）。
	 * 逻辑 x=70 在矩形右半（40.25..80.25）内，阴影 dist5/angle45 下落
	 * 偏移 (+3.5,+3.5)，该列从矩形底缘往下依次穿过：矩形底缘（alpha
	 * 跳变）→ 阴影浓核 →  blur 尾巴衰减到 0——一列同时含矢量边缘跳变
	 * 与阴影梯度两种原料。
	 */
	static function falloffProfile(shot:Shot, worldScale:Float, lx:Float, ly0:Float, len:Float):Dynamic {
		var x = Std.int(lx * worldScale);
		var y0 = Std.int(ly0 * worldScale);
		var n = Std.int(len * worldScale);
		var profile:Array<Int> = [];
		for (i in 0...n) {
			profile.push(alphaAt(shot, x, y0 + i));
		}
		// 等值平台最大游程（全零/全满饱和段不算——只看 1..254 的梯度段）
		var maxRun = 0, cur = 1;
		for (i in 1...profile.length) {
			var inGradient = profile[i] > 0 && profile[i] < 250;
			if (inGradient && profile[i] == profile[i - 1]) {
				cur++;
				if (cur > maxRun) maxRun = cur;
			}
			else {
				cur = 1;
			}
		}
		// 梯度的 distinct alpha 值数（欠采样的直接证据）：1x 缓存最近邻
		// 放大后整段梯度只剩缓存里那几个量化值（实测 pre 仅 {153} 一个），
		// k 密度缓存逐像素平滑（实测 post 10 个不同值）。阴影实心核的常值
		// 平台不污染此判据——distinct 数不数游程长度。
		var distinct = new Map<Int, Bool>();
		for (a in profile) {
			if (a > 0) distinct.set(a, true);
		}
		var distinctCount = 0;
		for (_ in distinct.keys()) distinctCount++;
		// 尾巴端点：最后一个 alpha ≥ 8 的采样点的逻辑偏移
		var lastTail = -1;
		for (i in 0...profile.length) {
			if (profile[i] >= 8) lastTail = i;
		}
		return {
			x: x, y0: y0,
			profile: profile,
			maxPlateauRun: maxRun,
			distinctAlphas: distinctCount,
			tailLenLogical: lastTail >= 0 ? lastTail / worldScale : -1
		};
	}

	/** 全图 32 位 FNV-1a 哈希：逐字节滚，供「逐像素不变」的严格比对。 */
	static function pixelHash(shot:Shot):String {
		var h:Int = 0x811c9dc5; // 2166136261
		var n = shot.width * shot.height * 4;
		for (i in 0...n) {
			h ^= shot.pixels.get(i);
			// ×16777619 的 32 位环绕乘法
			h = (h * 16777619) | 0;
		}
		// 无符号化十六进制（补码保字节序可读即可，比对只看等不等）
		var out = "";
		for (shift in [28, 24, 20, 16, 12, 8, 4, 0]) {
			var nib = (h >>> shift) & 0xf;
			out += StringTools.hex(nib, 1).toLowerCase();
		}
		return out;
	}

	/** 水平剖面：逻辑 (lx0, ly) 起 len 逻辑 px 的 alpha 序列。 */
	static function hProfile(shot:Shot, worldScale:Float, ly:Float, lx0:Float, len:Float):Dynamic {
		var y = Std.int(ly * worldScale);
		var x0 = Std.int(lx0 * worldScale);
		var n = Std.int(len * worldScale);
		var profile:Array<Int> = [];
		for (i in 0...n) {
			profile.push(alphaAt(shot, x0 + i, y));
		}
		return {y: y, x0: x0, profile: profile};
	}

	// —— 判定（post-fix 全 true 才算修复成立）——

	static function verdicts(out:Dynamic):Dynamic {
		var v:Dynamic = {};
		// 1. 密度机制直接证据：cacheAsBitmap 缓存位图宽 post ≈ pre × k
		v.cacheDensityGrew = out.cacheAsBitmapPost.cacheW >= out.cacheAsBitmapPre.cacheW * 2.0
			&& out.cacheAsBitmapPre.cacheW > 0;
		// 2. 位置/大小不变（验收行）：post 硬墨迹 bbox 与 uncached 参照
		//    逐边差 ≤1 设备像素
		v.positionStable = bboxClose(out.postFix.coreInk.bbox, out.uncached.coreInk.bbox, 1);
		// 3. 摆放恒等式：cacheAsBitmap 面 pre/post 墨迹统计逐字节相同
		//    （引擎设计像素比不变量——密度只加分辨率不动几何）
		v.cachePlacementInvariant = sameInk(out.cacheAsBitmapPre.coreInk, out.cacheAsBitmapPost.coreInk);
		// 4. 清晰度（核心判据）：阴影下落剖面的 distinct alpha 值数——
		//    pre ≤ 2：1x 缓存的尾巴只有几个像素，量化后整段梯度只剩一档
		//    常值（实测 pre 仅 {153}：阴影在设备上是没有渐变的硬边色块，
		//    再叠加最近邻放大的块状），这是「修复前是红的」的自证；
		//    post ≥ 5：k 密度缓存逐像素平滑衰减（实测 10 档）
		v.preGradientQuantized = out.preFix.falloff.distinctAlphas <= 2;
		v.postGradientSmooth = out.postFix.falloff.distinctAlphas >= 5;
		// 5. 粗细成比例（验收行，害方向判据）：post 尾巴（逻辑 px）不短于
		//    PC 参照 −1。注：pc 参照的尾巴本身是硬切（密度 1 下尾巴像素
		//    太少，量化衰减 + 缓存分配裁剪的复合，实测 pc 同样只剩一档
		//    {153}），post 的自然衰减反而更接近真 Flash 的模糊原形——
		//    所以这里只判「不变细」（issue 点名的害），上界不判；原始
		//    剖面全量在 JSON 里供 PR 叙述
		var pcTail = out.pcReference.falloff.tailLenLogical;
		var postTail = out.postFix.falloff.tailLenLogical;
		v.tailNotThinnerThanPC = pcTail > 0 && postTail >= pcTail - 1;
		// 6. 滤镜缩放必要性对照：post 不缩放滤镜的尾巴比缩放版窄 ≥30%
		var noScaleTail = out.postNoFilterScale.falloff.tailLenLogical;
		v.unscaledFilterIsThinner = postTail > 0 && noScaleTail > 0 && noScaleTail < postTail * 0.7;
		// 7. 文本密度：文字位图 backing 宽 post/pre ≈ k（≥2）
		v.textDensityGrew = out.textPre.textCanvasW > 0 && out.textPost.textCanvasW >= out.textPre.textCanvasW * 2.0;
		// 8. 文本在 post 缓存里确实出像素（非空白回归）
		v.textInkPresent = out.textPost.ink16.count > 0;
		// 9. k=1 零干预端到端证（验收行「倍率为 1 的 html5 和桌面逐像素
		//    不变」）：shim 按 k=1 扫描后的整图哈希与未介入的 PC 参照
		//    逐位相同
		v.k1ByteIdentical = out.k1WithShim.pixelHash == out.pcReference.pixelHash;
		return v;
	}

	static function bboxClose(a:Dynamic, b:Dynamic, tol:Int):Bool {
		if (a == null || b == null) return false;
		for (i in 0...4) {
			var d = (a[i] : Int) - (b[i] : Int);
			if (d < 0) d = -d;
			if (d > tol) return false;
		}
		return true;
	}

	static function sameInk(a:Dynamic, b:Dynamic):Bool {
		if (a.count != b.count || a.bboxW != b.bboxW || a.bboxH != b.bboxH) return false;
		return bboxClose(a.bbox, b.bbox, 0);
	}

	static function println(s:String):Void {
		js.Syntax.code("process.stdout.write({0} + '\\n')", s);
	}
}
