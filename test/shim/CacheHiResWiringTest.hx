package shim;

import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import utest.Assert;

/**
 * shim.CacheHiResRuntime 对象级接线的契约（// issue #328，implement 阶段
 * 新增——write-tests 阶段钉死的纯逻辑契约在 CacheHiResTest.hx，本文件补
 * 接线面）。被测行为出处：issue #328 验收第 2 条「弹窗、背景、作物图标的
 * 位置和大小不变，滤镜的视觉粗细与 1 倍时成比例」+ 根因节「只在
 * src/shim/ 解决，不逐个改翻译类」。
 *
 * 滤镜输入锚与 CacheHiResTest 同源：
 * new DropShadowFilter(5, 45, 0, 0.6, 5, 5)
 * // legacy/decompiled/main3_v_221/scripts/com/qzone/qui/styles/Style.as:164
 * （PopUpLayer.as:104 弹窗阴影）；K = 2340/1024 = 2.28515625
 *（// issue #328 原文；PlayerBox.rasterScale() 同公式）。
 */
class CacheHiResWiringTest {
	static final K:Float = 2.28515625;

	public function new() {}

	static function freshEntries():Map<DisplayObject, {sig:String, gen:Int}> {
		return new Map();
	}

	static function shadowSprite():Sprite {
		var s = new Sprite();
		s.filters = [new DropShadowFilter(5, 45, 0, 0.6, 5, 5)];
		return s;
	}

	// —— 基本缩放：树上对象的滤镜像素参数按 k 重写 ——

	// issue 验收第 2 条「滤镜的视觉粗细与 1 倍时成比例」的接线落点：
	// 扫描后引擎 __filters 里的 blur/distance 已是基值 × k；颜色/角度等
	// 非像素参数不动（缩放表归 CacheHiResTest，这里只验接线接通）
	public function test_scan_scales_filters_on_tree() {
		var root = new Sprite();
		var child = shadowSprite();
		root.addChild(child);
		var entries = freshEntries();
		var wrote = CacheHiResRuntime.scanObject(root, entries, K, 1);
		Assert.isTrue(wrote, "首扫应发生写入");
		var filters = @:privateAccess child.__filters;
		Assert.notNull(filters);
		var shadow = cast(filters[0], DropShadowFilter);
		Assert.floatEquals(11.42578125, shadow.blurX, 1e-6, "blurX = 5 × 2.28515625");
		Assert.floatEquals(11.42578125, shadow.distance, 1e-6, "distance = 5 × 2.28515625");
		Assert.floatEquals(45, shadow.angle, 1e-9, "angle 非像素量纲不动");
	}

	// 嵌套容器：孙件同扫（弹窗子树形态——PopUpLayer 下窗口套面板套文本）
	public function test_scan_reaches_nested_children() {
		var root = new Sprite();
		var mid = new Sprite();
		var leaf = shadowSprite();
		mid.addChild(leaf);
		root.addChild(mid);
		var entries = freshEntries();
		CacheHiResRuntime.scanObject(root, entries, K, 1);
		var shadow = cast(@:privateAccess leaf.__filters[0], DropShadowFilter);
		Assert.floatEquals(11.42578125, shadow.blurX, 1e-6, "孙件滤镜已缩放");
	}

	// —— 幂性（接线最核心的回归面）：重复扫描不叠乘 ——

	// 签名对账机制：引擎 set_filters 逐项 clone（openfl 9.5.2
	// DisplayObject.hx:2092-2117），实例同一性不可用；值签名不变 =
	// 上次写入未被覆盖 → 跳过。若幂性失效，每帧叠乘 k，24fps 下阴影
	// 几帧内糊满全屏——此断言是接线的第一道保险
	public function test_rescan_is_idempotent_no_double_scaling() {
		var root = new Sprite();
		var child = shadowSprite();
		root.addChild(child);
		var entries = freshEntries();
		Assert.isTrue(CacheHiResRuntime.scanObject(root, entries, K, 1), "首扫写入");
		Assert.isFalse(CacheHiResRuntime.scanObject(root, entries, K, 2), "次扫跳过（无写入）");
		var shadow = cast(@:privateAccess child.__filters[0], DropShadowFilter);
		Assert.floatEquals(11.42578125, shadow.blurX, 1e-6, "blurX 仍是 5×k，未叠乘成 5×k²");
	}

