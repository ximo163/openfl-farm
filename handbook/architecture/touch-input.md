# 触屏输入适配层（#231 / #9，port 层有意偏差）

android 真机上的悬停语义补全层。桌面 Flash 有真指针，over/out 与 click 天然
成对；android 上 lime 把触摸合成鼠标事件（`SDL_TOUCH_MOUSE_EVENTS`）后**按下
即 over、抬起不产生 out**——虚拟指针停在原地，于是游戏自绘工具光标精灵一直
画在最后一次触点、按钮 tooltip 点过一直挂着（issue #231 所有者 2026-12-07 真机
截图两现象）。行为规格是 `spec/interaction-map.json` 三条 **approved** 映射
（所有者 2026-12-08 裁决）：

- **hover-tip** / **hover-detect**：悬停→按住约 500ms 合成 over 调 Tip、
  抬起或移出合成 out 收 Tip、普通点击（<500ms）不出 Tip 但抬起**必须补发
  out**（不残留）、**长按不能同时触发 CLICK**（长按地块看详情不得顺带
  收获/播种）。hover-detect 条原文「长按落在哪个子目标，就以该子目标为
  target 合成 over/out（父级捕获监听照译后自然收到）」。
- **hover-cursor**：不映射悬停——游戏自绘光标**常态隐藏**（农场 + 牧场
  两套），指尖不常驻工具图标。**所有者 2026-12-20 修订（#291，PR #288）**：
  #231 的整层隐藏连带吞掉了原版只由光标承载的**选中反馈与动作动画**
  （真机反馈「点铲子没反应、铲地没动画」——原版工具栏无选中态、铲地
  动画就是光标剪辑自身 stageClick 的 gotoAndPlay(2)），改为两条例外：
  ①**动作瞬间显示**——非箭头工具光标在到达 stage 的 CLICK 时
  于触点显示、播原版动作段、播完自动回隐藏不残留；箭头光标始终隐藏。
  ②**工具选中态由工具栏按钮高亮表达**——触屏新增视觉，样式是实现
  参数（TouchInput.hx 头注登记 GlowFilter 取值与理由）。#291 落地农场、
  **#292 落地牧场**（见下「牧场半边」节）。

全部新代码在 `src/shim/`，翻译类一行不动（照译的 ROLL_OVER/MOUSE_OVER/
ROLL_OUT 监听保持原样，被合成事件自然喂到）。deviation 候选「悬停→长按
500ms」「触屏隐藏工具光标层」「动作瞬间显示」「工具栏按钮高亮」在
`TouchInput.hx` 类头点名，由人登进 `spec/deviations.json`，agent 不写。

## 结构

| 件 | 职责 |
|---|---|
| `src/shim/TouchGestureModel.hx` | 纯状态机：手势判定（IDLE/PENDING/HOVER/CANCELLED 四态）+ 合成指令队列（`TouchGestureAction`：SynthOver/SynthOut）+ 点击吞灭闸。不读真实时间、不做命中测试（时钟由 wiring 喂 getTimer 毫秒）。**单测受测面**，契约由 `test/shim/TouchGestureModelTest.hx` 钉死（时长边界表/容差边界/帧饿到点复检/跨手势隔离/目标配对） |
| `src/shim/TouchCursorFeedbackModel.hx` | #291 纯判定核：动作瞬显显示状态机（CLICK 显示、帧回 1/无剪辑/超时收层、换光标一律收、隐藏中 tick 不复活）+ 光标名→工具栏按钮下标映射 + CROPSEED 居中补位规则。**单测受测面**，契约由 `test/shim/TouchCursorFeedbackModelTest.hx` 钉死（裁决登记逐条在类头/测试注释） |
| `src/shim/TouchPastureFeedbackModel.hx` | #292 牧场纯判定核：动作瞬显显示状态机（**按帧迹分流终止**——帧离开过 1 再回 1＝播完即收；帧从未离 1 的无动作段光标走固定窗口到期收；无剪辑哨兵即收；超时只兜离 1 不回的病态）+ 光标名→牧场工具栏 Tool_* 按钮**类键**映射。**单测受测面**，契约由 `test/shim/TouchPastureFeedbackModelTest.hx` 钉死；为什么不能复用农场模型（click 覆写不统一、素材第 1 帧无 stop()）逐条登记在其类头 |
| `src/shim/TouchInput.hx` | 接线面：stage 捕获优先位拦截原生合成链、喂模型、把指令合成成显示树事件、光标层可见性拨动（农场按 TouchCursorFeedbackModel、牧场按 TouchPastureFeedbackModel）、SET_CURSOR（农场）与 ViewControl CURSOR/API（牧场）监听与两工具栏按钮高亮、`install` 幂等挂载。拦截设计/接线选型/实现参数的裁决逐条登记在类头（改本类先读类头） |
| `src/module/FarmApplication.hx:982` | 唯一接线点：`shim.TouchInput.install(this)`，startup 末尾、`RefreshButton.install`（:976）之后一行 |

