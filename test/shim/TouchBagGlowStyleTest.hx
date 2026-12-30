package shim;

import common.Consts;
import common.view.cursor.CursorControl;
import com.qzone.qui.styles.Style;
import entities.BagItem;
import module.FarmApplication;
import module.FarmStage;
import module.uitools.widgets.ToolBar as FarmToolBar;
import module.warehouse.bag.PackItem;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.filters.BitmapFilter;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * issue #452 现象 1（选中种子后高亮不明显，看不出选中了哪一格）测试节的
 * 补面契约——「悬停滤镜共在」「互不误认」「工具栏保持黄色」四面。
 * write-tests 阶段立契约，红/绿分布见文末。
 *
 * 新样式（// issue #452 指定，原版没有——触屏适配层实现参数，出处即 issue）：
 * `GlowFilter(0xFF6600, 1, 8, 8, 6, 1, true)`
 * - 橙色 0xFF6600：游戏里价格文字的颜色，在白色格子与透出草地的绿色底板
 *   上都清楚（背包底板现状下旧的黄边对比弱，模拟器截图只剩一条细黄线）；
 * - `inner = true`：画在格子里面——向外发散会染到相邻格子，这正是 #437
 *   之前所有者报过的问题；内侧发光约 3 单位宽不越界；
 * - blur 8/8、strength 6：比原 TOOL_GLOW（6/6、3）明显更宽的边。
 * 只换背包格：工具栏按钮与牧场按钮继续用黄色 TOOL_GLOW
 *（TouchInputRuntime.hx:230，issue「工具栏按钮和牧场按钮继续用 TOOL_GLOW，
 * 不动」）。
 *
 * **识别必须同改**（issue 的 #437 闪退防线）：背包写点 applyBagCellGlow
 *（TouchInputRuntime.hx:1043）的识别按新滤镜参数认——若只换滤镜不改识别，
 * 复扫认不出自己加的高亮、每 10 帧叠一枚并指数叠乘（重现 #437 的真机
 * 闪退）。识别仍**不得比较 blurX/blurY**（android 上 CacheHiRes 已把 8
 * 乘成 8k），读取面仍走 CacheHiResRuntime.baseFiltersFor 取未缩放基值
 *（两裁决皆 // issue #437 修复要求，#452 沿用）。
 *
 * 覆盖面分派（issue #452 测试节逐条的去处）：
 * - 第 1 条「反复复扫：高亮始终只有一枚，参数不变（k > 1）」与第 2 条
 *   「换选另一格」：新样式的参数钉在本文件测试 5/6/7（20 轮稳态 + 8k
 *   对账/换选移位/k=1 基值 8）。issue 指令原指定在 TouchGlowCacheHiResTest
 *   现有写法上原地改新参数——与流水线「旧测试保持绿」核验冲突（原地改
 *   后旧用例在未修复实现上即红），按规则改为：旧用例移除对旧样式的断言、
 *   只留样式无关的 #437 回归不变量（GlowFilter 总件数、blur 跨轮恒定），
 *   新行为进新用例（本组）；
 * - 第 3 条「格子上同时有悬停滤镜时，增删高亮不影响它」：本文件测试 1
 *  （悬停滤镜用真锚——宿主 ListItemRenderer 的悬停写入方，
 *   ListItemRenderer.hx:151/:165 写 Style 滤镜，Style.getRollOverFilter
 *   的 ColorMatrix 提亮矩阵 Style.hx:188，legacy Style.as:251-258）；
 * - 第 4 条「工具栏按钮和牧场按钮仍是原来的黄色滤镜，互不误认」：
 *   牧场黄色稳态 = TouchGlowCacheHiResTest 测试节 4（未动，恒绿钉）；
 *   农场工具栏 = 本文件测试 3（恒绿钉）；「互不误认」两方向 = 本文件
 *   测试 2（背包侧）与测试 4（工具栏侧）的机器面探针——生产写入方互不
 *   重叠（橙色只落背包格、黄色只落钮态/牧场钮，串扰面核实见
 *   TouchInputRuntime.hx:1213-1223 头注），探针钉的是识别判据本身：
 *   背包识别不认黄色为「自己人」（黄色判据短路会少加橙色、摘除会误伤
 *   黄色），农场按钮态识别不认橙色为「自己人」（牧场写点与农场钮态共用
 *   同一 indexOfGlow 调用族——工具栏方向钉住即钉住该判据面的两写点）。
 *
 * 期望值出处：新滤镜 8 参数逐字 // issue #452「GlowFilter(0xFF6600, 1, 8,
 * 8, 6, 1, true)」（第 8 参 knockout 七参构造缺省 false）；18.28125 =
 * 8 × k（新滤镜 blur 8 × CacheHiRes 缩放表）；k = 2340/1024
 *（// issue #437 真机密度，PlayerBox.rasterScale() 同公式）；TOOL_GLOW 原样
 * 参数 TouchInputRuntime.hx:230。250 注册窗在 TouchCursorFixedWindow
 * RegisteredTest 钉，不在此文件。
 *
 * 红/绿纪律（现状 = 旧黄色 TOOL_GLOW 直接加在背包格上）：
 * - 红（现状必红，issue 修复面）：测试 1（悬停共在——橙计数恒 0）、
 *   测试 2（背包侧探针——现状黄色判据恰把种入件认作自己人，选中短路不
 *   补加、摘除反伤种入件）、测试 5/6/7（新样式参数钉——橙计数恒 0）；
 * - 恒绿回归钉（修复前后都必须绿）：测试 3（工具栏钮态黄色稳态，防
 *   #452 波及工具栏）与测试 4（工具栏侧探针——现状黄色判据本就不认
 *   橙色，全绿；钉住防 implement 把识别改成两形皆认的宽判据）。
 *
 * eval 基建沿用已验配方（各 helper 头注标出处）：makeStage/buildFarmRig/
 * makeCell/frame/sweepRound 照搬 TouchGlowCacheHiResTest（真 Stage 类布局
 * 空实例 + 逐层构造体字段补齐——Sprite 冒充会在 mouseX 读 __mouseX 处
 * VM 级崩死）；真机帧序驱动同口径：每帧 = stage ENTER_FRAME 复扫心跳 +
 * cache.tick()，k = 2340/1024；农场工具栏空实例壳照其牧场 ToolBar 先例。
 */
