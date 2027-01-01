# 触屏输入适配层（#231 / #9 / #291 / #292 / #321 / #324 / #382 / #452 / #462 / #484，port 层有意偏差）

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
  target 合成 over/out（父级捕获监听照译后自然收到）」。**#440 修订
  （所有者 2026-12-28，hover-detect 条例外段）**：农场地块
  （LandItemRender，作物详情 LandInfoTip）**不再响应长按，改为点击常显**
  ——轻点即合成 over 调出详情、抬起后不消失；下一次在**任意位置**按下
  合成 out 收起（点到另一块地则换成那块地的详情）；按住多久松开都算一次
  点击（无 500ms 到点判定）；配对 CLICK **不吞**（收获/播种/铲地等工具
  动作照常执行）；荒地与扩建牌不适用（waste 门——扩建牌只挂 waste 渲染
  器，FarmLandsView.hx:763-773）。实现面：判定核分叉＝
  TouchGestureModel.onDown 第 5 参 persistentTarget（独立指令构造
  SynthOverPersistent——#382 审计词表 tip=1 含义「配对 CLICK 会被吞」，
  常显不吞不得误记，手势行记 tip=persist、不武装配对账）；接线＝
  TouchInputRuntime.findLandInfoTarget 沿 parent 解析**渲染器本体**（不是
  命中叶子——__crop__ 叶子收获后离树，记叶子则收起的 SynthOut 派不到
  FarmLandsView 捕获监听、详情残留）+ 离树兜底（冲账 SynthOut 目标
  stage==null 时整发跳过、改调 FarmApplication.hideTip——严格绑定按下批，
  普通 SynthOut 不动）。契约三测试：test/shim/TouchGesturePersistentTest.hx
  （判定核）、TouchGestureAuditPersistentTest.hx（审计词表）、
  TouchLandInfoWiringTest.hx（真实 FarmLayer/LandItemRender 全链）。
- **hover-cursor**：不映射悬停——游戏自绘光标**常态隐藏**（农场 + 牧场
  两套），指尖不常驻工具图标。**所有者 2026-12-20 修订（#291，PR #288）**：
  #231 的整层隐藏连带吞掉了原版只由光标承载的**选中反馈与动作动画**
  （真机反馈「点铲子没反应、铲地没动画」——原版工具栏无选中态、铲地
  动画就是光标剪辑自身 stageClick 的 gotoAndPlay(2)），改为两条例外：
  ①**动作瞬间显示**——非箭头工具光标在到达 stage 的 CLICK 时
  于触点显示、播原版动作段、播完自动回隐藏不残留；箭头光标始终隐藏。
  ②**工具选中态由工具栏按钮高亮表达**——触屏新增视觉，样式是实现
  参数（TouchInput.hx 头注登记 GlowFilter 取值与理由）。#291 落地农场、
  **#292 落地牧场**（见下「牧场半边」节）。**#321（2026-12-23 真机反馈）
  修两处接线缺陷 + 补两个反馈面**：合成 ROLL_OUT 不再派给场景层
  （FarmLayer/RollCollection——见下「#321 接线缺陷」节）；种子/道具光标
  （CURSOR_STYLE_CROPSEED/CURSOR_STYLE_TOOL，外层纯代码 MovieClip 恒 1 帧）
  补固定显示窗口 FARM_NO_SEGMENT_WINDOW_MS（按牧场同款帧迹分流——#321
  初值 600ms，// changed for #452 收紧到 250ms，见「实现参数」节）；
  工具栏按钮高亮改写按钮**显示态**（SimpleButton 本体 filters 永不上屏，
  openfl 渲染器证据见 TouchInputRuntime 类头）；背包选中种子加格子高亮
  （判据＝`_type + "," + _cId` 与 `CursorControl.cursorArgument` 相等——
  // changed for #452 滤镜换橙色内侧发光 BAG_GLOW，见「实现参数」节）。
- **#324 列表内容拖动**（所有者 2026-12-23 直接提出，issue 正文即批准
  依据）：原版 qui 列表只响应滚动条拖拽与滚轮，触屏没有滚轮、按住商店/
  仓库内容区拖动没有反应。补第二条滚动通道：按下沿父链找**最近的可见
  且可用**纵向滚动宿主（起点在滚动条自身上则不介入、找不到则农场场景
  平移照旧），纵向位移超容差（复用 TOLERANCE_PX=12）进入内容拖动、内容
  跟手，抬起吞掉配对 CLICK（松手不误开购买窗）。判定核
  `TouchListScrollModel`、接线见下「#324 列表内容拖动」节。
- **#484 悬停提示准入闸**（所有者 2026-12-29 自动测试 run 52522446062
  现象 1）：#231 的穿透登记曾认为穿透瞬态提示「无残留」——那只对**手势
  期内**成立。漏掉的形态：**窗口关闭露出底下控件时，没有手指按着也会
  收到原生 ROLL_OVER**（商店点「确定」→ 购买窗关闭 → 手指位置底下的
  商店格子收到 openfl 抬起后段过渡/补鼠标移动派发的原生 ROLL_OVER →
  onTileItemOver → showTip），手指早已抬起、永不产生配对 ROLL_OUT，说明
  一直残留；商店/仓库/背包/工具栏/右上角图标所有挂 ROLL_OVER 出说明的
  监听同受其害。ROLL_OVER 本体依旧拦不住，收在提示总线侧：触屏层以
  priority 1000 监听 m_app 的 TipEvent.TIP_SHOW，**没有手指按着、又不是
  触屏层自己合成的**就拦下（stopImmediatePropagation 挡在 TipLayer 的
  priority-0 监听之外），拦下的同时联动一发 TIP_HIDE 把窗口关闭时带出
  的残留说明一并收掉。判定核 `TouchTipGateModel`、接线见下「#484 悬停
  提示准入闸」节；不误伤面：按下期的穿透瞬态提示（手指通道放行）、
  #440 地块轻点常显详情（合成授权通道——授权在手指抬起后仍有效）。

全部新代码在 `src/shim/`，翻译类一行不动（照译的 ROLL_OVER/MOUSE_OVER/
ROLL_OUT 监听保持原样，被合成事件自然喂到）。deviation 候选「悬停→长按
500ms」「触屏隐藏工具光标层」「动作瞬间显示」「工具栏按钮高亮」「商店/
仓库列表内容区按住拖动滚动」在 `TouchInput.hx` 类头点名，由人登进
`spec/deviations.json`，agent 不写。

## 结构

