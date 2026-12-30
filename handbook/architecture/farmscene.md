# 农田场景渲染（V3b）

mainScene 的画面层：农田地块、背景装饰、NPC。#8（V3b）翻译时核实。数据层
（FarmLandModel、Session）见 [data.md](data.md)；资产本地化见 [assets.md](assets.md)。

## farmLand（`src/module/mainScene/farmLand/`）

legacy 出处：`decompiled main3 module/mainScene/farmLand/`。

- `FarmLandController`（← FarmLandController.as 1074 行）：场景控制器。
  光标状态机（cursor 名就是 `Consts.CURSOR_*` 字符串，`clickOnLand`
  按 cursor 名分流 `m_model.operate_*`）、开垦确认、红土地升级动画
  （`LocalSwfLoader` 拉红土地 swf，`onPlayUpgradeRedLandAnimatin`）、
  飞机送信（PlaneWindow）、一键偷菜时间窗（`isOneClickMode`，
  `batchStealHour` 的 from/to 是**字符串**，经 `As3.floatOf` 数值比较）。
  10s 农田刷新节拍 `m_updateFreq`（`common.misc.time.CountDown`，顺手翻
  39 行）：`onGameLoop` 每帧问 `isReady()`——**调用即自减**，归零侧才回
  true，命中才跑 `model.growLoop()` 并 `reset(Consts.FARM_LAND_COUNTDOWN=10)`；
  `reset(0)` 抛 ArgumentError（0 是非法节拍，别拿它当「禁用节拍」用）。
- `FarmLandsView`（← FarmLandsView.as 960 行）：24 格地块排布与状态渲染。
  **地块实例名是交互路由键**：`__FarmlandItem__<行>.<列>`（额外第 4 行是
  `.3` 后缀）、荒地 `__reclaim__`、飞机 `__plane__`、遮罩 `__mask__`——
  `onMouseEvent`/`onLandClicked` 全靠 `name` 分流，**实例名一个字符都不能改**。
  `e.target`/`e.currentTarget` 静态是 openfl 的 Object（=Dynamic），name 经
  Dynamic 裸读在 js 恒 undefined——路由键的读法必须
  `(e.target : DisplayObject).name` 强类型（机制与修法见 lessons for-each
  条目，#8 attempt 2 修的 7 处之一）。
  `SCALE=0.75`，`ITEM_WIDTH/HEIGHT = 204/102 * SCALE`，静态量先 `SCALE`
  再派生（Haxe 静态初始化按声明序）。悬停高亮走 ColorMatrixFilter（数组
  逐字照抄，`m_overFilters`）。
- `OperationQueue`（← OperationQueue.as 293 行）：撒种/除草/虫/药四槽合批
  （`ADD_WEED 0 / CLEAR_WEED 1 / ADD_BUG 2 / CLEAR_BUG 3`）。请求侧 place
  串接（`"1,2,5"`），回包按 `cmdID` 分槽、按 `farmlandIndex`+方向合并
  （ADD 类取大、CLEAR 类取小，money/exp 累加、levelUp 只升不降），
  展示侧 400ms Timer 逐条派发 `EVENT_OPERATE_SUCCES`。槽常量与
  `EVENT_OPERATE_SUCCES` 原版 `internal`、同包 FarmLandModel 引用 → Haxe
  public；`EVENT_OPERATE_ERROR`/`QUEUE_LEN` 原版 internal 且全库无外部引用
  → private。