**目标闸**：`install()` 体整段 `#if android`——html5/桌面编译进类但永不激活，
行为逐字节不变（web-smoke/T1 场景不漂移是本单验收线）。处理函数本体**不**加
闸：所有目标都过类型检查，本地 html5/eval 构建替 android 挡常规类型错；
android 专属面由 `tools/scan_cpp_typer.sh` 收口（lessons #18/#29）。

## 不能破坏的约定

- **原生 over/out 拦截按型分裂，不是四型一体**（stage 捕获 + priority
  1000 + stopImmediatePropagation）：
  - MOUSE_OVER/MOUSE_OUT **无条件吞**（原生走 `__dispatchStack` 手排
    三相，stage 居捕获链头，拦截有效）。不能改成「仅手势期吞」：openfl
    `Stage.__onMouse` 在**同一次调用**里先派 MOUSE_UP/CLICK、后做
    over/out 过渡——MOUSE_UP 入口模型已结帐回 IDLE，手势期判定会漏吞，
    随后那发原生 over 把刚收起的 Tip 又顶出来（真机现象 2 的翻版）。
    代价（已登记）：android 插硬件鼠标无 hover，本单是触屏单。
  - ROLL_OVER/ROLL_OUT **不可拦截**：openfl 原生 roll 走 `__dispatchTarget`
    只 at-target、**无捕获阶段可走**——stage 捕获监听对原生 roll 永远
    收不到，按下瞬间原生 ROLL_OVER 直接穿透到 at-target 非捕获监听。
    受影响面两类：hover-state 视觉（LipiSkin 悬停换帧，`approved:false`、
    issue 明示不在本单范围）与直挂 ROLL_OVER 的 showTip 系监听
    （ToolBar/ToolBoxBar/NavigationBar 的 onToolRollOver）——后者按下即
    出提示但有双兜底：原地手势由合成 ROLL_OUT 收掉（onToolRollOut →
    hideTip）、拖动由原生移动流收掉（hit target 变 → 原生过渡自然补发
    ROLL_OUT），净效果无残留，代价是按下期瞬态提示（结构上不可避免）。
    这是 openfl 事件体系的结构约束不是本层疏漏；吞掉穿透需要动翻译类
    监听（issue 禁止）或 openfl 引擎内部（仓库外）。onNativeHover 的
    四型注册保留只是对称保险，对原生 roll 实际无效。
- **down/move/up/click 一律放行**：press/drag/move-track/click 语义原样，
  只是 down/move/up 顺路喂模型、click 过吞灭闸。翻译类的拖动滚动、地块
  点击不因此变形。
- **合成 roll 必须逐层无条件派发**（见下），**合成 MOUSE_OVER/MOUSE_OUT
  必须冒泡**：ToolTipLayer 的 stage 级监听（`ToolTipLayer.hx:123`）靠冒泡位
  收到 over 出 Tip；不冒泡 = 按钮长按无 Tip（另一形态的漏）。
- **over/out 的 target 严格同对象**（按下命中的子目标，移动/抬起不换）：
  ToolTipLayer 把 ROLL_OUT 摘在 over 命中的组件本体上（`:64`/`:133`），
  target 不配对监听器收不到、Tip 残留——正是本单要修的症状。
- **点击吞灭＝stopImmediatePropagation**（模型武装位一次性消费）：长按出过
  Tip 的手势，其抬起配对的 CLICK 在到达任何业务监听前终止。武装不跨手势：
  下一次 onDown 清残留（抬起落在目标外时原生不产 click，武装留着会吞掉
  下一次正常点击）。
