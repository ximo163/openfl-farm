package tools;

import haxe.Json;

/**
 * issue #182 类型感知机器门——typed AST 扫 Dynamic 写 / Reflect.field 访问
 * openfl 存取器属性（hxcpp 真机闪退族，#177/#178 收口）的判据纯逻辑
 * （write-tests 阶段为 stub，契约由 test/tools/DynAccessVerdictTest.hx
 * 钉死，implement 原地填充）。
 *
 * 为什么存在：#177（AddMoneyFloating ctor 的 `addValue.width = 100`，接收者
 * Dynamic——hxcpp Dynamic 字段写不走 setter，抛 Invalid field:width 真机
 * 闪退）与 #178（Container.drawBackGround 的 `Reflect.field(this.content,
 * "graphics")`——hxcpp Reflect.field 不调 getter 恒 null，下一行空引用）同属
 * 一族：在 hxcpp 上经 Dynamic 访问 openfl 存取器属性。html5 上两者都不炸
 * （openfl 只在 #if openfljs 下给原型装 JS 存取器，openfl 9.5.2
 * display/DisplayObject.hx:1031-1033、text/TextField.hx:732-734），eval 单测、
 * html5 构建、web-smoke 全绿、唯有真机现形，每轮复现超 15 分钟且要所有者
 * 亲自上手。既有防线三层全漏：CLAUDE.md 的「禁止 Dynamic 接收者字段裸写」
 * 靠自觉（#9 写飘字代码时规矩已在，照样写出）；tools/scan_dyn_writes.py 是
 * 无类型正则（强类型接收者也报、全仓 706 条命中淹没真问题，且只扫写不扫
 * 读——#178 的 Reflect.field 读不在视野）；tools/scan_cpp_typer.sh 只抓
 * typer 错误（Dynamic 访问在类型层怎么编都合法）。本门把规矩机械化成带
 * 类型信息的差集门（根因定式第 4 步「机器门收口」，// issue #182）。
 *
 * 交付形态三层（handbook/architecture/test-tree-gates.md「判式单源」同形）：
 * - 判式（本类，纯逻辑）：DYN-ACCESS 扫描行解析、基线键、差集判定、首跑
 *   登记、注入自检恰等判据、CI 步注入自检判据（#262 门禁接线）、基线
 *   JSON 形状。不读文件、不起进程、不碰 openfl 类型（宏半边的职责不进
 *   本类）。
 * - 扫描器（宏半边）：tools/tools/DynAccessMacro.hx——复用
 *   tools/tools/CppTyperPlan.hx 行变换的 cpp typer 全量 include 配置
 *   （classPaths 限 ['src']），同一次 typer 运行挂 --macro，
 *   Context.onAfterTyping 遍历 src 下所有模块的 TypedExpr：
 *   写面 TBinop(OpAssign/OpAssignOp, TField(_, FDynamic(name)), _)、读面
 *   Reflect.field(_, "常量串") 与 Reflect.setField(_, "常量串", _) 调用；
 *   命中判据 name ∈ openfl 存取器属性名集合——集合由宏从 openfl 的类型
 *   机械导出（openfl.display.* / openfl.text.* 显示对象相关类里 read 或
 *   write 为 AccCall 的 FVar 字段名），不手写清单，判式模块不持名单。
 *   强类型接收者的访问天然不命中（FInstance 不是 FDynamic——scan_dyn_
 *   writes 的误报问题就此消掉）。宏每命中按 HIT_PREFIX 格式打一行 stdout。
 * - 入口壳：tools/scan_dyn_access.sh + 机读胶水 tools/tools/DynAccessScan.hx，
 *   退出码照 scan_cpp_typer.sh 约定 0 干净 / 1 命中 / 2 环境错。
 *
 * 契约（// issue #182；争议点裁决登记见下）：
 * 1. parseHits(scanOutput)：typer 运行的捕获文本 → 命中清单。只认 trim 后
 *    行首为 HIT_PREFIX 的行（尾随空白/CR 不进末段），行体
 *    `<file>|<line>|<fn>|<kind>|<prop>` 恰 5 段（含前缀共 6 段）；段内不得
 *    再含竖线；file/fn/kind/prop 非空、line 为 ≥1 整数（宏自己的输出通道，
 *    坏行＝通道损坏，必须抛、不静默跳过——丢命中＝假绿）。非前缀行（typer
 *    错误定位行、Build.xml 回显、hxcpp 未装尾巴两常量）一律不计。输出序＝
 *    文本序，不去重不排序（多重集：同键两条命中各算各的）。
 * 2. hitKey(hit)：命中 → 基线键 `file|fn|kind|prop` 四段竖线拼接。**行号
 *    不进键**——对行号漂移稳健（issue 原文）。段内含 | 必须抛：键段静默吞
 *    竖线会让两个组并成一键、计数串台互相掩护。fn 与 kind 是键段：同函数
 *    裸写与 Reflect 读同名属性是两个面（#177 与 #178），跨函数同属性互不
 *    混账。
 * 3. 计数不进键、进基线条目值（issue 原文「键要对行号漂移稳健，例如 文件 +
 *    外层函数 + 属性名 + 计数」的计数放值位——裁决登记）：基线形状
 *    `{键: 登记计数}`。同键当前出现数**超过**登记数＝基线外命中——余量按
 *    行序计（组内按行升序，前 N 条算登记覆盖、余者红：哪条算「存量」不可
 *    知，规则必须与喂入序无关、跨运行确定）。
 * 4. judge(hits, baselineJson)：差集判定。出现基线外命中 → pass=false，
 *    newHits 按 (file, line, kind, prop) 升序（报告跨运行稳定，人工核对与
 *    脚本对账都靠它）；基线登记数 > 当前出现数（含整键消失 currentCount=0）
 *    → stale「可摘」提示（键升序），**不报红**——修掉存量命中不该被本门
 *    拦住（tools/swf-code-baseline.json 登记账形态）。基线 JSON 语法坏在
 *    判据入口必须抛（不静默当空基线——全量假红/假绿，BaselineFile 先例）。
 * 5. register(hits)：首跑登记面——命中清单按键分组计数 → 基线文档
 *    （comment ""，由壳侧补登记账说明）。登记产物 stringify→parse 往返
 *    稳定；登记后同一清单即判绿（首跑→差集为空的根基）。
 * 6. parseBaseline/stringifyBaseline：tools/dyn-access-baseline.json 的形状
 *    `{"_comment":…,"entries":{键: 计数}}`。parse：_comment 缺省 ""、entries
 *    缺省空（首跑前/全摘后形态合法——差集全红没有静默面）、JSON 语法坏抛
 *    消息含 "JSON" 的 haxe.Exception、顶层非对象/entries 非对象/计数非
 *    ≥1 整数一律抛；stringify：_comment 在前、entries 键升序、紧凑无空白
 *    （再生成不产生假 diff，BaselineFile 先例）。
 * 7. selfCheck(actual, expected)：注入自检恰等判据——两清单按
 *    (file,line,fn,kind,prop) 多重集**恰等**才 pass（顺序无关）。缺红样本
 *    （门没牙）与多命中（绿样本误伤——`cast(addValue, TextField).width =
 *    100` 是强类型 FInstance 写，不该进扫描面）都红。自检样本放扫描器自己
 *    的 fixture 目录（tools/fixtures/dyn-access/：#177/#178 修复前原形两个
 *    红样本 + 一个绿样本），不进 src（issue 原文）。
 * 8. ciInjection(cleanHits, injectedHits, baselineJson, injectedHit)（// issue
 *    #262：scan_dyn_access 接进 tools/ci-gates.sh 的门禁接线——「该步要有
 *    自检注入（临时造一笔基线外命中证明会红，跑完清理，勿入库）」的判据
 *    半边；临时件由步侧生成/清理，判式只收两次扫描的命中清单）。CI 步两
 *    腿判据，两腿全绿才 pass：
 *    - 前提腿：judge(cleanHits, baselineJson) 须 pass——净树自己就红时注入
 *      证明无从谈起，lines 标「净树不绿」并带净树基线外命中定位行（门本体
 *      照红；本门是内容门不是基建门，ci-gates.sh 侧直接红、不走「gate 基
 *      建问题非渲染回归」分流——issue 原文）；
 *    - 证明腿：judge(injectedHits, baselineJson).newHits 与 [injectedHit]
 *      按 (file,line,fn,kind,prop) 多重集恰等（selfCheck 同判据；ci-gates.sh
 *      既有两闸自检「闸必须精确红在那步那项/那笔拍点键上」的同款标准）。
 *      注入笔不在 newHits（差集没红：门没牙，或临时件没造到基线外）标
 *      「注入笔没红」+注入笔定位行；newHits 多出的红（临时件多造命中/
 *      模板行位漂移的错位对）标「多红」+定位行。
 *    成功面 lines 带注入笔定位（step 日志看得见「证明了哪笔」）。注入笔
 *    模板行位固定、行号进恰等比较（expectedFixtureHits 双钉同款：改模板
 *    行布局必须同步期望面）。
 *
 * 边界登记（不纳入本门红面的，issue 原文 + agent 裁决）：
 * - Dynamic **读**存取器（`d.width` 右值位）：hxcpp 行为仓内**尚无实证**
 *   （#177 栈只证明了写——AddExpFloating.hx:33 的读与写同一行；#178 证明
 *   的是 Reflect.field 读）——**未实证、未纳入**：宏不发射 dynRead 命中。
 *   仓内已知 dynRead 候选（AddExpFloating 的 `addValue.text`、TabBar.hx
 *   tabClick 的 `param1.target.name`）等真机实证后再扩面；届时只动宏半边
 *   加发射，判式无需改——kind 对判式是不透明键段。
 * - 非存取器名的 Dynamic 写（如 tipText，openfl 没这个属性）：hxcpp 同样
 *   抛 Invalid field，但名字级无法区分「素材剪辑」与「协议匿名对象」（后者
 *   cpp 上写任意字段合法），不纳入本门——scan_dyn_writes.py 保留不删、
 *   仍作 triage 线索（issue 原文边界）。
 * - Dynamic 存取器名的 `++`/`--`（TUnop(OpIncrement/OpDecrement)）：同是
 *   写语义但 issue 点名只收 OpAssign/OpAssignOp 两面，且仓内零此形态
 *   （2026-12-06 implement 实测）；真出现时再扩面，同 dynRead 的扩面路径。
 * - fn（外层函数名）的取值由宏侧定（函数名/方法名/字段初始化位的归属名，
 *   非空），判式不解释只入键。
 *
 * implement 接线注意：typer 未过全量（有 typer 错误、include 没走完）时
 * **不得**进 judge——部分树的命中缺失会把存量键全数推成 stale、剩半棵树的
 * 差集假象；壳侧先过 CppTyperVerdict 的尾巴判据（typer 已过全量的形状面）
 * 再判差集，尾巴不在＝环境错退 2。
 */
