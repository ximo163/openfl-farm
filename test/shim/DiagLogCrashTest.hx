package shim;

import haxe.CallStack;
import support.DiagLogCapture;
import utest.Assert;

/**
 * DiagLog 崩溃钩子加固的 eval 可驱动面（issue #275 write-tests 阶段，
 * 对 stub 失败——红因逐测试方法注释）。
 *
 * 被测是谁：CAT_CRASH 崩溃记录的**全挂点汇聚漏斗**与消息组装。平台胶水，
 * 原版没有——需求出处一律 // issue #275（本类不是翻译，无 legacy 依据；
 * 挂点链路的现状锚点另行标注 lime/openfl/haxe-std 出处）。
 *
 * issue 原文的缺口（2026-12-19 #274 真机闪退复盘）：异常从 lime ThreadPool
 * 回调 → URLLoader → 事件派发链冒出，不经 LoaderInfo.uncaughtErrorEvents
 * 挂点，会话日志零 CAT_CRASH 记录，定位全靠 logcat 补位。链路核实
 * （write-tests 容器内读源码）：
 * - openfl/net/URLLoader.hx:314-330（9.5.2）：onComplete 闭包里同步
 *   dispatchEvent——游戏处理器里的异常穿透 dispatch（openfl
 *   EventDispatcher 无 catch）；
 * - lime/app/Event.hx（8.3.2）：dispatch 无 catch，异常顺
 *   ThreadPool.__dispatchJobOutput（lime/system/ThreadPool.hx:499）→
 *   Application.onUpdate 冒进 lime native 主循环，进程死亡——全程不触
 *   openfl Stage.__handleError（openfl/display/Stage.hx:1684-1688 只对
 *   舞台事件通道派发 UNCAUGHT_ERROR）；
 * - 唯一暴露的钩子面：ThreadPool.onUncaughtError（ThreadPool.hx:190）只管
 *   doWork 作业体异常（不管 onComplete 监听器——#274 链正是后者），hxcpp
 *   顶层钩子属 implement 的分叉自决（issue 明文「实现分叉 agent 自决+
 *   登记」）。所以本测试**只钉漏斗与词表，不钉机制**。
 *
 * eval 可驱动形状（issue 完成标准 1「模拟各挂点路径的异常注入，CAT_CRASH
 * 各自落盘」的 eval 可驱动部分）：
 * - 「落盘」的 eval 观测面 = 漏斗调 log(LEVEL_ERROR, CAT_CRASH, msg)——
 *   log 的 sys 实现是每行 open-write-flush-close（DiagLog.hx:693-716，
 *   #184「进程死前已落盘」保证的唯一通道），走同一条 log 即走同一 flush
 *   保证；真落盘归所有者真机验收（issue 完成标准 2），不进本门；
 * - log 在 eval 是纯 no-op（ioOn 编译期 false），观测缝是
 *   support/DiagLogCapture 的注册期换装（机制与实证见其类头）；
 * - 「异常注入」= 直调挂点入口（crashFromLoaderInfo/crashFromNative）与
 *   漏斗（reportCrash），外加 crashLines 纯逻辑的表驱动组装钉板。
 *
 * stub 阶段失败点：crashLines/reportCrash/crashFromLoaderInfo/
 * crashFromNative 全 throw not implemented。挂点接线（LoaderInfo 监听、
 * native 钩子机制）、会话文件落盘与真机验收归 implement + 所有者，
 * 不进本门。
 */
class DiagLogCrashTest {
	public function new() {}

	// ------------------------------------------------------------------
	// 挂点路径词表（issue #275 要做什么 1「确认各自覆盖面并记录」——
	// 读日志时一眼区分是哪条覆盖面记的；词表常量与 LEVEL_/CAT_ 同位防漂移）
	// ------------------------------------------------------------------

