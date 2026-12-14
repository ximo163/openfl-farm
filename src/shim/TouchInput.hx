package shim;

import common.Consts;
import mc.view.main.cursor.CursorLayer as PastureCursorLayer;
import module.FarmApplication;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.InteractiveObject;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import shim.TouchGestureModel.TouchGestureAction;

/**
 * shim.TouchInput —— 触屏输入适配层（// issue #231 的接线面，spec/
 * interaction-map.json 三条已批准映射的唯一实现体）。
 *
 * 为什么存在：桌面 Flash 有真指针，悬停（over/out）与点击天然成对；触屏上
 * lime/openfl 把触摸合成成鼠标事件后，按下即 over、抬起后虚拟指针停在原位
 * 不再产生 out——于是工具光标精灵一直画在最后一次触点、按钮 tooltip 点过
 * 一直挂着（issue #231 所有者 2026-12-07 真机截图现象）。本类在 stage 捕获
 * 优先位拦截原生合成链，把已批准的三条触屏映射落进游戏照译的监听器里：
 * - hover-tip / hover-detect（approved:true，所有者 2026-12-08 裁决）：
 *   悬停→长按 500ms 出 Tip、抬起/移出收 Tip、普通点击补发 out 不残留、
 *   长按吞灭配对点击。手势判定核在同包 TouchGestureModel（单测受测面），
 *   本类只做事件拦截/喂入/合成派发。
 * - hover-cursor（approved:true）：游戏自绘工具光标整层隐藏——农场与牧场
 *   两套 CursorLayer 只置层级 visible=false，层自身的工具态逻辑（换图标、
 *   跟随）照旧运行不进翻译类。
 *
 * 偏差候选点名（spec/deviations.json 由所有者代登，agent 不写 spec/）：
 * - 「悬停→长按 500ms」（hover-tip/hover-detect 两条，原版无长按手势）；
 * - 「触屏隐藏工具光标层」（hover-cursor 条，原版始终自绘光标）。
 *
 * 目标闸：install() 体整段 #if android——html5/桌面编译进本类但从不激活，
 * 行为逐字节不变（web-smoke 与 T1 场景不漂移是本单验收线）。处理函数本体
 * 不加闸：所有目标都参与类型检查，本地 html5/eval 构建能替 android 挡住
 * 常规类型错；android 专属面再由 cpp typer 全量扫描收口（handbook lessons
 * #18/#29，tools/scan_cpp_typer.sh）。
 *
 * —— 拦截设计（自决项逐条登记）——
 *
 * 1. 原生 over/out 拦截（onNativeHover，stage 捕获 + priority 1000 +
 *    stopImmediatePropagation）——两型的有效面不一样，逐条登记：
 *    - MOUSE_OVER/MOUSE_OUT（无条件吞）：原生走 Stage.__onMouse 的
 *      __dispatchStack 手排三相，stage 居捕获链头，捕获拦截有效。为什么
 *      无条件吞而不仅手势期吞：android 上每个鼠标事件都是触摸合成的产物
 *      （SDL_TOUCH_MOUSE_EVENTS），本无「悬停」可言；且抬起那一发
 *      __onMouse 里先派 MOUSE_UP、后补 over/out 过渡——手势在 MOUSE_UP
 *      入口就结帐回 IDLE，同调用的后段 over/out 过渡若按「手势期」判就
 *      漏吞，会在补发 out 之后又补一发原生 over 把刚收起的 Tip 再顶出来
 *      （真机现象 2 的翻版）。代价（登记）：android 上插硬件鼠标时 hover
 *      不可用——本单是触屏单，所有者立场「现在我们是移动端」。
 *    - ROLL_OVER/ROLL_OUT（不可拦截，穿透登记）：openfl 原生 roll 走
 *      Stage.__onMouse 的 __dispatchTarget——直接在 item 上
 *      __dispatchEvent，只 at-target，根本没有捕获阶段可走，stage 捕获
 *      监听对原生 roll 永远收不到（四型的注册保留只是未来形态的对称保险，
 *      当下对原生 roll 实际无任何拦截效果）。后果如实登记：触屏按下瞬间
 *      __onMouse 的 over/out 过渡就把原生 ROLL_OVER 送到 at-target 非捕获
 *      监听——受影响面两类：(i) hover-state 视觉（LipiSkin 悬停换帧等，
 *      该条目 approved:false、issue #231 明示不在本单范围「按现状照译
 *      不动」）；(ii) 直挂 ROLL_OVER 的 showTip 系监听（ToolBar.hx:251、
 *      ToolBoxBar.hx:165、NavigationBar 的 onToolRollOver → showTip
 *      TIP_NAME_MOUSE）——按下即出小提示，但它的 out 配对有双兜底：
 *      原地手势由本层合成 ROLL_OUT 收掉（模型抬起/移出即发 SynthOut，
 *      onToolRollOut → hideTip，ToolBar.hx:115 同款），拖动则由原生移动
 *      流收掉（按住拖动持续合成 mousemove，hit target 一变原生过渡自然
 *      补发 ROLL_OUT）——净效果「提示随按即出、随抬/随移即收」，无残留
 *      （issue 验收线「点按钮后 tooltip 不残留」达成），代价是按下期有
 *      一个瞬态提示（结构上无法避免：穿透发生在按下第一帧，而 spec
 *      「普通点击不调出 Tip」判的是整手势净效果）。hover-tip 主链
 *      （ToolTipLayer 走 stage 冒泡位 MOUSE_OVER，上条可拦截）与
 *      hover-detect 链（useCapture 监听，原生无捕获阶段本就收不到，见
 *      第 2 条）都不在这条穿透面上，三条 approved 语义不被穿透破坏。
 *      改不进：吞掉穿透要动翻译类的监听（issue 禁止）或 openfl 引擎
 *      内部（仓库外），均不可得。
 *    MOUSE_DOWN/MOUSE_MOVE/MOUSE_UP/CLICK 一律放行（press/drag/move-track/
 *    click 语义原样，只是 down/move/up 顺路喂模型）。
 *
 * 2. 合成事件形态（按 openfl 原生同构，让照译的监听器无感）：
 *    - MOUSE_OVER/MOUSE_OUT：在按下命中的子目标上 dispatchEvent（3 相：
 *      祖先捕获→at-target→冒泡到 stage）——ToolTipLayer 在 stage 冒泡位
 *      收 MOUSE_OVER 出 Tip（ToolTipLayer.hx:123）、在组件本体收 ROLL_OUT
 *      收 Tip（:64/:132），事件 target 载荷恒为模型钉死的按下目标（over/
 *      out 配对同对象，否则监听器收不到、Tip 残留——TouchGestureModel 类头
 *      「目标钉死」节）。
 *    - ROLL_OVER/ROLL_OUT：命中链上祖先-or-self（含叶子）逐层各一发完整
 *      捕获→at-target 派发，target=item、外层→内层、无 hasEventListener
 *      短路（依据见 synthRoll 行内注三条核实）。为什么必须逐层且无短路：
 *      openfl 捕获监听有两个结构性死点（at-target 期 capture 监听永不
 *      触发；hasEventListener 捕获/非捕获混记一表无法分流），且「有意义
 *      的 target」常常不是命中叶子——作物覆盖的地块上叶子是 __crop__
 *      素材实例，原版悬停出作物详情（FarmLandsView.hx:247-248 捕获链、
 *      spec hover-detect 条「父级捕获监听照译后自然收到」）靠的是打在
 *      LandItemRender 本体上那一发的捕获路径，而它没有任何 ROLL 监听，
 *      短路一跳过整链死亡（review-impl 驳回实证链的完整版）。非捕获
 *      监听同样各就其位：各层 at-target 收到 target=item 的一发，与
 *      Flash 原版「新进/新出的每个祖先-or-self 各收一发」逐字同构。
 *      多重触发登记：捕获监听对单次 over/out 收到逐层各发、各发 target
 *      不同——这个多重性就是 Flash 原生 roll 的多重性（进嵌套链每个
 *      新进对象各带完整捕获派发），原版 handler 的 target.name 过滤
 *      正是为这层多重性存的（FarmLandsView/PersonInfo 都按 target.name
 *      准入，非命名的派发被原样丢弃）。
 *    - 坐标载体：localX/localY 按派发对象 globalToLocal(触点)，openfl
 *      dispatchEvent 会从 local 反算 stageX/stageY——ToolTipLayer.setPosition
 *      读 stageX/stageY 锚 Tip 位置，值与原生同形（触点）。
 *
 * 3. 点击吞灭（onTouchClick）：模型武装位（长按出过 Tip）对 CLICK 到达时
 *    一次性消费；吞的手段＝stage 捕获优先位 stopImmediatePropagation，
 *    整条派发路径在到达任何业务监听前终止——长按看地块详情松手不会顺带
 *    收获/播种（issue #231 硬要求）。openfl 的 CLICK 紧跟 MOUSE_UP 同发
 *    （__onMouse clickType 段），时序天然正确。
 *
 * 4. m_synthesizing 闸：自产 over/out 也走 stage 捕获，会被自家
 *    onNativeHover 拦截——派发期间置位放行（openfl 派发是同步单线程，
 *    原生事件不可能在派发中间插入，闸不会误放外来事件）。
 *
 * —— 光标层隐藏的取法（自决项）——
 * 农场：getLayerByName(Consts.LAYER_CURSOR)（issue 指定通道，RefreshButton
 * 取 LAYER_TOPMOST 同款写法，FarmStage 建层时 name 即 Consts.LAYER_CURSOR，
 * FarmStage.hx:229→:34）。牧场：Master2.addCursorLayer（Master2.hx:347-351）
 * 原样是局部变量 addChild、无名字登记，按类型扫显示树取
 * mc.view.main.cursor.CursorLayer 实例。两套光标层的翻译代码都只拨子剪辑
 * visible、从不写层自身 visible，层级隐藏后不会再被翻回来。复扫时机：
 * install 时一次 + ENTER_FRAME 每 10 帧一次——牧场层随 Master2 模块晚装载
 * 而来，农场/牧场层都可能在场景重建时换新实例，周期复扫对重建不敏感
 * （一次全树遍历 ~每 0.4s，与渲染一次的开销同量级，可忽略）。
 *
 * —— 实现参数登记（issue #231：移动容差是 agent 自决项）——
 * TOLERANCE_PX = 12 逻辑舞台单位。推导：android 上逻辑视口重映射为
 * 1024 宽（shim.PlayerBox）、典型 1080p 机窗缩放约 2.29 物理px/单位，
 * Android ViewConfiguration 触摸 slop（8dp，420dpi 下约 21 物理px）折
 * 约 9 单位，再给 500ms 按住期的指抖留 ~30% 余量取 12（约 1.7mm）；远
 * 小于地块宽（FarmLandsView ITEM_WIDTH = 204×0.75 = 153 单位），钉死的
 * 按下目标与视觉上「按的那块」不会错位。阈值 500ms 的出处是 spec
 * interaction-map.json hover-tip 条原文，登记在 TouchGestureModel。
 */
