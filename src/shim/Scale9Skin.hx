package shim;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
#if !eval
import openfl.display.Shape;
import swf.exporters.animate.AnimateFrameObjectType;
import swf.exporters.animate.AnimateLibrary;
import swf.exporters.animate.AnimateShapeSymbol;
import swf.exporters.animate.AnimateSpriteSymbol;
import swf.exporters.animate.AnimateSymbol;
import swf.exporters.animate.AnimateTimeline;
#end

/**
 * 带九宫格皮肤符号的渲染补偿（issue #107）。
 *
 * 为什么需要补偿（平台差异，非新架构）：qui 皮肤符号（farmui_full_v_40 的
 * PanelSkin/ButtonSkin/ButtonOrange/WindowBg 等，全部库共 58 枚）是
 * DefineSprite{1 帧 + PlaceObject2(内置 shape)} + DefineScalingGrid 结构。
 * swf 3.4.0 的 AnimateTimeline.enterFrame 在符号带 scale9Grid 时把 shape
 * 子件的 graphics copyFrom 进剪辑本体后 removeChild（AnimateTimeline.hx
 * :269-287，注释自述 "scale9Grid does not apply to children"）。而 qui 的
 * Panel/Canvas/Button.setSize 直接写 `_skin.width/_skin.height`（Panel.hx
 * :92-93、Button.hx:68-69），openfl 自己的九宫格渲染链（CanvasGraphics
 * toScale9Position + backing-canvas 合成）在本管线的渲染通道上产出错误
 * 结果——node 探针（tools/Scale9RenderProbe.hx）实测软画布通道：拉伸
 * 320×240 的 PanelSkin 内容缩到 230×156（draw 通道合成矩阵对对象自身
 * scale 双重求逆：顶点已按 scale9 重映射到最终坐标、合成时再除一次），
 * backing 画布分配尺寸按父级变换不含自身 scale（Graphics.__update），
 * 拉伸越大内容越缩——浏览器端窗口因此呈「空白框」（issue #107 用户报告：
 * 引导结束后弹出的 WelcomeTaskWindow/TaskOverWindow 底板 WindowBg 同为
 * scale9 符号，char#552 grid [14,27,472,269]px）。haxelib 库不在仓库内、
 * 不能改；方向①（置 null scale9Grid 换普通拉伸）是行为偏差须人裁决——
 * 故按 issue 的方向②在 shim 层自己实现九宫格重铺，openfl 的 scale9 渲染
 * 链整体绕开。
 *
 * 机制（一次性结构改造 + 事件驱动重排）：
 *
 * 1. compensate() 在 SymbolClass 绑定漏斗里对每只 scale9Grid 实例跑一次：
 *    先把实例 scale9Grid 置 null（openfl 的 scale9 渲染分支从此不触发，
 *    实例按普通显示对象渲染——这是绕开坏链的关键），按素材天然尺寸 ×
 *    设备栅格倍率 k 把整体栅格化成一张位图（BitmapData.draw 不带矩阵时
 *    不应用对象自身变换，探针 plainRect 对照实证；k＝PlayerBox.rasterScale
 *    ()，#229 起矢量细节按设备分辨率光栅化），按 layout() 的九宫格整数
 *    边界切成 9 张切片位图（按符号+k 缓存，同符号第二只起零栅格化成本），
 *    清空本体 graphics、摘掉全部子件，换上一个反缩放宿主 Sprite 挂 9 个
 *    Bitmap 切片。
 * 2. 尺寸跟随：scale9 的视觉目标尺寸 = scaleX × 素材天然宽（width setter
 *    的净效果正是 scaleX = value/天然宽，DisplayObject.hx:2500-2524）。
 *    宿主 Sprite 反缩放 scaleX=1/mc.scaleX，使宿主内坐标即最终像素坐标；
 *    切片按 layout() 的 dst 矩形落位、按 scaleX/scaleY÷k 缩放——切与铺
 *    共用同一组整数边界（相邻片无缝无叠），四角/边条固定轴逐设备像素
 *    落屏不重采样，中心双向拉伸，Flash scale9Grid 语义。重排后实例的
 *    unscaledWidth 不变（宿主反缩放把本体外型尺寸钉回素材天然宽），
 *    width setter 的 scaleX = value/unscaledWidth 稳定无漂移。
 * 3. 触发：实例级 Event.ENTER_FRAME 监听（openfl 广播对不在舞台上的对象
 *    也派发，Stage.hx:1344 `dispatcher.stage == null` 分支；构造期写下一
 *    帧渲染前即收敛）+ stage 级 Event.RENDER 低优先级监听——qui 的延迟写
 *    走 UIComponent.delayCall → stage 的 RENDER 监听 priority 0
 *    （UIComponent.hx:66-67,:159-160），openfl 广播数组跨对象按注册序
 *    派发、只有同挂在 stage 上 priority 排序才生效，故本补偿挂 stage 的
 *    priority -1000，保证同一 RENDER 广播内晚于一切延迟写、当帧渲染前
 *    完成重排。两路都是 scale 未变即 no-op 的廉价检查。
 *    残余边角（留档，游戏中无此写法）：别的对象 ENTER_FRAME 处理器里直写
 *    width 且其监听注册晚于皮肤构造时，迟一帧收敛。
 * 4. 素材形态护栏：全部 58 枚 scale9 符号都是单帧、子件为 shape/位图/静态
 *    文本的纯装饰结构（data.json dump 实证，2026-11-30）；子件里出现
 *    MovieClip（可能嵌套动画剪辑）的符号不补偿，保持 openfl 原行为，不
 *    冻结动画。
 *
 * 保真说明：切片走位图而非矢量重铺——openfl 自己的画布 scale9 实现同样
 * 把矢量栅格化进 backing canvas 再切片合成（CanvasShape.legacyScale9Render
 * 即 9-drawImage 变体），位图切片与该通道同族；角片在整数边界素材上逐
 * 像素一致，中心/边条渐变重采样差异在亚像素量级。
 *
 * #229 更正与升级（2026-12，切点/落位/栅格倍率）：原类头「实查全部皮肤
 * 符号 bounds 为整数」**不成立**——逐枚 dump farmui_full_v_40 全 44 枚
 * scale9 符号，ItemBg char#525 bounds y=-0.5、TabSelected char#546 x=0.5、
 * WindowBg char#552 尺寸 502.05×312.1，grid 坐标普遍非整（参数底表见
 * test/shim/Scale9SkinTest.hx 的 FARMUI_GRIDS）。非整数边界 + 切点取整/
 * 落位不取整的两套边界曾是背包格子十字缝与页签竖边折点的根因；1x 栅格化
 * 再随舞台放大 ≈2.285 倍曾是窗口发糊的根因。现在的做法：
 * - 切点只取整一次：layout() 在 rasterScale 倍栅格空间算出 4×4 整数切点，
 *   rasterizeSlices 按它切片、relayout 按它落位（dst 边界 = origin±span/k），
 *   相邻片边对边重合、无缝无叠，固定轴恒 1.0（#107 ButtonOrange 圆角
 *   重采样教训不回归）；
 * - 栅格化按设备倍率：BitmapData 尺寸与 draw 矩阵都乘 PlayerBox.rasterScale()
 *   的 k（html5/桌面 860 窗口恒 1，真机 ≈2.285），切片位图落屏时再反缩放
 *   1/k——矢量细节按设备分辨率光栅化，不再被舞台放大成低分辨率位图；
 *   切片缓存键带 k。
 *
 * #323 补回（2026-12，被吸收子件的摆放矩阵）：吸收分支 copyFrom 只搬
 * graphics、不搬子件的摆放矩阵——符号里带旋转/缩放/平移摆放的 shape
 *（全库 census 共 6 枚非恒等：farmui_full char#625/629/632 滚动条族、
 * Fertilizer char#82/83 化肥罐族、arborDayLv2 char#38；清单见
 * test/shim/Scale9SkinPlacedBoundsTest.hx 类头）在 compensateSelf 量到的
 * 是未变换的子件 bounds，VScrollBarThumb 按 65×14 而非摆放后的 14×65
 * 进九宫格（宽越窗＝「歪」、grid 底缘越界负跨度钳 0＝「到不了底」）。
 * compensateSelf 在测量前先把本体 graphics 里残留的原始内容搬回一个带
 * 摆放矩阵的临时 Shape（restoreAbsorbedPlacement）——测量与栅格化从此
 * 都是摆放后形态；恒等/null 矩阵、非 Shape 首件、多帧/UPDATE/DESTROY
 * 等形态不碰，#107/#229 的原路径逐字节不变。测量半边的纯几何形态
 * （raw×矩阵 → AABB）单测钉在 placedChildBounds。
 *
 * 坐标系全部是像素（px）：AnimateLibrary 装库时已把导出 data.json 的 twips
 * 值 ÷20 换成 px（AnimateLibrary.hx:742-743），运行时从实例上读到的
 * scale9Grid / width / height 均已是 px。
 */