	// issue #275 点名的两条链：openfl 事件通道（现存的
	// LoaderInfo.uncaughtErrorEvents 挂点）与 lime ThreadPool/native 回调链
	//（#274 闪退链——「异常从 lime ThreadPool 回调 → URLLoader → 事件派发链
	// 冒出」，issue 现状节原文）
	public function test_hook_path_vocabulary() {
		Assert.equals("loaderinfo", DiagLog.HOOK_LOADERINFO);
		Assert.equals("native", DiagLog.HOOK_NATIVE);
		Assert.notEquals(DiagLog.HOOK_LOADERINFO, DiagLog.HOOK_NATIVE,
			"两挂点路径必须可区分——覆盖面核实（issue 要做什么 1）靠首行括号里的路径名");
	}

	// ------------------------------------------------------------------
	// crashLines 组装（纯逻辑表驱动）：首行 `Uncaught exception (<挂点>): <错误>`，
	// 帧行 `  at Called from …`（"  at " 前缀沿 #184 落地形态
	// src/shim/DiagLog.hx:590-592；帧文本用 haxe.CallStack 标准渲染——
	// 与 hxcpp logcat 的 Called-from 打印同构可对读，issue 现状节点名该打印）
	// ------------------------------------------------------------------

	// 首行语法三态：字符串错误 / haxe.Exception（Std.string 只出 message——
	// eval 实测 Std.string(new Exception("m")) == "m"，不带 details，栈由
	// frames 承担不重复）/ 任意 Dynamic 值经 Std.string
	public function test_crash_lines_first_line_grammar() {
		var cases:Array<{hook:String, err:Dynamic, expected:String}> = [
			{
				// issue #274 真机崩的错误形态（hxcpp Invalid field 访问错误）
				hook: "native", err: "Invalid field:width",
				expected: "Uncaught exception (native): Invalid field:width"
			},
			{
				hook: "loaderinfo", err: new haxe.Exception("boom-msg"),
				expected: "Uncaught exception (loaderinfo): boom-msg"
			},
			{
				// 非字符串非 Exception 的裸值（Haxe 允许 throw 任意值——
				// eval 实测 throw 42 / throw {code:7} 均带栈）
				hook: "native", err: 42,
				expected: "Uncaught exception (native): 42"
			},
			{
				// error 为 null 不许崩（native 钩子拿不到错误对象时的退化形——
				// 「有首行远胜零记录」），null 文本原样进首行
				hook: "native", err: null,
				expected: "Uncaught exception (native): null"
			},
			{
				// 词表外任意挂点名原样透传（漏斗不设词汇表闸门——将来新挂点
				// 不需要改漏斗）
				hook: "threadpool", err: "x",
				expected: "Uncaught exception (threadpool): x"
			}
		];
		for (c in cases) {
			var lines = DiagLog.crashLines(c.hook, c.err, null);
			Assert.equals(1, lines.length, 'frames=null 只出首行 hook=${c.hook}');
			Assert.equals(c.expected, lines[0], 'hook=${c.hook} err=${c.err}');
		}
	}

	// 防御纵深（与 trace 行同款裁决，src/shim/DiagLog.hx:121 补录形态）：
	// 异常文本里带凭据查询串的 URL 形必须过 sanitizeUrl——`?` 后非白名单
	// 键值打码、白名单 mod/act 保留；无 `?` 的文本零影响（逐字保留是大多数
	// 错误消息的常态）
	public function test_crash_lines_error_text_sanitized() {
		var lines = DiagLog.crashLines(DiagLog.HOOK_NATIVE,
			"Cannot load http://x.local/mync.php?mod=user&act=run&farmKey=abc123", null);
		Assert.equals("Uncaught exception (native): Cannot load http://x.local/mync.php?mod=user&act=run&farmKey=***", lines[0],
			"错误文本过 sanitizeUrl（farmKey 落盘即泄露——脱敏是 #184 硬要求，崩溃行不能成为漏网通道）");
		// 无 ? 的错误文本逐字保留（逐字照抄原则：sanitizeUrl 对无查询串零影响，
		// src/shim/DiagLog.hx:232-241 契约）
		var plain = DiagLog.crashLines(DiagLog.HOOK_NATIVE, "Null access at seedsPanel.addEventListener", null);
		Assert.equals("Uncaught exception (native): Null access at seedsPanel.addEventListener", plain[0]);
	}

