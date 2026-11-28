# 牧场命令分派层（mc.control 命令族，Master2）

牧场（Master2_v_142）的 CGI 应答分派与业务命令层，issue #88 翻译（8 类：
MainCommand/FarmCommand/TinItemCommand/ToolCommand/DiyItemCommand/
DonateAnimalCommand/ModuleManager/TaskCommand；Command/ViewControl/Version
为 #87 既有）。legacy 出处 `decompiled/Master2_v_142/scripts/mc/control/`。
网络底座（FRequest/RequestManager）与数据单例（MainData/ToolData）见
[pasture-netdata.md](pasture-netdata.md)；本页只管**命令层怎么拼、哪些
坑是命令层特有的**。

## 结构与职责

- **MainCommand**（原版 4461 行，全项目最大单类，181 方法全量）：牧场
  业务命令总集。三类内容：(1) CGI 应答回调 `xxxFn(param1)`——param1 是
  应答 JSON 解出的 Dynamic，逐键 Reflect 取用后写 MainData/ToolData/
  ResearchModel 或弹窗；(2) 主动命令（buySeedFn/saleFn/checkParade/
  setParade 等）；(3) 静态面（getModule2Url 的 E4X 配置解析、浮窗三件套
  floatWindow/getFloatTip/getFloatTipActivity/getFloatTipHunter）。
  ctor 起 Timer(1000) 驱动 timerHandler 的动物生长步进——**帧率无关的
  秒级 tick，逐字照抄，别改时间驱动之外的形态**。
- **FarmCommand**（1469 行）：动物操作命令——useTools/ShengChan/ShouHuo/
  feedFood 等。多数方法 `mainData.animalData[param1]` **按下标**取动物
  （见下「serial vs 下标」节）。
- **TinItemCommand/ToolCommand/DiyItemCommand/DonateAnimalCommand/
  TaskCommand**：各管一个物品/动作域的 CGI 拼参+应答处理，形态同
  MainCommand 的 xxxFn。
- **ModuleManager**：模块装载状态机（farm↔牧场切换、模块 loaded 分派）。

命令族**不持有显示树**——视觉副作用全经 WindowEvent（WControl 开窗）、
PopUpManager 浮窗、或对 MainData 字段赋值后由视图层监听 ModelEvent 驱动。
单测只钉「应答→状态/事件/弹窗参数」的纯逻辑面。

## serial vs 下标：animalData 的双重键控（命令层最容易译错处）

- **写入侧**：`MainData.animalData` 的 setter（MainData.as:1093-1133，
  字节码实证）把应答数组**按每项的 `serial` 字段重键**进一个新的 40 槽
  null 预填数组——槽位 = serial。生产后端 `mync.php` 保证
  `serial => ($key+1)`，即 serial 本来就是 1 基槽号，重键后 serial==槽位。
- **读取侧**：FarmCommand 的 useTools/ShengChan/ShouHuo 等用
  `this.mainData.animalData[param1]`（FarmCommand.as:192/:666/:1196）
  **按下标直取**；上游调用方（Pasturelands.as:222/:225/:250 等）传的
  param1 是 `(animal).data["serial"]`——因为 serial==槽位，下标取到的
  就是该动物。**两侧靠生产 serial==slot 的不变量咬合**，命令层本身不做
  serial→slot 的映射。
- 缺 serial 键的条目**仍进槽**（AS3 `undefined != 0` 为真）——setter 不
  因此跳过，字节码实证，照抄。
- **写测试 fixture 时必须让 serial==预期槽位**（如想让 animalData[1] 有
  动物，条目的 serial 就得是 1），否则 setter 重键后 fixture 动物落到
  serial 槽、下标 1 是 null——这是 #88 write-tests 一批 fixture 的实际
  缺陷形态（详见 implement 阶段的 NEEDS-TESTS 回执）。

## 浮窗三件套与 eval 无 stage 的降级

getFloatTip/getFloatTipActivity/getFloatTipHunter 用
`Assets.getMovieClip` 取 FloatingWindowBg/FloatingWindowBg2 素材
（Master2_v_142.swf 自导出符号，swf.xml:354/:7021）拼浮窗，
floatWindow 经 PopUpManager.addPopUp 弹出。生产素材恒在（模块装载后），
但**无头 eval 测试环境既没有素材应用域也没有 stage**：

