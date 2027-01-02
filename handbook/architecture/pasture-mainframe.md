# 牧场入口与主界面（module.Master2/Pasture 启动链 + 顶栏/好友栏/左下信息区/任务层/窗口层，Master2）

牧场（Master2_v_142）的入口与主界面片，issue #93 翻译（牧场拆分
8/8，30 类 ~6.9k 行——本页覆盖 spec pasture.json 的「入口/主框架/
顶栏/好友栏/左下信息区/任务/新图标提示/外链帮助窗」八子系统 +
qui ScrollBar 真身充填）。legacy 出处
`decompiled/Master2_v_142/scripts/module/{Master2,Pasture}.as`、
`mc/view/main/{TaskLayer,WindowLayer}.as`、`mc/view/main/head/`、
`mc/view/main/friend/`、`mc/view/main/leftInfo/`、`mc/view/main/task/`、
`mc/view/NewIconTip/`、`mc/view/main/OutSwf/HelpWindow.as`、根目录
`Debug.as`/`McAPI.as`/`VersionUtil*.as`。场景装配与工具栏（Pasture
消费的 DiyScene/ToolBar/packBar 族）见 [pasture-scene.md](pasture-scene.md)；
窗口框架基类与 WControl 见 [pasture-netdata.md](pasture-netdata.md)；
命令层（Master2 装配链里调的 mainCommand.run/setUser 等）见
[pasture-commands.md](pasture-commands.md)；光标层见
[pasture-cursor.md](pasture-cursor.md)。

## 启动链（Master2 + Pasture + McAPI）

- **加载链**：mcloader_v_53（预加载器，已翻译——#512 配置四件 INI/
  LocalData/JSProxy/Loading + #513 FarmWorld/McFlashVars；同域共享件、
  EventRecorder 空壳与变体 7 件的待译批账见
  [pasture-boot.md](pasture-boot.md)，#458 逐条对账见本页末节）→ Master2
  是牧场主程序 Sprite。`init()` 在模块壳装载后由 McAPI 触发：speedInfo 测速
  参数（flag1=7721/flag2=2/flag3=1 + "1"/"3"/"5" 数值键位 getTimer
  时戳）、CatchError 全局未捕错误挂钩、EMBED_FONT_A 字体注册
  （Master2_EMBED_FONT_A 是真 Font 子类）、RSLManager 应用域链、
  setDefaultSkin 九件套 LipiSkin、setRequestUrl 三请求地址、
  registerWindow（AlertWindow 注册进 WindowClassLib）、`new Pasture()`
  场景入树、120 秒 gc 心跳（shim.LocalConnection 双 connect 强制 GC
  hack——openfl 无等价通道，空操作）、右键菜单画质切换。
- **gameStart 双闸**：dataComp（executeRun→mainCommand.run 数据就绪）
  + addComp（ADDED_TO_STAGE）齐才总装，11 层依序入树——HeadBar（顶栏）
  /LeftInfo（左下）/TaskLayer（任务）/FriendLayer（好友栏）/
  NewIconTipLayer/FloatingLayer（飘字）/WindowLayer（窗口）/TipLayer
  （提示）/CursorLayer（光标）/UserChanging + LevelUpModule；装完
  摘 InitLoading、Cursor.setCursor("CursorArrow")、挂 WELCOME/
  LEVEL_REWARD/HOUSE_DATA_CHANGE/get_money_ok 等监听。
- **quirks 逐字保留（不是笔误，别修）**：
  - SellCubTip 定位用 `_loc2_.stage.x`——stage 的 x 恒 0（stage 无位
    移），原文如此；
  - houseDataChange 的 ROLL_OUT 监听错挂到 onLoaderMouseOver（原文接
    线错）；
  - toggleQaulity 比 `quality == "LOW"` 大写——openfl stage.quality
    回小写，恒 false 永不切回高画质（原文 quirks）；
  - houseDataChange 里 `_loc2_` 先 null 判空再赋值（null 恒真死支）；
  - 文件尾 `import FloatingBase; FloatingBase;` 是 DCE 强制链接 hack
    → forceLinkFloatingBase 静态锚等价。
- **Pasture**（场景容器）：init 装场景六件（diy/bb/plands/ani/insect/
  mp 入 rollCollection 的**序逐字**）+ 双 RollCollection（wildAnimalStage
  1024x900 x=-stageWidth 屏外停驻 / rollCollection 1024x768——尺寸、
  left/top、reRoll 序列与入树序逐字）+ ToolBar 底部居中五监听 +
  BeastAPI 四容器接线（直调非反射——既有 stub 面全覆盖，见类头切割
  说明）；进野/回场 TweenLite 双件 0.5s 滑动 + changeCursor 换野光标；
  首次科研引导箭头（reclaimType==3 窝支镜像摆位 tipMc.x 负宽自偏 +
  bg.scaleX -1，否则棚支，x580/450 y200）十秒自摘；背包/工具包排他
  开合（openPack 命中件入树+hideBeastPack、余者摘除 visible false）。
- **Debug/McAPI/VersionUtil**：Debug 是调试面板（182 行，含
  writeUTFBytes 避坑——见 lessons eval blit 条）；McAPI 是模块壳与
  Master2 的接线 API（347 行，commurl 三 CGI 地址从 INI postUrl 属性
  读）；VersionUtil 右键菜单版本信息 + versionXml 内嵌 ByteArray。

## 农牧切换（#516，shim.PastureSwitchModel 判定核 + shim.PastureSwitch 布线）

原版农场/牧场是两个独立 swf 进程、进出走 QQ 空间 toApp 页面跳转（木牌
→ QzoneJSAPI.toApp(358)，顶栏「农场」→ JSProxy.toApp(353)）；移植版同
进程共存、QQOutlets.available 恒 false。本机制把页面跳转落成同进程内
切换：两个 toApp 各一行 PORT-NOTE 分流（358/353，其余编号照旧）进布线，
模型按 BootProgressModel 先例拆纯状态机半边（19 例钉死决策表，test/
shim/PastureSwitchModelTest.hx）。

