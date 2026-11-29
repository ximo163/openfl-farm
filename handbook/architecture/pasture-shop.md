# 牧场商店窗族（mc/view/main/window/shop，Master2）

牧场（Master2_v_142）的商店主窗与四买入窗 + 条目瓦件，issue #89 翻译
（18 类全量充真身，4950 行）。legacy 出处
`decompiled/Master2_v_142/scripts/mc/view/main/window/shop/`（
`spec/modules/pasture.json` 商店子系统条目）。命令层派单（buySeed/
buyTool/buyDiy/verifyQBRequest/verifyCFTRequest 真身）见
[pasture-commands.md](pasture-commands.md)；窗口框架（WControl/
WindowClassLib/BaseWindow）与 GetCropID URL 中枢见
[pasture-netdata.md](pasture-netdata.md)；控件底座（LipiButton/
NumbericStepper/JerryTabNavigation/LipiTile2/RadioButton/RadioGroup）
见 [pasture-libs.md](pasture-libs.md)。

## 结构与职责

- **ShopWindow**（主窗，500x440，windowName "shop"）：四页签
  （幼仔/食物/道具/装饰）JerryTabNavigation 容器。`tabSelect` 按页签
  派 seedCommand.getSeedInfo / toolCommand.getToolsInfo /
  tinCommand.getTinsInfo / diyCommand.getDiyInfo；应答经
  TinItemsData/seedType 事件回流，`seedInfo` 按 mainData.seedType 四路
  过滤（vipAnimal/limitSales/normal/restaurant——cType 4 是餐厅菜，
  与普通幼仔互补过滤）。`set_data` 带 tabSelected 时手动补发
  UIEvent("JerryTabNavigation.TAB_SELECT") 驱动 tabSelect（原版如此，
  JerryTabNavigation 的 selectedIndex setter 不自发事件）。
- **四个买入窗**（BaseWindow 子类，各自 windowName）：
  - ShopSeedWindow（幼仔，500x408）：窝/棚容量门禁
    （GetCropID.getHouse + MainData.getAnimalNum）、等级/金币不足
    errorText 居中、限销（cType==6）走 LimitSaleCommand.verifyPrice、
    七夕/中秋配对 cId 的 hostId 奇偶/末位门禁、叫声图标 SoundIcon/
    SoundIcon2（idToSound==1 门控，播放链见下「叫声」节）。
  - ShopTinWindow（道具，445x328）：formatDetailText 按 p/qd/y 合成
    金币价/元宝价明细（p!=0 金币行 + 金币不足门禁；p==0 元宝普通+
    VIP 特惠+节省三行）；setprice 非空（看守员月卡）走 rbtnBuy1/2/3
    电台三档（1/6/12 个月）；useQdBuy 的 confirmWin 文本在 setprice
    分支只写单价不乘数量（原版潜伏 bug，照译）。
  - ShopToolWindow（食物/饲料，465x310）：牧草 cap
    （MAX_FOOD=1000 - animalFood）、halfMoneyText 半价的 `/2` 是
    Number 除法（37.5 不进位）、cb「全部放入饲料机」选中时
    buyTool→farmCommand.addFood 通路。
  - ShopDiyWindow（装饰，500x355）：四电台（VIP免费/金币买/元宝买/
    财付通买）分派 diyByYellowLvl/useGoldBuy/useFbBuy/useCFTBuy；
    viewBg 预览开 PreviewBackWindow + 隐本窗 + preview(data)。
- **条目瓦件**（LipiListChild 子类 + LipiTile2 容器）：CropItem/
  TinItem/ToolItem/ShopDiyItem 是条目（材质图标 + 名称 + 价格行 +
  CHILD_CLICK 派发），ShopSeedTile/ShopTinTile/ShopToolTile/ShopDiyTile
  是容器（5 列 90x98 格，dataList setter 喂 LipiTile2，loadingVisible/
  errText 透传 DataLoading）。ShopTinTile 独有 groupSeeds 双缓存：
  appid==353（驱赶武器）与常规道具分两组，radioG「常规道具/武器」
  切换。
- **ErrorText**：红字错误条（ErrorTips 素材锚点，MaterialFakes 测试
  替身注入 anchorErrorTips）。**PreviewBackWindow**：装饰预览的返回
  窗（closeHandler/confirmButtonClick 都经 backShop 关窗链 +
  ViewEvent("showWindow") 通知 ShopDiyWindow 复显——DiyWindow ctor
  订阅的 "showWindow" 即此）。

## 买入协议面（命令层接头）

