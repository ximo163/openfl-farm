package tools;

import tools.DynAccessVerdict.DynAccessBaseline;
import tools.DynAccessVerdict.DynAccessHit;
import utest.Assert;

/**
 * issue #182 类型感知机器门——判据纯逻辑（tools.DynAccessVerdict）的契约
 * 测试（write-tests 阶段对 stub 失败）。被测类只做扫描行解析/键生成/
 * 差集判定/基线形状/自检判据，不读文件、不起进程、不碰 typed AST——
 * 宏扫描器（同一次 typer 运行挂 --macro 遍历 TypedExpr）、基线登记
 * tools/dyn-access-baseline.json、入口 tools/scan_dyn_access.sh 与自检
 * fixture 按 issue 走 implement 阶段。stub 在 tools/tools/
 * DynAccessVerdict.hx（「stub 归树」规矩，implement 原地填充）。
 *
 * 期望值出处（原版没有的工具——机器门收口，无 legacy 对应物）：
 * - 判据语义（差集报红打印 file:line、基线条目消失只提示「可摘」不报红、
 *   键对行号漂移稳健、计数语义、注入自检、退出码约定 0/1/2）：
 *   // issue #182。争议点裁决（键形态=file|fn|kind|prop 四段 + 计数放
 *   基线值位；Dynamic 读存取器未实证不纳入；非存取器名不纳入）已在被测
 *   类头登记。
 * - 红样本形状＝修复前原形：#177 src/common/view/floating/
 *   AddMoneyFloating.hx ctor 的 `addValue.width = 100`（61e75388/#186
 *   修复前是 `this._addAddAnimation.addValueBox.addValue.width = 100`
 *   的 Dynamic 链裸写，hxcpp 抛 Invalid field:width）；#178
 *   src/com/qzone/qui/containers/Container.hx drawBackGround 的
 *   `Reflect.field(this.content, "graphics")`（cf384072/#188 修复前，
 *   hxcpp 恒 null）。绿样本 `cast(addValue, TextField).width = 100`
 *   （强类型 FInstance 写，不进扫描面）：// issue #182 注入自检节原文。
 * - 扫描输出混排形态（typer 错误定位行 + Build.xml 回显 + hxcpp 未装
 *   判据尾巴两常量，中间夹宏的命中行）：// issue #61 的
 *   test/fixtures/cpp-typer-*.txt 实测形状（scan_cpp_typer.sh 2>&1 合并
 *   捕获）；命中行格式 DYN-ACCESS|file|line|fn|kind|prop＝// issue #182
 *   判式单源约定（tools.DynAccessVerdict.HIT_PREFIX）。
 * - 差集「可摘」登记账形态：tools/swf-code-baseline.json（#65）；基线
 *   JSON 报错/确定性序列化语义（坏 JSON 必炸消息含 JSON、缺省、键升序
 *   紧凑无空白）：tools.BaselineFile 先例（#57）。
 * - 同族存量命中样例 src/module/water/WaterController.hx:366
 *   `m_view.x =`（fn initialze 的原版拼写、#62 修复前）：
 *   test/fixtures/water-controller-pre-fix.hx（#63 门 fixture）。
 */
class DynAccessVerdictTest {
	// 样本面（红样本=修复前原形，出处类头）：
	static final FILE_177:String = "src/common/view/floating/AddMoneyFloating.hx";
	static final FILE_178:String = "src/com/qzone/qui/containers/Container.hx";
	// 自检 fixture 布局建议（issue 原文「注入样本放扫描器自己的 fixture
	// 目录，不进 src」——implement 侧落 tools/fixtures/dyn-access/）：
	static final FIX_RED_WRITE:String = "tools/fixtures/dyn-access/red-dyn-write.hx";
	static final FIX_RED_REFLECT:String = "tools/fixtures/dyn-access/red-reflect-field.hx";
	static final FIX_GREEN_CAST:String = "tools/fixtures/dyn-access/green-cast-write.hx";

	public function new() {}

	// ---- parseHits：捕获文本 → 命中清单 ----

