package tools;

import format.abc.Data.ABCData;
import format.abc.Data.OpCode;
import format.abc.Reader as AbcReader;
import format.as1.Data.Action;
import format.as1.Data.PushItem;
import format.as1.Reader as As1Reader;
import format.swf.Reader as SwfReader;
import format.swf.Data.SWFTag;
import format.tools.Inflate;
import haxe.io.Bytes;
import haxe.io.BytesInput;
import sys.io.File;
import tools.FrameScriptSurvey.FrameScriptBinding;
import tools.FrameScriptSurvey.FrameScriptOp;

/**
 * issue #58 帧脚本清查器（一次性 CLI，容器内跑）：
 *   haxe -cp tools -lib format -main tools.FrameScriptAudit --interp
 * 扫 assets/legacy-assets.txt 清单内全部 swf 的根级 DoABC（72/82 都收），
 * 逐类解构造器 → tools.FrameScriptSurvey.ctorBindings 得 addFrameScript
 * 登记表，逐登记解 frameN 方法体 → isBodyEmpty 分流「空体 / 实义」，打印
 * 全量报告（stdout，贴 PR 说明 / issue 评论，不提交文件——spec/ 受保护，
 * 报告类产物不入库）。
 *
 * 与 #56（T3 时间轴门禁）的分工：#56 只推得出脚本在哪些帧（scriptFrames，
 * 镜像运行侧），本工具解构造器实参与方法体字节码（DumpAbcMethod 先例：
 * format.abc.Reader + OpReader），是补偿登记表（shim/
 * FrameScriptCompensation）的逐条出处数据。#56 的读法这里复用两条：format
 * Reader 主路 + a6291_1 的长度走查 fallback（PlaceObject3 className 在
 * Reader.hx:961 抛 Eof）；SymbolClass(76) 的 cid 0 = 主时间轴文档类绑定。
 *
 * 只扫根级 ABC——素材 swf 的 DoABC 全在根级（见 tools/tools/
 * TimelineExtract.hx 头注的清单实测），多枚 DoABC 全收（Flash 执行全部 ABC
 * 的帧脚本；#56 只认最后一枚是「openfl 运行侧看得到什么」的镜像，清查要的
 * 是「原版有什么」）。
 *
 * #404 第二面：帧级 AS2 动作 tag DoAction(12)/DoInitAction(59)——#353 狗族
 * 清查时这层盲区靠人工 raw 走查覆盖（handbook frame-scripts 页 #353 节），
 * 本面工具化后未来族清查免人工。root 与 DefineSprite(39) 嵌套时间轴都收
 * （AS2 帧动作按 SWF 结构写在所在层自己的标签流里，只扫根级会把嵌套
 * 时间轴的帧动作重新变成盲区）；DoAction 按所在层的 ShowFrame 计数标
 * 1 基帧号、DoInitAction 标 sprite cid。tag 体经 format.as1.Reader 解成
 * 动作概要（常量池 push 项解析成串），与 DoABC 面同形：逐资产条数 +
 * 内容概要 + 汇总。as1 Reader 对 AFunction/AFunction2/ATry/AWith 只读头
 * 不跳嵌套体（format/as1/Reader.hx 读 codeLength 后不 seek）——命中即
 * 标注「人工 raw 走查」，不冒充解码；format 主路读不动的件 raw 走查
 * fallback 同面同收（readRawWalk 递归下 DefineSprite）。
 */
