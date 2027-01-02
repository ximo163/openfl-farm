# 真机诊断会话日志（#184/#275，shim 平台件，原版没有）

所有者真机测试的定位通道：app 自己把「交给 Claude 定位所需的信息」持续写进
自己的私有目录，崩溃/黑屏/卡死之后**一条免 root 命令导出**，替代旧链路
（口述现象 → 读代码猜 → 所有者开 adb logcat 重现）。全部新代码在
`src/shim/DiagLog.hx`（打点面与 I/O 面）+ `src/shim/DiagBuild.hx`（编译期
烧 git sha/构建时间），翻译类里只加一行打点（调用处标
`// PORT-NOTE: 诊断打点，不改行为（// issue #184）`，不属于 deviations）。

为什么必须有它（issue #184 三个硬伤）：闪退之外的问题 logcat 什么都没有
（仓库果实「加载中」/重开黑屏 2026-12-04 各查半小时收不拢）；偶发问题复现
不了现场即丢；全量 logcat 带整机其他应用的敏感信息，所有者明确不让 Claude
接触手机。

## 导出命令（交付物本体，勿改动语义）

```sh
adb exec-out run-as com.qfarm.openflfarm sh -c 'cat files/diag/session-*.log' > farm-diag.log
```

debug APK 的 `run-as` 免 root 可达 `/data/data/com.qfarm.openflfarm/files/diag/`。
通配一次带出全部保留会话：**崩溃现场在旧会话文件、复现动作在新会话文件**，
两个都要。会话文件名 `session-<UTC id>.log`，id 定宽（`YYYYMMDD-HHMMSS-mmm`，
UTC，字典序==时间序），保留最近 **5** 个（闪退后重开，闪掉的那个会话还在）。

## 行格式与读法

`[<UTC 时间戳>] [<级别>] [<类别>] <消息>`，时间戳 UTC `YYYY-MM-DD
HH:MM:SS.mmmZ`（Z 显式声明时区；与所有者口述时间的时差由读日志方换算）。
html5 同格式镜像到 console（一律 console.log——console.error 任一条即
web-smoke FAIL）；eval 单测整体关停（ioOn=false，无 I/O 副作用）。
真机 html5 同款 nodeboot 实录：

```
[2026-12-06 04:06:24.842Z] [INFO] [session] start target=html5 sha=c81d8a7144d6 build=2026-12-06 04:03:07
[2026-12-06 04:06:24.844Z] [INFO] [session] device=unknown os=unknown
[2026-12-06 04:06:24.855Z] [INFO] [lifecycle] boot
[2026-12-06 04:06:24.937Z] [INFO] [net] xml.php?mod=load_main_v_20120905.xml status=200 ms=72
[2026-12-06 04:06:24.960Z] [WARN] [lifecycle] onFilesLoadFailed -6 ms=84
[2026-12-06 04:06:25.063Z] [INFO] [net] mync.php?mod=user&act=run status=200 ms=4
[2026-12-06 04:06:25.067Z] [INFO] [lifecycle] onIndexPageSuccess ok ms=-8
[2026-12-06 04:06:25.068Z] [INFO] [lifecycle] checkStart bootData=ready mainXML=missing
```

级别 `DEBUG/INFO/WARN/ERROR`，类别十枚（词表常量在 DiagLog，打点侧不许
手拼字符串）：`session`（会话头）/`crash`（未捕获异常+全栈）/`net`（每个
CGI 的 URL、HTTP 状态、耗时、失败/超时）/`asset`（requestClass 命中/miss/
素材链）/`lifecycle`（启动阶段时间戳、模块懒加载、开窗名）/`gesture`
（触屏手势审计——吞灭来源/CLICK 时刻 cursor/手势 down-up+时长+命中链，
#382，见下「手势审计行」节）/`landpick`（入场收获提醒审计——
onDataInitialized 三门闸/showPickIcon 放置结果/get-output 网络轮，#383，
见下「收获提醒审计行」节）/`popupmove`（弹窗开关动画审计——消费拍数/
最长帧/调用到首显延迟，#442，见下「弹窗动画行」节）/`keyboard`
（软键盘 episode 诊断——focusIn/focusOut/winResize 尺寸现场+恢复触发行
+ install/remap 视口应用/重算状态行，#461/#483，见下「键盘与全屏行」节）/
`trace`（haxe.Log.trace 转录）。

两类**看门狗 WARN**（补回调看不到的形态）：`net` 卡死——请求开始后 30s
无任何收口（黑屏现场常见形态是「最后一个请求没有回音」，完成/错误回调都
不会来）；`asset` 待绑卡死——SymbolClass pending 超 10s 未 attach
（issue 验收样例 1「图标永远加载中」的形态）。各报一次即摘除，不刷屏。

## 脱敏（硬要求，单测钉死：test/shim/DiagLogTest.hx）

日志要交给 Claude，不能带出账号凭据：URL 查询串里**只保留 mod/act/
ownerId/cId 四键的值**（issue 点名的白名单，匹配不区分大小写），其余一律
`key=***`——键名照记、值永不落盘，空值（`flag=`）也打码（空/非空本身是
信息）。这样 farmKey/g_tk/gtoken/cookie/uinY/pastureKey 等所有凭据族
（`framework/net/protocol/Protocol.hx`、`mc/fBridge/FRequest.hx`）统一被盖住。
打点处**永远不要**把请求参数原样拼进消息；要带 URL 就走 `netMessage`/
`sanitizeUrl`（trace 钩子转录的文本也过 sanitizeUrl，防御纵深；纵深共
三路——trace 转录行 #184、crashLines 首行错误串 #275、assetLibraryFailed
的 err 文本 #406，err 是唯一漏网面补齐后三路齐）。新增
白名单键=新增泄露面，必须过 issue 裁决，不许顺手加。

