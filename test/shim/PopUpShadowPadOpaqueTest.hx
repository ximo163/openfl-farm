package shim;

import com.qzone.qui.managers.PopUpLayer;
import com.qzone.qui.skins.PanelSkin;
import com.qzone.qui.styles.Style;
import openfl.display.GraphicsSolidFill;
import openfl.display.Sprite;
import openfl.geom.Rectangle;
import shim.PopUpShadowPadRuntime;
import utest.Assert;

/**
 * 阴影垫「底板视觉不透明 + 只垫底板下面」契约（// issue #451——[真机
 * 弹窗阴影] 去掉右下硬黑边：底板改为视觉上不透明，垫层不再外露）。
 * write-tests 阶段对现行 PopUpShadowPadRuntime 即红——现行垫层 = 黑
 * 0.6 半透明、窗口原点 + shadowOffset(3,3) 偏移、窗口外接盒宽高、不
 * 甄别皮肤（PopUpShadowPadRuntime.syncPad 现行式），四条全是 issue 点名
 * 的病根；implement 落地后全绿。
 *
 * —— 三条新规则（issue「要做什么」节；平台胶水原版无此物，垫层机制
 * 本身是 #329 的 shim，需求出处一律 // issue #451）——
 *
 * 1. 垫层改成不透明的灰色 102,102,102（0x666666、不透明度 1）。效果
 *    等同把底板调成不透明（板色不变、不透出后面画面），但不改素材、
 *    不碰标题栏/边框/按钮。验收口径 = 底板合成色**与后面画面的颜色
 *    无关**：黑、白、绿三种背景算出的结果相同（issue 测试节原文）。
 * 2. 只垫在底板下面：大小与位置取底板皮肤（Panel._skin——Panel.setSkin
 *    addChildAt(_, 0) 的 WindowBg 实例，Panel.hx:157-158）相对父容器的
 *    实际范围，四边向内收（藏进 WindowBg 的圆角与边框内，不从圆角外
 *    露出），去掉 (3,3) 偏移。收幅取「能藏住的最小值」、依据由
 *    implement 写进类头（issue 原文）——本套只钉关系（四边都在皮肤
 *    范围内且不贴边、非退化），不钉具体收幅值（issue 未给数，测试
 *    自定即属自行设计）。
 * 3. 只对底板皮肤是 WindowBg 的窗口启用。其他皮肤（公告的
 *    PostWindowBG、下拉框等）不垫——垫层变成不透明后会从它们的透明
 *    区域露出灰块（issue 原文）。公告窗底板是否需要同样处理由
 *    implement 查 PostWindowBG 填充后决定并写明（issue 原文）——那是
 *    公告面的裁决与登记；垫层的启用条件就是本套钉死的这条。
 *
 * 必须保留面（issue 硬约束，契约在各自既有套件，本套不重复钉）：
 * 显隐跟随 #439（PopUpShadowPadVisibilityTest）/ alpha 跟随 #442
 * （PopUpShadowPadAlphaFollowTest）/ 只在 GPU 路启用（PopUpShadowPad
 * RuntimeTest 的软件路零干预用例）/ pruneOrphanPads 判据不动
 * （PopUpShadowPadLifecycleTest）。窗口自身的柔和阴影滤镜不摘——外圈
 * 柔和阴影由它负责（issue 要做什么 4），test_pad_fill_* 尾部留锚。
 *
 * —— 期望值手算（不用被测实现反推）——
 *
 * 底板合成色：板事实 0xF8FDFF(248,253,255) @ 234/255（PopUpShadowPad
 * .boardFill——farmui_full_v_40 char#552 子 shape #551 BEGIN_FILL(3, 1,
 * 16317951, 0.917647058823529) 同值，PopUpShadowPadTest 冻结锚）。垫层
 * 灰 102 不透明 ⇒ 板下垫色恒为 102：R 248·(234/255) + 102·(21/255)
 * = 235.98→236、G 253·0.917647 + 8.40 = 240.56→241、B 255·0.917647
 * + 8.40 = 242.40→242（overOpaque 的四舍五入口径）。
 * issue 行文引作「正好得到 236,241,244」——244 是 #329 取色表的 PC
 * 实测基准（PopUpShadowPadTest 同表同锚），平底灰 102 的算术值 B 至多
 * 242.40、到不了 244：目标 B−R = 8 大于源差 7，任何 alpha ≤ 1 的平底
 * 合成 R/B 差至多 7·alpha，写 244 ± 1 即对 mandated 算法永久红。板色锚
 * 钉计算值 236,241,242（与 #329 冻结面「有阴影垫底预测 236,241,242」
 * 同数），PC 基准 236,241,244 另按 #329 验收容差 ±5/通道对账——两锚
 * 都在，实现选色分叉即红。
 *
 * —— 测法（既有套件同款 eval 显示树，无渲染通道只读树形态）——
 *
 * 替身窗 = 裸 Sprite + WindowBg 皮肤 child 0（Panel.setSkin 真实形态）
 * + Style 同值阴影元组（PopUpLayer.hx:112 同款挂法），父级真 PopUpLayer
 * 直 new（不进 addPopUp 就无 stage 依赖——PopUpShadowPadRuntimeTest
 * .popUpLayer 同款）。皮肤内容画板事实值：eval 无库、WindowBg 实例零
 * 边界，画上去才有可测范围（真机上皮肤内容来自 swf 库、尺寸由
 * Panel.setSize 写 _skin.width/_height——Panel.hx:89-99）。
 * 垫层填充读回走 openfl 9.5.2 Graphics.readGraphicsData()——
 * graphicsData 命令记录面，非渲染像素（纯逻辑可测）；现行 beginFill
 * 画法首项即 GraphicsSolidFill（color/alpha 直读）。几何断言用
 * pad/skin 各自 getBounds(layer) 的层坐标实际范围——不假设实现把位置
 * 写在 pad.x 还是画进 graphics 原点。
 */
