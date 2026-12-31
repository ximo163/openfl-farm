# 网络层

命令派发 → 请求 → 返回解析的链路。#7（V3a）翻译时核实。

## 链路

- 发起：业务类 `theApp.run(CommandList.<CMD>, params, ...)` →
  `Utils.buildRequest`（NET_HTTP_METHOD_GET）→ ServiceRequest /
  HttpOperationEx → 回派 `CommandEvent`。
- 解析：各 parser（`src/framework/net/parsers/`）产
  `ServiceResultVO`；`NetHelper.getVOData`（NetHelper.as:77-93）：
  `result as ServiceResultVO`，null 时 `result is Array` 直接回数组，
  否则 null。
- 协议规则权威在 `legacy/deploy/` 的 PHP（mync.php / nc_main.php /
  nc_addon.php 等，入口见 `legacy/manifest.json`）。mod 参数拼装、返回
  字段的测试期望值必须带 PHP 出处。

## 约定（都是踩过坑的）

- **JSON 解析一律走 `com.adobe.serialization.json.JSON.decode` 门面**
  （as3corelib 宽松语义 + 串内控制字符消毒）。直连 `haxe.Json.parse` 在
  html5 上是 V8 严格模式，真后端 80KB 配置里的裸控制字符直接抛异常
  （#7 web-smoke 红了两轮才定位）；`checks/json-facade-only.sh` 在
  verify 里拦直连。
- **eval 目标裸 `cast` 不做运行时检查**：AS3 `x as T` 失配返回 null 的
  语义要译成 `Std.isOfType` 门 + 直取（#7 review-impl round 1 的驳回点，
  NetHelper.hx:75），后面的回退分支必须保持可达。
- 测试 fixture 从 `legacy/snapshot/` 的真实下发抽（裁剪可、改内容不可），
  自编的干净 JSON 查不出脏数据问题。

## 请求超时与对象复用（#463，偏差候选「请求超时改为逐请求有效」）

原版不变量（不可动）：`HttpOperationEx` 的 `m_timeout` 60s、`reload` 重试
一次规则、超时 FAULT 载荷 `{errorType: HTTP_ERR_TIMEOUT, content: ""}`
（HttpOperationEx.as:34/:107-146/:138-139）。偏差落在共享静态计时器的
纪律与对象复用保护，两处都有 `// PORT-NOTE:`。

### 超时纪律（逐请求有效）

- `_timer` 仍是共享静态 Timer（每 1s 滴答）。**每个等待中的请求各自在
  `_timer` 上挂一条 timerFn 监听**（openfl 的 addEventListener 按
  `Reflect.compareMethods` 去重：同实例同方法判同一条，不同实例是两条
  ——eval 实测成立）。
- **`send()` 必须确保 `_timer` 已启动**（`start()` 对运行中的计时器两个
  平台都无操作，反复调无副作用）——原版只在第一个对象构造时启动，任一
  收尾 `_timer.stop()` 后不再启动，游戏里第一个请求完成后所有请求再无
  超时（#463 根因）。
- **收尾（clearAll / httpStatusHandler）只摘本请求的监听，没有人再等回复
  时才 `_timer.stop()`**：`removeEventListener` 后 `hasEventListener(TIMER)
  == false` 才停表。摘在判前，次序与原版相反是判据成立的前提。

### android 上引擎自己没有网络超时

lime 8.3.2 的 `NativeHTTPRequest.hx` 收下了 `timeout`，但没有用它，`CONNECTTIMEOUT` 那行也
注释掉了（:259）。所以 `URLRequest.idleTimeout` 在 android 上不起作用：连接中途断了又没有
报错时，`URLLoader` 会一直等，既不成功也不失败。html5 由浏览器处理，不受影响。

新写直接用 `URLLoader` 的请求，要自己有兜底：走 `NetHelper`（上面的 60 秒），或像
启动看门狗 `shim.BootRetry`（#185）那样在外层计时。

### 对象复用时的注意事项

`HttpConnectionPool` 复用 `HttpOperationEx` 对象，复用链是**同步**的：
`RESULT/FAULT` 派发 → CmdServiceRequest.destroy（:114-122）把对象 free 回池
→ 派发链上的回调（如 FarmLandModel.onGetOutput 的 reGetOutput）可以再发新
请求 → `borrow()` 借回**同一个对象** → `open()` 换掉 `_urlLoader`、
`send()` 重置 `m_isHandled=false`。此刻旧的收尾代码才继续跑——原版先派发
再 `m_isHandled = true` + `clearAll()`，后置收尾会摘掉新加载器的监听、把
新请求的去重门重新关死，新请求永远没有回音。

防护（四个收尾路径同构，handleComplete/timerFn/ioerrorHandler/
httpStatusHandler）：**派发前捕获 `_urlLoader`，派发后比对**——换了就说明
本对象已被新请求借走，跳过 `m_isHandled` 写回与一切收尾。判别信号用
加载器身份而不用状态字段：复用链上 `open()` 必换加载器实例，是最可靠的
判据；`httpStatusHandler` 的收尾连「摘计时监听」也要跳过（复用期间新请求
已把同名监听挂回去，摘掉它等于摘掉新请求的超时）。