## 打点规则（给往后要加打点的人）

1. **只在汇聚点加**，不在翻译类里到处插桩：一类事一个收口点。
2. 调用处标 `// PORT-NOTE: 诊断打点，不改行为（// issue #184）`，
   属平台胶水配套，不进 `spec/deviations.json`。
3. 级别/类别用 DiagLog 词表常量；消息里不许出现参数值（见上）。
4. DEBUG 级受 `DiagLog.debugEnabled` 静态开关控制（**默认开**——验收
   链的可观测点全在 DEBUG 级，关掉等于砍掉验收点；量级由 512K 上限兜底）。

## 已挂汇聚点（本轮接线清单）

| 汇聚点 | 位置 |
|---|---|
| 安装（会话打开+trace 钩子+异常钩子+会话头） | `Main.hx` 构造最前一行 `DiagLog.install()`（FarmLite 构造链的 CGI/素材行也要进会话，装晚了漏启动现场） |
| 启动阶段/黑屏定位 | `FarmLite.hx`：boot 入口、openByFlashVar/snowslide 止走、onIndexPageSuccess 三种失败码 + ok（带 ms）、onFilesLoadFailed -6、onIndexPageError -3、startLiteUI、onFilesLoadCompleted（ok 与 config 缺失 -5）、onMainFailed -8、onMainLoaded（ok 与 module.Main 空 -7）、checkStart（bootData/mainXML 就绪位）、startMain |
| 模块懒加载/开窗 | `framework/base/Module.hx` onLoadModuleFile（模块名+URL）；`module/FarmApplication.hx` startup、openWindowByName |
| 网络（CGI 出口） | `com/qzone/qfa/net/HttpRequest.hx` send/handleComplete/handleError/handleStatus（android 基址改写在 super.send 前，记到的已是最终 URL）；`com/qzone/qfa/managers/operation/HttpOperation.hx` send/handleComplete/handleError（GET 改写完 _urlReq.url 后记）；`framework/net/core/HttpOperationEx.hx` 超时双分支/handleComplete/httpStatus/ioerror（超时须在 clearAll 置空 _urlLoader **前**记）；`com/qzone/qfa/managers/LoadManager.hx` 文本/二进制分片 begin、三收口（httpstatusHandler 原是空函数，netStatus 挂它身上让失败行带 HTTP 码） |
| 素材 | `com/qzone/corelib/net/RSLManager.hx` requestClass hit/miss（miss 的无 URL 静默早退分支也留痕）；`shim/SymbolClass.hx` assetPending（bind 异步入队）/assetAttach（attach 销项）/assetLibraryLoaded/assetLibraryFailed（原 trace 保留）；`common/view/MaterialProxy.hx` setContent 入口（**仓库果实链收口点**：set_data → FrameTimer.setTimeout → onTimeout → setContent → requestClass，链路停在哪一环从日志读出） |
| 手势审计（#382） | `shim/TouchInputRuntime.hx` 拦截链四口喂 `shim/TouchGestureAuditModel`（判定核，单测钉死）→ drainLines 逐条 DiagLog（DEBUG 级过 debugEnabled 开关）；cursor 名/命中链在 wiring 侧构造（契约三条见 touch-input.md「#382 手势审计接线」节） |
| 收获提醒审计（#383） | `module/mainScene/farmLand/FarmLandsView.hx` onDataInitialized 两静默早退口+三门闸快照、showPickIcon 入口+扫描放置两口；`FarmLandModel.hx` reGetOutput 每发/onReGetOutput 成功口——喂 `shim/LandPickAuditModel`（判定核，单测钉死；shared 单例+wire* 静态包装收在判定核类内，翻译类不加字段、每汇聚点一行打点）→ drainLines 逐条 DiagLog（DEBUG 过 debugEnabled 开关、WARN 直落） |
| 弹窗动画审计（#442） | `shim/PopUpRealMoveRuntime.hx` ENTER_FRAME 监听每拍 `PopUpRealMove.advance(As3.getTimer())` 后 drainLines 逐条 DiagLog（全 DEBUG、过 debugEnabled 开关；机制与判读见下「弹窗动画行」节、替换条件见 popup-realmove.md） |
| 键盘与全屏诊断（#461/#483） | `shim/KeyboardRestoreRuntime.hx` stage 级 FOCUS_IN/FOCUS_OUT（输入型 TextField 过滤）+ lime window.onFocusIn/onResize → 尺寸现场行 DEBUG（focusIn/focusOut/winResize）、恢复触发行 INFO——行文本渲染单源 `shim/KeyboardRestoreLog`（期望值钉死 `test/shim/KeyboardRestoreLogTest.hx`）；#483 的 install/remap 状态变迁行 INFO 由 `shim/ViewportRemapLog` 渲染（期望值钉死 `test/shim/ViewportRemapLogTest.hx`，落点见「键盘与全屏行」节）；恢复/重算执行与判读见下「键盘与全屏行」节、[assets.md](assets.md)「画面适配与视口重算」节 |
| 农牧切换（#516/#517） | `shim/PastureSwitch.hx` 全链——install 装配行、enter start（自家/好友 + 三形态决策）、enter ignored、配置步完/素材步完（起机钩子 ADDED/REMOVED 分流）、enter success、enter fail（原因 load/timeout/data + 卡步 config/materials/data）、return 决策行（自家/好友；回程同步转移、无失败路径，RETURN_IGNORED 防御分支静默是已登记盲区）；词表在 `shim/PastureSwitchModel.hx`（FAIL_*/STEP_* 常量），逐条对账与范围外账见 [pasture-mainframe.md](pasture-mainframe.md)「#458 对账表」节 |