class DynAccessVerdict {
	/** 宏半边每命中一行的行首前缀（判式单源：宏打印与文本解析共用）。 */
	static public final HIT_PREFIX:String = "DYN-ACCESS|";

	/** typer 运行捕获文本 → 命中清单（契约见类头 1）。 */
	static public function parseHits(scanOutput:String):Array<DynAccessHit> {
		var hits:Array<DynAccessHit> = [];
		for (raw in scanOutput.split("\n")) {
			var line = StringTools.trim(raw);
			if (!StringTools.startsWith(line, HIT_PREFIX)) continue;
			var parts = line.split("|");
			// 通道是宏自己的输出：坏行必须抛，不静默跳过——丢命中＝假绿。
			// 段数恰 6（前缀 + file/line/fn/kind/prop）：少段是截断、多段是
			// 段内含竖线（键拼接面会串台），同为通道损坏
			if (parts.length != 6) {
				throw new haxe.Exception("DYN-ACCESS 命中行段数不对（须恰 6 段含前缀，段内不得含竖线）：" + line);
			}
			var file = parts[1];
			var fn = parts[3];
			var kind = parts[4];
			var prop = parts[5];
			if (file == "" || fn == "" || kind == "" || prop == "") {
				throw new haxe.Exception("DYN-ACCESS 命中行有空段（file/fn/kind/prop 均须非空）：" + line);
			}
			// Std.parseInt 吃数字前缀（"5x"→5 静默截断），先验全段数字再转——
			// 1 基行号：0 与负数同弃
			var lineText = parts[2];
			var digitsOnly = lineText.length > 0;
			for (i in 0...lineText.length) {
				var c = lineText.charCodeAt(i);
				if (c < "0".code || c > "9".code) {
					digitsOnly = false;
					break;
				}
			}
			if (!digitsOnly) {
				throw new haxe.Exception("DYN-ACCESS 命中行行号不是纯数字（1 基整数）：" + line);
			}
			var lineNo = Std.parseInt(lineText);
			if (lineNo == null || lineNo < 1) {
				throw new haxe.Exception("DYN-ACCESS 命中行行号越界（须 ≥1）：" + line);
			}
			hits.push({file: file, line: lineNo, fn: fn, kind: kind, prop: prop});
		}
		return hits;
	}