- **两侧实例常驻不销毁**：农场根 = module.Main（FarmApplication.view 的
  父），牧场根 = FarmWorld 实例（与 module.Main 同层挂进程根下）。离开侧
  visible=false——**不摘树**（翻译代码有 REMOVED_FROM_STAGE 处理器）；
  visible=false 在 openfl 整子树关命中测试，对象级输入自然全灭。
  mouseChildren 随 inputEnabled 翻转是第二道门（原值捕获、不硬写 true）。
- **装载期农场留作背景**（issue 裁决）：START_BOOT 起 FarmWorld 链挂在
  module.Main 之上，Loading/InitLoading 盖在农场画面上；两侧输入此时
  都关（原版此刻页面已跳转）。
- **共享位台账七键**（popupLayer/root/rslLoader/rslManager/
  applicationDomain/getKey/serverTime——CommonData 是 happyfarm3 与
  mcloader 两份反编译的合并单类，原版两进程各自的静态位在移植版是同
  一批）：进/回/失败转移由模型在端口调用时刻驱动捕获/恢复（先捕获离
  开侧、写回到达侧；失败不捕获牧场半途残值）。popupLayer 捕的是三元组
  （PopUpManager._stage/单例层/父容器+子位）——弹窗层是唯一随侧迁移
  的共享宿主（Master2.addWindowLayer 把它 addChild 进牧场树），农场
  弹窗不带进牧场、牧场也不用它之外的东西。
- **隐藏侧暂停两件**：① 帧广播注册表手术（openfl 的 ENTER_FRAME 等六
  型派给 stage==this||null 的一切注册对象，visible/摘树都拦不住——按
  隐藏根做子树归属判定 splice 请出，恢复按快照精确重建，数组原位改保
  身份）；② 计时器尽力而为（全树反射扫显示对象自持 Timer + 显式策展
  FarmApplication.m_mainLoop；setTimeout 一过性与 FarmLandModel 生长循
  环等扫不到的逐条登记在 PastureSwitch 类头「不在册」清单，都有无害理
  由——生长走服务器时间不赔时）。
- **stage 输入监听剥离/恢复**：visible 杀不掉挂 stage 的监听（农场
  CursorLayer/FarmLayer/TipLayer/ToolBar/PopUpLayer 与牧场
  CursorLayer/FloatingLayer/TipLayer/WindowLayer 全是）。鼠标/键盘族
  13 型在离开侧从 stage.__eventMap 扫出下架（弱引用经 weakRefCallback
  .deref() 解析），回侧原样注册回（五元组 compareMethods 判重）。机制
  不变式：**扫的时候台上只有离开侧的在册**——牧场输入监听全生在
  gameStart 装配里，装配与「主场景显示」检测同在 RUN_COMP 一次派发内
  同步完成。幸存豁免两件：TouchInputRuntime 的鼠标族回调名册
  （STAGE_INPUT_CALLBACKS——输入适配层两侧共用）与共用弹窗单例的
  PopUpLayer.stageKeyUp（弹窗全关即空转，剥离则 Esc/Enter 永久残废）。
- **起机链钩子**：捕获段 Event.ADDED/REMOVED（openfl 只走捕获下行 +
  AT_TARGET，祖先观察必须 capture；且离树也派发）分流——Loading 入树
  = 配置步完、Master2 入树 = 素材步完、InitLoading 出树（gameStart 装
  配内 removeChild）= 主场景显示。失败三渠道：FarmWorld.LOAD_ERROR
  （#513 登记型偏差）、mainData RUN_ERROR、45 秒看门狗（根容器常挂
  ENTER_FRAME 喂 onTick——根是两侧公共祖先，广播手术摸不到它）。代数
  闸：通知带代数、过代不作用（#474 教训）；钩子读 hookAttempt 字段不
  靠闭包捕获（START 失败后再点是新一轮 START）。
- **三形态进入**：START_BOOT 全新起机；RESUME_BOOT 断点续跑（主程序
  已在树、数据步失败过——重发 mainCommand.run()，RUN_COMP/RUN_ERROR
  监听 Master2 从不摘、双闸未复位，装配会正确跑完）；SWITCH_INSTANT
  直接复用（主场景显示过的实例——恢复牧场七键后派 stage "expressUser"
  让串门载荷走 Master2.expressUserChange 消费；START/RESUME 不派，
  runFn 内联消费，再派反而 setUser 双跑）。
- **回程**：空载荷 → theApp 派 MSG_SWITCH_USER+null（RefreshButton 在
  家点击同一通道——switchUser(null) → reloadGameData("0")，且
  RefreshButton 的优先级 1 监听武装金币回填、重载落地差值同步，issue
  要的「金币同步」白拿）；好友 JSON → new Friend(解码) 作载荷派发
  （module/Main.as:346-351 串门直达支同款）。回自家恒回自家——牧场
  是从好友农场进的也不带回好友态，与原版页面跳转语义一致。
- **失败回程**：模型内恢复农场七键后弹「牧场没有加载成功，请稍后再
  试」（农场现有 AlertWindow，type=error）；布线做反向装配（scrap 隐
  藏暂停、农场恢复）+ DiagLog 失败行。重试可行：再点木牌按
  START/RESUME 再进；前一轮 START 的 scrap 在新 START 起机前摘钩离
  树丢弃（暂停册/输入架一并丢——scrap 物件永不复活）。
- **SkinRoute.setSide 归模型管**（布线不翻）：进转移内部即翻牧场侧
  （mc 树皮肤绑定发生在类初始化/Master2 构造期，起机期间就得按牧场
  侧取库）；回/失败翻回。帧率不归本机制：牧场链原版 22fps 对农场
  24fps 是 spec/modules/pasture-boot.json 未获批的属主裁决，按 issue
  冲突条款保持 FrameRateGlue 的 24 并登记偏差候选。
- **已知边界（登记在 PastureSwitch 类头，别当 bug 修）**：恢复注册损
  失同优先级监听的原始相对次序（输入族内无已知的同帧写依赖）；隐藏
  侧在隐藏期间**新注册**的 stage 输入监听会直接活到台上（现状普查无
  实例——两侧的注册全部在装配期同步完成）；反射扫描摸不到的计时器
  继续跑（类头「不在册」清单）。