| 件 | 职责 |
|---|---|
| `src/shim/TouchGestureModel.hx` | 纯状态机：手势判定（IDLE/PENDING/HOVER/CANCELLED 四态）+ 合成指令队列（`TouchGestureAction`：SynthOver/SynthOut/**#440 SynthOverPersistent**）+ 点击吞灭闸 + **#440 常显支**（onDown 第 5 参 persistentTarget：无到点判定/不武装吞灭/容差内抬起产常显 over 并记 held/下一次 onDown 唯一冲账口产 SynthOut(held)）。不读真实时间、不做命中测试（时钟由 wiring 喂 getTimer 毫秒）。**单测受测面**，契约由 `test/shim/TouchGestureModelTest.hx` 钉死（时长边界表/容差边界/帧饿到点复检/跨手势隔离/目标配对）+ `test/shim/TouchGesturePersistentTest.hx` 钉常显支（轻点生命周期/无到点判定/拖动取消/held 冲账纪律） |
| `src/shim/TouchCursorFeedbackModel.hx` | #291 纯判定核 + #321 增量：动作瞬显显示状态机（CLICK 显示、帧回 1/无剪辑/超时收层、换光标一律收、隐藏中 tick 不复活；**#321 固定窗族**——CROPSEED/TOOL 按牧场同款帧迹分流+构造注入的固定窗（注册值 250ms，// changed for #452——模型本身不持数值、窗值由 wiring 注），族内 frame==0 中性）+ 光标名→工具栏按钮下标映射 + CROPSEED 居中补位规则 + 背包格子选中判据 `bagCellMatches`。**单测受测面**，契约由 `test/shim/TouchCursorFeedbackModelTest.hx`（一参构造＝族未激活的 #291 行为）与 `test/shim/TouchCursorFixedWindowTest.hx`（族行为）、`test/shim/TouchBagHighlightTest.hx`（背包判据）钉死（裁决登记逐条在类头/测试注释） |
| `src/shim/TouchPastureFeedbackModel.hx` | #292 牧场纯判定核：动作瞬显显示状态机（**按帧迹分流终止**——帧离开过 1 再回 1＝播完即收；帧从未离 1 的无动作段光标走固定窗口到期收；无剪辑哨兵即收；超时只兜离 1 不回的病态）+ 光标名→牧场工具栏 Tool_* 按钮**类键**映射。**单测受测面**，契约由 `test/shim/TouchPastureFeedbackModelTest.hx` 钉死；为什么不能复用农场模型（click 覆写不统一、素材第 1 帧无 stop()）逐条登记在其类头 |
| `src/shim/TouchListScrollModel.hx` | #324 列表内容拖动纯判定核：宿主解析静态（`findScrollBase` 父链最近可见且可用的纵向滚动宿主——双通道：真 ScrollBase 公共字段 `vScrollBar` 三读 visible/enabled/scrollMode，替身走 ClipProps 令牌；**LINE 行单位宿主不算可用**（scrollMode==LINE 不介入——review-impl 2026-12-24 驳回点收口，单位是行+整表 rebuild+批准面外，机器依据在模型类头「implement 增补」节）；`isScrollbarHit` 滚动条子树不介入）+ 钳制纯公式（`clampContentPosition` 钳 [0, maxScrollPosition−pageSize]，上界为负坍缩 0）+ 三态手势机（IDLE/PENDING/DRAGGING：onset＝|v| 严格超容差且 |v|>=|h| 纵向主导含 45°；DRAGGING 粘性、每 move 产一条**全量位移取负**的增量；抬起武装一次性吞灭）。**单测受测面**，契约由 `test/shim/TouchListScrollModelTest.hx` 钉死（28 用例含对角归属表/钳制表/LINE 排除表/粘性/吞灭不泄漏） |
| `src/shim/TouchGestureAuditModel.hx` | #382 手势审计纯判定核：拦截链观测（onDown/onUp/onClick 的坐标+命中链、onTipFired 回报——move/tick 不喂）→ 可区分四候选的日志行三元组 {level, category, message}（手势行/CLICK 行吞灭来源判词/noPairedClick 残留预警；category 恒 CAT_GESTURE，来源词表 DiagLog.SWALLOW_* 不手拼）。**#440 增量**：onPersistentTipFired 常显回报（wiring 泵出 SynthOverPersistent 时调）——手势行 tip 段三值 1/persist/0，常显**不武装配对账**（配对 CLICK 不被吞且可能不来，noPairedClick WARN 是长按候选 2 的判据面，常显冲出即假预警）。不落盘不碰显示对象不读真实时间。**单测受测面**，契约由 `test/shim/TouchGestureAuditModelTest.hx` 钉死（四候选序列表逐字格式 + 判据两两可区分 + 防御位/延迟冲账/拷贝语义/unknown 渲染/链段构造表）+ `test/shim/TouchGestureAuditPersistentTest.hx` 钉常显词表 |
| `src/shim/TouchTipPlacement.hx` | #462 长按提示摆放纯逻辑（规格数值 非自决——spec hover-tip 条所有者 2026-12-29 修订原文「至少 45 个逻辑单位」）：`place(fingerX, fingerY, tipWidth, tipHeight, stageWidth, stageHeight)` → 左上角坐标。几何契约逐条在类头：默认左上（右缘不超过手指、下缘在手指上方 45）、左边放不下贴屏幕左边（竖直约束不变）、上方放不下放手指左侧（右缘离手指 45、上边贴屏幕顶）、任何情况不进手指右下方开象限。纯函数无副作用——接线对拍依赖同输入逐位一致。**单测受测面**，契约由 `test/shim/TouchTipPlacementTest.hx` 钉死（表驱动六用例 + 高向防御行 + 未钳位域跟随严格变化） |
| `src/shim/TouchTipGateModel.hx` | #484 悬停提示准入闸纯判定核：两通道或允——**手指按着**（onFingerDown/onFingerUp）放行（按下期穿透瞬态提示是结构保留面，收编归配对 out 不归闸）；**合成授权开着**（onSynthOver/onSynthOut——SynthOver/SynthOverPersistent 同喂 over）放行，授权在手指抬起后仍有效（#440 异步详情链 TIP_SHOW 晚于整次手势到达）、配对合成 out 是唯一冲账口；两通道皆否拦下（窗口关闭穿透 show 的落点）。授权是配对口语义不是计数器，重复喂入幂等。不读事件不读真实时间。**单测受测面**，契约由 `test/shim/TouchTipGateModelTest.hx` 钉死（准入主表八行 + 幂等防御位） |
| `src/shim/TouchInput.hx` | #321 起缩为**接线点 + 登记面**：`install`（目标闸 + 幂等闸，委托 TouchInputRuntime）+ 实现参数常量（TOLERANCE_PX/FLASH_TIMEOUT_MS/PASTURE_*/FARM_NO_SEGMENT_WINDOW_MS）+ 拦截设计/合成事件形态/接线选型/参数取值的历史裁决登记（类头——改接线先读它） |
| `src/shim/TouchInputRuntime.hx` | **接线实现**（#321 从 TouchInput 的 `#if android` 段提取成实例类，构造即接线：`new(stage, app)`）：stage 捕获优先位拦截、喂模型、合成派发（ROLL_OUT 跳过场景层）、光标层可见性拨动、SET_CURSOR/ViewControl 监听、两工具栏高亮（农场写按钮显示态）+ 背包格子高亮对账、ENTER_FRAME 心跳与复扫；**#324 增量**：down/move/up 喂 TouchListScrollModel + 增量流钳写 `vScrollBar.scrollPosition`（fold 进按下起始位快照，见下「#324 列表内容拖动」节）+ CLICK 吞灭闸两核并联。#321 的接线裁决（排除名单/内层帧号通道/SimpleButton 态写入/背包对账）与 #324 的接线/喂养裁决登记在其类头。**接线级测试受测面**：`test/shim/TouchInputWiringTest.hx` 用真实 FarmLayer + CursorLayer + eval 替身 Stage 走「按下→抬起→CLICK」全链；`test/shim/TouchListScrollWiringTest.hx` 用空实例 TileList + 真 VScrollBar 走「按下→move→抬起→CLICK」断言 scrollPosition 网格读回与吞灭。**#382 增量**：拦截链四口喂 TouchGestureAuditModel（onDown/Up/Click 坐标+命中链、pump 泵出 SynthOver 时 onTipFired 回报）+ drainLines 逐条 DiagLog 落盘（接线契约三条见下「#382 手势审计接线」节——onUp 结账在 pump 后是硬序，接错会把 tip=1 丢成 armed-residue 误归）。**#462 增量**：EXIT_FRAME 帧钩子摆放改写——长按窗内（pump 的 SynthOver 置位/SynthOut 复位，常显支不开窗）把 TipLayer 子件里的跟随族提示按 TouchTipPlacement.place 输出直写 x/y（帧末、同帧渲染之前，首次可见即新位）；族白名单 isFollowTip（MouseTip/CropInfoTip/DiyMouseTip/HistoryItemTip，LandInfoTip 显式排除）+ TipLayer 类型扫描缓存发现。接线裁决五条（窗口/族判定/发现通道/改写/html5 不变）与穿透面登记在其类头「#462」节，接线级契约 `test/shim/TouchTipPlacementWiringTest.hx`。**#484 增量**：TIP_SHOW 准入闸接线——m_app 的 TipEvent.TIP_SHOW 挂 priority 1000 拦截点（抢在 TipLayer 的 priority-0 注册之前——同优先级按注册序派发会落在它后面失去拦截面）、手指态在 onTouchDown/onTouchUp 捕获优先位入口喂（m_gestureActive 结帐序镜像）、合成授权在 pump 的 SynthOver/SynthOverPersistent/SynthOut 三支**派发前**喂（#440 离树兜底跳过的冲账 out 照样喂）、拦下即 stopImmediatePropagation + 联动 TIP_HIDE（FarmApplication.hideTip 同款通道，幂等无害）。逐条裁决与穿透面登记在其类头「#484」节，接线级契约 `test/shim/TouchTipGateWiringTest.hx` |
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
    ROLL_OUT），净效果是按下期瞬态提示（结构上不可避免）。
    **「无残留」的更正（#484，2027-01-01）**：该净效果只对**手势期内**
    的穿透成立——**没有手指按着时**窗口关闭露出底下控件也会收到原生
    ROLL_OVER，带出的说明无配对 out 收编而残留（issue #484 现象 1）；
    收编改在提示总线侧（TIP_SHOW 准入闸），见「#484 悬停提示准入闸」节。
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
  `sweepScene` 同一次全树遍历、每周期先见先得——#231 `sweepCursorLayers`
  同款发现语义，Master2 重建后新实例先见即接上，旧引用随容器离队即时
  作废、重扫等下一复扫周期，新层装载后最多 ~0.4s 保持建层默认可见，与
  #231 复扫置隐同款窗口）。光标层的翻译代码头注已预留本适配层（「shim
  适配层按 spec/interaction-map.json 决定，不进翻译类」）。
