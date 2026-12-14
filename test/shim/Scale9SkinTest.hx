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
 * issue #229（write-tests 阶段，对 stub 失败）补入 shim.Scale9Skin.layout
 * 的用例（切点/落位/缩放整数边界布局——stub 在 src/shim/Scale9Skin.hx，
 * 契约全文在该 stub 头注；原版无此补偿，需求出处 issue #229）：44 枚真实
 * grid/bounds 参数的出处见 FARMUI_GRIDS 头注，各用例注释另有分工。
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

	// ===== issue #229：layout() 的输入常量与全量参数底表 =====

	// 真机栅格倍率 k（issue #229 点名的探针值：PlayerBox.hx:44 的
	// windowW/SCENE_WIDTH≈2.285；html5/桌面 860 窗口为 1）。原版无此补偿，
	// 数值出处 issue #229
	static final K_DEVICE:Float = 2.285;

	// ItemBg char#525 grid [14.75,14.75→45.25,45.25]（twips [295,295,905,905]
	// ÷20）；内容 bounds [0,-0.5→61,60.5]（子件 shape bounds 1220×1210 twips
	// ÷20）——背包/仓库格子底板，y 原点 -0.5 非整数（issue #229 点名的
	// 十字缝素材；farmui_full_v_40.swf tag 78 + PlaceObject2 实测）
	static final ITEM_BG_GRID:Rectangle = new Rectangle(14.75, 14.75, 30.5, 30.5);

	// TabSelected char#546 grid [14.25,5→41.75,15]（twips [285,100,835,300] ÷20）；
	// 内容 bounds [0.5,0→55.5,20]（1100×400 twips ÷20）——页签选中态皮肤，
	// x 原点 0.5 非整数（issue #229 点名的页签边框歪素材）
	static final TAB_SELECTED_GRID:Rectangle = new Rectangle(14.25, 5.0, 27.5, 10.0);

	// WindowBg char#552 grid [14,27→486,296]（twips [280,540,9720,5920] ÷20，
	// 与 Scale9Skin.hx 类头引用的 data.json 值一致）；内容 bounds
	// [-1,-1→501.05,311.1]（-20×-20→10021×6222 twips ÷20）——弹窗底板，
	// 双轴原点 -1、宽 502.05 非整数（issue #229 点名的发糊素材）
	static final WINDOW_BG_GRID:Rectangle = new Rectangle(14.0, 27.0, 472.0, 269.0);

	// VScrollBarTrackSkin char#625 grid [0,0→15,148]、内容 bounds
	// [0,0→14.999969482421875,148.000015258789062]——grid 右/下缘越出内容
	// 边界（15 > 14.99997），负边条必须按 0 退化（farmui_full_v_40.swf
	// tag 78 + PlaceObject2 实测；两个 dyadic 尾数是 PlaceObject2 矩阵
	// 缩放的真值，非取整误差）
	static final VSCROLL_TRACK_GRID:Rectangle = new Rectangle(0.0, 0.0, 15.0, 148.0);
	static final VSCROLL_TRACK_W:Float = 14.999969482421875;
	static final VSCROLL_TRACK_H:Float = 148.000015258789062;

	/**
	 * farmui_full_v_40.swf 全部 44 枚带 DefineScalingGrid 的皮肤符号真实
	 * 参数（issue #229 要求的全量底表；原版无 layout() 补偿，参数本身是
	 * 原版 swf 的二进制事实）：
	 * - g＝[gx0,gy0,gx1,gy1] grid 切点（内容坐标系，px＝tag 78 RECT 的
	 *   twips ÷20，AnimateLibrary.hx:742-743 同一换算）；
	 * - b＝[bx0,by0,bx1,by1] 内容 bounds（符号内 PlaceObject2 引用的
	 *   shape/text 子件 bounds 经矩阵变换累加，px＝twips ÷20）。
	 * 采集：format 3.7.0 一次性 dump 工具直读
	 * legacy/deploy/QFarmFlash/source/core/module/ui/main/farmui_full_v_40.swf
	 * （2026-12-14，issue #229 调查产物；#180/#183 无 className——时间轴
	 * 摆放的匿名符号，com.qzone.qui.skins.* 略去包前缀）。5 枚与 issue #107
	 * 常量交叉一致（PanelSkin/ButtonSkin/ButtonOrange/ButtonBlue/ExpBlue）。
	 * sourceWidth/Height＝b 宽高、originX/Y＝b 左上——layout() 的其余入参。
	 */
	static final FARMUI_GRIDS:Array<{name:String, g:Array<Float>, b:Array<Float>}> = [
		{name: "ExpBlueBg", g: [8.75, 2.5, 110.25, 9.55], b: [-0.95, -0.95, 120.65, 13.0]},
		{name: "ExpBlue", g: [7.75, 2.8, 84.25, 8.5], b: [0.0, 0.0, 92.0, 11.3]},
		{name: "ExpYellow", g: [23.0, 2.8, 69.0, 8.5], b: [0.0, 0.0, 92.0, 11.3]},
		{name: "ExpYellowBg", g: [29.45, 2.5, 90.25, 9.55], b: [-0.95, -0.95, 120.65, 13.0]},
		{name: "PostWindowBG", g: [11.0, 39.0, 439.95, 333.95], b: [3.6, -100.0, 449.35, 339.2]},
		{name: "farmui_full_v_40#180", g: [12.75, 2.0, 107.5, 6.0], b: [0.0, 0.0, 120.0, 8.0]},
		{name: "farmui_full_v_40#183", g: [13.25, 2.0, 66.0, 6.0], b: [0.0, 0.0, 77.25, 8.0]},
		{name: "TipBg", g: [8.5, 7.0, 71.75, 42.25], b: [0.5, 0.0, 79.0, 49.5]},
		{name: "FriendBg", g: [12.0, 267.0, 166.95, 375.0], b: [-0.65, -0.65, 182.6, 390.65]},
		{name: "List_Highlight", g: [9.75, 6.65, 157.95, 21.35], b: [-0.65, -0.65, 170.65, 28.65]},
		{name: "ButtonGreen", g: [5.5, 5.15, 36.0, 17.45], b: [0.0, 0.0, 42.0, 21.0]},
		{name: "ButtonBlue", g: [8.0, 5.5, 33.0, 15.5], b: [0.0, 0.0, 42.0, 21.0]},
		{name: "ItemBorder", g: [15.25, 14.75, 45.75, 45.25], b: [0.0, -0.5, 61.0, 60.5]},
		{name: "ToolBarBg", g: [17.0, 10.1, 331.0, 44.0], b: [0.0, 0.0, 347.5, 55.5]},
		{name: "ItemBgRed", g: [14.75, 14.75, 45.25, 45.25], b: [0.0, -0.5, 61.0, 60.5]},
		{name: "ItemBg", g: [14.75, 14.75, 45.25, 45.25], b: [0.0, -0.5, 61.0, 60.5]},
		{name: "TabSelected", g: [14.25, 5.0, 41.75, 15.0], b: [0.5, 0.0, 55.5, 20.0]},
		{name: "TabDefault", g: [14.0, 4.75, 42.0, 15.25], b: [0.0, -0.5, 56.0, 20.5]},
		{name: "TabBg", g: [15.0, 5.5, 45.0, 19.85], b: [0.0, 0.0, 60.0, 22.0]},
		{name: "WindowBg", g: [14.0, 27.0, 486.0, 296.0], b: [-1.0, -1.0, 501.05, 311.1]},
		{name: "ButtonOrange", g: [4.25, 5.5, 37.25, 14.75], b: [0.0, 0.0, 42.0, 21.0]},
		{name: "ToolTipSkin", g: [3.35, 4.0, 77.0, 16.6], b: [0.0, 0.0, 80.0, 21.0]},
		{name: "TextInputSkin", g: [2.05, 2.0, 111.15, 17.95], b: [0.0, 0.0, 113.0, 19.0]},
		{name: "TextInputFocusSkin", g: [2.75, 2.9, 113.0, 18.9], b: [0.0, 0.0, 115.0, 21.0]},
		{name: "TabSkin", g: [3.25, 3.5, 48.75, 18.5], b: [0.0, 0.0, 52.0, 22.0]},
		{name: "TabSelectedSkin", g: [2.75, 3.0, 49.0, 20.25], b: [0.0, 0.0, 52.0, 22.0]},
		{name: "SliderTrackSkin", g: [0.05, 0.05, 79.95, 1.95], b: [0.0, 0.0, 80.0, 2.0]},
		{name: "SliderTrackHighlightSkin", g: [-0.05, 0.0, 49.95, 1.9], b: [0.0, 0.0, 50.0, 2.0]},
		{name: "VScrollBarTrackSkin", g: [0.0, 0.0, 15.0, 148.0], b: [0.0, 0.0, 14.999969482421875, 148.000015258789062]},
		{name: "VScrollBarThumb", g: [4.0, 4.0, 10.0, 61.0], b: [0.0, 0.0, 14.0, 65.0]},
		{name: "HScrollBarTrackSkin", g: [0.0, 1.0, 147.85, 14.0], b: [0.0, 0.000030517578125, 148.000015258789062, 15.0]},
		{name: "HScrollBarThumb", g: [4.0, 4.0, 61.0, 10.0], b: [0.0, 0.0, 65.0, 14.0]},
		{name: "ProgressBarTrackSkin", g: [1.0, 1.0, 149.0, 2.95], b: [0.0, 0.0, 150.0, 4.0]},
		{name: "ProgressBarSkin", g: [1.0, 1.05, 52.0, 2.9], b: [0.0, 0.0, 53.0, 4.0]},
		{name: "PanelSkin", g: [4.75, 22.1, 266.1, 189.0], b: [0.0, 0.0, 272.0, 194.0]},
		{name: "PanelControlBarSkin", g: [1.9, 0.05, 270.1, 16.1], b: [0.0, 0.0, 272.0, 18.0]},
		{name: "NumericStepperUpArrow", g: [0.05, 0.05, 15.9, 7.9], b: [0.0, 0.0, 18.0, 10.0]},
		{name: "NumericStepperDownArrow", g: [1.25, 1.3, 15.65, 8.4], b: [0.0, 1.0, 18.0, 11.0]},
		{name: "ListSkin", g: [1.4, 1.35, 151.75, 151.75], b: [0.0, 0.0, 153.0, 153.0]},
		{name: "ComboBoxSkin", g: [4.0, 4.0, 28.75, 18.5], b: [0.0, 0.0, 50.0, 22.0]},
		{name: "ComboBoxSelectedSkin", g: [4.0, 4.0, 28.75, 18.25], b: [0.0, 0.0, 50.0, 22.0]},
		{name: "ButtonGoldSkin", g: [5.0, 4.0, 60.65, 24.25], b: [0.0, 0.0, 66.0, 29.0]},
		{name: "ButtonSkin", g: [3.1, 3.0, 43.0, 15.75], b: [0.0, 0.0, 46.0, 19.0]},
		{name: "ButtonSelectedSkin", g: [4.5, 3.5, 42.5, 15.0], b: [0.0, 0.0, 46.0, 19.0]}
	];


	// 逐片断言：label 定位片与字段，浮点走 1e-5 容差（边条是 twips ÷20 的
	// 非二进制小数，字面量与实现侧运算路径不保证逐位相等）
	private function near(label:String, expected:Float, actual:Null<Float>):Void {
		Assert.notNull(actual, label);
		Assert.isTrue(Math.abs(expected - (actual:Float)) <= 1e-5, label + ": expected " + expected + " but it is " + actual);
	}

	// 表驱动：每行 [srcX, srcY, srcW, srcH, dstX, dstY, dstW, dstH, scaleX, scaleY]
	//（issue #229 的 layout() 全量断言；容差沿用 near 的 1e-5——期望值是
	// twips÷20 与 k 除法的非二进制小数，字面量保留 9 位十进制）
	private function assertLayout(caseName:String, li:Null<Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}>>,
			expected:Array<Array<Float>>):Void {
		Assert.notNull(li, caseName);
		if (li == null) return;
		Assert.equals(expected.length, li.length, caseName + " 切片数");
		for (i in 0...expected.length) {
			var e = expected[i];
			var label = caseName + "[" + i + "]";
			near(label + ".src.x", e[0], li[i].src.x);
			near(label + ".src.y", e[1], li[i].src.y);
			near(label + ".src.width", e[2], li[i].src.width);
			near(label + ".src.height", e[3], li[i].src.height);
			near(label + ".dst.x", e[4], li[i].dst.x);
			near(label + ".dst.y", e[5], li[i].dst.y);
			near(label + ".dst.width", e[6], li[i].dst.width);
			near(label + ".dst.height", e[7], li[i].dst.height);
			near(label + ".scaleX", e[8], li[i].scaleX);
			near(label + ".scaleY", e[9], li[i].scaleY);
		}
	}

	// issue #229 的三条硬不变量（k=1 与 k=2.285 都要成立，44 枚真实参数逐枚过）：
	// 相邻切片 dst 首尾相接（边对边重合，无缝无叠——缝隙 0.25~0.75px 正是 #229
	// 真机背包十字缝）；覆盖恰为 [origin, origin+target]；固定轴缩放恒 1.0
	//（未压缩时——1:1 落屏不重采样，#107 ButtonOrange 圆角教训不回归）。
	// 相接/覆盖用 1e-7 容差：两边界若同源（同一组整数切点导出）差值是浮点
	// 结合序噪声（~1e-13），比 0.25px 缺陷小 6 个数量级以上
	private function assertLayoutInvariants(caseName:String, li:Null<Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}>>,
			ox:Float, oy:Float, tw:Float, th:Float, k:Float):Void {
		Assert.notNull(li, caseName);
		if (li == null) return;
		Assert.equals(9, li.length, caseName + " 切片数");
		// 压缩与否从返回值自证（判定基准＝取整后的位图边条和，非自然边条和：
		// 位图边条可比自然边条多合计 ≤1/k，target 落进 [l+r, (span0+span2)/k)
		// 时未压缩分区会把中心片算成负宽——layout() 头注契约）
		var compressX = tw * k < li[0].src.width + li[2].src.width;
		var compressY = th * k < li[0].src.height + li[3].src.height;
		for (r in 0...3) {
			for (c in 0...3) {
				var s = li[r * 3 + c];
				var label = caseName + "[" + (r * 3 + c) + "]";
				// src 是整数栅格矩形（copyPixels 源矩形）；负边条按 0 退化
				Assert.isTrue(s.src.x == Math.floor(s.src.x), label + ".src.x 非整数");
				Assert.isTrue(s.src.y == Math.floor(s.src.y), label + ".src.y 非整数");
				Assert.isTrue(s.src.width == Math.floor(s.src.width), label + ".src.width 非整数");
				Assert.isTrue(s.src.height == Math.floor(s.src.height), label + ".src.height 非整数");
				Assert.isTrue(s.src.width >= 0, label + ".src.width 为负");
				Assert.isTrue(s.src.height >= 0, label + ".src.height 为负");
				// 落位永不为负（压缩判式保证中心片非负）
				Assert.isTrue(s.dst.width >= -1e-7, label + ".dst.width 为负");
				Assert.isTrue(s.dst.height >= -1e-7, label + ".dst.height 为负");
				// 首尾相接（无缝无叠）
				if (c < 2) {
					var right = li[r * 3 + c + 1];
					Assert.isTrue(Math.abs(s.dst.x + s.dst.width - right.dst.x) <= 1e-7, label + " 横向与右邻不首尾相接");
				}
				if (r < 2) {
					var below = li[(r + 1) * 3 + c];
					Assert.isTrue(Math.abs(s.dst.y + s.dst.height - below.dst.y) <= 1e-7, label + " 纵向与下邻不首尾相接");
				}
				// 缩放契约：退化片（src 跨度 0）恒 0.0；固定片（未压缩轴的
				// col0/2 x、row0/2 y）恒 1.0——恒等断言不带容差，任何偏离都会
				// 让 shrink-then-composite 重采样；其余 = k·dst/src
				if (s.src.width == 0) {
					Assert.equals(0.0, s.scaleX, label + ".scaleX 退化片应恒 0");
				} else if (c == 1 || compressX) {
					near(label + ".scaleX", k * s.dst.width / s.src.width, s.scaleX);
				} else {
					Assert.equals(1.0, s.scaleX, label + ".scaleX 固定轴应恒 1");
				}
				if (s.src.height == 0) {
					Assert.equals(0.0, s.scaleY, label + ".scaleY 退化片应恒 0");
				} else if (r == 1 || compressY) {
					near(label + ".scaleY", k * s.dst.height / s.src.height, s.scaleY);
				} else {
					Assert.equals(1.0, s.scaleY, label + ".scaleY 固定轴应恒 1");
				}
			}
			// 覆盖恰为 [origin, origin+target]：每行占满横向目标、每列占满纵向目标
			Assert.isTrue(Math.abs(li[r * 3].dst.x - ox) <= 1e-7, caseName + " 行" + r + " 左缘 != origin");
			Assert.isTrue(Math.abs(li[r * 3 + 2].dst.x + li[r * 3 + 2].dst.width - (ox + tw)) <= 1e-7,
				caseName + " 行" + r + " 右缘 != origin+target");
		}
		for (c in 0...3) {
			Assert.isTrue(Math.abs(li[c].dst.y - oy) <= 1e-7, caseName + " 列" + c + " 上缘 != origin");
			Assert.isTrue(Math.abs(li[6 + c].dst.y + li[6 + c].dst.height - (oy + th)) <= 1e-7,
				caseName + " 列" + c + " 下缘 != origin+target");
		}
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

	// ===== issue #229：layout()（切点/落位/缩放的整数边界布局）=====

	// 无 DefineScalingGrid 的符号不产出布局（layout 与 slices 同判：grid=null
	// 返回 null，无九宫格符号不补偿、既有行为不变——#107 对照约束延伸）
	function testLayoutWithoutGridReturnsNullForNonScale9Symbols() {
		Assert.isNull(Scale9Skin.layout(16, 16, null, 320, 240, 0, 0, 1.0));
	}

	// issue #229 的全量验收：44 枚真实 grid/bounds 参数（FARMUI_GRIDS，含
	// ItemBg/TabSelected/WindowBg 的非整数值）× {k=1, k=2.285} × {恒等目标,
	// 1.5×拉伸目标} 逐枚断言三条硬不变量：相邻切片 dst 首尾相接；覆盖恰为
	// [b.x, b.x+target]；固定轴缩放恒 1（未压缩时）。1.5×拉伸目标保证两轴
	// 都不进压缩分支（压缩只在 target·k < 取整边条和时触发），恒等目标对
	// VScrollBarTrackSkin 等 0 边条符号也天然不压缩（0 边条和恒 ≤ target·k）。
	// 另断言 src 不随 target 变：切片位图按符号缓存（Scale9Skin.hx:84
	// sliceCache），同一栅格供一切目标尺寸——缓存键不带 target 的契约依据。
	// 期望值出处：不变量本身是 issue #229 的验收条款；参数出处见
	// FARMUI_GRIDS 头注
	function testLayoutInvariantsHoldAcrossAllFarmUiGridsAtBothRasterScales() {
		for (e in FARMUI_GRIDS) {
			var sw = e.b[2] - e.b[0];
			var sh = e.b[3] - e.b[1];
			var grid = new Rectangle(e.g[0], e.g[1], e.g[2] - e.g[0], e.g[3] - e.g[1]);
			for (k in [1.0, K_DEVICE]) {
				var ident = Scale9Skin.layout(sw, sh, grid, sw, sh, e.b[0], e.b[1], k);
				var stretch = Scale9Skin.layout(sw, sh, grid, sw * 1.5, sh * 1.5, e.b[0], e.b[1], k);
				assertLayoutInvariants(e.name + " k=" + k + " 恒等", ident, e.b[0], e.b[1], sw, sh, k);
				assertLayoutInvariants(e.name + " k=" + k + " 拉伸1.5×", stretch, e.b[0], e.b[1], sw * 1.5, sh * 1.5, k);
				if (ident == null || stretch == null) continue;
				for (i in 0...9) {
					Assert.equals(ident[i].src.x, stretch[i].src.x, e.name + "[" + i + "] src.x 随目标变化");
					Assert.equals(ident[i].src.y, stretch[i].src.y, e.name + "[" + i + "] src.y 随目标变化");
					Assert.equals(ident[i].src.width, stretch[i].src.width, e.name + "[" + i + "] src.width 随目标变化");
					Assert.equals(ident[i].src.height, stretch[i].src.height, e.name + "[" + i + "] src.height 随目标变化");
				}
			}
		}
	}

	// 背包/仓库格子十字缝（#229 现象①）的正解落位：ItemBg 素材 61×61、y 原点
	// -0.5 非整数、grid 切点 [14.75,45.25] 非整数。切点取整一次、切与铺共用：
	// x 切点 [0,15,45,61]（round(14.75)=15、round(45.25)=45）；y 原点 -0.5 →
	// 平移切点 [0,15.25,45.75,61] 加小数偏移 0.5 后取整 [1,16,46,62]。
	// 落位边界＝origin+span：x [0,15,45,61]、y [-0.5,14.5,44.5,60.5]——中心片
	// dst 右缘 45 恰接右列起点 45（main 现状：切点位图 30 宽按未取整 dst 以
	// scale 1.0 落到 [14.75,44.75]、右列起点 45.25——0.5 逻辑像素缝，#229
	// 根因 B 原文）。k=1 恒等目标下 dst 跨度 == src 跨度、9 片缩放全 1。
	// 期望值出处：issue #229（切点/落位公式）+ FARMUI_GRIDS 头注（参数）
	function testLayoutItemBgIdentityClosesBagCellCrossSeam() {
		var li = Scale9Skin.layout(61, 61, ITEM_BG_GRID, 61, 61, 0, -0.5, 1.0);
		assertLayout("ItemBg→61×61 k=1", li, [
			[0, 1, 15, 15, 0, -0.5, 15, 15, 1, 1], // 左上角
			[15, 1, 30, 15, 15, -0.5, 30, 15, 1, 1], // 上边
			[45, 1, 16, 15, 45, -0.5, 16, 15, 1, 1], // 右上角
			[0, 16, 15, 30, 0, 14.5, 15, 30, 1, 1], // 左边
			[15, 16, 30, 30, 15, 14.5, 30, 30, 1, 1], // 中心：右缘 45 恰接右列
			[45, 16, 16, 30, 45, 14.5, 16, 30, 1, 1], // 右边
			[0, 46, 15, 16, 0, 44.5, 15, 16, 1, 1], // 左下角
			[15, 46, 30, 16, 15, 44.5, 30, 16, 1, 1], // 下边
			[45, 46, 16, 16, 45, 44.5, 16, 16, 1, 1] // 右下角
		]);
	}

	// 同素材按真机倍率栅格化（#229 现象③发糊的正解侧：切点在 k 倍栅格空间
	// 取整——位图不再被舞台放大 2.285 倍变成低分辨率）。手算：x 切点
	// round(14.75·2.285)=34、round(45.25·2.285)=103、round(61·2.285)=139 →
	// spans [34,69,36]；y 平移 0.5 后 round(15.75·2.285)=36、round(46.25·
	// 2.285)=106、round(61.5·2.285)=141 → spans [35,70,35]。落位边界＝
	// origin+span/k：x [0,34/2.285,61-36/2.285,61]、y [-0.5,-0.5+35/2.285,
	// -0.5+61-35/2.285,60.5]。固定轴缩放仍恒 1（位图像素 1:1 落设备像素，
	// 落屏再除 k）；中心片拉伸因子 = (k·target−span0−span2)/span1：
	// x=(2.285·61−70)/69=1.005580、y=(2.285·61−70)/70=0.991214。
	// 期望值出处：issue #229（k=2.285 验收条款）+ 切点/落位公式同上
	function testLayoutItemBgIdentityAtDeviceRasterScale() {
		var li = Scale9Skin.layout(61, 61, ITEM_BG_GRID, 61, 61, 0, -0.5, K_DEVICE);
		assertLayout("ItemBg→61×61 k=2.285", li, [
			[0, 1, 34, 35, 0, -0.5, 14.879649891, 15.317286652, 1, 1], // 左上角
			[34, 1, 69, 35, 14.879649891, -0.5, 30.365426696, 15.317286652, 1.00557971, 1], // 上边
			[103, 1, 36, 35, 45.245076586, -0.5, 15.754923414, 15.317286652, 1, 1], // 右上角
			[0, 36, 34, 70, 0, 14.817286652, 14.879649891, 30.365426696, 1, 0.991214286], // 左边
			[34, 36, 69, 70, 14.879649891, 14.817286652, 30.365426696, 30.365426696, 1.00557971, 0.991214286], // 中心
			[103, 36, 36, 70, 45.245076586, 14.817286652, 15.754923414, 30.365426696, 1, 0.991214286], // 右边
			[0, 106, 34, 35, 0, 45.182713348, 14.879649891, 15.317286652, 1, 1], // 左下角
			[34, 106, 69, 35, 14.879649891, 45.182713348, 30.365426696, 15.317286652, 1.00557971, 1], // 下边
			[103, 106, 36, 35, 45.245076586, 45.182713348, 15.754923414, 15.317286652, 1, 1] // 右下角
		]);
	}

	// 页签边框歪（#229 现象②）：TabSelected x 原点 0.5 非整数、grid 切点
	// [14.25,41.75] 非整数。切点平移 0.5 取整：x [1,14,42,56]（spans
	// [13,28,14]）、y [0,5,15,20]（grid 纵向原为整数）；落位边界
	// [0.5,13.5,41.5,55.5]×[0,5,15,20]——与位图切点对齐。main 现状（落位
	// 用未取整 dst [0.5,14.25,41.75,55.5]）：左列位图右缘 0.5+13=13.5 与
	// 中心起点 14.25 间 0.75 缝、中心位图 28 宽按 scale 1.0 落到 [14.25,42.25]
	// 与右列起点 41.75 重叠 0.5——页签左右竖线全歪。
	// 期望值出处：issue #229 + FARMUI_GRIDS 头注
	function testLayoutTabSelectedIdentityKeepsTabBorderStraight() {
		var li = Scale9Skin.layout(55, 20, TAB_SELECTED_GRID, 55, 20, 0.5, 0, 1.0);
		assertLayout("TabSelected→55×20 k=1", li, [
			[1, 0, 13, 5, 0.5, 0, 13, 5, 1, 1], // 左上角
			[14, 0, 28, 5, 13.5, 0, 28, 5, 1, 1], // 上边
			[42, 0, 14, 5, 41.5, 0, 14, 5, 1, 1], // 右上角
			[1, 5, 13, 10, 0.5, 5, 13, 10, 1, 1], // 左边
			[14, 5, 28, 10, 13.5, 5, 28, 10, 1, 1], // 中心
			[42, 5, 14, 10, 41.5, 5, 14, 10, 1, 1], // 右边
			[1, 15, 13, 5, 0.5, 15, 13, 5, 1, 1], // 左下角
			[14, 15, 28, 5, 13.5, 15, 28, 5, 1, 1], // 下边
			[42, 15, 14, 5, 41.5, 15, 14, 5, 1, 1] // 右下角
		]);
	}

	// 弹窗底板 WindowBg（#229 现象③发糊素材，Scale9Skin.hx 类头同引
	// char#552）：双轴原点 -1、宽 502.05/高 312.1 非整数。切点 x
	// [0,15,487,502]（spans [15,472,15]）、y [0,28,297,312]（spans [28,269,15]，
	// round(312.1)=312）；落位 [(-1,14,486.05,501.05)×(-1,27,296.1,311.1)]。
	// 中心片 dst 472.05×269.1 对位图 472×269 → 缩放 1.000106/1.000372
	//（近 1 而非恰 1：取整把 0.05/0.1 碎像素计进中心片），角片恰 1——
	// main 的类头断言「全部皮肤符号 bounds 为整数」在此素材上不成立，本函数
	// 契约按非整数原点/尺寸成立（#229 根因 B）。
	// 期望值出处：issue #229 + FARMUI_GRIDS 头注
	function testLayoutWindowBgIdentityAtK1() {
		var li = Scale9Skin.layout(502.05, 312.1, WINDOW_BG_GRID, 502.05, 312.1, -1, -1, 1.0);
		assertLayout("WindowBg→502.05×312.1 k=1", li, [
			[0, 0, 15, 28, -1, -1, 15, 28, 1, 1], // 左上角
			[15, 0, 472, 28, 14, -1, 472.05, 28, 1.000105932, 1], // 上边
			[487, 0, 15, 28, 486.05, -1, 15, 28, 1, 1], // 右上角
			[0, 28, 15, 269, -1, 27, 15, 269.1, 1, 1.000371747], // 左边
			[15, 28, 472, 269, 14, 27, 472.05, 269.1, 1.000105932, 1.000371747], // 中心
			[487, 28, 15, 269, 486.05, 27, 15, 269.1, 1, 1.000371747], // 右边
			[0, 297, 15, 15, -1, 296.1, 15, 15, 1, 1], // 左下角
			[15, 297, 472, 15, 14, 296.1, 472.05, 15, 1.000105932, 1], // 下边
			[487, 297, 15, 15, 486.05, 296.1, 15, 15, 1, 1] // 右下角
		]);
	}

	// #107 已验收场景（TaskOverWindow 确认按钮 120×25，出处同
	// testButtonOrangeSlicesTo120x25TaskOverConfirmButton）在新函数下的正解：
	// k=1 切点 x [0,4,37,42]、y [0,6,15,21]（round(5.5)=6——eval 半值远离零）；
	// 落位 [0,4,115,120]×[0,6,19,25]；中心拉伸 111/33=3.363636、13/9=1.444444。
	// 固定轴恒等断言（Assert.equals 无容差）：角片/边片固定轴必须恰 1.0——
	// #107 探针实证 scale≠1 的 shrink-then-composite 把圆角透明像素重采样糊开
	//（main 的 relayout :424 以 d.width==srcW 判 1.0，在非整数素材上误判成
	// 拉伸，本函数不得回归）
	function testLayoutButtonOrange120x25KeepsFixedAxisExactlyOne() {
		var li = Scale9Skin.layout(42, 21, BUTTON_ORANGE_GRID, 120, 25, 0, 0, 1.0);
		assertLayout("ButtonOrange→120×25 k=1", li, [
			[0, 0, 4, 6, 0, 0, 4, 6, 1, 1], // 左上角
			[4, 0, 33, 6, 4, 0, 111, 6, 3.363636364, 1], // 上边：横拉纵恒 1
			[37, 0, 5, 6, 115, 0, 5, 6, 1, 1], // 右上角
			[0, 6, 4, 9, 0, 6, 4, 13, 1, 1.444444444], // 左边：横恒 1 纵拉
			[4, 6, 33, 9, 4, 6, 111, 13, 3.363636364, 1.444444444], // 中心：双向拉
			[37, 6, 5, 9, 115, 6, 5, 13, 1, 1.444444444], // 右边
			[0, 15, 4, 6, 0, 19, 4, 6, 1, 1], // 左下角
			[4, 15, 33, 6, 4, 19, 111, 6, 3.363636364, 1], // 下边
			[37, 15, 5, 6, 115, 19, 5, 6, 1, 1] // 右下角
		]);
		Assert.notNull(li);
		// 固定轴恰 1（无容差）：四角两轴、边片单轴
		Assert.equals(1.0, li[0].scaleX);
		Assert.equals(1.0, li[0].scaleY);
		Assert.equals(1.0, li[2].scaleX);
		Assert.equals(1.0, li[6].scaleY);
		Assert.equals(1.0, li[8].scaleX);
		Assert.equals(1.0, li[8].scaleY);
		Assert.equals(1.0, li[1].scaleY);
		Assert.equals(1.0, li[3].scaleX);
	}

	// 同场景真机倍率：切点在 k 倍栅格空间取整——x round(4.25·2.285)=10、
	// round(37.25·2.285)=85、round(42·2.285)=96 → spans [10,75,11]；y
	// round(5.5·2.285)=13、round(14.75·2.285)=34、round(21·2.285)=48 →
	// spans [13,21,14]。落位边界＝span/k：x [0,10/2.285,120-11/2.285,120]、
	// y [0,13/2.285,25-14/2.285,25]。中心拉伸 = (k·target−span0−span2)/
	// span1：x=(2.285·120−21)/75=253.2/75=3.376、y=(2.285·25−27)/21=
	// 30.125/21=1.434524。固定轴仍恰 1（落屏再除 k——位图 10~13 像素宽的
	// 边条 1:1 落满 4.38~5.69 逻辑像素 × 舞台 2.285 = 原位图像素数）。
	// 期望值出处：issue #229（k=2.285 验收条款）
	function testLayoutButtonOrange120x25AtDeviceRasterScale() {
		var li = Scale9Skin.layout(42, 21, BUTTON_ORANGE_GRID, 120, 25, 0, 0, K_DEVICE);
		assertLayout("ButtonOrange→120×25 k=2.285", li, [
			[0, 0, 10, 13, 0, 0, 4.376367615, 5.689277899, 1, 1], // 左上角
			[10, 0, 75, 13, 4.376367615, 0, 110.809628009, 5.689277899, 3.376, 1], // 上边
			[85, 0, 11, 13, 115.185995624, 0, 4.814004376, 5.689277899, 1, 1], // 右上角
			[0, 13, 10, 21, 0, 5.689277899, 4.376367615, 13.18380744, 1, 1.43452381], // 左边
			[10, 13, 75, 21, 4.376367615, 5.689277899, 110.809628009, 13.18380744, 3.376, 1.43452381], // 中心
			[85, 13, 11, 21, 115.185995624, 5.689277899, 4.814004376, 13.18380744, 1, 1.43452381], // 右边
			[0, 34, 10, 14, 0, 18.873085339, 4.376367615, 6.126914661, 1, 1], // 左下角
			[10, 34, 75, 14, 4.376367615, 18.873085339, 110.809628009, 6.126914661, 3.376, 1], // 下边
			[85, 34, 11, 14, 115.185995624, 18.873085339, 4.814004376, 6.126914661, 1, 1] // 右下角
		]);
		Assert.notNull(li);
		Assert.equals(1.0, li[0].scaleX);
		Assert.equals(1.0, li[0].scaleY);
		Assert.equals(1.0, li[8].scaleX);
		Assert.equals(1.0, li[8].scaleY);
		Assert.equals(1.0, li[1].scaleY);
		Assert.equals(1.0, li[3].scaleX);
	}

	// #107 验收探针场景（PanelSkin 272×194 → 320×240，出处同
	// testPanelSkinSlicesTo320x240ProbeScenario）在整数边界下的正解：k=1 切点
	// x [0,5,266,272]（round(4.75)=5）、y [0,22,189,194]；落位 [0,5,314,320]×
	// [0,22,235,240]——中心右缘 314 恰接右列起点 314；中心拉伸 309/261=
	// 1.183908、213/167=1.275449，角片恒 1
	function testLayoutPanelSkin320x240ProbeScenarioOnIntegerBounds() {
		var li = Scale9Skin.layout(272, 194, PANEL_SKIN_GRID, 320, 240, 0, 0, 1.0);
		assertLayout("PanelSkin→320×240 k=1", li, [
			[0, 0, 5, 22, 0, 0, 5, 22, 1, 1], // 左上角
			[5, 0, 261, 22, 5, 0, 309, 22, 1.183908046, 1], // 上边
			[266, 0, 6, 22, 314, 0, 6, 22, 1, 1], // 右上角
			[0, 22, 5, 167, 0, 22, 5, 213, 1, 1.275449102], // 左边
			[5, 22, 261, 167, 5, 22, 309, 213, 1.183908046, 1.275449102], // 中心
			[266, 22, 6, 167, 314, 22, 6, 213, 1, 1.275449102], // 右边
			[0, 189, 5, 5, 0, 235, 5, 5, 1, 1], // 左下角
			[5, 189, 261, 5, 5, 235, 309, 5, 1.183908046, 1], // 下边
			[266, 189, 6, 5, 314, 235, 6, 5, 1, 1] // 右下角
		]);
	}

	// ExpBar 低百分比态（真实触发路径出处同 testExpBlueCompressesXAtLow
	// Percentage：ExpBar.drawPercentage 写 119×percent% 小宽度）在整数边界下
	// 的压缩分支：k=1 切点 x [0,8,84,92]（round(7.75)=8）、y [0,3,9,11]
	//（round(2.8)=3、round(8.5)=9）。压缩判式按取整位图边条和：6·1 <
	// 8+8=16 → 压缩；落位沿 slices() 的压缩分区（自然 l+r=15.5、cw=6/15.5）：
	// 边条 7.75·6/15.5=3、中心归零、右列起点 6−3=3。压缩轴上「固定轴恒 1」
	// 不适用（边条同比例压是 scale9 语义本体，#229 验收条款的固定轴断言域是
	// 未压缩轴）：边片缩放 = k·dst/src = 3/8=0.375。y 不压缩（12 ≥ 3+2）：
	// 中心高 7 对位图 6 → 7/6=1.166667。相接（左 0+3=3=中心起点=右列起点）
	// 与覆盖 [0,6] 在压缩分支同样成立。
	// 期望值出处：issue #229（压缩判式/落位契约）+ EXP_BLUE_GRID 常量头注
	function testLayoutExpBlueCompressesXAtLowPercentage() {
		var li = Scale9Skin.layout(92, 11.3, EXP_BLUE_GRID, 6, 12, 0, 0, 1.0);
		assertLayout("ExpBlue→6×12 k=1", li, [
			[0, 0, 8, 3, 0, 0, 3, 3, 0.375, 1], // 左上角：压缩后 3 宽
			[8, 0, 76, 3, 3, 0, 0, 3, 0, 1], // 上边中心片：宽归零、缩放 0
			[84, 0, 8, 3, 3, 0, 3, 3, 0.375, 1], // 右上角
			[0, 3, 8, 6, 0, 3, 3, 7, 0.375, 1.166666667], // 左边：纵向不压缩
			[8, 3, 76, 6, 3, 3, 0, 7, 0, 1.166666667], // 中心：横归零纵向拉
			[84, 3, 8, 6, 3, 3, 3, 7, 0.375, 1.166666667], // 右边
			[0, 9, 8, 2, 0, 10, 3, 2, 0.375, 1], // 左下角
			[8, 9, 76, 2, 3, 10, 0, 2, 0, 1], // 下边
			[84, 9, 8, 2, 3, 10, 3, 2, 0.375, 1] // 右下角
		]);
	}

	// 同场景真机倍率（压缩分支 × k≠1）：切点 x round(7.75·2.285)=18、
	// round(84.25·2.285)=193、round(92·2.285)=210 → spans [18,175,17]；y
	// round(2.8·2.285)=6、round(8.5·2.285)=19、round(11.3·2.285)=26 →
	// spans [6,13,7]。压缩判式 6·2.285=13.71 < 18+17=35 → 仍压缩；压缩落位
	// 在内容坐标系、与 k 无关（[0,3,3] 同上）；边片缩放带 k：2.285·3/18=
	// 0.380833、2.285·3/17=0.403235（落屏再除 k——归一化契约在压缩轴同样
	// 成立）。y 不压缩（12·2.285=27.42 ≥ 13）：落位边界 [0,6/2.285,
	// 12-7/2.285,12]，中心高 6.310722 对位图 13 → (2.285·12−13)/13=
	// 14.42/13=1.109231。
	// 期望值出处：issue #229（k=2.285 验收条款 + 归一化缩放契约）
	function testLayoutExpBlueCompressesXAtDeviceRasterScale() {
		var li = Scale9Skin.layout(92, 11.3, EXP_BLUE_GRID, 6, 12, 0, 0, K_DEVICE);
		assertLayout("ExpBlue→6×12 k=2.285", li, [
			[0, 0, 18, 6, 0, 0, 3, 2.625820569, 0.380833333, 1], // 左上角
			[18, 0, 175, 6, 3, 0, 0, 2.625820569, 0, 1], // 上边中心片
			[193, 0, 17, 6, 3, 0, 3, 2.625820569, 0.403235294, 1], // 右上角
			[0, 6, 18, 13, 0, 2.625820569, 3, 6.310722101, 0.380833333, 1.109230769], // 左边
			[18, 6, 175, 13, 3, 2.625820569, 0, 6.310722101, 0, 1.109230769], // 中心
			[193, 6, 17, 13, 3, 2.625820569, 3, 6.310722101, 0.403235294, 1.109230769], // 右边
			[0, 19, 18, 7, 0, 8.93654267, 3, 3.06345733, 0.380833333, 1], // 左下角
			[18, 19, 175, 7, 3, 8.93654267, 0, 3.06345733, 0, 1], // 下边
			[193, 19, 17, 7, 3, 8.93654267, 3, 3.06345733, 0.403235294, 1] // 右下角
		]);
	}

	// 压缩判式的取整基准边界（判别器）：targetWidth=15.5 恰等于自然边条和
	// l+r——slices() 的严格小于判式不压缩（上方 #107 用例
	// testExpBlueBoundaryAtExactStripSumDoesNotCompress），但 layout 的判式基准
	// 是取整后的位图边条和 8+8=16 > 15.5 → 必须判压缩：未压缩分区会把中心
	// 宽算成 15.5−8−8=−0.5 为负（layout() 头注契约「target 落进
	// [l+r, (span0+span2)/k) 时中心片宽会算成负」的钉死用例）。压缩分区
	// cw=15.5/15.5=1：边条恰 7.75、中心归零、边片缩放 7.75/8=0.96875；
	// 相接（左条右缘 7.75=中心起点=右条起点）与覆盖 [0,15.5] 不变。
	// 期望值出处：issue #229（压缩判式契约）
	function testLayoutCompressionJudgedOnRoundedStripSumAtSliceBoundary() {
		var li = Scale9Skin.layout(92, 11.3, EXP_BLUE_GRID, 15.5, 11.3, 0, 0, 1.0);
		assertLayout("ExpBlue→15.5×11.3 k=1", li, [
			[0, 0, 8, 3, 0, 0, 7.75, 3, 0.96875, 1], // 左上角
			[8, 0, 76, 3, 7.75, 0, 0, 3, 0, 1], // 上边中心片：宽归零
			[84, 0, 8, 3, 7.75, 0, 7.75, 3, 0.96875, 1], // 右上角：起点=左条终点
			[0, 3, 8, 6, 0, 3, 7.75, 6.3, 0.96875, 1.05], // 左边
			[8, 3, 76, 6, 7.75, 3, 0, 6.3, 0, 1.05], // 中心
			[84, 3, 8, 6, 7.75, 3, 7.75, 6.3, 0.96875, 1.05], // 右边
			[0, 9, 8, 2, 0, 9.3, 7.75, 2, 0.96875, 1], // 左下角
			[8, 9, 76, 2, 7.75, 9.3, 0, 2, 0, 1], // 下边
			[84, 9, 8, 2, 7.75, 9.3, 7.75, 2, 0.96875, 1] // 右下角
		]);
	}

	// 负边条退化（VScrollBarTrackSkin char#625）：grid 右缘 15 越出内容宽
	// 14.99997（左/上边条也是 0）、下缘 148 贴内容高 148.00002——取整后
	// c=[0,0,15,15]/[0,0,148,148]，四条边条跨度全 0（负跨度按 max(0,·) 退化，
	// 不产生负宽位图）。中心片独占覆盖 [0,14.99997]×[0,148.00002]，缩放
	// 0.999998/1.000000；退化片缩放恒 0.0（空片不画，不做 0 除）。k=2.285：
	// 切点 round(15·2.285)=34 == round(14.99997·2.285)=34、round(148·2.285)
	// =338 == round(148.00002·2.285)=338，仍全退化；中心缩放带 k：
	// 2.285·14.99997/34=1.008086、2.285·148.00002/338=1.000533。
	// 期望值出处：FARMUI_GRIDS 头注（char#625 实测）+ issue #229（退化契约）
	function testLayoutDegenerateStripsClampToZeroAndNeverDivideByZero() {
		var ident = Scale9Skin.layout(VSCROLL_TRACK_W, VSCROLL_TRACK_H, VSCROLL_TRACK_GRID,
			VSCROLL_TRACK_W, VSCROLL_TRACK_H, 0, 0, 1.0);
		assertLayout("VScrollBarTrackSkin 恒等 k=1", ident, [
			[0, 0, 0, 0, 0, 0, 0, 0, 0, 0], // 左上角：双退化空片
			[0, 0, 15, 0, 0, 0, 14.999969482, 0, 0.999997965, 0], // 上边：高退化
			[15, 0, 0, 0, 14.999969482, 0, 0, 0, 0, 0], // 右上角
			[0, 0, 0, 148, 0, 0, 0, 148.000015259, 0, 1.000000103], // 左边：宽退化
			[0, 0, 15, 148, 0, 0, 14.999969482, 148.000015259, 0.999997965, 1.000000103], // 中心：独占全覆盖
			[15, 0, 0, 148, 14.999969482, 0, 0, 148.000015259, 0, 1.000000103], // 右边
			[0, 148, 0, 0, 0, 148.000015259, 0, 0, 0, 0], // 左下角
			[0, 148, 15, 0, 0, 148.000015259, 14.999969482, 0, 0.999997965, 0], // 下边
			[15, 148, 0, 0, 14.999969482, 148.000015259, 0, 0, 0, 0] // 右下角
		]);
		var device = Scale9Skin.layout(VSCROLL_TRACK_W, VSCROLL_TRACK_H, VSCROLL_TRACK_GRID,
			VSCROLL_TRACK_W, VSCROLL_TRACK_H, 0, 0, K_DEVICE);
		assertLayout("VScrollBarTrackSkin 恒等 k=2.285", device, [
			[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			[0, 0, 34, 0, 0, 0, 14.999969482, 0, 1.008086184, 0],
			[34, 0, 0, 0, 14.999969482, 0, 0, 0, 0, 0],
			[0, 0, 0, 338, 0, 0, 0, 148.000015259, 0, 1.000532648],
			[0, 0, 34, 338, 0, 0, 14.999969482, 148.000015259, 1.008086184, 1.000532648],
			[34, 0, 0, 338, 14.999969482, 0, 0, 148.000015259, 0, 1.000532648],
			[0, 338, 0, 0, 0, 148.000015259, 0, 0, 0, 0],
			[0, 338, 34, 0, 0, 148.000015259, 14.999969482, 0, 1.008086184, 0],
			[34, 338, 0, 0, 14.999969482, 148.000015259, 0, 0, 0, 0]
		]);
	}

	// 四边全退化的极型（SliderTrackSkin char#618，80×2 的 2px 高素材、grid
	// 边距 0.05px 取整后归 0）：仅中心片可见（恒等目标缩放 1×1、独占
	// [0,80]×[0,2]），其余 8 片全空——退化契约 + 覆盖不变量在空片堆里的
	// 钉死。期望值出处：FARMUI_GRIDS 头注 + issue #229
	function testLayoutAllEdgesDegenerateLeavesOnlyCenterVisible() {
		var li = Scale9Skin.layout(80, 2, new Rectangle(0.05, 0.05, 79.9, 1.9), 80, 2, 0, 0, 1.0);
		assertLayout("SliderTrackSkin→80×2 k=1", li, [
			[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			[0, 0, 80, 0, 0, 0, 80, 0, 1, 0],
			[80, 0, 0, 0, 80, 0, 0, 0, 0, 0],
			[0, 0, 0, 2, 0, 0, 0, 2, 0, 1],
			[0, 0, 80, 2, 0, 0, 80, 2, 1, 1], // 中心：唯一可见片
			[80, 0, 0, 2, 80, 0, 0, 2, 0, 1],
			[0, 2, 0, 0, 0, 2, 0, 0, 0, 0],
			[0, 2, 80, 0, 0, 2, 80, 0, 1, 0],
			[80, 2, 0, 0, 80, 2, 0, 0, 0, 0]
		]);
	}
}