| 路径 | 命令 | CGI/验价 |
|---|---|---|
| 幼仔普通 | mainCommand.buySeed(cId,number,isFull) | cgi_buy_animal{cId,number,isFull} |
| 幼仔限销 | LimitSaleCommand.verifyPrice(payitem,"1") | 限销验价 |
| 食物 tId!=1 | mainCommand.buyTool(tId,number,type,false,…) | cgi_buy_tool{tId,number} |
| 牧草 tId==1 无 cb | 同上 tId=1 | cgi_buy_food{tId,foodnum} |
| 牧草 tId==1 有 cb | buyTool→farmCommand.addFood | cgi_feed_food{foodnum,type} |
| 道具金币 p!=0 | tinCommand.buyTool(id,num,t,false,n,price,win) | cgi_buy_tool / t106→cgi_buy_guard |
| 道具元宝 p==0 | tinCommand.verifyQBRequest(...) | verifyRequest 验价（payitem 三段式） |
| 道具财付通 | mainCommand.verifyCFTRequest(id,n,t,num,appid) | appid353→cgi_farm_shop_verify 否则验价 |
| 装饰金币 | mainCommand.buyDiy(itemId,skin,msg,false) | cgi_buy_item{itemId,skinBool,msgBool,yellow=0} |
| 装饰黄钻免费 | buyDiy(…,0,"",0,true) | cgi_buy_item yellow=1 |
| 装饰元宝 | diyCommand.verifyQBRequest(itemId,6,true,name,price,win,exp) | verifyRequest 验价 |
| 装饰财付通 | mainCommand.verifyCFTRequest(itemId,itemName,6,1) | verifyRequest 验价 |

验价 payitem 三段式：`type*10000+id + "-" + number + "-" + name`
（装饰 type 固定 6：itemId 321 → "60321-1-喷泉"）。

## 原版怪癖/潜伏 bug（照译，deviations 候选）

- **ShopDiyWindow `set data` override 不调 setData**（:276-279 只
  `super.data = param1`）——与 ShopTinWindow/ShopToolWindow 的
  set_data+setData 模式不同：装饰窗的数据填充只在 init 里跑一次，
  data 后写不触发重填。原版如此。
- **`_loc6_._yellowstatus`**（setRadioButton :408）：host 无此键，
  读取恒 undefined、黄钻覆盖分支是死代码。原版笔误，照译。
- **useQdBuy setprice 分支确认文本不乘数量**（ShopTinWindow：`_loc4_`
  重写只插 `_loc3_` 单价）——看守员月卡确认框显示单价而非总价。照译。
- **useCFTBuy/cftBuyThing 的 yellow 价格计算后未用**（两窗同型）：
  `_loc3_`/`_loc2_` 算出 YFBPrice/FBPrice 后无任何消费点。死代码照译。
- **getCftPrice Tin 有尾 toFixed(2)、Diy 无**：Diy 版
  `param1*0.88*0.1 → toFixed(3) → substr 去末位 → *param2` 直接返回
  （22.722×2 走出 4.0 的进位路径）；Tin 版多一步 toFixed(2) 收尾。
  两版**不一样**是原版事实，别「统一」。
- **OpenControl.open("tool") || true**（ShopWindow.tabSelect 页签 1）：
  恒真死门，照译。
- **directionText「您的元宝不足。」死分支**（ShopDiyWindow.
  setRadioButton）：`_loc5_` 声明后从不置 true，元宝不足文案永不可
  达。照译。
- **diamondPriceText 缺开标签**（ShopToolWindow）：`"" + … + "</b>
  </font> 元宝 (节省 …"` 开头无 `<b>`/`<font>` 开标签——原版 HTML
  笔误，逐字保留。ShopDiyItem 同款 `<font/>` 自闭合笔误同例。

## eval/翻译层面踩过的坑（本片实证）

- **Dynamic 接收者读 get/set 属性恒 null**（lessons #8/#88 已记，
  本片在 ShopSeedTile.checkAnimal 又踩）：`_loc2_:Object` 在 AVM 是
  动态全见，直译 `var _loc2_:Dynamic` 后 `_loc2_.host` 在 eval 读回
  null（getter 对 Dynamic 裸读不可见）——MainData.host 是 get/set 对。
  译法：接收者收型为真类（`var _loc2_:MainData`）走编译期属性通道，
  语义与 AVM 动态一致。
- **AS3 `var x:int` 赋值截断**：numChange 族 `_loc2_:int =
  price * get_num` 先截断再插值（"300" 不带小数）；但 `_loc2_ / 2`
  是 Number 除法保留分数（37.5）。`As3.intOf` 只包赋值点，不包除法。
- **NumbericStepper.get_num 是 Dynamic 属性**：写 0 读回 1
  （min_num=1 clamp）；Int 算术要 `As3.intOf(stepper.get_num)`。
- **RadioGroup.selectedTarget 是对象同一性**：测试注入真 RadioButton
  经 `radioGroup.selectedTarget = win.rbtnX` 驱动；翻译里比较照抄
  `==` 即可（DisplayObject 引用相等）。
- **素材表单（`getMaterial("ShopSeedForm")` 等）的 x/y 与具名子件三
  律**（implement round 4 复审驳回实证，probe 复核）：
  ① x/y/width 是 openfl 真属性——`Reflect.setField(form,"x",225)`
  写入无效（eval 实证写后 x 仍 0、Reflect 读回 null），整窗渲染在
  原点错位；必须 `cast(form, DisplayObject).x = 225`。
  ② `form["level"]` 这类时间轴具名子件 `Reflect.field` 恒 null——
  走 `As3.childOf`（getChildByName 兜底），否则整块子件处理逻辑成
  死代码（等级占位替换块曾整段失效）。
  ③ 子件的 x/y/width 读取同样要 cast 后类型化读——`Reflect.field`
  对 getter 属性读回 null。
