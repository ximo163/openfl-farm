package shim;

import support.DiagLogCapture;
import utest.Assert;

/**
 * DiagLog.assetLibraryFailed 的自写面守护（issue #355 write-tests 阶段，
 * 对未修复实现失败——红因逐测试方法注释）。
 *
 * 被测是谁：`DiagLog.assetLibraryFailed` 打点入口**本体**
 * （src/shim/DiagLog.hx:619-626，不是复刻品）。平台胶水，原版没有——需求
 * 出处一律 // issue #355（本类不是翻译，无 legacy 依据；占位文案与守护
 * 边界的先例出处 // issue #303）。
 *
 * issue 原文的缺口（follow-up #317 一手记录 + 代码核实）：库加载失败打点
 * 里的 `Std.string(err)` 裸调（src/shim/DiagLog.hx:624）——与 #303
 * （hookTrace 守护，已合并）同族但 #303 明确只限 hookTrace 面。Std.string
 * 会调实例 toString 且异常原样传播（write-tests 容器 Probe.hx eval 实证：
 * 敌意 toString 的 throw 串逐字传出、custom toString 生效）。err 的
 * toString 自爆时：异常从诊断层逃出（打点调用者本来只想留一行痕，却收到
 * 诊断层制造的异常），且该行日志丢失——诊断工具自己在故障对象上丢日志 =
 * 诊断失明。风险低于 trace 面（err 来自 openfl/lime 加载链而非任意游戏
 * 对象）但同形缺口，issue 判定「做，风险低但修法一行级」。
 *
 * issue 的修法边界（照 #303 守护边界同款）：
 * - 只包**钩子自写面**（`Std.string` + `log` 行）：try/catch 包住
 *   Std.string(err)，失败记占位 `<unstringable>`（issue #303 落地的先例
 *   措辞，issue #355 点名「与 hookTrace 的占位文案保持一致」）+ 照常落行
 *   ——**日志行不许丢**；
 * - 原始异常语义不动：若 openfl 加载链自己对 err 有 throw 路径，那是它的
 *   行为，不吞——assetLibraryFailed 对 err 只读不写、无穿透通道，本测试
 *   的「不波及」面即「守护不许吞/改写自写面之外的任何东西」。
 *
 * eval 可观测性的关键设计（为什么未修复实现红在两段，缺一不可）：
 * - 「落盘」的 eval 观测面 = support/DiagLogCapture 捕获缝（注册期换装，
 *   机制与实证见其类头与 DiagLogCrashTest.hx 类头）；
 * - **未修复实现的双重红因**：其一，assetLibraryFailed 首行 ioOn 闸在
 *   eval 编译期恒 false（src/shim/DiagLog.hx:443），打点整体早退——
 *   守护加固后的 WARN 行若仍被闸挡在 eval 之外，本行为契约无从验证；
 *   捕获缝类头明文「捕获槽里只会出现**特意不设 ioOn 闸**的调用」即此
 *   通道的设计用途（崩溃漏斗先例 #275：真正不能丢的诊断行不该被单测
 *   关停闸掉——库加载失败 WARN 行同属「真机黑屏现场的关键留痕」家族，
 *   且 eval 侧零副作用：log 被换装成纯记录、clearPendingOfLibrary 的
 *   Map 在 eval 无入表源、本函数不碰 Timer）。其二，即使行可达，无守护
 *   的 Std.string(err) 在敌意夹具下照样逃出+丢行。实现机制不钉（闸的
 *   挪法/包法 implement 自决），钉的只有行为：行落捕获槽、占位文案、
 *   逐字节零回归；
 * - 接线面诚实声明（不进本门、本单也不动）：SymbolClass.hx:581 的**原版
 *   trace**（`trace("SymbolClass: 库加载失败 …" + Std.string(err))`）排
 *   在 assetLibraryFailed 打点之前——真机上敌意 err 会先炸在那行原版
 *   trace 上（原样保留是 #303 刻意语义：trace 钩子转录占位行后原样穿
 *   透），随后 guardNative 记 CAT_CRASH 重抛。那是原版行为与崩溃钩子的
 *   覆盖面，不是本单要改的东西；本测试与 DiagLogCrashTest 驱动 reportCrash
 *   入口同款，直调 DiagLog.assetLibraryFailed 入口钉打点本体契约。
 *
 * 字节级期望值的出处：write-tests 容器 Probe.hx 的 eval 实证输出（逐枚
 * 标注）；行格式 `SymbolClass library load failed <id> (<err>)` 锚定现行
 * 实现 src/shim/DiagLog.hx:624 原样（issue 完成标准 2「正常 err 的打点
 * 行为逐字节不变」——格式一字不许动）；占位文案 `<unstringable>` 出处
 * issue #303/#355。
 *
 * 未修复实现的红因：ioOn 闸早退 → 捕获槽恒 0 行 → 全部行断言红（敌意与
 * 正常用例同红）；「不逃异常」断言在未修复实现上因早退而空转通过，真正
 * 的守卫点是落行——与 DiagLogTraceTest 类头「守卫点是落行」同形。
 *
 * 不进本门的面：sys 真落盘/html5 console 镜像（归既有 #184 通道）；
 * pendingAssets 摘表簿记（ioOn 闸下 eval 无入表源，非本单钉板面）；
 * SymbolClass 接线（既有 #184 接线，非本单改动）；err 文本的 sanitizeUrl
 * 脱敏面（现行实现不过脱敏，issue #355 零回归逐字节钉死现状——与 trace/
 * crash 两通道的防御纵深不一致处另行登记，不进本单范围）。
 */
