# 牧场仓库/装饰/升级/任务窗族（mc/view/main/window/{warehouse,diy} + levelup + task，Master2）

牧场（Master2_v_142）的仓库主窗与五卖出窗、装饰主窗与瓦件、升级弹窗、
任务基窗，issue #90 翻译（27 类 ~4.6k 行）。legacy 出处
`decompiled/Master2_v_142/scripts/mc/view/main/window/{warehouse,diy}/`、
`mc/view/main/levelup/`、`mc/view/main/task/`（`spec/modules/pasture.json`
对片子系统条目）。命令层派单（saleMaterial/sale/saleCub/activeItem/
activeHunter/hideHunter 真身）见 [pasture-commands.md](pasture-commands.md)；
窗口框架与 GetCropID 中枢见 [pasture-netdata.md](pasture-netdata.md)；
控件底座（LipiTile2/JerryTabNavigation/NumbericStepper/LipiButton）
见 [pasture-libs.md](pasture-libs.md)；商店族（结构同型参照）见
[pasture-shop.md](pasture-shop.md)。

## 仓库（window/warehouse，11 类）

- **WarehouseWindow**（主窗，500x380，windowName "warehouse"）：三页签
  「动物产品/回收幼仔/材料」。`addedToLayer` 首开只发 getUserCrop、
  `_firstOpen` 翻转后才补 getUserMaterial（材料数据滞后拉取——原版
  时序逐字）；`tabSelect` 0/1/2 分派 getUserCrop/getUserCub/
  getUserMaterial；`sellCropSuccess`/`sellMaterialSuccess` 应答回减
  条目 amount（`post_data.cId` 定位，amount<=0 材料页改走
  getUserMaterial 整表重拉）。
- **三页签瓦件容器**（LipiTile2(FruitItem|CubItem,5,90,98,23,10) 五列
  格）：
  - WarehouseProductTile（动物产品）：childClick 直开 SellCropWindow
    （无 type 分流——产品页全是动物产品）。
  - WarehouseCubsTile（回收幼仔）：childClick 开 SellCubWindow；
    dataList 按 type==9 过滤水晶（**无回落**——滤空即空列，与
    DiyTile 滤空退原列相反）；「全部卖出」开 SellAllCubWin。
  - WarehouseMaterialTile（材料）：childClick **按 data.type==9 分流**
    ——9 开 SellCrystalWindow（水晶）、其余开 SellCropWindow；
    allSellFn 收集非锁 cId 发帖 `repertory&act=saleAll`（isLock 项
    不进数组，join(",")）。
- **条目瓦件**：
  - FruitItem（产品/材料共用条目）：set data 按 type 分流
    materialProxy——"11" 卡片 / "9" wild_drop 水晶 / 其余 "2" 动物
    产品；isLock 规范化四分支（字符串 "2"→数值 0、"1"→1、**首设**走
    GetCropID.idToCardLockStatus 卡表、否则 0——isFirstSetLock 首设后
    翻转，USER_MATERIAL_RELOAD 事件复位 true）；lock||isLock 切
    LockIcon lock/unlock 帧；lv 在时喂 "X级"；isvip=="1" 挂 VipIcon；
    onOver 锁定后缀 `" 已锁定不能卖出"`（前导空格逐字）。
  - CubItem（幼仔条目）：半价语义同 SellCubWindow 族。