- **服务端 JSON 数值直赋 `TextField.text` 抛 Unexpected value**：
  qf_jsonCode 编码的 price/FBPrice/p/qd/setprice[].money 是无引号
  整数；AS3 TextField.text 赋值隐式 toString，Haxe setter 严型拒绝
  数值（eval 实证 `Unexpected value 20000, expected instance`——
  条目一 set_data 就崩）。译法：`Std.string(Reflect.field(...))`。
  拼接进 htmlText 的数值键不受影响（`"a" + v` 在 Haxe 对 Dynamic
  v 走字符串拼接，与 AVM 一致）——只有**直接赋值**需要包。
- **`getAnimalNum(house1,…)` 的 house1/house2 运行时是 String**：
  MainCommand.as:1469/1473 明确 `String(...)` 赋值，原版靠 AVM
  Number 形参隐式数值化；Haxe 直传字符串进 Float 形参——比较
  `"3">=3` 为 false、`"3"+2` 变拼接 "32"，窝棚四档温馨提示容量
  全错。译法：调用点 `As3.floatOf(Reflect.field(host,"house1"))`
  先转再传（MainCommand.hx:1012/ShopSeedWindow/ShopSeedTile 三处
  同防线，漏一处即驳回级）。

## 叫声素材链（本片入库、播放不在本片）

- ShopSeedWindow.onSoundClick/2 按 cId 拼
  `main/sound/animal/<1|2>/s<cId>.swf` 经 shim.LocalSwfLoader 加载
  （PORT-NOTE(load-swf)：`new Loader()` → LocalSwfLoader，CLAUDE.md
  加载链映射；attempt 1 直译裸 Loader 走 404 网络路径，attempt 2 修），
  COMPLETE 后 `MaterialLib.push(applicationDomain)` 并取 `Sound_1_<cId>`/
  `Sound_2_<cId>` 符号 `as Sound` 播放（playSound/playSound2 照译，
  含 push/play 通道；独立播放实现归 #86 R12 结论，本片不新增）。
- 配置 mc_data.php `sound="1"` 共 34 动物；部署包实有 59 件（缺
  1+2/s1010、2/s1027、1+2/s1497-1499 十件——原版同样 404 缺口，
  deviations 候选）。单文件是 IDE stub 级 ABC（192B 零交互关键词）
  + DefineSound 纯音效资产，swf-audit 非 LEAK。
- **跨声道文件名撞名**（1/s1001.swf 与 2/s1001.swf 同名）：libraries.xml
  按 `snd1_`/`snd2_` 声道前缀消歧登记（diy/board 的 `board_` 先例），
  LocalSwfLoader.libraryIdForUrl 按 URL 的 `sound/animal/<1|2>/` 段
  同款映射——loader 规则与 libraries.xml id 必须同 commit 一起改，
  render-gate 反查 libraries.xml 行缺一条都是「错误」级（attempt 1 把
  2/ 声道 29 件整列漏登 + 库 id 撞名后声明覆盖先声明，CI web-build
  红在这；attempt 2 立前缀规则修复）。
- **渲染/时间轴基线**（render-gate.md「清单加了资产要记得跑基线子集
  重建」）：入库新资产后跑
  `node tools/RenderGate.mjs --update-baseline --only <子串>`——本片
  跑了 sound/animal（288 拍点）+ farmui2_v_44（1675）+ commonui_v_12
  （371）三段子集重建，增量纯加、旧键不动。不跑的后果：CI 双闸红在
  「缺基线/没有 library 行」上（attempt 1 的教训）。
- farmui2_v_44 的 SpecialFeedEnd/SpecialFeedCanEnd 两剪辑末帧帧脚本
  stop+gotoAndStop(1)+removeChild——脚本驱动播放头的诚实红（farmui1
  同型），已按裁决流登记 tools/tools/GateExemptions.hx（T3 豁免）。

## 素材宿主

- **farmui2_v_44.swf**（mc_main.php:22 moduleList）：SoundIcon/
  SoundIcon2/DiyLine/Tool_<t>_<id> 道具图族。**commonui_v_12.swf**
  （mc_main.php:23）：ShopSeedForm/ShopToolForm 表单。两库带交互
  关键词 ABC，属 swf-code-baseline「source/core/module/mc/main/*」
  牧场批次族在册件——本片只按素材库消费视觉符号，反编译/翻译归
  牧场批次专项。
- 表单内时间轴具名子件（time2/time/price/cropName/amount/consum/
  cycle/productPrice/house/diyName/diyDetail）经 `As3.childOf` 取出
  + cast TextField 写文本（scan_dyn_writes 禁令的标准分流）。
- jpg/png 商店图标（farm/animal/a\<cId\>b.jpg、farm/VipAnimal/*、
  farm/hunter/h_\<id\>.jpg、farm/diy/z1_*_shop.jpg）非 swf，运行期
  URL 加载，不入库（spec 的 in_inventory=false 条目）。