class Scale9Skin {
	// 已补偿实例的状态表（对象键侧表，ClipProps 同款；强引用，皮肤实例
	// 长寿命，预览期可接受）
	private static var states:Map<{}, Scale9InstanceState> = new Map();

	// 切片位图缓存：libraryId:symbolName → 行主序 9 张切片（匿名时间轴
	// 子件用 父键/c<深度序号> 合成键——同一父符号同深度位的子件符号固定，
	// 键正确；同符号第二只实例起零栅格化成本）
	private static var sliceCache:Map<String, Array<BitmapData>> = new Map();

	// 补偿过的全部实例（stage RENDER 广播时遍历重排；皮肤/窗口实例长寿
	// 命，数量有界）
	private static var compensated:Array<MovieClip> = [];

	private static var stageHooked:Bool = false;

	/**
	 * 把 sourceWidth×sourceHeight 的素材按 grid 中心矩形切 9 片、铺到
	 * targetWidth×targetHeight。
	 *
	 * 返回行主序 9 条切片（上行先：左上/上中/右上/左中/中心/右中/左下/下中/
	 * 右下），每条含 src（素材坐标系源矩形）与 dst（目标坐标系落位矩形）：
	 * 调用方按 dst/src 的比例与位移把源区域图形画到落位（四角 src==dst）。
	 *
	 * grid 为 null 返回 null——符号无 DefineScalingGrid（如
	 * com.qzone.qui.skins.PanelCloseButton，char#649，天然对照）时调用方不
	 * 补偿，保持无九宫格符号的既有行为（issue #107 约束）。
	 *
	 * 分区语义对齐 openfl 画布通道的同族公式 toScale9Position
	 *（openfl/display/_internal/CanvasGraphics.hx:527-561）：起始区不动、
	 * 中心区按内边比例双向缩、结束区平移——九宫格边条宽度 = grid 到素材
	 * 边距，四角不缩放。目标小于边条和时走 toScale9Position 的 center<0
	 * 同式收缩：边条同比例压缩、中心归零（经验条低百分比态必走——
	 * ExpBar.drawPercentage 写 119×percent% 的小宽度，ExpBar.hx:164-174）。
	 */
	public static function slices(sourceWidth:Float, sourceHeight:Float, grid:Null<Rectangle>, targetWidth:Float,
			targetHeight:Float):Null<Array<{src:Rectangle, dst:Rectangle}>> {
		if (grid == null) {
			return null;
		}
		// 边条宽：左/上 = grid 原点，右/下 = 素材尺寸 - grid 右/下边
		var l = grid.x;
		var t = grid.y;
		var r = sourceWidth - grid.x - grid.width;
		var b = sourceHeight - grid.y - grid.height;

		// 源坐标三列/三行的切点：grid 矩形本身就是中心片（分区语义锚点，
		// toScale9Position 的 scale9Start/scale9Center 同构）
		var srcXs = [0.0, l, l + grid.width];
		var srcWs = [l, grid.width, r];
		var srcYs = [0.0, t, t + grid.height];
		var srcHs = [t, grid.height, b];

		// 目标坐标三列/三行：起始区不动（四角不缩放）、结束区平移到目标
		// 右/下边、中心区吃掉剩余（toScale9Position 的 start/end/center
		// 三分支同式）。目标小于边条和时按 toScale9Position 的 center<0
		// 分支收缩：左右/上下两条边条同比例压缩（因子 = target/(l+r)）、
		// 中心宽归零——经验条低百分比态（ExpBar.drawPercentage 写小 width）
		// 必走这条，与 openfl/Flash 的压缩语义同式
		var cw = targetWidth / (l + r);
		var ch = targetHeight / (t + b);
		var compressX = targetWidth < l + r;
		var compressY = targetHeight < t + b;
		var dstXs = [0.0, compressX ? l * cw : l, compressX ? targetWidth - r * cw : targetWidth - r];
		var dstWs = [compressX ? l * cw : l, compressX ? 0.0 : targetWidth - l - r, compressX ? r * cw : r];
		var dstYs = [0.0, compressY ? t * ch : t, compressY ? targetHeight - b * ch : targetHeight - b];
		var dstHs = [compressY ? t * ch : t, compressY ? 0.0 : targetHeight - t - b, compressY ? b * ch : b];

		var result:Array<{src:Rectangle, dst:Rectangle}> = [];
		// 行主序（上行先）：左上/上中/右上/左中/中心/右中/左下/下中/右下
		for (row in 0...3) {
			for (col in 0...3) {
				result.push({
					src: new Rectangle(srcXs[col], srcYs[row], srcWs[col], srcHs[row]),
					dst: new Rectangle(dstXs[col], dstYs[row], dstWs[col], dstHs[row])
				});
			}
		}
		return result;
	}

