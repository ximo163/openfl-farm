package shim;

import openfl.geom.Rectangle;
import utest.Assert;

/**
 * 九宫格皮肤分区坐标的纯逻辑（issue #107 write-tests 阶段，对 stub 失败）。
 *
 * 被测：shim.Scale9Skin.slices——swf 3.4.0 的 AnimateTimeline 对带
 * scale9Grid 的皮肤符号把 shape 子件 graphics copyFrom 进剪辑本体后
 * removeChild（AnimateTimeline.hx:269-287），qui 的 Panel/Canvas/Button.
 * setSize 再写 _skin.width/height（Panel.hx:92-93、Canvas.hx:54-55、
 * Button.hx:68-69）时需要按九宫格分区重铺。本表把分区数学钉死；显示面
 * （软画布像素、窗底板可见）按 issue 走 implement 的 node 探针 + CI
 * web-smoke/场景对拍兜底，不进单测（WindowLayerTest「弹窗装载/缓存语义
 * 由 CI 兜底」先例）。
 *
 * 输入值出处（写每个用例的注释里也各有分工）：
 * - grid 中心矩形（px）＝farmui_full_v_40.swf 各符号 DefineScalingGrid 的
 *   twips 值 ÷20：导出库 data.json 存的就是这套 twips 值（
 *   AnimateLibraryExporter.hx:1435-1443 serializeRect），运行时装库时
 *   AnimateLibrary.hx:742-743 再 ÷20 换 px。PanelSkin char#645
 *   [95,442,5227,3338]、ButtonSkin char#672 [62,60,798,255]、ButtonOrange
 *   char#580 [85,110,660,185]（三个与 issue #107 引用的 data.json 值一致）、
 *   ButtonBlue char#447 [160,110,500,200]（format 3.7.0 一次性 dump 实测）。
 * - 素材原始尺寸（px）＝sprite 内 PlaceObject2 引用的 shape 子件 bounds
 *   twips ÷20（DefineScalingGrid 之外仅此一处来源；issue #107 probe 实测
 *   PanelSkin 272×194、ButtonOrange 42×21 与此一致）：PanelSkin char#644
 *   272×194、ButtonSkin char#671 46×19、ButtonOrange char#579 42×21、
 *   ButtonBlue char#446 42×21。
 * - 目标尺寸：320×240＝issue #107 验收探针场景（原文「PanelSkin 实例在
 *   320×240 拉伸下」）；360×240＝引导结束窗（WelcomeTaskWindow.as:33-34
 *   width=360/height=240，TaskOverWindow.as:24-25 同）；120×25＝TaskOver
 *   确认按钮实尺寸（TaskOverWindow.as:50-51。注意该按钮 :49 把 defaultSkin
 *   覆盖为 ButtonOrange——按钮上实际拉伸的皮肤是 ButtonOrange，真实配对
 *   由 testButtonOrangeSlicesTo120x25TaskOverConfirmButton 锁定；ButtonSkin
 *   只是 Button 的默认皮肤（legacy Button.as:36 → ButtonDefaultSkin.skin），
 *   反编译树里被拉伸的 new Button() 都显式设了 defaultSkin，ButtonSkin 没有
 *   被拉伸到 120×25 的真实调用点，ButtonSkin→120×25 仅作同一目标尺寸下
 *   另一 grid 的纯数学覆盖）；64×25＝WelcomeTaskWindow 确认/取消按钮
 *   （WelcomeTaskWindow.as:173-174/182-183，issue #107 的探针例同尺寸）。
 * - PanelCloseButton char#649 无 DefineScalingGrid（实测；issue #107 probe
 *   实测 kids=1 正常）——无九宫格符号的天然对照。
 *
 * 分区语义（期望值手算公式）：边条宽 l=grid.x、r=源宽-grid.x-grid.宽、
 * t=grid.y、b=源高-grid.y-grid.高；四角 src==dst 不缩放；中心片目标宽
 * =目标宽-l-r、目标高=目标高-t-b。与 openfl 画布通道同族公式
 * toScale9Position（openfl/display/_internal/CanvasGraphics.hx:527-561：
 * 起始区坐标原样、中心区按内边比例缩、结束区平移）逐点一致。
 */