- widgets/：`LandItemRender`（单地块渲染编排：setGrowStep→createCrop/
  createByproduct→updateLandStatus）、`LandTile`（地块底图，来自
  farmui_full_v_40 库）、`Crop`（作物 swf 影片，`Crop_<cId>_<step>.swf`
  库；step 3/4/5 同用 `Crop_*_3` 单帧符号、靠 step1/2/3 子件显隐分段——
  库**首次**拉起是异步窗口，`new` 完就写子件显隐会被吞，onCropLoaded 的
  三笔显隐经 `SymbolClass.afterAttach` 登记、attach 后重放，见
  [assets.md](assets.md) 的 SymbolClass 条目。**farmlandstatus 字母协议：
  a=作物号、b=cropStatus**（farmlandstatus_getoutput.php:62 `"cId":$a`
  可证；visit 4 attempt 1 前把 b 误当作物号，库收错过 cId=1/6 十档）。
  类名构造只出 0/1/2/3/6 档（Crop.as:93-99 把 3/4/5 折叠 3，**4 档类名
  不可达**）；无 m0/m4 的作物（如快照的白萝卜 cId=2）0/6 档走公共分支：
  类名 `publicCropPrefix+档` = Crop_1_0/Crop_1_6（Crop_1_6 的素材在
  Crop_1_4.swf 里，URL 折叠 6→4、符号名带未折叠档位））、`Byproduct`
  （草/虫摆件，`getInsectPosition` 决定坐标）、`LandPickIcon`（可摘手势
  图标；#410+#427——懒建失败链三处 null 防护，登记型偏差（原版同形
  裸用：Flash Player 资产恒在、null 分支不可达；android 库加载可失败，
  #274 族真机崩先例）：creatCanPickIcon 判空早退不写 _canPickIcon
  （moveTo 的 null 重试门 LandPickIcon.as:66-69 保住「资产迟到后重试
  懒建」语义）、play() 末两行并入首段 if、moveTo 重试门后 `alpha=1`
  （LandPickIcon.as:70）判空早退——入场链 moveTo 先于 play
  （FarmLandsView.hx:464-465），此崩点先达、#410 两处收不到，功能路径
  语句序零变化）、`LandTalkTip`（NPC 对话气泡）、`Wasteland`（荒地块）。

### 收获提醒（LandPickIcon 星标）什么时候放（#497 implement 补齐移动端缺口）

扫描与放置本体是 `FarmLandsView.showPickIcon`（FarmLandsView.as:458-542，
候选/偷取/产量/健康/新手引导各闸都在这一口，不动它）。**触发口**原版有
三条，照翻一个没少：入场 `onDataInitialized` 三门闸后；收获成功链
（收获至零/偷/垦地，model 私有 `showPickIcon()`）与飘字收尾
`onHarvestData` 尾；控制器各调用位——其中 PC 补偿路径（鼠标划过农田
ROLL_OVER → MSG_SET_LAND_CURSOR → `onSetLandCursor` → showPickIcon）
其实是 PC 上星标的主刷新源：鼠标随便动一动就重扫一遍。触屏没有鼠标移动，
产量回包后没有任何触发口（原版同款缺口——`onReGetOutput`/
`onGetOutput` copyFrom 后只派 `EVENT_LAND_CHANGED`，FarmLandModel.as
:1690-1711/:1908-1934），成熟地星标长时间不出现（#497 现象）。

#497 起第四条触发口（偏差候选「产量返回后立即放收获提醒」由人登记）：
`FarmLandModel` 两个产量处理器在 copyFrom + `EVENT_LAND_CHANGED` 之后，
该地块成熟（`_step==5`）且回包属当前数据槽时派发 `EVENT_SHOW_PICK_ICON`
（载荷 `fromOutput`），`onShowPickIcon` 解出后走 showPickIcon 第三参。
为什么要在回包后重扫：移动端没有任何「顺带刷新」通道，数据到达处就是
唯一且最早的正确时刻（后端拒收 `_left<1` 的收获，产量未知时不能提前放，
所以恰在回包后而不是更早）。配套三处移植层新机制（全标 PORT-NOTE）：

- **陈旧判定**（`isGetOutputResponseForCurrentFarm`）：响应本体
  `{farmlandIndex,status}` 不带身份，身份载体是**请求体**（Command.finish
  把 buildRequest 的 `__body` 挂在响应事件上）——ownerId 比对抓切农场，
  `farmDataGen` 代际戳抓同农场重载（`buildCommonPostParams` 随请求带出、
  `setUserFarmData` 每换数据槽 +1；后端 farmlandstatus 按 mod/act 白名单
  消费、多余键忽略）。切农场/重载前的在途回包到期不派发。
