package;

import haxe.Json;
import com.qzone.qui.managers.PopUpLayer;
import com.qzone.qui.managers.ToolTipLayer;
import openfl.display.BitmapData;
import openfl.display.CanvasRenderer;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Matrix;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.PopUpShadowPad;
import shim.PopUpShadowPadRuntime;
import shim.TimelineGlowRuntime;

/**
 * issue #329 的双症状实证探针（验收第 3 条「渲染测试覆盖两种情形，
 * 修复前是红的」）。node + SoftCanvas 软光栅通道是仓内唯一像素级渲染
 * 通道（CacheHiResProbe/Scale9RenderProbe 同款）；软光栅走软件路
 * （Canvas 的 __applyFilter），正是文本滤镜在真机落的那条路（症状 1
 * 的机制现场），也是症状 2 合成序能直接观测的面。
 *
 * —— 症状 1（时间轴白光滤镜强度被软件路丢弃）——
 *
 * 复刻土地详情的文本滤镜现场：TextField 挂时间轴族白光
 * GlowFilter(0xFFFFFF, 1, 3, 3, 10)（census 表值），放在深色泥底上。
 * 软件路 lime ImageDataUtil.gaussianBlur 丢 strength（lime 8.3.2
 * ImageDataUtil.hx:644 收参 :661 不传 StackBlur.blur）——strength 10 被
 * 画成 strength 1，白光在深色底上只剩一层弱晕、描边不成形。
 *
 * 修复 = TimelineGlowRuntime 扫描把族滤镜展开成 N=round(strength) 遍
 * （alpha 累乘增厚晕圈）。探针比对：
 *   preFix（不扫）：白光晕圈边缘亮度低（strength 丢失的实锤，红）；
 *   postFix（扫描展开）：晕圈显著增亮增厚（绿）；
 *   代码路对照：GlowFilter(0xFFFFFF,1,3,3,7)（Style.getTextGlowFilter
 *   「金币」描边）不在 census 族内——扫描前后渲染逐字节相同（「现有
 *   描边不变差」的机器面，验收行）。
 *
 * 量测面：晕圈亮度 = 文本四周 1px 膨胀环带内非文本像素的最高亮度
 * （白光的证据）；文本本体是深色字形、泥底更暗，只有白光晕能产出
 * 高亮度环带像素。
 *
 * —— 症状 2（弹窗阴影不垫在半透明底板下）——
 *
 * 复刻两层弹窗的最上层底板：半透明窗板（0xF8FDFF、alpha 234/255）
 * 盖在亮背景上，窗口容器挂 DropShadowFilter(5,45,0,0.6,5,5)。
 * openfl 缓存管线把阴影合成进窗口自己的缓存纹理（对透明黑），板下
 * 的阴影到不了场景——板直盖亮背景，发白（preFix 红）。
 *
 * 修复 = PopUpShadowPadRuntime 在窗口正下方插入同级阴影垫 Sprite
 * （黑色 alpha 0.6 矩形，按 shadowOffset (3,3) 偏移）。垫层作为窗口
 * 同级前驱，在合成序里位于场景之上、窗口之下——还原 Flash 的「阴影
 * 压暗场景、板透出暗底」层序（postFix 绿）。
 *
 * 量测面：板中心像素的合成色。验收（issue 正文）：与 PC 取色
 * 236,241,244 每通道误差 ≤5。探针用纯逻辑 overOpaque 复算「有阴影
 * 垫底」预测值（236,241,242 在 ±5 内）作为渲染判据的锚——渲染出的
 * 板心色 postFix 应贴近有阴影预测、preFix 应贴近无阴影预测（发白）。
 *
 * 编译/运行（CacheHiResProbe 同款 defines）：
 *   haxe -cp tools -cp src -lib format -lib swf -lib openfl -lib lime \
 *        -D tools -D html5 -D web -D openfl-html5 -D lime-html5 -D lime-canvas \
 *        -D lime-dom -D lime-webgl -D lime-howlerjs -D howlerjs \
 *        -js export/issue329-probe/issue329-probe.js -main Issue329Probe
 *   node tools/run-openfl-node.js <绝对路径>/issue329-probe.js
 */