- **issue 第 5 项普查**（七键外双侧写静态量/单件，方法与逐条分类在
  PastureSwitch 类头）：台账七键与本类机制之外全是「共用无害」（
  APP_DOMAIN 同对象、MaterialLib 域栈只 push 无消费、两套
  addCallBackProxy 各管各、stage 三属性同值、字体/Security/CatchError
  进程级无害、LocalData.mode/xymode 牧场独占农场无消费面）或「不该
  停/扫不到」清单——没有第四类需要切换时专门恢复的位。

## 窗口层（WindowLayer，478 行——本翻译片最大件）

- **开窗分派**：windowName 五专名（warehouse/shop/profile/diy/flopGift）
  + sellCub→openWarehouse(true) 在前，window 直挂其次，落尾
  openWindowForName（WindowClassLib 注册表反射建窗——getClass 缺键
  回 null，`Type.createInstance(null)` 抛错与原文 `new null()` 同族，
  不补闸）。
- **flopGift 切割反射链**：FlopCardsGift 属 activities 切割模块（src
  无此类）——Type.resolveClass 缺位 → 整支跳过（切割语义）；模块归
  建时反射链自然解析。
- **开/关动画**：50ms Timer 双队列——入场 alpha/scale 从 0 按 0.34/帧
  涨到 1（中心缩放公式 `x+(w-w*aValue)/2` 取整），到位帧 isInit 门分
  init() 首次/addAll() 复开 + addedToLayer；出场反向缩没（步减 0.34）
  ≤0 帧 removedFromLayer + 摘除。**已在树的窗 addChild 原地置顶且无
  动画**（contains 支不进队列）。
- **crash 语义照抄**：closeWindow 按名未找到窗时 `_loc3_.x` 对 null
  读字段——原文 AVM2 TypeError 1009 同形崩溃，不补空闸。
- **mode 窗**：懒建全屏透明遮罩（beginFill(16777215,0) 舞台尺寸矩形）
  先入树、窗在其上；回车 stageKeyUp 逆序扫子件找顶层 BaseWindow 派
  keyEnter。
- **OPEN 事件起始坐标**：startX/startY **双非零**才用作开窗动画锚点
  （HeadBar 的 warehouse 点击经 localToGlobal 供这对值）——注意原文
  是 `Boolean(param3.startX != 0) && param3.startY != 0` 的不对称写法。

## 顶栏（head 9 类）

- **HeadBar**：HeadBg 素材底 + PersonInfo x15 + HeadToolBar 右贴。间距
  三档——舞台宽 <700→3、[700,800)→8、≥800→11（setPosition 入参）。
  子件点击按 name 分派：warehouse 带 localToGlobal 起动画锚点、farm
  串门（setExpressUser(currentUser,true)）、MC 回自己牧场
  （setUser+showFarmStage）、mill 直接 gotoPlayMill 并 return、
  decorate 非本人先 setUser、shop/dial 裸开窗。addMoney 先 distory 旧
  NumAnimation 再起新的（目标 host.money），**负值钳零在动画构造之后**
  ——动画仍从负原值起跳。
- **PersonInfo vs FriendInfo 的 setter 写序异源**：经验三件套（percent/
  exp/nextExp 写 expBar）PersonInfo 是 percent→exp→nextExp，FriendInfo
  是 exp→nextExp→percent——两源异序各自逐字钉，不统一。rpValue getter
  读 `_fbValue`（元宝/农场币混名错位）两源同 quirks。
- **HeadToolBar**：七素材钮（farm/MC/restaurant/mill/warehouse/shop/
  decorate + NewIcon 角标）。**restaurant 按 INI data.logic.restaurantEnterCfg.@open
  条件建——先下钻 `<logic>` 子元素再查属性（两级下钻，review 驳回点：
  根直查是错的）、属性在（含空串）即真缺位为假——部署配置里无此元素，
  餐厅钮生产永不建**（死配置）；mill 恒
  建但入树按 parameters.mill 门且入树支内 enforceMill。iconNO/iconNEW
  是时间轴具名子件 → As3.childOf 通道。死方法三件套（callJS/
  onLoaderComplete/refreshButtonIcon——无挂点/无调用点）逐字保留；
  checkForceOpen 读 limitSales 配置：限期内 NewIconTipController
  定点（826,58）+ cgi_fetch_strategy_rules bitpos=@id 回 bit_flag 真
  开商店窗。setPosition 横排累加器原文是 **int**（每次迭代 width
  累加后截断重窄化，x 逐像素取整）——As3.intOf 保形，Float 累加是
  布局级视觉偏差。
- **ScrollBar**（qui，本片充真身——原 #9 签名面 stub）：方向参数化
  属性名四键（lenProp/posProp/stagePosProp/selfLenProp），**按名读写
  一律 Reflect.getProperty/setProperty**（ScrollThumb:14 先例——js 上
  裸 dyn 写落影子字段）；selfLenProp 索引的是 UIComponent 私有存储位
  `_width`/`_height`（物理字段直读）。thumbClick 的 if/else 双支同体
  赋值、arrowOnTimer 内 target.delay 改 repeatInterval 连发节奏、
  setScrollProperties 不派 scrollChange（与 scrollPosition setter 不同）
  全是原文形态。

## 左下信息区（leftInfo 5 类）

- **LeftInfo**：MyIconBar（本人）与 FriendInfo（串门）按 mainData.me
  互斥挂摘；unreadData a/b/c/d 四键原值转发 iconBar 四 setter。
- **MyIconBar**（605 行——本翻译片第二大件）：msg/post/information/
  gift 四图标 + KFC/惠普/月末礼包/活动图标群。切割反射链六条
  （FlopGiftView/MagicalBaby(Data)/MissionActivity/MonthBeginIcon/
  MonthBeginController/GiftIcon/GiftWindow——activities 切割，null 门
  跳过）；showYellowPackage 原文 ExternalInterface.call 传**六参**但
  QQOutlets.call 只收五参（宿主调用整形死代码——独立部署 available
  恒 false 本就不可达）；KFC/惠普日期窗经 As3.dateOf 解析失败 null
  闸（Invalid Date 比较恒假 ≡ 跳过）；getPostDataFn 的
  have_new_warnmsg 支 EventRecorder.recordErrorEvent(CHEAT_NC,…)。
