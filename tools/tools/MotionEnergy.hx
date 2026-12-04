package tools;

import tools.RenderTypes.ShotImage;
import tools.RenderTypes.Tolerance;

/**
 * T1b 场景视觉对拍——运动能量曲线计算（issue #59；write-tests 阶段为
 * stub，契约由 test/tools/MotionEnergyTest.hx 钉死，implement 原地填充）。
 * 连拍帧序列 → 相邻帧像素变化量的时间序列；「原版在动、移植版冻住」在
 * 曲线上立刻分叉（冻住 = 全零，完成标准 2 注入自检的判定基点）。
 *
 * 判定语义（// issue #59，verification.md「场景连拍与运动能量曲线」节
 * 的转述，docs 仓库容器外不可达同 #56）：
 * - 曲线点 i = frames[i] 与 frames[i+1] 的「变化像素数」：逐像素四通道
 *   （RGBA 各 |a-b|）等权取最大为该像素差，> tol.perPixel 才计变化
 *   （≤ 容忍，边界含）——即 PixelDiff.compare(frames[i], frames[i+1],
 *   tol).differing（#57 已钉的容差像素 diff 计数语义，不另造第二套）。
 *   tol.ratio 不参与：那是单张判定的占比门，不是计数语义。
 * - 曲线长度 = 帧数 - 1（相邻对数）；帧数 ≤ 1（含 null/空序列）无曲线。
 * - 相邻两帧尺寸不等抛 haxe.Exception 且消息含 "尺寸"：连拍序列来自同
 *   一舞台的同尺寸截图，尺寸漂移是采集侧数据错——静默计 0 会把「画面
 *   换了尺寸」当「冻住」，门禁必须有牙。像素数组长度错由 PixelDiff 的
 *   "长度" 校验上抛（数据错先炸，不静默比对，#57 同款分工）。
 */
class MotionEnergy {
	/** 连拍帧序列 → 能量曲线（语义见类头）。tol 只用 perPixel（见类头）。 */
	static public function curve(frames:Array<ShotImage>, ?tol:Tolerance):Array<Int> {
		if (frames == null || frames.length <= 1) {
			return []; // 帧数 ≤ 1 无相邻对（含 null/空序列）
		}
		var out:Array<Int> = [];
		for (i in 0...frames.length - 1) {
			var a:ShotImage = frames[i];
			var b:ShotImage = frames[i + 1];
			if (a.width != b.width || a.height != b.height) {
				throw new haxe.Exception('相邻帧尺寸不一致：第 ${i} 帧 ${a.width}x${a.height} vs 第 ${i + 1} 帧 '
					+ '${b.width}x${b.height}（连拍序列须同尺寸截图，尺寸漂移是采集侧数据错）');
			}
			// 点 = 该相邻对的容差像素 diff 计数（PixelDiff.differing，不另造第二套）
			out.push(PixelDiff.compare(a, b, tol).differing);
		}
		return out;
	}

	/** 区域能量曲线（// issue #112，write-tests 阶段为 stub，契约由
	 * test/tools/MotionEnergyRegionTest.hx 钉死，implement 原地填充）：
	 * 与 curve 同一条计数语义（曲线点 i = frames[i] 与 frames[i+1] 的
	 * 容差像素 diff 计数、长度 = 帧数 - 1），但只计矩形 region 内的
	 * 像素（[x, x+width)×[y, y+height) 左闭右开，SceneShotTypes.Region）
	 * ——顶栏附属飘字（x100,y60/x240,y17，PersonInfo.as:506/:518）的
	 * 可判定信号：全帧曲线被地块/场景动效淹没，区域内「连拍前两张必有
	 * 能量」才是附属飘字在动的机器钉。region null/宽高 < 1/坐标为负/
	 * 越出帧边界抛消息含 区域 的 haxe.Exception（声明错先炸，不静默
	 * 当全帧；形状校验先于帧序列短路，越界随首对帧尺寸判——帧不来无
	 * 从判界。四键整数性归解析层 SceneShotPlan，Region 类型输入不在
	 * 本层重复）。 */
	static public function curveRegion(frames:Array<ShotImage>, region:tools.SceneShotTypes.Region, ?tol:Tolerance):Array<Int> {
		// 声明错先炸（先于帧序列短路）：区域形状不合法时静默 [] 会把「区域
		// 写错」藏进「没拍帧」（契约见 test/tools/MotionEnergyRegionTest.hx）
		if (region == null) {
			throw new haxe.Exception("能量曲线区域声明缺失：region 为 null（区域能量曲线必须显式给矩形，不静默当全帧）");
		}
		if (region.width < 1 || region.height < 1) {
			throw new haxe.Exception('能量曲线区域宽高必须 ≥ 1（收到 ${region.width}x${region.height}：无像素口径的区域不是合法声明）');
		}
		if (region.x < 0 || region.y < 0) {
			throw new haxe.Exception('能量曲线区域坐标必须 ≥ 0（收到 x=${region.x} y=${region.y}：半开口径下负坐标无像素意义）');
		}
		if (frames == null || frames.length <= 1) {
			return []; // 帧数 ≤ 1 无相邻对（含 null/空序列；区域形状已在上方判过）
		}
		var perPixel = tol != null && tol.perPixel != null ? tol.perPixel : 0;
		var out:Array<Int> = [];
		for (i in 0...frames.length - 1) {
			var a:ShotImage = frames[i];
			var b:ShotImage = frames[i + 1];
			if (a.width != b.width || a.height != b.height) {
				throw new haxe.Exception('相邻帧尺寸不一致：第 ${i} 帧 ${a.width}x${a.height} vs 第 ${i + 1} 帧 '
					+ '${b.width}x${b.height}（连拍序列须同尺寸截图，尺寸漂移是采集侧数据错）');
			}
			// 越界随首对帧尺寸判（区域合不合法取决于帧有多大，帧不来无从判界）。
			// 半开区间右端点 == 帧宽/帧高合法：region == 全帧是合法声明的退化形态
			if (region.x + region.width > a.width || region.y + region.height > a.height) {
				throw new haxe.Exception('能量曲线区域越出帧边界：[${region.x},${region.x + region.width})x[${region.y},${region.y + region.height}) '
					+ '超出 ${a.width}x${a.height} 帧（声明错先炸，不静默当全帧）');
			}
			// 点 = 该相邻对在区域内的容差像素 diff 计数（与 curve 同一条语义：
			// 逐像素四通道等权取最大，> perPixel 计、≤ 容忍边界含；tol.ratio
			// 不参与计数）——只把计数口径收窄到矩形内，不另造第二套计数
			var differing = 0;
			var pa = a.pixels;
			var pb = b.pixels;
			for (y in region.y...(region.y + region.height)) {
				var rowBase = y * a.width;
				for (x in region.x...(region.x + region.width)) {
					var o = (rowBase + x) * 4;
					var d = pa[o] - pb[o];
					if (d < 0) d = -d;
					var d2 = pa[o + 1] - pb[o + 1];
					if (d2 < 0) d2 = -d2;
					if (d2 > d) d = d2;
					var d3 = pa[o + 2] - pb[o + 2];
					if (d3 < 0) d3 = -d3;
					if (d3 > d) d = d3;
					var d4 = pa[o + 3] - pb[o + 3];
					if (d4 < 0) d4 = -d4;
					if (d4 > d) d = d4;
					if (d > perPixel) differing++;
				}
			}
			out.push(differing);
		}
		return out;
	}
}