class DiagLogAssetTest {
	public function new() {}

	// ------------------------------------------------------------------
	// 加固面（issue 完成标准 1）：敌意 toString 夹具下——assetLibraryFailed
	// 打点不逃异常、占位行落盘
	// ------------------------------------------------------------------

	// issue #355：敌意 err（toString 自爆）下打点不许逃出任何异常——调用处
	// （SymbolClass onError 闭包）本来只想留一行痕，不许收到诊断层制造的
	// 异常；占位行 `<unstringable>` 照常落盘（「日志行不许丢」——诊断工具
	// 自己在故障对象上丢日志 = 诊断失明，#303 同形语义）。
	// 未修复红因：ioOn 闸早退捕获槽 0 行；闸挪开后无守护则 escaped 实捕
	// "hostile-err-blowup"（Probe.hx 实证 Std.string 原样传播）且捕获槽
	// 仍 0 行
	public function test_hostile_err_no_escape_and_placeholder_line_lands() {
		var mark = DiagLogCapture.mark();
		var escaped:Dynamic = null;
		try {
			DiagLog.assetLibraryFailed("water_v_5", new DiagLogAssetHostileErr());
		} catch (e:Dynamic) {
			escaped = e;
		}
		var got = DiagLogCapture.since(mark);
		// issue #355：不逃异常
		Assert.isTrue(escaped == null,
			"敌意 err 下 assetLibraryFailed 不许抛出任何异常（异常逃出 = 诊断层制造新异常），实捕 " + Std.string(escaped));
		// issue #355：占位行落盘——占位文案与 hookTrace 先例逐字一致（#303）
		Assert.equals(1, got.length, "敌意 err 也要落一行（占位行照常落盘，日志行不许丢）");
		if (got.length == 1) {
			Assert.equals(DiagLog.LEVEL_WARN, got[0].level,
				"库加载失败行级别 WARN（src/shim/DiagLog.hx:624 现行级别，逐字节不变面含级别路由）");
			Assert.equals(DiagLog.CAT_ASSET, got[0].category,
				"库加载失败行类别 asset（CAT_ 词表常量，素材看门狗同族）");
			Assert.equals("SymbolClass library load failed water_v_5 (<unstringable>)", got[0].message,
				"占位 `<unstringable>` 进 err 括号位（issue #355 点名与 hookTrace 占位文案一致——#303 落地措辞），行格式其余部分逐字不动");
		}
	}

	// 状态隔离组合面：敌意 err 之后同会话后续打点不许被毒化——守护若把
	// 吞掉的异常状态留在静态面（若实现走歪路）或让第二次调用连带静默，
	// 第二行就丢了。两行按序落盘：占位行在前、正常行在后。
	// 未修复红因：捕获槽 0 行（ioOn 闸）
	public function test_hostile_err_does_not_poison_subsequent_lines() {
		var mark = DiagLogCapture.mark();
		var escaped:Dynamic = null;
		try {
			DiagLog.assetLibraryFailed("shop_v_7", new DiagLogAssetHostileErr());
			DiagLog.assetLibraryFailed("pool_v_13", "out of memory");
		} catch (e:Dynamic) {
			escaped = e;
		}
		var got = DiagLogCapture.since(mark);
		Assert.isTrue(escaped == null,
			"敌意+正常连打全程不许抛，实捕 " + Std.string(escaped));
		Assert.equals(2, got.length, "敌意行与后续正常行各落一条——敌意不许吞掉/毒化后续行");
		if (got.length == 2) {
			Assert.equals("SymbolClass library load failed shop_v_7 (<unstringable>)", got[0].message,
				"前条占位行");
			Assert.equals("SymbolClass library load failed pool_v_13 (out of memory)", got[1].message,
				"后条正常行逐字节不变——占位只是敌意 err 的替身，不是状态");
		}
	}