计时键=发起请求的 loader 实例（Map<Dynamic,…>，翻译类不加字段），
`As3.getTimer()` 差值；首收口生效（httpStatus FAULT 后又来 ioError 只记一次）。

## 手势审计行（#382，收获手失灵四候选的判据面）

所有者真机反馈「选收获手后点地块无反应，多点几次/换位置/刷新/重新选
工具才恢复」——四个候选机制静态排查互斥不可裁决，本类别是**日志接线、
不改行为**：四候选靠装新包后的会话日志判（采集走页首导出命令不变，
崩溃旧档+复现新档一起带的 SOP 同样适用）。三类行（期望值逐字钉死在
`test/shim/TouchGestureAuditModelTest.hx`；吞灭来源词表在 DiagLog
`SWALLOW_*` 常量，打点侧不手拼）：

- `gesture down=(xi,yi) up=(xu,yu) dur=<ms>ms tip=<0|1> chain=<链>`——
  每手势一行汇总（move/tick 不打点），Tip 手势 INFO、普通 DEBUG；
- `click cursor=<名> chain=<链>`（放行 DEBUG）/`click swallowed
  src=<来源[+来源…]> cursor=<名> chain=<链>`（被吞 WARN）——每 CLICK
  一行，cursor 名是四候选里工具选中链（候选 3）的判据段；
- `noPairedClick down=… up=… dur=<ms>ms chain=<链>` WARN——Tip 手势的
  配对 CLICK 没来（延迟冲账，等下一发事件），候选 2 的前提形态直接
  留痕。

吞灭来源三判词与四候选判读（完整判据链见 touch-input.md「#382 手势
审计接线」节）：`long-press`＝#231 长按配对吞灭（设计内，候选 1 的
判据＝dur 超阈 + tip=1 + 次行 src=long-press）；`armed-residue`＝吞灭
武装残留（正确代码里不可达——onDown 清武装有单测钉死，日志出现即候选
2/3 坐实）；`list-scroll`＝#324 列表拖动收尾吞灭（设计内，判读四候选
时不混入）。候选 3 与候选 2 同来源，区分靠 CLICK 行的 cursor 名（仍是
CursorArrow＝工具没换上）+ 命中链段（工具栏按钮类名段）；候选 4＝
CLICK 放行但链叶 `__crop__`（地块路由门只认 `__FarmlandItem__` 前缀，
没过门）。

## 收获提醒审计行（#383，入场 LandPickIcon 迟到的判据面）

所有者真机反馈「入场成熟地块的可收获标记（LandPickIcon 星标）有时不显示/
显示很慢，刷新后才出」（2026-12-25，旧包）。三个候选机制静态排查互斥
不可裁决——hitTestPoint 闸触屏错配（首要嫌疑：PC 时代「鼠标悬工具层就
别弹提醒」的设计，触屏上 mouseX/Y＝最后一次触点、概率性落进 LAYER_TOOLS
命中区）/ m_items 空判早退（数据先于瓦片构建到达，静默 return 无补偿）/
get-output 网络轮迟到（每块 `_step==5 && _output==0` 的成熟地一发，
成熟地多时是一串）——本类别只做日志接线、不改行为，闸若被坐实其修复
（触屏豁免/按指针来源分流）属交互偏差裁决、另立项。行格式钉死在
`test/shim/LandPickAuditModelTest.hx`（类别 CAT_LANDPICK + 吞闸判词
GATE_HITTEST/GATE_WILD 在 DiagLog，打点侧不手拼）：

- `entryEarlyExit dataLands=<n|na> items=<n>` WARN——onDataInitialized
  两静默早退口；dataLands>0 且 items=0 即候选 2 的机器证据（数据先于
  瓦片到达）；
- `entryGates pass|swallowed gate=<hitTest|wild> items=<n> hit=<0|1>
  mouse=(<xi>,<yi>) wild=<0|1>`——过闸 DEBUG、吞闸 WARN；mouse 段是
  候选 1 的证据本体（当下触点落进工具层命中区即吞——与「刷新后显示
  （刷新按钮在右上、不中工具层）」的现象直接对读）；
- `pickCall show=<0|1>` DEBUG——showPickIcon 入口（入场/飘字收尾/健康
  模式切换/控制器各调用位都从这一口过，行不带调用位词）；
- `pickPlaced count=<n> mature=<n> layer=<名|na>`——count=0 且
  mature>0 WARN（提醒该在而不在），其余 DEBUG；mature 口径＝扫描自身
  的 `_step==5 && 非健康模式` 分支计数（健康模式会话不出假 WARN——
  判定核类头 implement 补录）；
- `getOutput req|rsp land=<i> [dur=<ms>ms]` DEBUG——网络轮每发/每回
  一行，dur＝与最近一发 req 的差（「迟到时长」单行读数）。

