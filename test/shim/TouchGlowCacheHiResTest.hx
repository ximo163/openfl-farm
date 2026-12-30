package shim;

import common.Consts;
import common.view.cursor.CursorControl;
import entities.BagItem;
import mc.view.farm.ToolBar;
import mc.view.farm.toolBar.Tool_ShengChan;
import mc.view.main.cursor.Cursor;
import module.FarmApplication;
import module.FarmStage;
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
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import support.MaterialFakes;
import utest.Assert;

/**
 * TouchInputRuntime 辉光识别 × CacheHiRes 滤镜缩放**真机顺序组合**的契约
 * （// issue #437，write-tests 阶段对未修复的红）。
 *
 * 被测缺陷链（issue #437 根因，逐环节出处）：
 * 选中背包格子 → applyBagCellGlow 加 TOOL_GLOW
 * （src/shim/TouchInputRuntime.hx:190 `new GlowFilter(0xFFFF00, 1, 6, 6, 3, 1)`，
 * blur 6/6）→ 同帧 EXIT_FRAME 被 CacheHiResRuntime.scanObject 按 k 乘
 * （src/shim/CacheHiRes.hx 缩放表「GlowFilter blurX/blurY ×k」→ 6k =
 * 13.7109375）→ 下一轮复扫 indexOfGlow 只认 blurX==6 && blurY==6
 * （TouchInputRuntime.hx:1087）——不认自己缩放过的辉光 → 判「无辉光」→
 * 再加一件 → 滤镜签名变 → CacheHiRes 把整组再乘 k → 指数叠乘（issue 表：
 * 复扫 6 → blur 854、复扫 7 → 1952，位图 ≈3.4GB）→ 格子变黑 + 真机闪退；
 * 换选摘除同因失效（旧格辉光 blur 已非 6，摘不掉）。k=1 时 CacheHiRes
 * 密度门零介入（CacheHiRes.densityFor）不触发——html5 绿、真机才爆，
 * 两 shim 各自的既有单测都只测自己所以全绿。
 *
 * 为什么是接线级组合测试（既有测试的缺口）：CacheHiResWiringTest 只驱动
 * CacheHiRes（阴影幂性），TouchInputWiringTest 只驱动 TouchInput（点击
 * 合成）——缺陷长在两 shim 的**同帧交互**里。本文件按真机帧序组合：
 * 每帧 = stage 派发 ENTER_FRAME（TouchInputRuntime.onEnterFrame 复扫心跳，
 * CURSOR_SWEEP_FRAMES = 10，TouchInputRuntime.hx:185/:535）+ cache.tick()
 * （CacheHiResRuntime 的 EXIT_FRAME 动作本体，install 的监听就是调它；
 * 显式 k 只能走实例面——CacheHiResWiringTest 同款驱动）。
 *
 * 期望值与判据出处：
 * - k = 2.28515625 = 2340/1024（// issue #437 原文真机密度；#328 同口径，
 *   PlayerBox.rasterScale() 同公式）；
 * - 13.7109375 = 6 × k（TOOL_GLOW blur 6 × 缩放表——工具栏/牧场面的
 *   对账值；背包面在 #452 后不再是 TOOL_GLOW，不用此值，见下）；
 * - 11.42578125 = 5 × k；阴影锚 new DropShadowFilter(5, 45, 0, 0.6, 5, 5)
 *   // legacy/decompiled/main3_v_221/scripts/com/qzone/qui/styles/Style.as:164
 *   （CacheHiResWiringTest 同锚）；
 * - 255 上限：openfl 9.5.2 GlowFilter.hx:84/:91、DropShadowFilter.hx:86/:92、
 *   BlurFilter.hx:75/:82 文档「Valid values are 0 to 255」（BevelFilter 无
 *   此文档，不钉——留给 implement 裁决）；457.03125 = 200 × k（封顶触发
 *   值）、228.515625 = 100 × k（界内精确值）；
 * - 辉光观察通道按 #437 修复后的识别参数计数（color/alpha/strength/
 *   quality——即 CacheHiRes 不缩放的参数），blur 无关：修复前同参数不同
 *   blur 的叠件也计入，叠乘即现形（探针实证轨迹 2 件/blur 31.33 → 7 件/
 *   1952.37，与 issue 表逐轮一致）；
 * - 牧场光标链：Cursor.setCursor("Cursor_ShengChan")
 *   （mc/view/main/cursor/Cursor.hx:70）→ ViewControl 总线 CURSOR →
 *   TouchInputRuntime.onPastureCursorSet → applyPastureHighlightIn
 *   （TouchInputRuntime.hx:1044）→ 候选键 "Cursor_ShengChan"→
 *   ["Tool_ShengChan"]（TouchPastureFeedbackModel.hx:270-274）。
 *
 * 修复形态约束（issue 修复要求，测试按此钉）：
 * 1. 辉光识别只比 CacheHiRes 不缩放的参数（不比 blur）——三写点共用
 *    （背包格 TouchInputRuntime.hx:910 / 农场钮态 :976 / 牧场钮 :1044）；
 * 2. 读改写不得把缩放值当新基值（CacheHiRes 须能取回未缩放基值）；
 * 3. 缩放后 blur 上限 255。
 *
 * —— #452 背包格高亮换滤镜（changed for #452，与 issue 指令的偏差说明）——
 * // issue #452 现象 1（选中种子的高亮不明显——黄边在染绿的背包底板上
 * 对比弱）：背包格高亮从 TOOL_GLOW 换成专用滤镜 GlowFilter(0xFF6600, 1,
 * 8, 8, 6, 1, true)（橙色=游戏价格文字色、inner 画在格内不染邻格、blur
 * 8/strength 6 明显更宽）；工具栏按钮与牧场钮仍用 TOOL_GLOW（issue 原文
 * 「不动」）。识别与写入同改（issue 指令）：背包写点按新滤镜参数识别，
 * 仍不比 blur（CacheHiRes 已把 8 乘成 8k）、仍走 baseFiltersFor 读未缩放
 * 基值——#437 的两条修复要求在 #452 新滤镜下不变。
 * issue 测试节指令本文件「黄色、strength 3、blur 6」断言原地改新参数；
 * 流水线规则不许（旧用例原地改成新行为断言 = 该用例在未修复实现上失败，
 * 与「旧测试保持绿」的核验冲突）。按规则的处理：本文件背包面四用例
 * （测试节 1/2/3/6）**移除对旧样式的断言**（黄色形计数、blur 6/6k 对账
 * 值——那是对 #452 有意改变的行为的断言），#437 回归不变量改以
 * **样式无关**形态保留（GlowFilter 总件数、blur 跨轮恒定——修复前后都
 * 成立，且叠乘/残留缺陷照样现形）；新样式的参数钉全部进新文件
 * test/shim/TouchBagGlowStyleTest.hx（新用例、对未修复实现红）。牧场
 * （测试节 4）与封顶（测试节 5）断言不动——TOOL_GLOW 在那两面不变。
 *
 * eval 基建沿用已验配方（各 helper 头注标出处）：makeStage 照搬
 * TouchInputWiringTest（真 Stage 类布局空实例 + 逐层构造体字段补齐）；
 * 牧场工具栏空实例壳照 TouchListScrollWiringTest TileList 先例；
 * MaterialLib 假域走 support.MaterialFakes。修复前必红纪律：六用例五面
 * 红（20 轮叠乘 / 换选残留 / 阴影被拖乘 / 牧场叠乘 / 255 上限），k=1 面
 * 按 issue 明文「k = 1 的现有行为不变」恒绿（它是回归钉不是缺陷钉，
 * 修复前后都必须绿）。
 */
