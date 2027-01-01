# 商店（shop_v_7 功能 swf：module.shop）

商店主窗与全部买入窗。#35 整片翻译，`decompiled shop_v_7/scripts/`，
25 类见 `spec/modules/farm-shop-ui.json`；模块壳 ModuleShop 是 main3 侧
翻译（issue #29），反射接入点在 `ModuleShop.onModuleLoadSuccess`。

## 拉起链与 DCE 锚

`ModuleShop.onModuleLoadSuccess` → `Utils.getClass("module.shop.ShopController")`
→ `Type.createInstance` + `.module = this` + `.initialze()`（反射字符串
一字不差）。`module.shop.ShopController` 编译期零引用——**必须**靠
`SymbolClass.dceAnchor` 的 #35 段锚住（零引用类不进产物，@:keep 也救不了，
LandTile 先例）；锚住后 html5 的 `ApplicationDomain.hasDefinition` 即真，
装配链走通。eval 仍无锚（表本身 `#if !eval`，别把锚弄进 eval），但
#327 起验收测试 `BuySeedWindowContentTest` 引真身 BuySeedWindow，类经
`_parent:ShopView → m_controller:ShopController` 类型闭包进 eval 类型
表，getClass 在 eval 也解析成功——`ModuleShopTest` 的反射接入点已照
#37 `ModuleWaterTest` 同款改钉「反射串解析到真身类」（旧用例 ID 保留
只留壳语义，成功钉在新用例，见文末 #327 条）。
`MSG_SHOW_SHOP`（可带
`{tabIndex}`）开窗并按页签懒加载；`MSG_SHOW_BUY_DOG_FOOD`/
`MSG_SHOW_BUY_SEED` 直开对应买入窗。

## 类与职责

- `ShopController`：app 三入口 + model 十事件装配。`view`/`model` 访问器
  自持（base Controller 的 m_view/m_model 是 Dynamic）；成功回包的
  `updateHostAccount`/`DATA_BUY_ITEM_ADD`/飘字提示全在这层。
- `ShopView`：BaseWindow 主窗。TabBar 五/六页签（种子/鱼苗/道具/装饰/
  广告（按 `host.level >= snsAdAllowLvl` 门控）/合作专区（按
  `adSeedTabOpen=="1"` 门控）），`EVENT_SHOP_DATA_LOADED/FAILED/LOADING`
  按 data.index 路由到页；瓦片点击按 target 类型分派到六个买入窗。
  鱼苗页素材由 `loadFishUIRes` 经 `CommonData.rslManager.requestFile`
  （`getSecondUrl("water_ui")`）按需拉。
- `ShopModel`：六页数据源 + 六个买（seed/fish/tool/diy/inGame/unlockFish）
  + `__buyType`/`__exp` 装配。mod 走 CommandDefs 中央映射。
- 六页（`module/shop/widgets/`）：`ShopSeedsPage/FishPage/ItemsPage/DiyPage/
  AdvertisementPage/AdSeedsPage`（BasePage/TileList 形态）+ 瓦件
  `CropItem/CropItemVip/ToolItem/DiyItem/FishItem/AdvertisementItem`。
- 六买入窗：`BuySeedWindow/BuyAdSeedWindow/BuyFishWindow/BuyItemWindow/
  BuyDiyWindow/UnlockFishWindow`——共享超类 BaseWindow（ADDED_TO_STAGE →
  `init → createView → addedToLayer` 序）。
- **道具页数据链**（#322 补全）：`gettools` 回包经 `ItemsDataParser`（
  main3 侧，`framework/net/parsers/`）反射构造 `entities.Item`——
  构造器调 `importObject` 逐键解析（`_shortage` 读 `saleOut` 不读
  `shortage`），另有 `importFromCache` 下划线键缓存通道（AdItem 同款
  双通道）。`new Item(null)` 的两处手工构造（DogFoodWindow/
  UIController.onGetDogValidTime）依赖 AS3 类型默认值——int 0/Boolean
  false 全部显式初始化（eval 上 Haxe 未初始化是 null）。道具图标素材
  是 GetCropID._toolList 反射查名族（Fertilizer_v_7 + weapon1-7 宿主），
  shim/锚/覆盖门见 [assets.md](assets.md) 道具/武器符号族节。
