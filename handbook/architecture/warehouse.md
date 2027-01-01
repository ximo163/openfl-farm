# 仓库/背包（warehouse_v_23 功能 swf：module.warehouse）

仓库主窗（六页签）+ 底部背包条 + 全部卖出/赠送窗。#36 整片翻译，
`decompiled warehouse_v_23/scripts/`，29 类见 `spec/modules/inventory-ui.json`
；模块壳 ModuleWarehouse 是 main3 侧翻译（issue #29），反射接入点在
`ModuleWarehouse.onModuleLoadSuccess`。

## 拉起链与 DCE 锚

`ModuleWarehouse.onModuleLoadSuccess` → `Utils.getClass` 反射**两个**控制器
（`module.warehouse.bag.MyBagController` + `module.warehouse.house.
WarehouseController`，字符串一字不差）→ `Type.createInstance` + `.module
= this` + `.initialze()`。两类编译期零引用，靠 `SymbolClass.dceAnchor`
的 #36 段锚住（零引用类不进产物，LandTile/ShopController 先例）；锚整体
`#if !eval`——eval 单测以 getClass 恒 null 为前提（#29 lessons 钉板），
接入后别把锚弄进 eval。`MSG_SHOW_WAREHOUSE` 四入口：裸数据开窗停在
当前页、`{openWithSeeds/openWithFlower/openWithCrystal}` → switchTab
4/3/5（种子/收到的花束/材料）；背包走 `MSG_SHOW_PACK`。

## 类与职责

- `WarehouseController`：四入口开窗 + 卖出八事件回填（金币 updateHost
  Account、飘字 openFloat、dirty 标记 + 0.5s TweenLite.delayedCall 重载）
  + DATA_CHANGED 差异路由。`showWarehouseSellEx` 的 EVENT_DATA_CHANGED
  等待闭包（arguments.callee 自摘除 → 捕获局部 fn）。WarehouseModel 的
  EVENT_* 原文 internal（静态常量）→ 跨类读配 `@:access`。
- `WarehouseView`：BaseWindow 主窗。TabBar 六页签（蔬果/鲜花/成鱼/
  收到的花束/种子/材料），瓦片点击懒开三卖出窗（winCtrl.open + .data）；
  `onTabSwitched` 的 QPLUS/WB 模式下页签 3/4 各 +1 的 quirk（成鱼/收到
  的花束在户外模式下有插入页）照抄；FlowerCard/SendFlowerWindow 注册进
  winCtrl。锁定刷新经 `refreshItemLockStatus/refreshFishLockStatus` 下沉
  到页。
- `WarehouseModel`：六数据源（crops/fishs/seeds/crystal/myFlowers +
  dirty 标记族）+ sell 八族（sellPlant/sellCrystal/sellFish/sellSeed/
  sellAll/sellAllSeeds/sellAllFish + lock 更新）+ sendFlower/
  removeMyFlower/collectNotLockedIDs。mod 走 CommandDefs 中央映射。
  应答内容没变时沿用原仓原数组原对象（#492，见「数据没变不重建格子」节）。
- bag 侧（`module/warehouse/bag/`）：`MyBagController`（MSG_SHOW_PACK
  开关、DATA_BAG_* 标脏、EVENT_INITIALZED 回填）、`MyBagView`（底部
  背包条，PackageTab 页签 + PackClose 关闭钮）、`MyBagModel`、`PackItem`
  （瓦片右下角数量角标 embedFontA 12px embedFonts——角标垂直位置由
  注册字体的度量决定（#140：定位数学 `x=60-width/y=63-height` 两侧相同，
  偏差根因是桩字体零度量落 TextEngine 兜底 ascent=size；修复在
  `src/module/Main_EMBED_FONT_A.hx` 的度量补全，探针
  `tools/nodeboot/drive-bagbadge.mjs` + fixture
  `mync-repertory-getUserSeed.json`，勿在 PackItem 加坐标魔数）。
  背包交互链（开条→点种子→播种）的场景回归是
  `tools/scenarios/bag-plant.json`（#141，`clickTool`/`clickBagItem`
  原语与 stageMouse 钉点的机制细节见
  [scenario-runner.md](scenario-runner.md) 与
  [scenario-visual-gate.md](scenario-visual-gate.md) 场景清单；瓦片
  装载门 `PackItem.hx:49-53` 依赖 #139/#167 的 Crop_<id>_Seed shim）。
