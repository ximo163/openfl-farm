package shim;

import support.DiagLogCapture;
import utest.Assert;

/**
 * DiagLog 的 haxe.Log.trace 钩子面加固（issue #303 write-tests 阶段，
 * 对未修复实现失败——红因逐测试方法注释）。
 *
 * 被测是谁：hookTrace 装上的 trace 钩子**本身**（src/shim/DiagLog.hx:688-698
 * 的闭包接线本体，不是复刻品）。平台胶水，原版没有——需求出处一律
 * // issue #303（本类不是翻译，无 legacy 依据）。
 *
 * issue 原文的缺口（follow-up #294，eval probe 实证 + 本类 write-tests
 * 容器内复验）：钩子里我们自写的那行 `sanitizeUrl(Std.string(v))` 裸调
 * Std.string——Std.string 会调实例 toString 且异常原样传播（write-tests
 * 容器 Probe.hx 实证：custom toString 生效、hostile toString 的 throw 串
 * 逐字传出）。被 trace 的对象 toString 自爆时：异常从我们的钩子里逃出
 * （trace 调用者本来只想打个日志，却收到一个诊断层制造的异常），且该行
 * 日志丢失——诊断工具自己在故障对象上丢日志 = 诊断失明。现行实现的实证
 * （write-tests 容器 Probe2.hx 驱动真接线）：敌意对象 trace → 异常逃出 +
 * 捕获槽 0 行。
 *
 * issue 的修法边界（关键——别把原版行为也"修"了）：
 * - `orig(v, pos)` 的原始输出通道**不吞不包**：原版 haxe.Log.trace 对敌意
 *   toString 本来就会抛（它也走 Std.string 形 stringify），吞掉它反而改
 *   行为、偏离「原输出原样保留」（DiagLog.hx:691 注释语义）——异常必须
 *   原样穿透钩子；
 * - 我们加的自写面（Std.string 转录 + log 落行）包守护：Std.string(v) 失败
 *   时记占位 `<unstringable>`（issue 点名的示例文案）+ `pos` 照常落行——
 *   **日志行不许丢**。转录与 orig 是两条独立通道：即使 orig 抛出（敌意
 *   对象在原版通道上必抛），落行也必须已经发生——先转录落行再穿透，或
 *   接住重抛等价形，行为契约相同、机制不钉。
 *
 * eval 可驱动形状（write-tests 容器 Probe2.hx 全程实证）：
 * - `haxe.Log.trace` 是可写字段：换成可控 fake orig → 经
 *   `@:privateAccess DiagLog.hookTrace()` 装**真钩子** → 驱动
 *   `haxe.Log.trace(v, pos)` → 复原。fake orig 三形态：inert（只记录
 *   收到的 v/pos，什么都不抛——隔离出自写面异常）、stringify（记录后
 *   裸调 Std.string(v)，复刻原版原通道对敌意对象的 stringify 抛）、
 *   sentinel（无条件抛哨兵串——非 stringify 原因的原通道故障面）；
 * - 落行的 eval 观测面 = support/DiagLogCapture 捕获缝（注册期换装，
 *   机制与实证见其类头与 DiagLogCrashTest.hx 类头）：钩子的 log 调用点
 *   在换装后才首执行，按捕获缝实证绑定到捕获槽；mark/since 增量隔离；
 * - 复原纪律：fake 挂上与驱动全程包在 try 内、haxe.Log.trace 复原行在
 *   try/catch 之后无条件执行（Haxe 无 finally）——hookTrace 本体只是
 *   字段赋值不会抛，复原行永不跳过；不污染后续用例/utest 输出通道。
 *
 * 字节级期望值的出处：容器 Probe.hx/Probe2.hx 的 eval 实证输出（逐枚
 * 标注）；issue #303 的语义边界（穿透不吞/占位落行/pos 保留）。对象与
 * 数组的 Std.string 渲染是 eval 运行时行为（版本钉在容器里），实证
 * 逐字钉板。
 *
 * 未修复实现的红因：装上的钩子仍是无守护版——敌意夹具下异常直接逃出
 * （inert-orig 隔离面：orig 不可能抛，逃出者必是自写面）、占位行 0 条，
 * 四枚敌意用例全红；正常值用例（回归钉板）修复前后都应绿。
 *
 * 不进本门的面：sys 真落盘/html5 console 镜像（归 implement + 真机/
 * web-smoke）；utest 输出通道（钩子全程隔离在单条用例内，跑完复原）。
 */
