package shim;

import OneClickHand;
import ToolFishNet;
import ToolFishNetAll;
import ToolHand;
import ToolHoe;
import ToolInsect;
import ToolTheft;
import ToolWeed;
import common.Consts;
import events.CursorEvent;
import mc.view.main.cursor.CursorLayer as PastureCursorLayer;
import module.FarmApplication;
import module.uitools.widgets.ToolBar as FarmToolBar;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.InteractiveObject;
import openfl.display.MovieClip;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.filters.BitmapFilter;
import openfl.filters.GlowFilter;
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
 * - hover-cursor（approved:true；所有者 2026-12-20 修订，spec/
 *   interaction-map.json PR #288）——issue #231 的「整层隐藏吞掉了原版只由
 *   光标承载的选中反馈与动作动画」（#291 所有者 2026-12-19 真机反馈：点
 *   铲子没反应、铲地没动画），修订为：游戏自绘光标**常态隐藏** + 例外
 *   两条。①动作瞬间显示——农场侧非箭头工具光标在到达 stage 的 CLICK
 *   时于触点显示，播放原版点击动作段（CursorLayer.stageClick 的
 *   gotoAndPlay(2) 那一段，帧序列逐字照原版——时间轴驱动由 CursorLayer
 *   自己的 stageClick 照常做，本层只拨层可见性、不重复驱动），播完
 *   自动回隐藏不残留在最后触点；箭头光标始终隐藏。②工具选中态由工具栏
 *   按钮高亮表达——原版工具栏无选中态（ToolBar.as onToolClick 只调
 *   setCursor 换光标，不换帧不加滤镜），高亮为触屏新增视觉（取值与理由
 *   登记在下「实现参数登记」节）。判定核在同包 TouchCursorFeedbackModel
 *   （单测受测面），本类只做监听/接线/拨动。牧场 CursorLayer 的整层隐藏
 *   保持 #231 原样（issue #291：牧场另有一单跟进，本单只做农场）。
 *
 * 偏差候选点名（spec/deviations.json 由所有者代登，agent 不写 spec/）：
 * - 「悬停→长按 500ms」（hover-tip/hover-detect 两条，原版无长按手势）；
 * - 「触屏隐藏工具光标层」（hover-cursor 条，原版始终自绘光标）；
 * - 「动作瞬间显示」与「工具栏按钮高亮」（hover-cursor 条 2026-12-20
 *   修订的两条例外——原版光标常态可见、工具栏无选中态，issue #291）。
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
 * —— 光标层拨动的取法（自决项）——
 * 农场：getLayerByName(Consts.LAYER_CURSOR)（issue 指定通道，RefreshButton
 * 取 LAYER_TOPMOST 同款写法，FarmStage 建层时 name 即 Consts.LAYER_CURSOR，
 * FarmStage.hx:229→:34）。#231 时农场层是「整层常隐」；#291 改为「常态隐 +
 * 瞬显窗口开」——层 visible = TouchCursorFeedbackModel.shouldShowCursorLayer()，
 * 显示开/收两路立即拨动（CLICK 监听与 ENTER_FRAME 心跳），不等复扫；
 * 周期复扫只负责把场景重建换出的新实例拨回模型状态。层自身的工具态逻辑
 * 不动（换图标/跟随/stageClick 播动作段照旧——剪辑在隐藏期间照播：
 * openfl 的 __enterFrame 广播不判 visible，DisplayObjectContainer.hx:726
 * 全子级无条件逐层下传，与原版 Flash「visible 不冻结时间轴」同形）。
 * 牧场：Master2.addCursorLayer（Master2.hx:347-351）原样是局部变量
 * addChild、无名字登记，按类型扫显示树取 mc.view.main.cursor.CursorLayer
 * 实例，整层隐藏保持 #231 原样（#291 只做农场）。两套光标层的翻译代码
 * 都只拨子剪辑 visible、从不写层自身 visible，层级拨动不会被翻回来。
 * 复扫时机：install 时一次 + ENTER_FRAME 每 10 帧一次——牧场层随 Master2
 * 模块晚装载而来，农场/牧场层都可能在场景重建时换新实例，周期复扫对
 * 重建不敏感（一次全树遍历 ~每 0.4s，与渲染一次的开销同量级，可忽略）。
 *
 * —— 瞬显/高亮的接线选型（#291 自决项逐条登记）——
 *
 * 1. 触发监听挂 stage **非捕获**位（priority 0，CursorLayer.stageClick 同位
 *    CursorLayer.hx:148）：到达这里的 CLICK 人群与 stageClick 严格同集——
 *    点工具栏按钮的 CLICK 被 ToolBar.onToolClick 末尾的 stopPropagation
 *   （ToolBar.hx:332）挡在 stage 之外，选工具那一下原版也不播动作段
 *   （issue 已核实）；若挂捕获位会连按钮点击一起闪光（且捕获位被长按
 *    吞灭的 CLICK 走不到非捕获位——被吞的那发对本层天然「不存在」，
 *    onClick 的 suppressed 实参恒 false，模型仍按契约带该形参）。
 * 2. 光标名取 CursorControl.name（issue 指定通道，CursorControl.hx:71-73）；
 *    SET_CURSOR 在 msgCenter 上监听（CursorControl.getMsgCenter()，
 *    CursorLayer 听同一事件 CursorLayer.hx:143），装载时补喂一次现值
 *   （事件只对未来发生）。msgCenter 本体是 FarmApplication 单例（
 *    createLayerControls cast this.owner，FarmApplication implements
 *    IMsgCenter），farmView 换实例不影响已挂的监听。
 * 3. 剪辑帧号观察通道：farm 光标层的第 0 个（唯一）子件就是
 *    m_currentCursor——CursorLayer 只经 addChild(m_currentCursor)/
 *    remove() 增删子件（CursorLayer.hx:54-58/:131-137），numChildren==0
 *    即「无剪辑」哨兵。不依赖 m_currentCursor 私有字段，零翻译类改动。
 * 4. 落点：光标剪辑未必已随 MOVE 停在触点（lime 合成链 CLICK 前的 MOVE
 *    不保证）——CLICK 受理时按 cursorPositionAt 补一次定位（规则照译
 *    setPosition：CROPSEED 按自身宽高居中、其余原点落位；clip.x/y 是
 *    openfl 真属性，强类型写）。剪辑已在触点时赋值同值，幂等无害。
 * 5. 工具栏实例发现：沿用光标层同款全树遍历，按类型
 *    module.uitools.widgets.ToolBar 取（uitools 模块唯一实例，随模块
 *    容器入树 UIController.hx:158-159）。「下标→按钮实例」用符号绑定
 *    shim 类识别（ToolHand/ToolTheft/OneClickHand/ToolHoe/ToolInsect/
 *    ToolWeed/ToolFishNet/ToolFishNetAll——TOOLS 表素材经 Utils.
 *    getMaterial 反射构造就是这些类的实例，ToolBar.hx:99-111）——
 *    ToolBar._tools 是私有字段、refresh() 会重建按钮实例（ToolBar.hx:155
 *    -169），按类型即时解析对重建不敏感，且不往 ToolBar.hx 加一行代码
 *   （issue 边界）。高亮/去高亮随复扫重施 + SET_CURSOR 即施。
 *
 * —— 实现参数登记（#291 自决项，取值与理由）——
 *
 * - FLASH_TIMEOUT_MS = 2000：瞬显窗口的超时安全网（帧回 1 信号因故永不
 *   出现时的收口，如剪辑卡住）。推导：须盖过最长动作段——农场全部已注册
 *   光标剪辑第 1 帧帧脚本都是 stop()（farmui_full_v_40/scripts/Cursor*.as
 *   与 water_ui_v_0/scripts/CursorFishNet{,All}.as 逐个核过），最长动作段
 *   是 CursorWater 24 帧@24fps≈1000ms（swf.xml:60226 frameCount=24；
 *   其余 CursorHoe 10 帧、Hook/Pesticide 8 帧、Insect/Weed 6 帧、
 *   FishNet/FishNetAll 4 帧），取 2 倍余量 2000ms——帧正常时帧回 1 即收，
 *   超时只兜病态，正常路径下不参与判断。
 * - 工具栏按钮高亮样式 = GlowFilter(0xFFFF00, 1, 6, 6, 3, 1) 单件滤镜：
 *   黄色辉光描边。理由：(1) 选中态须在绿色草地 + 棕色土壤 + 艳色按钮的
 *   拥挤画面上可读，黄辉光与底色系错开且不依赖形状；(2) 滤镜是叠加式
 *   装饰——不排版、不动符号时间轴、不改布局尺寸，对比换帧/缩放/叠加
 *   子件是零侵入实现（openfl 9 native 经 cacheBitmap 软件管线渲染
 *   滤镜，cpp 目标可见）；(3) 写 filters 走 openfl 真属性 + BitmapFilter
 *   元素 cast（UIController.hx:123 同款），setter 内 clone 数组与脏标记
 *   自管；静按位只在状态变化时写（幂等短路，复扫不反复触发重光栅化）。
 *   工具按钮无游戏侧滤镜写入方（src/ 全树 grep：filters 写入点都不落在
 *   Tool* 按钮族上），「filters 非空 ⇔ 本层高亮」的判定无串扰。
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

	/** 动作瞬显的超时上限（毫秒，取值推导见类头「实现参数登记」节——
	 * 须盖过最长动作段 CursorWater 24 帧@24fps≈1000ms）。 */
	public static final FLASH_TIMEOUT_MS:Int = 2000;

	// 光标层复扫周期（ENTER_FRAME 帧数）：~0.4s@24fps，见类头「光标层拨动的取法」
	private static inline var CURSOR_SWEEP_FRAMES:Int = 10;

	// 工具栏按钮高亮滤镜（#291 实现参数登记见类头；setter 内 clone，复用
	// 单件安全——openfl DisplayObject.set_filters 逐件 clone 后入 __filters）
	private static final TOOL_GLOW:BitmapFilter = new GlowFilter(0xFFFF00, 1, 6, 6, 3, 1);

	// install 幂等闸（RefreshButton.install 同款模式）
	private static var m_installed:Bool = false;

	private static var m_app:FarmApplication;

	private static var m_stage:Stage;

	private static var m_model:TouchGestureModel;

	// #291 动作瞬显 + 高亮的判定核（单测受测面，test/shim/
	// TouchCursorFeedbackModelTest.hx 契约）
	private static var m_cursorFeedback:TouchCursorFeedbackModel;

	// SET_CURSOR 监听已挂标记（cursorCtrl 装载晚于 install 时由复扫补挂，
	// 见类头接线选型第 2 条）
	private static var m_cursorEventAttached:Bool = false;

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
		m_cursorFeedback = new TouchCursorFeedbackModel(FLASH_TIMEOUT_MS);
		m_cursorEventAttached = false;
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
		// #291 动作瞬显触发器：stage **非捕获**位（priority 0，CursorLayer.
		// stageClick 同位）——到达这里的 CLICK 人群与 stageClick 严格同集，
		// 点工具栏按钮的 CLICK 被 stopPropagation 挡在 stage 之外（类头接线
		// 选型第 1 条）
		m_stage.addEventListener(MouseEvent.CLICK, onTouchClickFlash, false, 0);
		// 原生 over/out 拦截注册（类头拦截设计第 1 条）：MOUSE 两型真吞，
		// ROLL 两型对原生无拦截效果（native 无捕获阶段），保留仅作对称保险
		m_stage.addEventListener(MouseEvent.MOUSE_OVER, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.ROLL_OVER, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_OUT, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.ROLL_OUT, onNativeHover, true, 1000);
		// 心跳（长按到点判定 + #291 瞬显帧观察）+ 光标层周期复扫
		m_stage.addEventListener(Event.ENTER_FRAME, onEnterFrame);
		applyCursorLayers();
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

	// #291 动作瞬显触发器（stage 非捕获位，类头接线选型第 1 条）：被长按
	// 吞灭的 CLICK 在捕获位就被 stopImmediatePropagation 掐死、走不到这里
	// ——suppressed 实参恒 false（模型仍按契约带该形参，自含「长按被吞的
	// CLICK 不触发显示」规则防接线形态漂移）。箭头/空名/null 的 CLICK 经
	// 模型收层是防御位（可达路径上 SET_CURSOR 已先收）。本层不驱动时间轴：
	// 动作段由 CursorLayer 自己的 stageClick 照常 gotoAndPlay(2)——同位
	// 监听同发 CLICK，谁前谁后都不影响（stageClick 判子剪辑自身 visible
	// 不判层，剪辑照播）
	private static function onTouchClickFlash(param1:MouseEvent):Void {
		if (m_cursorFeedback == null) {
			return;
		}
		if (m_app == null || m_app.farmView == null || m_app.farmView.cursorCtrl == null) {
			return;
		}
		m_cursorFeedback.onClick(m_app.farmView.cursorCtrl.name, false, As3.getTimer());
		if (m_cursorFeedback.shouldShowCursorLayer() == true) {
			positionCursorAt(Std.int(param1.stageX), Std.int(param1.stageY));
		}
		applyFarmCursorVisible();
	}

	// #291 SET_CURSOR 接线（类头接线选型第 2 条）：换光标＝新剪辑停第 1
	// 帧——保持显示＝残留在最后触点（违反 spec「播完自动回到隐藏」），
	// 模型一律收层，随即拨可见性；高亮跟光标名走，换名即刷新
	private static function onCursorSet(param1:CursorEvent):Void {
		m_cursorFeedback.onCursorChange(param1.cursorName);
		applyCursorLayers();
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
	// 500ms」内；各事件入口的到点复检兜底帧饿），顺带 #291 瞬显帧观察 +
	// 光标层周期复扫
	private static function onEnterFrame(param1:Event):Void {
		m_model.tick(As3.getTimer());
		pump();
		// #291：动作瞬显状态机心跳——帧回 1/无剪辑/超时 → 模型收层，随后
		// 立即拨层可见性（不等复扫）。openfl Stage.__render 里 ENTER_FRAME
		// 广播先于 __enterFrame 时间轴步进，tick 看到的是本帧步进前的帧号
		//（落后一步，多保显一帧 ~42ms，收层语义不变）
		m_cursorFeedback.tick(farmCursorFrame(), As3.getTimer());
		applyFarmCursorVisible();
		m_sweepCountdown--;
		if (m_sweepCountdown <= 0) {
			m_sweepCountdown = CURSOR_SWEEP_FRAMES;
			applyCursorLayers();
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

	// —— 光标层拨动（hover-cursor 条：农场「常态隐 + 瞬显窗口开」、牧场
	// 整层隐藏保持 #231 原样）——

	// SET_CURSOR 监听挂载（类头接线选型第 2 条）：cursorCtrl 是 FarmStage.
	// init 的 createLayerControls 才建的（install 时 farmView.stage 非空即
	// init 已跑，正常路径直接挂上），晚装载路径由复扫补挂——幂等闸。装载
	// 时补喂一次现值（事件只对未来发生，挂载前已切换过的名只能靠现值补）
	private static function attachCursorFeedback():Void {
		if (m_cursorEventAttached == true || m_cursorFeedback == null) {
			return;
		}
		if (m_app == null || m_app.farmView == null || m_app.farmView.cursorCtrl == null) {
			return;
		}
		var center = m_app.farmView.cursorCtrl.getMsgCenter();
		if (center == null) {
			return;
		}
		center.addEventListener(CursorEvent.SET_CURSOR, onCursorSet, false, 0, true);
		m_cursorEventAttached = true;
		m_cursorFeedback.onCursorChange(m_app.farmView.cursorCtrl.name);
	}

	// 农场光标层当前剪辑帧号（ENTER_FRAME 心跳观察通道，类头接线选型第
	// 3 条）：层的唯一子件就是 m_currentCursor；numChildren==0 回 0 哨兵
	private static function farmCursorFrame():Int {
		if (m_app == null || m_app.farmView == null) {
			return 0;
		}
		var layer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
		if (layer == null || layer.numChildren == 0) {
			return 0;
		}
		var child:DisplayObject = layer.getChildAt(0);
		// 防御：cast 是无查盲转，万一子件不是 MovieClip（静态目标上按
		// MovieClip 形状读 currentFrame 会炸）——型不符也归 0 哨兵
		if (Std.isOfType(child, MovieClip)) {
			return cast(child, MovieClip).currentFrame;
		}
		return 0;
	}

	// 触点补位（类头接线选型第 4 条）：lime 合成链 CLICK 前未必有 MOVE
	// 到触点，受理 CLICK 时按模型补位规则写剪辑 x/y（CROPSEED 居中、其余
	// 原点落位；已在触点时同值赋值，幂等）。stageX/Y 取整对齐 cursorMove
	// 的 Std.int(stageX) 先例（CursorLayer.hx:66）
	private static function positionCursorAt(stageX:Int, stageY:Int):Void {
		if (m_app == null || m_app.farmView == null) {
			return;
		}
		var layer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
		if (layer == null || layer.numChildren == 0) {
			return;
		}
		var child:DisplayObject = layer.getChildAt(0);
		if (Std.isOfType(child, MovieClip) == false) {
			return;
		}
		var clip:MovieClip = cast(child, MovieClip);
		var name:String = null;
		if (m_app.farmView.cursorCtrl != null) {
			name = m_app.farmView.cursorCtrl.name;
		}
		var pos = TouchCursorFeedbackModel.cursorPositionAt(name, stageX, stageY, clip.width, clip.height);
		clip.x = pos.x;
		clip.y = pos.y;
	}

	// 农场层 visible = 模型状态（开/收两路立即拨动不走复扫）；类头「光标
	// 层拨动的取法」节——层自身工具态逻辑不动，只拨层可见性
	private static function applyFarmCursorVisible():Void {
		if (m_app == null || m_app.farmView == null || m_cursorFeedback == null) {
			return;
		}
		var farmCursorLayer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
		if (farmCursorLayer != null) {
			farmCursorLayer.visible = m_cursorFeedback.shouldShowCursorLayer();
		}
	}

	// 周期复扫全件：农场层拨回模型态（重建新实例兜底）+ 牧场整层隐藏
	//（#231 原样）+ 工具栏高亮刷新（refresh() 重建按钮实例后重施）
	private static function applyCursorLayers():Void {
		applyFarmCursorVisible();
		attachCursorFeedback();
		var toolbar:FarmToolBar = null;
		if (m_stage != null) {
			toolbar = sweepCursorLayers(m_stage);
		}
		applyToolBarHighlight(toolbar);
	}

	// 全树遍历：牧场层按类型压 visible（#231 原样逐字）；顺路按类型寻
	// 农场工具栏（类头接线选型第 5 条——uitools 唯一实例，先见先得）
	private static function sweepCursorLayers(container:DisplayObjectContainer):FarmToolBar {
		var found:FarmToolBar = null;
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			if (Std.isOfType(child, PastureCursorLayer)) {
				cast(child, PastureCursorLayer).visible = false;
			}
			if (Std.isOfType(child, FarmToolBar) && found == null) {
				found = cast(child, FarmToolBar);
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				var nested:FarmToolBar = sweepCursorLayers(cast(child, DisplayObjectContainer));
				if (found == null) {
					found = nested;
				}
			}
			i++;
		}
		return found;
	}

	// —— 工具栏按钮高亮（#291 spec 例外②：原版无此视觉，触屏新增）——

	// 当前光标名的高亮候选槽（模型按 SET_CURSOR 名驱动）逐个加辉光、其余
	// 去掉；不在场的候选（myHome 互斥：TOOL_HAND/TOOL_THEFT 二选一）因树
	// 里无按钮自然落空
	private static function applyToolBarHighlight(toolbar:FarmToolBar):Void {
		if (toolbar == null || m_cursorFeedback == null) {
			return;
		}
		var candidates:Array<Int> = m_cursorFeedback.highlightButtonIndices();
		applyHighlightIn(toolbar, candidates);
	}

	private static function applyHighlightIn(container:DisplayObjectContainer, candidates:Array<Int>):Void {
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			var slot:Int = toolSlotOf(child);
			if (slot >= 0) {
				var want:Bool = candidates.indexOf(slot) >= 0;
				var has:Bool = child.filters != null && child.filters.length > 0;
				if (want != has) {
					// 幂等短路（类头实现参数登记）：setter 内 clone + 标脏
					// 会触发重光栅化，只在状态变化时写
					child.filters = want ? [TOOL_GLOW] : [];
				}
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				applyHighlightIn(cast(child, DisplayObjectContainer), candidates);
			}
			i++;
		}
	}

	// 「下标→按钮实例」解析（类头接线选型第 5 条）：槽位对照 legacy
	// ToolBar.as:30-56 的 TOOL_* 下标；素材类即 Tools 表 getMaterial 反射
	// 构造的符号绑定 shim（ToolHand/ToolTheft/OneClickHand/ToolHoe/
	// ToolInsect/ToolWeed/ToolFishNet/ToolFishNetAll 全为根包 SimpleButton
	// 绑壳）；TOOL_ARROW/PACK/TOOLBOX/UPRED/WILD 不是光标工具不参与高亮
	private static function toolSlotOf(child:DisplayObject):Int {
		if (Std.isOfType(child, ToolHand)) {
			return 1; // TOOL_HAND
		}
		if (Std.isOfType(child, ToolTheft)) {
			return 7; // TOOL_THEFT
		}
		if (Std.isOfType(child, OneClickHand)) {
			return 2; // TOOL_ONECLICK
		}
		if (Std.isOfType(child, ToolHoe)) {
			return 3; // TOOL_HOE
		}
		if (Std.isOfType(child, ToolInsect)) {
			return 4; // TOOL_INSECT
		}
		if (Std.isOfType(child, ToolWeed)) {
			return 9; // TOOL_WEED
		}
		if (Std.isOfType(child, ToolFishNet)) {
			return 11; // TOOL_FISHNET
		}
		if (Std.isOfType(child, ToolFishNetAll)) {
			return 12; // TOOL_FISHNET_ALL
		}
		return -1;
	}
}