四态判读：门吃了＝吞闸行在场且无 pickCall；早退了＝entryEarlyExit 行
且门闸/调用/放置全缺席（缺席即证据）；数据晚到＝过闸 + count=0
mature>0 WARN 放置行 + getOutput req/rsp 行在场；放置失败＝同形放置行
但无任何网络行（同形不同因，区分全靠网络行在场与否）。「放置失败」态
静默无 crash 行：LandPickIcon 懒建失败链三处 null 崩点已全收防护——
#410 收 creatCanPickIcon 懒建早退 + play() 判空两处、#427 收 moveTo
`alpha=1` 判空一处（原版三处裸用 LandPickIcon.as:50-51/:40-41/:70
同形，Flash Player 资产恒加载成功、null 分支不可达，android 资产库
可加载失败）——getMaterial-null 会话不再 hxcpp 崩、星标只是不出现。
期望＝count=0 且无网络行且无 crash 行，判读不因缺 crash 行而排除
该态；crash 行在场即另一崩溃面、按崩溃钩子面另行判读（#427 前旧包
该态仍伴 crash 行——#400 的「count=0 且无网络行且伴 crash 行」观测
形态属于旧包）。盲区披露（#427 起）：count=1 放置行是「moveTo+play
已调」口径（FarmLandsView 扫描分支 :473 的 wire 无条件传 1），防护后
懒建失败的入场扫描也走完这条线——count=1 且无 crash 不等于星标
可见，资产失败面在放置行上与成功面同形（判定核只记调用不记视觉，
视觉差异归画面门兜底）。判定核
`shim/LandPickAuditModel` 纯逻辑、时钟由 wiring 喂 As3.getTimer（单测
喂合成值），shared 单例 + wire* 包装收在判定核类内——翻译类不加字段
（net 计时键同款先例），FarmLandsView/FarmLandModel 两类共用一本
getOutput 配对账。真机复现与导出归所有者侧（采集命令同页首）。

#497 结案修订（2026-12-30 implement，行格式本身未动）：根因已坐实——
产量回包只更新地块数据，移动端没有任何触发口（PC 靠鼠标划过农田的
ROLL_OVER 补偿链顺带重扫，触屏无鼠标移动），与上述三候选（hitTest 闸/
瓦片空早退/网络轮迟到）是并列的另一独立缺口；#497 起回包后成熟地立即
派发重扫（机制与新门见 [farmscene.md](farmscene.md)「收获提醒什么时候
放」节）。判读新基线：健康时序 `getOutput rsp land=<i>` 之后紧跟
`pickCall` 与 `pickPlaced count=1`（rsp → 重扫 → 放置逐行在案，
`test/module/mainScene/farmLand/FarmLandPickReminderTest` 行序钉死）。
两条新增判读注意：①**被压掉的重扫没有 pickCall 行**——已有提醒时
回包触发的重扫整段跳过（扫描没发生，行序里就不该有它）；rsp 行之后
无 pickCall 不一定是故障，先看该行之前是否已有 count=1（去重闸在
工作），同一 rsp 前若无 count=1 且成熟地在场才是「回包后无扫描」的
故障形态；②count=1 的「懒建失败同形」盲区不变（上段），且放置行
之后 star 的移动恒不在审计面——多回包到达时的去重是靠整段跳过
达成的，本来就没有 moveTo 可记。

## 弹窗动画行（#442，真机开关窗卡顿的判据面）

所有者真机反馈「弹窗开关动画卡顿」（起步吞帧/过程发糊/收尾骤清晰顿一下/
点关闭先卡）。根因静态排查已裁决（快照动画在 GPU 路的四宗罪，见
[popup-realmove.md](popup-realmove.md)），修复＝GPU 路改移动已缓存的真窗。
本类别是**修复效果的观测面**：每轮开/关动画结束（含中途打断）恰一行，
DEBUG 级，格式与期望值逐字钉死在 `test/shim/PopUpRealMoveTest.hx`：

- `open|close frames=<n> maxFrame=<ms>ms|na firstShow=<ms>ms|na`——
  `frames`＝消费的 advance 拍数（开窗含 prime 拍；起表拍、完成拍
  也计——健康期望值见下判读行；PENDING 中打断＝0）；
  `firstShow`＝起表拍−调用时刻——开窗两拍制下起表拍在 prime 渲染
  之后，覆盖首建缓存的延迟；
  `maxFrame`＝**起表拍之后**逐拍间隔的最大值（prime 区间不进样本——
  构建耗时已由 firstShow 捕获，混进 maxFrame 会把「构建慢」误读成
  「动画掉帧」；round 2 更正的口径）。无样本段渲染 `na`。
- 判读：帧率口径＝24fps——Project.xml 两个 window 都写 fps="24"，lime
  native 的 Window 构造消费它做底层节流（生成入口模板 ApplicationMain
  `frameRate: ::fps::` → NativeWindow.hx:176 构造即 setFrameRate → CFFI
  lime_application_set_frame_rate；html5 不消费 frameRate 才是 #111 的
  坑，native 消费），FrameRateGlue.applyAtFirstFrame 又无目标条件把
  stage.frameRate 钉 24——真机弹窗动画跑的就是 24fps，一拍 41.7ms。
  期望拍数按离散计数推（frames 连起表拍、完成拍都计）：300ms 补间需
  ceil(300/41.7)＝8 个推进拍——关窗 frames＝9（起表拍+8）、开窗＝10
  （再含 prime 拍），节奏抖动 ±1（round 3 更正：曾误写 60fps 口径的
  「18±1 帧、16.7ms 预算」，与真机帧率矛盾）。换包后 maxFrame 应回
  落到一帧预算（41.7ms）内；首建 k 倍缓存的开销由第一帧协议吃在 prime
  区间里，期望形态＝firstShow 偏大但 maxFrame 平稳——两者**分开看**正
  是本类别存在的意义（卡顿来自动画还是窗口内容构建）；若 maxFrame 仍
  大＝逐帧重画未除，若 firstShow 大而 maxFrame 平＝剩余卡顿在内容构建
  （另立单，issue 边界节）。html5 软件路不接本类别（原版 Move 照走）。

