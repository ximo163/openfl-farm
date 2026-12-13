# 场景视觉对拍门禁（T1）

给下一个 agent / 接线的人：issue #59 的场景视觉门禁怎么跑、通道为什么还是
#57 的软画布、**确定性协议为什么要那几层**（这是本页的核心——不照协议跑，
两次运行连自回归都对不上）、判定语义、自检与换源口在哪。它管**整场景在
操作驱动下的画面**（进场、种植、浇水、收获连拍），单资产的静态对拍归
[T2](render-gate.md)，时间轴行为序列归 [T3](timeline-gate.md)；请求/状态
对拍的操作步骤原语与它共用
[scenario-runner.md](scenario-runner.md) 的执行器。

## 职责与组成

现状是**自回归基线**（基线＝openfl 首跑记录，证明「没变」不证明「和原版
一致」）——参考库换源口见下节。场景范围：`tools/scenarios/*.json`。

当前场景清单：
- `plant`（#17/#59/#111/#112）：进场→种→浇→收。收获步连拍带 **region
  区域能量**（// issue #112：x80-420/y10-80 顶栏附属飘字位，声明
  `burst.region` 半开矩形，记录同形带 region 回声 + regionCurve）；
- `harvest-all`（// issue #112）：进农场→一键摘取。**定时器驱动链场景
  的第一例**——多数组应答进 FarmLandModel harvestAll() 的 400ms 节拍
  Timer（第二块地起的 cropStatus 落地靠虚拟钟推进，冻结钟下只有泵帧
  才前进），走「视觉先行 + 状态后查」流水线（见下「定时器链与步骤流水线」）。
  boot 初始态走 `userRunFixture` 场景级覆盖（uid=1 快照只有 land0 一块
  成熟地，一键收获的多地形态只能由初始态提供；land3 按「最小偏离」镜像
  land0 成熟态行，共享的 mync-user-run.json 不动——plant 的单地形态是
  它的判定前提）。
- `refresh`（#143）：进农场→land4 种→点刷新悬浮按钮（`clickRefresh`
  原语）重载农场状态。
- `warehouse`（#145）：进农场→点导航条仓库按钮开窗——**窗口场景的第一
  例**，三件套的对位样板：①件应答 fixture 走**整名 mod 层**
  （cgi_farm_getusercrop 这族 URL 模板本就不带 act——ServerServices.hx:78
  cmdMap；nodeboot 对无 act 请求在 act 分档之后、user_run 整包之前加
  `mync-<mod>.json` 匹配层，#144 交付。少了它这类请求只能吃 user_run
  整包，WarehouseCropsParser 解析出 crops:null、onCropsLoaded 的
  [].concat(null) 读 _id 即崩）；②件开窗原语 `openWindow`（`index`
  定位导航条按钮——按钮 name 是 openfl get/set 存取器、裸 JS 读恒
  undefined，索引绕开；#144 探针 acc() 存取器通道实证按钮在树 = 非翻译
  缺陷）；③件检查点 `windows` 观察通道（opt-in——缺省不进声明也不进
  记录，#112 region 同款）+ burst 连拍：记录 visual 段同形带 windows
  回声 + `windowsTrace` 逐帧观察（长度 = 拍数+1：条目 0 是应答屏障后、
  settle 前置泵前的 **t0 样本**——冻结钟下开窗 Tween 建立后一帧未泵，
  p=0 起点只有这一点可观测；其后每拍一采样）。居中/可见性断言的机器钉
  （位图 x/y/alpha 逐帧钉滑入轨迹与居中落点，真窗 visible 钉位图代位
  语义），#119「先左上角闪再居中」回归形态（copyProperties 静默跳过 →
  位图 (0,0)/y 终值 30）逐条必红。懒加载开窗链（首开只触发模块下载、
  onModuleLoadSuccess 补发消息才开窗）是新异步链，基线重建后连跑 4 次
  字节级一致验稳（确定性协议对真异步链的实证）。
- `bag-plant`（#141）：进农场→clickTool 开背包→clickBagItem 点种子→
  clickLand 播种——**背包交互链场景的第一例**（plant.json 的 setCursor
  直注绕过背包，issue #118 的断链就漏在这种盲区）。两个新原语：
  `clickTool`（独立成步的「点工具、不点地块」+ `stageMouse` 钉点——
  MyBagView.adjustPosition 按 `stage.mouseX` 居中背包条，nodeboot 无真
  鼠标不钉则 x=-225 落画布外、视觉检查点里背包条不可见；openfl Stage
  的 `__mouseX/__mouseY` 是 @:noCompletion 背存字段、node 侧直写，
  #140 drive-bagbadge.mjs 探针证形）与 `clickBagItem`（显示树定位
  PackItem 实例直点——瓦片装载门 PackItem.hx:49-53 依赖 #139/#167 的
  Crop_<id>_Seed shim 类表同步装载，此场景在 shim 合入前不可能绿）。
  应答 fixture `mync-repertory-getUserSeed.json`（#168）按
  repertory_getuserseed.php:61 echo 逐字，但 uid=1 快照 package=NULL
  空背包——fixture 直接提供「已买种子」态，这是**登记在案的 fixture
  偏离**（不算改快照，见 `test/BagPlantScenarioContractTest.hx` 钉的
  整串）。播种步 burst 8×200ms 的能量来自场景既有环境动画（应答触发
  的 Crop_1_0 苗图库加载在屏障内完成、画面本身静止——`--self-check`
  有牙靠环境动画的非零曲线），全链请求计数面：repertory/getUserSeed
  恰 1 次（播种后 onBagRemoved 本地扣量不 reload）。
