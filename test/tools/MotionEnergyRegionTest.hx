package tools;

import tools.RenderTypes.ShotImage;
import tools.SceneShotTypes.Region;
import tools.RenderTypes.Tolerance;
import utest.Assert;

/**
 * 区域能量曲线计算纯逻辑（issue #112，write-tests 阶段对 stub 失败）。
 * 被测 tools.MotionEnergy.curveRegion 只做数据进出，不碰显示对象/真实
 * 时间。stub 在 tools/tools/MotionEnergy.hx（「stub 归树」规矩，
 * implement 原地填充）。
 *
 * 期望值出处：
 * - 计数语义（与全帧 curve 同一条：曲线点 i = frames[i] 与 frames[i+1]
 *   的容差像素 diff 计数、长度 = 帧数 - 1、冻住 = 全零、tol.ratio 不
 *   参与）：verification.md「场景连拍与运动能量曲线」节的运动能量曲线
 *   语义，引文以 issue #59 转述为准（docs 仓库容器外不可达同 #56/#57）
 *   ——区域维度不另造第二套计数，// issue #112（只把计数口径收窄到
 *   矩形内）。
 * - 区域形状与边界（x/y 左上角舞台像素坐标、width/height ≥ 1、左闭右开
 *   [x, x+width)×[y, y+height)）：tools/tools/SceneShotTypes.hx Region
 *   typedef 头注，// issue #112（canvas 像素行优先寻址的半开区间惯例，
 *   与 ShotImage 尺寸语义一致）。
 * - 为什么需要这条曲线：顶栏附属飘字（x100,y60/x240,y17，
 *   PersonInfo.as:506-510/:518-522 的 openFloat 调用）的可判定信号——
 *   全帧曲线被地块/场景动效淹没，区域内能量才是「附属飘字在动」的
 *   机器钉（// issue #112）。
 * - 数据错先炸（相邻帧尺寸不等抛消息含 尺寸——与 curve 同一条；region
 *   null/宽高 < 1/坐标为负/越出帧边界抛消息含 区域）：原版没有的工具
 *   行为，// issue #112（契约钉死：声明错先炸，不静默当全帧——静默
 *   落回全帧会把「区域写错」变成「判定口径换了」，门禁必须有牙）。
 * - 像素数据是合成小图（4×3，MotionEnergyTest 的 2×2 同款立场）：被测
 *   的是计数语义与区域口径，不是某场景的画面；合成像素不构成「凭空
 *   期望」——数值本身即输入定义（// issue #112）。
 *
 * 校验顺序（契约钉死，report 定位靠它）：region 形状（null/宽高/坐标）
 * 先于帧序列短路——声明错先炸，空序列救不了写错的区域；越界校验随首对
 * 帧尺寸（区域合不合法取决于帧有多大，帧不来无从判）。
 */
class MotionEnergyRegionTest {
	public function new() {}

	// ---- 计数口径：只计区域内像素，区域外不算 ----

	function test_counts_only_pixels_inside_region() {
		// region {x:1,y:1,w:2,h:2} 覆盖像素 (1,1)(2,1)(1,2)(2,2)（行优先
		// 下标 5/6/9/10）。b 在 5/6 两枚（区域内）与 4/7/8/11 四枚（区域外，
		// 同行同列紧邻）各挪 +10：区域外变化不许进计数
		var a = img(4, 3, base4x3());
		var b = img(4, 3, shifted4x3([5, 6, 4, 7, 8, 11]));
		var curve:Array<Int> = MotionEnergy.curveRegion([a, b], region(1, 1, 2, 2));
		Assert.equals(1, curve.length, "2 帧 → 1 个相邻对");
		Assert.equals(2, curve[0], "只计区域内两枚（5/6）；区域外四枚（4/7/8/11）不计");
	}

	function test_region_boundary_is_half_open() {
		// 左闭右开 [x, x+width)×[y, y+height)：像素 0 = (0,0)、像素 1 =
		// (1,0)、像素 4 = (0,1)（4 宽行优先）
		var a = img(4, 3, base4x3());
		var one = img(4, 3, shifted4x3([1])); // 只有像素 1 变化
		// 宽 1 区域只含 x=0：像素 1 在边界外（右开）→ 不计
		var excl:Array<Int> = MotionEnergy.curveRegion([a, one], region(0, 0, 1, 1));
		Assert.equals(0, excl[0], "x+width 右开：像素 (1,0) 不在 [0,1)×[0,1) 内");
		// 宽 2 区域含 x=1：同一对帧计 1
		var incl:Array<Int> = MotionEnergy.curveRegion([a, one], region(0, 0, 2, 1));
		Assert.equals(1, incl[0], "像素 (1,0) 在 [0,2)×[0,1) 内");
		var four = img(4, 3, shifted4x3([4])); // 只有像素 4 = (0,1) 变化
		// 高 1 区域只含 y=0：像素 4 在下边界外 → 不计；高 2 含 y=1 → 计
		var exclY:Array<Int> = MotionEnergy.curveRegion([a, four], region(0, 0, 1, 1));
		Assert.equals(0, exclY[0], "y+height 下开：像素 (0,1) 不在 [0,1)×[0,1) 内");
		var inclY:Array<Int> = MotionEnergy.curveRegion([a, four], region(0, 0, 1, 2));
		Assert.equals(1, inclY[0], "像素 (0,1) 在 [0,1)×[0,2) 内");
	}

