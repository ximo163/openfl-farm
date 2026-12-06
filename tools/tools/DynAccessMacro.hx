package tools;

import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;
import haxe.macro.TypedExprTools;

/**
 * issue #182 类型感知机器门——扫描器的宏半边（编译期组件，不进 eval 单测：
 * `--macro` 拉起，cpp typer 全量 include 扫描的同一次 typer 运行里挂
 * onAfterTyping 遍历 TypedExpr）。判据纯逻辑（命中行解析/键/差集/自检）
 * 在 tools.DynAccessVerdict（契约 test/tools/DynAccessVerdictTest.hx 钉死），
 * 本类只负责三件机器事：
 *
 * 1. **存取器属性名集合的机械导出**（不手写清单——走类型信息是本门的意义）：
 *    install() 在 init-macro 期扫描各 classpath 上 openfl/display/ 与
 *    openfl/text/ 的直接 .hx 文件（`_internal` 子树不进——那是 openfl 实现
 *    层不是 API 面），Context.getModule 逐一取类型，按 issue 判据筛选：
 *    类是 openfl.display.DisplayObject 或其子类（TextField/Sprite/MovieClip
 *    全收，Graphics/StageText/TextFormat 这些非显示对象不收），其字段里
 *    read 或 write 为 AccCall 的 FVar 字段名进集合。导出结果按名升序打
 *    `dyn-access-props: count=N names=a,b,…` 一行（非命中行，不吃
 *    HIT_PREFIX 前缀判——PR 说明要的「多少个名、来自哪些类」从这行对账）。
 * 2. **onAfterTyping 遍历所有模块的 TypedExpr**，命中两种面：
 *    - (a) 写：`TBinop(OpAssign 或 OpAssignOp, TField(_, FDynamic(name)), _)`
 *      ——接收者静态类型是 Dynamic 的字段写（hxcpp 上不走 setter 抛
 *      Invalid field，#177 原形）。强类型接收者的访问是 FInstance 不是
 *      FDynamic，天然不命中（scan_dyn_writes 的误报问题就此消掉）；
 *    - (b) 读：`Reflect.field(_, "<常量串>")` 与 `Reflect.setField(_, "<常量串>", _)`
 *      的调用（hxcpp 上 Reflect.field 不调 getter 恒 null，#178 原形）；
 *      字段名非常量串（变量拼出来的）静态不可判，不发射。
 *    name ∈ 存取器集合才发射；行格式 `DYN-ACCESS|<file>|<line>|<fn>|<kind>|<prop>`
 *    （HIT_PREFIX 判式单源），kind ∈ dynWrite/reflectGet/reflectSet。
 * 3. **作用域过滤**：只对 pos.file 落在 install 参数 scopes（仓库相对前缀，
 *    如 `src/`、`tools/fixtures/dyn-access/`）内的命中发射——openfl/lime/std
 *    库内部的 Dynamic 用法（绝对路径 classpath，前缀天然不匹配）与本门无关；
 *    同一次编译里 src 与 fixture 两棵树的命中都出，按 file 前缀归位的分拣
 *    归壳侧胶水（tools.DynAccessScan）。
 *
 * fn（外层函数归属名）＝命中所在的类字段名：方法是方法名、构造器是 "new"、
 * 字段初始化表达式挂字段名；局部闭包（TFunction）不单独开归属——issue 原文
 * 「外层函数」，闭包里的命中归包住它的类字段。
 *
 * 边界登记（与判式类头同一份，宏侧的执行面）：
 * - Dynamic **读**存取器（TField(e, FDynamic) 的读位）未实证、**不发射**；
 *   probe 已证实其形状（TUnop/TBinop 之外的裸 TField FDynamic），将来实证后
 *   扩面只在本类加 dynRead 发射，判式 kind 是不透明键段无需改。
 * - `d.prop++`/`d.prop--`（TUnop OpIncrement/OpDecrement）同是写语义，但
 *   issue 点名只收 OpAssign/OpAssignOp，仓内零此形态（2026-12-06 实测），
 *   不发射；probe 存 /tmp 已验证形状，扩面同样只动本类。
 * - 非存取器名的 Dynamic 写（tipText 类）hxcpp 同样抛 Invalid field，但
 *   名字级无法区分「素材剪辑」与「协议匿名对象」（后者 cpp 上合法）——
 *   不纳入本门，scan_dyn_writes.py 保留作 triage 线索（issue 原文边界）。
 *
 * 行号取得：PositionTools.toLocation 在宏上下文可用（probe 实测），但为免
 * 版本敏感留了同等 fallback——读文件按字节数换行（1 基）。文件内容按路径
 * 缓存（一次扫描同文件命中多条时不重复读盘）。
 */
