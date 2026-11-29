# 科研所族（mc/view/farm/research，Master2）

牧场（Master2_v_142）科研所的模型/主窗/买入窗/控制器与零散件，
issue #91 翻译（8 类 ~3.1k 行；包名 `Research`→`research` 小写化是
spec/deviations 既有偏差）。legacy 出处
`decompiled/Master2_v_142/scripts/mc/view/farm/Research/`。数据层
（MainData 容量档位、INI xml 配置）见
[pasture-netdata.md](pasture-netdata.md)；窗件底座（BaseWindow/
LipiButton/MaterialProxyBig）见 [pasture-libs.md](pasture-libs.md)；
动物/地块消费侧（ProductInfo 的 house 分支读 HouseStatus）见
[pasture-animals-land.md](pasture-animals-land.md)。

## ResearchModel（620 行，单例 `gi()`）

- **数据中枢**：`_animaldate`（科研动物表）/MyHG（沙漏数）/
  HouseStatus（窝棚升级状态串 den/shed）。`getAniamlDate`（原文拼写
  照抄）未缓存走 `cgi_get_animals {op:1}` postRequest2，缓存直派
  DENSHED_RESEARCH_ANIMAL。
- **endTimeDate** 三档时间格式化：小时段 h+"小时"；分钟段
  **ceil 双裹进位**（60 进位零垫 "h小时mm分"）；默认 h:mm:ss
  h 不垫 m/s 零垫——逐字照抄，各档边界是测试钉点。
- **getAnimalNeedTime** = `int(param1/60/60)`——**两次整除串联**
  不是 /3600（浮点路径不同，照抄）。
- **canGetDen/ShedAnimal**：`endtime!=0 && serverTime>=endtime`；
  isDen/ShedCanShouhuo 扫槽循环；isDen/ShedUpdateToTop 是
  DenShedLevel **==13** 顶格判。
- **setHGNum**：循环匹配 tId 累加 amount、==0 时先派 `_0` 事件
  **再 break**、NUM 事件**恒派**（循环外）——事件顺序是钉点。
- **openFirstBox** 首开条件：`expToGrade>=int(INI levels)` &&
  >=24 && house1<=8 && house2<=8 → postRequest2
  `cgi_fetch_strategy_rules {bitpos:12}`。
- **getAnimalHandler 的怪癖**：errorType 分支先 recordErrorEvent
  **然后恒走 recordSueecssEvent**（原文如此——错误也按成功派，
  照抄）；`_animaldate = new Array().concat(param1)` 浅拷。
- **fr 懒回填**：`fr = FRequest.getInstance()` 原文写字段初始化器，
  createEmptyInstance 真空实例上跳过——useHourGlass/pastureResearch
  等每个发帖点 `if(this.fr==null) this.fr=FRequest.getInstance()`
  （PORT-NOTE 先例，别「统一收进 ctor」）。

## ResearchWin（1370 行，全族最大）

- **setTimeDown**：槽位时间递减经 ClipProps 侧表读写（素材剪辑
  动态属性 lastTime/timeTxt/setTime）——10→9 直减、1→0 到零
  **不关窗**、0 恒 0 不再减是测试钉点。
- **getHourGlassFn** 三桶排序：按 gi() **单例** MyHG 数分
  可速/可研/缺三档（排序语义逐字）。
- **pastureResearchBackFn**：den 槽回填 animalid 是 **STRING
  "1100"**（非数值——应答串型直存）；money 扣减 50000-16899
  全程浮点；errorType 分支 floatWindow "繁忙" 提示。
- **useHourGlassHandler**：需要 `_theBox` 带具名 "doing" 子件
  （As3.childOf 通道）；重写槽位 endtime=lastTime+1800（半小时
  加速）、myhg 递减 2→1；沙漏耗尽（<=0）**不减不派**。
- **reclaimPay**（槽位赎回三段）：success 走 nextMc.GoldBuyBtn
  具名子件链写 needs；validateCode 静默（无提示）；IOError
  alertWindow "请求超时，稍后再试"——逐字。
- **FrameTimer/setInterval**：定时链走 FrameTimer（非
  As3.setTimeout——两处通道分工见 pasture-netdata）；测试直调
  setTimeDown 不走真表，clearInterval(null) 必须安全。

## ResearchController（103 行）

- **verifyQBRequest**（358 字节码位）：url 取 INI postUrl.
  @verifyRequest；reclaimType 映射 **3||1→15、4||2→16 余 0**；
  payitem 格式 `` `档*10000+1+"-"+1+"-租用槽位"` ``（字符串拼
  接逐字——"150001-1-租用槽位" 形态）。