class FrameScriptAudit {
	/** 清单行 → legacy/deploy/QFarmFlash/ 下的绝对路径（目录条目展开成
	 *  旗下 *.swf，sync-legacy-assets.sh 的目录整拷同款语义）。 */
	static function main() {
		var manifest:Array<String> = [];
		for (line in File.getContent("assets/legacy-assets.txt").split("\n")) {
			var t = StringTools.trim(line);
			if (t == "" || StringTools.startsWith(t, "#")) {
				continue;
			}
			manifest.push(t);
		}

		var files:Array<String> = [];
		for (rel in manifest) {
			var path = "legacy/deploy/QFarmFlash/" + rel;
			if (!sys.FileSystem.exists(path)) {
				Sys.println('!! 清单路径不存在：$rel');
				continue;
			}
			if (sys.FileSystem.isDirectory(path)) {
				for (f in rcollect(path)) {
					files.push(f);
				}
			} else {
				files.push(path);
			}
		}
		files.sort(Reflect.compare);

		var assetsWithoutAbc:Int = 0;
		var totalBindings:Int = 0;
		var totalEmpty:Int = 0;
		var totalMeaningful:Int = 0;
		var meaningfulAssets:Array<String> = [];
		var anomalies:Array<String> = [];
		// #404 帧级动作面（DoAction 12 / DoInitAction 59）
		var totalDoAction:Int = 0;
		var totalDoInit:Int = 0;
		var faAssets:Array<String> = [];
		var faOnlyAssets:Int = 0; // 无 ABC 而带帧级动作（旧 DoABC 面会整件跳过）的件数

		for (path in files) {
			var bytes = File.getBytes(path);
			var tags:ParsedSwf;
			try {
				tags = readWithFormatLib(bytes);
			} catch (e:Dynamic) {
				tags = readRawWalk(bytes); // a6291_1 同款 fallback
			}
			var rel = path.substr("legacy/deploy/QFarmFlash/".length);
			var faDoAction = countKind(tags.frameActions, "DoAction");
			var faDoInit = countKind(tags.frameActions, "DoInitAction");
			var faHit = faDoAction + faDoInit > 0;
			if (tags.abcs.length == 0) {
				assetsWithoutAbc++;
				// 旧面（DoABC）对无 ABC 件整件跳过；帧级动作面把带动作的这类
				// 件收进来（AS2 素材可以没有 ABC）——两个面都空才跳
				if (!faHit) {
					continue;
				}
				faOnlyAssets++;
			}
			Sys.println('');
			var abcPart = tags.abcs.length > 0 ? 'DoABC ×${tags.abcs.length}' : '无 ABC';
			Sys.println('== $rel（$abcPart；帧级动作 DoAction ×$faDoAction / DoInitAction ×$faDoInit${tags.via == "raw" ? "，raw 走查" : ""}）');
			var assetHasMeaningful = false;
			for (abc in tags.abcs) {
				// className → SymbolClass 绑定 cid（cid 0 = 主轴文档类）
				var data:ABCData;
				try {
					data = new AbcReader(new BytesInput(abc)).read();
				} catch (e:Dynamic) {
					Sys.println('   (ABC 解不动：$e)');
					continue;
				}
				var bodies = new Map<Int, format.abc.Data.Function>();
				for (b in data.functions) {
					bodies.set(b.type.asInt(), b);
				}
				for (c in data.classes) {
					var className = fullClassName(data, c.name);
					if (className == "?") {
						continue;
					}
					// 帧脚本登记只在构造器里；有 frameN 方法名而无登记的类
					// （死了的脚本/反射调用）单列为异常
					var ctorIdx = c.constructor.asInt();
					var ctorBody = bodies.get(ctorIdx);
					var bindings:Array<FrameScriptBinding> = [];
					if (ctorBody != null) {
						bindings = FrameScriptSurvey.ctorBindings(mirrorOps(data, decodeOps(ctorBody)));
					}
					var frameMethodBodies = new Map<String, Array<FrameScriptOp>>();
					for (f in c.fields) {
						switch (f.kind) {
							case FMethod(m, _, _, _):
								var mname = nameStr(data, f.name);
								if (mname != null && ~/^frame\d+$/.match(mname)) {
									var body = bodies.get(m.asInt());
									frameMethodBodies.set(mname, body == null ? null : mirrorOps(data, decodeOps(body)));
								}
							default:
						}
					}
					if (bindings.length == 0) {
						// 无 addFrameScript：frameN 方法若存在则记异常（Flash
						// 不执行未被登记的帧脚本）
						for (mname in frameMethodBodies.keys()) {
							anomalies.push('$rel $className 有 $mname 方法但构造器无 addFrameScript 登记');
						}
						continue;
					}
					var binding = describeBinding(data, tags.bindings, className);
					Sys.println('   class $className$binding');
					for (b in bindings) {
						totalBindings++;
						var ops = frameMethodBodies.get(b.method);
						if (ops == null) {
							anomalies.push('$rel $className frame${b.frame} 登记的方法 ${b.method} 无方法体');
							Sys.println('      frame${b.frame} ← ${b.method}：无方法体（异常）');
							continue;
						}
						if (FrameScriptSurvey.isBodyEmpty(ops)) {
							totalEmpty++;
							Sys.println('      frame${b.frame} ← ${b.method}：空体');
						} else {
							totalMeaningful++;
							assetHasMeaningful = true;
							Sys.println('      frame${b.frame} ← ${b.method}：实义（${ops.length} op）');
							Sys.println('        ' + ops.map(opName).join(" "));
						}
					}
				}
			}
			if (faHit) {
				faAssets.push(rel);
				totalDoAction += faDoAction;
				totalDoInit += faDoInit;
				// 帧级动作内容块排在 DoABC 面类块之后（旧面的行序不动，报告
				// 可直接对拍）
				for (t in tags.frameActions) {
					printFrameAction(t);
				}
			}
			if (assetHasMeaningful) {
				meaningfulAssets.push(rel);
			}
		}

		Sys.println('');
		Sys.println('==== 汇总 ====');
		Sys.println('清单 swf ${files.length} 个：无 ABC（纯素材）$assetsWithoutAbc 个，其余 ${files.length - assetsWithoutAbc} 个含根级 DoABC');
		Sys.println('addFrameScript 登记共 $totalBindings 条：空体 $totalEmpty / 实义 $totalMeaningful');
		Sys.println('实义分布：' + meaningfulAssets.join("、"));
		// 无 ABC 而带帧级动作的备注（双引号内 $ 不插值，先拼进变量）
		var faOnlyNote = faOnlyAssets > 0 ? '（其中 $faOnlyAssets 件无 ABC，旧 DoABC 面会整件跳过）' : '';
		Sys.println('帧级动作 DoAction ×$totalDoAction / DoInitAction ×$totalDoInit：命中 ${faAssets.length}/${files.length} 资产${faAssets.length > 0 ? "——" + faAssets.join("、") : "——全清单零命中"}$faOnlyNote');
		if (anomalies.length > 0) {
			Sys.println('异常（登记与体不配套，人工核对）：');
			for (a in anomalies) {
				Sys.println('   $a');
			}
		}
	}