- **#291 瞬显触发监听必须挂 stage 非捕获位**（priority 0，CursorLayer.
  stageClick 同位）：点工具栏按钮的 CLICK 被 ToolBar.onToolClick 末尾的
  stopPropagation 挡在 stage 之外（原版「选工具那一下不播动作段」正由此
  来），挂捕获位会连按钮点击一起闪光；被长按吞灭的 CLICK 在捕获位就被
  掐死、天然到不了非捕获触发器。
- **合成 ROLL_OUT 不派给场景滚动层**（#321 根因 1）：synthRoll 逐层派发
  时跳过 `framework.layers.FarmLayer` 与 `mc.view.farm.RollCollection`——
  抬指≠指针离开场景层；不跳的话 FarmLayer.onRollOut → useSystemCursor(true)
  → SWITCH_CURSOR "system" 把光标剪辑 visible 藏掉，紧跟的 CLICK 里
  stageClick 早退、动作段永不播（RollCollection.onRollOut →
  Cursor.useSystem(true) 同形）。**只排除 ROLL_OUT**：长按期的合成
  ROLL_OVER 派到 FarmLayer 走 useSystemCursor(false)，与原生按下过渡的
  状态幂等，桌面悬停语义保留面不动。链上其余各层照发——#231 的 Tip
  收尾靠的就是叶子/中层容器照收（接线级测试第二个用例钉死不回退）。
  更小的修法不可得：排除位只能在 wiring 侧（改翻译类监听/改 openfl 引擎
  都越权，吞整发会回退 #231）。
- **CursorTool 的动作段读内层帧号**（#321 根因 2 接线）：外层是纯代码
  MovieClip 无资产时间轴（openfl currentFrame 恒读 1），farmCursorFrame
  对 `common.view.cursor.CursorTool` 读 `getChildAt(0)`（内层素材剪辑）
  的 currentFrame；CursorCropSeed 不走内层读（内层是静态 Sprite），外层
  恒 1 正落固定窗族的「帧从未离 1」分支。固定窗族（CROPSEED/TOOL）的
  终止规则在 TouchCursorFeedbackModel 类头「固定窗族」节——族内
  frame==0 中性不收层（与牧场 0 哨兵收层同名不同源，测试裁决登记）。
- **高亮不往 ToolBar.hx 加一行**：ToolBar._tools 私有 + refresh() 重建
  按钮实例，高亮接线以类型扫描拿 ToolBar 实例、用符号绑定 shim 类
  （ToolHand/ToolTheft/OneClickHand/ToolHoe/ToolInsect/ToolWeed/
  ToolFishNet/ToolFishNetAll）解析「下标→按钮实例」，写 openfl 真属性
  `filters`（幂等短路：只在状态变化时写，setter 会 clone 标脏触发重
  光栅化）；高亮跟 SET_CURSOR 名走、显示跟 CLICK 走，两路互不拖累。
  **#321 修正写动目标：农场按钮辉光写按钮的三个显示态
  （upState/overState/downState），不写 SimpleButton 本体**——openfl
  9.5.2 全渲染器直接渲染 `__currentState`、不经 `__updateCacheBitmap`，
  按钮本体的 filters **永不上屏**（#291 真机上铲子钮高亮不可见的根因，
  issue #321 验收第 4 条核实；态是 AnimateButtonSymbol 每实例新建的
  普通显示对象，走常规 cacheBitmap 滤镜路径）。判定按参数级 indexOfGlow
  （牧场/背包同形），hitTestState 无渲染面不写。
  **#437（2026-12-27）两件修复**：indexOfGlow 只比 CacheHiRes 不缩放的
  参数（color/alpha/strength/quality/inner/knockout，**不含 blur**——
  android 上 blur 已被 ×k，连 blur 比会认不出自己的辉光、复扫每 10 帧
  叠一枚并整组指数叠乘，blur 6 → 1952/缓存 ≈3.4GB 闪退）；三写点
  （背包格/农场钮态/牧场钮）读取面走 `CacheHiResRuntime.baseFiltersFor`
  取未缩放基值——直接读 filters 会把缩放值写回、触发 CacheHiRes 整组
  再乘 k（基值机制与普查规则见 cache-hires.md）。
