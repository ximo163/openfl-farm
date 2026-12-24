package shim;

import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * 被吸收 shape 子件的**摆放后** bounds（issue #323 write-tests 阶段，对 stub
 * 失败——stub 在 src/shim/Scale9Skin.hx:345 placedChildBounds，契约全文在该
 * stub 头注；原版无此补偿，需求出处 issue #323）。
 *
 * 为什么这归单测面：被测是纯几何——「吸收后残留内容 bounds × 摆放矩阵」的
 * 轴对齐包围盒，输入输出全是 openfl.geom 值对象，不碰显示树、不栅格化。
 * #229 已用 FARMUI_GRIDS 的 b 列（摆放后 bounds）直接喂 layout() 断言三条
 * 硬不变量（test/shim/Scale9SkinTest.hx:551-570），本文件不重复那张面——
 * 钉的是 **b 值的来历**（raw 子件 bounds 经摆放矩阵变换）与 issue #323 的
 * 验收点「九片 src 都在栅格化位图内」（#229 的不变量不查位图包含）。渲染
 * 面（滑块形状、到不到底的肉眼可见）按 issue 走 CI web-smoke/场景对拍
 * （Scale9SkinTest 头注同分工）。
 *
 * 根因（issue #323，细节见 stub 头注）：swf 3.4.0 的 AnimateTimeline 对带
 * scale9Grid 的符号把 shape 子件 graphics copyFrom 进剪辑本体后 removeChild
 * （haxelib swf 3.4.0 src/swf/exporters/animate/AnimateTimeline.hx:269-287，
 * 只吸收 Shape 子件），**摆放矩阵随子件一起丢**——compensateSelf 量到的
 * getBounds(mc)（src/shim/Scale9Skin.hx:399-401）于是是未变换的子件 bounds，
 * VScrollBarThumb 按 65×14 而非 14×65 参与九宫格补偿（宽 65 越窗＝「歪」；
 * grid 底缘 61 超内容高 14 → 底行负跨度钳 0 ＝「到不了底」）。
 *
 * 输入值出处（分工到各用例注释）：
 * - raw bounds / 摆放矩阵 / grid：legacy/decompiled/farmui_full_v_40/
 *   swf.xml（legacy/deploy/QFarmFlash/source/core/module/ui/main/
 *   farmui_full_v_40.swf 的 FFDec dump；#229 全量底表同源）；
 * - raw bounds → 运行时 Matrix 的映射：haxelib swf 3.4.0 src/swf/data/
 *   SWFMatrix.hx:29-33 get_matrix `new Matrix(scaleX, rotateSkew0,
 *   rotateSkew1, scaleY, translateX, translateY)`＝Matrix(a=scaleX,
 *   b=rotateSkew0, c=rotateSkew1, d=scaleY)；translate 的 twips→px：
 *   AnimateLibraryExporter.hx:1430 serializeMatrix ×20 存、装库
 *   __parseMatrix ÷20 还原（坐标系说明 Scale9Skin.hx:90-92）；
 * - 期望值交叉锚点：test/shim/Scale9SkinTest.hx 的 FARMUI_GRIDS b 列
 *   （#229 起该表就用摆放后 bounds 喂 layout()，四枚滚动条符号的 b 逐字段
 *   与本文件期望一致——放置参数「按错误尺寸取」的审计结论：b 列本来就是
 *   摆放后真值，无需随本修复改动，见 issue #323 要求的 PR 说明）。
 *
 * census（issue #323 要求的全库清点 +「其他库须补扫」，2026-12-23）：全部
 * 11 个带 DefineScalingGrid 的库共 94 枚 scale9 符号，被吸收 shape 子件
 * 非恒等摆放共 6 枚——farmui_full_v_40 的 char#625/629/632（旋转/缩放类）
 * + Fertilizer_v_7 的 char#82/83（纯平移 2 px，translate-only 类，用例见下）
 * + arborDayLv2PanelView_v_0 的 char#38（缩放+平移类，用例见下）。例外两
 * 枚不属本修复面：arborDayLv2 char#51 首子件是 DefineSprite（不经吸收
 * 分支，补偿又在 MovieClip 子件护栏就跳过，src/shim/Scale9Skin.hx:389-392）；
 * farmui_full char#151（PostWindowBG）的被吸收子件 char#146 恒等——其
 * sprite/text 子件不经吸收分支、同样护栏跳过。其余 86 枚恒等摆放，含
 * farmui_full char#634（HScrollBarThumb，629 的天然对照）。
 */