- **已有提醒不重放**（`FarmLandsView.m_pickIconPlaced`，放置/扫描失败/
  健康移除/onDataInitialized 入口四个口维持）：fromOutput 且已放置时整个
  跳过（不扫描、不动光标、不留 pickCall 行）——多块地的回包先后到达，
  星标不来回滑。入场扫描/收获后重扫等非回包路径不受此限，原行为照旧。
- **手持工具不抢光标**（`canSwitchCursorOnOutputScan`）：fromOutput 且要
  放星标时，光标为空/箭头/收获手才放行 `setHandCursor`；拿种子/化肥/道具
  只放星标不换光标。一键收获手刻意不放行——`setHandCursor` 的自访非
  一键窗口分支不豁免它，放行会被换成普通收获手，「已持一键手保持原样」是
  本 issue 定下的实现选择（白名单「可切换面」未指名其去向）。健康模式/
  新手引导/访客判定全留在 showPickIcon 既有闸里，模型层不做。
- 审计行序与判读见 [diag-log.md](diag-log.md)「收获提醒审计行」节
  #497 结案段。

## background（`src/module/mainScene/background/`）

legacy 出处：同目录 background/。装饰槽位模型 + 场景背景屏。

- `BackgroundModel`（← BackgroundModel.as 220 行）：五槽固定序
  BG/HOUSE/FENCE/DOGHOUSE/BOARD（`INDEX_TO_TYPE_MAP`/`TYPE_TO_INDEX_MAP`
  互逆，`DECOR_DOG` **不是槽**——那是 NPC）。`changeDecor(-1)` 是「先取
  快照再移除」；BG 的 removeDecor 有 url 空守卫（无资产配置时槽不动）。
  变更经 `Session.sceneDecorates` 回写（BILLBOARD 走 `idToBoardUrl`，其余
  `idToDiyUrl2`，两者 no-config 都回 `""`）。
- `BackgroundScreen`（← BackgroundScreen.as 500 行）：五装饰 holder（坐标
  逐字：fence 380/186、dogHouse 464/231、house 571/242、ad 48/240，BG 全屏
  + 1024×810 遮罩 16711680）+ `RSLLoader` 组装载（`completeFn=onLoaded` 按
  `LoaderInfo.url` 对槽）+ 牧场导航 `Navigate`（60/480）。原版
  `loader.unloadAndStop` 的 `hasOwnProperty` 鸭子判在 openfl 上恒 false
  （`Reflect.hasField` 只见物理字段不见方法，openfl Loader 其实有该方法）——
  远程 swf 已本地化，该释放路径不可达，PORT-NOTE 在位。
- **装饰 swf 是数据驱动入库项**：uid=1 的 decorative（快照
  initialized.sql:5718）逐槽 `idToDiyUrl2(itemId)` 成
  `module/ui/farm/diy/{1,2,3,4}.swf` 再组装载——四个库都要在
  libraries.xml/legacy-assets.txt 里（#8 attempt 1/2 漏了 2/3/4，CI 三条
  404）。见 [assets.md](assets.md) 的逐项入库义务。
- **看板槽（9）不在 decorative 列里**：user_run.php:206 按 activeItem
  （快照 90001）补发 items 槽 9 → boards 90001（nc_data.php:5977）→
  asset 1719（:2260）`module/ui/farm/diy/board/1.swf`，BackgroundModel 的
  DECOR_BILLBOARD 分支走 `idToBoardUrl`。board/1.swf 与 diy/1.swf 文件名
  相同，库名消歧为 `board_1`（LocalSwfLoader 的 diy/board/ 特判——撞库
  不 404、看板槽装错背景图，CI 冒烟不拦，由
  test/CropLifecycleLibrariesTest 钉住）。注意 SceneDecorLibrariesTest
  类头注释的「billboard=9 不在 uid=1 数据里」不成立：decorative 列确实
  没有 9，但 user_run 是按 activeItem 补发槽 9 的（该测试文件
  append-only，纠正落在 CropLifecycleLibrariesTest 类头和这里）。