- **五卖出窗**（BaseWindow 子类）：
  - SellCropWindow（产品/材料卖出，376 行全片最大）：numChange 按
    `Boolean(data.sprice) && MainData.sPrice` 分流——特价走
    `sprice*num` 否则 `getDataPrice(data)*num`；confirmButtonClick 按
    `type=="11"`（**字符串松等**）分流 saleMaterial/sale；锁态
    （lock||isLock）禁 keyEnter 确认、updateLockStatus 切 LockIcon
    帧+confirmButton 四件同步；onButtonClick 按当前锁态解/加锁分流
    unLockCrop/lockCrop（**cId/type 字符串化传参**）。confirmButtonClick2
    /setTextChange 是原版死码，照译。
  - SellCubWindow（幼仔卖出）：**半价语义
    `int((sprice||price)/2)*num`**——截断在单价上再乘数量（3 件 99
    元的幼仔：int(99/2)=49×3=147，不是 99×3/2=148.5）；
    confirmButtonClick **本窗不发帖**——开 SellCubSureWin 喂
    `{cId, income:int(_form.income.text), num}` + confirmFn=SellSureFn。
  - SellCrystalWindow（水晶卖出）：全价直乘（**无半价无 sprice 无
    MainData 门**——与 SellCropWindow 三差）；confirmButtonClick 走
    WildCommand 独立派单线（不走 mainCommand）；keyEnter 无条件确认。
  - SellCubSureWin（幼仔卖出确认）：发帖 `{type:1,id,num}`——键名
    **id** 非 cId；errorType 三分支 + 404/501 特判；成功面 addMoney
    + reloadUserSeed + getUserCub 连锁 + direction 缺省拼串；
    WControl.close 先于 _confirmFn 调用。
  - SellAllCubWin（全部幼仔卖出）：发帖 `{type:0}`；**无 404/501
    特判**、**不调 _confirmFn**——两处与 SellCubSureWin 的原版差异
    照抄（别「统一」）。

## 装饰 DIY（window/diy，8 类）

- **DiyWindow**（主窗，500x410，DiyWindowTitle2 标题素材，mode=true
  ——**原版 ctor 不写 windowName**）：两页签「装饰/看守员」。
  tabSelect 0/1 分派 getUserItems/getUserHunters；setData 带
  tabSelected 手动补发 UIEvent("JerryTabNavigation.TAB_SELECT") 驱动
  tabSelect（ShopWindow 同型先例——selectedIndex setter 不自发事件）；
  addedToLayer 恒发 getUserItems（不分页签）。
- **DiyTile**（装饰页签）：LipiBox 容器内上下两段——**CurrentDiy**
  （status==1 的当前装扮，构造即写 DiyData.currentDiy=**true**，
  yellowtype>=1 时 setLVDiy(true) 挂 DiySubscript 黄钻角标）+
  **MyDiy**（已购列表，构造即写 currentDiy=**false**——与 CurrentDiy
  互斥，**后 init 者覆盖先者**，DiyItem.used 闸语义依赖构造序）；
  dataList setter 先 tile.removeAll() 再 init 重装两段；yellowtype
  在且==0 过滤，**滤空退而取原列**（与 WarehouseCubsTile 相反）。
- **MyDiy**：LipiTile2(DiyItem,2,240,175,10,5) **双列**——行高公式
  `Math.ceil(len/2)*175`；tileChildClick 按 `status!=1` 走
  mainCommand.activeItem(itemId)（发帖 cgi_active_item，status==1
  当前装扮中点击静默——**只有不等号分支**）；openShopWindow 开
  shop tabSelected=3 + setTimeout(WControl.closeForName,0,"diy")。
  setLVDiy 体空——本段无黄钻角标，接口形式实现。
- **HunterTile**（看守员页签）：tileChildClick 三分支——status!=1
  activeHunter（cgi_active_guard {itemId,action:"active"}）；
  status==1 且 itemValidTime>0 开 ConfirmWindow 文案确认（**点击时
  不发隐藏帖**——confirmFn 闭包 deferred setHide）；否则直 setHide
  （cgi_hide_guard {itemId,action:"hide"}）。
- **DiyItem/HunterItem**：条目瓦件（素材装配面 + CHILD_CLICK 派发）。
- **diy/diy/{IDiy,CurrentDiy,MyDiy}**：IDiy 是接口（setLVDiy 契约）；
  包路径 `mc.view.main.window.diy.diy` 双层 diy 是原版目录结构
  （Diy/ 子目录小写化）逐字保留。