- `guide`（// issue #108）：引导翻页→关闭→领取任务窗弹出→接受。help 库
  引导场景的第一例：welcome=1 进场自弹 help0316_fla.MainTimeline，五页
  `clickGuide`（kind `next`/`close`）翻页关闭，`closeEvent` bubbles=true
  冒泡链（page5_1.as:26-29）→ WelcomeView.onGuideFinished 发
  user&act=welcome + 弹领取任务窗，`clickSymbol` 点 `_confirmButton` 接受
  （task&act=accept）；`state.task` 检查点键（WelcomeModel
  m_currentTaskID/m_currentTaskFlag）钉任务状态迁移 0/2→0/2→0/1。fixtures
  新增 task/Feast/user-welcome 四件（echo 形状出处逐字抄在 guide.json
  desc）。窗口弹出步用 burst 连拍（无 windows 观察通道——#145 的通道只
  钉居中/位图代位语义，本场景验收点是「窗可见且非空白」由帧指纹覆盖）。

场景扩容的排队方向（issue #59 实现方向）：跟农场已合并的功能走——
shop/pool/decorate 窗口（#46-49，~~warehouse~~ #145 已落地为窗口场景的
第一例，~~引导 #52~~ #108 已落地为 guide 场景，见上场景清单）、升级 #53。
每个新场景三件套缺一不可，缺哪件先补哪件：①`tools/nodeboot/fixtures/`
的应答数据——按 act 分档（`mync-<mod>-<act>[-<place>].json`）；**URL 模板
无 act 的整名 mod**（ServerServices cmdMap 的 cgi_* 一族，mync.php 按整名
分发）走 `mync-<mod>.json` 整名层（#144/#145 仓库先例——没有专属应答只能
回落 user_run 整包，窗口类解析器把它当本 mod 应答解析必崩，场景根本跑不到
对拍段）；②开窗的执行器原语（scenario.mjs `actions` 词表，#145 起有
`openWindow` 索引定位导航条按钮；开窗路径的 legacy 出处写进动作注释）；
③检查点期望值的 legacy 出处（请求参数/状态字段逐条标注，规矩同 plant；
窗口类再按 #145 样板声明 `windows` 观察通道 + 覆盖开窗动效的 burst）。
加新场景只增判定不放水（issue #59 边界）；新开异步链/新资产库可能动摇
确定性协议，重建基线后连跑数次验稳（见「确定性协议」节）。

| 文件 | 内容 |
|---|---|
| `tools/scenario.mjs` | 编排 CLI（在 T-something 运行器上扩出视觉检查点）：`run`（跑场景出记录、对基线判红）、`run --self-check` / `--self-check`（注入自检）、`diff`（两份记录离线复验）。视觉部分：引导协议（本页「确定性协议」）、检查点采集（screenshot/burst）、能量曲线、基线对比整份判红 |
| `tools/ScenarioVisual.hx` | 视觉侧探针（nodeboot 起进程时先于游戏 bundle 编译加载）：软画布/解码钩子安装、**虚拟钟与虚拟定时器接管**、`pump/settle/shot/hash/burst/frozenBurst/recordMatches/specOf/framesForMs/probeHash/pumpProbe/stats` API 挂 `globalThis.__openflFarmVisual` |
| `tools/nodeboot/nodeboot.mjs` | node 起动器：虚拟 XHR 服务器 + **FIFO 释放队列**（见「确定性协议」）+ 真实 `Date.now` 引用透传给驱动 |
| `tools/scenarios/plant.json` | 场景声明 = 判定输入：steps + `checkpoint.visual`（`screenshot` 单张 / `burst {intervalMs, count}` 连拍） |
| `tools/scenarios/plant.record.json` | 基线记录 = 判定输出，**入库**：请求序列 + 每步视觉节（帧哈希数组 + 能量曲线）+ 视觉环境指纹。重建 `run --update-record`，序列化两侧同构（离线 `diff` 复验同语义） |
| `tools/tools/SceneShotPlan.hx`、`SceneShotDiff.hx`、`MotionEnergy.hx` | 纯逻辑契约（test/tools 契约测试钉死）：拍法解析（含 burst.region 半开矩形子键，#112）、逐帧/曲线对拍、相邻帧像素变化计数（全帧 `curve` 与区域内 `curveRegion` 两口径） |
| `test/tools/*Test.hx` | 契约门（write-tests 钉死，只读） |

