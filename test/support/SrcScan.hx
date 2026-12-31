package support;

import sys.FileSystem;
import sys.io.File;

/**
 * 全量扫描源码的测试共用的去注释/缓存基础设施（issue #526）。
 *
 * 【为什么存在】`haxe test.hxml` 在容器里一度 3 分 50 秒（2026-12-31 实测
 * 4m07s），instrument 计时后的大头是三个测试类反复对同一批源文件做逐字符
 * 处理：shim.SymbolShimCoverageTest（63.7s，三个方法各自重扫全 src 树）、
 * FDogMaterialLibrariesTest（64.5s，五个方法各自重解 nc_data.php）、
 * shim.DogFrameScriptCompensationTest（46.6s，四个方法同病）。去注释
 * （stripComments）在五个测试类里有逐字相同的拷贝。本类是三件事的落点：
 *
 * 1. stripComments/tokenize 的单份共享实现（原逐字符算法逐字保留——
 *    eval 上解释器循环是硬地板：实测 indexOf+addSub 整段复制版反而慢
 *    2-5 倍（逐字节等价、2 万条 fuzz 与全 src 树 5044 件零差异验证过，
 *    但 indexOf 的解释器调用开销压过拷贝节省），所以共享版不做算法替换，
 *    只做合并 + 缓存）；
 * 2. 进程内缓存：同一文件的 File.getContent + stripComments 结果只算一次
 *    （strippedFile），锚文本拼接（anchorSource）只算一次。legacy/ 与 src/
 *    在测试进程内是只读输入，缓存不失效；
 * 3. tokenize 用 charCodeAt 整型比较代替 charAt 字符串比较、字符串内容
 *    整段 addSub 复制——输出逐 token 与原版一致（全 src 树前 30 大文件
 *    逐 token 对拍 + 合成边界用例零差异），速度约 1.4 倍。
 *
 * 【缓存的只读契约】strippedFile/anchorSource 返回的是共享 String（String
 * 不可变，天然安全）。调用方不得依赖「每次调用重新读盘」——测试进程内
 * src/ 不会变，若有测试自己改写 src/ 文件再断言（当前不存在这种测试），
 * 它必须自己读文件不走缓存。
 *
 * 【不在本类的东西】scanLiterals/scanIndirectLiterals/isAnchored 是
 * SymbolShimCoverageTest 的判定逻辑（词表/白名单语义归那个门所有），
 * 只共享机制不共享判式；nc_data.php 的 asset 表解析在 support/NcAssets.hx。
 */
class SrcScan {

	// ---- stripComments：逐字符状态机（原版算法逐字保留） ----