class Scale9SkinPlacedBoundsTest extends utest.Test {
	// char#628 DefineShape2Tag shapeBounds Xmin=0 Ymin=0 Xmax=1300 Ymax=280
	// twips ÷20＝65×14 px（legacy/decompiled/farmui_full_v_40/swf.xml）——
	// 65×14 横条素材，被竖滑块 629（旋转摆放）与横滑块 634（恒等）共同引用
	static final THUMB_RAW:Rectangle = new Rectangle(0, 0, 65, 14);

	// char#127 DefineShape3Tag shapeBounds Xmin=0 Ymin=0 Xmax=980 Ymax=820
	// twips ÷20＝49×41 px（同上）——两条 track 皮肤共同引用的圆角横条素材
	static final TRACK_RAW:Rectangle = new Rectangle(0, 0, 49, 41);

	// char#146 DefineShape4Tag shapeBounds Xmin=1371 Ymin=-2000 Xmax=7764
	// Ymax=1499 twips ÷20＝(68.55,-100) 319.65×174.95 px（同上）——
	// PostWindowBG char#151 的被吸收子件（depth 2 首位 PlaceObject2）
	static final POST_CHILD_RAW:Rectangle = new Rectangle(68.55, -100, 319.65, 174.95);

	// char#629（VScrollBarThumb）PlaceObject2 characterId="628" depth="3"
	// matrix rotateSkew0="1.0" rotateSkew1="-1.0" scaleX="0.0" scaleY="0.0"
	// translateX="280" translateY="0"（swf.xml 同上）→ 运行时 Matrix
	// (0,1,-1,0,14,0)：映射出处见类头（rotateSkew0→b、rotateSkew1→c、
	// translate 280 twips ÷20＝14 px）
	static final THUMB_MATRIX:Matrix = new Matrix(0, 1, -1, 0, 14, 0);

	// char#625（VScrollBarTrackSkin）PlaceObject2 characterId="127" matrix
	// scaleX="0.30612183" scaleY="3.6097565" translate 0（FFDec 8 位截断打印；
	// 二进制真值 0.306121826171875＝10031/32768、3.6097564697265625＝
	// 236569/65536——49×真值＝FARMUI_GRIDS b 列的 dyadic 尾数，非取整误差）
	static final VTRACK_MATRIX:Matrix = new Matrix(0.306121826171875, 0, 0, 3.6097564697265625, 0, 0);

	// char#632（HScrollBarTrackSkin）PlaceObject2 characterId="127" matrix
	// rotateSkew0="-0.30612183" rotateSkew1="3.6097565" scaleX="0.0"
	// scaleY="0.0" translateX="0" translateY="300"（300 twips ÷20＝15 px）
	static final HTRACK_MATRIX:Matrix = new Matrix(0, -0.306121826171875, 3.6097564697265625, 0, 0, 15);

	// char#629 DefineScalingGridTag splitter Xmin=80 Ymin=80 Xmax=200
	// Ymax=1220 twips ÷20＝x 4→10、y 4→61（grid 按摆放后的 14×65 竖条定义；
	// FARMUI_GRIDS VScrollBarThumb g 行同值，Scale9SkinTest.hx:155）
	static final THUMB_GRID:Rectangle = new Rectangle(4, 4, 6, 57);

	// char#634 DefineScalingGridTag splitter Xmin=80 Ymin=80 Xmax=1220
	// Ymax=200 twips ÷20＝x 4→61、y 4→10（FARMUI_GRIDS HScrollBarThumb
	// g 行同值，Scale9SkinTest.hx:157）
	static final HTHUMB_GRID:Rectangle = new Rectangle(4, 4, 57, 6);

	// char#625 DefineScalingGridTag splitter Xmin=0 Ymin=0 Xmax=300 Ymax=2960
	// twips ÷20＝x 0→15、y 0→148（FARMUI_GRIDS VScrollBarTrackSkin g 行
	// 同值，Scale9SkinTest.hx:154；右/下缘越出内容边界的负边条素材）
	static final VTRACK_GRID:Rectangle = new Rectangle(0, 0, 15, 148);