class Scale9SkinTest extends utest.Test {
	// farmui_full_v_40.swf char#645 [95,442,5227,3338] twips ÷20（probe 实测
	// 素材 272×194 一致，见类头）
	static final PANEL_SKIN_GRID:Rectangle = new Rectangle(4.75, 22.1, 261.35, 166.9);

	// char#672 [62,60,798,255] twips ÷20（ButtonSkin 素材 46×19）
	static final BUTTON_SKIN_GRID:Rectangle = new Rectangle(3.1, 3.0, 39.9, 12.75);

	// char#580 [85,110,660,185] twips ÷20（ButtonOrange 素材 42×21，probe 实测）
	static final BUTTON_ORANGE_GRID:Rectangle = new Rectangle(4.25, 5.5, 33.0, 9.25);

	// char#447 [160,110,500,200] twips ÷20（ButtonBlue 素材 42×21）
	static final BUTTON_BLUE_GRID:Rectangle = new Rectangle(8.0, 5.5, 25.0, 10.0);

	// changed for #107 review round 2：补压缩分支表驱动覆盖（review 驳回点：
	// 压缩是分区数学的一半而零覆盖）——ExpBlue char#105 grid RECT 字节实测
	// [155,1685,56,170] twips ÷20（farmui_full_v_40.swf tag 78；data.json 的
	// [x,y,w,h] 序列化同值 155/56/1530/114）；素材 92×11.3＝内置 shape char#104
	// bounds 1840×226 twips ÷20（tag 39 内 PlaceObject2 引用，同 swf 字节实测）
	static final EXP_BLUE_GRID:Rectangle = new Rectangle(7.75, 2.8, 76.5, 5.7);

	// 逐片断言：label 定位片与字段，浮点走 1e-5 容差（边条是 twips ÷20 的
	// 非二进制小数，字面量与实现侧运算路径不保证逐位相等）
	private function near(label:String, expected:Float, actual:Null<Float>):Void {
		Assert.notNull(actual, label);
		Assert.isTrue(Math.abs(expected - (actual:Float)) <= 1e-5, label + ": expected " + expected + " but it is " + actual);
	}

	// 表驱动：每行 [srcX, srcY, srcW, srcH, dstX, dstY, dstW, dstH]
	private function assertSlices(caseName:String, slices:Array<{src:Rectangle, dst:Rectangle}>, expected:Array<Array<Float>>):Void {
		Assert.notNull(slices, caseName);
		Assert.equals(expected.length, slices.length, caseName + " 切片数");
		for (i in 0...expected.length) {
			var e = expected[i];
			var label = caseName + " slice[" + i + "]";
			near(label + ".src.x", e[0], slices[i].src.x);
			near(label + ".src.y", e[1], slices[i].src.y);
			near(label + ".src.width", e[2], slices[i].src.width);
			near(label + ".src.height", e[3], slices[i].src.height);
			near(label + ".dst.x", e[4], slices[i].dst.x);
			near(label + ".dst.y", e[5], slices[i].dst.y);
			near(label + ".dst.width", e[6], slices[i].dst.width);
			near(label + ".dst.height", e[7], slices[i].dst.height);
		}
	}

