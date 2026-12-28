package shim;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.filters.BitmapFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
// 模块 import：把 TimelineFilters.hx 模块的子类型（enum TimelineFilter）
// 一并带进短名作用域（同包裸短名解析不到模块子类型，TimelineFiltersTest
// 同款）。**坑**：enum 构造器名 GlowFilter/DropShadowFilter 与 openfl 同名
// 滤镜类撞名——import 后裸短名 GlowFilter 解析到 enum 构造器（不是类），
// `Std.isOfType(f, GlowFilter)` 编译成对 enum 构造器的 instanceof、恒 false
// （2026-12-25 探针实锤：copy 与真身同输入一真一假才定位到）。本文件一切
// 类型判断/构造/cast 用全限定 openfl.filters.GlowFilter /
// openfl.filters.DropShadowFilter；enum 构造器只在 TimelineFilter.GlowFilter
// 全限定形态出现
import shim.TimelineFilters;

/**
 * 时间轴自带滤镜强度补偿的**实例级接线**（// issue #329 症状 1）。
 * 纯逻辑登记面在同包 TimelineFilters（census/decodeFilter——「该有哪些
 * 滤镜、在哪」的事实）；本类的扫描是它的时间轴对象级应用。方案选型与
 * 机制核实的完整链路在类头「implement 阶段补记」节，这里登记接线形态。
 *
 * —— implement 阶段补记（2026-12-25 容器内核实链）——
 *
 * **为什么介入 = 把强度折成迭代遍数（alpha 累乘）而不是改 strength 字段**：
 *
 * 1. 症状 1 的机制分两路实锤。时间轴发光滤镜挂在**文本框**上（ FarmInfoPlus
 *    的 healthText/growText/stepText 是 DefineEditText 转的 openfl
 *    TextField），文本框在 openfl 里不走 GPU 滤镜管线——
 *    DisplayObjectRenderer.__updateCacheBitmap 只对「对象本身渲染成位图
 *    再合成」的面做滤镜，文本框的字形是逐帧矢量/位图字形直绘进父级缓存；
 *    真机上文本滤镜落进软件路 Canvas/Cairo 的 __applyFilter ——lime 8.3.2
 *    ImageDataUtil.gaussianBlur（lime/_internal/graphics/ImageDataUtil.hx
 *    :644）的 strength 形参**从不传给 StackBlur.blur**（:661 调用点丢参，
 *    probe e 实锤 strength 1 与 10 输出逐字节相同）——时间轴强度 10 的
 *    白光被画成强度 1，在深色泥地上只剩一层弱晕（probe e：最亮晕像素
 *    亮度 152 vs 泥地 84），描边不成形。
 *
 * 2. 为什么不在扫描里把 strength 改写成「strength × 补偿系数」：软件路
 *    根不读 strength（丢参），改 strength 在软件路是零干预；GPU 路
 *    （容器滤镜）虽读 strength，但 BlurAlphaShader 里 strength 只在
 *    **最后一个模糊遍**生效（DropShadowFilter.__initShader :344
 *    `blurPass == (numBlurPasses - 1) ? __strength : 1.0`），放大 strength
 *    会让 alpha 早钳到 1、晕圈变成实心色块——不是 Flash 的「描边加粗」
 *    语义。Flash 的 strength 是「把模糊结果 alpha 乘 strength 再钳」的
 *    后处理，等效于同一滤镜叠几遍的 alpha 累乘（1-(1-a)^n ≈ 粗边）。
 *
 * 3. 折中画法（PR 登记）：扫描把 census 白光族的 GlowFilter 拆成
 *    **N 遍同一 GlowFilter（strength 保持原值）**叠进 filters 数组。
 *    软件路 StackBlur 对同一源多遍迭代 = alpha 多次累乘，晕圈增厚成
 *    描边；GPU 路多遍 = 多次模糊+合成，同为累乘。N 按 census 行的
 *    strength 折算：N = round(strength)（强度 10 → 10 遍、强度 5 → 5
 *    遍）——这不是精确复刻 Flash 的 strength 语义，是「让白光在深色
 *    底上重新立起来」的等效画法，issue 原文允许（「修复落在 src/shim/
 *    …可以用等效画法…画法在 PR 登记」）。
 *
 * 4. 为什么只碰 census 白光族、不碰代码路：差分证据（issue 正文）——
 *    同一真机上代码路 Style.getTextGlowFilter() 挂的「金币」白描边
 *    （GlowFilter(0xFFFFFF,1,3,3,**7**)，Style.as:223-230）正常。代码
 *    路滤镜**不在 census 表内**（test_census_disjoint_from_code_set_glow
 *    钉死），按 census 值签名匹配天然不碰它——「现有描边不变差」的
 *    机器面。其他 census 行（有色光晕、阴影）不在症状 1 的「白光 3/3/10
 *    文字族」内，本 shim 不介入（它们的渲染与代码路同形态，无证据表明
 *    带病）。
 *
 * —— #436/#438 增补（2026-12-28：GL 缓存路构建下展开必须停用）——
 *
 * #436 在 Project.xml 打开 android 的 openfl_force_gl_cacheasbitmap：
 * 带滤镜对象（含本类点 1 的文本框）的缓存位图统一改走 GPU 着色器路
 * （DisplayObjectRenderer.hx:275 的 CAIRO/CANVAS 降支被关掉）——**点 1
 * 「文本框不走 GPU 滤镜管线」的前提在该构建上不再成立**，滤镜
 * strength 在 BlurAlphaShader 真生效，点 3 的展开画法（按「软件路丢
 * strength」设计的等效）与真 strength 叠乘会把白边画粗——土地详情
 * 三行字（FarmInfoPlus 的 healthText/growText/stepText）的白描边过粗。
 * 修法（// issue #438）：install 按编译期开关转调 installGated——定义
 * 该 define 的构建**完全不启用**，**现在只有软件渲染的目标（html5
 * canvas / 桌面）才需要展开**；未定义的构建行为不变。android 侧不装后，
 * 「先于 CacheHiRes」的顺序契约只剩 k=1 零干预面（顺序两用例在
 * TimelineGlowRuntimeTest 守），机理与测试面见 installGated 行内注。
 *
 * **幂等与叠乘防线**（CacheHiResRuntime 同模式）：set_filters 逐项 clone
 * （DisplayObject.hx:2092-2117），实例同一性不可用——靠值签名对账。
 * 扫描每次重写滤镜时记录展开后签名进 recentSigs（有界 FIFO）；对象离树
 * 剪条目后原实例再入树，entryless 重扫凭签名命中记忆 = 该签名是展开
 * 产物，重建条目但不重写（重写即再叠 N 遍）。游戏每帧重写滤镜的对象
 * （ResearchWin.enterframe 呼吸 glow）不在 census 白光族、不被本扫描
 * 匹配，无交互。
 *
 * **挂钩点**：EXIT_FRAME（CacheHiResRuntime 同款裁决链——一切
 * ENTER_FRAME/tween 滤镜写入落定之后、同帧渲染之前；游戏侧 EXIT_FRAME
 * 用量普查为零）。文本滤镜由 AnimateTimeline.__updateDisplayObject 在
 * 帧推进时赋给 displayObject.filters——帧脚本在 __enterFrame（EXIT_FRAME
 * 之后）跑，时间轴滤镜写入可能落后扫描一帧；但 FarmInfoPlus 是单帧素材
 * （stop 在帧 1），滤镜在实例化即落定，扫描首帧即捕获，无落后问题。
 *
 * 实例化语义（CacheHiResRuntime/TouchInputRuntime 同模式）：install 用
 * 真 stage 造单例；测试用 eval 显示对象直接调静态面（scanObject/
 * expandSignatureOf），实例方法 tick 不依赖窗口/渲染器真实性。
 */