- 六页（`module/warehouse/house/widgets/`，BasePage/TileList 形态）：
  `PlantsPage`（蔬果/鲜花两视图切换 + 赠送花束 + 合计的财神爷/仙皇加成
  ——FAIRY_MONEY=92003 是 #36 补进 Consts 的，Consts.as:586）、
  `WarehouseSeedsPage`、`WarehouseFishPage`、`CardsPage`（材料）、
  `RecvFlowersPage`（收到的花束，花束卡片/预览入口）。五页签的
  `set_dataList` 覆写按对象同一性跳过同数组的瓦片重建（#492，见
  「数据没变不重建格子」节）。瓦件
  `PlantRenderItem/FishRenderItem/FlowerRenderItem`（BaseTileItem 族，
  SellLockIcon 锁/VipSeedIcon/等级标签）。
- 卖出窗三族（WarehouseForm 版式 + MaterialProxyBig 大图 + StepperMaker
  数量 + lock_mc 锁开关）：`SellPlantWindow`（`_isMaterial` 双形态，CARD
  类型半缩 0.5/52/70）、`SellFishWindow`、`SellToolWindow`（种子，
  id==28 带 unescape 广告行）。**init/addedToLayer 覆写按原文各自不调
  super**（SellFish/SellTool 覆写 init、SellPlant/SendFlower/FlowerCard
  覆写 addedToLayer，均原版如此）——别「补」super 调用，窗口底板本来
  就不走基类初始化段。
- 花束族：`SendFlowerWindow`（包装赠送：qzone 模式手输 uin/其余模式
  QzoneJSAPI.selectFriend，50 字留言，canMake 门控三控件）、`FlowerCard`
  （卡片：CMD_GET_FLOWER_WORDS 拉赠言、CMD_DEL_MYFLOWER 删除）、
  `FlowerPlayer`（全屏预览，2s setTimeout 关闭 + TweenLite 淡出）。
- qui 补件（warehouse 片带进来的子集，`com/qzone/qui/`）：`HList`、
  `listClasses/ListBase`（removeItemAt 返回删除段**数组**而非元素——
  原版 quirk，调用方只当真值用）、`ListItem{Default,Over,Selected}Skin`。
- `WarehouseWrapper`：swf 文档类空壳（控制器装配不在它身上）。

## 符号与素材

视觉符号宿主全是既有库，**warehouse_v_23.swf 本体不含 UI 符号**
（swf-inventory：SymbolClass 仅 frame0 文档类）——入库（libraries.xml
id `warehouse_v_23`、assets/legacy-assets.txt 同 commit 行）只为原 swf
随包保留 + 加载链对账，运行期无人取它的符号。垫片（根包 shim 类 +
`dceAnchor` #36 段）：**farmui_full_v_40** 的 WarehouseForm（char#594，
卖出窗右侧表单板，具名子件 cropName/price/sprice/income/lock_mc 经
As3.childOf）、FlowerCardUI（char#606，四具名 TextField）、SellLockIcon
（char#536）、ButtonGreen（char#445）、PackageTab（char#439）、ItemBg/
VipSeedIcon/ButtonOrange/ButtonBlue/SteperSkin；**farmui2_v_58** 的
PackClose（char#179，DefineButton2 → bindButton/SimpleButton）。

## 瓦片图标延迟：何时等、何时不等（#450 所有者批准偏离）

原版瓦片（`PlantRenderItem`/`FishRenderItem`）拿到数据后**无条件**挂
`setIconDelay` 毫秒的 `FrameTimer` 定时器才去 `setContent`——该配置项
部署包里搜不到、恒落默认 1000；Flash 时代要联网取图，快速滚动时不想为
一闪而过的格子连发请求，等的时候显示「加载中」。而仓库**每次打开都重新
请求数据**（`WarehouseController.onShowWarehouse` 置 `cropDirty` 再
`loadCrops`），返回后 TileList 重建全部格子，所以原版体验每次都重等。
移植版种子/鱼苗图打包在安装包里、图库载入一次后常驻内存，等没有意义——
所有者点名批准偏离（issue #450，偏差候选「图标已就绪时跳过 1 秒延迟」）：

