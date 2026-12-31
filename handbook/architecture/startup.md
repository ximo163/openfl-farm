# 启动链

从 nmc.php 页面到主程序模块加载的完整链路。V2（issue #3）、V3a（issue #7）
翻译时逐步核实。

## 链路

1. `nmc.php` 页面 → 预加载器 `happyfarm3_v_149.swf`（已翻：FarmLite 的
   `boot` → `startLiteUI`，按 `xml.php` config 的 moduleList 拉 main3 与
   主界面三件：lite_ui_v_0 / main3_v_221 / farmui_full_v_40 / farmui2_v_58 /
   water_ui_v_0）。
2. main3 主程序入口 `module.Main`（#7 替换了原 stub）→ 
   `FarmApplication.startup`。
3. `FarmApplication.startup` 的 500/1400ms setTimeout 自动派发
   MSG_LOAD_WATER / CARDSGAME / FREEGIFT / QUICKSHOOT →
   `Module.onLoadModuleFile` → `RSLManager.requestFile`（nc_main
   moduleList 的 url）→ pool_v_13 / quickshoot_v_0 / cards_v_1 /
   gifts_v_11 四个库。
4. WildShellNc（野兽外壳）：`nc_addon.php:81` 的 beastLoaderUrl；
   `Main.as:188-190` 无条件 `loadWildShell`（不受 `_beast` 门控），
   `FarmApplication.as:766-771` 同——启动窗口必发。

## 约定

- 启动窗口请求的库必须同 commit 进 `libraries.xml` 和
  `assets/legacy-assets.txt`；门禁测试 `test/StartupModuleLibrariesTest.hx`
  拦漏报。
- 远端 swf 的 URL 加载只许在加载器类里换成 `src/shim/LocalSwfLoader.hx`
  （按 URL 尾段映射库名），其余代码保持原 `Loader.load` 调用形态——这是
  CLAUDE.md「API 映射只写在加载器类里」规则的实例（#7 的
  `Main.loadWildShell` / `FarmApplication.loadWildShell` 两处）。
- `FarmStage.getLayerByName` / `FarmApplication.getModuleByName` 按 name 查
  层/模块，调用方（NPCView 等）拿到 null 直接崩——循环变量的
  Dynamic 裸读陷阱和修法见 [lessons/index.md](../lessons/index.md) 的
  for-each 条目（#8 CI 红的根因，改动这两处时别把强类型读退化回去）。
- 资产入库与声明的机制见 [assets.md](assets.md)。

## 模块壳与外部功能 swf（#29 起四壳全真）

`ModuleShop`/`ModuleWarehouse`/`ModuleDecorate`/`ModuleWater`（issue #29
整类翻译，替换 #7 模块壳 stub）：`startup` 里 loadLater/直接 load 的四条
注册线（shop/warehouse 见 FarmApplication.hx:937-945、water :956-957），
壳本体只做三件事——`_reportID` 上报号（160591/160592/160593/160619）、
空 `load` 覆写（**不调 super**，_loaded 不置真）、`unload` 收控制器。
`onModuleLoadSuccess` 经 `Utils.getClass` 反射功能 swf 里的控制器类
（shop_v_7 的 ShopController、warehouse_v_23 的 bag/house 双控制器、
decorate_v_0 的 DecorateController、pool_v_13 的 WaterController）。
**openfl 不执行外部 swf 的 AS3 → getClass 恒 null → 控制器保持 null，
这是移植终态不是待办**（lessons #29 条目；测试用 isNull 把接入点钉死，
功能 swf 翻译批次接入后断言转红即该改期望）。停网复位
（onNetRequestStopped）的 `["model"]["resetLoadingFlags"]()` 鸭式调用照
Reflect 翻（控制器类型期是基类 Controller，没有 model 公共成员）。
ModuleWater 特有：ctor 收听 MSG_ZOOM；控制器未装时 onGameLoop（主循环对
全部注册模块逐帧调、**不看 _loaded**，FarmApplication.onMainLoop）在
LAYER_SCENE_CONTENT 摆 FarmLoading 占位（x=746/y=620，bigmode 1.3×）、
onModuleLoadSuccess 装好后移除——反射失败终态下占位**常驻**（web-smoke
期间可见；原版装好 swf 才移除，属功能 swf 批次接入前的既知视觉偏差，
deviations 候选）；其 `_loading:MovieClip` 与基类 Module
`_loading:Boolean` 同名异型，改名 `m_loading` 拆槽（lessons #21
同名异型条）。