class PopUpShadowPadOpaqueTest {
	public function new() {}

	// —— 工具 ——

	static function makeLayer():PopUpLayer {
		return new PopUpLayer();
	}

	/** WindowBg 底板皮肤的替身弹窗：皮肤挂 child 0（Panel.setSkin 真实
	 *  形态，Panel.hx:157-158），内容画板事实值（PopUpShadowPad.boardFill
	 *  ——真 WindowBg 子 shape #551 同值）给 eval 可测边界；窗口带 Style
	 *  同值阴影元组（PopUpLayer.hx:112 的载体判据半边）。 */
	static function skinnedWindow(skinW:Float, skinH:Float):{win:Sprite, skin:WindowBg} {
		var win = new Sprite();
		var skin = new WindowBg();
		var board = PopUpShadowPad.boardFill();
		skin.graphics.beginFill(board.color, board.alpha);
		skin.graphics.drawRect(0, 0, skinW, skinH);
		skin.graphics.endFill();
		win.addChildAt(skin, 0);
		win.filters = cast Style.getShadowFilter();
		return {win: win, skin: skin};
	}

	/** 层里带垫层标记的 Sprite（countPads 同款判据）。 */
	static function padsOf(container:openfl.display.DisplayObjectContainer):Array<Sprite> {
		var out:Array<Sprite> = [];
		for (i in 0...container.numChildren) {
			var c = container.getChildAt(i);
			if (Std.isOfType(c, Sprite) && shim.ClipProps.has(c, PopUpShadowPadRuntime.PAD_FLAG)) {
				out.push(cast c);
			}
		}
		return out;
	}

	/** 垫层 graphics 的首个实心填充（beginFill 画法——现行同步即此形态，
	 *  readGraphicsData 首项）。 */
	static function padSolidFill(pad:Sprite):{color:Int, alpha:Float} {
		var items = pad.graphics.readGraphicsData();
		for (item in items) {
			if (Std.isOfType(item, GraphicsSolidFill)) {
				var f:GraphicsSolidFill = cast item;
				return {color: f.color, alpha: f.alpha};
			}
		}
		return null;
	}