- `BackgroundController`（← BackgroundController.as 172 行）：StartupData
  装饰下发进模型；`MSG_ENTER_PREVIEW`→`changeDecor` 快照 + PreviewDiyWindow；
  `finalize` **只清 m_model 不调 super**（基类那份会连 m_view/m_module 一起
  清，语义不同，照原文覆写）。
- `PreviewDiyWindow`（← PreviewDiyWindow.as 42 行，闭包顺手翻）：取消预览
  窗。super 链的标题栏/关闭行为落在 qui 窗口片 stub 上（见下）。

## npc（`src/module/mainScene/npc/`）

legacy 出处：同目录 npc/。看门狗（数据 + 渲染 + 狗粮盆）、活动 NPC、
361 广告位。狗走 `DECOR_DOG` 消息键，但数据在 NPCModel、不在
BackgroundModel 的五槽里（与 background 节的「DECOR_DOG 不是槽」互指）。

- `NPCController`（← NPCController.as 133 行）：经 IMsgCenter 订阅五消息——
  `MSG_STARTUP_DATA`/`MSG_RELOAD_GAME_RESULT`（StartupData._dog 进模型，
  后者再多一步 `switchNPC`）、`DATA_DOG_CHANGED`（Dog 实体进模型）、
  `MSG_REFRESH_SCENE`（**只认 `type == DECOR_DOG`**，其余装饰刷新与 NPC
  无关，不匹配直接 return）、`MSG_INSTALL_NPC`（数据直通 view.installNPC）。
  finalize 只置空 m_model（与 BackgroundController 同口径）。
- `NPCModel`（← NPCModel.as 140 行）：狗状态。两事件
  `EVENT_DOG_LOADED`/`EVENT_DOG_FOOD_LOADED`；`setDogData` 首只存引用、
  后续在**存量对象**上合并（_dogId ≠ -1 才写、_isHungry 每次覆盖）；无狗
  `dogID` 回 -1；`changeDog` 回写 `Session.sceneDecorates` 的 DECOR_DOG 键。
  狗粮回包 `hours <= 0` 把存量狗标饿：必须 `As3.parseInt`（前缀整数段
  截断，"0.5"→0；`floatOf` 会得 0.5，比较就翻车）。
- `NPCView`（← NPCView.as 341 行）：NPC 层视图。自身实例名 =
  `Consts.SCENE_ZINDEX_FOREGROUND` 挂模块容器；狗件挂
  `SCENE_ZINDEX_MIDDLE` 层——`onDogInitialized` 把 DogRender 插在 dogBowl
  **上一层**（getChildIndex(dogBowl)+1，所以 dogBowl 必须先于狗存在）、
  `updateFood` 按 dogID/dogHungry 摆/收盆。a361 广告时段窗：两界日期经
  `As3.dateOf` **先判 null 再比较**（解析失败原版是 Invalid Date、NaN 比较
  恒 false 不加载，裸读 null.getTime() 直接抛——lessons 有条目），
  `serverTime*1000.0` 的 Int 回绕见类内 PORT-NOTE。361 点击走
  `QQOutlets.call`（no-qq-telemetry deviation）。installNPC 的气泡
  MaoPaoFlag 帧脚本在本地化库处理时被丢弃——气泡文本缺失是既知视觉偏差
  （deviations 候选，动态赋值 talkInfo 照抄保留）。
- `DogRender`（← DogRender.as 90 行，顺手翻 ≤100）：狗矢量件。
  `CommonData.rslManager.requestClass("FDog<id>")` 拉素材、到位换
  `RSLManager.getMaterial` 构造的 MovieClip（x=251、y=200）；300ms 未到位
  先摆 FarmLoading（x=260、y=240）。dogID > `DECOR_DOG_BASE_ID` 先减基址；
  换狗 = 移除旧件整件重 new（view 按 `id` 字符串不等判）。素材实体
  （`FDog<num>` shim + 逐号库 + 族锚分块）#301 已齐——#301 之前 shim 全族
  缺席，resolveClass 恒 null 狗静默消失（不崩不留痕）；族机制与店铺预览
  的 `Dog<num>` 立绘档见 [assets.md](assets.md) 看门狗双族节。