- `common/view/MaterialProxyBig`：买入窗左侧大图代理
  （MaterialProxy BIG 形态，issue #35 补）。

## 元宝付款（#468：网页付款页的游戏内等价物）

**原版链**（元宝扣款不在游戏里）：商店道具/装饰（ShopModel.buyToolInGame/
buyDIYInGame）、红/黑/金土地升级、飞机各入口先走两步验价——`mod=cgi_farm_shop_verify`
（CMD_BUY_PRECHECK）→ `mod=cgi_farm_shop_pay`（CMD_BUY_INGAME_BUY）——回
`code:1` + `url_params`（cgi_farm_shop_pay.php:84 回显九字段：
`pay.php?app=353&ai=…&itemId=…&itemNum=…&itemType=…&payType=…&shopType=…&vip=…&buy_fb=…`；
黄金土地走 `mod=price_goods`、同形字段藏在回包 `url` 里），客户端交给
`QzoneJSAPI.getInGamePay` → 原版宿主分支把它转给网页 JS 弹付款页
（`source/core/pay.php` + `view/qf_default/pay/pay.htm` 的 iframe，
c1.js:1040 `SwfAppLib.pay.showBuy`）——**用户在页上点「确定」才真正扣款**：
pay.php?go_pay=1 按 app==353 分支表拼 `payitem`（shopType 2→20000+itemId、
3→30000、4/7→40000、10→100000、12→120000、13→130000、24→240000、
46→460000，尾缀 `-<itemNum>`，pay.php:74-143）生成
`mync.php?mod=gb_buy&payitem=…`（pay.php:146-149），gb_buy.php 扣元宝、回
包成功后经 `window.callbackBuy` → `setBoughtRes({ret:'ok'})`（c1.js:1043-
1051）回调进游戏，各入口继续原流程（商店派 EVENT_BUY_TOOL_SUCCESS/
EVENT_BUY_DIY_SUCCESS __buyType 3、红/黑土地派 MSG_PLAY_UPGRADE_RED_LAND）。

**翻译侧原版为什么静默**：QQOutlets.available 恒 false（no-qzone-jsapi
偏差）→ getInGamePay 的宿主分支永不执行、点「用元宝购买」无事发生
（#468 现象）。付款页是部署包自己的功能、不经过 QQ，被一起关掉了。

**新出口（#468，游戏内确认窗）**：`shim.InGamePayRuntime`（接线层）+
`shim.InGamePayModel`（纯逻辑核，单测 `test/shim/InGamePayModelTest.hx`
钉死）+ `QzoneJSAPI.getInGamePay` 非宿主分支一行接线——翻译类唯一动到
的就是这个 else 分支；QQOutlets.available 不变，其他 QQ 出口不变。五个
调用方一次接通：ShopModel.hx:769（商店道具/狗/狗粮/鱼食/装饰）、
FarmApplication.hx:798/:863（红/黑土地）、FarmLandModel.hx:379（飞机——
shopType 14 不在 pay.php 分支表，按错误提示「系统出错啦，请刷新以后
重试！」落地不静默）、RedUpWindow.hx:1010（黄金土地）。偏差候选「元宝
付款页改为游戏内确认窗」，待人登记 spec/deviations.json。

**窗与文案**（全部照原版出处，判定序裁决见 InGamePayModel 类头）：确认
窗走 `Consts.WINDOW_NAME_CONFIRM`（参数写法同 FarmApplication.upgradeLand：
`{"text":…, "title":…, "confirmFn":…}`）——标题「购买道具」（c1.js:1072），
正文两行：`您共需支付 N 元宝`（pay.htm:23）＋ VIP 行「您是VIP用户，已享受
8折优惠。」/「成为VIP用户，可以享受8折优惠。」（pay.php:35-36）；元宝不够
「您的元宝不够！」（pay.php:44，严格小于判定）；buy_fb==0 与不支持的
shopType「系统出错啦，请刷新以后重试！」（pay.php:40，适用面扩到两处是
issue 裁决——pay.php 自身因第二道 if 覆盖最终文案其实是「您的元宝不够！」，
以 issue 为准）。点取消什么都不发生。

