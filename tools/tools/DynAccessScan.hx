package tools;

import sys.io.File;
import sys.FileSystem;

/**
 * issue #182 类型感知机器门——脚本侧胶水：tools/scan_dyn_access.sh 的 Haxe
 * 半边（扫描 hxml 生成、差集判定收尾、首跑登记、注入自检编排）。判据纯逻辑
 * 在 tools.DynAccessVerdict（契约 test/tools/DynAccessVerdictTest.hx 钉死）；
 * 行变换复用 tools.CppTyperPlan（#61 cpp typer 同一 recipe）；宏扫描器在
 * tools.DynAccessMacro。本类只做「读文件 → 调被测件 → 写文件/打报告」，
 * 纯 std，bash 侧零依赖拉起：
 *
 *     haxe -cp tools --run tools.DynAccessScan plan <debug.hxml> <cppOutDir> <scan.hxml> [--self-check-only]
 *     haxe -cp tools --run tools.DynAccessScan judge <out.txt> <baseline.json>
 *     haxe -cp tools --run tools.DynAccessScan selfcheck <out.txt>
 *     haxe -cp tools --run tools.DynAccessScan register <out.txt>
 *     haxe -cp tools --run tools.DynAccessScan inject        （#262：写 ci-injection 临时件，stdout 打印仓库相对路径）
 *     haxe -cp tools --run tools.DynAccessScan ciinjection <out.txt> <baseline.json>
 *
 * plan：debug.hxml → cpp 扫描 hxml。CppTyperPlan.transform 的 body 原样用
 * （行变换同一 recipe），尾部两行（-cpp + include）换成本门的装配：
 * -cpp、-cp tools（宏模块在 classpath 上才拉得起）、-cp 自检 fixture 目录、
 * include 两个扫描根（src 与 tools/fixtures/dyn-access——同一次 typer 运行
 * 把两棵树都类型化，命中按 file 前缀归位分拣）、--macro install 挂扫描。
 * --self-check-only：include 只扫 fixture 树（自检独立小跑，不等全量）。
 *
 * judge：读扫描捕获文本。先过 CppTyperVerdict 的尾巴判据——尾巴不在＝
 * typer 未过全量（有 typer 错误时 include 树类型不全，部分树的命中缺失
 * 会把存量键全数推成 stale、差集假象），这是环境/形状错退 2，不进差集。
 * 尾巴在：src/ 前缀的命中进 DynAccessVerdict.judge 对基线，fixture 前缀的
 * 命中进 selfCheck 同判，两面都绿才退 0（同一次扫描的两份产物，互不埋）。
 * 基线外命中打 file:line 行退 1；stale「可摘」只提示不报红。基线文件缺失
 * 或 JSON 坏＝环境错退 2（登记账坏了比对不可信，静默当空基线会全量假红）。
 *
 * selfcheck：只吃 fixture 前缀命中对期望多重集（恰等判据）——自检独立小跑
 * （--self-check-only plan）的收尾。期望面写死在本类：fixture 文件与行号
 * 是契约（fixture 头注同钉，改动同步），判式单源不重复钉。
 *
 * register：src/ 前缀命中 → DynAccessVerdict.register → stringify 打印
 * （comment 由本类补登记账说明）。尾巴不在同样退 2——残树登记的基线是
 * 假干净账。首跑落地/再登记归 bash 侧写 tools/dyn-access-baseline.json。
 *
 * inject / ciinjection（// issue #262：scan_dyn_access.sh --ci-injection
 * 的两半，ci-gates.sh 门禁接线步的输入侧与判定侧）：inject 把临时注入件
 * 写进 src/（模板与注入笔期望面双钉在本类常量——注入件只添本文件的命中，
 * 不扰动其他模块的发射）；bash 半边在同一棵树上跑一次全量 typer 扫描后
 * 立刻删件（临时件勿入库，trap 兜底），ciinjection 把命中清单剥出两份
 * ——剥掉注入件命中即「净树面」（两次扫描的同一输入：typer 对独立新模块
 * 是确定性的，注入不改变其他文件的发射），全量即「注入后面」——喂
 * DynAccessVerdict.ciInjection 两腿判定（净树差集＝内容门本体；注入笔
 * 恰红＝差集有牙的证明），fixture 自检同跑（judge 模式同款，两面互不埋）。
 * 退出码约定：0 干净 / 1 命中（或自检红）/ 2 环境错。
 */
