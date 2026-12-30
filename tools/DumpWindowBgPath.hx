// 一次性路径回放取证工具（issue #451，用后可删）。
// 动机：DumpWindowBgShape 的统计版回答了「有圆角、半径量级 8.8」，但收幅
// 依据要精确路径——四个角的弧各是什么半径、描边在 bounds 外扩多少、
// shapeBounds/edgeBounds 差。本工具逐记录回放 shape 的笔迹（按 fillStyle1/
// fillStyle0/lineStyle 的选择分段），并同样回放 PostWindowBG（char#151）
// 供公告窗裁决。
// 用法：
//   haxe -cp tools -lib format -main DumpWindowBgPath -neko /tmp/wbp.n
//   neko /tmp/wbp.n <swf路径> <spriteCid> [spriteCid...]

import format.swf.Data;
import haxe.io.BytesInput;
import sys.io.File;

class DumpWindowBgPath {
	static var shapes:Map<Int, ShapeData>;

	public static function main() {
		var path = Sys.args()[0];
		var bytes = File.getBytes(path);
		var swf = new format.swf.Reader(new BytesInput(bytes)).read();
		shapes = new Map();
		var spriteIds:Array<Int> = [];
		for (a in 1...Sys.args().length) spriteIds.push(Std.parseInt(Sys.args()[a]));
		for (tag in swf.tags) {
			switch (tag) {
				case TShape(id, data):
					shapes.set(id, data);
				case TClip(id, nframes, tags) if (spriteIds.indexOf(id) >= 0):
					Sys.println('== sprite char#$id, $nframes frame(s)');
					for (t in tags) {
						switch (t) {
							case TPlaceObject2(po) | TPlaceObject3(po):
								Sys.println('PlaceObject cid=${po.cid} depth=${po.depth} matrix=${dumpMatrix(po.matrix)}');
								dumpShapeRef(po.cid);
							default:
						}
					}
				default:
			}
		}
	}

	static function dumpShapeRef(cid:Int) {
		var sd = shapes.get(cid);
		if (sd == null) {
			Sys.println('shape char#$cid NOT FOUND');
			return;
		}
		switch (sd) {
			case SHDShape1(bounds, styles) | SHDShape2(bounds, styles) | SHDShape3(bounds, styles):
				Sys.println('shape char#$cid shapeBounds px=(${bounds.left / 20},${bounds.top / 20})→(${bounds.right / 20},${bounds.bottom / 20})');
				replay(cid, styles);
			case SHDShape4(data):
				Sys.println('shape char#$cid v4 shapeBounds px=(${data.shapeBounds.left / 20},${data.shapeBounds.top / 20})→(${data.shapeBounds.right / 20},${data.shapeBounds.bottom / 20})');
				Sys.println('  edgeBounds px=(${data.edgeBounds.left / 20},${data.edgeBounds.top / 20})→(${data.edgeBounds.right / 20},${data.edgeBounds.bottom / 20}) scalingStroke=${data.useScalingStroke} nonScaling=${data.useNonScalingStroke}');
				replay(cid, data.shapes);
		}
	}

