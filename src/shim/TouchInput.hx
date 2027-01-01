package shim;

import module.FarmApplication;
import openfl.display.Stage;

/**
 * shim.TouchInput —— 触屏输入适配层（// issue #231 的接线面，spec/
 * interaction-map.json 三条已批准映射的接线点与参数登记面）。
 *
 * 为什么存在：桌面 Flash 有真指针，悬停（over/out）与点击天然成对；触屏上
 * lime/openfl 把触摸合成成鼠标事件后，按下即 over、抬起后虚拟指针停在原位
 * 不再产生 out——于是工具光标精灵一直画在最后一次触点、按钮 tooltip 点过
 * 一直挂着（issue #231 所有者 2026-12-07 真机截图现象）。本层在 stage 捕获
 * 优先位拦截原生合成链，把已批准的三条触屏映射落进游戏照译的监听器里：
 * - hover-tip / hover-detect（approved:true，所有者 2026-12-08 裁决）：
 *   悬停→长按 500ms 出 Tip、抬起/移出收 Tip、普通点击补发 out 不残留、
 *   长按吞灭配对点击。手势判定核在同包 TouchGestureModel（单测受测面），
 *   本类只做事件拦截/喂入/合成派发。**#440 修订（所有者 2026-12-28，
 *   hover-detect 条例外段）**：农场地块（LandItemRender，作物详情
 *   LandInfoTip）不再响应长按，改为**点击常显**——轻点即合成 over 调出
 *   详情、抬起后不消失，下一次任意位置按下合成 out 收起（点到另一块地
 *   换显），配对 CLICK 不吞（工具动作照常执行）；荒地与扩建牌不适用。
 *   判定核分叉（onDown 第 5 参 persistentTarget）与接线（findLandInfoTarget
 *   解析、离树 hideTip 兜底）登记在 TouchGestureModel/TouchInputRuntime
 *   类头「#440」节。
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
 * - 「地块详情：悬停改为点击常显」（#440，hover-detect 条 2026-12-28 修订
 *   的例外段——原版桌面悬停出详情、指针移开即收，触屏改为轻点调出、抬起
 *   保持、下一次任意按下收起；地块不再响应长按、配对点击不吞）；
 * - 「触屏隐藏工具光标层」（hover-cursor 条，原版始终自绘光标）；
 * - 「动作瞬间显示」与「工具栏按钮高亮」（hover-cursor 条 2026-12-20
 *   修订的两条例外——原版光标常态可见、工具栏无选中态，issue #291
 *   农场、#292 牧场含按帧迹分流的终止裁决）；
 * - 「商店/仓库列表内容区按住拖动滚动」（#324，所有者 2026-12-23 直接
 *   提出、issue 正文即批准依据——原版 qui 列表只响应滚动条拖拽与滚轮
 *   （ScrollBase.as:144-158 _MOUSE_WHEEL 写 thumbPosition），触屏无滚轮
 *   无悬停拖拽通道；判定核 TouchListScrollModel、接线 TouchInputRuntime
 *   头注「#324」节，spec/interaction-map.json 的条目由所有者合并后代登）。
 * - 「长按提示改到手指左上方」（#462，hover-tip 条所有者 2026-12-29 修订
 *   ——原版提示摆指针右下方（MouseTip.as set_mX/set_mY：左缘 mX−5、顶边
 *   mY+20），触屏上那里正是手掌遮挡位；修订条已进 spec/interaction-map.json
 *   本体（approved:true），本条登记摆放规则对原版桌面摆位的偏离事实。
 *   判定核/纯函数 TouchTipPlacement、接线 TouchInputRuntime 头注「#462」节）。
 * - 「没有手指按着时不显示由 ROLL_OVER 带出的说明」（#484，所有者
 *   2026-12-29 自动测试 run 52522446062 现象——原版桌面悬停配对完备无此
 *   形态：触屏上窗口关闭露出底下控件收到原生 ROLL_OVER 带出的说明无配对
 *   ROLL_OUT 收编而残留；TIP_SHOW 准入闸拦「无手指、非合成」的 show 并
 *   联动 TIP_HIDE 收编残留。判定核 shim.TouchTipGateModel、接线
 *   TouchInputRuntime 头注「#484」节，更正登记在下「拦截设计」第 1 条）。
 *
 * 目标闸：install() 体整段 #if android——html5/桌面编译进本类但从不激活，
 * 行为逐字节不变（web-smoke 与 T1 场景不漂移是本单验收线）。处理函数本体
 * 不加闸：所有目标都参与类型检查，本地 html5/eval 构建能替 android 挡住
 * 常规类型错；android 专属面再由 cpp typer 全量扫描收口（handbook lessons
 * #18/#29，tools/scan_cpp_typer.sh）。
 *
 * —— #321 接线提取（实现所在与登记分工）——
 * 接线实现自 issue #321 起在同包 **TouchInputRuntime**（实例类）：#291/
 * #292 的接线原本整段包在本类 install 的 #if android 里，「按下 → 抬起 →
 * 合成 ROLL_OUT → CLICK」链路没有任何测试能走，「合成 ROLL_OUT 派给
 * FarmLayer 触发 useSystemCursor(true) 把光标剪辑藏掉」的接线缺陷（#321
 * 根因 1）因此漏网到真机。stage/app 由构造注入（android 接线传真实例、
 * 接线级测试 test/shim/TouchInputWiringTest.hx 传 eval 替身链走真实
 * FarmLayer + CursorLayer 全链）。本类保留：install 接线点（上方目标闸 +
 * 幂等闸）、实现参数登记（常量驻本类）、既有设计裁决登记（下方各节——
 * 拦截设计/合成事件形态/接线选型，实现照此执行）；#321 新增的接线裁决
 * （场景层排除、CursorTool 内层帧号通道、SimpleButton 态写入、背包格子
 * 高亮对账）登记在 TouchInputRuntime 类头。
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
 *      不动」）；(ii) 直挂 ROLL_OVER 的 showTip 系监听（ToolBar.hx:263、
 *      ToolBoxBar.hx:165、NavigationBar 的 onToolRollOver → showTip
 *      TIP_NAME_MOUSE）——按下即出小提示，但它的 out 配对有双兜底：
 *      原地手势由本层合成 ROLL_OUT 收掉（模型抬起/移出即发 SynthOut，
 *      onToolRollOut → hideTip，ToolBar.hx:115 同款），拖动则由原生移动
 *      流收掉（按住拖动持续合成 mousemove，hit target 一变原生过渡自然
 *      补发 ROLL_OUT）——净效果「提示随按即出、随抬/随移即收」，代价
 *      是按下期有一个瞬态提示（结构上无法避免：穿透发生在按下第一帧，
 *      而 spec「普通点击不调出 Tip」判的是整手势净效果）。
 *      **「无残留」的更正（// issue #484，2027-01-01）**：上面这条净效果
 *      只对**手势期内**的穿透成立（原地/拖动都有配对 out 收编）。漏掉的
 *      是第二种形态：**没有手指按着时**，窗口关闭露出底下控件，openfl
 *      抬起后段的 over/out 过渡（或补的鼠标移动）给控件派原生
 *      ROLL_OVER——手指早已抬起，永不产生配对的 ROLL_OUT，showTip 带
 *      出的说明一直残留（issue #484 现象 1，所有者 2026-12-29 自动测试
 *      run 52522446062：商店买完东西关窗后「幸运数字3 预计所得：340」
 *      等说明不消失；商店/仓库/背包/工具栏/右上角图标所有挂 ROLL_OVER
 *      出说明的监听同受其害）。处理不在本条穿透面上——ROLL_OVER 本体
 *      依旧拦不住；#484 改在提示总线侧收：**TIP_SHOW 准入闸**（触屏层
 *      以更高优先级监听 TipEvent.TIP_SHOW，没有手指按着、又不是触屏层
 *      自己合成的就拦下，拦下的同时联动一发 TIP_HIDE 把窗口关闭时带出
 *      的残留说明一并收掉；判定核 shim.TouchTipGateModel，接线与逐条
 *      裁决在 TouchInputRuntime.hx 类头「#484」节）。按下期的穿透瞬态
 *      提示照旧保留（手指通道放行——它的收编归配对 out，不属闸要灭
 *      的对象）；#440 的地块轻点常显详情由合成授权通道放行（授权在
 *      手指抬起后仍有效——FarmLandsView 的详情链是 100ms 延时的异步
 *      链，TIP_SHOW 晚于整次手势到达闸），下一次按下的冲账 out 关闭
 *      授权后穿透 show 落回拦下面。
 *      hover-tip 主链（ToolTipLayer 走 stage 冒泡位 MOUSE_OVER，上条
 *      可拦截）与 hover-detect 链（useCapture 监听，原生无捕获阶段本
 *      就收不到，见第 2 条）都不在这条穿透面上，三条 approved 语义不
 *      被穿透破坏。穿透本体改不进：吞掉穿透要动翻译类的监听（issue
 *      禁止）或 openfl 引擎内部（仓库外），均不可得——#484 的准入闸
 *      收的是穿透的**效果**（提示总线侧），不是穿透本身。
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
 * 牧场：Master2.addCursorLayer（Master2.hx:375-378）原样是局部变量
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
 *   // changed for #321（写动目标修正）：openfl 9.5.2 全渲染器
 *   （Context3DSimpleButton/CanvasSimpleButton/CairoSimpleButton 的
 *   renderDrawable）直接渲染 SimpleButton 的 __currentState、不经
 *   __updateCacheBitmap——**按钮本体的 filters 永不上屏**（#291 真机上
 *   铲子钮高亮因此不可见，issue #321 验收第 4 条核实的根因）。辉光改写
 *   按钮的三个显示态 upState/overState/downState（每实例新建的普通
 *   显示对象，走常规 cacheBitmap 滤镜路径）；判定随之弃「filters 非空
 *   ⇔ 本层高亮」的身份式，改参数级 indexOfGlow（与牧场同形，游戏侧
 *   无 GlowFilter(0xFFFF00,…) 写入方——src/ 全树 grep，无串扰）。
 *   // changed for #452（适用面收窄）：黄色 TOOL_GLOW 自本单起只服务
 *   农场工具栏钮态与牧场钮两写点——背包格高亮换专用滤镜（下条）。
 * - 背包格子选中高亮样式 = GlowFilter(0xFF6600, 1, 8, 8, 6, 1, true) 单件
 *   滤镜（// issue #452 逐字指定——现象 1「背包里点了种子高亮不明显」）：
 *   (1) 橙色 0xFF6600 是游戏里价格文字的颜色（RedUpWindow 的价格文案
 *   同色系），在白色格子与透出草地的绿色背包底板上都清楚——黄边
 *   （#321 沿用工具栏同款 TOOL_GLOW）贴绿色底板对比弱，模拟器截图里
 *   只剩一条细黄线，正是现象 1 根因；(2) inner = true 画在格子里面——
 *   向外发散会染到相邻格子（#437 之前所有者报过的问题），内侧发光
 *   约 3 单位宽不越界；(3) blur 8/8、strength 6 比 TOOL_GLOW 的 6/3
 *   明显更宽的边。**识别必须同改**（issue 指令原文）：背包写点的识别
 *   换 indexOfBagGlow 按新滤镜参数认——只换滤镜不改识别，复扫认不出
 *   自己加的高亮、每 10 帧叠一枚并指数叠乘，重现 #437 闪退；识别仍不
 *   比 blurX/blurY（CacheHiRes 把 8 乘成 8k），读取仍走
 *   CacheHiResRuntime.baseFiltersFor。写入实现（BAG_GLOW 常量与
 *   indexOfBagGlow）在 TouchInputRuntime，串扰核实（0xFF6600 无其他
 *   GlowFilter 写入方）与「互不误认」两判据分流登记在其头注。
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
 *
 * —— 实现参数登记（issue #321 农场固定窗自决项，取值与理由）——
 *
 * - FARM_NO_SEGMENT_WINDOW_MS = 250（// changed for #452）：农场无动作段光标
 *  （CURSOR_STYLE_CROPSEED/CURSOR_STYLE_TOOL——外层纯代码 MovieClip 恒 1
 *   帧的固定窗族，族规则见 TouchCursorFeedbackModel 类头「固定窗族」节）
 *   的固定显示窗口。#321 初值 600：issue 原文「时长沿用牧场的 600ms」——与
 *   PASTURE_NO_SEGMENT_WINDOW_MS 同值同推导（对齐最长真实动作段的量级、
 *   与人类可辨闪光下限拉开距离、不像「光标卡住」）。**#452 收紧到 250**：
 *   issue #452 现象 2「播种时种子图消失得慢」（所有者 2026-12-29 真机
 *   反馈）——600ms≈14 帧@24fps 对「点地后种子图闪一下」拖沓；250ms≈6 帧
 *   仍看得清是什么种子（与人类可辨闪光下限 ~100ms 拉开量级，#292 同一判据
 *   面）又不再拖着。牧场 PASTURE_NO_SEGMENT_WINDOW_MS 不动（issue 原文——
 *   #292 推导未变：对齐 CursorClearBB ≈625ms 量级）；有动作段的光标
 *  （锄头/浇水/化肥等）仍是播完再收、不受本窗影响（族规则「播完优先于
 *   固定窗」逐字不变）。倒挂检查：250 < FLASH_TIMEOUT_MS 2000——模型契约
 *   「超时不抢固定窗」只在 window<=timeout 下有行为意义，注册值保证之
 *  （test/shim/TouchCursorFixedWindowRegisteredTest.hx 钉注册值本体与接线）。
 *   族内 CursorTool 的动作段在内层素材剪辑（CursorTool2<id> 十二件
 *   frameCount=10 @24fps≈417ms > 250ms）：播完即收优先于固定窗、不被窗口
 *   截断（417ms 动作段照播全程——帧离开过 1 即脱离固定窗分支）；段卡死时
 *   由超时兜底（帧迹分流，模型类头）。
 *
 * —— 实现参数登记（issue #324 列表内容拖动：无新增常量，登记复用面）——
 * 内容拖动 onset 的容差复用 TOLERANCE_PX = 12（issue 原文「沿用
 * TOLERANCE_PX = 12」），不另立常量。为什么复用是行为要求不只是省参数：
 * 判定核与长按链 TouchGestureModel 的移出容差必须同源同值——onset 判据
 * |v| 严格 > 12 时长按链的欧氏度量（>= |v|）必然同拍超过同一容差，长按链
 * 在 onset move 上自 PENDING→CANCELLED，「拖动期间不触发长按 Tip」由此
 * 自洽（推导全文在 TouchInputRuntime 头注「#324 长按链喂养裁决」节——
 * write-tests 登记的字面冻结手部经 implement 核实不可用，落地为喂养
 * 照常）。上界/下界钳制公式、宿主解析双通道、增量全量起算等行为裁决在
 * TouchListScrollModel 类头（单测契约 test/shim/
 * TouchListScrollModelTest.hx），接线取法在 TouchInputRuntime 头注
 * 「#324 列表内容拖动接线」节（接线级契约 test/shim/
 * TouchListScrollWiringTest.hx）。
 *
 * —— 实现参数登记（issue #462 长按提示摆放）——
 * 指尖净空 = TouchTipPlacement.CLEARANCE = **45** 逻辑舞台单位（// issue
 * #462 实现方向原文「取值（45）登记在 TouchInput.hx 类头」——本条即登记
 * 位）。出处不是自决项：spec/interaction-map.json hover-tip 条所有者
 * 2026-12-29 修订原文「下边在手指上方至少 45 个逻辑单位」——规格数值
 *（与 LONG_PRESS_MS=500 同性质）。45 单位 ≈ 6mm（TOLERANCE_PX 头注同
 * 款换算口径：~2.29 物理px/单位 × 45 ≈ 103 物理px ≈ 6mm@420dpi），能避
 * 开指尖。常量本体驻 TouchTipPlacement（摆放纯函数内部消费——入参表是
 * issue 逐字枚举的不含净空参数），改写接线在 TouchInputRuntime 头注
 * 「#462」节（EXIT_FRAME 帧钩子 + 长按窗 + 类型白名单 + TipLayer 子件
 * 发现——逐条裁决与穿透面登记见彼），几何契约逐条在 TouchTipPlacement
 * 类头（单测契约 test/shim/TouchTipPlacementTest.hx 表驱动 + 接线级
 * test/shim/TouchTipPlacementWiringTest.hx）。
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

	/** 农场无动作段光标的固定显示窗口（毫秒，// issue #321 根因 2——
	 * CURSOR_STYLE_CROPSEED/CURSOR_STYLE_TOOL 外层纯代码 MovieClip 恒 1 帧，
	 * #291 的「帧回 1 即收层」对这两名在 CLICK 后首帧即收、闪显不可见）。
	 * // changed for #452：600 → 250（issue #452 现象 2「播种时种子图消失得
	 * 慢」——所有者真机反馈 600ms≈14 帧@24fps 太拖沓，收紧到 250ms≈6 帧
	 * 仍是清晰的「点中了闪一下」）。取值推导见类头「#321 实现参数登记」节。 */
	public static final FARM_NO_SEGMENT_WINDOW_MS:Int = 250;

	// install 幂等闸（RefreshButton.install 同款模式；接线本体在
	// TouchInputRuntime，重复 install 由此挡、多实例不接二线）
	private static var m_installed:Bool = false;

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
		// 接线实现委托 TouchInputRuntime（// issue #321 提取——事件处理提成
		// 各目标可调用的实例入口，接线级测试 test/shim/TouchInputWiringTest.hx
		// 直接构造它走真实显示树；构造前置 stage/app 非空由上方检查保证）
		new TouchInputRuntime(stage, app);
		#end
	}
}
