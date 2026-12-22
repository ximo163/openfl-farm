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
import mc.control.ViewControl;
import mc.events.CursorEvent as PastureCursorEvent;
import mc.view.farm.ToolBar as PastureToolBar;
import mc.view.main.cursor.BaseCursor as PastureBaseCursor;
import mc.view.main.cursor.Cursor as PastureCursor;
import mc.view.main.cursor.CursorLayer as PastureCursorLayer;
import mc.view.farm.toolBar.Tool_ClearBB;
import mc.view.farm.toolBar.Tool_Flapper;
import mc.view.farm.toolBar.Tool_Fly;
import mc.view.farm.toolBar.Tool_ShengChan;
import mc.view.farm.toolBar.Tool_ShouHuoAll;
import mc.view.farm.toolBar.Tool_Theft;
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
 *   （单测受测面），本类只做监听/接线/拨动。
 * - 牧场半边（issue #292）：同一套规则接上牧场 CursorLayer（mc.view.main.
 *   cursor，Master2_v_142 那套——与农场 framework 侧撞名不同族），#231
 *   的整层隐藏改为「常态隐 + 瞬显窗口开」。牧场与农场两个结构性差异决定
 *   判定核不能复用 TouchCursorFeedbackModel：动作由各光标类自己的 click
 *   覆写承载（不统一 gotoAndPlay(2)——姿态光标 Cursor_ShouHuoAll 只有
 *   down/up 换帧、click 是空钩子），且牧场光标素材第 1 帧没有 stop() 帧
 *   脚本（多帧素材常态循环、单帧素材 gotoAndPlay(2) 落不进任何帧）——
 *   「帧回 1＝播完」在牧场失真，终止改为按帧迹分流：帧离开过 1 再回 1
 *   ＝播完即收；帧从未离 1（无动作段光标）走固定窗口到期收；超时只兜
 *   离 1 不回的病态。判定核在同包 TouchPastureFeedbackModel（单测受测面，
 *   分流裁决逐条登记在其类头）。牧场工具栏按光标名高亮对应 Tool_* 按钮
 *   （mc/view/farm/toolBar/ 符号绑定类，类键映射是模型的纯函数），样式
 *   复用农场同款 GlowFilter 黄辉光。
 *
 * 偏差候选点名（spec/deviations.json 由所有者代登，agent 不写 spec/）：
 * - 「悬停→长按 500ms」（hover-tip/hover-detect 两条，原版无长按手势）；
 * - 「触屏隐藏工具光标层」（hover-cursor 条，原版始终自绘光标）；
 * - 「动作瞬间显示」与「工具栏按钮高亮」（hover-cursor 条 2026-12-20
 *   修订的两条例外——原版光标常态可见、工具栏无选中态，issue #291
 *   农场、#292 牧场含按帧迹分流的终止裁决）。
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
 * 实例。#231 时是「整层常隐」；#292 改为与农场同款「常态隐 + 瞬显窗口开」
 * ——层 visible = TouchPastureFeedbackModel.shouldShowCursorLayer()，
 * 显示开/收两路立即拨动（CLICK 监听与 ENTER_FRAME 心跳）。层实例走缓存
 * 通道（findPastureLayer **只读缓存＋失效即时作废，不扫树**）：帧迹观察
 * 读 Cursor.currentCursor 静态位、不消费层缓存，每帧真正走缓存的只有
 * 可见性拨动——未命中必须零成本 no-op（牧场层在当前构建里不存在：
 * mcloader 未翻译、进牧场走 QzoneJSAPI.toApp 外跳，未命中若带扫树，
 * 真机农场默认状态就是 ~24 次/秒的全树遍历，10 倍超出「复扫时机」节
 * 登记的扫描频次上限）；扫树唯一时机＝applyCursorLayers 复扫周期（并进
 * sweepToolbars 同一次全树遍历，每周期先见先得＝#231 sweepCursorLayers
 * 同款发现语义）；stage==null 即离队即时作废（Master2 重建换新实例时旧
 * 引用不能继续拨），重扫等下一复扫周期（新层装载后最多 ~0.4s 保持建层
 * 默认可见，与 #231 的复扫置隐窗口同量级）。两套光标层的翻译代码都只
 * 拨子剪辑 visible、从不写层自身 visible，层级拨动不会被翻回来。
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
 * —— #292 牧场半边的接线选型（自决项逐条登记）——
 *
 * 1. 触发监听与农场同一位（stage 非捕获位同一监听器内两路分喂）：牧场
 *    toolClick 末尾同样 stopPropagation（mc/view/farm/ToolBar.hx:140，
 *    原文 ToolBar.as:160），选工具那一下到不了 stage，非捕获位所见
 *    CLICK 与牧场 CursorLayer.stageClick 严格同集（CursorLayer.as:83
 *    同位监听）。监听注册先于牧场模块装载——同型同优先级按注册序派发，
 *    本触发器先于 stageClick 执行，补位/拨层在 stageClick 的 click()
 *    转发之前完成（谁前谁后都不影响动作段播放本身——stageClick 判的
 *    是子剪辑 visible 不是层）。
 * 2. 光标名读 mc.view.main.cursor.Cursor.name 静态位（Cursor.as:47-60/
 *    :67-80——setCursor 与 setCursorForAPI 两路都先写 name 再派事件，
 *    CURSOR/API 两通道全覆盖）；牧场无农场式 cursorCtrl 通道。
 * 3. 换光标信号挂 ViewControl.getInstance() 的 mc.events.CursorEvent
 *    CURSOR/API 两路（CursorLayer 听同两路，CursorLayer.as:77-78）——
 *    ViewControl 是全局单例事件总线、早于牧场模块装载存在，install 即挂
 *    （与农场「cursorCtrl 晚装载补挂」不同形的原因）；装载时补喂一次
 *    Cursor.name 现值（事件只对未来发生，农场同款纪律）。本监听注册
 *    早于 CursorLayer 自己的 onAddedToStage 注册——setCursorHandler 换
 *    实例前模型先收层。
 * 4. 帧迹观察通道：读 Cursor.currentCursor 静态公共位（setCurrentCursor
 *    同步点，CursorLayer.as:196-199）的第 0 子件——各光标类 ctor 都把
 *    素材剪辑作首件 addChild（CursorTool 由 cursorArgument setter 补挂，
 *    空参时无子件归 0 哨兵）。不扫层子件、不依赖私有字段，零翻译类改动。
 *    实例离队（stage==null）归 0：Master2 重建后 Cursor.currentCursor
 *    可能仍指死树实例，帧冻结在死帧会造成「离 1 不回」假病态。
 * 5. 落点：牧场 cursorMove 只在 currentCursor.visible 时挪位且 lime 合成
 *    链 CLICK 前未必有 MOVE——CLICK 受理时原点直写实例 x/y（牧场无农场
 *    CROPSEED 式居中特例，不需要补位规则函数）；已在触点时同值赋值，幂等。
 * 6. 牧场工具栏实例发现：沿用同款全树遍历按类型 mc.view.farm.ToolBar 取
 *   （场景唯一实例）。「类键→按钮实例」按符号绑定类类型即时解析
 *   （Tool_ShengChan/Tool_Theft/Tool_Fly/Tool_Flapper/Tool_ClearBB/
 *    Tool_ShouHuoAll——ToolBar.as:331-411 addTool 逐件 new 装配，showMe
 *    setter 只拨 visible 不增删子件），不往 ToolBar.hx 加一行代码（issue
 *    边界）。高亮/去高亮随复扫重施 + CURSOR/API 即施。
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
 *
 * —— 实现参数登记（issue #292 牧场半边自决项，取值与理由）——
 *
 * - PASTURE_FLASH_TIMEOUT_MS = 2000：超时安全网，只兜「帧离开过 1 却再
 *   回不来」（剪辑卡死）的病态。推导：须盖过最长动作段——牧场多帧素材
 *   无 stop() 帧脚本、常态循环，最长动作段是 CursorClearBB 15 帧@24fps
 *   ≈625ms（commonui_v_12/swf.xml:6462 frameCount=15；其余 CursorFly 7
 *   帧 :10571、CursorFlapper 4 帧 :12184；CursorPesticide/CursorHoe/
 *   CursorShouHuoAll 单帧无动作段），取 3 倍余量与农场同值 2000ms——
 *   帧正常时绕回第 1 帧即收，超时只兜病态，正常路径不参与判断。
 * - PASTURE_NO_SEGMENT_WINDOW_MS = 600：无动作段光标（click 空钩子的
 *   姿态光标/单帧素材/gotoAndStop 系——帧从未离开过第 1 帧）的固定显示
 *   窗口。推导：须长到用户能感知「点中了」（与人类可辨闪光下限 ~100ms
 *   拉开量级），又须短到不像「光标卡住」；对齐牧场最长真实动作段
 *   CursorClearBB ≈625ms 取 600ms——无段光标的闪显时长与有段光标的
 *   动作时长同量级，触屏观感统一；且远小于超时上限，两窗口不倒挂
 *  （模型契约「超时不抢固定窗」只在 fixed<=timeout 下有行为意义，
 *   注册值保证之）。
 * - 牧场高亮判定与写动（与农场的差异登记）：牧场 ToolBase.enabled 置灰
 *   走 ColorMatrixFilter 写 filters（ToolBase.as:21-29），农场「filters
 *   非空 ⇔ 本层高亮」在牧场会误伤——改为参数级识别本层辉光（openfl
 *   set_filters 逐件 clone，身份比对恒假；GlowFilter(0xFFFF00,1,6,6,3)
 *   参数同形即视为本层所施，游戏侧无此参数写入方，src/ 全树 grep 核实），
 *   写动只增删本层那一件、游戏自身滤镜原位保留。
 */
