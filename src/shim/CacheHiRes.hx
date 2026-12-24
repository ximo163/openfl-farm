package shim;

import openfl.filters.BitmapFilter;

/**
 * 位图缓存的高清化补偿（issue #328 的纯逻辑面；write-tests 阶段立契约，
 * implement 原地填实）。
 *
 * 为什么在 shim/：这不是翻译内容，是 openfl 与 Flash 的引擎行为差——
 * Flash 的位图缓存按屏幕实际分辨率生成；openfl 9.5.2 的缓存位图按对象
 * 逻辑尺寸 × `__pixelRatio`（取自 window.scale，真机上为 1）生成，
 * 舞台的整体放大在 `renderer.__worldTransform` 里、不进缓存位图尺寸
 * （openfl 9.5.2 src/openfl/display/DisplayObjectRenderer.hx
 * __updateCacheBitmap：filterWidth = ceil((rect.width + 1) * pixelRatio)，
 * rect 由 __getFilterBounds(rect, __cacheBitmapMatrix) 量自对象本地坐标；
 * __pixelRatio 赋值点 src/openfl/display/Stage.hx:1413
 * `= window.scale`——渲染器走舞台路径；draw 离屏路径同口径见
 * BitmapData.hx:967 `= Lib.current.stage.window.scale`）。真机 1024
 * 逻辑宽放大到 2340 物理像素（k ≈ 2.285，
 * PlayerBox.rasterScale() 同公式），凡走缓存路径的对象先按 1 倍画成小图
 * 再被舞台拉大 k 倍——真机「朦胧感」的根因（issue #328 所有者 2026-12-23
 * 真机反馈，PC 原版对比清晰）。受影响面：所有弹窗（PopUpLayer.addPopUp
 * 给每窗挂 DropShadowFilter——get_cacheAsBitmap 对带滤镜对象恒 true，
 * openfl 9.5.2 DisplayObject.hx:2054-2057）、农场背景
 * （legacy/decompiled/main3_v_221/scripts/module/mainScene/background/
 * BackgroundScreen.as:54 `this.cacheAsBitmap = true`）、作物/地块/道具
 * 图标与带描边的文字。issue 硬约束：只在 src/shim/ 解决，不逐个改翻译类，
 * 不改 haxelib 里的引擎。
 *
 * 本类只装**两个候选方案共享的纯逻辑**（单测受测面，契约由
 * test/shim/CacheHiResTest.hx 钉死）：
 *
 * 1. 密度门 densityFor/shouldIntercept——按舞台倍率 k 决定缓存位图该
 *    按几倍密度生成、以及 shim 该不该介入：
 *    - k > 1（真机放大）：density = k，介入——1x 缓存放大到屏幕必然欠
 *      采样发糊，这正是本单要修的；
 *    - k == 1（html5 与桌面 860 固定窗口）：density = 1，**不介入**——
 *      issue 验收硬行「倍率为 1 的 html5 和桌面逐像素不变」，零干预是
 *      唯一满足「逐像素不变」的形态（连 cacheAsBitmapMatrix/滤镜替换的
 *      恒等写都不做，写入本身即行为差）；
 *    - k < 1（宽于 860 的桌面窗口缩进信箱）：density = 1，不介入——1x
 *      缓存缩小上屏是**过采样**（更锐），按 k 降密度反而制造新发糊，
 *      本单不修不存在的问题；
 *    - k 为 NaN（窗口读数缺失的防御面，PlayerBox.rasterScale 读不到窗口
 *      时本已回 1，NaN 不该到达；裁决登记的保守语义）：density = 1，
 *      不介入——宁可不修也不引入未验证的放大。
 *
 * 2. 滤镜参数缩放 scaleFilter/scaleFilters——缓存位图按 k 倍密度生成
 *    后，位图里 1 像素 = 1/k 逻辑像素，而滤镜的模糊半径与偏移**以像素
 *    计**（issue 原文「滤镜的模糊半径和偏移以像素计，放大后要乘 k，
 *    否则阴影和描边会变细」）：不乘 k 时 k 密度位图里的阴影/描边视觉
 *    粗细变细为原来的 1/k。缩放表（哪些参数乘 k、哪些不动）：
 *    - GlowFilter：blurX/blurY ×k；color/alpha/strength/quality/inner/
 *      knockout 不动（strength 是强度乘数、quality 是迭代档、alpha 是
 *      不透明度——都不是像素量纲）；
 *    - DropShadowFilter：distance/blurX/blurY ×k（distance 即偏移量，
 *      angle 是方向角——distance 乘 k 而 angle 不动，偏移矢量方向不变、
 *      长度同比放大）；color/alpha/strength/quality/inner/knockout/
 *      hideObject 不动；
 *    - BlurFilter：blurX/blurY ×k；quality 不动（裁决登记——翻译代码
 *      未用此型，2026-12-24 全仓普查 src/ 零构造点；同为像素量纲参数
 *      按同一规则缩放是「像素参数乘 k」原则的直接推论，不是行为发明）；
 *    - BevelFilter：distance/blurX/blurY ×k；angle/strength/quality/
 *      highlightColor/highlightAlpha/shadowColor/shadowAlpha/knockout/
 *      type 不动（裁决登记，同 BlurFilter 的普查依据）；
 *    - ColorMatrixFilter/ConvolutionFilter/DisplacementMapFilter/
 *      ShaderFilter 及其余一切类型：原实例透传不动（裁决登记——
 *      ColorMatrix 无像素参数是事实；Convolution/DisplacementMap/
 *      Shader 未在翻译代码出现，其参数语义未逐个考证，保守不动优于
 *      猜错；将来若有模块用到，扩表须先考证该型参数的像素量纲）。
 *    语义细则：
 *    - 返回**新实例**（clone 语义），输入实例绝不改写——滤镜对象的
 *      clone() 在 openfl 9.5.2 逐型实现（DropShadowFilter.hx:254 等），
 *      eval 实测可构造可克隆；
 *    - k <= 1（含 NaN）时原实例透传——与密度门同闸，连克隆都不做；
 *    - scaleFilters 对数组逐项映射、保序保长；数组本身不被改写；k <= 1
 *      时返回原数组引用（恒等即零变更）；null 入 null 出（openfl 用
 *      null 数组表示「无滤镜」，filters 读写契约）；数组内 null 元素
 *      原样透传（防御面，裁决登记）。
 *
 * —— 明确不进本契约的面（implement 自决 + issue 验收归渲染探针/真机）——
 * - 方案选型：issue 列了两个候选（cacheAsBitmapMatrix 按 k 倍缩放 /
 *   渲染器 __pixelRatio 设为 k）并要求「先在真机或等比放大的环境确认
 *   机制再选」；offsetX/offsetY 错位坑（cacheAsBitmapMatrix 分支引擎把
 *   k 空间的偏移直接加在逻辑位上）与裁剪区/CairoTextField 的验证义务
 *   都是 implement 的探针面。本契约只钉两案共享的密度门与滤镜缩放表，
 *   不替 implement 预选；
 * - 对象级接线：哪些对象介入（get_cacheAsBitmap 对带滤镜对象恒 true，
 *   DisplayObject.hx:2054——枚举口径与引擎一致即可覆盖弹窗族）、写入
 *   是持久还是逐帧事务、重复施加的幂等手段、install 接线与目标闸
 *   （html5 恒 1 不介入是密度门的直接推论）；
 * - 渲染验收：issue 验收第 1 条「舞台倍率约 2.285 时带滤镜容器与
 *   cacheAsBitmap 容器里文字/矢量边缘的清晰度量化判据」属渲染面——
 *   eval 单测无渲染通道（单测纪律不碰显示树渲染），按 #107/#323 先例
 *   归 implement 的 tools/ 探针 + CI/真机；
 * - 显存/帧率估算（issue 验收第 4 条，k² ≈ 5.2 倍缓存面积）归 PR 说明。
 */