	function test_parseHits_extracts_only_dyn_access_lines() {
		// typer 运行 2>&1 合并捕获的形态（#61 实测形状）：Build.xml 回显、
		// typer 错误定位行、hxcpp 未装判据尾巴，中间夹宏按 HIT_PREFIX 打的
		// 命中行——判式只认前缀行，其余一律不计
		var scanOutput = [
			"haxelib run hxcpp Build.xml", // Build.xml 回显（stdout）
			"src/FS_02_1_2.hx:14: characters 12-16 : On static platforms, null can't be used as basic type Int", // typer 错误定位行
			"DYN-ACCESS|" + FILE_177 + "|35|new|dynWrite|width", // #177 修复前原形
			"DYN-ACCESS|" + FILE_178 + "|107|drawBackGround|reflectGet|graphics", // #178 修复前原形
			"DYN-ACCESS|src/W.hx|9|apply|reflectSet|width", // (b) 面的 Reflect.setField
			"Error: Library hxcpp is not installed", // 判据尾巴（#61）
			"Error: Build failed"
		].join("\n");
		Assert.equals("DYN-ACCESS|", DynAccessVerdict.HIT_PREFIX, "前缀常量与行格式判式单源");
		var hits = DynAccessVerdict.parseHits(scanOutput);
		Assert.equals(3, hits.length);
		Assert.equals(FILE_177, hits[0].file);
		Assert.equals(35, hits[0].line);
		Assert.equals("new", hits[0].fn);
		Assert.equals("dynWrite", hits[0].kind);
		Assert.equals("width", hits[0].prop);
		Assert.equals(FILE_178, hits[1].file);
		Assert.equals(107, hits[1].line);
		Assert.equals("drawBackGround", hits[1].fn);
		Assert.equals("reflectGet", hits[1].kind);
		Assert.equals("graphics", hits[1].prop);
		Assert.equals("src/W.hx", hits[2].file);
		Assert.equals("reflectSet", hits[2].kind);
		Assert.equals("width", hits[2].prop);
	}

	function test_parseHits_no_hits_text_is_empty() {
		// 空输出、只有判据尾巴的文本：零命中（尾巴两常量不是命中行）
		Assert.equals(0, DynAccessVerdict.parseHits("").length);
		Assert.equals(0, DynAccessVerdict.parseHits("Error: Library hxcpp is not installed\nError: Build failed\n").length);
	}

	function test_parseHits_preserves_text_order_and_duplicates() {
		// 输出序=文本序，不去重不排序（多重集：同键两条命中各算各的，计数
		// 差集靠它——排序发生在 judge 的报告面，不在解析面）；行序故意倒着
		// 喂（9 → 4 → 9），解析面不许顺手排
		var hits = DynAccessVerdict.parseHits("DYN-ACCESS|src/A.hx|9|show|dynWrite|width\n"
			+ "DYN-ACCESS|src/A.hx|4|show|dynWrite|width\n"
			+ "DYN-ACCESS|src/A.hx|9|show|dynWrite|width\n");
		Assert.equals(3, hits.length);
		Assert.equals(9, hits[0].line);
		Assert.equals(4, hits[1].line);
		Assert.equals(9, hits[2].line);
	}

	function test_parseHits_trims_line_before_prefix_check() {
		// 行文本先 trim 再判前缀：尾随空白/CR 不进末段（prop 带 \r 会让键
		// 静默漂移成假可摘——通道细节钉死）；行首空白同样放行
		var hits = DynAccessVerdict.parseHits("DYN-ACCESS|src/A.hx|3|start|reflectGet|graphics \n"
			+ "   DYN-ACCESS|src/A.hx|4|start|dynWrite|width\n");
		Assert.equals(2, hits.length);
		Assert.equals("graphics", hits[0].prop);
		Assert.equals("width", hits[1].prop);
	}

	function test_parseHits_malformed_hit_line_throws() {
		// 对照组（stub 阶段红）：合法行先过
		Assert.equals(1, DynAccessVerdict.parseHits("DYN-ACCESS|src/A.hx|5|show|dynWrite|width\n").length);
		// 坏命中行必须抛：通道是宏自己的输出，静默跳过=丢命中=假绿
		// （失败方向一致——通道坏走壳侧环境错退 2）
		var rows:Array<{src:String, line:String}> = [
			{src: "段数不足", line: "DYN-ACCESS|src/A.hx|5|show|dynWrite"},
			{src: "段数过多", line: "DYN-ACCESS|src/A.hx|5|show|dynWrite|width|extra"},
			{src: "行号非整数", line: "DYN-ACCESS|src/A.hx|x|show|dynWrite|width"},
			{src: "行号带尾巴（Std.parseInt 前缀陷阱）", line: "DYN-ACCESS|src/A.hx|5x|show|dynWrite|width"},
			{src: "行号 0（1 基）", line: "DYN-ACCESS|src/A.hx|0|show|dynWrite|width"},
			{src: "行号负数", line: "DYN-ACCESS|src/A.hx|-3|show|dynWrite|width"},
			{src: "file 空段", line: "DYN-ACCESS||5|show|dynWrite|width"},
			{src: "fn 空段", line: "DYN-ACCESS|src/A.hx|5||dynWrite|width"},
			{src: "kind 空段", line: "DYN-ACCESS|src/A.hx|5|show||width"},
			{src: "prop 空段", line: "DYN-ACCESS|src/A.hx|5|show|dynWrite|"}
		];
		for (r in rows) {
			var threw = false;
			try {
				DynAccessVerdict.parseHits(r.line + "\n");
			} catch (e:Dynamic) {
				threw = true;
			}
			Assert.isTrue(threw, r.src + "：坏命中行须抛（不静默跳过）：" + r.line);
		}
	}