	// 帧行表驱动：合成 StackItem 全形态（haxe std haxe/CallStack.hx:149-184
	// itemToString 逐分支——纯 Haxe 跨目标同构，eval 实测输出逐字核对；
	// 列形态出处同文件 enum StackItem 定义）。帧行 = "  at " + 标准渲染
	public function test_crash_lines_frame_lines() {
		var frames:Array<StackItem> = [
			FilePos(Method("com.qfarm.Foo", "handleComplete"), "com/qfarm/Foo.hx", 123, 4),
			FilePos(null, "src/shim/DiagLog.hx", 55, null),
			Method("module.Main", "startup"),
			Method(null, "anon"),
			LocalFunction(7),
			CFunction,
			Module("boot")
		];
		var lines = DiagLog.crashLines(DiagLog.HOOK_NATIVE, "err", frames);
		Assert.equals(1 + frames.length, lines.length, "首行 + 每帧一行");
		Assert.equals("  at Called from com.qfarm.Foo.handleComplete (com/qfarm/Foo.hx line 123 column 4)", lines[1],
			"FilePos(Method) 全字段形态（CallStack.hx:160-173 分支）");
		Assert.equals("  at Called from src/shim/DiagLog.hx line 55", lines[2],
			"FilePos(null 内层, 无 column) 裸文件行形态");
		Assert.equals("  at Called from module.Main.startup", lines[3],
			"Method 无位置形态（CallStack.hx:175-178）");
		Assert.equals("  at Called from <unknown>.anon", lines[4],
			"Method 类名 null → <unknown>（CallStack.hx:176 三元）");
		Assert.equals("  at Called from local function #7", lines[5],
			"LocalFunction 带编号（CallStack.hx:179-181）");
		Assert.equals("  at Called from a C function", lines[6],
			"CFunction（CallStack.hx:152-153）");
		Assert.equals("  at Called from module boot", lines[7],
			"Module（CallStack.hx:154-156）");
	}

	// frames 退化形态：null/空表只出首行（栈不可得时首行也在——issue
	// 「有首行远胜零记录」的语义落点）；null 元素跳过不产行
	public function test_crash_lines_frames_degenerate_shapes() {
		Assert.equals(1, DiagLog.crashLines(DiagLog.HOOK_NATIVE, "e", null).length, "frames=null");
		Assert.equals(1, DiagLog.crashLines(DiagLog.HOOK_NATIVE, "e", []).length, "frames=[] 空表");
		var mixed = DiagLog.crashLines(DiagLog.HOOK_NATIVE, "e", [null, Method("a.B", "c"), null]);
		Assert.equals(2, mixed.length, "null 帧元素跳过不产行");
		Assert.equals("  at Called from a.B.c", mixed[1]);
	}

	// 崩溃处理器不能再崩（issue #184 落地形态 DiagLog.hx:593-596 的既有
	// 守护——#275 漏斗继承同一契约）：错误对象 toString 自爆（eval 实测
	// Std.string 会调实例 toString 并原样传播异常）时 funnel 不许抛，
	// 退化标记行照出。不做守护的实现在此直接红（异常逃出 crashLines）
	public function test_crash_lines_never_throws_on_hostile_error() {
		var hostile = new CrashTestHostileError();
		var lines:Array<String> = null;
		var escaped:Dynamic = null;
		try {
			lines = DiagLog.crashLines(DiagLog.HOOK_NATIVE, hostile, null);
		} catch (e:Dynamic) {
			escaped = e;
		}
		Assert.isTrue(escaped == null, "toString 自爆的错误对象不许让 crashLines 抛错（崩溃处理器再崩 = 现场全丢），实捕 " + Std.string(escaped));
		Assert.isTrue(lines != null && lines.length == 1, "退化形仍出首行");
		if (lines != null && lines.length == 1) {
			Assert.equals("Uncaught exception (native): <unprintable error>", lines[0],
				"退化标记行（打印不出的错误好过零记录——issue #275 加固语义）");
		}
	}