	// 游戏重写滤镜（换肤/重建窗形态）后按新基值重缩放，不是叠乘旧缩放值：
	// 重写 3px blur 的 glow → 扫描后应是 3K，不是 3K×K 也不是残留 5K
	public function test_game_rewrite_rescales_from_new_base() {
		var root = new Sprite();
		var child = shadowSprite();
		root.addChild(child);
		var entries = freshEntries();
		CacheHiResRuntime.scanObject(root, entries, K, 1);
		child.filters = [new GlowFilter(16777215, 1, 3, 3, 7)];
		Assert.isTrue(CacheHiResRuntime.scanObject(root, entries, K, 2), "游戏重写后扫描应再次写入");
		var glow = cast(@:privateAccess child.__filters[0], GlowFilter);
		Assert.floatEquals(6.85546875, glow.blurX, 1e-6, "新基值 3 × k = 6.85546875");
		Assert.isFalse(CacheHiResRuntime.scanObject(root, entries, K, 3), "重写后再次扫描恢复幂等");
	}

	// —— 零干预面 ——

	// k=1（html5/桌面 860 窗）整链零干预：不写 filters、不进注册表——
	// issue 验收行「倍率为 1 的 html5 和桌面逐像素不变」的接线落点
	public function test_k1_is_complete_noop() {
		var root = new Sprite();
		var child = shadowSprite();
		root.addChild(child);
		var before = @:privateAccess child.__filters;
		var entries = freshEntries();
		var wrote = CacheHiResRuntime.scanObject(root, entries, 1.0, 1);
		Assert.isFalse(wrote, "k=1 不写");
		Assert.isTrue(@:privateAccess child.__filters == before, "k=1 引擎滤镜数组引用不变（连克隆重写都不发生）");
		Assert.isFalse(entries.keys().hasNext(), "k=1 注册表保持空");
	}

	// 只有透传型滤镜（ColorMatrix 无像素参数）的对象整体跳过：
	// 缩放表外类型零干预（CacheHiResTest 透传契约的对象级对应）
	public function test_passthrough_only_object_untouched() {
		var root = new Sprite();
		var child = new Sprite();
		child.filters = [new ColorMatrixFilter([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0])];
		root.addChild(child);
		var entries = freshEntries();
		var wrote = CacheHiResRuntime.scanObject(root, entries, K, 1);
		Assert.isFalse(wrote, "纯透传滤镜对象不写");
		Assert.isFalse(entries.keys().hasNext(), "不进注册表");
	}

	// —— 剪除后再入树：重复利用的窗体不得被叠乘（implement 阶段补的
	//    回归面——剪除丢条目但对象身上的滤镜克隆保持已缩放值，entryless
	//    重扫若无缩放记忆会再乘一次 k）——

	// 窗体复用形态：对象离树（注册表条目被剪）后原实例再入树——滤镜值
	// 必须保持 5K 不变成 5K²。qui 窗体族有「实例留存再add」的用法面，
	// 一旦叠乘，重开的窗阴影厚度错一倍
	public function test_detach_reattach_does_not_double_scale() {
		var stage = shim.CacheHiResWiringTestStageShell.make();
		var child = shadowSprite();
		@:privateAccess stage.__children.push(child);
		var runtime = new CacheHiResRuntime(stage, K);
		runtime.tick();
		var shadow = cast(@:privateAccess child.__filters[0], DropShadowFilter);
		Assert.floatEquals(11.42578125, shadow.blurX, 1e-6, "首帧后 blurX = 5×k");
		// 离树 → 下一帧剪除条目
		@:privateAccess stage.__children.remove(child);
		runtime.tick();
		Assert.isFalse(runtime.entries.keys().hasNext(), "离树后条目已剪除");
		// 原实例再入树（滤镜克隆仍是缩放后的值）→ 不得叠乘
		@:privateAccess stage.__children.push(child);
		runtime.tick();
		var shadow2 = cast(@:privateAccess child.__filters[0], DropShadowFilter);
		Assert.floatEquals(11.42578125, shadow2.blurX, 1e-6, "再入树后 blurX 仍是 5×k，未叠乘成 5×k²");
	}

	// —— 渲染器密度写入：k 介入时 __pixelRatio 改写 + 裁剪 flag 翻转，
	//    k=1 两个写入都不发生（验收「逐像素不变」的渲染器层落点）——