- **REGiftWindow**：活动卡收获回赠窗——setPostion（拼写缺 i 原文）
  流式重排 + height 依内容回涨。注意与 main3 侧 common.view.window.
  REGiftWindow 是**两个同名不同类**。

## 好友栏（friend 3 类）与任务层（TaskLayer/Task）

- **FriendLayer**：PaginationFriend 懒建 + 十路事件转发；伸缩滑动
  ENTER_FRAME 缓动（目标 stageWidth-24/-206、步进 floor((目标-x)*0.4)、
  零停帧）；刷新节流 3000ms/3 次（超限额 else 双位重置不发帖）；
  friendListMod 灰度拦窗；滚轮 delta>0 回卷否则前进（delta==0 落
  next——原文无下界 quirks）。
- **Friend**（627 行）：List_Item 素材 8 具名子件全走 As3.childOf；
  用户名截断按全角 1/半角 0.5 计数截 4 宽度 + ".."；分档字号
  （<10→16/<100→13/<1000→10/<10000→8/else 6）；setStatus 六路优先级
  （zdo/tdo/gdo/udo/pdo/bdo）。
- **TaskLayer**：activeTask "(进行中)" 标签 + task{id} 素材件；
  currentTaskDataComplete 双分支排版（taskId==1 新手文案 vs 一般任务），
  奖励格 type7 "经验+"/type6 "金币+"，MaterialProxy.setContent
  **双 type 传参**（type+"_"+type——原文 quirks）；hidTaskButton 拼写
  原文；showWindow 的 `else if taskFlag==0` 空死支逐字。

## 新图标提示与外链帮助窗

- **NewIconTip 三件**：Model 存提示列表、Layer 监听 "NewIconTip"
  事件按 tipType 取内嵌 NewActivityTip 类或 "newIconTip" 素材、
  Dictionary 挂 Timer 回收（跟随目标 1000msx6 / 否则 5000msx1）；
  Controller.show(point,text,type) 静态入口（HeadToolBar/Master2 的
  限促提示走这）。
- **HelpWindow**：help.swf 外链帮助窗——LocalSwfLoader 装载（注意
  help.swf 两文件库 id 碰撞的 lessons 条），welcome 监听里 Master2
  开它 + 500ms 后复位光标。

## 牧场素材清单与缺口对账（#514，tools/pasture_asset_reconcile.py + test/PastureAssetReconcileTest）

牧场运行期会加载的**全部地址**（mc_main.php/mc_card.php 配置 + src/mc、
src/wild、src/mc/view/farm/GetCropID.hx 的拼址模板族——牧场进程消费的
是这份（ShopSeedWindow.hx:21 import mc.view.farm.GetCropID）；
src/common/GetCropID.hx 是农场 main3 进程的 crop 解析器，其族不属牧场域）
与 libraries.xml / LocalSwfLoader.libraryIdForUrl 的对账结论。工具逐地址
报四态，测试（工具的独立 Haxe 镜像，两份推导必须同结论）钉五个不变式；
改动 libraries.xml / legacy-assets.txt 里牧场条目前先跑这两个。

- **对账结论（2027-01-02）**：已打包 1206（= swf 1204 + wild_v_37.xml、
  animal_v_145.xml 两个 `<assets>` 直引）；缺失 0；撞名 0；豁免 14
  （见下）；部署包里没有 11（原版同样 404，不造件）；查询串拦路 2。
  #514 本身补进 217 件（z 装饰 178 + 幼仔叫声 27 + 卡牌 8 + 限购瓦 4）
  ——测试对实现前状态红面即这 217 件。**217 件入库当轮已补采 T2 基线**
  （1153 拍点、四族 `--only` 子串与病态件补转的坑见
  [assets.md](assets.md) #514 节；批内无帧脚本，T3 全量对拍零新增红）。
- **叫声两道门（#514 更正 #89 旧注）**：两声道都归 ShopSeedWindow
  消费、门互独立。声道 1（s<cId>.swf）门 = mc_data `sound="1"` ∩
  animaltype 在售（ShopSeedWindow.hx:432 idToSound==1）→ 34 个 URL、
  盘上 30 件；声道 2（幼仔）门 = `("小贴士：" + getTipInfo(cId))
  .indexOf("    ") != -1`（ShopSeedWindow.hx:470-471 真公式）——
  heredoc 缩进保留在文本节点首部（GetCropID.hx:866 textOf 拼原样
  文本），292/299 过门，**6291-6294/1497-1499 这 7 条行内 tip 无缩进
  也无内部 4 连空格、门不开**（这 7 头盘上也无文件）。#89 把两声道
  都记成 idToSound 门、口径「59 件」是双门并集；盘上真相 = 声道 1 33 +
  声道 2 56 = 89 件，#89 入 29、#514 补 27。注意：292/299 是**移植版**
  口径（haxe Xml 不做 ignoreWhitespace，heredoc 缩进原样进文本节点，
  GetCropID.hx:540 PORT-NOTE）——若原版 Flash 的 ignoreWhitespace 连非空
  文本节点的首尾空白一起剥，原版门开集会缩到「正文自带 4 连空格」的
  56 头（2027-01-02 对拍：剥首尾空白后门开 ∩ 在售 56 == 盘上 56，仅
  1522（双声道已知盘上多余件）/1010（已知盘缺件）一对出入）——即原版
  可能只显 ~56 个幼仔叫声钮、移植版显 291 个。对账按移植版运行期真行为
  收地址域（291 构造域、盘 56、缺 235 不造件），原版口径之争是
  GetCropID/ShopSeedWindow 的行为问题、不在素材对账域内。
- **豁免账（在盘不入库，翻案先改豁免账=PastureAssetReconcileTest 的
  EXEMPTIONS）**：main_swfs 五件（Master2_v_142 本体、WildShell_v_33
  双源、WildScene_v_25、ToolScene_v_24、WildAdvMain_v_9——随 #248
  牧场 wild 批次入库）；#249 负断言钉死三件（mouse、flopGift ×2）；
  help.swf（LEAK，自带交互 AS3，#248 专项立项，#65 教训不许当素材）；
  ui/361.swf（a361 活动窗 2012 已永久关闭）；声道 1 门关盘上多余件 3
  （s1002/s1503/s1522，sound="0"，URL 永不构造——它们的防线是
  「不得声明/不得入清单」的负钉，不是地址域成员）。