截图通道直接复用 #57 结论（node 里唯一的本地图通道 = SoftCanvas 软画布，
`BitmapData.draw → CanvasRenderer → 软画布`），不另起炉灶；文本字形是
确定性实心盒、JPEG 取尺寸黑像素兜底，都是 T2 已有语义在整场景上的复用。

## 用法

```sh
node tools/scenario.mjs run tools/scenarios/plant.json            # 对基线判红（CI 形态）
node tools/scenario.mjs run tools/scenarios/plant.json --update-record   # 重建基线（全绿才落盘）
node tools/scenario.mjs --self-check tools/scenarios/plant.json   # 冻住连拍注入，必须红
node tools/scenario.mjs diff a.record.json b.record.json          # 两份记录离线复验
```

排障钩子（都 env 门控，平时零开销）：`SCENARIO_DUMP_SHOTS=<目录>` 逐拍存
原始 RGBA；`SCENARIO_DUMP_TREE[=_ALL]` 打印与指定区域相交的显示树；方差
攻关专用：`SCENARIO_PROBE=on` 引导期逐泵打 `BPROBE` 行（区域指纹 + 定时器/
随机/网络计数），`SCENARIO_PROBE_FRAMES=<n>` 引导后逐帧探 `PROBE` 序列
（**别写 `SCENARIO_PROBE=1`**——该值会被当探针帧数用，只探 1 帧），
`SCENARIO_PROBE_DUMP=<目录>` 逐泵落方差区像素；文本面定性专用
`SCENARIO_LOG_TEXT=1`（// issue #113）：每次 fillText 打 `TEXTLOG 字符串|x|y|font`
行——fillTextCalls 只有计数答不了「哪条文字消失/新增」，字符串级对拍才是
文本漂移的定性锚点（两组 run 的 TEXTLOG diff 直接给出消失串的归属场景）。
boot-stall 取证专用（#211，零常态输出——引导 ready 前网络静默 60s 才打，
此后每 120s 复报）：报告行 `[scenario] boot-stall 取证（#211）` + 引导
注册表/lime 请求层探针/缺失资源四问，见下节「CI 误红处置」。两种
确定性复现注入（正常跑都不设即无痕）：
`SCENARIO_SWALLOW_LIB=<libraryId>`（nodeboot 过桥到游戏侧，
shim/LoadForensics 按 id 吞掉那次 Assets.loadLibrary——不发请求、不派
IOError）复现「已发起、请求层从未见过」形态（inFlight=0 族）；
`SCENARIO_HOLD_PATH=<pathname 精确>`（nodeboot mock 服务端对该路径永不
应答，如 `/lib/farmui_full_v_40.zip`）复现「send 已见、应答永不到」
形态（inFlight>0 族）。libraryId 是**全等比较**——
`farmui` 不等于 `farmui_full_v_40`，写错 id 注入空转、跑出来的只是
又一次普通运行（lessons #211 首条教训）；注入是否真的轮到，看报告里
pending 条目有没有「注入吞掉」标记。演示实证见「CI 误红处置」末节。
scenario 同时只允许跑**一个**（nodeboot mock 服务器钉死 127.0.0.1:8123，
并行即 EADDRINUSE）。

跑前环境前提：`ls export/html5/bin/lib/ | wc -l` 应与 libraries.xml 的
`<library>` 行数一致（2026-12 现状 3672——#181 作物 shim 全族入库后的
量级，会随入库继续涨，判读用「两数一致」本身不是这个常数）。lib/ 空说明 export/ 增量状态坏过
（库部署被跳过），此时必卡在引导驱动超时（默认 480s）
（`/lite_ui_v_0?<cache.version>`
404 → onFilesLoadFailed → `__openflFarmReady` 永不置位），重跑多少次都不会
自己好——先 `rm -rf export/html5` 重建再跑。取证链见 lessons #111
「export 增量状态坏一次」条。

超时另有一个**一过性**形态（#111 attempt 2 观测 1/3 次，机制未定位，
重跑即绿）：lib/ 正常、引导正常、前面步骤全 PASS，某步的请求「已借连接
（http connection N）但 mock 服务端始终没收到」——runner 停在等应答直到
watchdog（驱动超时默认 480s，#108 起翻倍），报「FAIL(复验) 记录不可读
（ENOENT …fresh.json）」。判别特征：该 run 已落盘的逐帧 dump 与基线字节
一致（状态没分叉，纯交付挂起）。先原样重跑一次再排查；重跑仍红才往下挖。
与上面 export 态不同：那是环境态必红，这是瞬时态自愈。