**gb_buy 接线**（细节裁决全在 InGamePayRuntime 类头，此处只留要点）：
cmd 号自取 468（issue 号，原版客户端从不发这个 mod、CommandDefs 无此
常量）经原版自己的 `ServerServices.registerCmd`（ServerServices.as:309-328）
挂进 m_cmdMap，翻译类零改动；请求走 `NetHelper.sendRequest`（POST，登录态
farmKey/farmTime/uIdx 由 Protocol.encodeForHttp 附带）——mync.php 的鉴权
因此过。成功/失败回调**同体**：gb_buy 成功回包 code:0 在 decodeResult 走
错误 VO（m_extra＝整只回包），html5 上 JS 宽松相等把它送进成功回调、
eval 送进失败回调，onReply 只认载荷形状、不依赖落哪个回调。成败判定：
成功＝回包含 tId（装饰 itemId）；扣掉的元宝在 fb/FB 字段（狗/装饰大写
FB、其余小写 fb，负数原样）；失败文字取 msg（code:50 形状）否则
direction（code:0 只有 direction 形状——狗的成功回包也带非空 direction
「购买成功。」，**不能拿 direction 非空判失败**）；传输层失败三形状
（超时/断网 RequestNetError、非 JSON ReponseError、null）统一提示
「网络异常，请重新打开商店核对元宝」。

**防重复扣款**（issue 硬需求，等价物对照在 InGamePayRuntime 类头）：
一次确认至多一次请求——per-model `_sent` 一经置位永不清（超时后服务器
侧可能已扣款，重发即重复扣款，补救文案指向重开商店而非重试）；等待回复
期间新交易静默忽略（c1.js:1041 `!urlParam || SwfAppLib.pay.buyDlg` 守门
的等价物）；发送口在途位再拒一次重入。不自动重试是默认而非接线：
HttpOperationEx 的 reload 重发规则全仓默认关闭、NetHelper.reSendRequest
两处调用各自由触发请求自身的回包驱动，没有路径会重发 gb_buy。

**成功三步**（顺序照 issue，理由见 InGamePayRuntime 类头）：先
`Session.updateHostAccount(0, 0, fbDelta)` 第三参更新元宝显示（负数原样
传、夹回 0 由 Session 自理，先例 ShopController.hx:120-121——商店
__buyType 3 的成功分支自身两样都不做，所以都归出口做）→ 原成功回调以
`{ret:"ok"}` 调（setBoughtRes 载荷形状）→ 弹「购买成功」（
WINDOW_NAME_ALERT + ALERT_TYPE_SUCCESS）。

**eval 安全**：`Session.host` 空判先于 registerOnce（eval 单测直驱
ShopModel 回调的用例 ShopModelTest:1205 走到这里时宿主未装配，静默返回
——但单测间单例状态持久，CardsGameModelTest/LevelUpWindowTest 设过 host
后仍可能非空：之后链上 registerCmd/parseUrlParams/windowFor 全纯逻辑
eval 安全，开窗经 app() → NetHelper.theApp 在 eval 恒 null → no-op，
eval 全程无窗无网）。牧场侧另有同形直连（mc/control/MainCommand.
onInGamePreCheckSuccess 直调 `QQOutlets.call("SwfAppLib.pay.showBuy",…)`，
不经 getInGamePay）——同样静默无果，不在本单接线面，属后续跟进项。

## 符号与素材（无新库声明）

全走 SymbolClass 垫片（根包 shim 类 + `dceAnchor` #35 段）：
`ShopSeedForm/ShopToolForm/ShopDiyForm`（买入窗右侧说明面板，**farmui_
full_v_40**）、`ItemBg/ItemBgRed/ItemBgBlack`（瓦片底板）、`ButtonOrange/
ButtonBlue`、`SeedTypeBtnSelectedSkin/SeedTypeVipBtnSelectedSkin`、
`VipSeedIcon/ShopNewMarkIcon`、`ShopFoodMarkIcon/RestaurantMarkIcon/
ShopSuperMarketIcon/ActivityMarkIcon`、`SteperSkin`（原版拼写就少一个 p）、
`ShopTabNewIcon`；鱼苗角标 `FishUnlock/FishLocked/FishUnlockBg` 在
**water_ui_v_0**。`BuyItemWindow` 对 `SteperSkin` 是直 new（其余窗经
getMaterial 反射）——两者都已锚。