- **部署包里没有（原版同样 404，不造件）**：levelup@url 指
  module/levelup/levelUpUI_v_1.swf 而实文件在 module/mc/levelup/（原版
  路径即 404）；hpActivityRes、kfc_mc、plan.swf；声道 1 门开缺 4
  （s1010/s1497-1499）；magicalBaby 走 appimg CDN（2012 已过期）；
  MainCommand.getCropsMaterial 的 module/mc/main/animal/ 整目录；
  声道 2 门开 291 ∩ 盘上 56 的 235 个 URL 聚合。
- **查询串拦路（既有缺口，随消费批次另立项）**：libraryIdForUrl 的
  `\.swf$` 判不剥 query——upgrade_v_1.swf?v=1（moduleList2 upgrade
  指件）和 496 个 aswf `?v=` URL（248/299 动物带 v 属性，两档各拼）
  映射落空走网络路径，而底层文件都已打包（库 id 各自存在）。
- **jpg/png**：全部是 getSwfUrl()（INI folder.url 前缀）拼出的绝对
  URL 网络加载，与 CGI 同一可达性类别——android 走系统网络栈可取，
  无 swf 运行时解析问题，不入 swf 库。八族模板 + 部署缺件清单见工具
  输出的【jpg/png】节（normalUser.png、VipSeedBuyBg.jpg、四张
  levelUp 分享图、prop_<cId>jpg 目录等，越界项不补）。
- 素材审计门：新增/确认素材 swf 前跑 `python3 tools/swf_code_audit.py`
  （CI swf-audit 同款）；#514 复跑结论 OK，牧场域 LEAK 只剩 help.swf
  （已立项 #248）。

## 同名素材分流（#515，tools/pasture_skin_census.py + test/shim/SkinRouteTest.hx）

农场（main3 链）与牧场（mcloader 链）是两套独立 swf，78 个符号名两边都有
导出、内容 12 同 66 异。原版两个进程各装各的 SymbolClass；移植版符号类
编译期单份、全绑了农场库，牧场侧就会拿农场皮肤（例：WindowBg 绑
farmui_full_v_40，牧场原版取 farmui1_v_42 的另一份 200×128）。

- **机制**：分流收敛在 `shim.SymbolClass` 的 bind 漏斗——`bindAny`（bind/
  bindButton 共道）与 `bindBitmap` 的**第一条语句**调 `SkinRoute.route
  (libraryId, symbolName)`，牧场侧按表（`src/shim/SkinRoute.hx` ROUTE
  66 行：farmui1_v_42 37 + farmui2_v_44 3 + commonui_v_12 26）换成该名字
  的牧场持有库（moduleList first-wins，mc_main.php:21-25），农场侧与表外
  名字恒等。类文件不动；`bindRoot` 不分流（根时间轴无符号名）。切换单元
  （#516/#517）在牧场入口 `SkinRoute.setSide(SIDE_PASTURE)`，进程默认
  SIDE_FARM、农场零变化。
- **门禁双闸（改动 ROUTE/SkinRoute 前必跑）**：`tools/pasture_skin_census.py`
  从原始 swf + render-baseline.json + FFDec 产物活体重推判决（通道序
  T2 61 → BTN 2 → PNG 13 → KIND 1 → PINNED 1）并对 ROUTE 逐条核——多出/
  缺少/错库都 exit 1；`test/shim/SkinRouteTest.hx` 是同推导的独立 Haxe
  镜像，钉行为四不变式（默认农场 78 恒等、切牧场 DIFF 全翻 + 切回复原、
  SAME 不动、Master2.setDefaultSkin 九名字全落 farmui1_v_42）。**ROUTE 行
  格式 `["名字", "库"]` 是普查脚本的解析面**，别改成别的写法。
- **PackClose 钉案**：farm 侧宿主 farmui2_v_58 不在 FFDec 反编译批次、按钮
  又不进 T2，两侧无共同产物可对拍——SAME 靠原始 swf 结构对拍机械复推
  （census 的 pinned_packclose_chain）：btn#179→#213 四态差位 [6,16,31,41]
  → sprite#178→#212 差位 [9] → shape#177→#211 差位 [21] → bitmap#176→#210
  935B 零差，整条链只差 char id 重编号。
- **同名的子件名/帧数差**（issue 第 3 项「不成立的单独处理」）：66 个 DIFF
  的消费类两侧各是独立的类（农场 src/module/uitools 片 vs 牧场 src/mc 片），
  不共享代码；跨侧共享的平台胶水都是**按库 id 键控**（FrameScriptCompensation/
  PastureFrameScriptRegistry/TimelineFilters——farmui1/farmui2_44/commonui/
  title 零 DoABC，牧场侧本就无需帧脚本补偿，与原版一致）或按名字串（无库
  假设）。唯一例外：**PopUpShadowPad** 的皮肤事实（boardFill 0xF8FDFF@
  234/255、padFill 0x666666@1、skinInset 4px，取自 farmui_full_v_40 的
  WindowBg char#551/#552）按类类型 `Std.isOfType(child, WindowBg)` 探测——
  牧场侧 WindowBg 翻到 farmui1_v_42 份后该垫底描边事实对牧场窗不成立
  （牧场 WindowBg 200×128 另一副笔墨）——#517 对账定为范围外第 6 条
  （按侧取皮肤事实）；现状不触达：垫层甄别只认 PopUpLayer 父级的 qui
  弹窗（PopUpShadowPadRuntime「挂点选型」节），牧场窗直挂 WindowLayer、
  进场 closeWindows 全关——牧场侧没有它的载体。
- **#515 补的缺口**：`src/ErrorFloatWindow.hx`——mc 树 MainCommand.hx:3250
  （= Master2_v_142 MainCommand.as:3515）经 getFloatTip 参数直传间接取材，
  #305 字面量门（只认 getMaterial/getClass 直接字面量）盲区；守卫
  test/shim/ErrorFloatWindowShimTest（shim 形态 + dceAnchor 主表锚行两红面，
  DceAnchorPasture 块勿手改所以锚主表）。