	// ---- swf → 根级 DoABC 字节 + SymbolClass 绑定 ----

	static function readWithFormatLib(bytes:Bytes):ParsedSwf {
		var swf = new SwfReader(new BytesInput(bytes)).read();
		var out:ParsedSwf = {abcs: [], bindings: new Map(), frameActions: [], via: "format"};
		for (tag in swf.tags) {
			switch (tag) {
				// DoABC(82) 与 RawABC(72) 都收（原版全部 ABC 都可能带帧脚本）
				case TActionScript3(body, _):
					out.abcs.push(body);
				case TSymbolClass(symbols):
					for (sym in symbols) {
						out.bindings.set(sym.className, sym.cid);
					}
				default:
			}
		}
		collectFrameActions(swf.tags, "root", out.frameActions);
		return out;
	}

	/** #404 帧级动作面：本层标签流收 DoAction(12)/DoInitAction(59)；DoAction
	 *  按 ShowFrame 计数标 1 基帧号（tag 出现在第 k 个 ShowFrame 之前 = 帧
	 *  k）；DefineSprite(39) 体内递归同收——AS2 帧动作写在所在层自己的标签
	 *  流里，只扫根级会漏嵌套时间轴。 */
	static function collectFrameActions(tags:Array<SWFTag>, at:String, out:Array<FrameActionTag>):Void {
		var frame = 1;
		for (tag in tags) {
			switch (tag) {
				case TShowFrame:
					frame++;
				case TDoActions(data):
					out.push({kind: "DoAction", at: at, frame: frame, sprite: null, data: data});
				case TDoInitActions(id, data):
					out.push({kind: "DoInitAction", at: at, frame: 0, sprite: id, data: data});
				case TClip(id, _, sub):
					collectFrameActions(sub, 'sprite#$id', out);
				default:
			}
		}
	}