- **reclaimType 分流**：diyBuyVerifyFn 的 code 分支
  `{code:1,postValue}+open` 直通 / errorType 包
  `{code:0,errorType,direction:errorContent}`；returnFn 恒行；
  open=="1" → repay 帖 `cgi_pasture_shop_pay {payType:1}` +
  inGameBuyType "UpdateHireSlot" + itemType=postValue.type。
- **shouComplete** 委托 gi()（模型侧事件转发）。

## ResearchAnimalWin/FirstOpen/Product/ShouH（零散件）

- **ResearchAnimalWin**（421 行，科研买入窗）：initBuyNumber 的
  **双闸**结构——`errorText.text==""` 为空才进校验写错文案
  （已有错文不覆写是钉点）；canNotBuy **只写 cropPrice.text="0"**
  不动其他件。implement 期三个平台通道（全部 PORT-NOTE 在码）：
  - **MainData 类型化读位**：原文 `_loc1_:Object` 读经 AS3 动态
    分派照样命中属性 getter；Haxe Dynamic 接收者读 `.host` 走反射、
    eval 上私有 get_host 不在实例字段表**返 null**（探针实测——
    host.exp 全 null、等级闸恒触发）——落 `MainData` 类型化是语义
    等价通道（ShopSeedWindow.hx:552 同款先例）。教训：**MData/
    MainData 上的属性读任何时候都不许走 Dynamic 接收者**。
  - **width 初值回填**：LipiUIComponent `_width=100` 初始化器与
    ctor `width=510` 在 createEmptyInstance 真空实例上双跳过——
    eval 上 `this.width` 是 null，`width - errorText.width` 抛
    Invalid operation（null - n）。initBuyNumber 顶懒回填 510
    （生产 ctor 值——不是字段初始化器 100，因为生产路径 ctor 必
    覆写；Dynamic 读经 null 判避开 cpp Float==null 编译红）。
  - **eval 退化分段**：setData 的 ResearchMsgForm 素材装配段与
    initBuyNumber 之后的具名子件文本填充段各包 `#if eval try/catch`
    （SellCubSureWin 同款）；initBuyNumber 本体是纯逻辑**不包**——
    位置照抄在装配段之后、退化段之外，eval 上照常到达。
- **ResearchFirstOpen**（65 行首开引导）：E4X `INI.data.updataDen.
  @firstOpen/@shareImg` 手译 iniUpdataDenAttr（Document 穿透 →
  elementsNamed 取首 → get 属性，缺失落 ""）；`String(...)` 只在
  firstOpen 侧有、shareImg 侧原文裸传 XMLList——两边落 Haxe 都是
  String 无差。closeBtn/shareBtn 具名子件经 childOf 取出 cast
  MovieClip 挂监听。
- **ResearchProduct**（84 行产物条目）：content 声明即初始化
  `new MovieClip()`；stop/play/gotoAndPlay/gotoAndStop 四覆写直通
  content（签名 `param1:Dynamic, param2:String=null`，ProductContainer
  先例）；`endY = int(壳y-70)` int 截断走 As3.intOf。
- **ResearchShouH**（66 行收获连播）：`_animalID:int` 零值补 `=0`；
  ctor 即播首只 x=random*30、Timer(1000) 逐只添播 x=random*100——
  两档 random 系数不同是钉点。**scanner 坑**：`new ResearchProduct(
  Reflect.field(...),...)` 实参内联会把类型化接收者误判进
  scan_dyn_writes（ASSIGN_PRODUCER 启发式无类型信息）——hoist 实参
  进类型化本地变量再传，语义零差、扫描归位。
- ResearchEvent（53 行事件常量类）——形态小件，逐字照译无特坑。

## 本族特有的坑

- **ClipProps 侧表是科研窗件的强制通道**：researchingAry 槽件上的
  lastTime/timeTxt/setTime 全是 AS3 动态属性——读写都走
  `shim.ClipProps.set/get`，scan_dyn_writes 命中的裸写一律驳回。
- **具名子件链深**：nextMc.GoldBuyBtn、_theBox 的 "doing"、doTxt、
  sec、info、growBar 全是素材时间轴具名子件——`As3.childOf` 取出
  后按真类型/ClipProps 分流，eval 的 MovieClip 动态反射拿不到
  子件（须 getChildByName 补全，As3.hx:86 通道已封装）。
- **fixture 1100 出处**：ResearchAnimalWinTest 的可买数推算走
  GetCropID.getHouse("1100")=="窝" 分支——test/fixtures/mc-ini.xml
  的 animal 1100（雪怪）按 mc_data.php:3423-3435 全文抄录（implement
  期补入，sf="0" 故排 animals 末尾保 @sf=="0" 首命中仍是鸡 1001）。