	/** #451 几何契约：垫层四边都在底板皮肤范围内、严格内收（藏进圆角与
	 *  边框内）、非退化。收幅值归 implement 按圆角/边框定（issue「取能
	 *  藏住的最小值」），这里只钉关系。 */
	static function assertTucked(padRect:Rectangle, skinRect:Rectangle, when:String):Void {
		var eps = 1e-6;
		Assert.isTrue(padRect.x >= skinRect.x - eps && padRect.y >= skinRect.y - eps
			&& padRect.right <= skinRect.right + eps && padRect.bottom <= skinRect.bottom + eps,
			when + "：垫层四边都在底板皮肤范围内（issue 测试节）");
		Assert.isTrue(padRect.x > skinRect.x + eps && padRect.y > skinRect.y + eps
			&& padRect.right < skinRect.right - eps && padRect.bottom < skinRect.bottom - eps,
			when + "：四边严格内收——垫层不贴皮肤边缘，圆角/边框外不露（issue 要做什么 2）");
		Assert.isTrue(padRect.width > eps && padRect.height > eps,
			when + "：垫层非退化（板下垫色仍有载体）");
	}

	// —— 1. 垫层填充：不透明的 0x666666 ——

	// issue #451 要做什么 1：垫层改成不透明的灰色 102,102,102（0x666666、
	// 不透明度 1）——底板 0xF8FDFF 以 234/255 盖在灰 102 上合成浅灰板色，
	// 等效把底板调成不透明但不改素材。修前垫层是黑 + alpha 0.6
	// （syncPad 现行 beginFill(sp.color, sp.alpha)，sp = shadowParams 黑
	// 0.6），readGraphicsData 读回即 (0, 0.6)，本用例对其即红。
	public function test_pad_fill_is_opaque_window_gray() {
		var layer = makeLayer();
		var w = skinnedWindow(300, 200);
		w.win.x = 50;
		w.win.y = 30;
		layer.addChild(w.win);
		Assert.isTrue(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "前置：GPU 路首扫插入垫层");
		var pads = padsOf(layer);
		Assert.equals(1, pads.length, "前置：垫层在场");
		var fill = padSolidFill(pads[0]);
		Assert.notNull(fill, "前置：垫层实心填充可读（beginFill 画法）");
		// issue #451：灰 102,102,102 = 0x666666
		Assert.equals(0x666666, fill.color, "垫层颜色 = 0x666666（102,102,102）");
		// issue #451：不透明度 1——垫层不再半透明，后面的画面透不上来
		Assert.floatEquals(1.0, fill.alpha, 1e-9, "垫层不透明（alpha = 1）");
		// 必须保留（issue 要做什么 4）：窗口自身的柔和阴影滤镜不摘——
		// 外圈那圈柔和阴影由它负责，垫层只管板下垫色
		Assert.isTrue(PopUpShadowPadRuntime.isShadowedPopUpAtK(w.win, 1.0), "窗口自身的 Style 同值阴影滤镜仍在（载体判据不因换色而变）");
	}