## 瓦片图标延迟：何时等、何时不等（#450 所有者批准偏离）

原版瓦片（`CropItem`/`CropItemVip` 写死 1000、`FishItem` 同）拿到数据后
**无条件**挂 1000ms `FrameTimer` 定时器才去 `setContent`——Flash 时代要
联网取图，快速滚动时不想为一闪而过的格子连发请求；等的时候显示「加载中」。
移植版种子/鱼苗图打包在安装包里、图库载入一次后常驻内存（`src/` 无卸载
图库的调用），等没有意义——所有者点名批准偏离（issue #450，偏差候选
「图标已就绪时跳过 1 秒延迟」）：

- **符号已绑过时间轴 → 不等**：`set_data` 里排定时器之前先查
  `SymbolClass.isSymbolReady(...)`，就绪则当场调原回调（`delaySetCrop`），
  不挂定时器、画面不闪「加载中」（`setContent` 同帧 `hideLoading`）。
- **未就绪 → 保持原版的延迟与占位**：首张图仍等满 1 秒，行为逐字不变。
- 符号名与 `MaterialProxy.setContent` 的取用同名（种子
  `Settings.getSeedName(id)` = `Crop_<id>_Seed`、鱼苗 `getFishName` =
  `Fish_<id>`）；鱼苗符号 `Fish_<n>` 宿主是 `fish_seed_<NN>` 库，**按符号名
  记账查询，不拼库名**（名与库 id 不总是一致）。
- **判就绪只能用 `SymbolClass.isSymbolReady`，不能用
  `RSLManager.getClass`/`hasDefinition`**：符号 shim 类编译期即注册进类型
  图（dceAnchor 全族锚住 + @:keep），getClass 恒命中**不代表**图已载入
  （deviations 候选 symbolclass-pending-shell；`SymbolClass.hx` 类头同述）。
  就绪账记在 `SymbolClass` 内：`attach` 里 `library.bind` 返回 true 之后、
  「已挂时间轴」早退分支、以及 `bindAny` 的经库实例化早退（`Assets.
  getMovieClip` 首实例化的唯一记录点）。账本只进不出——图库常驻，一旦
  就绪恒就绪。

## AS3 松散语义译法（本片最密的坑）

- **`__buyType == 0`（Dynamic，"0" 字串与 Int 混写——原版即如此）**：AS3
  宽松等值 `"0" == 0` 为 true；静态目标直 `==` 因类型先行判不等会漏分支。
  统一 `As3.floatOf(x) == n`（toNumber 强转后比）。`x > 0` 的 Dynamic
  比较同理用 floatOf。
- **Int 字段判 `== true`/`!= true`**（`_isFood` 等默认 -1）：As3.truthy 会
  把 -1 当真——AS3 `-1 == true` 是 false，**照 `== 1`/`!= 1` 译**。
- **`x as int`**（服务端回包字段）：`As3.intOf`；`parseInt(x)` 是
  Float，落 Int 参数包 Std.int。
- **super 当值传**（`addButton(…, super.close)`、`addEventListener(CLICK,
  super.onClose)`）：Haxe 传不了 super 调用 → 具名私有包装方法 + PORT-NOTE
  （BuyDiyWindow.onSuperCloseClick、BuyItemWindow.onCancelClick）。
- **`setTimeout(f, ms, rest…)` + 零参处理器读 `arguments[0]`**：闭包在
  setTimeout 调用点捕获实参，转发进具名参量方法（ShopView.
  onSendToURLTimeout）。
- **`arguments.callee` 自摘除监听**：具名局部闭包自引用
  （ShopController.showBuySeedEx 的 onLoadedOnce）。