	// char#632 DefineScalingGridTag splitter Xmin=0 Ymin=20 Xmax=2957
	// Ymax=280 twips ÷20＝x 0→147.85、y 1→14（FARMUI_GRIDS
	// HScrollBarTrackSkin g 行同值，Scale9SkinTest.hx:156）
	static final HTRACK_GRID:Rectangle = new Rectangle(0, 1, 147.85, 13);

	// ===== 补扫（issue #323「其他库须补扫」的发现，非 farmui 库） =====

	// 补扫一：Fertilizer_v_7 的两枚 scale9 符号是**纯平移**摆放——
	// legacy/decompiled/Fertilizer_v_7/swf.xml：char#83
	//（FertilizerVeryFastTin，symbolclass/symbols.csv:19）PlaceObject2
	// characterId="32" depth="1" matrix translateX="0" translateY="40"
	//（twips ÷20＝2 px，无 scale/rotate）；child char#32 DefineShapeTag
	// shapeBounds Xmin=0 Ymin=0 Xmax=854 Ymax=1000 twips ÷20＝42.7×50 px。
	// char#82（FertilizerFastTin）为同构孪生（child#39 同 bounds 同平移、
	// char#81 同位，几何逐值相同），不另立行
	static final FERT_TIN_RAW:Rectangle = new Rectangle(0, 0, 42.7, 50);

	// 40 twips ÷20＝2 px，恒等缩放＋纯平移（矩阵类空档：629 旋转、625 缩放、
	// 632 旋转+缩放之外唯一没覆盖的形态）
	static final FERT_TIN_MATRIX:Matrix = new Matrix(1, 0, 0, 1, 0, 2);

	// char#83 的第二个 Shape 子件 char#81（depth="2"）**不被吸收**
	//（AnimateTimeline.hx:277-284 只吸收 instance[0]）、其平移
	// translateX="320" ÷20＝16 px 从未丢——shapeBounds 640×360 twips
	// ÷20＝32×18 px，getBounds(mc) 自然并入完整测量（多子件符号与
	// farmui 单子件族的形态差异正在此）
	static final FERT_TIN_ICON_PLACED:Rectangle = new Rectangle(16, 0, 32, 18);

	// char#83 DefineScalingGridTag splitter Xmin=250 Ymin=260 Xmax=750
	// Ymax=780 twips ÷20＝x 12.5→37.5、y 13→39
	static final FERT_TIN_GRID:Rectangle = new Rectangle(12.5, 13, 25, 26);

	// 补扫二：arborDayLv2PanelView_v_0 char#38（匿名符号，时间轴摆放，
	// farmui #180/#183 同款形态）PlaceObject2 characterId="37" matrix
	// scaleX="0.2899933" scaleY="1.5" translateX="-310"（swf.xml 同上）。
	// scaleX 二进制真值＝16.16 定点 19005/65536＝0.2899932861328125——
	// FFDec 只打印 8 位小数，k/65536 里唯一候选（k±1＝0.289978027/
	// 0.290008545，第 5 位小数位就岔开）；推导法与 farmui 625 的 scaleX
	// 同式，后者已由 FARMUI_GRIDS b 列独立锚点验证（49×0.306121826171875
	// ＝14.999969482421875 逐位吻合，Scale9SkinTest.hx:154）。translateX
	// -310 twips ÷20＝-15.5 px；child char#37 DefineShape3Tag shapeBounds
	// 2000×2000 twips ÷20＝100×100 px（单子件）
	static final ARBOR_PANEL_RAW:Rectangle = new Rectangle(0, 0, 100, 100);
	static final ARBOR_PANEL_MATRIX:Matrix = new Matrix(0.2899932861328125, 0, 0, 1.5, -15.5, 0);

	// char#38 DefineScalingGridTag splitter Xmin=0 Ymin=0 Xmax=360
	// Ymax=2960 twips ÷20＝x 0→18、y 0→148。注意：grid 右缘 18 超出摆放
	// 后内容右缘 13.499 达 4.5 px（资产自带的糙 grid，非 625 那种 3e-5 亚像素
	// 越界）——修复后中列 src 仍越出位图（见 testArborDayPanelScaledBounds
	// 注释），本枚不进「九片全含」的 containment 面
	static final ARBOR_PANEL_GRID:Rectangle = new Rectangle(0, 0, 18, 148);

