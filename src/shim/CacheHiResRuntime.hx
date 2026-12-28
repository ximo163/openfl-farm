package shim;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;

/**
 * 位图缓存高清化的**实例级接线**（// issue #328）：帧循环挂钩、注册表
 * 状态机与渲染器密度写入。纯逻辑契约（密度门/滤镜缩放表）在同包
 * CacheHiRes——本类的扫描是它的对象级应用；类头「implement 阶段补记」
 * 节有方案选型与裁剪区 flag 裁决的完整核实链，这里只登记接线形态。
 *
 * 实例化语义（TouchInputRuntime 同模式）：install 用真 stage 造单例；
 * 测试用 eval 显示对象直接调静态面（scanObject/applyRendererDensity），
 * 实例方法 tick 不依赖窗口/渲染器真实性——density 应用对 null 渲染器
 * 早退，扫描只走显示树与 filters 读写（eval 可用）。
 *
 * 帧序论证（2026-12-24 改挂 EXIT_FRAME 的裁决链）：
 * openfl 的广播按 **dispatcher 注册序**逐个派发，priority 只在同一个
 * dispatcher 的监听列表内排序（EventDispatcher.__addListenerByPriority）
 * ——「挂 stage + 低优先级」不能排进游戏对象的 ENTER_FRAME 之后。游戏
 * 对象在 super() 构造链里注册帧监听，本 shim install 在其后，ENTER_FRAME
 * 挂钩的相对序随对象创建早晚不一——对**每帧重写滤镜**的对象（实存：
 * ResearchWin.enterframe 呼吸 glow，ResearchWin.as:534-547 每帧写
 * timeTxt.filters = 新 GlowFilter）若扫描跑在重写之前，缩放结果被同帧
 * 的未缩放重写覆盖，永久变细。EXIT_FRAME 是结构性正确的挂钩点：
 * Stage.hx:2433-2439 的帧序是 ENTER_FRAME → FRAME_CONSTRUCTED →
 * EXIT_FRAME 三广播同段连发、然后才 __enterFrame/__render——挂在
 * EXIT_FRAME 上，无论注册早晚，一切 ENTER_FRAME 处理器与 tween 写入
 * 都已在扫描之前落定，渲染在其后。游戏侧 EXIT_FRAME 用量 2026-12-24
 * 普查为零（DeviceFontLink 同相位挂钩是先例），无同相位排序问题。
 * 已知残差（登记）：时间轴帧脚本在 __enterFrame（EXIT_FRAME 之后）跑，
 * 若帧脚本写滤镜会落后一帧缩放——普查资产帧脚本无滤镜写（stop/play/
 * goto 为主），不出现。
 *
 * —— #437 增量（2026-12-27：读改写方与缩放值的互咬，基值面）——
 * TouchInputRuntime 辉光三写点是「读 filters → 增删一枚 → 整组写回」的
 * 读改写方，直接读 obj.filters 拿到缩放值（k>1 时 blur 已 ×k），写回后
 * 签名变化、本扫描把整组（含其余可缩放滤镜）再乘 k——每 10 帧一轮、
 * 指数叠乘（issue #437 根因表：blur 6 → 1952、缓存 ≈3.4GB，真机闪退）。
 * 化解三件（issue 修复要求 1/2/3）：
 * 1. bases 基值表 + baseFiltersFor/baseFiltersOf 取基值入口（读改写方
 *    经它读取——写回的整组因此恒是未缩放值，扫描按新基值重缩放一次
 *    即幂等）；
 * 2. recentSigs 行携带基值（RecentScaleSig）——离树剪条目后再入树的
 *    重建路径连基值一起恢复，读改写不退回缩放克隆当基值；
 * 3. 缩放后 blur 封顶 255（CacheHiRes.capBlur，openfl 值域上界的内存
 *    兜底——未来任何识别失配类缺陷不再涨到耗尽纹理内存）。
 * 读 filters/__filters 的**普查规则**（本类读回面三消费方核对归档见
 * cache-hires.md「读回面」节）：要基值走 baseFiltersFor；按值域兼容的
 * 双值匹配先例 PopUpShadowPadRuntime.isShadowedPopUpAtK；帧序先于本
 * 扫描的先例 TimelineGlowRuntime（顺序契约，timeline-filters.md）。
 */