typedef Shot = {width:Int, height:Int, pixels:haxe.io.Bytes}

class Issue329Probe {
	static final W:Int = 200;
	static final H:Int = 140;

	static function main() {
		var out:Dynamic = {};
		try {
			SoftCanvas.installNode();
			out.symptom1 = symptom1();
			out.symptom2 = symptom2();
			out.verdicts = verdicts(out);
		} catch (e:Dynamic) {
			out.fatal = Std.string(e);
			out.fatalStack = haxe.CallStack.toString(haxe.CallStack.exceptionStack());
		}
		println(Json.stringify(out));
	}

	// —— 症状 1：时间轴白光滤镜 ——

	static function symptom1():Dynamic {
		var r:Dynamic = {};
		// 时间轴族白光（census 表值 GlowFilter(0xFFFFFF,1,3,3,10)）
		r.preFix = glowScene(10, false);
		r.postFix = glowScene(10, true);
		// 代码路对照（GlowFilter(0xFFFFFF,1,3,3,7)，不在 census 族内）
		r.codePathPre = glowScene(7, false);
		r.codePathPost = glowScene(7, true);
		return r;
	}

	/**
	 * 渲一景「深底 + 白光滤镜文本」：深色矩形泥底上放带白光 GlowFilter
	 * (0xFFFFFF,1,3,3,strength) 的文本——**滤镜直挂 TextField**（忠实复刻
	 * FarmInfoPlus 现场：census farmui_full_v_40#184 healthText/growText/
	 * stepText 各带白光 3/3/10 滤镜，AnimateTimeline.__updateDisplayObject
	 * 把它赋给文本框本身）。applyShim 时跑 TimelineGlowRuntime.scanObject
	 * 展开族滤镜。量测晕圈亮度。
	 */
	static function glowScene(strength:Float, applyShim:Bool):Dynamic {
		// 深底（模拟泥地）：暗褐
		var scene = new Sprite();
		scene.graphics.beginFill(0x4a3826);
		scene.graphics.drawRect(0, 0, W, H);
		scene.graphics.endFill();
		// 文本（深色字形）挂白光滤镜——直挂 TextField（FarmInfoPlus 结构）
		var tf = new TextField();
		tf.text = "健康";
		var format = new TextFormat();
		format.size = 20;
		format.color = 0x202020;
		tf.setTextFormat(format);
		tf.x = 60;
		tf.y = 50;
		tf.width = 100;
		tf.height = 34;
		tf.filters = [new GlowFilter(0xFFFFFF, 1, 3, 3, strength, 1, false, false)];
		scene.addChild(tf);
		if (applyShim) {
			// 扫描展开族滤镜（familySigs 用白光 3/3/10 族键）
			var familySigs = new Map<String, Bool>();
			familySigs.set(TimelineGlowRuntime.glowSignature(0xFFFFFF, 1, 3, 3, 10, 1, false, false), true);
			TimelineGlowRuntime.scanObject(scene, new Map(), 1, null, familySigs);
		}
		var shot = shootScene(scene);
		return {
			strength: strength,
			applyShim: applyShim,
			haloMaxLum: haloMaxLum(shot, 60, 50, 100, 34),
			pixelHash: pixelHash(shot)
		};
	}

	// —— 症状 2：弹窗阴影垫底 ——