	// 剥掉行注释/块注释（字符串内容原样保留）。换行保留——行号按剥后文本数
	// 与源文件一致。EReg 做不到「字符串外的注释」这个上下文，只能手写状态机。
	// 算法逐字复制自 shim.SymbolShimCoverageTest 等五处的同名拷贝（issue #526
	// 合并成单份）；eval 实测逐字符解释器循环是不可再压的地板，提速全靠缓存。
	public static function stripComments(text:String):String {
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
					out.add(c);
					i++;
					continue;
				}
				if (c == "'") {
					state = "sq";
					out.add(c);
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
			// dq / sq：字符串内容原样拷贝（含转义对），只在配对引号处出串
			if (c == "\\" && i + 1 < n) {
				out.add(c);
				out.add(text.charAt(i + 1));
				i += 2;
				continue;
			}
			out.add(c);
			if (state == "dq" && c == "\"") {
				state = "code";
			} else if (state == "sq" && c == "'") {
				state = "code";
			}
			i++;
		}
		return out.toString();
	}

	// ---- 进程内缓存（只读输入，评测进程内不失效） ----

	static var stripCache:Map<String, String> = null;

	// 读文件 + 去注释，同一路径在进程内只做一次。issue #526 的提速主机制：
	// SymbolShimCoverageTest 的 scanAllLiterals/nativeMap/anchorSource 与
	// FDog/Tool/Plane 三个 MaterialLibrariesTest 的 anchorSource 此前对
	// src/shim/SymbolClass.hx 与 DceAnchor*.hx 各剥 4-8 遍。
	public static function strippedFile(path:String):String {
		if (stripCache == null) {
			stripCache = new Map<String, String>();
		}
		var hit = stripCache.get(path);
		if (hit != null) {
			return hit;
		}
		var stripped = stripComments(File.getContent(path));
		stripCache.set(path, stripped);
		return stripped;
	}

	// src/ 下全部 .hx 路径（含 mc/wild 树），排序保证失败报告确定
	//（readDirectory 的 fs 序不可依赖，SeedMaterialLibrariesTest.hx:69-70
	// 同款）。原 SymbolShimCoverageTest.srcFiles 的共享版。
	public static function srcFiles():Array<String> {
		var out:Array<String> = [];
		walkSrc("src", out);
		out.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		return out;
	}

	static function walkSrc(dir:String, out:Array<String>):Void {
		for (entry in FileSystem.readDirectory(dir)) {
			var path = dir + "/" + entry;
			if (FileSystem.isDirectory(path)) {
				walkSrc(path, out);
			} else if (StringTools.endsWith(entry, ".hx")) {
				out.push(path);
			}
		}
	}

	static var anchorCache:String = null;

	// dce 锚的权威文本：src/shim/SymbolClass.hx（dceAnchor 表）+
	// src/shim/DceAnchor*.hx 分块（// issue #215：3918 条族锚并进单文件后
	// cpp 巨型 TU 让 NDK clang 段错误，生长档族锚拆块）。剥注释后拼接——
	// 锚表分组注释里的类名引述不许误判为锚条目。四个 MaterialLibrariesTest
	// 与 SymbolShimCoverageTest 的五份逐字相同拷贝合并成此单份 + 缓存
	//（issue #526）。
	public static function anchorSource():String {
		if (anchorCache != null) {
			return anchorCache;
		}
		var buf = new StringBuf();
		buf.add(strippedFile("src/shim/SymbolClass.hx"));
		buf.add("\n");
		var chunks:Array<String> = [];
		for (entry in FileSystem.readDirectory("src/shim")) {
			if (StringTools.startsWith(entry, "DceAnchor") && StringTools.endsWith(entry, ".hx")) {
				chunks.push(entry);
			}
		}
		chunks.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		for (entry in chunks) {
			buf.add(strippedFile("src/shim/" + entry));
			buf.add("\n");
		}
		anchorCache = buf.toString();
		return anchorCache;
	}

	// ---- tokenize：charCodeAt 整型比较的快版（输出逐 token 与原版一致） ----

	// 词法单元：word（标识符/关键字）、str（字符串字面量内容）、num、sym
	//（单字符标点；==/=>/!=/>=/<=/+=/-=/*=/&= 等 X= 复合符合并为一个 sym，
	// 防把 `x == "a"` 的尾 `=` 误当赋值）。原版逐 charAt 字符串比较，
	// 本版换 charCodeAt 整型比较 + 字符串内容整段 addSub——逐 token 输出
	// 与原版完全一致（2026-12-31 全 src 树前 30 大文件逐 token 对拍 +
	// 合成边界用例零差异，issue #526 PR 说明附数据）。注意 str token 的
	// line 是扫完串之后的行号（串内换行计入自身行号）——原版如此，照钉。
	public static function tokenize(code:String):Array<{kind:String, val:String, line:Int}> {
		var toks:Array<{kind:String, val:String, line:Int}> = [];
		var i = 0;
		var n = code.length;
		var line = 1;
		while (i < n) {
			var c0 = code.charCodeAt(i);
			if (c0 == 10) {
				line++;
				i++;
				continue;
			}
			if (c0 == 32 || c0 == 9 || c0 == 13) {
				i++;
				continue;
			}
			if (c0 == 34 || c0 == 39) {
				var q = c0;
				var j = i + 1;
				var buf = new StringBuf();
				var chunkStart = j;
				while (j < n) {
					var cc = code.charCodeAt(j);
					if (cc == 92 && j + 1 < n) {
						if (j > chunkStart) {
							buf.addSub(code, chunkStart, j - chunkStart);
						}
						buf.addSub(code, j, 2);
						j += 2;
						chunkStart = j;
						continue;
					}
					if (cc == q) {
						break;
					}
					if (cc == 10) {
						line++;
					}
					j++;
				}
				if (j > chunkStart) {
					buf.addSub(code, chunkStart, j - chunkStart);
				}
				toks.push({kind: "str", val: buf.toString(), line: line});
				i = j + 1;
				continue;
			}
			var isAlpha = (c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122) || c0 == 95 || c0 == 36;
			var isDigit = c0 >= 48 && c0 <= 57;
			if (isAlpha) {
				var j = i + 1;
				while (j < n) {
					var dc = code.charCodeAt(j);
					if (!((dc >= 65 && dc <= 90) || (dc >= 97 && dc <= 122) || (dc >= 48 && dc <= 57) || dc == 95 || dc == 36)) {
						break;
					}
					j++;
				}
				toks.push({kind: "word", val: code.substring(i, j), line: line});
				i = j;
				continue;
			}
			if (isDigit) {
				var j = i + 1;
				while (j < n) {
					var dc = code.charCodeAt(j);
					if (!((dc >= 48 && dc <= 57) || (dc >= 97 && dc <= 122) || dc == 46 || dc == 95)) {
						break;
					}
					j++;
				}
				toks.push({kind: "num", val: code.substring(i, j), line: line});
				i = j;
				continue;
			}
			var c = code.charAt(i);
			if ((c0 == 61 || c0 == 33 || c0 == 60 || c0 == 62 || c0 == 43 || c0 == 45 || c0 == 42 || c0 == 47 || c0 == 37 || c0 == 38 || c0 == 124 || c0 == 94)
				&& i + 1 < n && code.charCodeAt(i + 1) == 61) {
				toks.push({kind: "sym", val: c + "=", line: line});
				i += 2;
				continue;
			}
			if (c0 == 61 && i + 1 < n && code.charCodeAt(i + 1) == 62) {
				toks.push({kind: "sym", val: "=>", line: line});
				i += 2;
				continue;
			}
			toks.push({kind: "sym", val: c, line: line});
			i++;
		}
		return toks;
	}
}