	// ------------------------------------------------------------------
	// 真实异常注入（非合成）：throw/catch 真异常 → 栈帧进 crashLines 组装。
	// 钉的是「真实 exceptionStack 的帧能被逐行逐字渲染」——帧文本的具体
	// 行号/文件随测试文件漂移，不钉逐字，钉结构（非空/单行/前缀）
	// ------------------------------------------------------------------
	public function test_crash_lines_real_injected_exception() {
		var err:Dynamic = null;
		var stack:Array<StackItem> = [];
		try {
			throw new haxe.Exception("injected-real");
		} catch (e:Dynamic) {
			err = e;
			stack = haxe.CallStack.exceptionStack();
		}
		Assert.isTrue(stack.length > 0, "eval 注入前提：真异常带栈（write-tests 探针实证 len>=1）");
		var lines = DiagLog.crashLines(DiagLog.HOOK_LOADERINFO, err, stack);
		Assert.equals(1 + stack.length, lines.length, "真实栈每帧一行");
		Assert.equals("Uncaught exception (loaderinfo): injected-real", lines[0]);
		for (i in 1...lines.length) {
			Assert.isTrue(StringTools.startsWith(lines[i], "  at Called from "),
				'帧行 $i 前缀形态（"  at " + haxe.CallStack 标准渲染）：' + lines[i]);
			Assert.isTrue(lines[i].indexOf("\n") == -1, '帧行 $i 单行（渲染必须逐帧拆行——整段 toString 塞一行会让多帧压成一行）');
		}
	}

	// ------------------------------------------------------------------
	// 汇聚漏斗 reportCrash（issue 完成标准 1 的 eval 可驱动核心）：
	// 异常注入 → CAT_CRASH 行经 log 落盘通道——观测缝 DiagLogCapture
	// ------------------------------------------------------------------

	// 漏斗路由：每行 log(LEVEL_ERROR, CAT_CRASH, msg)、行序与 crashLines
	// 一致、一条不漏。修复前红：reportCrash 是 throw stub，异常逃出即红
	public function test_report_crash_routes_lines_to_log() {
		var frames:Array<StackItem> = [
			FilePos(Method("module.water.WaterModel", "onOutput"), "module/water/WaterModel.hx", 310, 9)
		];
		var mark = DiagLogCapture.mark();
		DiagLog.reportCrash(DiagLog.HOOK_NATIVE, "Invalid field:width", frames);
		var got = DiagLogCapture.since(mark);
		Assert.equals(2, got.length, "首行+一帧两行全部进写盘通道（绕过 log 另起写法的实现在此露馅——同一条 open-write-flush-close 通道才有同步 flush 保证）");
		for (r in got) {
			Assert.equals(DiagLog.LEVEL_ERROR, r.level, "崩溃行级别 ERROR（词表常量，不许手拼漂移）");
			Assert.equals(DiagLog.CAT_CRASH, r.category, "崩溃行类别 crash——CAT_CRASH 是 issue 验收的检索锚");
		}
		Assert.equals("Uncaught exception (native): Invalid field:width", got[0].message);
		Assert.equals("  at Called from module.water.WaterModel.onOutput (module/water/WaterModel.hx line 310 column 9)", got[1].message);
	}

	// 漏斗绝不抛（toString 自爆注入）：崩溃处理器自身再崩会把
	// EventDispatcher/挂点宿主当成新的未捕获异常——html5 pageerror 翻倍、
	// 真机丢现场（#184 落地形态 DiagLog.hx:593-596 注释原文语义）
	public function test_report_crash_never_throws_on_hostile_error() {
		var escaped:Dynamic = null;
		var mark = DiagLogCapture.mark();
		try {
			DiagLog.reportCrash(DiagLog.HOOK_NATIVE, new CrashTestHostileError(), null);
		} catch (e:Dynamic) {
			escaped = e;
		}
		Assert.isTrue(escaped == null, "reportCrash 绝不抛（实捕 " + Std.string(escaped) + "）");
		var got = DiagLogCapture.since(mark);
		Assert.equals(1, got.length, "退化标记行照落");
		Assert.equals("Uncaught exception (native): <unprintable error>", got[0].message);
	}