	// issue #451 测试节：底板合成色与后面画面的颜色无关——黑、白、绿
	// 三种背景算出的结果相同。垫层不透明 ⇒ 板下垫色恒为垫层自身灰、
	// 背景不再透上来（修前垫层黑@0.6 半透明，三种背景各算各的，本用例
	// 对其即红）。合成链 = 显示列表层叠语义（PopUpShadowPad.overOpaque，
	// Porter-Duff over 四舍五入取整）：垫层先盖背景，底板再盖其上；底板
	// 取板事实 boardFill()（PopUpShadowPadTest 冻结锚）。
	public function test_board_composite_pinned_gray_independent_of_backdrop() {
		var layer = makeLayer();
		var w = skinnedWindow(300, 200);
		layer.addChild(w.win);
		Assert.isTrue(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "前置：垫层插入");
		var fill = padSolidFill(padsOf(layer)[0]);
		Assert.notNull(fill, "前置：垫层实心填充可读");
		// 垫层 RGB 从接线层的实际填充读回（不拿常量反推——选色分叉即红）
		var padRGB = {r: (fill.color >> 16) & 0xFF, g: (fill.color >> 8) & 0xFF, b: fill.color & 0xFF};
		var board = PopUpShadowPad.boardFill();
		var boardRGB = {r: board.color >> 16, g: (board.color >> 8) & 0xFF, b: board.color & 0xFF};
		var backdrops:Array<{r:Int, g:Int, b:Int, why:String}> = [
			{r: 0, g: 0, b: 0, why: "黑背景"},
			{r: 255, g: 255, b: 255, why: "白背景"},
			{r: 0, g: 255, b: 0, why: "绿背景"}
		];
		var first:{r:Int, g:Int, b:Int} = null;
		for (bg in backdrops) {
			// 垫层先盖背景（垫层 alpha = 其填充 alpha——不透明时背景归零）
			var under = PopUpShadowPad.overOpaque({r: bg.r, g: bg.g, b: bg.b}, padRGB, fill.alpha);
			// 底板再盖在垫层合成色上（板 alpha 234/255）
			var seen = PopUpShadowPad.overOpaque(under, boardRGB, board.alpha);
			if (first == null) {
				first = seen;
			}
			Assert.equals(first.r, seen.r, bg.why + "：板色 R 与其他背景相同（背景不再透上来）");
			Assert.equals(first.g, seen.g, bg.why + "：板色 G 与其他背景相同");
			Assert.equals(first.b, seen.b, bg.why + "：板色 B 与其他背景相同");
			// 手算期望（类头「期望值手算」节）：235.98→236 / 240.56→241 / 242.40→242
			Assert.equals(236, seen.r, bg.why + "：板色 R = 236");
			Assert.equals(241, seen.g, bg.why + "：板色 G = 241");
			Assert.equals(242, seen.b, bg.why + "：板色 B = 242");
		}
		// #329 验收锚：与 PC 实测基准 236,241,244 每通道 ≤5（PopUpShadowPadTest
		// 的 within5 同口径）——平底灰的近似必须留在原验收带内
		Assert.isTrue(Math.abs(first.r - 236) <= 5 && Math.abs(first.g - 241) <= 5 && Math.abs(first.b - 244) <= 5,
			"与 PC 基准 236,241,244 每通道 ≤5（#329 验收带不变）");
	}

	// —— 2. 只垫在底板下面：四边内收于底板皮肤范围 ——

	// issue #451 要做什么 2 / 测试节 2：大小与位置取底板皮肤相对父容器的
	// 实际范围、四边向内收、去掉 (3,3) 偏移。修前垫层 = 窗口原点 +
	// shadowOffset(3,3)、窗口外接盒宽高——右/下两边必出皮肤界（右下硬
	// 黑边的来源），本用例对其即红。皮肤范围前提断言钉 eval 场景（层
	//坐标 (50,30,300,200)），皮肤边界异常时用例自诊断而非误报实现。
	public function test_pad_rect_tucked_inside_skin_bounds() {
		var layer = makeLayer();
		var w = skinnedWindow(300, 200);
		w.win.x = 50;
		w.win.y = 30;
		layer.addChild(w.win);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pads = padsOf(layer);
		Assert.equals(1, pads.length, "前置：垫层在场");
		var sr = w.skin.getBounds(layer);
		Assert.floatEquals(50, sr.x, 1e-6, "前提：皮肤层坐标 x = 50（窗口原点）");
		Assert.floatEquals(30, sr.y, 1e-6, "前提：皮肤层坐标 y = 30");
		Assert.floatEquals(300, sr.width, 1e-6, "前提：皮肤宽 300");
		Assert.floatEquals(200, sr.height, 1e-6, "前提：皮肤高 200");
		assertTucked(pads[0].getBounds(layer), sr, "首扫落位");
	}

	// issue #451 测试节 2 后半：窗口移动、改变大小后垫层仍四边都在底板
	// 范围内。皮肤改尺寸走 Panel.setSize 的真实形态——setSize 写
	// _skin.width/_height（Panel.hx:89-99）＝对既有内容缩放，替身同构
	// 用 scale 不用重画。
	public function test_pad_stays_inside_after_window_move_and_skin_resize() {
		var layer = makeLayer();
		var w = skinnedWindow(300, 200);
		w.win.x = 50;
		w.win.y = 30;
		layer.addChild(w.win);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pads = padsOf(layer);
		Assert.equals(1, pads.length, "前置：垫层在场");
		// 窗口移动
		w.win.x = 80;
		w.win.y = 60;
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		assertTucked(pads[0].getBounds(layer), w.skin.getBounds(layer), "窗口移动后");
		// 皮肤缩放（setSize 同构）：300×200 → 150×120
		w.skin.scaleX = 0.5;
		w.skin.scaleY = 0.6;
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		assertTucked(pads[0].getBounds(layer), w.skin.getBounds(layer), "皮肤改尺寸后");
		// 移动/缩放全程垫层恰一枚（不叠不丢）
		Assert.equals(1, padsOf(layer).length, "全程垫层恰一枚");
	}