	/**
	 * 九宫格切片的整数边界布局（issue #229）：切点、落位、缩放三者同源——
	 * 切点在 rasterScale 倍栅格空间只取整一次，同一组整数边界既驱动
	 * rasterizeSlices 的切片也驱动 relayout 的落位。修的两缺陷：旧实现切点
	 * 取整而落位用 slices() 未取整 dst（切与铺两套边界，非整数 grid/bounds
	 * 素材接缝处留 0.25~0.75 逻辑像素缝——真机背包格子十字缝、页签竖边折点）；
	 * 栅格化按 1x 出图又被舞台放大成低分辨率位图（窗口/页签发糊）。
	 *
	 * 参数（逻辑像素）：sourceWidth/Height＝素材天然尺寸（contentBounds.width/
	 * height）；grid＝实例读到的原始 scale9Grid（内容坐标系，**不做** slices()
	 * 那种 −origin 平移，平移在本函数内部做）；originX/originY＝contentBounds.
	 * x/y（切点取整需要栅格原点的小数偏移）；rasterScale＝设备栅格倍率 k
	 * （PlayerBox.rasterScale()；html5 与桌面固定 860 窗口为 1）。
	 *
	 * 返回行主序 9 条（同 slices()），grid==null 返回 null（无九宫格符号不补偿，
	 * #107 约束不变）。每条：
	 * - src：rasterScale 倍栅格位图里的**整数**切片矩形（BitmapData.copyPixels
	 *   的源矩形）。每轴 4 个切点 c[i]＝round((v[i]−floor(origin))·
	 *   rasterScale)，v 为内容坐标切点 [origin, grid 原点, grid 右/下缘,
	 *   origin+source]；span＝max(0, c[i+1]−c[i])（grid 越出内容边界的负边条
	 *   ——实测 VScrollBarTrackSkin char#625 grid 右缘 15 > 内容宽 14.99997
	 *   ——按 0 退化）。src 不随 target 变（切片位图按符号缓存，缓存键不带
	 *   target）。
	 * - dst：**内容坐标系**落位矩形（x 直接含 origin；relayout 直接用，不再加
	 *   offX）。未压缩轴（target·rasterScale ≥ span0+span2——用取整后的位图
	 *   边条和判压缩、不用自然边条和 l+r：位图边条可比自然边条多出合计 ≤1/k，
	 *   target 落进 [l+r, (span0+span2)/k) 时中心片宽会算成负）四边界
	 *   [origin, origin+span0/k, origin+target−span2/k, origin+target]——相邻
	 *   片边对边重合、无缝无叠，覆盖恰为 [origin, origin+target]；压缩轴
	 *   （ExpBar 低百分比态）落位沿 slices() 的压缩分区（边条同比例压、中心
	 *   归零），相接与覆盖结论不变。
	 * - scaleX/scaleY：位图拉伸因子（落屏 bmp.scaleX＝scaleX/rasterScale）。
	 *   固定轴（col∈{0,2} 的 x、row∈{0,2} 的 y，未压缩时）恒 1.0——切片位图
	 *   逐设备像素落屏，ButtonOrange 圆角重采样问题（#107 探针实证）不回归；
	 *   拉伸轴＝rasterScale·dst.span/src.span；退化片（src.span==0）恒 0.0
	 *   （空片不画，不做 0 除）。
	 */
	public static function layout(sourceWidth:Float, sourceHeight:Float, grid:Null<Rectangle>, targetWidth:Float, targetHeight:Float,
			originX:Float, originY:Float, rasterScale:Float):Null<Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}>> {
		if (grid == null) {
			return null;
		}
		// 内容坐标四切点 → rasterScale 倍栅格空间整数切点。减去 floor(origin)
		// 而非 origin：栅格化位图以 floor(origin) 为像素原点（rasterizeSlices
		// 的 px/py），非整数原点的碎像素边自然落进取整
		var fx = Math.floor(originX);
		var fy = Math.floor(originY);
		var vx = [originX, grid.x, grid.x + grid.width, originX + sourceWidth];
		var vy = [originY, grid.y, grid.y + grid.height, originY + sourceHeight];
		var cx = [for (v in vx) Math.round((v - fx) * rasterScale)];
		var cy = [for (v in vy) Math.round((v - fy) * rasterScale)];
		// 相邻切点差为位图边条跨度；负边条（grid 越出内容边界）按 0 退化
		var spanX = [for (i in 0...3) max0(cx[i + 1] - cx[i])];
		var spanY = [for (i in 0...3) max0(cy[i + 1] - cy[i])];

		// 自然边条宽（压缩分区的比例基准——压缩沿 slices() 的自然坐标语义，
		// 见下方 dst 边界）
		var l = grid.x - originX;
		var r = originX + sourceWidth - grid.x - grid.width;
		var t = grid.y - originY;
		var b = originY + sourceHeight - grid.y - grid.height;

		// 压缩判式按取整后的位图边条和（不用自然边条和：位图边条可比自然
		// 边条多合计 ≤1/k，target 落进 [l+r, (span0+span2)/k) 时未压缩分区
		// 会把中心片算成负宽）。l+r≤0 的怪 grid（四边全退化族）除以零无意义，
		// 永不压缩——中心片独占
		var compressX = (l + r) > 0 && targetWidth * rasterScale < spanX[0] + spanX[2];
		var compressY = (t + b) > 0 && targetHeight * rasterScale < spanY[0] + spanY[2];

		// 落位四边界（内容坐标系）：未压缩轴由同一组整数跨度除以 k 反推，
		// 相邻片边对边重合；压缩轴沿 slices() 的自然坐标压缩分区（边条同
		// 比例压、中心归零），相接与覆盖不变
		var bx:Array<Float>;
		var by:Array<Float>;
		if (compressX) {
			var cw = targetWidth / (l + r);
			bx = [originX, originX + l * cw, originX + targetWidth - r * cw, originX + targetWidth];
		} else {
			bx = [originX, originX + spanX[0] / rasterScale, originX + targetWidth - spanX[2] / rasterScale, originX + targetWidth];
		}
		if (compressY) {
			var ch = targetHeight / (t + b);
			by = [originY, originY + t * ch, originY + targetHeight - b * ch, originY + targetHeight];
		} else {
			by = [originY, originY + spanY[0] / rasterScale, originY + targetHeight - spanY[2] / rasterScale, originY + targetHeight];
		}

		var result:Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}> = [];
		// 行主序（上行先）：左上/上中/右上/左中/中心/右中/左下/下中/右下
		for (row in 0...3) {
			for (col in 0...3) {
				var srcW = spanX[col];
				var srcH = spanY[row];
				var dstW = bx[col + 1] - bx[col];
				var dstH = by[row + 1] - by[row];
				// 缩放契约：退化片（位图跨度 0）恒 0.0（空片不画）；固定轴
				//（未压缩时角/边的条带轴）恒 1.0——逐设备像素落屏不重采样；
				// 其余按 rasterScale·dst/src 拉伸（落屏再除 k）
				var scaleX:Float;
				if (srcW == 0) {
					scaleX = 0.0;
				} else if (col == 1 || compressX) {
					scaleX = rasterScale * dstW / srcW;
				} else {
					scaleX = 1.0;
				}
				var scaleY:Float;
				if (srcH == 0) {
					scaleY = 0.0;
				} else if (row == 1 || compressY) {
					scaleY = rasterScale * dstH / srcH;
				} else {
					scaleY = 1.0;
				}
				result.push({
					src: new Rectangle(cx[col], cy[row], srcW, srcH),
					dst: new Rectangle(bx[col], by[row], dstW, dstH),
					scaleX: scaleX,
					scaleY: scaleY
				});
			}
		}
		return result;
	}

	// 负跨度退化钳制（grid 越界素材不产生负宽位图；Int 入 Float 出的
	// 内部助手，避免每处重复三元式）
	private static inline function max0(v:Int):Float {
		return v > 0 ? v : 0.0;
	}

	/**
	 * 被 AnimateTimeline 吸收的 shape 子件的**摆放后** bounds（issue #323；
	 * 原版无此补偿，需求出处 issue #323）。
	 *
	 * 为什么需要（issue #323 根因链）：scale9 皮肤符号的 shape 子件在
	 * 符号里是**带摆放矩阵**摆进来的——VScrollBarThumb（farmui_full_v_40
	 * char#629）把 65×14 的横条子件 char#628 用 rotateSkew0=1.0/
	 * rotateSkew1=-1.0/scale=0/translateX=280 twips 摆成 14×65 竖条，它的
	 * DefineScalingGrid [4,4,6,57]（px）也按摆放后形态定义（14×65 内）。
	 * swf 3.4.0 的 AnimateTimeline 对带 scale9Grid 的符号把 shape 子件
	 * graphics copyFrom 进剪辑本体后 removeChild（AnimateTimeline.hx
	 * :269-287），**摆放矩阵随子件一起丢**——本体 graphics 里只剩未变换
	 * 的横条内容，compensateSelf 量到的 getBounds(mc) 于是是 65×14 而非
	 * 14×65：宽 65 使滑块横向超窗（用户可见的「歪」），grid 底缘 61 超出
	 * 内容高 14 使下边条负跨度按 0 退化、滑块渲染上永远缺下端（「到不了
	 * 底」）。
	 *
	 * 语义：rawBounds＝吸收后残留在剪辑本体 graphics 里的 shape 内容
	 * bounds（＝子件自身 bounds，摆放前坐标系）；matrix＝AnimateLibrary
	 * 符号数据里该子件的摆放矩阵（AnimateFrameObject.matrix；
	 * AnimateLibraryExporter.hx:1430 serializeMatrix 把 tx/ty 存 twips、
	 * 装库时 __parseMatrix ÷20 还原 px——629 即 Matrix(0,1,-1,0,14,0)）。
	 * 返回＝同一内容经矩阵摆放后的轴对齐 bounds——矩阵没丢时 getBounds
	 * (mc) 本该量到的值（629 → (0,0,14,65)）。44 枚 farmui scale9 符号
	 * census（issue #323 要求的全库清点）：仅 char#625/629/632 三枚非恒等
	 * 摆放，其余 41 枚恒等——含 HScrollBarThumb char#634（与 629 同一
	 * 子件 char#628、恒等矩阵，今天渲染正常的天然对照）。
	 *
	 * matrix 为 null 或恒等时返回与 rawBounds 同值的 bounds——恒等符号
	 * 的测量与栅格化都必须走 #107/#229 的原路径，逐字节不变（issue #323
	 * 硬约束：#107/#229 不得回归）。
	 *
	 * 实现注意：issue #323 要求摆放矩阵**既进测量也进栅格化**——本函数
	 * 是测量半边在纯几何层的样子；运行时测量/栅格化两边由
	 * restoreAbsorbedPlacement 一次完成：吸收是无条件 graphics.clear() 后
	 * copyFrom 的形状搬运，本体 graphics 里剩的恰好就是被吸收子件的原始
	 * 内容，把它原样搬进一个临时 Shape、带上符号数据里的摆放矩阵挂回
	 * mc，恢复后的结构与吸收前等价——其后 getBounds(mc) 与
	 * BitmapData.draw(mc)（子件变换照常合成）自然都是摆放后形态，下游
	 * rasterizeSlices/layout 零改动，临时 Shape 随既有的摘子件流程一起
	 * 清掉。坐标全部是 px（装库已 ÷20，见类头坐标系说明）。
	 */
	public static function placedChildBounds(rawBounds:Rectangle, matrix:Null<Matrix>):Rectangle {
		if (matrix == null) {
			return rawBounds.clone();
		}
		if (matrix.a == 1 && matrix.b == 0 && matrix.c == 0 && matrix.d == 1 && matrix.tx == 0 && matrix.ty == 0) {
			return rawBounds.clone();
		}
		// 仿射变换的矩形像是平行四边形：x'/y' 都是 x/y 的线性函数，极值
		// 必在四角取到——扫四角求 AABB（旋转/斜切类矩阵的正确形态，不能
		// 只换宽高）
		var x0 = matrix.a * rawBounds.x + matrix.c * rawBounds.y + matrix.tx;
		var y0 = matrix.b * rawBounds.x + matrix.d * rawBounds.y + matrix.ty;
		var minX = x0;
		var minY = y0;
		var maxX = x0;
		var maxY = y0;
		var xr = rawBounds.x + rawBounds.width;
		var yb = rawBounds.y + rawBounds.height;
		var corners = [
			[rawBounds.x, yb],
			[xr, rawBounds.y],
			[xr, yb]
		];
		for (corner in corners) {
			var cxp = matrix.a * corner[0] + matrix.c * corner[1] + matrix.tx;
			var cyp = matrix.b * corner[0] + matrix.d * corner[1] + matrix.ty;
			if (cxp < minX) minX = cxp;
			if (cxp > maxX) maxX = cxp;
			if (cyp < minY) minY = cyp;
			if (cyp > maxY) maxY = cyp;
		}
		return new Rectangle(minX, minY, maxX - minX, maxY - minY);
	}

	#if !eval
	// 恢复被 AnimateTimeline 吸收的 shape 子件的摆放结构（issue #323 运行
	// 时半边；只在非 eval 目标编译——swf 库不进 test.hxml 的类路径）。
	// 吸收链（AnimateTimeline.hx:269-287）：scale9Grid 非空时本体
	// graphics.clear() → copyFrom(currentInstances[0].shape.graphics) →
	// removeChild——本体 graphics 里剩的**恰好**是被吸收子件未变换的原始
	// 内容。恢复＝原样搬进临时 Shape、带上符号数据第 1 帧的摆放矩阵挂回：
	// 其后的 getBounds/draw 与矩阵未丢时逐值等价（测量与栅格化一次到位），
	// 临时 Shape 不进缓存位图键之外的任何状态，随既有摘子件流程清掉。
	//
	// 实例集合复刻 AnimateTimeline.init/enterFrame(1) 的帧一快照：
	// CREATE 去重（先按 frameObject.id、再按 (characterID,depth) 合异 id
	// 同窗体——swf 导出器偶发重复 id 的 TODO 注释同款）、帧一 CREATE 按序
	// 重应用矩阵（构造矩阵为底、非 null 覆盖——UPDATE/DESTROY 或 多帧 符号
	// 超出本恢复面的保守边界，直接放弃恢复、走 #107/#229 原路径），深度
	// 排序取第一。放弃恢复的安全条件（任一命中即返回，行为与修复前逐值
	// 相同）：首实例非 Shape 符号（吸收根本没发生——本体 graphics 是空的，
	// 搬空内容只会更糟）、矩阵为 null/恒等（原路径逐字节不变的硬约束）、
	// 实例被遮罩（clipDepth>0——遮罩语义恢复形态未验证，census 无命中）、
	// 摆放 visible=false（不可见摆放恢复后会改变渲染，census 无命中）。
	private static function restoreAbsorbedPlacement(mc:MovieClip):Void {
		var timeline:openfl.display.Timeline = @:privateAccess mc.__timeline;
		if (!Std.isOfType(timeline, AnimateTimeline)) return;
		var at:AnimateTimeline = cast timeline;
		var symbol:AnimateSpriteSymbol = @:privateAccess at.__symbol;
		var library:AnimateLibrary = @:privateAccess at.__library;
		if (symbol == null || library == null) return;
		if (symbol.frames == null || symbol.frames.length != 1) return;
		var frameData = symbol.frames[0];
		if (frameData.objects == null) return;

		// 帧一必须是纯 CREATE 列表（census 全部 94 枚 scale9 符号的实查形态；
		// UPDATE/DESTROY 同帧出现时有效矩阵的复刻成本不值，放弃恢复）
		for (fo in frameData.objects) {
			if (fo.type != AnimateFrameObjectType.CREATE) return;
		}

		// init() 的实例构造复刻：CREATE 按 id 去重，(characterID,depth) 相同
		// 合并为同一实例；矩阵随创建记录、同帧后续 CREATE 的非 null 矩阵覆盖
		//（enterFrame 的 __updateDisplayObject(reset=true) 同式）
		var instByObjectId:Map<Int, Int> = new Map(); // frameObject.id → 实例序号
		var instances:Array<{characterID:Int, depth:Int, clipDepth:Int, matrix:Null<Matrix>, visible:Null<Bool>, isShape:Bool}> = [];
		for (fo in frameData.objects) {
			var idx = -1;
			if (instByObjectId.exists(fo.id)) {
				idx = instByObjectId.get(fo.id);
			} else {
				for (i in 0...instances.length) {
					if (instances[i].characterID == fo.symbol && instances[i].depth == fo.depth) {
						idx = i;
						break;
					}
				}
				if (idx == -1) {
					var childSymbol:AnimateSymbol = @:privateAccess library.symbols.get(fo.symbol);
					if (childSymbol == null) continue;
					instances.push({
						characterID: fo.symbol,
						depth: fo.depth,
						clipDepth: fo.clipDepth,
						matrix: fo.matrix,
						visible: fo.visible,
						isShape: Std.isOfType(childSymbol, AnimateShapeSymbol)
					});
					idx = instances.length - 1;
				}
				instByObjectId.set(fo.id, idx);
			}
			if (fo.matrix != null) instances[idx].matrix = fo.matrix;
			if (fo.visible != null) instances[idx].visible = fo.visible;
		}
		if (instances.length == 0) return;

		// enterFrame 的深度排序取第一（__sortDepths：depth 升序）
		var first = instances[0];
		for (inst in instances) {
			if (inst.depth < first.depth) first = inst;
		}

		// 安全条件：任一命中即放弃恢复（行为与修复前逐值相同，见头注）
		if (!first.isShape) return;
		if (first.clipDepth > 0) return;
		if (first.visible == false) return;
		var matrix = first.matrix;
		if (matrix == null) return;
		if (matrix.a == 1 && matrix.b == 0 && matrix.c == 0 && matrix.d == 1 && matrix.tx == 0 && matrix.ty == 0) return;

		// 恢复：本体 graphics 里的原始内容搬进临时 Shape、带摆放矩阵挂回
		// 最底层（被吸收实例恒为 currentInstances[0] 即最浅深度——addChildAt
		// (…, 0) 还原它在显示列表里的层位；索引在测量/栅格化语义上无影响，
		// 层位只为与吸收前结构逐值等价）
		var shape = new Shape();
		shape.graphics.copyFrom(mc.graphics);
		mc.graphics.clear();
		shape.transform.matrix = matrix.clone();
		shape.transform = shape.transform;
		mc.addChildAt(shape, 0);
	}
	#end


	/**
	 * SymbolClass 绑定漏斗（bindAny/attach 各路径）对每只绑定实例调用：
	 * 实例或其后代带 scale9Grid 时做九宫格补偿。幂等——同实例重复调用
	 * 直接返回；无 scale9Grid 的符号（PanelCloseButton 对照组）只付一次
	 * 子件扫描，行为零改变。
	 *
	 * 后代递归覆盖**时间轴摆放的匿名 scale9 符号**（farmui1_v_42 #119 等
	 * 9 枚无 className 符号：不走 shim 构造器，绑定漏斗碰不到）；scale9
	 * 符号全单帧（子件集合固定），attach 时一次扫描即全量。多帧父符号
	 * 后补帧出现的 scale9 子件不在覆盖面（留档，实查无此形态）。
	 */
	public static function compensate(mc:MovieClip, libraryId:String, symbolName:String):Void {
		var key = libraryId + ":" + symbolName;
		compensateChildren(mc, key, 0);
		compensateSelf(mc, key);
	}

	// 后代扫描：子件里带 scale9Grid 的递归补偿。className'd 子件经自己
	// 的 shim 构造器已进 states，这里幂等跳过；匿名子件用合成键进缓存
	private static function compensateChildren(mc:MovieClip, key:String, depth:Int):Void {
		if (depth > 4) {
			return;
		}
		for (i in 0...mc.numChildren) {
			var child = mc.getChildAt(i);
			if (Std.isOfType(child, MovieClip)) {
				var cm:MovieClip = cast child;
				if (!states.exists(cm)) {
					var childKey = key + "/c" + i;
					compensateChildren(cm, childKey, depth + 1);
					compensateSelf(cm, childKey);
				}
			}
		}
	}

	// 本体补偿：scale9Grid 实例的结构改造（幂等；形态不合护栏的跳过）
	private static function compensateSelf(mc:MovieClip, key:String):Void {
		if (states.exists(mc)) return;
		if (mc.scale9Grid == null) return;
		// 护栏：子件含 MovieClip（可能嵌套动画剪辑）的符号不补偿——栅格化
		// 会冻结动画。实查 58 枚 scale9 符号全部 shape/位图/静态文本子件
		for (i in 0...mc.numChildren) {
			if (Std.isOfType(mc.getChildAt(i), MovieClip)) return;
		}

		// #323：被吸收 shape 子件的摆放矩阵随吸收丢失——量尺寸与栅格化之前
		// 先恢复摆放结构（非恒等摆放才动手；恒等/null/非 Shape 首件/多帧
		// 等形态内部分支直接返回，原路径逐值不变）。恢复后下方 getBounds
		// 量到的就是摆放后 bounds、draw 画出的就是摆放后像素
		#if !eval
		restoreAbsorbedPlacement(mc);
		#end

		// 素材天然尺寸：getBounds(self) 走恒等矩阵（DisplayObject.hx
		// getBounds 的 targetCoordinateSpace == this 分支），与实例自身
		// scale 无关——时间轴摆放带 authoring scale 的实例量到的也是内容
		// 坐标系天然尺寸。量取在结构改造前：本体 graphics + 子件全在内
		var contentBounds = mc.getBounds(mc);
		var natW = contentBounds.width;
		var natH = contentBounds.height;
		if (!(natW > 0) || !(natH > 0)) return;

		// grid 保持内容坐标系原样——layout() 内部自带 −floor(origin) 的栅格
		// 对齐（#229 前曾在这里 −origin 平移喂 slices()，切/铺同源后不需要）
		var grid = mc.scale9Grid.clone();
		// 先置 null 再栅格化：openfl 的 scale9 渲染分支（顶点重映射 + 坏
		// 合成）从此不触发，draw 按普通对象产出素材天然尺寸像素
		mc.scale9Grid = null;

		// 栅格化与对象自身 scale 无关（draw 不带矩阵不应用对象自身变换，
		// 探针 plainRect 对照实证），但 Infinity/NaN scale（异步绑定窗口里
		// width 写落在空剪辑上的商）会把内部矩阵求逆搞出 NaN——先按 1 化
		// 再恢复，afterAttach 的写重放会重新写正
		var savedSX = mc.scaleX;
		var savedSY = mc.scaleY;
		if (!Math.isFinite(savedSX) || savedSX == 0) {
			mc.scaleX = 1;
		}
		if (!Math.isFinite(savedSY) || savedSY == 0) {
			mc.scaleY = 1;
		}

		// 设备栅格倍率（#229）：真机 ≈2.285，html5/桌面 860 窗口恒 1。
		// 切片缓存键带 k——同一符号在不同倍率下切片位图不同（边条取整
		// 边界与位图分辨率都变）
		var k = PlayerBox.rasterScale();
		var cacheKey = key + "|k" + k;
		var bitmaps = sliceCache.get(cacheKey);
		if (bitmaps == null) {
			bitmaps = rasterizeSlices(mc, contentBounds, grid, natW, natH, k);
			if (bitmaps == null) {
				mc.scaleX = savedSX;
				mc.scaleY = savedSY;
				return;
			}
			sliceCache.set(cacheKey, bitmaps);
		}
		mc.scaleX = savedSX;
		mc.scaleY = savedSY;

		// 结构改造：清空本体 graphics、摘全部子件（都是装饰 shape/位图/
		// 静态文本，无脚本引用——copyFrom 后本体 graphics 才是主内容），
		// 换反缩放宿主 + 9 切片位图
		mc.graphics.clear();
		while (mc.numChildren > 0) {
			mc.removeChildAt(mc.numChildren - 1);
		}
		var host = new Sprite();
		var bmps:Array<Bitmap> = [];
		for (i in 0...9) {
			var bmp = new Bitmap(bitmaps[i]);
			bmp.smoothing = true;
			host.addChild(bmp);
			bmps.push(bmp);
		}
		mc.addChild(host);

		var state:Scale9InstanceState = {
			mc: mc,
			host: host,
			bmps: bmps,
			grid: grid,
			natW: natW,
			natH: natH,
			originX: contentBounds.x,
			originY: contentBounds.y,
			rasterScale: k,
			lastSX: Math.NaN,
			lastSY: Math.NaN
		};
		states.set(mc, state);
		compensated.push(mc);
		// 实例级 ENTER_FRAME：广播对不在舞台上的对象也派发（Stage.hx:1344），
		// 构造期写在第一帧渲染前收敛；探针手动 dispatchEvent 同款入口
		mc.addEventListener(Event.ENTER_FRAME, onInstanceEnterFrame);
		ensureStageHook();
		relayout(state);
	}

	// 整只按 rasterScale 倍栅格化 + 九宫格切片（#229：位图分辨率随设备
	// 倍率 k 走，不再 1x 出图后被舞台放大成低分辨率）。返回行主序 9 张
	// 切片位图；素材异常返回 null。切片矩形就是 layout() 的 src——切点
	// 只取整一次的「切/铺同源」的一半，落位那一半在 relayout
	private static function rasterizeSlices(mc:MovieClip, contentBounds:Rectangle, grid:Rectangle, natW:Float,
			natH:Float, rasterScale:Float):Array<BitmapData> {
		var px = Math.floor(contentBounds.x);
		var py = Math.floor(contentBounds.y);
		var pw = Math.ceil(contentBounds.x + contentBounds.width) - px;
		var ph = Math.ceil(contentBounds.y + contentBounds.height) - py;
		if (pw <= 0 || ph <= 0) return null;

		// 位图像素原点 = floor(origin)（layout() 切点的同一基准）；draw
		// 矩阵 scale(k,k) 后 translate：x' = k·(x − px)
		var bw = Math.ceil(pw * rasterScale);
		var bh = Math.ceil(ph * rasterScale);
		var raster = new BitmapData(bw, bh, true, 0);
		var m = new Matrix();
		m.scale(rasterScale, rasterScale);
		m.translate(-px * rasterScale, -py * rasterScale);
		raster.draw(mc, m);

		// layout() 的 src 不随 target 变（切片位图按符号缓存的前提），任意
		// 目标尺寸算出的都是同一组切点——这里用恒等目标取值
		var identity = layout(natW, natH, grid, natW, natH, contentBounds.x, contentBounds.y, rasterScale);
		if (identity == null) return null;
		var bitmaps:Array<BitmapData> = [];
		for (i in 0...9) {
			var rs = identity[i].src;
			if (rs.width <= 0 || rs.height <= 0) {
				// 退化片（边条宽 0 / grid 越界负边条钳 0）：1×1 全透明
				// 占位，scale 恒 0 不可见
				bitmaps.push(new BitmapData(1, 1, true, 0));
				continue;
			}
			var sub = new BitmapData(Std.int(rs.width), Std.int(rs.height), true, 0);
			sub.copyPixels(raster, new Rectangle(rs.x, rs.y, rs.width, rs.height), new Point(0, 0));
			bitmaps.push(sub);
		}
		return bitmaps;
	}

	// scale 变化驱动的重排（ENTER_FRAME/RENDER 两路共用）：目标尺寸 =
	// scale × 素材天然尺寸（width setter 净效果），宿主反缩放使宿主内
	// 坐标即最终像素坐标，切片按 layout() 的整数边界 dst 落位（#229 起
	// 切/铺同源——落位边界就是切片位图的取整边界，无缝无叠）
	private static function relayout(state:Scale9InstanceState):Void {
		var mc = state.mc;
		var sx = mc.scaleX;
		var sy = mc.scaleY;
		if (sx == state.lastSX && sy == state.lastSY) return;
		state.lastSX = sx;
		state.lastSY = sy;

		if (!Math.isFinite(sx) || !Math.isFinite(sy) || sx == 0 || sy == 0) {
			// 异步绑定窗口里 width 写落在空剪辑上的 Infinity/NaN 商：藏起
			// 宿主，写重放后下一帧自愈
			state.host.visible = false;
			return;
		}
		state.host.visible = true;

		var targetW = state.natW * (sx < 0 ? -sx : sx);
		var targetH = state.natH * (sy < 0 ? -sy : sy);
		var k = state.rasterScale;
		var li = layout(state.natW, state.natH, state.grid, targetW, targetH, state.originX, state.originY, k);
		if (li == null) return;

		state.host.scaleX = 1 / sx;
		state.host.scaleY = 1 / sy;
		for (i in 0...9) {
			var bmp = state.bmps[i];
			var d = li[i].dst;
			// dst 已是内容坐标系（含 origin），直接落位；缩放 = layout 的
			// 拉伸因子 ÷ k——切片位图按 k 倍栅格化（1 位图像素 = 1/k 逻辑
			// 像素），固定轴 scaleX=1.0 即 1 位图像素逐位对 1 设备像素
			//（ButtonOrange 圆角重采样教训不回归），拉伸轴净效果恰铺满 dst
			bmp.x = d.x;
			bmp.y = d.y;
			bmp.scaleX = li[i].scaleX / k;
			bmp.scaleY = li[i].scaleY / k;
		}
	}

	private static function onInstanceEnterFrame(e:Event):Void {
		if (Std.isOfType(e.currentTarget, MovieClip)) {
			var state = states.get(cast(e.currentTarget, MovieClip));
			if (state != null) relayout(state);
		}
		// stage 挂钩在首次补偿时可能还没 stage（启动早期构造的皮肤）——
		// 帧事件里廉价重试，挂上一次即稳（布尔检查，无分配）
		if (!stageHooked) ensureStageHook();
	}

	// stage 级 RENDER 兜底：qui delayCall 的延迟写同帧收敛（priority
	// -1000 晚于 qui 的 priority 0 监听，见类头）
	private static function onStageRender(e:Event):Void {
		for (mc in compensated) {
			var state = states.get(mc);
			if (state != null) relayout(state);
		}
	}

	private static function ensureStageHook():Void {
		if (stageHooked) return;
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null) return;
		openfl.Lib.current.stage.addEventListener(Event.RENDER, onStageRender, false, -1000);
		stageHooked = true;
	}

	// issue #478（write-tests 阶段 stub，本文件即完工归属树）。补偿实例的
	// 显式重排入口——为什么需要：#478 起三处登记只在舞台期间（下舞台即摘
	// 实例级 ENTER_FRAME 与 states/compensated 表项，见类头 #107/#229/#323
	// 的机制 3），离屏实例不再有帧广播兜底，离屏改宽高后要直绘它的消费者
	// 必须显式收敛——com.qzone.qui.effects.TweenEffect.getSnap 的
	// BitmapData.draw 快照（TweenEffect.hx:40，Move.hx:28/:58 的位图快照）
	// 与 tools/Scale9RenderProbe.hx 的逐像素探针（原靠手动
	// dispatchEvent(ENTER_FRAME)，探针结果不得变化）。契约：
	// - 已补偿实例 → 按当前宽高立即重排（离屏、在屏皆可；与
	//   relayout(state) 同一收敛数学，scale 未变即 no-op，重复调用幂等）；
	// - 未补偿实例 → 安全 no-op（不抛错、不加子件、不登记任何状态）。
	public static function relayoutNow(mc:MovieClip):Void {
		throw new openfl.errors.Error("not implemented");
	}
}

// 单实例补偿状态（模块内私有类型）：反缩放宿主、9 切片、素材参数（grid 保
// 内容坐标系原样，layout() 内部自行对齐栅格）、栅格倍率（补偿时定值——与
// 切片缓存同寿命，窗口尺寸事中变化不在覆盖，PlayerBox.install 同样一次性）
// 与上次重排时的 scale（未变化即 no-op 的判据）
private typedef Scale9InstanceState = {
	mc:MovieClip,
	host:Sprite,
	bmps:Array<Bitmap>,
	grid:Rectangle,
	natW:Float,
	natH:Float,
	originX:Float,
	originY:Float,
	rasterScale:Float,
	lastSX:Float,
	lastSY:Float
}