## CI 误红处置（boot-stall flake 形态，#211）

web-smoke 场景 job 的 log 满足以下全部特征 = **驱动级 boot-stall flake**，
处置是**重跑**，不是内容回归、不要照着画面基线排查：

1. 出现 `drive 480s 超时`（或自定义 `--drive-timeout` 到点）与紧随的
   `FAIL(复验) 记录不可读（ENOENT …fresh.json）`（驱动没跑到落盘步骤，
   fresh 记录不存在）；
2. log 中「引导 N 轮仍未完成：inFlight=0 muts=<冻结值> ready=undefined」
   多行重复、N 只涨、muts 不动（区别于正常引导期该行偶现——正常引导
   网络计数在动，几行内就「引导完成」）；
3. **没有任何视觉 diff 报告**（`FAIL(视觉)` 行不存在）——boot 没完成，
   连基线对拍的输入都没产生，红不在画面层。

超时行后面跟着 `引导取证（#211）` 段与 `[scenario] boot-stall 取证（#211）`
行（驱动在 ready 前网络静默 60s 即首次报告，此后每 120s 复报）：报出**哪个
swf、发起多久、请求层（nodeboot net.recent）是否见过它的 `lib/<id>.zip`、
最后一次 load 相关事件**，另有 lime html5 请求层探针
（activeRequests/17 并发队列）与缺失资源计数。据此分形态：

- `缺失资源 N 条` 有内容（404/出网）= **环境损坏**（#185 家族：zip 截断/
  缺文件），修 export/资产，重跑不会好；
- 注册表有未完成 swf 且 `请求层见过：否` = zip 请求根本没发出——lime
  探针队列非空佐证 17 并发排队（请求层断点），队列空则是 loadLibrary
  链断在请求前。**「SCENARIO_SWALLOW_LIB 注入吞掉」标记在 = 演示形态，
  不是 flake**（标记本身就是注入生效的机器钉——recordStart 先入表再吞，
  注册表没有该 id 的条目注入就没轮到，那场的任何观察都不能算注入证据，
  lessons #211 首条）；
- 注册表有未完成 swf 且 `请求层见过：是` 再按在途分两型：报告行后跟
  `在途恒不清零（inFlight>0）` = send 已见、应答根本没回来（传输/服务端
  挂死，#111「借连接未收到」家族在 boot 期的同构——SCENARIO_HOLD_PATH
  注入复现的就是这型）；`在途已清零` = 应答已交付、完成回调链断
  （游戏侧没续跑，最后一跳见 `最近网络事件` 尾）；
- 注册表无未完成项/不可用 = 卡点在非 swf 加载项（xml.php 配置/CGI 走
  URLLoader 不入册）或 **LoadManager 没轮到下一个 swf**（完成回调链断点，
  连 load() 都没进）。这型的注册表读法：batch-2 串行链是
  addon(xml)→farmui_full_v_40→farmui2_v_58→water_ui_v_0→main3_v_221，
  注册表里 lite_ui_v_0 已落定、**farmui 及其后全部缺席** = 断点在
  farmui 发起**之前**。读报告时注意：`[CmdLoadFile]load <swf>` 行只证明
  **入队**不证明发起（execute 全量打印、LoadManager maxThreadCount=1
  串行逐项才真发），「farmui 已发起但 zip 未发」的正确读法是「farmui
  已入队、其前项的完成链没续跑」。单次捕获断层方向性登记见 lessons #211
  （证据强度与复跑须知都写在那条，别当定论引）。

探针读法一条纪律：lime `activeRequests` 在 nodeboot 里是**滞后噪声表**
（图片完成走虚拟化的 setTimeout、随泵帧节奏浮动），非满读数不作任何
结论依据；只有**打满 17 + 排队 uri 列表非空**才是排队实锤。

### 注入演示实证（2026-12-09 #211 实跑，两形态 + 对照）

两形态各跑一次（`--drive-timeout 240` 只为演示加速，处置协议不按这个值），
产出形态逐条核对：

**A：`SCENARIO_SWALLOW_LIB=farmui_full_v_40`（未发出形态，plant）**——
60.3s 静默即首报（此后 120s 复报），关键行：

```
[scenario] boot-stall 取证（#211）：引导未就绪、网络已静默 60.3s（inFlight=0 muts=20 ready=undefined）
[scenario]   swf farmui_full_v_40（…）已发起 60.3s 未完成（SCENARIO_SWALLOW_LIB 注入吞掉——取证演示形态，非 flake），请求层见过 lib/farmui_full_v_40.zip：否
[scenario]   完成于 64.5s 前：lite_ui_v_0
[scenario]   完成于 60.6s 前：1
[scenario]   lime html5 请求层：activeRequests=0/17 队列=0 项
```

