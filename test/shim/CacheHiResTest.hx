package shim;

import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BitmapFilterType;
import openfl.filters.BlurFilter;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.ConvolutionFilter;
import openfl.filters.DisplacementMapFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.filters.ShaderFilter;
import utest.Assert;

/**
 * shim.CacheHiRes（issue #328：位图缓存按设备分辨率生成的纯逻辑面）的契约。
 * write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：位图缓存高清化补偿的**两个候选方案共享**的纯逻辑——密度门
 * （按舞台倍率 k 决定缓存位图密度与介入与否）与滤镜像素参数缩放表。原版
 * 没有此逻辑（Flash 的位图缓存按屏幕实际分辨率生成，见 issue #328 根因
 * 节），出处一律标 // issue #328；原版滤镜参数值（缩放输入的锚）出处逐条
 * 标 legacy 行号。机制出处（openfl 9.5.2 引擎码）：缓存位图尺寸＝逻辑
 * bounds × __pixelRatio（DisplayObjectRenderer.hx __updateCacheBitmap
 * `filterWidth = ceil((rect.width + 1) * pixelRatio)`），__pixelRatio
 * 取自 window.scale（赋值点 Stage.hx:1413，draw 离屏路径 BitmapData.hx:967）
 * 、真机上为 1，舞台放大在 renderer.__worldTransform 不进缓存尺寸；带滤镜
 * 对象恒走缓存（DisplayObject.hx:2054-2057 get_cacheAsBitmap）。
 *
 * 期望值手工预计算，不用被测公式反推：K = 2340/1024 = 2.28515625（issue
 * #328 原文「1024 宽的逻辑画面放大到 2340 像素，倍率 k ≈ 2.285」；
 * PlayerBox.rasterScale() 同公式 windowW/Consts.SCENE_WIDTH，
 * src/shim/PlayerBox.hx 类头）。3K = 6.85546875、4K = 9.140625、
 * 5K = 11.42578125、6K = 13.7109375。
 *
 * 归 implement 不进本测试的面（stub 类头「明确不进本契约的面」节同述）：
 * - 方案选型（cacheAsBitmapMatrix / __pixelRatio 二选一）与 offsetX/
 *   offsetY 错位坑、裁剪区/CairoTextField 验证——issue 原文要求「先在
 *   真机或等比放大的环境确认上述机制，再选方案」，本测试不替 implement
 *   预选，只钉两案共享的逻辑；
 * - 对象级接线（介入对象枚举、写入持久/事务、幂等手段、install 与目标
 *   闸）——k=1 不介入由密度门钉死（逐像素不变的唯一零风险形态），
 *   html5/桌面不变因此同时成立；
 * - issue 验收第 1 条的渲染测试（2.285 倍舞台下缓存/不缓存清晰度量化
 *   比对、「修复前是红的」）属渲染面——eval 无渲染通道，按 #107/#323
 *   先例归 implement 的 tools/ 探针 + CI/真机验收；
 * - 显存/帧率估算（issue 验收第 4 条）归 implement 的 PR 说明。
 */
class CacheHiResTest {
	// 真机倍率锚：1024 逻辑宽 → 2340 物理像素（// issue #328 原文；
	// PlayerBox.rasterScale() 同公式）
	static final K:Float = 2.28515625;

	public function new() {}

	// —— 密度门 densityFor / shouldIntercept ——

