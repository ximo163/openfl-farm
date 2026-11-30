# 牧场场景装配与工具/背包条（mc/view/farm 场景族 + packBar + 工具窗/工具栏，Master2）

牧场（Master2_v_142）的场景装配片，issue #92 翻译（29 类 ~6.3k 行）。
legacy 出处 `decompiled/Master2_v_142/scripts/mc/view/farm/` 场景类、
`mc/view/farm/packBar/`、`mc/view/main/window/tool/`。动物/地块件族见
[pasture-animals-land.md](pasture-animals-land.md)（动物游走状态机、
Pasturelands 地块容器、悬停提示三件套——本片消费它们的
FarmOperateFloating/Fly）；科研所族（UpdataDen 升级链的数据源
ResearchModel/HouseStatus）见 [pasture-research.md](pasture-research.md)；
光标/底座见 [pasture-cursor.md](pasture-cursor.md) /
[pasture-libs.md](pasture-libs.md)；哨音工具的 CGI 应答分派见
[pasture-commands.md](pasture-commands.md)。

## 场景装配族（farm 根 10 类）

- **DiyScene**（1273 行，最大件）：牧场 DIY 场景总装——窝棚 hit 区
  （两个手画矩形 Sprite 当点击/悬停热区，几何 -25,-30,220,200 与
  -10,-50,220,200，落位 149,189/648,221）、扩建/回收按钮
  （Point(170,310)/Point(780,309)）、背景镜像（BitmapData(1000,768,
  true,16777215) scaleX -1 x 10）。`opaqueBackground = 1`：原版赋
  true 被 uint 强转 1（PORT-NOTE 在类内）。要点：
  - `onComp` 的窝/棚按钮进度：8/13 级两阈分派 showKuoJian/
    showShengJi/showManJi(Wo|Peng)；UpdataW2/P2 的 endtime 扫描
    极性是 `serverTime >= endtime → 就绪=false`（**不寻常的反向极性，
    原文如此照抄**，就绪判已到期为 false）。
  - `reclaimPay` 的 ≥8 升级分支：UpdataDen 开窗、`pic1/pic2` 帧名
    `"up_w" + (houseLevel||1)` / `"up_p" + houseLevel`（houseLevel==0
    的棚走 null）；<8 扩建分支走 UpgradeWindow（「扩建第N级」数组
    逐字）。钱/级三不足文案与 validateCode/IOError/httpStatus/
    timeOut/session 错误分流全原文。
  - `iniLevels()`/`iniVerifyRequest()` 私有助手：E4X levels 元素文本
    parseInt、postUrl.@verifyRequest 属性——模式同
    ResearchModel/ResearchController。
  - `speak()` 的 `cast(p1, MaoPaoFlag).talkInfo` 强转写——根包
    MaoPaoFlag 是真类（MPScene 同款先例）；`showWoAnimation`/
    `showPengAnimaiton`（**Animaiton 拼写原文**）的 setTimeout 闭包
    包裹形态。`_loc19_/_loc20_/_loc21_` 死变量照留。
  - 测试钉死私有 `getAnimalNum` 档位表**与 MainData.getAnimalNum
    不同**（窝 (2|0)→2 否则 1、棚 0→3 否则 1、default 2）——两个
    表并存不是笔误，各依其原文。
- **WhistleManager**（580 行）：哨子动画与提示排序。quirks：case-4
  落空贯穿（fallthrough 原文）、sortFunction 同 cId 返回 1（非 0）、
  initPos 空阵型**照译 AVM2 崩溃语义**（`param1[0].startX` 对
  undefined 读属性 → 显式抛 openfl.errors.TypeError 中断 start()，
  ProfileLog 先例；空阵型生产可达——好友设阵过闸后只数漂移、访客
  onViewWhistle 不带校验直调，PORT-NOTE 在类内）。
- **InsectScene**（377 行）：蚊子场景。要点：
  - `onAddFly` 的 Cursor_Fly 闸 + **5px 拖拽判**（按下位与抬起位
    差 ≥5 即弃）+ maxFly/leftFly 上限（CursorArrow 回置）+ 8 只
    满员两面文案 + `_currentCount % 2` 奇偶交替落点 _pos1/_pos2；
    Fly/FlyDead 落位都补 `LocalData.rollCollection.scrollRect` 偏移。
  - `onClick` 的 Cursor_Flapper 拍蚊：`flyData.num <= mynum &&
    mynum != 0` 护证闸「证据不能毁灭」浮出即返；`_post1Num/2Num`
    上界封（不超过 flyNum1/2）、**满额即时 onTimer 冲刷**（不等地
    1 秒表）；onTimer 批量 addFly/killFly 发帖、三项全零摘监听置
    null timer 自收表。
  - `killInsect` 的 HelpAdd 素材 `num.text`——时间轴具名文本子件，
    As3.childOf 取出强转 TextField（具名子件分流）。
  - `farmOperate` 的 `new FarmOperateFloating(farmOperate["me"])`——
    **me 布尔直进 Number 时长参**（true→1ms、false→0 不赋值保
    1000 默认），原文 quirks。
  - FlyContent 双件 ctor **只建不入树**——setCount 按 flyNum1/2
    管显隐（>0 gotoAndStop(帧号)、==0 摘出）。
  - **cpp 注意**：`x.filters = <Array<Dynamic>>` 赋值在 cpp 上数组
    不变性报 BitmapFilter 错——滤镜数组赋站点统一 `cast`（#92 实测
    3 处，scan_cpp_typer 抓出，eval 全绿）。