	/** 命中 → 基线键 file|fn|kind|prop（契约见类头 2）。 */
	static public function hitKey(hit:DynAccessHit):String {
		for (seg in [hit.file, hit.fn, hit.kind, hit.prop]) {
			if (seg.indexOf("|") >= 0) {
				throw new haxe.Exception("命中段内含竖线，键拼接会串台：" + seg);
			}
		}
		return hit.file + "|" + hit.fn + "|" + hit.kind + "|" + hit.prop;
	}

	/** 差集判定（契约见类头 3/4）。baselineJson 为基线文件内容原样。 */
	static public function judge(hits:Array<DynAccessHit>, baselineJson:String):DynAccessJudgement {
		var baseline = parseBaseline(baselineJson); // 语法坏在入口先炸，不静默当空基线
		// 按键分组当前命中，组内行升序——覆盖配额与喂入序无关（契约 3）
		var groups = new Map<String, Array<DynAccessHit>>();
		for (hit in hits) {
			var key = hitKey(hit);
			if (!groups.exists(key)) groups.set(key, []);
			groups.get(key).push(hit);
		}
		var newHits:Array<DynAccessHit> = [];
		var currentCounts = new Map<String, Int>();
		for (key in groups.keys()) {
			var group = groups.get(key);
			group.sort(function(a, b) return a.line - b.line);
			currentCounts.set(key, group.length);
			var quota = baseline.entries.exists(key) ? baseline.entries.get(key) : 0;
			// 前 quota 条算登记覆盖，余者基线外（行序靠后者红——规则跨运行确定）
			for (i in quota...group.length) newHits.push(group[i]);
		}
		// stale：登记数 > 当前出现数（含整键消失 0）——只提示「可摘」不报红
		var staleKeys:Array<String> = [];
		var staleCounts = new Map<String, {baseline:Int, current:Int}>();
		for (key in baseline.entries.keys()) {
			var baseCount = baseline.entries.get(key);
			var cur = currentCounts.exists(key) ? currentCounts.get(key) : 0;
			if (baseCount > cur) {
				staleKeys.push(key);
				staleCounts.set(key, {baseline: baseCount, current: cur});
			}
		}
		staleKeys.sort(Reflect.compare);
		var stale:Array<DynAccessStale> = [
			for (key in staleKeys) {
				key: key,
				baselineCount: staleCounts.get(key).baseline,
				currentCount: staleCounts.get(key).current,
			}
		];
		// newHits 报告序 (file, line, kind, prop) 升序——跨运行稳定
		newHits.sort(function(a, b) {
			if (a.file != b.file) return Reflect.compare(a.file, b.file);
			if (a.line != b.line) return a.line - b.line;
			if (a.kind != b.kind) return Reflect.compare(a.kind, b.kind);
			return Reflect.compare(a.prop, b.prop);
		});
		return {pass: newHits.length == 0, newHits: newHits, stale: stale};
	}