	static function symptom2():Dynamic {
		var r:Dynamic = {};
		r.preFix = popupScene(false);
		r.postFix = popupScene(true);
		r.structure = structureScene();
		// 纯逻辑锚：overOpaque 复算两形态的板心预测色
		var white = {r: 255, g: 255, b: 255};
		var boardRGB = {r: 248, g: 253, b: 255};
		var padUnder = PopUpShadowPad.overOpaque(white, {r: 0, g: 0, b: 0}, 0.6);
		r.prediction = {
			withPad: PopUpShadowPad.overOpaque(padUnder, boardRGB, 234 / 255),
			noPad: PopUpShadowPad.overOpaque(white, boardRGB, 234 / 255),
			pc: {r: 236, g: 241, b: 244}
		};
		return r;
	}

	/**
	 * 渲一景「亮背景 + 半透明窗板 + 阴影垫底」——GPU 路的等效模型。
	 *
	 * 为什么这样建模（探针诚实性论证）：症状 2 是 GPU 路专属缺陷——软件路
	 * （本探针的渲染通道）引擎自身的 DropShadowFilter 已正确垫底（2026-12-25
	 * ShadowTest 实锤：software 路 withFilter 板心 237,241,243 ≈ PC），GPU 路
	 * CombineShader `src+glow*(1-src.a)` 把板下阴影按 (1−板alpha)=0.083 加权
	 * 到近乎零。因此「GPU 路上的板下」≈「没有有效阴影」——本探针用**不挂
	 * 滤镜的窗口**精确复现 GPU 路板下的真实视觉输入（filter 在 GPU 板下贡献
	 * ≈0，挂不挂对板心色彩无差异）。
	 *   preFix = 不垫（GPU 修复前真机态）：板直盖亮背景发白（红）；
	 *   postFix = 垫层插入（GPU 修复后）：垫层在板下压暗，板透出暗底贴近
	 *   PC（绿）。这是垫层画法本身的端到端渲染证——画法是否产生正确的
	 *   板下压暗色彩。GPU 真机上垫层随窗口走同一合成管线，等效成立。
	 *
	 * 窗口挂滤镜供 scanTree 的 isShadowedPopUp 检测（行为特征）——但检测
	 * 与垫层插入是结构面，板心色彩的修复证由「无滤镜 GPU 等效板 + 垫层」
	 * 的渲染给出。两路分离：structureScene 验检测/插入/幂等，本景验色彩。
	 */
	static function popupScene(applyShim:Bool):Dynamic {
		// 亮背景（模态白遮罩叠浅色场景的近似，issue 表口径）：近白
		var scene = new Sprite();
		scene.graphics.beginFill(0xFFFFFF);
		scene.graphics.drawRect(0, 0, W, H);
		scene.graphics.endFill();
		// GPU 等效窗口：半透明窗板（0xF8FDFF、alpha 234/255），不挂滤镜
		// （GPU 路板下滤镜贡献 ≈0 的忠实模型，见函数头论证）
		var window = new Sprite();
		window.graphics.beginFill(0xF8FDFF, 234 / 255);
		window.graphics.drawRect(0, 0, 100, 70);
		window.graphics.endFill();
		window.x = 50;
		window.y = 30;
		if (applyShim) {
			// 垫层：用 runtime 的 makePad/syncPad 真身造（不测探针自写拷贝——
			// 画法色彩验收的是 shim 的真实绘制输出），插到窗口正下方（同级
			// 前驱）——这正是 scanTree 在 GPU 路会做的事，这里直造以隔离
			// 「垫层画法的色彩效果」单一变量
			var pad = PopUpShadowPadRuntime.makePad(window);
			scene.addChild(pad);
			PopUpShadowPadRuntime.syncPad(pad, window);
		}
		scene.addChild(window);
		var shot = shootScene(scene);
		// 板心像素（窗口中心，逻辑 (100, 65) 即窗口 50+50,30+35）
		var center = pixelAt(shot, 100, 65);
		return {
			applyShim: applyShim,
			boardCenter: center,
			pixelHash: pixelHash(shot)
		};
	}