class DynAccessMacro {
	/** 存取器集合导出行前缀（非命中行：不吃判式的 HIT_PREFIX 前缀判）。 */
	static inline final PROPS_PREFIX:String = "dyn-access-props: ";

	/** 命中行输出缓冲（发射前统一排序：跨运行逐字节稳定，与判式报告面同源）。 */
	static var hits:Array<{file:String, line:Int, fn:String, kind:String, prop:String}> = [];

	/** 文件内容缓存（行号 fallback 用；宏上下文单进程单编译，无失效问题）。 */
	static var fileCache:Map<String, String> = new Map();

	/** 存取器属性名集合（install 期机械导出）。 */
	static var accessorNames:Map<String, Bool> = new Map();

	/** 参与导出的类名清单（导出行的对账面——PR 说明要「来自哪些类」）。 */
	static var classNames:Array<String> = [];

	/**
	 * 入口：`--macro tools.DynAccessMacro.install(['src/', 'tools/fixtures/dyn-access/'])`
	 * scopes 为仓库相对路径前缀（pos.file 相对 classpath 落盘形态，见类头 3）。
	 */
	public static function install(scopes:Array<String>) {
		exportAccessorNames();
		// static 状态跨编译复用是编译服务器场景的坑——本门每次扫描都是新进程，
		// 但 defensive 清空（hits 重入不重影）
		hits = [];
		Context.onAfterTyping(function(modules) scanAll(modules, scopes));
	}

	// ---- 存取器集合导出（init-macro 期） ----

	static function exportAccessorNames():Void {
		accessorNames = new Map();
		var modules = enumerateOpenflDisplayModules();
		var classCount = 0;
		for (moduleName in modules) {
			var types:Array<Type> = null;
			try {
				types = Context.getModule(moduleName);
			} catch (e:Dynamic) {
				// 个别模块在 cpp 目标编不过（html5-only 实现层）：跳过而不是
				// 全门塌掉——DisplayObject 树的主体（display 包核心类）编不过
				// 时扫描面会在自检红样本上现形（注入自检兜住失声）
				continue;
			}
			for (t in types) {
				switch (t) {
					case TInst(c, _):
						if (isDisplayObjectClass(c)) {
							classCount++;
							classNames.push(c.get().module);
							collectAccessors(c);
						}
					default:
				}
			}
		}
		var names = [for (name in accessorNames.keys()) name];
		names.sort(Reflect.compare);
		classNames.sort(Reflect.compare);
		Sys.println(PROPS_PREFIX + "count=" + names.length + " classes=" + classCount
			+ " classNames=" + classNames.join(",") + " names=" + names.join(","));
	}

	/** 各 classpath 上 openfl/display/ 与 openfl/text/ 直接 .hx 的模块名清单
	 * （递归不进子目录：`_internal` 是 openfl 实现层不是 API 面，text/engine
	 * 同理不属于显示对象族——「openfl.display.* / openfl.text.*」按直接包读）。 */
	static function enumerateOpenflDisplayModules():Array<String> {
		var seen = new Map<String, Bool>();
		var out:Array<String> = [];
		for (cp in Context.getClassPath()) {
			var base = cp;
			while (StringTools.endsWith(base, "/") && base.length > 1) base = base.substr(0, base.length - 1);
			if (base == "") base = ".";
			for (pack in ["openfl/display", "openfl/text"]) {
				var dir = base + "/" + pack;
				if (!sys.FileSystem.exists(dir) || !sys.FileSystem.isDirectory(dir)) continue;
				for (file in sys.FileSystem.readDirectory(dir)) {
					if (!StringTools.endsWith(file, ".hx")) continue;
					var stem = file.substr(0, file.length - 3);
					if (stem.indexOf(".") >= 0) continue; // 非模块文件
					var moduleName = StringTools.replace(pack, "/", ".") + "." + stem;
					if (seen.exists(moduleName)) continue;
					seen.set(moduleName, true);
					out.push(moduleName);
				}
			}
		}
		out.sort(Reflect.compare);
		return out;
	}

	/** 类是 openfl.display.DisplayObject 本体或其后裔（沿 superClass 链）。 */
	static function isDisplayObjectClass(c:Ref<ClassType>):Bool {
		var cur:Null<ClassType> = c.get();
		while (cur != null) {
			if (cur.module == "openfl.display.DisplayObject" && cur.name == "DisplayObject") return true;
			if (cur.superClass == null) return false;
			cur = cur.superClass.t.get();
		}
		return false;
	}

	/** read 或 write 为 AccCall 的 FVar 字段名进集合（实例字段 + 静态字段：
	 *  判据只看名字，实例/静态分面是类型层的事，名字集合不分家）。 */
	static function collectAccessors(c:Ref<ClassType>):Void {
		var cl = c.get();
		for (f in cl.fields.get().concat(cl.statics.get())) {
			switch (f.kind) {
				case FVar(read, write):
					if (read == AccCall || write == AccCall) accessorNames.set(f.name, true);
				default:
			}
		}
	}