- **背包格子高亮走全树复扫对账**（#321 第 3 项）：复扫的唯一全树遍历
  （TouchInputRuntime.sweepScene）路过每个在场 PackItem 即对账——
  `Std.isOfType(data, BagItem)` 强转读 `_type/_cId`（ListItemRenderer.
  data 是 Dynamic，强转后是实体 Int 字段，不走 Dynamic 裸读），判据＝
  `TouchCursorFeedbackModel.bagCellMatches`（写入处 MyBagView.onChildClick
  setCursor 第二参的同一公式）。辉光增删参数级 indexOfGlow 只动本层那
  一件——宿主 ListItemRenderer 的悬停滤镜是游戏侧写入方
  （onRollOver/onRollOut 写 Style 滤镜），身份式判定会误伤（牧场 ToolBase
  置灰的同款处理）。换选即换格、换光标即全灭（参数串失配的机器面）；
  列表重建格子由复扫重施兜底。
- **#324 写位置走 `scrollPosition` 不走 `thumbPosition`，增量折叠进按下
  起始位**：`ScrollBar` 的 setter 会经 `scrollChange` 按滑块占比反推做
  **窄化回读**（floor(percent×(max−pageSize))——滑块行程 ≪ 内容高度，
  写 X 读回的是网格不动点）。所以每条增量都折进「按下时读一次的起始位」
  而不是上一读回值——逐条读回会把窄化误差滚进手势；起始位在按下时读
  一次，此后本手势不重读（内容 mid-gesture 重建属下一次按下的事）。上
  界钳 maxScrollPosition−pageSize 是 shim 的责任面（setter 只钳下界 0）。
- **#324 介入面严格四闸**：宿主解析（父链最近的**可见且可用**纵向滚动
  宿主——enabled 由 `ScrollBar.contentChange` 按 maxScrollPosition<=
  pageSize 反写，内容不足一屏即禁用，此时没有可滚动区间，介入只会空甩）、
  **行单位宿主不介入**（scrollMode==LINE 的纵向滚动条不算可用——单位
  是行不是像素，像素位移按行写入不是「内容跟手」且每 move 触发 ListBase
  子类的整表 rebuild 销毁命中条目（onScrollChange→rebuild，
  legacy ListBase.as:473-475/:130-188）；行表宿主＝ComboBox 下拉件
  `new List`（ListBase 构造置 LINE、showVScroll 拷进滚动条）在本单批准
  面外，接入即越权——排除严格绑定 LINE 相等，null（TileList/Canvas 的
  机器面：vScrollMode 私储恒 null 照拷）/"pixel"/未来新值照常介入，
  2026-12-24 review-impl 驳回点收口）、滚动条子树不介入（滑块/轨道/箭头
  原生拖动语义原样）、宿主外不介入（农场场景平移不受影响——嵌套形态
  如仓库 PlantsPage 的 Canvas 套 TileList，内层无可用滚动条时继续往外
  解析到 Canvas；内层 LINE 同样越过继续往外）。
- **#324 长按链喂养照常，不做 inContentDrag 冻结门**：write-tests 登记
  的「DRAGGING 期间不向 TouchGestureModel 喂 move/up」手部经 implement
  核实机械上不可用（推导在 TouchInputRuntime 类头「#324 长按链喂养
  裁决」节）——字面冻结只断 move/up 不断 tick，PENDING 会在拖动中途满
  500ms 被 ENTER_FRAME 心跳补发 SynthOver（拖动中出 Tip，正是 issue 第
  4 条禁止的）；而「长按已出 Tip 再转拖动」的交叠面恰恰需要 onset move
  到达长按链去触发移出容差支的 SynthOut 收 Tip。喂养照常自洽的根：两核
  容差同源同值（都注 `TouchInput.TOLERANCE_PX`），onset 判据 |v| 严格
  超容差时长按链的欧氏度量（≥|v|）必然同拍超容差自 CANCEL。改回冻结门
  之前先把这三条想清楚。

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

## 实现参数（issue #231 / #291 / #324 自决项登记）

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
- `TouchInput.FARM_NO_SEGMENT_WINDOW_MS = 250`（// changed for #452）：农场
  无动作段光标（固定窗族 CROPSEED/TOOL）的固定显示窗口。#321 初值 600
  （issue 原文「时长沿用牧场的 600ms」）；#452 收紧到 250——现象 2「播种时
  种子图消失得慢」（所有者 2026-12-29 真机：600ms≈14 帧@24fps 拖沓；
  250ms≈6 帧看得清是什么种子又不拖着）。牧场 PASTURE_NO_SEGMENT_WINDOW_MS
  不动；有动作段的光标（锄头/浇水/化肥等）仍是播完再收、不受本窗影响
  （族规则「播完优先于固定窗」逐字不变——CursorTool 内层动作段 ≈417ms >
  250ms 照播全程）。倒挂检查 250 < FLASH_TIMEOUT_MS 2000（模型契约「超时
  不抢固定窗」的注册值保证）。全段推导在 `TouchInput.hx` 类头「#321 实现
  参数登记」节；注册值本体与接线钉在
  `test/shim/TouchCursorFixedWindowRegisteredTest.hx`。
- 工具栏按钮高亮 = `GlowFilter(0xFFFF00, 1, 6, 6, 3, 1)` 单件黄辉光滤镜：
  取值与理由登记在 `TouchInput.hx` 类头「实现参数登记」节；#321 起农场
  写按钮**显示态**不写按钮本体（openfl SimpleButton 渲染器绕过本体
  filters，证据链在 TouchInputRuntime 类头）。// changed for #452：黄色
  TOOL_GLOW 只服务农场工具栏钮态与牧场钮两写点。
- 背包格子选中高亮 = `GlowFilter(0xFF6600, 1, 8, 8, 6, 1, true)` 单件橙色
  **内侧**发光滤镜（// issue #452 逐字指定——现象 1「背包里点了种子高亮
  不明显」：#321 沿用工具栏同款黄边，贴在透出草地的绿色背包底板上对比弱，
  模拟器截图只剩一条细黄线）。橙色是游戏里价格文字的颜色，在白格与绿底
  上都清楚；inner=true 画在格子里面——向外发散会染到相邻格子（#437 之前
  所有者报过的问题），内侧约 3 单位宽不越界；blur 8/strength 6 比
  TOOL_GLOW 的 6/3 明显更宽。**识别与写入同改**（issue 指令原文）：背包
  写点用 `indexOfBagGlow` 按橙色参数认（只换滤镜不改识别＝复扫认不出自己
  每 10 帧叠一枚，#437 复发形态）；仍不比 blurX/blurY（CacheHiRes 把 8
  乘成 8k）、读取仍走 `CacheHiResRuntime.baseFiltersFor`；黄色 TOOL_GLOW
  形不被背包判据认作本层高亮、橙色形不被工具栏/牧场判据认作本层高亮
  （「互不误认」两方向，契约钉在 `test/shim/TouchBagGlowStyleTest.hx`）。