	// 密度门分界表（// issue #328 验收行「倍率为 1 的 html5 和桌面逐像素
	// 不变」+ 根因节「按 1 倍画成小图再拉大」是 k>1 独有的欠采样）：
	// k>1 → density=k 且介入；k<=1 → density=1 不介入。k<1（宽屏桌面信箱
	// 缩小）1x 缓存是过采样、无糊可修（stub 类头「密度门」节裁决）；NaN
	// 保守不介入（防御面裁决登记）
	public function test_density_gate_table() {
		var cases:Array<{k:Float, density:Float, intercept:Bool, why:String}> = [
			{k: 0.5, density: 1.0, intercept: false, why: "k=0.5 缩进信箱：1x 缓存过采样，无糊可修"},
			{k: 0.9999, density: 1.0, intercept: false, why: "k=0.9999 恰在 1 之下不介入"},
			{k: 1.0, density: 1.0, intercept: false, why: "k=1 是 html5/桌面 860 窗——issue 验收行「逐像素不变」，零干预"},
			{k: 1.0001, density: 1.0001, intercept: true, why: "k=1.0001 恰在 1 之上介入（严格大于）"},
			{k: 1.6, density: 1.6, intercept: true, why: "k=1.6 放大设备介入"},
			{k: 2.28515625, density: 2.28515625, intercept: true, why: "k=2340/1024 真机倍率（issue #328 原文锚）介入且密度=k"},
			{k: 3.0, density: 3.0, intercept: true, why: "k=3 更高倍率同规则"}
		];
		for (c in cases) {
			Assert.floatEquals(c.density, CacheHiRes.densityFor(c.k), 1e-9, c.why + "（densityFor）");
			Assert.equals(c.intercept, CacheHiRes.shouldIntercept(c.k), c.why + "（shouldIntercept）");
			// 两入口一致性：shouldIntercept(k) 等价于 densityFor(k) != 1.0
			// （stub 类头方法注——同一道门的两种读法，不许分叉）
			Assert.equals(CacheHiRes.densityFor(c.k) != 1.0, CacheHiRes.shouldIntercept(c.k),
				c.why + "（densityFor/shouldIntercept 一致性）");
		}
	}

	// NaN 防御面：窗口读数缺失的保守语义（PlayerBox.rasterScale 读不到窗口
	// 回本已回 1，NaN 不该到达；裁决登记——宁可不修也不引入未验证的放大）
	public function test_density_nan_is_noop() {
		Assert.floatEquals(1.0, CacheHiRes.densityFor(Math.NaN), 1e-9, "NaN 密度回 1");
		Assert.isFalse(CacheHiRes.shouldIntercept(Math.NaN), "NaN 不介入");
	}

	// 密度是恒等透传不是取整/钳制：densityFor(k) 对 k>1 逐位等于 k
	//（// issue #328「按设备分辨率生成」——设备分辨率就是 k 本身，不是
	// ceil/round 出来的档）
	public function test_density_is_exact_passthrough_above_1() {
		Assert.equals(2340.0 / 1024.0, CacheHiRes.densityFor(2340.0 / 1024.0), "密度逐位等于输入 k");
	}

	// —— GlowFilter 缩放（文字描边族——issue 受影响面「带描边的文字」）——

	// 输入锚：new GlowFilter(16777215, 1, 3, 3, 7)
	// // legacy/decompiled/main3_v_221/scripts/common/view/floating/
	// HarvestAnimation.as:31（收获飘字描边；同参数同值另见同批
	// HarvestAnimationPlus.as:64 与 styles/Style.as:227 的 textGlowFilter）。
	// 期望：blurX/blurY 乘 k（// issue #328
	// 「滤镜的模糊半径和偏移以像素计，放大后要乘 k，否则阴影和描边会变细」）
	// → 3K = 6.85546875；color/alpha/strength/quality/inner/knockout 不动
	//（强度/迭代档/不透明度非像素量纲——stub 类头缩放表）
	public function test_glow_scales_blur_at_device_rate() {
		var base = new GlowFilter(16777215, 1, 3, 3, 7);
		var out = cast(CacheHiRes.scaleFilter(base, K), GlowFilter);
		Assert.floatEquals(6.85546875, out.blurX, 1e-6, "blurX = 3 × 2.28515625");
		Assert.floatEquals(6.85546875, out.blurY, 1e-6, "blurY = 3 × 2.28515625");
		Assert.equals(16777215, out.color, "color 不动");
		Assert.floatEquals(1, out.alpha, 1e-9, "alpha 不动");
		Assert.floatEquals(7, out.strength, 1e-9, "strength 是强度乘数非像素量纲，不动");
		Assert.equals(1, out.quality, "quality 是迭代档非像素量纲，不动（构造缺省 1）");
		Assert.isFalse(out.inner, "inner 不动");
		Assert.isFalse(out.knockout, "knockout 不动");
	}