## 升级弹窗（levelup，6 类）

- **LevelUpModule**（模块壳）：ctor 建 LevelUpModel + 挂
  MainData.USER_LEVEL_UP；`__onLevelUp` 按 preLevel/nowLevel 跨度
  **while 循环逐级 new LevelUpWindow(nowLevel--,model)**——连升多级
  时每级各弹一窗（高往低逐窗）；`_loc5_` 原版建有引用未消费
  （弹窗自注册），照抄。
- **LevelUpModel**（数据模型）：DEN/SHED_UPDATE_INFO 窝棚升级等级表
  + NUM 加养数表——**等级表 13 级 vs 加养表只 8 位**：窝
  0,1,4,8,12,16,20,24,30,36,43,51,59 / 棚错开 2,6,10,14,…,64；加养
  窝 2,1,2,1,1,1,1,1 / 棚 3,1,1,1,1,1,1,1——>8 级科研线
  DenShedItemRender 按 `level-8` 拼 "X级科研"不读本表。getPanelURL
  读 config.@url 经 GetCropID.addPrefix（E4X 手译模式——xmlNormalize/
  childNamed/attrStr 类内助手，`if(_loc1_)` XMLList 非空真值判）；
  getYellowURL 恒 "tools.php?mod=vip"；isYellow 读
  host.yellowstatus>=1。
- **LevelUpWindow**：升级祝贺主窗（窝棚命中等级 + 新种子解锁两路
  装配）。initData 先查窝棚表命中 level+1 再查种子；onSeedInfo 按
  cType 4（餐厅菜）/6（限销）/vip 过滤后匹配等级入列（每次应答先
  重置数组）；checkAllReady 按 panel 类三件齐门控。
  **createPanel 的子件接线经 `SymbolClass.afterAttach`（#274
  同族修）**：素材经 MaterialLib→ApplicationDomain 解析到农场
  levelUpUI_v_1 的同一批 @:native 壳类（UpdateBigPanel 等）——
  壳恒非空短路 initUI 的 RSLLoader 等待闸，待绑窗口内裸取子件
  恒 null、链式 addEventListener 静态目标硬崩；接线重放到 attach
  完成即原版时序（逐件判空 + 留痕不抛、closeWin 摘听同判空、
  接线值登记时定型；详注见模块窗 architecture/levelup.md 约定）。
  尾部 `_panelUI.x/y = -width/2,-height/2` 负半宽高居中两行同进
  重放（竞速壳宽高=0 会把面板钉死 0,0 永久错位，#274 review
  round 1 驳回点；就绪路径重放同步执行与原版逐字同位）。
  `Update.denShedPanel`/`Update.denShedRender` 两壳类 #300 已补
  （root 包 UpdateDenShedPanel/UpdateDenShedRender，dceAnchor 同组
  锚入）——此前缺壳是 getMaterial 恒 null 的**确定性**闪退
  （#274 族是竞速、可走可不走）：ONLY_DEN_SHED 形 `_panelUI`
  整块缺位、DEN_SHED_AND_SEEDS 形 render ctor null 链崩。补壳后
  DenShedItemRender ctor 的直调 setData 立即变成 #274 族竞速雷
  （壳态期子件未挂），接线守卫与壳同单落地（见下条）。
- **DenShedItemRender/SeedItemRender**：窝棚/种子条目渲染件（素材
  装配面）；DenShedItemRender 的 num 变化公式按 level<=8 查 NUM 表、
  否则科研线；其 ctor 的 setData 接线经 `SymbolClass.afterAttach`
  重放（#300——Update.denShedRender 壳落地后 getMaterial 出的是
  待绑壳，壳态期裸取 denShedTxt/numChangeTxt 即 #274 族 NPE；
  留痕门 + setData 具名子件逐件判空跳过，Loader 远程图与
  addChild 随重放恰好一次）。