/**
 * recentSigs 行：sig = 缩放产物签名；base = 产生它的未缩放基值数组
 * （条目重建时恢复 bases 用——没有它，重建条目后读改写方取基值会
 * 回退到缩放克隆、再一次把缩放值当新基值）。模块级（Haxe 不许
 * typedef 进类体）。
 */
typedef RecentScaleSig = {sig:String, base:Null<Array<BitmapFilter>>};

class CacheHiResRuntime {
	/**
	 * 扫描注册表条目：sig = 上次写入引擎的滤镜值签名（见 scanObject 幂性
	 * 论证）；gen = 最近见到该对象的扫描代际，剪除用。
	 */
	public final entries:Map<DisplayObject, {sig:String, gen:Int}> = new Map();

	/**
	 * 基值表（// issue #437 修复要求 2）：obj → 上次缩放写入时的**未缩放**
	 * 滤镜数组。读改写方（TouchInputRuntime 辉光三写点——「读 filters →
	 * 增删一枚 → 整组写回」形态）经 baseFiltersFor/baseFiltersOf 经此表取
	 * 基值：直接读 obj.filters 拿到的是缩放后的值（blur 13.71 而非 6），
	 * 写回后签名必变、本扫描把整组再乘一次 k——#437 的指数叠乘支点。
	 * 数组是引擎 set_filters 换 __filters 后被抛弃的旧克隆链， detached
	 * 后无人改写，持有安全。与 entries 同代剪除（tick 的 stale 遍历）、
	 * 离树再入树由 recentSigs 行携带的基值恢复（见下字段）。
	 */
	public final bases:Map<DisplayObject, Array<BitmapFilter>> = new Map();

	/**
	 * 缩放记忆（有界 FIFO，容量 256）：scanObject 每次写入滤镜时记录
	 * 缩放后签名（连基值数组一起——行形状见 RecentScaleSig）。用途是
	 * **叠乘防线**——对象离树后注册表条目被剪除，但它身上的引擎滤镜克隆
	 * 保持已缩放的值；若游戏复用原实例再入树（qui 窗体族有实例留存再
	 * add 的用法面），entryless 重扫单凭签名无法区分「游戏新写的未缩放
	 * 滤镜」与「本 shim 早前缩放过的滤镜」，无记忆会再乘一次 k（阴影糊
	 * 一倍）。命中记忆 = 该签名是缩放产物，重建条目（连带恢复基值）但
	 * 不重写。碰撞面（游戏恰好写出与本 shim 缩放结果逐位相同的滤镜值
	 * 被误判跳过）：缩放值是 5×2.28515625=11.42578125 一类的非简单
	 * 小数，游戏侧手写值无一命中（2026-12-24 普查 qui 滤镜构造点全为
	 * 整数参数），且后果仅是漏缩一次，可接受。容量口径：256 行 ×
	 * （签名串 + 基值数组及其滤镜克隆），单行基值数组个位数的克隆件，
	 * 量级与旧纯签名版（≈10KB）同阶。
	 */
	public final recentSigs:Array<RecentScaleSig> = [];

	/** recentSigs 容量上界：256 签名 × 约 40 字节 ≈ 10KB，弹窗规模的
	 *  复用循环（同一批窗反复开几小时）远在界内。 */
	public static inline final RECENT_SIGS_CAP = 256;

	public final stage:Stage;
	public final k:Float;

	/** 扫描代际计数：每 tick +1，entries 里 gen 落后的对象已离树，剪除。 */
	var generation:Int = 0;