	// issue 根因节「只在 src/shim/ 解决」的杠杆就是这两个写入：缓存密度
	// 杠杆（DisplayObjectRenderer.hx:378/:387-388）+ 裁剪区除法闸化解
	//（CacheHiRes 类头裁决 2）。eval 无真渲染器——createEmptyInstance
	// 壳注入验证写入语义（CacheHiResWiringTestStageShell 同款垫子手法）
	public function test_density_write_reaches_renderer_and_context() {
		var stage = shim.CacheHiResWiringTestStageShell.make();
		var renderer = Type.createEmptyInstance(openfl.display.CanvasRenderer);
		Reflect.setField(stage, "__renderer", renderer);
		var context = Type.createEmptyInstance(openfl.display3D.Context3D);
		Reflect.setField(stage, "context3D", context);
		CacheHiResRuntime.applyRendererDensity(stage, K);
		Assert.floatEquals(K, @:privateAccess renderer.__pixelRatio, 1e-9, "k 介入时渲染器密度改写为 k");
		Assert.isFalse(@:privateAccess context.__backBufferWantsBestResolution, "k 介入时裁剪区除法闸置 false");
	}

	// k=1（html5/桌面）两个写入都不发生：渲染器密度保持引擎原值 1、
	// 裁剪 flag 保持引擎原值 true——「逐像素不变」验收的渲染器层对账
	public function test_density_k1_writes_nothing() {
		var stage = shim.CacheHiResWiringTestStageShell.make();
		var renderer = Type.createEmptyInstance(openfl.display.CanvasRenderer);
		Reflect.setField(renderer, "__pixelRatio", 1.0);
		Reflect.setField(stage, "__renderer", renderer);
		var context = Type.createEmptyInstance(openfl.display3D.Context3D);
		Reflect.setField(context, "__backBufferWantsBestResolution", true);
		Reflect.setField(stage, "context3D", context);
		CacheHiResRuntime.applyRendererDensity(stage, 1.0);
		Assert.floatEquals(1.0, @:privateAccess renderer.__pixelRatio, 1e-9, "k=1 渲染器密度原值不动");
		Assert.isTrue(@:privateAccess context.__backBufferWantsBestResolution, "k=1 裁剪 flag 原值不动");
	}

	// —— 注册表剪除：离树对象不留条目（窗口生命周期内不泄漏）——

	public function test_tick_prunes_detached_objects() {
		// eval 无真 Stage 渲染器：applyRendererDensity 对 null 渲染器/
		// context3D 早退（本测试顺带覆盖该防御支），扫描只看显示树
		var stage = shim.CacheHiResWiringTestStageShell.make();
		var child = shadowSprite();
		@:privateAccess stage.__children.push(child);
		var runtime = new CacheHiResRuntime(stage, K);
		runtime.tick();
		Assert.isTrue(runtime.entries.keys().hasNext(), "首帧后注册表有条目");
		@:privateAccess stage.__children.remove(child);
		runtime.tick();
		Assert.isFalse(runtime.entries.keys().hasNext(), "离树后下一帧剪除");
	}

	// 无滤镜对象（cacheAsBitmap 纯密度面，filters == null）不进注册表、
	// 扫描不炸——背景屏形态（BackgroundScreen.as:54 cacheAsBitmap=true
	// 无滤镜）
	public function test_filterless_objects_are_skipped() {
		var root = new Sprite();
		var plain = new Sprite();
		plain.cacheAsBitmap = true;
		root.addChild(plain);
		var entries = freshEntries();
		var wrote = CacheHiResRuntime.scanObject(root, entries, K, 1);
		Assert.isFalse(wrote, "无滤镜对象无写入");
		Assert.isFalse(entries.keys().hasNext(), "不进注册表");
	}
}

/**
 * eval 扫描测试的最小 Stage 壳：只要 __children 数组在，scanObject/tick
 * 就够走（渲染器 null 早退是本测试要覆盖的防御支，不是缺字段的妥协）。
 * 真 Stage 构造器要 lime 窗口（eval 建不出），createEmptyInstance +
 * 补两字段的垫子手法同 test/support/FakeStage.hx（#44 先例）。
 */
class CacheHiResWiringTestStageShell {
	public static function make():openfl.display.Stage {
		var stage = Type.createEmptyInstance(openfl.display.Stage);
		Reflect.setField(stage, "stage", stage);
		Reflect.setField(stage, "__children", new Array<DisplayObject>());
		return stage;
	}
}
