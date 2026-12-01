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

- **加载链**：mcloader_v_53（预加载器，未翻译归后续）→ Master2 是牧场
  主程序 Sprite。`init()` 在模块壳装载后由 McAPI 触发：speedInfo 测速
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

## 不能破坏的约定

- **Master2 的 11 层入树序**是 z-order 契约：WindowLayer 在
  FloatingLayer 之上、TipLayer 在 WindowLayer 之上、CursorLayer 最顶
  ——换序弹窗/飘字/光标遮挡关系全错。
- **weak 监听（第 5 参 true）逐字保留**——HeadBar 三监听、WindowLayer
  OPEN/CLOSE、Pasture 五件都是 weak；漏了weak 引用持有语义变，内存
  回收时机偏离原版。
- 切割反射链（FlopGift/GiftWindow/ActivityController 等）**不许改成
  直调也不许删 null 门**——类归建时反射链自动接通，直调会让切割
  模块变成编译期硬依赖。