	// issue #451 要做什么 2 的公告形态 + 测试节 3：窗口有子件伸出原点
	// 上方或左侧时垫层位置不受影响。修前垫层取「窗口原点 + 窗口外接盒
	// 宽高」——花饰把外接盒撑大后垫层从窗口下面多伸出一截（issue 现象
	// 节：宽高算进去了、位置没有）。花饰形态出处：真公告窗皮肤
	// PostWindowBG 的边界 y 自 -100 起（Scale9SkinTest.hx:130 的 b 列
	// [3.6,-100,449.35,339.2]——花饰伸到原点上方是原版事实）。
	// 主断言＝同皮肤同窗位，有无花饰垫层矩形必须一致（位置与大小都不
	// 受伸出子件影响）。
	public function test_pad_ignores_children_overhanging_origin() {
		// 场景 A：干净窗
		var layerA = makeLayer();
		var clean = skinnedWindow(300, 200);
		clean.win.x = 50;
		clean.win.y = 30;
		layerA.addChild(clean.win);
		PopUpShadowPadRuntime.scanTree(layerA, true, 1.0);
		var padsA = padsOf(layerA);
		Assert.equals(1, padsA.length, "前置：干净窗垫层在场");

		// 场景 B：同尺寸窗 + 花饰伸到原点上方/左侧
		var layerB = makeLayer();
		var fancy = skinnedWindow(300, 200);
		fancy.win.x = 50;
		fancy.win.y = 30;
		var decor = new Sprite();
		decor.graphics.beginFill(0xFF0000, 1);
		decor.graphics.drawRect(-20, -10, 30, 30);
		decor.graphics.endFill();
		fancy.win.addChild(decor);
		layerB.addChild(fancy.win);
		// 前提：花饰确实把窗口外接盒撑出皮肤左/上（否则用例无所指）
		var winRect = fancy.win.getBounds(layerB);
		var skinRectB = fancy.skin.getBounds(layerB);
		Assert.isTrue(winRect.x < skinRectB.x && winRect.y < skinRectB.y,
			"前提：窗口外接盒被花饰撑出皮肤左/上（宽高算进去了）");
		PopUpShadowPadRuntime.scanTree(layerB, true, 1.0);
		var padsB = padsOf(layerB);
		Assert.equals(1, padsB.length, "前置：花饰窗垫层在场");
		assertTucked(padsB[0].getBounds(layerB), skinRectB, "花饰窗");

		// issue 测试节 3 主断言：位置/大小都和干净窗一致
		var pa = padsA[0].getBounds(layerA);
		var pb = padsB[0].getBounds(layerB);
		Assert.floatEquals(pa.x, pb.x, 1e-6, "垫层 x 与无花饰窗一致（位置不受伸出子件影响）");
		Assert.floatEquals(pa.y, pb.y, 1e-6, "垫层 y 与无花饰窗一致");
		Assert.floatEquals(pa.width, pb.width, 1e-6, "垫层宽与无花饰窗一致（宽高不被花饰撑大）");
		Assert.floatEquals(pa.height, pb.height, 1e-6, "垫层高与无花饰窗一致");
	}

	// —— 3. 只对底板皮肤是 WindowBg 的窗口启用 ——