- **BBScene**（180 行）：便便场景。`index/num` 动态属性走 ClipProps
  侧表；clearBBPos 命中件 play+滤镜+摘三监听（totalBB 时 num 清零）；
  setCount 随机散点 x 300+random*420 / y 380+random*200。
- **RollCollection**（244 行）：横向滚动容器。**width/height 覆写为
  私有存储**（初值 100/100）——滚动窗口尺寸由外部 set 驱动不再随
  内容涨；scrollRect = (left,top,width,height) 随拖拽回写。
  onMouseMove 的 buttonDown && !useDrag 双闸拖拽，边界钳要求
  内容实尺（getRealitySize 子件 x+width 极大值）≤ max 分量。
  onMouseDown 的 CursorTool type==9 放养链：窝棚满员文案——
  **「您的棚已经住满哦！”」感叹号后多一个全角右引号是原文
  quirks 照抄**；house2==0 文案「对不起，您需要先盖棚。」覆写
  前文案（同分支内顺序如此）。
- **AniScene/MPScene**（107/56 行）：动画容器与气泡场景薄片。
- **UpgradeWindow**（236 行）vs **UpdataDen**（387 行）：**两个不同
  的升级窗别混**——UpgradeWindow 是 <8 级扩建窗（pic 恒 .jpg、
  箭图 y195、confirmFn() 无参回调）；UpdataDen 是 ≥8 级升级窗
  （金币/元宝 RadioButton 双通道、箭图 y150、iscold==1 翻倍价先弹
  ConfirmWindow 再 confirmFn(GOLD_BUY/QD_BUY) 带参回调）。UpdataDen
  要点：
  - `setRaidoStyle`（**Raido 拼写原文**）的 textDefaultFormat/
    textDisabledFormat/textSelectedFormat 三格式源自**共享同一个
    底件字段的两个 getter**——先调者赢，8947848 灰格式永不生效
    （原文 bug 照抄不拆字段）。
  - pic1 名 `substr(indexOf("_")+2)` 数值 ≤8 走 .jpg 否则 .png，
    pic2 恒 .png——与 UpgradeWindow 的恒 .jpg 不同。trace 调试句
    原文照留。
  - confirmButton 用 **LipiButton 的 `enable`**（单词不是 enabled）；
    RadioButton 的禁用用 **UIComponent 的 `enabled`**——同文件两
    个访问器名并存，照原文写位。
- **ToolBar**（402 行）：工具条。`farmOperate` 的 switch 只有
  "package" 一个 case——其他 type 走空对象后 null deref（原文如此）；
  `_loc5_` 由 void 返回函数赋值恒 undefined（AVM2 语义照抄）。

## 食物/背包条（packBar 4 类）

- **PackBar**（602 行）：物品包条。要点：
  - 双页签 normal/tool 过滤：normal 留 type "4"/"9"，tool 留
    typeP==1 或 type "12"/"7"/"10"/"2"；**while 数组真值迭代遇洞
    （null 槽位）即停**——不是 length 循环（测试钉死）。
  - `childClick` 的 type "4" && tId "40" → SelectWindow（牧草窗）
    否则 "4"/"7"/"9" → CursorTool 参数光标；锁定文案 type "7"
    「只能在自己牧场使用」/"9"「只能放入自己牧场」/"2"「请在活
    动界面使用」，den/shed 锁 "12"。
  - `selectMuCao` → FarmCommand.addFood(intOf(amount))——addFood
    的 uId 取 **currentUserId（牧场主）** 非 host，PHP
    cgi_feed_food.php 确认 uId 是目标牧场主（赠送语义）；nick 才是
    host.userName。write-tests attempt-1 曾按 host 望文生义断错 uId，
    visit-4 已改回 currentUserId（极性出处的证据链在 PackBarTest
    `test_selectMuCao_posts_feed_food` 注释里，后续测试别再翻案）。
  - `onUseAnimalCub` 的数量递减 + 归零 splice + dataProvider 重赋
    保滚动位，然后逐瓦 `_loc7_.data = _loc7_.data` **自赋值触发
    刷新**（原文如此）。
  - `showCloseBtnTips` 的 2012-07-26 有效期是**过期死分支**（照译）。
- **SelectWindow**（415 行）：牧草数量窗。me 与非 me 两形态：me
  「请选择给自己添加牧草的数量」/非 me 「请选择赠送给【
  currentUser.userName】的牧草数量」——**host=操作者、
  currentUser=牧场主**的极性出处分证。步进封顶 me 还受饲料余量；
  amount==0 归零灰化滤镜矩阵 0.3/0.7/0.11 逐字；**购买钮显隐两写
  一压**（先按分支显、末 `amount!=0` 无条件压隐——净效果只在
  amount==0 显，原文如此不合并）；饲料丰足门（animalFood ==
  MAX_FOOD 锁双键「饲料丰足，无需添加。」）。