- **符号已绑过时间轴 → 不等**：`set_data` 里排定时器之前先查
  `SymbolClass.isSymbolReady(...)`，就绪则当场调 `onTimeout`，不挂定时器。
  未就绪保持原版的延迟与占位（首张图仍等满 1 秒）。
- **`PlantRenderItem` 的卡片（type 11）/水晶（type 9）不走快路径**
  （issue 点名），分流条件与 `onTimeout` 的 `_type` 分支同款；非
  WarehouseCrop 的杂型数据本就是种子支，一并开放快路径。
- 符号名与 `MaterialProxy.setContent` 取用同名（种子
  `Settings.getSeedName`、鱼苗 `getFishName`）；鱼苗符号 `Fish_<n>` 宿主
  是 `fish_seed_<NN>` 库，按符号名记账查询、不拼库名。
- **判就绪只能用 `SymbolClass.isSymbolReady`，不能用
  `RSLManager.getClass`/`hasDefinition`**：符号 shim 类编译期即注册进
  类型图，getClass 恒命中不代表图已载入（deviations 候选
  symbolclass-pending-shell）。就绪账记法见 [shop.md](shop.md) 同名节
  （attach/bindAny 三个记录点、账本只进不出）。

## 数据没变不重建格子（#492 偏差候选「仓库数据没变时不重建格子」）

开仓库卡 ~0.5 秒的贵处不在新建对象，在**新格子的第一次渲染**（矢量图、
文字、发光滤镜、缓存位图逐格重画，安卓实测 ~30ms/格；打点数据见
issue #492）。而每次开仓 `onShowWarehouse` 置 `cropDirty` 重拉数据
（原版如此），应答大多数时候和上次完全一样，`onCropsLoaded` 却恒拆
新仓。修复是**两层合同**，缺一层都出回归：

- **模型层（`WarehouseModel.seperateFlowers`）**：`onCropsLoaded` 处理完
  （锁定/花/VIP/排序/插件 2002）后，与现有三仓**逐项比较**（长度 + 每项
  全部字段，`sameCrop`；`_ext` 非空一律视为不同——不透明载荷不比内容）：
  相同 → 沿用原数组和**原实体对象**；不同 → 采纳新数组照旧重建。空应答
  只在现有仓不是空数组时才新建空数组。cards 仓按
  `_tempCards.concat(m_crystal)` 的完整拼接形态比较（与 `m_cards` 同形），
  沿用时 `_tempCards` 一并保持原数组。
- **页签层（五个页签类的 `set_dataList` 覆写；`PlantsPage` 一类带蔬果/
  鲜花两实例）**：收到**同一个数组对象**才跳过 `TileList` 重建；
  `setData()` 照跑（总价受神仙加成影响、空态提示、按钮状态都不依赖
  重建）。新数组对象一律照旧重建，**不做内容比较**——「新对象 ⇒ 内容
  变过」是模型层保证的，页签层再比内容会把模型层复用失效时的真更新吞掉。
  只仓库页签做这层闸：别处 BasePage 子类可能原地改数组再赋值、靠重建
  刷新，`BasePage/TileList/TileBase` 公共行为不动。

**为什么沿用原对象是硬需求**：`PlantsPage/CardsPage.refreshLock` 用
`_loc2_.data == param1`（对象同一性）在瓦片里找实体，卖出窗也从格子
data 取实体——仓里换了新对象，锁态刷新（`onLockSuccess` →
`refreshLock`）会全部失明。比较也覆盖 `_isLock`：本地改锁后应答与本地
一致 → 复用（瓦片仍找得到），分歧 → 重建（界面以服务器为准）。

**原地改仓的三条流程必须换新数组**（模型层合同的另一半：「内容变了 ⇒
新数组到达页签」）：`removeSeed`（种种子扣库存）、`removeMyFlower`
（花束卡删除）、`onFlowerSentSuccess`（送花扣料）都是原地 splice/扣减，
原版靠页签无条件重建把变化刷出来；页签加了同一性闸后，模型在这三处
派发前 `concat([])` 换一个同元素新数组（实体对象不动，仓库现有测试
断言「载荷 == 当前仓」与实体同一性均不受影响）。重载类流程
（`onSeedsLoaded`/`onFishsLoaded`/`onMyFlowersLoaded`/`onCrystalsLoaded`）
本来就 `concat` 出新数组，不受影响；锁定回写（`onLockSuccess`/
`onFishLockSuccess`）不走 dataList，靠实体同一性直接刷瓦片，天然兼容。