## 键盘与全屏行（#461/#483，黑边与启动白边的判据面）

所有者自动测试（2026-12-29 run 52441963576，Android 14 模拟器）：输入框弹
软键盘→返回键收起后，屏幕底部留一条与系统导航栏同高的黑边盖住工具栏下半
截，等一分钟/切桌面回来都不恢复。issue 的推断（标明未证实）：键盘弹出时
系统退出沉浸式全屏、收起后无人重新进入。本类别六行——episode 四行 +
install/remap 两行（格式与期望值逐字钉死在
`test/shim/KeyboardRestoreLogTest.hx` 与 `test/shim/ViewportRemapLogTest.hx`，
行渲染单源 `shim/KeyboardRestoreLog` + `shim/ViewportRemapLog`）：

- `focusIn|focusOut win=<W>x<H> stage=<W>x<H>`——**只对输入型 TextField**
  （type==INPUT）打；焦点在按钮上不弹键盘，打了是噪音。
- `winResize win=<W>x<H> stage=<W>x<H>`——无条件打（episode 外的 resize
  也是「窗口到底变没变过」的判据数据）。
- `restore reason=<focusOut|windowFocus> win=… stage=…`（INFO 级）——恢复
  触发恰一行，reason 是武装它的**首个**结束信号（文本框失焦/窗口重获焦点，
  双信号都到时第一信号起决定作用——判定核 `shim.KeyboardRestoreModel`
  三态机，契约钉死 `test/shim/KeyboardRestoreModelTest.hx`）。
- `install|remap win=<W>x<H> scale=<S> stage=1024x<H>`（INFO 级，#483
  要做什么 6）——视口应用/重算的状态变迁行：install 行落
  `PlayerBox.install` 重映射生效路径（html5/桌面固定盒子无重映射不落），
  remap 行落 KeyboardRestoreRuntime 执行判定核 Remap 动作处；两行尾段
  同名同序、只事件名不同，宽度必须在行内（宽漂移归因用）。**白边判读**：
  启动时系统栏未隐藏的场景应见 `install win=2400x954 scale=2.34375
  stage=1024x407` 之后出现 `winResize` 至 1080、稳定 1 秒后一行 `remap
  win=2400x1080 scale=2.34375 stage=1024x461`——有 install 矮值而始终无
  remap 行 ⇒ resize 通知没进判定核；有 winResize 而无 remap ⇒ 尺寸在
  稳定窗内反复横跳没稳满（或被键盘 episode 挡着）。

口径：`win=`＝窗口**物理**像素（window.width×window.scale，Stage.__resize
同源）；`stage=`＝舞台**逻辑**像素（stageWidth/stageHeight）；小数截断。
各行一律先读数落行、后执行动作——行记录触发时刻现场，重算后的读数由随后
到达的 `winResize` 行自证。`restore` 行表示「输入结束（键盘 episode 关闭）」
——#483 起它不再直接重算，而是喂判定核的补算口：尺寸真变了才有补算，
重算效果看紧随其后的 `remap` 行（没变则零产出，restore 行后没有 remap 行
是正常形态）。曾有判读「`win` 全程
不变而黑边在 ⇒ 全屏状态丢失」已被 #533 实测证伪——键盘弹出/收起全程
`win` 不变、系统报告导航栏一直隐藏，「恢复＝翻转恢复 `window.fullscreen`」
随之删除（曾加的版本每次执行都让状态栏露出 0.1~0.5 秒）；`win` 变过又
变回 ⇒ 窗口真缩放、视口须跟着恢复（`PlayerBox.remapToWindow`，何时被调
全归判定核，见 [assets.md](assets.md)「画面适配与视口重算」节）。`restore`
行只证「触发过」——行无条件先落、WARN
只盖异常。触发链与恢复时机（episode 防抖 300ms、视口重算稳定窗
STABLE_REMAP_MS＝1000ms——#461 的 3s 宽限已由 #483 判定核收编）见
KeyboardRestoreRuntime 类头「恢复时机」节。html5/桌面不接本类别
（`#if android` 闸）。

## 裁决登记（agent 自决项，PR 说明同步）

- 目录 `applicationStorageDirectory/diag/`、N=5、单会话 512K 字符上限
  （超限**丢最老行保尾巴**——闪退前最后几行最关键；不做会话内多文件轮转）。
- debug 开关默认 ON（见打点规则 4）。
- 仓库果实链打点选 MaterialProxy.setContent 入口而非 FrameTimer.setTimeout
  触发处（FrameTimer 是全场共用热点，逐帧噪音大；setContent 直见 type/id）。
  **只打农场副本** `src/common/view/MaterialProxy.hx`；牧场副本
  `src/mc/view/common/MaterialProxy.hx` 未打（牧场不在本轮真机验收面）。
