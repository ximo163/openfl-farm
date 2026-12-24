# openfl-farm 手册（给 agent 的工作知识库）

这个目录是移植工作的系统手册：每个子系统一页，写它的职责、关键类、legacy
里的出处和不能破坏的约定。**动手前先读下面路由表指到的页面**，用页面了解
系统怎么拼起来，源码只看页面指到的文件——不要靠翻反编译代码去猜结构。
页面和代码不一致时以代码为准，并在同一个改动里把页面改对。

## 路由表

| 你要动的东西 | 先读 | 主要 legacy 出处 |
|---|---|---|
| 启动链（预加载器 → config → main3 → 模块加载与四个外部 swf 模块壳） | [architecture/startup.md](architecture/startup.md) | `decompiled main3 module/Main.as`、`FarmApplication.as` |
| 网络请求与返回解析 | [architecture/net.md](architecture/net.md) | `decompiled main3 framework/net/`、`legacy/deploy` 的 PHP |
| 会话与全局数据（Session、Model、FarmLandModel、实体 Player/PoolFish） | [architecture/data.md](architecture/data.md) | `decompiled main3 common/Session.as`、`module/mainScene/farmLand/`、`entities/Player.as`、`entities/PoolFish.as` |
| 农田场景渲染（farmLand 视图/控件、背景装饰槽、NPC、qui 窗口链） | [architecture/farmscene.md](architecture/farmscene.md) | `decompiled main3 module/mainScene/` |
| 工具区与通用视图（uitools 模块、qui 控件子集、飘字/光标） | [architecture/uitools.md](architecture/uitools.md) | `decompiled main3 module/uitools/`、`com/qzone/qui/`、`common/view/` |
| 升级弹窗（module/levelup、Update.* 面板符号、levelUpUI 库） | [architecture/levelup.md](architecture/levelup.md) | `decompiled main3 module/levelup/` |
| 站内信/留言/日志/公告（main3 module/messages + Master2 mc/view/main/window/profile 两族） | [architecture/messages.md](architecture/messages.md) | `decompiled main3 module/messages/`、`decompiled Master2 mc/view/main/` |
| 好友列表栏（module.friend：列表/状态角标/召回/过滤/跳转好友农场） | [architecture/friends.md](architecture/friends.md) | `decompiled main3 module/friend/` |
| 新手任务/欢迎引导（module.task：11 任务表、taskComp 三门、help 引导、task_v_2 符号垫片） | [architecture/tasks.md](architecture/tasks.md) | `decompiled main3 module/task/`、`nc_data.php` secondList |
| 商店（shop_v_7 功能 swf：module.shop 主窗/六买入窗/ShopModel 购买协议、ModuleShop 反射接入） | [architecture/shop.md](architecture/shop.md) | `decompiled shop_v_7 scripts/module/shop/`、`spec/modules/farm-shop-ui.json` |
| 仓库/背包（warehouse_v_23 功能 swf：module.warehouse 六页签主窗/三卖出窗/花束赠送、ModuleWarehouse 反射接入） | [architecture/warehouse.md](architecture/warehouse.md) | `decompiled warehouse_v_23 scripts/module/warehouse/`、`spec/modules/inventory-ui.json` |
| 鱼塘（pool_v_13 功能 swf：module.water 捞/放/喂/偷/卖鱼 + common.cache 对象池、ModuleWater 反射接入、water_v_5 池素材） | [architecture/water.md](architecture/water.md) | `decompiled pool_v_13 scripts/module/water/`、`scripts/common/cache/`、`spec/modules/water-ui.json` |
| 装饰/DIY（decorate_v_0 功能 swf：module.decorate 装饰/告示牌两页签主窗与条目瓦件、ModuleDecorate 反射接入） | [architecture/decorate.md](architecture/decorate.md) | `decompiled decorate_v_0 scripts/module/decorate/`、`spec/modules/farm-decorate-ui.json` |
| 签到翻牌（cards_v_1 功能 swf：module.cardsgame 九宫格翻牌/实物卡兑换码窗——休眠交付未接线、cardgames 两素材库撞名分流 CardsGameLibs、嵌套时间轴构造器直挂帧脚本） | [architecture/cardsgame.md](architecture/cardsgame.md) | `decompiled cards_v_1 scripts/module/cardsgame/`、`spec/modules/cards-game-ui.json`、`decompiled CardsGameWindow_v_0/CardsGameWindowActivity_v_0 scripts/` |
| 快速拍照与健康模式（quickshoot_v_0 功能 swf：module.quickshoot 截屏合成/JPEG 直连上传 + module.health 健康模式开关窗——一 swf 两功能、模块桩反射拉两控制器、休眠交付未接线、qui 本地副本 ComboBox/List 族） | [architecture/quickshoot.md](architecture/quickshoot.md) | `decompiled quickshoot_v_0 scripts/module/{quickshoot,health}/`、`scripts/com/qzone/qui/controls/{ComboBox,List}.as`、`scripts/com/adobe/images/`、`spec/modules/quickshoot-ui.json` |
| 野外动物壳（WildShellNc_v_5 功能 swf：wild.com.Shell 16 类——放养动物入口排布/血条武器/驱赶提示/nick 协议/wildmodule 时间窗加载；@:native 大写包段钉名、CmdAPI 宿主快照桥、framework BeastAPI implements IBeastAPI 空体契约、与牧场 WildShell_v_33 同名占名裁决） | [architecture/wildshell.md](architecture/wildshell.md) | `decompiled WildShellNc_v_5/scripts/wild/com/`、`spec/modules/wild-shell-ui.json`、`decompiled main3 framework/api/beast/BeastAPI.as` |
| 补间引擎（GreenSock TweenLite：插值 + ENTER_FRAME 帧驱动、delayedCall；core 三类） | [architecture/greensock.md](architecture/greensock.md) | `decompiled main3 com/greensock/`（Master2 副本逐字同文） |
| 牧场私有底座库（LipiUI 组件库、adobe/snowkit/cbmland 第三方库、mx Flex 资产类、qzone 工具函数、mc.events 事件） | [architecture/pasture-libs.md](architecture/pasture-libs.md) | `decompiled Master2 com/minutes/`、`com/adobe/`、`cn/snowkit/`、`com/cbmland/`、`mx/`、`com/qzone/utils/`、`mc/events/`、`comm/S9bmp.as`、`common/Utils.as` |
| 牧场光标（mc/view/main/cursor：Cursor 静态调度、CursorLayer 跟随层、CursorClassLib 注册表、9 工具光标 + CursorTool 参数光标） | [architecture/pasture-cursor.md](architecture/pasture-cursor.md) | `decompiled Master2 mc/view/main/cursor/` |
| 牧场网络与数据层（mc.fBridge 网栈、mc.model 单例群、GetCropID id↔URL 中枢、通用窗件、WControl/WindowClassLib 窗口框架、遮罩/飘字/提示/验证码窗、API/代理/视图） | [architecture/pasture-netdata.md](architecture/pasture-netdata.md) | `decompiled Master2 mc/FBridge/`、`mc/model/`、`mc/view/farm/GetCropID.as`、`mc/view/common/`、`mc/view/main/WindowControl/`、`mc/view/`、`mc/api/` |
| 牧场命令分派层（mc.control 命令族：MainCommand/FarmCommand/TinItem/Tool/DiyItem/DonateAnimal/ModuleManager/TaskCommand——CGI 应答分派、animalData serial/下标双键控、浮窗三件套） | [architecture/pasture-commands.md](architecture/pasture-commands.md) | `decompiled Master2 mc/control/`、`deploy source/mync.php`、`cgi_feed_food.php` |
| 牧场商店窗族（mc/view/main/window/shop：主窗四页签 + 种子/罐头/装饰/道具四买入窗与条目瓦件、验价三段式接头、叫声素材链） | [architecture/pasture-shop.md](architecture/pasture-shop.md) | `decompiled Master2 mc/view/main/window/shop/`、`spec/modules/pasture.json` 商店条目 |
| 牧场仓库/装饰/升级/任务窗族（window/warehouse 三页签主窗+五卖出窗+条目瓦件、window/diy 装饰/看守员两页签、levelup 升级弹窗族、task 任务基窗——LipiContainer super.addChild 地雷、eval 访问器 Reflect 恒 null 等 write-tests 缺陷族判定） | [architecture/pasture-warehouse.md](architecture/pasture-warehouse.md) | `decompiled Master2 mc/view/main/window/{warehouse,diy}/`、`mc/view/main/levelup/`、`mc/view/main/task/` |
| 牧场动物与地块（mc/view/farm/animals 动物族 6 类：Animal 游走状态机/AnimalManager 心跳/Hunter 看守员/提示与蚊子件；mc/view/farm/land 地块族：Pasturelands 地块总装/ProductContainer/GrassCutter/提示三件套/浮动钟条——eval Dynamic 存取器抹平、Loader.load loaderInfo 闸、toFixed digits==0 修复） | [architecture/pasture-animals-land.md](architecture/pasture-animals-land.md) | `decompiled Master2 mc/view/farm/animals/`、`mc/view/farm/land/` |
| 牧场场景装配与工具/背包条（mc/view/farm 场景族 10 类：DiyScene 总装/WhistleManager 哨音/InsectScene 蚊子/BBScene 便便/RollCollection 滚动/双升级窗/ToolBar/AniScene/MPScene；packBar 4 类背包条；window/tool 哨音窗族、toolsPack 道具包、toolBar/Tool_* 13 小件——Float 遮蔽全限定、EventRecorder 常量入 stub、scan_dyn_writes 文件名碰撞误报、滤镜数组 cpp 崩） | [architecture/pasture-scene.md](architecture/pasture-scene.md) | `decompiled Master2 mc/view/farm/`、`mc/view/farm/packBar/`、`mc/view/main/window/tool/` |
| 科研所族（mc/view/farm/research：ResearchModel 单例数据中枢/ResearchWin 1370 行主窗/ResearchController 赎回三段/买入窗与零散件——ClipProps 侧表强制通道、setTimeDown 递减语义、verifyQBRequest 槽位映射） | [architecture/pasture-research.md](architecture/pasture-research.md) | `decompiled Master2 mc/view/farm/Research/` |
| 牧场入口与主界面（module.Master2/Pasture 启动链与场景容器、mc/view/main 顶栏 head 9 类/好友栏 friend 3 类/左下信息区 leftInfo 5 类/TaskLayer 任务层/WindowLayer 窗口层动画双队列、NewIconTip 三件、HelpWindow 外链帮助窗、Debug/McAPI/VersionUtil 入口三件、qui ScrollBar 真身——11 层入树序契约、切割反射链六条、按名属性 Reflect.getProperty 通道） | [architecture/pasture-mainframe.md](architecture/pasture-mainframe.md) | `decompiled Master2 module/Master2.as`、`module/Pasture.as`、`mc/view/main/`（head/friend/leftInfo/task/WindowLayer/TaskLayer）、`mc/view/NewIconTip/`、`mc/view/main/OutSwf/HelpWindow.as`、根 `Debug/McAPI/VersionUtil` |
| 资产声明与本地化加载（含 scale9 皮肤符号的九宫格补偿 Scale9Skin、舞台倍率/视口 PlayerBox；#249 牧场五族对账入库——生成器 gen_pasture_frame_registry.py；#301 看门狗矢量双族 FDog/Dog 按配置链推导入库——生成器 gen_dog_shims.py；#305 mc/wild 反射符号普查 176 件 shim 收口——生成器 gen_pasture_symbol_shims.py、mcSym 撞名包、DceAnchorPasture 分块锚、moduleList 先到先得绑定裁决） | [architecture/assets.md](architecture/assets.md) | `assets/legacy-assets.txt`、根目录 `libraries.xml`、`src/shim/LocalSwfLoader.hx`、`src/shim/Scale9Skin.hx`、`src/shim/PlayerBox.hx` |
| 场景运行器与请求对拍（tools/scenario.mjs、场景/基线 JSON、nodeboot 应答分档） | [architecture/scenario-runner.md](architecture/scenario-runner.md) | 判定期望值的出处见 `test/ScenarioRunnerContractTest.hx` 断言消息 |
| 时间轴行为对拍门禁（T3：swf 结构期望序列 vs 探针实跑序列、tools/TimelineGate.mjs、盲区降级） | [architecture/timeline-gate.md](architecture/timeline-gate.md) | 步进语义 `tools/StepAnimate.hx`；scriptFrames 镜像规则 `haxelib swf` FrameScriptParser/AnimateLibraryExporter |
| 资产渲染对拍门禁（T2：逐资产截图哈希对拍、tools/RenderGate.mjs、node 软画布通道、自回归基线与换源口；CI 接线 wrapper tools/ci-gates.sh、红≠一律修的裁决流与豁免登记表——两闸共用的裁决面归本页，#94） | [architecture/render-gate.md](architecture/render-gate.md) | 拍点/基线契约 `tools/tools/*.hx` + `test/tools/*Test.hx`；通道钩子 `tools/SoftCanvas.hx`/`DecodingImage.hx`；判定/豁免 `tools/tools/CiGatesVerdict.hx`/`GateExemptions.hx` |
| 场景视觉对拍门禁（T1：整场景操作驱动截图/连拍/能量曲线，tools/scenario.mjs 视觉节、ScenarioVisual 虚拟钟与确定性引导协议——动协议前必读其证据链） | [architecture/scenario-visual-gate.md](architecture/scenario-visual-gate.md) | 通道复用 #57 软画布；协议常量两侧同构进 `tools/scenarios/*.record.json` 视觉环境指纹（DRAIN_* 除外，见协议节） |
| test 树卫生机器门（test/ 禁 throw-stub 与跨树重复模块路径：#56 stub 归树规则的差集报警，tools/scan_test_stubs.py / scan_module_paths.py——判式单源在 tools/tools/） | [architecture/test-tree-gates.md](architecture/test-tree-gates.md) | 判式契约 `test/tools/TestStubScanTest.hx` / `ModulePathScanTest.hx`（原版没有的工具，出处 issue #70） |
| junit XML 测试报告器（haxe test.hxml 跑完落 test-report.xml：JunitXml 序列化纯逻辑 + JunitReporter runner 接线，install 必须排在 Report.create 前的时序契约；yaml 侧 suite junit: 接线归所有者手工 PR） | [architecture/junit-reporter.md](architecture/junit-reporter.md) | 判式契约 `test/tools/JunitXmlTest.hx` / `JunitReporterWiringTest.hx`（原版没有的工具，出处 issue #356） |
| 类型感知机器门（typed AST 扫 Dynamic/Reflect 访问 openfl 存取器：hxcpp 闪退族 #177/#178 收口，tools/scan_dyn_access.sh 差集报红 + 注入自检——判式单源在 tools/tools/DynAccessVerdict.hx，宏扫描器 DynAccessMacro.hx；CI 接线 wrapper tools/ci-gates.sh [3/5] 步 + 命中分流「显示对象修/数据载荷登记」与 #262 十九笔批次账） | [architecture/dyn-access-gate.md](architecture/dyn-access-gate.md) | 判式契约 `test/tools/DynAccessVerdictTest.hx`（原版没有的工具，出处 issue #182/#262） |
| 编译尺度机器门（单函数行数/数组字面量项数超阈值报红：hxcpp 编译器资源崩族 #215/#249 收口，python3 tools/scan_compile_scale.py 阈值判定 + 注入自检——尺度锚点绿 1262 行/1135 项 vs 红 8164 行/1622 项；CI 接线 wrapper tools/ci-gates.sh [4/5] 步 + 命中唯一分流「分块/拆分」） | [architecture/compile-scale-gate.md](architecture/compile-scale-gate.md) | 无 legacy 对应物（原版没有的工具，出处 issue #269；阈值锚点出处 android run 50293582526/48199072919） |
| 帧脚本清查与补偿（资产 swf 的 addFrameScript/frameN 在 openfl 侧复原：FrameScriptCompensation 登记表 + SymbolClass/LocalSwfLoader 接线、FrameScriptAudit 清查器；#249 牧场族 1622 行登记先行，生成件 PastureFrameScriptRegistry.hx + 生成器 gen_pasture_frame_registry.py） | [architecture/frame-scripts.md](architecture/frame-scripts.md) | `decompiled farmui_full farmui2 lite_ui Fertilizer water_ui` 的 `<类>.as`（swf 未反编译时 ABC 清查 op 流）；机制出处 `haxelib swf` AnimateLibraryExporter/AnimateTimeline |
| cpp 目标基址改写与启动冒烟（QFARM_BASE_URL、tools/cpp-boot-smoke.sh、三断言判定 BootSmokeVerdict） | [architecture/net.md](architecture/net.md)（cpp 目标的基址改写节） | `src/shim/SwfUrlBase.hx`、`src/shim/FlashVars.hx`、`src/shim/AndroidHttpRequest.hx` |
| 农场刷新悬浮按钮（port 层有意偏差，原版无此 UI：shim.RefreshButton 两条 dispatch 分支/m_backToHost 陷阱/UserChangingBar 死链不许修/位置锚定 + refresh 场景对拍） | [architecture/refresh-button.md](architecture/refresh-button.md) | 无 legacy 对应物（#120 产品决定）；重载链出处 `decompiled main3 module/FarmApplication.as`、`module/load/UserChangingBar.as` |
| 触屏输入适配层（android 悬停语义补全：长按 500ms 出 Tip、抬起补发 out 不残留、长按吞灭配对点击、工具光标常态隐 + CLICK 动作瞬显 + 工具栏按钮高亮——农场 #291、牧场 #292（牧场按帧迹分流终止：素材无 stop() 帧脚本，多帧循环/单帧恒 1——TouchPastureFeedbackModel）；#321 修两接线缺陷（合成 ROLL_OUT 不派场景层、CROPSEED/TOOL 固定窗 600ms）+ 背包选中格高亮 + SimpleButton 态写入；#324 商店/仓库列表内容拖动滚动——TouchListScrollModel 判定核 + scrollPosition 钳写（窄化回读的网格不动点/起始位×1 次折叠）+ 吞灭闸并联；TouchInputRuntime 实例接线（接线级测试可构造）+ TouchGestureModel/TouchCursorFeedbackModel/TouchPastureFeedbackModel 判定核，openfl roll 派发不穿捕获的坑） | [architecture/touch-input.md](architecture/touch-input.md) | 无 legacy 对应物（平台胶水，#231/#291/#292/#321/#324）；行为规格 `spec/interaction-map.json` hover-tip/hover-detect/hover-cursor |
| 位图缓存高清化（真机发糊根修：渲染器 __pixelRatio 按舞台倍率 k 介入 + 滤镜像素参数 ×k 扫描重写——弹窗阴影/背景/图标/描边文字全部受益；cacheAsBitmapMatrix 分支否决链、裁剪区 flag 每帧重申、recentSigs 叠乘防线、k=1 运行时门零干预；CacheHiRes 纯逻辑 + CacheHiResRuntime 接线 + CacheHiResProbe 等比放大实证） | [architecture/cache-hires.md](architecture/cache-hires.md) | 无 legacy 对应物（平台胶水，#328）；机制出处 openfl 9.5.2 `DisplayObjectRenderer.hx`/`Stage.hx`/`DisplayObject.hx` |
| swf-inventory 手写增补保留与接线（再生成时同 path 条目的 code/triage 等手写键逐字存活：SwfInventoryMerge 纯逻辑、机器键闭集、位置扫描器逐字搬运；#95 接线 runner MergeRun + 对账判式 Reconcile——人管 scripts/checks/.github 接线落地前的活体锚点语义） | [architecture/swf-inventory-merge.md](architecture/swf-inventory-merge.md) | 判式契约 `test/tools/SwfInventoryMergeTest.hx`/`SwfInventoryReconcileTest.hx`/`SwfInventoryMergeRunTest.hx`（原版没有的工具，出处 issue #83/#95；84c203bb 手写形态出处） |
| 真机诊断会话日志（shim.DiagLog：一条 adb 导出的崩溃/黑屏/卡死现场，脱敏白名单 mod/act/ownerId/cId、六类别词表、看门狗 WARN、打点规则与接线清单；崩溃钩子覆盖面——loaderinfo/native 双挂点、lime 原语回调 guardNative 接线规则、logcat `-b crash` 采集、会话档采集 SOP；trace 钩子自写面守护——`<unstringable>` 占位/穿透边界——#184/#275/#303） | [architecture/diag-log.md](architecture/diag-log.md) | 无 legacy 对应物（平台胶水）；纯逻辑契约 `test/shim/DiagLogTest.hx`、崩溃面契约 `test/shim/DiagLogCrashTest.hx`、trace 钩子面契约 `test/shim/DiagLogTraceTest.hx` |
| 环境、工具、反直觉的坑 | [lessons/index.md](lessons/index.md) | — |

还没有页面的子系统：翻译完成时由实现 agent 建页并在表里加一行。

## 维护规则

- **边实现边补**（所有者 2026-11-19 决定）：翻译一个子系统时，在同一个
  改动里建好或更新它的页面——职责、关键类与 legacy 出处、遇到的约定；
  路由表加行。页面写给下一个 agent：写「为什么」和「在哪」，不复述代码。
- 简体中文；文件名小写；页面间相对链接。
- 踩坑（环境差异、工具行为、legacy 反直觉处）按 [lessons/index.md](lessons/index.md)
  的格式追加。
- 本目录之外的 `*.md` 仍然不许写（根目录 md 是受保护路径）。