class TouchInput {
	/** 移动容差（逻辑舞台单位，取值推导见类头「实现参数登记」节）。 */
	public static final TOLERANCE_PX:Float = 12;

	// 光标层复扫周期（ENTER_FRAME 帧数）：~0.4s@24fps，见类头「光标层隐藏的取法」
	private static inline var CURSOR_SWEEP_FRAMES:Int = 10;

	// install 幂等闸（RefreshButton.install 同款模式）
	private static var m_installed:Bool = false;

	private static var m_app:FarmApplication;

	private static var m_stage:Stage;

	private static var m_model:TouchGestureModel;

	// down→up 之间为 true：喂合成事件 buttonDown 位用（原生同形：按住期间
	// 合成的 over/out 带 buttonDown=true，抬起后的为 false）
	private static var m_gestureActive:Bool = false;

	// 自产事件派发期间置位（见类头拦截设计第 4 条）
	private static var m_synthesizing:Bool = false;

	// 触点最新舞台坐标（合成事件的坐标载体）
	private static var m_lastX:Float = 0;
	private static var m_lastY:Float = 0;

	// 光标层复扫倒计帧
	private static var m_sweepCountdown:Int = 0;

	/**
	 * 挂载 hook：FarmApplication.startup 末尾一行调（shim.RefreshButton.install
	 * 同款位置与幂等模式，// issue #231 唯一接线点）。非 android 目标整段
	 * 编译为空函数，行为不变。
	 */
	public static function install(app:FarmApplication):Void {
		#if android
		if (m_installed == true) {
			return;
		}
		if (app == null || app.farmView == null) {
			return;
		}
		var stage:Stage = app.farmView.stage;
		if (stage == null) {
			return;
		}
		m_installed = true;
		m_app = app;
		m_stage = stage;
		m_model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, TOLERANCE_PX);
		m_gestureActive = false;
		m_synthesizing = false;
		m_sweepCountdown = CURSOR_SWEEP_FRAMES;
		m_lastX = 0;
		m_lastY = 0;
		// 原生合成链：down/move/up 喂模型、click 过吞灭闸——捕获 + 最高优先，
		// 抢在一切业务监听（含 CursorLayer/ToolTipLayer 的 stage 监听）之前
		m_stage.addEventListener(MouseEvent.MOUSE_DOWN, onTouchDown, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_MOVE, onTouchMove, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_UP, onTouchUp, true, 1000);
		m_stage.addEventListener(MouseEvent.CLICK, onTouchClick, true, 1000);
		// 原生 over/out 拦截注册（类头拦截设计第 1 条）：MOUSE 两型真吞，
		// ROLL 两型对原生无拦截效果（native 无捕获阶段），保留仅作对称保险
		m_stage.addEventListener(MouseEvent.MOUSE_OVER, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.ROLL_OVER, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_OUT, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.ROLL_OUT, onNativeHover, true, 1000);
		// 心跳（长按到点判定）+ 光标层周期复扫
		m_stage.addEventListener(Event.ENTER_FRAME, onEnterFrame);
		hideCursorLayers();
		#end
	}

	// —— 原生事件入口（stage 捕获优先位）——

	// 按下：喂模型（target=命中子目标，stageX/Y=逻辑视口触点），MOUSE_DOWN
	// 本身放行（press/drag 语义原样）
	private static function onTouchDown(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		m_lastX = param1.stageX;
		m_lastY = param1.stageY;
		m_model.onDown(param1.stageX, param1.stageY, param1.target, As3.getTimer());
		m_gestureActive = true;
		pump();
	}

	// 移动：喂模型（容差/移出判定），MOUSE_MOVE 本身放行（拖动滚动、Tip 跟随）
	private static function onTouchMove(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		m_lastX = param1.stageX;
		m_lastY = param1.stageY;
		m_model.onMove(param1.stageX, param1.stageY, As3.getTimer());
		pump();
	}

	// 抬起：喂模型后先结 m_gestureActive（随后合成 out 的 buttonDown=false，
	// 与原生「抬后的 out」同形），MOUSE_UP 本身放行
	private static function onTouchUp(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		m_lastX = param1.stageX;
		m_lastY = param1.stageY;
		m_model.onUp(As3.getTimer());
		m_gestureActive = false;
		pump();
	}

	// CLICK：吞灭闸（长按配对的那一发点击在此消失，openfl 的 CLICK 紧跟
	// MOUSE_UP 派发，时序天然在吞灭武装之后）
	private static function onTouchClick(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		if (m_model.consumeClickSuppression()) {
			param1.stopImmediatePropagation();
		}
	}

	// 原生合成 over/out 拦截（类头拦截设计第 1 条：有效吞面只有 MOUSE 两
	// 型，ROLL 两型原生不走捕获、此处对它们实际收不到）；m_synthesizing
	// 闸放行自产事件
	private static function onNativeHover(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		param1.stopImmediatePropagation();
	}

	// 心跳：按住不动时到点判定全靠它（24fps 下最坏 ~42ms 迟到，spec「约
	// 500ms」内；各事件入口的到点复检兜底帧饿），顺带光标层周期复扫
	private static function onEnterFrame(param1:Event):Void {
		m_model.tick(As3.getTimer());
		pump();
		m_sweepCountdown--;
		if (m_sweepCountdown <= 0) {
			m_sweepCountdown = CURSOR_SWEEP_FRAMES;
			hideCursorLayers();
		}
	}

	// —— 合成派发（模型指令 → 显示树事件）——

	// 喂完模型的统一收账：drainActions 按发生序派发。派发序对齐原生过渡
	// （MOUSE_OUT → ROLL_OUT 们；ROLL_OVER 们 → MOUSE_OVER，openfl
	// Stage.__onMouse 同序）
	private static function pump():Void {
		var actions:Array<TouchGestureAction> = m_model.drainActions();
		if (actions.length == 0) {
			return;
		}
		m_synthesizing = true;
		// 无异常护栏：唯一的运行目标 android（cpp）上，游戏监听器里抛的异常
		// 被 openfl EventDispatcher.__dispatchEvent 的逐监听器 try/catch 吞掉
		//（cpp 分支静默），到不了本层——m_synthesizing 不会被中途卡死；
		// 其余目标 install 是空函数，本函数不可达
		for (action in actions) {
			switch (action) {
				case SynthOver(target):
					var hit:InteractiveObject = asInteractive(target);
					if (hit == null) {
						continue;
					}
					synthRoll(hit, MouseEvent.ROLL_OVER);
					synthMouse(hit, MouseEvent.MOUSE_OVER);
				case SynthOut(target):
					var hit:InteractiveObject = asInteractive(target);
					if (hit == null) {
						continue;
					}
					synthMouse(hit, MouseEvent.MOUSE_OUT);
					synthRoll(hit, MouseEvent.ROLL_OUT);
			}
		}
		m_synthesizing = false;
	}

	// 模型的 target 载荷只在 wiring 侧是显示对象（单测喂匿名对象令牌）；
	// 非显示目标直接弃单——没有可走的派发路径，静默优于抛错
	private static function asInteractive(target:Dynamic):InteractiveObject {
		if (Std.isOfType(target, InteractiveObject)) {
			return cast target;
		}
		return null;
	}

	// MOUSE_OVER/MOUSE_OUT：在命中子目标上 3 相派发（类头拦截设计第 2 条）
	private static function synthMouse(hit:InteractiveObject, type:String):Void {
		var local:Point = hit.globalToLocal(new Point(m_lastX, m_lastY));
		var event:MouseEvent = new MouseEvent(type, true, false, local.x, local.y, null, false, false, false, m_gestureActive, 0);
		hit.dispatchEvent(event);
	}

	// ROLL_OVER/ROLL_OUT 合成：命中链上祖先-or-self（含叶子）逐层各一发
	// 完整捕获→at-target 派发，target=item、外层→内层（类头拦截设计第
	// 2 条），无条件、无 hasEventListener 短路。openfl 原生合成的短路不
	// 能照抄，依据三条（逐条核实）：
	// 1. openfl 的 __dispatchEvent 里 at-target 期 capture 监听永不触发
	//    （listener.useCapture == capture 判定）——useCapture=true 的祖先
	//    监听（FarmLandsView.hx:247-248 地块悬停出 LandInfoTip 的唯一入口、
	//    PersonInfo.hx:177-178）只能靠「打在它们下方某子孙上的一发」的
	//    捕获路径收到 roll。
	// 2. 那个「有意义的 target」经常不是命中叶子：作物/地块素材是可交互
	//    子孙（整条地块子树无任何 mouseChildren=false，legacy 原文核实），
	//    作物覆盖的地块上命中叶子是 __crop__ 符号实例（Crop.hx:212 命名）
	//    ——叶子那发的 target 过不了原版 onMouseEvent 的 target.name 过滤
	//    （__FarmlandItem__/__reclaim__）；原版悬停出作物详情靠的是打在
	//    LandItemRender 本体上那一发（target=LandItemRender 恰是过滤要的
	//    形态），而 LandItemRender 没有任何 ROLL 监听——hasEventListener
	//    短路一跳过它，整条 hover-detect 在作物覆盖的地块上死亡。原版
	//    Flash 桌面悬停这功能是好的，反证 Flash 逐层 roll 派发对无监听
	//    对象也发（openfl 原生 hasEventListener 短路本就偏离 Flash 语义）。
	//    review-impl 驳回处点名的「叶子上始终派发一发」就是本条判定的
	//    子集：叶子在逐层链尾，无短路逐层链必然含它。
	// 3. 无监听层的派发对非捕获监听是纯事件流空跑（无监听者触发），成本
	//    忽略；捕获监听的多重触发不比 Flash 原生复杂（Flash 进嵌套链每个
	//    新进对象各带完整捕获派发，捕获监听本就随链长次触发），原版
	//    handler 的 target.name 过滤正是为这层多重性存的。
	// 发序外层→内层与原生 __rollOutStack 压栈序一致。
	private static function synthRoll(hit:InteractiveObject, type:String):Void {
		var chain:Array<DisplayObject> = [];
		var node:DisplayObject = hit;
		while (node != null) {
			chain.unshift(node);
			node = node.parent;
		}
		for (item in chain) {
			var local:Point = item.globalToLocal(new Point(m_lastX, m_lastY));
			var event:MouseEvent = new MouseEvent(type, false, false, local.x, local.y, null, false, false, false, m_gestureActive, 0);
			item.dispatchEvent(event);
		}
	}

	// —— 光标层隐藏（hover-cursor 条）——

	// 农场经 getLayerByName（issue 指定通道）+ 牧场按类型扫显示树（类头
	// 「光标层隐藏的取法」节）。层自身的工具态逻辑不动，只压层可见性
	private static function hideCursorLayers():Void {
		if (m_app != null && m_app.farmView != null) {
			var farmCursorLayer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
			if (farmCursorLayer != null) {
				farmCursorLayer.visible = false;
			}
		}
		if (m_stage != null) {
			sweepCursorLayer(m_stage);
		}
	}

	private static function sweepCursorLayer(container:DisplayObjectContainer):Void {
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			if (Std.isOfType(child, PastureCursorLayer)) {
				cast(child, PastureCursorLayer).visible = false;
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				sweepCursorLayer(cast(child, DisplayObjectContainer));
			}
			i++;
		}
	}
}