	// issue #323 验收主用例：char#629 真参数（类头根因链的用户可见面）。
	// 65×14 横条 × 90° 旋转摆放矩阵的摆放后 bounds 必须是 14×65 竖条——
	// 矩阵没丢时 getBounds(mc) 本该量到的值，FARMUI_GRIDS VScrollBarThumb
	// b 列同值（Scale9SkinTest.hx:155）。缺陷态对照：吸收丢矩阵后补偿量到
	// 65×14——宽 65 横向越窗（「歪」）、grid 底缘 61 超内容高 14（「到不了底」）
	function testVScrollBarThumbPlacedBoundsArePortraitBar() {
		var placed = Scale9Skin.placedChildBounds(THUMB_RAW, THUMB_MATRIX);
		assertBoundsNear("VScrollBarThumb placed", new Rectangle(0, 0, 14, 65), placed);
		// 验收措辞逐字：补偿后自然尺寸 14×65（compensateSelf 拿它当
		// natW/natH 切九宫格、驱动反缩放宿主，src/shim/Scale9Skin.hx:400-401）
		near("补偿后自然宽 natW", 14, placed == null ? null : placed.width);
		near("补偿后自然高 natH", 65, placed == null ? null : placed.height);
	}

	// char#625（VScrollBarTrackSkin）：49×41 圆角横条 × 纯缩放矩阵的摆放后
	// bounds＝(0,0,14.999969482421875,148.000015258789062)——FARMUI_GRIDS
	// VScrollBarTrackSkin b 列同值（Scale9SkinTest.hx:154；两个 dyadic 尾数
	// 即 #229 注释「grid 右缘 15 > 内容宽 14.99997」负边条素材的内容真值）
	function testVScrollBarTrackSkinPlacedBoundsAreScaled() {
		var placed = Scale9Skin.placedChildBounds(TRACK_RAW, VTRACK_MATRIX);
		assertBoundsNear("VScrollBarTrackSkin placed", new Rectangle(0, 0, 14.999969482421875, 148.000015258789062), placed);
	}

	// char#632（HScrollBarTrackSkin）：同一 49×41 子件 × 旋转+缩放+平移
	//（90° 转横 + 缩放至 148×15 + translateY 15）的摆放后 bounds＝
	// (0, 0.000030517578125, 148.000015258789062, 14.999969482421875)——
	// FARMUI_GRIDS HScrollBarTrackSkin b 列同值（Scale9SkinTest.hx:156）
	function testHScrollBarTrackSkinPlacedBoundsAreRotatedScaled() {
		var placed = Scale9Skin.placedChildBounds(TRACK_RAW, HTRACK_MATRIX);
		assertBoundsNear("HScrollBarTrackSkin placed", new Rectangle(0, 0.000030517578125, 148.000015258789062, 14.999969482421875), placed);
	}

	// char#634（HScrollBarThumb）＝629 的恒等对照：同一个子件 char#628
	//（65×14），PlaceObject2 matrix hasScale="false" hasRotate="false"
	// translate 0——恒等摆放 → 摆放后 bounds 与 raw 同值 (0,0,65,14)
	//（FARMUI_GRIDS HScrollBarThumb b 列同值，Scale9SkinTest.hx:157）。
	// 横滑块今天渲染正常、竖滑块坏，唯一差别就是这条摆放矩阵——issue #323
	//「恒等符号走原路径逐字节不变」（#107/#229 不回归）的天然锚点
	function testHScrollBarThumbIdentityPlacementKeepsRawBounds() {
		var placed = Scale9Skin.placedChildBounds(THUMB_RAW, new Matrix());
		assertBoundsNear("HScrollBarThumb placed", THUMB_RAW, placed);
	}

	// char#151（PostWindowBG）census 行的核对面：被吸收子件 char#146 恒等
	// 摆放 → 摆放后 bounds 与 raw 同值 (68.55,-100,319.65,174.95)（负 y 原点
	// 的非零原点输入）。151 的另两个子件（sprite char#148/text char#150）
	// 不经吸收分支（只吸收 Shape，AnimateTimeline.hx:277-284）、补偿又在
	// MovieClip 子件护栏就跳过（src/shim/Scale9Skin.hx:389-392）——本枚
	// 不需要 #323 的修复（issue census 行「151 | 仅平移 | 核对实际用途」的
	// 结论；FARMUI_GRIDS PostWindowBG b 列 [3.6,-100,449.35,339.2] 是含
	// sprite/text 子件的全剪辑并集，非本函数的输入语义）
	function testPostWindowBgAbsorbedChildIdentityNeedsNoFix() {
		var placed = Scale9Skin.placedChildBounds(POST_CHILD_RAW, new Matrix());
		assertBoundsNear("PostWindowBG#146 placed", POST_CHILD_RAW, placed);
	}

