// 一次性帧脚本证据提取工具（issue #249，用后可删）。
// 动机：T3 全量对拍的 gotoAndPlay 族诚实红资产要进 GateExemptions 登记表，
// 裁决记录需要字节级出处——「哪个剪辑、哪帧、脚本真把播放头改走」。FFDec
// 反编译不覆盖这些素材 swf（不在五代码 swf 内），字节码是唯一依据。
// 用法（容器内，仓库根目录）：
//   haxe -cp tools -lib format -main DumpFrameScriptEvidence -neko /tmp/evidence.n
//   neko /tmp/evidence.n <swf路径>...
// 输出：每个含 addFrameScript 的类：构造器的帧号↔方法映射 + 每个帧脚本方法里
// 的播放头改写调用（gotoAndPlay/gotoAndStop 窗口，前后 6 个 op 上下文）。
// 同款 DumpAbcMethod.hx（#20/#42）的 decode/opStr 机器。

import format.abc.Data;
import haxe.io.BytesInput;
import sys.io.File;

class DumpFrameScriptEvidence {
	public static function main() {
		for (path in Sys.args()) {
			Sys.println("#### " + path);
			var bytes = File.getBytes(path);
			var swf = new format.swf.Reader(new BytesInput(bytes)).read();
			for (tag in swf.tags) {
				switch (tag) {
					case TActionScript3(data, _):
						var abc = new format.abc.Reader(new BytesInput(data)).read();
						scanAbc(abc);
					default:
				}
			}
		}
	}

	static function scanAbc(abc:ABCData) {
		var bodies = new Map<Int, Function>();
		for (b in abc.functions) {
			bodies.set(b.type.asInt(), b);
		}
		for (c in abc.classes) {
			var cname = nameStr(abc, c.name);
			var ctorBody = bodies.get(c.constructor.asInt());
			if (ctorBody == null) continue;
			var ctorOps = decode(abc, ctorBody);
			// 构造器里的 addFrameScript 窗口：帧索引与帧脚本方法名成对出现
			var frameMap:Array<{frameIdx:Int, method:String}> = [];
			for (i in 0...ctorOps.length) {
				switch (ctorOps[i]) {
					case OCallPropVoid(n, _) | OCallProperty(n, _):
						if (nameStr(abc, n) == "addFrameScript") {
							// 回看最多 8 个 op：int 推（帧索引）+ frameN 方法引用
							var frameIdx = -1;
							var method = "?";
							var j = i - 1;
							var scanned = 0;
							while (j >= 0 && scanned < 8) {
								switch (ctorOps[j]) {
									case OInt(v) if (frameIdx < 0): frameIdx = v;
													case OSmallInt(v) if (frameIdx < 0): frameIdx = v;
									case OGetProp(n2) | OGetLex(n2) | OFindPropStrict(n2):
										if (method == "?") method = nameStr(abc, n2);
									default:
								}
								j--;
								scanned++;
							}
							frameMap.push({frameIdx: frameIdx, method: method});
						}
					default:
				}
			}
			if (frameMap.length == 0) continue;
			// 方法体反查：帧脚本方法里的播放头改写
			var hits:Array<String> = [];
			for (f in c.fields) {
				var mIdx = switch (f.kind) {
					case FMethod(m, _, _, _): m.asInt();
					default: -1;
				};
				if (mIdx < 0) continue;
				var fname = nameStr(abc, f.name);
				var body = bodies.get(mIdx);
				if (body == null) continue;
				var ops = decode(abc, body);
				for (i in 0...ops.length) {
					switch (ops[i]) {
						case OCallPropVoid(n, _) | OCallProperty(n, _):
							var cn = nameStr(abc, n);
							if (cn == "gotoAndPlay" || cn == "gotoAndStop") {
								var window:Array<String> = [];
								var from = i - 6 < 0 ? 0 : i - 6;
								for (k in from...i + 1) {
									window.push(opStr(abc, ops[k]));
								}
								hits.push(fname + ": " + window.join(" "));
							}
						default:
					}
				}
			}
			if (hits.length == 0) continue;
			var fm = [for (e in frameMap) "frame" + (e.frameIdx + 1) + "=" + e.method].join(",");
			Sys.println(cname + " addFrameScript[" + fm + "]");
			for (h in hits) {
				Sys.println("  " + h);
			}
		}
	}

	static function decode(abc:ABCData, body:Function):Array<OpCode> {
		var out:Array<OpCode> = [];
		var inp = new BytesInput(body.code);
		var opr = new format.abc.OpReader(inp);
		while (inp.position < body.code.length) {
			var b = inp.readByte();
			out.push(opr.readOp(b));
		}
		return out;
	}

	static function nameStr(abc:ABCData, idx:Index<Name>):String {
		if (idx == null || idx.asInt() == 0) {
			return "?";
		}
		var n = abc.get(abc.names, idx);
		return switch (n) {
			case NName(s, _): abc.get(abc.strings, s);
			case NMulti(s, _): abc.get(abc.strings, s);
			case NParams(inner, _): nameStr(abc, inner);
			default: "?" + Std.string(n);
		}
	}

	static function opStr(abc:ABCData, op:OpCode):String {
		return switch (op) {
			case OString(v): 'OString("${abc.get(abc.strings, v)}")';
			case OInt(v): 'OInt($v)';
			case OSmallInt(v): 'OSmallInt($v)';
			case OIntRef(v): 'OIntRef(${abc.get(abc.ints, v)})';
			case OUIntRef(v): 'OUIntRef(${abc.get(abc.uints, v)})';
			case OFloat(v): 'OFloat(${abc.get(abc.floats, v)})';
			case OCallProperty(n, a): 'OCallProperty(${nameStr(abc, n)},$a)';
			case OCallPropLex(n, a): 'OCallPropLex(${nameStr(abc, n)},$a)';
			case OCallPropVoid(n, a): 'OCallPropVoid(${nameStr(abc, n)},$a)';
			case OGetLex(n): 'OGetLex(${nameStr(abc, n)})';
			case OFindPropStrict(n): 'OFindPropStrict(${nameStr(abc, n)})';
			case OFindProp(n): 'OFindProp(${nameStr(abc, n)})';
			case OGetProp(n): 'OGetProp(${nameStr(abc, n)})';
			case OSetProp(n): 'OSetProp(${nameStr(abc, n)})';
			default: Std.string(op);
		}
	}
}
