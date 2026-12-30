// 一次性形状取证工具（issue #451，用后可删）。
// 动机：垫层「四边向内收，藏进 WindowBg 的圆角与边框内」的收幅要按素材
// 真值定——char#552 WindowBg 的子 shape 结构（填充/描边/圆角半径）需要
// 字节级出处。FFDec 反编译不覆盖素材 swf，format 3.7.0 直读是唯一依据。
// 用法（容器内，仓库根目录）：
//   haxe -cp tools -lib format -main DumpWindowBgShape -neko /tmp/wbg.n
//   neko /tmp/wbg.n <swf路径>
// 输出：char#552 sprite 的 PlaceObject 链 + 引用的 shape 逐枚：bounds、
// fill styles（色/alpha/渐变）、line styles（宽/色/alpha）、shape records
// 的曲边统计（圆角证据——SHRCurvedEdge 的坐标推演角弧半径）。

import format.swf.Data;
import haxe.io.BytesInput;
import sys.io.File;

class DumpWindowBgShape {
	public static function main() {
		var path = Sys.args()[0];
		var bytes = File.getBytes(path);
		var swf = new format.swf.Reader(new BytesInput(bytes)).read();
		var shapes = new Map<Int, ShapeData>();
		var placeIn552:Array<{cid:Int, depth:Int}> = [];
		for (tag in swf.tags) {
			switch (tag) {
				case TShape(id, data):
					shapes.set(id, data);
				case TClip(id, nframes, tags) if (id == 552):
					Sys.println('== sprite char#552, $nframes frame(s)');
					for (t in tags) {
						switch (t) {
							case TPlaceObject2(po) | TPlaceObject3(po):
								Sys.println('PlaceObject cid=${po.cid} depth=${po.depth} move=${po.move} matrix=${dumpMatrix(po.matrix)}');
								placeIn552.push({cid: po.cid, depth: po.depth});
							default:
						}
					}
				default:
			}
		}
		for (p in placeIn552) {
			var sd = shapes.get(p.cid);
			if (sd == null) {
				Sys.println('shape char#${p.cid}: NOT FOUND');
				continue;
			}
			dumpShape(p.cid, sd);
		}
	}

	static function dumpMatrix(m:Null<Matrix>):String {
		if (m == null) return "null";
		var sc = '';
		if (m.scale != null) sc = ' scale=(${m.scale.x},${m.scale.y})';
		var rs = '';
		if (m.rotate != null) rs = ' rotate=(${m.rotate.rs0},${m.rotate.rs1})';
		return 'translate=(${m.translate.x / 20}px,${m.translate.y / 20}px)' + sc + rs;
	}

	static function dumpShape(cid:Int, sd:ShapeData) {
		switch (sd) {
			case SHDShape1(bounds, styles) | SHDShape2(bounds, styles) | SHDShape3(bounds, styles):
				Sys.println('shape char#$cid bounds px=(${bounds.left / 20},${bounds.top / 20})→(${bounds.right / 20},${bounds.bottom / 20})');
				dumpStyles(cid, styles);
			case SHDShape4(data):
				Sys.println('shape char#$cid v4 bounds px=(${data.shapeBounds.left / 20},${data.shapeBounds.top / 20})→(${data.shapeBounds.right / 20},${data.shapeBounds.bottom / 20})');
				dumpStyles(cid, data.shapes);
		}
	}

	static function dumpStyles(cid:Int, styles:ShapeWithStyleData) {
		Sys.println('shape char#$cid: ${styles.fillStyles.length} fills, ${styles.lineStyles.length} lineStyles, ${styles.shapeRecords.length} records');
		for (i in 0...styles.fillStyles.length) {
			Sys.println('  fill[$i] ' + fillStr(styles.fillStyles[i]));
		}
		for (i in 0...styles.lineStyles.length) {
			var ls = styles.lineStyles[i];
			Sys.println('  line[$i] width=${ls.width / 20}px raw=${ls.width}tw ' + lineStr(ls.data));
		}
		// 曲边统计：圆角的证据。直边长度分布 + 曲边的控制/锚点位移
		var curved = 0;
		var straight = 0;
		var curvedLens:Array<Float> = [];
		var cx = 0;
		var cy = 0;
		var curvePts:Array<String> = [];
		for (r in styles.shapeRecords) {
			switch (r) {
				case SHREdge(dx, dy):
					straight++;
					cx += dx;
					cy += dy;
				case SHRCurvedEdge(cdx, cdy, adx, ady):
					curved++;
					// 锚点位移量级即圆角半径量级
					curvedLens.push(Math.sqrt(adx * adx + ady * ady) / 20);
					curvePts.push('ctrl(${cdx / 20},${cdy / 20}) anchor(${adx / 20},${ady / 20})');
					cx += cdx + adx;
					cy += cdy + ady;
				case SHRChange(data):
					if (data.moveTo != null) {
						cx = data.moveTo.dx;
						cy = data.moveTo.dy;
					}
					var sel = '';
					if (data.moveTo != null) sel += ' move(${data.moveTo.dx / 20},${data.moveTo.dy / 20})';
					if (data.fillStyle0 != null) sel += ' fs0=${data.fillStyle0.idx}';
					if (data.fillStyle1 != null) sel += ' fs1=${data.fillStyle1.idx}';
					if (data.lineStyle != null) sel += ' ls=${data.lineStyle.idx}';
					if (sel != '') Sys.println('  change' + sel);
				case SHREnd:
			}
		}
		Sys.println('  edges: straight=$straight curved=$curved');
		if (curved > 0) {
			Sys.println('  curved anchor displacements px: ' + curvedLens.join(', '));
			Sys.println('  curved detail: ' + curvePts.join(' | '));
		}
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
			case LS2(data): 'LS2 fill=' + (data.fill == null ? 'null' : Std.string(data.fill)) + ' join=' + Std.string(data.join);
		};
	}

	static function hex3(rgb:RGB):String {
		return StringTools.hex(rgb.r << 16 | rgb.g << 8 | rgb.b, 6);
	}

	static function hex4(rgba:RGBA):String {
		return StringTools.hex(rgba.r << 16 | rgba.g << 8 | rgba.b, 6) + '@' + rgba.a + '/255';
	}
}