class DynAccessScan {
	/** 扫描面：src 树命中走差集基线，fixture 树命中走自检恰等——同一次
	 *  扫描两棵树都进 include（全量扫描不自检二分，命中按 file 前缀归位）。 */
	static inline final SRC_PREFIX:String = "src/";
	static inline final FIXTURE_PREFIX:String = "tools/fixtures/dyn-access/";

	/** #262 ci-injection 临时件的仓库相对路径（stdout 交给 bash 半边删——
	 *  路径单源在此，壳不重抄）。 */
	static inline final INJECT_FILE:String = "src/CiDynAccessInjectionTmp.hx";

	/** #262 注入笔期望面：临时件模板与期望五元组双钉于此（fixture 的
	 *  expectedFixtureHits 同款——改模板行布局必须同步本常量，行号进
	 *  恰等比较）。注入笔＝#178 修复前原形（Reflect.field 读 openfl 存取器
	 *  "graphics"——baseSprite 类上恒 null 的真闪退形状），fn=new（ctor），
	 *  在 INJECT_FILE 第 7 行。 */
	static final INJECT_HIT:DynAccessVerdict.DynAccessHit = {file: INJECT_FILE, line: 7, fn: "new", kind: "reflectGet", prop: "graphics"};

	/** 临时件模板：注入笔恰在第 7 行（INJECT_HIT.line 同钉）。 */
	static final INJECT_TEMPLATE:Array<String> = [
		"// tools/scan_dyn_access.sh --ci-injection 的临时注入件（issue #262",
		"// ci-gates.sh 门禁接线的注入自检——步侧生成/跑完即删/勿入库：一笔",
		"// 基线外 reflectGet 证明差集有牙）。注入笔在第 7 行、fn=new、",
		"// prop=graphics（#178 修复前原形）——行位是契约，改布局必须同步",
		"// tools.DynAccessScan 的 INJECT_HIT 常量（expectedFixtureHits 双钉同款）。",
		"class CiDynAccessInjectionTmp {",
		"\tpublic function new() { Reflect.field(this, \"graphics\"); }",
		"}",
	];

	/** 登记账说明（register 产物 _comment；swf-code-baseline.json 同形态）。 */
	static inline final BASELINE_COMMENT:String = "issue #182 差集登记账：键 file|fn|kind|prop（行号不进键，计数在值位）→ 登记计数。新增命中（基线外或超计数）报红；修掉存量只提示可摘。再登记：bash tools/scan_dyn_access.sh --register";

	static function main() {
		var args = Sys.args();
		if (args.length < 1) usage();
		switch (args[0]) {
			case "plan":
				if (args.length != 4 && args.length != 5) usage();
				if (args.length == 5 && args[4] != "--self-check-only") usage();
				plan(args[1], args[2], args[3], args.length == 5);
			case "judge":
				if (args.length != 3) usage();
				judge(args[1], args[2]);
			case "selfcheck":
				if (args.length != 2) usage();
				selfcheck(args[1]);
			case "register":
				if (args.length != 2) usage();
				register(args[1]);
			case "inject":
				if (args.length != 1) usage();
				inject();
			case "ciinjection":
				if (args.length != 3) usage();
				ciInjectionGate(args[1], args[2]);
			default:
				usage();
		}
	}