## 引导与切换遮罩（#43 真身）

- `module.GameGuide`（#7 闭包 stub → #43 真身，2026-11-21 真机「引导不弹」
  的正主就是空体）：鱼塘新手引导箭头。**步骤数据是本类私有静态表
  fishGuideStep（GameGuide.as:42-87 硬编码九步坐标/朝向），没有服务端/xml
  下发**；唯一开关 `toggle_water` 由 WaterGrayOpen.onTutorialClosed
  （#37）置位后同处起步，链路经 ShopView/ShopController/BuyFishWindow/
  MyBagController/WaterPool 推进（#35/#36/#37 调用点）。箭头素材 `Arrow`
  是 farmui2_v_58 的导出符号（char#240，20 帧；spec farm-basic.json 本条
  assets 列了牧场 farmui2_v_44 同名符号，那是 Master2 侧宿主，本仓绑农场
  宿主）——shim `src/Arrow.hx` + dceAnchor（assets.md 三登记义务照走）。
  showStep 四道门（toggle/_stop、箭头在、前进向、表长）+ 大小视图 x 偏移
  档（>820/+60、<720/-50，icon 步特加 ±68/-50）+ (-1,-1) 动态锚 + tip 只在
  WATER_FISH_ITEM 步挂载；autoHide 到点 hide 并 `_stop=true` 封死。
- `module.load.UserChangingBar`（#7 闭包 stub → #43 真身）：切用户遮罩条。
  ADDED_TO_STAGE 建三件（60% 白全屏遮罩、居中 DataLoading、中心左偏 50px
  文案条）听 `MSG_USER_SWITCH_FLAG`：error 缺位/空串按 showLoading 驱动
  遮罩+转圈，非空亮错误文案；`event:` 链接点击重派发 `__reload__` 载荷
  再切一次。FarmStage.initTopLayer 建进 LAYER_TOPMOST。

## 启动失败与重试（shim，#185）

原版对启动失败只有一种处理：预加载器 `_text` 写一行错误文案，重试＝用户
在浏览器刷新页面。手机上没有刷新动作、挂住的请求（lime/curl）也没有浏览器
兜底超时，后端无响应时启动链黑屏（2026-12-04 所有者真机实测）。所有者裁决
app 提示「网络异常」并让用户重试——这是原版没有的东西，全部落在 shim：

- `src/shim/BootRetryModel.hx`：纯状态机（触发判定 + 看门狗 + 重试闸），
  单测 `test/shim/BootRetryModelTest.hx` 表驱动钉死。两只钟的纪律：
  timerMs（运行毫秒，As3.getTimer）与 wallMs（epoch 毫秒，snowslide cookie
  同钟，**必须 Float**，Int32 装不下现今 epoch——窄化后 10s 窗永不成立、
  count>=7 即永久锁死）。
- `src/shim/BootRetry.hx`：显示层（半透黑罩 + 「网络异常，请检查网络后
  重试」+ 重试按钮盖 FarmLite 最上层，下层原版错误文案留作诊断）+ 看门狗
  计时（haxe.Timer 500ms 周期喂 tick——整个启动链本就架在 haxe.Timer 上，
  同崩同躺）+ 重试点击接线。
- FarmLite 挂点（各一行，标 PORT-NOTE）：构造器 install；boot() 两道早退
  闸（openByFlashVar/snowSlide）**之后** notifyBootStart（早退是原版正常
  形态，不配重试）；六个错误分支（-1/-2/ecode/-3/-5/-6）notifyBootError
  ——原版文案与 setSnowslide 照写不改；startMain 的 startGame 调用之后
  notifySceneReady。

要点与裁决：

- **触发两类**：(a) 六错误分支即亮；(b) 看门狗——boot 起跑 25 秒（T 的登记
  处，issue 建议 20~30s 取中值，变更须带真机证据）没到 startMain 的
  startGame 视为卡住。场景装配完成即终点态：之后一切事件不再影响输出
  （进农场后的网络失败原版有自己的弹窗，不在此列）。