	// ---- TypedExpr 扫描（onAfterTyping） ----

	static function scanAll(modules:Array<ModuleType>, scopes:Array<String>):Void {
		for (mt in modules) {
			switch (mt) {
				case TClassDecl(c):
					var cl = c.get();
					var fields = cl.fields.get().concat(cl.statics.get());
					if (cl.constructor != null) fields.push(cl.constructor.get());
					for (f in fields) {
						var e = f.expr();
						if (e != null) walk(e, f.name, scopes);
					}
				case TAbstract(a):
					// abstract 的实现类（impl）挂着真函数体；src 里几乎没有
					// abstract，但扫到比漏掉强——命中位置过滤在发射侧统一做
					var ab = a.get();
					if (ab.impl != null) {
						for (f in ab.impl.get().statics.get()) {
							var e = f.expr();
							if (e != null) walk(e, f.name, scopes);
						}
					}
				default:
			}
		}
		// 发射统一排序：宏遍历序依赖编译器内部顺序，输出序必须跨运行稳定
		hits.sort(function(a, b) {
			if (a.file != b.file) return Reflect.compare(a.file, b.file);
			if (a.line != b.line) return a.line - b.line;
			if (a.kind != b.kind) return Reflect.compare(a.kind, b.kind);
			return Reflect.compare(a.prop, b.prop);
		});
		for (hit in hits) {
			Sys.println(DynAccessVerdict.HIT_PREFIX + hit.file + "|" + hit.line + "|" + hit.fn + "|" + hit.kind + "|" + hit.prop);
		}
	}

	static function walk(e:TypedExpr, fn:String, scopes:Array<String>):Void {
		switch (e.expr) {
			case TBinop(op, e1, _):
				switch (op) {
					case OpAssign, OpAssignOp(_):
						switch (e1.expr) {
							case TField(_, FDynamic(name)):
								emit(e1.pos, fn, "dynWrite", name, scopes);
							default:
						}
					default:
				}
			case TCall(callee, args):
				var reflectKind = reflectCallKind(callee);
				if (reflectKind != null) {
					// Reflect.field(o, name) / Reflect.setField(o, name, v)：
					// 名字在第 2 参（args[1]），必须常量串——变量拼出来的静态
					// 不可判，不发射（边界与判式类头一致）
					if (args.length >= 2) {
						switch (args[1].expr) {
							case TConst(TString(name)):
								emit(e.pos, fn, reflectKind, name, scopes);
							default:
						}
					}
				}
			default:
		}
		TypedExprTools.iter(e, function(sub) walk(sub, fn, scopes));
	}

	/** callee 是 std Reflect 的 field/setField 静态访问 → 命中面别，否则 null。 */
	static function reflectCallKind(callee:TypedExpr):Null<String> {
		return switch (callee.expr) {
			case TField(_, FStatic(c, cf)):
				var cl = c.get();
				if (cl.module == "Reflect" && cl.name == "Reflect") {
					switch (cf.get().name) {
						case "field": "reflectGet";
						case "setField": "reflectSet";
						default: null;
					}
				} else null;
			default: null;
		}
	}

	/** 命中发射：pos 落作用域前缀内 且 name 在存取器集合才记。 */
	static function emit(pos:Position, fn:String, kind:String, name:String, scopes:Array<String>):Void {
		if (!accessorNames.exists(name)) return;
		var file = Context.getPosInfos(pos).file;
		if (!inScope(file, scopes)) return;
		hits.push({file: file, line: lineOf(pos), fn: fn, kind: kind, prop: name});
	}

	static function inScope(file:String, scopes:Array<String>):Bool {
		for (prefix in scopes) {
			if (StringTools.startsWith(file, prefix)) return true;
		}
		return false;
	}

	/** 1 基行号：优先 PositionTools.toLocation（宏上下文实测可用），
	 *  失败时读文件按字节数换行兜底。 */
	static function lineOf(pos:Position):Int {
		var loc = null;
		try {
			loc = haxe.macro.PositionTools.toLocation(pos);
		} catch (e:Dynamic) {}
		if (loc != null && loc.range != null) return loc.range.start.line;
		var info = Context.getPosInfos(pos);
		var content = fileCache.exists(info.file) ? fileCache.get(info.file) : null;
		if (content == null) {
			try {
				content = sys.io.File.getContent(info.file);
			} catch (e:Dynamic) {
				content = "";
			}
			fileCache.set(info.file, content);
		}
		var line = 1;
		var end = info.min < content.length ? info.min : content.length;
		for (i in 0...end) {
			if (StringTools.fastCodeAt(content, i) == "\n".code) line++;
		}
		return line;
	}
}