	// issue #451 要做什么 3 / 测试节 4：皮肤不是 WindowBg 的窗口没有垫层
	// ——垫层变成不透明后会从其他皮肤的透明区域露出灰块（issue 原文）。
	// 负例取两类真实形态：Panel 默认底板皮肤 PanelSkin（char#645，
	// PanelDefaultSkin.skin 表引用——Panel.hx:64；下拉框 List 同款另用
	// ListDefaultSkin.skin = ListSkin——List.hx:48）与裸 Sprite，都画上
	// 内容（有边界）以证明甄别按皮肤类型、不按「有没有可垫的尺寸」。
	// 公告的 PostWindowBG 本身不能进 eval 测试：原版只经字符串反射取用
	// 它（PostWindow.hx:65 Utils.getClass("PostWindowBG")→ApplicationDomain
	// .hasDefinition），测试代码一直接 new 就会让 eval 把该模块编译进
	// 程序、hasDefinition 非空、PostWindow 构造器的皮肤守卫落地——
	// PostWindowTest 的「eval 无 PostWindowBG」前提（其类头 :34-36 注）
	// 被打破（本套首轮实证：负例直接 new PostWindowBG() 后该套件
	// margins/_defaultSkin 五断言齐红）。甄别契约不因此放松：任何非
	// WindowBg 皮肤都不垫，PanelSkin 负例钉的就是类型甄别本身。公告
	// 底板是否需要同样处理由 implement 查 PostWindowBG 填充后决定并写
	// 明（issue 原文）——那是公告面的裁决与登记，不由本用例替真公告
	// 表态。修前甄别不看皮肤，两型照垫，本用例对其即红。
	public function test_no_pad_for_non_windowbg_skins() {
		var cases:Array<{make:Void->Sprite, why:String}> = [
			{
				make: function() {
					var s = new PanelSkin();
					return paintBoard(s, 300, 200);
				},
				why: "PanelSkin（Panel 默认底板皮肤）"
			},
			{
				make: function() {
					var s = new Sprite();
					return paintBoard(s, 300, 200);
				},
				why: "裸 Sprite 皮肤"
			}
		];
		for (c in cases) {
			var layer = makeLayer();
			var win = new Sprite();
			win.addChildAt(c.make(), 0); // 皮肤同位 child 0（Panel.setSkin 形态）
			win.filters = cast Style.getShadowFilter(); // 载体判据半边照挂
			layer.addChild(win);
			var changed = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
			Assert.equals(0, padsOf(layer).length, c.why + "：皮肤不是 WindowBg → 不垫");
			Assert.equals(1, layer.numChildren, c.why + "：层内只窗口一件（垫层未插入）");
			Assert.isFalse(changed, c.why + "：扫描零变更");
		}
	}

	/** 皮肤替身内容：画一块有边界的板（负例里证明甄别按类型不按尺寸）。 */
	static function paintBoard(skin:Sprite, w:Float, h:Float):Sprite {
		var board = PopUpShadowPad.boardFill();
		skin.graphics.beginFill(board.color, board.alpha);
		skin.graphics.drawRect(0, 0, w, h);
		skin.graphics.endFill();
		return skin;
	}

	// —— 4. 底板过小时不画，也不报错 ——

	// issue #451 测试节 5：底板过小时不画，也不报错。2×2 远小于 WindowBg
	// 圆角/边框的任何合理收幅（scale9 网格角片 14×27——Scale9SkinTest.hx:145
	// WindowBg 行 g 列 [14,27,486,296]），四边收幅后必为空矩形。修前垫层
	// 不看皮肤、窗口 2×2 照画（syncPad 现行 w>0 && h>0 即画），本用例对其
	// 即红。「不画」接受两种实现形态：不插垫层，或插一枚零内容垫层
	// （宽高为 0）——不得带可见面积。
	public function test_too_small_board_draws_nothing_and_does_not_throw() {
		var layer = makeLayer();
		var w = skinnedWindow(2, 2);
		w.win.x = 50;
		w.win.y = 30;
		layer.addChild(w.win);
		// 不报错：扫描完整跑完（掷异常即用例红）
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pads = padsOf(layer);
		for (pad in pads) {
			Assert.floatEquals(0, pad.width, 1e-9, "过小底板：垫层（若插入）宽为 0——不画");
			Assert.floatEquals(0, pad.height, 1e-9, "过小底板：垫层（若插入）高为 0——不画");
		}
		// 稳态重扫同样不报错、不生变（过小面不每帧重触发）
		Assert.isFalse(PopUpShadowPadRuntime.scanTree(layer, true, 1.0), "重扫幂等——过小面不反复触发");
	}
}