class TouchBagGlowStyleTest {
	// 2340/1024（// issue #437 真机密度；PlayerBox.rasterScale() 同公式）
	static final K:Float = 2.28515625;

	// 复扫心跳周期（TouchInputRuntime.hx:225 CURSOR_SWEEP_FRAMES）：
	// 一轮复扫 = 10 帧 ENTER_FRAME
	static final SWEEP_FRAMES:Int = 10;

	public function new() {}

	// —— 观察通道（识别口径 = #452 后生产识别的参数面：不比 blur）——

	// 背包新滤镜形判定：只认 CacheHiRes 不缩放的参数（color/alpha/strength/
	// quality/inner——blur 无关，android 上 8 已被乘成 8k）；判定出的件数即
	// 背包层高亮件数
	private static function isBagGlowShaped(filter:BitmapFilter):Bool {
		if (!Std.isOfType(filter, GlowFilter)) {
			return false;
		}
		var glow:GlowFilter = cast(filter, GlowFilter);
		return glow.color == 0xFF6600 && glow.alpha == 1 && glow.strength == 6 && glow.quality == 1 && glow.inner == true;
	}

	// 旧 TOOL_GLOW 形判定（TouchInputRuntime.hx:230：color 0xFFFF00 /
	// alpha 1 / strength 3 / quality 1 / inner false——工具栏与牧场按钮的
	// 高亮，#452 后仍用它）：工具栏回归钉与「互不误认」探针的观察通道，
	// 口径同 TouchGlowCacheHiResTest
	private static function isToolGlowShaped(filter:BitmapFilter):Bool {
		if (!Std.isOfType(filter, GlowFilter)) {
			return false;
		}
		var glow:GlowFilter = cast(filter, GlowFilter);
		return glow.color == 0xFFFF00 && glow.alpha == 1 && glow.strength == 3 && glow.quality == 1;
	}

	// 橙色高亮件数（观察通道；get_filters 对 null 回新空数组，无 null 面）
	private static function bagGlowCount(obj:DisplayObject):Int {
		var n:Int = 0;
		for (filter in obj.filters) {
			if (isBagGlowShaped(filter)) {
				n++;
			}
		}
		return n;
	}

	// 黄色 TOOL_GLOW 件数（观察通道）
	private static function toolGlowCount(obj:DisplayObject):Int {
		var n:Int = 0;
		for (filter in obj.filters) {
			if (isToolGlowShaped(filter)) {
				n++;
			}
		}
		return n;
	}

	// 恰好一件黄色辉光时取它，零件/多件回 null（多件即缺陷态，交给 count
	// 断言报红、不在后续断言上 null 崩）——工具栏回归钉用
	private static function theToolGlow(obj:DisplayObject):GlowFilter {
		var found:GlowFilter = null;
		for (filter in obj.filters) {
			if (isToolGlowShaped(filter)) {
				if (found != null) {
					return null;
				}
				found = cast(filter, GlowFilter);
			}
		}
		return found;
	}