- 素材缺位时 `addChild(null)` 会抛 Error #2007——三个 tip 构建器对
  `addChild`/素材宽高写加了 `if (_loc4_ != null)` 闸，标
  `// PORT-NOTE:（素材缺位容忍）`。生产路径素材恒在、逐字不变。
- PopUpManager 假定 Flash stage 恒在（FarmStage.hx:220 init 注入
  `_stage`），eval 的 `Lib.current.stage` 为 null——弹出/收尾的
  addPopUp/removePopUp 用 `shim.PopupHost.available`（探测
  `Lib.current.stage` 非空）作门，无宿主时跳过纯视觉弹出、不动命令
  逻辑态。**宿主探测集中在 shim.PopupHost**，不进翻译类本体
  （PopUpManager 是共享真身，原版无 null-stage 概念）。

## Dynamic 键访问纪律

命令层几乎全是「应答 JSON → Dynamic 取键」的代码。翻译规则实例：

- `param1["key"]` → `Reflect.field(param1, "key")`；写键 →
  `Reflect.setField`。**`As3.arrayIndex` 只用于 uint 字符串键**（"0"/"1"…
  的下标语义），普通字符串键（如 requestTime 的 "type"）用它恒返 null——
  implement 期实际踩过（requestNum 把 `requestTime["type"]` 误译成
  arrayIndex，Null Access；修为 Reflect.field）。对象动态键访问一律
  Reflect.field。
- 应答里的数值/字符串双形态比较用 `As3.eqString`；`!= undefined` 判键
  存在用 `As3.hasProp`（hasField && != null 的完整语义见 lessons #8）。
- 原文 `!x`/`Boolean(x)` 作用在 Dynamic 上（如 TaskCommand 的
  `!param1.task`）→ `!As3.truthy(x)`：裸 `!` 在 js/eval 恰与 AS3 真值
  同构（js 真值集与 AS3 相同）、cpp 不保证，统一走 truthy 通道
  （As3.hx 头注释即此规则），不裸写。
- 浮窗文案 `or(alert, direction)` 形态：`cgi_feed_food.php` 的 type-1
  应答**恒有 alert 键**（:105）、type-0 有 direction 键（:66）——生产
  不会两键皆缺；fixture 缺两键时 floatWindow(null) 崩溃是**忠于原版**
  的行为（AS3 undefined.indexOf 同样抛），不是实现 bug。

## E4X 手工翻译

getModule2Url 等读 xml.php 配置的 E4X 表达式（`data.postUrl.@verifyRequest`）
手工译成 xmlNormalize/childNamed/attrStr 助手（MainCommand 文件尾私有静态）。
beast 配置同理走 beastXmlAttr。遇到新 E4X 表达式时复用这三个助手，别再造
解析变体。

## 排序的非三路比较器与不稳定序

friendSort/cropSortBylv/cropSortBycId 是原版**非三路**比较器（返回值不
严格 -1/0/1）；appendActivityItems 用 sortOn(NUMERIC|DESCENDING)——AS3
sortOn 文档明示**不稳定**，相等 sortIndex 的键序原版就不保证。eval 的
Array.sort 对相等键会反转。**凡测试对相等键断言稳定顺序，都是过度规定
原版不保证的行为**（#88 write-tests 的 test_appendActivityItems 即此形态）——
不是实现要修的。

## 不能破坏的约定

- **行号锚**：每个方法头上注释 `// XxxCommand.as:<行>` 指回反编译原文——
  review/验收靠它逐字对。行序保持原文件顺序。
- **原版 bug 照抄**：addReward 的 eType-7 键名（{exp:eNum} 而非
  {addExp:eNum}）、clearChatFn 的 hasProp("160925") 幻数、getUserCubFn 的
  eqString(tId,"40") && type==4 松比较——逐字保留，偏差不「顺手修」。
- **ctor 的 Timer 必须 start**：MainCommand ctor 里 Timer(1000)+
  timerHandler+start 是动物生长驱动，漏 start 整个生长静默死亡。
- 应答回调里 money 取负（saleFn/buySeedFn/buyFoodFn 的
  `Reflect.setField(param1,"money",-As3.floatOf(...))`）是**正成本线上
  格式、客户端取反**的协议约定——别当成 bug 翻正。