- **AlignUtils**（静态工具族）：align_BOTTOM/TOP/CENTER 三态居中
  （x/y int 截断——`As3.intOf` 向零截断）；scale_TO_Height_D/
  scale_TO_WIDTH_D **只在超限时**按比例缩到目标高/宽，不超限不动。

## 任务窗（task，2 类）

- **Task**（任务条基窗，297 行）：370x260、windowName "TaskWindow"；
  init 按 `_addOperationButton`/`_addCancelButton` 两门各建 LipiButton
  （operation 橙 ButtonOrange 默认 label "接受"、cancel 蓝 ButtonBlue
  默认 "取消"），参数全经 setter 预置（width/height/textColor/
  textSize/textBold/textFont/bgAlpha 八件双套）；双按钮并存时
  `x=(width-两宽-20)*0.5` 居中间距 20、`y=height-高-18`；**addChildCache
  缓冲机制——`taskAddChild` 只入缓存不直接 addChild，init 统一落
  显示树**（init 前调不显示——测试钉点即此）；toCenterPositon 按
  stage 宽高半减自宽高半 Math.floor 居中（**Positon 是原版拼写**）。
- **LevelAndExperience**（等级经验说明窗，Task 子类）：470x290 覆写
  基窗尺寸、titleIMG "LExpTitle"、operationAction=closeWindow（**基窗
  fun 位在 ctor 即被钉子类方法引用**——AS3 构造序语义）、
  operationButtonLabel "确定" 覆写缺省「接受」、addCancelButton=false
  只留单钮；**LevelAndExperienss 素材名拼写逐字照抄**（三 s——原版
  素材名笔误）。

## eval/翻译层面踩过的坑（本片实证）

- **LipiContainer super.addChild 自加地雷排除**（pasture-netdata.md
  「同款地雷未排」条——本片随 #90 排除）：openfl 9.5.2 的
  `addChild` 方法体是一行 `addChildAt(child, numChildren)` **虚拟
  调用**——AVM2 super.addChild 静态绑定直进父类方法体，Haxe super
  只上溯方法体 this 不变，虚拟派发落回本类 addChildAt 覆写
  （LipiContainer 把显示列表接口全重定向进 _contentPane）——init
  第一句即成 `_contentPane.addChildAt(_contentPane,…)` 自加，构造即
  抛 Error #2024（DiyTile 族真构造链全灭）。修法四处统一：
  `super.addChildAt(child, super.numChildren)`——直进父类方法体不
  二次派发、索引取 super.numChildren（本类 get_numChildren 覆写已
  重定向，不能用）= AVM2 尾部追加语义。LipiPanel.hx:99-114 的 #87
  同款修正先例。**所有覆写 addChild/addChildAt 的显示容器类，内部
  自装配都要警惕这个通道**。
- **`const` → `static final` 不守即真空崩**：MyDiy 的
  `private const _height:Number = 175` 初版译成实例 final——eval 测试
  Type.createEmptyInstance 真空壳跳过字段初始化器，读回 null，
  `Math.ceil(len/2)*null` 抛 Invalid operation。CLAUDE.md 翻译规则
  原文即「const → static final」——常量字段真空实例也可读，行为
  等价（AS3 const 本就不再赋值）。
- **init 全链 eval 真空降级闸**：MyDiyTest 在真空壳上直调私有 init
  钉「构造即写 DiyData.currentDiy=false」静态互斥面——currentDiy
  写位先行落位，其后 addDiy 真构造 LipiTile2（LipiContainer 链含
  invalidateDisplayList/素材假定）在真空壳上叠空引用崩。lessons #88
  防法：`#if eval try{…}catch{}` 只包显示装配段，写位在 try 之外
  或 try 内异常点之前落位——生产路径逐字不变（真 ctor 装配链恒
  完整，try/catch 零语义差）。CurrentDiy/FruitItem 同款先例。