	static function usage():Void {
		Sys.stderr().writeString(
			"用法: haxe -cp tools --run tools.DynAccessScan plan <debug.hxml> <cppOutDir> <scan.hxml> [--self-check-only]\n"
			+ "      haxe -cp tools --run tools.DynAccessScan judge <out.txt> <baseline.json>\n"
			+ "      haxe -cp tools --run tools.DynAccessScan selfcheck <out.txt>\n"
			+ "      haxe -cp tools --run tools.DynAccessScan register <out.txt>\n"
			+ "      haxe -cp tools --run tools.DynAccessScan inject\n"
			+ "      haxe -cp tools --run tools.DynAccessScan ciinjection <out.txt> <baseline.json>\n");
		Sys.exit(2);
	}

	// ---- plan：扫描 hxml 装配 ----

	static function plan(debugHxml:String, cppOutDir:String, scanHxml:String, selfCheckOnly:Bool):Void {
		if (!FileSystem.exists(debugHxml)) {
			Sys.stderr().writeString("scan_dyn_access: 找不到 " + debugHxml + "\n");
			Sys.exit(2);
		}
		var lines = File.getContent(debugHxml).split("\n");
		if (lines.length > 0 && lines[lines.length - 1] == "") lines.pop(); // 尾换行
		var transformed = CppTyperPlan.transform(lines, cppOutDir);
		// transform 尾部固定两行（-cpp 与 include，契约钉死）——body 原样保留，
		// 尾两行换本门装配（include 扫描根与 install 挂点是本门自己的形状）
		var body = transformed.slice(0, transformed.length - 2);
		var out = body.concat([
			"-cpp " + cppOutDir,
			"-cp tools",
			"-cp tools/fixtures/dyn-access",
			selfCheckOnly
				? "--macro include('', true, ['mx.core.mx_internal'], ['tools/fixtures/dyn-access'])"
				: "--macro include('', true, ['mx.core.mx_internal'], ['src', 'tools/fixtures/dyn-access'])",
			"--macro tools.DynAccessMacro.install(['src/', 'tools/fixtures/dyn-access/'])",
		]);
		File.saveContent(scanHxml, out.join("\n") + "\n");
	}

	// ---- 共用：捕获文本 → 校验 + 分桶 ----

	/**
	 * 读扫描输出并做两道前置校验（尾巴 + 命中行解析），按 file 前缀把命中
	 * 分进 src/fixture 两桶。校验不过即 Sys.exit——各子命令共用，出口语义
	 * 统一：尾巴不在/命中行坏/文件缺＝环境错退 2。
	 */
	static function loadHits(outFile:String):{src:Array<DynAccessVerdict.DynAccessHit>, fixture:Array<DynAccessVerdict.DynAccessHit>, output:String} {
		if (!FileSystem.exists(outFile)) {
			Sys.stderr().writeString("scan_dyn_access: 找不到扫描输出 " + outFile + "\n");
			Sys.exit(2);
		}
		var output = File.getContent(outFile);
		var tail = CppTyperVerdict.judge(output);
		if (!tail.tailFound) {
			Sys.println("scan_dyn_access: FAIL —— cpp typer 未过全量（判据尾巴不在）：typer 错误没清时 include 树"
				+ "类型不全，部分树的命中缺失会把存量键全数推成可摘、差集是假象——本门拒绝在残树上判定（环境错退 2）。"
				+ "先过 bash tools/scan_cpp_typer.sh 把类型层修绿再来。输出尾部：");
			var lines = output.split("\n");
			var from = lines.length > 20 ? lines.length - 20 : 0;
			for (i in from...lines.length) Sys.println(lines[i]);
			Sys.exit(2);
		}
		var hits:Array<DynAccessVerdict.DynAccessHit> = null;
		try {
			hits = DynAccessVerdict.parseHits(output);
		} catch (e:Dynamic) {
			// 宏自己的输出通道坏了——静默跳过=丢命中=假绿，失败方向一致走环境错
			Sys.stderr().writeString("scan_dyn_access: 命中行解析失败（宏输出通道损坏）：" + Std.string(e) + "\n");
			Sys.exit(2);
		}
		var srcHits:Array<DynAccessVerdict.DynAccessHit> = [];
		var fixtureHits:Array<DynAccessVerdict.DynAccessHit> = [];
		for (hit in hits) {
			if (StringTools.startsWith(hit.file, FIXTURE_PREFIX)) {
				fixtureHits.push(hit);
			} else if (StringTools.startsWith(hit.file, SRC_PREFIX)) {
				srcHits.push(hit);
			} else {
				// install 的 scopes 与分拣前缀是同一对常量：出现第三前缀＝装配
				// 漂移（命中会静默落出判定面=假绿），失败方向一致走环境错
				Sys.stderr().writeString("scan_dyn_access: 命中落在作用域外（装配漂移，命中会落出判定面）："
					+ hit.file + ":" + hit.line + "\n");
				Sys.exit(2);
			}
		}
		return {src: srcHits, fixture: fixtureHits, output: output};
	}

