package shim;

import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.filters.GlowFilter;
import shim.TimelineGlowRuntime;
import sys.io.File;
import utest.Assert;

/**
 * shim.TimelineGlowRuntime 的 GPU 路编译期目标闸（// issue #438）契约。
 * write-tests 阶段对 not-implemented stub 失败。
 *
 * 被测缺陷链（逐环节出处）：
 * #436 在 Project.xml 打开 android 的 openfl_force_gl_cacheasbitmap——
 * 自身挂滤镜的 TextField 原先走 Cairo 子渲染器：CairoTextField.render
 * 刚写好的 graphics.__bitmapScaleX = pixelRatio（openfl 9.5.2
 * display/_internal/CairoTextField.hx:179）被 CairoGraphics.render
 * 重置为 1（CairoGraphics.hx:1859），__pixelRatio=k（shim.CacheHiRes，
 * #328）下文字被放大 k 倍（昵称/金币/等级角标，issue #436 真机 2026-12-27）。
 * 开关令缓存位图统一走 GPU 着色器路，副作用是**滤镜的 strength 真生效**。
 * 而本 shim（#329）的「白光展开 N=round(strength) 遍」正是按「软件路丢
 * strength」设计的等效画法（lime 8.3.2 ImageDataUtil.hx:644 gaussianBlur
 * 丢参——GPU 路不经过它）。两者叠加，土地详情三行字（FarmInfoPlus 的
 * healthText/growText/stepText，census 白光 3/3/10 族）的白边过粗。
 * 修复（// issue #438 要做什么第 1 条）：install 在定义了
 * openfl_force_gl_cacheasbitmap 的构建里不启用（编译期判断即可），静态
 * 函数与既有测试不变，html5 行为不变。
 *
 * 为什么需要 installGated 接缝（接缝本身就是教训的产物）：#if 体内的
 * 分支在 eval 编译期不存在，「闸开着/关着」没有任何测试能走——#321
 * 的接线缺陷正是因此漏网到真机（「被 #if android 挡住的事件处理提成
 * 各目标可调用的入口」，TouchInputWiringTest.hx 类头引 issue #321 验收
 * 原文）。installGated 把编译期开关读值显式化为参数：true = GPU 滤镜路
 * 构建、strength 真生效、展开与之叠加过粗 → 完全不启用；false = 软件
 * 渲染路构建（html5/桌面/未定义开关的 android）→ 与 install 逐字同行为。
 * install 本体转为按编译期开关转调本函数的薄壳（签名/语义不变——既有
 * 静态面与 TimelineGlowRuntimeTest 全部照旧）。
 *
 * 可观察面（eval 无真机渲染路，观察通道取接线层结果）：
 * - 首帧 tick 的展开后果：挂 census 白光 3/3/10 滤镜的对象 filters 长度
 *   1 → 10（TimelineGlowRuntimeTest 同观察口径）；
 * - EXIT_FRAME 监听器在位与否（Event.EXIT_FRAME + priority -999 的注册
 *   面，hasEventListener 存在性判）；
 * - installed 闩：幂等是 install 的既有契约（类头「幂等：重复调用不叠
 *   监听」）——闸开的构建里 installGated 是「从未启用」，闩不落；
 *   闸关的重复调用不叠第二份 runtime（幂等失效 = 两份 runtime 各自的
 *   recentSigs 互不可见，第二份的首帧 tick 把 10 遍再展成 100 遍——
 *   无需事件派发即可观察）。
 *
 * eval 舞台替身：CacheHiResWiringTestStageShell 同款垫子手法（该文件类头
 * 注：真 Stage 构造要 lime 窗口 eval 建不出；扫描路径只读 __children，
 * 补两字段即够走）。addEventListener 的 __eventMap 惰性建表（openfl
 * 9.5.2 EventDispatcher.hx:192-195），替身壳不需额外补 EventDispatcher
 * 字段。
 *
 * 静态闩复位：installed 是进程级静态（Main.hx 构造链只调一次 install），
 * 用例间互毒——setup/teardown 按 McAPITest 先例复位单例态。
 */
@:access(shim.TimelineGlowRuntime)
class TimelineGlowGpuGateTest {
	public function new() {}

	function setup() {
		TimelineGlowRuntime.installed = false;
	}

	function teardown() {
		TimelineGlowRuntime.installed = false;
	}

	// —— 测试基建（出处见类头「eval 舞台替身」节）——

	static function makeStage():Stage {
		var stage = Type.createEmptyInstance(Stage);
		Reflect.setField(stage, "stage", stage);
		Reflect.setField(stage, "__children", new Array<DisplayObject>());
		return stage;
	}