	// issue #107 验收探针场景：PanelSkin 272×194 → 320×240。
	// 边条 l=4.75 r=272-4.75-261.35=5.9 t=22.1 b=194-22.1-166.9=5.0；
	// 中心片 dst 320-4.75-5.9=309.35 宽、240-22.1-5=212.9 高；
	// 右列 dst.x=320-5.9=314.1，下行 dst.y=240-5=235（公式见类头）
	function testPanelSkinSlicesTo320x240ProbeScenario() {
		var s = Scale9Skin.slices(272, 194, PANEL_SKIN_GRID, 320, 240);
		assertSlices("PanelSkin→320×240", s, [
			[0, 0, 4.75, 22.1, 0, 0, 4.75, 22.1], // 左上角：不缩放
			[4.75, 0, 261.35, 22.1, 4.75, 0, 309.35, 22.1], // 上边：只横向缩
			[266.1, 0, 5.9, 22.1, 314.1, 0, 5.9, 22.1], // 右上角
			[0, 22.1, 4.75, 166.9, 0, 22.1, 4.75, 212.9], // 左边：只纵向缩
			[4.75, 22.1, 261.35, 166.9, 4.75, 22.1, 309.35, 212.9], // 中心：双向缩
			[266.1, 22.1, 5.9, 166.9, 314.1, 22.1, 5.9, 212.9], // 右边
			[0, 189, 4.75, 5.0, 0, 235, 4.75, 5.0], // 左下角
			[4.75, 189, 261.35, 5.0, 4.75, 235, 309.35, 5.0], // 下边
			[266.1, 189, 5.9, 5.0, 314.1, 235, 5.9, 5.0] // 右下角
		]);
		// 中心片 src 就是 grid 矩形本身（分区语义锚点）
		near("center.src==grid.x", PANEL_SKIN_GRID.x, s[4].src.x);
		near("center.src==grid.width", PANEL_SKIN_GRID.width, s[4].src.width);
	}

	// 引导结束窗实尺寸（WelcomeTaskWindow.as:33-34 / TaskOverWindow.as:24-25）：
	// PanelSkin 272×194 → 360×240。横向同上但中心 dst 360-10.65=349.35、
	// 右列 dst.x=360-5.9=354.1，纵向同 320×240 例
	function testPanelSkinSlicesTo360x240GuideTaskWindow() {
		var s = Scale9Skin.slices(272, 194, PANEL_SKIN_GRID, 360, 240);
		assertSlices("PanelSkin→360×240", s, [
			[0, 0, 4.75, 22.1, 0, 0, 4.75, 22.1],
			[4.75, 0, 261.35, 22.1, 4.75, 0, 349.35, 22.1],
			[266.1, 0, 5.9, 22.1, 354.1, 0, 5.9, 22.1],
			[0, 22.1, 4.75, 166.9, 0, 22.1, 4.75, 212.9],
			[4.75, 22.1, 261.35, 166.9, 4.75, 22.1, 349.35, 212.9],
			[266.1, 22.1, 5.9, 166.9, 354.1, 22.1, 5.9, 212.9],
			[0, 189, 4.75, 5.0, 0, 235, 4.75, 5.0],
			[4.75, 189, 261.35, 5.0, 4.75, 235, 349.35, 5.0],
			[266.1, 189, 5.9, 5.0, 354.1, 235, 5.9, 5.0]
		]);
	}

	// 纯数学覆盖：ButtonSkin（Button 的默认皮肤，legacy Button.as:36 →
	// ButtonDefaultSkin.skin＝ButtonSkin；素材 46×19＝char#671 920×380 twips）
	// 在 120×25 目标下的分区。120×25 借自 TaskOverWindow.as:50-51 确认按钮
	// 实尺寸——但该按钮 :49 已把 defaultSkin 覆盖为 ButtonOrange，按钮上实际
	// 渲染的是下一个用例锁定的真实配对；反编译树里被拉伸的 new Button() 都
	// 显式设了 defaultSkin，ButtonSkin 无被拉伸的真实调用点，本用例只把
	// 另一 grid（四条边条宽互异）的切片数学钉死。
	// l=3.1 r=46-3.1-39.9=3.0 t=3.0 b=19-3-12.75=3.25；
	// 中心 dst 120-6.1=113.9 宽、25-6.25=18.75 高；右列 dst.x=117、下行 dst.y=21.75
	function testButtonSkinSlicesTo120x25() {
		var s = Scale9Skin.slices(46, 19, BUTTON_SKIN_GRID, 120, 25);
		assertSlices("ButtonSkin→120×25", s, [
			[0, 0, 3.1, 3.0, 0, 0, 3.1, 3.0], // 左上角
			[3.1, 0, 39.9, 3.0, 3.1, 0, 113.9, 3.0], // 上边
			[43.0, 0, 3.0, 3.0, 117.0, 0, 3.0, 3.0], // 右上角
			[0, 3.0, 3.1, 12.75, 0, 3.0, 3.1, 18.75], // 左边
			[3.1, 3.0, 39.9, 12.75, 3.1, 3.0, 113.9, 18.75], // 中心
			[43.0, 3.0, 3.0, 12.75, 117.0, 3.0, 3.0, 18.75], // 右边
			[0, 15.75, 3.1, 3.25, 0, 21.75, 3.1, 3.25], // 左下角
			[3.1, 15.75, 39.9, 3.25, 3.1, 21.75, 113.9, 3.25], // 下边
			[43.0, 15.75, 3.0, 3.25, 117.0, 21.75, 3.0, 3.25] // 右下角
		]);
	}