	// matrix==null（取不到摆放矩阵——数据缺失/兜底路径）→ 与 raw 同值：
	// 与恒等矩阵同一语义面（stub 头注契约），恒等族的原路径行为不变
	function testNullMatrixKeepsRawBounds() {
		var placed = Scale9Skin.placedChildBounds(THUMB_RAW, null);
		assertBoundsNear("null matrix placed", THUMB_RAW, placed);
	}

	// issue #323 验收点「全部九片 src rect 在位图内」＋ 滑块下端帽非退化：
	// 摆放后 bounds 喂 layout()（恒等目标——rasterizeSlices 的取值形态，
	// src 不随 target 变，src/shim/Scale9Skin.hx:503 注释），k=1（html5/
	// 桌面 860 窗口）与 k=2.285（真机栅格倍率，Scale9SkinTest.hx:79-82
	// K_DEVICE 出处）下九片 src 都必须在栅格化位图内（helper 内按
	// rasterizeSlices 的位图尺寸公式判）。k=1 的九行期望值＝layout() 整数
	// 切点手算：cx=[0,4,10,14]、cy=[0,4,61,65]（span 4/6/4、4/57/4），恒等
	// 目标下 dst 边界同一组切点 → src==dst、缩放全 1
	function testVScrollBarThumbSlicesStayInsideRasterizedBitmap() {
		var li = assertSlicesInsideRaster("VScrollBarThumb", THUMB_RAW, THUMB_MATRIX, THUMB_GRID, 1.0);
		assertLayout("VScrollBarThumb k=1", li, [
			[0, 0, 4, 4, 0, 0, 4, 4, 1, 1],
			[4, 0, 6, 4, 4, 0, 6, 4, 1, 1],
			[10, 0, 4, 4, 10, 0, 4, 4, 1, 1],
			[0, 4, 4, 57, 0, 4, 4, 57, 1, 1],
			[4, 4, 6, 57, 4, 4, 6, 57, 1, 1],
			[10, 4, 4, 57, 10, 4, 4, 57, 1, 1],
			[0, 61, 4, 4, 0, 61, 4, 4, 1, 1],
			[4, 61, 6, 4, 4, 61, 6, 4, 1, 1],
			[10, 61, 4, 4, 10, 61, 4, 4, 1, 1]
		]);
		// 底行 y=61..65 高 4 非退化——「看起来到不了底」的直接修复面：缺陷态
		// 按 65×14 量取时 cy=[0,4,61,14]，61>14 负跨度钳 0、下端帽整行不画
		if (li != null) {
			Assert.isTrue(li[6].src.height > 0, "底行 src 非退化：滑块下端帽可见（逻辑到底＝视觉到底）");
			Assert.isTrue(li[7].src.height > 0, "下中片 src 非退化");
			Assert.isTrue(li[8].src.height > 0, "右下角 src 非退化");
		}
		assertSlicesInsideRaster("VScrollBarThumb", THUMB_RAW, THUMB_MATRIX, THUMB_GRID, 2.285);
	}

	// census 覆盖：非恒等三枚的另两枚（629 由上例详测）与恒等对照 634，
	// 两种栅格倍率下九片 src 都在各自栅格化位图内。缺陷态对照——按 raw
	//（49×41）量取时 grid 底/右缘越出内容边界，src 整片越出位图（类头根因）
	function testCensusSlicesStayInsideRasterizedBitmap() {
		for (k in [1.0, 2.285]) {
			assertSlicesInsideRaster("VScrollBarTrackSkin", TRACK_RAW, VTRACK_MATRIX, VTRACK_GRID, k);
			assertSlicesInsideRaster("HScrollBarTrackSkin", TRACK_RAW, HTRACK_MATRIX, HTRACK_GRID, k);
			assertSlicesInsideRaster("HScrollBarThumb", THUMB_RAW, new Matrix(), HTHUMB_GRID, k);
		}
	}