**滚动位置**：issue 原文称「原版每次打开都回到列表顶部」，但
`TileBase.set_dataProvider` 的 scrollRect 归零只在 `_inited` 真时发生——
`UIComponent.addedFn` 自摘监听、`init()` 一生只跑一次，且 `_inited` 在
首次数据写入后即置假：重开仓的重建从来就不归零滚动（修复前后一致，
`WarehouseView` 经 `winCtrl.open` 复用同一实例，页签与瓦片不重建）。
跳过重建同样保持滚动位置——issue #492 授权的回退路径，已在 PR 说明写明。

契约由两件套测试钉住：`test/module/warehouse/house/
WarehouseCropReuseTest.hx`（模型层：同应答复用、逐字段/挪仓/增删/ext/
锁态矩阵、水晶拼接、空仓往返、事件不变）与
`test/module/warehouse/house/widgets/WarehousePageReuseTest.hx`（页签层：
ProbeTileList 计数 dataProvider 写入——同数组不涨、新数组/回旧数组照涨，
setData 照跑——就地改写/神仙加成/空态按钮逐态）。

## AS3 松散语义译法（本片坑）

- **卖出窗的 `super.onClose` 当值传 addEventListener** → 具名私有包装
  方法（SellPlantWindow.onCancelClick，BuyItemWindow 先例）；`super.close`
  同理直调不受限。
- **Number → Int 收参截断**：`sellPlant/sellCrystal/sellFish/sellSeed
  (int,int)` 收 stepper `.value`（Float）——调用点 `Std.int(...)` +
  PORT-NOTE（#19 的 int 收 Number 一族）；`_sum:int` 的 `*=`/赋值链同。
- **`arguments.callee` 自摘除**（FlowerPlayer/FlowerCard/SendFlower
  Window 的 Loader COMPLETE 闭包、WarehouseController 的等待闭包）→
  捕获局部 `var fn` 闭包自引用。FlowerPlayer 的原文怪癖照抄：COMPLETE
  闭包里摘的是 **IO_ERROR** 监听且用 callee（=COMPLETE 闭包自己）——
  实际 no-op，别「修好」。
- **ctor 字段赋值先于 super()**（SellPlant/SellFish/SellTool 的
  _parentWin/_isMaterial）→ Haxe super() 必须先行，字段赋值移到其后
  （结果同形，PORT-NOTE）。
- **`x == undefined && x != ""`**（花束 pic 守卫）→ `As3.hasProp(x,"pic")
  && field != ""`；`body["cmdID"] == 数` → As3.floatOf。
- **外链花束图**：Loader.load(URLRequest) 保持原调用形态（CLAUDE.md：
  远程 swf → Assets 映射只在 mcloader 加载器类；HarvestAnimationCustom
  先例）。花束 pic 是 PHP 下发的完整 http URL。
- **FrameTimer 真身在 #44 落地**（ENTER_FRAME 帧驱动）：本片 FlowerPlayer
  当初按 stub 期口径译成 `As3.setTimeout`，调用点保持不动（shim 语义与
  FrameTimer.setTimeout 等价，改写调用点属顺手重构）。

## 场景对拍（#145 起）

仓库开窗是**窗口场景的第一例**（`tools/scenarios/warehouse.json`——进
农场→`openWindow` index=5 点导航条仓库按钮，首开走 loadLater 懒加载、
onModuleLoadSuccess 补发消息才开窗）。判定面：整份记录
`cgi_farm_getusercrop` 恰 1 次（act 空串的整名分发，无 act URL 模板——
nodeboot 应答走 `mync-cgi_farm_getusercrop.json` 整名 fixture 层）+
`windows=["warehouse"]` 观察通道的 `windowsTrace` 逐帧钉 Move.In 滑入
（位图 (180,84,α0)→(180,54,α1)，动效期真窗 visible=false、位图离场后
显形——#119「先左上角闪再居中」回归形态的机器钉）。机制细节与三件套
规则见 [scenario-visual-gate.md](scenario-visual-gate.md) 场景清单；
执行器/应答分档见 [scenario-runner.md](scenario-runner.md)。**winCtrl.open
先于 loadCrops**（onShowWarehouse data==null 支 :337-342）是 t0 样本
（应答屏障后 settle 泵前）窗已在层、位图在场的结构前提——改这处顺序
场景会红在 t0 条目。