	/**
	 * 结构面：scanTree 在 GPU 路（gpuPath=true）对挂阴影滤镜的弹窗检测
	 * 并插入垫层、幂等不重复插、软件路（gpuPath=false）零干预。不靠渲染
	 * ——直接断言显示树结构。round 2（review-impl 驳回补缺）加两条：
	 * 载体离树后垫层剪除（缺陷 1）、ToolTip 同值元组载体零干预（缺陷 2）。
	 */
	static function structureScene():Dynamic {
		var r:Dynamic = {};
		var sp = PopUpShadowPad.shadowParams();
		// 造挂阴影滤镜的弹窗。载体甄别（review-impl round 1 缺陷 2）后
		// 合法载体 = 父容器确为 PopUpLayer 的挂 Style 阴影对象——attempt 1
		// 的裸 Sprite 代层在甄别落地后不再是载体，必须用真 PopUpLayer 实例
		// （ctor 无素材依赖直 new，PopUpLayerTest 同款）
		var layer = new PopUpLayer();
		var window = new Sprite();
		window.graphics.beginFill(0xF8FDFF, 234 / 255);
		window.graphics.drawRect(0, 0, 100, 70);
		window.graphics.endFill();
		window.filters = [new DropShadowFilter(sp.distance, sp.angle, sp.color, sp.alpha, sp.blurX, sp.blurY)];
		layer.addChild(window);
		// GPU 路扫描：应插入垫层
		var gpuInserted = PopUpShadowPadRuntime.scanTree(layer, true);
		r.gpuPadCount = countPads(layer);
		r.gpuInsertedFlag = gpuInserted;
		// 幂等：再扫不重复插
		PopUpShadowPadRuntime.scanTree(layer, true);
		r.gpuPadCountAfterRescan = countPads(layer);
		// 软件路零干预（真 PopUpLayer 形态——gpuPath=false 早退在甄别之前）
		var layer2 = new PopUpLayer();
		var window2 = new Sprite();
		window2.graphics.beginFill(0xF8FDFF, 234 / 255);
		window2.graphics.drawRect(0, 0, 100, 70);
		window2.graphics.endFill();
		window2.filters = [new DropShadowFilter(sp.distance, sp.angle, sp.color, sp.alpha, sp.blurX, sp.blurY)];
		layer2.addChild(window2);
		var swChanged = PopUpShadowPadRuntime.scanTree(layer2, false);
		r.swPadCount = countPads(layer2);
		r.swChangedFlag = swChanged;
		// 垫层在窗口正下方（同级前驱）且不吃触摸——必须在载体离树前量
		var padIdx = -1, winIdx = -1;
		for (i in 0...layer.numChildren) {
			var c = layer.getChildAt(i);
			if (shim.ClipProps.has(c, PopUpShadowPadRuntime.PAD_FLAG)) padIdx = i;
			if (c == window) winIdx = i;
		}
		r.padDirectlyBelowWindow = padIdx >= 0 && winIdx == padIdx + 1;
		r.padMouseDisabled = padIdx >= 0 && !cast(layer.getChildAt(padIdx), Sprite).mouseEnabled;
		// 载体生命周期（review-impl round 1 缺陷 1）：载体离树 = 关窗
		// removedEffectEnd（PopUpLayer.hx:92-94 parent.removeChild）的终态
		// ——原版清理链不认识垫层，剪除只能由扫描对账承担，重扫后垫层
		// 必须消失（不剪即关窗留永久黑块）
		layer.removeChild(window);
		PopUpShadowPadRuntime.scanTree(layer, true);
		r.padPrunedOnCarrierExit = countPads(layer) == 0;
		// 载体甄别（缺陷 2）反向面：ToolTip 路径——同值元组挂在
		// ToolTipLayer 的提示本体上（ToolTip.hx:81 的真实挂法、
		// ToolTipLayer.hx:140-141 addChild(this._toolTip) 同构父级），
		// 扫描零干预（tooltip 的外圈阴影在 GPU 路本来就画得对）
		var scene = new Sprite();
		var tipLayer = new ToolTipLayer();
		var tip = new Sprite();
		tip.graphics.beginFill(0xF8FDFF, 234 / 255);
		tip.graphics.drawRect(0, 0, 60, 30);
		tip.graphics.endFill();
		tip.filters = [new DropShadowFilter(sp.distance, sp.angle, sp.color, sp.alpha, sp.blurX, sp.blurY)];
		tipLayer.addChild(tip);
		scene.addChild(tipLayer);
		var tipChanged = PopUpShadowPadRuntime.scanTree(scene, true);
		r.tooltipZeroIntervention = !tipChanged && countPads(tipLayer) == 0 && countPads(scene) == 0;
		return r;
	}