	// ---- 与全帧 curve 同一条计数语义 ----

	function test_curve_length_is_frames_minus_one() {
		var a = img(4, 3, base4x3());
		var b = img(4, 3, shifted4x3([5]));
		var c = img(4, 3, shifted4x3([6, 9]));
		var curve:Array<Int> = MotionEnergy.curveRegion([a, b, c], region(1, 1, 2, 2));
		Assert.equals(2, curve.length, "3 帧 → 2 个相邻对（与 curve 同一条规则）");
		Assert.equals(1, curve[0], "A→B：区域内像素 5 一枚");
		Assert.equals(3, curve[1],
			"B→C：B 挪 5、C 挪 6/9 → 三枚皆差计 3（5：B 动 C 没动；6/9：C 动 B 没动——MotionEnergyTest 的 B→C 计 4 同款相邻对口径）");
	}

	function test_frozen_sequence_is_all_zero_in_region() {
		// 冻住 = 全零（「原版在动、移植版冻住」立刻分叉的判定基点，
		// verification.md 节引文以 issue #59 转述为准）——区域口径不改这条
		var a = img(4, 3, base4x3());
		var curve:Array<Int> = MotionEnergy.curveRegion([a, img(4, 3, base4x3()), img(4, 3, base4x3())], region(0, 0, 4, 3));
		Assert.equals(2, curve.length, "3 帧 → 2 个相邻对");
		for (i in 0...curve.length) {
			Assert.equals(0, curve[i], '冻住序列第 ${i} 点区域能量为 0');
		}
	}

	function test_tolerance_absorbs_small_deltas_same_as_curve() {
		// perPixel 容差语义与 curve 同一条（> 计、≤ 边界含不计；
		// PixelDiff 计数语义复用，不另造第二套）
		var a = img(4, 3, base4x3());
		var b = img(4, 3, shifted4x3([5]));
		var absorbed:Array<Int> = MotionEnergy.curveRegion([a, b], region(1, 1, 2, 2), {perPixel: 10});
		Assert.equals(0, absorbed[0], "差 10 容忍 10：边界含不计");
		var counted:Array<Int> = MotionEnergy.curveRegion([a, b], region(1, 1, 2, 2), {perPixel: 9});
		Assert.equals(1, counted[0], "差 10 容忍 9：超计");
		// ratio 不参与计数（单张判定的占比门，不是计数语义）
		var ratioOnly:Array<Int> = MotionEnergy.curveRegion([a, b], region(1, 1, 2, 2), {ratio: 1.0});
		Assert.equals(1, ratioOnly[0], "ratio 给足仍按 perPixel 缺省 0 计数");
	}

	// ---- 帧数 ≤ 1 无曲线（合法区域） ----

	function test_no_adjacent_pairs_means_no_curve() {
		var r = region(0, 0, 2, 2);
		Assert.equals(0, MotionEnergy.curveRegion(null, r).length, "null 序列 → []");
		Assert.equals(0, MotionEnergy.curveRegion([], r).length, "空序列 → []");
		Assert.equals(0, MotionEnergy.curveRegion([img(4, 3, base4x3())], region(0, 0, 4, 3)).length, "单帧无相邻对 → []");
	}

	// ---- 数据错先炸：尺寸（与 curve 同一条） ----

	function test_adjacent_size_mismatch_throws() {
		var rows:Array<{src:String, frames:Array<ShotImage>}> = [
			{src: "第 2 帧高不等", frames: [img(4, 3, base4x3()), img(4, 4, zeros(64))]},
			{src: "第 1 帧宽不等", frames: [img(3, 3, zeros(36)), img(4, 3, base4x3())]}
		];
		for (r in rows) {
			var msg:String = null;
			try {
				MotionEnergy.curveRegion(r.frames, region(0, 0, 1, 1));
			} catch (e:haxe.Exception) {
				msg = e.message;
			}
			Assert.isTrue(msg != null && StringTools.contains(msg, "尺寸"),
				r.src + "：须抛消息含 尺寸 的 haxe.Exception（与 curve 同一条校验，尺寸漂移是采集侧数据错）");
		}
	}

	// ---- 数据错先炸：区域声明（消息含 区域，不静默当全帧） ----