	// TaskOverWindow 确认按钮的真实渲染配对（issue #107 上报空白窗里实际被
	// 拉伸的皮肤）：TaskOverWindow.as:48-51 new Button() → :49
	// defaultSkin=ButtonOrange、:50-51 width=120/height=25。
	// ButtonOrange 素材 42×21（char#579）→ 120×25。
	// l=4.25 r=42-4.25-33=4.75 t=5.5 b=21-5.5-9.25=6.25；
	// 中心 dst 120-9=111 宽、25-11.75=13.25 高；右列 dst.x=120-4.75=115.25、
	// 下行 dst.y=25-6.25=18.75（纵向三行与 64×25 例逐片相同，仅横轴目标不同）
	function testButtonOrangeSlicesTo120x25TaskOverConfirmButton() {
		var s = Scale9Skin.slices(42, 21, BUTTON_ORANGE_GRID, 120, 25);
		assertSlices("ButtonOrange→120×25", s, [
			[0, 0, 4.25, 5.5, 0, 0, 4.25, 5.5], // 左上角
			[4.25, 0, 33.0, 5.5, 4.25, 0, 111.0, 5.5], // 上边
			[37.25, 0, 4.75, 5.5, 115.25, 0, 4.75, 5.5], // 右上角
			[0, 5.5, 4.25, 9.25, 0, 5.5, 4.25, 13.25], // 左边
			[4.25, 5.5, 33.0, 9.25, 4.25, 5.5, 111.0, 13.25], // 中心
			[37.25, 5.5, 4.75, 9.25, 115.25, 5.5, 4.75, 13.25], // 右边
			[0, 14.75, 4.25, 6.25, 0, 18.75, 4.25, 6.25], // 左下角
			[4.25, 14.75, 33.0, 6.25, 4.25, 18.75, 111.0, 6.25], // 下边
			[37.25, 14.75, 4.75, 6.25, 115.25, 18.75, 4.75, 6.25] // 右下角
		]);
	}

	// issue #107 探针例（原文「ButtonOrange 素材 42×21 被拉到 64×25」；按钮
	// 实尺寸出处 WelcomeTaskWindow.as:173-174 同为 64×25）：
	// l=4.25 r=42-4.25-33=4.75 t=5.5 b=21-5.5-9.25=6.25；
	// 中心 dst 64-9=55 宽、25-11.75=13.25 高；右列 dst.x=64-4.75=59.25、下行 dst.y=18.75
	function testButtonOrangeSlicesTo64x25() {
		var s = Scale9Skin.slices(42, 21, BUTTON_ORANGE_GRID, 64, 25);
		assertSlices("ButtonOrange→64×25", s, [
			[0, 0, 4.25, 5.5, 0, 0, 4.25, 5.5], // 左上角
			[4.25, 0, 33.0, 5.5, 4.25, 0, 55.0, 5.5], // 上边
			[37.25, 0, 4.75, 5.5, 59.25, 0, 4.75, 5.5], // 右上角
			[0, 5.5, 4.25, 9.25, 0, 5.5, 4.25, 13.25], // 左边
			[4.25, 5.5, 33.0, 9.25, 4.25, 5.5, 55.0, 13.25], // 中心
			[37.25, 5.5, 4.75, 9.25, 59.25, 5.5, 4.75, 13.25], // 右边
			[0, 14.75, 4.25, 6.25, 0, 18.75, 4.25, 6.25], // 左下角
			[4.25, 14.75, 33.0, 6.25, 4.25, 18.75, 55.0, 6.25], // 下边
			[37.25, 14.75, 4.75, 6.25, 59.25, 18.75, 4.75, 6.25] // 右下角
		]);
	}