- **`cropTime(id)` 已补全**（#327，GetCropID.as:725-737 逐句——id "0"/
  查无作物返回 ""，否则该行 `cropGrow` 原样；此前是 stub 恒 ""，种子
  详情页缺「季作物/成熟时间」两行的根因）。`cropGrow` 是 `theApp.model.
  getData("crops")` 配置条目的数据字段（`getCropByID` 反射读，`GetCropID.
  as:267-287`）——dyn-access 门分流判「数据载荷读」，但 `cropGrow` 不是
  openfl 存取器属性、本就不进扫描面（门只扫 DisplayObject/TextField
  存取器名），零命中零登记。split 后越界下标仍须 `As3.arrAt` +
  `As3.intSub`（null→NaN→0，等于 AS3 undefined 语义），别裸读 `_loc4_[4]`。
  另两调用方核对：`BuyAdSeedWindow.hx:157`（广告种子窗同模板）、
  `FarmLandModel.hx:430`（QQBrowser 闹钟链 `split(",")[4]` 取成熟周期
  秒数，原版 FarmLandModel.as:487 逐字一致——cropTime 真值后 `_loc9_`
  从 0 变真值，黄土地 `bitmap==2` 打 8 折取整 10 分钟边界的行为随真值
  恢复，与原版一致）。
- **原版的 null 解引用路径也是行为**：ShopController.onUnlockFishSuccess
  的水晶分支（`xml.crystal.info.(@id==…).@name`）与 UnlockFishWindow.
  onMaterialCrystalOver 的同一查询——E4X 按仓库先例（FarmLite/
  FarmApplication/Settings/ConfigMerger）等价遍历 haxe.Xml。两处**不是
  死代码**：cgi_fish_unlock.php:35 成功回包恒含 crystal_id/crystal_num
  （分支每次解锁成功都进），fishtype.php 有 10 条 show=1 且水晶需求为正
  的鱼苗（悬停即进查询），而 BeastAPI.iniData 全 main3 无赋值点（仅
  IGameAPI 声明 + 自身 setter）恒 null——原版两处都在 `xml.crystal`
  抛 TypeError：悬停水晶无提示、解锁成功无飘字/引导/刷新。移植不加
  null 守卫、在 null 上同点抛错（ShopController/UnlockFishWindow 类头
  + BeastAPI.hx 三处 PORT-NOTE）。
- **openfl 派发器对监听器异常的路由与 Flash 不同（平台级）**：Flash 里
  监听器抛错沿用户栈解退，ShopModel.as:135 派发后的 loadFishInfo(true)
  被跳过；openfl html5（uncaught-error 默认开）在 EventDispatcher 内
  catch → `stage.__handleError`（日志）后正常返回，loadFishInfo 照跑。
  影响一切监听器异常，不属本片可补偿的翻译差异（编译 define 在
  Project.xml，受保护）——已列 deviations 候选待人工裁决。

## 已知偏差/待裁决