class DiagLogTraceTest {
	public function new() {}

	// ------------------------------------------------------------------
	// 驱动基建：可控 fake orig + 真钩子 + 复原。fake orig 语义见类头；
	// pos 一律用满字段 PosInfos 字面量（eval 实证可构造，Probe.hx）。
	// ------------------------------------------------------------------

	/**
	 * 以 fakeOrig 为「原版通道」装真钩子、用 drive 驱动若干次 trace、
	 * 复原后返回观测结果。驱动期间的捕获槽增量由调用方用
	 * DiagLogCapture.mark/since 自取（驱动前 mark、返回后 since）。
	 * origCalls 收 fake orig 每次被调的原始 v 引用与 pos 两字段——
	 * 「v/pos 原样透传」与「orig 确实被调」的钉板。
	 */
	private function withHookedTrace(fakeOrigKind:String, drive:Void->Void):{escaped:Dynamic, origCalls:Array<Dynamic>} {
		var savedTrace:Dynamic = haxe.Log.trace;
		var origCalls:Array<Dynamic> = [];
		haxe.Log.trace = function(v:Dynamic, ?p:haxe.PosInfos):Void {
			origCalls.push({
				v: v,
				posFile: p == null ? null : p.fileName,
				posLine: p == null ? -1 : p.lineNumber,
				posNull: p == null
			});
			if (fakeOrigKind == "stringify") {
				// 原版 haxe.Log.trace 等价形：stringify 在前——敌意 toString
				// 对象走到这里必抛（issue #303「原版 haxe.Log.trace 对敌意
				// toString 本来就会抛」；eval Probe.hx 实证 Std.string 传播）
				Std.string(v);
			} else if (fakeOrigKind == "sentinel") {
				// 非 stringify 原因的原通道故障（原通道被换成第三方崩溃的
				// 形态）——钩子的转录落行与穿透契约不应依赖抛因
				throw "orig-channel-sentinel";
			}
			// "inert"：什么都不做——隔离面：任何逃出/缺失都记在自写面账上
		};
		var escaped:Dynamic = null;
		try {
			// 真接线本体（src/shim/DiagLog.hx:688 hookTrace——私有静态，
			// @:privateAccess 取用与 crashLines 调 itemToString 同先例）
			@:privateAccess DiagLog.hookTrace();
			drive();
		} catch (e:Dynamic) {
			escaped = e;
		}
		// 复原行在 try/catch 之后无条件执行（Haxe 无 finally）：hookTrace
		// 是字段赋值不会抛，驱动异常也已被 catch——复原永不跳过
		haxe.Log.trace = savedTrace;
		return {escaped: escaped, origCalls: origCalls};
	}

	private function makePos(file:String, line:Int):haxe.PosInfos {
		// eval 实证可字面量构造（Probe.hx）；className/methodName 钩子不读，
		// 但满字段更接近真实编译器注入形态
		return {fileName: file, lineNumber: line, className: "probe.Harness", methodName: "drive"};
	}

	// ------------------------------------------------------------------
	// 加固面一（issue 完成标准 1）：敌意 toString 夹具下——
	// 自写面不逃异常、占位行落盘、pos 保留
	// ------------------------------------------------------------------