- `DogBowl`（← DogBowl.as 108 行，#29 整类翻译替换 stub）：狗粮盆。
  `set food` 满盆 DogFood/空盆 DogFoodNull（farmui_full_v_40 符号，
  shim 在 `src/DogFood*.hx`）——**参数 true 摆空盆 DogFoodNull**（饿狗
  买粮的引导语义），x=400/y=200 缩放 0.5；主人侧（`Session.me`）挂
  ROLL_OVER/ROLL_OUT/CLICK（useSystemCursor + 点盆
  `loadDogFoodStatus` + HF_DOGBOWL_CLICKED 上报），非主人 buttonMode/
  mouseEnabled 双 false。`dogHungry == 0` 照 NPCView 既有口径译
  `== false`（Boolean 对 0 的 loose 等）。
- `DogFoodWindow`（← DogFoodWindow.as 149 行，#29 整类翻译替换 stub）：
  狗粮购买窗 400×250（AddButtonWindow 子类）。init 摆「购买狗粮」
  ButtonOrange/「取消」ButtonBlue 两钮（AddButtonWindow #41 起全真：
  addButton/按钮排布/缓存子件上树/toCenterPositon 都在，见 qui 窗口链
  节）、
  dogHungry==0 摆 DogFood 否则 DogFoodNull 图（x=30/y=70）+ 两只
  ItemBorder 120×120（x=20/y=45）其一当 mask；`super.init()` 在
  #29 stub 期曾直落 Container.init（基类 chrome 提前跑、_inited 仍只置
  一次；原版是 AddButtonWindow.init 布完按钮再由 initalize 补基类，
  #41 后已恢复原链，PORT-NOTE 在类内）。addFood 关窗后构造 9002 狗粮
  礼包 Item（_fb=20/_yfb=16 是
  swf 硬编码，与 toolstype.php:19 YFBPrice 15 不一致——客户端 swf 为
  行为权威，deviations 候选）派发 MSG_SHOW_BUY_DOG_FOOD。setData 按
  hours 拼「天/小时」html（`<24` 文案分岔），m_leftime 未建早退。

## qui 窗口链（#18 已全真，窗口片 agent 续接时读这节）