	// 目标尺寸＝素材原始尺寸（attach 时 Panel/Button 还没写 _skin.width/height
	// 的初态）：9 片 dst==src，画面与原版素材逐像素一致（保真锚点，issue #107
	// 「修复不得改变现有行为」）。PanelSkin 272×194、ButtonBlue 42×21
	// （char#447 grid [160,110,500,200] twips ÷20）
	function testIdentityTargetKeepsAllNineSlicesUnchanged() {
		var panelSkin = Scale9Skin.slices(272, 194, PANEL_SKIN_GRID, 272, 194);
		Assert.notNull(panelSkin);
		Assert.equals(9, panelSkin.length);
		for (i in 0...9) {
			var slice = panelSkin[i];
			near("PanelSkin ident[" + i + "].dst.x", slice.src.x, slice.dst.x);
			near("PanelSkin ident[" + i + "].dst.y", slice.src.y, slice.dst.y);
			near("PanelSkin ident[" + i + "].dst.width", slice.src.width, slice.dst.width);
			near("PanelSkin ident[" + i + "].dst.height", slice.src.height, slice.dst.height);
		}

		var buttonBlue = Scale9Skin.slices(42, 21, BUTTON_BLUE_GRID, 42, 21);
		Assert.notNull(buttonBlue);
		Assert.equals(9, buttonBlue.length);
		for (i in 0...9) {
			var slice = buttonBlue[i];
			near("ButtonBlue ident[" + i + "].dst.x", slice.src.x, slice.dst.x);
			near("ButtonBlue ident[" + i + "].dst.y", slice.src.y, slice.dst.y);
			near("ButtonBlue ident[" + i + "].dst.width", slice.src.width, slice.dst.width);
			near("ButtonBlue ident[" + i + "].dst.height", slice.src.height, slice.dst.height);
		}
	}

	// 单轴用例（推导）：目标高取窗高 240（WelcomeTaskWindow.as:34）、宽保持
	// 素材原始 272——未动的横轴上所有片 dst==src，纵轴同 320×240 例的行
	//（中心 dst 高 212.9、下行 dst.y=235）
	function testWidthUnchangedLeavesAllColumnPositionsUnmoved() {
		var s = Scale9Skin.slices(272, 194, PANEL_SKIN_GRID, 272, 240);
		assertSlices("PanelSkin→272×240", s, [
			[0, 0, 4.75, 22.1, 0, 0, 4.75, 22.1],
			[4.75, 0, 261.35, 22.1, 4.75, 0, 261.35, 22.1],
			[266.1, 0, 5.9, 22.1, 266.1, 0, 5.9, 22.1],
			[0, 22.1, 4.75, 166.9, 0, 22.1, 4.75, 212.9],
			[4.75, 22.1, 261.35, 166.9, 4.75, 22.1, 261.35, 212.9],
			[266.1, 22.1, 5.9, 166.9, 266.1, 22.1, 5.9, 212.9],
			[0, 189, 4.75, 5.0, 0, 235, 4.75, 5.0],
			[4.75, 189, 261.35, 5.0, 4.75, 235, 261.35, 5.0],
			[266.1, 189, 5.9, 5.0, 266.1, 235, 5.9, 5.0]
		]);
	}

	// 天然对照：无 DefineScalingGrid 的符号（PanelCloseButton char#649，素材
	// 16×16＝char#648 bounds 320×320 twips ÷20，issue #107 probe 实测 kids=1
	// 正常）必须不产出切片——grid=null 返回 null，调用方不补偿、既有行为不变
	//（issue #107 约束）
	function testWithoutGridReturnsNullForNonScale9Symbols() {
		Assert.isNull(Scale9Skin.slices(16, 16, null, 320, 240));
	}