	public function new(stage:Stage, k:Float) {
		this.stage = stage;
		this.k = k;
		// stage→实例注册（#437）：读改写方（TouchInputRuntime 辉光三写点）
		// 经 baseFiltersFor(m_stage, obj) 跨 shim 取基值——两 shim 的构造/
		// install 顺序不定（Main.hx 里 TouchInput 先装、测试里两序都有），
		// 构造注入不可行，按 stage 反查。生产单 stage 单实例；测试每 rig
		// 独立 stage，跨用例不串扰
		if (stage != null) {
			byStage.set(stage, this);
		}
	}

	/** stage→实例注册表（语义见构造注）。 */
	static var byStage:Map<Stage, CacheHiResRuntime> = new Map();

	/**
	 * **未缩放基值读取入口**（// issue #437 修复要求 2，读改写方专用）：
	 * 「读 filters → 增删一枚 → 整组写回」形态的代码必须经这里取读取面
	 * ——直接读 obj.filters 在 k>1 时拿到的是本 shim 缩放过的值，写回后
	 * 签名变化会让 scanObject 把整组再乘一次 k（#437 指数叠乘支点）。
	 * 该 stage 无实例（shim 未装/k=1 密度门恒零介入）时回 obj.filters
	 * 当前值——从未被缩放的对象身上它就是基值。
	 */
	public static function baseFiltersFor(stage:Stage, obj:DisplayObject):Null<Array<BitmapFilter>> {
		var runtime = stage == null ? null : byStage.get(stage);
		if (runtime == null) {
			return obj == null ? null : obj.filters;
		}
		return runtime.baseFiltersOf(obj);
	}

	/**
	 * baseFiltersFor 的实例面。三分支（#437）：
	 * - 无条目（本 shim 从未缩放该对象）→ obj.filters 当前值即基值；
	 * - 条目在、树上签名与条目签名一致（上次缩放写回未被覆盖）→ 条目的
	 *   基值数组（bases 表）；
	 * - 条目在、签名已变（游戏同帧重写了滤镜、扫描还没跑到——TouchInput
	 *   的复扫在 ENTER_FRAME、本扫描在 EXIT_FRAME，合成 ROLL_OVER 派给
	 *   ListItemRenderer 写悬停滤镜后同帧复扫就会撞上）→ obj.filters
	 *   当前值——游戏刚写的就是新基值，旧基值已作废。
	 * 返回数组是本 shim 的记录（或引擎即时拷贝），调用方 copy 后再改，
	 * 不得原地动。
	 */
	public function baseFiltersOf(obj:DisplayObject):Null<Array<BitmapFilter>> {
		if (obj == null) {
			return null;
		}
		var entry = entries.get(obj);
		if (entry == null) {
			return obj.filters;
		}
		var current = @:privateAccess obj.__filters;
		if (current == null || signatureOf(current) != entry.sig) {
			return obj.filters;
		}
		var base = bases.get(obj);
		return base != null ? base : obj.filters;
	}

	/**
	 * 单例接线（Main.hx 构造链调用点）。幂等：重复调用不叠监听。
	 * 不做编译期目标闸——k=1 零干预由密度门运行时保证（CacheHiRes 类头
	 * 「implement 阶段补记」末节）。
	 */
	static var installed:Bool = false;

	public static function install(stage:Stage):Void {
		if (installed || stage == null) return;
		installed = true;
		var runtime = new CacheHiResRuntime(stage, PlayerBox.rasterScale());
		// EXIT_FRAME：一切 ENTER_FRAME/tween 滤镜写入落定之后、同帧渲染
		// 之前（挂钩点裁决链见类头帧序论证；DeviceFontLink.hx:182 同相位先例）
		stage.addEventListener(Event.EXIT_FRAME, function(_) {
			runtime.tick();
		}, false, -1000);
		runtime.tick(); // 首帧前先把已有滤镜与渲染器密度落位
	}