- **域外裁决账（改 census 前 先对质）**：newIconTip——错绑域第 79 名（类
  文件 src/NewIconTip.hx 是 @:native 大写变体，原普查按 src/<精确名>.hx
  匹配漏数），78 域外 followup（两侧消费类：农场 uitools/UIController、
  牧场 mc/view/newicontip/NewIconTipLayer.hx:62——#517 对账定为范围外
  第 5 条，牧场侧 getMaterial("newIconTip") 仍未按侧分流）；
  CursorWild——wild 树第 6 个宿主桥留白名（`_API.setCursor` 通道，#247
  BeastAPI stub 空体；coverage 门只扫 getMaterial 字面量故未入白名单），
  followup 归 #247 续单；issue 的「~67 无类名」= 普查时点真无类 47 + 20 个
  类文件在非 src/<名>.hx 路径被漏数（census 末节逐个列名对账）。

## #458 对账表（#517 收尾单——逐条「在哪里实现」或「没有，原因」）

#458 是牧场入口系列的总需求单，#507 起各分单落地后本节逐条对账。**只核对
不实现**：发现的缺口按 issue 裁决记成范围外事项（带文件行号给人立项，
不在 #517 修）。

| #458 条目 | 判定 | 详见 |
|---|---|---|
| 目标 1（点木牌进牧场、正常显示操作、回农场） | 通道全接；「正常显示」有缺口 1-3 | 下文目标 1 |
| 目标 2（好友数据传给牧场） | ✓ | 下文目标 2 |
| 拆分问题 1（切换机制 + 单例共用/覆盖） | ✓ | 下文问题 1 |
| 拆分问题 2（mcloader 翻译面与原因） | ✓（待译批有账） | 下文问题 2 |
| 拆分问题 3（启动参数来源与手机给法） | ✓ | 下文问题 3 |
| 拆分问题 4（android 后端请求可达性） | CGI ✓；动物配置没有 | 下文问题 4 |
| 拆分问题 5（素材入库与撞名） | ✓（域外 2 名开放） | 下文问题 5 |
| 拆分问题 6（stage/PlayerBox/CacheHiRes/TouchInput 重装？） | ✓ 不用；android 有反例 | 下文问题 6 |
| 拆分问题 7（顶栏「农场」钮接线） | ✓ | 下文问题 7 |
| 要求 1（每次切换有诊断日志） | 进向 ✓；回向 1 条 + 1 盲区 | 下文要求 1 |
| 要求 2（不改玩法数值、偏差类头点名） | ✓；deviations 代登没有 | 下文要求 2 |

### 目标 1：点木牌进牧场、牧场正常显示操作、能回农场

- **点木牌 ✓**：BackgroundScreen.hx:245-257（onNavBtnClicked：自家→
  MSG_ENTER_MC(1)、host 是好友→setExpressUser(exportObject,1)）→
  FarmApplication.hx:221-227（onEnterPasture）→ :198-205（setExpressUser）→
  QzoneJSAPI.hx:136-139（toApp 358 分流）→ PastureSwitch.hx:296
  enterPasture。
- **进场三形态 ✓**：判定核 PastureSwitchModel.hx:235-279（19 例决策表
  钉死 test/shim/PastureSwitchModelTest.hx）——START_BOOT 全新起机
  （PastureSwitch.hx:485 startBootChain new FarmWorld）/ RESUME_BOOT
  断点续跑（:321 重发 Command.getInstance().mainCommand.run()）/
  SWITCH_INSTANT 直接复用（:617 showPastureTerminal）。
- **回农场 ✓**：HeadBar.hx:104-105（farm 钮）→ :163-166 navigateClick →
  MainCommand.hx:3533-3538 setExpressUser(空串) → JSProxy.hx:114-117
  （toApp 353 分流）→ PastureSwitch.hx:331 returnToFarm →
  RETURN_OWN_FARM（:343-347 MSG_SWITCH_USER+null；金币同步走
  RefreshButton 同通道白拿，见上「农牧切换」节回程条）。
- **「正常显示」没有（三条，均范围外）**：切换机制五面（显示/输入/
  共享位/隐藏侧暂停/SkinRoute）全着落（上「农牧切换」节），但起机链
  有一条生产缺口、android 叠加两条——**html5 进场也会断在缺口 1**：
  1. **动物配置 tXML 判别落空**：FarmWorld.hx:318 判 `item.type ==
     "tXML"`，但 src 的 ResourceType 是 happyfarm3 变体——getType 对
     .xml 返 "tText"（ResourceType.hx:21-35），永不命中 → 走 :339-342
     else 支：:340 MaterialLib.push(applicationDomain)（文本项恒 null）、
     :341 `item.loaderInfo.url`——文本分支从不灌 loaderInfo
     （LoadManager.hx:192 只在 swf 分支设），空引用崩溃（eval 实测
     "field access on null"）；不崩的话 `<animals>/<warehouse>` 也并不
     进 INI.data。变体差异本身已在类头 PORT-NOTE 点名
     （FarmWorld.hx:77-80）并归 spec/modules/pasture-boot.json
     open_decisions 撞名 7 件（approved:false），但**崩溃后果**无任何
     页面/issue 记录；单测 FarmWorldTest.hx:349 手造 type="tXML" 绕过
     了它——测试绿 ≠ 生产绿。→ 范围外第 1 条（最重）。
  2. **android 动物配置取不到**：URL `module/mc/xml/animal_v_145.xml`
     页面根相对，McFlashVars 的 android 分支只 rebase 四个 *.php 键
     （McFlashVars.hx:105-111；静态资产不 rebase 是 AndroidBackend 契
     约）→ android 无页面基址 → LoadManager ERROR →
     FarmWorld.hx:380-385 loadIOError → LOAD_ERROR → 失败回农场（失败
     面设计内、要求 1 的失败日志就落这里，但 android 进场恒走这条失败
     面）。html5 无此问题（`<assets>` 直引+rename 入库到页面根相对路
     径，libraries.xml:831，SwfUrlBase XHR 边界服侍——FarmWorld.hx:99-102
     类头注同款）。→ 范围外第 2 条。
  3. **android scaleMode 覆写**：FarmWorld.hx:497-507 addedToStage 把
     stage.scaleMode 写回 NO_SCALE（mcloader 原文照译）——打掉
     PlayerBox.install 的 SHOW_ALL 重映射（PlayerBox.hx:77；openfl
     set_scaleMode → __resize 按 NO_SCALE 重置 stage 逻辑尺寸），
     android 进牧场后画面适配失效。html5/桌面 860 固定盒两值同效、
     无视觉差；PastureSwitch.hx:182-184 类头普查注「两侧写同值」对
     android 不成立。→ 范围外第 3 条。