	// ---- hitKey：基线键生成 ----

	function test_hitKey_format() {
		// 键 = file|fn|kind|prop 四段竖线拼接，行号不进键（// issue #182
		// 「键要对行号漂移稳健」，计数放基线值位——裁决登记见被测类头）
		Assert.equals(FILE_177 + "|new|dynWrite|width",
			DynAccessVerdict.hitKey(hit(FILE_177, 35, "new", "dynWrite", "width")));
		Assert.equals(FILE_178 + "|drawBackGround|reflectGet|graphics",
			DynAccessVerdict.hitKey(hit(FILE_178, 107, "drawBackGround", "reflectGet", "graphics")));
	}

	function test_hitKey_stable_under_line_drift() {
		// 行号漂移稳健的机制面：同一处命中因上方增删行移位（12 → 999），
		// 键不变——不报红也不误报可摘
		var at12 = DynAccessVerdict.hitKey(hit("src/A.hx", 12, "show", "dynWrite", "width"));
		var at999 = DynAccessVerdict.hitKey(hit("src/A.hx", 999, "show", "dynWrite", "width"));
		Assert.equals(at12, at999);
	}

	function test_hitKey_segments_separate_groups() {
		// fn/kind/prop/file 任一不同即不同键：同函数裸写与 Reflect 读同名
		// 属性是两个面（#177 写 vs #178 读），跨函数同属性互不混账
		var baseKey = DynAccessVerdict.hitKey(hit("src/A.hx", 10, "show", "dynWrite", "width"));
		Assert.isTrue(DynAccessVerdict.hitKey(hit("src/A.hx", 10, "show", "dynWrite", "height")) != baseKey, "prop 不同须不同键");
		Assert.isTrue(DynAccessVerdict.hitKey(hit("src/A.hx", 10, "start", "dynWrite", "width")) != baseKey, "fn 不同须不同键");
		Assert.isTrue(DynAccessVerdict.hitKey(hit("src/A.hx", 10, "show", "reflectGet", "width")) != baseKey, "kind 不同须不同键");
		Assert.isTrue(DynAccessVerdict.hitKey(hit("src/B.hx", 10, "show", "dynWrite", "width")) != baseKey, "file 不同须不同键");
	}

	function test_hitKey_rejects_pipe_pollution() {
		// 对照组（stub 阶段红）：合法段先过
		Assert.equals("src/A.hx|show|dynWrite|width", DynAccessVerdict.hitKey(hit("src/A.hx", 1, "show", "dynWrite", "width")));
		// 段内含 | 必须抛：键段静默吞竖线会让两个组并成一键（计数串台＝
		// 互相掩护，登记账失效）
		var rows:Array<DynAccessHit> = [
			hit("src/A|B.hx", 1, "show", "dynWrite", "width"),
			hit("src/A.hx", 1, "sh|ow", "dynWrite", "width"),
			hit("src/A.hx", 1, "show", "dyn|Write", "width"),
			hit("src/A.hx", 1, "show", "dynWrite", "wid|th")
		];
		for (h in rows) {
			var threw = false;
			try {
				DynAccessVerdict.hitKey(h);
			} catch (e:Dynamic) {
				threw = true;
			}
			Assert.isTrue(threw, "段内含 | 须抛：" + h.file + "/" + h.fn + "/" + h.kind + "/" + h.prop);
		}
	}

	// ---- parseBaseline / stringifyBaseline：基线文件形状 ----