	// 隔离面：inert orig（原通道不可能抛）——任何逃出的异常都出自我们自写的
	// Std.string 转录（issue 现状节「异常从我们的钩子里逃出」的逐字复现）。
	// 未修复红因：escape != null（实捕 "hostile-toString-blowup"，Probe2.hx
	// 实证）且捕获槽 0 行
	public function test_hostile_tostring_inert_orig_no_escape_placeholder_line_with_pos() {
		var pos = makePos("src/module/uitools/UIToolsModel.hx", 137);
		var mark = DiagLogCapture.mark();
		var r = withHookedTrace("inert", function() {
			haxe.Log.trace(new DiagLogTraceHostile(), pos);
		});
		var got = DiagLogCapture.since(mark);
		// issue #303：自写面不逃异常——trace 调用者不许收到诊断层制造的异常
		Assert.isTrue(r.escaped == null,
			"inert-orig 隔离面：钩子不许抛出任何异常（orig 不可能抛，逃出者必是自写面），实捕 " + Std.string(r.escaped));
		// issue #303：日志行不许丢——占位行落盘
		Assert.equals(1, got.length, "敌意对象也要落一行（诊断工具自己在故障对象上丢日志 = 诊断失明）");
		if (got.length == 1) {
			Assert.equals(DiagLog.LEVEL_INFO, got[0].level);
			Assert.equals(DiagLog.CAT_TRACE, got[0].category, "trace 转录行类别 trace（CAT_ 词表常量）");
			// issue #303 点名的占位文案形态（`<unstringable>`，agent 自决登记项）+
			// pos 照常落行（` @<file>:<line>` 后缀沿 DiagLog.hx:693 既有形态）
			Assert.equals("<unstringable> @src/module/uitools/UIToolsModel.hx:137", got[0].message,
				"占位 + pos 落行——占位文案取 issue 示例（PR 说明登记项），pos 不许丢");
		}
		// orig 原通道照常收到调用（v 原引用、pos 原样——inert 不抛，调用必然到达）
		Assert.equals(1, r.origCalls.length, "orig 被调一次");
	}

	// 组合面：stringify orig（原版原通道等价形）——同一敌意对象在 orig 上
	// 也抛。issue 边界逐字：orig 通道不吞不包，异常必须原样穿透；但落行
	// 是独立通道，不许因为 orig 抛了就丢（「日志行不许丢」无例外条款——
	// 真机上被 trace 的敌意对象在原版通道上必抛，若落行依赖 orig 不抛，
	// 占位行就是永远到不了的死代码）。
	// 未修复红因：捕获槽 0 行（transcription 在后、orig 先抛——Probe2.hx
	// 实证 lines=0）；escaped 断言修复前后都绿（现行实现异常同样穿透，
	// 只是出自自写面），本用例的守卫点是落行
	public function test_hostile_tostring_orig_throw_propagates_and_line_still_lands() {
		var pos = makePos("src/common/view/MaterialProxy.hx", 88);
		var mark = DiagLogCapture.mark();
		var r = withHookedTrace("stringify", function() {
			haxe.Log.trace(new DiagLogTraceHostile(), pos);
		});
		var got = DiagLogCapture.since(mark);
		// issue #303：orig 通道 throw 行为不变——透出的异常与 toString 自爆
		// 值逐字相等（吞掉/改写/包装任一样式都在此红）。Eval 实证 throw 串
		// 按值相等（Probe3.hx sentinel-eq=true）
		Assert.equals("hostile-toString-blowup", r.escaped,
			"原通道异常原样穿透——不吞不包（issue 修法边界：吞掉反而改行为、偏离原输出原样保留）");
		Assert.equals(1, r.origCalls.length, "orig 确实被调（穿透的是真通道的异常，不是自写面的）");
		// issue #303：即使 orig 抛出，占位行也已落盘
		Assert.equals(1, got.length, "orig 抛了行也不许丢——占位行必须先于穿透落盘（或接住重抛等价形）");
		if (got.length == 1) {
			Assert.equals(DiagLog.CAT_TRACE, got[0].category);
			Assert.equals("<unstringable> @src/common/view/MaterialProxy.hx:88", got[0].message,
				"占位 + pos——orig 抛出形态下落行内容不变");
		}
	}

	// 哨兵面：orig 因**非 stringify** 原因抛（原通道被替换成第三方崩溃
	// 实现、或宿主通道自身故障）——钩子落行与穿透契约不依赖抛因。
	// 未修复红因：捕获槽 0 行（同前：转录在 orig 之后永不执行）
	public function test_normal_value_orig_throws_unconditionally_line_lands_and_throw_propagates() {
		var pos = makePos("src/framework/net/protocol/Protocol.hx", 55);
		var mark = DiagLogCapture.mark();
		var r = withHookedTrace("sentinel", function() {
			haxe.Log.trace("normal-message", pos);
		});
		var got = DiagLogCapture.since(mark);
		Assert.equals("orig-channel-sentinel", r.escaped,
			"原通道任意异常原样穿透——钩子的守护只许罩自写面，不许波及原通道");
		// 正常值在 stringify 通道不抛——落行内容就是正常转录（不是占位），
		// 证明落行不依赖 orig 的生还
		Assert.equals(1, got.length, "orig 抛了正常行也照落");
		if (got.length == 1) {
			Assert.equals("normal-message @src/framework/net/protocol/Protocol.hx:55", got[0].message);
		}
	}