- 未汇聚的 URLLoader 出口（后续要覆盖时照 HttpRequest 四点模式补）：
  ShopModel postUrl、GetCropID.getMPXMl、ToolCommand、Master2/mc.fBridge
  网栈、LoadManager 的 swf 分片（走 LocalSwfLoader/Assets，由 SymbolClass
  的 asset 行覆盖）。Bitmap 待绑分片（bindBitmap pending）未挂看门狗。
- 每行立即 flush（open→write→flush→close，不持句柄）；崩溃处理器同步
  flush 后再让进程死（不 preventDefault，崩溃语义不变）。
- 超限重写整文件（appendCapped 内存镜像 `sessionLines` 为准）。
- crash 缝补法选「注册点包 guardNative」而非 issue 列的另两形（#275，
  agent 自决 + 登记）：hxcpp 全局未捕获钩子**不存在**（无从注册，核实过）；
  lime `System.onExit` 兜底不可靠——正常退出也走它、崩溃路径 std::terminate
  不保证 exit handler 有机会执行，本就不该把「记崩溃」押在退出回调上。
  guardNative 记录后**原样重抛**，崩溃语义零改变；挂点词汇与接线规则见
  「崩溃钩子覆盖面」节。

## 捕获态关停 console 镜像（#213 场景态开关，裁决登记）

**只关 html5 的 console 镜像，且只在 nodeboot `--visual`（T1 确定性捕获）
宿主里**：nodeboot 执行游戏 bundle 前置 `window.__openflFarmDiagMirrorOff=true`，
`DiagLog.log()` 的 html5 分支读到即整体早退（连 formatLine 都跳过）。
sys/android 的 `files/diag/session-*.log` 落盘通道**与此开关无关、永远开**——
真机诊断交付本体一字未动。

为什么关（为什么关是对的，issue #213 三选一里选场景态开关）：

- 镜像输出在捕获里**无人消费**：T1 判定只读帧哈希/能量曲线/请求序列，
  stdout 里的 DiagLog 行进不了任何判定面；而每条 lifecycle/net/asset/debug
  事件的 `console.log` 真实 I/O 耗时是实证过的负载敏感漂移源（lessons
  2026-12-06 #181 条：on 态六场景全红、CPU 负载下 fresh 变值、同树翻一个
  开关即逐字节复现）。为无人读的输出付漂移税，是纯粹的负资产。
- 选项 1（限流/缓冲）被否：它优化的是错误目标——真实浏览器没有确定性
  需求，而缓冲会把崩溃/卡死现场最关键的尾巴行关在 buffer 里（卡死永不
  flush），恰恰削弱本页存在的意义；即使 timer 定期 flush，成本又落回
  泵内/事件处理器的真实耗时，漂移税照付。
- 选项 3（捕获端容差）被否：动门禁语义影响所有场景，而砍掉成本后逐字节
  复现即可达，不需要放宽判定。

为什么不是「默认静默」（issue 登记要求——为什么关、何时开）：

- 关停**只发生在视觉捕获宿主显式置标的环境**：浏览器 devtools、web-smoke
  （playwright 真浏览器）、非 visual 的裸 nodeboot/排障探针镜像照旧——
  交互排障时 DiagLog 行与探针行时间序交错有定位价值，那些环境也没有
  确定性要求。主机侧每次视觉捕获启动时打一行
  `[nodeboot] DiagLog console 镜像已关停（#213…）` 宣告，跑捕获的人能
  从日志直接看到本环境镜像在哪。
- 排障 override：`SCENARIO_DIAG_MIRROR=1` 恢复镜像（关停宣告照常打，
  标 override）——要复刻 lessons #181 的「嫌疑人禁用 A/B」（on/off 同树
  对拍）时用它。
- 簿记面不关：`netInFlight`/pendingAssets 的 Map 簿记与 5s 看门狗照常
  运行——它们与交付形态一致属捕获中立（基线在「看门狗在」终态录的，
  砍掉越少的面离基线录制形态越近），且成本是纳秒级内存操作不是 I/O。

验证面（#213 收口标准，2026-12-09 落地实证）：成立的前提「console
镜像成本在安静机上不跨 REAL_IDLE 窗」（lessons 2026-12-08 #181 条
末节预言）按六场景全体复验通过——关停态六场景连跑两轮（12 次）+
镜像保留态（SCENARIO_DIAG_MIRROR=1）六场景一轮（6 次），全部对既有
基线（hook-on 终态所录）跑绿且**逐字节一致**（备份+cmp 字节门，无
重录）；3/6 核负载下 on/off 两腿同逐字节绿（漂移是负载×概率，静默
窗吸收设计内）；机制四象限实证：抑制态 stdout 零 DiagLog 行、恢复态
49 条，关停/保留宣告各按态打印，非 visual 裸 nodeboot 36 条镜像行
照旧。负载判别实验的红分层与负载档结论见 lessons 2026-12-09 #213 条。

## trace 钩子的自写面守护（#303，与 crashLines 同族）

钩子里我们自写的转录行 `Std.string(v)` 会调实例 toString 且异常传播
（eval 实证）——被 trace 的对象 toString 自爆时，无守护的实现会从钩子
逃出异常（trace 调用者收到一个诊断层制造的异常）且该行日志丢失。**守护
只罩自写面，绝不波及原通道**（#303 修法边界，动它即偏离「原输出原样
保留」）：

- 转录落行排在 `orig(v, pos)` **之前**且整体 try-catch：敌意对象在原版
  通道必抛（原通道同样走 Std.string 形 stringify），落行若排在 orig 之后
  就是永远到不了的死代码；