	function test_parseBaseline_entries_and_comment() {
		var doc = DynAccessVerdict.parseBaseline('{"entries":{"src/A.hx|show|dynWrite|width":1}}');
		Assert.equals("", doc.comment);
		Assert.equals(1, keyCount(doc));
		Assert.equals(1, doc.entries.get("src/A.hx|show|dynWrite|width"));
		// _comment 登记账说明原样保留（swf-code-baseline.json 的 _comment 形态）
		var withComment = DynAccessVerdict.parseBaseline('{"_comment":"登记账说明","entries":{}}');
		Assert.equals("登记账说明", withComment.comment);
	}

	function test_parseBaseline_empty_object_defaults() {
		// 空对象 = 首跑前/全摘后形态：合法（差集全红没有静默面），comment
		// 缺省 ""、entries 缺省空
		var doc = DynAccessVerdict.parseBaseline("{}");
		Assert.equals("", doc.comment);
		Assert.equals(0, keyCount(doc));
	}

	function test_parseBaseline_corrupt_json_throws() {
		// 对照组（stub 阶段红）：合法基线先过
		var ok = DynAccessVerdict.parseBaseline('{"entries":{}}');
		Assert.equals(0, keyCount(ok));
		// JSON 语法坏必须炸且消息含 JSON（BaselineFile 先例：静默当空基线
		// 比对会全量假红/假绿）
		var msg:String = null;
		try {
			DynAccessVerdict.parseBaseline('{"entries":');
		} catch (e:haxe.Exception) {
			msg = e.message;
		}
		Assert.isTrue(msg != null && StringTools.contains(msg, "JSON"), "语法坏须抛消息含 JSON 的 haxe.Exception");
	}

	function test_parseBaseline_shape_errors_throw() {
		// 对照组（stub 阶段红）：合法形状先过（计数 2）
		var ok = DynAccessVerdict.parseBaseline('{"entries":{"k":2}}');
		Assert.equals(2, ok.entries.get("k"));
		// 形状坏必须炸：登记账被人手改坏（计数 0/负数/字符串）时全量
		// 差集都不可信
		var rows:Array<{src:String, json:String}> = [
			{src: "顶层是数组", json: "[]"},
			{src: "顶层是字符串", json: '"x"'},
			{src: "顶层 null", json: "null"},
			{src: "entries 是数组", json: '{"entries":[]}'},
			{src: "计数是字符串", json: '{"entries":{"k":"2"}}'},
			{src: "计数是小数", json: '{"entries":{"k":1.5}}'},
			{src: "计数 0（要登记就 ≥1）", json: '{"entries":{"k":0}}'},
			{src: "计数负数", json: '{"entries":{"k":-1}}'}
		];
		for (r in rows) {
			var threw = false;
			try {
				DynAccessVerdict.parseBaseline(r.json);
			} catch (e:Dynamic) {
				threw = true;
			}
			Assert.isTrue(threw, r.src + " 须抛：" + r.json);
		}
	}

	function test_stringifyBaseline_canonical_and_roundtrip() {
		// 确定性序列化（BaselineFile 先例）：_comment 在前、entries 键升序、
		// 紧凑无空白——再生成不产生假 diff；插入序倒着给（B 在前 A 在后）
		var doc:DynAccessBaseline = {comment: "登记账", entries: new Map()};
		doc.entries.set("src/B.hx|show|dynWrite|width", 3);
		doc.entries.set("src/A.hx|start|reflectGet|graphics", 1);
		Assert.equals('{"_comment":"登记账","entries":{"src/A.hx|start|reflectGet|graphics":1,"src/B.hx|show|dynWrite|width":3}}',
			DynAccessVerdict.stringifyBaseline(doc));
		// 空文档规范形（首跑前的占位/全摘后）
		Assert.equals('{"_comment":"","entries":{}}',
			DynAccessVerdict.stringifyBaseline({comment: "", entries: new Map()}));
		// roundtrip：parse(stringify(d)) 与 d 同内容
		var back = DynAccessVerdict.parseBaseline(DynAccessVerdict.stringifyBaseline(doc));
		Assert.equals(doc.comment, back.comment);
		Assert.equals(2, keyCount(back));
		Assert.equals(3, back.entries.get("src/B.hx|show|dynWrite|width"));
		Assert.equals(1, back.entries.get("src/A.hx|start|reflectGet|graphics"));
	}

	// ---- register：首跑登记面 ----