- **素材消费 null 闸与预规范化 zip 的分界**（FruitItem 实证）：
  ctor 的 SellLockIcon 素材 zip（getChildByName 再 addChild——生产
  等价推顶 no-op）在素材缺位环境抛 #2007 与 AVM 同语义——**两环境
  同崩属行为一致，不包降级**；测试侧用 MaterialFakes.install() 假域
  注册让符号命中走正常路径。setContent 装载链则相反：eval 无注册
  域+无 stage 属平台差异，`#if eval try/catch` 退化（写位先行）。
  判据：原版同输入下是否也崩——同崩不降级，平台独有才降级。
- **JerryTabNavigation 真空壳写 selectedIndex 必崩**：setter 体连锁
  写 `menu.selectedIndex`/`tabContainer.selectedIndex`——真空壳两
  字段 null（ctor 未跑）。write-tests 直注真空 tabNav 的驱动形态
  对 verbatim 译文不可达——归 write-tests 缺陷族（与 Reflect.field
  读访问器恒 null 同族，见下条）。
- **eval Reflect.field 读 get/set 访问器恒 null（无例外）**：
  `Reflect.field(win, "data")`/`Reflect.field(win, "confirmFn")` 对
  BaseWindow.data、ConfirmWindow.confirmFn 这类 (get,set) 访问器在
  eval 解释器恒返 null——属性无物理字段、eval 不查原型链 getter；
  `implements Dynamic` 在 Haxe 4 不支持，无修正通道。write-tests
  凡用此形态断言「窗收到 data 本体」的用例对任何实现都不可过
  （WarehouseMaterialTileTest/HunterTileTest 中招）。可断言通道只有：
  真类型化后直读访问器（编译期属性通道），或观测 setter 的下游
  副作用（发帖/装配）。
- **Assert.same 对显示对象是深递归伪证**：utest 的 Assert.same 对
  类实例不做引用同一性短路、逐字段深递归——`Assert.same(x, x)` 同
  一对象与自身比，对象图含 NumbericStepper 即必失败
  （`rightButton.__iterators[addedToStage][0]` 位置报错）。#89 review
  已驳回过的坑（PreviewBackWindowTest.hx:30 记录）。显示对象同一性
  断言只能用 `Assert.equals`（引用相等）。
- **MaterialLoaderProxy.showBg 素材链 eval 不可达**：setContent→
  showBg 的 `_bg` 来自 getMaterial("MaterialLoading")——纯 swf 素材
  符号，eval 恒 null、原文无守卫（生产素材恒在）。凡 confirm 链
  上构造真窗 + set_data 进 setContent 的用例在 eval 必崩——属
  write-tests 驱动设计缺陷（只探了 ctor 未探 setContent 链），
  ShopSeedWindow 族先例是断言目标绕开素材装配面。

## 卖出协议面（命令层接头）

| 路径 | 命令 | CGI |
|---|---|---|
| 材料卖出 type"11" | mainCommand.saleMaterial(cId,number) | cgi saleMaterial |
| 产品卖出 其他 | mainCommand.sale(cId,num) | cgi sale |
| 幼仔卖出确认 | mainCommand 经 SellSureFn | cgi_sale_cub{type:1,id,num} |
| 全部幼仔卖出 | 同上族 | cgi_sale_cub{type:0} |
| 水晶卖出 | WildCommand.saleCrystal(id,num) | sell_crystal{id,num}（独立派单线） |
| 材料全卖 | mainCommand | repertory&act=saleAll{cIds:"1,3"} |
| 装饰激活 | mainCommand.activeItem(itemId) | cgi_active_item{itemId} |
| 看守员激活 | mainCommand.activeHunter(itemId) | cgi_active_guard{itemId,action:"active"} |
| 看守员隐藏 | mainCommand.hideHunter(itemId) | cgi_hide_guard{itemId,action:"hide"} |
| 解锁/加锁 | mainCommand.unLockCrop/lockCrop(cId,type) | 字符串化传参 |