- `Std.string(v)` 失败记占位 `<unstringable>`（issue #303 示例文案，
  裁决登记）+ pos 照常落行——**日志行不许丢**（诊断工具自己在故障对象
  上丢日志 = 诊断失明）；落行的 log 调用另有一层 catch，自写面任何异常
  都不许逃出钩子；
- `orig(v, pos)` 本体不吞不包、原样穿透——不管异常是否来自敌意
  toString。被 trace 值的 toString 会被调两次（转录一次、原通道一次），
  这是双通道固有成本，别为省一次 stringify 去缓存/改写原通道输入。

行为契约钉在 `test/shim/DiagLogTraceTest.hx`（fake-orig 三形态驱动真钩子
+ DiagLogCapture 捕获缝观测落行）。

## assetLibraryFailed 打点的同款收口（#355，#406 补脱敏第三路）

照 #303 守护边界补的第二面：库加载失败打点 `assetLibraryFailed` 里的
`Std.string(err)`（err 来自 openfl/lime 加载链，风险低于任意游戏对象的
trace 面但同形）——try/catch 包住，失败记占位 `<unstringable>`（#303
先例文案）+ 照常落行；落行通道另包一层 catch，自写面任何异常不许逃出
打点入口。err 只读不写、无穿透通道，加载链对 err 自己的 throw 路径
不吞（原始异常语义不动）。

#406 在此链上补脱敏第三路：stringify 成功后的 errText 过 `sanitizeUrl`
（与 trace 转录行 #184、crashLines 首行 #275 同通道——err 曾是唯一
漏网面，#378 判定 PR #376 follow-up）。脱敏只在 stringify 成功后做
纯文本加工，与 `<unstringable>` 占位面正交（占位文案无 `?` 本就逐字
透传，且占位赋值根本不进加工链）：无 `?` 的 err（lime/openfl 加载链
的典型本地路径形态）逐字节零回归，带凭据查询串 URL 形的 err 查询段
非白名单键值打码。行为契约同钉在 `test/shim/DiagLogAssetTest.hx`。

**该入口不设 ioOn 闸**（崩溃漏斗 reportCrash 同款裁决）：库加载失败
WARN 行是真机黑屏现场的关键留痕，不该被 eval 的单测关停闸掉；eval 零
副作用逐项仍成立——log 是 no-op（或被捕获缝换装成纯记录）、
clearPendingOfLibrary 的唯一入表方 assetPending 仍带闸（Map 恒空，空表
迭代零效果）、本函数不碰 Timer。其他打点入口（assetPending/
assetAttach/assetLibraryLoaded/net 族）的闸**不动**：摘它们的闸会把
真实 Map/Timer 副作用带进 eval，且那些行不是「不能丢」级留痕。

接线面诚实声明：真机上敌意 err 会先炸在 SymbolClass onError 闭包里
assetLibraryFailed 之前的**原版 trace 行**（trace 钩子记占位后原样
穿透、guardNative 记 CAT_CRASH 重抛）——那是原版行为与崩溃钩子的
覆盖面，不是打点本体的缺陷；打点本体的契约（留痕不抛）由直调入口的
单测钉死。

行为契约钉在 `test/shim/DiagLogAssetTest.hx`（敌意夹具直调打点入口 +
DiagLogCapture 捕获缝观测落行 + 敌意不毒化后续行 + 正常 err 五形态
逐字节零回归）。

## 崩溃钩子覆盖面（#275 按派发链核实修订）

#274 真机闪退（2026-12-19，升级窗裸取具名子件 null.addEventListener）复盘：
crash 钩子记了 **0 行** CAT_CRASH——事故链挂在 lime Future 回调上，不在
钩子覆盖内，定位全程靠 logcat。#275 把「未捕获异常从哪些链冒出来」逐条
核实（openfl 9.5.2 + lime 8.3.2 源码对读），钩子从 1 个扩成 2 个，挂点
词汇 `loaderinfo`/`native` 写进 crash 行首括号，读日志一眼区分是哪条链。
crash 行读法：首行 `Uncaught exception (<挂点>): <错误串>`（错误串也过
sanitizeUrl，防御纵深），其后帧行 `  at Called from …`（haxe std
CallStack.itemToString 渲染，与 hxcpp 顶层打到 logcat 的 Called-from
同构，两边可对读）。

### 会记·挂点一 loaderinfo：所有 openfl 事件监听回调（全量）

钩子挂点 `Lib.current.loaderInfo.uncaughtErrorEvents`（DiagLog.hookCrashes，
UNCAUGHT_ERROR）。openfl 9.5.2 的派发器**自带逐监听器 catch**：
`EventDispatcher.__dispatchEventIterator` 把每个 `listener.callback(event)`
包进 try-catch（EventDispatcher.hx:437/:449 一带，受
`stage.__uncaughtErrorEvents.__enabled` 门控），接到 `Stage.__handleError`
（Stage.hx:1684），后者把 UNCAUGHT_ERROR 派进
`Lib.current.__loaderInfo.uncaughtErrorEvents`（Stage.hx:1688——与 Stage
自身的 `__uncaughtErrorEvents` 是同一实例，Stage.hx:1152）。因此覆盖的是
**所有 openfl 事件监听回调**——ENTER_FRAME、openfl Timer、URLLoader
COMPLETE/IO_ERROR、鼠标/触摸、模块加载事件全在内，不止旧文本说的
「ENTER_FRAME、openfl Timer 回调」；`openfl.Lib.setTimeout/setInterval`
包装也接同一处理器（Lib.hx:607/:658）。openfl 的 LoaderInfo 有此物理字段
（LoaderInfo.hx:362/:408）——**FarmLite.hx:499「openfl 没有
uncaughtErrorEvents」的注释已过时**，但 FarmLite 是翻译类没改它（它自己的
注册分支 :500-501 现在各目标都真注册，handler 只发 QzoneJSAPI 遥测，与
本钩子各记各的、无冲突）。钩子只记不 preventDefault：`__handleError` 记完
后照原样重抛（cpp 路径 `__cpp__("throw e")`），进程死亡路径一字不变
（#184 契约）；onUncaughtError 处理器整体吞异常，防它自己成为新的未捕获
异常（html5 pageerror 翻倍、web-smoke 误伤）。