class TouchInput {
	/** 移动容差（逻辑舞台单位，取值推导见类头「实现参数登记」节）。 */
	public static final TOLERANCE_PX:Float = 12;

	/** 动作瞬显的超时上限（毫秒，取值推导见类头「实现参数登记」节——
	 * 须盖过最长动作段 CursorWater 24 帧@24fps≈1000ms）。 */
	public static final FLASH_TIMEOUT_MS:Int = 2000;

	/** 牧场动作瞬显的超时上限（毫秒，取值推导见类头「#292 实现参数登记」
	 * 节——须盖过最长动作段 CursorClearBB 15 帧@24fps≈625ms）。 */
	public static final PASTURE_FLASH_TIMEOUT_MS:Int = 2000;

	/** 牧场无动作段光标的固定显示窗口（毫秒，取值推导见类头「#292 实现
	 * 参数登记」节）。 */
	public static final PASTURE_NO_SEGMENT_WINDOW_MS:Int = 600;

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

	// #292 牧场动作瞬显 + 高亮的判定核（单测受测面，test/shim/
	// TouchPastureFeedbackModelTest.hx 契约）
	private static var m_pastureFeedback:TouchPastureFeedbackModel;

	// SET_CURSOR 监听已挂标记（cursorCtrl 装载晚于 install 时由复扫补挂，
	// 见类头接线选型第 2 条）
	private static var m_cursorEventAttached:Bool = false;

