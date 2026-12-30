# 鱼塘（pool_v_13 功能 swf：module.water + common.cache）

鱼塘全片：放鱼/捞鱼/喂鱼/偷鱼/卖鱼协议、鱼群游动状态机、水池渲染与
可捞旗、池塘详情窗、开池引导。#37 整片翻译，`decompiled pool_v_13/
scripts/`，14 类见 `spec/modules/water-ui.json`；模块壳 ModuleWater 是
main3 侧翻译（issue #29），反射接入点在 `ModuleWater.onModuleLoadSuccess`。

## 拉起链与 DCE 锚

`FarmApplication.startup` 500ms 定时派 `MSG_LOAD_WATER` → ModuleWater
load → `onModuleLoadSuccess` → `Utils.getClass("module.water.
WaterController")`（字符串一字不差）→ `Type.createInstance` +
`.module = this` + `.initialze()`。WaterController 编译期零引用（WaterPool
只有它的字段/参数签名），靠 `SymbolClass.dceAnchor` #37 段锚住；锚整体
`#if !eval`。装配后 `initialze` 直接调 `onInitialized(null)`（原文如此，
:396）→ `Session.me` 真值分流 checkWhiteList/loadFishes →
`WaterPool.loadRes` 拉 `module/ui/water_v_5.swf`（`getSecondUrl("water")`，
LocalSwfLoader 按文件名映射库名）→ `onCheckLoaded` ENTER_FRAME 里经
**`CommonData.applicationDomain`**（不是 currentDomain）hasDefinition/
getDefinition 反射 WaterLand3/StoneFrame1 建池。

**boot 胶水（PORT-NOTE(boot)）**：原版 `CommonData.applicationDomain`
由外层文档类赋值（mcloader FarmWorld.as:81 / 预加载器 FarmLite.as:424，
值均为 currentDomain）；移植以 Main 为根、外层片不翻，#37 在
`Main.init` 补上两行赋值（CommonData.applicationDomain + APP_DOMAIN）。
之前没有解引用点所以一直缺位——动 CommonData.applicationDomain 相关
加载链时先看它是不是 null。

**容器谁补、什么时候补（#482）**：注册时容器传 null
（`loadLater([MSG_LOAD_WATER], null)`，FarmApplication.as:1055），
平时只有 `onGameLoop` 的控制器空位支补（ModuleWater.as:38-40 取
LAYER_SCENE_CONTENT，且主循环首 tick 被 `m_idleRun` 跳过）。原版
pool_v_13 走网络下载、必晚于主循环 tick，所以 `onModuleLoadSuccess`
跑到时容器恒已补好；素材本地化后加载会抢在首个 tick 之前完成，
`WaterController.initialze` 的 `m_module.container != null` 守卫
（WaterController.as:390）静默跳过 addChild，鱼塘整个不出现、
会话内不恢复。修法（PORT-NOTE，偏差候选「鱼塘模块加载完成时补取
场景层」待人登记）：`onModuleLoadSuccess` 在创建控制器之前补与
`onGameLoop` 同一句。

## 水面点击接线（#477）

原版 `createPool`（WaterPool.as:463-502）把 `_water`/`_pool`/`_stone`/
`_matureFlag` 全设 `mouseEnabled = false`，CLICK/MOUSE_MOVE/MOUSE_OUT/
MOUSE_OVER 四个监听挂 WaterPool 自己身上——Flash 里子剪辑失鼠标时，点在
它图形上的事件以父容器为目标，原版就靠这个工作。openfl 9.5.2 的
`DisplayObjectContainer.__hitTest` 按
`interactive || (mouseEnabled && !hitTest)` 过滤子件，mouseEnabled=false
的 MovieClip（图形=内嵌 Shape，Shape 恒非交互）**整片图形不参与检测**，
点击穿透到背景：鱼塘开通后水面完全点不中（放鱼/喂食/捞网全失灵，
2026-12-29 自动测试发现）。

接线（PORT-NOTE(#477)，createPool 里 `_water` 落树后一行）：
`HitAreaBridge.wire(this, this._water)`（src/shim/HitAreaBridge.hx）。桥内
是 openfl 的 `Sprite.hitArea`——它与 Flash 语义不同、恰好是这里要的形状：

- 先照常测子件：木牌（WaterOpenBoard）、成熟旗内容、鱼等交互子件照常
  优先命中，目标不变；
- 子件全 miss 才回退按 hitArea（`_water`）图形判命中，且压栈的是
  hitObject（WaterPool）而非 hitArea 本身——事件目标与 Flash 一致；
- 命中域只在水面实际形状上（WaterLand3 素材：8,39 起 443×228，鱼群活动
  区 72..374×60..218 全在内）。**与 Flash 的已知收窄**：石框圈
  （StoneFrame1：-6,19 起 472×258 的外圈约 14px 环带）Flash 里点中也算
  WaterPool（会走 onClick，持鱼苗点框圈也能放鱼），接线后穿透给背景——
  issue #477 验收明确钉「命中范围是水面实际形状」，收窄是合同要求的；
- openfl 的 hitArea 回退闸只在 `hitArea.mouseEnabled == false` 时启用，
  wire 显式钉住（原版本来就设了 false）。

**onClickMatureFlag 的注意**（别当死代码删）：Flash 里挂 `_matureFlag` 的
CLICK 监听其实可达——旗子符号（HarvestFishFlag #49）内嵌一个未具名 sprite
（char#36），`mouseChildren` 缺省 true，Flash 里点它以它为目标、冒泡到
`_matureFlag` 触发监听。openfl 里同一处被 `_matureFlag.mouseEnabled=false`
的过滤挡死（与本 issue 根因同型、深一层）。接线后旗子区域的点击经水面
hitArea 以 WaterPool 为目标走 onClick：捞网/一键捞按点找鱼，而旗子每帧贴
在它的鱼头上（:422-426），点旗子=点中那条鱼，`model.harvest` 收敛同结果
（onClickMatureFlag 走绑定鱼 `harvest(id,true)`、onClick 走点测
`harvest(id,canHarvest)`，成熟旗恒 canHarvest）。仅剩理论分歧：鱼群重叠
时点测可能选中另一条——不动它（一行接线预算已给 `_water`，如要逐字复刻
旗子路径属后续事项）。

同坑普查（#477 实现轮全仓做过，fatal 模式=「监听挂父容器、父命中域全靠
mouseEnabled=false 的**时间轴符号**子件图形」）：WaterPool._water 是唯一
fatal 实例。其余 mouseEnabled=false 全数分流：自绘图形的 Sprite（仓库格
ItemBg、MainCommand 浮窗）openfl 仍参与检测由父认领（与 Flash 同）；
TextField 失鼠标两引擎一致不命中；双标志（mouseChildren 一并 false）的
装饰件（气泡/角标/箭头/浮层）两引擎同为点击穿透；行/瓦件的底皮符号
（List_Item、seedsRender、按钮皮）缺省可交互照常承载命中；不可用态按钮
（分页/卖出/已售完）属状态开关。详见 lessons #477 实现轮条目。

## 类与职责

- `WaterController`：MSG_SHOW_POOLINFO（PoolInfoWindow）/MSG_SHOW_
  GUIDE_ARROW（showGuideArrow 按四角 anchor 偏移放箭头 + 3s 自动收）/
  MSG_FISH_GUIDE/MSG_SHOW_WATER_CURSOR（Reflect.setField 往 result 补
  "fish"）/MSG_RELOAD_GAME_RESULT 等 8 个 msgCenter 监听 + WaterModel
  10 事件；FISHNET/FISHNET_ALL 光标注册（Utils.getClass 反射 CursorFishNet
  /CursorFishNetAll，#9 锚已在）；onGameLoop 每 WATER_POOL_COUNTDOWN=12s
  （Consts.as:42）切池 + 700ms 批处理窗口 + FishAnimationMgr.onGameLoop。
  initialze 里 `x = 46 + 6*ITEM_WIDTH/2, y = 320 + 4*ITEM_HEIGHT/2`
  （ITEM_WIDTH=153/ITEM_HEIGHT=76.5，实例 const → static final）。
- `WaterPool`（extends PoolMap）：主视图。成熟旗 `_matureFlag` 的
  `_matureFlag["fish"]` 动态属性走 ClipProps 侧表；onEnterFrame 逐帧驱动
  FishMover（moveFrame→think 状态机）+ 悬停 50ms Timer 出 FishInfoTip；
  `showWaterFlower` 反射 `FishWave_<n>`（0-3）放浪花；`onMouseOver` 的
  `split(",", 2)` Haxe 无限参形态 → `split(",")`（只读 [0]，行为同）；
  `reset` 的 `splice(0)` → `splice(0, length)`。
- `WaterModel`：EVENT_* 11 个 internal 静态常量（跨类读配 `@:access`，
  FriendsController 先例）+ 捞/放/喂/偷/开池全协议（CMD_GET_FISHES/
  PLANT_FISH/HARVEST_FISH/HARVEST_ALL_FISH/FEED_FISH/STEAL_FISH/
  WATER_OPEN/FISH_OUTPUT）；`growLoop` 的 `_requestOutputRecord`
  （Dictionary<Int,Int>，@:multiType 必须显式类型参）记到 2 封顶；
  `onNetError` 按 `body["cmdID"]` 七路派发错误文案。
- `FishMover`：鱼群状态机（SWIM/IDLE/ADJUST/CENTER/JUMP 五态 × FAST/
  NORMAL 两档）。`formatFishName` 的 `"F"+池号+"_"+两位 type+"_"+等级
  +"_"+方向` 是鱼动画符号命名约定（FishAnimationMgr.createFishMC 的键）。
  实例 const（FAST_SPEED 等 12 个）→ static final，类内 `this.FAST`
  形态要去掉 this.（Haxe 禁实例收静态）。
- `PoolMap`：池底素材壳（PoolMap 符号 + holder/_limit/anchor a1-a4 具名
  子件经 As3.childOf）+ 出生圈 c4/c7/c10/c13/c16/c19（SPAWN_CIRCLE_NUM=24）
  + 与池边界的碰撞（cdWithPoolLimit）。protected 成员照 Haxe private
  （WaterPool 子类可读）。
- `FishAnimationMgr`：单例。FishMCPoolObjectMgr（对象池）+ LoadManager
  （maxThreadCount=3，按 animationUrl 拉鱼动画 swf）+ CountDown
  （FISH_POOL_GC_COUNTDOWN=300s，Consts.as:46）到点 gc。
- `FishMCPoolObjectMgr`：`Dictionary<String,Class>`（linkage 名→类）+
  `Dictionary<Class,ObjectPool>`（类→池）；register 经 ApplicationDomain
  currentDomain hasDefinition/getDefinition；POOL_GROW_SIZE=2。
- `FishInfoTip`：悬停详情（MCFishTip 符号）。鱼苗期/幼鱼期/成熟期三段
  文案 + `growBar` 宽 `120*(1-t/T)` 夹 0..120；`(已捞取)` 贼标记；非满级
  1000ms Timer 刷 leftTime。
- `PoolInfoWindow`（extends BaseWindow）：池塘详情。groupFishes 按 type
  分组（`++num` → Reflect.setField），item0-5 行填 名称/条数/占用，鱼图标
  经 RSLManager.requestClass("Fish_<type>") 异步装配；1-4 帧四档行数 →
  高度 244+45*n。ctor 参是 IMsgCenter（BaseWindow 同签名）。
- `WaterGrayOpen`：未开池灰盖（WaterOpenBoard @ 214,80）+ 开池流（教程
  PostWindow → MSG_POOL_OPEN → model.openWater）+ fishNPC 教程位。
- `WaterWrapper`：swf 文档类空壳（[SWF] 元数据不移植）。
- `common.cache` 三件（pool_v_13 特有，main3/Master2 均无此包）：
  `ObjectPool`（环形 ObjNode 链：allocate 预建/borrow 借尽抛「object pool
  exhausted.」/grow=true 借满翻一档 initSize/purge 裁回）、
  `SimpleFactory`、`IObjectPoolFactory`。

## 符号与素材

库都在 libraries.xml + assets/legacy-assets.txt（同 commit 行）：
- **water_ui_v_0**（#3 就有）：PoolMap(#67)、MCFishTip(#75)、
  HarvestFishFlag(#49)、WaterOpenBoard(#46)、PoolInfoContent(#95)、
  FishWave_0-3(#51/55/53/57)——全部根包 @:keep shim + dceAnchor #37 段。
- **water_v_5**（#37 新增，不 preload）：WaterLand3(#27，26 帧池水)、
  StoneFrame1(#30)——经 `CommonData.applicationDomain` 反射构造的同名
  shim 类（宿主库经 LocalSwfLoader 的 URL→库名映射拉起）。
- **fish_01..fish_17**（#37，不 preload）：鱼动画库（fish_info
  asset_id.m，nc_data.php:7564）。命名约定
  `F{S,J}_<鱼型两位>_<档0-2>_<向0|2>`（FishMover.formatFishName；向只有
  0/2 是 spawn 把 1/3 翻转成 2/0）。每库导出 FS 全网格 6 枚 + FJ_2_2 一枚
  （型 1/2/3 另有 FJ_2_0），共 121 个同名 shim（src/FS_*.hx / src/FJ_*.hx）。
  加载链：FishAnimationMgr.loadFishes 按 PoolFish.animationUrl
  （getFishUrl(type,false)）经 LoadManager/LocalSwfLoader 预载；类定义
  查询（checkResource/register 的 hasDefinition/getDefinition = openfl
  Type.resolveClass，只看编译期类表）靠 shim，素材时间轴由 SymbolClass.bind
  按需拉库挂上（Crop_* 同款异步窗口）。
- **fish_seed_01..17**（#37，不 preload）：鱼苗图标库（asset_id.s），各
  导出单符号 Fish_<型>（不补零）。PoolInfoWindow 信息窗 requestClass 与
  MaterialProxy ITEM_TYPE_FISH（getFishName/getFishUrl(type,true)）同名
  反射构造 src/Fish_<型>.hx。
- **Fertilizer_v_7**（#37，不 preload）：喂鱼食族宿主（secondList
  id="Fertilizer"，nc_addon.php:271）。本片只接喂鱼链路的 9 枚：
  FishFoodEffect(#7 喂食特效，FishMover.playFeedEffect)、FishFood_1-4
  （MaterialProxy requestClass）、Cursor_FishFood_1-4（CursorTool 光标）。
  **注意**：MaterialProxy 的 requestClass 在 shim 缺席时会「载完库重查类
  仍 null → 再载」打转（RSLManager.requestClass 的 COMPLETE 重试），库
  入库就必须把 requestClass 会查的名字全建 shim——库内其余符号（化肥/
  狗粮/狗/工具光标）属 tools/dogs 模块，那些 issue 接手时同样要全建。

**遗留怪癖（照原版，deviations 候选）**：fish_10.swf（绿海龟）的跳跃符号
误导出为 FJ_01_2_2（与 fish_01 撞名，dump_swf.php 可证）——同名 shim 只能
绑一库，按符号名归 fish_01；原版同域重名定义本就依赖加载顺序，移植版取
名义宿主。鱼型 11 的 m 档 URL 登记 fish_11.swf、部署包文件名大写
Fish_11.swf（原版大小写不敏感部署同一文件）——入库按磁盘大小写、库名取
URL 尾段 fish_11。fish_10_v_3.swf 部署包存在但无任何配置引用（死资产，
不入库；其 FJ_10_2_2 原版同样永不可见，鱼型 10 无跳跃动画）。fishNPC1.swf
在 nc_addon.php 有引用但**部署包无此文件**（只有 fish_tutorial.jpg），
LocalSwfLoader 报错即原版 404。

## AS3 松散语义译法（本片坑）

- **for-each 循环变量被影子化成 Dynamic**：`for (x in arr)` 里
  `Array<Dynamic>` 的元素型就是 Dynamic——**外层 `var x:PoolFish` 管不
  到循环变量**（新绑定遮蔽），元素上的属性 getter（poolSize/
  animationUrl/fish）动态取 eval 返 null、js 落 undefined（js 上静默
  NaN，比 eval 崩更险）。防：`var typed:Array<T> = cast arr; for (x in
  typed)`（ShopModel「typed 收窄」/FarmLandModel:1288 先例）。本片
  7 处（WaterModel×3/FishAnimationMgr/WaterPool.reset/PoolInfoWindow）。
- **实例 const → static final 后类内 `this.CONST` 要去 this.**：AS3 实例
  常量经 this 取合法，Haxe 静态经实例取编不过（FishMover 12 个、
  WaterController 2 个）。
- **`new Dictionary()` 必须带类型参**：openfl Dictionary 是 @:multiType，
  空 infer 不出底层 map（`Dictionary<Dynamic,Dynamic>` 直接编红）——键值
  实型写全（WaterModel 的 `<Int,Int>`；函数键要对象型，见 UIComponent:24）。
- **AS3 VM 零值默认要显式落**：int/uint→`= 0`、Number→`= Math.NaN`、
  Boolean→`= false`（eval 未赋值是 null、js 是 undefined；HealthMode:11
  先例）。本片 ObjectPool 三计数、FishMover 七 int、WaterPool/
  WaterController/PoolMap/FishInfoTip 各若干。
- **`super.data` → `super.get_data()`**：`(get,set)` 属性经 super 读走
  基类 getter（#36 lessons 证实普通字段形态才被禁），PoolInfoWindow.
  setData 的 `super.data` 照此。
- **`parseFloat(x) as uint`** → `As3.intOf(As3.floatOf(x))`（FishInfoTip
  的 hostId）；AS3 Number 隐式 ToString 落 text → `Std.string(乘积)`。

## 原版死路/怪癖（照抄不修）

- `FishMover.move()`：`Math.sqrt(x*x + **x***x)`（.x 写两遍，y 没进模长）
  —— FishMover.as 原文如此，照抄 + PORT-NOTE。
- `WaterModel.processStealFish`：守卫 `_loc3_ != null` 判空后又在外层
  读 `_loc3_._output`（null 时 NPE 路径照抄）。
- `FishMCPoolObjectMgr.unregister`：`_map[param1]` 拿 **String** 键查
  **Class** 键的 Dictionary（恒 undefined）→ 译 `_loc3_ = null`（可观察
  行为同：双表删完返 null）+ PORT-NOTE。
- `WaterGrayOpen.flag` setter 的 `_loader.removeChild(this._loader)`
  （把自己从自己身上移除，原版怪癖）。
- `WaterPool.findNearPos` 先读 `_pool.numChildren` 后判 `_pool` null。
- `PoolInfoWindow` 的 `onLoaded` 先 `this.graphics.clear()` 再把图标塞
  进**行容器**（清的是窗口自己的 graphics，怪但无害）——照抄。

## 测试前提冲突（#37 implement 报过 NEEDS-TESTS，visit 3 已按 legacy 改测试收口）

- `ModuleWaterTest` 原断言 `onModuleLoadSuccess` 后 `_waterCtrl` 仍
  null——前提是 getClass 在 eval 恒 null。实现后 **FishMover 的
  `_waterPool:WaterPool` 签名**把 WaterPool→WaterController 拖进 eval
  类型表（FishMoverTest 引 FishMover），getClass 变真、构造链进
  initialze→loadFishes，在无 Session 用户的测试环境 NPE。write-tests
  visit 3 改为钉「反射串一字不差解析到真身类」（直接引用类型作编译
  锚），装配成功本身由 web-smoke 覆盖。
- `ObjectPoolTest.test_destroy_then_allocate_rebuilds` 原期望
  destroy+allocate 后 usageCount 归零——ObjectPool.as 的
  destroy(:199-211)/allocate(:213-239) **都不复位 _usageCount**（原版
  借出后 destroy+allocate 计数保留 1；只有 purge(:81) 重置）。同轮
  visit 3 对测试改期望，并修正实现里 purge 的收集判据：`if(!_loc2_.data)`
  收集的是 **data 为 null（=借出中）** 的节点（borrow :179 取走对象时置
  null），不是 data 非空——判据一旦反向，全借出池 purge 会在
  `_loc3_[0]` 取 null 后 `_tail.next` 空引用。