- `#324 内容拖动 onset 容差＝复用 TOLERANCE_PX = 12`（issue 原文「沿用
  TOLERANCE_PX = 12」，无新增常量）：复用是**行为要求**不是省参数——判定
  核与长按链的移出容差必须同源同值，onset 判据 |v| 严格超 12 时长按链的
  欧氏度量（≥|v|）必然同拍超容差自 CANCEL，「拖动期间不触发长按 Tip」
  由此自洽（推导全文在 TouchInputRuntime 类头「#324 长按链喂养裁决」节）。

- `TouchTipPlacement.CLEARANCE = 45` 逻辑舞台单位（// issue #462 实现方向原文「取值（45）登记在 TouchInput.hx 类头」——登记位即 TouchInput.hx 头注「#462 实现参数登记」节）：spec hover-tip 条所有者 2026-12-29 修订原文「下边在手指上方至少 45 个逻辑单位」——**规格数值不是自决项**（与 LONG_PRESS_MS=500 同性质）。45 单位 ≈ 6mm（~2.29 物理px/单位换算，能避开指尖）；常量本体驻 TouchTipPlacement（摆放纯函数内部消费——入参表是 issue 逐字枚举的不含净空参数）。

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
  GlowFilter(0xFFFF00,1,6,6,3) 参数同形即本层所施——#437 起识别只比
  CacheHiRes 不缩放的参数，不含 blur，见 #321 节的 #437 增补条），写动
  只增删本层那一件、游戏自身滤镜原位保留。按钮识别按类型——按钮是
  `mc/view/farm/toolBar/Tool_*` 符号绑定类实例（ToolBar addTool 逐件
  装配，showMe 只拨 visible 不增删子件），类键映射是模型的纯函数
  `buttonKeysForCursor`。
- **触点补位**：牧场 cursorMove 一律 stageX/Y 原点落位、无农场 CROPSEED
  式居中特例，补位就是 CLICK 受理时直写 `Cursor.currentCursor` 的 x/y。
- 选工具那一下不播动作段与农场同形：牧场 toolClick 末尾同样有
  `stopPropagation`（mc/view/farm/ToolBar.hx:140），触发监听挂 stage
  非捕获位即可与 CursorLayer.stageClick 严格同集。

## #321 接线缺陷与接线级测试（为什么接线被提取成实例类）

#291/#292 合入后真机仍「点地时铲子/收获手/种子光标看不见、动作段不播」
（所有者 2026-12-23 反馈）。两个缺陷都不是判定核的错，是**接线**的错——
而接线整段包在 `#if android` 里，任何测试都走不到，缺陷因此漏网：

- **根因 1（合成 ROLL_OUT 派给 FarmLayer）**：触屏抬起 → 模型 PENDING 支
  产 SynthOut → 合成 ROLL_OUT 逐层派到命中链上的 FarmLayer →
  FarmLayer.onRollOut → `useSystemCursor(true)` → SWITCH_CURSOR
  "system" → CursorLayer.onSwitchCursor 把剪辑 visible 藏掉 → 合成
  ROLL_OUT 在 MOUSE_UP 的 pump 里同步派发、先于 lime 紧跟的 CLICK →
  CLICK 到达时 stageClick 在 visible==false 上早退，gotoAndPlay(2) 永不
  触发。牧场同形：RollCollection.onRollOut → Cursor.useSystem(true)。
  修复＝synthRoll 跳过场景层（见「不能破坏的约定」）。**教训**：合成的
  over/out 会触发**容器级监听器的业务副作用**（useSystemCursor）——
  合成事件逐层派发的设计为 Tip/hover-detail 存，但「每个祖先都收」同时
  意味着「每个祖先的 roll 副作用都会跑」；接线必须有测试（见下条）。
- **根因 2（固定窗缺失）**：CROPSEED/TOOL 外层纯代码 MovieClip 恒 1 帧，
  #291 的「帧回 1 即收」在 CLICK 后首个心跳就收层、闪显不可见。修复＝
  固定窗族（见 TouchCursorFeedbackModel 类头「固定窗族」节）+ wiring 读
  CursorTool 内层帧号。
- **接线提取**：事件处理提成 `TouchInputRuntime`（`new(stage, app)` 构造
  即接线，无静态状态——多实例各自接线，生产由 install 幂等闸保证单实例）。
  `test/shim/TouchInputWiringTest.hx` 用**真实 FarmLayer + CursorLayer**
  走「按下 → 抬起 → CLICK」全链断言「CLICK 后剪辑 visible==true 且
  gotoAndPlay(2) 已触发、全程无 SWITCH_CURSOR "system"、叶子/中层照收
  ROLL_OUT、牧场无 USE_TYPE "system"」——修复前红、修复后绿。eval 无真
  Stage（lime window 建不出），rig 用 `Type.createEmptyInstance(Stage)` +
  按 openfl 9.5.2 构造链逐层 Reflect.setField 补字段（取舍逐条登记在测试
  类头——渲染专有字段不补，事件/布局路径不读）；MovieClip 无资产时间轴，
  「已进入动作段」以覆写 gotoAndPlay 的 RecordingCursor 记录调用为观察
  通道。

## #324 列表内容拖动（第二条滚动通道）

原版 qui 列表的滚动入口只有滚动条拖拽与滚轮（`ScrollBase.as:144-158`
_MOUSE_WHEEL 写 thumbPosition），触屏上按住商店/仓库内容区拖动没有反应。
所有者 2026-12-23 直接提出补触屏通道（issue 正文即批准依据，不构成「缺
映射」BLOCKED；`spec/interaction-map.json` 与 `spec/deviations.json` 条目
由所有者合并后代登）。落地面全部在 shim，qui 与各窗口翻译类一行不动：

- **判定核** `TouchListScrollModel`（单测受测面）：三态手势机（IDLE/
  PENDING/DRAGGING）。onset＝纵向位移**严格**超容差（复用 TOLERANCE_PX
  =12，「容差」读作允许量、恰等于不触发——与 TouchGestureModel 同款先例）
  且纵向主导（|v|>=|h|，45° 对角算纵向主导——issue 只钉「横向移动不触
  发」，对角归属的裁决登记在模型类头）；横向主导不取消手势（斜向拖动起
  手随后转纵向要无缝接上，onset 位移自按下点全量起算）。DRAGGING **粘性**
  （移回容差内不脱手）；每 move 产一条增量＝距按下点纵向位移全量取负
  （手指上移 → 内容上移；容差不抵扣——首条增量含容差段的一次性跳变，
  比抵扣实现的「进入瞬间静止、随后突跳」更贴近原生触屏列表手感，裁决
  登记在模型类头）。
- **写入面**（TouchInputRuntime 头注「#324 列表内容拖动接线」节）：
  按下经 `findScrollBase` 解析宿主并读「起始位 ×1 次」+ max/pageSize 快
  照；每个 move 取走增量流，逐条 `clampContentPosition(起始位, 全量位移,
  max, pageSize)` 钳写 `vScrollBar.scrollPosition`。写入通道即滚动条自身
  的写通道（setter 同步 contentChange→scrollChange 派 SCROLL → 宿主 _scroll
  移 scrollRect），拇指同步不需要额外接线天然成立；上下界钳制公式在模型
  钳制表（上界 maxScrollPosition−pageSize 为负时坍缩 0——内容不足一屏
  无可滚动区间）。