到点后完整复刻 CI flake 三连：`[nodeboot] drive 240s 超时` →
`引导取证（#211）ready=undefined inFlight=0 muts=20` →
`FAIL(复验) 记录不可读（ENOENT …fresh.json）`。注册表三形态同框可见：
lite_ui_v_0/1 已落定、farmui pending（带注入标记）、**farmui2/water_ui/
main3 全部缺席**——「连 load() 都没进」的读法实景。

**B：`SCENARIO_HOLD_PATH=/lib/farmui_full_v_40.zip`（发出未答形态，warehouse）**——
**60.0s 静默即首报**（inFlight=1 muts=21；这是 review 修复点的端到端验证：
修复前 inFlight>0 每轮无条件刷 lastNetAt，该形态永远到不了 60s 阈值），
判读行正确分流：`send 已见但在途恒不清零（inFlight=1）：应答根本没回来
（传输/服务端挂死，#111 借连接家族 boot 同构），断点不在游戏回调链`。
复报节奏 180s（60+120）实测命中。

**C：对照 `SCENARIO_SWALLOW_LIB=farmui`（错误 id）**——注入空转、全程
健康零取证输出、基线零漂：错误 id 的演示**什么都演示不了**，且它若
反而 stall 那是又撞了有机 flake，不能反推「注入有问题」（lessons #211
首条）。

**muts 冻结值是断点位置的机器读数**（本轮实证的最硬一条）：串行链上每个
send/done 都计 mutations——注入吞 farmui（zip 未发）冻结在 **20**，
hold farmui zip（send 已计）冻结在 **21**，恰差 1。#181 有机 flake 冻结
在 **20**（issue 正文记载）⇒ 有机断点在 **farmui zip send 之前**——即
`addon done → completeHandler → afterComplete → loadItem → load()` 段内
（「已入队未发起」形态），**不是**传输层丢包（那样 send 已计、会冻结
在 21）。这条判别把断点定位从「单次捕获的方向性叙述」升级为
「mutations 计数语义 + 注入对照」的结构性结论：游戏侧断链（未发起）
与 #111 借连接家族（发出未答）从此**按冻结值含不含那次 send 可分**。
判别以「冻结值对应链上位置」为准、不以 20/21 字面值为准——绝对值随
boot 前置链走（插一张图片加载就整体平移），读法是拿最近网络事件尾的
最后一条动作对照 frozen 值：尾条是 done ⇒ 断在下一环发起之前；尾条是
send ⇒ 断在应答/交付。

成因仍未定位（机制层）：muts=20 的断点段是**端到端同步代码**（lime
readyStateChange → promise.complete → openfl COMPLETE 派发 →
completeHandler → loadItem 逐层读过源码核实），同步代码输入相同不可能
间歇失败——必有时序敏感段参与（虚拟化定时器与真实 XHR 交付的相位差
喂进状态分支，lessons #211 静态排查全结论）。**取证链即本 issue 交付物**：
下次有机发生时按上面四形态+muts 奇偶直接读出断点层，再立项修复；
重跑绿了就先归 flake，同一 PR 连续两次命中才升级排查。

## 确定性协议（本页核心，动前必读）

「两次运行字节相同」不是 node 的默认行为，是下面六层叠出来的。每层都有
实测证据链，拆任何一层前先想清楚那层挡的是什么：

1. **虚拟钟（冻结 + 泵进）**：游戏可见时刻 = 基点 + 已泵帧时长
   （`ScenarioVisual.freezeClockAndWrapTimers`），`Date.now`/`performance.now`/
   全部 `setTimeout`/rAF 都接虚拟钟，真实等待只发生在驱动的 `await sleep`
   里，游戏无感。**基点钉死为常量**（`getTimer` 归零、Date 定 2026-01-01）：
   实测当前画面没有读绝对时刻的渲染路径（同配置 16 次跨小时全同指纹），但
   基点取真实时刻时它是一个待引爆的类，关死不亏。
2. **泵帧只在网络静默时**：应答交付只发生在驱动的 `await` 里（泵是同步 JS，
   单线程不交错），应答处理器恒跑在未前进的虚拟时刻上。引导波实测量化在
   固定泵位（0/13/…，两次运行逐条对齐）。**Main 出生前同样照泵**——
   `__openflFarmDrive` 句柄在主程序第一个 ENTER_FRAME 才挂（shim/Harness
   markMainFirstFrame），等句柄才泵是死循环（句柄要靠泵才出现，实测三次挂
   死两次）。
3. **FIFO 释放**：nodeboot 的虚拟 XHR 完成事件按**发送序**释放
   （`queueRelease`/`drainPending`）。真实完成先到也得等更早的请求先
   release——否则并发的库请求完成顺序一翻，游戏可见的完成序就双峰，画面
   烤出离散两族指纹（攻关期实测 boot 末方差区两族
   `2b77e3c8`/`59d6ed93`，逐泵探针证实计数全同而像素分叉）。
