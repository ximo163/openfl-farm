# 野外动物壳（WildShellNc_v_5.swf：wild.com.Shell / wild.com.Scene / wild.com.comm / wild.com.Tools）

农场侧「野生动物」外壳本体：放养动物在农场景的入口排布、血条/武器挂接、
驱赶提示与昵称气泡、签名档（nick）协议、模块时间窗加载调度。#247 整片
翻译，`decompiled WildShellNc_v_5/scripts/`，16 类清单见
`spec/modules/wild-shell-ui.json`。注意 swf 文件名带 `Nc` 是农场景变体，
**牧场侧另有同名异物 WildShell_v_33 家族**（牧场批范围外，见文末边界节）。

## 反射拉起链与 DCE 锚

- 拉起方三处：`module/FarmApplication.hx:273` 与 `module/Main.hx:132` 都
  经 `Utils.getClass("wild.com.Shell.WildShell")` 字符串反射；牧场侧
  `mc/control/MainCommand.hx:1713` 经 MaterialLib 查同名（边界节）。
  反射字符串是大写包段 `wild.com.Shell.*`——Haxe 包段必须小写，翻译落
  `wild.com.shell` 包 + 每类 `@:native("wild.com.Shell.WildShell")` 钉回
  原名，**反射字符串与原类名一一对应是验收面，@:native 漏一条反射链就断**。
- WildShell 本体编译期零强类型引用（纯反射拉起），进
  `src/shim/SymbolClass.hx` 主数组锚一条 `wild.com.shell.WildShell`
  （单类条目按 ShopController 先例直写主数组，不分块——分块是 #215 巨型
  TU 段错误之后**大族**的待遇）。产物验证：`grep '$hxClasses
  ["wild.com.Shell.WildShell"]' export/html5/bin/OpenflFarm.js` 有命中即活。
- 其余 15 类不锚：WildShell 构造链编译期可达（init → CmdSetup/DataShell/
  DataScene/DataTools/comm 两件的装配引用）。

## CmdAPI 闭路桥（宿主 API 快照模式）

- 壳 16 类**不直接碰宿主**：全部宿主消费面收口在
  `wild.com.shell.command.CmdAPI` 单例的 `.api` 属性（IBeastAPI 型）。
  原版构造：WildShell.initConfig(api) 把农场宿主 BeastAPI 实例塞给
  CmdAPI._API 静态槽，壳内各处 `CmdAPI.getInstance().api.xxx` 取用。
  **翻译侧零发明**：CmdAPI 是 write-tests 阶段已落的闭包 stub，本单没动。
- 宿主侧契约：`src/framework/api/beast/BeastAPI.hx`（农场 BeastAPI 闭包
  stub，#7 落）本单补 `implements IBeastAPI`——`src/IBeastAPI.hx` 是
  write-tests 阶段已建的接口面，签名逐字对齐 main3 `BeastAPI.as` 成员表。
  **Haxe 接口实现是严格类型比对**（lessons 2026-12-16 条）：接口成员
  `iniData:Xml` 不能用 Dynamic 存取器实现，背衬槽保持 Dynamic、存取器
  型参落 Xml。其余壳消费不到的接口成员一律**空体默认值**（""/0/false/
  null），不发明透传行为——行为随牧场片接入（BeastAPI.as 真实现引用
  Session/Settings/WildData/WildCommand，全在范围外）。
  **唯一例外 addPrefix**：原文是 `Utils.addPrefix` 一行透传，且它就在
  initConfig 的拉配 URL 拼装点上——空体 "" 经浏览器空相对 URL 解析
  变成「请求页面自身」、Xml.parse 吃 HTML 炸站（implement attempt 1 的
  web-smoke 实证，详见 lessons 同日条目），按原文照翻透传。透传后
  beastConfigUrl 是后端下发的绝对 URL——配置 xml 必须真能拉到
  （静默 404 不是验收等价态：浏览器把网络 404 记 console.error，
  web-smoke 判死），服侍机制见下「配置 xml 服侍面」。