class TouchGlowCacheHiResTest {
	// 2340/1024（// issue #437 真机密度；PlayerBox.rasterScale() 同公式）
	static final K:Float = 2.28515625;

	// 复扫心跳周期（TouchInputRuntime.hx:185 CURSOR_SWEEP_FRAMES）：
	// 一轮复扫 = 10 帧 ENTER_FRAME
	static final SWEEP_FRAMES:Int = 10;

	// eval 按引用收模块（MaterialFakes 类头注）：root 包符号类零静态引用
	// 不进编译表，Type.resolveClass 得 null → Tool_ShengChan ctor 的
	// getMaterial("ShengChanButton")（Tool_ShengChan.hx:17）回 null →
	// addChild(null) 抛 #2007。静态锚把 ShengChanButton 拉进表
	static var anchor:Array<Class<Dynamic>> = [ShengChanButton];

	public function new() {}

	// —— 观察通道 ——

	// TOOL_GLOW 形判定：只认 CacheHiRes 不缩放的参数
	// （TouchInputRuntime.hx:190：color 0xFFFF00 / alpha 1 / strength 3 /
	// quality 1），blur 无关——#437 修复后的识别口径。修复前同参数不同
	// blur 的叠件也计入（这正是缺陷本身）
	private static function isToolGlowShaped(filter:BitmapFilter):Bool {
		if (!Std.isOfType(filter, GlowFilter)) {
			return false;
		}
		var glow:GlowFilter = cast(filter, GlowFilter);
		return glow.color == 0xFFFF00 && glow.alpha == 1 && glow.strength == 3 && glow.quality == 1;
	}

