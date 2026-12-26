package shim;

import openfl.display.Sprite;
import openfl.filters.GlowFilter;
import shim.TimelineGlowRuntime;
import utest.Assert;

/**
 * shim.TimelineGlowRuntime（issue #329 症状 1：时间轴白光滤镜强度补偿的
 * 实例级接线）的纯逻辑契约。implement 阶段新增（test/ append-only——
 * write-tests 冻结面 TimelineFiltersTest 不碰，本文件只加不改造）。
 *
 * 被测是谁：expandFilters 的展开表（族滤镜 → N=round(strength) 遍、非族
 * 透传、保序）、hasFamilyGlow 的族识别（族内命中/族外不命中——含代码路
 * GlowFilter(…,7) 不相交）、scanObject 的幂性（重写一次后重扫不再写）
 * 与叠乘防线（recentSigs 记忆防 ×N²）。
 *
 * 出处：需求 // issue #329（症状 1「白描边变暗晕」+ 验收「现有描边不变
 * 差」）；族键值 = census 表白光 3/3/10（TimelineFiltersTest 钉死的 7
 * 成员族）；代码路不相交值 GlowFilter(16777215,1,3,3,7) = Style.as:
 * 223-230（src/com/qzone/qui/styles/Style.hx:161-167 同文）。eval 可造
 * openfl 显示对象（Sprite/GlowFilter 实例化不依赖窗口），扫描逻辑是纯
 * 显示树+filters 读写，eval 受测成立——渲染色彩验收归 tools/
 * Issue329Probe（eval 无渲染通道）。
 */
class TimelineGlowRuntimeTest {
	public function new() {}

	static function familySigs():Map<String, Bool> {
		var m = new Map<String, Bool>();
		m.set(TimelineGlowRuntime.glowSignature(16777215, 1, 3, 3, 10, 1, false, false), true);
		return m;
	}

	// —— expandFilters：族滤镜展开成 N=round(strength) 遍 ——