	// ---- judge：差集 + 自检（全量扫描收尾，两面互不埋） ----

	static function judge(outFile:String, baselineFile:String):Void {
		var loaded = loadHits(outFile);
		if (!FileSystem.exists(baselineFile)) {
			Sys.stderr().writeString("scan_dyn_access: 找不到基线 " + baselineFile + "（首跑先 bash tools/scan_dyn_access.sh --register 登记）\n");
			Sys.exit(2);
		}
		var baselineJson = File.getContent(baselineFile);
		var judgement:DynAccessVerdict.DynAccessJudgement = null;
		try {
			judgement = DynAccessVerdict.judge(loaded.src, baselineJson);
		} catch (e:Dynamic) {
			Sys.stderr().writeString("scan_dyn_access: 基线判定失败（登记账损坏不可信）：" + Std.string(e) + "\n");
			Sys.exit(2);
		}
		var sc = DynAccessVerdict.selfCheck(loaded.fixture, expectedFixtureHits());

		for (stale in judgement.stale) {
			Sys.println("scan_dyn_access: 可摘 " + stale.key + "（登记 " + stale.baselineCount + " 条，现存 "
				+ stale.currentCount + " 条——修掉存量不报红，基线该摘时可 --register 再登记）");
		}

		var fail = false;
		if (!judgement.pass) {
			fail = true;
			Sys.println("scan_dyn_access: FAIL —— 基线外 Dynamic/Reflect 存取器访问 " + judgement.newHits.length
				+ " 条（hxcpp 真机闪退族 #177/#178：写抛 Invalid field、读恒 null——分流见 CLAUDE.md"
				+ "「禁止 Dynamic 接收者的字段裸写」三选一；确认是误登的新形态才准进基线）：");
			for (hit in judgement.newHits) {
				Sys.println("  " + hit.file + ":" + hit.line + " " + hit.kind + " " + hit.prop + "（" + hit.fn + "）");
			}
		}
		if (!sc.pass) {
			fail = true;
			Sys.println("scan_dyn_access: FAIL —— 注入自检红（门没牙或误伤，扫描面本身不可信）："
				+ selfCheckReport(sc));
		}
		if (!fail) {
			Sys.println("scan_dyn_access: PASS —— src 命中全在基线（" + loaded.src.length + " 条），注入自检恰等（两红样本红、绿样本绿）");
			Sys.exit(0);
		}
		Sys.exit(1);
	}

	// ---- selfcheck：fixture 小跑收尾 ----

	static function selfcheck(outFile:String):Void {
		var loaded = loadHits(outFile);
		var sc = DynAccessVerdict.selfCheck(loaded.fixture, expectedFixtureHits());
		if (sc.pass) {
			Sys.println("scan_dyn_access: 自检 PASS —— 红样本恰红、绿样本零命中（多重集恰等）");
			Sys.exit(0);
		}
		Sys.println("scan_dyn_access: 自检 FAIL —— " + selfCheckReport(sc));
		Sys.exit(1);
	}