- **光标层只拨层 visible，不动层内逻辑**：两套翻译的 CursorLayer 都只拨子剪辑
  visible、从不写层自身 visible，层级拨动不会被翻回来；剪辑在层隐藏期间
  照播（openfl `__enterFrame` 广播不判 visible——这正是「隐藏能当常态、
  瞬显只拨可见性」的结构底座，stageClick 的 gotoAndPlay(2) 不需要本层
  重复驱动）。农场层经 `getLayerByName(Consts.LAYER_CURSOR)`（`CursorLayer.hx:34`
  登记名，RefreshButton 取 LAYER_TOPMOST 同款通道）：#291 起 visible =
  TouchCursorFeedbackModel 状态，开/收两路立即拨动（CLICK 非捕获监听 +
  ENTER_FRAME 心跳），10 帧周期复扫只兜场景重建的新实例。牧场层是
  `Master2.addCursorLayer` 的局部变量、无名字，按类型
  `mc.view.main.cursor.CursorLayer` 扫显示树取实例：#292 起同样
  visible = TouchPastureFeedbackModel 状态、开/收两路立即拨动——层实例走
  缓存通道（findPastureLayer **只读缓存＋`stage==null` 离队即时作废，不扫
  树**：帧迹观察读 `Cursor.currentCursor` 静态位、不消费层缓存，每帧走
  缓存的只有可见性拨动，未命中必须零成本 no-op——牧场层在当前构建里
  不存在（mcloader 未翻译、进牧场走 `QzoneJSAPI.toApp` 外跳），未命中若
  带扫树就是每帧全树遍历，10 倍超出 #231/#291 登记的复扫扫描频次上限
  （~每 0.4s 一次）；扫树唯一时机＝`applyCursorLayers` 复扫周期，并进
  `sweepToolbars` 同一次全树遍历、每周期先见先得——#231 `sweepCursorLayers`
  同款发现语义，Master2 重建后新实例先见即接上，旧引用随容器离队即时
  作废、重扫等下一复扫周期，新层装载后最多 ~0.4s 保持建层默认可见，与
  #231 复扫置隐同款窗口）。光标层的翻译代码头注已预留本适配层（「shim
  适配层按 spec/interaction-map.json 决定，不进翻译类」）。
- **#291 瞬显触发监听必须挂 stage 非捕获位**（priority 0，CursorLayer.
  stageClick 同位）：点工具栏按钮的 CLICK 被 ToolBar.onToolClick 末尾的
  stopPropagation 挡在 stage 之外（原版「选工具那一下不播动作段」正由此
  来），挂捕获位会连按钮点击一起闪光；被长按吞灭的 CLICK 在捕获位就被
  掐死、天然到不了非捕获触发器。
- **高亮不往 ToolBar.hx 加一行**：ToolBar._tools 私有 + refresh() 重建
  按钮实例，高亮接线以类型扫描拿 ToolBar 实例、用符号绑定 shim 类
  （ToolHand/ToolTheft/OneClickHand/ToolHoe/ToolInsect/ToolWeed/
  ToolFishNet/ToolFishNetAll）解析「下标→按钮实例」，写 openfl 真属性
  `filters`（幂等短路：只在状态变化时写，setter 会 clone 标脏触发重
  光栅化）；高亮跟 SET_CURSOR 名走、显示跟 CLICK 走，两路互不拖累。

## 合成事件的派发形态（为什么这么发）

openfl 原生 over/out 的派发通道是**不对称的**（`Stage.__onMouse`）：

- MOUSE_OVER/MOUSE_OUT 走 `__dispatchStack`——完整三相（祖先捕获 →
  at-target → 冒泡）。合成对齐：在命中子目标上 `dispatchEvent(bubbles=true)`。