class TimelineGlowRuntime {
	/**
	 * 扫描注册表条目：sig = 上次写入引擎的滤镜值签名（展开后）；gen =
	 * 最近见到该对象的扫描代际，剪除用。
	 */
	public final entries:Map<DisplayObject, {sig:String, gen:Int}> = new Map();

	/**
	 * 展开记忆（有界 FIFO，容量 256）：scanObject 每次重写滤镜时记录
	 * 展开后签名。用途是**叠乘防线**——对象离树后注册表条目被剪除，
	 * 但它身上的引擎滤镜克隆保持已展开的值；若游戏复用原实例再入树，
	 * entryless 重扫单凭签名无法区分「时间轴新赋的未展开滤镜」与
	 * 「本 shim 早前展开过的滤镜」，无记忆会再叠 N 遍。命中记忆 =
	 * 该签名是展开产物，重建条目但不重写。
	 */
	public final recentSigs:Array<String> = [];

	/** recentSigs 容量上界（CacheHiResRuntime 同口径）。 */
	public static inline final RECENT_SIGS_CAP = 256;

	public final stage:Stage;

	/** 扫描代际计数：每 tick +1，entries 里 gen 落后的对象已离树，剪除。 */
	var generation:Int = 0;

	/** census 白光族的值签名集合（install 时从 TimelineFilters.census()
	 *  预计算，扫描时 O(1) 查）。键 = 单滤镜签名（见 filterSignatureOf）。 */
	final familySigs:Map<String, Bool> = new Map();