	// 补扫一（类头 census「Fertilizer_v_7 的 char#82/83 …用例见下」）：纯
	// 平移类——矩阵形态空档的补齐（629 旋转、625 缩放、632 旋转+缩放之外的
	// 第四类；参数出处见 FERT_TIN_RAW/MATRIX 常量注释）。缺陷态平移只丢
	// 2 px、肉眼难辨，但九宫格切点同样偏移——补偿链对它一样错，只是错得小。
	// 三步：
	// ① 被吸收首子件 char#32 的摆放后 bounds＝(0,2,42.7,50)（恒等缩放＋
	//    平移 2 px，无旋转——矩阵退化形态下 AABB 公式的覆盖）
	// ② 多子件组合（farmui 单子件族没有的形态）：第二子件 char#81 不被
	//    吸收（AnimateTimeline.hx:277-284 只吸收 instance[0]）、平移 16 px
	//    从未丢——运行时 getBounds(mc) 取并集 (0,0,48,52)，这才是
	//    compensateSelf 拿到的完整测量（natW/natH/origin 来源，
	//    src/shim/Scale9Skin.hx:399-401）
	// ③ 九片 containment 以并集为准：grid (12.5,13)→(37.5,39) 整落在并集
	//    内容内；k=1 切点 x[0,13,38,48] y[0,13,39,52]、位图 48×52（12.5/37.5
	//    的 .5 进位方向不影响包含判定——两个方向 max 边缘都是 48/52）；
	//    k=2.285 位图 110×119，src 右/下缘 round(109.68)=110/round(118.82)
	//    =119 恰触边界（round 与 ceil 同值，含等号判定成立）
	function testFertilizerTinTranslateOnlyPlacementWithSiblingUnion() {
		var placed = Scale9Skin.placedChildBounds(FERT_TIN_RAW, FERT_TIN_MATRIX);
		assertBoundsNear("FertilizerVeryFastTin#32 placed", new Rectangle(0, 2, 42.7, 50), placed);
		if (placed == null) return;
		// 全剪辑并集＝getBounds(mc) 语义（compensateSelf 的测量值）：吸收
		// 子件的摆放后 bounds ∪ 未吸收子件的天然 bounds
		var x0 = Math.min(placed.x, FERT_TIN_ICON_PLACED.x);
		var y0 = Math.min(placed.y, FERT_TIN_ICON_PLACED.y);
		var x1 = Math.max(placed.x + placed.width, FERT_TIN_ICON_PLACED.x + FERT_TIN_ICON_PLACED.width);
		var y1 = Math.max(placed.y + placed.height, FERT_TIN_ICON_PLACED.y + FERT_TIN_ICON_PLACED.height);
		var union = new Rectangle(x0, y0, x1 - x0, y1 - y0);
		assertBoundsNear("FertilizerVeryFastTin 全剪辑并集", new Rectangle(0, 0, 48, 52), union);
		for (k in [1.0, 2.285]) {
			assertSlicesInsideRasterOfBounds("FertilizerVeryFastTin", union, FERT_TIN_GRID, k);
		}
	}

	// 补扫二（类头 census「arborDayLv2PanelView_v_0 的 char#38 …用例见下」）：
	// 缩放+平移类。**bounds-only**：该符号 grid (0,0)→(18,148) 的右缘 18 超出
	// 摆放后内容右缘 13.499 达 4.5 px——资产自带的糙 grid（作者手画的
	// DefineScalingGrid 框画出了内容之外，Flash 播放器对越界 grid 钳制/退化，
	// 非 625 那种 3e-5 亚像素越界），中列 src 即使带着正确的摆放后 bounds 进
	// 栅格化也越出位图右缘——「九片全含」对本枚修复后仍不成立，不进
	// containment 面（进面＝修复后仍红，违反「新测试在实现后必须绿」的闸门
	// 语义）。本例只钉摆放后 bounds：100×100 × (0.2899932861328125,0,0,1.5,
	// -15.5,0) → (-15.5,0,28.99932861328125,150)——负 x 原点的缩放摆放，
	// 运行时它作为 origin 进 rasterizeSlices 的 px=floor(-15.5) 尺寸公式
	//（src/shim/Scale9Skin.hx:487），本例钉住喂进去的值本身
	function testArborDayPanelScaledBounds() {
		var placed = Scale9Skin.placedChildBounds(ARBOR_PANEL_RAW, ARBOR_PANEL_MATRIX);
		assertBoundsNear("arborDayLv2#38 placed", new Rectangle(-15.5, 0, 28.99932861328125, 150), placed);
	}

	// ---- 助手（Scale9SkinTest 同款形态，本文件私有） ----