- ROLL_OVER/ROLL_OUT 走 `__dispatchTarget`——**只 at-target、不穿捕获**。
  Flash/AS3 语义里 roll 是「新进/新出的每个祖先-or-self 各一发、且各带完整
  捕获」，于是照译的 `useCapture=true` roll 监听
  （`FarmLandsView.hx:247-248`，地块长按出 LandInfoTip 的链路；spec
  hover-detect 条「父级捕获监听照译后自然收到」）在 openfl 原生路径上
  **永远收不到**。合成用**逐层无条件派发**补：命中链上祖先-or-self（含
  叶子）逐层各一发完整捕获→at-target（target=item、外层→内层、**无
  `hasEventListener` 短路**）。为什么短路不能有——三个结构性死点叠加
  （eval 实证对照组逐条复核过，详见 lessons 2026-12-14 条目）：
  1. openfl `__dispatchEvent` at-target 期 capture 监听永不触发——捕获
     监听只能靠「打在它们下方某子孙上的一发」的捕获路径收到；
  2. **有意义的 target 经常不是命中叶子**：作物/地块素材都是可交互子孙
     （整条地块子树无任何 `mouseChildren=false`），作物覆盖的地块上命中
     叶子是 `__crop__` 素材实例，过不了原版 `target.name` 过滤——原版
     悬停出作物详情靠的是打在 `LandItemRender` 本体上那一发，而它**没有
     任何 ROLL 监听**，短路一跳过整链死亡（作物覆盖地块正是 hover-detect
     的主用例）；
  3. 无监听层的派发对非捕获监听只是事件流空跑，成本忽略。
  原版 Flash 桌面这功能是好的——反证 Flash 逐层 roll 对无监听对象也发，
  openfl 原生 `hasEventListener` 短路本就偏离 Flash 语义。多重触发登记：
  捕获监听单次 over/out 收到逐层各发、target 各异，这正是 Flash 原生 roll
  的多重性，原版 handler 的 `target.name` 过滤为这层多重性存的。
- 发序对齐原生过渡：out = MOUSE_OUT → ROLL_OUT 们；over = ROLL_OVER 们 →
  MOUSE_OVER。坐标载体 localX/localY 按派发对象 `globalToLocal(触点)`，
  openfl dispatchEvent 从 local 反算 stageX/stageY——ToolTipLayer.
  setPosition 读到的就是触点值。
- 自产事件也过自家拦截链，派发期间 `m_synthesizing` 置位放行（openfl
  派发同步单线程，闸不会误放外来事件）。

心跳是 stage 的 ENTER_FRAME：按住不动时 500ms 到点全靠它（24fps 最坏 ~42ms
迟到，「约 500ms」内）；模型在每个输入事件入口（move/up/tick）都先复检到点
再处理本事件——帧饿时满时长抬起也绝不当普通点击放行。

## 实现参数（issue #231 / #291 自决项登记）

- `TouchGestureModel.LONG_PRESS_MS = 500`：spec hover-tip 条原文「按住不动
  约 500ms」；「约」的实现化＝`>=`（恰 500ms 出 Tip，BootRetryModel 看门狗
  同款到点即发先例）。
- `TouchInput.TOLERANCE_PX = 12` 逻辑舞台单位：Android 触摸 slop 8dp 折
  ~9 单位（PlayerBox 1024 宽重映射，1080p 下 ~2.29 物理 px/单位）+ 500ms
  按住期指抖 ~30% 余量；远小于地块宽（`FarmLandsView.ITEM_WIDTH` =
  204×0.75 = 153），钉死的按下目标与视觉「按的那块」不会错位。位移度量用
  欧氏（契约不钉度量，测试只喂轴对齐量）。
- `TouchInput.FLASH_TIMEOUT_MS = 2000`（#291）：瞬显窗口超时安全网——农场
  已注册光标剪辑第 1 帧帧脚本全是 `stop()`（最长动作段 CursorWater 24 帧
  @24fps≈1000ms，swf.xml:60226），帧正常时帧回 1 即收，2 倍余量只兜病态。
- 工具栏按钮高亮 = `GlowFilter(0xFFFF00, 1, 6, 6, 3, 1)` 单件黄辉光滤镜：
  取值与理由全段登记在 `TouchInput.hx` 类头「实现参数登记」节。

## 牧场半边（#292）：与农场的结构性差异和接线通道

牧场（Master2 的 `mc.view.main.cursor` 族）与农场光标是**撞名不同族**
的两套（见 pasture-cursor.md 开篇警告），同一套 spec 规则的落地通道
因此全不一样：