	static function selfCheckReport(sc:DynAccessVerdict.DynAccessSelfCheck):String {
		var parts:Array<String> = [];
		for (hit in sc.missing) {
			parts.push("缺 " + hit.file + ":" + hit.line + " " + hit.kind + " " + hit.prop + "（红样本没红＝门没牙）");
		}
		for (hit in sc.extra) {
			parts.push("多 " + hit.file + ":" + hit.line + " " + hit.kind + " " + hit.prop + "（绿样本命中/红样本多报＝门误伤）");
		}
		return parts.join("；");
	}

	/** 自检期望面：fixture 文件与行号是契约（fixture 头注同钉，改动同步）。
	 *  三个红样本（#177 原形 dynWrite、#178 原形 reflectGet、反射写半边
	 *  reflectSet——issue 点名前两枚，第三枚补 (b) 面分支覆盖）；绿样本
	 *  GreenCastWrite 必须零命中（不进期望面即含此义——恰等判据下它命中
	 *  就是 extra）。 */
	static function expectedFixtureHits():Array<DynAccessVerdict.DynAccessHit> {
		return [
			{file: FIXTURE_PREFIX + "RedDynWrite.hx", line: 10, fn: "new", kind: "dynWrite", prop: "width"},
			{file: FIXTURE_PREFIX + "RedReflectField.hx", line: 11, fn: "drawBackGround", kind: "reflectGet", prop: "graphics"},
			{file: FIXTURE_PREFIX + "RedReflectSetField.hx", line: 10, fn: "paint", kind: "reflectSet", prop: "width"},
		];
	}

	// ---- register：首跑登记 ----

	static function register(outFile:String):Void {
		var loaded = loadHits(outFile);
		var doc = DynAccessVerdict.register(loaded.src);
		doc.comment = BASELINE_COMMENT;
		Sys.println(DynAccessVerdict.stringifyBaseline(doc));
		Sys.exit(0);
	}

	// ---- inject / ciinjection：#262 ci-gates.sh 门禁接线步的两半 ----

	/** 写临时注入件（stdout 打印仓库相对路径——bash 半边凭它删，路径不重抄）。
	 *  临时件勿入库：只在 --ci-injection 扫描期间存在，bash 半边跑完即删。 */
	static function inject():Void {
		File.saveContent(INJECT_FILE, INJECT_TEMPLATE.join("\n") + "\n");
		Sys.println(INJECT_FILE);
	}

	/** ci-injection 收尾：一次全量扫描的命中清单剥两份（注入件命中剥出即
	 *  净树面）喂 ciInjection 两腿判定，fixture 自检同跑。 */
	static function ciInjectionGate(outFile:String, baselineFile:String):Void {
		var loaded = loadHits(outFile);
		if (!FileSystem.exists(baselineFile)) {
			Sys.stderr().writeString("scan_dyn_access: 找不到基线 " + baselineFile + "（首跑先 bash tools/scan_dyn_access.sh --register 登记）\n");
			Sys.exit(2);
		}
		var baselineJson = File.getContent(baselineFile);
		var clean = [for (hit in loaded.src) if (hit.file != INJECT_FILE) hit];
		var check = DynAccessVerdict.ciInjection(clean, loaded.src, baselineJson, INJECT_HIT);
		for (line in check.lines) {
			Sys.println("scan_dyn_access: " + line);
		}
		// fixture 自检同跑（judge 模式同款：宏发射面漂移不该只有注入笔这一处能抓）
		var fix = DynAccessVerdict.selfCheck(loaded.fixture, expectedFixtureHits());
		if (!fix.pass) {
			Sys.println("scan_dyn_access: FAIL —— 注入自检红（门没牙或误伤，扫描面本身不可信）："
				+ selfCheckReport(fix));
			Sys.exit(1);
		}
		if (!check.pass) {
			Sys.println("scan_dyn_access: FAIL —— ci-injection 红（定位行见上：净树不绿/注入笔没红/多红——内容门直接红）");
			Sys.exit(1);
		}
		Sys.println("scan_dyn_access: PASS —— 净树差集零基线外/零超计数（" + clean.length
			+ " 条命中全在基线），注入笔恰红证明差集有牙");
		Sys.exit(0);
	}
}