	function test_register_groups_by_key_with_counts() {
		// 首跑登记（// issue #182「首跑把 main 上的既有命中登记进
		// dyn-access-baseline.json」）：按键分组计数，comment 留空由壳侧补
		var doc = DynAccessVerdict.register([
			hit("src/A.hx", 10, "show", "dynWrite", "width"),
			hit("src/A.hx", 99, "show", "dynWrite", "width"),
			hit("src/B.hx", 5, "start", "reflectGet", "graphics")
		]);
		Assert.equals("", doc.comment);
		Assert.equals(2, keyCount(doc));
		Assert.equals(2, doc.entries.get("src/A.hx|show|dynWrite|width"));
		Assert.equals(1, doc.entries.get("src/B.hx|start|reflectGet|graphics"));
	}

	function test_register_then_judge_same_hits_is_green() {
		// 登记管道闭环：register → stringify 落基线 → 同一清单进 judge
		// 判绿（差集为空——「首跑登记后门在 main 上退 0」的根基）
		var hits = [hit(FILE_177, 35, "new", "dynWrite", "width"), hit(FILE_178, 107, "drawBackGround", "reflectGet", "graphics")];
		var json = DynAccessVerdict.stringifyBaseline(DynAccessVerdict.register(hits));
		var j = DynAccessVerdict.judge(hits, json);
		Assert.isTrue(j.pass);
		Assert.equals(0, j.newHits.length);
		Assert.equals(0, j.stale.length);
		// 空清单登记空基线：
		Assert.equals(0, keyCount(DynAccessVerdict.register([])));
	}

	// ---- judge：差集判定（集合差 + 计数） ----

	function test_judge_all_baselined_passes() {
		// main 既有命中全在基线＝门在当前 main 上退 0（issue 完成标准）：
		// #177 形 1 条、#178 形 2 条（同键两处，计数盖住）
		var baselineJson = '{"entries":{'
			+ '"' + FILE_177 + '|new|dynWrite|width":1,'
			+ '"' + FILE_178 + '|drawBackGround|reflectGet|graphics":2}}';
		var j = DynAccessVerdict.judge([
			hit(FILE_177, 44, "new", "dynWrite", "width"),
			hit(FILE_178, 107, "drawBackGround", "reflectGet", "graphics"),
			hit(FILE_178, 121, "drawBackGround", "reflectGet", "graphics")
		], baselineJson);
		Assert.isTrue(j.pass);
		Assert.equals(0, j.newHits.length);
		Assert.equals(0, j.stale.length);
	}

	function test_judge_new_key_is_red() {
		// 基线外命中退非零、打印 file:line（issue 判据原文）——存量样例取
		// #62 修复前 WaterController.hx:366 的 `m_view.x =`（真 openfl 存取
		// 器名 x，fn initialze 原版拼写）
		var j = DynAccessVerdict.judge(
			[hit("src/module/water/WaterController.hx", 366, "initialze", "dynWrite", "x")],
			'{"entries":{}}');
		Assert.isFalse(j.pass);
		Assert.equals(1, j.newHits.length);
		Assert.equals("src/module/water/WaterController.hx", j.newHits[0].file);
		Assert.equals(366, j.newHits[0].line);
		Assert.equals(0, j.stale.length);
	}

	function test_judge_count_surplus_is_red() {
		// 计数语义（键形态登记见被测类头）：基线只登记过 1 处 d.width=，
		// 函数里又添第二处——第 N+1 条起是基线外命中
		var j = DynAccessVerdict.judge([
			hit("src/A.hx", 10, "show", "dynWrite", "width"),
			hit("src/A.hx", 50, "show", "dynWrite", "width")
		], '{"entries":{"src/A.hx|show|dynWrite|width":1}}');
		Assert.isFalse(j.pass);
		Assert.equals(1, j.newHits.length);
		Assert.equals(50, j.newHits[0].line, "覆盖配额按组内行序前 1 条，余者红");
		Assert.equals(0, j.stale.length);
	}

	function test_judge_surplus_coverage_follows_line_order_not_input_order() {
		// 喂入序与行序相反：覆盖配额与喂入序无关（哪条算「存量」不可知，
		// 规则必须跨运行确定——报行序靠后者）
		var j = DynAccessVerdict.judge([
			hit("src/A.hx", 50, "show", "dynWrite", "width"),
			hit("src/A.hx", 10, "show", "dynWrite", "width")
		], '{"entries":{"src/A.hx|show|dynWrite|width":1}}');
		Assert.isFalse(j.pass);
		Assert.equals(1, j.newHits.length);
		Assert.equals(50, j.newHits[0].line);
	}