	/** a6291_1 的 fallback：只解 SymbolClass/DoABC(82/72)/帧级动作(12/59)，
	 *  其余按长度跳过（能活过 Reader 读不动的坏 PlaceObject3 的原因，
	 *  TimelineExtract 同款）。DefineSprite(39) 体内递归同走（帧级动作面收
	 *  嵌套时间轴）；ShowFrame 计数推进供帧级动作标帧号。 */
	static function readRawWalk(bytes:Bytes):ParsedSwf {
		var b = bytes;
		if (b.get(0) == 'C'.code && b.get(1) == 'W'.code && b.get(2) == 'S'.code) {
			var head = b.sub(0, 8);
			var body = Inflate.run(b.sub(8, b.length - 8));
			var all = Bytes.alloc(8 + body.length);
			all.blit(0, head, 0, 8);
			all.blit(8, body, 0, body.length);
			b = all;
		}
		// 跳 RECT（首字节高 5 位 = nbits，总位 5+4nbits）+ fps(2) + 帧数(2)
		var p = 8;
		var nbits = b.get(p) >> 3;
		p += 1 + Math.ceil(nbits / 2);
		p += 4;
		var out:ParsedSwf = {abcs: [], bindings: new Map(), frameActions: [], via: "raw"};
		rawWalk(b, p, b.length, "root", out);
		return out;
	}

	static function rawWalk(b:Bytes, p:Int, end:Int, at:String, out:ParsedSwf):Void {
		var frame = 1;
		while (p < end - 1) {
			var h = readU16(b, p);
			var code = h >> 6;
			var len = h & 63;
			p += 2;
			if (len == 63) {
				len = readU32(b, p);
				p += 4;
			}
			if (code == 0) break;
			if (p + len > end) break; // 烂尾防御
			switch (code) {
				case 1: // ShowFrame：帧号推进（帧级动作定位用）
					frame++;
				case 76: // SymbolClass
					var n = readU16(b, p);
					var q = p + 2;
					for (_ in 0...n) {
						var cid = readU16(b, q);
						q += 2;
						var nameLen = cstringLen(b, q);
						out.bindings.set(b.getString(q, nameLen), cid);
						q += nameLen + 1;
					}
				case 82: // DoABC：flags u32 + \0 名 + ABC 体
					var nameLen = cstringLen(b, p + 4);
					var abcStart = p + 4 + nameLen + 1;
					if (abcStart <= p + len) {
						out.abcs.push(b.sub(abcStart, p + len - abcStart));
					}
				case 72: // RawABC：整段是 ABC 体
					out.abcs.push(b.sub(p, len));
				case 12: // DoAction：整段是 AS2 动作体
					out.frameActions.push({kind: "DoAction", at: at, frame: frame, sprite: null, data: b.sub(p, len)});
				case 59: // DoInitAction：u16 sprite cid + 动作体
					if (len >= 2) {
						out.frameActions.push({kind: "DoInitAction", at: at, frame: 0, sprite: readU16(b, p), data: b.sub(p + 2, len - 2)});
					}
				case 39: // DefineSprite：u16 cid + u16 帧数 + 同构标签流
					if (len >= 4) {
						rawWalk(b, p + 4, p + len, 'sprite#${readU16(b, p)}', out);
					}
				default:
			}
			p += len;
		}
	}

	// ---- ABC → 镜像 op 流 ----

	static function decodeOps(body:format.abc.Data.Function):Array<OpCode> {
		var out:Array<OpCode> = [];
		var inp = new BytesInput(body.code);
		var opr = new format.abc.OpReader(inp);
		while (inp.position < body.code.length) {
			var b = inp.readByte();
			out.push(opr.readOp(b));
		}
		return out;
	}