- **重试＝进程内从 boot 起点重来**（不重启 Activity：lime 没有重启原语，
  html5 也没有对应物）。清半截状态 = `FarmLite.bootRetryRelaunch`（代际号
  自增 + 清两道超时遥测计时器 + 拆半截 liteUI/liteModel + 复位双条件门 +
  补建 _text + 重走 boot()）+ **代际闸** `guardBootCallback`。
- **代际闸是正确性硬需求**：lime/curl 的在飞请求没有取消 API、
  CommandManager 单例也没有收回命令的出口，「清理挂着的请求」的进程内
  等价物就是丢弃旧 boot 的迟到回调——原版刷新靠销毁整个播放器实例，同源
  语义。不丢的话：旧 boot CGI 迟到成功会让 checkStart 再进 startLiteUI
  一支（removeChild(null) 崩/双 liteUI），迟到失败会在新 boot 健康推进时
  误亮提示层。原版无重试、单 boot 生命周期内 epoch 恒等，闸对原版行为
  零改变。
- **防雪闸照常约束重试**（issue 硬要求）：重试按钮＝原版的刷新页面，点击
  先过 snowSlide 谓词（逐字照抄 legacy FarmLite.as:316-329，含两个原版
  坑——复位 cookie 键名 counter≠count、复位后 ++undefined=NaN 毒化——
  照抄不修）；命中不重走、层改显原版 :344 拦截文案。放行后 boot() 内的
  原版 snowSlide() 闸还会再跑一遍（双保险，与原版刷新同源）。
- deviation 候选（所有者已裁决允许，Claude 代登）：「启动失败/卡住时显示
  网络异常+重试层」——原版无此 UI；(b) 看门狗判定也是原版没有的（原版
  7 秒 _timeoutStep1 只记遥测不提示）。
- nodeboot 场景夹具（boot-fail.json）不做，理由在 BootRetryModelTest.hx
  类头：夹具是静态分档应答，无 5xx/不应答/中途恢复语义，失败启动也不置
  就绪标记；且交互唯一通道是 __openflFarmDrive（就绪后才挂），失败启动
  够不到显示对象连合成点击都做不到。本地已验证的探针面（implement 轮
  实测）：ecode fixture 走通 armed → trigger error → layer shown 全链
  （DiagLog 行序），正常启动 armed → disarmed scene ready、层从不出现；
  重试点击后的 relaunch 链是机械面（编译/scans 证 + 真机验收兜底）。
  真机验收链路归所有者（断开后端启动 → 提示层 → 恢复后端点重试 → 进农场）。
- 排障口：DiagLog 的 lifecycle 行——bootRetry armed / trigger error
  <code> / layer shown / blocked by snowslide / relaunch / drop stale
  callback / disarmed scene ready，真机黑屏复盘先读这几行。

## 启动进度画面（shim，#474）

原版两段 CmdLoadFile 之间什么都不画（预加载器只有一行 _text 静态文案），
真机正常启动 ~2.3s 白屏、后端慢时更久。所有者裁决加进度条 + 正在加载的
内容——原版进入前也有进度条（module/loading2_v_3.swf，网页外壳播放），
加上它符合原版体验，样式按 issue 不照搬原版。deviation 候选（登记型）：
「启动时显示进度画面」——原版无此 UI，由人登记。

- `src/shim/BootProgressModel.hx`：纯状态机（进度计数 + 文案行 + 移除时机
  + 铺盖几何），单测 `test/shim/BootProgressModelTest.hx` 钉死。一只钟
  （As3.getTimer 运行毫秒，调用方喂），无墙钟需求。
- `src/shim/BootProgress.hx`：android-only 显示层（`#if android`——html5/
  eval 全部空操作，CI web-smoke 与画面比对零干预）。底图 `boot/bg.jpg`
  （Project.xml android section 声明 `assets/boot`，Assets 取数；缺位落
  纯色 0xE8F5D0）按 `bgCoverRect` 等比铺盖居中裁边。进度条 420×14 距底
  56 逻辑像素（android 舞台宽恒 1024）、填充 0x3DAA2B 描边 0x1E6B14，
  上方 16 号居中文案，垫半透明深色底板。ENTER_FRAME 帧驱动：移除时机
  统一在帧边界收口、文案/填充按帧刷新、第一帧真正渲染之后的下一个
  ENTER_FRAME 用 JNI 调 `com/qfarm/openflfarm/MainActivity` 静态
  `hideBootCover()V` 撤原生启动图（只调一次、出错吞掉；不调它 15s 后也
  会自撤但会挡住进度条）。