	// ------------------------------------------------------------------
	// 零回归面（issue 完成标准 2）：正常 err 的打点行为逐字节不变。
	// 行格式出处 src/shim/DiagLog.hx:624 现行实现原样：
	// "SymbolClass library load failed " + libraryId + " (" + Std.string(err) + ")"
	// ------------------------------------------------------------------

	// 表驱动：err 形态 × 落行字节。Std.string 渲染为 eval 运行时行为，
	// write-tests 容器 Probe.hx 逐枚实证（容器钉版）。libraryId 用
	// libraries.xml 真实库名——加载链 err 的现场形态
	public function test_normal_err_byte_exact_table() {
		var cases:Array<{name:String, id:String, err:Dynamic, expected:String}> = [
			{
				// Probe.hx 实证：Std.string("out of memory")="out of memory"；
				// lime/openfl 加载链错误文本的常见形态（Future onError 的
				// 字符串错误）
				name: "string", id: "water_v_5", err: "out of memory",
				expected: "SymbolClass library load failed water_v_5 (out of memory)"
			},
			{
				// Probe.hx 实证：Std.string(404)="404"
				name: "int", id: "pool_v_13", err: 404,
				expected: "SymbolClass library load failed pool_v_13 (404)"
			},
			{
				// Probe.hx 实证：Std.string(null)="null"——err 缺位（onError
				// 拿不到错误对象的退化形）也照常落行，不许当敌意处理
				name: "null", id: "shop_v_7", err: null,
				expected: "SymbolClass library load failed shop_v_7 (null)"
			},
			{
				// Probe.hx 实证：Std.string(new haxe.Exception("loadLibrary failed"))
				// ="loadLibrary failed"（Exception.toString 只出 message）——
				// 错误对象照转录，不触发占位（占位只留给自爆者）
				name: "exception", id: "farmui_full_v_40", err: new haxe.Exception("loadLibrary failed"),
				expected: "SymbolClass library load failed farmui_full_v_40 (loadLibrary failed)"
			},
			{
				// Probe.hx 实证：良性自定义 toString 生效（"custom-err-str"）——
				// 占位只留给 toString 自爆者，良性 toString 逐字节照转
				name: "custom-toString", id: "Crop_1_0", err: new DiagLogAssetCustomErr(),
				expected: "SymbolClass library load failed Crop_1_0 (custom-err-str)"
			}
		];
		for (c in cases) {
			var mark = DiagLogCapture.mark();
			var escaped:Dynamic = null;
			try {
				DiagLog.assetLibraryFailed(c.id, c.err);
			} catch (e:Dynamic) {
				escaped = e;
			}
			var got = DiagLogCapture.since(mark);
			Assert.isTrue(escaped == null,
				'正常 err ${c.name} 打点不抛（守护只罩自写面，正常路径零干预），实捕 ' + Std.string(escaped));
			Assert.equals(1, got.length, '正常 err ${c.name} 恰落一行');
			if (got.length == 1) {
				Assert.equals(DiagLog.LEVEL_WARN, got[0].level, '正常 err ${c.name} 级别 WARN 不变');
				Assert.equals(DiagLog.CAT_ASSET, got[0].category, '正常 err ${c.name} 类别 asset 不变');
				Assert.equals(c.expected, got[0].message,
					'正常 err ${c.name} 逐字节不变（issue 完成标准 2 零回归——格式库名括号渲染一字不动）');
			}
		}
	}
}

/** toString 自爆的敌意 err 夹具（write-tests 容器 Probe.hx eval 实证：
 * Std.string 调实例 toString 并原样传播 throw 串 "hostile-err-blowup"）——
 * 钉「自写面不逃异常 + 占位落行」的注入道具。与 DiagLogTraceTest 的
 * DiagLogTraceHostile、DiagLogCrashTest 的 CrashTestHostileError 各自
 * 私有于本模块（不跨文件共享——模块路径扫描器按文件判重复，
 * scan_module_paths）。 */
private class DiagLogAssetHostileErr {
	public function new() {}

	public function toString():String {
		throw "hostile-err-blowup";
	}
}

/** 良性自定义 toString 的 err 夹具——证明占位只留给自爆者，正常
 * toString 对象的转录逐字节不变（Probe.hx 实证 "custom-err-str"）。 */
private class DiagLogAssetCustomErr {
	public function new() {}

	public function toString():String {
		return "custom-err-str";
	}
}