4. **泵前置真实静默窗**（`REAL_IDLE_BEFORE_PUMP_MS=200`）：泵与泵之间的
   真实间隙里还有**不进任何计数**的真实异步收尾在跑——最典型的
   `shim.LocalSwfLoader` → `Assets.loadLibrary().onComplete(...)` 链：素材
   库字节经虚拟 XHR 交付（有计数）之后的解析/挂树/COMPLETE 派发全在真实
   tick 上落地（无计数可观测）。窗不够时它落在第 k 泵前还是后是掷硬币
   （攻关期无窗跑约 25–50% 分族，引导期逐泵加探针开销后 13 次里只 1 次——
   开销把窗拉宽了，碰巧盖住多数落点）。泵前置 200ms 静默后，任何
   ≤200ms 的真实收尾恒落在「触发它的那泵」与「下一泵」之间，泵上的画面
   退化为泵计数的纯函数。代价是引导真实时间多 ~9s，门禁可接受。
5. **引导 settle 判据**：就绪 + `BOOT_IDLE_STREAK` 轮静默后才进场景步骤；
   泵出的新请求自动重置计数，不存在「边等应答边泵」。
6. **视觉捕获前排干网络**（issue #108 扩；`DRAIN_IDLE_MS=300`、
   `DRAIN_TIMEOUT_MS=30000`）：1-5 的静默协议只管到 boot 就绪——步骤点击
   触发的新请求链（欢迎窗关闭 → Feast/鱼 CGI/资产 zip）是真实异步，完成
   处理器落在「捕获泵帧的虚拟时刻」上，落第几帧由真实时延掷硬币，双峰
   烤基线（第 4 层同款病在 boot 外复发，#108 实测）。修法同构 boot：
   每次视觉捕获前按真实钟等网络静默（inFlight=0 且 mutations 静默满一扇
   `DRAIN_IDLE_MS` 窗）再泵——完成链全部钉进捕获前，泵上的画面重新成为
   泵计数的纯函数。排干只花真实时间、不进游戏钟，对记录内容零影响
   （影响的是跨跑一致性）；游戏侧轮询永不静默的病态由 `DRAIN_TIMEOUT_MS`
   上限兜底——排干超时按步判红，不许烤不稳定基线。#112 合并后实现落点
   是步骤流水线的「应答处理屏障」（见下节）——屏障的静默窗/超时直接用
   这两个常量，两道等门（屏障 + 捕获前排干）是同一语义合并为一次等待，
   视觉段内不再有第二道排干循环。

改协议常量（`BOOT_POLL_MS`/`BOOT_IDLE_STREAK`/`REAL_IDLE_BEFORE_PUMP_MS`/
`SETTLE_SHOT_FRAMES`/`SETTLE_BURST_PRE`）= 改基线：它们进记录的视觉环境
指纹，两侧同构，漂了会先红在环境指纹而不是画面。**运行帧率同权重**：
`frameStepMs` 进指纹（stats() 采集），stage.frameRate 自 #111 起被
shim.FrameRateGlue 钉到原版根 swf 头值 24（此前 openfl/lime 不消费任何
帧率来源、运行时实测 60——帧驱动动画快 2.5 倍，收获连拍中窗能量归零，
#111 的归因与修复链条见 lessons「播放器帧率整链缺失」条）；改帧率 =
全部视觉基线重录。**`DRAIN_*` 两常量不在指纹里**（排干不进游戏钟、不改
记录内容，受影响的只有跨跑一致性）——调小它不会先红在环境指纹，而是
直接以基线双峰/排干超时判红现形，改它同样必须重烤基线后连跑验稳。

**每事件真实耗时也是协议面（#213 收口）**：上面六层把游戏内时间钉死了，
但「真实交付落在哪两轮泵之间」仍由每事件的真实耗时决定——stdout I/O
这类恒定小成本在安静机不超窗、跨跑同位（故 on/off 逐字节同），CPU 负载
下成本变长变方差就开始跨窗漂移（lessons 2026-12-06 #181 条实证链）。
shim.DiagLog 的 html5 console 镜像正属此类：每事件一条 stdout、捕获里
无人消费。自 #213 起 nodeboot `--visual` 在执行 bundle 前置
`window.__openflFarmDiagMirrorOff=true`，镜像在捕获态整体关停（DiagLog
簿记/看门狗不关，sys/android 落盘通道不受影响——裁决全文在
[diag-log.md](diag-log.md)「捕获态关停」条）；排障要复刻「镜像在」的
A/B 用 `SCENARIO_DIAG_MIRROR=1`。给捕获环境加「每事件写东西」的运行时
行为前，先按同一条纪律问一句：这个输出在捕获里有人读吗？没有就别让它
进捕获。

## 定时器链与步骤流水线（#112 定形）