	// 恰好一件橙色（背包新样式）辉光时取它，零件/多件回 null——新样式
	// 参数钉用；多件即缺陷态，交给 count 断言报红
	private static function theBagGlow(obj:DisplayObject):GlowFilter {
		var found:GlowFilter = null;
		for (filter in obj.filters) {
			if (isBagGlowShaped(filter)) {
				if (found != null) {
					return null;
				}
				found = cast(filter, GlowFilter);
			}
		}
		return found;
	}

	// 悬停滤镜件数（ColorMatrixFilter 计数——增删高亮不得影响它；
	// ColorMatrixFilter 无 blur 参数、不在 CacheHiRes 缩放表内，计数即
	// 存活判据）
	private static function colorMatrixCount(obj:DisplayObject):Int {
		var n:Int = 0;
		for (filter in obj.filters) {
			if (Std.isOfType(filter, ColorMatrixFilter)) {
				n++;
			}
		}
		return n;
	}

	// —— 驱动：真机帧序（TouchGlowCacheHiResTest 同款）——

	// 一帧 = TouchInputRuntime 的 ENTER_FRAME 心跳（第 10 帧触发 sweepScene
	// 复扫）+ 同帧 CacheHiRes 的 EXIT_FRAME 扫描动作（真机帧序
	// ENTER_FRAME → … → EXIT_FRAME，CacheHiResRuntime.install 的监听体
	// 就是 tick()）
	private static function frame(stage:Stage, cache:CacheHiResRuntime):Void {
		stage.dispatchEvent(new Event(Event.ENTER_FRAME));
		cache.tick();
	}

	// 一轮复扫 = CURSOR_SWEEP_FRAMES 帧（TouchInputRuntime.hx:225）
	private static function sweepRound(stage:Stage, cache:CacheHiResRuntime):Void {
		for (i in 0...SWEEP_FRAMES) {
			frame(stage, cache);
		}
	}

	// —— eval 基建（配方出处：TouchGlowCacheHiResTest 同款，逐字照搬）——

	// 真 Stage 类布局空实例 + 逐层构造体字段补齐——TouchGlowCacheHiResTest.
	// makeStage 同款（该文件类头注：Sprite 冒充会在 mouseX 读 __mouseX 处
	// VM 级崩死，真构造 eval 建不出 window）
	private static function makeStage():Stage {
		var stage:Stage = Type.createEmptyInstance(Stage);
		// DisplayObject 层
		Reflect.setField(stage, "__alpha", 1.0);
		Reflect.setField(stage, "__cacheAsBitmap", false);
		Reflect.setField(stage, "__transform", new Matrix());
		Reflect.setField(stage, "__visible", true);
		Reflect.setField(stage, "__rotation", 0.0);
		Reflect.setField(stage, "__rotationSine", 0.0);
		Reflect.setField(stage, "__rotationCosine", 1.0);
		Reflect.setField(stage, "__scaleX", 1.0);
		Reflect.setField(stage, "__scaleY", 1.0);
		Reflect.setField(stage, "__worldAlpha", 1.0);
		Reflect.setField(stage, "__worldTransform", new Matrix());
		Reflect.setField(stage, "__worldColorTransform", new ColorTransform());
		Reflect.setField(stage, "__renderTransform", new Matrix());
		Reflect.setField(stage, "__worldVisible", true);
		// InteractiveObject 层
		Reflect.setField(stage, "doubleClickEnabled", false);
		Reflect.setField(stage, "mouseEnabled", true);
		Reflect.setField(stage, "needsSoftKeyboard", false);
		Reflect.setField(stage, "__tabEnabled", null);
		Reflect.setField(stage, "__tabIndex", -1);
		// DisplayObjectContainer 层
		Reflect.setField(stage, "mouseChildren", true);
		Reflect.setField(stage, "__tabChildren", true);
		Reflect.setField(stage, "__children", new Array<DisplayObject>());
		Reflect.setField(stage, "__removedChildren", new openfl.Vector<DisplayObject>());
		// Stage 层
		Reflect.setField(stage, "__color", 0xFFFFFFFF);
		Reflect.setField(stage, "__colorSplit", [0xFF, 0xFF, 0xFF]);
		Reflect.setField(stage, "__colorString", "#FFFFFF");
		Reflect.setField(stage, "__contentsScaleFactor", 1.0);
		Reflect.setField(stage, "__currentTabOrderIndex", 0);
		Reflect.setField(stage, "__deltaTime", 0);
		Reflect.setField(stage, "__mouseX", 0.0);
		Reflect.setField(stage, "__mouseY", 0.0);
		Reflect.setField(stage, "__untransformedMouseX", 0.0);
		Reflect.setField(stage, "__untransformedMouseY", 0.0);
		Reflect.setField(stage, "__lastClickTime", 0);
		Reflect.setField(stage, "__logicalWidth", 0);
		Reflect.setField(stage, "__logicalHeight", 0);
		Reflect.setField(stage, "__displayMatrix", new Matrix());
		Reflect.setField(stage, "__displayRect", new Rectangle());
		Reflect.setField(stage, "__renderDirty", true);
		Reflect.setField(stage, "stage", stage);
		Reflect.setField(stage, "align", StageAlign.TOP_LEFT);
		Reflect.setField(stage, "allowsFullScreen", true);
		Reflect.setField(stage, "allowsFullScreenInteractive", true);
		Reflect.setField(stage, "__quality", StageQuality.HIGH);
		Reflect.setField(stage, "__scaleMode", StageScaleMode.NO_SCALE);
		Reflect.setField(stage, "showDefaultContextMenu", true);
		Reflect.setField(stage, "softKeyboardRect", new Rectangle());
		Reflect.setField(stage, "stageFocusRect", true);
		Reflect.setField(stage, "__clearBeforeRender", true);
		Reflect.setField(stage, "__forceRender", false);
		Reflect.setField(stage, "__stack", []);
		Reflect.setField(stage, "__rollOutStack", []);
		Reflect.setField(stage, "__mouseOutStack", []);
		Reflect.setField(stage, "__touchData", new Map<Int, Dynamic>());
		// Stage.__dispatchEvent 进门就读它（FakeStage 类头同注）
		Reflect.setField(stage, "__uncaughtErrorEvents", Type.createEmptyInstance(openfl.events.UncaughtErrorEvents));
		return stage;
	}