	// pos=null 退化形：占位行不带 pos 后缀（沿 DiagLog.hx:693 既有形态——
	// pos 为 null 时 where 为空串，正常值路径已由 Probe2.hx 实证
	// "no-pos" 裸消息）。未修复红因：escaped != null + 0 行
	public function test_hostile_tostring_null_pos_placeholder_without_pos_suffix() {
		var mark = DiagLogCapture.mark();
		var r = withHookedTrace("inert", function() {
			haxe.Log.trace(new DiagLogTraceHostile(), null);
		});
		var got = DiagLogCapture.since(mark);
		Assert.isTrue(r.escaped == null,
			"pos=null 敌意夹具下钩子不许抛，实捕 " + Std.string(r.escaped));
		Assert.equals(1, got.length, "pos=null 占位行照落");
		if (got.length == 1) {
			Assert.equals("<unstringable>", got[0].message,
				"pos=null 无 ` @file:line` 后缀（where 空串既有形态）");
		}
	}

	// ------------------------------------------------------------------
	// 加固面二（issue 完成标准 3）：正常对象 trace 逐字节不变——
	// 修复前后都应绿的零回归钉板。期望值出处：eval Probe.hx/Probe2.hx
	// 实证输出（逐枚标注）；Std.string 渲染是 eval 运行时行为，容器钉版
	// ------------------------------------------------------------------

	// 表驱动：值形态 × 转录字节。stringify orig（原版通道等价形）下驱动，
	// 同时钉 v/pos 原样透传（同引用/同 file/line——篡改通道在此红）
	public function test_normal_values_transcript_byte_exact_table() {
		var pos = makePos("src/FarmLite.hx", 499);
		var ex = new haxe.Exception("boom");
		var custom = new DiagLogTraceCustomToString();
		var cases:Array<{name:String, v:Dynamic, expectedMsg:String}> = [
			{
				// Probe.hx 实证：Std.string("plain")="plain"；Probe2.hx 实证
				// 落行形 `<msg> @<file>:<line>`
				name: "string", v: "plain",
				expectedMsg: "plain @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：Std.string(42)="42"
				name: "int", v: 42,
				expectedMsg: "42 @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：Std.string(1.5)="1.5"
				name: "float", v: 1.5,
				expectedMsg: "1.5 @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：Std.string(true)="true"
				name: "bool", v: true,
				expectedMsg: "true @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：Std.string(null)="null"
				name: "null", v: null,
				expectedMsg: "null @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：Std.string([1,"a",null])="[1,a,null]"
				name: "array", v: [1, "a", null],
				expectedMsg: "[1,a,null] @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：Std.string({a:1,b:"x"})="{a: 1, b: x}"
				// （eval 运行时对象渲染——字段序按声明序实证逐字）
				name: "anon-object", v: {a: 1, b: "x"},
				expectedMsg: "{a: 1, b: x} @src/FarmLite.hx:499"
			},
			{
				// Probe3.hx 实证：Std.string(new haxe.Exception("boom"))="boom"
				// （Exception.toString 只出 message——trace 错误对象是现场
				// 排障常态，不许触发占位）
				name: "exception", v: ex,
				expectedMsg: "boom @src/FarmLite.hx:499"
			},
			{
				// Probe.hx 实证：自定义 toString 生效（"custom-str"）——
				// 良性 toString 对象照常转录，占位只留给自爆者
				name: "custom-toString", v: custom,
				expectedMsg: "custom-str @src/FarmLite.hx:499"
			}
		];
		for (c in cases) {
			var expectedV:Dynamic = c.v;
			var mark = DiagLogCapture.mark();
			var r = withHookedTrace("stringify", function() {
				haxe.Log.trace(expectedV, pos);
			});
			var got = DiagLogCapture.since(mark);
			Assert.isTrue(r.escaped == null,
				'正常值 ${c.name} 钩子不抛（stringify 通道对正常值不抛），实捕 ' + Std.string(r.escaped));
			Assert.equals(1, got.length, '正常值 ${c.name} 恰落一行');
			if (got.length == 1) {
				Assert.equals(DiagLog.LEVEL_INFO, got[0].level, '正常值 ${c.name} 级别 INFO');
				Assert.equals(DiagLog.CAT_TRACE, got[0].category, '正常值 ${c.name} 类别 trace');
				Assert.equals(c.expectedMsg, got[0].message, '正常值 ${c.name} 逐字节不变（issue 完成标准 3 零回归）');
			}
			Assert.equals(1, r.origCalls.length, '正常值 ${c.name} orig 被调一次');
			if (r.origCalls.length == 1) {
				var call = r.origCalls[0];
				Assert.isTrue(call.v == expectedV,
					'正常值 ${c.name} v 原样透传（对象同引用/标量同值——篡改原始输出通道在此红）');
				Assert.equals("src/FarmLite.hx", call.posFile, '正常值 ${c.name} pos.fileName 原样透传');
				Assert.equals(499, call.posLine, '正常值 ${c.name} pos.lineNumber 原样透传');
			}
		}
	}