	// census 白光 3/3/10 族滤镜载体：FarmInfoPlus healthText/growText/
	// stepText 的时间轴滤镜值（TimelineFiltersTest 钉死的 7 成员族，
	// census 键值出处同 TimelineGlowRuntimeTest.familySigs）
	static function familyGlowHolder():Sprite {
		var holder = new Sprite();
		holder.filters = [new GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)];
		return holder;
	}

	static function stageWithFamilyGlow():{stage:Stage, holder:Sprite} {
		var stage = makeStage();
		var holder = familyGlowHolder();
		@:privateAccess stage.__children.push(holder);
		return {stage: stage, holder: holder};
	}

	// —— 闸开面：GPU 滤镜路构建里完全不启用 ——

	// // issue #438 要做什么第 1 条：「在定义了 openfl_force_gl_cacheasbitmap
	// 的构建里不启用」。GPU 路 strength 真生效，展开与之叠加白边过粗——
	// 闸开时必须三件事全无：无 EXIT_FRAME 监听（扫描永不运行）、无首帧
	// tick 展开（filters 保持时间轴原值 1 枚）、installed 闩不落（语义
	// = 从未启用，非「启用过一次」）
	public function test_gl_forced_build_installs_nothing() {
		var env = stageWithFamilyGlow();
		TimelineGlowRuntime.installGated(env.stage, true);
		Assert.equals(1, env.holder.filters.length,
			"GPU 滤镜路构建：strength 10 白光已在 GPU 着色器真生效，再展开 10 遍会与 strength 叠乘、白边过粗——首帧 tick 不得发生（// issue #438）");
		Assert.isFalse(env.stage.hasEventListener(Event.EXIT_FRAME),
			"GPU 滤镜路构建：EXIT_FRAME 扫描监听不得注册（不启用 = 接线面整体缺席）");
		Assert.isFalse(TimelineGlowRuntime.installed,
			"GPU 滤镜路构建：installed 闩不落——「不启用」是整体缺席，不是「启用过又停」");
	}

	// —— 闸关面：软件渲染路构建与 install 逐字同行为 ——

	// 软件路（html5 canvas / 桌面 / 未定义开关的 android）：lime 软件滤镜
	// 丢 strength 的病还在（lime 8.3.2 ImageDataUtil.hx:644——本 shim #329
	// 存在的前提没变），展开修复必须照常生效。EXIT_FRAME 监听在位 +
	// 首帧 tick 当场展开 1 → 10（install 的既有形态「首帧前先把已有白光
	// 族滤镜展开落位」，TimelineGlowRuntime.install 行内注）
	public function test_software_build_installs_listener_and_first_tick_expands() {
		var env = stageWithFamilyGlow();
		TimelineGlowRuntime.installGated(env.stage, false);
		Assert.isTrue(env.stage.hasEventListener(Event.EXIT_FRAME),
			"软件渲染路构建：EXIT_FRAME 扫描监听必须在位（strength 丢失的病只在软件路，修复照常生效——// issue #438「html5 行为不变」的接线落点）");
		Assert.equals(10, env.holder.filters.length,
			"软件渲染路构建：首帧 tick 当场展开 1 → 10 遍（install 既有语义原样，N=round(strength)，TimelineGlowRuntimeTest 同口径）");
		Assert.isTrue(TimelineGlowRuntime.installed,
			"软件渲染路构建：installed 闩落定");
	}

	// —— 幂等面：闸关重复调用不叠第二份 runtime ——

	// install 的既有幂等契约（类头「幂等：重复调用不叠监听」）必须原样活到
	// installGated。观察面无需事件派发：若闩失效、第二份 runtime 装入，
	// 它自己的 recentSigs 是空 FIFO——首帧 tick 把对象身上已展开的
	// 10 遍白光当成「时间轴新赋」再展一轮成 100 遍（叠乘防线失效链，
	// TimelineGlowRuntime 类头 recentSigs 节）。滤镜数稳定 10 = 闩拦住
	public function test_software_build_double_install_is_idempotent() {
		var env = stageWithFamilyGlow();
		TimelineGlowRuntime.installGated(env.stage, false);
		TimelineGlowRuntime.installGated(env.stage, false);
		Assert.equals(10, env.holder.filters.length,
			"重复安装幂等：仍是 10 遍，未被第二份 runtime 的首帧 tick 再展成 100 遍（install 类头幂等契约原样保留）");
	}

	// —— 编译期开关的消费面：install 链上必须有这个 define 的引用 ——

	// eval 编译期观测不到 #if 开关值（test.hxml 恒无此 define，受保护文件
	// 不可加），编译期闸在 eval 可钉的最深面 = 源文本契约：实现 install
	// 的类必须在编译期引用该 define。形态不钉死（#if 包裹/读值转调皆可），
	// 只要求引用存在——缺失即回归 #436 之前形态：android 上 GPU 路
	// strength × 展开 N 遍叠加，土地详情三行字白边过粗（// issue #438
	// 背景节）。本断言在修复前的源树上必须是红的（stub 注释刻意不含该
	// 名字，见 src/shim/TimelineGlowRuntime.hx installGated 头注）
	public function test_install_chain_references_gl_cacheasbitmap_define() {
		var src = File.getContent("src/shim/TimelineGlowRuntime.hx");
		Assert.isTrue(src.indexOf("openfl_force_gl_cacheasbitmap") >= 0,
			"TimelineGlowRuntime 必须在编译期引用 openfl_force_gl_cacheasbitmap（// issue #438 要做什么第 1 条「编译期判断即可」——引用缺失 = 闸消失，GPU 路展开过粗回归）");
	}
}