	/** format OpCode → FrameScriptOp 镜像（只映射清查相关形态；其余 →
	 *  OOther，isBodyEmpty 按实义不猜）。常量折叠：OSmallInt/OInt/OIntRef/
	 *  OUIntRef → OInt（值同）。 */
	static function mirrorOps(abc:ABCData, ops:Array<OpCode>):Array<FrameScriptOp> {
		var out:Array<FrameScriptOp> = [];
		for (op in ops) {
			var m:FrameScriptOp = switch (op) {
				case OThis: FrameScriptOp.OThis;
				case OScope: FrameScriptOp.OScope;
				case OPop: FrameScriptOp.OPop;
				case ORetVoid: FrameScriptOp.ORetVoid;
				case OSmallInt(v): FrameScriptOp.OInt(v);
				case OInt(v): FrameScriptOp.OInt(v);
				case OIntRef(v): FrameScriptOp.OInt(abc.get(abc.ints, v));
				case OUIntRef(v): FrameScriptOp.OInt(abc.get(abc.uints, v));
				case OString(v): FrameScriptOp.OStr(abc.get(abc.strings, v));
				case OFindProp(n): FrameScriptOp.OFindProp(nameStr(abc, n));
				case OFindPropStrict(n): FrameScriptOp.OFindPropStrict(nameStr(abc, n));
				case OGetProp(n): FrameScriptOp.OGetProp(nameStr(abc, n));
				case OGetLex(n): FrameScriptOp.OGetLex(nameStr(abc, n));
				case OSetProp(n): FrameScriptOp.OSetProp(nameStr(abc, n));
				case OInitProp(n): FrameScriptOp.OInitProp(nameStr(abc, n));
				case OCallProperty(n, argc): FrameScriptOp.OCallProp(nameStr(abc, n), argc);
				case OCallPropVoid(n, argc): FrameScriptOp.OCallPropVoid(nameStr(abc, n), argc);
				case OConstructProperty(n, argc): FrameScriptOp.OConstructProp(nameStr(abc, n), argc);
				case OConstructSuper(argc): FrameScriptOp.OConstructSuper(argc);
				case ODebugReg(_) | ODebugLine(_) | ODebugFile(_) | OTimestamp:
					FrameScriptOp.ODebug(Std.string(op).split("(")[0]);
				default: FrameScriptOp.OOther(Std.string(op).split("(")[0]);
			}
			out.push(m);
		}
		return out;
	}

	/** 报告用的 op 简名。 */
	static function opName(op:FrameScriptOp):String {
		return switch (op) {
			case OInt(v): 'OInt($v)';
			case OStr(v): 'OStr("$v")';
			case OFindProp(n): 'OFindProp($n)';
			case OFindPropStrict(n): 'OFindPropStrict($n)';
			case OGetProp(n): 'OGetProp($n)';
			case OGetLex(n): 'OGetLex($n)';
			case OSetProp(n): 'OSetProp($n)';
			case OInitProp(n): 'OInitProp($n)';
			case OCallProp(n, a): 'OCallProp($n,$a)';
			case OCallPropVoid(n, a): 'OCallPropVoid($n,$a)';
			case OConstructProp(n, a): 'OConstructProp($n,$a)';
			case OConstructSuper(a): 'OConstructSuper($a)';
			case ODebug(n): 'ODebug($n)';
			case OOther(n): 'OOther($n)';
			default: Std.string(op);
		}
	}

	/** 类名（含包名前缀，与 SymbolClass 绑定名同形）。NName 单命名空间 /
	 *  NMulti 命名空间集（取首个非空段）。 */
	static function fullClassName(abc:ABCData, idx:format.abc.Data.IName):String {
		var n = abc.get(abc.names, idx);
		return switch (n) {
			case NName(s, ns):
				var nsName = nsStr(abc, ns);
				var name = abc.get(abc.strings, s);
				nsName == "" ? name : nsName + "." + name;
			case NMulti(s, nsSet):
				var nsName = nsSetStr(abc, nsSet);
				var name = abc.get(abc.strings, s);
				nsName == "" ? name : nsName + "." + name;
			case NParams(inner, _): fullClassName(abc, inner);
			default: "?";
		}
	}

	/** 命名空间集 → 首个命名空间的字符串段（包名）。 */
	static function nsSetStr(abc:ABCData, idx:format.abc.Data.Index<format.abc.Data.NamespaceSet>):String {
		var set = abc.get(abc.nssets, idx);
		if (set == null) return "";
		for (nsIdx in set) {
			var s = nsStr(abc, nsIdx);
			if (s != "" && s != "?") return s;
		}
		return "";
	}