class CacheHiRes {
	/**
	 * 缓存位图的目标密度倍数：k > 1 → k；k <= 1 或 NaN → 1.0。
	 * k = 舞台倍率（1 设备像素 ÷ 1 逻辑像素，PlayerBox.rasterScale()
	 * 同口径；html5/桌面 860 固定窗恒 1，真机 2340 宽屏 ≈ 2.28515625）。
	 * 语义与出处见类头「密度门」节。
	 */
	public static function densityFor(k:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}

	/**
	 * shim 是否该介入缓存路径：等价于 densityFor(k) != 1.0（k > 1 才介入；
	 * k == 1 逐像素不变是硬验收、k < 1 无糊可修、NaN 保守不介入——语义与
	 * 出处见类头「密度门」节）。
	 */
	public static function shouldIntercept(k:Float):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	/**
	 * 单个滤镜按密度倍率 k 缩放像素量纲参数（缩放表见类头「滤镜参数
	 * 缩放」节）。返回新实例、输入不改写；不在缩放表的类型与 k <= 1
	 * （含 NaN）时原实例透传。
	 */
	public static function scaleFilter(filter:BitmapFilter, k:Float):BitmapFilter {
		throw new openfl.errors.Error("not implemented");
	}

	/**
	 * 滤镜数组逐项映射 scaleFilter：保序保长、不改写输入数组；k <= 1
	 * （含 NaN）返回原数组引用；null 入 null 出；null 元素原样透传。
	 */
	public static function scaleFilters(filters:Null<Array<BitmapFilter>>, k:Float):Null<Array<BitmapFilter>> {
		throw new openfl.errors.Error("not implemented");
	}
}