	/** 首跑登记：命中清单 → 基线文档（契约见类头 5）。 */
	static public function register(hits:Array<DynAccessHit>):DynAccessBaseline {
		var entries = new Map<String, Int>();
		for (hit in hits) {
			var key = hitKey(hit);
			entries.set(key, (entries.exists(key) ? entries.get(key) : 0) + 1);
		}
		return {comment: "", entries: entries};
	}

	/** 基线 JSON → 文档（契约见类头 6）。 */
	static public function parseBaseline(json:String):DynAccessBaseline {
		var parsed:Dynamic = null;
		try {
			parsed = Json.parse(json);
		} catch (e:Dynamic) {
			// 语法坏必须炸：静默当空基线比对会全量假红/假绿（BaselineFile 先例）
			throw new haxe.Exception("dyn-access 基线文件 JSON 损坏: " + Std.string(e));
		}
		// eval 上 Reflect.isObject(字符串) 为 true（字符串是对象）——顶层/entries
		// 的「须是对象」都要显式排 String/Array，否则 '"x"' 这类形状静默放行
		if (parsed == null || !Reflect.isObject(parsed) || Std.isOfType(parsed, Array) || Std.isOfType(parsed, String)) {
			throw new haxe.Exception("dyn-access 基线文件 JSON 形状不对：顶层须是对象 {_comment,entries}");
		}
		var comment:Dynamic = Reflect.field(parsed, "_comment");
		if (comment != null && !Std.isOfType(comment, String)) {
			throw new haxe.Exception("dyn-access 基线文件 JSON 形状不对：_comment 须是字符串");
		}
		var entries = new Map<String, Int>();
		var rawEntries:Dynamic = Reflect.field(parsed, "entries");
		if (rawEntries != null) {
			if (!Reflect.isObject(rawEntries) || Std.isOfType(rawEntries, Array)) {
				throw new haxe.Exception("dyn-access 基线文件 JSON 形状不对：entries 须是对象");
			}
			for (key in Reflect.fields(rawEntries)) {
				var raw:Dynamic = Reflect.field(rawEntries, key);
				// JsonParser 的数字一律经 parseFloat：字符串键先被 isObject 之外的
				// 类型检查挡掉，整数值须再判积分性（1.5 是形状坏）与 ≥1
				if (!Std.isOfType(raw, Float) && !Std.isOfType(raw, Int)) {
					throw new haxe.Exception('dyn-access 基线文件 JSON 形状不对：条目 ${key} 的计数须是 ≥1 整数');
				}
				var asFloat:Float = raw;
				var asInt = Std.int(asFloat);
				if (asFloat != asInt || asInt < 1) {
					throw new haxe.Exception('dyn-access 基线文件 JSON 形状不对：条目 ${key} 的计数须是 ≥1 整数');
				}
				entries.set(key, asInt);
			}
		}
		return {comment: comment == null ? "" : cast comment, entries: entries};
	}