项目表与权重（// issue #474，合计 100；文案取已起跑未完成里权重最大者，
同权取声明序先者）：玩家数据 25「正在读取你的农场」（mync CGI 专用通道）、
主配置 10「正在读取游戏配置」、作物资料 10「正在读取作物资料」、
lite_ui 5「正在加载开场界面」（以上阶段一）；addon 配置 5「正在读取活动
配置」、water_ui 5「正在加载鱼塘素材」、farmui_full/farmui2 各 10「正在
加载农场界面」、main3 10「正在加载游戏程序」（以上阶段二）；启动主程序
10「正在布置农场」（表末原子项/fallback 文案）。某项等了 3 秒以上文案加
「（已等 N 秒）」——能看出是服务器慢还是素材慢。

挂点（FarmLite/BackgroundScreen 内各一行 PORT-NOTE，BootRetry 同款）：
构造器 install；boot() 两道早退闸之后 notifyBootStart；onIndexPageSuccess
成功路径 notifyPlayerDataComplete；startLiteUI 的 addChild(_liteUI) 之后
notifyStage2Start；startMain 的 startGame 之后 notifyMainStarted（合并
onMainProgramStarted + onSceneReady 两件同址钩子为一行）；
BackgroundScreen.replaceDecorate 的 DECOR_INDEX_BG 分支
notifyBackgroundPlaced、onLoadFailed notifyBackgroundFailed（不挑哪个
装饰失败的理由：五装饰串行加载且背景打头，非背景失败必发生在背景已就位
之后，不影响移除时序）。逐文件完成不在翻译代码加钩子行：走原版机制——
boot()/startLiteUI() 的 run 参数表传 `"dispatcher"` 键（CmdLoadFile
存 params.dispatcher 并转发每个 LoaderEvent，CmdLoadFile.as:74-76/:29-31），
dispatcher 由 shim 创建时捕获 boot 代际随事件走，重试后旧 boot 的迟到
COMPLETE 被模型的代际判忽略（issue 硬要求「上一次启动的迟到回调不能
推进进度」；直挂 handleEvents 拿不到代际，非 String 值不被当文件加载、
非 android 返回 null，零行为改变）。

移除时机（去掉白屏的关键）：`notifySceneReady` 太早——模拟器录像里那一刻
之后先是地块浮在白底上、约 1 秒背景才出来（背景由 RSLLoader 另外加载，
onLoaded → replaceDecorate 才放进 `_bgD`）。所以双条件：sceneReady 已到
**并且**背景已放置（或背景失败兜底），再等到下一帧边界才移除，绝不同帧；
sceneReady 后满 5 秒背景仍无音讯也移除。移除是终态：之后换背景/预览装饰/
去好友家/重新载入都不再出现进度画面（模型 REMOVED 一切事件 no-op，离树
拆监听）。

层级关系（与 BootRetry）：进度画面在 FarmLite 一切其他子件之上——
startLiteUI/startMain 的 addChild 会盖住它露出白底，所以每个 notify 收
syncLayer() 同帧内把它顶回最上；但 BootRetry 的提示层（网络异常/看门狗）
恒在进度画面之上且可点（syncLayer 顶层后把可见的提示层再压回最上，
BootRetry.promptLayer() 出口），进度画面不拦截点击（mouseEnabled/
mouseChildren 双关），「重试」在任何 z 序下都可点。点重试后进度归零
重走（模型 onBootStart 复位），旧代际迟到通知丢弃。

排障口：DiagLog 的 lifecycle 行——bootProgress boot start / stage2 start /
main started scene ready / layer shown / layer hidden。真机验收链路归
所有者（白屏 0 帧、「地块浮在白底上」帧 0、进度从第一帧可见、后端关掉
时能看到在等哪一项、25s 后重试可达）。

## 关掉系统的焦点高亮（platform/android/MainActivity.java）