	/**
	 * 每帧：重申渲染器密度与裁剪 flag（configureBackBuffer 每次 resize
	 * 重写 flag，见 CacheHiRes 类头裁决 2），再全树扫描滤镜。k=1 时密度
	 * 应用与扫描各自恒等早退，整帧零行为差。
	 */
	public function tick():Void {
		applyRendererDensity(stage, k);
		if (!CacheHiRes.shouldIntercept(k)) return;
		generation++;
		scanObject(stage, entries, k, generation, recentSigs, bases);
		// 剪除本代未见（已离树）的对象——窗口生命周期内注册表不泄漏；
		// 基值表与条目同剪（对象身上的值已交 recentSigs 行携带，再入树时
		// 由记忆行恢复，剪了不丢）
		var stale:Array<DisplayObject> = null;
		for (obj in entries.keys()) {
			if (entries.get(obj).gen != generation) {
				if (stale == null) stale = [];
				stale.push(obj);
			}
		}
		if (stale != null) {
			for (obj in stale) {
				entries.remove(obj);
				bases.remove(obj);
			}
		}
	}

	/**
	 * 渲染器密度应用：缓存位图密度 = 渲染器 __pixelRatio（引擎唯一杠杆，
	 * DisplayObjectRenderer.hx:378/:387-388），真机 window.scale 恒 1 时
	 * 引擎写 1——介入时改写成 k；k=1 恒等早退（html5/桌面逐像素不变的
	 * 落点之一）。裁剪区除法闸 __backBufferWantsBestResolution 置 false
	 * 的裁决链见 CacheHiRes 类头「implement 阶段补记」裁决 2——只在介入
	 * 时翻转，k=1 不碰（GL 之外的目标该 flag 不被读，写入无害）。
	 */
	public static function applyRendererDensity(stage:Stage, k:Float):Void {
		if (!CacheHiRes.shouldIntercept(k)) return;
		if (stage == null) return;
		var renderer = @:privateAccess stage.__renderer;
		if (renderer != null) {
			@:privateAccess renderer.__pixelRatio = CacheHiRes.densityFor(k);
		}
		var context = stage.context3D;
		if (context != null) {
			@:privateAccess context.__backBufferWantsBestResolution = false;
		}
	}