### 同类普查（「等回复期间置真、收到回复才清」标记，src/module/ 全量）

前提：超时 FAULT 派发后走 `Application.run` 的 error 监听 → 各模型失败回调。
超时的 `CommandEvent.result` 是 `ServiceResultVO`（m_result="-102"），
`NetHelper.getVOData` 返回非 null 的 `{"errorType": …}`，失败回调的
`getVOData == null` 早退不拦截。

| 标记 | 超时后能否恢复 | 依据 |
|---|---|---|
| FarmLandModel.m_reclaiming | 能 | onReclaimConditionFailed（FarmLandModel.hx:1674）无条件清 |
| FarmLandModel.m_harvestRequesting | 能 | onNetError 的 harvest/scrounge 分支末尾 harvestAll 首行清（:1059） |
| WaterModel._requestPending | 能 | onNetError 首行无条件清（WaterModel.hx:454） |
| ShopModel.m_requestPending | 能 | onTransactionError 末尾 endTransaction；超时 getVOData 非 null 不早退 |
| DecorateModel.m_requesting / m_loading | 能 | onSelectFailed/onDeSelectFailed/onNetError 各路径清 |
| UIToolsModel.m_levelupGiftPending、m_postMsgLoading/m_giftDataLoading/m_freeDataLoading | 能 | onNetError 按 cmdID 复位对应位 |
| WelcomeModel.m_taskUpdating | 能 | onNetError 的 CMD_UPDATE_TASK 分支清 |
| NPCModel.m_dogFoodLoading | 能 | onNetError 无条件清 |
| LevelUpModel._loading | **原版不能——#463 已修** | onGetSeedsInfoFail 原版只记账不复位；已加 `_loading = false`（偏差候选「升级窗种子请求失败后 _loading 复位」，PORT-NOTE 在 LevelUpModel.hx） |
| FriendsModel.m_updateFriendCache | 非门禁 | 缓存记账位、不拦任何点击；下次发送无条件重置，无锁死面 |
| MessageModel.m_costNM / m_costWS | 非门禁 | 两路到帐合并标记、不拦发送；重载页签即重置 |
| MyBagView.m_bLoading | 能 | MyBagModel.onGetMyBagDataFailed 无条件 dispatch EVENT_LOADING false |
| FarmApplication.m_requestUpgradeRed | 能 | onShowUpgradeRedWindow 发送后置位（:475，重入门 :470）；成功/失败回调首行无条件清（onUpgradeRedCondition :759 / onUpgradeRedConditionError :714——超时 FAULT 走后者），processNetException 亦清（:432） |
| FarmApplication.m_backToHost | 能 | switchUser 回主页时置位并即发 reloadGameData（:242-243，切换模式位、非点击门）；失败回调 onReloadGameFailed 在 errorType 分支**之前**清 m_switchUser/m_backToHost（:583/:584——超时 VO getVOData 非 null 即达），onCheckRequestError 的 CMD_RELOAD_GAME_DATA 分支亦清（:449）；成功路径按位应用数据（:635/:640） |
| CardsGameWindow._clickLocked | 能 | 翻牌点击置位（:351，getReward 前）；CardsGameModel.getReward 成败同传一个 onReward（CardsGameModel.hx:88）→ 超时走失败回调照派 CARDSGAME_LOADED（:122）→ 窗口 onReward 各路终点都清（:383/:405） |
| Session.isExpLocked | 能 | 字段在 src/common/Session.hx:165、置清全在 OperationQueue：delayRequestNow 刷新 CLEAR_WEED/CLEAR_BUG 置位（:187/:198）；onOperateResponse 各早退路径含超时 errorType 路径清（:69/:76/:99），动画队列排空亦清（onProcessResponseTimer :243） |
| FarmLiteModel._requesting | 判据不适用 | lite 预载走 CmdHttpRequest/HttpRequest 链——**这条链原版就没有超时机制**（URLLoader 裸挂），回包消失时 onFailed 永不触发、_requesting 永不复位（＝原版形态，#463 范围外，已立 followup） |

### eval/js 上事件载荷经 Dynamic 读是 null

`RequestEvent.data` 是 AS3 get/set 访问器对——普通 Haxe property 在
eval/js 上经 Dynamic（或 Reflect.field）读恒 null（只认物理字段、不触发
getter），AS3 里动态访问会走访问器。修法同 CommonEvent 先例：`@:isVar`
让 data 有物理字段、访问器直操作它（lessons 2026-11 #8 已有同族条目，
这里是它在网络事件上的第二处实例）。生产代码全是类型化访问不受影响，
但不加 @:isVar 时任何经 Dynamic 读事件载荷的代码（含测试）拿到的都是 null。

## cpp 目标的基址改写（#10 android / #64 linux，同族两分支）

原版相对 *.php 靠 Flash 播放器「按 swf 所在 URL 解析」到同站后端；cpp 目标
的网络栈是 lime/curl，没有「源」也没有可包装的 XHR 边界——只能在 URL 进
网络前显式改写，三个落点各司其职：