	// changed for #107 review round 2：压缩分支表驱动覆盖（review-impl 驳回点
	// 2——压缩是分区数学的一半而扩张态钉了 7 个用例、压缩态一个都没有）。
	// 以下 4 例期望值全部按 toScale9Position 的 center<0 压缩公式手算（openfl
	// 9.5.2 src/openfl/display/_internal/CanvasGraphics.hx:527-561：
	// 压缩因子 = target/(start+end)、边条同比例缩、中心归零、结束区起点 =
	// start×因子），与 slices() 头注声明的语义同式。
	//
	// 公共输入：ExpBlue 素材 92×11.3、grid (7.75,2.8,76.5,5.7)（出处见常量
	// 头注）→ 边条 l=7.75 r=92-7.75-76.5=7.75 t=2.8 b=11.3-2.8-5.7=2.8；
	// srcXs=[0,7.75,84.25] srcWs=[7.75,76.5,7.75]
	// srcYs=[0,2.8,8.5] srcHs=[2.8,5.7,2.8]（压缩不动 src 矩形，只重排 dst）

	// 真实游戏触发路径 X 压缩：ExpBar.drawPercentage 写
	// `bar.width = 119 × percent%`（legacy/decompiled/main3_v_221/scripts/
	// module/uitools/widgets/profile/ExpBar.as:168/:172）——percent=5 → 5.95
	// 像素，低于边条和 15.5 必走压缩态（bar 是 Utils.getMaterial("ExpBlue")
	// 反射构造，src/module/uitools/widgets/profile/ExpBar.hx:78）。目标 6×12
	// 取 issue #107 review 点名的探针验收场景（Scale9RenderProbe.hx:101 同例）。
	// 手算：cw=6/15.5=12/31 → 两条边条 7.75×(12/31)=3.0、中心宽归零、
	// 右列起点 6-7.75×(12/31)=3.0；纵向不压缩（12 > t+b=5.6）：中心高
	// 12-5.6=6.4、下行 dst.y=12-2.8=9.2
	function testExpBlueCompressesXAtLowPercentage() {
		var s = Scale9Skin.slices(92, 11.3, EXP_BLUE_GRID, 6, 12);
		assertSlices("ExpBlue→6×12", s, [
			[0, 0, 7.75, 2.8, 0, 0, 3.0, 2.8], // 左上角：压缩后 3.0 宽
			[7.75, 0, 76.5, 2.8, 3.0, 0, 0.0, 2.8], // 上边中心片：宽归零
			[84.25, 0, 7.75, 2.8, 3.0, 0, 3.0, 2.8], // 右上角：起点=左条终点
			[0, 2.8, 7.75, 5.7, 0, 2.8, 3.0, 6.4], // 左边：纵向不压缩照扩张式
			[7.75, 2.8, 76.5, 5.7, 3.0, 2.8, 0.0, 6.4], // 中心：横归零纵向缩
			[84.25, 2.8, 7.75, 5.7, 3.0, 2.8, 3.0, 6.4], // 右边
			[0, 8.5, 7.75, 2.8, 0, 9.2, 3.0, 2.8], // 左下角
			[7.75, 8.5, 76.5, 2.8, 3.0, 9.2, 0.0, 2.8], // 下边
			[84.25, 8.5, 7.75, 2.8, 3.0, 9.2, 3.0, 2.8] // 右下角
		]);
	}

	// 双轴同压（纯数学覆盖——压缩判式 <targetW<l+r>/<targetH<t+b> 双独立，
	// 同开时两轴因子互不影响；真实游戏的纵向写不存压缩场景，本例钉公式
	// 交叉点，issue #107 write-tests 授权「分区坐标计算表驱动钉死」）。
	// 目标 6×3：cw=12/31 同上；ch=3/5.6=15/28 → 两条横边条 2.8×(15/28)=1.5、
	// 中心高归零、下行起点 3-2.8×(15/28)=1.5
	function testExpBlueCompressesBothAxesAtTinyTarget() {
		var s = Scale9Skin.slices(92, 11.3, EXP_BLUE_GRID, 6, 3);
		assertSlices("ExpBlue→6×3", s, [
			[0, 0, 7.75, 2.8, 0, 0, 3.0, 1.5], // 左上角：双轴压缩
			[7.75, 0, 76.5, 2.8, 3.0, 0, 0.0, 1.5], // 上边
			[84.25, 0, 7.75, 2.8, 3.0, 0, 3.0, 1.5], // 右上角
			[0, 2.8, 7.75, 5.7, 0, 1.5, 3.0, 0.0], // 左边：纵归零
			[7.75, 2.8, 76.5, 5.7, 3.0, 1.5, 0.0, 0.0], // 中心：双归零
			[84.25, 2.8, 7.75, 5.7, 3.0, 1.5, 3.0, 0.0], // 右边
			[0, 8.5, 7.75, 2.8, 0, 1.5, 3.0, 1.5], // 左下角
			[7.75, 8.5, 76.5, 2.8, 3.0, 1.5, 0.0, 1.5], // 下边
			[84.25, 8.5, 7.75, 2.8, 3.0, 1.5, 3.0, 1.5] // 右下角
		]);
	}