### 目标 2：好友栏牧场按钮进好友牧场（本期只核对好友数据会传给牧场）

- **✓**：农场好友栏 mc_btn（FriendsView.hx:402-406，host 是好友→
  setExpressUser(fiendData.exportObject(),2)）→ FarmApplication.hx:198-205
  → toApp(358, JSON) → PastureSwitchModel.hx:409-416 applyEnterPayload
  （JSON.decode 进 LocalData.expressUser + useExpressUser=true）→
  消费端 MainCommand.hx:1838-1841 runFn（setUser(LocalData.expressUser)
  + 清标志 + runComp）。顶部导航 mc 钮同通道
  （NavigationBar.hx:310-311 → MSG_ENTER_MC(0)）。
- android 好友栏整层隐藏（#465，deviations android 好友栏项）——无入口
  无数据可验，与 issue「本期不做 android 验证」一致，不算缺口。
- 牧场侧回好友农场 ✓：Friend.hx:481 nc_btn → setExpressUser(JSON) →
  toApp(353) → RETURN_FRIEND_FARM（PastureSwitch.hx:349-352 new Friend
  载荷派发）。

### 拆分问题 1：怎么切换；Session/Settings/MainData/LocalData 哪些共用哪些覆盖

- **切换**：同进程双实例常驻 + visible 翻转不摘树（上「农牧切换」节；
  显示纪律 = PastureSwitch.hx:40-54 类头）。
- **分账 ✓**：Session/Settings（农场）与 MData/MainData/INI（牧场）是
  两套不相交类族——mc 树不 import 农场 Session/Settings、农场树不碰
  mc.model（module.Master2/Pasture 本在 module 包，不属任一侧专属）；
  LocalData 43 位牧场链独占（FarmWorld.hx:530-618 localDataPut 写入面，
  农场链零读写）。真正双侧共写的是 CommonData 合并单类 + PopUpManager
  单例 + stage 属性：七键台账（PastureSwitchModel.hx:173-184）+ 七键外
  普查五分类（PastureSwitch.hx:164-196）——没有「共用却当覆盖」的错账。

### 拆分问题 2：mcloader 哪些翻了、哪些没翻、为什么

- **翻了 ✓**：#512 配置四件（INI/LocalData/JSProxy/Loading）+ #513
  FarmWorld/McFlashVars；权威清单 spec/modules/pasture-boot.json，
  对账面 [pasture-boot.md](pasture-boot.md)（含同域共享件全清单）。
  本页「启动链」节旧注「未翻译归后续」已随 #517 改掉。
- **没翻 + 原因 ✓**：EventRecorder 真身（no-qq-telemetry 偏差——空壳
  保编译面+启动链四件，其余 27 静态位随消费立项）；JSON helper 六件
  （haxe.Json 门面等价，src/com/adobe/serialization/json/JSON.hx，
  deviations 候选）；变体 7 件（LoadManager/ResourceManager/RSLManager/
  RSLLoader/LoaderEvent/Resource/ResourceType——src 持 happyfarm3 编译
  副本喂农场链，mcloader 变体差异归 open_decisions 裁决；生产后果一处
  已现 = 目标 1 缺口 1）。

### 拆分问题 3：启动参数从哪来、手机上怎么给

- **✓**：FarmWorld.hx:164 读 `McFlashVars.create()`——McFlashVars.hx
  :37-113 渲染 mc.htm 宿主页的 FLASH_VARS 37 键 + mode/pageDomain，
  每次全新对象、不碰农场参数表（农场走 shim.FlashVars.inject）。
  android：四个 xml.php?mod= 配置键 rebase 局域网绝对地址
  （McFlashVars.hx:105-111，AndroidBackend.resolveBase/rebase）；html5
  相对地址走 SwfUrlBase 的 XHR.open 边界补基。

### 拆分问题 4：牧场后端请求在 android 上是否都能到达

- **配置四键 ✓**（android rebase / html5 SwfUrlBase）。
- **CGI（mymc.php?mod=）✓ 全到达**：postUrl 是后端按请求 Host 渲染的
  绝对地址（PHP common.php:15-17 拼 $url → mc_main.php:7
  `<postUrl url="$url/mymc.php?mod=">`），Master2.setRequestUrl
  （Master2.hx:527-528）灌进 FRequest.httpUrl，HTTPRequest.hx:255-262
  拼绝对 URL 发送——不经也不需农场的 AndroidHttpRequest（那是农场
  qfa 族相对拼址的改写；牧场请求生来就是绝对地址）。
- **jpg/png ✓**：getSwfUrl()（INI folder.url 前缀）拼绝对 URL，系统
  网络栈可达（#514 节「jpg/png」）。
- **没全到的**：目标 1 缺口 2（动物配置相对 .xml）+ 查询串拦路 2
  （upgrade_v_1.swf?v=1 与 496 个 aswf `?v=`——既有缺口，#514 节已
  登记随消费批次另立项，不重复开单）。

### 拆分问题 5：素材是否都在 libraries.xml、有没有撞名

- **✓**：#514 节全量对账——已打包 1206（swf 1204 + 两个 `<assets>`
  xml 直引）/ 缺失 0 / **库 id 撞名 0** / 豁免 14 / 部署包本无 11；
  #515 节符号名撞名——78 名 = SAME 12 + DIFF 66 → SkinRoute ROUTE
  表按侧换库。门禁双闸 tools/pasture_asset_reconcile.py +
  tools/pasture_skin_census.py（各带独立测试镜像）。域外 2 名开放：
  范围外第 5/6 条。