	// 新实例 + 输入不改写：滤镜对象会被共享/重读（Style.getShadowFilter
	// 缓存单例数组，legacy/decompiled/main3_v_221/scripts/com/qzone/qui/
	// styles/Style.as:160-166），原地改写会污染共享状态——返回 clone 语义
	// 的新实例是硬契约（stub 类头语义细则）
	public function test_scaling_returns_new_instance_and_input_unmutated() {
		var base = new GlowFilter(16777215, 1, 3, 3, 7);
		var out = CacheHiRes.scaleFilter(base, K);
		Assert.isFalse(out == cast(base, BitmapFilter), "返回新实例不是原对象");
		Assert.isTrue(Std.isOfType(out, GlowFilter), "类型保持 GlowFilter");
		Assert.floatEquals(3, base.blurX, 1e-9, "输入 blurX 不被改写");
		Assert.floatEquals(3, base.blurY, 1e-9, "输入 blurY 不被改写");
	}

	// 缩放是线性乘法无钳制无饱和：对输出再缩放即再乘——纯函数语义钉死
	//（对象级重复施加的幂性是 implement 的接线面，纯函数本身不复读）
	public function test_scaling_is_linear_multiplication() {
		var base = new GlowFilter(16777215, 1, 3, 3, 7);
		var twice = cast(CacheHiRes.scaleFilter(CacheHiRes.scaleFilter(base, 2.0), 3.0), GlowFilter);
		Assert.floatEquals(18, twice.blurX, 1e-6, "3 × 2 × 3 = 18（纯乘法无钳制）");
	}

	// —— DropShadowFilter 缩放（弹窗阴影族——issue 受影响面「所有弹窗」）——

	// 输入锚：new DropShadowFilter(5, 45, 0, 0.6, 5, 5)
	// // legacy/decompiled/main3_v_221/scripts/com/qzone/qui/styles/
	// Style.as:164（getShadowFilter 内构造行，方法起于 :160——legacy PopUpLayer.as:104
	// `param1.filters = Style.getShadowFilter()` 给每个弹窗挂的阴影，
	// issue 根因节点名）。期望：distance/blurX/blurY 乘 k（distance
	// 即 issue 说的「偏移」）→ 5K = 11.42578125；angle 方向角不动
	//（distance 乘 k 而 angle 不动，偏移矢量方向不变长度同比放大）；
	// color/alpha/strength/quality/inner/knockout/hideObject 不动
	public function test_dropshadow_scales_distance_and_blur() {
		var base = new DropShadowFilter(5, 45, 0, 0.6, 5, 5);
		var out = cast(CacheHiRes.scaleFilter(base, K), DropShadowFilter);
		Assert.floatEquals(11.42578125, out.distance, 1e-6, "distance = 5 × 2.28515625（偏移以像素计）");
		Assert.floatEquals(11.42578125, out.blurX, 1e-6, "blurX = 5 × 2.28515625");
		Assert.floatEquals(11.42578125, out.blurY, 1e-6, "blurY = 5 × 2.28515625");
		Assert.floatEquals(45, out.angle, 1e-9, "angle 是方向角非像素量纲，不动");
		Assert.equals(0, out.color, "color 不动");
		Assert.floatEquals(0.6, out.alpha, 1e-9, "alpha 不动");
		Assert.floatEquals(1, out.strength, 1e-9, "strength 不动（构造缺省 1）");
		Assert.equals(1, out.quality, "quality 不动（构造缺省 1）");
		Assert.isFalse(out.inner, "inner 不动");
		Assert.isFalse(out.knockout, "knockout 不动");
		Assert.isFalse(out.hideObject, "hideObject 不动");
		Assert.isTrue(Std.isOfType(out, DropShadowFilter), "类型保持 DropShadowFilter");
	}