## 配置 xml 服侍面（implement attempt 2 补）

- **拉起链无条件真跑**：spec note 0 的「发现 _beast 非空才装配」只是
  FarmApplication 一支；`Main.as:354` 在启动收尾**无条件**调
  loadAsyncWildModule（端口同构 Main.hx:354），且 user_run 恒发
  `"beast":{"drop":[],"info":[],"return":[]}` 非 null——两支都活，
  壳 swf 库 COMPLETE 后 initConfig 必发配置 XHR，每个账号皆然。
- **wild_v_37.xml 是构建资产**（libraries.xml `<assets>` 行，**不进
  legacy-assets.txt**——RenderGate/TimelineGate 全量迭代清单行、非
  swf 行即红）：直引 `legacy/deploy/...` 原文件零副本，rename 到产物树
  `home/qqfarm/core/module/mc/farm/wild/wild_v_37.xml`——与后端
  common.php:15-17（HTTP_HOST+PHP_SELF，nginx 无 rewrite）下发的绝对
  URL 逐字对齐。这是部署语义对偶不是 harness 迁就：原版后端在同一
  www 树静态服侍它，移植侧 *.php 之外的静态文件只有产物树可服侍。
- **服侍后下游链全程存活**（nodeboot 喂毒对照实证）：`beast` 三段空
  数组 → ParserBeast.parse 空转 → setup → render：`new FarmStage` 三
  API 交互全安全（`getMaterial("WildMaoPaoFlag")` stub null、cast 到
  MovieClip 在 js/html5 对 null 安全；ISFARM stub 恒 1 与原文
  BeastAPI.as:369-372 农场极性一致；`dy1` 配置 JSON 齐全）→ 空舞台
  addChild 进 animalContainer（module/FarmStage.hx:240 已接线），
  即原版无动物账号行为、画面零变化。getNick/updateServer 无动物即
  无触发点，postRequest stub 空体即使被调也无网络。
- nodeboot 的渲染基址同步修为 `…/home/qqfarm/core`（tools/nodeboot/
  nodeboot.mjs renderXmls）——原来裸 host 渲染出的 URL 形状与生产/
  CI 不一致，验证不到同一条路径；php 应答按后缀匹配不受影响。
- **怪癖照抄**：`DataTools.set_canReleaseNum` 的 EvtAPI 事件派在
  `CmdAPI.getInstance()` **本体**上而不是 `.api` 上（原文笔误或有意，
  无从分辨——逐字）；`set_hasReward` 派的常量是 `DataShell.REWARD_CHANGE`
  （跨类常量引用也是原文形态）。

## 加载链（原版语义逐字）

`WildShell.initConfig` → URLLoader 拉 `api.beastConfigUrl` 配置 →
onComplete `Xml.parse(loader.data)` → init → CmdSetup.setup → 后续
getNick/checkUpdate 协议循环。ModuleManager.loadModule 按 wildmodule 节
`@start/@end` **m/d/Y 美式斜杠串**开区间时间窗判定（serverTime 秒
×1000），过窗才建 ModuleLoader：material 子元素 @url 逐个 addPrefix 入
CropLoader 队，compFn 里把 ApplicationDomain 值 pushToMaterialLib，再
`new Loader()` 拉主 swf——**无监听是原文**，失败无声。
**解析通道是 `shim.As3.dateOf` 不是 `Date.fromString`**（review-impl #247
round 1 驳回教训）：实配写 `start="1/1/2010 00:00:00"`（m/d/Y 带时分秒，
deploy wild_v_37.xml:4,7 与 fixture wild-v37.xml 逐字可证），
Date.fromString 只认 ISO、斜杠串直接抛异常——恒真窗会被翻成恒假窗，
ModuleLoader 永不创建，与原文语义相反。