	static function nsStr(abc:ABCData, idx:format.abc.Data.Index<format.abc.Data.Namespace>):String {
		return switch (abc.get(abc.namespaces, idx)) {
			case NPublic(s): abc.get(abc.strings, s);
			case NInternal(s): abc.get(abc.strings, s);
			case NPrivate(s): abc.get(abc.strings, s);
			case NProtected(s): abc.get(abc.strings, s);
			default: "?";
		}
	}

	/** DumpAbcMethod.nameStr 同款：NName/NMulti → 字符串名（ns 段截掉）。 */
	static function nameStr(abc:ABCData, idx:format.abc.Data.IName):String {
		if (idx == null || idx.asInt() == 0) {
			return null;
		}
		var n = abc.get(abc.names, idx);
		return switch (n) {
			case NName(s, _): abc.get(abc.strings, s);
			case NMulti(s, _): abc.get(abc.strings, s);
			case NParams(inner, _): nameStr(abc, inner);
			default: null;
		}
	}

	/** 类的符号绑定描述（报告定位用）。 */
	static function describeBinding(data:ABCData, bindings:Map<String, Int>, className:String):String {
		if (!bindings.exists(className)) {
			return "（无 SymbolClass 绑定——未导出的辅助类）";
		}
		var cid = bindings.get(className);
		return cid == 0 ? "（SymbolClass cid 0 = 主时间轴文档类）" : '（SymbolClass → char#$cid）';
	}

	// ---- #404 帧级动作面：DoAction(12)/DoInitAction(59) 内容概要 ----

	static function countKind(list:Array<FrameActionTag>, kind:String):Int {
		var n = 0;
		for (t in list) {
			if (t.kind == kind) {
				n++;
			}
		}
		return n;
	}

	/** 与 DoABC 面同形：tag 定位行 + 动作流行，空体/实义分流；解不动的显式
	 *  标注人工走查（体十六进制兜底），不静默当空。 */
	static function printFrameAction(t:FrameActionTag):Void {
		var loc = t.kind == "DoInitAction" ? '${t.at}→sprite#${t.sprite}' : '${t.at} frame${t.frame}';
		Sys.println('   [${t.kind} $loc]');
		if (t.data.length == 0) {
			Sys.println('      空体（tag 体 0 字节）');
			return;
		}
		var actions:Array<Action>;
		try {
			actions = new As1Reader(new BytesInput(t.data)).read();
		} catch (e:Dynamic) {
			Sys.println('      as1 解不动：$e——人工 raw 走查（体 ${t.data.length} 字节：${hexHead(t.data, 32)}）');
			return;
		}
		if (actions.length == 0) {
			Sys.println('      空体（仅 End）');
			return;
		}
		var nested = hasNestedCode(actions) ? "——含嵌套代码体，as1 Reader 只读头不跳体，此 op 流不可尽信，人工 raw 走查" : "";
		Sys.println('      实义（${actions.length} op）$nested');
		Sys.println('        ' + renderAs1(actions).join(" "));
	}

	/** format.as1.Action → 概要名。常量池引用（push 项 8/9 型是池下标，
	 *  format.as1 落在 PStack/PStack2）解析成串；AFunction/AFunction2 只报
	 *  codeLength——体不展开（Reader 不跳体，展开必错位）；其余保持枚举名
	 *  （操作数带在 Std.string 里）。 */
	static function renderAs1(actions:Array<Action>):Array<String> {
		var pool:Array<String> = [];
		var parts:Array<String> = [];
		for (a in actions) {
			var s:String;
			switch (a) {
				case AStringPool(strs):
					pool = strs;
					s = 'AStringPool(${strs.length} 串)';
				case APush(items):
					s = 'APush[' + [for (i in items) pushStr(i, pool)].join(",") + ']';
				case AFunction(infos):
					s = 'AFunction(${infos.name == "" ? "<匿名>" : infos.name},codeLength=${infos.codeLength}——嵌套体不展开，人工 raw 走查)';
				case AFunction2(infos):
					s = 'AFunction2(${infos.name == "" ? "<匿名>" : infos.name},codeLength=${infos.codeLength}——嵌套体不展开，人工 raw 走查)';
				case AUnknown(id, _):
					s = 'AUnknown(0x${StringTools.hex(id, 2)})——非标 action，人工 raw 走查';
				default:
					s = Std.string(a);
			}
			parts.push(s);
		}
		return parts;
	}