	// 族白光 strength 10 → 10 遍；每遍参数与原一致（克隆不等同引用——
	// openfl 滤镜 clone 语义）
	public function test_expand_family_glow_to_round_strength() {
		var src:Array<openfl.filters.BitmapFilter> = [new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)];
		var out = TimelineGlowRuntime.expandFilters(src, familySigs());
		Assert.equals(10, out.length, "strength 10 族滤镜展开成 10 遍");
		for (f in out) {
			Assert.isOfType(f, GlowFilter, "每遍都是 GlowFilter");
			var g = cast(f, GlowFilter);
			Assert.equals(16777215, g.color, "颜色保真");
			Assert.floatEquals(3, g.blurX, 1e-9, "blurX 保真");
			Assert.floatEquals(10, g.strength, 1e-9, "strength 保持原值（补偿靠遍数不是改 strength——类头裁决）");
		}
		// 输入数组不被改写
		Assert.equals(1, src.length, "输入数组不被改写");
	}

	// 非族滤镜（代码路 …,7 白光）透传不展开——「现有描边不变差」的机器面
	public function test_expand_passes_nonfamily_through() {
		var codePath = new GlowFilter(16777215, 1, 3, 3, 7, 1, false, false); // Style.getTextGlowFilter 元组
		var src:Array<openfl.filters.BitmapFilter> = [codePath];
		var out = TimelineGlowRuntime.expandFilters(src, familySigs());
		Assert.equals(1, out.length, "代码路滤镜不展开（不在 census 白光 3/3/10 族）");
		Assert.equals(7, cast(out[0], GlowFilter).strength, "strength 7 原样透传");
	}

	// 族+非族混合保序：族滤镜在原位展开、非族滤镜位置不动
	public function test_expand_preserves_order_mixed() {
		var shadow = new openfl.filters.DropShadowFilter(0, 45, 0, 1, 3, 3, 0.5);
		var src:Array<openfl.filters.BitmapFilter> = [
			shadow,
			new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)
		];
		var out = TimelineGlowRuntime.expandFilters(src, familySigs());
		// shadow 在前不动（1 枚），族白光展开 10 遍在后 → 共 11
		Assert.equals(11, out.length, "混合数组保序保长（1 阴影 + 10 白光）");
		Assert.isOfType(out[0], openfl.filters.DropShadowFilter, "首枚阴影原位不动");
		Assert.isOfType(out[1], GlowFilter, "族白光从原 index 起展开");
	}

	// strength 下限 1：strength < 1 的族滤镜也至少 1 遍（不消失）
	public function test_expand_minimum_one_pass() {
		// 构造一个 strength 0.4 的族签名（人为——验证 n<1 钳到 1 的防御面）
		var sigs = new Map<String, Bool>();
		sigs.set(TimelineGlowRuntime.glowSignature(16777215, 1, 3, 3, 0.4, 1, false, false), true);
		var src:Array<openfl.filters.BitmapFilter> = [new GlowFilter(16777215, 1, 3, 3, 0.4, 1, false, false)];
		var out = TimelineGlowRuntime.expandFilters(src, sigs);
		Assert.equals(1, out.length, "strength 0.4 钳到最少 1 遍（不消失）");
	}

	// —— hasFamilyGlow：族识别 ——

	public function test_hasFamilyGlow_hit_and_miss() {
		var sigs = familySigs();
		var familyArr:Array<openfl.filters.BitmapFilter> = [new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)];
		Assert.isTrue(TimelineGlowRuntime.hasFamilyGlow(familyArr, sigs), "族白光 3/3/10 命中");
		var codeArr:Array<openfl.filters.BitmapFilter> = [new GlowFilter(16777215, 1, 3, 3, 7, 1, false, false)];
		Assert.isFalse(TimelineGlowRuntime.hasFamilyGlow(codeArr, sigs), "代码路 strength 7 不命中（不相交）");
		var colorArr:Array<openfl.filters.BitmapFilter> = [new GlowFilter(13056, 1, 5, 5, 1, 1, false, false)]; // 等级绿光
		Assert.isFalse(TimelineGlowRuntime.hasFamilyGlow(colorArr, sigs), "非白光族不命中");
	}

	// —— scanObject：幂性 + 叠乘防线 ——

	// 首扫展开一次；同代际重扫签名对账跳过（不再写）；离树重入凭 recentSigs
	// 记忆不再展开（×N² 防线）
	public function test_scan_idempotent_and_antidouble() {
		var holder = new Sprite();
		holder.filters = [new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)];
		var scene = new Sprite();
		scene.addChild(holder);
		var sigs = familySigs();
		var entries = new Map();
		var recent:Array<String> = [];
		// 首扫：展开 1→10
		var w1 = TimelineGlowRuntime.scanObject(scene, entries, 1, recent, sigs);
		Assert.isTrue(w1, "首扫发生写入");
		Assert.equals(10, holder.filters.length, "首扫展开成 10 遍");
		// 重扫（新代际）：签名对账命中，不再写
		var w2 = TimelineGlowRuntime.scanObject(scene, entries, 2, recent, sigs);
		Assert.isFalse(w2, "重扫幂等跳过（不再写）");
		Assert.equals(10, holder.filters.length, "重扫不叠加");
		// 离树重入模拟：注册表剪空，凭 recentSigs 记忆不重新展开
		var entries2 = new Map();
		var w3 = TimelineGlowRuntime.scanObject(scene, entries2, 3, recent, sigs);
		Assert.isFalse(w3, "离树重入凭记忆不再展开（×N² 防线）");
		Assert.equals(10, holder.filters.length, "×N² 防线：仍是 10 遍");
	}

	// 无族滤镜的对象零干预
	public function test_scan_noop_without_family() {
		var holder = new Sprite();
		holder.filters = [new GlowFilter(16777215, 1, 3, 3, 7, 1, false, false)]; // 代码路
		var scene = new Sprite();
		scene.addChild(holder);
		var wrote = TimelineGlowRuntime.scanObject(scene, new Map(), 1, [], familySigs());
		Assert.isFalse(wrote, "代码路滤镜对象零干预");
		Assert.equals(1, holder.filters.length, "滤镜数组不动");
	}

	// —— 与 CacheHiRes 的帧序契约（// issue #329 implement 补记）——

	// android（k>1）下两 shim 同挂 EXIT_FRAME：本 shim priority -999 先于
	// CacheHiRes 的 -1000 派发。顺序是正确性契约——族签名按 census 原值
	// （blur 3）匹配，CacheHiRes 把 blur ×k 后签名永不命中，修复整链死掉
	// （OrderSim 模拟实锤 2026-12-25：反序 count 恒 1）。eval 无真 EXIT_FRAME
	// 派发链，本测试按「先展开后缩放」的等效调用序验证复合语义与幂性
	public function test_composes_with_cachehires_scaling_at_android_k() {
		var k = 2.28515625; // 真机实测 k 锚（2340/1024，cache-hires 页同值）
		var holder = new Sprite();
		holder.filters = [new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)];
		var scene = new Sprite();
		scene.addChild(holder);
		var entries = new Map();
		var recent:Array<String> = [];
		// 帧 1：先展开（本 shim 相位）后缩放（CacheHiRes 相位）的等效调用序
		TimelineGlowRuntime.scanObject(scene, entries, 1, recent, familySigs());
		Assert.equals(10, holder.filters.length, "帧 1 展开 10 遍（原值 blur 3 命中）");
		holder.filters = shim.CacheHiRes.scaleFilters(holder.filters, k);
		Assert.equals(10, holder.filters.length, "CacheHiRes 缩放保遍数（保序保长契约）");
		Assert.floatEquals(3 * k, cast(holder.filters[0], GlowFilter).blurX, 1e-6, "每遍 blur ×k");
		// 帧 2：缩放后的数组签名不命中族键——不重扫不重写（幂等，不叠乘）
		var wrote = TimelineGlowRuntime.scanObject(scene, entries, 2, recent, familySigs());
		Assert.isFalse(wrote, "帧 2 零写入（缩放后值不属族签名空间，扫描天然幂等）");
		Assert.equals(10, holder.filters.length, "帧 2 遍数稳定");
	}

	// 反序即死的反向证据：若 CacheHiRes 先跑（缩放 blur 3→3k），族签名
	// （blur 3 原值）永不命中——本测试钉死「为什么 priority 契约不能反」
	public function test_reverse_order_kills_expansion() {
		var k = 2.28515625;
		var holder = new Sprite();
		holder.filters = [new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)];
		var scene = new Sprite();
		scene.addChild(holder);
		// 反序：先缩放（blur 3 → 3k）
		holder.filters = shim.CacheHiRes.scaleFilters(holder.filters, k);
		// 后扫描：族键按原值 blur 3 匹配，缩放值 6.85546875 不命中
		var wrote = TimelineGlowRuntime.scanObject(scene, new Map(), 1, [], familySigs());
		Assert.isFalse(wrote, "反序下扫描不命中（修复死在 android 的反向证据）");
		Assert.equals(1, holder.filters.length, "反序下遍数恒 1——priority 契约存在的理由");
	}

	// —— glowSignature：族键稳定（同值同签、异值异签）——

	public function test_glowSignature_stable_and_discriminating() {
		var a = TimelineGlowRuntime.glowSignature(16777215, 1, 3, 3, 10, 1, false, false);
		var b = TimelineGlowRuntime.glowSignature(16777215, 1, 3, 3, 10, 1, false, false);
		Assert.equals(a, b, "同值同签");
		var c = TimelineGlowRuntime.glowSignature(16777215, 1, 3, 3, 7, 1, false, false);
		Assert.notEquals(a, c, "strength 10 vs 7 异签（代码路不相交的键面）");
	}
}