- **BuyFoodWindow**（260 行）：高价购买牧草窗。**windowName =
  "selectWindow" 是从 SelectWindow 复制粘贴的原文 bug**（照抄）；
  buyButton 装配链在原文里就是死的（永不挂树）。
- **PackItem**（217 行）：背包条目瓦件。childClick 重派发
  CHILD_CLICK 事件携带 data——**MouseEvent 派发在 openfl 需要先
  有 `__transform`**（Type.createEmptyInstance 跳过初始化器导致
  矩阵 null，dispatchEvent 算 stageX 先崩——测试 fixture 必须注入
  `Reflect.setField(item, "__transform", new Matrix())`，
  ToolsPackTest 先例；PackItemTest 首版漏注入，visit-4 已补）。

## 工具窗/工具栏

- **WhistleToolWindow**（400 行）：哨子购买/预览窗。viewButtonClick
  开 CancelViewWindow 预览——`startX = stage.stageWidth - 360` 是
  headless 无 stage 的潜在崩点（原文如此，未测分支）。
- **CancelViewWindow**（108 行）：预览取消窗——cancelButtonClick
  派 WindowEvent(CLOSE) 带 window=this。
- 同包 **QuickShootWindow 不在本片**：拍照确认窗，spec 归
  activities 模块快照片（spec/modules/activities.json:1033），
  #88 命令层期立的签名面 stub 仍在（src/mc/view/main/window/
  tool/QuickShootWindow.hx），快照片充真身时消掉。
- **ToolsPack**（250 行）：道具包弹出条。
- **Tool_* 小件**（13 件）：工具按钮族，ToolBase 基类。`tipText`
  等动态属性走 ClipProps 侧表。spec 清单外两个跨切依赖同包：
  **Tool_Camera 充了真身**（AS3 体只有 getMaterial("CameraButton")
  + addChild 两句，ToolsPack.as:50 引用），**Tool_Wild 留签名面
  stub**（ctor/actived 的野兽图标换装链归 activities 模块的
  wild 片——spec/modules/activities.json 收了 mc.view.common.
  Tool_Wild，pasture.json 不收；ToolBar.as:52/:331 编译引用要
  签名。stub 在 src/mc/view/common/Tool_Wild.hx，throw 体不是
  遗留垃圾——wild 片充真身时连带消掉）。

## 本片通用约定与坑

- **Float 遮蔽**：`mc.view.main.floating.Float` 与 Haxe 内建 Float
  撞名——一律不 import、调用点全限定
  `mc.view.main.floating.Float.open(...)`（全片 5 处先例）。
- **EventRecorder 常量按需要进 stub**：mcloader 的 EventRecorder 是
  编译 stub（空体，no-qq-telemetry 偏差下出口本就不发），新翻译片
  用到的常量行**逐字从 mcloader 反编译搬进 stub** 并注行号出处——
  #92 加了 DENSHED_UPDATEBUTTON/PGVID_UPDATEDENSHED（DiyScene）与
  DENSHED_DOUBLEINPRICE(_SURE)/PGVID_DOUBLE_IN_PRICE(_SURE)
  （UpdataDen）。
- **数据对象键访问一律 Reflect.field/setField**：`data["text"]`/
  `flyData.num`/`insectExp["addExp"]` 等——cpp 上 Dynamic 字符串键
  下标是编译错（`obj["key"]` 裸写 cpp typer 必红，#92 InsectScene
  一处漏网被抓）；eval 容忍但语义同通道。
- **scan_dyn_writes 的文件级变量名碰撞误报**：扫描器按文件全局收
  集 Dynamic 变量名——同名 `_loc2_/_loc3_` 在文件内**任一**函数是
  Dynamic 来源，其他函数里同名**类型确定**的局部写也命中。本片
  25 处命中全部是这类误报（接收者实为 Sprite/ResearchModel/
  WindowEvent/TipEvent/FarmOperateFloating 类型，写有真访问器）。
  triage 时逐行核接收者声明行，别按命中数估工作量。
- **滤镜数组赋值 cpp 崩**：见 InsectScene 条——`cast` 在赋值点，
  不改数组声明类型（AS3 Array 异质，rollOverFilter 声明保持
  Array<Dynamic> 原文形态）。
- **DataLoading ctor 不可构造**：`new DataLoading()` 在 eval 必崩
  （getMaterial("DataLoading") 无根包绑定类）——SelectWindow/
  BuyFoodWindow 等的字段初始化器内嵌 `new DataLoading()`，测试想
  触达它们的 ctor 链必须有 MaterialFakes 锚点。#92 的修法（visit-4
  定稿）：test root 平放假面 `test/DataLoading.hx`（空 MovieClip，
  MaterialLib 假域按字面名解析）+ MaterialFakes 名单登记——测试
  只断言开窗事件，不涉加载动画时间轴，假面不进 src/。