	/** push 项概要。 */
	static function pushStr(p:PushItem, pool:Array<String>):String {
		return switch (p) {
			case PString(s): '"$s"';
			case PFloat(f) | PDouble(f): '$f';
			case PInt(i): '$i';
			case PBool(b): '$b';
			case PNull: 'null';
			case PUndefined: 'undefined';
			case PReg(r): 'reg:$r';
			case PStack(n) | PStack2(n):
				// push 项 8/9 型是常量池下标（format.as1 映射为 PStack/PStack2）
				n >= 0 && n < pool.length ? '"${pool[n]}"' : 'stack:$n';
		}
	}

	/** as1 Reader 对 AFunction/AFunction2/ATry/AWith 只读头不跳嵌套体
	 *  （format/as1/Reader.hx 读 codeLength 后不 seek）——这些之后的 op 流
	 *  可能错位，命中即在报告里点名人工走查，不冒充解码。 */
	static function hasNestedCode(actions:Array<Action>):Bool {
		for (a in actions) {
			switch (a) {
				case AFunction(_) | AFunction2(_) | ATry(_) | AWith(_):
					return true;
				default:
			}
		}
		return false;
	}

	static function hexHead(data:Bytes, max:Int):String {
		var n = data.length < max ? data.length : max;
		return data.sub(0, n).toHex() + (data.length > max ? '…' : '');
	}

	// ---- 走查的底层字节读取（小端，TimelineExtract 同款） ----

	static inline function readU16(b:Bytes, p:Int):Int {
		return b.get(p) | (b.get(p + 1) << 8);
	}

	static inline function readU32(b:Bytes, p:Int):Int {
		return b.get(p) | (b.get(p + 1) << 8) | (b.get(p + 2) << 16) | (b.get(p + 3) << 24);
	}

	static function cstringLen(b:Bytes, p:Int):Int {
		var q = p;
		while (q < b.length && b.get(q) != 0) q++;
		return q - p;
	}

	static function rcollect(dir:String):Array<String> {
		var out:Array<String> = [];
		for (name in sys.FileSystem.readDirectory(dir)) {
			var p = dir + "/" + name;
			if (sys.FileSystem.isDirectory(p)) {
				out = out.concat(rcollect(p));
			} else if (StringTools.endsWith(p, ".swf")) {
				out.push(p);
			}
		}
		return out;
	}
}

// 模块级（Haxe 4 类体内不放 typedef，TimelineExtract 同款）
typedef ParsedSwf = {
	/** 根级 DoABC(72/82) 的 ABC 体（全部收，见类头注） */
	abcs:Array<Bytes>,
	/** SymbolClass(76) className → cid（cid 0 = 主时间轴文档类绑定） */
	bindings:Map<String, Int>,
	/** #404 帧级动作 tag：DoAction(12)/DoInitAction(59)，root 与 DefineSprite
	 *  嵌套时间轴都收（见类头注） */
	frameActions:Array<FrameActionTag>,
	via:String
};

/** 一枚帧级动作 tag。DoAction 的 frame = 所在层标签流的 1 基帧号（ShowFrame
 *  计数推进）；DoInitAction 无帧语义，sprite = 头部 u16 sprite cid。 */
typedef FrameActionTag = {
	/** "DoAction" | "DoInitAction" */
	kind:String,
	/** 所在层："root" | "sprite#<cid>" */
	at:String,
	/** DoAction：1 基帧号；DoInitAction：0（无帧语义） */
	frame:Int,
	/** DoInitAction：sprite cid；DoAction：null */
	sprite:Null<Int>,
	/** AS2 动作体（DoInitAction 已剥掉头部 2 字节 cid） */
	data:Bytes
};