	// 牧场 CURSOR/API 监听已挂标记（install 即挂——ViewControl 是全局单例
	// 事件总线、早于牧场模块装载存在，挂早只是多收些空名事件，模型按名
	// 防御位收层无危害；与农场「晚装载补挂」不同形是因为牧场无 cursorCtrl
	// 通道，事件源本体就是单例）
	private static var m_pastureEventAttached:Bool = false;

	// 牧场光标层缓存实例（applyCursorLayers 复扫周期的全树遍历刷新——并进
	// sweepToolbars 同一次扫描；stage==null 离队由 findPastureLayer 即时
	// 作废，重扫等下一复扫周期——Master2 重建换新实例时旧引用不能继续拨）
	private static var m_pastureLayer:PastureCursorLayer;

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
		m_pastureFeedback = new TouchPastureFeedbackModel(PASTURE_FLASH_TIMEOUT_MS, PASTURE_NO_SEGMENT_WINDOW_MS);
		m_cursorEventAttached = false;
		m_pastureEventAttached = false;
		m_pastureLayer = null;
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
		// 农场半边（#291）
		if (m_cursorFeedback != null
			&& m_app != null && m_app.farmView != null && m_app.farmView.cursorCtrl != null) {
			m_cursorFeedback.onClick(m_app.farmView.cursorCtrl.name, false, As3.getTimer());
			if (m_cursorFeedback.shouldShowCursorLayer() == true) {
				positionCursorAt(Std.int(param1.stageX), Std.int(param1.stageY));
			}
			applyFarmCursorVisible();
		}
		// 牧场半边（#292）：光标名读 Cursor.name 静态位（Cursor.as:47-60/
		// :67-80——CURSOR 与 API 两路 setCursor/setCursorForAPI 都先写 name
		// 再派事件，覆盖两路；牧场无农场式 cursorCtrl 通道）。补位：牧场
		// cursorMove 逐帧把 currentCursor 挪到 stageX/Y（CursorLayer.as:
		// 111-124）但 lime 合成链 CLICK 前未必有 MOVE 到触点，受理 CLICK 时
		// 原点补一次定位（牧场无农场 CROPSEED 式居中特例，不需要补位规则
		// 函数——write-tests 头注同判）；已在触点时同值赋值，幂等无害
		if (m_pastureFeedback != null) {
			m_pastureFeedback.onClick(PastureCursor.name, false, As3.getTimer());
			if (m_pastureFeedback.shouldShowCursorLayer() == true) {
				positionPastureCursorAt(Std.int(param1.stageX), Std.int(param1.stageY));
			}
			applyPastureCursorVisible();
		}
	}

	// 牧场 CURSOR/API 事件接线：换光标＝新实例停首帧——保持显示＝残留在最后
	// 触点（违反 spec「播完自动回到隐藏」），模型一律收层（同名重发同收，
	// setCursorHandler 同名也重建实例），随即拨可见性；高亮跟光标名走，
	// 换名即刷新（CURSOR 事件的 cursorName 与 Cursor.name 同步，读载荷
	// 即可——API 事件同带 cursorName 字段，Cursor.setCursorForAPI 逐行核实）
	private static function onPastureCursorSet(param1:PastureCursorEvent):Void {
		m_pastureFeedback.onCursorChange(param1.cursorName);
		applyCursorLayers();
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
		// #292：牧场同款心跳——帧迹观察走当前光标实例的第 0 子件（内层素材
		// 剪辑，选型见 pastureCursorFrame 头注）；帧离开过 1 再回 1/无剪辑/
		// 固定窗到期/超时 → 模型收层，随后立即拨层可见性（不等复扫）
		if (m_pastureFeedback != null) {
			m_pastureFeedback.tick(pastureCursorFrame(), As3.getTimer());
			applyPastureCursorVisible();
		}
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

	// —— 光标层拨动（hover-cursor 条：农场/牧场同款「常态隐 + 瞬显窗口开」，
	// 牧场半边 #292 落地）——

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

	// —— #292 牧场半边：层发现/可见性拨动/帧观察/触点补位 ——

	// 牧场层发现（缓存只读＋失效即时作废，**不扫树**）：Master2.addCursorLayer
	// 原样是局部变量 addChild、无名字登记（Master2.hx:375-378），缓存实例由
	// applyCursorLayers 复扫周期的全树遍历刷新（并进 sweepToolbars 同一次
	// 扫描，每周期先见先得＝#231 sweepCursorLayers 同款发现语义）。失效判
	// stage==null——Master2 重建/卸载时旧层随容器离队，继续拨旧引用无意义；
	// 作废后等下一复扫周期接新实例（新层装载后最多 ~0.4s 保持建层时的默认
	// 可见，与 #231 的复扫置隐窗口同量级）。本函数被每帧心跳走（可见性拨动
	// 不等复扫——显示开/收两路立即拨动是 #291 的接线设计）：未命中必须零
	// 成本 no-op——牧场层在当前构建里不存在（mcloader 未翻译、进牧场走
	// QzoneJSAPI.toApp 外跳），未命中若带扫树，真机农场默认状态就是 ~24
	// 次/秒的全树遍历，10 倍超出类头「复扫时机」节登记的扫描频次上限
	private static function findPastureLayer():PastureCursorLayer {
		if (m_pastureLayer != null && m_pastureLayer.stage == null) {
			// 即时失效：离队旧引用立刻停拨，重扫等下一复扫周期
			m_pastureLayer = null;
		}
		return m_pastureLayer;
	}

	// 牧场层 visible = 模型状态（开/收两路立即拨动不走复扫，农场同款）——
	// 替换 #231 的整层常隐。翻译的 CursorLayer 只拨子剪辑 visible、从不写
	// 层自身 visible，层级拨动不会被翻回来；剪辑在层隐藏期间照播（openfl
	// __enterFrame 广播不判 visible——多帧素材常态循环的帧迹观察正靠这个）
	private static function applyPastureCursorVisible():Void {
		if (m_pastureFeedback == null) {
			return;
		}
		var layer:PastureCursorLayer = findPastureLayer();
		if (layer != null) {
			layer.visible = m_pastureFeedback.shouldShowCursorLayer();
		}
	}

	// 牧场当前光标内层素材剪辑的帧号（ENTER_FRAME 帧迹观察通道，选型登记
	// #292）：读 mc.view.main.cursor.Cursor.currentCursor 静态公共位
	//（setCurrentCursor 同步点，CursorLayer.as:196-199）的第 0 子件——
	// 各光标类 ctor 都把素材剪辑作为唯一/首件 addChild（Cursor_Fly.as:11-18
	// 等九光标同文、CursorAPI.as:11-17；CursorTool 的 _cursor 由
	// cursorArgument setter 补挂、CursorTool.as:22-49——cursorArgument=="" 时
	// 无子件，归 0 哨兵）。不扫层的子件、不依赖私有字段，零翻译类改动。
	// 哨兵规则：无实例/实例离队（Master2 重建后的死引用——stage==null）/
	// 无子件/子件非 MovieClip → 0
	private static function pastureCursorFrame():Int {
		var inst:PastureBaseCursor = PastureCursor.currentCursor;
		if (inst == null || inst.stage == null) {
			return 0;
		}
		if (inst.numChildren == 0) {
			return 0;
		}
		var child:DisplayObject = inst.getChildAt(0);
		// 防御：cast 是无查盲转（farmCursorFrame 同款先例）——型不符也归 0
		if (Std.isOfType(child, MovieClip)) {
			return cast(child, MovieClip).currentFrame;
		}
		return 0;
	}

	// 牧场触点补位：cursorMove 只在 currentCursor.visible 时挪位且 lime
	// 合成链 CLICK 前未必有 MOVE，受理 CLICK 时原点写一次实例 x/y（牧场
	// 无居中特例——write-tests 头注「不需要补位规则函数」；层原点在舞台
	// 原点，stageX/Y 直写即触点；已在触点时同值赋值幂等）。x/y 是 openfl
	// 真属性，强类型写
	private static function positionPastureCursorAt(stageX:Int, stageY:Int):Void {
		var inst:PastureBaseCursor = PastureCursor.currentCursor;
		if (inst == null) {
			return;
		}
		inst.x = stageX;
		inst.y = stageY;
	}

	// 牧场 CURSOR/API 监听挂载：install 后即挂（ViewControl 全局单例早于
	// 牧场模块存在，无农场 cursorCtrl 式晚装载通道问题）；装载时补喂一次
	// Cursor.name 现值——install 之前已切换过的名只能靠现值补（事件只对
	// 未来发生，农场 attachCursorFeedback 同款纪律）
	private static function attachPastureFeedback():Void {
		if (m_pastureEventAttached == true || m_pastureFeedback == null) {
			return;
		}
		ViewControl.getInstance().addEventListener(PastureCursorEvent.CURSOR, onPastureCursorSet, false, 0, true);
		ViewControl.getInstance().addEventListener(PastureCursorEvent.API, onPastureCursorSet, false, 0, true);
		m_pastureEventAttached = true;
		m_pastureFeedback.onCursorChange(PastureCursor.name);
	}

	// 周期复扫全件：农场层拨回模型态（重建新实例兜底）+ 牧场层缓存刷新与
	// 拨回模型态（#292——#231 整层常隐废除）+ 两工具栏高亮刷新（按钮实例
	// 重建后重施）
	private static function applyCursorLayers():Void {
		applyFarmCursorVisible();
		attachCursorFeedback();
		attachPastureFeedback();
		var toolbar:FarmToolBar = null;
		var pastureToolBar:PastureToolBar = null;
		if (m_stage != null) {
			var sweep = sweepToolbars(m_stage);
			toolbar = sweep.farm;
			pastureToolBar = sweep.pasture;
			// 牧场层缓存刷新——扫树唯一时机在这里（并进 sweepToolbars 同一次
			// 遍历，零额外成本）；无条件先见先得覆盖＝#231 sweepCursorLayers
			// 每周期重新发现的同款语义，重建后新实例先见即接上（旧实例已随
			// 容器离队，findPastureLayer 的即时失效先行作废了缓存）
			m_pastureLayer = sweep.pastureLayer;
		}
		applyPastureCursorVisible();
		applyToolBarHighlight(toolbar);
		applyPastureToolBarHighlight(pastureToolBar);
	}

	// 全树遍历寻两工具栏实例 + 牧场光标层（类头接线选型第 5/6 条——农场
	// uitools 唯一实例、牧场 mc.view.farm.ToolBar 唯一实例、牧场
	// mc.view.main.cursor.CursorLayer 唯一实例，各先见先得）。**唯一的扫树
	// 面**：只被 applyCursorLayers 复扫周期走——牧场层缓存由此刷新，每帧
	// 心跳的 findPastureLayer 只读缓存不扫树（未命中零成本的理由见其头注）
	private static function sweepToolbars(container:DisplayObjectContainer):{farm:FarmToolBar, pasture:PastureToolBar, pastureLayer:PastureCursorLayer} {
		var foundFarm:FarmToolBar = null;
		var foundPasture:PastureToolBar = null;
		var foundLayer:PastureCursorLayer = null;
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			if (Std.isOfType(child, FarmToolBar) && foundFarm == null) {
				foundFarm = cast(child, FarmToolBar);
			}
			if (Std.isOfType(child, PastureToolBar) && foundPasture == null) {
				foundPasture = cast(child, PastureToolBar);
			}
			if (Std.isOfType(child, PastureCursorLayer) && foundLayer == null) {
				foundLayer = cast(child, PastureCursorLayer);
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				var nested = sweepToolbars(cast(child, DisplayObjectContainer));
				if (foundFarm == null) {
					foundFarm = nested.farm;
				}
				if (foundPasture == null) {
					foundPasture = nested.pasture;
				}
				if (foundLayer == null) {
					foundLayer = nested.pastureLayer;
				}
			}
			i++;
		}
		return {farm: foundFarm, pasture: foundPasture, pastureLayer: foundLayer};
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

	// —— 牧场工具栏按钮高亮（#292 spec 例外②的牧场半边；样式复用 #291
	// 农场同款 TOOL_GLOW 黄辉光，issue 原文「样式与农场保持一致」）——

	// 与农场「filters 非空 ⇔ 本层高亮」不同：牧场 ToolBase.enabled 置灰
	// 走 ColorMatrixFilter 写 filters（ToolBase.as:21-29），高亮判定必须
	// 区分本层辉光与游戏自身滤镜——识别按「参数级同形 GlowFilter」（openfl
	// set_filters 逐件 clone，身份比对恒假；颜色/alpha/blur/strength 全同
	// 即视为本层所施）。写动只增删本层那一件：游戏自身滤镜（置灰/禁用）
	// 原位保留，被置灰覆盖的高亮由复扫自然重施
	private static function applyPastureToolBarHighlight(toolbar:PastureToolBar):Void {
		if (toolbar == null || m_pastureFeedback == null) {
			return;
		}
		var candidates:Array<String> = m_pastureFeedback.highlightButtonKeys();
		applyPastureHighlightIn(toolbar, candidates);
	}

	private static function applyPastureHighlightIn(container:DisplayObjectContainer, candidates:Array<String>):Void {
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			var key:String = pastureToolKeyOf(child);
			if (key != null) {
				var want:Bool = candidates.indexOf(key) >= 0;
				var filters:Array<BitmapFilter> = child.filters;
				var glowIndex:Int = indexOfGlow(filters);
				var has:Bool = glowIndex >= 0;
				if (want != has) {
					// 幂等短路（农场同款纪律）：setter 内 clone + 标脏会触发
					// 重光栅化，只在状态变化时写
					if (want) {
						var next:Array<BitmapFilter> = filters == null ? [] : filters.copy();
						next.push(TOOL_GLOW);
						child.filters = next;
					} else {
						var next2:Array<BitmapFilter> = filters.copy();
						next2.splice(glowIndex, 1);
						child.filters = next2;
					}
				}
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				applyPastureHighlightIn(cast(child, DisplayObjectContainer), candidates);
			}
			i++;
		}
	}

	// 参数级识别本层辉光（openfl set_filters clone 后身份比对恒假——判定
	// 只认参数同形；游戏侧无任何 GlowFilter(0xFFFF00,…) 写入方，src/ 全树
	// grep 核实，无串扰）
	private static function indexOfGlow(filters:Array<BitmapFilter>):Int {
		if (filters == null) {
			return -1;
		}
		var i:Int = 0;
		while (i < filters.length) {
			var filter:BitmapFilter = filters[i];
			if (Std.isOfType(filter, GlowFilter)) {
				var glow:GlowFilter = cast(filter, GlowFilter);
				if (glow.color == 0xFFFF00 && glow.alpha == 1 && glow.blurX == 6 && glow.blurY == 6 && glow.strength == 3) {
					return i;
				}
			}
			i++;
		}
		return -1;
	}

	// 「光标名→按钮类键」的类型解析（write-tests 契约的类键对照）：按钮
	// 是 mc/view/farm/toolBar/Tool_* 符号绑定类的实例（ToolBar.as:331-411
	// addTool 逐件装配；showMe setter 只拨 visible 不增删子件，按类型即时
	// 解析对显隐不敏感，且不往 ToolBar.hx 加一行代码——issue 边界）；
	// Tool_Arrow/Pack/Tools/Wild 不是光标工具不参与高亮
	private static function pastureToolKeyOf(child:DisplayObject):String {
		if (Std.isOfType(child, Tool_ShengChan)) {
			return "Tool_ShengChan";
		}
		if (Std.isOfType(child, Tool_Theft)) {
			return "Tool_Theft";
		}
		if (Std.isOfType(child, Tool_Fly)) {
			return "Tool_Fly";
		}
		if (Std.isOfType(child, Tool_Flapper)) {
			return "Tool_Flapper";
		}
		if (Std.isOfType(child, Tool_ClearBB)) {
			return "Tool_ClearBB";
		}
		if (Std.isOfType(child, Tool_ShouHuoAll)) {
			return "Tool_ShouHuoAll";
		}
		return null;
	}
}