	// 农场壳：FarmApplication/FarmStage 空实例（真 ctor 链 eval 不可走），
	// 只补 TouchInputRuntime 读到的三字段——m_dispatcher（msgCenter 派发
	// 面）、m_cursorCtrl（bagCursorArgument 读取面，TouchInputRuntime.hx
	// :1021-1030）、m_layers；_view 使 farmView getter 命中 FarmStage。
	// TouchGlowCacheHiResTest 的 buildFarmRig 同款
	private static function buildFarmRig():{stage:Stage, app:FarmApplication, ctrl:CursorControl, bag:Sprite} {
		var stage:Stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		var ctrl:CursorControl = new CursorControl(app);
		Reflect.setField(farmStage, "m_cursorCtrl", ctrl);
		Reflect.setField(farmStage, "m_layers", new Array<Dynamic>());
		Reflect.setField(app, "_view", farmStage);
		var bag:Sprite = new Sprite();
		stage.addChild(bag);
		return {stage: stage, app: app, ctrl: ctrl, bag: bag};
	}

	// 真背包格（module/warehouse/bag/PackItem，sweepScene 按
	// Std.isOfType(child, PackItem) 命中，TouchInputRuntime.hx:998-999）：
	// addChild 触发 ADDED → init()（此时 data 为 null 走空支），随后注入
	// _data——bagCellMatches 读 _type/_cId（判据表由 TouchBagHighlightTest
	// 钉死）
	private static function makeCell(bag:Sprite, type:Int, cId:Int):PackItem {
		var cell:PackItem = new PackItem(0);
		bag.addChild(cell);
		Reflect.setField(cell, "_data", new BagItem({type: type, cId: cId, amount: 16}));
		return cell;
	}

	// 农场工具栏壳 + ToolHoe 按钮（三态注入）：真 ToolBar ctor 走素材表
	// 装配 eval 不可构造，空实例壳保 Std.isOfType 身份（TouchGlowCache
	// HiResTest 牧场 ToolBar 同款先例），__children 直钉。ToolHoe 是
	// SimpleButton 符号绑壳（src/ToolHoe.hx:14 SymbolClass.bindButton——
	// eval 的 bind 只留痕不做事，真机四态由 AnimateButtonSymbol 构造器写，
	// ToolHoe.hx 头注）——up/over/down 三态由本 rig 注入普通 Sprite：
	// 农场按钮高亮的写动面就是这三态（applyHighlightIn 逐态写
	// upState/overState/downState，TouchInputRuntime.hx:1095-1097；
	// hitTestState 无渲染面不写）。选中走真机通道 CursorControl.setCursor
	//（SET_CURSOR → onCursorSet → applyCursorLayers，候选下标 3 =
	// buttonIndicesForCursor 的 HOE 行，TouchCursorFeedbackModel.hx:302-303）
	private static function addFarmToolBarRig(stage:Stage):{toolbar:FarmToolBar, states:Array<DisplayObject>} {
		var toolbar:FarmToolBar = Type.createEmptyInstance(FarmToolBar);
		var hoe:ToolHoe = new ToolHoe();
		var up:Sprite = new Sprite();
		var over:Sprite = new Sprite();
		var down:Sprite = new Sprite();
		hoe.upState = up;
		hoe.overState = over;
		hoe.downState = down;
		Reflect.setField(toolbar, "__children", [cast(hoe, DisplayObject)]);
		// 空实例壳直推 stage 子表（不经 addChild——壳的 ADDED 派发链无字段
		// 可走；复扫与 CacheHiRes 扫描都只读 __children，TouchGlowCacheHiResTest
		// 牧场先例同款）
		@:privateAccess cast(stage, DisplayObjectContainer).__children.push(cast(toolbar, DisplayObject));
		return {toolbar: toolbar, states: [up, over, down]};
	}