	// 浮点走 1e-5 容差（非 dyadic 字面量 68.55/319.65/147.85 与实现侧
	// min/max 运算路径不保证逐位相等——Scale9SkinTest near 同款理由）
	private function near(label:String, expected:Float, actual:Null<Float>):Void {
		Assert.notNull(actual, label);
		Assert.isTrue(Math.abs(expected - (actual:Float)) <= 1e-5, label + ": expected " + expected + " but it is " + actual);
	}

	// 逐字段断言 bounds 同值
	private function assertBoundsNear(label:String, expected:Rectangle, actual:Null<Rectangle>):Void {
		Assert.notNull(actual, label);
		if (actual == null) return;
		near(label + ".x", expected.x, actual.x);
		near(label + ".y", expected.y, actual.y);
		near(label + ".width", expected.width, actual.width);
		near(label + ".height", expected.height, actual.height);
	}

	// 表驱动：每行 [srcX, srcY, srcW, srcH, dstX, dstY, dstW, dstH, scaleX,
	// scaleY]（Scale9SkinTest assertLayout 同款；容差 near 1e-5）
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

	// issue #323 验收点「九片 src 全在栅格化位图内」的组合判定（单子件
	// 形态）：placed bounds（补偿后的测量值——compensateSelf 拿它当 natW/
	// natH/origin，src/shim/Scale9Skin.hx:399-401、:466-467）经 seam
	// placedChildBounds 求出后交 bounds 直入变体判定。缺陷态的
	// VScrollBarThumb 按 65×14 量取时中行 src 高 57 越出 14 行位图、底行
	// 负跨度钳 0（「到不了底」），见类头根因
	private function assertSlicesInsideRaster(caseName:String, raw:Rectangle, matrix:Null<Matrix>, grid:Rectangle, k:Float)
			:Null<Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}>> {
		var placed = Scale9Skin.placedChildBounds(raw, matrix);
		Assert.notNull(placed, caseName + " placed");
		if (placed == null) return null;
		return assertSlicesInsideRasterOfBounds(caseName, placed, grid, k);
	}

	// bounds 直入变体：多子件符号（Fertilizer char#82/83）的运行时测量是
	// 「吸收子件摆放后 bounds ∪ 其余子件天然 bounds」的并集（getBounds(mc)
	// 语义，compensateSelf 消费的就是它）——containment 以并集为准，变体
	// 跳过 placedChildBounds、直接喂组合后的 bounds。bounds 喂 layout() 取
	// 恒等目标的 src 切点（rasterizeSlices 的取值形态，src 不随 target 变，
	// src/shim/Scale9Skin.hx:503-505），按 rasterizeSlices 的位图尺寸公式
	//（src/shim/Scale9Skin.hx:487-496：px/py＝floor(origin)、pw/ph＝
	// ceil(对边)−px/py、bw/bh＝ceil(pw/ph·k)）判包含。src 是
	// BitmapData.copyPixels 的源矩形（src/shim/Scale9Skin.hx:517），越出
	// 位图＝切片内容错位/空白（用户可见的「歪」）
	private function assertSlicesInsideRasterOfBounds(caseName:String, bounds:Rectangle, grid:Rectangle, k:Float)
			:Null<Array<{src:Rectangle, dst:Rectangle, scaleX:Float, scaleY:Float}>> {
		var li = Scale9Skin.layout(bounds.width, bounds.height, grid, bounds.width, bounds.height, bounds.x, bounds.y, k);
		Assert.notNull(li, caseName + " layout");
		if (li == null) return null;
		Assert.equals(9, li.length, caseName + " 切片数");
		var px = Math.floor(bounds.x);
		var py = Math.floor(bounds.y);
		var pw = Math.ceil(bounds.x + bounds.width) - px;
		var ph = Math.ceil(bounds.y + bounds.height) - py;
		var bw = Math.ceil(pw * k);
		var bh = Math.ceil(ph * k);
		for (i in 0...9) {
			var s = li[i].src;
			var label = caseName + "[" + i + "] k=" + k;
			Assert.isTrue(s.x >= 0 && s.y >= 0, label + " src 起点为负: " + s.toString());
			Assert.isTrue(s.x + s.width <= bw, label + " src.x+width=" + (s.x + s.width) + " 越出位图宽 " + bw);
			Assert.isTrue(s.y + s.height <= bh, label + " src.y+height=" + (s.y + s.height) + " 越出位图高 " + bh);
		}
		return li;
	}
}