- **[所有者批准偏离，issue #325] CropItem/FishItem 重入清标**：原版
  两个瓦片的标记/绿标/锁角标只加不删（原版自身缺陷），TileList 滚出
  写 null 清掉 1000ms 定时器后 1 秒内滚回同 data 重写，`_loaded` 门
  不满足 → 装配段整段重跑，绿标向右排成一串（绿标内 TextField 默认宽
  100 撑宽瓦片，新标 `x=this.width-36` 落更右）、锁角标原位叠加。偏离
  修法（两文件 PORT-NOTE）：装配段开头先摘上一轮标记并清空引用——
  CropItem 新增私有 `_markIcon` 追踪标记（`addGreenIcon` 覆盖 `_icon`
  后只剩绿标引用，两轨才能都摘）；FishItem 摘 `_lockIcon`。首次显示
  路径引用皆 null、空摘不动作，首显画面不变；`_loaded` 置真后的早退
  门保持原样。TileList 不写回不同 data 对象给同一瓦片实例（rebuild
  整批重建 itemRenderer、layout 对 null 槽位新建），所以只需防同 data
  重入。**ToolItem/CropItemVip 核对为不受影响**：ToolItem 早退门是
  `param1 == null || param1 == _item`（无 `_loaded` 条件），滚出滚回
  整链都被门挡住，「已售完」Label 不可能重复；CropItemVip 的 set_data
  不加任何显示子件（VipSeedIcon 只在构造器挂一次）。
- **[deviations 候选] openfl 派发器吞监听器异常**（ShopController.
  onUnlockFishSuccess 水晶分支触发）：原版 Flash 里监听器抛错沿用户栈
  解退，ShopModel.as:135 派发后的 `loadFishInfo(true)` 被跳过；openfl
  html5 在 EventDispatcher 内 catch → `stage.__handleError`（仅日志），
  loadFishInfo 照跑、鱼苗页会刷新。监听器内部行为（抛错点、飘字/引导
  不执行）已照译一致；差异仅在派发器边界，编译 define 在受保护的
  Project.xml，本片无法消除——待人工裁决是否入 deviations.json。
- `AddButtonWindow.init/toCenterPositon` 是 #35 补译段（BuyDiyWindow 的
  `super.init()` 直落）；`addButton`（winButton）本体仍属 qui 窗口片 stub
  恒返 null——BuyDiyWindow 的 `_btnConfirm.enabled` 是**休眠 NPE**
  （setData 只在 `_yellowlevel<4 && _fb==0 && 金币不足` 组合才摸它），
  后续模块依赖。
- ExternalInterface/sendToURL → shim.QQOutlets（available 恒 false，
  deviations qqoutlets-shim 族）。
- approved 测试 `ShopModelTest.test_onTransactionError_dispatch_table`
  曾自相矛盾（:1169/:1170 期望 1，:1128-1147 循环又钉 2）——已按 NEEDS-TESTS
  报告在 write-tests 轮把期望改为 2（ShopModel.as:905/:910 对
  CMD_BUY_FISHS||CMD_UNLOCK_SHOP_FISH、CMD_BUY_TOOLS||CMD_BUY_TOOLS_VIP
  各两分支派发同一事件，未知 cmdID 不派发），现已一致。
- **[write-tests 轮改 approved 期望，#327]** approved 测试
  `ModuleShopTest.test_shell_name_report_id_and_reflection_null_branch`
  的前提被本单验收测试杀死（lessons #37「getClass 恒 null」条当年点名
  shop 是下一个）：`BuySeedWindowContentTest` 引真身 BuySeedWindow，类型
  闭包（`_parent:ShopView → m_controller:ShopController`）把控制器类拖进
  eval 类型表，getClass 变真（0fa62ccb 实现未动一行、:41 的 isNull 即红
  ——前提死亡铁证；实测装配链 createInstance → initialze → new ShopView
  在 eval 跑通不崩，红的是断言不是崩溃）。三选一裁决**选 1「改钉反射
  成功分支」**，按 write-tests 阶段规则落地为「旧 ID + 新用例」两半：
  旧 ID 保留（junit 基线要求旧 ID 留在报告里且在 base 上照样绿——本单
  attempt 1 曾整用例改名钉成功，verify 以「旧 ID 缺席报告」驳回），只摘
  死断言（连同只为产出断言状态的 onModuleLoadSuccess 调用），壳语义
  name/reportID 原样；成功分支另立新用例
  `test_onModuleLoadSuccess_reflects_real_shop_controller`——直接引用
  类型作编译锚（eval 上 dceAnchor 表 `#if !eval` 不进 eval，类靠断言
  自身的类型引用进类型表，不依赖 BuySeedWindowContentTest 的存在），钉
  ModuleShop.as:47 反射串 ↔ 真身类；装配链不留在单测跑（`new ShopView`
  是显示树构造，html5 真行为由 web-smoke 覆盖）。不选 2（只删断言行、
  不立新用例）：壳语义保住但反射接入点在 eval 失去唯一单测锚。不选 3
  （换姊妹模块钉失败分支）：失败分支对 shop 已是死前提（类恒在 eval
  类型表、html5 有 dceAnchor），它在 `ModuleWarehouseTest:39-40`/
  `ModuleDecorateTest:39` 仍活着并被钉（现绿），shop 侧该钉的是 #35
  真身解析这个真行为。null 控制器不崩面不受影响（onNetRequestStopped
  在第三用例）。