- **flashvar 注入时改写 config 三件**（`src/shim/FlashVars.hx`）：config_url/
  config_data/config_addon 在 inject 时直接改成绝对地址——xml.php 走
  LoadManager 的裸 URLLoader，不改在这里就没有第二道门。android 基址经
  `AndroidBackend.resolveBase`（flashvar farm_backend 覆盖优先），linux 基址
  经环境变量 `QFARM_BASE_URL`（`SwfUrlBase.BASE_URL_ENV` 常量钉死单点，
  冒烟脚本设置侧同读）。
- **CGI 出口改写**（`src/shim/AndroidHttpRequest.hx`）：mync.php 族运行时拼
  的 URL 在 send() 前改写。类名带 Android 但 `#if linux` 分支同样挂这——
  构造点统一（CmdHttpRequest 不换名），改写分支按目标编译，行为互不影响。
- **改写契约三处同款**（`SwfUrlBase.resolve`/`resolveCpp`、
  `AndroidBackend.rebase`）：只动「相对的 *.php」（无 scheme、不以 / 或 #
  开头、? 之前的路径以 .php 结尾），拼到 `<base>/home/qqfarm/core/`——
  build.sh:40 的部署事实在这三处各有一份拷贝，动一处必须三处同动。
  base 缺位（android 不可能——DEFAULT_BASE 兜底；linux 是 QFARM_BASE_URL
  没设）原样透传，行为不变。

cpp linux 冒烟（`tools/cpp-boot-smoke.sh`，#64）就是这条链的机器验收：
QFARM_BASE_URL 指到 CI 后端，xvfb 起二进制走启动链，断言无 Invalid field
/Uncaught exception/Called from。判定纯逻辑在 `tools/tools/BootSmokeVerdict.hx`
（bash 只剩进程编排，与 CppTyperScan 同款分层）。

## 图片的基址补全（#460，与 CGI 改写同族不同门）

上面三处改写只认「相对的 *.php」——CGI 全部落点。图片（jpg/png/gif）
是另一族：规则单源在 `src/shim/ImgUrlBase.hx`（自 IconCacheRuntime
.resolveForFetch 提出，IconCacheRuntime 改委托，isRelative/joinCore 的私有
拷贝收编）。判式只查「相对」（无 scheme、不以 / 或 # 开头），**无 .php
后缀门**；拼到 `<base>/home/qqfarm/core/`（build.sh:40 同一部署事实）。
`resolveForFetch(url)` 平台分派：html5 原样（浏览器按页面基址，同原版
语义）；android/eval 走 AndroidBackend.resolveBase（flashvar farm_backend
覆盖优先、DEFAULT_BASE 兜底——eval 镜像是单测可观测面）；linux 走
QFARM_BASE_URL；其余目标透传。

图片直拉点的普查与逐处结论（农场侧 `src/module/`、`src/common/`、
`src/com/qzone/`，牧场 `src/mc/` 不在 #460）：

- **已补全**：PostWindow.imgUrl（鱼塘教程图/公告图——取址提成
  resolveImgUrl 薄委托，失败停转圈 + CAT_ASSET 诊断行）；花束图三窗
  FlowerCard/FlowerRenderItem/SendFlowerWindow（pic=flowerPath 拼串，
  后端原文相对 "module/ui/flower"）；ValidateCodeWindow（原版 url 本身
  是裸随机数相对串——quirk 照抄，补基只是与原版解析方向一致，不修复
  验证码取不到图的事实）。
- **不用动**：头像三处（FriendItemRender/PersonInfo/ProfileHead）走
  shim.QQOutlets.loadImage——no-op 出口恒不发送，绝对地址族。MaterialProxy
  的 setDiy（idToDiyUrl 走 nc_data assets 的 `$url` 服务端展开——
  common.php:15-17 算绝对地址；getSecondUrl 兜底查无数字 id 恒空死支）、
  loadBillBoard（board 资产同为 `$url` 展开，且到达面是 swf——swf 不在
  #460）、HarvestAnimationCustom（getHarvrstUrl 同样 `$url` 展开的 swf）。
- **swf 加载不在本单**：ShortcutBar.loadAdvertiseIcon（teBuRes/kfc）、
  FlowerPlayer（花束动效 swf）、Master2._ld（牧场 plan.swf）及各
  LocalSwfLoader 映射点。
- **ExtLoader 不动**（issue 原文）：vipseeds 四图走 IconCache 取回通道，
  本就是这条规则的消费点（ExtLoader.hx:262 → IconCacheRuntime →
  ImgUrlBase）；广告/活动图 Bypass 落回原版路径（原始 URL 直发——
  服务器下发动态图按绝对地址设计，相对形态到达即退化取不到，与原版
  部署包跑本后端的可达性同向）。
- **无消费点不判**：ResourceManager.getImageOrSwf 全仓无调用者。

新模块再遇裸 Loader 拉图：先判 URL 是否可能相对（secondList/flowerPath/
服务器原文相对串是已知族），是相对就经 ImgUrlBase.resolveForFetch——
不要再写第三份补基拷贝。