	// pos=null 正常值：裸消息无后缀（Probe2.hx 实证落行 "no-pos"）；
	// posNull 透传钉板
	public function test_normal_value_null_pos_no_suffix_and_pos_passed_null() {
		var mark = DiagLogCapture.mark();
		var r = withHookedTrace("stringify", function() {
			haxe.Log.trace("no-pos", null);
		});
		var got = DiagLogCapture.since(mark);
		Assert.isTrue(r.escaped == null);
		Assert.equals(1, got.length);
		if (got.length == 1) {
			Assert.equals("no-pos", got[0].message, "pos=null 无后缀（既有形态逐字保留）");
		}
		Assert.equals(1, r.origCalls.length);
		if (r.origCalls.length == 1) {
			Assert.isTrue(r.origCalls[0].posNull == true, "pos=null 原样透传到原通道（不是 undefined/缺省重组）");
		}
	}

	// 防御纵深不回归（issue #184 硬要求的既有语义——trace 行与网络行同一
	// 脱敏通道，DiagLog.hx 类头补录）：带凭据查询串的 trace 文本过
	// sanitizeUrl——非白名单打码、白名单 mod/act 保留；加固不许动这一面
	public function test_trace_line_sanitization_defense_in_depth() {
		var pos = makePos("src/FarmLite.hx", 100);
		var mark = DiagLogCapture.mark();
		var r = withHookedTrace("stringify", function() {
			haxe.Log.trace("GET mync.php?mod=user&act=run&farmKey=abc123&uinY=999", pos);
		});
		var got = DiagLogCapture.since(mark);
		Assert.isTrue(r.escaped == null);
		Assert.equals(1, got.length);
		if (got.length == 1) {
			Assert.equals("GET mync.php?mod=user&act=run&farmKey=***&uinY=*** @src/FarmLite.hx:100", got[0].message,
				"凭据键值打码、白名单保留（sanitizeUrl 通道不许被加固碰掉——farmKey 落盘即泄露）");
		}
	}
}

/** toString 自爆的敌意夹具（eval Probe.hx 实证：Std.string 调实例
 * toString 并原样传播 throw 值）——钉「自写面不逃异常 + 占位落行」的
 * 注入道具。与 DiagLogCrashTest 的 CrashTestHostileError 各自私有于
 * 本模块（不跨文件共享——模块路径扫描器按文件判重复，scan_module_paths）。 */
private class DiagLogTraceHostile {
	public function new() {}

	public function toString():String {
		throw "hostile-toString-blowup";
	}
}

/** 良性自定义 toString 夹具——证明占位只留给自爆者，正常 toString
 * 对象的转录逐字节不变（Probe.hx 实证 "custom-str"）。 */
private class DiagLogTraceCustomToString {
	public function new() {}

	public function toString():String {
		return "custom-str";
	}
}