	// —— BlurFilter/BevelFilter 缩放（裁决登记：翻译代码未用——2026-12-24
	// 全仓普查 src/ 零构造点；「像素量纲参数乘 k」原则的直接推论，不是行为
	// 发明——stub 类头缩放表同述）——

	public function test_blur_scales_blur_only() {
		var base = new BlurFilter(4, 6, 2);
		var out = cast(CacheHiRes.scaleFilter(base, K), BlurFilter);
		Assert.floatEquals(9.140625, out.blurX, 1e-6, "blurX = 4 × 2.28515625");
		Assert.floatEquals(13.7109375, out.blurY, 1e-6, "blurY = 6 × 2.28515625");
		Assert.equals(2, out.quality, "quality 是迭代档，不动");
	}

	public function test_bevel_scales_distance_and_blur() {
		var base = new BevelFilter(3, 30, 0xFFFFFF, 0.8, 0, 0.8, 4, 5, 2, 1);
		var out = cast(CacheHiRes.scaleFilter(base, K), BevelFilter);
		Assert.floatEquals(6.85546875, out.distance, 1e-6, "distance = 3 × 2.28515625");
		Assert.floatEquals(9.140625, out.blurX, 1e-6, "blurX = 4 × 2.28515625");
		Assert.floatEquals(11.42578125, out.blurY, 1e-6, "blurY = 5 × 2.28515625");
		Assert.floatEquals(30, out.angle, 1e-9, "angle 不动");
		Assert.floatEquals(2, out.strength, 1e-9, "strength 不动");
		Assert.equals(1, out.quality, "quality 不动");
		Assert.equals(0xFFFFFF, out.highlightColor, "highlightColor 不动");
		Assert.floatEquals(0.8, out.highlightAlpha, 1e-9, "highlightAlpha 不动");
		Assert.equals(0, out.shadowColor, "shadowColor 不动");
		Assert.floatEquals(0.8, out.shadowAlpha, 1e-9, "shadowAlpha 不动");
		Assert.isFalse(out.knockout, "knockout 不动");
		// 强类型比式进 isTrue，不进 Assert.equals 的 Dynamic 形参：openfl
		// 9.5.2 BitmapFilterType 是 enum abstract over Null<Int>（运行时
		// 值是 Int 1），而 BevelFilter.type 是 String（"inner"，类头
		// get_type():String）；装箱后 @:to String 转换丢失，eval 实测
		// 1 == "inner" 严格不等（review-tests round 1 驳回点 + 容器内
		// eval 复现）——同一行强类型 == 由编译器在比较点插入 String
		// 转换，实测为 true
		Assert.isTrue(BitmapFilterType.INNER == out.type, "type 不动");
	}

	// —— 无像素量纲参数的类型原实例透传（裁决登记，stub 类头缩放表）——

	// ColorMatrixFilter 无像素参数是事实；Convolution/DisplacementMap/
	// Shader 未在翻译代码出现、参数语义未逐个考证，保守透传（k>1 也透传，
	// 连 clone 都不做——透传语义即「本型不在补偿面」）
	public function test_unscaled_types_pass_through_same_instance() {
		var cm:BitmapFilter = new ColorMatrixFilter([1, 0, 0, 0, -5, 0, 1, 0, 0, -5, 0, 0, 1, 0, -5, 0, 0, 0, 1, 0]);
		var cv:BitmapFilter = new ConvolutionFilter(3, 3, [0, 1, 0, 1, 1, 1, 0, 1, 0], 1, 0, true, false, 0xFF0000, 0.5);
		var dm:BitmapFilter = new DisplacementMapFilter(null, null, 1, 2, 10, 10);
		var sh:BitmapFilter = new ShaderFilter(null);
		for (f in [cm, cv, dm, sh]) {
			var out = CacheHiRes.scaleFilter(f, K);
			Assert.isTrue(out == f, Type.getClassName(Type.getClass(f)) + "：k>1 也原实例透传");
		}
	}