	/** 文档 → 确定性紧凑 JSON（契约见类头 6）。 */
	static public function stringifyBaseline(doc:DynAccessBaseline):String {
		var keys = [for (key in doc.entries.keys()) key];
		// 键升序、紧凑无空白：再生成逐字节稳定（不产生假 diff，BaselineFile 先例）
		keys.sort(Reflect.compare);
		var parts = [];
		for (key in keys) {
			parts.push(Json.stringify(key) + ":" + doc.entries.get(key));
		}
		return '{"_comment":' + Json.stringify(doc.comment) + ',"entries":{' + parts.join(",") + "}}";
	}

	/** 注入自检恰等判据（契约见类头 7）。 */
	static public function selfCheck(actual:Array<DynAccessHit>, expected:Array<DynAccessHit>):DynAccessSelfCheck {
		// 五元组全等的多重集差：桶化逐条配对——缺红样本（missing）与绿样本
		// 误伤（extra）各自现形，顺序无关
		var buckets = new Map<String, Array<DynAccessHit>>();
		inline function sig(h:DynAccessHit):String {
			// 桶键要无歧义：段内字符不可信（竖线拼接会串台），JSON 数组编码
			return Json.stringify([h.file, h.line, h.fn, h.kind, h.prop]);
		}
		for (hit in actual) {
			var key = sig(hit);
			if (!buckets.exists(key)) buckets.set(key, []);
			buckets.get(key).push(hit);
		}
		var missing:Array<DynAccessHit> = [];
		for (hit in expected) {
			var key = sig(hit);
			var bucket = buckets.exists(key) ? buckets.get(key) : [];
			if (bucket.length > 0) bucket.shift(); else missing.push(hit);
		}
		var extra:Array<DynAccessHit> = [];
		for (key in buckets.keys()) {
			for (hit in buckets.get(key)) extra.push(hit);
		}
		return {pass: missing.length == 0 && extra.length == 0, missing: missing, extra: extra};
	}