	public function new(stage:Stage) {
		this.stage = stage;
		// 预计算白光族签名：census 里 filters 恰一枚且为白光 3/3/10 的行
		var glow = TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false);
		for (row in TimelineFilters.census()) {
			if (row.filters.length == 1 && Type.enumEq(glow, row.filters[0])) {
				familySigs.set(glowSignature(16777215, 1, 3, 3, 10, 1, false, false), true);
			}
		}
	}

	/**
	 * 单例闩（install/installGated 共用，进程级静态）。
	 */
	static var installed:Bool = false;

	/**
	 * 单例接线（Main.hx 构造链调用点）。幂等：重复调用不叠监听。
	 * 编译期目标闸（// issue #438）：定义 openfl_force_gl_cacheasbitmap
	 * 的构建（android——#436 用它令缓存位图统一走 GPU 着色器路，滤镜
	 * strength 真生效，白光再展开 N 遍会与之叠乘、白边过粗，链路见类头
	 * 「#436/#438 增补」节）里完全不启用；未定义的构建（html5 canvas /
	 * 桌面 / eval）照常启用，行为不变。#if 体内分支的开关值在 eval 编译
	 * 期不可观测——接线与幂等在 installGated（开关读值显式化为参数，
	 * #321 TouchInput → TouchInputRuntime 提线同教训），本函数只按
	 * 编译期开关转调。
	 */
	public static function install(stage:Stage):Void {
#if openfl_force_gl_cacheasbitmap
		installGated(stage, true);
#else
		installGated(stage, false);
#end
	}

	/**
	 * install 的受测本体（// issue #438 把 #436 引入的编译期闸提成参数）：
	 * forceGlCacheAsBitmap = true（GPU 滤镜路构建）→ 完全不启用——无
	 * EXIT_FRAME 监听、无首帧 tick 展开、installed 闩不落（语义 =
	 * 从未启用，不是「启用过又停」）；false（软件渲染路构建）→ 与 install
	 * 的 #329 既有语义逐字相同。接线面的机器契约见
	 * test/shim/TimelineGlowGpuGateTest（闸开三无 / 闸关全装 / 幂等 /
	 * install 转调极性 / install 函数体的 define 源文本契约）。
	 */
	public static function installGated(stage:Stage, forceGlCacheAsBitmap:Bool):Void {
		if (forceGlCacheAsBitmap) return;
		if (installed || stage == null) return;
		installed = true;
		var runtime = new TimelineGlowRuntime(stage);
		// EXIT_FRAME：一切 ENTER_FRAME/tween 滤镜写入落定之后、同帧渲染
		// 之前（挂钩点裁决链见类头；CacheHiResRuntime.hx:91 同相位先例）。
		// priority -999 比 CacheHiRes 的 -1000 先派——顺序是**正确性契约**
		// 不是优化：族签名按 census 原值（blur 3）匹配，而 CacheHiRes 在
		// android（k>1）把 blur 缩放 ×k。若 CacheHiRes 先跑，扫描看到的
		// 是 blur 3k、签名永不命中，症状 1 的修复在真机上整链死掉
		// （2026-12-25 OrderSim 模拟实锤：现状序 count 恒 1；html5 k=1 时
		// CacheHiRes 恒等零干预、顺序不可见——容器内探针全绿照藏此雷）。
		// 本 shim 先跑则展开（遍数乘）与缩放（参数乘）正确复合：展开 10 枚
		// blur 3 → CacheHiRes 各缩成 blur 3k，帧 2 双侧幂等
		//（android 上本闸自 #438 起不启用——两侧同时活跃的目标只剩 k=1
		// 的 html5/桌面零干预面，此序契约的机器面由 TimelineGlowRuntimeTest
		// 的顺序两用例在守。）
		stage.addEventListener(Event.EXIT_FRAME, function(_) {
			runtime.tick();
		}, false, -999);
		runtime.tick(); // 首帧前先把已有白光族滤镜展开落位
	}

	/**
	 * 每帧：全树扫描白光族滤镜。无族对象时扫描恒等早退，整帧零行为差。
	 */
	public function tick():Void {
		generation++;
		scanObject(stage, entries, generation, recentSigs, familySigs);
		// 剪除本代未见（已离树）的对象——详情浮层生命周期内注册表不泄漏
		var stale:Array<DisplayObject> = null;
		for (obj in entries.keys()) {
			if (entries.get(obj).gen != generation) {
				if (stale == null) stale = [];
				stale.push(obj);
			}
		}
		if (stale != null) {
			for (obj in stale) entries.remove(obj);
		}
	}

	/**
	 * 显示树递归扫描：凡挂 census 白光族单滤镜的对象，把该滤镜展开成
	 * N 遍（N = round(strength)）重写回 filters。幂性靠值签名对账。
	 * 返回是否发生写入，供测试观察。无族滤镜的对象零干预早退。
	 */
	public static function scanObject(obj:DisplayObject, entries:Map<DisplayObject, {sig:String, gen:Int}>, generation:Int,
			?recentSigs:Array<String>, ?familySigs:Map<String, Bool>):Bool {
		var wrote = false;
		if (obj != null) {
			var filters = @:privateAccess obj.__filters;
			if (filters != null && familySigs != null && hasFamilyGlow(filters, familySigs)) {
				var sig = signatureOf(filters);
				var entry = entries.get(obj);
				if (entry == null && recentSigs != null && recentSigs.indexOf(sig) >= 0) {
					// 叠乘防线：签名命中展开记忆 = 对象身上是早前展开过的
					// 克隆——重建条目恢复对账，绝不重写
					entries.set(obj, {sig: sig, gen: generation});
				}
				else if (entry == null || entry.sig != sig) {
					var expanded = expandFilters(filters, familySigs);
					obj.filters = expanded;
					var expandedSig = signatureOf(expanded);
					entries.set(obj, {sig: expandedSig, gen: generation});
					if (recentSigs != null) {
						if (recentSigs.indexOf(expandedSig) < 0) {
							recentSigs.push(expandedSig);
							if (recentSigs.length > RECENT_SIGS_CAP) recentSigs.shift();
						}
					}
					wrote = true;
				}
				else {
					entry.gen = generation;
				}
			}
			if (Std.isOfType(obj, DisplayObjectContainer)) {
				var children = @:privateAccess cast(obj, DisplayObjectContainer).__children;
				if (children != null) {
					for (i in 0...children.length) {
						if (scanObject(children[i], entries, generation, recentSigs, familySigs)) wrote = true;
					}
				}
			}
		}
		return wrote;
	}

	/** 数组里是否有 census 白光族滤镜（单枚白光 3/3/10）。 */
	public static function hasFamilyGlow(filters:Array<BitmapFilter>, familySigs:Map<String, Bool>):Bool {
		for (f in filters) {
			if (Std.isOfType(f, openfl.filters.GlowFilter)) {
				var g = cast(f, openfl.filters.GlowFilter);
				if (familySigs.exists(glowSignature(g.color, g.alpha, g.blurX, g.blurY, g.strength, g.quality, g.inner, g.knockout))) {
					return true;
				}
			}
		}
		return false;
	}

	/**
	 * 把数组里的 census 白光族滤镜展开成 N 遍（N = round(strength)，
	 * 下限 1）叠放，其余滤镜原样透传。保序——族滤镜在原位展开为多枚
	 * 连续相同实例，非族滤镜位置不动。返回新数组，输入不改写。
	 */
	public static function expandFilters(filters:Array<BitmapFilter>, familySigs:Map<String, Bool>):Array<BitmapFilter> {
		var out = new Array<BitmapFilter>();
		for (f in filters) {
			if (Std.isOfType(f, openfl.filters.GlowFilter)) {
				var g = cast(f, openfl.filters.GlowFilter);
				if (familySigs.exists(glowSignature(g.color, g.alpha, g.blurX, g.blurY, g.strength, g.quality, g.inner, g.knockout))) {
					var n = Math.round(g.strength);
					if (n < 1) n = 1;
					for (i in 0...n) {
						out.push(new openfl.filters.GlowFilter(g.color, g.alpha, g.blurX, g.blurY, g.strength, g.quality, g.inner, g.knockout));
					}
					continue;
				}
			}
			out.push(f);
		}
		return out;
	}

	/** 单枚 GlowFilter 的值签名（族匹配键）：全参数串接，浮点经
	 *  Std.string 序列化——同一数据源（census 表值 / 引擎克隆读回值）
	 *  算出的签名逐位相同。 */
	public static function glowSignature(color:Int, alpha:Float, blurX:Float, blurY:Float, strength:Float, quality:Int, inner:Bool,
			knockout:Bool):String {
		return "glow|" + color + "|" + alpha + "|" + blurX + "|" + blurY + "|" + strength + "|" + quality + "|" + inner + "|" + knockout;
	}

	/**
	 * 滤镜数组的值签名：逐项「类名|关键参数值」串接。用于展开前后对账——
	 * 展开是「1 枚 → N 枚相同实例」，签名长度变化即展开证据；同一条
	 * 展开链算出的值逐位相同，签名稳定。null 元素记 "null"。
	 */
	public static function signatureOf(filters:Array<BitmapFilter>):String {
		var buf = new StringBuf();
		for (f in filters) {
			if (f == null) {
				buf.add("null;");
			}
			else if (Std.isOfType(f, openfl.filters.GlowFilter)) {
				var g = cast(f, openfl.filters.GlowFilter);
				buf.add(glowSignature(g.color, g.alpha, g.blurX, g.blurY, g.strength, g.quality, g.inner, g.knockout) + ";");
			}
			else if (Std.isOfType(f, openfl.filters.DropShadowFilter)) {
				var d = cast(f, openfl.filters.DropShadowFilter);
				buf.add("shadow|" + d.distance + "|" + d.angle + "|" + d.color + "|" + d.alpha + "|" + d.blurX + "|" + d.blurY + ";");
			}
			else {
				buf.add(Type.getClassName(Type.getClass(f)) + ";");
			}
		}
		return buf.toString();
	}
}