- **宿主解析双通道**：真 qui 宿主走 `Std.isOfType(node, ScrollBase)` 的
  公共字段 `vScrollBar` 三读（openfl visible + qui enabled + scrollMode
  ——LINE 行单位宿主不算可用，裁决与机器依据见上「不能破坏的约定」
  四闸条）；替身树走 ClipProps 令牌（`vScrollBar`/`vScrollBarVisible`/
  `vScrollBarEnabled`/`vScrollBarScrollMode`——缺 scrollMode 令牌＝
  pixel 缺省语义）——测试与生产同一 shim 动态属性通道才有语义等价
  （模型测试的替身树基建不可用真 TileList：ScrollBase 构造链在 eval 上
  因 null 算术不可建，`Type.createEmptyInstance` 只留接线级测试用）。
- **吞灭闸并联**：`onTouchClick` 查两核的 `consumeClickSuppression()`——
  长按（#231）与拖动（#324）各武装各的一次性吞灭，同一次 CLICK 双武装
  时一次消费两清（武装严格绑定本发，两核 onDown 清残留纪律不受影响）。
  被吞 CLICK 同样到不了 #291 的 stage 非捕获触发器（stopImmediatePropagation
  在捕获位掐断同对象监听循环），拖动收尾不会误闪光标。
- **惯性滚动与回弹本期不做**（issue 原文明示），未批准的滚轮映射
  「双指滑动」同样不在本单。

接线级契约 `test/shim/TouchListScrollWiringTest.hx` 的断言值全在 rig 的
**量化网格**上（真 VScrollBar 写路径的窄化回读是 ScrollBar 机器的一部分：
bounds.len=92 下写 X 读回 floor(ceil(X·92/900)/92·900)，不动点如写 20→29、
写 50→58、写 800→802、越界写压 900——精确断言必须先按网格推不动点，直接
断写入值必红）。吞灭的观察面是 stage 捕获位 priority 999 与非捕获位计数
（eval 手工派发在捕获位与 at-target 之间不查 `__isCanceled`——条目本体
at-target 监听不可断言，两面计数即「CLICK 未被放行」的等价表述；真机
原生链无此缺口）。LINE 排除的接线级用例（`buildLineHostRig`）刻意用真
ScrollBase 空实例替身而不用 ClipProps 令牌宿主：wiring 的写入面只走真
ScrollBase 公共字段通道，令牌宿主机械上永远零写入——排除生效与否的差集
只剩判定核的 scrollMode 闸，红点才归位；行表 rebuild 风暴面在 eval 替身
不可现（宿主 ui 私有存储是空壳），机制链登记在模型测试 LINE 表注释。

## #382 手势审计接线（收获手失灵四候选的日志判据面，观测不改行为）

所有者真机反馈（2026-12-25，旧包）：选收获手后点地块无反应，多点几次/
换位置/农场刷新/重新选工具才恢复。四个候选机制静态排查互斥不可裁决
（候选 1 长按吞灭配对是 #231 设计内行为、候选 2 武装残留的正确代码里
不可达、候选 3 工具按钮被吞、候选 4 命中面分叉路由门未过——完整判据
链登记在 `TouchGestureAuditModel` 类头），本单只做日志接线、**不改任何
行为**，四候选裁决靠装新包后的会话日志，修复归日志后的下一单。

- **判定核** `TouchGestureAuditModel`（单测受测面，结构表新行）：喂
  onDown/onUp/onClick（坐标+命中链）与 onTipFired 回报，产出三类行
  ——手势行 `gesture down=(xi,yi) up=(xu,yu) dur=<ms>ms tip=<0|1>
  chain=<链>`（Tip 手势 INFO、普通 DEBUG）、CLICK 行（未吞
  `click cursor=<名> chain=<链>` DEBUG；被吞 `click swallowed
  src=<来源[+来源]> cursor=<名> chain=<链>` WARN——吞灭行必带 cursor
  与链，否则候选 2 与候选 3 同来源不同命中面不可区分）、残留预警行
  `noPairedClick down=… up=… dur=<ms>ms chain=<链>` WARN（Tip 手势的
  配对 CLICK 没来、下一发 fed 事件先到的延迟冲账——候选 2 的前提形态
  直接留痕）。吞灭来源三判词在 DiagLog 词表（`SWALLOW_LONG_PRESS` /
  `SWALLOW_ARMED_RESIDUE` / `SWALLOW_LIST_SCROLL`，双闸连接序＝手势
  闸前、列表闸后）。事件量：每手势一行汇总 + 每 CLICK 一行（move/tick
  不喂），~2 行/次点按。
- **接线契约三条**（TouchInputRuntime 类头「#382 手势审计接线」节，
  违反即判据失真）：
  1. **onUp 结账在 `pump()` 之后**：帧饿路径（界面卡顿错过 frame 心跳）
     的长按 SynthOver 由 `m_model.onUp` 的到点复检入队、`pump` 派发时
     才回报 `onTipFired`——先把 audit.onUp 结了账会把 tip=1 丢成
     tip=0、吞灭来源误归 armed-residue（正好误指候选 2）。
  2. **命中链沿 parent 走到根**，段构造 `chainSegment`：instanceN 自动
     名（openfl DisplayObject.hx:1151）换类名（工具栏按钮实例多无手名，
     裸记 name 会成 instance17 不可辨识——候选 3 的判据段）；手名照抄
     （`__FarmlandItem__<r>.<c>` / `__crop__`——候选 4 的路由门判据段，
     FarmLandsView.hx:846-858 只认 __FarmlandItem__ 前缀）。
  3. **cursor 名农场优先**：farm 半在场（`m_app.farmView.cursorCtrl`
     非空）读农场通道 `farmView.cursorCtrl.name`，否则回落牧场静态
     `Cursor.name`（两个核心各自的通道；替身 rig 无 farmView 落
     unknown，防御位而非判据面）。
- **吞灭闸零行为改动**：onTouchClick 把两个 `consumeClickSuppression()`
  拆两布尔回报给 audit（两清纪律不变——都无条件消费），吞灭仍由原
  `stopImmediatePropagation` 执行。
- **落盘**：drainLines 逐条走 DiagLog——DEBUG 过 `DiagLog.debug` 的
  debugEnabled 开关（常态观测点，diag-log.md 打点规则同款），WARN/INFO
  直落。真机导出与会话口径见 `handbook/architecture/diag-log.md`（:18
  的导出命令），读日志按 CAT_GESTURE 行对四候选判据裁决（判读口径见
  diag-log.md「手势审计行」节）。新包日志里的 `src=list-scroll` 行是
  #324 列表拖动收尾的设计内吞灭，判读四候选时不混入。

## #462 长按提示摆放到手指左上方（提示放在哪、为什么、哪些类适用）

