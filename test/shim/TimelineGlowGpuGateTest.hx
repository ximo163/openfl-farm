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
 *   无需事件派发即可观察）；
 * - install 本体（不是 installGated）在未定义开关构建里的落点（review
 *   round 2 驳回点 1）：eval 直调 install 必须装上软件路全套（监听在位 +
 *   1→10 展开 + 闩落定）——installGated 参数化用例只覆盖直调，install →
 *   installGated 的转调极性写反时它是唯一能红的机器面（#321 接线教训的
 *   另一半，见 test_ungated_build_install_wires_software_path）。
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

	// —— install 本体的接线面：未定义开关的构建里 install 必须落到软件路 ——

	// review round 2 驳回点 1：installGated 参数化用例只覆盖直调，
	// install → installGated 的转调接线此前零覆盖。失败模式：实现者把
	// #if 分支的极性写反（#if 传 true / #else 传 false），eval/html5（一切
	// 未定义 openfl_force_gl_cacheasbitmap 的构建）里 install 走到
	// installGated(stage, true) → 什么都不装 → #329 症状 1 的白光展开在
	// html5 整链回归，而全套测试照绿——编译期开关值在容器内不可观测，
	// 只有直调 install 这一条路能钉住接线层（#321 教训，类头「为什么需要
	// installGated 接缝」节）。
	// 对 write-tests stub 为绿、与 ProjectXmlGlCacheGuardTest 同为冻结型
	// 守卫形态：install 的 #else 路是 #329 已合入 main 的现行实现，现在就
	// 正确；本用例冻结它，护的是 implement 改造 install 本体时不把这条腿
	// 改断（违反时红在「监听不在位 / 未展开 / 闩未落」上，见收工报告的
	// 极性反转实验）。
	public function test_ungated_build_install_wires_software_path() {
		var env = stageWithFamilyGlow();
		TimelineGlowRuntime.install(env.stage);
		Assert.isTrue(env.stage.hasEventListener(Event.EXIT_FRAME),
			"未定义 openfl_force_gl_cacheasbitmap 的构建（eval/html5）：install 必须装上 EXIT_FRAME 扫描监听——转调极性写反（install 走到 installGated(stage, true)）会让 #329 症状 1 的白光展开在 html5 整链回归而测试照绿");
		Assert.equals(10, env.holder.filters.length,
			"未定义开关的构建：install 的首帧 tick 当场把 census 白光 1 → 10 展开（install 既有语义「首帧前先把已有白光族滤镜展开落位」，src/shim/TimelineGlowRuntime.hx install 行内注）");
		Assert.isTrue(TimelineGlowRuntime.installed,
			"未定义开关的构建：installed 闩落定（幂等契约的载体——闩不落则重复 install 装第二份 runtime，10 遍被再展成 100 遍）");
	}

	// —— 编译期开关的消费面：install 函数体内必须有这个 define 的引用 ——

	// eval 编译期观测不到 #if 开关值（test.hxml 恒无此 define，受保护文件
	// 不可加），编译期闸在 eval 可钉的最深面 = 源文本契约。review round 2
	// 驳回点 2：round 1 版只断言名字出现在文件任意位置——注释里也算，
	// implement 只在 installGated 头注里提一下开关名、install 本体一行
	// 不动，全套照样绿。收紧为：引用必须落在 install 函数体的**代码文本**
	// 区间内（codeOnly 剥注释/字符串 + 花括号配平提取函数体——注释区
	// 提及不满足，字符串内提及也不满足：那不是编译期判断）。转调式
	//（#if 分支 installGated(stage, true/false)）与 early-return 式
	//（#if openfl_force_gl_cacheasbitmap return; #end 后接原体）两种正确
	// 形态的 #if 都在 install 花括号内，皆满足；install 不接线即缺失 =
	// 回归 #436 之前形态：android 上 GPU 路 strength 真生效 × 展开 N 遍
	// 叠加，土地详情三行字白边过粗（// issue #438 背景节 + 要做什么第 1
	// 条）。本断言在修复前的源树上必须是红的（stub 注释刻意不含该名字，
	// 见 src/shim/TimelineGlowRuntime.hx installGated 头注）
	public function test_install_function_body_references_gl_cacheasbitmap_define() {
		var code = codeOnly(File.getContent("src/shim/TimelineGlowRuntime.hx"));
		var body = functionBody(code, "install");
		Assert.notNull(body,
			"找不到 TimelineGlowRuntime.install 的函数体（花括号配平提取失败——文件结构异常？）");
		if (body == null) return;
		Assert.isTrue(body.indexOf("openfl_force_gl_cacheasbitmap") >= 0,
			"install 函数体内必须出现 openfl_force_gl_cacheasbitmap（// issue #438「编译期判断即可」+ stub 契约「install 本体按编译期开关值转调」——转调式/early-return 式两种形态的 #if 都在体内；只在注释里提及不算，install 不接线则 GPU 路白边过粗回归）");
	}

	// ---- 源文本提取器：SymbolShimCoverageTest.stripComments 同款状态机
	// 按 FDogMaterialLibrariesTest 惯例逐字镜像，两处按需改造（字符串内容
	// 丢弃、只提取单个函数体） ----

	// 剥行注释/块注释（换行保留），字符串字面量连同引号整体丢弃——被
	// 检索的 openfl_force_gl_cacheasbitmap 必须是真实代码：注释与字符串
	// 里的提及都不构成编译期判断。EReg 做不到「字符串外的注释」这个
	// 上下文，只能手写状态机（SymbolShimCoverageTest.hx 同款镜像）。
	static function codeOnly(text:String):String {
		var out = new StringBuf();
		var i = 0;
		var n = text.length;
		var state = "code"; // code | line | block | dq | sq
		while (i < n) {
			var c = text.charAt(i);
			if (state == "code") {
				if (c == "/" && i + 1 < n && text.charAt(i + 1) == "/") {
					state = "line";
					i += 2;
					continue;
				}
				if (c == "/" && i + 1 < n && text.charAt(i + 1) == "*") {
					state = "block";
					i += 2;
					continue;
				}
				if (c == "\"") {
					state = "dq";
					i++;
					continue;
				}
				if (c == "'") {
					state = "sq";
					i++;
					continue;
				}
				out.add(c);
				i++;
				continue;
			}
			if (state == "line") {
				if (c == "\n") {
					state = "code";
					out.add(c);
				}
				i++;
				continue;
			}
			if (state == "block") {
				if (c == "*" && i + 1 < n && text.charAt(i + 1) == "/") {
					state = "code";
					i += 2;
					continue;
				}
				if (c == "\n") {
					out.add(c);
				}
				i++;
				continue;
			}
			// dq / sq：字符串内容丢弃，转义对整对跳过，配对引号处出串
			if (c == "\\" && i + 1 < n) {
				i += 2;
				continue;
			}
			if ((state == "dq" && c == "\"") || (state == "sq" && c == "'")) {
				state = "code";
			}
			i++;
		}
		return out.toString();
	}

	// 提取名为 fnName 的函数体（含开头 {、不含配对 }）：锚点
	// "function <fnName>("（"function install(" 不撞 "function installGated("
	// ——install 后是 Gated( 不是 (），从其后首个 { 起花括号配平。找不到
	// 锚点/未闭合返回 null。输入须已过 codeOnly——注释与字符串剥净后，
	// 花括号只剩结构义，配平不会被注释里的花括号截断。
	static function functionBody(code:String, fnName:String):Null<String> {
		var sigIdx = code.indexOf("function " + fnName + "(");
		if (sigIdx < 0) return null;
		var i = code.indexOf("{", sigIdx);
		if (i < 0) return null;
		var out = new StringBuf();
		var depth = 0;
		var n = code.length;
		while (i < n) {
			var c = code.charAt(i);
			if (c == "{") depth++;
			if (c == "}") {
				depth--;
				if (depth == 0) return out.toString();
			}
			out.add(c);
			i++;
		}
		return null;
	}
}