冻结钟下「状态检查先行」对定时器驱动链是死局，#112 攻关实测后步骤内顺序
定形为：**动作 → 等请求交付 → 应答处理屏障（真实静默，不泵帧）→ 视觉
检查点（连拍的泵帧推进虚拟钟）→ 状态检查（逐轮泵帧重试）**。两条证据链：

1. **定时器链靠泵帧才前进**：harvest-all 的第二块地 cropStatus 落地在
   FarmLandModel 的 `Timer(400)` 节拍里（原版逐字），冻结钟下无人泵帧它
   永不到点。状态先行意味着「等 cropStatus 落地才继续」——但落地要靠泵，
   而判定协议只允许检查点/状态等待段泵帧，于是要么死锁要么在状态等待里
   把首块地的 958ms 飘字全程耗光，轮到连拍时画面已无能量。视觉先行让
   连拍的 7 次间隔泵帧天然覆盖定时器链（400ms 节拍 ≈ 10 泵）。
2. **应答处理屏障独立成段**：FIFO 语义下 `inFlight==0` 只保证应答已交付、
   处理器已同步跑完，但处理器里**新生成的后续请求/资产加载**（如飘字
   触发的 Crop 素材库加载）还在真实 tick 上收尾。视觉开拍前必须等到
   网络重新静默且满足静默窗（纯真实等待、不泵帧，超时进 err 而非放行），
   否则连拍首帧落在收尾半途，同一输入两种像素——这层与协议第 4 条同源，
   只是从引导期推广到了步骤内。**静默窗与超时取 `DRAIN_IDLE_MS=300`/
   `DRAIN_TIMEOUT_MS=30000`**（#108 与 #112 合并的落点：#108 的「视觉捕获
   前排干网络」（协议第 6 层）与屏障是同一道门——net.mutations 覆盖
   「发送+完成」两侧，一轮窗内发送又完成的请求也逃不掉；两道等门合并为
   一次，300ms 窗比 200ms 更严地盖住「应答内再发」的不可观测空档，guide
   场景 Feast/鱼 CGI/资产 zip 链靠它钉稳）。

对纯同步链（plant 的种/浇/收）这次重排**不改变任何像素**：那些链在应答
处理器里同步完成全部状态与显示变更，泵帧前画面已是终态，先后顺序无差
（#112 已用 plant 全量对拍实证帧哈希逐字节不变）。新增场景若走异步链
（窗口加载、跨模块初始化），流水线顺序自动正确，不用再加特殊处理。

## 判定语义

- 场景声明（plant.json）= 判定输入；基线记录（plant.record.json）= 判定
  输出，**两侧同构**——run 时逐步重放，screenshot 比单帧哈希、burst 比逐帧
  哈希数组 + 能量曲线（相邻帧像素变化计数，`MotionEnergy`），任何一帧或
  一个点分叉整步红；帧数/曲线点数与声明不对齐也红（`recordMatches` 对齐门）。
  burst 声明 `region`（#112 起）时加两条：region 四键**回声**逐字一致
  （声明改了区域基线必须重录，缺的键算漂移不豁免）、`regionCurve`（区域内
  相邻帧能量）逐点比对——用途是把「画面某个角落必须有动效」从人眼审查
  降级为机器断言，plant 用它钉顶栏附属飘字位（x80-420/y10-80）。
  checkpoint 声明 `windows`（#145 起，opt-in）时再加两条：windows 数组
  **回声**逐字一致、`windowsTrace` 逐条深比（位图 x/y/alpha 与真窗
  x/y/visible 逐帧观察——数值断言钉在 WarehouseScenarioContractTest，
  基线侧这里是「变了就红」的漂移门；用途是把开窗的居中落点/滑入轨迹/
  位图代位可见性从人眼审查降级为机器断言）。
  checkpoint 声明 `tiles`（#228 起，opt-in）时再加两条：tiles 数组**回声**
  逐字一致、`tilesObserved` 逐条深比（应答屏障后**单次**采样每格
  `{x,y,data}`——不逐帧：瓦片物料图延迟挂载、像素对绑定错位不敏感，钉
  data 才钉得住 TileList 绑定；用途是把「格子 i 绑第 i 个数据」从真机
  截图人眼审查降级为机器断言，judgeRecord 对声明的步缺 tilesObserved 即红）。
- 整份判红还包括：请求序列（操作计数/白名单）、视觉环境指纹（协议常量 +
  `stats()` 采集计数：泵帧数、帧时长、PNG/JPEG 解码覆盖、fillText 调用数）。
  解码覆盖计数掉了（比如 JPEG 兜底口径变了）会红在环境指纹，不用等画面猜。
- **自检注入**（完成标准要求的「冻住动画必须红」）：`--self-check` 对首个
  burst 检查点再拍一组冻住版（不泵帧），断言基线曲线有动画能量、注入版曲线
  归零且帧哈希应红——门禁有牙的证明，绿着过视为门禁失牙直接判红。