`onCreate` 里对画布调用 `setDefaultFocusHighlightEnabled(false)`（Android 8 起才有）。

- **不关会怎样**：收到实体键盘的按键后（`adb shell input` 发的按键也算），系统给有焦点的
  画布画一圈黄绿色细线，同时画面底部 63 像素（和导航栏同高）变黑，盖住工具栏下半截，
  点别处、切到桌面再回来都不恢复。点屏幕键盘打字不会触发。
- **依据**（Android 14 模拟器，2026-12-31）：不关时，实体按键打字后每次都有黑边
  （run 52988798923、52993513162）；只加这一行，同样的步骤不再出现（run 52998188624）。
  为什么高亮会让底部变黑，没有查明。
- **不是全屏丢了**：全程窗口尺寸不变，系统报告导航栏一直隐藏。#461 当时按「退出了全屏」
  去修，没有效果。
- 对照测试时注意：同一台模拟器有时左边留 128 像素（避开摄像头孔），有时占满全屏，
  要比就比同一种。

## 界面销毁时进程一起结束（platform/android/MainActivity.java）

游戏闪退、或手机把界面回收后，Android 会把进程留着备用。再点图标，会在同一个进程里
第二次运行游戏的 main，引擎不支持，画面一直黑着，只能强行停止。所以 `onDestroy` 里
直接结束进程，下次点图标就是全新启动。切到桌面不会销毁界面，不受影响。
（模拟器 run 52602488808：连续三次闪退后重开都换了新进程、农场正常出来；切到桌面再回来仍是原进程。）

## 本地无浏览器验证启动链（nodeboot）

`node tools/nodeboot/nodeboot.mjs [--timeout 45] [--settle 3]`：node 里垫
DOM/Canvas/XHR 拉起 `export/html5/bin`，`render_xml.php` 仿 xml.php、
`fixtures/mync-user-run.json` 仿 mync 用户数据，等 `__openflFarmReady`
（**与 CI `harness/smoke.mjs` 同一就绪标记**）。就绪后**不立即退**，再跑
`--settle` 秒（模拟 CI 的 500ms 渲染等待 + 尾部异步回调）才收尾。退出码 1
的三种来源：就绪超时、未捕获异常、**缺失资源**——服务器 404、Image src
文件不存在、**XHR 出网请求**都计数（CI web-smoke 挂在 console.error，
本地与之对齐；就绪前 404 走的是库加载 onError 分支，就绪标记照样置位，
不看缺失资源就会漏报，#8 两轮 CI 即如此）。CI web-smoke 红了先在本地跑
它看完整 trace，别盲猜。干净基线：8 次 `[CmdLoadFile]`、无
`SymbolClass:` 留痕、无报错、零 `[nodeboot] 404/image 404`、**零
`[nodeboot] 出网请求`**——出网＝http/https 且主机非本进程的 XHR：资产已
全部本地化，离开本进程的请求在任何部署外环境都注定失败（#9 前两轮
同点红的 `ERR_NETWORK_CHANGED` 即头像 headPic 指向快照 UC_API 的局域网
地址，浏览器挂死被杀）；nodeboot 不真发（真发会随环境漂移），计缺失
并打调用栈后走 error 事件。**fixture 必须携带真实下发值**才能看见 CI
所见的请求——`fixtures/mync-user-run.json` 的 headPic 就是
user_run.php:276 的原值，别清成空串把检测弄瞎（#9 nodeboot 曾因 fixture
值失真连绿两轮）。字体 WARNING（Arial/微软雅黑）是 openfl
嵌字缺失、只影响动态文本度量，就绪标记不受影响。
`/N?数字` 形态的 404 **是未声明库**：`Assets.loadLibrary("<id>")` 对不在
libraries.xml 里的 id 落到 AssetManifest 兜底加载 `/<id>?<random>`（id 即
LocalSwfLoader 按 URL 尾段映射出的库名）——见到它先按 #8 的数据链
（decorative → idToDiyUrl2 → module/ui/farm/diy/N.swf）找出该 id 的 URL
和出处，入库修掉，不是可以忽略的统计信标（attempt 2 曾误判为 QQ 统计
信标而漏掉，attempt 3 用 XHR 栈实锤是 AssetManifest.loadFromFile）。
