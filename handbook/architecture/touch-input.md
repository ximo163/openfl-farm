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
- **hover-cursor**：不映射悬停——游戏自绘工具光标层整层隐藏（农场 +
  牧场两套），工具态由工具条按钮选中态表达。

全部新代码在 `src/shim/`，翻译类一行不动（照译的 ROLL_OVER/MOUSE_OVER/
ROLL_OUT 监听保持原样，被合成事件自然喂到）。deviation 候选「悬停→长按
500ms」「触屏隐藏工具光标层」在 `TouchInput.hx` 类头点名，由人登进
`spec/deviations.json`，agent 不写。

## 结构

| 件 | 职责 |
|---|---|
| `src/shim/TouchGestureModel.hx` | 纯状态机：手势判定（IDLE/PENDING/HOVER/CANCELLED 四态）+ 合成指令队列（`TouchGestureAction`：SynthOver/SynthOut）+ 点击吞灭闸。不读真实时间、不做命中测试（时钟由 wiring 喂 getTimer 毫秒）。**单测受测面**，契约由 `test/shim/TouchGestureModelTest.hx` 钉死（时长边界表/容差边界/帧饿到点复检/跨手势隔离/目标配对） |
| `src/shim/TouchInput.hx` | 接线面：stage 捕获优先位拦截原生合成链、喂模型、把指令合成成显示树事件、光标层隐藏、`install` 幂等挂载。拦截设计与实现参数的裁决逐条登记在类头（改本类先读类头） |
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
- **光标层只压 visible，不动层内逻辑**：两套翻译的 CursorLayer 都只拨子剪辑
  visible、从不写层自身 visible，层级隐藏不会被翻回来。农场层经
  `getLayerByName(Consts.LAYER_CURSOR)`（`CursorLayer.hx:34` 登记名，
  RefreshButton 取 LAYER_TOPMOST 同款通道）；牧场层是 `Master2.addCursorLayer`
  的局部变量、无名字，按类型 `mc.view.main.cursor.CursorLayer` 扫显示树取，
  ENTER_FRAME 每 10 帧复扫（模块晚装载 + 场景重建换新实例都不敏感）。
  光标层的翻译代码头注已预留本适配层（「shim 适配层按 spec/
  interaction-map.json 决定，不进翻译类」）。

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

## 实现参数（issue #231 自决项登记）

- `TouchGestureModel.LONG_PRESS_MS = 500`：spec hover-tip 条原文「按住不动
  约 500ms」；「约」的实现化＝`>=`（恰 500ms 出 Tip，BootRetryModel 看门狗
  同款到点即发先例）。
- `TouchInput.TOLERANCE_PX = 12` 逻辑舞台单位：Android 触摸 slop 8dp 折
  ~9 单位（PlayerBox 1024 宽重映射，1080p 下 ~2.29 物理 px/单位）+ 500ms
  按住期指抖 ~30% 余量；远小于地块宽（`FarmLandsView.ITEM_WIDTH` =
  204×0.75 = 153），钉死的按下目标与视觉「按的那块」不会错位。位移度量用
  欧氏（契约不钉度量，测试只喂轴对齐量）。

## 单测口径

`test/shim/TouchGestureModelTest.hx` 只测判定核（时钟喂合成值，target 用匿名
对象令牌）；拦截/命中/派发/光标隐藏/install 接线归 CI 场景与真机验收，不进
单测。给模型加行为先看测试文件头注的「归 implement 不进单测的面」清单——
扩契约走新 issue 的 write-tests，不在本单测试里追加（test/** 只增不改）。
