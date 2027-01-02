# 牧场入口预加载器配置层（mcloader_v_53：FarmWorld/INI/LocalData/JSProxy/Loading + 同域共享件）

mcloader_v_53（mc.htm → `module/mcloader_v_53.swf` → Master2_v_142）是牧场链
入口预加载器：纯代码 swf（860×500、22fps、无显示资产），自带配置层并在加载
主程序期间显示加载条。本页覆盖 issue #512 翻译的四件（common.INI/
common.LocalData/com.qzone.corelib.js.JSProxy/common.view.Loading）与
#513 翻译的启动编排两件（根 `src/FarmWorld.hx` 文档类 + `src/shim/
McFlashVars.hx` 宿主页参数渲染），以及 #512 前已落库的同域共享件的对账面；
权威清单与启动序列语义在 `spec/modules/pasture-boot.json`（#511 规格提取，
13 条 notes——FarmWorld 逐段启动序、FlashVars 拷贝循环、appimg 前缀改写、
Master2 侧 import 计数都在那）。legacy 出处
`legacy/decompiled/mcloader_v_53/scripts/`。

下游页面：Master2 主程序与场景装配见
[pasture-mainframe.md](pasture-mainframe.md)；窗口框架/数据模型见
[pasture-netdata.md](pasture-netdata.md)；本域 Loader 换件与素材库登记见
[assets.md](assets.md)。

## mcloader 同域共享——翻 Master2 前必读

mcloader 与 Master2 共享应用域：Master2 反编译里**没有**这些类，它们只在
`mcloader_v_53/scripts/`——`common.{INI,LocalData,MaterialLib,CommonData,
CatchError}`、`mc.control.Version`、`com.qzone.corelib.js.JSProxy`、
`mc.FBridge.EventRecorder`、`com.adobe.serialization.json.*`、
`com.qzone.corelib.net.{RSLLoader,RSLManager}`、`com.qzone.qfa.managers.*`
（LoadManager/ResourceManager/events.LoaderEvent/resource.{Resource,
ResourceType}）。Master2 缺类先 `rg` 整个 `legacy/decompiled/` 五棵树，
别在 Master2 树里找不到就当不存在（lessons「mcloader 同域共享」条）。

- **已译齐全**（#512 前落库）：MaterialLib（#19）、CatchError（#91）、
  CommonData（mcloader 版 8+2 静态，`src/common/CommonData.hx`）、
  Version（#19；无名常量已由 #513 定名 `Version.XIAOYOU`（值逐字 ""，spec
  第 5 条）——`src/mc/control/Version.hx` 的 PORT-NOTE(unnamed-const)）、
  JSON 门面（decode/encode，helper 六件与 happyfarm3 副本字节级同、src 落
  haxe.Json 等价——PORT-NOTE 与 deviations 登记候选见
  `src/com/adobe/serialization/json/JSON.hx`）。
- **不译真身、按需补位**：`mc.FBridge.EventRecorder`（QQ 埋点，
  no-qq-telemetry 偏差）——`src/mc/fBridge/EventRecorder.hx` 空壳保 Master2
  编译消费面，#513 又补了启动链消费的四件（LOAD_INIT_THINGS="160712"、
  FAULT_ERROR=14 与 recordErrorEvent/recordSueecssEvent 签名，spec 第 1 条）；
  其余 27 静态位仍缺，Master2 侧消费立项时逐个补。
- **变体批**（src 持的是 happyfarm3_v_149 编译副本、mcloader 版有差异）：
  LoadManager/ResourceManager/RSLManager/RSLLoader/LoaderEvent/Resource/
  ResourceType——mcloader 版差异与裁决见 spec/modules/pasture-boot.json
  notes 9 与 open_decisions，归牧场入口系列后续 issue。

## common.INI（`src/common/INI.hx`）

xml.php 下发主配（mc_main 等）的 E4X 单例。单例守卫 "实例化单例类出错-INI"
（同族文案 LocalData/MaterialLib 一致，别「修」成英文）。#512 前
getPostUrl 在位（#88），#512 补齐其余 7 取值方法后 Master2 侧 43 文件
import 的取值通道闭环。

- **E4X 手译助手族**（私有）：`iniNormalize`（Document→firstElement 穿透
  FFDec 顶层包壳）、`iniChildNamed`（具名子首个命中）、`iniChildAttr`
  （`child.(@name==X)` 谓词首个命中——多命中 E4X 会拼 XMLList、生产配置
  单命中，取首是既定近似）、`iniChildrenNamed`（material 全子循环用）、
  `iniAttrOf`（**属性/元素缺失 → ""**——E4X 空 XMLList 的 String 化，这是
  全类空值语义的根）。Master2 侧密集消费者 GetCropID 有自己的同名助手
  族（`src/mc/view/farm/GetCropID.hx`）——仓内无通用 E4X shim，各类自带
  是既定格局，别抽公共层。
- **quirks 逐字**（别修）：getModuleUrl 的 `if(returnValue == "")` 恒假
  死分支（AS3 `Object == String` 恒 false，"模块地址出错" Error 永不抛，
  只留注释不落可执行 throw）；getCommonUrl/loadingUrl/getMaterialTip 的
  `if(x == "") trace("请求地址出错")` 是**活**分支（trace 照留）；getPostUrl
  的空 `if(_loc1_ == ""){}` 原文空分支照抄。三类长得像、只有一类是死门。
- **getPort 的声明默认是幌子**：`var _loc1_:int = 9999` 只在 data==null
  时生效；data 在位而 security.@port 缺失时 E4X 空串经 `int("")` 归 **0**、
  覆写 9999（译经 `As3.intOf`，部署值 mc_main.php:18 port="3333"）。

## common.LocalData（`src/common/LocalData.hx`）

全局静态位袋：41 个 public static var 全量（flashvar 拷贝循环按
`key in LocalData` 静态位判存写入——位面必须与原文对齐，少一个 flashvar
就落进 FarmWorld 的 _flashVars Dictionary 而不是这里）+ SharedObject 五件
（setObject/getObject/flush/hasObject/clearObject，#87 真身，过期默认
`new Date(2038,12,31)` 溢出进 2039 年 1 月，原文如此）。

- **set useflag 位解码**（#512 补）：mode=="qzone" 或 xymode=="" 时
  friendListFlag 读第 7 位、否则第 6 位；stealFlag 恒第 5 位、loginFlag 恒
  第 4 位（0 基、`substr(n,1)=="1"`）。substr 越界回 "" 落 false——越界
  判 false 由它保证，别加范围检查。
- **`parameters` 是数据载荷**（flashvar 全量拷贝目标）：读写经
  `Reflect.field/setField`（cpp 安全，Master2.hx 同款先例）；里面是动态键
  不是类字段。
- **行内初值逐字**：YD_FONT_COLOR=3355443（0x333333）、两条 CSS_A_HOVER
  串（含串内转义引号）、module=""、limitedTimes=3、getFriendListDelay=3000、
  saveQuickShootUrl="cgi_upload_post"、app_key="happyfarm"。改这些值 = 改
  原版行为，测试有钉（test/common/LocalDataTest.hx 出处注）。

## com.qzone.corelib.js.JSProxy（`src/com/qzone/corelib/js/JSProxy.hx`）

QQ 空间 JS 通道静态门面。宿主（QQ 空间页面 JS）不在时
`shim.QQOutlets.available` 恒 false——**host 不可用分支就是本地部署的最终
行为**（调 QQOutlets.call 返 null、经 As3 通道归位），与原版非 QZone 页面
兜底一致，不是 stub。#88 批 10 方法 + #512 补 21 方法/常量块/静态位后
Master2 侧 22 文件 import 面齐。

- **DEFAULT_DEBUG_QQ 是 NaN 不是 0**：原文 `Number` 声明未初始化 = NaN
  （lessons「AS3 Number 字段默认 NaN」条），显式 `Math.NaN`。checkLogin
  的收尾 `int(_loc1_) || int(DEFAULT_DEBUG_QQ)` = `int(0)||int(NaN)` = 0。
- **GET_SEX 的 `as int`**：`call(GET_SEX) as int` 失配返 null→0，译
  `Std.isOfType(x, Int) ? x : 0`（同走 try/catch 返 0）。
- **isFull 没有可用性守卫**（原文如此）：trace + Boolean(call("C.isFull"))
  各调一次 QQOutlets（host 缺席下 trace null、返 false）——两次调用照抄。
- **getParams 返 null 而 getAppParams 返 ""**——不对称是原文，别对齐。
- **getUserPortraitOnCampus 的 `_loc3_` 是死值**：`charCodeAt(0)%10` 算了
  从不用，switch 只定 `_loc4_`（30/50→2、100→0、default 0）；Haxe 里
  `static final`（SIZE_30/50/100）可以当 switch-case 模式——原文 case 写的
  就是常量名。
- **extends EventDispatcher 不落**：纯静态类的遗留父级（全类无实例面无
  this），CommonData 同款裁决，PORT-NOTE(class-shape) 在类头。
- **#88 既有方法的通道字面量与原常量不一致**（行为中立，followup）：既有
  getNickname/getHeadList/toApp 落的是 "fusion2.util.*"/"SwfAppLib.method.toApp"
  字面量，原文常量是 GET_NICKNAME="SwfAppLib.method.getNickName"/
  GET_HEADLIST="SwfAppLib.method.getHeadList"/TO_APP="C.util.toApp"——
  QQOutlets 下 call 恒 null 无行为差；常量块 #512 已按原文补齐在位，
  既有方法体的字面量对齐归 deviations 候选登记，不动 #88 已验面。

## common.view.Loading（`src/common/view/Loading.hx`）与 loading2_v_3 素材库

mcloader 域内自用的加载条 UI（FarmWorld loadXMLComp 建、addMain 移除；
Master2 侧 import 计数 0）。唯一显示资产 `module/loading2_v_3.swf`
（mc.htm:42 flashvar loadingUrl 下发；10043 字节、200×120、**24fps**、
根时间轴 100 帧、根 DoABC2 只 1 个平凡帧脚本、SymbolClass 两个
loading_fla.* 平凡绑定类、无行为脚本面——swf-audit 无 LEAK、按素材库消费）。

- **`new Loader()` → `shim.LocalSwfLoader`**（PORT-NOTE(load-swf) 在类头）：
  CLAUDE.md 规定该映射只写在加载器对应的类里——这里是 Loading.loadBar。
  库登记 `libraries.xml` id="loading2_v_3" + assets/legacy-assets.txt 行
  `source/core/module/loading2_v_3.swf`（同 commit）。**不 preload**：原版
  按 ADDED_TO_STAGE 后 loadBar 网络加载，本地库按需同形。
- **根时间轴帧序即百分比**：`gotoAndStop(_percent)`（0..100 驱动根 100 帧）
  + 具名文本子件 progressText/sText/pText/errorText（root PlaceObject2 全
  部挂在第 1 帧、100 帧全程在显示列表；swf 另有 infoText 具名件但
  Loading.as 不访问——原文如此）。帧标签 start(1)/loading(33)/complete(58)
  在嵌套 sprite#30（75 帧）里、根时间轴无标签——别把标签帧号当根帧序。
- **动态属性三选一分流**：具名时间轴子件经 `As3.childOf`（先查真实字段
  再 getChildByName）取出后 `cast(…, TextField)` 真类型读写（CLAUDE.md
  Dynamic 接收者禁裸写；html5/js 落影子字段、cpp 抛 Invalid field 的那条
  坑在这里直接绕开）。
- **加载完成早于上树**：COMPLETE 先到（stage==null）只记 `_isLoadComp`，
  ADDED_TO_STAGE 时补挂——onComplete 的早退分支是活的，别「优化」掉。
- **appimg 改写**：ctor 的 `String.replace("appimg.",…)` 是首处替换，
  `As3.replaceFirst`（StringTools.replace 是全局替换不能用）。

## FarmWorld（根 `src/FarmWorld.hx`，#513）——启动编排文档类

mcloader 文档类逐句翻译（362 行）。启动序列：ctor 读启动参数→拷贝循环分流
→setup（样式表/allowDomain/addCallback 定时）→entry→loadIniXML→
loadXMLComp（建 Loading、装配素材表、LoadManager 装载）→completeHandler
（动物配置 tXML 合并进 INI.data）→addMain（反射实例化 module.Master2）。
逐段原文与数字在 spec 第 3 条。**入口接线已落**（#516）：切换布线
（shim.PastureSwitch）在点木牌（QzoneJSAPI.toApp(358) 分流）时 new
FarmWorld 挂进程根——机制全貌见 [pasture-mainframe.md](pasture-mainframe.md)
的「农牧切换」节。

- **参数源是 `shim.McFlashVars.create()` 不是 stage.loaderInfo.parameters**
  （原 :77，PORT-NOTE(param-source)）：openfl 不解析宿主页 flashvar，原版
  读到的 mc.htm FLASH_VARS 由 create() 渲染；**每次调用全新对象**，牧场启动
  的拷贝循环/changeParamters 去尾缀复制只写自己的对象，一个键也不碰农场的
  参数对象（shim.FlashVars.inject 的产物）——农牧两链同进程共存的硬约束。
- **`key in LocalData` → localDataHas/localDataPut 43 名 switch**（原 :91/:93，
  Haxe 无类对象动态静态访问）：41 个 public static var + parameters 存取器 +
  useflag write-only setter。mc.htm 键面里只有 mode/useflag 命中，其余 37 键
  落 _flashVars Dictionary——改 LocalData 位面而不动这两名单会静默改分流。
- **stage 时序迁移**（PORT-NOTE(stage-timing)，spec 无对应物、#513 指定）：
  原版是文档类、ctor 里 stage 就在；openfl 里 FarmWorld 不是文档类，:105-110
  的 swfurl/appImgPrefix 块、setup :345-346/:357 的 stage 三句、
  myLoaderIoError :292-293 的定位全部移**一次性 ADDED_TO_STAGE**
  （`addedToStage`，首行摘监听再干活——Loading 同款；myLoaderIoError
  offstage 时挂一次性定位闭包）。测试经 Type.createEmptyInstance 绕过 ctor，
  零影响。
- **tXML 合并**（completeHandler :224-229）：`INI.data.appendChild(XML(item.
  data).elements())` 把动物配置顶层元素并进 mc_main 根。INI.data 持 Document
  形（loadXMLComp 注入 `Xml.parse(...)`），合并经 `@:access(common.INI)` 的
  `iniNormalize` 穿透后 addChild——haxe Xml.addChild 自旧父摘除后追加、
  elements() 是快照迭代器，边移边并安全（勿把元素 append 到 Document 节点：
  animals/warehouse 会成 `<main>` 的兄弟，取值方法全瞎）。
- **getKey 闭包 this 差异**（setup :339-342，spec 第 4 条）：AS3 函数表达式
  this 在调用点解析（FRequest 以 CommonData 类对象接收、读缺名属性
  undefined），Haxe 闭包捕获 FarmWorld 实例（this.name 变显示对象名）。
  后端不校验 farmKey，取值差异不可观察；PORT-NOTE(getkey-this) 在类头。
- **module.Master2 反射点 = SymbolClass.dceAnchor 锚**（addMain :200-201）：
  纯字符串引用不进编译图。与 FarmLite→module.Main 的直引组合**不同**：
  本单不接入口，无人 new FarmWorld，类是死码——`import module.Master2`
  拉不动编译图（import 只在宿主类可达时才有效），Master2 进产物的保票是
  `src/shim/SymbolClass.hx` dceAnchor 表尾的 `module.Master2` 锚
  （SymbolShimCoverageTest 主门的指定修法；mc 主树经 Master2 传递可达，
  不逐类入表）。import 照 CLAUDE.md getDefinitionByName 映射保留，切换单
  接线后 FarmWorld 可达、import 转直引（彼时 module.Main 白名单的「直引
  类不入锚表」形态才成立——锚不拆，双保险）。
- **三个出错路径各派发一次 `FarmWorld.LOAD_ERROR`**（原版无派发，#513 为
  切换单接住加的登记型偏差，deviations 候选）：loadIOError/showTimeoutError/
  myLoaderIoError；文案逐字保留（含 `<a href=…>` 串与 `Load "ini.xml"`
  ERROR 的 Verdana 30）。
- `param1.item.bytesTotal`（:229）：Resource 无此字段（原版 dynamic 类上
  从未写入、读 undefined）——`Reflect.field` 取（得 null），差异在原版
  也无人消费。

## shim.McFlashVars（`src/shim/McFlashVars.hx`，#513）

mc.htm:31-73 FLASH_VARS 字面量的渲染件：37 键 + mode/pageDomain 两行注入，
模板变量已对 PHP 核实（{:$xml}="xml.php?mod="、mc_version="1"、FARM_DAY=
20120905、$animalConfig=145——`common.php:69/:8-9/:93`）。与农场侧
shim.FlashVars 的分工：那边 inject 写 loaderInfo.parameters（农场链照原版
从 stage 读）；这边 create() 只返回全新对象，不写任何全局位。

- **android 只 rebase 四个 xml.php 键**（config_url/cardConfig_url 的 _qz/
  _xy）：与 FlashVars 的 android 分支不同——create() 不写参数对象、无
  BACKEND_VAR 可写；loadingUrl 与 animalConfig_url_*（静态资产路径）不改写。
- **动物配置是静态 xml 不是 swf**：`module/mc/xml/animal_v_145.xml` 经
  libraries.xml `<assets>` 直引 legacy/deploy 原文 + rename 到页面根相对
  路径（wild_v_37.xml 同款先例；不进 legacy-assets.txt——非 swf 行会让
  RenderGate/TimelineGate 红）。URL 相对页根、xml 非 php SwfUrlBase 不
  改写，产物树同名路径即服侍面。

## 待译批（牧场入口系列后续 issue，别顺手）

入口接线已归 #516 落地（见上）；22fps 帧率裁决（spec open_decisions，
#516 按冲突条款保持 24 并登记偏差候选）、
LoadManager 等 7 个 happyfarm3 变体裁决（spec 第 9 条 + open_decisions：
tXML 判别在生产路径的观察归其裁决）、EventRecorder 其余 27 静态位、
牧场 android CGI 改写接线。本页随后续批次增补；
spec/modules/pasture-boot.json classes/notes 是唯一权威清单，页面与
spec 不一致以代码+spec 为准。