## LocalSwfLoader 替换点（本地化映射只在加载器类）

- `wild/com/comm/CropLoader.hx` 与 `wild/com/comm/ModuleManager.hx`（内嵌
  ModuleLoader）是本片仅有的两处 `new Loader()`——按 CLAUDE.md 规则换
  `new shim.LocalSwfLoader()`，其余类保持原调用形态。
- **缺库静默链（牧场批资产未入库时的行为等价论证）**：WildScene_v_25/
  ToolScene_v_24 是牧场批资产，本范围不入库 → lime loadLibrary 走 promise
  error → LocalSwfLoader.onError 在 contentLoaderInfo 派 IOErrorEvent →
  CropLoader 的 onIOError 记 "error" 并 loadNext 继续；ModuleLoader 主 swf
  load 无监听即无人收。**两端都与原版「网络失败无声」语义等价**，不补
  错误处理。
- CropLoader.contents 键控：url 键是实配素材模式（Reflect.setField 写）；
  `Std.string(loaderInfo)` 字符串拼键是非实配模式（原版 `[object LoaderInfo]`
  拼串形态，PORT-NOTE 保留）。「需要设置urlArray或urls参数」的 throw
  原文逐字（含中文）。

## 数据模型：三个动态 Array 抽象

BeastInfo/BeastReturn/CrystalDrop 是 AS3 的 `class X extends Array` 动态
数组子类（解析端 push 元素、消费端按下标/键混用）——翻译用
`abstract X(Array<Dynamic>)` + `@:forward` + `@:arrayAccess`。parse 是
**追加不清空**（`for each(item in param1) this.push(item)`，重复 parse
会累积——原文语义，别「修」成先清空）。ParserBeast.parse 用
`Reflect.field(param1, "return")` 取键——`return` 是 Haxe 关键字，
且 Dynamic 字符串键下标是 cpp 雷区（CLAUDE.md），Reflect 通道双合规。

## 交互与显示要点（画面保真面）

- WildAnimal 是 430 行主件：`getURL("wildanimal", {id})` 素材请求 →
  init 里 `gotoAndStop("Stand")`、三个 mouseEnabled 监听 `(true,0,true)`/
  `(false,0,true)` 参数逐字；悬停滤镜 `DataShell.rollOverFilter`
  （GlowFilter(13434624,1,10,10) + ColorMatrixFilter 四行矩阵）是静态
  共享数组，赋 `this.filters` 要 cast（Haxe filters 是 Array<BitmapFilter>
  强类型）。showName 三文案逐字（「自己的动物不能驱赶」/「动物已经昏迷。」/
  `nick+"投放的"+name+"，赶紧驱赶吧。"`）。
- 武器挂接：attack 数组 `flag==8`（掉武器素材）与 `flag==1`（Fight 武器）
  两分支，`issucc == true` 布尔直比（JSON true 字面量语义——**字符串
  "true" 在 AS3 也不 == true**，别改成字符串比较）；`_loc3_.id = 1` 是
  JSON 载荷动态键写，走 Reflect.setField。
- 血条：`Std.int(100 * blood / bloodMax)` 帧号截断（AS3 int() 向零截断
  同语义）；weapon rect 是配置 JSON 四元串 decode 成 Rectangle。
- FarmStage 排布：stageWidth>900/800/else 三档 × ISFARM 极性选
  sb1/sb/ss1/ss 属性轴，`+35`/`+240`/`+250` 偏移、`mpFlag.y` 的
  `firstAnimal.height==0` 时回退 `@height` 配置值、`gotoAndPlay(2)` +
  setTimeout(hideFlag,3000) 全逐字。`_hasViewNum` 是**静态**门（全类
  共享——原文如此，多只动物场实例互相影响是原版行为）。
- 悬停光标门：`ISFARM==1 || cursorName=="CursorArrow"` 才换 Wild_Cursor
  ——注意 `||` 右项是**字符串等值**不是松等，直译。