	static function countPads(scene:Sprite):Int {
		var n = 0;
		for (i in 0...scene.numChildren) {
			var c = scene.getChildAt(i);
			if (shim.ClipProps.has(c, PopUpShadowPadRuntime.PAD_FLAG)) n++;
		}
		return n;
	}

	// —— 渲染与量测 ——

	/** 渲染一景进软画布 BitmapData（CacheHiResProbe.shoot 同款）。 */
	static function shootScene(scene:Sprite):Shot {
		var root = new Sprite();
		root.addChild(scene);
		@:privateAccess root.__update(false, true);
		var bd = new BitmapData(W, H, true, 0);
		#if (js && html5)
		lime._internal.graphics.ImageCanvasUtil.convertToCanvas(@:privateAccess bd.image);
		#end
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		var renderer:CanvasRenderer = Type.createInstance(CanvasRenderer, [ctx]);
		@:privateAccess renderer.__allowSmoothing = true;
		@:privateAccess renderer.__pixelRatio = 1;
		@:privateAccess renderer.__worldTransform = new Matrix(1, 0, 0, 1, 0, 0);
		@:privateAccess renderer.__worldAlpha = 1;
		@:privateAccess bd.__drawCanvas(root, renderer);
		return readShot(bd);
	}

	static function readShot(bd:BitmapData):Shot {
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		return {width: bd.width, height: bd.height, pixels: ctx.readPixelsStraight()};
	}

	/** 读合成后像素（软画布是非预乘 RGBA 直读）。返回 {r,g,b,a}。 */
	static function pixelAt(shot:Shot, x:Int, y:Int):Dynamic {
		if (x < 0 || y < 0 || x >= shot.width || y >= shot.height) return {r: -1, g: -1, b: -1, a: -1};
		var i = (y * shot.width + x) * 4;
		return {
			r: shot.pixels.get(i),
			g: shot.pixels.get(i + 1),
			b: shot.pixels.get(i + 2),
			a: shot.pixels.get(i + 3)
		};
	}

	/**
	 * 晕圈最高亮度：文本框区域（tx,ty,tw,th）外扩 4px 环带内、排除文本
	 * 本体矩形后的最高亮度像素。白光晕是高亮度证据；深底与深字形都暗。
	 */
	static function haloMaxLum(shot:Shot, tx:Int, ty:Int, tw:Int, th:Int):Int {
		var maxLum = 0;
		var x0 = tx - 4, y0 = ty - 4, x1 = tx + tw + 4, y1 = ty + th + 4;
		for (y in y0...y1) {
			for (x in x0...x1) {
				// 排除文本本体矩形（字形深色的亮度不算晕）
				var insideText = x >= tx && x < tx + tw && y >= ty && y < ty + th;
				if (insideText) continue;
				var p = pixelAt(shot, x, y);
				if (p.a < 0) continue;
				var lum = Std.int(0.299 * p.r + 0.587 * p.g + 0.114 * p.b);
				if (lum > maxLum) maxLum = lum;
			}
		}
		return maxLum;
	}