所有者 2026-12-29 真机反馈：「长按商店里的种子的时候，种子信息应该在左上方
展示，应该考虑到在移动端我们手是会遮挡住右下角的信息的」。根因：提示摆位
沿用电脑版桌面公式——`MouseTip` 左缘在指针左 5、顶边在指针下 20
（`// legacy/decompiled/main3_v_221/scripts/common/view/tip/MouseTip.as`
set_mX/set_mY；DIY/HistoryItemTip 同款 +15~+20 下移），真机上那里正是手指
和手掌。行为规格＝`spec/interaction-map.json` hover-tip 条所有者 2026-12-29
修订（approved:true，逐字见 spec）：**跟随手指的提示显示在手指左上方**——
右边不超过手指、下边在手指上方至少 45 逻辑单位；左边放不下贴屏幕左边
（仍在手指上方）、上方放不下放手指左侧（右缘离手指 45、上边贴屏幕顶）；
任何情况不进手指右下方；移动时跟随（同样的规则）。

- **提示放在哪**：摆位计算是纯函数 `TouchTipPlacement.place`（几何契约
  逐条在其类头，表驱动单测 `test/shim/TouchTipPlacementTest.hx`）——输入
  触点/提示宽高/舞台宽高（全是逻辑舞台单位），输出左上角坐标。判定核
  不含族知识与帧钩子——那是接线面。
- **接线怎么不落旧位一帧**（issue 硬约束「首次可见位置不能闪一帧旧位置」）：
  TipLayer 与各个 Tip 类是翻译类不能改，接缝＝TouchInputRuntime 的
  **EXIT_FRAME 帧钩子**（`PopUpShadowPadRuntime.install` 先例）——TipLayer
  的桌面写（onTimer 的 mX/mY 装载、stageMove 的 MOUSE_MOVE 跟随写）都在
  帧事件外的定时器/输入段落定，帧末 EXIT_FRAME 是同帧渲染之前最后一个
  公开帧事件，改写落在它里面 ⇒ 渲染永远见不到旧摆位。窗内每帧无条件重算
  重写（静止手指下是幂等恒等写，移动跟随＝触点更新后下一帧末重写）。
- **窗口（什么时候生效）**：只在**长按合成 over 活跃期**（pump 泵出
  SynthOver 置位、SynthOut 复位；常显支 SynthOverPersistent 不开窗）+
  只在 android（install 目标闸）。穿透面如实登记：原生 ROLL_OVER 不可
  拦截（#231 拦截设计第 1 条），按下瞬间穿透出的瞬态提示在窗口未开时保持
  桌面摆位——它落在手指正下方被手掌整个挡住，且长按到点后 onTipShow
  整链 remove+重排即消失，严格照 issue 字面不收编。
- **哪些类适用（族白名单 isFollowTip）**：MouseTip（商店/仓库/背包/工具栏/
  牌类，TIP_NAME_MOUSE 系）/CropInfoTip（仓库作物详情，继承 MouseTip——
  一次 isOfType 同覆）/DiyMouseTip（装饰编辑悬停）/HistoryItemTip（成果/
  成鱼瓦片）。**LandInfoTip 显式排除**（extends Tip 直支不继承 MouseTip，
  显式判负是继承链漂移的防御钉）——它已是左上摆放（mX−60/mY−120，
  LandInfoTip.as:387-397）且自 #440 起轻点常显不挡手（issue 原文「保持
  不变」，稳定性契约 `test_land_info_tip_position_unchanged`）。牧场半边
  （mc/view/main/tip 族 + mc/view/farm/{animals,land} 提示族）不在农场框架
  TipLayer 链上，scope 外不触碰。
- **发现通道**：TipLayer 类型扫描 + 缓存（stage==null 即时作废，
  findPastureLayer 同款纪律）——层子件即当前在显提示（TipLayer 结构不变量：
  remove() 摘除后才能换显，任何时刻至多一个）；TipLayer 在 FarmStage 原点
  无变换、层局部坐标＝舞台逻辑坐标，纯函数输出直写子件 x/y 无需换算。
- **接线级契约** `test/shim/TouchTipPlacementWiringTest.hx`（替身 stage +
  真实 TouchInputRuntime/FarmLayer/TipLayer/TipControl + 真派发 msgCenter，
  长按链全真）：首次可见位＝纯函数输出、容差内移动跟随同规则、抬起换目标
  长按重算、LandInfoTip 不变。

## #484 悬停提示准入闸（窗口关闭后底下的控件收到 ROLL_OVER）

自动测试 run 52522446062（2026-12-29）暴露的缺陷链：商店点购买窗
「确定」→ 窗口关闭 → 手指位置底下露出商店格子 → openfl 给它派**原生
ROLL_OVER**（抬起后段的 over/out 过渡或补的鼠标移动——抬起事件的过渡
在主事件派发**之后**跑，手指状态此时已离屏）→ `ShopView.onTileItemOver`
→ `showTip` → 手指早已抬起、永不产生配对 ROLL_OUT，说明一直残留（点别
的东西、开关窗口都不消失，点农场空白才没有）。所有挂 ROLL_OVER 出说明
的地方（商店、仓库、背包、工具栏、右上角图标）同受其害。为什么不能用
#231 的穿透收编：那是「手势期内有配对 out」的机制，这种穿透**没有手指
按着**、根本没有配对 out 可指望；ROLL_OVER 本体依旧拦不住（结构约束，
见上「不能破坏的约定」）——所以收在**提示总线侧**：

- **判定核** `TouchTipGateModel`（单测受测面，结构表新行）：两通道或允
  ——①手指按着放行（按下期穿透瞬态提示是结构保留面，收编归配对 out 不
  归本闸）；②合成授权开着放行（pump 的 SynthOver/SynthOverPersistent
  同喂开、配对 SynthOut 冲账关）。授权**必须在手指抬起后仍有效**：
  FarmLandsView 的详情链是异步的——合成 ROLL_OVER 的捕获监听只启动
  100ms 延时器（FarmLandsView.hx:659 `new Timer(100, 1)`），onMouseOverTimer
  才 showTip，TIP_SHOW 晚于整次手势到达闸——没有这条通道，#440 的轻点
  常显详情会被本闸亲手掐死（issue 原文「不能误伤」）。两通道皆否拦下：
  窗口关闭穿透 show 正落此格。
- **拦截点**：`m_app` 的 `TipEvent.TIP_SHOW` 挂 priority **1000**——
  TipLayer 注册在 priority 0（TipLayer.hx:111）且本闸 install 晚于
  TipLayer（startup 末尾），同优先级按注册序派发会落在它后面失去拦截
  面，只能靠 priority 抢前。拦下 = `stopImmediatePropagation`（TipLayer
  同位监听收不到即拦截生效）+ 联动一发 TIP_HIDE（issue 原文「商店、
  仓库等窗口关闭时，若它带出的说明还在，也要收掉」——穿透 show 被拦
  时前一个合法提示可能仍在屏，含 300ms 待显窗内暂存未建的那发；
  FarmApplication.hideTip 通道，TipLayer.onTipHide 幂等无害）。
- **喂入时机三条纪律**（接错即判据失真，全在 TouchInputRuntime 类头
  「#484」节）：手指态在捕获优先位入口喂（先于同事件后段的 over/out
  过渡）；合成授权在三支派发**前**喂（派发链上的监听同步 showTip 时
  准入状态须已就位）；#440 离树兜底跳过的冲账 SynthOut 照样喂（hideTip
  兜底已收详情，授权不能跟着悬案残留）。