	/** CI 步注入自检判据（契约见类头 8；// issue #262 ci-gates.sh 门禁
	 *  接线的自检半边）。 */
	static public function ciInjection(cleanHits:Array<DynAccessHit>, injectedHits:Array<DynAccessHit>, baselineJson:String, injectedHit:DynAccessHit):DynAccessInjectionCheck {
		// 前提腿：净树差集须绿。净树自己就红时注入证明无从谈起，不跑
		// 证明腿——净树红行进 newHits 会被证明腿错标「多红」，误导定位
		// （门本体照红：内容门直接红，ci-gates.sh 不走基建分流）
		var clean = judge(cleanHits, baselineJson);
		if (!clean.pass) {
			var lines:Array<String> = ["净树不绿——净树基线外命中 " + clean.newHits.length
				+ " 条（注入证明无从谈起，先收口再自检；内容门直接红）："];
			for (hit in clean.newHits) {
				lines.push("净树不绿 " + hit.file + ":" + hit.line + " " + hit.kind + " " + hit.prop + "（" + hit.fn + "）");
			}
			return {pass: false, lines: lines};
		}
		// 证明腿：注入后差集恰红在注入笔一笔上（与 [injectedHit] 多重集恰等，
		// selfCheck 同判据——ci-gates.sh 既有两闸自检「闸必须精确红在那步
		// 那项/那笔拍点键上」的同款标准）
		var injected = judge(injectedHits, baselineJson);
		var sc = selfCheck(injected.newHits, [injectedHit]);
		if (sc.pass) {
			return {pass: true, lines: ["注入笔 " + injectedHit.file + ":" + injectedHit.line + " "
				+ injectedHit.kind + " " + injectedHit.prop + "（" + injectedHit.fn + "）"]};
		}
		var lines:Array<String> = [];
		for (hit in sc.missing) {
			lines.push("注入笔没红 " + hit.file + ":" + hit.line + " " + hit.kind + " " + hit.prop
				+ "（" + hit.fn + "）——注入没造到基线外，或门没牙");
		}
		for (hit in sc.extra) {
			lines.push("多红 " + hit.file + ":" + hit.line + " " + hit.kind + " " + hit.prop
				+ "（" + hit.fn + "）——临时件多造命中/模板行位漂移的错位对");
		}
		return {pass: false, lines: lines};
	}
}

/** 一条命中：宏半边扫描面的记录（DYN-ACCESS 行的解析结果）。 */
typedef DynAccessHit = {
	/** 仓库相对路径，正斜杠形态（如 src/common/view/floating/AddMoneyFloating.hx）。 */
	var file:String;
	/** 1 基行号。报告定位用；不进基线键（行号漂移稳健）。 */
	var line:Int;
	/** 外层函数名（宏侧定的归属名，非空；判式不解释，只入键）。 */
	var fn:String;
	/** 命中面别。当前发射集 dynWrite/reflectGet/reflectSet（见类头边界节）。 */
	var kind:String;
	/** openfl 存取器属性名（width/graphics/…——名单在宏半边机械导出）。 */
	var prop:String;
};

/** 基线文档（tools/dyn-access-baseline.json 的解析形）。 */
typedef DynAccessBaseline = {
	/** 顶层 _comment 原样（登记账说明；缺省 ""）。 */
	var comment:String;
	/** 基线键 → 登记计数（键为 hitKey 产物；计数 ≥ 1）。 */
	var entries:Map<String, Int>;
};

/** judge 的差集判定结果。 */
typedef DynAccessJudgement = {
	/** 无基线外命中（壳侧据此 exit 0；stale 只提示不报红）。 */
	var pass:Bool;
	/** 基线外命中，(file, line, kind, prop) 升序（壳侧打印 file:line 并 exit 1）。 */
	var newHits:Array<DynAccessHit>;
	/** 可摘提示，键升序（登记数 > 当前数，含整键消失 currentCount=0）。 */
	var stale:Array<DynAccessStale>;
};

/** 一条可摘提示（基线登记数与当前出现数的对账）。 */
typedef DynAccessStale = {
	var key:String;
	/** 基线登记计数。 */
	var baselineCount:Int;
	/** 当前扫描出现数（0 = 整键消失）。 */
	var currentCount:Int;
};

/** selfCheck 的自检判定结果。 */
typedef DynAccessSelfCheck = {
	/** actual 与 expected 按 (file,line,fn,kind,prop) 多重集恰等。 */
	var pass:Bool;
	/** expected 有、actual 没扫出的（红样本没红＝门没牙）。 */
	var missing:Array<DynAccessHit>;
	/** actual 多出的（绿样本命中＝门误伤）。 */
	var extra:Array<DynAccessHit>;
};

/** ciInjection 的判定结果（// issue #262：scan_dyn_access 接进 ci-gates.sh
 *  的门禁接线，新步的自检半边）。 */
typedef DynAccessInjectionCheck = {
	/** CI 步绿：净树差集绿（前提腿），且注入恰红在临时件那笔上（证明腿）。
	 *  两腿任一红即步红——内容门直接红，不走基建分流。 */
	var pass:Bool;

	/** step 日志块：失败模式各带定位行（「净树不绿」/「注入笔没红」/
	 *  「多红」），成功面带注入笔定位（看得见「证明了哪笔」）。 */
	var lines:Array<String>;
};