## 类型 coercion 通道（本片集中踩的面）

- **AS3 String 形参边界强转**：`addNickList(param1:String)` 被数字 uId
  调用时 AS3 隐式转 "42"；Haxe 经 Dynamic 调用不转——Reflect 键通道
  用点前 `Std.string()`（DataShell 的 nick 表三处、getAnimalInfo/
  getAnimalName 的 id 参数）。漏了就出现数字键/字符串键两个条目并存的
  查表落空。
- **松等矩阵**：`attack != ""` 走 `As3.neString`（数组 vs 字符串经
  join(",") 原语化——`[] == ""` 在 AS3 为**真**，neString 补全这条边）；
  `fid == hostFid`/`status != 6`/`returntime <= serverTime` 数值化比较走
  As3.floatOf 双转；`x == "串"` 走 As3.eqString（#8 教训的既有通道）。
- **`||` 真值**：`attack || []` 落 As3.or（非 null 数组恒 truthy）。

## E4X 手译件（本片模板）

野生 XML 配置（wild_v_37.xml 形态）的消费全是 E4X 轴：`x.beast[0].@dy`、
`info.p.@bx`、`x..wildmodule` 合流 XMLList 等。手译件模式：segRoot/
filterInfo/childElem/attrStr/attrFloat 静态小件（DataShell/CmdSetup/
WildAnimal/FarmStage 各自文件内私有副本——**不抽公共库**，原文就是
E4X 直写没有助手层，抽库即发明架构）。合流 XMLList 无 `[0]` 的取值
在实配是唯一元素的首位语义，手译取首个子元素同效（头注写明）。

## 已登记的偏差候选与哑点

- `uncaughtErrorEvents` 鸭式探测：openfl LoaderInfo 无此物——As3.hasProp
  恒 false， uncaughtError 分支永不进（原版在 Flash 上也是播放器版本
  依赖的冷门分支）；PORT-NOTE 已标。
- `attrFloat` 空串口径：AS3 `Number("")` 是 **0**、As3.floatOf("") 是
  NaN——实配属性全配满不可达，登记型偏差候选（deviations 代登面）。
- `dateTimeOf` 解析面：实配斜杠串走 `As3.dateOf`（m/d/Y 通道），与
  AS3 `new Date(str)` 同按本地时区解析、无时区口径差；不可解析串
  dateOf 返 null，dateTimeOf 归一为 NaN 保原文 invalid-Date 恒假
  语义（window 判定自动不通过）。
- `showBeastPack` 空体维持（#238 登记者，本单不动）。

## 边界：与牧场同名家族的关系

- 牧场 Master2 侧有自己的 `wild.com.Shell.WildShell`（WildShell_v_33
  家族，`mc/control/MainCommand.hx:1713` 经 MaterialLib 运行时查名 +
  initConfig 灌**牧场** BeastAPI）。本翻译落定后编译期类表里的
  `wild.com.Shell.WildShell` 是**农场版**——牧场链若落到编译期类表
  会解析错对象（原版靠运行时 ApplicationDomain 隔离两个同名单元）。
  这是 #247 任务已裁决的占名冲突：**农场壳持原名**，牧场 WildShell_v_33
  家族翻译立项时须另行消歧（改 @:native 或锚定 MaterialLib 查名顺序），
  本单不动 mc 侧任何文件。
- `src/mc/view/main/friend/Friend.hx` / `src/mc/api/BeastAPI.hx` 是牧场侧
  既有件，同名碰撞裁决明确不动。
- WildScene_v_25/ToolScene_v_24/wildanimal 素材族：牧场批资产，未入库
  ——缺库静默链见上。FarmStage/WildAnimal 消费的 `WildMaoPaoFlag`/
  `Wild_Animal_*`/`WildPowerBar2`/`FightFlag` 等素材符号同样随牧场批
  入库，本单只保证代码面 1:1。