- **不误伤面**（issue 测试节稳定性契约）：按下期穿透瞬态提示放行（手指
  通道）；长按到点显示/抬起收编照走（合成授权 + 配对 out）；#440 地块
  轻点常显放行到下一次按下的冲账 out；**牧场的 mc/view/main/tip 族**
  （McAPI 通道的静态 TipControl.show，WildAnimal 等）不走农场 TIP_SHOW
  总线，天然在闸外。
- **html5/桌面不变**：install 目标闸保证本类实例只在 android 存在——
  闸监听构造即挂但 html5 上无人构造，桌面悬停配对语义逐字节不变。

**showTip 调用处逐处归类**（issue 要求列进 PR 说明的普查面——核实结论
是**没有**「代码主动显示、与悬停无关」的农场总线 showTip 调用处，闸的
两通道机器面无第三分类需要）：商店 ShopView.onTileItemOver（:611/:617/
:623/:627/:629/:631）/仓库 WarehouseView.onTileItemOver（:512/:516/:520/
:531）/背包 MyBagView.onTileItemOver（:520）/工具栏 ToolBar/ToolBoxBar/
NavigationBar 的 onToolRollOver/toolRollOver/ToolBar.onToolRollOver
（:252/:170/:361/:367）/好友栏 FriendsView.onMouseOver 与 onItemMouseOver
（:168-:178/:719-:753）/NPCView.onNPCOver（:314）/PersonInfo.onRollOver
（:428/:430）/LeftSideToolBar.onMouseOver（:89-:98）/UIController.
onPlaneOver（:359）/BackgroundScreen.onMouseEvent MOUSE_OVER 支（:335/
:338）/WelcomeView.onBtnRollOver（:105）/UnlockFishWindow.onMaterial*Over
（:72/:168）/MessageView.onHistoryItemOver（:304）/CardsGameWindow.
onItemOver 与 ActivityGiftRollOver（:191/:197/:199）/FarmLandsView.
onMouseOverTimer（:917，合成 ROLL_OVER 捕获链的 100ms 延时续命——#440
常显详情，合成授权通道放行）全部是 **hover 驱动监听**——正是准入闸要
管的通道（两通道机器面已含它们各自的放行/拦下分流）；WildAnimal
（:195/:197/:200/:202/:367）经 `_API.showTip` → McAPI → mc/view/main/tip
静态 TipControl（牧场半边静态通道，不走农场 TIP_SHOW 总线）天然在闸外。
接线级契约 `test/shim/TouchTipGateWiringTest.hx`（窗口关闭穿透不显示 +
TIP_HIDE 联动、长按显示/抬起收编、常显授权期放行与收起后拦下、按下期
穿透放行四用例）+ 判定核契约 `test/shim/TouchTipGateModelTest.hx`。

**#484 工具栏「升级土地」「爪印」无说明**（现象 2，与闸无关的读写错位）：
ToolBar 普通工具写 ClipProps 侧表（addToolBtn :106）而「升级土地」
（initRedUpBtn :235）「爪印」（addWildBtn :123）只写 ToolBase 自有
tipText 属性，onToolRollOver（:252）读的是 ClipProps 侧表——两边不是
同一个地方读出空。修 = 两写入点补 `ClipProps.set` 与 :106 一致（PORT-
NOTE，原属性赋值保留），端到端契约 `test/module/uitools/widgets/
ToolBarTipTextTest.hx`。

## 单测口径

`test/shim/TouchGestureModelTest.hx`、`test/shim/TouchCursorFeedbackModelTest.hx`
与 `test/shim/TouchPastureFeedbackModelTest.hx` 只测判定核（时钟/帧号喂
合成值，target 用匿名对象令牌）；`test/shim/TouchCursorFixedWindowTest.hx`
钉 #321 固定窗族行为、`test/shim/TouchBagHighlightTest.hx` 钉背包选中判据
（同为纯逻辑面）。拦截/命中/派发/光标层拨动/事件接线/工具栏实例发现/
高亮样式落地/触点补位安装归 CI 场景与真机验收，不进单测——**接线面自
#321 起有例外**：`test/shim/TouchInputWiringTest.hx` 以 eval 替身 Stage +
真实 FarmLayer/CursorLayer 走事件全链（见上「#321 接线缺陷」节），**#324
同款例外**：`test/shim/TouchListScrollWiringTest.hx` 以空实例 TileList +
真 VScrollBar 走「按下→move→抬起→CLICK」断言网格读回与吞灭（见上
「#324 列表内容拖动」节），新接线改动须先过两测试再谈真机。**#382 审计
面**：`test/shim/TouchGestureAuditModelTest.hx` 钉判定核——四候选各一
条手势序列表的日志行**逐字**期望 + 判据两两可区分 + 双闸连接序 +
chainSegment 构造表 + 防御位（杂散 up/tip、延迟冲账）与 drainLines 拷贝
语义；接线侧只落 DiagLog 不产单测受测面（观测面，无新行为），真机裁决
路径归 issue #382 验收 3（装新包 → 复现 → diag-log.md:18 导出 → 四候选
裁决）。**#440 常显受测面三件**：`test/shim/TouchGesturePersistentTest.hx`
钉判定核常显支（onDown 第 5 参——默认参数行为一字不动由既有
TouchGestureModelTest 全绿保证）；`test/shim/TouchGestureAuditPersistentTest.hx`
钉 tip=persist 词表与不武装配对账；`test/shim/TouchLandInfoWiringTest.hx`
以 eval 替身 stage + **真实 LandItemRender**（eval 可构造——构造链全轻，
issue 预备的「提取静态函数」后备仍按 issue 落地为 findLandInfoTarget 表
驱动钉死）走「轻点作物叶 → 叶子离树 → 点别处收起 / 换地换显 / 荒地不走
常显 / 渲染器离树走 hideTip 兜底 / 重按同块地先收再显」全链。**#462 摆放受测面两件**：
`test/shim/TouchTipPlacementTest.hx` 钉摆放纯函数（表驱动六用例 + 跟随严格
变化——红面在 stub 期「not implemented」）；`test/shim/TouchTipPlacement
WiringTest.hx` 以同款替身 rig 走长按出提示全链钉帧末落点＝纯函数输出
（LandInfoTip 不变是稳定性契约——stub 期平凡绿，implement 把改写面扩出
跟随族即红）。**#484 准入闸受测面两件**：`test/shim/TouchTipGateModelTest.hx`
钉判定核（准入主表八行——初始拦下/手指通道/授权通道/冲账/常显时序
授权独立手指态 + 幂等防御位——红面在 stub 期「not implemented」）；
`test/shim/TouchTipGateWiringTest.hx` 以 eval 替身 rig（真实 FarmLayer
+ 商店替身叶两片 + 真实 LandItemRender，TIP 总线 = FarmApplication 本体
的生产形态）钉接线（pre-fix 红面：窗口关闭穿透 show 被记账 + 无 TIP_HIDE
联动、常显收起后穿透 show 被记账；pre-fix 平凡绿是稳定性契约——按下期
穿透放行/长按显示/抬起收编/常显授权期放行，闸一旦误拦即红）。
给模型加行为先看测试文件头注的「归 implement 不进单测的面」清单——扩
契约走新 issue 的 write-tests，不在本单测试里追加（test/** 只增不改）。