`BaseWindow`→`TitleWindow`→`Panel`→`UIComponent`（#18 起全部真翻译，
旧 #8/#9 的闭包 stub 已退役）：`Panel` 底板皮肤 + marginT 头部 + 标题
Label + 可选 ControlBar；`TitleWindow` 加 22px 头部热区与右上关闭钮
（close() 派发 Event.CLOSE + closeFn 短路调）；`BaseWindow` 换
WindowBg/CloseButton 符号皮肤、ADDED_TO_STAGE→initalize→addedToLayer
生命周期、data 带 width/height 置 _recenter 等 onEffectEnd 居中。**窗口
两段式初始化别动**（#18 实现返工）：initalize 里是 `super.init()` 非虚
直落父链（Container→UIComponent 的 setSkin/setSize/setEnabled、
_inited=true），和 Event.ADDED 的虚调 `this.init()`（走最派生覆写，
LevelAndExperience.init 不调 super）是两条不同路径——Haxe 方法全虚，
写成 this.init() 基类初始化整段丢失。
窗口框架九类 #41 起全真（`common/view/window/` 的 WindowControl/
AlertWindow/ConfirmWindow/AddButtonWindow/RequestErrorWindow/
UpgradeBlackWindow/ValidateCodeWindow/RedUpWindow + `framework/layers/`
的 WindowLayer，替换 #7/#8 的闭包 stub）：WindowControl 经
WindowEvent.OPEN/CLOSE 分发窗口名开/关（m_winInstances 缓存在
WindowLayer 侧，ALERT/CONFIRM/无名不缓存）；AlertWindow 三形态
（text/ALERT_TYPE_PIC/ALERT_TYPE_PIC2，Consts 常量）；ConfirmWindow 是
确认族基类（ConfirmIcon 素材 + 确认/取消双钮 + errorText/confirmFn
确认Fn/hideIcon 数据键）；AddButtonWindow 附带 addButton 缓存排布 +
内部类 winButton（小写类名 → `@:native("winButton")`，WinButton 大写
壳，Task7 先例）；RequestErrorWindow 走 errorUrl 关键词五路文案 +
RequestError_2 库四张 270×125 位图（BitmapData shim，`new cls(270,125)`
构造）；UpgradeBlackWindow 用 BlackUpgradeShare 分享板（帧 1/2 +
tfNum/tfPlace/btnShare/btnCancel 具名子件，formatNumber 的千分位从个位
起 4 位一段、两段不对称照抄）；ValidateCodeContent 版面 + 图形验证码
Loader；RedUpWindow 三页签（红/黑/金牌，jinPaiLand 配置窗口期才加金牌
页签）+ redUpBanner 三帧横幅 + 金币/元宝 RadioGroup，黑土地查询
CMD_UPGRADE_BLACK(op=0)、金牌购买 CMD_ALLIANCE_PRICE + getInGamePay。
`redUpBanner` 是非预载库符号且 requestClass 被 shim 短路：gotoAndStop
帧落点经 `SymbolClass.afterAttach` 登记（Crop 先例，见 assets.md 的
按需拉起）；#326——requestClass 命中分支在移植版**同步回调**（原版
非预载类走 miss 分支、回调永远排在开窗链 init+首个 setData 之后），
init 第一步直传 onRedBannerLoaded 会把 `_confirmButton`/`_tabNav` 裸写
在 null 字段上（cpp 真机点「升级土地」即崩）：回调换 onRedBannerReady
只置 `_redBannerPending` 待旗，真正执行移到首个 setData 尾部
（tryRunRedBannerLoaded 门：pending+data 齐才放行），onClosed 作废
待旗挡离场窗口（lessons 2026-12-25 #326 条）；#274 同族补雷——金牌页签
开窗的同步链（init → requestClass 短路 → onRedBannerLoaded → showTheTab(2) →
refreshJPLand →
updateGoldLandBtn/updateBtnStatus，updateGoldLandNote 派
GOLD_LAND_UPDATE_TIME 经 FarmLandController 同步回呼
updateGoldLandTimeShow）上 buyTime/chanceTime/allIsGoldLand 子件接线
与 _landFlag/_goldCarFlag/confirmEnable 定型同经 afterAttach（同参 FIFO
重放序与原版同步求值序一致，接线值登记时定型、永久空壳逐件判空+
留痕不抛；onInGameBuySuccess 的 chanceTime 写在 QzoneJSAPI 回调内、
可达性上只在 attach 后，不是雷）。bindBitmap 的位图路径同款按需拉起
（#41 起，pendingBitmaps + ensureLibraryLoaded，两队列合并一次
loadLibrary）。
`Button` 也是真身（Button.as 逐句，
`selected/toggle` 是 get/set 属性，跨类互斥走 Reflect.setProperty，
见 uitools.md 约定）。`BaseWindow.m_msgCenter` 是原版真成员
（BaseWindow.as:15），不要当 stub 产物删掉。
`GiftWindow`（← GiftWindow.as 460 行，#125 整类翻译替换 #7 骨架 stub）：
新手/每日/登录礼包窗。init 全量装配（不调 super.init()——原文如此）：
Renewal 素材 SimpleButton(299,27) CLICK→onNavigateToURL、VipIcon 位图
（`Type.createInstance(cls,[13,10])`）挂 vipIconSprite(14,31)、
directionTextField 390×90@x=middle（Verdana 14/0x333333 leading=8）、
giftList/vipGiftList 两个 HBox(390,150) gapH=35（vip 列 visible=false
起步）、vipTextField 390×53@y=215（Verdana 12/0x993300 leading=5）、
confirmButton ButtonOrange 65×25「确定」。setData 按键逐项映射：
defaultTextFormat 读出后按 big 改 size（big=12/否则 14）写回、title
双门（!=null && !=""）→ super.title、directionText、levelup==true 把
confirmButton 文案改「领取」（硬编码非 Language.L）、item is Array →
giftItemList、vipText/vipItem hasField 门、confirmHandler 按
Reflect.isFunction 三元收纳，尾 adjustLayout。adjustLayout：
everyDayGift/cardsGameGift 分支（cardsGameGift 挂作物 hover tip 模板）、
big 分支 width=440 height=330 + direction 行宽 390（numLines<=2 再
y+20），否则 width=385 行宽 340。confirmButtonClick = close() +
_confirmHandler() + 置 null（一次性消费）。`super.data`/`super.title`
跨层存取 Haxe 可用（探针实证）；onNavigateToURL 的
`ExternalInterface.call("window.open", vipRenewal)` 按 ShopView 先例
换 `QQOutlets.call`（PORT-NOTE）。vipItem 形状坑：getPackageList 应答
是空串 ""（is Array 判 false，VIP 列不出）、getPackage 应答是数组
[]——两份 PHP echo 形状不同属原文，不许「顺手修」齐。端到端驱动
`tools/nodeboot/drive-giftchain.mjs` 钉全链（引导关闭→弹窗→确认）。