	// —— issue #452 测试节第 3 条：悬停滤镜共在 ——

	// 「格子上同时有悬停滤镜时，增删高亮不影响它」。悬停滤镜用真锚——
	// 宿主 ListItemRenderer 的悬停写入方（onRollOver 写 Style.
	// getRollOverFilter 的 ColorMatrix 提亮矩阵，ListItemRenderer.hx:165，
	// Style.hx:188，legacy Style.as:251-258）：高亮增删=copy+push/splice
	// 不得碰同组游戏侧滤镜（applyBagCellGlow 头注「身份式判定会误伤——
	// 牧场 ToolBase 置灰滤镜的同款处理」，TouchInputRuntime.hx:1035-1038）。
	// 增段（选中加入）+ 删段（换选摘除）都钉。现状红：选中加的是旧黄色
	// TOOL_GLOW，橙计数恒 0
	public function test_bag_cell_hover_filter_survives_glow_add_remove() {
		var rig = buildFarmRig();
		var cellC = makeCell(rig.bag, 1, 2); // 选中格（带游戏侧悬停滤镜）
		var cellD = makeCell(rig.bag, 1, 3); // 换选目标
		// 游戏侧悬停滤镜真锚（Style.getRollOverFilter 回 Array<Dynamic> 单例，
		// set_filters 逐件 clone 后入 __filters——拷件不入册，单例不被写动）
		var gameSide:Array<BitmapFilter> = [];
		for (f in Style.getRollOverFilter()) {
			gameSide.push(cast(f, BitmapFilter));
		}
		cellC.filters = gameSide;
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		// 增段：辉光加入后每轮复扫——橙色恒一件、悬停滤镜恒一件原位
		for (round in 0...3) {
			sweepRound(rig.stage, cache);
			Assert.equals(1, bagGlowCount(cellC), "增段第 " + (round + 1) + " 轮：橙色高亮恒一件（识别认得出自己——不得因悬停滤镜在场误串）");
			Assert.equals(1, colorMatrixCount(cellC), "增段第 " + (round + 1) + " 轮：悬停滤镜（ColorMatrix 提亮）原位保留恒一件");
		}
		// 删段：换选摘除辉光，悬停滤镜原位
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,3");
		sweepRound(rig.stage, cache);
		Assert.equals(0, bagGlowCount(cellC), "删段：换选后旧格橙色高亮被摘除（splice 只摘本层那一件）");
		Assert.equals(1, colorMatrixCount(cellC), "删段：悬停滤镜仍在原位（摘除不整组清空）");
		Assert.equals(1, bagGlowCount(cellD), "删段：新格恰好一枚橙色高亮");
		sweepRound(rig.stage, cache);
		sweepRound(rig.stage, cache);
		Assert.equals(1, colorMatrixCount(cellC), "后续复扫悬停滤镜恒在（重施不碰同组他滤镜）");
		Assert.equals(0, bagGlowCount(cellC), "后续复扫旧格橙色不回弹");
	}

	// —— issue #452 测试节第 4 条「互不误认」（背包侧探针）——