### 会记·挂点二 native：我们自注册在 lime 原语/裸 Timer 上的回调（#275 新增）

**lime 派发链全程无 catch**：lime `Event.dispatch` 是 EventMacro 生成的
直调 `listeners[i](...)`（EventMacro.hx:91；文件里的 catch 在宏编译期类型
解析段，不在生成的 dispatch 体里）；`lime.app.Future.onComplete/onError`
直调 `listener(value)`（Future.hx:130/:159）。`Assets.loadLibrary` 返回
的就是 lime Future（Assets.hx:670-673）。异常从这些回调逃出后沿 lime 原生
主循环（NativeApplication.hx:201 `parent.onUpdate.dispatch`）顶到 hxcpp
顶层——hxcpp 没有能从 Haxe 注册的全局未捕获钩子；lime ThreadPool 的
`onUncaughtError`（ThreadPool.hx:190/:510）只包 doWork 作业体、不包
onComplete 监听器。lime/hxcpp 是只读上游（#275 issue 边界），唯一能拦的
位置是**注册回调的那一行**：`DiagLog.guardNative(fn)`——先落 CAT_CRASH
（`(native)` 挂点词汇）再**原样重抛**（不吞：吞了游戏会带伤继续跑，行为
就变了；cpp 重抛保留原栈，logcat 顶帧不漂）。已接线四处（#274 闪退链
同族缝）：

| 接线点 | 回调挂在哪条无 catch 通道上 |
|---|---|
| `SymbolClass.ensureLibraryLoaded` 两闭包 | Assets.loadLibrary 的 lime Future——#274 闪退链本体：onComplete → 销 pending 队列 → attach → afterAttach 重放 → 开窗 |
| `LocalSwfLoader.load` 两闭包 | 同上（模块 swf 加载完成/失败） |
| `As3.setTimeout` | 裸 haxe.Timer.run——不经 openfl Lib.setTimeout 包装（那是被 catch 的通道），旧文本说的盲区即此 |
| `BootRetry` 看门狗 | 裸 haxe.Timer.run 同款 |

**新增回调接线规则（登记型约定）**：凡注册到 lime 原语（Future/Event）
或裸 haxe.Timer 的回调，闭包体一律包 guardNative；新接线点按上表格式补进
本节。openfl 事件通道上的监听**不需要**包（挂点一已全量覆盖，别双记）。

### 记不了的（诚实声明）与 logcat 采集

原生硬崩（SIGSEGV 级）：全链无 C++ signal handler、hxcpp 亦无 Haxe 侧
钩子，Haxe 层无从记录（#275 issue 原话「必须诚实声明不可能」）。真机取
这类现场用 logcat 的 crash buffer：

```sh
adb logcat -b crash -d > farm-crash-buffer.log   # crash buffer：信号栈/tombstone
adb logcat -d > farm-logcat-main.log             # 主 buffer：时序 + hxcpp Called-from
```

### 采集 SOP（先看档、再带档；#275 issue 项三）

会话文件命名 `session-<UTC id>.log`、保留最近 5 个（页首「导出命令」节）：
闪退重启后闪掉的那个会话**不会丢档**——它是目录里的旧会话，崩溃现场在
旧档、复现动作在新档，两个都要；单会话 512K 上限只丢最老行保尾巴（闪掉
前最后几行恰是保住的那头）。采集时先列目录确认档在、看清会话数，再整
目录带出：

```sh
adb shell run-as com.qfarm.openflfarm ls -l files/diag/
adb exec-out run-as com.qfarm.openflfarm sh -c 'cat files/diag/session-*.log' > farm-diag.log
```

先 ls 是 #274→#275 的教训：2026-12-19 23:32 崩溃会话零 CAT_CRASH，先要
分清「档丢了」还是「钩子没记」——本次核实结论是后者：保留策略没丢档，
零记录的根因是事故链在 native 缝里（#275 起该缝已记；接线面由 eval 单测
注入逐挂点验证，android 真机复测归所有者，#275 完成标准二）。

## DiagBuild（会话头里的 sha/build 从哪来）

`src/shim/DiagBuild.hx` 两个宏（`sha()`/`stamp()`）在**编译期**读 `.git/HEAD`
（支持 worktree 的 gitdir: 指针）与当前时间，烧进产物；读不到一律
`unknown`，不碰工程文件。会话头的 backend 基址行按目标取
`AndroidBackend.resolveBase`（android）/`SwfUrlBase.envBaseUrl`（linux cpp）。
单测编译图外的打点改动，`haxelib run openfl build Project.xml html5` 全量
编译才是真正的红绿门。