	/**
	 * 显示树递归扫描：凡挂滤镜的对象，把 blur/distance 像素参数按 k
	 * 缩放后重写回 filters。幂性靠值签名对账（实例同一性不可用——
	 * set_filters 逐项 clone，DisplayObject.hx:2092-2117；引擎克隆保值，
	 * 签名不变 = 上次写入未被覆盖，跳过零 churn）。返回是否发生写入，
	 * 供测试观察。k<=1/NaN 与无可缩放滤镜的对象零干预早退。
	 * bases 传 null（测试直调形态）时不记基值——读改写方取基值会回退
	 * obj.filters 当前值，读改写面只在接线形态（runtime.tick）下消费。
	 */
	public static function scanObject(obj:DisplayObject, entries:Map<DisplayObject, {sig:String, gen:Int}>, k:Float, generation:Int,
			?recentSigs:Array<RecentScaleSig>, ?bases:Map<DisplayObject, Array<BitmapFilter>>):Bool {
		var wrote = false;
		if (obj != null) {
			var filters = @:privateAccess obj.__filters;
			if (filters != null && hasScalable(filters) && CacheHiRes.shouldIntercept(k)) {
				var sig = signatureOf(filters);
				var entry = entries.get(obj);
				var recentHit:RecentScaleSig = null;
				if (entry == null && recentSigs != null) {
					for (row in recentSigs) {
						if (row.sig == sig) {
							recentHit = row;
							break;
						}
					}
				}
				if (recentHit != null) {
					// 叠乘防线：签名命中缩放记忆 = 对象身上是早前缩放过的
					// 克隆（典型形态：离树剪条目后原实例再入树）——重建条目
					// 恢复对账，绝不重写（重写即 ×k² 叠乘）；基值一并恢复，
					// 读改写方（TouchInput 辉光三写点）经 baseFiltersOf
					// 取到的仍是未缩放基值而不是缩放克隆（#437 修复要求 2）
					entries.set(obj, {sig: sig, gen: generation});
					if (bases != null && recentHit.base != null) {
						bases.set(obj, recentHit.base);
					}
				}
				else if (entry == null || entry.sig != sig) {
					var scaled = CacheHiRes.scaleFilters(filters, k);
					obj.filters = scaled;
					// 写入后引擎 __filters 已是克隆链，值与 scaled 逐项
					// 相同——签名按写出去的值算，下一帧对账读到的引擎克隆
					// 签名相同，跳过；filters（写入前读到的未缩放数组）记为
					// 该对象的基值——读改写方经 baseFiltersOf 取它，写回的
					// 整组恒是未缩放值（#437：把缩放值当新基值 = 指数叠乘）
					var scaledSig = signatureOf(scaled);
					entries.set(obj, {sig: scaledSig, gen: generation});
					if (bases != null) {
						bases.set(obj, filters);
					}
					if (recentSigs != null) {
						var known = false;
						for (row in recentSigs) {
							if (row.sig == scaledSig) {
								known = true;
								break;
							}
						}
						if (!known) {
							recentSigs.push({sig: scaledSig, base: filters});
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
					// 直迭代不拷贝（2026-12-24 成本实测修正）：扫描是同步
					// 事件处理器，游戏代码不可能插入执行改树，扫描自身只写
					// filters 不动子表——copy 是纯分配churn（合成树 1200
					// 节点实测占扫描成本大头：eval 8ms/帧 全扫路径）。索引
					// 直迭代零分配
					for (i in 0...children.length) {
						if (scanObject(children[i], entries, k, generation, recentSigs, bases)) wrote = true;
					}
				}
			}
		}
		return wrote;
	}

	/** 数组里是否有像素量纲滤镜（缩放表内的四型）；null 元素不算。 */
	public static function hasScalable(filters:Array<BitmapFilter>):Bool {
		for (f in filters) {
			if (Std.isOfType(f, GlowFilter) || Std.isOfType(f, DropShadowFilter) || Std.isOfType(f, BlurFilter) || Std.isOfType(f, BevelFilter)) {
				return true;
			}
		}
		return false;
	}

	/**
	 * 滤镜数组的值签名：逐项「类名|像素参数值」串接。只收缩放表内四型的
	 * 像素参数——透传型的值不进签名（缩放输出与输入逐项相同，对账无意义）；
	 * null 元素记 "null"。浮点经 Std.string 序列化——同一条乘法链算出的
	 * 值逐位相同，签名稳定；游戏改任意像素参数签名必变。
	 */
	public static function signatureOf(filters:Array<BitmapFilter>):String {
		var buf = new StringBuf();
		for (f in filters) {
			if (f == null) {
				buf.add("null;");
			}
			else if (Std.isOfType(f, GlowFilter)) {
				var g = cast(f, GlowFilter);
				buf.add("glow|" + g.blurX + "|" + g.blurY + ";");
			}
			else if (Std.isOfType(f, DropShadowFilter)) {
				var d = cast(f, DropShadowFilter);
				buf.add("shadow|" + d.distance + "|" + d.blurX + "|" + d.blurY + ";");
			}
			else if (Std.isOfType(f, BlurFilter)) {
				var b = cast(f, BlurFilter);
				buf.add("blur|" + b.blurX + "|" + b.blurY + ";");
			}
			else if (Std.isOfType(f, BevelFilter)) {
				var v = cast(f, BevelFilter);
				buf.add("bevel|" + v.distance + "|" + v.blurX + "|" + v.blurY + ";");
			}
			else {
				buf.add(Type.getClassName(Type.getClass(f)) + ";");
			}
		}
		return buf.toString();
	}
}