PopUpManager/PopUpLayer（弹窗宿主层、模态遮罩、Enter 派发 keyEnter）与
ToolTipManager/ToolTipLayer（stage MOUSE_OVER 捕获 + flowMouse/钳位）#18
已全真；EffectManager/DragManager 的真身在 #44 落地（进出场动画走
TweenLite、TitleWindow 拖拽自此有行为；[param] 数组形态就是它们的 rest
参数约定）。#138 修复 PopUpLayer 的 disableAnimation 双失守（探测
hasProp 与读值 propOf 两半）：Haxe 存取器对 Reflect 不可见
（lessons 同名条），WelcomeTaskWindow/MessageView/ContentWindow 这类
`disableAnimation (get,never)=true` 的窗口自此恢复原版语义——开关窗
原地瞬删/直入树，不走 Move 快照补间；翻译窗口类遇到
`param1["<名>"]` 读值一律 propOf 不是裸 Reflect.field。

**spec 外的形态 stub 也要逐字保真**（#8 implement 驳回轮的教训）：构造器
签名、默认参数值、成对出现的成员都要照原文——即使本片没有任何调用方也不
省：Panel 构造器默认值是 `"Panel"` 不是 `"Window"`（后者是 TitleWindow
的）、Button 构造器带 `(String="Button", Function=null)`。一句话半的成员
直接真实现并保持成对对称：AllianceActivityManager 的 register/
retriveAppHelper 都真走 `_appHelpersMap`（register 写表、retrive 恒 null
的半真半 stub 写出「注册了却取不回」）。

## 测试口径

`test/module/mainScene/`：只测纯逻辑（OperationQueue 合批/合并、
BackgroundModel 槽位、NPCModel 狗数据、FarmLandsView 的 m_items 排布计数、
LandItemRender 字段态、DogFoodWindow 的 addFood 载荷/setData html 拼装——
宿主链用空实例 + 私有字段钉入）；实体侧 `test/entities/PlayerTest.hx`（user 下发
解析/level/clone）与 `test/common/GetCropIDTest.hx`（生长档推导）同口径。`FarmLandsViewTest.test_createLandTiles` 的 name/x/y 断言
**强类型读**（`var item:LandItemRender = view.m_items[0]`）：openfl 自家
的 get/set 属性无物理字段，经 `Dynamic` 反射在 eval/js 恒 null——机制坑
见 [lessons/index.md](../lessons/index.md) 对应条目。