## 基线过期判据（// issue #113：不许直接 --update-record 了事）

T1 没有豁免表（豁免只 T3 有），「基线过期」必须**先定性、后重采**。红了的
定性窗口判据（命中任一即进入定性流程，不许跳过重采）：

- **单张（screenshot）检查点的指纹漂移超过 1 步**：静态画面的多步同翻
  意味着渲染面发生了结构性变化（布局/资产/文本通道），不是时序抖动；
  漂移只有 1 步且能当场对上「刚合并的那个改动画面的 PR」时，可归因后
  重采。
- **视觉环境指纹的 `fillTextCalls` 计数变化**（或 coverage 任何计数变
  化）：文本/解码通道的调用量变了 = 有文字消失、新增或渲染路径改变。
  计数本身答不了「哪条文字」，定性用 `SCENARIO_LOG_TEXT=1` 的 TEXTLOG
  逐字对拍（两跑 diff 消失串/新增串），再按串的归属（工具条/引导窗/
  加载屏）对账到具体改动。
- **帧指纹漂移但曲线逐点复现、requests/state/指纹逐键全同**：纯像素层
  分叉的特征（lessons #111「merge 后场景全红」条归因三步）——仍要按
  上两条把像素变化归因到具体已合并改动，不许「反正是绿的就重录」。

定性结论只有两种去向：**预期内的渲染面演进**（漂移逐条对上已合并的、
有意为之的正确改动——如 #128 help 度量修复、#111 帧率钉 24）→ 按
`--update-record` 重采（收获步曲线必须逐点 >0 才允许落盘，否则把回归
烤进新基线），重采来源与归因结论写进 PR 说明；**未登记的跑偏**（有
漂移对不上任何有意改动）→ 按 CLAUDE.md 当场开独立修复 issue，修复
落地前本场景基线不许重采（重采 = 把回归烤进基线，门禁从此失明）。

键集形状另有机器门：scenario.mjs 的采集键集声明常量
（`VISUAL_FINGERPRINT_KEYS`/`VISUAL_FINGERPRINT_COVERAGE_KEYS`）↔
`tools.VisualFingerprintKeys` 的 CANONICAL 登记账 ↔ 全场景
`*.record.json` 基线的 visual 键集三方互锁（契约断言在
test/ScenarioRunnerContractTest.hx，判式纯逻辑 tools/VisualFingerprintKeys.hx
与其契约测试）。**增删指纹键的合法路径只有三方同一改动 + 全量重采
基线**——`--update-record` 跳过新旧比对直接重写基线，没有这门互锁时
键漂移会被静默烤进新基线（被丢的监控维度无人察觉）。

## 换源口（真 Flash 参考就位后）

记录的视觉节只存哈希与曲线；换真 Flash 参考采集时，`--update-record` 对着
参考跑一遍重建即可（与 T2 同模式）；`diff` 离线复验两份记录同语义。场景
声明不动——声明描述「拍什么」，与画面来源无关。

## 盲区（如实计数进报告/记录）

- 文本字形 = 确定性实心盒（布局真、字形盲区，`fillTextCalls` 计数）；
  JPEG 只取尺寸黑像素（无解码器，`jpg` 计数 + `decodeFail` 列表）。
- 截图含「泵到那一刻为止」的画布累计内容——软画布不清屏语义与真实
  Flash 一致，但意味着「清屏错误」这类 bug 要靠帧序列分叉暴露。
- **修好确定性协议会让「本该录到却从未录到」的原版行为现形，冻结核会
  对它过时**：200ms 静默窗让水模块入场初始化链（`FarmApplication.startup`
  500ms 派 `MSG_LOAD_WATER` → WaterController 装配 → `checkWhiteList→
  loadFishes`）在录制窗内跑通，发 `mync.php?mod=cgi_fish_index`——
  legacy 原样**无 act**（`ServerServices.as:157`、`nc/mod/cgi_fish_index.php`）。
  协议修复前这条真实异步链死在录制收尾前、两代旧基线都没录到；
  `ScenarioRunnerContractTest.hx` 的「每条请求有非空 mod/act」形状门是在
  5 请求年代冻结的，曾对忠实记录单点红（4860/4861）。**别**用过滤请求/
  合成 act/压掉模块救绿——那是在改原版行为迁就过时前提；已按 #37 的
  NEEDS-TESTS 先例（water.md「测试前提冲突」）由 write-tests visit 改对：
  形状门改「mod 非空 + act 非空、除非 mod 是 legacy 整名 dispatch 条目」，
  整名集从 `spec/protocol.json` 的 `dispatch_query` 无 `act=` 推导
  （mync.php:176-177 dispatch act 可选、$mod_list 整名条目 :131），另加
  一门钉死记录里 cgi_fish_index 恰好一条、act 是空串——防有人给记录
  补假 act 字面救绿。