	// —— k<=1 恒等闸（与密度门同闸：连克隆都不做，零变更——issue 验收行
	// 「倍率为 1 的 html5 和桌面逐像素不变」在滤镜面的落点）——

	public function test_filter_identity_at_or_below_1() {
		var glow:BitmapFilter = new GlowFilter(16777215, 1, 3, 3, 7);
		var shadow:BitmapFilter = new DropShadowFilter(5, 45, 0, 0.6, 5, 5);
		for (k in [1.0, 0.9999, 0.5]) {
			Assert.isTrue(CacheHiRes.scaleFilter(glow, k) == glow, "GlowFilter k=" + k + " 原实例透传");
			Assert.isTrue(CacheHiRes.scaleFilter(shadow, k) == shadow, "DropShadowFilter k=" + k + " 原实例透传");
		}
		Assert.isTrue(CacheHiRes.scaleFilter(glow, Math.NaN) == glow, "NaN 原实例透传");
	}

	// —— 数组级 scaleFilters ——

	// 保序保长逐项映射（// issue #328 受影响面「所有弹窗」的 filters 数组
	// 形态）；混合数组里可缩放型缩放、透传型原样、null 元素原样透传
	//（防御面裁决登记）；输入数组与输入实例不被改写
	public function test_filters_array_maps_in_order() {
		var glow:BitmapFilter = new GlowFilter(16777215, 1, 3, 3, 7);
		var cm:BitmapFilter = new ColorMatrixFilter([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]);
		var shadow:BitmapFilter = new DropShadowFilter(5, 45, 0, 0.6, 5, 5);
		var input:Array<BitmapFilter> = [glow, cm, null, shadow];
		var out = CacheHiRes.scaleFilters(input, K);
		Assert.notNull(out);
		Assert.equals(4, out.length, "保长");
		Assert.isTrue(Std.isOfType(out[0], GlowFilter), "位 0 保持 GlowFilter");
		Assert.floatEquals(6.85546875, cast(out[0], GlowFilter).blurX, 1e-6, "位 0 blurX 已缩放");
		Assert.isTrue(out[1] == cm, "位 1 ColorMatrix 原实例透传");
		Assert.isNull(out[2], "位 2 null 元素原样透传");
		Assert.floatEquals(11.42578125, cast(out[3], DropShadowFilter).blurX, 1e-6, "位 3 blurX 已缩放");
		// 输入数组逐位原样（数组本身与元素实例都不改写）
		Assert.isTrue(input[0] == glow && input[1] == cm && input[2] == null && input[3] == shadow, "输入数组未被改写");
		Assert.floatEquals(3, cast(glow, GlowFilter).blurX, 1e-9, "输入 glow 实例未被改写");
		Assert.floatEquals(5, cast(shadow, DropShadowFilter).blurX, 1e-9, "输入 shadow 实例未被改写");
	}

	// null 入 null 出（openfl 用 null 数组表示无滤镜，filters 读写契约；
	// DisplayObject.hx:2054 的 `__filters == null` 判式同口径）
	public function test_filters_null_in_null_out() {
		Assert.isNull(CacheHiRes.scaleFilters(null, K), "null 数组 k>1 也是 null 出");
		Assert.isNull(CacheHiRes.scaleFilters(null, 1.0), "null 数组 k=1 null 出");
	}

	// k<=1 返回原数组引用——恒等即零变更（连新数组都不建，与逐像素不变
	// 同义的零干预形态）
	public function test_filters_identity_returns_same_array_reference() {
		var glow:BitmapFilter = new GlowFilter(16777215, 1, 3, 3, 7);
		var input:Array<BitmapFilter> = [glow];
		for (k in [1.0, 0.5, Math.NaN]) {
			Assert.isTrue(CacheHiRes.scaleFilters(input, k) == input, "k=" + k + " 返回原数组引用");
		}
	}
}