	function test_judge_disappeared_entries_are_stale_not_red() {
		// 基线里有、现在已消失（整键）或缩水（3 → 1）＝只提示「可摘」不报红
		// （swf-code-baseline.json 登记账形态——修掉存量命中不该被本门拦住）
		var baselineJson = '{"entries":{'
			+ '"src/A.hx|show|dynWrite|width":1,'
			+ '"src/B.hx|start|reflectGet|graphics":3}}';
		var j = DynAccessVerdict.judge([hit("src/B.hx", 9, "start", "reflectGet", "graphics")], baselineJson);
		Assert.isTrue(j.pass, "可摘提示不报红");
		Assert.equals(0, j.newHits.length);
		Assert.equals(2, j.stale.length);
		// 键升序：整键消失（1 → 0）在前，缩水（3 → 1）在后
		Assert.equals("src/A.hx|show|dynWrite|width", j.stale[0].key);
		Assert.equals(1, j.stale[0].baselineCount);
		Assert.equals(0, j.stale[0].currentCount);
		Assert.equals("src/B.hx|start|reflectGet|graphics", j.stale[1].key);
		Assert.equals(3, j.stale[1].baselineCount);
		Assert.equals(1, j.stale[1].currentCount);
	}

	function test_judge_line_drift_within_count_stays_green() {
		// 行号不进键的正面：基线登记 2 条，当前同函数仍 2 条、只是行号漂了
		// ——绿，不误报可摘（stale 只按计数差不按行号）
		var j = DynAccessVerdict.judge([
			hit("src/A.hx", 77, "show", "dynWrite", "width"),
			hit("src/A.hx", 90, "show", "dynWrite", "width")
		], '{"entries":{"src/A.hx|show|dynWrite|width":2}}');
		Assert.isTrue(j.pass);
		Assert.equals(0, j.newHits.length);
		Assert.equals(0, j.stale.length);
	}

	function test_judge_mixed_new_and_stale_reports_both() {
		// 一处新增红 + 一处存量消失：newHits 报红，stale 提示不丢（可摘
		// 线索不因别处红而埋掉——登记账的对账面）
		var j = DynAccessVerdict.judge(
			[hit("src/New.hx", 7, "start", "reflectGet", "graphics")],
			'{"entries":{"src/Gone.hx|show|dynWrite|width":1}}');
		Assert.isFalse(j.pass);
		Assert.equals(1, j.newHits.length);
		Assert.equals("src/New.hx", j.newHits[0].file);
		Assert.equals(1, j.stale.length);
		Assert.equals("src/Gone.hx|show|dynWrite|width", j.stale[0].key);
		Assert.equals(0, j.stale[0].currentCount);
	}

	function test_judge_newHits_sorted_by_file_line_kind_prop() {
		// 报告序确定性：(file, line, kind, prop) 升序——跨运行稳定，人工
		// 核对与脚本对账都靠它。喂入序全乱着给
		// changed for #182: 原五条断言借 hitKey 断报告序、期望值带行号段
		// （src/A.hx|5|start|…），与本文件 test_hitKey_format /
		// test_hitKey_stable_under_line_drift 钉死的「行号不进键」（issue
		// 原文「键要对行号漂移稳健」）自相矛盾，任何实现无法同时通过。
		// 行号在报告序里、不在键里——改为直接断 hits 的四元组字段（fn 不
		// 在报告序里，不断）
		var j = DynAccessVerdict.judge([
			hit("src/B.hx", 1, "show", "dynWrite", "width"),
			hit("src/A.hx", 99, "show", "dynWrite", "width"),
			hit("src/A.hx", 5, "start", "dynWrite", "zeta"),
			hit("src/A.hx", 5, "start", "reflectGet", "graphics"),
			hit("src/A.hx", 5, "start", "dynWrite", "alpha")
		], '{"entries":{}}');
		Assert.isFalse(j.pass);
		Assert.equals(5, j.newHits.length);
		// 同 file+line 组内 kind 升序（dynWrite < reflectGet）、同 kind 内
		// prop 升序（alpha < zeta）
		Assert.same([
			{file: "src/A.hx", line: 5, kind: "dynWrite", prop: "alpha"},
			{file: "src/A.hx", line: 5, kind: "dynWrite", prop: "zeta"},
			{file: "src/A.hx", line: 5, kind: "reflectGet", prop: "graphics"},
			{file: "src/A.hx", line: 99, kind: "dynWrite", prop: "width"},
			{file: "src/B.hx", line: 1, kind: "dynWrite", prop: "width"}
		], [for (h in j.newHits) {file: h.file, line: h.line, kind: h.kind, prop: h.prop}]);
	}