	// null 错误 + null 帧的极端退化：首行仍落（「有首行远胜零记录」——
	// #274 的教训就是零记录时连「崩在哪条链」都要靠 logcat 补位）
	public function test_report_crash_null_error_still_records_first_line() {
		var mark = DiagLogCapture.mark();
		DiagLog.reportCrash(DiagLog.HOOK_NATIVE, null, null);
		var got = DiagLogCapture.since(mark);
		Assert.equals(1, got.length);
		Assert.equals(DiagLog.CAT_CRASH, got[0].category);
		Assert.equals("Uncaught exception (native): null", got[0].message);
	}

	// ------------------------------------------------------------------
	// 挂点入口逐路径注入（issue 完成标准 1「模拟各挂点路径的异常注入，
	// CAT_CRASH 各自落盘」）：测试**不传挂点名**——首行括号里的路径由入口
	// 自己路由，挂错路径/两入口共用一词的实现在此红。入口自采栈
	//（eval 上 exceptionStack 在 catch 外读到的是陈旧栈——帧数不钉，
	// 只钉首行与逐行路由）
	// ------------------------------------------------------------------

	// HOOK_LOADERINFO 挂点入口：openfl 事件通道（现存
	// LoaderInfo.uncaughtErrorEvents——#184 已覆盖路径，加固后必须仍在册）
	public function test_loaderinfo_entry_injection_records_cat_crash() {
		var mark = DiagLogCapture.mark();
		var err:Dynamic = null;
		try {
			throw "enter-frame-blowup";
		} catch (e:Dynamic) {
			err = e;
		}
		DiagLog.crashFromLoaderInfo(err);
		var got = DiagLogCapture.since(mark);
		Assert.isTrue(got.length >= 1, "入口注入至少落首行（实落 " + got.length + " 行）");
		for (r in got) {
			Assert.equals(DiagLog.LEVEL_ERROR, r.level, "入口行级别 ERROR");
			Assert.equals(DiagLog.CAT_CRASH, r.category, "入口行类别 CAT_CRASH");
		}
		Assert.equals("Uncaught exception (loaderinfo): enter-frame-blowup", got[0].message,
			"loaderinfo 入口首行带自己的挂点路径——issue 要做什么 1「确认各自覆盖面并记录」的读日志锚");
	}

	// HOOK_NATIVE 挂点入口：lime ThreadPool/native 回调链（#274 闪退链——
	// issue 点名「至少覆盖」的缺口路径）
	public function test_native_entry_injection_records_cat_crash() {
		var mark = DiagLogCapture.mark();
		var err:Dynamic = null;
		try {
			throw new haxe.Exception("threadpool-chain-blowup");
		} catch (e:Dynamic) {
			err = e;
		}
		DiagLog.crashFromNative(err);
		var got = DiagLogCapture.since(mark);
		Assert.isTrue(got.length >= 1, "入口注入至少落首行（实落 " + got.length + " 行）");
		for (r in got) {
			Assert.equals(DiagLog.LEVEL_ERROR, r.level, "入口行级别 ERROR");
			Assert.equals(DiagLog.CAT_CRASH, r.category, "入口行类别 CAT_CRASH");
		}
		Assert.equals("Uncaught exception (native): threadpool-chain-blowup", got[0].message,
			"native 入口首行带自己的挂点路径——#274 链若在册，读日志不再靠 logcat 补位");
	}
}

/** toString 自爆的敌意错误对象（eval 实测 Std.string 会调实例 toString
 * 并传播异常）——钉「崩溃处理器不能再崩」的注入道具。 */
private class CrashTestHostileError {
	public function new() {}

	public function toString():String {
		throw "hostile-toString-blowup";
	}
}