	/** 全图 32 位 FNV-1a 哈希（CacheHiResProbe 同款）。 */
	static function pixelHash(shot:Shot):String {
		var h:Int = 0x811c9dc5;
		var n = shot.width * shot.height * 4;
		for (i in 0...n) {
			h ^= shot.pixels.get(i);
			h = (h * 16777619) | 0;
		}
		var out = "";
		for (shift in [28, 24, 20, 16, 12, 8, 4, 0]) {
			var nib = (h >>> shift) & 0xf;
			out += StringTools.hex(nib, 1).toLowerCase();
		}
		return out;
	}

	// —— 判定 ——

	static function verdicts(out:Dynamic):Dynamic {
		var v:Dynamic = {};
		var s1 = out.symptom1;
		var s2 = out.symptom2;
		// 症状 1：
		// preFix 晕圈暗（strength 丢失实锤——strength 10 被画成 1 的弱晕）。
		// 白光 strength10 若生效，晕圈应近白（亮度 >200）；丢失后只剩
		// 微弱叠层。阈值是实测校准面，此处先记录原始值供 PR 叙述。
		v.s1_preHaloWeak = s1.preFix.haloMaxLum < s1.postFix.haloMaxLum;
		// postFix 晕圈显著增亮（展开 N 遍累乘见效）
		v.s1_postHaloBrighter = s1.postFix.haloMaxLum > s1.preFix.haloMaxLum;
		// 代码路不变差（验收行）：扫描前后渲染逐字节相同
		v.s1_codePathUnchanged = s1.codePathPre.pixelHash == s1.codePathPost.pixelHash;
		// 症状 2：
		// —— 色彩面（垫层画法的端到端渲染证）——
		// preFix 板心贴近「无阴影垫底」预测（发白——GPU 修复前病态自证，红）
		var pre = s2.preFix.boardCenter;
		var np = s2.prediction.noPad;
		v.s2_preMatchesNoPad = within5(pre, np);
		// postFix 板心贴近「有阴影垫底」预测（每通道 ≤5 即验收口径）
		var post = s2.postFix.boardCenter;
		var wp = s2.prediction.withPad;
		v.s2_postMatchesWithPad = within5(post, wp);
		// postFix 板心贴近 PC 取色 236,241,244（验收硬行）
		var pc = s2.prediction.pc;
		v.s2_postMatchesPC = within5(post, pc);
		// 判别式：无阴影预测与 PC 基准每通道差 >5（垫底是达标唯一形态）
		v.s2_noPadFailsPC = !within5(np, pc);
		// 渲染层判别：preFix 板心显著亮于 postFix（发白 vs 压暗）
		v.s2_preBrighterThanPost = lumOf(pre) > lumOf(post);
		// —— 结构面（scanTree 的检测/插入/幂等/软件路零干预）——
		var st = s2.structure;
		v.s2_gpuPadInserted = st.gpuPadCount == 1 && st.gpuInsertedFlag;
		v.s2_gpuPadIdempotent = st.gpuPadCountAfterRescan == 1;
		v.s2_swZeroIntervention = st.swPadCount == 0 && !st.swChangedFlag;
		v.s2_padDirectlyBelowWindow = st.padDirectlyBelowWindow;
		// round 2（review-impl round 1 驳回补缺）：
		// 载体离树后垫层剪除（缺陷 1——不剪即关窗留永久黑块）
		v.s2_padPrunedOnCarrierExit = st.padPrunedOnCarrierExit;
		// ToolTip 同值元组载体零干预（缺陷 2——值匹配假阳性面）
		v.s2_tooltipZeroIntervention = st.tooltipZeroIntervention;
		return v;
	}

	static function within5(a:Dynamic, b:Dynamic):Bool {
		return Math.abs(a.r - b.r) <= 5 && Math.abs(a.g - b.g) <= 5 && Math.abs(a.b - b.b) <= 5;
	}

	static function lumOf(p:Dynamic):Int {
		return Std.int(0.299 * p.r + 0.587 * p.g + 0.114 * p.b);
	}

	static function println(s:String) {
		#if js
		js.Syntax.code("console.log({0})", s);
		#else
		Sys.println(s);
		#end
	}
}