	function test_judge_empty_baseline_reds_everything() {
		// 空基线（首跑前形态）：全部命中都是基线外——差集全红，没有静默面
		// （自检走空基线的红面同款）
		var j = DynAccessVerdict.judge([
			hit("src/A.hx", 1, "new", "dynWrite", "width"),
			hit("src/B.hx", 2, "drawBackGround", "reflectGet", "graphics")
		], '{"entries":{}}');
		Assert.isFalse(j.pass);
		Assert.equals(2, j.newHits.length);
	}

	function test_judge_corrupt_baseline_throws() {
		// 对照组（stub 阶段红）：空基线合法先过
		var ok = DynAccessVerdict.judge([], '{"entries":{}}');
		Assert.isTrue(ok.pass);
		// 基线语法坏在判据入口必须炸（不静默当空基线——全量假红/假绿）
		var threw = false;
		try {
			DynAccessVerdict.judge([], '{"entries":');
		} catch (e:Dynamic) {
			threw = true;
		}
		Assert.isTrue(threw, "基线 JSON 坏须在 judge 入口抛");
	}

	// ---- selfCheck：注入自检恰等判据 ----

	function test_selfCheck_exact_multiset_passes() {
		// 自检绿面：两红样本恰红＝扫描面与期望多重集恰等，顺序无关
		// （红样本＝#177/#178 修复前原形，出处类头）
		var expected = selfCheckExpected();
		var actual = [expected[1], expected[0]]; // 扫描序与期望序无关
		var sc = DynAccessVerdict.selfCheck(actual, expected);
		Assert.isTrue(sc.pass);
		Assert.equals(0, sc.missing.length);
		Assert.equals(0, sc.extra.length);
	}

	function test_selfCheck_missing_red_sample_fails() {
		// 红样本没红＝门没牙＝自检红（#177 形状扫不出来必须现形——issue
		// 注入自检节「两个红样本就是修复前的原形」）
		var expected = selfCheckExpected();
		var sc = DynAccessVerdict.selfCheck([expected[1]], expected);
		Assert.isFalse(sc.pass);
		Assert.equals(1, sc.missing.length);
		Assert.equals("width", sc.missing[0].prop);
		Assert.equals(FIX_RED_WRITE, sc.missing[0].file);
		Assert.equals(0, sc.extra.length);
	}

	function test_selfCheck_extra_green_hit_fails() {
		// 绿样本多命中＝门误伤＝自检红：`cast(addValue, TextField).width =
		// 100` 是强类型 FInstance 写，不该进扫描面（issue 完成标准
		// 「绿样本绿」的误伤面）
		var expected = selfCheckExpected();
		var actual = expected.concat([hit(FIX_GREEN_CAST, 6, "new", "dynWrite", "width")]);
		var sc = DynAccessVerdict.selfCheck(actual, expected);
		Assert.isFalse(sc.pass);
		Assert.equals(0, sc.missing.length);
		Assert.equals(1, sc.extra.length);
		Assert.equals(FIX_GREEN_CAST, sc.extra[0].file);
	}

	// ---- 测试自用 ----

	/** 命中五元组字面量构造。 */
	static function hit(file:String, line:Int, fn:String, kind:String, prop:String):DynAccessHit {
		return {file: file, line: line, fn: fn, kind: kind, prop: prop};
	}

	/** 自检期望面：两个红样本的预期命中（fixture 布局建议见常量区注释，
	 * 实际 fixture 与接线归 implement）。 */
	static function selfCheckExpected():Array<DynAccessHit> {
		return [
			hit(FIX_RED_WRITE, 8, "new", "dynWrite", "width"), // #177 原形：var addValue:Dynamic = …; addValue.width = 100;
			hit(FIX_RED_REFLECT, 8, "drawBackGround", "reflectGet", "graphics") // #178 原形：Reflect.field(sprite, "graphics")
		];
	}

	static function keyCount(doc:DynAccessBaseline):Int {
		return [for (k in doc.entries.keys()) k].length;
	}
}