- **终止信号不能照抄农场「帧回 1＝播完」**：农场工具光标剪辑第 1 帧帧
  脚本全是 `stop()`，播完绕回即停；牧场素材第 1 帧**没有** stop()——
  多帧素材（CursorFly 7 帧/CursorFlapper 4 帧/CursorClearBB 15 帧，
  commonui_v_12）常态循环，单帧素材（CursorPesticide/CursorHoe/
  CursorShouHuoAll）的 `gotoAndPlay(2)` 落不进任何帧、帧恒为 1。判定
  改为**按帧迹分流**（issue「终止信号按各光标 click 覆写的实际行为定，
  无明确终止的怎么收尾 agent 自决并登记」的登记面，全表在
  TouchPastureFeedbackModel 类头）：帧离开过 1 再回 1＝播完一整圈即收
  （loop 素材段界在第 1 帧）；帧从未离 1（click 空钩子的姿态光标
  Cursor_ShouHuoAll/单帧素材/七夕捐赠系——没有动作段可播）走固定窗口
  PASTURE_NO_SEGMENT_WINDOW_MS=600ms 到期收；超时 2000ms 只兜「离 1
  不回」的病态、不抢固定窗（注册值 fixed<=timeout 保证不倒挂）。
  **多帧素材常态循环意味着隐藏期间帧也在走**——隐藏中 tick 不复活的
  防线比农场更不能松；且剪辑不可见照播（openfl __enterFrame 不判
  visible）正是帧迹观察可行的结构底座。
- **光标名通道**：牧场无 cursorCtrl——读 `mc.view.main.cursor.Cursor.name`
  静态位（`setCursor`/`setCursorForAPI` 两路都先写 name 再派事件，CURSOR
  与 API 两通道全覆盖）。换光标信号挂 `ViewControl.getInstance()` 的
  `mc.events.CursorEvent` CURSOR/API 两路（全局单例事件总线，install 即
  挂，装载时补喂 Cursor.name 现值）。
- **帧号观察通道**：牧场光标实例是 Sprite 无时间轴，动作播的是它的
  第 0 子件（内层素材剪辑，九光标 ctor 同文 addChild；CursorTool 的
  _cursor 由 cursorArgument setter 补挂）。读 `Cursor.currentCursor`
  静态公共位（setCurrentCursor 同步点）的 `getChildAt(0)`，无实例/
  实例离队/无子件/非 MovieClip 归 0 哨兵收层。
- **箭头集多一个名字**：除字面量 `"CursorArrow"`，`"Cursor_Wild_Arrow"`
  （Pasture.changeCursor 经 API 通道设的野外导航中性光标）并入箭头集
  ——CLICK 不显示、显示中来了也收层。
- **高亮判定与农场不同**：牧场 `ToolBase.enabled` 置灰走 ColorMatrixFilter
  写 filters——农场「filters 非空 ⇔ 本层高亮」在牧场会误伤置灰按钮。
  改为参数级识别本层辉光（openfl set_filters 逐件 clone，身份比对恒假；
  GlowFilter(0xFFFF00,1,6,6,3) 参数同形即本层所施），写动只增删本层
  那一件、游戏自身滤镜原位保留。按钮识别按类型——按钮是
  `mc/view/farm/toolBar/Tool_*` 符号绑定类实例（ToolBar addTool 逐件
  装配，showMe 只拨 visible 不增删子件），类键映射是模型的纯函数
  `buttonKeysForCursor`。
- **触点补位**：牧场 cursorMove 一律 stageX/Y 原点落位、无农场 CROPSEED
  式居中特例，补位就是 CLICK 受理时直写 `Cursor.currentCursor` 的 x/y。
- 选工具那一下不播动作段与农场同形：牧场 toolClick 末尾同样有
  `stopPropagation`（mc/view/farm/ToolBar.hx:140），触发监听挂 stage
  非捕获位即可与 CursorLayer.stageClick 严格同集。

## 单测口径

`test/shim/TouchGestureModelTest.hx`、`test/shim/TouchCursorFeedbackModelTest.hx`
与 `test/shim/TouchPastureFeedbackModelTest.hx` 只测判定核（时钟/帧号喂
合成值，target 用匿名对象令牌）；拦截/命中/派发/光标层拨动/事件接线/
工具栏实例发现/高亮样式落地/触点补位安装归 CI 场景与真机验收，不进单测。
给模型加行为先看测试文件头注的「归 implement 不进单测的面」清单——扩
契约走新 issue 的 write-tests，不在本单测试里追加（test/** 只增不改）。