	// 辉光件数（观察通道；get_filters 对 null 回新空数组，无 null 面）
	private static function glowCount(obj:DisplayObject):Int {
		var n:Int = 0;
		for (filter in obj.filters) {
			if (isToolGlowShaped(filter)) {
				n++;
			}
		}
		return n;
	}

	// 恰好一件辉光时取它，零件/多件回 null（多件即缺陷态，交给 count
	// 断言报红、不在 blur 断言上 null 崩）
	private static function theGlow(obj:DisplayObject):GlowFilter {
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

	// 首个阴影的 blurX（本文件阴影始终恰一件，首取即它；无阴影回 -1
	// 落进 floatEquals 报红）
	private static function shadowBlurX(obj:DisplayObject):Float {
		for (filter in obj.filters) {
			if (Std.isOfType(filter, DropShadowFilter)) {
				return cast(filter, DropShadowFilter).blurX;
			}
		}
		return -1.0;
	}

	// 稳态断言：辉光恒一件、blur 恒 6k（issue 测试节「glow 恒等于 1，
	// blur 恒为 6k」）——工具栏/牧场面观察通道（#452 后仍 TOOL_GLOW）
	private static function assertSteadyGlow(obj:DisplayObject, label:String):Void {
		Assert.equals(1, glowCount(obj), label + "：辉光恒一件（识别不得依赖 blur——CacheHiRes 已把 6 乘成 6k）");
		var glow:GlowFilter = theGlow(obj);
		if (glow != null) {
			Assert.floatEquals(13.7109375, glow.blurX, 1e-6, label + "：blurX 恒为 6k = 13.7109375，不再翻倍");
			Assert.floatEquals(13.7109375, glow.blurY, 1e-6, label + "：blurY 恒为 6k = 13.7109375");
		}
	}

	// —— 背包面观察通道（changed for #452：样式无关）——
	// #452 把背包格高亮换成专用滤镜（参数钉在 TouchBagGlowStyleTest），本文件
	// 的背包面用例只钉 #437 回归不变量的**样式无关**形态——GlowFilter 总件数
	// 与 blur 跨轮恒定：背包格上的 GlowFilter 只有本层高亮一种（游戏侧无
	// 写入方，TouchInputRuntime.hx:1213-1223 串扰核实注），件数与叠乘缺陷
	// 一一对应，与滤镜参数无关；修复前后都成立，是回归钉不是新行为断言

	// GlowFilter 总件数（不分参数形；get_filters 对 null 回新空数组，无
	// null 面）
	private static function glowFilterCount(obj:DisplayObject):Int {
		var n:Int = 0;
		for (filter in obj.filters) {
			if (Std.isOfType(filter, GlowFilter)) {
				n++;
			}
		}
		return n;
	}

	// 恰好一件 GlowFilter 时取它，零件/多件回 null（多件即缺陷态，交给
	// count 断言报红、不在 blur 断言上 null 崩）——供跨轮 blur 恒定性观察
	private static function theAnyGlow(obj:DisplayObject):GlowFilter {
		var found:GlowFilter = null;
		for (filter in obj.filters) {
			if (Std.isOfType(filter, GlowFilter)) {
				if (found != null) {
					return null;
				}
				found = cast(filter, GlowFilter);
			}
		}
		return found;
	}

	// —— 驱动：真机帧序 ——

	// 一帧 = TouchInputRuntime 的 ENTER_FRAME 心跳（第 10 帧触发
	// sweepScene 复扫）+ 同帧 CacheHiRes 的 EXIT_FRAME 扫描动作（真机
	// 帧序 ENTER_FRAME → … → EXIT_FRAME，CacheHiResRuntime.install 的
	// 监听体就是 tick()）
	private static function frame(stage:Stage, cache:CacheHiResRuntime):Void {
		stage.dispatchEvent(new Event(Event.ENTER_FRAME));
		cache.tick();
	}

	// 一轮复扫 = CURSOR_SWEEP_FRAMES 帧（TouchInputRuntime.hx:185）
	private static function sweepRound(stage:Stage, cache:CacheHiResRuntime):Void {
		for (i in 0...SWEEP_FRAMES) {
			frame(stage, cache);
		}
	}

	// —— eval 基建（配方出处见各段注）——

	// 真 Stage 类布局空实例 + 逐层构造体字段补齐——TouchInputWiringTest.
	// makeStage 同款（该文件类头「eval 舞台替身」节的论证照搬：Sprite 冒充
	// 会在 mouseX 读 __mouseX 处 VM 级崩死，真构造 eval 建不出 window）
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
	 // :892-901）、m_layers；_view 使 farmView getter 命中 FarmStage。
	 // TouchInputWiringTest 的 buildFarmRig 同款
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
	// Std.isOfType(child, PackItem) 命中，TouchInputRuntime.hx:869）：
	// addChild 触发 ADDED → init()（此时 data 为 null 走空支），随后注入
	// _data——bagCellMatches 读 _type/_cId（TouchInputRuntime.hx:915，
	// 判据表由 TouchBagHighlightTest 钉死）
	private static function makeCell(bag:Sprite, type:Int, cId:Int):PackItem {
		var cell:PackItem = new PackItem(0);
		bag.addChild(cell);
		Reflect.setField(cell, "_data", new BagItem({type: type, cId: cId, amount: 16}));
		return cell;
	}

	// —— issue #437 测试节逐面 ——

	// 测试节 1：「选择一个格子，『复扫 → CacheHiRes 扫描』交替 20 轮：
	// glow 恒等于 1，blur 恒为 6k」。选中走真机写点形态（MyBagView.
	// onChildClick 的 setCursor 第二参，TouchInputRuntime.hx:889-891 注）。
	// #437 修复前红：第 1 轮起 indexOfGlow 不认被缩放的辉光 → 叠成 2 件、
	// 整组再乘（探针实证 2/31.33 → 3/71.60 → … → 7/1952.37，与 issue 表
	// 一致）——本用例是该缺陷的回归钉，修复前后都必须绿。
	// changed for #452: 移除对旧样式的断言（黄形计数、glow blur 基值 6 与
	// 稳态 6k 对账值——#452 有意把背包格高亮换成专用滤镜 GlowFilter(0xFF6600,
	// 1, 8, 8, 6, 1, true)，样式断言随行为变更失效；issue 测试节指令原地改
	// 新参数与流水线「旧测试保持绿」核验冲突，故新样式的参数钉进新用例
	// shim.TouchBagGlowStyleTest.test_bag_cell_new_style_stays_single_at_device_rate）。
	// 保留的 #437 回归不变量改以样式无关形态：GlowFilter 总件数恒 1（识别
	// 认不出自己的高亮会每 10 帧叠一枚，件数与缺陷一一对应）、blur 跨轮
	// 恒定（再乘 k 的叠乘路径现形）——与滤镜参数无关，修复前后都成立
	public function test_bag_cell_glow_stays_single_at_device_rate() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		Assert.equals(1, glowFilterCount(cellA), "选中即加一件高亮辉光");
		var blurAnchor:Float = 0.0;
		var anchored:Bool = false;
		for (round in 0...20) {
			sweepRound(rig.stage, cache);
			Assert.equals(1, glowFilterCount(cellA), "背包格第 " + (round + 1) + " 轮：高亮辉光恒一件（识别认不出自己的高亮 → 每 10 帧叠一枚，#437 复发形态）");
			// blur 跨轮恒定：首扫后辉光已被 CacheHiRes 乘成 基值×k（样式无关——
			// 值本身不钉，#452 换样式基值 6→8 不牵连）；读改写把缩放值当新基
			// 值再乘的路径每轮翻倍，此处即红。绝对值钉（新样式 8k = 18.28125）
			// 在新用例 TouchBagGlowStyleTest
			var glow:GlowFilter = theAnyGlow(cellA);
			if (glow != null) {
				if (!anchored) {
					blurAnchor = glow.blurX;
					anchored = true;
				} else {
					Assert.floatEquals(blurAnchor, glow.blurX, 1e-6, "背包格第 " + (round + 1) + " 轮：blur 跨轮恒定，不再翻倍（#437：读改写不得把缩放值当新基值）");
				}
			}
		}
	}