	static function replay(cid:Int, styles:ShapeWithStyleData) {
		for (i in 0...styles.fillStyles.length) {
			Sys.println('  fill[$i] ' + fillStr(styles.fillStyles[i]));
		}
		for (i in 0...styles.lineStyles.length) {
			var ls = styles.lineStyles[i];
			Sys.println('  line[$i] width=${ls.width / 20}px ' + lineStr(ls.data));
		}
		// 笔迹回放：按子路径分段（moveTo 切段），每段记 fs0/fs1/ls 选择
		var cx = 0.0;
		var cy = 0.0;
		var fs0 = 0;
		var fs1 = 0;
		var ls = 0;
		var seg = '';
		var n = 0;
		for (r in styles.shapeRecords) {
			switch (r) {
				case SHREdge(dx, dy):
					cx += dx / 20;
					cy += dy / 20;
					seg += ' L(${f(cx)},${f(cy)})';
				case SHRCurvedEdge(cdx, cdy, adx, ady):
					var mx = cx + cdx / 20;
					var my = cy + cdy / 20;
					var ex = mx + adx / 20;
					var ey = my + ady / 20;
					seg += ' Q(${f(mx)},${f(my)})→(${f(ex)},${f(ey)})';
					cx = ex;
					cy = ey;
				case SHRChange(data):
					var styleNote = '';
					if (data.fillStyle0 != null) {
						fs0 = data.fillStyle0.idx;
						styleNote += ' fs0=$fs0';
					}
					if (data.fillStyle1 != null) {
						fs1 = data.fillStyle1.idx;
						styleNote += ' fs1=$fs1';
					}
					if (data.lineStyle != null) {
						ls = data.lineStyle.idx;
						styleNote += ' ls=$ls';
					}
					if (data.newStyles != null) styleNote += ' NEWSTYLES';
					if (data.moveTo != null) {
						if (seg != '') {
							Sys.println('  seg#$n fs0=$fs0 fs1=$fs1 ls=$ls:' + seg);
							n++;
							seg = '';
						}
						cx = data.moveTo.dx / 20;
						cy = data.moveTo.dy / 20;
						seg = ' M(${f(cx)},${f(cy)})';
						if (styleNote != '') seg += '  [sel' + styleNote + ']';
					} else if (styleNote != '') {
						seg += ' [sel' + styleNote + ']';
					}
				case SHREnd:
			}
		}
		if (seg != '') Sys.println('  seg#$n fs0=$fs0 fs1=$fs1 ls=$ls:' + seg);
	}

	static function f(v:Float):String {
		return Std.string(Math.round(v * 100) / 100);
	}

	static function dumpMatrix(m:Null<Matrix>):String {
		if (m == null) return "null";
		var sc = '';
		if (m.scale != null) sc = ' scale=(${m.scale.x},${m.scale.y})';
		return 'translate=(${m.translate.x / 20}px,${m.translate.y / 20}px)' + sc;
	}

	static function fillStr(f:FillStyle):String {
		return switch (f) {
			case FSSolid(rgb): 'solid rgb=' + hex3(rgb);
			case FSSolidAlpha(rgba): 'solid rgba=' + hex4(rgba);
			case FSLinearGradient(mat, grad): 'linearGradient stops=' + gradStops(grad.data) + ' mat=' + dumpMatrix(mat);
			case FSRadialGradient(mat, grad): 'radialGradient stops=' + gradStops(grad.data) + ' mat=' + dumpMatrix(mat);
			case FSFocalGradient(mat, grad): 'focalGradient stops=' + gradStops(grad.data.data);
			case FSBitmap(cid, mat, repeat, smooth): 'bitmap cid=$cid repeat=$repeat smooth=$smooth';
		};
	}

	static function gradStops(recs:Array<GradRecord>):String {
		var out:Array<String> = [];
		for (r in recs) {
			switch (r) {
				case GRRGB(pos, col): out.push('$pos:' + hex3(col));
				case GRRGBA(pos, col): out.push('$pos:' + hex4(col));
			}
		}
		return out.join(', ');
	}

	static function lineStr(d:LineStyleData):String {
		return switch (d) {
			case LSRGB(rgb): 'rgb=' + hex3(rgb);
			case LSRGBA(rgba): 'rgba=' + hex4(rgba);
			case LS2(data): 'LS2 fill=' + (data.fill == null ? 'null' : Std.string(data.fill));
		};
	}

	static function hex3(rgb:RGB):String {
		return StringTools.hex(rgb.r << 16 | rgb.g << 8 | rgb.b, 6);
	}

	static function hex4(rgba:RGBA):String {
		return StringTools.hex(rgba.r << 16 | rgba.g << 8 | rgba.b, 6) + '@' + rgba.a + '/255';
	}
}