	// 背包识别按新滤镜参数（// issue #452「applyBagCellGlow 要按新滤镜的
	// 参数识别」）：格上先种一枚旧样式黄色 TOOL_GLOW 形辉光（机器面探针——
	// 生产无向背包格写黄色的写入方，串扰面核实见 TouchInputRuntime.hx
	// :1213-1223 头注；探针钉识别判据本身）——黄色判据认不得「自己人」时
	// 不得短路不补加；取消选中时只摘橙色那一件、黄色不是本层高亮摘不得。
	// 现状红：现状识别恰是黄色判据——构造时首次复扫就把种入件认作本层
	// 高亮摘除（选中重加后仍是黄色，橙计数恒 0）；取消选中又把它摘走
	public function test_bag_glow_recognition_ignores_yellow_tool_glow_shape() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		// 旧 TOOL_GLOW 形（TouchInputRuntime.hx:230 现行工具栏/牧场滤镜）
		cellA.filters = [new GlowFilter(0xFFFF00, 1, 6, 6, 3, 1)];
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		Assert.equals(1, bagGlowCount(cellA), "选中：格上无橙色高亮即补加一枚——不得因旧黄色判据认错「已有」而短路（#437 复发形态）");
		Assert.equals(1, toolGlowCount(cellA), "种入的黄色件原位保留（增删高亮只动本层那一件）");
		sweepRound(rig.stage, cache);
		Assert.equals(1, bagGlowCount(cellA), "复扫后橙色恒一件（不叠乘）");
		Assert.equals(1, toolGlowCount(cellA), "复扫后黄色件不被误删也不叠");
		// 取消选中（点工具栏回箭头的回落形态，CursorControl 初值/回落 ""）：
		// 橙色被摘、黄色仍在
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_ARROW, "");
		Assert.equals(0, bagGlowCount(cellA), "取消选中：橙色高亮被摘除");
		Assert.equals(1, toolGlowCount(cellA), "摘除只动橙色那一件——黄色不是本层高亮，摘不得");
		sweepRound(rig.stage, cache);
		sweepRound(rig.stage, cache);
		Assert.equals(0, bagGlowCount(cellA), "后续复扫橙色不回弹");
		Assert.equals(1, toolGlowCount(cellA), "后续复扫黄色件恒在");
	}

	// —— issue #452 测试节第 4 条「工具栏按钮仍是原来的黄色滤镜」——

	// 恒绿回归钉：修复前后都必须绿，防 #452 换背包滤镜时波及工具栏（误
	// 共用新滤镜/误改工具栏识别）。牧场半边同款钉在 TouchGlowCacheHiResTest
	// 测试节 4（未动）。工具栏高亮写按钮三个显示态不写按钮本体（openfl
	// 全渲染器直接渲染 __currentState、不经 __updateCacheBitmap，本体
	// filters 永不上屏——#321 修正，TouchInputRuntime.hx:1079-1086）。
	// SimpleButton 不是 DisplayObjectContainer——CacheHiRes 扫描不下钻按钮
	//（CacheHiResRuntime.scanObject:252 只走容器子表），按钮态滤镜不经
	// 缩放、blur 恒基值 6（android 真机同形——#437 只咬容器路径的背包格/
	// 牧场钮）。识别若认不得自己的黄色，20 轮每轮叠一枚（count 报红）
	public function test_farm_toolbar_button_states_keep_yellow_tool_glow() {
		var rig = buildFarmRig();
		var bar = addFarmToolBarRig(rig.stage);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_HOE, "");
		for (index in 0...bar.states.length) {
			var state = bar.states[index];
			Assert.equals(1, toolGlowCount(state), "选中锄头：按钮态 " + index + " 加黄色 TOOL_GLOW 一件（#452 只换背包格）");
			Assert.equals(0, bagGlowCount(state), "按钮态 " + index + " 不落背包新橙色高亮");
			var glow = theToolGlow(state);
			if (glow != null) {
				Assert.equals(0xFFFF00, glow.color, "按钮态 " + index + "：color 黄 0xFFFF00（TOOL_GLOW 原样，TouchInputRuntime.hx:230）");
				Assert.floatEquals(3.0, glow.strength, 1e-9, "按钮态 " + index + "：strength 3");
				Assert.isFalse(glow.inner, "按钮态 " + index + "：inner false（TOOL_GLOW 原样）");
				Assert.floatEquals(6.0, glow.blurX, 1e-9, "按钮态 " + index + "：blur 基值 6（TOOL_GLOW）");
			}
		}
		for (round in 0...20) {
			sweepRound(rig.stage, cache);
			for (index in 0...bar.states.length) {
				var state = bar.states[index];
				Assert.equals(1, toolGlowCount(state), "第 " + (round + 1) + " 轮按钮态 " + index + "：黄色恒一件（识别认不得自己会每轮叠一枚）");
				var glow = theToolGlow(state);
				if (glow != null) {
					Assert.floatEquals(6.0, glow.blurX, 1e-9, "第 " + (round + 1) + " 轮按钮态 " + index + "：blur 恒 6（按钮态不在 CacheHiRes 扫描面）");
				}
			}
		}
		// 换回箭头：三态去高亮（高亮跟 SET_CURSOR 名走，TouchInput.hx 头注）
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_ARROW, "");
		for (index in 0...bar.states.length) {
			Assert.equals(0, toolGlowCount(bar.states[index]), "换回箭头：按钮态 " + index + " 高亮被摘除");
		}
	}

	// —— issue #452 测试节第 4 条「互不误认」（工具栏侧探针）——

	// 恒绿回归钉：往按钮 up 态种一枚背包新样式（橙色内侧）辉光——工具栏
	// 识别不认橙色为「已高亮」，选中照加自己的黄色一件、去高亮只摘黄色
	// 那一件（橙色不是本层的高亮摘不得）。机器面：生产橙色只落背包格，
	// 按钮态不会带橙色；探针钉识别判据——牧场写点与农场钮态共用同一
	// indexOfGlow 调用族（TouchInputRuntime.hx:1116/:1190），本方向钉住
	// 即钉住该判据面的两写点。现状绿（黄色判据本就不认橙色）；修复若把
	// 识别改成两形皆认的宽判据，此处即红（种入橙色被认错「已有」短路
	// 不补加黄色/摘除误伤橙色）
	public function test_farm_toolbar_recognition_ignores_orange_bag_glow_shape() {
		var rig = buildFarmRig();
		var bar = addFarmToolBarRig(rig.stage);
		// 背包新样式形（// issue #452）
		bar.states[0].filters = [new GlowFilter(0xFF6600, 1, 8, 8, 6, 1, true)];
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_HOE, "");
		Assert.equals(1, toolGlowCount(bar.states[0]), "选中：工具栏识别不认橙色为已高亮——照加自己的黄色一件");
		Assert.equals(1, bagGlowCount(bar.states[0]), "种入的橙色件不被工具栏高亮误删（只增删本层那一件）");
		sweepRound(rig.stage, cache);
		sweepRound(rig.stage, cache);
		Assert.equals(1, toolGlowCount(bar.states[0]), "复扫后黄色恒一件（不叠乘）");
		Assert.equals(1, bagGlowCount(bar.states[0]), "复扫后橙色件不被误删也不叠");
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_ARROW, "");
		Assert.equals(0, toolGlowCount(bar.states[0]), "换回箭头：黄色被摘除");
		Assert.equals(1, bagGlowCount(bar.states[0]), "种入的橙色仍在（不是本层的高亮，摘不得）");
	}

	// —— issue #452 测试节第 1 条：新样式参数逐项 + 20 轮稳态（k > 1）——

	// 「选中一格后反复复扫：高亮始终只有一枚，参数不变」。旧样式的同款
	// 20 轮组合原在 TouchGlowCacheHiResTest 测试节 1——#452 有意改变背包
	// 格高亮样式，该用例的样式断言已移除、只留样式无关的 #437 回归不变量
	// （流水线规则：新行为断言进新用例，不进旧用例）；新样式的参数钉在
	// 本用例。选中走真机写点形态（MyBagView.onChildClick 的 setCursor 第二
	// 参，TouchInputRuntime.hx:1021-1030 注链）。对现状红：选中写的是旧
	// 黄色 TOOL_GLOW，橙形计数恒 0
	public function test_bag_cell_new_style_stays_single_at_device_rate() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		Assert.equals(1, bagGlowCount(cellA), "选中即加一枚背包新样式高亮（橙形）");
		var glow = theBagGlow(cellA);
		if (glow != null) {
			// 新滤镜 8 参数逐项（// issue #452 逐字：GlowFilter(0xFF6600, 1,
			// 8, 8, 6, 1, true)，第 8 参 knockout 七参构造缺省 false）——
			// 写入即未缩放的基值（CacheHiRes 首扫前的观察面）
			Assert.equals(0xFF6600, glow.color, "基值 color：橙 0xFF6600（游戏里价格文字的颜色，在白色格子与透出草地的绿色底板上都清楚——黄边对比弱是现象 1 根因）");
			Assert.floatEquals(1.0, glow.alpha, 1e-9, "基值 alpha 1");
			Assert.floatEquals(8.0, glow.blurX, 1e-9, "基值 blur 8（比原 TOOL_GLOW 的 6 明显更宽）");
			Assert.floatEquals(8.0, glow.blurY, 1e-9, "基值 blurY 8");
			Assert.floatEquals(6.0, glow.strength, 1e-9, "基值 strength 6（原 3——更醒目）");
			Assert.equals(1, glow.quality, "基值 quality 1");
			Assert.isTrue(glow.inner, "基值 inner true——画在格子里面：向外发散会染到相邻格子，这正是 #437 之前所有者报过的问题");
			Assert.isFalse(glow.knockout, "基值 knockout false（七参构造缺省）");
		}
		for (round in 0...20) {
			sweepRound(rig.stage, cache);
			Assert.equals(1, bagGlowCount(cellA), "背包格第 " + (round + 1) + " 轮：橙形高亮恒一件（识别必须按新滤镜参数认——只换滤镜不改识别，复扫每 10 帧叠一枚并指数叠乘，#437 复发形态）");
			var steady = theBagGlow(cellA);
			if (steady != null) {
				Assert.floatEquals(18.28125, steady.blurX, 1e-6, "背包格第 " + (round + 1) + " 轮：blurX 恒为 8k = 18.28125（8 × 2340/1024，新滤镜 blur 8 × 缩放表），不再翻倍");
				Assert.floatEquals(18.28125, steady.blurY, 1e-6, "背包格第 " + (round + 1) + " 轮：blurY 恒为 8k = 18.28125");
				Assert.isTrue(steady.inner, "背包格第 " + (round + 1) + " 轮：inner 恒 true（CacheHiRes 只乘 blur，其余参数逐项复制不丢）");
				Assert.floatEquals(6.0, steady.strength, 1e-9, "背包格第 " + (round + 1) + " 轮：strength 恒 6（不在缩放表）");
			}
		}
	}

	// —— issue #452 测试节第 2 条：换选移位（新样式）——

	// 「换选另一格：旧格的高亮被移除，新格有且只有一枚」——新样式参数下的
	// 同款钉。旧样式款原在 TouchGlowCacheHiResTest 测试节 2，现只留样式
	// 无关不变量；新样式钉在本用例。换选前先跑一轮——辉光缩放到位（8k）
	// 后摘除才是缺陷路径：识别若比 blur 会认不出 8k ≠ 8 的自己人，幂等
	// 短路一件都摘不掉（#437「取消选中失灵」面在新样式下的复发形态）。
	// 对现状红：写的是旧黄色，橙形计数恒 0
	public function test_bag_cell_selection_switch_moves_new_style_glow() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		var cellB = makeCell(rig.bag, 1, 3);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		sweepRound(rig.stage, cache);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,3");
		sweepRound(rig.stage, cache);
		Assert.equals(0, bagGlowCount(cellA), "换选后旧格橙形高亮必须被摘除（对已缩放 blur 8k 的识别——不得比 blur）");
		Assert.equals(1, bagGlowCount(cellB), "新格恰好一枚橙形高亮");
		var glowB = theBagGlow(cellB);
		if (glowB != null) {
			Assert.floatEquals(18.28125, glowB.blurX, 1e-6, "新格 blur = 8k = 18.28125（8 × 2340/1024）");
			Assert.isTrue(glowB.inner, "新格 inner true——换选重加仍是新滤镜参数");
		}
		// 继续复扫：旧格不回弹、新格不叠乘
		sweepRound(rig.stage, cache);
		sweepRound(rig.stage, cache);
		Assert.equals(0, bagGlowCount(cellA), "后续复扫旧格橙形不回弹");
		Assert.equals(1, bagGlowCount(cellB), "换选后第 3 轮：新格橙形恒一件");
		var steady = theBagGlow(cellB);
		if (steady != null) {
			Assert.floatEquals(18.28125, steady.blurX, 1e-6, "换选后第 3 轮：blurX 恒 8k，不再翻倍");
		}
	}

	// —— issue #452 测试节第 1 条的 k=1 基值面 ——

	// 「k = 1 时高亮保持写入基值」在新样式下的表述：k=1 时 CacheHiRes 密度
	// 门零介入（CacheHiRes.densityFor/shouldIntercept，tick 早退连扫描都不
	// 走），blur 恒等于写入基值 8。旧样式款（基值 6）原在 TouchGlowCache
	// HiResTest 测试节 6，现只留样式无关的「blur 恒基值」不变量；新样式的
	// 绝对基值钉在本用例。对现状红：写的是旧黄色，橙形计数恒 0
	public function test_bag_cell_new_style_base_blur_at_k1() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, 1.0);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		for (round in 0...20) {
			sweepRound(rig.stage, cache);
			Assert.equals(1, bagGlowCount(cellA), "k=1 第 " + (round + 1) + " 轮：橙形高亮恒一件");
			var glow = theBagGlow(cellA);
			if (glow != null) {
				Assert.floatEquals(8.0, glow.blurX, 1e-9, "k=1 第 " + (round + 1) + " 轮：blur 保持新滤镜基值 8（零介入——不缩放也不重写）");
				Assert.floatEquals(8.0, glow.blurY, 1e-9, "k=1 第 " + (round + 1) + " 轮：blurY 保持基值 8");
			}
		}
	}
}