	// 测试节 2：「换选另一个格子：旧格辉光被摘除，新格恰好一件」。#437
	// 修复前红：旧格辉光 blur 已被乘成 6k ≠ 6，indexOfGlow 认不得 →
	// matches(false) == glowIndex>=0(false) 幂等短路早退，一件都摘不掉
	// （缺陷的「取消选中失灵」面）。换选前先跑一轮——辉光缩放到位后摘除
	// 才是缺陷路径（首扫前立刻换选连修复前都绿，测不到）。
	// changed for #452: 移除对旧样式的断言（黄形计数与「blur = 6k」对账
	// 值——背包格高亮样式被 #452 有意改变；新样式下的换选移位钉进新用例
	// shim.TouchBagGlowStyleTest.test_bag_cell_selection_switch_moves_new_style_glow）。
	// 保留的 #437 回归不变量改以样式无关形态：旧格 GlowFilter 件数归零
	// （摘除对已缩放 blur 的高亮必须认得它——不得比 blur）、新格恒一件且
	// blur 跨轮恒定——修复前后都成立
	public function test_bag_selection_switch_moves_the_single_glow() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		var cellB = makeCell(rig.bag, 1, 3);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		sweepRound(rig.stage, cache);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,3");
		sweepRound(rig.stage, cache);
		Assert.equals(0, glowFilterCount(cellA), "换选后旧格辉光必须被摘除（对已缩放 blur 的识别——不得比 blur）");
		Assert.equals(1, glowFilterCount(cellB), "新格恰好一件高亮辉光");
		var glowB = theAnyGlow(cellB);
		var blurAnchorB:Float = (glowB == null ? 0.0 : glowB.blurX);
		// 继续复扫：旧格不回弹、新格不叠乘、blur 不再翻倍
		sweepRound(rig.stage, cache);
		sweepRound(rig.stage, cache);
		Assert.equals(0, glowFilterCount(cellA), "后续复扫旧格不回弹");
		Assert.equals(1, glowFilterCount(cellB), "换选后第 3 轮：新格高亮辉光恒一件（识别不得依赖 blur——CacheHiRes 已把基值乘成 k 倍）");
		var glowB2 = theAnyGlow(cellB);
		if (glowB2 != null) {
			Assert.floatEquals(blurAnchorB, glowB2.blurX, 1e-6, "换选后第 3 轮：blur 跨轮恒定，不再翻倍");
		}
	}

	// 测试节 3：「格子另带一个可缩放滤镜：辉光增删后，该滤镜的 blur 不变
	// （保持其被缩放后的值 5k = 11.42578125）」。修复前红：辉光增删改变
	// 整组签名 → CacheHiRes 把读回的缩放值当新基值整组再乘（探针实证阴影
	// 26.11 → 59.66 → 136.34 → 311.57，每轮 ×k）——issue 修复要求 2（读改写
	// 不得把缩放值当新基值）的行为钉。增段（辉光加入）+ 删段（换选摘除）
	// 都钉。
	// changed for #452: 移除对旧样式的断言（黄形计数——背包格高亮样式被
	// #452 有意改变）；本面钉的是「读改写不把缩放值当新基值」与「高亮增删
	// 本身成立」，两者本就样式无关（阴影对账值 5k 是 DropShadow 的值、与高
	// 亮滤镜参数无关），观察通道改 GlowFilter 总件数。游戏侧悬停滤镜（真锚
	// ColorMatrix 提亮）与高亮增删的共在面按 issue #452 测试节第 3 条在新
	// 用例 TouchBagGlowStyleTest.test_bag_cell_hover_filter_survives_glow_add_remove 钉
	public function test_bag_cell_other_scalable_filter_not_rescaled_by_glow_writes() {
		var rig = buildFarmRig();
		var cellC = makeCell(rig.bag, 1, 2); // 选中格（另带阴影）
		var cellD = makeCell(rig.bag, 1, 3); // 换选目标
		// 弹窗阴影同款锚（// Style.as:164，CacheHiResWiringTest 同源）
		cellC.filters = [new DropShadowFilter(5, 45, 0, 0.6, 5, 5)];
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, K);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		// 增段：辉光加入后每轮复扫，阴影保持首扫缩放值 5k
		for (round in 0...3) {
			sweepRound(rig.stage, cache);
			Assert.floatEquals(11.42578125, shadowBlurX(cellC), 1e-6,
				"增段第 " + (round + 1) + " 轮：辉光写入不得把阴影当新基值再乘（保持 5k）");
			Assert.equals(1, glowFilterCount(cellC), "增段第 " + (round + 1) + " 轮：高亮辉光恒一件（识别认不出自己的高亮 → 每 10 帧叠一枚，叠乘即改写整组签名）");
		}
		// 删段：换选摘除辉光，阴影保持 5k
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,3");
		sweepRound(rig.stage, cache);
		Assert.equals(0, glowFilterCount(cellC), "删段：摘除后无高亮辉光");
		Assert.floatEquals(11.42578125, shadowBlurX(cellC), 1e-6, "删段：阴影保持 5k，不被当新基值叠乘");
		sweepRound(rig.stage, cache);
		sweepRound(rig.stage, cache);
		Assert.floatEquals(11.42578125, shadowBlurX(cellC), 1e-6, "后续复扫仍不叠乘");
	}

	// 测试节 4：「牧场工具栏按钮同 20 轮」。牧场高亮写点
	// applyPastureHighlightIn（TouchInputRuntime.hx:1044）与背包格同款
	// indexOfGlow 判定、同款缺陷；驱动走真机牧场通道（Cursor.setCursor →
	// ViewControl CURSOR → onPastureCursorSet，键映射见类头注）。修复前
	// 红：探针实证每轮 +1 件辉光（2 → 7）。
	// Tool_ShengChan ctor 取素材符号（Tool_ShengChan.hx:17）——MaterialLib
	// 假域走 support.MaterialFakes（锚进 eval 编译表见类头 anchor 注；
	// 红路径中断时 reset 不达，MaterialLib 留脏至进程退出，本类后续用例
	// 无 MaterialLib 消费面）；牧场工具栏（mc.view.farm.ToolBar）eval 不可
	// 构造（ctor 重单例），空实例壳保 Std.isOfType 身份
	// （TouchListScrollWiringTest TileList 先例），复扫只读子件表
	public function test_pasture_toolbar_glow_stays_single_at_device_rate() {
		MaterialFakes.install();
		var rig = buildFarmRig();
		var toolbar = Type.createEmptyInstance(ToolBar);
		var tool = new Tool_ShengChan();
		// 空实例壳直钉子件表；再直推 stage 子表（不经 addChild——空实例
		// 壳的 ADDED 派发链无字段可走；复扫与 CacheHiRes 扫描都只读
		// __children）
		Reflect.setField(toolbar, "__children", [cast(tool, DisplayObject)]);
		@:privateAccess cast(rig.stage, DisplayObjectContainer).__children.push(cast(toolbar, DisplayObject));
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		Cursor.setCursor("Cursor_ShengChan");
		Assert.equals(1, glowCount(tool), "牧场光标选中即加一件辉光");
		var glow = theGlow(tool);
		if (glow != null) {
			Assert.floatEquals(6.0, glow.blurX, 1e-9, "基值 blur 6（TOOL_GLOW）");
		}
		var cache = new CacheHiResRuntime(rig.stage, K);
		for (round in 0...20) {
			sweepRound(rig.stage, cache);
			assertSteadyGlow(tool, "牧场钮第 " + (round + 1) + " 轮");
		}
		// MaterialFakes 纪律：用例结束归位空表（其类头注）
		MaterialFakes.reset();
	}

	// 测试节 5：「上限：base 200 → scaled 255」。缩放后的 blur 不得超过
	// openfl 值域上界（GlowFilter.hx:84/:91、DropShadowFilter.hx:86/:92、
	// BlurFilter.hx:75/:82 文档「Valid values are 0 to 255」，9.5.2 容器内
	// 核实）。BevelFilter 无该文档，不在此钉。457.03125 = 200 × k 触发
	// 封顶；228.515625 = 100 × k 界内精确不封。修复前红：现行 scaleFilter
	// 无封顶，回 457.03125
	public function test_scaled_blur_capped_at_255() {
		// 公式面（scaleFilter 是缩放公式唯一所在，scaleFilters/scanObject
		// 都经它）：Glow 封顶
		var glow = cast(CacheHiRes.scaleFilter(new GlowFilter(0xFF0000, 1, 200, 200, 3, 1), K), GlowFilter);
		Assert.floatEquals(255.0, glow.blurX, 1e-6, "Glow blurX：200 × k = 457.03125 → 封顶 255");
		Assert.floatEquals(255.0, glow.blurY, 1e-6, "Glow blurY 同封");
		// 界内值精确乘、不触碰封顶逻辑
		var glowIn = cast(CacheHiRes.scaleFilter(new GlowFilter(0xFF0000, 1, 100, 100, 3, 1), K), GlowFilter);
		Assert.floatEquals(228.515625, glowIn.blurX, 1e-6, "界内 100 × k = 228.515625 精确不封");
		// DropShadow：blur 封顶、distance 照缩放表乘不封（distance 无
		// openfl 值域文档；5 × k = 11.42578125 远离 255，两可裁决下同值）
		var shadow = cast(CacheHiRes.scaleFilter(new DropShadowFilter(5, 45, 0, 0.6, 200, 200), K), DropShadowFilter);
		Assert.floatEquals(255.0, shadow.blurX, 1e-6, "DropShadow blurX 封顶 255");
		Assert.floatEquals(255.0, shadow.blurY, 1e-6, "DropShadow blurY 封顶 255");
		Assert.floatEquals(11.42578125, shadow.distance, 1e-6, "distance 5 × k = 11.42578125 照表乘");
		// BlurFilter 同封
		var blur = cast(CacheHiRes.scaleFilter(new BlurFilter(200, 200, 1), K), BlurFilter);
		Assert.floatEquals(255.0, blur.blurX, 1e-6, "Blur blurX 封顶 255");
		// 接线面：树上对象经 scanObject 同样封顶（外来 glow——非 TOOL_GLOW
		// 形，不涉 TouchInput 复扫）
		var root = new Sprite();
		var child = new Sprite();
		child.filters = [new GlowFilter(0xFF0000, 1, 200, 200, 3, 1)];
		root.addChild(child);
		var entries:Map<DisplayObject, {sig:String, gen:Int}> = new Map();
		CacheHiResRuntime.scanObject(root, entries, K, 1);
		var scaled = cast(@:privateAccess child.__filters[0], GlowFilter);
		Assert.floatEquals(255.0, scaled.blurX, 1e-6, "scanObject 路径同样封顶 255");
	}

	// 测试节 6：「k = 1 的现有行为不变」——issue 明文的恒绿钉：k=1 时
	// CacheHiRes 密度门零介入（CacheHiRes.densityFor/shouldIntercept，
	// tick 早退连扫描都不走），辉光保持基值 blur、indexOfGlow 恒认得、
	// 恒一件。修复前后都必须绿；若修复把 k=1 路径改出行为差（多余克隆/
	// 重写），此用例即红。
	// changed for #452: 移除对旧样式的断言（黄形计数与「blur 基值 6」
	// 对账——#452 有意把背包格高亮换成专用滤镜，基值 6→8；新样式的 k=1
	// 基值钉进新用例 shim.TouchBagGlowStyleTest.test_bag_cell_new_style_base_blur_at_k1）。
	// 保留的零介入不变量改以样式无关形态：GlowFilter 总件数恒 1、blur
	// 恒等于选中后即记下的基值（k=1 下它就是写入基值，零介入＝一轮都
	// 不动）——与滤镜参数无关，修复前后都成立
	public function test_k1_combined_behavior_unchanged() {
		var rig = buildFarmRig();
		var cellA = makeCell(rig.bag, 1, 2);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var cache = new CacheHiResRuntime(rig.stage, 1.0);
		rig.ctrl.setCursor(Consts.CURSOR_STYLE_CROPSEED, "1,2");
		Assert.equals(1, glowFilterCount(cellA), "k=1 选中即加一件高亮辉光");
		// 基值锚：写入后未经任何缩放的 blur（k=1 密度门早退，tick 连扫描
		// 都不走）——值本身不钉（样式无关），零介入钉的是 20 轮后仍同值
		var glow0 = theAnyGlow(cellA);
		Assert.isTrue(glow0 != null, "选中后恰一件辉光可观察");
		var baseBlur:Float = glow0.blurX;
		for (round in 0...20) {
			sweepRound(rig.stage, cache);
			Assert.equals(1, glowFilterCount(cellA), "k=1 第 " + (round + 1) + " 轮：高亮辉光恒一件");
			var glow = theAnyGlow(cellA);
			if (glow != null) {
				Assert.floatEquals(baseBlur, glow.blurX, 1e-9, "k=1 第 " + (round + 1) + " 轮：blur 保持基值，零介入（CacheHiRes.densityFor 早退）");
			}
		}
	}
}