	function test_region_shape_validation_throws() {
		var rows:Array<{src:String, r:Region}> = [
			{src: "region 为 null", r: null},
			{src: "width=0（无像素口径）", r: region(0, 0, 0, 2)},
			{src: "width 为负", r: region(0, 0, -2, 2)},
			{src: "height=0", r: region(0, 0, 2, 0)},
			{src: "height 为负", r: region(0, 0, 2, -1)},
			{src: "x 为负（越出左界——半开口径下坐标负值无像素意义）", r: region(-1, 0, 2, 2)},
			{src: "y 为负", r: region(0, -1, 2, 2)}
		];
		for (r in rows) {
			var msg:String = null;
			try {
				MotionEnergy.curveRegion([img(4, 3, base4x3()), img(4, 3, base4x3())], r.r);
			} catch (e:haxe.Exception) {
				msg = e.message;
			}
			Assert.isTrue(msg != null && StringTools.contains(msg, "区域"),
				r.src + "：须抛消息含 区域 的 haxe.Exception（声明错先炸，不静默当全帧，// issue #112）");
		}
	}

	function test_region_out_of_frame_bounds_throws() {
		// 越界随帧尺寸判（帧是 4×3：x+width ≤ 4、y+height ≤ 3 才合法）
		var rows:Array<{src:String, r:Region}> = [
			{src: "x+width 超出右界（3+2=5 > 4）", r: region(3, 0, 2, 2)},
			{src: "y+height 超出下界（1+3=4 > 3）", r: region(0, 1, 2, 3)},
			{src: "恰超 1 像素（4+1=5 > 4）", r: region(4, 0, 1, 1)}
		];
		for (r in rows) {
			var msg:String = null;
			try {
				MotionEnergy.curveRegion([img(4, 3, base4x3()), img(4, 3, base4x3())], r.r);
			} catch (e:haxe.Exception) {
				msg = e.message;
			}
			Assert.isTrue(msg != null && StringTools.contains(msg, "区域"),
				r.src + "：越出帧边界须抛消息含 区域 的 haxe.Exception");
		}
		// 边界含：x+width == 帧宽、y+height == 帧高 合法（半开区间的右端点
		// 即帧宽本身——全帧区域 {0,0,4,3} 必须可用，region == 全帧是合法
		// 声明的退化形态）
		var a = img(4, 3, base4x3());
		var b = img(4, 3, shifted4x3([0, 5, 11]));
		var full:Array<Int> = MotionEnergy.curveRegion([a, b], region(0, 0, 4, 3));
		Assert.equals(3, full[0], "全帧区域 = 全帧计数（边界含：x+width==帧宽/y+height==帧高合法）");
	}

	function test_region_shape_validated_before_frame_shortcut() {
		// 声明错先炸：空序列救不了写错的区域（校验顺序钉死——先 region
		// 形状，后帧序列短路；静默 [] 会把「区域写错」藏进「没拍帧」）
		var msg:String = null;
		try {
			MotionEnergy.curveRegion([], region(0, 0, 0, 1));
		} catch (e:haxe.Exception) {
			msg = e.message;
		}
		Assert.isTrue(msg != null && StringTools.contains(msg, "区域"),
			"空序列 + 非法区域：仍须抛消息含 区域 的 haxe.Exception（声明错先炸）");
		var msg2:String = null;
		try {
			MotionEnergy.curveRegion(null, null);
		} catch (e:haxe.Exception) {
			msg2 = e.message;
		}
		Assert.isTrue(msg2 != null && StringTools.contains(msg2, "区域"),
			"null 序列 + null 区域：仍须抛（region null 是声明错，不是无曲线）");
	}

	// ---- 测试自用：合成小图（计数语义的输入，见类头） ----

	static function img(width:Int, height:Int, pixels:Array<Int>):ShotImage {
		return {width: width, height: height, pixels: pixels};
	}

	static function region(x:Int, y:Int, width:Int, height:Int):Region {
		return {x: x, y: y, width: width, height: height};
	}

	/** 4×3 十二像素基准（行优先；MotionEnergyTest 2×2 基准的同款立场）：
	 * 像素 p 三色通道 = 10+2p/20+2p/30+2p（p=11 峰值 52，+10 位移后仍在
	 * 字节域内——ShotImage pixels 是 RGBA 字节语义）、alpha 恒 255。 */
	static function base4x3():Array<Int> {
		var out:Array<Int> = [];
		for (p in 0...12) {
			out.push(10 + 2 * p);
			out.push(20 + 2 * p);
			out.push(30 + 2 * p);
			out.push(255);
		}
		return out;
	}

	/** 基准上把第 idx 像素（0 基，行优先）三色通道 +10（alpha 不动 →
	 * 像素差 10；MotionEnergyTest shifted2x2 同款）。 */
	static function shifted4x3(idxs:Array<Int>):Array<Int> {
		var out = base4x3();
		for (idx in idxs) {
			out[idx * 4] += 10;
			out[idx * 4 + 1] += 10;
			out[idx * 4 + 2] += 10;
		}
		return out;
	}

	static function zeros(n:Int):Array<Int> {
		return [for (_ in 0...n) 0];
	}
}