### 拆分问题 6：舞台尺寸/PlayerBox/CacheHiRes/TouchInput 切换后是否需要重装

- **✓ 都不用**：三件全在 stage/进程级——PlayerBox.install 改 stage
  逻辑尺寸+scaleMode（Main.hx:64、PlayerBox.hx:58-78）；
  CacheHiResRuntime.install(stage) 全树扫（Main.hx:97）；
  TouchInputRuntime 的牧场支按全树扫描取牧场光标层
  （TouchInputRuntime.hx:421 起 findPastureLayer 纪律），其 stage 输入
  回调在切换单的幸存豁免册里（STAGE_INPUT_CALLBACKS，:373 声明、
  :519-525 登记）——牧场根与农场根同挂一个 stage，自动覆盖两侧。
- **android 反例 = 目标 1 缺口 3**：不是「没重装」而是「被覆写」——
  牧场链自己把 scaleMode 写回 NO_SCALE，PlayerBox 重映射被打掉。
- **舞台尺寸切换不动 ✓**：两侧共用 860 逻辑宽（mcloader 与农场同
  PublishSettings [SWF 860×500]）；Pasture 的 1024×768/1024×900 是
  场景内滚动件、非舞台尺寸。

### 拆分问题 7：牧场顶栏「农场」按钮是否接上

- **✓ 接上**：HeadBar.hx:104-105（farm 钮 CHILD_CLICK）→ :163-166
  navigateClick → MainCommand.hx:3533-3538 → JSProxy.hx:114-117 →
  PastureSwitch.hx:331 returnToFarm。同栏 MC 钮回自己牧场
  （setUser+showFarmStage，HeadBar 类内，见上「顶栏」节）、好友条
  nc_btn 回好友农场（Friend.hx:481）同页。

### 要求 1：每次切换都有诊断日志（开始/完成/失败原因）

- **进向 ✓ 全链**：installed（PastureSwitch.hx:290）、enter start
  决策行 自家/好友+三形态（:306-308）、enter ignored（:302）、配置步
  完（:544）、素材步完（:549）、enter success（:598）、enter fail
  原因+卡步（:608-610；原因词表 load/timeout/data =
  PastureSwitchModel.hx:163-165，卡步词表 STEP_* :168-171）。失败三
  渠道布线：LOAD_ERROR（:564-570）/ RUN_ERROR（:573-582）/ 45 秒看门
  狗（:585-591；PastureSwitchModel.hx:186 ENTER_TIMEOUT_MS=45000）。
- **回向 1 条**：return 决策行 自家/好友（PastureSwitch.hx:340-341）
  ——回程是同步转移（无失败路径、无异步步骤），开始与完成同帧。
  RETURN_IGNORED 防御分支无日志（:336-338 静默）→ 范围外第 7 条
  （次要诊断盲区）。
- 汇聚点登记已随本单补进 diag-log.md「已挂汇聚点」表（#516 落地时
  漏的行）。

### 要求 2：不改玩法数值；偏差在类头点名

- **类头点名 ✓**：同进程切换本体（PastureSwitch.hx:26-38 类头）；
  toApp 358/353 各一行 PORT-NOTE（QzoneJSAPI.hx:133-135、
  JSProxy.hx:110-113）；FarmWorld LOAD_ERROR 登记型偏差
  （FarmWorld.hx:81-84 + 三派发点 :302/:384/:418）；帧率保持
  FrameRateGlue 的 24（PastureSwitchModel.hx:124 冲突条款——牧场链
  原版 22fps 是未获批的属主裁决）。
- **玩法数值零改动 ✓**：切换机制全在 shim.PastureSwitch/Model 两件 +
  toApp 两行分流，翻译类数值面不碰。
- **没有（半条）**：spec/deviations.json 正式登记——上述候选三条
  （toApp 同进程切换、FarmWorld LOAD_ERROR、帧率 24）仍只在类头/PR
  说明里。spec/ 属主维护、#517 stage 禁改 → 范围外第 4 条（登记型
  候选 2026-12-04 起授权代登，见 CLAUDE.md）。

### 范围外事项汇总（#517 只登记不实现，逐条给人立项）

1. **动物配置 tXML 判别落空**（目标 1 缺口 1，最重——html5 进场也
   断在动物配置项 COMPLETE 的空引用上；修法归撞名 7 件 open_decisions
   裁决，崩溃后果此前无记录）。
2. **android 动物配置相对 .xml 无基址**（目标 1 缺口 2）。
3. **android FarmWorld.addedToStage scaleMode 覆写打掉 PlayerBox 重
   映射**（目标 1 缺口 3）。
4. **deviations.json 代登三条候选**（要求 2 尾条）。
5. **newIconTip 域外错绑**（#515 遗留，见上 #515 节域外裁决账）。
6. **PopUpShadowPad 按侧取皮肤事实**（#515 遗留；现状不触达，见上
   #515 节改注）。
7. **回向 RETURN_IGNORED 无日志行**（次要诊断盲区）。

## 不能破坏的约定

- **分流表键域 = 普查 DIFF 66**（SkinRoute.ROUTE）：加名字必须先过
  `tools/pasture_skin_census.py`（SAME/域外名进表 = 门红），两侧 swf 变了
  先重跑普查改 frozen 钉表再动表；农场侧恒等是硬需求——route 的农场分支
  不许有任何换库逻辑。
- **Master2 的 11 层入树序**是 z-order 契约：WindowLayer 在
  FloatingLayer 之上、TipLayer 在 WindowLayer 之上、CursorLayer 最顶
  ——换序弹窗/飘字/光标遮挡关系全错。
- **weak 监听（第 5 参 true）逐字保留**——HeadBar 三监听、WindowLayer
  OPEN/CLOSE、Pasture 五件都是 weak；漏了weak 引用持有语义变，内存
  回收时机偏离原版。
- 切割反射链（FlopGift/GiftWindow/ActivityController 等）**不许改成
  直调也不许删 null 门**——类归建时反射链自动接通，直调会让切割
  模块变成编译期硬依赖。