**#228 增量：TileList 绑定回归门。** 真机形态（商店/仓库全格沙漏「加载
中」）的根因是 TileList.hx:144-145 把 `_data[_loc2_ + _loc3_ * maxGrop]`
（TileList.as:134）误译成字符串拼接——AVM2 的 for-in 键**保持写入时的
int 形态**（:92 按 int 写入 groupChild），`+` 是数值加、行主序平铺绑定；
原版 PC 完整有序画面即行为证据（教训已改写：lessons「推演出『原版本来
就坏』之前，先拿原版运行画面核对」）。修复只改取值表达式（键
`As3.intOf` 转回 int、`As3.arrAt` 越界 null）。回归门两件套：场景顶层
`modFixtures` 把应答覆盖到 7 件非空果实变体
`mync-cgi_farm_getusercrop-7crops.json`（共享件 crop:[] 是 uid=1
fruit=NULL 诚实快照，不动；变体 (level,cId) 升序预排 = sort :552-558 对
已序表恒等，格子 i 直连夹具序）+ openWarehouse 步 `checkpoint.tiles =
["module.warehouse.house.widgets.PlantRenderItem"]`——屏障后单次采样
`tilesObserved`：7 格恰 7 条、格 i 坐标 (x=30+90*列, y=10+90*行)
（maxGrop=floor((494-30)/90)=5）、`data={id,lvl,amount}` 绑第 i 个数据
（null ⇔ set_data 未触发的误译形态）。三侧合同在
`test/WarehouseScenarioContractTest.hx`（场景声明、执行器通道、重建后
基线逐格钉）。

## 原版死路/怪癖（照抄不修，PR 说明列过的疑点）

- `WarehouseModel.onLoadDataError`：`:318` 恒真门 `_loc3_ != 0 ||
  _loc3_ != 1` 使重试文案分支恒不可达；`:313` 的 `body["cmdId"]`（小写
  d）与 buildRequest 写入的 `"cmdID"` 不符 → 花束错误分支恒 miss。两处
  原版字面保留（源码注释同此）。
- `WarehouseView.onLockClicked` 读 `e.data["data"]`，而瓦件派发的是
  `{"item":…,"lock":…}` → 该处理器恒取 null（原版死路；锁定点击实际
  通路在卖出窗 onLock）。`onUpdateLock/onUpdateFishSuccess` 对未开过的
  卖出窗裸调 `updateLock()`（原版 NPE 风险路径照抄）。`onDataLoading`
  的嵌套 else-if 同为死分支。
- `EVENT_SENDFLOWER_SUCCESS` 常量名（SEND）与值（"SellFlowerSuccess"）
  不一致——原名值如此，照抄。
- `WarehouseFishPage.sellAllSeeds`（从种子页复制留下的名字）、
  `SellFishWindow.onNavigateToURL`（无人挂接）——照抄。
- `ListBase.removeItemAt` 返回 splice 数组而非元素——原版 quirk，调用
  方只当真值用（ListBase.hx:29 注）。

## 已知偏差/待裁决

- 「仓库数据没变时不重建格子」（#492，**偏差候选待人登记**，agent 不写
  `spec/`）：模型层同内容应答沿用原仓原数组原对象 + 页签同数组跳过
  `TileList` 重建（`setData()` 照跑）+ 三条原地改仓流程派发前换新数组。
  PORT-NOTE 落点：`WarehouseModel.seperateFlowers/sameBin/sameCrop/
  removeSeed/removeMyFlower/onFlowerSentSuccess` 与五页签 `set_dataList`。
- ExternalInterface → shim.QQOutlets（available 恒 false，deviations
  qqoutlets-shim 族）：SendFlowerWindow 的 selectFriend、卖出窗
  onNavigateToURL 广告链接受影响。
- `tools/scan_dyn_writes.py` 对本片报 42 处，全部为**文件级同名污染**
  误报（同文件别处 `var _locN_:Dynamic` 把名字染黑，写点接收者实为
  WarehouseSeed/WarehouseFish/TextField/Button/Sprite 等真类型）——
  已逐点核对声明类型，无真 Dynamic 裸写；时间轴具名子件全走
  `cast(As3.childOf(...), 真类型)` 分流。
