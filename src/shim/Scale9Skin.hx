package shim;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;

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
 *    实例按普通显示对象渲染——这是绕开坏链的关键），按素材天然尺寸把整体
 *    栅格化成一张位图（BitmapData.draw 不带矩阵时不应用对象自身变换，
 *    探针 plainRect 对照实证），按 slices() 的九宫格分区切成 9 张切片位图
 *    （按符号缓存，同符号第二只起零栅格化成本），清空本体 graphics、摘掉
 *    全部子件，换上一个反缩放宿主 Sprite 挂 9 个 Bitmap 切片。
 * 2. 尺寸跟随：scale9 的视觉目标尺寸 = scaleX × 素材天然宽（width setter
 *    的净效果正是 scaleX = value/天然宽，DisplayObject.hx:2500-2524）。
 *    宿主 Sprite 反缩放 scaleX=1/mc.scaleX，使宿主内坐标即最终像素坐标；
 *    切片按 slices() 的 dst 矩形落位、按 dst/src 比例缩放——四角不缩放、
 *    边条单向拉伸、中心双向拉伸，Flash scale9Grid 语义。重排后实例的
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
 * 像素一致，中心/边条渐变重采样差异在亚像素量级。素材 bounds 非整数原点
 * 时切片像素对齐至多有 1px 取整偏差（实查全部皮肤符号 bounds 为整数）。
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
	 * 九宫格切片的整数边界布局（issue #229 write-tests 阶段 stub，对
	 * Scale9SkinTest 的新用例失败；implement 在本签名下原地交付，测试表即契约）。
	 *
	 * 为什么需要它（#229 核实的两缺陷，修法把「切点、落位、缩放」提成纯函数）：
	 * rasterizeSlices 的切点取整（:310-313 的 round）而 relayout 落位用 slices()
	 * 未取整的 dst（:361-362），切与铺两套边界——非整数 grid/bounds 素材
	 * （实测 farmui_full_v_40 全 44 枚 scale9 符号近半如此：ItemBg char#525
	 * bounds y=-0.5、TabSelected char#546 bounds x=0.5、WindowBg char#552
	 * bounds 502.05×312.1，grid 坐标普遍非整；本类头 :69-70「全部皮肤符号
	 * bounds 为整数」的断言不成立，implement 改栅格化/落位时一并更正）在切片
	 * 接缝处留 0.25~0.75 逻辑像素的缝（真机背包格子十字缝、页签竖边折点）；
	 * 栅格化又按 1x（BitmapData(pw, ph) 纯平移矩阵），位图随后被舞台放大约
	 * 2.285 倍变成低分辨率（窗口/页签发糊）。修法：同一组整数边界既切也铺
	 * （切点只取整一次——rasterizeSlices 切 src、relayout 铺 dst 共用本函数），
	 * 栅格化按 rasterScale 倍出图（BitmapData 尺寸 ceil(pw·k)、draw 矩阵带
	 * scale(k,k)，切片位图落屏时反缩放 1/k），切片缓存键带 rasterScale。
	 * rasterScale＝PlayerBox 暴露的舞台倍率 k（PlayerBox.hx:44 的
	 * windowW/SCENE_WIDTH；html5 与桌面固定 860 窗口为 1）——本函数只收数值，
	 * 倍率采集是显示侧接线，归 implement。
	 *
	 * 参数（逻辑像素）：sourceWidth/Height＝素材天然尺寸（contentBounds.width/
	 * height）；grid＝实例读到的原始 scale9Grid（内容坐标系，**不做** slices()
	 * 那种 −origin 平移，平移在本函数内部做）；originX/originY＝contentBounds.
	 * x/y（切点取整需要栅格原点的小数偏移）；rasterScale＝设备栅格倍率 k。
	 *
	 * 返回行主序 9 条（同 slices()），grid==null 返回 null（无九宫格符号不补偿，
	 * #107 约束不变）。每条：
	 * - src：rasterScale 倍栅格位图里的**整数**切片矩形（BitmapData.copyPixels
	 *   的源矩形）。每轴 4 个切点 c[i]＝round((v[i]+origin−floor(origin))·
	 *   rasterScale)，v 为平移坐标切点 [0, grid−origin, grid−origin+grid 跨度,
	 *   source]；span＝max(0, c[i+1]−c[i])（grid 越出内容边界的负边条——实测
	 *   VScrollBarTrackSkin char#625 grid 右缘 15 > 内容宽 14.99997——按 0
	 *   退化）。src 不随 target 变（切片位图按符号缓存）。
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
	 *   逐设备像素落屏，ButtonOrange 圆角重采样问题（:363-370 注释、#107 探针
	 *   实证）不回归；拉伸轴＝rasterScale·dst.span/src.span；退化片
	 *   （src.span==0）恒 0.0（压缩分支里 dst 可能非 0——空片不画）。
	 */
	public static function layout(sourceWidth:Float, sourceHeight:Float, grid:Null<Rectangle>, targetWidth:Float, targetHeight:Float,
			originX:Float, originY:Float, rasterScale:Float):Null<Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}>> {
		throw new openfl.errors.Error("not implemented");
	}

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

		// 素材天然尺寸：getBounds(self) 走恒等矩阵（DisplayObject.hx
		// getBounds 的 targetCoordinateSpace == this 分支），与实例自身
		// scale 无关——时间轴摆放带 authoring scale 的实例量到的也是内容
		// 坐标系天然尺寸。量取在结构改造前：本体 graphics + 子件全在内
		var contentBounds = mc.getBounds(mc);
		var natW = contentBounds.width;
		var natH = contentBounds.height;
		if (!(natW > 0) || !(natH > 0)) return;

		// grid 换算到「内容左上角为原点」的平移坐标系：slices() 的分区数学
		// 以素材跨度 [0,natW] 为前提，而 data.json 的 grid 坐标在内容原始
		// 坐标系（内容占位 [b.x, b.x+natW]）。整数原点素材（实查全部皮肤
		// 符号 b.x==0）上是恒等，非整数原点素材靠这步保正确
		var grid = mc.scale9Grid.clone();
		grid.x -= contentBounds.x;
		grid.y -= contentBounds.y;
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

		var bitmaps = sliceCache.get(key);
		if (bitmaps == null) {
			bitmaps = rasterizeSlices(mc, contentBounds, grid, natW, natH);
			if (bitmaps == null) {
				mc.scaleX = savedSX;
				mc.scaleY = savedSY;
				return;
			}
			sliceCache.set(key, bitmaps);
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
			offX: contentBounds.x,
			offY: contentBounds.y,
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

	// 整只栅格化 + 九宫格切片。返回行主序 9 张切片位图；素材异常返回 null
	private static function rasterizeSlices(mc:MovieClip, contentBounds:Rectangle, grid:Rectangle, natW:Float,
			natH:Float):Array<BitmapData> {
		var px = Math.floor(contentBounds.x);
		var py = Math.floor(contentBounds.y);
		var pw = Math.ceil(contentBounds.x + contentBounds.width) - px;
		var ph = Math.ceil(contentBounds.y + contentBounds.height) - py;
		if (pw <= 0 || ph <= 0) return null;

		var raster = new BitmapData(pw, ph, true, 0);
		var m = new Matrix();
		m.translate(-px, -py);
		raster.draw(mc, m);

		// 恒等目标（dst==src）借 slices() 算源侧分区（grid 已在平移坐标系，
		// 平移坐标 s ↔ 内容坐标 s + b.x ↔ 栅格像素 s + b.x - px）；切点统一
		// round——相邻片共享切点，任何取整函数都保证无缝无叠；整数 bounds
		// 素材（实查全部皮肤符号，px == b.x）上取整是恒等
		var identity = slices(natW, natH, grid, natW, natH);
		if (identity == null) return null;
		var bitmaps:Array<BitmapData> = [];
		for (i in 0...9) {
			var rs = identity[i].src;
			var rx0 = Math.round(rs.x + contentBounds.x - px);
			var ry0 = Math.round(rs.y + contentBounds.y - py);
			var rx1 = Math.round(rs.x + rs.width + contentBounds.x - px);
			var ry1 = Math.round(rs.y + rs.height + contentBounds.y - py);
			var rw = rx1 - rx0;
			var rh = ry1 - ry0;
			if (rw <= 0 || rh <= 0) {
				// 退化片（边条宽 0）：1×1 全透明占位，dst 宽 0 时不可见
				bitmaps.push(new BitmapData(1, 1, true, 0));
				continue;
			}
			var sub = new BitmapData(rw, rh, true, 0);
			sub.copyPixels(raster, new Rectangle(rx0, ry0, rw, rh), new Point(0, 0));
			bitmaps.push(sub);
		}
		return bitmaps;
	}

	// scale 变化驱动的重排（ENTER_FRAME/RENDER 两路共用）：目标尺寸 =
	// scale × 素材天然尺寸（width setter 净效果），宿主反缩放使宿主内
	// 坐标即最终像素坐标，切片按 slices() dst 落位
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
		var sl = slices(state.natW, state.natH, state.grid, targetW, targetH);
		if (sl == null) return;

		state.host.scaleX = 1 / sx;
		state.host.scaleY = 1 / sy;
		for (i in 0...9) {
			var bmp = state.bmps[i];
			var d = sl[i].dst;
			var srcW = sl[i].src.width;
			var srcH = sl[i].src.height;
			var bw = bmp.bitmapData.width;
			var bh = bmp.bitmapData.height;
			bmp.x = state.offX + d.x;
			bmp.y = state.offY + d.y;
			// 九宫格不缩放的轴（dst 宽 == src 宽，slices 数学保证）按 1.0
			// 落屏：缩放只因切片位图整数化（round(srcW) ≠ srcW）偏离 1，
			// shrink-then-composite 的双重采样把角/边的 1px 抗锯齿边界糊开
			//（探针实证：ButtonOrange 圆角透明像素被重采样成不透明）。1.0
			// 落屏保持像素逐位，取整造成的 ≤0.5px 外溢由后画的邻片（行主
			// 序，中列/中排/中心在后）盖住。压缩态（目标小于边条和，dst <
			// src）不在此列——边条同比例压缩是 scale9 语义本体（slices 的
			// compress 分支），照 dst/src 比例缩放
			bmp.scaleX = (d.width == srcW) ? 1.0 : d.width / bw;
			bmp.scaleY = (d.height == srcH) ? 1.0 : d.height / bh;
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
}

// 单实例补偿状态（模块内私有类型）：反缩放宿主、9 切片、素材参数与上次
// 重排时的 scale（未变化即 no-op 的判据）
private typedef Scale9InstanceState = {
	mc:MovieClip,
	host:Sprite,
	bmps:Array<Bitmap>,
	grid:Rectangle,
	natW:Float,
	natH:Float,
	offX:Float,
	offY:Float,
	lastSX:Float,
	lastSY:Float
}
