# 场景运行器（对拍工具链）

给下一个 agent / 接线的人：issue #17 T1 的场景运行器怎么用、判定语义是什么、
人工配套（Ruffle 侧执行器 + CI 接线）要对接哪几个点。

## 职责与组成

新版（openfl html5）侧的端到端行为对拍：声明式场景（操作步骤 + 每步检查点）
在构建产物上真跑一遍，录检查点请求序列与界面状态，输出自录基线记录；diff
模式对比两份记录、指出第一处不一致。**整场景的画面比对（截图/连拍/能量
曲线）归 [#59 的视觉节](scenario-visual-gate.md)**——同一份 scenario.mjs 与
记录格式扩展出来的视觉检查点，本页只讲请求/状态这半边；**也不含**原版
（Ruffle）侧执行器——那在受保护的 `harness/`，由人配套（见文末）。

| 文件 | 内容 |
|---|---|
| `tools/scenario.mjs` | 运行器本体：`run`（驱动+判定+落盘）与 `diff` 两个子命令；同时作为 nodeboot `--drive` 的驱动模块（文件头注有完整格式契约与判定语义） |
| `tools/scenarios/plant.json` | 种植场景（V3 fixture：进农场→种→浇→收），检查点期望值的 legacy 出处逐条写在 `desc` 字段 |
| `tools/scenarios/harvest-all.json` | 一键收获场景（#112：进农场→一键摘取，多数组应答 + Timer(400) 节拍链），`userRunFixture` 场景级初始态覆盖的第一例 |
| `tools/scenarios/refresh.json` | 农场刷新场景（#143：进农场→land4 种→clickRefresh 点刷新悬浮按钮），`clickRefresh` 执行器原语的第一例；机制细节见 [refresh-button.md](refresh-button.md) |
| `tools/scenarios/warehouse.json` | 仓库开窗场景（#145：进农场→openWindow 点导航条仓库按钮），`openWindow` 执行器原语与 checkpoint `windows` 观察通道的第一例；#228 增量：顶层 `modFixtures` 场景级整名覆盖（7 件非空果实变体应答）与 checkpoint `tiles` 瓦片数据观察通道的第一例——TileList 绑定的回归门；机制细节见 [warehouse.md](warehouse.md) 与 [scenario-visual-gate.md](scenario-visual-gate.md) 场景清单 |
| `tools/scenarios/bag-plant.json` | 背包选种播种全链路场景（#141：进农场→clickTool 开背包→clickBagItem 点种子→clickLand 播种），`clickTool`（独立成步 + `stageMouse` 钉点）与 `clickBagItem` 两个执行器原语的第一例——plant.json 的 setCursor 直注绕过背包（#118 盲区），此场景把「开背包→点种子」真实链路纳入回归；链路逐环见场景 `desc` 与 `test/BagPlantScenarioContractTest.hx` |
| `tools/scenarios/guide.json` + `guide.record.json` | 引导关闭链场景（issue #108）：welcome=1 引导自弹→翻页 1→5→关闭（user&act=welcome + 领取任务窗弹出）→接受（task&act=accept）。fixtures：mync-user-welcome/mync-task-accept/mync-task-update/mync-Feast-getPackageList（echo 形状出处逐字抄在 guide.json desc） |
| `tools/scenarios/plant.record.json`、`harvest-all.record.json`、`refresh.record.json`、`warehouse.record.json`、`bag-plant.record.json`、`guide.record.json` | 自录基线（请求序列快照 + 每步判定与实测状态），diff 模式的基线格式样板 |
| `tools/nodeboot/nodeboot.mjs` | 承载执行器的无头环境；mync 应答按 `fixtures/mync-<mod>-<act>[-<place>].json` 分档、无 act 的整名 mod 按 `mync-<mod>.json` 整名匹配（见下） |
| `test/ScenarioRunnerContractTest.hx`、`test/WarehouseScenarioContractTest.hx`、`test/BagPlantScenarioContractTest.hx` | 数据契约门：交付物的交叉复验（判定语义的 utest 侧表述，期望值出处逐条在断言消息里） |

## 用法

```sh
node tools/scenario.mjs run tools/scenarios/plant.json     # 跑场景 → plant.record.json，全绿退 0
node tools/scenario.mjs diff a.record.json b.record.json   # 两份记录对比，第一处不一致，同退 0
```

`run` 内部拉起 `node tools/nodeboot/nodeboot.mjs --drive tools/scenario.mjs`：
驱动模块与游戏同进程，从 `shim.Harness` 挂的 `__openflFarmDrive` 句柄拿
stage 与 MouseEvent/KeyboardEvent（构建产物把 Haxe 类关进 lime 的 IIFE，
node 侧只有这个口）。交互派发语义沿用 #9 的 `tools/nodeboot/drive-chain9.mjs`
（地块点击发到底图子节点——捕获监听；工具按钮直点本体；浇水走 keyUp Q），
别改回直点 LandItemRender（lessons #9 的坑）。

**前置**：`export/html5/bin` 得是新鲜产物，且 `assets/legacy/` 已同步
（`bash scripts/sync-legacy-assets.sh`——不入库，新克隆/新容器里没有它，
nodeboot 会 404 到永远不就绪）。**场景只能串行跑**：nodeboot 钉死
`127.0.0.1:8123`（nodeboot.mjs:50），两个 run 并发即端口冲突——批量回归
逐个跑，别开后台并行。

## 判定语义（run 的通过条件）

判定语义两侧同构：驱动内实时判 + run 收尾对落盘记录离线复验
（`judgeRecord`），`test/ScenarioRunnerContractTest.hx` 用同一套语义对交付物
交叉复验。改语义三处一起动。

- 每步期望请求在记录里**按步序出现**（子序列，游标只进不退；步间夹杂的
  启动期请求 user/getNotice、farmlandstatus/getoutput 不影响）；期望参数
  逐键字面相等，body 的公共参数（uIdx/tName/fName）是额外键、不判红。
- 每步期望状态 ⊆ 检查点时刻实测状态（`FarmLandModel.m_farmlandData[place]`
  的 `_cId/_cropStatus/_humidity`，逐字段数值相等）。
- farmlandstatus 操作 act 整份记录恰好场景声明的次数；记录里的 farmlandstatus
  act 只容场景操作 + 启动期 getoutput——出现 scarify 之类 = 运行器多驱动了
  一步，判红。
- **记录固定 6 条请求（#59 确定性协议修复后）**：user/run、getNotice、三个
  操作，加 `cgi_fish_index`（水模块入场初始化所发，legacy 原样无 act——
  详见 [scenario-visual-gate.md 的盲区节](scenario-visual-gate.md)）。判定
  对它不红：非 farmlandstatus，子序列判定容夹带；形状门也已改对（#59
  write-tests visit）：act 非空、但 legacy 整名 dispatch 条目容缺位，
  整名集从 `spec/protocol.json` 的 `dispatch_query` 无 `act=` 推导（无 mod
  兼具两形态），其余 mod 丢 act 照样红。

## 基线格式与四个非显然的约定

格式契约全文在 `tools/scenario.mjs` 文件头注（场景声明 = 判定输入，记录 =
判定输出，键名路径被 ScenarioRunnerContractTest 钉死）。两个约定：

1. **`farmKey`/`farmTime` 不进记录**。farmTime = `CommonData.serverTime` 随
   墙钟走（`CommonData.hx:144-148`；实测 user_run 恒 0、操作请求随引导后
   秒数漂移），farmKey = MD5(farmTime+盐)（`Main.hx:230-236`）。同一次行为
   两次运行必然不同；它们是传输层校验材料不是行为语义。已实测：剥掉后两次
   独立运行字节级一致。**Ruffle 侧导出基线时必须剥同样的两个键**，否则
   跨侧 diff 永远先红在 requests[0].farmTime 上。
2. **mync 应答按 place 分档**（`tools/nodeboot/nodeboot.mjs` 的 mync 分支）：
   真实 PHP 把请求的 place 回显进应答的 farmlandIndex
   （farmlandstatus_planting.php:79、water :65、harvest :94-95），客户端按
   **应答的** farmlandIndex 落地（onOperateSuccessPlant 等）——不分 place 的
   应答会把「种 4 号地」落到 0 号地（实测踩中：land0._step 被重置、后续
   harvest 全灭）。查找序：`mync-<mod>-<act>-<place>.json` →
   `mync-<mod>-<act>.json` →（**act 为空时**）`mync-<mod>.json` →
   user_run 整包。新场景操作不同地块时补对应
   `-<place>.json` fixture（形状抄同 mod PHP 的 echo 行）。
   **多地操作（harvest 逗号列表等）单键一文件**：place="0,3" 就找
   `mync-farmlandstatus-harvest-0,3.json`（文件名里带逗号，#112 的一键
   收获即此形态——PHP 多数组回包 `['.implode(',',echo_str).']'`，fixture
   直接落成顶层 JSON 数组，`NetHelper` 原样透出）。
   **整名 mod 层（#144/#145）**：ServerServices cmdMap 里 URL 模板本就不
   带 act 的 CGI 一族（`mod=cgi_farm_getusercrop` 等，服务端 mync.php 按
   整名分发）在 act 分档之后、user_run 整包之前多一层 `mync-<mod>.json`
   整名匹配。没有专属文件时这类请求只能吃 user_run 整包——解析器把它当
   本 mod 应答解析出 null 字段即崩（仓库 WarehouseCropsParser crops:null
   → `[].concat(null)` 读 _id 崩溃链，nodeboot.mjs:140-145 注记），场景
   根本跑不到对拍段；应答 fixture 形状抄对应 PHP 的 echo 行逐字。
3. **`userRunFixture` 场景级初始态覆盖**（#112）：场景声明顶层写
   `userRunFixture: "<文件名>"`（相对 `tools/nodeboot/fixtures/`），runner
   以 env 透传给 nodeboot，user/run 应答改用该文件而不是共享的
   `mync-user-run.json`。用途：uid=1 快照没有而场景必需的初始形态（如
   一键收获要两块同时成熟的地）按「最小偏离」补一块镜像地，共享快照
   不动。**坑**：`mync-user-run.json` 文件名本身命中 `mync-<mod>-<act>.json`
   模式（mod=user/act=run），不设覆盖时 act 分档分支会先把它端出去、
   fallback 路径永不执行——nodeboot 的 mod=user/act=run 因此在覆盖模式下
   必须显式优先（这个拦截要是被删，场景会静默退回单地快照、harvest-all
   类场景的状态检查永远过不了）。
4. **`modFixtures` 场景级整名 mod 覆盖**（#228，userRunFixture 向无 act
   CGI 模的推广）：场景声明顶层写 `modFixtures: {"<mod>": "<文件名>"}`
   （相对 `tools/nodeboot/fixtures/`），runner 按 mod 经 env
   `MYNC_MOD_FIXTURE_<mod>` 透传，nodeboot **启动时** eager 装载；该 mod 的
   无 act 请求优先吃覆盖件（place/act 精确分档不动——此形态下它们本就为
   null，覆盖只换掉 `mync-<mod>.json` 共享整名件的命中）。用途：uid=1
   快照是诚实快照而场景判定前提需要非空数据（#228：仓库 fruit=NULL →
   crop:[]，TileList 绑定回归要 7 件果实）时偏离做进变体 fixture，共享整名
   件不动、变体其余键（allFlower/flowerPath）逐字镜像共享件（#112「最小
   偏离」同款立场）。**坑**（与 userRunFixture 的静默坑互补立场）：覆盖指向
   的文件缺位 = nodeboot 启动即炸，不静默回落共享件——覆盖被无声吃掉 =
   判定前提消失（场景声明侧合同同款钉法：WarehouseScenarioContractTest 对
   覆盖指向缺位即红）。

## 人工配套清单（harness 受保护，不归 agent）

- **Ruffle 侧执行器 + 基线导出**（H4 的一部分）：在原版 swf 上驱动同一份
  场景 JSON，导出同格式 record（requests 的 mod/act/params、steps 的
  name/pass/state；params 剥 farmKey/farmTime；state 侧从原版
  `FarmLandModel.m_farmlandData` 取同名字段）。之后
  `node tools/scenario.mjs diff 新版.record.json 原版.record.json` 即跨侧对拍。
- **CI 接线**：web-smoke 或独立 workflow 里挂 `scenario.mjs run`
  （先 build html5 + sync-legacy-assets，再跑 run，非零退出即红）。
  容器/CI 的 node 均可跑（只用 node 内置模块）。

## 场景编写

加场景 = 新增 `tools/scenarios/<name>.json`（action 词表：`waitForReady`、
`clickLand`+前置 `setCursor`/`keyUp`/`clickTool`、`clickTool`（#141：独立
成步的「点工具、不点地块」；可选子键 `stageMouse:{x,y}` 点击前钉
`stage.__mouseX/__mouseY`——背包条 MyBagView.adjustPosition 按
`stage.mouseX` 居中，nodeboot 无真鼠标不钉则落画布外（#140
drive-bagbadge.mjs 探针证形）；钉点随场景声明走、不进共享前缀代码）、
`clickBagItem`（#141：显示树定位 MyBagView 列表的 `PackItem` 实例直点——
setCursor 直注的替代，#118 盲区的补口）、issue #108 扩入
`clickGuide`（help 引导翻页/关闭：kind `next` 点当前可见页 1-4 的
nextButton、`close` 点 page5.closeButton2）与 `clickSymbol`（通用符号点击：
按类名沿显示树找实例、沿 `path` 字段数组取目标派发合成 CLICK，窗口按钮
用，开窗路径的 legacy 出处逐条写在 scenario.mjs 动作实现与场景 `desc`
里）、`clickRefresh`（#143 刷新
悬浮按钮）、`openWindow`（#145：点导航条 NavigationBar 第 `index` 个按钮
开窗——**索引定位**，按钮 name 是 openfl get/set 存取器、裸 JS 读恒
undefined；Haxe 存取器属性读取统一走 `acc()` 通道：先 `get_<prop>()` 再
回落物理字段，窗口观察与 windowName 找窗同款），见 scenario.mjs 头注）+
跑 `run` 自录基线。数值期望的出处规则不变（snapshot uid=1 / PHP echo 行 /
spec/protocol.json），
`test/ScenarioRunnerContractTest.hx` 钉 plant 与 guide（#108 扩入：七步
与原语词表、期望请求与 task 状态锚、fixture 形状对 php echo、基线契约），
harvest-all 由 `test/HarvestAllScenarioContractTest.hx` 钉（#112）、bag-plant
由 `test/BagPlantScenarioContractTest.hx` 钉（#141），再新场景
的门禁按需在 write-tests 阶段补。

检查点状态契约（issue #108 扩）：除 `state.lands[place]` 外可声明
`state.task`（WelcomeModel 的 `m_currentTaskID/m_currentTaskFlag`，引导/
任务链的判定锚）与 `state.hostMoney`（#230：`host._money` 标量，
金币账户——第一例 refresh-money.json 的「卖果实增值 → 刷新回落快照值」
判定）；匹配是递归子集（declared 键逐层相等，未声明键不判）。
**hostMoney 的读取通道**：harness 注入的 `readHostMoney` 窄口闭包
（`src/shim/Harness.hx` 类头注）——Session 单例非显示对象、沿显示树
走不到，`host` 又是 Haxe 存取器（js 产物裸读 `.host` 恒 undefined，
#144 acc() 同款坑），#141 扩词表的「够不到就借 harness 窄口」第一例。
**0 是合法金币值**，snapshot 的声明存在性判定用 `hasOwnProperty`——
真值判会把 `hostMoney:0` 当未声明静默丢键，检查点被偷空（refresh-money
的 enter/refresh 两步期望值正是 0）。
记录侧 state 按检查点时刻的 snapshot 形态**直接**落，不是把实测包成
`{lands: 实测}` 再套一层：声明过 state 的步落 `{lands:{…}, task:{…}}`、
只含声明过的键；没声明 state 的步落 `{lands:{}}`——plant 基线形态不变。
guide 场景的期望链出处逐条在其 `desc` 字段（help0316_fla 翻页帧脚本、
page5_1 closeEvent 冒泡、WelcomeView.onGuideFinished、task_accept.php
echo 形状）。

检查点观察通道（opt-in，缺省不进声明也不进记录——既有基线不受影响）：
`windows`（#145，按 windowName 追踪窗口、t0 + 逐拍采样轨迹）之外，
issue #228 增 `tiles` = 瓦件渲染器全类名数组：按类名沿显示树收集实例
（`clickBagItem` 找 PackItem 同款通道），应答处理屏障后**单次**采样
`{x,y,data:{"id","lvl","amount"}|null}`（data=null ⇔ set_data 未触发），
每类内按 (y,x) 升序（= 行主序 = TileList 平铺绑定序）落
`visual.tilesObserved`、`visual.tiles` 回声同段落。钉 data 不钉像素不逐
帧：瓦片物料图走 FrameTimer setIconDelay 延迟挂载，像素指纹对绑定错位不
敏感；判定侧 judgeRecord 缺 tilesObserved 即红、自回归 firstDiff 逐条深比
（windowsTrace 同款）。第一例：warehouse.json 的 openWarehouse 步（#228
TileList 绑定回归门），三侧合同在 `test/WarehouseScenarioContractTest.hx`。

**定时器驱动链场景的步骤流水线**（#112 起，全部场景统一）：步内顺序 =
动作 → 等请求 → 应答处理屏障（真实静默不泵帧）→ 视觉检查点 → 状态检查
（逐轮泵帧重试）。冻结钟下 Timer 节拍只随泵帧前进，状态先行会死锁或把
连拍窗的动画能量提前耗光——原理与证据链见
[scenario-visual-gate.md 的「定时器链与步骤流水线」节](scenario-visual-gate.md)。
编写侧无额外负担（声明格式不变），但**别指望状态检查点能替代连拍**证明
动画在动：cropStatus 落地是节拍终点不是过程。屏障的静默窗与超时取
`DRAIN_IDLE_MS=300`/`DRAIN_TIMEOUT_MS=30000`（#108 与 #112 合并后：#108 的
「视觉捕获前排干网络」语义与屏障是同一道门，两道等门合并为一次——
排干不进游戏钟、不改记录内容，受影响的只有跨跑一致性）。