	// Y 单轴压缩（纯数学覆盖，同上）：横向目标 30 正常扩张（Scale9RenderProbe
	// .hx:102 的 ExpBlue 30×12 探针对照例借宽），纵向压到 3（< t+b=5.6）。
	// 横向：中心宽 30-15.5=14.5、右列 dst.x=30-7.75=22.25；纵向同 6×3 例
	function testExpBlueCompressesYOnlyWhenWidthExpands() {
		var s = Scale9Skin.slices(92, 11.3, EXP_BLUE_GRID, 30, 3);
		assertSlices("ExpBlue→30×3", s, [
			[0, 0, 7.75, 2.8, 0, 0, 7.75, 1.5], // 左上角：横不压缩纵压缩
			[7.75, 0, 76.5, 2.8, 7.75, 0, 14.5, 1.5], // 上边：横向正常拉伸
			[84.25, 0, 7.75, 2.8, 22.25, 0, 7.75, 1.5], // 右上角
			[0, 2.8, 7.75, 5.7, 0, 1.5, 7.75, 0.0], // 左边：纵归零
			[7.75, 2.8, 76.5, 5.7, 7.75, 1.5, 14.5, 0.0], // 中心
			[84.25, 2.8, 7.75, 5.7, 22.25, 1.5, 7.75, 0.0], // 右边
			[0, 8.5, 7.75, 2.8, 0, 1.5, 7.75, 1.5], // 左下角
			[7.75, 8.5, 76.5, 2.8, 7.75, 1.5, 14.5, 1.5], // 下边
			[84.25, 8.5, 7.75, 2.8, 22.25, 1.5, 7.75, 1.5] // 右下角
		]);
	}

	// 压缩判式边界（纯数学覆盖）：targetWidth == l+r=15.5 时判式是严格小于
	//（targetWidth < l+r 才压缩——slices 与 toScale9Position 的 center<0.0
	// 同为严格负值判式，center==0 不压缩只归零），边条不缩、中心宽恰归零。
	// 纵向取素材原高 11.3（不压缩，中心高 5.7=grid 高）
	function testExpBlueBoundaryAtExactStripSumDoesNotCompress() {
		var s = Scale9Skin.slices(92, 11.3, EXP_BLUE_GRID, 15.5, 11.3);
		assertSlices("ExpBlue→15.5×11.3", s, [
			[0, 0, 7.75, 2.8, 0, 0, 7.75, 2.8], // 左上角：边条全宽不缩
			[7.75, 0, 76.5, 2.8, 7.75, 0, 0.0, 2.8], // 上边中心片：宽归零
			[84.25, 0, 7.75, 2.8, 7.75, 0, 7.75, 2.8], // 右上角：起点=左条终点
			[0, 2.8, 7.75, 5.7, 0, 2.8, 7.75, 5.7], // 左边：纵向同素材
			[7.75, 2.8, 76.5, 5.7, 7.75, 2.8, 0.0, 5.7], // 中心：横归零
			[84.25, 2.8, 7.75, 5.7, 7.75, 2.8, 7.75, 5.7], // 右边
			[0, 8.5, 7.75, 2.8, 0, 8.5, 7.75, 2.8], // 左下角
			[7.75, 8.5, 76.5, 2.8, 7.75, 8.5, 0.0, 2.8], // 下边
			[84.25, 8.5, 7.75, 2.8, 7.75, 8.5, 7.75, 2.8] // 右下角
		]);
	}
}
