# 踩坑记录

环境差异、工具行为、legacy 反直觉之处。格式：一句话教训 + 背景/怎么发现
+ 怎么防。新条目追加在末尾，标上日期和 issue。

## 2026-11 · #7（V3a）

- **自编 fixture 查不出脏数据**：自编 JSON 是干净的，真后端 80KB 配置里
  有裸控制字符——本地测试全绿、CI web-smoke 连红两轮。防：fixture 从
  `legacy/snapshot/` 真实载荷抽（裁剪可、改内容不可）；JSON 解析走
  `JSON.decode` 门面（`checks/json-facade-only.sh` 拦直连）。
- **eval 裸 cast ≠ AS3 as**：`cast` 在 eval 目标上不做运行时检查，`as`
  失配返回 null 的回退分支被吞掉（NetHelper.hx:75，review round 1 驳回）。
  防：`as` 语义译成 `Std.isOfType` 门 + 直取，标 `// PORT-NOTE:`。
- **web-smoke 红叉的排查顺序**：先看 pageerror 的 e.stack（html5 的 JS
  未压缩，栈帧就是 Haxe 类名），再看输出末尾的 `.php` 请求表（最后 30 条，
  404 = 库没声明），别先猜代码。
- **静态目标上 null 不能当 Int**：`_loc3_ == null`（Int）在 eval/html5 过、
  android（cpp）编译红——容器里编不了 android，只在 main 的 android CI 暴露
  （MD5.hx 两处，#7 合并后才发现）。防：Int 判空用下标范围；要「缺位」语义
  读经 `Dynamic` 再判 null。规则已进 CLAUDE.md 的语言差异清单。

## 2026-11 · #8（V3b 农田场景）

- **eval/js 的 Dynamic 反射只看见物理字段，get/set 属性一律 null**：
  probe（`/tmp` 里 haxe --interp + openfl/lime）证实两次——自有类修法是
  `@:isVar public var x(get, set)`（补物理字段）；**openfl 自家的**
  `DisplayObject.name/x/y` 等是库内 get/set、无物理字段，改不了 → 测试经
  `Dynamic` 读它们恒 null（`FarmLandsViewTest.test_createLandTiles` 15 断言，
  期望值本身和 FarmLandsView.as:118-146 对得上，是读法机制错）。防：测试
  断言只读自有类的物理字段；要验显示对象坐标就强类型读，别走 `Dynamic`。
- **`arr.splice(0)`（AS3 删到尾）在 Haxe 编不过**：splice 要 len——
  `splice(0, arr.length)`（Crop.hx:69）。防：全局搜 `splice(` 核对第二参。
- **`Dynamic["中文字面量"]` 在 eval 报 "String should be Int"**：动态对象
  的非标识符键下标直取走不了——`Reflect.field(o, "中文…")`（FarmLandController
  的 Language.L 取值 ×5）。防：`obj["…"]` 一律 Reflect.field/setField。
- **超类 static 不无限定解析**：AS3 里子类裸用父类静态，Haxe 要
  `父类名.成员`（Move.hx 的 `TweenEffect.getSnap/duration`）。私有跨类访问
  配 `@:allow(包.类)`。
- **AS3 `new Date()` + `setTime(ms)` → `Date.fromTime(ms)`**：Haxe 的
  `new Date()` 必须传全参且没有 setTime（FarmLandController.isOneClickMode）。
- **连锁赋值在 openfl get/set 上编不过**：`scaleX = scaleY = 1.3` 拆成两行
  （BackgroundController.switchMode）。
- **原版 bug 照抄不修**：`askSharePlane` 拼 URL 少个 `&`、`cacheAsBitmp`
  拼错（PopUpManager 字段名）——逐字保留，别「顺手修好」，偏差只进
  `spec/deviations.json`。
- **AS3 `x == "字面量"`（x 为 Dynamic）是松等，同字段有数值/字符串双形态**：
  nc_data.php 的 isRed/isAnimation 一部分作物是 `"isRed": 1`（裸数值）、另一
  部分是 `"isRed": "1"`（字符串），_vip.php 的 eType/eNum 也是数值——AS3
  `1 == "1"` 为真，Haxe 严格 == 在 eval/cpp 上失配（js 目标偶然因 JS 松等
  而同，#8 实现复审才现形：isAnimation/isRed/eType/eNum 五处）。防：Dynamic
  与字符串字面量的比较一律 `As3.eqString`（shim 既有）。
- **AMF 往返对未注册类别名的实例退化成匿名对象**：全库只给 TextFormat 注册
  过 registerClassAlias（TextFormatUtil.as:17），所以 `ObjectUtil.clone(...) as
  HealthMode` 恒 null——原版 Player.clone() 的 _healthMode 从来就是 null，
  「看起来在深拷」是错觉。防：ByteArray.writeObject/readObject 的语义按 AMF3
  规则推，别按读代码的直觉。
- **`As3.dateOf` 解析失败回 null，调用点必须先判 null**：原版 Invalid Date
  的等价是「NaN 比较恒 false ⇒ 跳过」，裸读 `null.getTime()` 直接抛
  （NPCView 构造器漏判）。防：dateOf 调用点照 FarmLand.get__goldLand 的
  null 守卫式写。
- **`obj["k"] != undefined` 的完整映射是 `hasField && field != null`**：
  AS3 里 null == undefined 为真，漏 `!= null` 半守卫会放行 null 值
  （NPCView bubble、FarmLandsView healthMode/gold、FarmLandController
  direction/error/place）。防：全局搜单独出现的 `Reflect.hasField(` 核对
  有没有漏半守卫。
  **这条防法上轮没搜干净**：implement 驳回轮又补了三处同型——NPCView tip
  （:311）、NPCModel hours（:46）、FarmLandController dogTip 的 tipText/txt
  （:726/:730，值 null 时不止行为差、直接 NPE）。核对时 `hasOwnProperty`
  和 `!= undefined` 要分开：前者单 hasField 就是完整等价（FarmLandModel
  pest/weed/exp 等多处），别一刀切全配对。
- **swf 帧脚本在本地化库处理时被丢弃（scriptSource 导出为空串）**：
  MaoPaoFlag 的 frame1 `infoTxt.text = talkInfo` 不再执行——气泡文本缺失是
  既知视觉偏差（deviations 候选）。防：涉及符号内嵌脚本的显示行为，先看
  `haxelib run swf` 处理产物的 scriptSource 是否为空再下结论。
- **Haxe for 循环变量按元素类型重新绑定，AS3「for each 写进已声明强类型
  局部」是假等价**：AS3 `var _loc2_:BaseLayer; for each (_loc2_ in arr)
  { _loc2_.name }` 把元素写进**已声明的强类型局部**，`.name` 是 getter
  调用；Haxe `for (_loc2_ in (arr:Array<Dynamic>))` 重新绑定一个**按元素
  类型（Dynamic）的新循环变量**，先声明的 `var _loc2_:BaseLayer` 是被遮
  蔽的死代码，且 Dynamic 上的属性访问编成**裸字段读写**。openfl 自家的
  get/set 属性（name/x/y/alpha/visible/scaleX/width/cacheAsBitmap）无物理
  js 字段 → 裸读恒 undefined → #8 CI 的 NPCView 崩溃就是这么来的：
  `FarmStage.getLayerByName` 查名恒落空返回 null，NPCView 构造器
  `param1.module.container.getChildByName` 抛 TypeError。修法（probe 在
  4.3.6 上验证过 codegen）：`(_loc2_ : BaseLayer).name`——ECheckType 在 js
  上抹平成强类型 `get_name()` 调用；`cast(x, T)` 是 `js_Boot.__cast` 检查
  转换（对应 AS3 会抛错的 `T(x)`）；`var c:T = cast x` 直接强类型。同因
  同修的还有 FarmApplication.getModuleByName、Crop 的 name/cacheAsBitmap
  写、FarmLandsView/FarmLandController 的 e.target.name 读（共 7 处生产
  代码）。防：译 AS3 for-each 时循环体若经元素碰 openfl 属性，访问一律
  `(元素 : 应有类型)` 强类型化；CI 红先看 pageerror 的栈帧类名链再猜。
- **`@:keep` 救不了「从未被类型化」的类，反射字符串专属类全被裁**：Haxe
  只编译从 main 可达（被引用/import）的类型；符号 shim 只经
  `getMaterial("com.qzone.ui.FarmlandS")` 这类反射字符串取用，编译期零引
  用——in-pipeline probe 证实零引用的 `@:keep` 类在 `-dce full` 产物里整
  体不存在，33 个符号 shim（FarmlandS/S2/G/G2 全色系、JPLand 四式、
  Wasteland、Crop_1_*/Crop_6_* 十档、Insect/Weed/Reclaim、
  CursorFishNet/All、canPickIcon）全被裁，LandTile 为此抛
  "Can not get land res!"。AS3 无此问题：Loader 装 swf 即把 SymbolClass
  类注册进 ApplicationDomain。修法：`SymbolClass.bind` 在启动链上必然执
  行，首次调用初始化 `dceAnchor` 类数组（运行时可达的引用）把全部 shim
  拉进类型图，各自的 @:keep 负责在 dce full 下保命——**新增符号 shim
  必须同步补一行**。锚整体 `#if !eval`：eval 按 LandItemRenderTest 的前
  提是「无资源」环境（测试断言 updateLandStatus 素材缺失会抛），锚把符
  号类编进 eval 会翻掉该前提（4 断言连红实锤）；test/ 是 append-only，
  环境前提由实现侧保。
- **小写开头的类名在 Haxe 里只能当孤儿，引用它是编译错**：原符号
  canPickIcon 小写开头。Haxe 跨模块引用小写类全形态皆编译错（import、表
  达式位置、类型位置，probe 逐一证实）；小写类文件「能编译」只是因为它
  从未被引用——即永远不进产物、反射恒 null，attempt 1 的
  src/canPickIcon.hx 就是这种死文件。修法：类名改大写 `CanPickIcon` +
  `@:native("canPickIcon")` 把 js 运行时注册键改回原符号名（probe 证实
  `$hxClasses["canPickIcon"]` 命中、`resolveClass("canPickIcon")` 可取），
  反射调用点的字符串一字不动。eval/cpp 的 resolveClass 不看 @:native 键，
  但 eval 单测不解析显示符号、cpp/android 门只编译不跑场景，不受影响。
- **删临时代码（探针/TEMP）时按 hunk 对 legacy 核，别按记忆删**：#8
  attempt 2 清 buildLayers 的探针时顺手删掉了 LAYER_DAILYMISSION 层和
  WindowLayer 两段**原版真代码**（FarmStage.as:194-197/202-204）——本地
  nodeboot 照样就绪（启动不查这两层），差一点带着显示结构回归收工。
  防：动过「先加后删」代码的文件，收工前 `git diff HEAD` 逐 hunk 问一遍
  「这个改动对应 legacy 哪一行」，对不上的还原。
- **就绪标记绿 ≠ 启动窗口干净，404 不炸 JS**：库加载 404 只走
  `onError` 分支，`__openflFarmReady` 照样置位——attempt 1/2 的 node 冒烟
  报「无 TypeError」收工，CI web-smoke 却连挂两轮（三条
  `console.error: Failed to load resource: 404`）。漏检的另一半是
  nodeboot 的 Image shim 对任意 src 发 load、不核文件存在。防：
  nodeboot 现在把服务器 404 与 Image src 缺失都计数、就绪后再跑 settle
  窗口、缺失即退 1（与 CI 的 console.error 判据对齐）；库里加载链改动
  后看的就是它，不是「有无报错」。排查 `/N?数字` 404 的正路：XHR 打栈
  （nodeboot 里包一层 `new Error().stack`）→ 帧指到
  `AssetManifest.loadFromFile` = 未声明库，库名即 URL 尾段，按数据链
  （decorative→item_info→assets→diy/N.swf）找回出处入库。
  attempt 2 曾把 `/N?数字` 误记成「原版 QQ 统计信标，可容忍」写进
  startup.md——错误结论进了 handbook 会把下一轮也带沟里，改代码依据
  前先核 handbook 结论怎么来的。
- **implement 阶段不能动 `test/TestMain.hx`——test/ 既有文件一律
  append-only，注册行也是「改」**：attempt 3 给 SceneDecorLibrariesTest
  加了 `runner.addCase(...)` 一行，整轮在跑任何检查之前就被拒，回滚的只有
  这一处（测试文件本身合法留存）。防：implement 新增测试文件时在类头注释
  和 PR 说明里标「注册待 write-tests 阶段」，把注册留给下一轮 write-tests
  （TestMain 末尾的 `// 新测试文件在这里注册` 注释就是给那个阶段的）；
  也别把注册塞进其他已注册测试文件——同样是改既有文件。注册前该测试的
  不变量由 CI web-smoke 兜底；要确认它没烂掉，可用 /tmp 侧 harness 单跑
  （`haxe -cp src -cp test -cp <tmpdir> -lib utest -lib openfl -lib lime
  -main Run --interp`，Runner 只 addCase 该类）。
- **stub 换真身会引爆已过测试里的潜伏 null 访问**：GetCropID.idState 从
  stub 恒 0 换成逐句翻译后，`haxe test.hxml` 一下红 10 个用例（FarmLandTest
  7 个、FarmLandModelTest/StartupDataParserTest 3 个），全是同一条栈：
  importObject/countNoneMatureLands → idState/timeToMature → getCropByID →
  `theApp.model`，而测试进程不跑 Main 启动链、`GetCropID.theApp` 恒 null，
  eval 上成员访问直接 "Null Access"。原版这个状态是 NPE、生产不可达（Main
  启动先于任何 FarmLand 导入设置 theApp，Main.hx:246/原版 Main.as 同位置），
  且这些已过测试的类头写的期望就是「无 app 数据 → null/0/-1」——处置：
  getCropByID 补 `theApp == null` 判 + PORT-NOTE，deviations 候选待人登记
  （本条不适用于启动链必然设置的其余 GetCropID 成员，那些测试都自设
  theApp）。防：把任何 stub 换成真身前，先全局搜它在测试进程里的调用链
  上有没有「启动才就位」的全局（theApp/Session/Settings），跑一遍已过
  测试看潜伏依赖；新测试的时钟依赖要算清漂移方向（见
  test/common/GetCropIDTest.hx 类头）。
- **SymbolClass 异步窗口吞「构造器返回后」的子件写**：`Crop_*_3` 是单帧
  符号、三个 step 子件全摆上时间轴，库**首次**拉起时 bind 只把实例入队
  （SymbolClass.hx 的 pending），构造器返回后 onCropLoaded 立即写 step1/2/3
  显隐——时间轴还没挂上，`getChildByName` 恒 null、写全丢；attach 后挂上
  的是「三档全显」的原始态（原版 SymbolClass 类定义即同步绑定，写的时候
  时间轴必然已在，没有这个窗口）。修法在 shim：`SymbolClass.afterAttach
  (target, fn)` 把待应用的写登记进 pending 条目、attach 后按登记序重放
  （已挂上则立即执行）；fn 捕获值在登记时定型，等价原版同步求值。防：
  新增符号 shim 后调用方若在 new 之后立即写**子件**（显隐/定位），一律走
  afterAttach；写实例自身的属性（name/cacheAsBitmap）不受窗口影响、照直
  写。
- **状态数组字母字段的语义只能由下发它的 PHP 行定，别按位置猜**：
  farmlandstatus 的 `{"a":2,"b":6,…}` 里 a 才是作物号、b 是 cropStatus
  （farmlandstatus_getoutput.php:62 `"cId":' . $a` 一行定死），#8 前几轮
  按「b 是第一个有语义差别的字段」猜成作物号，把快照读成「0 号地 cId=6、
  1..23 号地 cId=1」，libraries.xml 照错收了 Crop_1_1..4/Crop_6_0..4 十档、
  类头注释还把白萝卜的名字安到 cId=1 上；visit 4 attempt 1 的 CI 只报
  一条 404（缺 Crop_2_3），反查才现形。连带发现 SceneDecorLibrariesTest
  类头「billboard=9 不在 uid=1 数据里」也是同一类猜错（decorative 列确实
  没有 9，但 user_run.php:206 是按 activeItem 补发槽 9 的——快照 90001，
  看板在冒烟窗口内）——append-only 改不了，纠正落在
  CropLifecycleLibrariesTest 类头和 farmscene.md。防：字母协议/字段语义
  一律找到**拼 JSON 的那行 PHP**；「X 不在数据里」的断言要区分「列里
  没有」和「另一来源补发」两回事。
- **作物档位类名永远不出 4**：Crop.as:93-99 把 3/4/5 折叠成 _classStep=3，
  4 档类名（`Crop_<cId>_4`）构造不出来；公共分支类名带**未折叠**档位
  （Crop_1_6，素材却在 Crop_1_4.swf 里、URL 才折叠 6→4）。前几轮「生长档
  0..4，5/6 档折叠 4/3」的框架两头都错。防：涉 Crop 的库/类清单先从
  setState/onCropLoaded 的折叠行推，别从文件名枚举。
- **同名 swf 撞库名装错图，CI 冒烟不拦**：`diy/board/1.swf` 与 `diy/1.swf`
  文件名相同，LocalSwfLoader 按文件名映射库名都得到 "1"——看板槽组装载
  进的是 diy/1 背景图，无 404、无报错，冒烟只能确认「没有 404」确认不了
  「装的是对的图」（画面比对门禁在后）。修法：LocalSwfLoader 对
  diy/board/ 特判加 `board_` 前缀消歧，libraries.xml 用同款 id
  `board_1`，CropLifecycleLibrariesTest 钉「看板与背景映射必须不同库名」。
  防：新入库的 module swf 文件名先查是否与既有条目撞名；撞了就目录前缀
  消歧 + 断言，别等画面门禁。
- **stub 的类形态保真是审查条款，不是「没人调用就能省」**（implement
  驳回轮 4 点里的 3 点）：Panel 构造器默认值写成 `"Window"`（原文
  `"Panel"`，TitleWindow 的才是 `"Window"`）、Button 构造器整个签名没写
  （原文 `(String="Button", Function=null)`）、AllianceActivityManager
  register 真写表而 retrive 恒 null（半真半 stub 不对称，写出「注册了
  却取不回」）——当时都以「本片无调用方/无行为影响」为由省掉，全被驳。
  防：stub 只免**方法体**，构造器签名/默认值/字段表/成对成员照原文抄；
  一两行的成员直接真实现，别留半截。

## 2026-11 · #9（工具区 uitools）

- **大写开头的包段在 Haxe 里 import 不到**：`module.mainScene.npc.
  MonthEnd`（MonthEndWin 的包）任一引用形态全编译红——Haxe 把大写开头
  的 dot-path 段解析成**模块名**而非包段（`.*` 通配同样失败）。备选
  「MonthEnd.hx 模块文件装类」能编但腐蚀规范类型名（掉包段）。修法：
  目录改小写 `monthend`，类名/文件名不动（ShortcutBar 案例）。
  防：AS3→Haxe 建包先查有没有大写开头段，有就整段小写并在类头标
  PORT-NOTE。
- **Haxe 属性覆写只能覆 accessor，不能扩 accessor 也不能重声明**：
  基类 `(get,never)` 想在子类变 `(get,set)`——编译红「Invalid
  accessor」；子类 `override public var x(get,set)` 重声明——同样红。
  正确形态：属性声明**只在基类一次**、accessor kind 按子类需要取宽
  （基类挂 no-op set 垫底 + PORT-NOTE），子类只 `override` get_/set_
  函数，虚派发接管（ScrollBase.content → Container 案例，probe 验证）。
- **Haxe private 子类可见，原版「子类直写父类私有字段」照抄**：
  ShortcutBar 写 `direction = Direction.HORIZONTAL`（Box 私有）、
  `_vScrollPolicy = ScrollPolicy.OFF`（ScrollBase 私有）——别顺手补
  public，改可见性才是偏差。
- **AS3 `x != obj["k"]` 的 diff 比较侧不能先收敛**：updateOfflineStatus
  原文比较侧是裸 `param1["b"]`（int vs undefined：0 != undefined 成立，
  **缺键算变化**）、赋值侧才 `as int`。先 `As3.intOf` 再比会把缺键
  折成 0 != 0、吞掉整次派发（write-tests 的用例逮住：expected 1 实得
  0）。防：全局搜 `intOf(Reflect.field` 核对它只出现在赋值侧；
  FarmLandModel.hx:1172 的裸比形态是标准写法。
- **`Math.NaN` 不是合法默认参**：Haxe 默认参要字面量常量。NaN 语义写
  `Null<Float> = null` + ctor 里 `== null ? Math.NaN : x` 归一
  （ScrollEvent ctor，原文 `Number = NaN`）。
- **openfl 与 flash 的 API 有缺位/挪位**：`IOErrorEvent.NETWORK_ERROR`
  在 openfl 被注释（AIR-only）——按 AS3 常量值字面量 `"networkError"`
  注册；`BitmapFilter` 在 `openfl.filters` 不在 display（UIController
  import 修正）。防：flash.* → openfl.* 不是纯前缀替换，编译红先查
  openfl 源（`/usr/local/lib/haxelib/openfl/9,5,2`）。
- **根目录符号 shim 要显式 `import shim.SymbolClass`**：根包类（ToolBarBg/
  PackBarBg）不像 `package xxx` 类那样能裸解析 shim 包——首编报
  Unknown identifier。ItemLoading/ToolBarBg/PackBarBg 三件同模式。
- **忠实 ctor 在 eval 会因素材抛 #2007，纯状态机测试走
  `Type.createEmptyInstance`**：ToolBar 的 ctor new 素材会 addChild
  null（eval 立抛），但 setCursor/onKeyUp 是纯逻辑——空实例 + 手工钉
  字段驱动（ToolBarTest 先例）。别为测试改 ctor。
- **DefineButton2 按钮符号的垫片基类是 SimpleButton，不是 MovieClip**
  ：#9 工具条素材（ToolHand/ToolHoe 等全部）在 swf 里是 DefineButton2
  tag——AnimateButtonSymbol.__constructor 往实例写 downState/四态，js
  上 MovieClip 基类直接炸 `set_downState is not a function`（nodeboot
  点「收获」按钮即崩才发现）。修法：`extends SimpleButton` +
  `SymbolClass.bindButton`（bind/bindButton 共用 pending，target 放宽
  DisplayObject）。防：新增符号 shim 前先 probe swf 的 tag 类型
  （DefineButton/DefineButton2 char id × SymbolClass 对应），规则已进
  assets.md 符号 shim 节。
- **`Dictionary<Dynamic, Dynamic>` 落 StringMap，函数/对象键被 JS 对象
  键强转成字符串**：openfl Dictionary 是 `@:multiType`，K=Dynamic 时
  按 @:to 列表**第一个**（toStringMap）统一——UIComponent.renderCalls
  的键是方法闭包，RENDER 帧重放时字符串键 `apply` 直接 TypeError；
  EffectManager.effectInstances 键是 DisplayObject 同坑。修法：K 写成
  具体类型（`Dictionary<Dynamic->Void, …>`/`Dictionary<DisplayObject,
  …>`）落 ObjectMap，语义同 AS3 Dictionary 对象键。防：见到
  `new Dictionary<Dynamic,` 全局搜掉，键永远写实际类型。
- **AS3 `new Date("7/20/2012 00:00:00")` 解析不了得 NaN、不抛；Haxe
  `Date.fromString` 对美式串直接抛**：Settings.isGiftTime 的
  monthEnds 配置串就是美式 m/d/Y（xml.php 真实载荷），启动链
  setConfigDataModel 必经——原以为该分支不可达，Main.hx:253 打脸。
  修法：`As3.dateOf`（失败回 null）+ null 时按 NaN 语义代入（比较恒
  false）。防：原版 `new Date(单字符串参)` 一律 dateOf + null 守卫，
  别信「这个串解析不了、分支死代码」——原版解析不了**不等于分支不走**。
- **注册 Font 名字传 null 炸 AnimateDynamicTextSymbol 的兜底字体匹配**
  ：swf 文本符号实例化时若字体未嵌，兜底逻辑 `Font.enumerateFonts()` 循
  环里 `font.name.replace`——我们 `Main_EMBED_FONT_A` 桩 Font 以
  `new Font()`（name=null）注册，#9 绑 ToolUpgradeNew 时栈就断在
  replace。修法：`super("embedFontA")` 传原 fontName。防：桩类基类
  ctor 的可选参别省——先查消费方拿它做什么再定默认值。
- **openfl 的 at-target 阶段不放捕获监听；模拟点击必须点显示对象的
  子节点**：FarmLandsView 把 CLICK 监听 `useCapture=true` 注册在
  LandItemRender **本体**（FarmLandsView.hx:143），openfl 的
  `EventDispatcher.__dispatchEvent` 按
  `listener.useCapture == (phase == CAPTURING)` 过滤——直点本体
  （`land.dispatchEvent(click)`）一枪不发（drive9 全部
  act=harvest/scarify/planting/water 断言连红、又全被「树里本来就
  有」的弱断言掩护成假绿的来源）。真实鼠标命中的是 LandTile 挂进地块
  项的**底图子节点**，监听在捕获阶段触发、currentTarget==地块项
  （onMouseEvent 的 CLICK 分支正按 currentTarget 判
  `__FarmlandItem__`）。防：驱动器/本地对拍模拟点击，先看监听注册的
  useCapture 与挂载层级——捕获监听派发 target 必须是它的后代。
- **构建产物把 Haxe 类全关进 lime 的 IIFE，node 侧够不到类与
  MouseEvent 构造器；驱动句柄从 shim.Harness 出**：nodeboot --drive
  的驱动器拿不到 `openfl_Lib`/`$hxClasses`（只有 `globalThis.lime`
  被导出）。修法：`shim/Harness.hx` 在既有 `__openflFarmReady`
  注入点同时挂 `window.__openflFarmDrive = {stage, MouseEvent,
  KeyboardEvent}`（CI/浏览器侧无人读，纯本地证据链胶水）。配套：
  nodeboot 的 mync 服务器按 mod/act 换 fixture（`mync-<mod>-<act>.
  json`，按 legacy PHP echo 模板造）+ myncLog 抓 POST body；Haxe 属性
  在 js 产物上是 get_x()/set_x()、类匹配走 `o.__class__.__name__`。
  防：断言「显示树里出现了 X」必须拿**对起点的增量**（快照前后计数），
  别拿静态存在当证据——boot 树里本来就飘着别的 Floating/Crop。
- **`ERR_NETWORK_CHANGED` 先找是谁的请求在挂死，别先declare基建抖动**：
  #9 attempt 2 曾把它归类「runner 宿主网络事件、没有代码修法」而原样重跑——
  attempt 3 推翻：**传输层错照样有代码侧根因**。完整机制：CI 用真实快照后端，
  `user_run` 下发 `headPic`（user_run.php:276）＝快照配置的
  `UC_API=http://192.168.218.129/ucenter`（legacy/snapshot/home-config.php:45，
  参考部署的**局域网地址**）拼 `/avatar.php`；#9 新翻的 PersonInfo 在启动链必发
  这个头像请求（updateHostInfo → set_url → Loader.load）——runner 上该地址
  不可路由，SYN 被丢、请求挂死，恰好被 runner 网络事件杀掉 → 唯一一条
  `console.error: net::ERR_NETWORK_CHANGED` → web-smoke 红。每次 CI 同样发、
  同样挂死、同样被杀——两轮同点红不是抖动，是**注定失败的启动期请求**。
  nodeboot 一直绿的原因是双重的：fixture 里 headPic 是空串（守卫跳过加载，
  请求根本不发）＋XHR shim 对出网请求无计数（发出去也看不见）。修法：
  头像出口并入 `shim/QQOutlets.loadImage`（no-qzone-jsapi 决策族，deviations
  候选待人登记；原版跑本部署包同样取不到头像 → 空头像框，视觉不变）；
  nodeboot 的 XHR shim 补「出网请求＝必死资源错」tripwire（计数 + 打栈 +
  不真发，避免随环境漂移），fixture headPic 换成真实下发值，先本地复现
  （红）再验修复（绿）。防：smoke 资源错先分两类没错，但分类前必须先
  **定位到具体请求**——浏览器日志不给 URL，交叉证据只有 nodeboot：把 fixture
  值换成 legacy/snapshot 真实载荷再看出网栈；`ERR_NETWORK_CHANGED` 本身
  只说明「请求挂死时被网络事件杀」，挂死的请求是谁才是要查的。
- **AS3 C 风格 for 的 continue 仍走尾自增，直译 while 必须照抄自增**：
  Session.addReward（Session.as:199）原文 `for(; _loc8_<len; _loc8_++)`，
  体内 `continue` 照常推进；直译成 while + 尾部自增后，continue 跳过自增 →
  任一元素缺 eType/type 键就**死循环**（ShortcutBar.onLevelUpGift/
  setGiftData/onClicked、UIController.onLevelUpGiftAccepted 四条入口可达，
  implement 驳回轮逮住）。NavigationBar ctor :97 同坑早有先例注释，Session
  这处漏了。防：译 C 风格 for 要么写 `for (_loc8_ in 0...len)`，要么 continue
  前补 `_loc8_++`；全局搜 `continue` 核对所在循环的自增形态。
- **openfl get/set 属性的裸写和裸读一样落空**：ToolBoxBar.addToolBtn 的
  `_loc3_.name = param1`（_loc3_ 为 Dynamic）在 js 上落不到 set_name、只挂
  影子普通字段——onToolClick 的强类型读恒 ""，工具箱按钮全灭。修法
  `(_loc3_ : DisplayObject).name = param1`（NavigationBar ctor 按钮具名
  同款）。防：#8 的裸读条目只防了读侧；Dynamic 上的 openfl 属性**赋值**要
  另全局搜一遍核对。
- **e.target/currentTarget 的 `.name` 路由读是系统性雷区，别一处一处等
  CI**：openfl Event 的 target/currentTarget 静态是 Object（=Dynamic），鼠标
  处理器里 `param1.target.name` 裸读在 js 恒 undefined——#9 驳回轮 6 类十
  余处一次现形（ShortcutBar/LeftSideToolBar/PersonInfo/NavigationBar 的点击/
  悬停分发全灭；web-smoke 的驱动只点工具条与地块，这些 widget 点不到，所以
  不红）。防：新译事件处理器凡按 target 名分发，一律
  `(param1.target : DisplayObject).name` 起手（FarmLandsView 先例）；同因的
  `supermarketMove` 裸读 `_loc3_.x/.y` 会 NaN 漂移，坐标读同规则。
- **AS3 下标键的隐式数组强转走 toString()=join(",")**：
  StringUtil.getChineseNum 的 `_loc3_[_loc4_]`（_loc4_ 是 Array）——AS3 键
  强转成 "5"/"2,3"，Haxe `Std.string(Array)` 出 "[5]" 永远查不中数字表。
  修法按 AS3 语义 `_loc4_.join(",")`。教训的教训：该函数 PORT-NOTE 原本就
  写着「Array→String "5" 或 "2,3"」，实现却走了 Std.string——PORT-NOTE 与
  实现对不上时以原文推演为准，别照抄既有实现。
- **静态目标的 null-vs-Int 容器内就能提前抓——cpp typer 不需要 hxcpp**：
  同一处修法自己又踩了 CLAUDE.md 静态目标规则（`var idx:Int =
  Std.parseInt(key)` + `idx != null`），eval/html5/单测全绿，驳回方用 cpp
  typer 一行逮住。CLAUDE.md「容器编不了 android」≠「查不了」：typer 错误
  在 hxcpp 后端生成**之前**全量出，日志末尾只剩 `Error: Library hxcpp is
  not installed`（Build failed）恰是「typer 已过」的标志。做法：复用
  `export/html5/haxe/debug.hxml` 的 classpath 与前三个 `--macro`
  （ExtraParams/DefineMacro/AssetsMacro），去掉 html5 专属 `-D`
  （lime-webgl/lime-dom/howlerjs/lime-html5 等）与 `-main ApplicationMain`，
  换 `-cpp /tmp/out` + 每包一条 `--macro include('包名', true)` 强制全量
  类型化（不依赖测试可达性）；src 根级散类用 `--macro include('', true,
  null, ['src'])`（4.3.6 实际签名 `include(pack, rec, ignore, classPaths,
  strict)`，classPaths 必须限定 `['src']`——不限会把 swf 库 classpath 根的
  SWFTimelineContainer 一起扫进来，它 import format 只供 tools 用，属扫描
  假信号）。防：改动凡涉 null/NaN/Int 判空，收工前跑这两条扫描（临时探针
  类实测植入错误能被抓到），别留给 android CI 才现形；修 bug 引入的**新**
  代码同样过一遍 CLAUDE.md 的静态目标清单。

## 2026-11 · #17（T1 场景运行器，write-tests 阶段）

- **utest 的 Assert 是「记录后继续」，不是抛错中断**：Assert.fail/notNull
  之后方法体会接着跑（test_issue17_deliverables_present 三条 FFF 全录即是
  证据）——「文件缺失」类加载助手在 Assert.fail 后必须 `return null`、调用
  方跟空值守卫 return；直接落到 File.getContent 会再抛一条，报告里一条
  失败变「失败 + ERROR」两行噪音（ScenarioRunnerContractTest.loadJson 的
  三段式写法）。防：写缺文件/缺字段路径时按「fail → return null → 守卫
  return」，别依赖 Assert 替你截断；另外消息字符串里要字面 `$xxx`（如
  PHP 的 `$mod_list`）得写 `$$xxx`，`$` 后跟标识符会被当成插值编译错。

## 2026-11 · #17（T1 场景运行器，implement 阶段）

- **mync 应答不带 place 回显会把操作落到别的地块**：真实 PHP 把请求的
  place 回显进应答的 farmlandIndex（farmlandstatus_planting.php:79、
  water :65、harvest :94-95），客户端按**应答的** farmlandIndex 落地
  （FarmLandModel.onOperateSuccessPlant 等）——nodeboot 的按 act fixture
  （farmlandIndex=0）应答「种 4 号地」的请求时把 land0 的 _step 重置成 0，
  后续 harvest 被 canHavest 的 _step==5 守卫静默吞掉（无请求、无报错）。
  修法：nodeboot 按 `mync-<mod>-<act>-<place>.json` → `mync-<mod>-<act>.
  json` → user_run 整包分档。防：给交互链换地块跑，先看应答 echo 的
  farmlandIndex 是不是「请求的 place」，不是就补 -<place> fixture。
- **POST body 的 farmKey/farmTime 随墙钟漂移，进基线 diff 必红**：
  farmTime=CommonData.serverTime 随经过秒数走（CommonData.hx:144-148，
  实测 user_run 恒 0、操作请求每秒+1），farmKey=MD5(farmTime+盐)
  （Main.hx:230-236）。同一次行为两次运行必不同；scenario.mjs 记录时剥
  这两个键后实测两次运行字节级一致。防：跨侧（Ruffle）基线导出剥同样的
  键；任何「录请求做对比」的格式都要先分清哪些参数是时间敏感的校验材料。
- **新工作区 nodeboot 永不就绪，先想 assets/legacy 同步**：assets/legacy/
  不入库（构建时 scripts/sync-legacy-assets.sh 同步），新克隆/新容器里
  没有——库全 404、`__openflFarmReady` 永不置位、30s 看门狗超时，日志里
  只见 `/lite_ui_v_0?数字` 一条 404。防：跑 nodeboot/scenario 前确认
  assets/legacy/ 已同步（本地跑一遍 sync 脚本即可，不违规）。
  反面坑（issue #325 2026-12-25 本容器实测）：没有 assets/legacy 时
  `openfl build Project.xml html5` 反而快——4656 个 library 全走
  "Could not find library file" 警告后跳过、exit 0、10 分钟内走完（两次
  实测）；一旦为别的目的跑了 sync，同一命令切到逐库 "Processing
  library" 全量处理，实测 20 分钟只到 4270/4656（aswf 族 2-4 库/分钟）
  即被容器后台时限杀掉，门禁等不完。防：只为过门禁时别同步；带全量
  资产的构建交给 CI web-build，本地别替它跑。

## 2026-11 · #10（V4 真机）

- **素材剪辑上的动态属性，静态目标（cpp）不能裸写**：原版 AS3 在 swf 素材
  剪辑上随手挂属性（`clip.tipText = ...`、`dogTip.effect = Move`）。翻译后
  素材剪辑是编译类实例（swf.exporters.animate.*）——html5/JS 上 Dynamic
  裸写落自有字段照常跑，android（cpp）上对不存在的字段写入报
  `Invalid field:tipText`（真机 logcat 实证：3 次后进程死亡），写入丢弃后
  读取 null 再崩。防：挂动态属性一律走 `src/shim/ClipProps.hx` 侧表
  （读写同通道、所有目标同一语义，`ClipPropsTest` 在 eval 单测里兜着）；
  事件处理器里读挂过的属性同样走 ClipProps.get。html5 绿≠真机绿，这类差异
  只在设备上现形——真机 logcat 的 `trace` 标签带 Haxe 文件:行，直接指到
  死点。
- **dogTip.tipText 这类「剪辑.名字」其实是具名子实例**：AS3 剪辑点取按
  子名解析到时间轴上的实例（`.htmlText` 是 TextField 证据），不是动态
  字段——hasField 双查在**所有**目标恒跳过（html5 也一直没文字，隐性
  退化没人发现）。防：剪辑点取 + 后续真属性操作（htmlText/text）的组合，
  按「具名子实例」处理，走 `As3.childOf`（先反射后 getChildByName）。
- **AS3 有、openfl 没有的属性，Dynamic 写同样是 Invalid field**：第二处
  真机闪退是 `Invalid field:enabled`（NavigationBar.currentUserChanged 的
  `m_buttons[NAV_MC].enabled`）——AS3 MovieClip.enabled 是按钮态真属性，
  openfl MovieClip 没实现。判别法：翻 openfl API 有没有这个属性；有 →
  cast 回真类型写（FarmLandController VIP 窗口的 tfHrs/tfQD/tf1/tfSum/
  btnOK 一族同批加固），没有 → ClipProps 侧表 + deviations.json 登记
  （movieclip-enabled-side-table）。防：真机修闪退别只修报出来的那一个
  字段，grep 同函数/同路径的 Dynamic 裸写一次清完，否则每轮 APK 10 分钟
  换一个字段名。
- **照译的 `stage.scaleMode = NO_SCALE` 在 Android 上是拆掉播放器盒子，
  不是 no-op**：原版 Flash 播放器盒子被 nc.htm 钉死在 860×500，NO_SCALE
  的「窗口变了不重缩放」从不发生、舞台读数恒 860×500；openfl 上 FarmLite
  构造器把 NO_SCALE 照译上去后，Android 全屏 surface（2340×1080）成为
  舞台尺寸——内容原尺寸锚左上，ToolBar/NavigationBar/FarmStage 等一切
  按 stageWidth/stageHeight 定位的 UI 全散（真机第三轮实证）。修法在宿主：
  `shim.PlayerBox.install()` 于 super() 后重映射视口（终态＝铺满全屏
  1024×自适应高，所有者 2026-11-21 拍板，deviations.json
  android-fullbleed-viewport），读舞台尺寸的翻译代码零改动。防：原版依赖
  播放器环境兜住的行为（盒子尺寸/对齐/缩放），先想它在 openfl 各目标
  的等价物，缺的归 Main.hx 宿主或 src/shim/ 补，别让照译代码背锅。
- **Android 上 openfl 文本是单字体整段渲染、无逐字形回退，设备字体请求
  全部落空**：原版动态文本用设备字体（Verdana/SimSun/微软雅黑），浏览器
  逐字形回退到系统 CJK 字体所以有汉字；openfl native 的
  TextEngine.getFontInstance 找不到名字就落 Android _serif 默认
  （DroidSerif，无 CJK）→ 汉字全部空白（#10 真机第四轮实证）。修法
  `shim.DeviceFonts`：一个真系统 CJK 字体（lime native 每实例 memcpy
  一份字体字节，**多实例＝多份 5-20MB**，必须共享 src face）+ 别名挂
  请求名与 getDefaultFont 的路径串（findFont 两类匹配都覆盖）。防：
  凡「html5 绿、真机汉字空」类文字问题先查 TextEngine 字体解析链，别猜
  翻译缺漏；加字体别名先看 lime Font.cpp 的拷贝行为再定实例数。

## 2026-11 · #18（farm-basic 收尾：qui 全量 + 管理器 + levelup + greensock core）

- **AS3 密封类 hasOwnProperty ≠ Reflect.hasField**：js/eval 的 hasField 只
  看实例物理字段，原型方法（TitleWindow.keyEnter，PopUpLayer.stageKeyUp
  按名调它）和 get/set 存取器属性（UIComponent.toolTip，ToolTipLayer 靠它
  显提示）都查不到——照字面译 hasField 会把这两条行为链静默断掉（编译绿、
  门禁也未必立刻红）。防：`x.hasOwnProperty("名")` 译成 `As3.hasProp`
  （hasField || field != null **沿原型链**——原型方法由此关可见；但它
  **不走属性存取器**：js/eval 没有 JS 存取器语义，(get,set) 属性没有
  名为 name 的物理字段、裸 `o[name]` 读写都不认，存取器半边 #138 才用
  get_/set_ 闭包关、#144 再补 `__properties__` 登记表关补齐，见
  shim/As3.hx 头注）。
- **swf 符号「大写包段.小写类段」的注册键要 @:native**：`Update.bigPanel`
  这类符号名不能照原路径声明——Haxe 点路径把大写开头段解析为模块名
  （monthend-package-lowercase deviations 同因，import 直接 Type not
  found）。修法：root 包建大写类 + `@:native("Update.bigPanel")` 改运行时
  注册键，`Utils.getMaterial` 反射字符串一字不动（UpdateBigPanel.hx 等 7 枚）。
- **EffectManager 的 In/Out 第 4 参是 `...rest` 不是单参**：ToolTipLayer
  `EffectManager.In(this,tip,cb,this._toolTip)` 是「回调参数表」——stub 侧
  收成 `[this._toolTip]`，PopUpLayer 同（`[param1]`）；真身翻译时 rest →
  `args:Array<Dynamic>` 按 CLAUDE.md ...rest 规则。
- **openfl 泛型 addEventListener 可以用 Dynamic 覆写**：ExtLoader 转发
  COMPLETE/PROGRESS 到 contentLoaderInfo 的 `override public function
  addEventListener(param1:String, param2:Dynamic, ...)` —— openfl 的
  `<T>(EventType<T>, T->Void)` 与 Dynamic 双向统一，直接编过；别为覆写
  改调用方类型。
- **swf 符号具名子件的写路径 = As3.childOf + Reflect.setProperty**：
  `panelUI["levelTxt"].htmlText = ...` 在 openfl 动画运行时里子件不是实例
  字段（#8 Crop step1 先例），childOf（字段→getChildByName）取；写必须走
  setProperty，js 裸 Dynamic 写只落影子字段。`.y +=` 这类读写混合按
  getProperty + setProperty 两步拆（LevelUpWindow.createPanel 全套）。
- **include 全量 cpp typer 扫描是唯一真实编译检查，html5 绿不算数**：
  本轮新译的窗口链/levelup 类全都 dce 不可达（ApplicationMain 起没有任何
  引用链），`openfl build html5` 根本不解析这些文件——8 处硬错（protected
  关键字、无父类 super()、Float→Int、extends abstract、cast 带参、
  openfl 缺常量）在 html5 全绿的情况下躺着过了全部门禁，靠 #15 的
  `--macro include("", true, [...], ["src"])` + `-cpp` 扫描才暴露。
  新译代码即使全部门禁绿也要跑一遍扫描；只到 `Library hxcpp is not
  installed` 即算通过。两个配置坑：小写模块名（mx_internal.hx，对应关系
  钉死文件名）解析器拒载，必须进 include 的 exclude 表；include 的
  classPaths 参数必须限 `["src"]`，否则 swf 库 classpath 根下的
  SWFTimelineContainer 等也进扫描报无关错。
- **unsafe cast 的目标类型参数必须是 Dynamic**：`cast(x, Array<Seed>)`
  恒红（源是 Dynamic 也救不了），只有 `Array<Dynamic>` 合法。带类型的
  AS3 for-each 照 `for (_loc3_:Seed in cast(x, Array<Dynamic>))` 译——
  预声明的循环变量保 Seed，Dynamic 迭代元素隐式统一（Player.hx:123 起
  全仓 cast 到 Array<Dynamic> 是唯一合法形态）。
- **openfl 的 ByteArray 是 abstract，不能 extends**：openfl 9 起
  `abstract ByteArray(ByteArrayData)`，AS3 的 `extends ByteArray` 直接
  "Should extend by using a class"。改继承底层运行时类 ByteArrayData
  （模块子类型，全限定 `openfl.utils.ByteArray.ByteArrayData`，裸
  `openfl.utils.ByteArrayData` Type not found）——abstract 对 ByteArrayData
  双向隐式转换，IS-A 语义不破（mx/core/ByteArrayAsset.hx PORT-NOTE）。
- **FFDec 在无父类构造器里也照印 super()，Haxe 无父类不可调**：
  WindowLabelMaker/WindowTabBarMaker（以及 PluginProxy）原样照抄的
  `super();` 编译红——AS3 一切类默认继承 Object 所以反编译里句句有；Haxe
  无 extends 的类直接删掉这行，其余构造体照抄。
- **openfl/events/IOErrorEvent 缺 DISK/NETWORK/VERIFY_ERROR 常量**：
  openfl 源码里这三行被注释掉（IOErrorEvent.hx:20,76,77）不可引用；
  Flash Player 原值是普通字符串（"diskError"/"networkError"/"verifyError"），
  照值内联 + 注明出处（ExtLoader.addEventListener PORT-NOTE）。
- **AS3 splice(pos, 0, item) 的零删插入 = Haxe Array.insert**：
  Haxe 的 splice(pos, len) 没有 ...values 插入参，照抄 arity 直接
  "Too many arguments"；删除用途照抄可用（全仓 7 处先例），插入用途换
  insert（TileBase.addElementAt）。

## 2026-11 · #18（实现返工：review 驳回六项 + 扫尾）

- **Haxe 方法全虚，原版的 `super.init()` 必须照写**：BaseWindow.as:47 的
  `super.init()` 是非虚直落（Container→UIComponent：setSkin/setSize/
  setEnabled、_inited=true）；Haxe 里 `this.init()` 虚分派到最派生覆写
  （LevelAndExperience.init 不调 super），基类初始化整段静默丢失。防：
  AS3 源里的 `super.方法()` 一律照抄成 `super.方法()`，别顺手改
  this.；Haxe 的 private 对子类可见、super 可调，编得过。
- **推演出「原版本来就坏」之前，先拿原版运行画面核对**（#228 复盘：
  「AS3 String + Number 是拼接」那条结论是推演、不是事实，已废）：
  TileList.as:134 `_data[_loc2_ + _loc3_ * maxGrop]` 曾被推演成字符串拼接
  （「for-in 键是 String」），进而定成「原版绑定本来就是坏的」照抄了拼接
  语义（As3.arrayIndex）。真机现象（商店/仓库全格沙漏「加载中」）反推
  才发现推演错了：AVM2 的 for-in 键**保持写入时的形态**（TileList.as:92
  按 int 写入 groupChild → 键就是 int），`+` 是数值加 → 行主序平铺绑定，
  原版 PC 商店/仓库的完整有序画面即行为证据。CLAUDE.md 的依据序
  （legacy 运行行为 > 语言推演）在此具体化：**语言律师式推演只能立假设，
  能拿原版运行画面/录迹核对的必须先核对**，推演与现象打架时以现象为准、
  推演退位并回改译文与教训两条。防的具体件：#228 修复只改取值表达式
  （TileList.hx:144-145，键 As3.intOf 转回 int + As3.arrAt 越界 null），
  回归门是场景对拍侧的 tilesObserved（WarehouseScenarioContractTest 三侧
  合同 + warehouse.json 重建基线），单测表（As3ArrayIndexTest）断言本体
  不动——出处/命名框架（类头 + 原 testTileListConcatKeyBinding）由
  write-tests 轮重注/改名（testMultiDigitStringKeyLookup，TileList 拼接链
  叙述摘除、出处改挂真字符串键调用点）；arrayIndex 本体仍服务真字符串键
  调用点（FarmCommand/Profile*/FriendsModel），本体头注里援引 TileList.as:134
  当动机的一句已失实（issue 禁碰本体，另行登记 FOLLOW-UP）。
- **openfl Dictionary 的 multiType 按 K 解析，`Dictionary<Dynamic,…>` 是
  StringMap**：K=Dynamic 撞上 @:to 首选 `toStringMap<K:String>`，对象键
  `.set` 在 eval 直接抛 "Unexpected value VObject(...), expected string"
  （实测）；AS3 Dictionary 混键种一表（ViewStack.as:25 按 name 字符串键
  读、:28 按对象键写——读门恒过、去重从未生效，照译死门）要用
  `Dictionary<{}, Bool>`（解析成 ObjectMap，String 可与 {} 统一，
  字符串读恒 miss=AS3 的 undefined）。
- **AS3 Number 字段默认 NaN，Haxe Float 零初始化成 0.0**：
  TweenCore.as:44 `_pauseTime:Number` 未暂停时是 NaN，setTotalTime:274 的
  `Boolean(x) || x == 0` 门靠它才走 timeline 分支；零初始化误命中 `== 0`
  分支。防：AS3 里没赋初值的 Number 字段，Haxe 侧显式 `= Math.NaN`
  （局部变量同理；NaN 默认**参**仍禁，见 ScrollEvent 先例）。
- **AS3 `final class` 的 final 要照写**：Haxe 类不写 extends 也能被继承，
  「不写 extends 即 final 语义近似」是错觉（Payment 被驳）；公共 API
  契约差一词，照抄 `final class`。
- **`Utils.getMaterial(x) as T` 别译成双调**：条件/取值各调一次会构造两份
  符号壳（LevelUpWindow×5、BaseTileItem×2、SeedItemRender、LandRender 均
  踩过）——取一次进局部再 `Std.isOfType` 门 + 直取；`as T` 的失配落
  null 语义也在这一步保住（ContentWindow 的 `as String` 曾被丢，
  非 String 值原版落 null、端口裸透传）。

## 2026-11 · #18（implement attempt 2：main 合并后受保护文件回基线）

- **orchestrator 把 main 并进任务分支后，受保护/append-only 文件相对本
  阶段基线会出现「不是我写的 diff」**：34166ac3（merge 2e0b4a1e ⊕ main
  e43a669f）把 main 的 TestMain.hx 注册块（#10 ClipPropsTest 两行）带进
  工作树，stage 门禁按「本阶段基线（write-tests commit）→ 工作树」判
  append-only 违规，整轮 attempt 在任何检查前被拒——diff 来源是 merge
  也照样拒。恢复：驳回信点名哪个文件就用信里给的基线 commit 精确恢复
  （`git checkout <基线> -- <file>`），恢复完该文件的其余内容（来自
  main 的 CLAUDE.md/spec 等）**不要顺手一起恢复**——信没点名的动了
  反而是新违规。本轮恢复后 TestMain.hx 少了 main 的 ClipPropsTest 注册
  行，`haxe test.hxml` 只编 TestMain 可达闭包、未注册的 ClipPropsTest.hx
  不参编，全绿不受影响；回 main 的最终合并由 orchestrator/人解决。
- **merge 轮开工先自查受保护文件对基线的 diff**（`git diff <基线> --
  test/ Project.xml *.hxml`），在写任何代码前把点名文件恢复掉，别把
  一整轮花在会被预检拒掉的树上。

## 2026-11 · #18（write-tests 3/4 驳回后的 implement 返工：数字 id 形状是承重的）

- **fixture 的字段形状和值一样是测试对象**：nc_data.php 的作物 id 是 JSON
  **数字**（:6020 `"id": 1`），早期 fixture 钉成字符串，恰好绕开两处 AS3
  数字↔字符串隐式转换（Settings.as:390 松等、LevelUpModel.as:105 String
  形参收数字实参的隐式强转），exclude_seeds 过滤静默失效也测不出来——
  review-tests 连驳两轮才现形。「fixture 从真实载荷抽、改内容不可」对
  **形状**同样成立：数字就钉数字。防：写用例前先到拼 JSON 的 PHP/配置
  里确认字面形状，别按 Haxe 类型的直觉起 fixture。
- **AS3 松等的 String 一侧可以是形参/变量，不止字面量**：lessons #8 的
  防线（`== "字面量"` 一律 eqString）grep 不出这一批——Settings 四个
  getXxxByID（fish_info/secondList/item_info/crops，Settings.as:104/162/
  238/:390）与 FarmLiteModel.as:383 都是 `_loc3_["id"] == param1`，param1
  是 String 变量。本轮五个点全改 eqString。防：Dynamic 与 String 的比较
  一律 eqString，右侧不论是字面量还是变量。
- **数字实参 → String 形参的隐式强转要显式复刻**：原版
  `isNotShow(_loc3_["id"])` 把数字 256 强转 "256" 才命中 exclude_seeds；
  Haxe 裸传数字时 indexOf 严格等值恒 miss（js/eval 不报错、静默失效）。
  防：传参处显式 `Std.string(...)` + PORT-NOTE。
- **同形状全库扫尾**：`grep 'Reflect.field(...) == 变量'` 收尾——
  PopUpManager.hx:68/99 是对象引用比较（AS3/AS3 语义相同，不改）；
  ConfigMerger.hx:161 是第三种变体 `Dynamic == Dynamic`（两表 id 双数字/
  双字符串形状不一致时 AS3 松等命中、严格 miss 会把本该合并的条目
  当新条目追加），无测试钉住且在 #7 的合并中枢路径上，未动、列为
  deviations 候选待人裁决。

## 2026-11 · #19（messages 两族：Master2 侧翻译 + cpp typer 全量扫描）

- **cpp typer 上 Dynamic 的一切字符串键下标都编不过，不止中文键**：#8 只
  见到 eval 对非标识符键报 "String should be Int"，本轮 cpp typer（lessons
  #18 的 include 扫）对 `param1["code"]`、`mainData.host["uId"]`、
  `this._products[param1]`（**变量**键也一样）全部红——Haxe 把 Dynamic 的
  `[]` 当数组访问。防：`x["k"]` 一律 Reflect.field/setField，变量键
  Std.string() 后同样走 Reflect；收工前对全改动跑一遍 include 扫，别等
  android CI。
- **批量 sed/python 重写后必须重读被改文件**：把 `x["k"]` 批量改 Reflect 时，
  对象字面量的收尾 `});` 被改成 `};`、`var _loc6_` 声明两遍——typer 一下
  现形，但更早靠肉眼重读也行。防：批量重写只做机械等价替换，改完先
  `haxe --macro include` 扫或至少重读 diff 里每个表达式级改动。
- **FFDec 的构造器叫 `public function ClassName()`，是合法方法不是 new**：
  Haxe 里同名方法照编过，错误在**别处**才冒头（"Cannot call super
  constructor outside class constructor"、`new X()` 不存在）。防：翻译新
  文件时第一个动作就是把 ctor 改名 `new()`，全文件 grep
  `function 类名(` 收尾。
- **子类重声明继承字段直接红，改 override 访问器**：openfl 的
  width/height、基类已声明的 `_data`——Haxe 不允许 Redefinition。防：子类
  只 override `get_/set_` 访问器或直接用继承字段；stub 基类先想好哪些字段
  子类要碰。
- **接口的属性访问器实现必须 public，基类升可见性会传染给全部 override**：
  `implements ITip`（接口里 `function get_tX():Int` 公开签名）配
  `private function get_tX` 报 "Field … should be public as requested by …"；
  把基类访问器改 public 后，MouseTip/HouseTip/HistoryTip/HistoryItem 的
  `override private` 全部要跟改 `override public`（override 不许降可见性）。
  防：凡 implements 的类，访问器直接写 public。
- **单例 ctor 的 super() 必须全路径先调**：AS3 惯用
  `if(instance==null){super();return;} throw new Error(...)` 的 throw 路径
  不调 super，Haxe/cpp 编不过。MaterialLib 原文就是 super 前置可直接照抄；
  ViewControl/MData 原文守卫内 super，重排成 `super(); if(instance==null)
  return; throw` 加 PORT-NOTE（EventDispatcher ctor 无副作用，等价）。
- **Haxe 包段首字母不能大写**：原版包 `mc.view.main.WindowControl` 照搬
  编不过（"Unexpected WindowControl"）——目录/包改 `windowControl`，类名
  不变，头注 PORT-NOTE(命名) + deviations 候选。
- **注释文本里的 `*/` 会提前关掉 doc 注释**：写 "CHILD_*/dataList" 这种
  含星-斜杠的说明，后面的内容被当代码。防：注释里用全角／或改写措辞。
  #38 在 "EVENT_*/NOTIFY_*" 再犯且 **test.hxml 全绿**——dceAnchor 锚住的
  反射类 eval 不编译，单测过 ≠ 注释合法，只有 openfl build html5 逮得住。
- **Master2 引用的类可能根本不在 Master2 反编译里——mcloader 同域共享**：
  `mc.control.Version`、`common.{INI,LocalData,MaterialLib}`、
  `com.qzone.corelib.js.JSProxy` 只在 `mcloader_v_53/scripts/`（预加载器
  与主 swf 共享应用域）。防：Master2 缺类先 `rg` 整个 `legacy/decompiled/`
  五棵树；注意既有 `src/common/CommonData.hx` 就是 mcloader 的那份，
  直接复用别重译。
- **AS3 把 Number 隐式截断进 int 的点要显式 Std.int**：
  `var _loc3_:int = getStringWidth(...)`（返回 Number）在 AS3 截断，
  Haxe Float→Int 编译红。防：赋值处 Std.int()，别改声明类型（原版就是
  int 收 Number）。同族：AS3 `int.toString()` 在 Haxe Int 上没有该字段
  （js 偶然可用、cpp typer 红）→ Std.string。

## 2026-11 · #19（implement attempt 1 驳回复工：崩溃语义/int 回绕/undefined 强制）

- **RegExp.exec 无匹配是崩溃路径，垫 match() 守卫=改行为**：原文
  `_loc17_.exec(_loc3_)[1]` 无匹配时 exec 得 null、null[1] 抛 TypeError
  #1010，从 genMsg 一路中断整页 dataList 渲染（两族 ProfileLog 同病）；
  attempt 1 垫了 `match() ? matched(1) : null` 守卫，渲染出
  `event:qq,null` 死链还不留痕。照译：match 失败抛
  `openfl.errors.TypeError("Error #1010: …")` + PORT-NOTE（构造器只收
  message，见下条）。防：译
  `exec(...)[n]` 前先问无匹配分支原文是什么行为，崩溃也是行为。
- **`int` 局部存 |Δms| 的 ToInt32 回绕是视觉语义，裸 Std.int 会把原版 bug
  「修好」**：compareDate `var _loc3_:int = Math.abs(Δms)` 在 AS3 按 2^32
  回绕——约 49.7-52.6 天的流水回绕成 0/1/2 天、被错标成今天/昨天/前天；
  Haxe Int 在 js/eval 是双精度不回绕，`Std.int` 或 Float 声明都让老流水
  显示真实日期。照抄走 `As3.int32`（两族六处 int 形；Master2 ProfileMsg
  是 Number 形不回绕，别一刀切）。防：`var _locN_:int = <Number 表达式>`
  一律过 int32，先看值的量级会不会越 2^31（毫秒差最会越）。
- **`as String` 得 null，垫 "" 是吞崩溃**：main3 ProfileLog 的
  `_loc3_ = param1["cn"] as String` 非 String 落 null——后续 `.indexOf`
  在 null 上抛、拼串印 "null"；attempt 1 用 isOfType 门 + "" 兜底静默改宽。
  照译：isOfType 门 + null（lessons #7 的 as 语义条在这又适用一次）。
- **AS3 键缺位是 undefined、显式 null 是 null，TextField 印的是
  "undefined"/"null" 两回事**：HistoryTip 的 null 数据路径（param1=""
  后 `""["cName"]`）原文把 "undefined" 印进 TextField；Haxe
  Reflect.field 都落 null，openfl set_text(null) 抛 #2007。复刻走
  `As3.stringField`（hasField 区分两形态）。防：`text = obj["k"]` 通道
  一律 stringField，别裸 Reflect.field。
- **stub 写出来的常量/访问器逐字镜像，不发明值也不发明 setter**：
  ConfirmWindow stub 把原文 `height=320`/`getClass("AlertWindowTitle")`/
  `"ConfirmWindow"` 写成 `ConfirmWindowTitle`/缺 height/`"confirm"`；
  MainData stub 给四个原文只读 getter（me/currentUserUin/currentUserId/
  getHostId，MainData.as:1140/738/825/1268）长了 (get, set)。stub 只免
  **方法体**，写了常量就照抄原文常量，getter-only 就 `(get, never)`
  （参照 MData.hx）。防：stub 的每一行非空体都要能指到原文行号。
- **同值局部照抄两份，别「优化」合并**：原文 `_loc4_/_loc5_` 两个 opuin
  局部各司其职（好友表键 vs 链接 href），attempt 1 给 _loc5_ 垫 ""——
  href 变 `event:,名字` 丢 QQ 号、parseInt("")=0 少 "(QQ:…)" 段。防：FFDec
  的 _locN_ 是位置命名，同值不同局部必有其用途差异，逐行对号。
- **`var x:uint = parseInt(...)` 按 Number 持有再比 `> 0`**：cpp 的 Int 会
  把 ≥2^31 的 QQ 号回绕成负（uint 是 ToUint32 保持正值显示），NaN>0 恒假
  同 uint(NaN)=0——`Float` 持有 + `> 0` 判 + 字符串拼接在各目标最接近。
- **openfl 错误类构造器未必带 flash 的 id 形参**：`openfl.errors.TypeError`
  只有 `new(message:String="")`，flash.errors.TypeError 的第二形参 id 在
  openfl 没落点——两参形态 html5 全量编译当场红（"Too many arguments"，
  eval/html5 容忍的语义坑不同，这是硬编译错）。id 并进消息文本即可
  （"#1010" 本就在串里，errorID 无消费方）。防：`new openfl.errors.*` 前先
  看本机 `openfl/<版本>/src/openfl/errors/` 的构造器签名，别按 flash
  文档默写。

## 2026-11 · #20（friends 模块）

- **CWS swf 的二进制 grep 查不到符号，符号清单只认 dump_swf.php**：部署包
  swf 全是 zlib 压缩的 CWS——`grep -a 符号名 *.swf` 连导出类名的**已存在**
  符号都打不中（本仓 farmui 全库实测，Sort0 这种确定存在的也 miss）。#20
  前段曾据「二进制搜不到」误判 Sort1/2/3 不在部署包、险些漏掉三枚等级底图
  垫片；`php tools/dump_swf.php`（先解压再吐 SymbolClass/tag 表）重核才
  纠正。防：涉「某符号在不在 swf 里」一律走 dump_swf.php，二进制 grep 的
  结果只能当「没找到」，不能当「不存在」。
- **SymbolClass 绑 BitmapData 的链接位图有既定垫片形态**：AS3 对链接位图
  `new Sort0(24,24)` 的宽高参数被 Flash 无视、实例即图像自身像素——Haxe 侧
  垫片 `extends BitmapData` + `super(w,h,true,0)`（底必须 0 全透明，落
  AS3 BitmapData 默认 0xFFFFFFFF 白就是视觉差）+ `SymbolClass.bindBitmap`
  从 `Assets.getBitmapData("库:名")` copyPixels；解析链（openfl
  Assets.getBitmapData → AnimateLibrary bitmapClassNames，导出器对
  DefineBits 类符号记 data2.className）在 SymbolClass.hx bindBitmap 头注
  里钉死。preload 库（farmui_full_v_40）构造即得像素；非 preload 库走
  bind 的按需 loadLibrary 窗口，与 MovieClip 垫片同源。防：再译「反射 new
  位图类」先照此形态，别在调用方改尺寸/改白底。
- **Haxe 的期望类型会压进三元表达式，`Int > (c ? 0 : floatOf())` 把两支
  都逼成 Int**：比较左是 Int 时右操作数按 Int 期望传播——三元里 `0` 过了、
  floatOf 支直接红「Float should be Int」（FriendItemRender:338，写成
  `0.0` 也救不了：两支一起被压）。修法：三元先落进显式 `Float` 局部再比
  （`var f:Float = c ? 0 : As3.floatOf(x); if (i > f)`）。防：`Int/Float 与
  「条件给值」直接比`的写法一律先落局部；编译红指进三元时先想期望类型
  传播，不是类型真错。
- **NEEDS-TESTS 必须是最终回复的最后一行，路由只认这一行**：#20 attempt 1
  把三处测试矛盾的完整分析写进了总结正文，但没有以 `NEEDS-TESTS: …` 单行
  收尾——orchestrator 判「verification failed (test)」按普通失败原样重跑了
  implement（attempt 2 重复得出同结论，白耗一轮）。正文分析再充分也不触发
  回 write-tests 的路由。防：判明测试错，最后一行单独输出
  `NEEDS-TESTS: <哪个测试错在哪里，legacy 的出处>`，其后不再有任何文字。
- **implement 与 approved 测试期望冲突的裁决链**：先 diff 两份反编译
  （`xfl/` vs `scripts/`，同源 FFDec 渲染一致可排除单份渲染错），再 retarget
  `tools/DumpAbcMethod.hx`（改 TARGET_METHODS）读部署 swf 的 ABC——分支
  跳转、break、就地 sort 这类控制流/引用事实字节码一锤定音，比反编译文本
  互证强。#20 的 :379/:845/:1149 三处走完这条链才 NEEDS-TESTS；同测试文件
  **自相矛盾**（:171 断言 m_sortField="exp"、:377 断言回绕页=1，而 :379/
  :1149 的期望与之冲突）是测试笔误的强信号。防：别为让错测试变绿改实现
  ——那是「针对测试写特判」，还会红掉同文件里对照 legacy 的其他断言。
- **`var n:int = Number表达式` 的截断会透过 Boolean 门显形，int 声明别
  「简化」成 Float**：openByFlashVar（FriendsModel.as:1445-1466）的
  `_loc2_ = parseInt(s)/10%10` 后接 `!Boolean(_loc2_)`——implement
  attempt 3 把 `_loc2_` 译成 Float，useflag="11111101" 的十位在 Number
  下是 0.1（真值、放行），原版 convert_i 截断成 0（禁用）；review 用
  `tools/DumpAbcMethod.hx` 读部署 swf 的 ABC（OToInt）核实。属上文
  「int 收 Number 要显式截断」一族，但这次的坑更隐蔽：截断语义只藏在
  int 声明里，反编译文本的比较链看着无害，固定部署参数
  （useflag="11111111"）又把分支掩盖成不可达。防：int 声明照抄 +
  `As3.intOf` 包赋值；被部署常量掩盖的分支按声明/字节码核，别按
  「跑起来对」放行。
- **`!= false` 与 `>= 0` 的宽松比较要按 ECMA 分运算复刻，floatOf 不是
  万能答案**：宽松等价（`_loc1_ != false`，FriendsModel.forbidden
  :1471）先 ToNumber——`""`/纯空白按 Number("")==0 与 false 判等（即
  不禁止），非数字文案 NaN ≠ 0（禁止）；而 Haxe 的 `As3.floatOf` 是
  parseFloat 语义（""/空白→NaN），须补 `StringTools.trim(Std.string(x))
  != ""`（FriendsView.onCollapseView :524 的既有形态）。关系比较
  （`data["leftQuota"] >= 0`，FriendsController.onUpdataBack）对显式
  JSON null 是 ToNumber(null)=0（成立）、键缺位是 undefined→NaN（恒
  假），宽松等价里 null==0 规范又恰为 false——同一 if 内外两层的 null
  语义相反，不能一个 floatOf 包打；Haxe 里缺位与显式 null 都落 null，
  用 `As3.hasProp` 区分后只修关系层。防：写完 PORT-NOTE 回读代码核对
  （attempt 3 的 note 语义写对、代码反着做，note 成了误导源）；同形态
  先 rg 同模块已有译法再动笔。

## 2026-11 · #21（tasks 模块：新手任务/欢迎引导）

- **`super.方法` 取不了闭包（Cannot create closure on super method）**：
  AS3 里 `addEventListener(CLICK, super.confirmButtonClick)` 合法——闭包
  绑定的是父类实现；Haxe 直接编译红。本类**没有覆写**该方法时 `this.`
  与 `super.` 是同一实现，`this.confirmButtonClick` 等价替换 + PORT-NOTE
  即可（WelcomeTaskWindow.init）。已覆写过的场景没有等价写法：抽一个
  `private function onXxx()` 成员转发再挂。防：rg `super\.` 后跟非 `(` 的
  形态（作为值传递）都要处理，别只盯调用。
- **AS3 private 字段同名异型遮蔽 = 两个独立槽，改名拆槽而不是 override**：
  WelcomeTaskWindow 声明 `_mode:int`，基类 BaseWindow 已有
  `_mode:Boolean`——AS3 private 不进子类作用域，两个 `_mode` 互不相干
  （本类从未碰基类 mode 属性的存储位）；Haxe 同名异型重定义直接红，而
  「改 override 访问器」（#18 的 Redefinition 条）在这不适用：两者语义
  无关、没有可统一的属性。修法：子类槽改名（`m_mode`）+
  `PORT-NOTE(shadow)`，读写点与原类一一对应。防：给 stub 基类补字段前
  先 rg 全部子类的同名字段；翻译时撞红先分清「同一状态量的两份声明」
  （override/accessor 路）还是「碰巧同名的两个槽」（改名路）。
- **utest 的 setup() 按**测试函数**跑，不按循环轮次跑**：一个测试函数
  内多轮 `for (i in …)` 共享同一份 setup 产物和**单例状态**——
  WelcomeModelTest 在轮内 `visitFriendFarm()` 改写
  `Session.getInstance().currentUser` 指望「下一轮 setup 复原」，实际轮
  间泄漏，后 3 轮的断言全在错误的 Session 极性下跑（#21 两例
  NEEDS-TESTS 之一）。防：测试里动单例（Session/Settings）的，要么轮内
  显式复原，要么拆成独立测试函数；write-tests 阶段对「好友/自己农场」
  这类极性翻转的用例，逐轮心算一遍 Session 状态再定期望值。
- **LocalSwfLoader 补了显示挂载（content 进显示列表）**：原版 Flash 的
  `loader.content` 恒为 loader 的唯一子件、Loader 本身被 addChild 时引导
  内容跟着可见；shim 早期只直设 `content` 字段（RSMManager 等只读字段的
  调用方够用），#21 的 help.swf 是首个把 **loader 本身挂进显示列表**的
  调用方，不 attach 内容就整屏空白。修法：onComplete 里把挂载+字段补齐
  +COMPLETE 派发整体交给 openfl 原生完成路径 `Loader_onComplete`
  （经 `@:access` 调私有成员，见下条）；直接照抄原生路径的
  `super.addChildAt(content, 0)` 是**错的**——super 只上溯一层。
  防：新的「可见 Loader」调用方（引导/全屏装饰类）直接用 LocalSwfLoader
  即可；再改这个 shim 时记得显示挂载是承重行为（assets.md 已补注）。
- **super 只上溯一层，Loader 子类照抄原生路径的 super 调用会命中
  父类自己的覆写**：openfl 原生 `Loader_onComplete`（Loader.hx content
  装载段）内部 `super.addChildAt(content, 0)` 之所以合法，是它从 **Loader
  自己**出发、super 落到 DisplayObjectContainer；从子类 LocalSwfLoader
  调 `super.addChildAt` 落到的是 **Loader 自己的 #2069 覆写**（Flash
  同款禁令：Loader 不许 addChild）——#21 attempt 1 就这么写的，本地
  html5 全量编译绿、单测绿（不跑显示链），CI web-smoke 的
  `pageerror: openfl_errors_Error` 一条红：启动链第一个走 LocalSwfLoader
  的库装载就把 ready 标记卡死。Haxe 没有 super.super，也没有任何公开口
  绕过覆写；等价口是 `@:access(openfl.display.Loader)` 调私有
  `Loader_onComplete`——它的字段补齐（content/contentLoaderInfo.content/
  宽高）/挂载/COMPLETE 派发顺序即原生语义，各目标通用（Loader.content 等
  都是 `(default, null)` 物理字段，Reflect 直写本来也通，但原生路径连
  手补的顺序风险一并免了）。
  版本耦合：Loader_onComplete 是 openfl 9.5.2 的私有函数名，升版改名会
  编译红在 LocalSwfLoader.hx（shim 定位就是版本胶水）。
  防：**给 openfl 类写子类时想复用其内部行为，先看该行为的方法体在哪个
  类层**——覆写墙（Stage 的 IllegalOperationError、Loader 的 #2069 这类
  Flash 语义禁令）只拦子类入口，openfl 自己的内部调用不受拦；子类复用
  走 @:access 进私有函数，别照抄 super 形态。
- **CI pageerror 对 Haxe 抛出的 openfl Error 只剩类名，消息和栈都不可见
  ——先 nodeboot 复现拿全栈**：`openfl.errors.Error extends
  haxe.Exception`，浏览器里不是原生 JS Error——smoke.mjs 的
  `e.stack ? e.stack : String(e)` 落到 String(e) 只打出
  `openfl_errors_Error`（没消息、没栈、没帧）；同一错误在 nodeboot 的
  uncaughtException 里 `e.stack` 是真的，打出 `Error #2069: …` + 全帧。
  #21 attempt 2 的 CI 日志就只有一行类名，凭它只能知道「openfl Error 族」，
  定位靠 nodeboot 同路径复现（30 秒内拿到消息+帧）。防：CI 红在
  `pageerror: openfl_errors_XXX` 时按类名圈范围（rg openfl 源+src/ 的
  `new XXX`），然后 nodeboot 跑启动链看完整栈，别按类名盲猜改代码。
- **eval 的 `openfl.Lib.getTimer()` 是「纪元毫秒 Int32 回绕值」，随墙钟
  漂移变号——跨时钟播种的测试是 49.7 天定时炸弹**：lime 在 eval/sys 上
  是 `Std.int(Sys.time()*1000)`（Sys.time=纪元秒，探针实测），回绕值在
  2026-11-21 ~21:25 UTC 越过 2^32 边界由负转正（As3.hx PORT-NOTE 记的
  「为负」就是负半周）。`HttpOperationExTest` 用它播种 `m_timerValue`、
  实现读 `shim.As3.getTimer()`（毫秒自首调，恒小正值），两钟零点无关：
  负半周播种恒满足超时比较（#7 批准时全绿），正半周恒不满足（#21 收工
  时同树连红，前后两轮绿的分界恰是越界时刻）。同钟播种的 probe 证明
  实现照发超时 FAULT——移植无错，测试混了两个钟域，和 legacy
  （HttpOperationEx.as:71/:108 单一 flash.utils.getTimer 种读同钟）对
  不上。防：eval 测试里一切时间戳只用 `shim.As3.getTimer` 一个域种/读；
  `haxe test.hxml` 无预兆由绿转红且只红计时类用例时，先探针两钟值再查
  代码（修法在测试 import 行，write-tests 阶段的事）。

## 2026-11 · #29（write-tests：模块桩清尾）

- **throw stub 不能落在 web-smoke 启动路径上——失败杠杆选 smoke 不经过
  的面**：FarmApplication.startup 在 web-smoke 里 500ms 派发
  MSG_LOAD_WATER → `ModuleWater.onModuleLoadSuccess` 原地执行，哪怕类
  还是 stub；write-tests 若顺手给 onModuleLoadSuccess 写 throw stub，
  write-tests 与 implement 两个 commit 之间 CI web-smoke 必挂
  pageerror。防：给「模块壳/启动链邻接」类扩被测面前先过一遍 smoke
  启动序列（architecture/startup.md 的 loadLater/直接 load 清单），
  smoke 会路过的方法保持基类 no-op 继承（Module.onModuleLoadSuccess
  本来就是空实现），用 `_reportID` 未置、空 load 覆写/unload 不调
  super 这些 smoke 不读的基类语义反转做 stub 阶段的失败点；要钉
  onModuleLoadSuccess 的分支就让测试直调私有方法（utest 里失败可控，
  smoke 里没人调它）。同轮 addFood/onZoom/PoolFish 全在交互或回包路径
  上（smoke 点不到）才敢用 throw。
- **openfl 不执行外部 swf 的 AS3 → 模块控制器的「反射失败分支」是可钉
  的移植终态**：四个模块壳的 onModuleLoadSuccess 经
  `Utils.getClass("module.shop.ShopController"…)` 从功能 swf 的
  ApplicationDomain 找控制器类；openfl 把 swf 当纯资产、AS3 字节码不
  执行，eval/html5 上 `hasDefinition` 恒 false → getClass 回 null
  （probe 验证四个类名全 null）→ 照译的解析失败分支 `_shopCtrl` 等保持
  null。这个 null 不是「还没实现」的过渡态，而是移植后的真实行为——
  测试断言 isNull 恰好把后续「功能 swf 翻译」批次的接入点钉死：那批把
  控制器类翻进主域并注册后，这组断言转红就是「接入完成、该改期望」的
  信号，不会无声漂过。防：模块壳类照译 onModuleLoadSuccess 时别给
  getClass null 加兜底/重试——失败分支照抄，配 isNull 钉板。

## 2026-11 · #29（implement：狗狗交互片 + 鱼实体 + 四模块壳）

- **Int 对 UInt 常量的比较是无符号域，负值恒翻**：AS3 `int >= uint` 两侧先
  升 Number（-1 >= 3 为假）；Haxe 的 UInt abstract 给 `>=`/`<` 等全部
  @:op 了**无符号**实现（std/UInt.hx #else 分支：异号即比符号位，-1 当
  0xFFFFFFFF），`level >= Consts.FISH_MAX_LEVEL` 在 level=-1（无配置/
  时钟偏斜）时 eval 直接恒真——PoolFishTest 两条 canHarvest 断言连红。
  修法：比较点把 uint 常量显式回 Int（`(Consts.FISH_MAX_LEVEL:Int)`，
  probe 验证恢复有符号），等值比较两个域对涉及的值同果、可不处理。
  防：uint 常量（原版 `:uint` 的那些）进比较表达式时查一眼操作数会不会
  是负值 Int；原版 `int` 的常量照 Int 声明就没有这个坑（ORGANIC_FERTILIZER_
  ID 先例）。
- **cpp 全量 include 扫描的 exclude 表要写全限定模块名**：#18 记过
  「小写模块名（mx_internal.hx）必须进 exclude 表」，4.3.6 的
  `include(pack, rec, ignore, classPaths)` 里 ignore 匹配**模块全名**——
  传 `['mx_internal']` 照样红（"Module mx.core.mx_internal does not
  have a valid name" 且只此一行、直接退），传 `['mx.core.mx_internal']`
  才放过。另：html5 debug.hxml 里的 `-D no-compilation` 也是 html5 专属
  项，一并去掉才落到「只剩 `Error: Library hxcpp is not installed`」的
  判据形态（留着则 0 错 0 输出退出 0，同样过 typer 但和文档判据对不上）。

## 2026-11 · #35（shop_v_7 功能 swf：商店整片）

- **Dynamic 回包字段上的 `== n`/`> 0` 是松等/关系比较，As3.floatOf 一族
  而不是裸 ==**：`__buyType` 在原版 ShopModel 里就是 "0" 字串与 Int 混写
  （同字段两种形态，#8 的 isRed 一族同病）；AS3 `"0" == 0` 为真，Haxe 裸
  `==` 在 cpp/eval 因类型先行判不等、js 偶然同——跨目标漂移。修法：
  `As3.floatOf(x) == n`（toNumber 强转后比），`> 0` 同理。防：Dynamic 与
  数字字面量的比较一律 floatOf 起手，grep 不到 `== "字面量"` 不代表松等
  清干净了——数字侧的字面量 grep 不出来。
- **Int 字段判 `== true`/`!= true` 的真值语义是 `== 1`/`!= 1`**：AS3
  `x == true`（x 为 int）先升 Number：-1≠1 为假、1==1 为真；`As3.truthy`
  对 -1 返真——直接套会把 `== true` 的门开反。防：见 `== true`/`!= true`
  且操作数是 Int 字段（_isFood/_isMill 默认 -1）就按 1 比。
- **`super.方法` 当回调值传（Haxe 编不过）的两种处理**：本类没有覆写时
  `this.` 等价替换（#21 先例）；已覆写时抽具名私有包装方法（BuyDiyWindow
  的 onSuperCloseClick、BuyItemWindow 的 onCancelClick）+ PORT-NOTE。
- **`setTimeout(f, ms, rest…)` 的 rest 参 + 处理器读 `arguments[0]`**：
  As3.setTimeout 无 rest——闭包在调用点捕获实参、转发进具名参量方法
  （ShopView.onSendToURLTimeout）；`arguments.callee` 自摘除监听同理用
  具名局部闭包自引用（ShopController.showBuySeedEx）。
- **stub 基类的「被 in-scope 子类真用的成员」要补到能跑**：BuyDiyWindow
  setData 的 `super.init()` 直落 AddButtonWindow——原 stub 没有这个覆写
  时 addWindowChild 缓存的子件永不上树、窗体空白（编译绿、行为黑）。
  补译按原版逐句（init/toCenterPositon），** addButton（winButton）本体
  留给 qui 窗口片**：恒 null 的后果（BuyDiyWindow._btnConfirm 休眠 NPE）
  列进后续模块依赖，别为消 NPE 顺手实现半截按钮。
- **split 出的数组越界下标必须 As3.arrAt**：`cropTime(id)` 在本仓是 stub
  返回 ""，BuyAdSeedWindow/BuySeedWindow 的 buildContent 对 `_loc4_[4]`、
  `_loc4_[4]-_loc4_[2]` 裸读在 cpp 上是越界崩；AS3 undefined→NaN→0 的
  语义用 `As3.arrAt`（越界 null）+ `As3.intSub`（null→0）复刻。防：凡
  依赖 GetCropID.cropTime 的 split 段，先看它是不是 stub。
- **模块控制器的 DCE 锚（零引用 + eval 测试前提）**：ShopController 只被
  ModuleShop 的反射字符串引用——按 LandTile 先例锚进 SymbolClass.dceAnchor
  （#35 段）+ 类上 @:keep；锚后 html5 的 hasDefinition 即真、装配链按
  spec 拉起链走通，eval 侧因锚整体 #if !eval 保持 getClass null 前提
  （ModuleShopTest:41 钉板，接入完成后该断言是「该改期望」的信号——
  本批只在 html5 接入，eval 前提不翻）。防：模块控制器类译完必须查
  反射入口有没有真实编译期引用，没有就进锚表。
- **「分支不可达」的断言要拿服务端回包逐字段核过**：#35 implement
  round 1 曾断言 cgi_fish_unlock.php 回包只含 code/money/n/fid、水晶
  分支不可达而留空——实际 :35 成功回包**恒含** crystal_id/crystal_num，
  hasOwnProperty 守卫每次解锁成功都真（review 驳回）。防：判定「不可达」
  前必须打开对应 PHP 看回包字符串，不能凭客户端守卫反推；「E4X 无对应物」
  也不是留空理由——仓库先例全是等价 Xml 遍历。
- **原版的 null 解引用/抛错路径也是行为，不许顺手加守卫**：BeastAPI.
  iniData 全 main3 无赋值点恒 null，原版 ShopController/UnlockFishWindow
  的水晶查询在 null 上抛 TypeError（悬停无提示、解锁无飘字/引导）——
  照译成「同点抛错」，加 `xml != null` 守卫或留空分支都是行为偏离，且
  属未登记 deviations 的私改。防：见到原版会在运行时抛错的点，先查该
  数据在本部署是否真为 null（grep 赋值点），是就照抛。

## 2026-11 · #36（warehouse_v_23 功能 swf：仓库/背包整片）

- **连锁赋值 `a.p = a.q = v` 在本仓工具链上可用，#8 的「拆两行」不是
  普适硬规则**：haxe 4.3.6 + openfl 9.5.2 下，普通字段与 openfl get/set
  属性（set_ 返回值类型）的链式赋值都编过、语义同 AS3（`--interp` 探针
  5,5 + #36 全量 html5 编译绿，MaterialProxyBig.scaleX/scaleY、Loader
  width/height、TextField multiline/wordWrap 等十余处）。#8 记的
  BackgroundController.switchMode 拆行可能另有成因（当时未隔离变量）。
  拆开永不出错、照抄链式也编得过——两边都不是错译，别为合哪条规则
  去改写另一形态。
- **scan_dyn_writes 的污染是文件级的：写点分诊先看接收者的声明行**：
  同文件**别处**的 `var _locN_:Dynamic`（或 producer 赋值）会把该名字
  整文件染黑——`createSendFlower` 里 `var _loc2_:TextField = new
  TextField()` 之后的 `.selectable = false` 也被报。#36 全片 42 处命中
  逐点核对全属此类（接收者实为 TextField/Button/实体类真类型）。防：
  命中行往上找 `var 同名:` 的**本函数**声明；声明是真类型就是误报，
  是 Dynamic/无声明才走 CLAUDE.md 三分流。
- **窗口类覆写 init 还是 addedToLayer 跟原文走，且原文不调 super 就
  不调**：warehouse 片的 SellFish/SellToolWindow 覆写 `init()`、
  SellPlant/SendFlower/FlowerCard 覆写 `addedToLayer()`（同片两种形态
  并存），五者原文都不调 super——BaseWindow 的基类初始化段（底板/
  closeButton）本来就不为这些窗跑。防：翻窗口先看原文覆写的是哪个
  钩子、有没有 super 调用，「补全初始化」是行为偏离（#18 super.init
  条的反向面：super 调用照抄，没有的也照抄）。
- **`super.data` 属性取值在 Haxe 编得过（编译探针证实），只有普通
  变量形态被禁**：基类 `(get,set)` 属性经 `super.data` 读走基类 getter
  （虚派发无歧义）；报错的是 `super.普通字段`。AS3 源里成片的
  `super.data["k"]` 照写 `Reflect.field(super.data, "k")` 即可，不必
  拆 this 局部。
- **Consts 常量按需补进时要带原文件行号**：FAIRY_MONEY=92003 在
  main3 的 Consts.as:586 有、本仓 Consts.hx 此前没译到（#35 用的是
  FAIRY_LADY/FAIRY_GOD）——补行时注释钉 `Consts.as:586`，防后人当
  发明值审掉。

## 2026-11 · #37（pool_v_13 功能 swf：鱼塘整片）

- **`for (x in Array<Dynamic>)` 的循环变量是全新的 Dynamic 绑定，外层
  `var x:T` 被遮蔽**：AS3 for-each 的 `_loc2_:PoolFish` 译成 Haxe 后，
  元素上的**属性 getter**（poolSize/animationUrl/fish 这类 `(get,…)`）
  经动态接收者取值——eval 返 null（`0 + null` 当场崩）、js 落
  undefined 再进算术变 NaN（**静默错值，比崩险**）；plain 字段和方法
  动态取没这事。防：`var typed:Array<T> = cast arr; for (x in typed)`
  （ShopModel「typed 收窄」先例），或循环内 `cast(x, T)`；翻 for-each
  时看循环体碰的是不是 getter。
- **写-tests 的「getClass 恒 null」前提会被后续 implement 阶段翻掉，
  且翻点可能在别的类**：ModuleWaterTest 断言 `_waterCtrl` 反射装配后仍
  null（#29 存根期前提）；#37 一旦把 FishMover 译出（其 `_waterPool:
  WaterPool` 签名是原文），FishMoverTest→FishMover→WaterPool→
  WaterController 的引用链就把控制器带进 eval 类型表，反射变真、构造
  链在无 Session 的测试环境 NPE。shop/warehouse 同款测试当时绿只是
  它们的测试集不引用够得着控制器的类。防：写模块壳反射测试时别把
  「恒 null」当永久断言；implement 阶段撞上就按测试前提过时报
  NEEDS-TESTS，别为救断言去改 1:1 签名。
- **openfl `Dictionary` 构造必须显式类型参**：@:multiType 抽象的
  `new Dictionary()` infer 不出底层 map——赋值目标的 `Dictionary<A,B>`
  也救不了（「Type parameters of multi type abstracts must be known」）。
  键值实型写全；键是函数/对象类型才能落 ObjectMap（UIComponent:24 的
  Dynamic 键陷阱是同一件事的反面）。
- **CommonData.applicationDomain 原来从没人赋过值**：原版在**外层文档
  类**（FarmWorld.as:81/FarmLite.as:424）赋 currentDomain，移植以 Main
  为根后这行缺位——此前无解引用点所以没炸。#37 的 WaterPool 是第一个
  读它建池的。防：翻译里出现 `CommonData.applicationDomain` 时先确认
  Main.init 的 boot 胶水（PORT-NOTE(boot)）在。
- **AS3 VM 的字段零值默认（int 0/Number NaN/Boolean false）在 Haxe 里
  要显式落**：eval 未赋值字段是 null（`++counter` 直接 "Invalid
  operation: null + 1"）、js 是 undefined。HealthMode:11 先例；#37 的
  ObjectPool 计数器三件、FishMover 七个 int 全靠这个起绿。防：类字段
  表逐个对原文，数值/布尔缺初始化就补 `= 0`/`= Math.NaN`/`= false`。
- **ObjectPool.purge 的 `if(!_loc2_.data)` 收集的是「借出中」的槽位，方向
  极易读反**：borrow(:179) 取走对象时把节点 data 置 null，所以 falsy（=
  null）恰是借出槽——purge 保留它们、按数量重定 `_usageCount`，再补足
  initSize。#37 implement 曾译成收集 data 非空节点（直觉上是「留有货的」），
  write-tests 阶段才对出：全借出池 purge 时反向判据让收集表为空、
  `_loc3_[0]` 取 null、`_tail.next` 空引用。防：环形池这类「槽位置 null
  表示在用」的约定先追 borrow/restore 的写点再定判据方向；判据配非对称
  用例（借出 1/N）测，别只测全空闲。
- **功能 swf 的「运行期装载符号族」要整族入库+建 shim，光译类不接资产链
  等于永久砍功能**：pool_v_13 #37 attempt 1 把 14 类全译对，但鱼动画
  fish_01..17.swf 族没进 libraries.xml/legacy-assets.txt、FS_*/FJ_* 没建
  同名 shim——openfl 的 ApplicationDomain.hasDefinition/getDefinition 就是
  Type.resolveClass（只看编译期类表，不看已载库符号），checkResource 恒
  false、鱼永不生成、捞/喂/偷 hitTest 全打不中；handbook 里写「= 原版
  swf 未加载时的状态」是自我开脱——原版那是加载窗口的暂态，移植版是
  永久态，review 驳回即此。防：spec/modules/<模块>.json 每个类的
  assets 段（pattern/via/evidence）逐条落到「库声明 + 符号 shim +
  dceAnchor」三件套；swf 的导出符号名以 tools/dump_swf.php 实测为准，
  别按命名约定脑补（fish_10 的跳跃符号就导出成了 FJ_01_2_2）。
- **往工程加一个被 requestClass 查询的库时，该库被查的名字要一次建全
  shim**：RSLManager.requestClass 的类未命中路径是「载完库 → COMPLETE
  回调重查 → 仍 null → 再载」——库不存在时 LocalSwfLoader onError 走
  IOErrorEvent 结束，库存在而符号 shim 缺席则无限重载。#37 接
  Fertilizer_v_7 时把 MaterialProxy 会查的 FishFood_1-4、CursorTool 会查
  的 Cursor_FishFood_1-4、playFeedEffect 会查的 FishFoodEffect 一并建齐
  才算接完（库内其余符号归 tools/dogs 模块，那两个 issue 接手时同理）。

## 2026-11 · #39（farm-basic：TweenLite 本体）

- **openfl 9 的 ENTER_FRAME 对脱显示列表的 DisplayObject 照发（广播事件
  注册表）**：GreenSock 的心跳 `_shape = new Shape()`（不 addChild）纯靠
  AVM2 对一切 DisplayObject 广播 ENTER_FRAME——openfl 里照译 addEventListener
  居然等价：`DisplayObject.addEventListener` 对 ENTER_FRAME 等六种事件注册进
  `DisplayObject.__broadcastEvents`，`Stage.__broadcastEvent` 对 `stage == null`
  的派发器也派发（openfl 9.5.2 源码核实，eval 实测监听可挂）。防：翻译
  「无 stage 对象上的 enterFrame 驱动」时别急着搬 shim 定时器，先读
  DisplayObject/Stage 的广播路径；反向也成立——别因为「不在显示列表」就
  以为监听没用而删。
- **eval 未赋值 Bool 不止毁断言，还毁 `param1 == field` 型守卫**：#37 的
  零值默认教训（读 null）之外，TweenCore/TweenLite 的
  `if (param1 == this.gc)` 在 eval 上是 `false == null` 恒假——setEnabled
  的禁用路径整段被跳过、gc 永不置位，js/cpp（静态零值 false）却正常。
  防：跨类 Bool 守卫字段无赋值点时，在子类可改的入口先归一（读经
  Dynamic 判 null 再置 false）；更根本的修法是给字段显式 `= false`。
- **scan_dyn_writes 对「同文件多作用域同名 `_locN_`」跨作用域误报**：
  easeProxy 的 `_loc6_:Dynamic` 会把 init() 里 `_loc6_:PropTween` 的
  `.change =` 写也标进清单（扫描是文件级集合、无作用域）；killVars 的
  `_loc4_ = Reflect.field(propTweenLookup, ...)` 同理——声明类型是自有类
  PropTween、写的是物理字段，属工具自述的误报类。防：triage 清单时先看
  被标变量的**声明处**类型与所写字段是不是自有类物理字段，别一见清单就
  加 cast。

## 2026-11 · #41（窗口框架片）

- **AS3 的 `this.静态常量` 照抄编不过**：AS3 允许实例写法访问类常量
  （RedUpWindow.as `this.HEIGHT`、ValidateCodeWindow.as `this.INPUT_TIP`
  等多处），Haxe 直接红 "Cannot access static field … from a class
  instance"。防：翻译 `this.<全大写常量>` 时去掉 `this.` 裸用；静态常量
  本来就该类名或裸访问（`HEIGHT`，本类内）。
- **抄反编译长 HTML 文案易漏闭合标签**：RequestErrorWindow.as 五路限流文案
  （:156/:169/:182/:195/:208）**全部带 `</font>` 闭合**，无一路缺失；Flash
  TextField 的 font 未闭合会把余文全染色，抄漏一个就是可见的画面回归。
  真身坑：implement 阶段从反编译长串里抄文案，attempt 1 把 scrounge/scarify
  两处 `</font>` 抄漏（5 路只写对 3 路），靠 write-tests 的逐字节断言才
  拦下、attempt 2 补齐——是实现侧抄漏，不是原版没闭合。防：多路 HTML
  文案逐字抽串后用 grep/比对工具对 .as 原文复核（如 `grep -c "</font>"`
  两侧计数对齐），别凭「坏标记是行为」的直觉增删标签。
- **`Type.createEmptyInstance` 在 eval 上 Int 字段是 null**：字段初始化器
  不跑（这是文档行为），但 eval 的 Int 是装箱值——未初始化就是 null 而
  不是 0/-1，且 `null == 0` 为 **false**（probe 实测：读值 null、eq0
  false）。测试替身想模拟「默认态 0」不能用 createEmptyInstance 裸读，
  要显式写一次（RedUpWindowTest 的 FakeTabBar 页签 0 案例因此打不进
  `selectedIndex == 0` 分支，见 issue 报告的 NEEDS-TESTS）。
## 2026-11 · #42（提示片 write-tests：空实例坐标驱动 + countHealth 数值口径）

- **Type.createEmptyInstance 的显示子类上 set_x/set_y 是 `__transform`
  null NPE——测试侧 Reflect 补一枚 Matrix 即可强类型读写坐标**：openfl
  DisplayObject 的 x/y 直落 `__transform.tx/ty`（DisplayObject.hx:1008，
  ctor 里才 new），空实例跳过全部 ctor → 首次 `x = v` 抛 "field access on
  null"（probe 实测）。MouseTip/DiyMouseTip 这类「ctor 取素材在 eval 必
  抛 #2007」的提示类，钉字段 + `Reflect.setField(tip, "__transform",
  new Matrix())` 后，mX/mY 覆写的偏移数学（-5/+20、-60/-120）就能在
  eval 单测里断言（强类型读 `tip.x`）。防：给「ctor 要素材」的显示类写
  坐标类单测时先补 __transform，别因此放弃定位公式的钉板；只读不写的
  断言不受影响。
- **AS3 int 参数的复合赋值截断在整式结果，不在被减项**：
  LandInfoTip.countHealth 的 `param1 -= (loc8-param2)*loc9/60`（:107），
  100-3.333 得 96——先 Std.int 被减项再相减会得 97，差 1 且编译期无感。
  Haxe 侧必须 `param1 = Std.int(param1 - expr)` 整式截断；表驱动用例
  专门放一行分数衰减（test/common/view/tip/LandInfoTipTest.hx c6）钉住。
  同函数还有两个口径：`[[]].concat(action)` 对标量是包裹语义（Haxe 的
  concat 只收数组，要 isOfType 门）；无动作条目（含合成的
  "2228612959" 键）读 CommonData.serverTime，其 getter 对 set 时刻每秒
  +1 漂移——期望值要离整数截断边界 ≥0.4、分支不等式余量 ≥200 秒。
- **测试经 get/set 属性驱动 stub 阶段的覆写签名**：提示类的 data/mX/mY
  是 Tip 基类 `(get, set)` 属性的 setter 覆写（override private function
  set_data），write-tests 阶段给 stub 补「签名正确 + throw 体」即可让
  `tip.data = null` 这类属性写法编译并失败——无需等实现（MouseTip 四类
  的 stub 形态见对应 .hx；HistoryItemTip 是已译同款先例）。

## 2026-11 · #42（提示片 implement：非反编译 swf 的符号类体按 ABC 字节码复原）

- **类体长在部署 swf 的 DoABC2、CI 反编译产物没有它时，ABC 字节码就是
  翻译依据**：farmui_full_v_40 不在 CI 反编译的五代码 swf 内，它的
  SymbolClass 关联类（TipBg/FarmInfoPlus）在 legacy/decompiled 无 FFDec
  产物——但这不是 BLOCKED：`tools/DumpAbcMethod.hx` retarget（改
  TARGET_CLASS/TARGET_METHODS + swf 路径，头注写明复用约定）能导出字段表、
  构造器与全部方法体字节码，部署 swf 里的 ABC 就是原版代码。复原要点：
  字段表分得清具名子件槽（FVar，时间轴 PlaceObject 填）与代码字段
  （seedSprite）；构造器 `super() + addFrameScript(0, frame1)`、frame1 空体
  属时间轴胶水，AnimateLibrary 承担，按符号 shim 惯例不译（ToolBarBg
  先例）；链式 `a.p = b.p = c.p = new X()` 字节码是 ODup/OSetReg 链——
  同一实例三落，别译成三枚新实例（setOutput 里 growText 随后又单独
  OConstructProperty 一枚新实例，那是原文如此，照抄）。防：先
  `tools/dump_swf.php` 确认符号/导出名，再 retarget DumpAbcMethod 取方法
  体，别对这类类自造行为。
- **符号 shim 上按名取时间轴具名子件，别落同名字段**：As3.childOf 先
  Reflect.field 再 getChildByName——FarmInfoPlus 若声明 `healthText` 实例
  字段，childOf 会先取到 null 字段而永远走不到 getChildByName。方法内用
  同名**局部变量**（`var healthText:TextField = cast(As3.childOf(this,
  "healthText"), TextField);`）既保 1:1 可读又不挡查找。
- **MovieClip 类型的动态面调用走 Reflect.callMethod**：LandInfoTip 的
  `_farmInfo:MovieClip`（保持原类型）上调 setStep7/setOutput/setInfo/
  setInfoIcon/setOutputIcon——openfl MovieClip 没有这些方法，直写
  `_farmInfo.setStep7(...)` 编译都不过；`Reflect.callMethod(this._farmInfo,
  Reflect.field(this._farmInfo, "setStep7"), [args])`（ModuleWater 先例）。
  尾参缺省（AS3 undefined）由 shim 侧 `= null` 默认参 + `!= null` 门同形。

## 2026-11 · #43（引导与启动杂尾 implement）

- **getMaterial 的符号名是泛名时，宿主库别猜、全量扫导出表定**：
  `Utils.getMaterial("Arrow")`（GameGuide.as:108）的 Arrow 不在直觉宿主
  farmui_full_v_40（那里只有 CursorArrow/ToolArrow/ComboBoxArrow 等带前缀
  同尾名），`dump_swf.php` 对 module/ 下全部 swf（排除 allcrops/allcards）
  按导出名整词扫，才定位到 farmui2_v_58（农场，char#240）与 farmui2_v_44
  （牧场）双宿主——spec modules json 该条 assets.ref 就写着这两个，先查
  spec 能省一步。双宿主按当前代码域选：main3 的 GameGuide 绑农场宿主，
  牧场同名符号归 Master2 侧，别混。防：新 getMaterial 符号先查 spec 的
  assets，再 dump 确认 tag（DefineSprite→MovieClip / DefineButton2→
  SimpleButton），按 assets.md 三登记义务落地。
- **`x as Boolean` 是类型检查不是真值化**（UserChangingBar.as:67-68 的
  `data["showLoading"] as Boolean`）：非 Boolean 值（含 null）落 null、
  赋给 Boolean 属性再隐式转 false——译成 `Std.isOfType(v, Bool) ? v :
  false`，不是 As3.truthy（那会把 "1"/1 也当真）。与 #7「eval 裸 cast ≠
  as」同族但坑向不同：这里错的不是回退分支而是布尔语义本身。
- **eval 上 openfl.ui.Mouse.show/hide 直接 NPE**（Mouse.hx:100 遍历
  Application.current.windows，eval 无窗口）：CursorLayer 一族的单测别碰
  Mouse 路径（onSetCursor/onSwitchCursor/setCurrentCursor），只测 setPosition/
  remove 这类纯几何面——CursorLayerTest 头注已写，后续给光标类补测试
  照此口径，CI 时间轴/场景比对兜 Mouse 面。

## 2026-11 · #44（qui 管理器/工具 write-tests：无窗 Stage 垫子与滤镜比对）

- **eval 单测要「有 frameRate 的舞台 + ENTER_FRAME 推进」时用
  Type.createEmptyInstance(Stage) 补钉四字段，别等真窗口**：
  `new Stage(null)` 在 ctor 的 `window.application` 上抛 "field access on
  null"（eval 无 lime 窗口）；空实例 + Reflect 补钉 `stage`（指自身，等价
  ctor 的 `this.stage = this`）、`window`（空 Window + NativeWindow 后端钉
  `frameRate`，Stage 本体在 window==null 时 frameRate 恒 0 且 set 不落）、
  `__uncaughtErrorEvents`（Stage.__dispatchEvent 进门就读，null 即炸派发链）
  后，frameRate 可读可写、addEventListener/dispatchEvent 照常——测试手动
  `stage.dispatchEvent(new Event(Event.ENTER_FRAME))` 就是确定性帧推进
  （`test/support/FakeStage.hx`，openfl 9.5.2 + lime 8.3.2 容器内实证；
  MouseTipTest 补 `__transform` 的姊妹手法）。防：帧驱动类（FrameTimer 这类
  「ms→帧换算 + frameCount%delay 门」）的数值面别因「eval 没舞台」放弃钉板
  或改 sleep；同理 MouseEvent 直接 dispatchEvent 在无舞台 Sprite 上可用，
  startDrag/stopDrag 也不炸——按钮状态机/拖拽事件流都能纯驱动。
- **openfl 的 `DisplayObject.filters` 是克隆语义，断言要比结构不是比引用
  **：set_filters 把数组元素逐个 clone 进新数组、get_filters 再 copy 一份
  （openfl 源码核实）——`sprite.filters == Style.getXxxFilter()` 恒假。期望
  侧取 Style 缓存单例的 `[0]` matrix、实际侧同名取，`Std.string(matrix)`
  相等比对（Style 三张按钮滤镜表都是单元素 ColorMatrixFilter）；空表
  （rollOut）断言 `length == 0`。防：filters 相关断言先想克隆链，引用比对
  是假红。

## 2026-11 · #44（qui 管理器/工具 implement：tabEnabled 平台读值与 Dictionary 迭代）

- **openfl 的 Sprite.tabEnabled 在未显式写过时读值联动 buttonMode，与
  Adobe 文档相反——「未触达」断言钉 openfl 属性读值前先查 getter 链**：
  openfl 9.5.2 Sprite.hx:393-396 覆写 `get_tabEnabled()` 为
  `__tabEnabled == null ? __buttonMode : __tabEnabled`；而 Adobe AIR SDK
  参考的 Sprite.buttonMode 原文是 "To include a sprite in the tab order,
  set the tabEnabled property (inherited from the InteractiveObject class
  and **false by default**) to true"——AS3 的 tabEnabled 是独立 Boolean 槽
  （getter 不联动，读值 false；「buttonMode 精灵进 tab 序」是播放器焦点
  系统的实效行为，openfl 把它折进了 getter）。后果：ButtonMaker.as:29 的
  `param1.buttonMode = true` 照译后，任何「tabEnabled 未被写过应读
  false」的断言（ButtonMakerTest.hx:59）在 openfl 上恒红、忠实翻译无解，
  本轮因此 NEEDS-TESTS；断言需改为不依赖 tabEnabled 读值（或按 openfl
  读值钉），差异属 deviations 候选（openfl-sprite-tabenabled-buttonmode，
  人裁决）。防：给「未触达的 openfl 属性」写断言，先读 openfl 源里该属性
  的 getter 有没有联动/回退链（tabEnabled/focusRect 这类三态家族是重灾
  区）；别按 Adobe 文档默认值直接定期望。
- **openfl Dictionary 没有 keys()：迭代用 `iterator()`——它返回的是键**：
  `for (k in dict.keys())` 编译红（"has no field keys"）；abstract 上的
  `iterator():Iterator<K>` 内部转调底层 map 的 `this.keys()`（openfl
  Dictionary.hx:120-127，文档注释与类型签名牛头不对马嘴）。AS3 for-in 收
  Dictionary 键 → `for (k in dict.iterator())`。另：js/eval 的 IntMap
  keys() 先快照成数组再迭代，循环内 remove 当前键（FrameTimer.onEnterFrame
  的 clearTimeout）安全、中途 set 新键不进本轮——与 AVM2 对动态 Dictionary
  的枚举行为同口径。防：`Dictionary<UInt/Int,…>` 的键迭代别顺手写
  `.keys()`，K 是 UInt 也能落 IntMap（探针实证）。
- **main 上躺着一个既有的 cpp typer 红（#37 遗留，非本片）**：
  WaterModel.hx:310 的 `this._requestOutputRecord.get(_loc3_._id) == null`
  ——`Dictionary<Int,Int>` 的 get 返回 Int，静态目标上 `Int == null` 直接
  "null can't be used as basic type Int"（CLAUDE.md 静态目标规则），#44
  收工跑 #18/#29 的 include 扫描时现形（stash 前后同现，证明非本片引入；
  扫描 exclude 表也压不掉——它被别的水模块引用链拖进类型化）。修法在
  `exists()` 或读经 Dynamic；归 #37/water 片处理，别在无关 issue 里顺手
  改。防：include 扫描出的错误先 stash 对比分清「本片新引入」还是「main
  既有」，既有错误只报告不顺手修。

## 2026-11 · #56（T3 时间轴对拍 implement：node 垫片、单行 JSON、期望侧镜像）

- **node 垫片缺 `window.Image`，装带位图的库直接炸**：lime 的
  HTML5HTTPRequest.__loadImage 写死 `new window.Image()`（:448），node 有
  URL.createObjectURL/revokeObjectURL 却没有 Image——farmui1_v_42 一类含
  BITMAP 符号的库在 `AnimateLibrary.load` 里就 `TypeError`。修法（垫片里，
  `tools/run-openfl-node.js`）：FakeImage 1×1、`src` setter 同步派发
  "load"（监听器在赋 src 之前挂好，:462→:489；lime Future 对已完成态会补调
  onComplete，同步完成无碍）；真碰像素由垫片既有 mkCtx no-op 2d 上下文兜底。
  防：node 跑 openfl 装库报「window.X is not a constructor」先查垫片缺哪个
  浏览器全局，别怀疑库代码。
- **库侧日志会冲掉「单行 JSON」输出契约，且不止 haxe trace 一条路**：
  缺字体警告走 haxe trace（可 `haxe.Log.trace =` 改道），帧脚本求值错走
  lime.utils.Log → **直连 console.info/warn/error**（AnimateTimeline.hx:569）
  ——只拦 trace 不够。修法（探针里）：拦 console.log/info/warn/error 进
  缓冲、随 JSON 的 `scriptLog` 字段出（截断防爆炸：gotoAndPlay 逐圈报错），
  探针自己的 println 改走 `process.stdout.write` 不经 console。防：任何
  「stdout 是机器可读契约」的 node 工具都要假设 openfl/lime 会从两条路打
  日志。
- **期望侧镜像运行侧，三个想当然会错**：① 根级多枚 DoABC 时 processAS3Tag
  **逐枚覆盖** abcData——只有最后一枚生效（farmui_full_v_40 有 207 枚），
  扫「第一枚/全部」都会拿错 ABC；② 符号名只认 SymbolClass(76)——运行侧
  symbolsByClassName 就这一个来源，ExportAssets(56) exporter 不采，混采
  键会对不上；③ AVM2.findClassByName 拆**最后**一段当类名，且 namespace
  只认 public/internal/private/protected（其余 nameSpaceName 为 null 不匹配）。
  防：静态提取器要镜像的每个规则，去 haxelib 源里找对应行为核实，别按
  swf 规范的「应然」写。
- **「脚本驱动播放头」是诚实红不是移植错**：帧脚本是 `gotoAndPlay` 族
  （farmui1_v_42 的 GiftIcon/Timeline_39/a_151，a_151 还是随机跳）时，
  currentFrame/loops/endFrame/labelHits 必红——期望侧推不出脚本干了什么
  （#56 盲区），降级**只护 frameEvents 项**。这类红的处置归人
  （deviations 候选），门禁照实红不吞。防：读到 gotoAndPlay 造成的红先看
  该剪辑 scriptFrames 是否非空再定性。
- **write-tests 把 stub 放进 test/ 后，implement 不能原地填（append-only）**：
  test/** 对 implement 阶段是只许加文件不许改（#56 attempt 1 原地填
  test/tools/TimelineSpec.hx 被规则驳回），stub 的类路径 `tools.TimelineSpec`
  就被占死。解法是 `import.hx` 遮蔽：实现换模块路径（test/t3/，包 t3），
  在 stub 所在包目录放 `test/tools/import.hx` 写
  `import t3.TimelineSpec;`——Haxe 名字解析 **import（含 import.hx 默认
  import）优先于同包同名类型**（4.3.6 --interp 实测），测试里的未限定名
  就解析到实现，stub 不再被任何链加载、原样留作文档。防：下一轮
  write-tests 再给纯逻辑工具类留 stub 时，别放进 test/（放 src/ 或工具
  链自己的 classpath 下），省掉这层遮蔽；已经放进去了的按本条接。
## 2026-11 · #37/#44/#60（静态平台 null-Int 二犯：教训记了、工单丢了）

- **「main 既有错只报告、归还原 issue」碰上归属 issue 已关闭＝石沉大海，
  教训日志不是工单池**：#37 把 `Dictionary<Int,Int>.get(...) == null`
  （WaterModel.hx:310）带上 main——#37 收工没跑 cpp typer 扫描，android CI
  从 11-22 21:41 起连红 8 次。#44 收工跑了扫描、stash 对比正确认定「非本片
  引入、main 既有」，记进本页并写「归 #37/water 片处理」——但 #37 早已
  关闭，没有任何活工单承接，红在 main 上躺 2.5 天（其间 #49-55 六次合并
  全部带着红走）直到 #60 手工修复。防线逐层失效的完整链条：#37 没跑扫描
  （prose 教训≠机械动作）、#44 发现了但交付物只有 lesson、review 没把
  main 既有红当阻塞、编排器 verify 不含 android、合并后没人看 CI、事后
  抽查只对照反编译原文不看 android 状态。防：（1）扫描发现的 main 既有
  错误，当场开 issue（归属片已关闭就新开，把发现链路写全）——「只报告」
  的最小交付物是工单，不是日志；（2）收工/审查必跑机械自检（CLAUDE.md
  「收工与审查的机械自检」条，脚本固化 #61）；（3）每批合并后看一眼
  android.yml——它是唯一编 hxcpp 的地方，红＝APK 断。

## 2026-11 · #56（流程规则：stub 归树——test/ 是定稿区）

- **write-tests 的 stub 放进 test/ 等于埋雷：append-only 会拒掉「填 stub」
  这个 implement 的本职操作**：#56 的期望侧纯逻辑类（TimelineSpec/Diff）
  被 write-tests 连同测试一起放进了 `test/tools/`（类头注释还写着
  「实现阶段按此契约交付」，即预期 implement 来改），implement attempt-1
  原地填 stub 被 DiffViolations 驳回——`test/**` 的 append-only 是文件级
  判定（modified 即违规，行级插入也不行），attempt-2 被迫发明
  `import.hx` 类路径遮蔽绕开，留下两个永不编译的僵尸 stub 文件和一条
  一碰就红的名字解析链（改遮蔽行＝两个契约测试打回 stub）。根因：
  append_only 按**路径**管、想管的语义是**已审断言不可削弱**，被测代码
  是「测试的零件」时两条规则打架，而 write-tests 规矩里从没写 stub 放哪。
  修（同笔落地）：① `test.hxml` 加 `-cp tools`——验证基建类的骨架可以放
  `tools/`（它完工后所属的树），测试照常 import，implement 随便填；
  ② write-tests 规矩立「stub 归树」条。标准：**待填的骨架永远放它完工后
  所属的那棵树（产品类→src/，验证基建→tools/）；test/ 只放定稿物**
  （用例、fixtures、写完即定稿的 testutils——TestMain 注册行的 #8 约束
  同理同源）。防：留 stub 前问一句「这个文件完工后属于哪棵树」；本任务
  implement 侧的姊妹条目（import.hx 遮蔽的机械细节）是规则修正前的应急
  解——已经放进 test/ 的存量按那条接，新任务不要复用遮蔽，直接把骨架
  放对树。

## 2026-11 · #57（T2 渲染对拍 implement：node 软画布通道与 Haxe↔js 互操作坑）

- **Haxe 类生成的 js 构造器上，外部裸赋值不走 set_src 方法**：lime 的
  HTML5HTTPRequest 生成的是普通 js 赋值 `image.src = uri`，落不到 Haxe
  属性方法上（方法只对本类静态调用方存在）——顶替 `globalThis.Image` 做
  解码钩子时必须 `Object.defineProperty(cls.prototype, 'src', …)` 在原型
  上桥过去，否则 17 个请求发出去 0 个完成、装库静默挂死（不抛、退出 0）。
  同族：node 里没有 `HTMLCanvasElement` 全局，lime `ImageBuffer.set_src`
  的 `instanceof` 裸标识符分流直接 ReferenceError——`installNode()` 把
  软画布元素类注册成这个全局即可；`URL.createObjectURL` node 的 URL 没有
  （先于 lime 调用就炸），置成 `() => null` 逼 lime 落它自己的 data URI
  分支。三个都是「环境钩子」，见 `tools/DecodingImage.hx`/`SoftCanvas.hx`。
- **js 上 `Bytes.get` 被内联成 `.b[i]`、DCE 不发射运行时方法**：`px.get()`
  写在 Dynamic 接收者上直接 "not a function"——像素读出后要静态定型
  `var px:haxe.io.Bytes` 再调，编译器才会内联出数组访问（RenderProbe 的
  readPixelsStraight 消费点）。同类：**typedef 不能声明成类成员**（模块
  级），模块的次级类型从别的模块裸名引用解析不到（用全限定）。
- **管道上 `process.stdout.write` 是异步的，紧随的 `process.exit` 截尾**：
  farmui2 的 280KB 单行 JSON 实测丢 60KB，gate 侧 JSON.parse 才炸
  "Unexpected end"。探针 println 一律 `fs.writeSync(1, s + "\n")` 同步落。
- **`arc(x, y, r, 0, 2π, true)` 按 WHATWG 字面是零弧，但 Chrome/openfl 语义
  是整圆**：openfl 的 CanvasGraphics 只有两处 arc 调用（:1092/:2405），
  全是 `arc(x,y,r,0,Math.PI*2,true)` 意图整圆，Cairo 后端同位传 false；
  软画布若按规范字面归一化（ccw 正 span → 0），资产里**所有圆全部消失**
  ——门禁会绿（基线也空圆）但画面错。规则：|span| ≥ 2π-ε 两个方向都收
  成整圆，跟 Chrome（SoftCanvasContext.arc 的注释写了完整推理链）。
- **swf 帧脚本带 Math.random（原版 AS3 本意随机相位）→ 截图基线不可比**：
  farmui1 a_151 第 1 帧 `this.gotoAndPlay(Math.floor(Math.random()*100))`。
  T3 躲过它是运气：步进公式从第 2 帧起恰不进第 1 帧（frame 131 的
  `gotoAndPlay(2)` 又短路回绕）；T2 的 f1 拍点 gotoAndStop(1) 必进。修法
  = 探针装库前把 `Math.random` 换成定种子 mulberry32（整数全 32 位
  Math.imul，跨 node 版本逐位稳定）——脚本照原样执行，只是每次同值。
  防：给截图/对拍类探针加新资产先扫 scriptSource 的非确定源（Math.random/
  Date/getTimer），69 bundle 实测只有这一处。
- **`frames: []` 空帧表符号实例化必炸**：AnimateTimeline.init 读
  `frames[0].objects`（levelUpUI 的 #13/#26/Update.bigPanel）。T3 的
  「< 2 帧不记录」门从未实例化它们所以没见过；T2 全符号实例化必须逐符号
  try/catch + 计数进报告（instantiateFails）——不许一个坏符号拖死整个资产。
- **注入自检的目标要先筛「有可见画面」**：Crop_1056_3 主轴渲染 0×0，对它
  scaleX=2 后还是空拍点，注入不红 = 自检假阴（门禁其实有牙）。选注入目标
  前 `getBounds` 非空；全空资产选不出时 inject 报 null 让 gate 报失败。
- **format 3.7.0 没有 JPEG 解码器**（只有 Writer）：SOF 段扫真实宽高 +
  黑像素兜底，计数进报告不静默；104 张 jpg 资产的采样面因此是假的——
  这正是「自回归模式先立、换源后保真」的动机之一（真 Flash 参考侧没有
  这个盲区）。

## 2026-11 · #58（帧脚本清查 write-tests：帧归属以字节码为准、多对单调用）

- **帧脚本的帧归属别信转述（issue 文本、PORT-NOTE），字节码才是准数**：
  farmui_full MaoPaoFlag 构造器实为 `addFrameScript(0, frame1, 23,
  frame24)` 且 frame1 是**空方法**——`infoTxt.text = talkInfo; stop()`
  两句都在 frame24。但 issue #58 文本和两处 PORT-NOTE
  （widgets/LandTalkTip.hx:61「帧脚本 frame1 读 talkInfo」、src/MaoPaoFlag.hx:7
  「frame1 脚本做 infoTxt.text = talkInfo、frame24 stop」）全写成 frame1
  填文本。FFDec 的 AS3 文本本身没错（MaoPaoFlag.as:20-28 与 ABC 同源），
  错的是转述层。坑点：这个 swf 不在 CI 反编译五 swf 内时人不会翻 FFDec
  文本，只看 haxelib swf 转出的 scriptSource（JS 转译，帧号语义又隔着
  0/1 基）——两头都容易抄错。防：帧号/动作归属进补偿表或门禁前，先用
  format 3.7.0 dump 构造器和 frameN 体核对（test/tools/
  FrameScriptSurveyTest.hx 的 fixtures 就是模板：op 序列逐字抄，含第二个
  OThis 这种「看着多余」的接收者）。同一符号跨 swf 版本还会分叉：
  farmui1 的同名 MaoPaoFlag frame1 是 `talkInfo = ""`（实义），数据必须
  按 (libraryId, symbol) 取，不能按符号名全局合并。
- **mxmlc 把多对 (帧, 方法) 合成单次 addFrameScript 调用**：两对 =
  4 实参一次调（`addFrameScript(0, frame1, 23, frame24)`），只按
  「实参恒为 2」写的抽取器会把 MaoPaoFlag 报成无绑定。且各 swf 编译期
  取方法形态不同（FindPropStrict+GetProp / OGetLex / OThis+GetProp 三型
  实测并存）。防：按实参个数切窗口、偶奇位配对，三型都进 fixtures；
  帧号换算 0 基实参 → 1 基帧号，与方法名 frameN 的 N 互证。


## 2026-11 · #58（帧脚本补偿 implement：接线时序、进帧即重跑、跨库同名分叉）

- **addFrameScript 的接线必须在 bind 之后，先挂会被 scriptSource 整体
  顶掉**：openfl `Timeline.__attachMovieClip` 在 `scripts` 数组非空时
  重建 `__frameScripts`（html5 上 scriptSource 转出的 scripts 恒非空），
  bind 前挂的补偿帧脚本全灭；绑完再挂则 `__addFrameScript` 同帧 set，
  把跑不动的 scriptSource 残骸顶掉、不双跑。防：补偿只在
  `SymbolClass.attach`/`bindRoot`/`LocalSwfLoader.attachContent`（都在
  Timeline 挂上之后）调；别在符号 shim 构造器 super() 后立刻挂。时间轴
  已挂上的早退分支重复登记幂等（同帧 set）。
- **帧脚本里 gotoAndStop(N)，openfl 会重跑目标帧自己的帧脚本**：
  `Timeline.__goto` 置 `__lastFrameScriptEval = -1` 后
  `__evaluateFrameScripts(N)`——与 Flash「进帧即跑帧脚本」同序。所以
  PackageTab 页签闭包 `gotoAndStop(2)` 会连带执行 frame2 的脚本（重挂
  btnSeed/btnFish 监听 + stop），监听器逐次累积是**原版行为**，补偿
  动作原语逐句建模、不合并去重。帧脚本执行时该帧子件已实例化
  （`__evaluateFrameScripts` 先 `__updateSymbol`），As3.childOf 取得到
  具名子件。
- **帧标签先 dump 再登记 gotoAndPlay(标签)**：openfl
  `__resolveFrameReference` 标签不存在直接抛 ArgumentError #2109——
  补偿若引用错标签，跑起来是运行期红不是静默。FarmLoading "loop"（帧
  23）/GiftIcon "GiftMove"（帧 3）都靠 `php tools/dump_swf.php` 核对
  FrameLabel tag 后才进登记表。
- **同符号跨库帧脚本会分叉，登记表键必须 (libraryId, symbolKey)**：
  MaoPaoFlag 在 farmui_full 的 frame1 是空体，在 farmui1（牧场侧库）的
  frame1 是 `talkInfo = ""`（实义）。按符号名全局合并会张冠李戴；查表/
  清查都以 (库, 符号) 为单位（write-tests 阶段已立此规，本批 32 条
  in-use 登记沿用）。

- **implement 阶段别往 test/TestMain.hx 加注册行（append-only 门）**：
  `test/**` 对 implement 是「只许新增文件、现有文件一个字不动」——
  attempt-1 给 `FrameScriptCompensationInUseTest` 补注册行（沿用 #8 时代
  「implement 阶段新增测试文件只能由本阶段注册」的旧例）被整单驳回，
  连带已写好的测试文件成僵尸（`-main TestMain` 只编译可达类，注册不进
  去的测试文件永不编译）。新测试的注册通道只有 write-tests 阶段；implement
  的钉板需求要么进 write-tests 已注册的用例（其断言覆盖的范围内），要么
  行内注释 + PR 报告钉出处（#58 批次 2 的 32 条登记如此，见
  architecture/frame-scripts.md 登记纪律 4）。

## 2026-11 · #59（T1 场景视觉对拍：确定性引导协议攻关）

- **「两次运行字节相同」是协议叠出来的，node 的默认行为不含它**：自回归
  视觉门禁红在「同配置两次跑指纹不同」时，别先怀疑画布——先对齐协议五层
  （虚拟钟冻结+基点钉死、泵帧只在网络静默、FIFO 释放、泵前置真实静默窗、
  引导 settle），见 architecture/scenario-visual-gate.md 的证据链。攻关期
  的排除法花掉大半天：XML 渲染 md5 同、时间轴波位量化同、虚拟定时器/随机
  计数同、请求完成序 FIFO 同，最后逐泵探针（`SCENARIO_PROBE`）把分叉钉到
  「主程序出生时像素已两族、计数全同」——泄漏在**泵间真实间隙里的无计数
  真实异步**（`Assets.loadLibrary().onComplete` 收尾链：字节经虚拟 XHR 有
  计数，其后的解析/挂树/COMPLETE 在真实 tick 上无计数），落第 k 泵前后是
  掷硬币，boot 末烤进离散两族指纹（2b77e3c8/59d6ed93）。修法不是猎那条
  通道本身，是泵前置 200ms 真实静默窗——把「≤窗长的任何真实收尾」钉死在
  相邻两泵之间，画面退化为泵计数的纯函数。
- **计数器全同而像素分叉 = 泵间真实间隙泄漏，逐泵探针是定位工具**：给
  引导循环加 env 门控的逐泵 `probeHash`（区域指纹 + timersFired/随机计数/
  mutations），两次运行逐行 diff，第一条分叉行就是泄漏窗。本案例分叉在
  探针可见的第一泵（主程序出生）——探针前泵序号照打（p=16）才能看出
  「分叉早于可见区」。注意探针本身有真实开销，会改变竞态概率（攻关期
  探针跑 13:1 分族、无探针 2:2）——取证时以指纹族对应关系为准（两族
  哈希跨协议恒同），别把「探针下稳定」当「已修」。
- **`net.recent` 的 done 是真实完成时刻，不是 FIFO 释放时刻**：nodeboot
  的释放队列（queueRelease/drainPending）按发送序 fire，但 `recent` 日志
  在 `_done`（真实完成）打点——FIFO 跑里 done 次序乱**不代表** FIFO 失效，
  判定要看 fire 时刻的泵计数（驱动 `网络动作` 行带「已泵 N 帧」）。对着
  done 序列调 FIFO 是南辕北辙，攻关期在这上面空转过一轮。
- **环境变量的值会被当数字用（SCENARIO_PROBE=1 → 探针只跑 1 帧）**：
  布尔语义的 env 开关别复用值当参数——`Number(env) || 300` 遇上 `=1` 静默
  变 1。参数另开 env（SCENARIO_PROBE_FRAMES），开关位写 `on`。
- **openfl js 产物的 DisplayObject 方法是驼峰，移植自家类才是蛇形**：
  探针里 `o.get_bounds(stage)` 一个都取不到——bundle 里 `get_bounds` 0 处、
  `getBounds` 51 处。跨界（openfl 类 vs 移植类）反射取方法先两种名都试。
- **Haxe 推导式 `[for (x) e1; e2; e3]` 只产出最后一个表达式**：想一次
  push 多个值就得写显式循环逐个 `pixels.push`（pumpProbe 的 RGBA 四通道
  就栽在这上面——推导式只见 alpha 通道）。
- **等 `__openflFarmDrive` 句柄出现才泵帧是必死循环**：句柄在主程序第一
  个 ENTER_FRAME 才挂（shim/Harness markMainFirstFrame），而 lime 帧循环
  本身跑在虚拟 setTimeout 上——不泵就没有帧、没有帧就没有句柄。引导期
  Main 出生前照泵（实测三次挂死两次才钉死的结论）。
- **修好确定性协议会让从未录到的原版行为现形，冻结核对着它过时**：泵前
  200ms 真实静默窗让 `Assets.loadLibrary` 的收尾链在录制窗内落地——水模块
  入场初始化（`FarmApplication.startup` 500ms 派 `MSG_LOAD_WATER`）一路
  跑通并发了 `cgi_fish_index`（legacy 原样无 act：`ServerServices.as:157`、
  `nc/mod/cgi_fish_index.php`）。旧协议下这条链死在录制收尾前，两代旧基线
  都没录到，write-tests 便对着 5 请求宇宙冻了「每条请求有非空 mod/act」
  （`ScenarioRunnerContractTest.hx:503`）——现在对忠实记录单点红。防：
  门禁恢复出新请求先查 legacy 出处再定性，是原版行为就**别**动记录（过滤/
  合成 act/压模块全是造假或改行为）；冻结测试与 legacy 冲突走 NEEDS-TESTS
  （#37 先例：water.md「测试前提冲突」），把证据链写全交测试侧 visit 裁决。
- **`--self-check` 短打入口曾是死的，改 CLI 前先实测文档里的每种形态**：
  `--self-check <scenario.json>`（usage() 和本页文档写的等价短打）实际落
  `usage()` 退 1——原解析剥掉随后的 `run` 后仍要求 sub==="run"，两种写法
  只有 `run <scenario> --self-check` 活着。attempt 2 修为无 run 时补回
  `run`（tools/scenario.mjs CLI 块）。防：文档承诺的入口逐形态真跑一遍，
  「run 参数里带 flag」和「flag 打头」两条路不是一个解析分支。
- **assets/legacy 未同步时视觉门禁的挂死形态**：引导循环静默（无「N 轮
  仍未完成」日志——泵后 %400 打点在挂死路径不可达）直到 `drive 240s 超时`、
  fresh 记录缺失，外加旧条目记的孤条 `/lite_ui_v_0?数字` 404（见 #8
  条「新工作区 nodeboot 永不就绪」——根因同一条）。`openfl build html5`
  在库文件缺失时**仍退 0**（「library 指向不存在构建红」的旧结论不覆盖
  全缺场景），构建绿不等于资产在。防：跑门禁前 `ls assets/legacy | wc -l`
  一眼；挂死 + 孤 404 直接同步资产再来。

## 2026-11 · #61（cpp typer 扫描固化：recipe 变成一条命令）

- **扫描已固化，收工/审查不再靠 agent 自觉抄 recipe**：`bash
  tools/scan_cpp_typer.sh` 一条命令跑 #18/#29 的全量 include 扫描（debug.hxml
  缺失先自动 openfl build html5 生成）。行变换/判据本体在
  tools.CppTyperPlan/CppTyperVerdict（契约 test/tools/CppTyper*Test.hx 钉死，
  `haxe test.hxml` 跑），脚本侧胶水 tools.CppTyperScan.hx 由 bash 经
  `haxe -cp tools --run` 拉起——bash 做不了行集变换与文本判据，**别在
  shell 里复刻一份**（两份逻辑迟早漂移）。就位当日全量实跑：main 绿
  （WaterModel:310 已由 #60 修，无其他既有红——无新工单）；注入式自检
  （FS_02_1_2.hx 植入 `var i:Int = 0; if (i == null)`）红、移除绿，两段
  输出贴 PR 说明。
- **haxe 的配置文件只认 .hxml 后缀，mktemp 裸名直接 "Could not process
  argument"**：临时扫描 hxml 放 `mktemp -d` 的工作目录里命名 scan.hxml；
  `mktemp /tmp/xxx.XXXXXX` 生成的无后缀名 haxe 不当配置文件。这条红是
  判据安全网接住的（Error: 前缀行＝命中、无尾巴）——形状外失败进不了
  绿，顺带实测了 #29 那层「无尾巴即红」的网真兜得住。
- **debug.hxml 有两种形状，都扫得绿，别拿 write-tests 的 fixture 对着
  diff 慌**：资产已同步时 swf 处理器往 debug.hxml 加 `-cp export/
  html5/haxe/_generated` 与裸 `swf.exporters.animate.AnimateLibrary` 行、
  且无 disable_preloader_assets；assets/legacy 未同步时（库文件全缺、
  构建仍退 0，见 #59 条）两者皆无、多出 `-D disable_preloader_assets=1`。
  write-tests 的 golden fixture 是**无资产**形状（2026-11-25 容器实测）。
  变换规则对这几行一律透传：_generated 目录实测不落地（classpath 指空、
  haxe 不报错），裸类名行在 cpp 目标可编（swf 库本身支持 native），
  include 限 ['src'] 不受影响——注入自检正是在**有资产**形状下逮住
  src/FS_02_1_2.hx 的错，src 垫片类确在类型化、不被遮蔽。

## 2026-11 · #65（help 引导翻译 implement：库实例化的命名键与 HTMLParser 换行洞）

- **「时间轴放置」的符号类不加 @:native，加了大写名 resolveClass 落
  null、库静默回退裸 MovieClip**：库实例化链是
  AnimateSpriteSymbol.__createObject →
  `Type.resolveClass(SymbolUtils.formatClassName(className))`，而
  formatClassName 把**类名段首字母大写**（help0316_fla.page1_9 →
  help0316_fla.Page1_9）。write-tests 按 Task 垫片 ② 惯例给 5 个页类加
  `@:native("小写原名")`，注册键反而变成小写、大写名查空——根符号
  MainTimeline 照样实例化（原文就大写开头），页全回退裸 MovieClip，
  任何编译期症状都没有。防：符号的**消费形态**定命名键——代码直构/
  getMaterial 直查小写符号名（Task1 族）→ ② @:native 回键；时间轴
  PlaceObject 放置、库来 new（help 页类/文档类）→ 默认注册名（类名大
  写）。实证靠 node 探针（run-openfl-node.js + release.hxml 同 defines
  编译），resolveClass 大小写两个方向各探一遍即见分晓。
- **openfl 9.5.2 HTMLParser 的 `</p>`/`</li>` 追加 "\n" 不入
  TextFormatRange → TextEngine 布局断在中途**：HTMLParser.hx:128-133
  关闭段标签时 `value += "\n"`（multiline），但只在
  `start < segment.length` 才 push range（:137-144）——段尾 `</p>` 的
  换行不在任何 range 里；TextEngine.setFormattedPositions 的循环走到
  range 未覆盖的文本时 nextFormatRange 耗尽，:1184 打
  "You found a bug in OpenFL's text code!" 并 break。help 的 41 个
  DefineEditText 全是 `<p>…</p><p></p>` 双段形态，字字命中（node 探针
  32 个实例化字段全 uncovered=2、逐字段一条告警）。修复走 issue 路径
  b：把最后一个 range 的 end 补到 text.length（纯簿记，Flash 对文末空
  段本就沿用前段格式），修一次即持久（range 是引擎状态，update 只读
  不重建）。注意 TextEngine 的 `textFormatRanges` 是 **openfl.Vector
  不是 Array**——裸 JS 下标/裸 length 全是 undefined，必须类型化访问。
- **AnimateTimeline 会替翻译类喂好声明字段**：`#if !openfljs` 的
  `__updateInstanceFields`（AnimateTimeline.hx:526-536）把
  `Type.getInstanceFields` 的名字对子件 `name` 逐个回填——翻译类的
  public var（page1..page5/closeButton1/nextButton/preButton/closeButton2）
  不用胶水喂，PlaceObject 命名子件自动落位（探针实证 auto=true 全表）。
  翻译「文档类/被时间轴放置的类」时字段照原文声明即可，接线胶水只剩
  帧脚本等价调用。
- **文字类告警在 node 可复现、可计数**：openfl 内部 Log 全走
  console.warn，垫片环境拦 console.warn 数特定文案即得逐字段计数（32
  字段 32 条，修复后 0）；textWidth 读取触发 __updateLayout，不需要
  真渲染。真机 41 条告警的真实账（**#77 2026-11-25 更正，本条原判
  「9 个死符号+重复计数」系误判**）：= 32 个页直挂字段 + 9 个
  **SimpleButton 状态内字段**（下一页 5/7/9、上一页 25/27/29、我明白了
  76/78/80，DefineButton2 的 up/over/down 态各一份），各告警一次——
  9 个不是死符号：swf 库 AnimateButtonSymbol.__createObject 经
  SimpleButton.__constructor 静态钩子把四态子件建出来，真实例化真参与
  布局（原版 Flash 按钮文字就是渲染的），只是挂在按钮状态子树里、不在
  页直挂子树上，当年 node 探针只数页子树才漏了它们。且探针的「修复后
  0 命中」验证的是探针手工触发 textWidth 的顺序（修复先于布局），不是
  LocalSwfLoader 真实加载流的顺序——真机 attachContent 时刻页时间轴
  子件还没上树，attach 时刻的一遍修复在真实流里一条都不生效。防：
  (1) 「符号有没有实例化」要沿库实例化链（__constructor 钩子/四态子件）
  核实到显示对象类型，PLACE 记录不是唯一实例化通道；(2) 验证修复有效
  性必须走真实加载流（真帧推进），探针手工触发布局的顺序不代表真机
  相位（ENTER_FRAME 派发 → __enterFrame 时间轴推进 → render 布局）。

## 2026-11 · #77（help 文字修复的两个盲区：SimpleButton 状态子树 + 修复时点）

- **swf 资产的「字段账」必须含 DefineButton2 状态子树**：BUTTONRECORD
  的 up/over/down 态放文字（help 三按钮族：每按钮三态各一份
  DefineEditText）时，这些字段**在页直挂子树上不可见**——SimpleButton
  不是 DisplayObjectContainer，任何「遍历容器找 TextField」的 walk 到
  按钮就停。修复/审计类 walk 遇 SimpleButton 必须特判下钻
  upState/overState/downState/hitTestState（四态是公共属性，可空、可非
  容器——默认构造的 SimpleButton upState 是裸 DisplayObject、over/down
  为 null，判空判容器缺一不可）。help 的 hitTest 真按钮是纯 shape 无
  文字，但下钻四态比三态更防御（同族 swf 不保证同款形态）。
- **文本修复的真正时点敌人是 Loader_onComplete 的 width/height 量测，
  不是「子件挂载晚」（node 真实流探针闭合，2026-11-25 更正本条初稿的
  错位假设）**：openfl 9.5.2 `Loader_onComplete`（Loader.hx:781-785）为
  补 `contentLoaderInfo.width/height` 读 `content.width/content.height`，
  该读**递归量测整棵子树**、对每个文本字段触发 `__updateLayout` 真实
  布局——这就是 issue「显示不对称的注记」推演不闭环缺的那一环：布局
  的首次发生点在加载完成路径里、不在渲染帧。因此挂在 Loader_onComplete
  **之后**的修复（无论 attach 时刻还是 ENTER_FRAME 重放）都已晚——洞
  已告警、布局组已残缺，range 簿记补上也救不回已中断的布局。修复必须
  **先于 Loader_onComplete**（LocalSwfLoader.attachContent 把
  HelpGuideWiring.attach 调到 Loader_onComplete 之前）。探针同时证伪
  「attach 时刻子件还没上树」的假设：Animate 库实例化（getMovieClip）
  同步建完整时间轴树，attach 时刻 59 个字段实例已全部在树——初稿按
  真机告警反推的「挂载晚」不成立，只是告警发生在更早的量测点。防：
  (1) 修复/审计显示树的胶水，时点分析要追到**第一个触发量测/布局的
  库内部读**（width/height/getBounds/textWidth 一族），不是追到「回调
  挂上」为止；(2) ENTER_FRAME 一次性重放仍保留（兜帧脚本翻页/帧内
  挂载形态，幂等无叠加），但它不是主修复面——主修复面必须落在首个
  量测点之前。
- **验证「修复在真实流生效」的 node 探针必须复刻 html5 构建的编译
  defines 与帧相位**（本 issue 验收 4 交付物 `tools/HelpRealFlowProbe.hx`
  实证）：① 裸 `haxe -js` 没有 `-D tools`，`lime.utils.Assets.loadLibrary`
  的工具分支（`#if (tools && !display && !macro)`）编译掉、返回**永不
  complete 的空 Future**——LocalSwfLoader 在 node 里根本走不通，这正
  是 #75 当年用「手工 textWidth 探针」代替真实流的隐形原因；按
  `export/html5/haxe/release.hxml` 的 define 集（`-D tools -D html5 -D web
  -D openfl-html5 -D lime-html5 -D lime-canvas -D lime-dom -D lime-webgl
  -D lime-howlerjs -D howlerjs`）编译后 Assets.loadLibrary 同步完成、
  真实流全链可跑（警告：`-D tools` 必须配 html5 全家，单加会因
  ImageBuffer 的原生/浏览器条件分歧编译红）。② 装库用
  `AnimateLibrary.loadFromBytes` + `lime.utils.Assets.registerLibrary`
  把库塞进注册表，Assets.loadLibrary 即命中（node 垫片无资产清单）。
  ③ 帧相位按 openfl Stage.__onLimeRender（Stage.hx:2433-2439）逐字复制
  ——broadcastEvent(ENTER_FRAME/FRAME_CONSTRUCTED/EXIT_FRAME) 三广播
  （走 DisplayObject.__broadcastEvents 注册表，拷贝快照再派——一次性
  监听自摘会边遍历边改数组）+ `__enterFrame(deltaTime)`；broadcast 注册
  不要求上舞台（stage==null 命中第二支派发条件）。④ 对照组不可省：
  probe-only（跳过修复）必须见告警全发出，才证明探针通道有牙——#75
  的假信心就是验证链本身没牙。
- **openfl 自带诊断开关 `-D openfl_trace_text_layout_groups`**
  （TextEngine.hx:1746-1750）：逐组打 LG line,w,h,x,y,"text",start,end，
  真机 logcat 一眼对账每个字段的组态——文字渲染类问题先上诊断构建
  定位断点在哪一环（内容组存不存在/被没被渲染），比纯推演布局循环
  快。

## 2026-11 · #63（基类 Dynamic 字段盲区补扫：名单装配的污染边界）

- **eval 的 EReg lookahead 会退化成「右截断匹配」，嵌套 lookahead 更不可
  用**：`(?!...)` 负前瞻在 matchSub 扫描下不挡匹配本体——
  `m_view\.([A-Za-z0-9_]+)(?!\s*\()` 对 `m_view.show(` 照样命中，且捕获
  组被截成 `sho`（前瞻消耗从匹配体里扣）；嵌套 `(?!x(?!y))` 直接乱序。
  防：eval 上的行级扫描别在正则里分流形态，prop 先完整吃进再按**行内
  余尾**分类（第一非空字符定调用/写/读）——probe 先行（
  `haxe -main T --interp` 十行脚本）比翻 regex 文档快。
- **基类字段名单的装配口径决定噪声量级，「宁宽勿漏」在这条通道是反的**：
  DynWriteScan 基类通道的名单如果全库 collect，`var t:Dynamic` 这类局部
  常用名进名单把无关文件 typed 字段全染命中（实测 9000+ 行）；收到
  extends 链基类仍有 Window 一族的 `_data/_item/effect` 撞全库局部变量
  （500+ 行）。收束到 **m_ 前缀家族**（Controller 命名约定 m_view/m_model，
  与局部变量零碰撞）后才可用。m_ 前缀是启发式的命根：它同时满足「真
  基类继承字段」和「绝不撞局部名」，名单扩员（未来的 m_ 系新字段）由
  collect 自动跟随，非 m_ 系基类字段不在这条通道登记面。
- **Haxe 版扫描器与 python 版的 454 行写通道输出逐字节对齐是可行的，
  也应该对齐**：同判式同 skip 注释行的双实现 diff 为空（2026-11-25 实
  测），说明「python 管写、Haxe 补读+基类」的镜像分层没有行为漂移；
  以后改判式必须两侧同步改，diff 非空即漂移。

## 2026-11 · #64（cpp linux 启动冒烟：基址改写的三个落点）

- **cpp 的 xml.php config 链不经 CGI 出口类——改写必须在 flashvar 注入
  时就做完**：排查启动链 URL 时发现 config_url/config_data 走
  CmdLoadFile → LoadManager 的**裸 URLLoader**（LoadManager.hx:202-211），
  完全绕开 AndroidHttpRequest 的 send() 改写——android 能跑通全靠
  FlashVars.inject 里把 config 三件提前改成绝对地址。linux 分支照此同
  款接线（#elseif linux），别只改 CGI 出口就以为覆盖全链。防：新增
  cpp 目标的基址支持时，先按「谁发出这个 URL」把启动链全走一遍——
  裸 URLLoader/Loader 的 URL 来源（flashvar/Settings/运行时拼）决定
  改写在哪个落点。
- **`#if android` 与 `#if linux` 是互斥目标宏，不是嵌套**：openfl 构建
  linux 桌面时 android 宏未定义（反之亦然），`#elseif linux` 分支在
  android 上编译掉、在 linux 上启用——同一类的两个平台分支共存无
  冲突（AndroidHttpRequest.send 实测）。但 `#if cpp` 会同时命中两者
  （cpp 是 cpp 族的公共宏），要「只 linux 桌面」必须用 linux 而不是
  cpp。
- **haxelib 库名是 libhxcpp 不是 hxcpp**：hxcpp 4.x 在 NDK26/新工具链
  编不过，继任者改名 libhxcpp（6.0.0-rc.2，android.yml 已锁）；
  `haxelib list` 里也是 libhxcpp。冒烟脚本的环境检查按新名探。

## 2026-11 · #67（考证件进 test/：import.hx 的正用——反射目标类的强制入编）

- **测试经 `Type.resolveClass` 反射取的类，光放进 test/ 不等于进编译
  图——零编译期引用时类整体不存在，反射恒 null**：#67 的考证结论落点
  是纯 const 字符串类（test/Issue67TriageNotes.hx），验收测试用
  `Type.resolveClass("Issue67TriageNotes")` 取（write-tests 阶段类不
  存在，直接 import 会编译失败，只能反射）。implement 把类写出来后
  断言仍全红、报「实际文本:（空）」——Haxe 只编译从 main 可达的
  类型（src/shim/SymbolClass.hx:67 的 DCE 锚教训同病），`@:keep` 救
  不了整体不进产物（4.3.6 --interp 实测：`@:keep` 加类加字段、
  `-dce no`、`--macro Compiler.keep` 全部无效——类根本没被 type，
  keep 是 DCE 阶段的保险不是 typing 阶段的牵引）。解法：classpath
  根放 `import.hx` 写 `import Issue67TriageNotes;`——默认导入机制
  对每个编译单元生效（不受目录边界限制：main 在子目录同样生效），
  import 即构成 typing 牵引，类进编译图后反射可得。这是 import.hx
  的**正用**（#56 教训是遮蔽滥用：import 优先级压同包同名类型，
  制造永不编译的僵尸 stub；本条不遮蔽任何名字，只做牵引）。影响
  面自查规矩：放之前全仓 grep 确认 `-cp test` 只出现在 test.hxml
  （html5/cpp 生产编译不含 test/ classpath），否则牵引会泄漏进产物。
- **块注释里写 glob 形态（`decompiled/*/scripts/`）＝注释提前闭合**：
  `*/` 是结束符不看语境，`decompiled/<名>/scripts/` 这类写法才安全；
  编译器报 `Expected }` 且行号指在注释内部时先查这个。

## 2026-11 · #68（17 件无归属带代码 swf 加载链考证）

- **插件框架是「proxy 在宿主、载荷在外部 swf」两段式，两段要分开查引用**：
  plugin 三兄弟（MailPromotion/Promotions/Weekend）文件名在配置与反编译里零
  命中，但 main3 scripts/plugins/ 里 MailPromotionProxy/WeekendSalePluginProxy
  的 proxy 类**存在**——宿主侧挂载点活着不代表链路活：PluginManager.as:45
  纯配置驱动遍历，nc_addon.php plugins JSON 没有对应条目，proxy 永不实例化。
  考证「某插件 swf 有没有引用」必须三层都查：配置条目（nc_addon plugins
  JSON）→ 宿主 proxy 类（main3 scripts/plugins/）→ 文件名直接命中；只有
  第一层是承重墙。PromotionsPlugin 连 proxy 类都不存在，是更死的一档。
- **secondList 键的消费方可能在模块体内而不在宿主里——grep 范围必须覆盖
  所有已反编译 swf**：nc_addon secondList 是「键→URL」声明表，消费形态是
  `Settings.getSecondUrl("键名")`。freegift 键（nc_addon.php:289）在 main3
  宿主全树 grep 不到调用方，曾据此误判「死键+零消费方」——实际消费方在
  **gifts_v_11 模块体内**（FreeGiftView.as:299 getSecondUrl("freegift") +
  :300 requestClass 加载 FREE_BG="freegiftBg"，符号就在 freegift_v_5 里）：
  免费礼物模块的窗口背景素材经此键加载，是常驻活跃链路。教训两层：(1)
  宿主反射加载的外部模块（Utils.getClass 取类、类体在模块 swf 内）会把
  消费代码带出宿主 grep 范围，查「键有没有调用方」必须 grep **全部**
  decompiled/<swf>/scripts/ 而不只是 main3/happyfarm3 宿主；(2) 自己前序
  考证（#67 gifts）里就出现过的文件要优先纳入排查半径——漏掉自己引过的
  模块是最低级漏查。漂移核查仍要双向核（配置 v_6/部署 v_5 → 请求 404），
  但「键活文件死」与「死键+死文件」的定级结论形态完全不同：前者是活跃
  模块素材依赖（同 recall 口径建议立项），后者才可冻结。
- **同名线索跨端命中可能是伪命中，要读上下文再引**：Master2 FarmCommand.as
  的 `_recallTime` 看着像 recall 模块的牧场侧证据，读 :890-897 上下文是拍
  蚊子（killFly）ecode!=0 的重试计数器——变量名巧合。issue 原文引它作
  「recall 命中」是误引，考证的责任之一就是排除这种干扰线索并写明排除
  理由。防：grep 命中后必须读命中行的上下文语义，名字相似不等于同一功能。
- **协议注册在案 ≠ 客户端有调用方**：singleFes/houseKeeper 两件在 main3 有
  CMD_SINGLE_FES/CMD_HOUSE_KEEPER 常量定义 + ServerServices cmdMap 注册，
  但反编译全树除这两处外零命中——协议层是死注册（调用方已拆除）；houseKeeper
  更彻底：PHP 侧 cgi_farm_housekeeper.php mod 文件本身不存在。考证「零引用」
  时要把这种「残迹链」写明（注册行号 + 调用方缺位 + 后端 mod 缺位），
  否则下一个人会误以为链路活着。
- **配置驱动的活动/插件，「快照里走不到」与「链路死」要分开表态**：
  collecting 的窗口（expire 2050）对快照 serverTime 为真、但 gray 黄钻门
  把 uid1（vip='[]' → yellowstatus=0）挡在门外——链路本身完整活跃，只是
  快照帐户口径不走；这与 monthEnd 的「窗口过期+版本漂移双死」本质不同。
  活跃判定要分层：时间窗（serverTime 比对）/ 开关（gray、fairy、zhaohuiOpen）
  / 漂移（配置版本 vs 部署版本）/ 消费方存在性，逐层表态再合并结论。

## 2026-11 · #70（机器门收口：判式单源与门禁判式的两个形状坑）

- **门禁判式钉在 Haxe 半边、python 只做壳，不再养双实现**：#63 的
  DynWriteScan/scan_dyn_writes 双实现要「两侧同步改、输出逐字节对齐」地
  养着（改判式忘了另一半＝门禁与测试各说各话）；#70 起机器门定型为三层
  ——判式（纯逻辑，utest 钉死）+ *Run.hx 胶水（走目录/exit 码，DynWriteScanRun
  先例）+ python 壳（subprocess 拉起 haxe、透传退出码）。判式只有一份，
  python 半边改不了行为；haxe 侧编不过时门同样退非零（门跑不起来＝不放
  行，失败方向一致，不用特意区分）。
- **源码行级判式里，字符串遮罩必须先于剔 `//` 注释、且要与原文等长**：
  先剔注释会把 URL 字面量（"http://x"）里的 `//` 当注释起点，截掉后面的
  真代码——这种顺序错造成的是**漏报**不是误报，门禁静默放行，比误报危险
  得多。等长遮罩（字符串内容逐字符换空白、转义对占两格）让截断位可以在
  遮罩前/后文本上互换使用（#70 的条件 4「遮罩前逐字短语」就靠它）。
- **「非标识符边界」不能当 throw 语句位的判据，得用白名单**：doc 注释/
  散文里 `` `throw "not implemented"` `` 的反引号引用形态，「throw 前是
  任意非标识符字符」的宽判式会把它当真 stub（误伤面大于捕获面——正常
  叙事注释就写不了这个惯用语了）。白名单（行首/空白/;{}()=）钉死「语句
  位」的枚举语义；宁可漏掉未来某种怪异前缀，不可误伤文档（#70 的
  test_no_hit_idiom_quoted_in_doc_comment 锚点）。

## 2026-11 · #70 收尾（接线交付物 BLOCKED：两层保护与容器解释器名）

- **「X 对 agent 可写」不能只对 pipeline yaml 的 protected 清单断言——
  阶段合同另有一层硬编码保护**：issue #70 写「pipeline.yaml 的 checks 行
  是 agent 可写」，四份流水线 yaml（pipeline/chore/plan/spec）的
  protected 清单确实都不含 `.orchestrator/`（配置层核实无误）；但编排器
  运行时组装进每个 agent 阶段提示词的 Rules 节又硬编码保护
  `.orchestrator/`、`.claude/`、`.mcp.json`，并声明「违反的 attempt 在
  一切开始前被拒」——attempt 1 的手册页把「受保护路径」写成了无出处断言
  被 review 驳回（review 只看得到 yaml 层），而按 issue 授权直接改 yaml
  又会撞合同层。两层冲突时合同层赢：接线交付物以 BLOCKED 收场，由所有者
  裁决——**已裁决落地：2026-11-26 人直接把接线写进 main（commit
  `f830e635`，suites 注释里记了这段），两门在 write-tests/implement 的
  verify 生效，无需再动 pipeline.yaml**。防：
  断言可写性前先看自己 prompt 的 Rules 节（每个 agent 都有一份）；合同层
  与配置层打架时不静默改判归属，显式抛给所有者。
- **给人和 CI 写的命令行要用容器里真实存在的解释器名**：接线片段照 issue
  原文写 `python tools/scan_test_stubs.py`，agent 容器只有
  `/usr/bin/python3`（`python` → command not found），人照片段接线 verify
  直接 127（review round 1 驳回点之一）。防：片段/文档里给人和 CI 的
  可执行命令一律 `python3`；python 壳 docstring 的「容器无 `python`
  别名」注记是事实出处。

## 2026-11 · #83（swf-inventory 归并：JSON 逐字搬运不能过 parse）

- **「逐字保留」契约束不了 haxe.Json 的 round-trip**：`Json.parse` 把数字
  字面归一（`25.0`→`25`、eval 上 Int/Float 各自进坑），parse 后 stringify
  出来的不是原文。凡是「旧文件里的值子串逐字搬进新文件」的判式（手写增
  补保留、JSON 配置的热补丁合并），值一律走**位置扫描**从原文截取，
  parse 只做形状校验——SwfInventoryMerge 的 PosScanner 模式（实文件
  6290 条零 diff + 幂等验证过）。防：写这类判式前先问「值里有没有可能
  出现 25.0/1e3/前导零之外的字面形态」，有就不能过 parse。
- **typedef 不能写在类体里**（`Expected }` 编译错——模块内私类型提到
  文件顶层、标 `private typedef`）；**动态花括号键名在对象字面量里不存
  在**（`{keys: …}` 逐字段构造 typedef 时字段名是写死的，构造数据驱动
  的键集用 Map）。

## 2026-11 · #94（T2/T3 门禁接线）

- **两闸的 `--self-check` 会把自检文本写进 `--out` 缺省路径——就是全量
  报告路径**（TimelineGate.mjs/RenderGate.mjs 的 self-check 分支与全量分支
  共用 outFile）。先自检再全量还好（全量覆盖回来），反过来跑自检会把
  export/*/report.txt 顶成 8 行自检文本——wrapper 判定读的是全量报告，
  读到的就是错位内容。防：凡在接线里跑 `--self-check`，一律显式
  `--out export/*/self-check.txt` 分流（tools/ci-gates.sh 就这么写的）；
  裸跑自检前想清楚 report.txt 要不要留。
- **两闸全量对拍不能用 `A && B` 串**：先红那闸的非零码会短路掉另一闸——
  「一个闸的基建错不该把另一个闸的结果埋掉」在 bash 侧的对应物就是逐个
  跑、逐个采 `$?`（ci-gates.sh）；判定侧的对应物在
  tools/tools/CiGatesVerdict.judge（两闸状态行恒在场，契约测试钉死）。
- **把 CJK 行形解析写进 Haxe 时锚点只用 ASCII 段**（`asset=`、空格、`|`）：
  多字节字面量的 `.length` 做偏移在 cpp（UTF-8 计位）上会错位——eval
  测试绿不代表别处能跑（#37 null-Int 同族）。本仓库这套判定类只上 eval
  （test.hxml --interp + `haxe --run`），但锚点纪律顺手就有，别给未来
  搬目标的人埋雷（CiGatesVerdict.assetOf 的写法）。

## 2026-11 · #86（牧场私有底座库：LipiUI 充真身 + 第三方库/Flex 资产类）

- **AS3 的 private 方法不进继承虚表，Haxe 的进**——这是两语言私有语义
  最阴的差异，LipiPanel.init 实踩：AS3 里 LipiPanel 私有 init(Rectangle)
  与 mc 窗口族自立的零参 public init()（WindowLayer 首开钩子）同名无
  冲突；Haxe 里私有方法**照样虚拟派发**（eval 实证：父类构造器
  `this.init()` 落进子类覆写——PostWindow.init 在 width/windowName 赋值
  前的构造期误跑、首开再跑一遍，双重建子件）。且 Haxe private 不豁免
  override 检查：子类同名不同签名直接编译红（cpp typer 扫描的
  `overrides parent class with different or incomplete type` 现形——eval
  倒是能编过，因为……其实 eval 也红，只是该片窗口链此前全 stub 没充
  真身不触发）。等价方案：本体搬进**无原版成员同名**的私有助手
  （initPanel），构造器改调助手（永不覆写 = AS3 静态绑定）；原方法名
  留委托壳，覆写链签名强制对齐（调用方全零参时加默认形参即不可见）。
  防：翻译遇到「父类 private 方法 + 子类族另有同名方法」时，先查父类
  构造器/内部调用点——有就必踩，照 initPanel 模式处理并写 PORT-NOTE。
- **eval 的 Dynamic `<` 比较不做数值转换**（AS3 做）：`"" < 1` 在 AS3
  是 true（Number("")==0），eval 恒 false——NumbericStepper 的空串
  clamp-to-min 分支直接掉线（单测实证）。含 `*` 形参参与大小比较的
  翻译，比较旁路一个 AS3 Number() 转换语义的助手（compareNumber：
  ""→0、非数值串→NaN、Bool→0/1）。`Math.isNaN("")` 同样 eval true /
  AS3 false——AS3 isNaN 先 Number 转换，shim.As3.isNaN 已收。
- **ByteArray endian 不钉就错**：AS3 缺省 BIG_ENDIAN，openfl 非 flash
  目标随系统序（x86/eval 小端）——SHA1 的 readInt/writeInt 哈希全错
  之前没有任何编译/测试警报。凡 ByteArray 多字节读写（哈希/编码/协议
  全家），构造点显式 `endian = Endian.BIG_ENDIAN`。
- **int 字面量超 positive-int 域的写负值等价**（2400959708 →
  -1894007588，Int32 环绕）——MD5.hx 既有先例，SHA1 同套常量又踩一遍；
  哈夫曼/哈希/加密族翻译时先扫一遍十进制大字面量。

## 2026-11 · #87（牧场网络与数据层）

- **AVM2 的 super 调用静态绑定，openfl/Haxe 的 super.addChild 会再虚拟
  派发**——LipiPanel.initPanel 实踩：`super.addChild(_contentPane)` 在
  AVM2 直进 DisplayObjectContainer 原生实现；openfl 9.5.2 的 addChild
  方法体是一行 `addChildAt(child, numChildren)` **虚拟**调用，Haxe
  super 只上溯方法体、this 不变——重派进本类 addChildAt 覆写（
  LipiContainer 系重定向进 _contentPane）→ `_contentPane` 自加，构造即
  抛 Error #2024，`new LipiPanel()` 裸构造都活不了。修法
  `super.addChildAt(x, super.numChildren)`：super.addChildAt 直进父类
  方法体不再二次派发（eval 探针实证），索引取 super.numChildren（本类
  get_numChildren 覆写已重定向成 _contentPane 的，不能用）。防：翻译
  「覆写了 addChild/addChildAt 的容器类」里的 super.addChild 一律改写；
  已实证未排的同构地雷：LipiContainer.hx:148/157/161/386（probe：
  `new LipiContainer()` 同样抛 #2024）。
- **FFDec 输出隐藏 int 槽位的隐式强转，期望值的类型语义以字节码为准**：
  HList.setChildPosition 的 `_loc1_:int`——center 公式
  `(100-119)/2 = -9.5` 在 FFDec 文本里像 float 运算，但 ABC 字节码在
  OpDiv 后紧跟 OToInt（convert_i，ToInt32 向零截断）才 OSetReg(1)，
  落 **-9**；循环累加 `+width+gap` 同样 OToInt（三处实证）。write-tests
  按 FFDec 文本写了 -9.5/30.5/70.5 期望，与原版行为矛盾。防：凡是
  `var x:int` 接收算术结果的反编译行，浮点期望值都要怀疑——用
  tools/DumpAbcMethod.hx retarget 目标类直读字节码（#20/#42 先例），
  OToInt/OToNumber 的位置才是类型真相。
- **Type.createEmptyInstance 不跑字段初始化器**（FarmLiteTest 早有
  「先归位」注释同款认知，#87 再实证）：`var count:Int = 0` 的 0 不落，
  读出 null，`count++` 掷 `Invalid operation: null + 1`（eval）。测试
  替身（support/Recording*）的计数器语义要活过空实例构造，只能写
  (get,set) 属性 + Null backing 惰性归零——write-tests 期漏此形态的
  替身对 implement 是不可修的死结（test/ append-only），属测试侧缺陷。
- **`haxe test.hxml` 全绿依赖测试构造顺序的别当缺陷修**：AppHelperTest
  单跑报 "Cannot call null"——FRequest.as:153 原版就不守卫地调
  CommonData.getKey 动态函数槽（生产启动链先赋值）；全套件里前序测试
  赋过值所以绿。 faithful 翻译就该这样，别加守卫。

## 2026-11 · #88（牧场命令分派层：mc.control 8 类）

- **`As3.arrayIndex` 只认 uint 字符串键，普通字符串键的对象访问用它恒返
  null**：`requestTime["type"]`（requestTime 是 Object 不是数组）误译成
  `As3.arrayIndex(requestTime, "type")`——arrayIndex 内部校验 uint 键形，
  "type" 不合直接返 null，下游 Null Access（FarmCommand.requestNum 实踩，
  eval 才现形）。AS3 的 `obj["任意键"]` 动态属性访问等价物是
  `Reflect.field`，arrayIndex 专为「"0"/"1"… 数字串下标」的数组/向量
  语义。防：翻译 `x["key"]` 时先问键是不是纯数字串——不是就 Reflect.field；
  scan 时代码里 arrayIndex 第二参是非数字字面量的必错。
- **eval 无 stage 也无素材应用域，浮窗素材链全线缺位**：`Assets.getMovieClip`
  取 FloatingWindowBg（Master2 自导出符号）在 eval 返 null，`addChild(null)`
  抛 Error #2007；PopUpManager 的 `_stage`（FarmStage 启动链注入）在 eval
  恒缺，addPopUp/removePopUp 在 stage 链上抛 "field access on null"。生产
  两者恒在、原版也不判空——**忠于原版的翻译在 eval 就是会炸**。处置：
  素材消费点加 null 闸标 PORT-NOTE（生产路径逐字不变）；stage 探测归
  `shim.PopupHost.available`（`Lib.current.stage != null`），调用方按
  可用性走原逻辑或跳过纯视觉弹出——探测不进 PopUpManager 本体（共享
  真身，原版无 null-stage 概念）。防：翻译「素材 + stage 假定链」类
  视觉代码时先想 eval 跑不跑得到；测试要触达这类代码就得接受降级闸。
- **MainData.animalData setter 按 serial 重键（字节码实证），fixture 按
  位置摆就是错**：setter 把应答数组按每项 serial 重键进 40 槽 null 预填
  数组，槽位=serial；生产 mync.php 保证 serial=($key+1) 即 serial==槽位，
  FarmCommand 按下标读才咬合。write-tests 一批 fixture 写
  `md.animalData=[null,{serial:11/42,…}]` 想占下标 1——重键后动物落
  11/42 槽、下标 1 是 null，命令正确按原版下标读自然拿不到。防：给
  animalData 写 fixture 时 serial 必须等于预期槽位；凡「setter 有重键/
  重排逻辑」的模型，fixture 不能绕过 setter 的键控语义按字面位置摆。
- **AS3 sortOn(NUMERIC) 文档明示不稳定，相等键序原版就不保证**：eval 的
  Array.sort 对相等键**反转**——测试若对相等 sortIndex 的元素断言稳定
  顺序，是过度规定原版不保证的行为（write-tests 的 appendActivityItems
  两件同 tId 即此）。防：翻译/测试遇 sortOn 先查比较键是否可能相等；
  测试断言要么用全异键，要么只断言集合内容不断言相等键的相对序。
- **eval/js 的 Reflect 读访问器（get/set 属性）恒 null，只看得见物理字段**
  ——lessons #8 已记，#88 在 CommonEvent.data 上又踩一遍：测试
  `Reflect.field(e,"data")` 读 getter 返 null，而直接类型化 `e.data`
  正常。McCommandEnv.hx 自身文档就写着这条限制。防：测试断言事件 data
  一律类型化接收 `(e:CommonEvent).data` 或 cast，别走 Reflect.field；
  write-tests 阶段选读法时先翻 lessons #8。
- **cgi_feed_food.php 的应答形状按 type 分：type-0 有 direction、type-1
  恒有 alert（:66/:105）**——客户端 `or(alert,direction)` 取浮窗文案依赖
  生产两键必居其一；fixture 两键皆缺时 floatWindow(null) 崩溃是忠于原版
  的行为，不是实现 bug。防：写 CGI 应答 fixture 先从对应 PHP 的 echo 行
  抄全键集，别只抄自己要断言的那几个键。

## 2026-11 · #89（牧场商店窗族）

- **AS3 `var _loc2_:Object` 收的是模型单例时，Haxe 直译 Dynamic 会丢
  getter 通道——收型为真类才是忠实翻法**：ShopSeedTile.checkAnimal 的
  `_loc2_ = MData.getInstance().mainData` 直译 `var _loc2_:Dynamic` 后
  `_loc2_.host` 在 eval 读回 null（probe 实证：类型化访问 TObject、
  Dynamic 裸读 TNull、Reflect.field null、`Reflect.callMethod(md,
  Reflect.field(md,"get_host"),[])` 正常）——AVM 的 Object 是动态全见，
  getter 也在其中；Haxe eval 的 Dynamic 裸读只走物理字段表（lessons
  #8/#88 的测试侧同型坑，这次咬在**产品代码**里："Invalid operation:
  null + 2" 浮在 getAnimalNum 深处，离真正断点三层调用）。防：AS3
  `Object` 接收者的下游访问若命中 `(get,set)` 属性，接收者收型为真类
  （`var _loc2_:MainData`）走编译期属性通道——AVM 语义不变（动态派发
  在真类上同样落 getter），这不是「收型改进」是忠实等价。
- **`As3.parseFloat` 不存在**——解析前缀数值用 `As3.floatOf`（parse-
  prefix-numeric 语义内建）、前缀整数用 `As3.parseInt`；写翻译时别按
  AS3 肌记忆造 API 名，先翻 shim/As3.hx 真面。
- **新资产入库后必须当轮跑 render-gate 基线子集重建，漏跑=CI web-build 红**
  ——#89 attempt 1 入了 61 件新资产（59 叫声 + farmui2/commonui 两宿主库）
  一件基线都没采，CI 红在「缺基线」几百笔 + 「libraries.xml 没有行」30 笔。
  render-gate.md「全清单现状」节早写着这句（#58 RedUp 先例），attempt 1
  没读。防：凡动了 assets/legacy-assets.txt 的片，收工前本地
  `node tools/RenderGate.mjs --update-baseline --only <新资产子串>`（可
  多次分段）+ `bash tools/ci-gates.sh` 全量过一遍——后者两分钟，直接
  告诉你 CI 会不会红，比等 CI 往返快一个量级。
- **库 id 撞名不是「偏差候选」是当场要修的登记错误**：#89 attempt 1 把
  跨声道撞名（sound/animal/1/s1001 与 2/s1001）按文件名原形登记、注释
  里写「后声明覆盖先声明，deviations 候选」——这不是可容忍偏差，是
  loader 必命中错误库的确定性 bug（且 2/ 声道整列 29 件漏登 libraries.xml，
  render-gate 反查一条条报「错误」）。diy/board 的 board_ 前缀消歧先例
  就在同一个文件里，照先例立 snd1_/snd2_ 前缀（libraries.xml 与
  LocalSwfLoader.libraryIdForUrl 同 commit 两侧一起改）才是正解。防：
  入库前先看同清单里有没有同文件名资产；有撞名当场立前缀规则，不挂
  「待裁决」——裁决流只管行为偏差，不管登记层面的确定性错误。
- **`new Loader()` 直译远程 swf 加载 = 运行期 404**：CLAUDE.md 写明
  「Loader.load() 远程 swf 统一走 Assets.getLibrary()，映射只写在
  mcloader 对应的加载器类里」——#89 的 ShopSeedWindow 叫声加载直译
  裸 Loader，html5 上必走网络 404（CI 冒烟测不到这条交互路径，本地
  编译也不报错，纯靠审查/门禁才发现）。防：翻译遇 `new Loader()` +
  `load(new URLRequest(…swf))` 先查 shim.LocalSwfLoader 的映射是否覆盖
  该 URL 族；覆盖不到的按 PORT-NOTE(load-swf) 换 LocalSwfLoader 并在
  libraries.xml 把对应资产入库。
- **探针 stdout 大 JSON 的截尾不是「老教训已修」——`writeSync` 单发照样短写**：
  #89 两次 attempt 的 CI web-build 红在同一处——farmui2_v_44 T3 探针
  「stdout 末行不是 JSON（exit=1）」，detail 整段是被截断 JSON 尾部的库日志
  噪音（「btn is not defined」复读），真因一字没有。本地 20 核容器 10/10
  复现不出，CI 2-4 核必现——环境相关的 stdout 截尾。实证：① TimelineProbe
  的 println 一直是 `process.stdout.write`（#57 给 RenderProbe 修过的同一个
  坑，T3 侧从没跟进）；② 就算换成 `fs.writeSync(1, …)` 单发也不够——POSIX
  管道 write 不保证全量，实测 reader 早退时 1MB 只落 219KB，返回值必须看。
  防：大 payload 落 stdout 一律 `Buffer.from` + 按**字节**偏移 writeSync
  循环到写完（串里有中文时字符下标切片会错位，EPIPE/EBADF 别再试——读者
  已走，死循环只会挂着）；库日志刷屏的同款重复行去重为「（本行同款共 N
  次）」原位一条，别把体积喂大（farmui2 从 ~162KB 压到 ~60KB）。排查线索
  反向：gate 错误 detail 里若全是库日志堆栈、没有「异常:」「Error:」
  开头的真因，先怀疑 stdout 截尾而不是探针逻辑。

## 2026-11 · #90（牧场仓库/装饰/升级/任务窗族）

- **LipiContainer 也有 super.addChild 自加地雷——凡覆写 addChild/
  addChildAt 的显示容器类，内部自装配必须 super.addChildAt(child,
  super.numChildren)**：#87 在 LipiPanel 排过的同一颗雷，#90 在
  LipiContainer 又炸（DiyTile 族真构造链全灭——`new LipiTile2()` 即
  Error #2024）。openfl 9.5.2 `addChild` 方法体是一行
  `addChildAt(child, numChildren)` 虚拟调用，Haxe super 只上溯方法体
  this 不变，虚拟派发落回本类 addChildAt 覆写（重定向进 _contentPane）
  ——init 第一句就成 `_contentPane.addChildAt(_contentPane,…)` 自加。
  修法与 LipiPanel.hx:99-114 同型：`super.addChildAt(child,
  super.numChildren)`——索引必须取 **super**.numChildren（本类
  get_numChildren 覆写已重定向成 _contentPane.numChildren，用错即偏）。
  防：翻译任何 AS3 显示容器类时先查它有没有覆写 addChild 族——有，
  则原文里所有 `super.addChild(x)` 都必须按上式改写并挂 PORT-NOTE；
  改完用真空探针 `new X()` 裸构造验证不抛 #2024。
- **`const` 译成实例 final = 真空测试必崩——CLAUDE.md 的
  「const → static final」是硬性规则不是风格建议**：MyDiy 的
  `private const _height:Number = 175` 初版按实例 final 译，
  Type.createEmptyInstance 真空壳跳过字段初始化器读回 null，
  `Math.ceil(len/2)*null` 抛 Invalid operation。AS3 const 本就不再
  赋值，static final 语义完全等价且真空实例可读——没有例外情况。
- **eval 解释器里 Dynamic 接收者读 openfl 真属性（x/y/width…）也恒
  null——不只是 get/set 访问器**：probe 实证 HouseIcon1 实例 x=53
  写入后，`icon.x`（icon 是 Dynamic 型变量）读回 null、
  `Reflect.field(icon,"x")` 也是 null、`cast(icon,Sprite).x` 才读回
  53——x/y 在 openfl 是 (get,set) 访问器不是物理字段，与 data/
  confirmFn 同族。write-tests 用 Dynamic 变量接显示对象再裸读属性的
  断言形态对任何实现都不可过（SeedItemRenderTest:116-117/
  LevelAndExperienceTest:80-81 中招）。实现侧的正确姿势不变：写入走
  类型化通道（cast 后写或类型化局部变量），测试能不能读到是测试
  驱动设计问题。
- **write-tests 的「s.parent == 窗」断言与 LipiPanel 内容区重定向
  结构性矛盾**：Task 基窗 init 的 `this.addChild(缓存件)` 走
  LipiPanel.addChild 覆写重定向进 _contentPane——原版 AS3 即如此
  （LipiPanel.as:366-374 原文照在），s.parent 在原版也是
  contentPane 不是窗本体。write-tests 若按「件进显示树」的字面理解
  钉 `s.parent == t`，对逐字译文恒假——这类「父级同一性」断言必须
  改钉 numChildren/getChildAt 通道（两族都已重定向、语义可对拍）
  或 contentPane 居间性。
- **探针驱动与 utest 套件的崩溃形态可以完全不同——探针挂起不代表
  套件也挂**：#90 排查 LevelUpModuleTest 时，裸探针里跑同驱动在
  eval 直接挂死（RSLLoader 网络链无事件循环），utest 套件里同代码
  是秒级 Null Access——解释器状态、模块初始化序、事件泵全都不同。
  排查测试失败就在测试套件里排（haxe test.hxml 的报错行已经够
  定位），别为探针里的二阶现象改产品代码。
- **`new Loader()` 加载 jpg/png 图片不走 LocalSwfLoader**：
  DenShedItemRender 的窝棚升级图是 farm/diy/ 下的 jpg/png——
  LocalSwfLoader 的映射面是 swf 资产库（CLAUDE.md「Loader.load()
  远程 swf」条的适用面），图片加载直译裸 Loader 是对的。判据：
  URL 尾坠 .swf 才考虑 LocalSwfLoader；eval 侧的 load 崩溃用
  `Lib.current.loaderInfo != null` 闸退化（HunterItem.hx 先例）。

## 2026-11 · #91（牧场动物与地块 + 科研所族）

- **eval 的 Array\<Dynamic\> 元素经 Dynamic 接收者读「属性存取器」
  恒 null——#90 的 Reflect 抹平条延伸到了方法分派面**：AnimalManager
  原文 `this._animals[i].data`（数组类型 Array\<Dynamic\>，元素直链
  读取）在 eval 全部返 null——data 是 Animal 的 (get,set) 存取器，
  Dynamic 通道拿不到方法分派；同数组 typed 直读（`var a:Animal =
  arr[i]`）正常。#90 条说的是 x/y/width 等 openfl 真属性，本条确认
  **自定义类的存取器同病**。分流：逐元素先 `cast arr[i]` 入类型化
  槽位再读写（onTimer/animals setter/查表环全部此法）——AS3 里
  这些数组本来只装一种类型，零行为差；cpp 上裸 Dynamic 写本就
  违禁，类型化顺带合规。翻译「数组元素裸链读写」一律先想这条。
- **As3.toFixed 的 digits==0 曾全量 +1——shim 边缘分支要靠档位
  边界测试喂出来**：旧实现小数段进位判 `fracStr.length > digits`
  在 digits==0 时恒真（空小数段补位后 "0" 长度 1 > 0），任何
  toFixed(x, 0) 多 +1（AnimalManager.getTime "1分钟"→"2分钟"、
  "9分钟"→"10分钟"）。digits>=1 的消费方（ShopTinWindow 折价链）
  全正常所以潜伏三轮没炸——**shim 函数的每个 digits 档位都要有
  边界样本**（0/1/多、.5 中值、.999 进位），getTime 测试是首个
  digits=0 消费方即现形。修复：digits==0 走专用通道直返整数。
- **cpp typer 的 filters 类型收编**：`MainData.rollOverFilter` 原文
  类型 Array（译作 Array\<Dynamic\>），`DisplayObject.filters` 要
  Array\<BitmapFilter\>——cpp typer 静态目标不收 Dynamic 数组，
  eval/html5 全绿照炸。元素本来就是 GlowFilter/ColorMatrixFilter
  真滤镜（MainData.as:353-362），`cast MainData.rollOverFilter`
  收编零行为差。牧场族 onMouseOver 的 rollOverFilter 赋值点
  （Hunter/GrassCutter/Pasturelands/ProductContainer/InsectScene）
  全是同一形态——翻一处查一族。
- **MData/MainData 属性读经 Dynamic 接收者 eval 恒 null——单例
  数据中枢的类型化读位不是「顺手优化」是语义等价通道**：
  ResearchAnimalWin 原文 `var _loc1_:Object = MData.getInstance().
  mainData; _loc1_.host`——AS3 Object 动态分派照常命中属性
  getter；Haxe Dynamic 接收者读经反射，eval 上私有 get_host 不在
  实例字段表**返 null**（probe 实测：host.exp 全 null → 可买数
  推算的等级闸恒触发、四个测试全挂）。`_loc1_:MainData` 类型化
  后 `_loc1_.host` 编译期解析属性存取器正常取读
  （ShopSeedWindow.hx:552 同款先例）。与 #90/#91 数组元素条同族
  但形态更隐蔽：数组条是「元素直链」，本条是「原文就写 Object
  型局部变量」——AS3 的 Object 动态分派语义在 Haxe 没有对应物，
  翻 `var x:Object = <单例>` 一律落单例真类型。
- **createEmptyInstance 真空实例的 width/height 是 null 不是
  0/100——LipiUIComponent 的 `_width=100` 初始化器与窗 ctor 的
  `width=510` 双双跳过**：initBuyNumber 的
  `this.width - this.errorText.width` 在 eval 抛
  `Invalid operation: null - 34`（errorText 有实测宽 34、
  this.width 是 null）。懒回填要用**生产 ctor 值**（510）不是
  字段初始化器值（100）——生产路径 ctor 必覆写初始化器，回填
  的是「 ctor 必写」语义；null 判须 Dynamic 读经
  （`var probe:Dynamic = this.width`）避开 cpp 的 Float==null
  编译红。所有继承 LipiPanel/LipiUIComponent 的窗族真空驱动
  共享此坑——凡窗内算术碰 this.width/height 都要查。
- **serverTime 漂移让 1 秒余量的锚点 fixture 结构性抖动——同一驱动
  连跑成败交替，不是实现 bug**：CommonData.serverTime 的 getter 是
  漂移钟（锚值 + getTimer 真实流逝，CommonData.hx:153-159）——
  write-tests 的 `endtime = 1700000000±1` 余量 fixture 在 resetStatics
  重锚与断言读取之间跨过 1 秒真实边界即翻转（canGetDenAnimal
  future_false、useHourGlass lastTime 1800↔1799——#91 implement
  实测连跑 7 次 3 绿 4 红交替）。判定：失败的 expected/actual
  **差值恒为 1 秒**（1800 vs 1799）或边界布尔翻转即此族——实现
  无涉，别为它改产品代码；write-tests 期该用宽余量（±120 秒级）
  或冻结钟。跑门禁断言前连跑 2-3 次取交集。
  **修法落实（#91 write-tests visit 4 实证补记）**：冻结钟**做不
  到**——setter 的 ±1 同值守卫挡重锚、但 bump+写回强制重锚后
  getter 的 `floor(getTimer/1000)-_clientTime` 差仍随真实秒单
  调走（probe 实证重锚 2 秒后读回仍 +2），「冻结」只能冻结锚
  的基线不能冻结流逝项；唯一正解是宽余量——布尔判式 fixture
  用 ±120 秒级（未到期 serverTime+120、已到期 serverTime-120，
  相等边界的语义钉点由恰等值用例独担），差值断言（lastTime =
  endtime-serverTime 类）改区间钉（理想值为上界、下界减 120—
  —漂移只向上收不反向，写错公式必落区间外）。另：utest 的
  setup/teardown 里 throw 会**挂死整个 runner**（不会报红只会
  无输出卡死）——想在 setup 加锚点自检的别做，自检落空成死
  锁比抖动更难查。

## 2026-11 · #107（scale9Grid 皮肤符号九宫格渲染补偿）

- **openfl `BitmapData.draw(obj)` 不带矩阵时把被绘对象自身的变换求逆
  摘掉——直 draw 拉伸后的剪辑量到的不是真实渲染**：探针对照实证
  （plainRect scaleX=2 与不缩放 extent 完全相同）：draw 内部
  `transform.copyFrom(source.__renderTransform); transform.invert()`
  把对象自身 scale 中和掉，量到的恒是「素材天然尺寸的世界」。后果
  两面：①量测陷阱——想量「对象在父级空间里的真实合成」（scale9
  重铺、子件定位），必须把对象**包进一个恒等父级 Sprite 再 draw 父级**，
  摘掉的是父级恒等变换、对象自身 scale 照常作用（与真实舞台渲染同
  语义）；②正好可用——想拿「素材天然尺寸」的栅格（Scale9Skin 切片
  素材化），直 draw 对象即得，与对象当前 scale 无关。timeline 摆放
  带 authoring scale 的符号两义都在这一条上。
- **openfl 的 scale9 渲染链三通道全坏且坏法不同，别试图修通其中一
  条**：CanvasGraphics 顶点重映射本身数学正确，但 backing 画布分配
  尺寸按父级变换不含自身 scale（Graphics.__update）先裁一刀，
  BitmapData.draw 通道合成矩阵再对对象自身 scale 双重求逆——探针
  实测 PanelSkin 拉伸 320×240 内容缩到 230×156、拉越大缩越小。
  haxelib 库不能改，正解是 shim 层整体绕开（置 null scale9Grid +
  自实现九宫格重铺，见 assets.md ⑥）。教训：openfl 渲染链出问题时
  先想「shim 层替换语义」而不是「修补链上的一环」——链是库的，
  语义是自己的。
- **openfl 广播事件（ENTER_FRAME/RENDER）对不在舞台上的对象也派
  发**（Stage.hx __broadcastEvent 的 `dispatcher.stage == null` 分支）
  ——与 Flash 不同（Flash 只派舞台上/显式监听 stage 的对象）。可用
  性：构造期（还没上树）的实例监听 ENTER_FRAME 也能收帧，尺寸写
  在第一帧渲染前即收敛，不用等 ADDED_TO_STAGE。同族事实：广播数组
  跨对象按**注册序**派发，priority 排序只在同一 dispatcher 内生效
  ——要晚于别人的 stage RENDER 监听（qui delayCall 族）必须挂在
  **stage 本身**上配 priority，挂在实例上的 RENDER 监听序不可控。

## 2026-11 · #92（牧场场景装配与工具/背包条）

- **openfl `filters` 的 cpp 数组不变性——`Array<Dynamic>` 滤镜表赋值
  eval 全绿、cpp typer 必红**：`x.filters = rollOverFilter`
  （rollOverFilter: Array<Dynamic>）在 eval/html5 无任何动静，cpp 上
  `want Array<BitmapFilter> have Array<Dynamic>` 编译错（#92 BBScene/
  InsectScene 3 处，scan_cpp_typer 当场抓出）。修法只在赋值点加
  `cast`（`x.filters = cast arr`），**不改数组声明类型**——AS3
  Array 异质语义要保（滤镜表声明是原文形态）。同类隐患：
  openfl 一切 `Array<BitmapFilter>` 形参/属性位置接 Dynamic 数组。
- **scan_dyn_writes 的命中要按「文件级变量名碰撞」过滤再估工作
  量**：扫描器按文件全局收集 Dynamic 变量名——同名 `_loc2_`/
  `_loc3_` 在文件内任一函数是 Dynamic 来源（`var x:Dynamic` 或
  Reflect.field 赋值），**其他函数里同名类型确定局部的写也命中**。
  #92 新片 25 处命中逐一核对接收者声明行后**全部是误报**（接收者
  是 Sprite/ResearchModel/WindowEvent/TipEvent/FarmOperateFloating
  类型，写的是真访问器）。triage 方法：先取命中行的函数内
  `var _locN_:` 声明，类型确定即过；别按命中数量估修复量，也
  别为了降噪改 `_loc` 命名（逐字对应优先）。
- **`obj["key"]` 裸写下标在 cpp 直接编译红**（Dynamic 字符串键
  下标，`String should be Int`）——InsectScene killInsect 一处漏
  写 `insectExp["addExp"]` 被抓。数据对象键访问**读写**都走
  Reflect.field/setField（原文点取 `flyData.num` 形态在 cpp 上是
  Reflect 运行期读没问题、但括号下标是编译期就拒）。
- **MouseEvent 派发要求实例 `__transform` 非 null**：openfl 的
  DisplayObject.dispatchEvent 在调监听**之前**用
  `__getRenderTransform` 算 stageX/stageY——Type.createEmptyInstance
  造的实例跳过构造与字段初始化器，`__transform` 恒 null，派发
  任何 MouseEvent 必崩 "field access on null"（崩溃点在
  DisplayObjectContainer.__update，与实现代码无关）。测试 fixture
  必须 `Reflect.setField(obj, "__transform", new Matrix())` 注入
  （ToolsPackTest 先例）；漏注入的测试修不了——不是实现侧问题。

## 2026-12 · #93（牧场入口与主界面片）

- **AS3 零参数监听签名在 cpp typer 下编不过，须补形参**：原版
  `addEventListener(MouseEvent.MOUSE_OVER, onMouseOver)` 配
  `function onMouseOver() : void`（无参）合法——AVM2 派发照传事件
  对象、零参函数直接忽略。Haxe 函数类型严格：`() -> Void` 不能当
  `MouseEvent -> Void` 用，eval/html5 的 EventDispatcher 调用点类型
  宽松能混过，**cpp 全量 include 扫描当场红**（#93 Master2.
  onMouseOver 一处）。修法：补 `param1:MouseEvent = null` 形参
  （不用它），行为完全等价。防：翻译无参监听器一律补形参，别等扫描。
- **int 字段/访问器收 Number 算术结果要 intOf——除法结果是 Number
  这条最容易漏**：`expBar.percent = (exp-lo)/(hi-lo)*100`——percent
  是 `int` 存储（ExpBar.as:18），AS3 赋值隐式截断；Haxe eval/html5
  Dynamic 通道混过、cpp 编译红 `Float should be Int`（#93 FriendInfo/
  PersonInfo 两处，scan_cpp_typer 当场抓）。属 #18「int 收 Number
  要显式截断」一族，但触发面更宽：**任何向 int 类型属性/字段/形参
  写含除法或浮点字面量的表达式**都算（Point.x→startX、localToGlobal
  坐标、占比换算）。防：cpp 扫描的红别只修报错行——同文件同形态
  一并核。
- **签名面 stub 普查别只搜 "not implemented"**：#93 收尾复核发现
  WindowLayer(478 行原文)/HeadBar/HeadToolBar/ScrollBar 四个签名面
  stub 漏网——它们的头注释写「真身待译」但**代码里没有 throw
  "not implemented"**，纯文本扫描零命中。普查口径：spec 类逐一对
  src 文件比**行数比率**（hx 行数 < 原文 loc × 0.35 且原文 >40 行
  即疑似 stub）+ 头注释「stub/待译/签名面」关键词双通道。防：模块
  收尾的齐套核查用比率法，文本法只当辅助。
- **eval 目标 ByteArray.writeUTFBytes/writeBytes 写不进数据（blit
  路径全零）**：probe 实证——`writeUTFBytes("Hello")` 得 5 字节全零
  （ASCII 也零），writeByte 逐字节写完好；html5/cpp 上两路语义相同
  无此坑。Base64Encoder/MD5/LipiUtil/VersionUtil_versionXml 凡走
  writeUTFBytes 的在 eval 单测里全部产出空字节序列——测试断言别
  拿 writeUTFBytes 产物当期望值来源（Base64EncoderTest 头注释已记），
  实现侧无法 shim（openfl 库内行为）。
- **QQOutlets.call 五形参上限 vs 原文六参调用**：MyIconBar.
  showYellowPackage 原文 ExternalInterface.call 传六参（method+
  yellowstatus+yellowlevel 等），shim.QQOutlets.call 只收五 positional
  参——独立部署 available 恒 false 整支不可达（死代码），直译时
  六参调用编不过须按五参截写 + 注释记差异。宿主通道真接通时此面
  要扩（目前没有需求）。
- **`obj == "LOW"` 大写比较对 openfl stage.quality 恒假**：openfl
  的 stage.quality 回小写串（"low"），原版 Flash 回大写。Master2/
  Main 的 toggleQaulity 原文比 `== "LOW"`——Flash 里能切回，openfl
  里恒 false 切不回。**照抄不修**（quirks 逐字），但排查「右键
  画质切换没反应」时先想这条，别当移植 bug 修。
- **AS3 `catch(e:Error)` 吞一切运行时错误，Haxe 侧只能 `catch (e:Dynamic)`**：
  AVM2 的 TypeError/ReferenceError/RangeError 全是 Error 子类，原文
  `catch(e:Error){}` 是「吞错继续」语义；Haxe/openfl 里 js TypeError、
  haxe.Exception、null 字段访问抛出的值**都不继承 openfl.errors.Error**，
  `catch (e:openfl.errors.Error)` 会漏捕——#93 review 实锤：Friend.
  onHeadChange 的 `uplist[uin]` 缺键时原文吞 TypeError #1010 静默继续、
  移植的异常逃逸 catch 打断 HEAD_UPDATE 派发链；set_user 的 VipL 素材
  缺位（黄钻等级超素材范围正是原文 try/catch 的守护目标）同样抛穿
  setter。防：`catch(e:Error)` 一律 `catch (e:Dynamic)`（48 处先例）；
  `openfl.errors.Error` 专捕仅限「就是要只捕网络异常」的语境
  （HttpOperationEx）。
- **E4X 属性真值是「存在判」不是「串值真值」**：`xml.@attr` 在 if 里，
  属性**在**（含 `open=""`/`open="0"`）即真、缺位为假（非空 XMLList
  对象恒真、空 XMLList 为假）。手译时 `Xml.get` 缺位回 null、在回串
  ——直接 `!= null` 判存在即原文语义；套 `As3.truthy` 反而错（空串/
  "0" 属性原文建钮、truthy 不建）。同类坑：**多级下钻要逐字还原**——
  `data.logic.restaurantEnterCfg.@open` 先下 `<logic>` 再查子件，根直查
  在两种配置形态下行为都分叉（#93 HeadToolBar，review 驳回点）。
- **flashVars 下发的 String 配置，裸 `!= null` 不是原文真值判断**：
  `if(LocalData.cardMaterialConfig)`——空串为假、跳过加载；空串在
  flashVars 通道可达（参数缺省/置空）。译成 `!= null` 会对空 URL 发起
  加载（#93 Master2.loadCardXML/loadAnimalXML 两处）。防：AS3 裸真值
  判断作用在 String 上一律 `As3.truthy`。
- **AS3 `String.replace(字符串模式)` 只换首处，StringTools.replace 是全量**：
  入参是公开的（调用方可传含多个占位的模板）时两边行为面不一致——
  「默认参数只有一个占位所以等价」的论证不成立（#93 VersionUtil.
  setRightMenu，review 驳回点）。防：原文 replace 的模式是**字符串**
  一律 `As3.replaceFirst`（shim 既有，头注释就写着这个差异）；只有原文
  模式是 `/…/g` 正则时才用全量替换。

## 2026-12 · #108（引导关闭链场景门禁）

- **js 产物里 openfl accessor 没有裸属性通道，node 侧探针直读 `.visible` 恒
  undefined**：`visible`/`enabled`/`text` 这类 Haxe `var x(get,set)` 编译成
  `get_x()/set_x()` 方法 + `__x` 支撑字段，bundle 里没有 defineProperty
  的同名 JS 属性——裸读得 undefined（`=== false` 永假）、裸写落影子字段
  （游戏内渲染照样走真 setter，画面其实变了）。#108 第一版场景驱动的
  visibleInTree 按裸属性写：五页全判「可见」、翻页四连全点回 page1，
  由于 flip 步的检查点是空请求集+截图、步骤照样 PASS 假绿——「检查点
  形状管不住驱动语义」时的掩盖形态。防：node 侧探针读 openfl accessor
  一律 `get_x()` 方法或 `__x` 支撑字段（scenario.mjs 的 visOf 即此）；
  Haxe 字段（`m_model`/`_controller`/`.parent` plain-field 一族）裸读没问题，
  两类别混。
- **后台构建被杀 = export 产物已污染，「下次构建 exit 0」不代表产物有效**：
  全量 html5 构建在本容器 12-15 分钟（892 库时代），后台默认 10 分钟
  timeout 会在资产 zip 批处理段把它拦腰杀——kill 只死主进程，子进程的
  转换写仍在跑；紧接着重启的构建与遗留写并发抢同一批 `lib/*.zip`，产物
  是 242 个 0 字节 zip + 291 个块整数截断 zip（4K/8K/404K 这类整数是签名），
  **而构建照常 exit 0**（lime 不做产物完整性自检）。症状在运行期才炸：
  nodeboot 启动 `haxe.zip.Reader` Eof uncaughtException，任何场景都跑不起。
  判：磁盘没满（70G 空闲）、源码 swf 齐全、zip mtime 挤在同一秒批次——
  三个迹象凑齐就是并发写污染，不是转换器确定性失败。修法：清空
  `export/html5` 内容全量重建 + 后台 timeout 给到 7200000（#108 implement
  attempt 1 实测全量重建后 892 zip 零损坏、guide/plant 场景全绿）。防：
  后台构建 timeout 别用默认值；构建被 kill 过，export 产物一律作废重来，
  别信 exit 0。

## 2026-12 · #111（收获飘字回归：播放器帧率整链缺失）

- **openfl 不消费任何帧率来源——swf 头、Project.xml fps 都到不了运行时**：
  Flash 里播放器帧率由**根 swf 文件头**钉死（happyfarm3_v_149/main3_v_221
  都是 24），load 进来的 swf 各自的头一律失效；openfl html5 的 Window 构造
  不读 attributes.frameRate，lime 的 framePeriod 恒 -1（rAF 不限帧）——
  产物在浏览器按 60Hz 跑，**一切帧驱动行为（ENTER_FRAME 缓动、MovieClip
  逐帧、帧脚本计时）比原版快 2.5 倍**。这是全局画面保真偏差，不是某个类
  的翻译错误：数值逐字照抄也救不了墙钟。修法是 shim（FrameRateGlue：
  **根文档类** src/Main.hx（FarmLite 宿主）的第一个 ENTER_FRAME 把
  stage.frameRate 钉 24——lime html5 的 framePeriod 节流实现本来就齐，
  缺的只是没人喂它）。**防**：帧驱动动画
  「翻对了但看着不对」先查运行帧率，别先怀疑数值；任何改变 stage.frameRate
  的动作 = 场景视觉基线全量重录（frameStepMs 进记录指纹，协议漂移即红）。
- **钉帧率的注入点必须是播放器根文档类，不能是被 load 的 main3**（#111
  review 驳回点）：最初把 FrameRateGlue 挂在 module.Main（main3）的第一个
  ENTER_FRAME——但 main3 是被 load 的 swf，Flash 里它的头本来就失效，等它
  上舞台，预加载器整段（lite 引导界面的 FarmLoading_Lite/Farmland_Lite
  时间轴，含 FarmLiteView 自己的「+N」收获飘字——与主飘字同族）已按 60Hz
  跑完：原版 24fps 下 ≈458ms 的缓升在 60Hz 下 183ms 飞完，每个用户必经的
  屏都在跑偏。当时类头的论证「不能更早——构造器里 stage 尚为 null」只对
  module.Main 成立（它在 Loader 里反射实例化、构造期未上树）；根文档类
  恰恰相反——openfl 生成的 DocumentClass 先 `current.addChild(this)` 再
  `super()`（export 侧 ApplicationMain.hx 的 build 宏，可实证），根构造器里
  stage 可用（FarmLite.as:66 构造器自己就裸用 `this.stage.loaderInfo`，
  移植 FarmLite.hx:87）。连带收益：一切「注册时读 stage.frameRate」的换算
  也在 24 下读——FrameTimer.addTimer 在**注册时**读 `_stage.stage.frameRate`
  把 ms 换成帧数（FrameTimer.as:90-101），钉点在 main3 时它之前整个是个
  读错帧率的窗口。**防**：一切「播放器级」语义
  （帧率、stage 尺寸、ExternalInterface）注入点先问「Flash 里这归根 swf
  还是归被 load 的模块」，别跟着 harness 的 ready 注入点（markMainFirstFrame）
  顺手同址——那是 main3 的时点不是播放器的。
- **收获连拍能量曲线的「中窗归零」暴露的是帧率不是链路**：60fps 下
  HarvestAnimation 的 24 帧缓升 0.4 秒飞完，burst 间隔窗里第 24-36 泵
  整段无运动源（fixture 无狗无鱼、作物单帧、扫光周期错相），曲线中点
  恒 0——按「曲线逐点>0 才许落盘」的标准这版行为永远成不了基线。归因
  链条要审到「该窗口内什么在动」这层：逐帧全画布差分 + 相交对象遍历 +
  运动峰值时刻的 hitTest 定位（静态时刻 hitTest 会漏扫光这类间隙性运动），
  先穷尽原版运动源（单帧素材排除摆动、周期剪辑对齐相位）再谈时序系统差。
- **scenario 引导 240s 卡死的环境面元凶：export/ 增量状态坏一次，库部署整段
  被跳过（attempt 2 实证）**：同一棵树 attempt 1 录得了基线、attempt 2 连红
  三次，特征三件套：`ready=undefined` 且 muts 恒 8（boot 的 6 个网络动作 +
  user_run 收发后再无新请求）；日志见 `[nodeboot] 404：/lite_ui_v_0?383312`
  （根级、无 .swf 后缀、`?<构建 cache.version>` 查询——lime
  `Assets.loadLibrary` 在 bundlePaths/libraryPaths 都查不到时回落 HTTP 清单
  路径的请求指纹）与 `[CmdLoadFile]load fail,url:module/ui/lite_ui_v_0.swf`
  （LoaderEvent.ERROR → FarmLite.onFilesLoadFailed → boot 死在预加载器
  「(-6)」，Main 永不构造、`__openflFarmReady` 永不置位，引导循环不可能
  退出）。根因在构建产物不在代码：正常 html5 构建每库在
  `export/html5/bin/lib/` 落一个 `<id>.zip`（131 个，与 libraries.xml 的
  `<library>` 行同数）并在生成的 ManifestResources 里逐库登记
  bundlePaths；坏状态是 lib/ 空且 JS 里 grep 不到
  `bundlePaths.h["lite_ui_v_0"]`——JS 重编了、库处理/部署整段被增量逻辑跳过
  （坏状态的 .files 标记为空；哪一步缓存判定跳掉的未深挖）。修法：
  `rm -rf export/html5` 重跑 `haxelib run openfl build Project.xml html5`；
  清干净后增量构建保持正确（坏的是一次性既有状态，不是增量机制本身）。
  **防**：scenario drive 超时先 `ls export/html5/bin/lib/ | wc -l`（应 131）
  再查代码；该坑只影响长寿命编排器容器（CI 每次新 runner、export/ 不
  存在，不会踩）。与 #91 的 serverTime 漂移家族无关——那是单测面、可
  连跑取交集；这是场景面、环境态，重跑多少次都不会自己好。
- **drive 240s 超时也可能纯是墙钟吞吐，不是挂死**（#111 attempt 3 实测）：
  T1 驱动全程在 node 软画布上真渲染（boot ≈600 轮 + 128 泵帧、步进 54 泵帧，
  每泵全场景重绘），本容器实测 drive 墙钟 4.5–5.3 分钟、贴着默认 240s 看门狗
  ——同机 8 跑里 6 绿 2 超时，超时的两跑引导轮次/泵帧数/请求序与绿跑逐条
  一致（确定性没破，只是跑不完）。挂死与超时的分水岭：真挂死时
  `[scenario]` 日志停在等待点且**轮数不再涨**；吞吐慢时轮数照常推进。
  提额跑绿确认：`--drive-timeout 480`（CLI 既有开关，不进记录的环境指纹、
  不改协议）。**防**：超时先比对日志轮次是否还在涨，再决定查代码还是提额；
  别把吞吐超时当成回归信号重录基线。
- **上上条的「(-6) 挂死」有第二个环境面元凶：新容器 assets/legacy 未同步
  （#111 visit 2 attempt 2 实测），且「轮数还涨不涨」在日志里看不见**：
  assets/legacy 是 gitignore 的生成树（CLAUDE.md 资产节），新容器 checkout
  后它不存在、也没人替你跑 sync——**构建照样绿**（缺库只是一行 Warning
  「Could not find library file: ...」，exit 0），但 export/html5/bin/lib/
  落 0 个 zip；跑场景时 lime 两级路径全查不到、回落 HTTP 同款
  404「load fail」、boot 死在 (-6)，与增量坏状态完全同形。分水岭一查即知：
  `ls export/html5/bin/lib/ | wc -l`（应 131）为 0 再 `ls assets/legacy`——
  不在就 `bash scripts/sync-legacy-assets.sh` 后**必须重跑 build**（zip 部署
  在构建期发生，光同步 lib/ 仍是空），在才是上上条的 `rm -rf export/html5`。
  另注：挂死/吞吐的分水岭「轮数不再涨」实际不可观测——心跳只打在泵帧轮上
  （`rounds % 400` 在 pump 之后），inFlight>0 的 continue 分支整段跳过它，
  本坑的挂死跑 8 分钟零心跳零网络动作行。可用判据换成可见事件：有无
  「Main 于第 N 轮出现」行、网络动作行还冒不冒、进程 CPU（本坑实测
  近零：8 分钟墙钟 6s CPU；吞吐慢则泵帧持续真渲染，CPU 时间可见地涨）。
  **防**：新容器首次跑场景前先 sync + 完整
  build 一次；「构建绿但场景挂死」先数 bin/lib 的 zip 数再查代码。
- **收获「只有 +16 主飘字、没有 +15 经验飘字」是原版守卫不是漏挂（#111
  visit 3 探针误诊点）**：断言「收获后 AddExpFloating 必挂树」按 fixture
  账户跑必红，第一反应会是 FLOAT_TYPE_EXP 链路断了——实际是原版
  PersonInfo 的两只首动守卫：金币 `_goldValue == 0`（PersonInfo.as:489：
  差值≠0 但已显示值为 0 时只同步显示，连 NumAnimation 都不起）与经验
  `this._exp != 0`（PersonInfo.as:516，判的也是**已显示值**不是差值：
  显示 0 时差 15 照样吞，只走 :525 的显示同步）。nodeboot fixture 账户
  （mync-user-run.json exp=0/money=0）的**首次**收获必然命中经验守卫；
  且 harvest 应答本来就不带 money 键（farmlandstatus_harvest.php:95，
  收获链金币差恒 0），所以新账户首次收获树上只有 HarvestAnimation 一枚
  是**原版行为**。移植逐字照抄（PersonInfo.hx:471/:490-497）。**防**：
  飘字「缺一枚」先查账户起始值和守卫、再查链路；探针要验附属飘字就先
  制造第二次变动（session.updateHostAccount 再推一帧非零差）把守卫放行
  ——AddExpFloating(240,17)/AddMoneyFloating(100,60)、AddAnimationEx
  gotoAndPlay(2) 时间轴推进、5000ms getTimer 自关，全链在守卫放行后
  逐项验证是好的（#111 visit 3 /tmp 探针实证）。

## 2026-12 · #128（help 引导文字垂直对齐：设备字体度量写入与 T2 管线盲区）

- **T2/T3 门禁不经过 LocalSwfLoader，挂在 attachContent 上的库级接线对
  门禁管道隐形——「修复后基线会翻转」的前提是错的**：#128 issue 按
  「ascent 变化会翻转 help 全部拍点哈希」安排基线重建，实测一笔都不翻
  ——RenderProbe 直 `lib.getMovieClip("")` 实例化（RenderProbe.hx:266）、
  编译线无 `-cp src`（RenderGate.mjs），HelpGuideWiring（补洞/度量写入）
  与翻译类实例化都不进 T2 管道，help 文本在 T2 里定格在补洞前破洞+
  兜底 ascent 形态（T3 同理——步进语义在库内，补洞/接线是 shim 层）。
  防：凡「修复只接在生产加载链」的改动，验收别拿门禁哈希翻转与否当
  生效证据——先问门禁管道里有没有该接线；真实流验收归走真链的探针
  （HelpRealFlowProbe 一族）。这个盲区要堵的话是独立工程（T2 探针接线
  翻译类与库级 shim），不是顺手能做的事。
- **写 TextFormat.__ascent/__descent 修设备字体布局的三个必踩点**：
  ① HTML 解析的 textFormatRanges 逐 range 各持一份 TextFormat（<b>/color
  切换各起一份），只写首 range 在多段正文上漏行——全改；②
  defaultTextFormat 的 getter 只回克隆，写真身得碰内部 __textFormat
  （@:access 私有通道）；③ 写完必须标 __layoutDirty——__updateLayout
  由它门控（TextField.hx:2362），attach 前已量测过的字段不标就留着
  兜底排版的布局组不重排（Loader_onComplete 量测窗之外的形态），且
  「无洞的裸文本字段」上补洞分支不命中、标脏只剩度量写入这一条通道，
  漏标在单测里几乎测不出来（text/htmlText 置位本身已带脏）。__cacheKey
  只含 font/size/bold/italic（TextFormat.__toCacheKey），ascent 不在键里，
  直写后不用刷缓存键。常量换算有仓内权威出处时优先引它（SimSun_
  12pt_st 的 (x/20)/1024 换算 = swf 库 AnimateDynamicTextSymbol.hx:95
  自己写内嵌字体的同款公式——别自造度量）。
- **swf 文本框的水平链是「-2/+2 相消」不是「直写即落点」**：swf 库把
  DefineEditText bounds Xmin(-40twips) 存 __offsetX(-2px) 进渲染变换
  （TextField.hx:2634），而 openfl 与 Flash 同为 2px gutter——ink x 精确
  等于 placeMatrix tx 是「placement 直写 + offset + gutter」三项核算的
  结果，只看 __transform.tx 或只看渲染变换都会错认有 2px 位移。另外
  TextField 的 `x` getter 已含 __offsetX（TextField.hx:3302），探针断言
  放置点时要用 __transform.tx 而非 tf.x。探针实测（cid 3/cid 5）水平
  ink 链 0.00px 容差内精确命中放置点——「用户感知到的水平偏移」更
  可能来自浏览器回退字体与宋体的字宽差，不在布局数学里。
- **scrollV 观察值判读要看量测时点**：issue 排障时曾在探针里读到
  scrollV=2 疑为异常——实证是时序 artifact：htmlText 置位把 caret 放
  文末空行（TextField.hx:2604），attach 前的 Loader_onComplete 量测随
  caret 滚到末行；#97 的 caret 归 0 修复在 setSelection(0,0) 时把
  scrollV 拉回 1（__updateScrollV 的 `lineIndex+1 < scrollV` 回落分支，
  TextField.hx:2522）——帧推进后的读数全是 1。防：显示树状态读数先
  问「读的时候在第几相位」，attach 前/后、帧前/后是不同世界。
- **门禁探针超时按「挂死兜底」校，不按「快机器耗时」校**：T2 重资产
  （a6291_1 / farmui2_v_58）在节流容器上单探针自然完成 165–175s，120s
  超时会产出 ETIMEDOUT 假「错误」行——内容比对本身全绿也照红（错误行
  不可豁免），且 baseline 有完整键 ≠ 本机能在时限内跑完（基线可能是
  快机器采的）。判别真假：单跑该资产 `--only` 还给足时间（`--baseline`
  直跑探针），完成且 pass=true 即纯环境性超时；此时校准常量（#128 把
  T2 校到 300s，注释写明理由）不削弱判定语义——超时只抓挂死，内容
  对错永远靠哈希比对。注意 2.5 分钟全量实测（2026-11-26）是资产清单
  还短时的数字，清单翻倍后全量一轮要按 25–35 分钟预算（串行逐资产）。

## 2026-12 · #111（merge 进 main 后场景全红：上游渲染改动过期 T1 基线）

- **「merge main 后 T1 plant 场景整段红」未必是自己翻车了——可能是上游
  的渲染改动把入库基线过期了**：#111 implement visit 4 合并 main 后场景
  全 11 张快照哈希分叉（连 enter 首拍都红），第一反应是合并冲掉了
  FrameRateGlue 整链——归因三步：①**先比非像素元数据**：本次
  plant.record.json vs 新鲜记录，requests 序列逐条相同、四步 pass/state
  全同、frameStepMs/pumpedFrames/视觉环境指纹逐键一致、fillTextCalls 数
  相同——纯像素层分叉，时序与逻辑没动；②**对账 merge 引入的 src/ 差
  分**：唯一命中渲染面的是 main #128 的 HelpGuideWiring 设备字体度量
  写入（`__ascent/__descent` 写 TextFormat——help 文本整体上移约 2px
  的**有意修正**）；③**确定性复跑排除时序抖动**：连跑两次曲线逐位复现
  新值（[6123,…,668,…] 在三个独立进程里一字不差）——静态像素偏移的
  特征就是曲线恒正而哈希全翻。**根因是流程面**：T1 plant 场景门禁不在
  CI workflows（`.github/workflows/` 无 scenario 条目），`--update-record`
  重建与入库基线的复跑都靠 issue 流水线人工节点推动——#128 合并后无人
  重录，main 的基线从那时起就无法被 main 自身复现（其记录还是 #59 时代
  的 pre-frame-rate 版），下一个 merge main 的分支吃下红场。**防**：
  merge 后场景红先跑三步归因再动代码，别上来怀疑自己的翻译；确认是上游
  渲染改动就按协议重建基线（`--update-record` 落盘前提是收获曲线逐点
  >0）+ 连跑两次验稳；改动显示输出的 issue 在验收时要自己问「这会翻 T1
  基线吗」，翻过就重录入库——门禁靠流水线自觉时，漏一步就污染 main。
- **T1 像素复核的可用技法（#111 完成标准「工具侧实证」的复用件）**：
  node 软画布把设备字体文本渲染成**纯色实心盒**（T2 同款语义在场景上
  的复用），收获飘字的 Verdana/16px/16737792=0xFF6600/white GlowFilter
  在帧里是可精确颜色匹配的实心矩形——`SCENARIO_DUMP_SHOTS` 落 RGBA 后
  按 0xFF6600±容差扫描即可逐帧定位文本盒。本次实证：连拍帧 0→3 橙盒
  顶部从 y=126 升到 y=22（104px/600ms），框内字样「+16」起始点正是
  收获的白萝卜地块上方，帧 4 起归零（`_currentValue` 约第 23 泵帧穿过
  0 自关，与 HarvestAnimation.as:55-64 easingY 公式推算的寿命一致）。
  注意 bbox 里混着静态橙件（panel 内 UI 元素 30px 恒在）——质心/框高
  读数要先分离静止分量（看帧间差分、不看绝对扫描）。

## 2026-12 · #112（收获附属动画场景扩容：定时器链场景第一例 + region 能量）

- **冻结钟下「状态检查先行」对定时器驱动链是死局——步骤流水线定形为
  视觉先行、状态后查（#112 攻关主线）**：harvest-all 的第二块地
  cropStatus 落地靠 FarmLandModel 的 `Timer(400)` 节拍（原版逐字），
  冻结钟下 Timer 只随泵帧前进，而泵帧只发生在检查点采集（连拍）与状态
  等待两段。原序「状态先行」时：land3 的 cropStatus=7 要等 10 泵（400ms）
  才出现，状态等待段一边泵一边等——10 泵走完第二块地是落地了，但首块
  地 958ms 的 HarvestAnimation 上浮**也在这 10 泵里耗光**，轮到连拍开拍
  时画面已无能量（实测状态等待 10s 墙钟只挤出 6 泵、land3 停在 6，
  直接死在半途）。修法是步骤内顺序定形为：动作 → 等请求交付 → **应答
  处理屏障**（纯真实静默不泵帧）→ 视觉检查点（连拍的间隔泵帧天然推进
  节拍链，7×5=35 泵覆盖 400ms 节拍与两段上浮全程）→ 状态检查（逐轮
  泵帧重试）。纯同步链（plant 种/浇/收）在应答处理器里同步完成全部
  变更、泵帧前已是终态，重排对它们**像素级中性**（plant 全量对拍帧哈希
  逐字节不变实证）。防：新场景若链上有 Timer/ENTER_FRAME 推进的状态
  落地，别再尝试「先等状态再拍」——顺序是协议级定形，不是场景级选项。
- **软画布渲染的真实成本主导一切墙钟预算——按虚拟毫秒推预算必死**：
  收获场景里每泵一帧的真实渲染成本约 1.7s（软画布逐像素，飘字/作物
  动画全开时），10 帧就是 17s 墙钟——#112 attempt 1 给状态等待 10s
  墙钟超时，按虚拟时间算「400ms 节拍 10 泵绰绰有余」，按真实成本算
  只够 5-6 泵，必死。同理连拍 8 张×5 泵间隔 = 40 泵 ≈ 70s 墙钟
  **只是渲染开销**，整个 harvest-all 场景跑完约 5 分钟。防：凡给
  scenario/nodeboot 定墙钟超时，先把「每泵 ~1.7s×泵数」的渲染下界
  算进去（轻场景泵便宜、收获场景贵，以实测为准）；虚拟时钟数值与
  墙钟预算没有任何换算关系。
- **nodeboot 的 act 分档模式会吞掉 user_run 整包回退——文件名
  `mync-user-run.json` 自己就命中 `mync-<mod>-<act>.json`（mod=user/
  act=run）**：#112 attempt 1 给 harvest-all 配了 `userRunFixture`
  覆盖（初始态两块成熟地），实测 land3 始终 cropStatus=1（快照原值）
  ——覆盖文件**一个字节都没被读过**：mod=user/act=run 的请求在分档
  查找序里先命中 actFile（`mync-user-run.json` 恰是这个名字），fallback
  分支永不可达。修法：覆盖模式下 mod=user/act=run 显式优先返回覆盖
  件（nodeboot.mjs 的 mync 分支，注释钉死）。防：给 mync 分档加新
  fixture 时，先问文件名会不会被 mod/act 模式「提前截胡」——凡
  `mync-<mod>-<act>.json` 形状的文件名都是分档键，不是自由命名空间；
  覆盖类机制起效与否的验证口径是「场景里独有的初始态字段值出现了」
  （本例 land3 b=6），不是「env 传进去了」。
- **多地操作的应答 fixture 文件名带逗号是合法分档键**：place="0,3"
  按查找序取 `mync-farmlandstatus-harvest-0,3.json`（nodeboot 不对
  place 做拆分/规范化，原串进文件名）。PHP 多数组回包形态
  （farmlandstatus_harvest.php:111-112 `'['.implode(',',echo_str).']'`）
  在 fixture 里落成**顶层 JSON 数组**——与单对象应答不同构，NetHelper
  数组透传链（CommonParser m_extra）原样消费，无需任何适配。防：
  写多地 fixture 别包成 `{"list":[...]}` 之类的对象——那不是 PHP
  的 echo 形状。

## 2026-12 · #113（T1 基线漂移定性：fillTextCalls 计数报警只是症状，字符串级对拍才是定性锚点）

- **视觉环境指纹的计数漂移（fillTextCalls 75→32）能报警但答不了「哪条
  文字消失/新增」——定性要字符串级证据**：#113 归因链实证的有效技法
  是三层叠出来的：①重建两个时代的 worktree（#73 基线采集点 878fb714 与
  issue 观测时点 9628770f），各自真跑场景，先把「重建保真」钉死——qf73
  复跑对自家基线逐字节复现（75 计数、cfccad53 enter 哈希），drift 时代
  复跑逐字复现 issue 的观测值（32 计数、e06f6ee4 enter 哈希、曲线零点
  位全对），此后一切比对才可信；②fillText 逐字记录（SCENARIO_LOG_TEXT
  的 TEXTLOG 行，本 issue 加的常驻钩子）：消失的 43 次调用 = help 引导窗
  的 40 次空串 fillText + MS PMincho/Times New Roman 错字体碎片（「摘取」
  「点果」「哦！」），新增的是「新手引导」「下一页」按钮文字——字符串
  归属一眼定位到 help 窗修复链（#77 补洞在真实加载流生效 + #101 按钮
  状态文本，#65 在 qf73 时代根本不在树上——qf73 基线采集时 help 窗还是
  五页重叠的破损形态，#77 描述的「修好前提」与「当时真实形态」不能凭
  commit 日期推，要看 merge 祖先关系）；③DUMP_SHOTS 逐像素 diff 收口
  边界：qf73↔drift 全部 11 张帧的漂移 100% 落在 x187-626/y99-398 的
  help 引导窗矩形内、窗外零像素（顶栏/工具条/农场分毫未动），连三帧
  不同步位查完都一样——「渲染面变化被登记在案的修复完全覆盖、无未
  登记跑偏」才算闭环。防：指纹计数红了别直接 --update-record，按
  scenario-visual-gate.md「基线过期判据」先走这三层；重建保真是所有
  后续比对的前提，跳步做的归因全是空中楼阁。
- **pumpedFrames/frameStepMs 相同不代表「时序相同」——fillText 计数是
  渲染事件的计数，不是泵帧的线性函数**：qf73 与 drift 时代 pumpedFrames
  恒同（140）、frameStepMs 恒同（16.67），fillTextCalls 却 75≠32——
  文本重排只在内容/布局变更时发生，fillText 计数测量的是「文本通道的
  变更事件密度」不是帧数。同理「N / 200」加载进度串的更新次数在两个
  时代不同（qf73 只有 0 起步一次，HEAD 有 2/4/19 三档）也不是回归，
  是库完成事件相对泵位的再分布。防：归因指纹计数漂移先区分「内容
  变了」（字符集差）与「同一内容的渲染事件再分布」（字符集同、计数
  差）——前者才可能是回归候选。
- **stub 空实现是画面内容的隐形开关**：#111 前 Session.updateHostAccount
  是空 stub，FLOAT_TYPE_EXP 附属飘字链（PersonInfo 经验差值 → AddExp
  Floating）整条静默不存在——基线里「没有它」不是原版没有，是 stub 替
  原版决定了画面。stub 充真身后 +41 经验飘字（AddAnimationEx 素材的
  Arial bold 16px 文本，5000ms getTimer 寿命横跨收获连拍全程）首次进
  画面，fillTextCalls +12。**翻译片的「最小 stub」清单就是画面完整性
  的负面清单**：对拍发现少了什么，先查它穿过的链路有没有 stub。

## 2026-12 · #125（write-tests：eval 探针探出的两条容器替身坑）

- **eval 上未带初始化器的 `Int`/`Float` 字段是 `null`（不是 NaN/0），
  ctor 里直接算就炸 `Invalid operation: null - null`**：`ScrollBase` 构造器
  `new Rectangle(0, 0, this._width - this._scrollW - …)`（ScrollBase.hx:49）
  撞上 `_scrollW`/`borderSizeH` 无初值——整条 Container/Canvas/Box/HBox
  链**任何真构造在 eval 都炸**（UIComponent 的 `_width/_height` 有赋值
  路径但 ScrollBase ctor 在读它之前先读了自己的 null 字段）。js/cpp
  目标字段默认 NaN/0 所以运行期不炸，eval 独有。防：要替身的容器类按
  ToolBarTest 先例 `Type.createEmptyInstance` 绕 ctor + 字段归位；别在
  write-tests 阶段顺手修 main 既有缺陷（记这、归属仓库既有 eval 语义坑，
  cpp typer 扫描管不着 eval）。
- **`DisplayObject` 的 `x/y`/`width`/`height` 存取器能在子类覆写且经
  基类引用正常虚分派**（探针实证）：`Type.createEmptyInstance` 出来的
  openfl 对象 `x = v` 直接 `field access on null`（`__transform` 没建），
  容器替身要接住 `setSize` 的坐标写入就必须覆写存取器自存——覆写签名
  `private override function set_x(v:Float):Float` 全链有效（FakeTabBar
  的 selectedIndex 同机制）。另：`visible` 裸写不炸（普通字段）、
  `Type.createEmptyInstance` 后**字段初始化器不跑**（`elements = []` 是
  null，要手动归位，FarmLiteTest 先例同款）。

## 2026-12 · #125（implement：nodeboot 驱动链的坑）

- **assets/legacy 未同步时 nodeboot 静默挂死、连异常都没有**：清单入库的
  库（lite_ui_v_0/main3_v_221/…132 个）构建期找不到文件只打 `Could not
  find library file` 警告（构建照样 exit 0、lib/ 空跑），运行时
  `lite_ui` 加载失败 → FarmLite.onFilesLoadFailed 直落死路（boot 永不
  前进，net 全静默）——`haxelib run openfl build`「绿」不等于资产在。
  防：容器里跑 nodeboot/驱动前先 `bash scripts/sync-legacy-assets.sh`
  （流水线在 agent 运行后自动执行，但本分支新加的条目/全新容器不保证
  已拷）；诊断挂死用 nodeboot 的 `NODEBOOT_DEBUG=1`（就绪超时打
  net.recent/在途序列——全静默 vs 卡在某个请求一眼可辨）。
- **nodeboot 驱动断言 mync act 必须带边界**：`act=getPackage` 是
  `act=getPackageList` 的前缀子串，`url.includes("act=getPackage")`
  把 list 请求误判成 package 请求。防：`new RegExp("[?&]act="+act+"([&]|$)")`
  （drive-giftchain.mjs 先例）。
- **Haxe `var x(get,set)` 在 js 产物里没有同名裸属性，只有
  `get_x()`/`set_x()` 方法**：驱动/探针从 node 侧读 `win.title`、
  `tf.htmlText`、page.visible 恒 undefined，误以为「对象没这东西」；
  default/null 属性和 public/private 普通字段才是裸 prop（chain9 的
  `it.get_index()` 先例与 `c.parent` 并存即此）。防：读属性两形并容
  `typeof o["get_"+n]==="function" ? o["get_"+n]() : o[n]`。
- **openfl eval 上 for-each 迭代 null 数组抛 "Null Access"**（AS3 的
  for each 对 undefined 不迭代）：翻译 `for each (x in arr)` 且 arr 可能
  为 null 时必须加 `if (arr != null)` 门（GiftWindow.giftItemList，
  PORT-NOTE）；同理 for-in 的接收者是原始类型时 eval 的 Reflect.fields
  会吐 length 等伪键，要按 isForInTarget 过滤。

## 2026-12 · #137（implement：qui Style 单例毒化 × 测试套件隔离）

- **`Style.getButtonFormat()` 是共享懒建单例，原版 winButton 构造器把它
  逐字段改写（含 `font = param10` 缺省 null）——一个窗的构造就毒化全局
  所有后续 `new Button()`**：机制三连环——(1) Button 构造器
  `textDefaultFormat = Style.getButtonFormat()` 赋的是引用不是拷贝
  （Button.as:39 原版同款）；(2) winButton（AddButtonWindow.as 内部类）
  ctor 直接改 `textDefaultFormat.font/color/size/bold`——改的就是单例
  本体；(3) param10 缺省 null 时 font 被写成 null，openfl
  `set_defaultTextFormat` 的 `__merge` 跳过 null 字段 → 后续按钮合并后
  字体名落 openfl 平台默认 "Times New Roman"，按名查表的一切逻辑
  （#137 度量补偿）全 miss。Flash 语义下毒化同样发生（null font 落系统
  默认字体）——是原版行为不是移植偏差，不修。**发现路径**：单测隔离跑
  全绿、全量套件红（DeviceFontMetricsTest 的几何断言拿到 Times New Roman
  而非 Verdana），用 utest onTestComplete 复刻 TestMain 全序 + 逐用例
  diff `Style.getButtonFormat().font` 一条探针定位到毒化用例
  （AddButtonWindowTest.test_addButton_creates_button_into_cache）。防：
  **「建裸 Button/Label 验字体排版」的测试不享有干净全局态**——先重置
  毒化现场（`@:access` 置 `Style.buttonTextFormat = null` 强制懒建重建），
  别假定套件里单例还是初始值；同理一切拿 `Style.get*Format()` 单例做
  前提的断言都要先想「前面哪个用例可能已经把它改掉了」。
- **`tools/scan_cpp_typer.sh` 不 type `#if android` 分支**（#137 implement
  实证）：扫描起点是 html5 的 debug.hxml，html5 目标自带 `-D html5` 而没有
  `-D android`，`#if android` 块（DeviceFonts 的字体注册接线、一切
  android-only 代码）在 eval/html5/单测/扫描**任何一条链上都没被 typer
  看过**——null-Int 这类错要到 android CI 才现形（#37/#60 同款悲剧的
  变体）。容器内补救 recipe：`scan_cpp_typer.sh` 跑通后，把
  `tools.CppTyperScan plan` 产出的扫描 hxml 复制一份、末尾追加
  `-D android` 再手动 `haxe` 跑一遍（-cpp 输出目录换新），判据同原扫描
  （尾巴 `Error: Library hxcpp is not installed` 前无任何 error 即绿）；
  注意 lime/openfl 的 android 分支依赖 `lime.system.System.fontsDirectory`
  等 API 在 cpp 目标存在（lime 8.3.2 实证全在），编不过的不是库而是自己
  的代码。**凡是动 `#if android` 块的 issue，收工前本 recipe 与原扫描都要
  跑**。cpp null-Int 的 typer 精确边界（Haxe 4.3.6 容器实证）：红的是
  **null 字面量直接进 Int 位**（`var i:Int = null`、`f(null)`、Int 变量
  `== null`、数组元素赋 null——报 "On static platforms, null can't be
  used as basic type Int"）；而 **`Null<Int>` 变量赋给 Int 位置 typer 免
  cast 全收，连不判 null 都收**——即这类写法编译层永远绿、危险全在真机
  运行时（容器无 hxcpp 后端，运行时后果不可验证； DeviceFonts 别名通道
  的判 null 是语义需要不是 typer 要求）。所以别为「过 typer」写 cast
  或假判空，反过来也别以为「typer 绿＝null 安全」——扫这条扫描只能抓
  字面量那一族。

## 2026-12 · #138（implement：Haxe 存取器对 Reflect 不可见——#18 hasProp 头注承诺与实现不符的更正）

- **Haxe `(get,never)/(get,set)` 存取器在 js/eval 上没有名为 x 的物理字段，
  `Reflect.hasField`/`Reflect.field` 双 null——#18 的 `As3.hasProp` 头注写
  「走原型链与属性 getter」但实现只有 `hasField || field != null`，存取器
  半边从未兑现**：eval/js 双目标探针实证（#138 write-tests 固化进
  test/shim/As3PropTest.hx）：存取器在原型链上只留下 `get_<name>/set_<name>`
  闭包（`Reflect.field(o,"get_x")` 沿继承链可见、`isFunction` 为真、
  `callMethod` 可调），而 `Reflect.field(o,"x")` 恒 null。于是凡
  「`hasOwnProperty` 探测 + `obj["x"]` 方括号读值」的 AS3 双段链字面照译后
  **探测与读值双失守**：PopUpLayer.as:63/:111 的 disableAnimation 链
  （WelcomeTaskWindow.as:218-221 (get,never)=true）原版原地瞬删、移植后
  恒走 EffectManager 快照补间＝关窗闪烁（任务弹窗三症之三）。修复两半：
  hasProp 补第三关（get_/set_ 闭包在原型链即判有，**探测本身不触发 getter
  求值**——AVM2 的 trait 语义）；读值新增 `As3.propOf`（物理字段直读 →
  getter 求值 → 原型方法返函数本体 → 缺位/null 落 null）。防：
  **`obj["name"]` 读值链别裸 Reflect.field**——先问接收者是不是类实例、
  name 会不会是存取器；是就 propOf（数据对象不受影响可不动）。同型审计
  结论（#138 全仓扫尾，复审更正一处误判）：display/control 鸭型链真断点是
  **两处**——PopUpLayer 的 disableAnimation，以及 Pane 的
  visibleHeight/visibleWidth 读值链（Pane.as:96-97/103-104/238/249 的
  `_loc3_["visibleHeight"/"visibleWidth"]`，移植侧 _orderChilds/
  _setChildsXY 里六处读值，现行 Pane.hx:110/111/115/116/259/268）。ToolTipLayer 的 toolTip 读值本就 Reflect.getProperty
  （eval/js 实证 getProperty 走 __properties__ getter 求值，未断——但
  探测在 #138 前恒 false 整条链从未生效，本次随 hasProp 修复一并复活）。
  **Pane 段首轮结论曾断言「LipiScrollBar 上 visibleHeight/visibleWidth 是
  set-only（无 get_）、propOf 与 Reflect.field 同果、原版缺陷照留不动」
  ——两个事实都错，别再拿「set-only」当不动理由**：LipiScrollBar.as:260
  明有 `get visibleHeight()`（:81 配 setter，(get,set) 读写存取器，
  LipiScrollBar.hx:276 同翻；visibleWidth 全库无人声明、探测恒落 .width
  兜底），AS3 同名 get/set 合成一个读写 accessor，hasOwnProperty 判有、
  `_loc3_["visibleHeight"]` 走 getter 读到**真实视口高**——原版没有
  null/NaN，不存在「原版缺陷」。而 hasProp 补齐后该链探测翻真、裸
  Reflect.field 读值仍恒 null：eval 上 null 入算术直接抛 Invalid
  operation、js 上 null 污染 _totalWidth/_totalHeight（NaN 布局）——
  链路不是「照留」，是从 pre-fix「探测假、落 .height 兜底」的小偏差
  恶化成 crash/NaN 的**新断点**。六处读值已随本 issue 同 commit 改走
  propOf（同 PopUpLayer 修法）。防：同型审计要豁免一条链，先 grep 声明
  者（`function get <name>`）核实有无 getter 再落结论。其余 hasProp+
  Reflect.field 同型对的接收者全是 JSON/CGI 下发 Dynamic 数据对象，与
  类存取器只是名字撞车，不受影响。
- **探测语义修复是「复活从未生效的原版行为」，画面基线可能因此漂移**：
  hasProp 判有面扩大后，DisplayUtil.enable 对 openfl `buttonMode`
  （(get,set) 存取器，Sprite.hx:75）与 UIComponent `enabled` 的写入从
  「静默跳过」变成真正落笔——这不是新行为是原版行为回归，但 T1 自回归
  基线记的是「坏行为的画面」。凡 hasProp 语义面扩大的修复，收工要按
  #111 同款流程重录受影响的场景基线（`run --update-record`），并在 PR
  说明里写明「基线漂移来自原版行为复活不是回归」。
- **`Reflect.field` 在 js 产物里就是裸 `o[field]`（容器实证 OpenflFarm.js
  反查）**——原型链遍历靠 JS 自身语义，get_/set_ 方法物理存在于各
  prototype（Haxe js 生成器同时产 `__properties__` 映射表给
  Reflect.getProperty/setProperty 用，propOf 不依赖它）；dce full 下
  getter 只要有任何一处 typed 访问或类 @:keep 就存活（探针实证：
  裸实例零 typed 引用时连物理字段带方法整树裁剪——那是探针 artifact，
  不是产品问题）。防：判断「反射通道在静态目标是否可达」时，先查 DCE
  保活面（typed 引用/@:keep），别默认 dce 会替你留反射要用的成员。
- **（#138 范围外、main 既有，须开 issue 跟踪——容器无 gh，落 PR 时由人
  开）Pane 裸构造在 eval 即抛 Null Access，别记到 hasProp/propOf 头上**：
  ctor 里 `addChild(this._border)`（Pane.hx:83）先于 `this._container =
  new Sprite()`（:84），而 openfl 的 addChild 是 Haxe 实现、方法体一行
  `addChildAt(child, numChildren)` 对 **numChildren 走虚 getter**——Pane
  的 get_numChildren 覆写（:162）读 this._container，构造即 Null Access
  （eval 探针实证；#87 LipiPanel 那颗雷的同族变体：那是覆写 addChildAt
  致双加 #2024，这是**覆写 get_numChildren + ctor 赋值次序**——AVM2 的
  原生 addChild 不分发 AS3 getter，原版无恙，属 openfl 实现差异非翻译错）。
  牵连面：MyIconBar.hx:181 裸 `new Pane(10, 45)`——牧场左图标栏一构造即
  踩，冒烟未覆盖牧场故 CI 未红。防/绕：给 Pane 写 eval 测试或探针时用
  Type.createEmptyInstance + 预置 _container/_mode/_blank 绕开 ctor
  （#138 复验即此法）；修法（ctor 次序调整或等价改写）归属新 issue，
  #138 不动 ctor。

## 2026-12 · #139（implement：种子物料链全族 762 件入库的规模代价与并行假红）

- **762 个非 preload 库（原版按需加载形态）的规模代价要排进 issue 预算**：
  2026-12-03 容器实测——html5 构建 132 库 8m47s → 892 库 12m25s（bin/lib
  3.9M→11M、export 总计 13M→28M；库导出是 neko 单线程热段）；T2 补采
  762 资产（2251 拍点）17m05s（基线条目 9560→11807）；T2/T3 每资产一个
  node 探针进程、全清单对拍时长随资产数线性放大——894 资产的全量
  ci-gates 在节流容器上是小时级。防：跑全量前留足时间或用 `--only` 分片；
  CI 时长预算的变化在 PR 里如实报。
- **同族 swf 的导出符号不许按命名约定脑补**（fish_10 条的家族版）：allcrops
  762 个 Crop_<id>_Seed.swf 全族实测同名导出零例外，但族内异形真实存在——
  Crop_584/857/858/859/861 另带 Crop_193/250_Seed 残影导出、Crop_1006/1007/
  1010 另带中文名素材符号、Crop_1011/1013/1014 缺 qzone.ui.Crop IDE stub。
  额外导出对「按库名+符号名取用」的消费形态无影响（MaterialProxy 只查本名），
  但要 dump_swf.php 逐文件实测后如实写进 shim 头注释，不能脑补一致性。
- **容器只有 2 核配额（/sys/fs/cgroup/cpu.max=200000/100000）——场景/驱动链
  与重资产任务并行会出非确定性假超时**：nodeboot 驱动的 240s 驱动时限在
  2 核容器本来就边缘，并行跑 T2 探针补采（单探针 CPU 127%）时 plant 场景
  两次随机死在 boot 不同阶段（非确定性、进展不一）、隔离后即推进；且
  「隔离+240s」也死于累计时限（每步慢、非卡死）——隔离+`--drive-timeout
  500` 全绿（boot~110s + 4 步 PASS + 视觉逐点一致，共 6m30s）。防：场景/
  驱动链验证期间不并行跑重任务；超时类失败先隔离+加倍时限复跑再定性，
  别把时限经济性误诊成逻辑回归。
- **html5 构建绿 ≠ 库在产物里的又一面**：全新工作树 assets/legacy/ 整个
  不存在时构建只打一串 Warning 照出绿产物、lib/ 目录 0 zip（#125 已有
  nodeboot 静默挂死条，这条是构建侧的证据面）——892 个库声明全 Warning
  也不红。防：验证构建前先 `bash scripts/sync-legacy-assets.sh`，构建后
  数 `ls export/html5/bin/lib/*.zip | wc -l` 对着 libraries.xml 库数核账
  （892/892 才是完整产物）。
## 2026-12 · #140（implement：桩字体零度量让 TextEngine 字体分支不可达——嵌入字体垂直归因）

- **`Main_EMBED_FONT_A` 这类「保类形态不注字形」的字体桩，lime Font ctor
  把 ascender/descender/unitsPerEM 全初始化为 0——openfl
  `TextEngine.setLineMetrics` 的字体分支（`font.unitsPerEM != 0`，
  TextEngine.hx:1075）运行期永不可达，一切按它排版的 12px 文本都落兜底
  ascent=size，首行基线 GUTTER(2)+size 比原版嵌入字体低
  size×(1−0.9052734375)**：#140 背包数量角标「文字下缘贴瓦片底边」即
  此——PackItem.setAmount 的定位数学（`_label.y = 63 - _label.height`）
  两侧逐字相同、Label 逻辑高恒 20，x/y 落点不动，**差异全在字形在
  TextField 内部的基线**：12px 下兜底基线 2+12=14，原版按嵌入字体自身
  ascent 排版是 2+12×0.9052734375=12.86328125，字形整体偏下
  1.13671875px。归因探针两路旁证（`tools/nodeboot/drive-bagbadge.mjs`，
  fixture `mync-repertory-getUserSeed.json` 按repertory_getuserseed.php:12
  白萝卜真值）：布局引擎侧读 `__textEngine.layoutGroups[0]` 的
  ascent/descent，渲染通道侧 `SCENARIO_LOG_TEXT=1` 抄
  `SoftCanvasContext.fillTextLog` 的基线 y——两侧同值（修前
  `16|2|14|…`、修后 `16|2|12.86328125|…`）才算钉死。防：**「桩字体」
  的度量缺口是系统性排版偏差源**，凡 embedFonts=true 的文本垂直位置
  对不上原版，先查注册字体实例的 unitsPerEM 是不是 0，再谈坐标。
- **度量补全的值从原版资产逐字来，不是魔数**：main3 swf 的
  DefineFont3Tag（main3_v_221/swf.xml:92142）fontAscent=18540、
  fontDescent=4340、fontLeading=3070；em 比换算 `(x/20)/1024`（haxelib
  swf 3.4.0 AnimateDynamicTextSymbol.hx:95 写 `format.__ascent` 的同款
  公式，#137 DeviceFontMetrics 全表同源）→ ascentEm=927/1024、
  descentEm=217/1024。在 `Main_EMBED_FONT_A.hx` ctor 里写
  `unitsPerEM=1024; ascender=927; descender=-217`（sfnt 惯例 descender
  取负，消费侧有 Math.abs）即让分支 b 可达且按原版度量排版。容器里
  真字形抽取走不通：haxelib format 3.7.0 只有 SWF 读取器、没有 TTF
  写出器（DefineFont 的字形是 SWF shape record，转 ttf 需要完整 glyf
  生成器）——度量补全是「资产数据忠实补全」路线，测试契约（
  test/module/EmbedFontAMetricsTest.hx）钉比值不钉 upem 具体值（真字形
  路线下 ttf upem 常为 2048），两路线同判据。fontLeading=3070 **不消费**
  ——Flash 对 leading=null 的嵌入文本是否用它无仓内行为证据，不发明。
- **修嵌入字体度量 = 全场 boot 可见文本一起动，T1 基线必然翻**：embedFontA
  的消费面不止背包角标（head 的 Level 18px、PropertyText 14px、
  FriendItemRender 等都 embedFonts=true），度量补全后它们的基线统一上移
  size×0.0947265625（18px 上移 1.705px、14px 上移 1.326px、12px 上移
  1.137px）——这是原版排版的复活不是回归，但 plant.record.json 的帧
  哈希按 #111/#113 同款流程重录（`--update-record` + 连跑两轮验稳），PR
  说明里写明漂移方向与出处。**凡动字体度量/注册面的 issue 收工前都要
  问一遍「T1 基线翻没翻」**。
- **nodeboot 一次驱动探针的 drive-timeout 要按引导真实耗时给足**：
  visual 模式引导要过 132 个资产库的假 HTTP 交付（真实耗时在驱动的
  await 里，游戏时间冻结），boot 到 ready 约 2~3 分钟；`--drive-timeout
  180` 不够探针走完引导段（门禁 60s 超时红），plant 场景 CI 用 240——
  一次性探针先给 400 量级，别把「超时」误读成「链路坏了」。同坑相邻
  两条：**240s 预算对偶发偏慢的 boot 也可能不够**（verify 出一轮
  drive 超时 ≠ 回归，先看日志尾部是不是「step 半途被砍」再判）；
  **后台链别再套 `&`**——Bash 工具 run_in_background 已管后台化，
  脚本内部再 `cmd &` 时外层 shell 退出即收割，node 子进程成孤儿继续
  占住 8123 端口，后续一切 nodeboot/scenario 启动即
  `EADDRINUSE: 127.0.0.1:8123`、呈现形态是「驱动没写记录/记录不可读」
  的假崩（#140 一轮 verify 与一轮探针同因此红）。端口假死的处置：
  `ps aux | grep nodeboot` 找残留 PID 杀掉再跑。
- **nodeboot 没有鼠标，mouseX 恒 0**：`MyBagView.adjustPosition`
  （ADDED_TO_STAGE）按 `stage.mouseX - width/2` 居中背包条——nodeboot
  里整排落在 860 宽画布左侧屏外，截图证据件全废。openfl Stage 的
  mouseX 是只读存取器但背存 `__mouseX` 可写，点击派发前直写
  `stage.__mouseX/__mouseY` 即等价「用户在那个位置点的按钮」——按钮
  处理器不读鼠标坐标，只影响 adjustPosition 的落点（探针
  drive-bagbadge.mjs 头注有完整推导）。

## 2026-12 · #145（implement：export 增量坏态的第二形态——双包裹 bundle）

- **export 增量坏态不止「lib/ 空」一种**（lessons #111 条的姊妹形态）：
  OpenflFarm.js 被**双重包裹**——文件头连开两层 `var $lime_init = (function
  …`（正常单层；成因是构建中途死进程/并发构建写交叉，本次未逐字归因但
  与 lib 空同族：增量状态的半成品被当成品接着用）。症状诡异：构建本身
  exit 0、`ls lib/` 数量正常，nodeboot 一 embed 就炸
  `TypeError: Cannot set properties of undefined (setting 'LZMA_WORKER')`
  （外层"strict"闭包里 lzma-worker 的 `this.LZMA=…` 兜底）——**所有场景
  （含 plant）一视同仁地红在引导前**，不是场景代码问题。判别三行：
  `grep -c "var \$lime_init" OpenflFarm.js` 应 =1（>1 即双包裹）、plant
  等既有场景同红即基建态、错误发生在 drive 接管前。修法与 lib 空同款：
  `rm -rf export/html5` 重建（asset 同步不用重跑）。防：scenario 系任务
  跑前先拿 plant 验证基建，别把基建态当红修场景。

## 2026-12 · #143（implement：nodeboot 并行跑会撞口）

- **nodeboot 并行跑会撞口**：nodeboot 的 mync 垫片固定监听 127.0.0.1:8123，
  后启动的实例 `EADDRINUSE` 直接 exit 1（#143 implement 实测：harvest-all
  后台重录时并行跑 nodeboot 裸检即踩）。scenario run 之间、run 与裸
  nodeboot 检查之间一律串行；判 nodeboot 退出码先看是不是撞口再查内容。

## 2026-12 · #144（implement：hasProp 补 __properties__ 表关——存取器登记面才是反射存在性判定的 canonical 通道）

- **html5/js 没有 JS 存取器语义：裸 `o[field]` 对 Haxe 存取器读恒
  undefined、裸 `o[field] = v` 写落影子字段**——js 生成器把 (get,never)/
  (get,set) 属性登记成原型上的 `__properties__: {get_x:"get_x"}` **方法名
  字串表**，std 的 `Reflect.getProperty/setProperty` 只认这张表（js/_std/
  Reflect.hx 原文：`o.__properties__ && (tmp = o.__properties__["get_"+field])
  ? o[tmp]() : o[field]`——表项按 JS 真值判，空串/0/false 与缺位同义，
  hasProp 表关的 truthy 门与之同款）。#138 的 get_/set_ 闭包关在真实类上
  成立是生成器/DCE 的副产品：**登记面本身只在表里**，dce full 裁无 typed
  引用的闭包时表项同裁（同生死），但「表在册、闭包不可见」的形状一出现
  （dce 变化、接口原型），存在性判定只剩表关兜底——#144 给 hasProp 补
  第四关：`__properties__["get_"+name]/["set_"+name]` 任一真值在册判有。
  **表必须经 `Reflect.field` 通道取、不能用 hasField**：本仓 html5 bundle
  实证表挂原型层（`hasField(o,"__properties__")==false`、`field(...)` 非空）
  ——js 的 field 就是裸 `o[field]`，沿原型链可达；eval 合成不出「原型层、
  非自有」的字段，这条只能靠 bundle 实证钉（test/shim/
  As3HasPropAccessorTableTest.hx 头注钉住）。表值坏（字串/null/缺）不判有
  也不崩：`Reflect.field(字串, 键)` 双目标实证恒 null，别把表查写成
  「有 __properties__ 键就判有」。
- **issue 的根因叙述可能是修复链前段的旧态，动手前先在现行 bundle 上复核
  **：#144 原文说 hasProp 对 openfl 存取器「恒 false」——那是 #138 闭包关
  落地前的状态；本仓 html5 bundle 上 openfl 真实类的 get_/set_ 闭包全存活，
  `hasProp(sprite,"x")` 早已 true，仓库弹窗**修前探针就已 PASS**（位图
  (180,84)→(180,54)、无 (0,y) 帧，#144 验收探针 drive-warehouse-open.mjs
  pre-fix 跑过）。全 bundle 扫「表在册而闭包不可见」的形状只有接口原型
  （IAllianceActivityContext/IAllianceAppHelper 的 appId/appHelper 等）——
  不是 hasProp 接收者，故 #144 在本 bundle 上**零产品行为变化**（表关与
  闭包关判定重合），修的是 trait 语义完备与 dce 前瞻。判定面审计：387 处
  hasProp 调用里 copyProperties 的 x/y 键（TweenEffect.hx:35、TileList.hx:129）
  接收者是显示对象（闭包关已真）、其余绝大多数是 JSON/CGI 纯数据对象
  （物理字段关），无判定翻转的调用点。
- **nodeboot 探针三坑（写「按名查显示对象」的探针必读）**：①裸 `o.name`
  对 Haxe js 存取器恒 undefined（本根因同族）——按名查一律走 acc() 通道
  （`get_name()` 优先、物理字段兜底）；「导航按钮 name=='warehouse' 按名
  查不到」疑点即此：acc() 通道下恰好 1 个 ButtonWarehouse，别把「裸读不到」
  误判成「按钮没挂上」。②ModuleWarehouse 是 loadLater 懒加载：首次点击只
  触发模块下载，窗口在 onModuleLoadSuccess 补发 _loadEvent 里才开——开窗
  逐帧对拍要做两跳（先等窗、关掉、再同步点击捕捉 TweenLite.from 的帧 0
  起点）。③无 act 的 CGI mod（`mod=cgi_farm_getusercrop`）fixture 文件名是
  `mync-<mod>.json`（nodeboot.mjs 的 mod 级回退，本次补）——不补则落
  user_run 整包回退，WarehouseCropsParser 把 crops 读成 null、
  `[].concat(null)` 得 [null] 崩在读 _id，呈现「开窗即崩」的假象，与被测
  链路无关。fixture 内容按真 PHP 模板从 snapshot 生成（uid=1 的 fruit 在
  legacy/snapshot/initialized.sql 是 NULL → crop:[]）。

## 2026-12 · #136（implement：sbr 软换行缺口 + 修复激活次生洞——吞闭合标签的静默面）

- **openfl 9.5.2 HTMLParser 的未知标签不只「不生效」，还会毒化其后所有
  闭合标签**：解析器把不认识的开标签照常 push 进 tagStack
  （HTMLParser.hx:279），其后每个闭合标签都因栈顶失配被 :118-124
  continue 吞掉——`<sbr />`（task_v_2 22 条 DefineEditText 的 16 处
  软换行，Flash 当 `<br>` 折行）在 openfl 里的实际伤害是双份的：全文
  排一行（只认 `<br>` 的 :18 正则）**加上** `</font></p>` 被吞。防：
  给「openfl 少认一个标签」写修复时，先推一遍下游闭合标签被吞/被
  放活的账——本次的次生洞正来自这里（见下条）。
- **修一个缺口会激活另一个潜伏 bug，洞是修复自己「出生」的**：sbr
  重写为 `<br/>` 后，被吞的 `</p>` 闭合恢复生效 → HTMLParser
  :131-136 段尾追 "\n" 不入 range 的 #65 形洞从「不存在」变「必现」
  （TextEngine 布局循环 range 耗尽即 "You found a bug" + 文字尾部丢
  失）。未接线态反而**无洞**——写「修复前对照组」时要把这个反直觉
  写进断言（未接线断言末 range 已达文末），它同时是 openfl 升级补上
  sbr 分支的哨兵（届时先红、wiring 变冗余）。防：标签级修复必须与
  range 簿记补洞**同包落地**，别分两个 PR。
- **同一个修复「出生」的次生坑不止一个，溢出链条要推到底**（round 2
  review 驳回实证）：sbr 重写还有第二个随重写出生的坑——折行让文本
  溢出字段高（行高含 swf.xml leading 160/20=8，3 行 textHeight 67 >
  69.75-4），而 openfl 的 htmlText 置位把 caret 放到文末
  （TextField.hx:2603），此后**每次** __updateLayout 收尾都重放
  setSelection(caret)（:2388）→ __updateScrollV 把 scrollV 滚到 caret
  行 → 三后端 `lineIndex < scrollV-1` 跳过条件把首行整行跳过。未接线
  时单行 25 ≤ height-4 不溢出、scrollV 恒 1，坑同样不存在。node 真实
  流探针实测无 caret 归零的实现 11 个说明字段 scrollV 全 2——「只显
  一段」修成了「缺首行」，验收目标照样不达。修法是 #97/
  HelpGuideWiring.repairChild 已验证的 `setSelection(0, 0)` 一行，
  但次序必须在 range 补洞之后（setSelection 可能是首次真实布局的
  触发点，落点必须已按补过的 range 排）。防：凡「重设 htmlText 让
  文本变多」的修复，写完先推溢出账（textHeight vs height-4）——
  caret-follow 滚动、range 洞是同一根藤上的两个瓜。（#467 补记：该坑
  **已统一处理**——`shim.HtmlTextFirstLine.applyToTextField`（src/shim/
  HtmlTextFirstLine.hx）按判据（不可选中/不可输入/无焦点/HTML 内容/空
  选区/caret≠0）自动归零，android 挂在 DeviceFontLink 帧扫描里、html5
  自带 install 帧扫描；**新窗口不用再单独 setSelection(0,0)**，#97/
  #136 两处归零保留不动；判据与幂等契约钉在 test/shim/
  HtmlTextFirstLineTest.hx。）
- **eval 测滚动/溢出类陷阱必须复刻 swf 库实例化次序，否则陷阱在 eval
  上永不现形**：haxelib swf 的 AnimateDynamicTextSymbol.__createObject
  比裸建 TextField 多两步——bounds 宽高（twips/20）与
  defaultTextFormat 的 leading（swf.xml leading/20）**先于** htmlText
  设置。裸建只设 multiline/wordWrap/htmlText 的 harness 行高只有
  ascent+descent 兜底 17px/行：3 行 51 ≤ 69.75-4 不溢出，
  __updateScrollV 早退 scrollV 恒 1——断言恒真、照不到任何失败形态
  （attempt 1 的测试就是这样绿的）。复刻次序后 eval 行高 25px/行、
  溢出成立、陷阱逐字重现（scrollV=2），负对照（注释掉修复）实测转红。
  防：涉及文字布局几何的断言，harness 建字段先对一遍
  AnimateDynamicTextSymbol.__createObject 的次序表；fixture 没有
  bounds/leading 键时按 swf.xml 逐字段抄字面量（出处写进注释）。
- **修复落点选「bind 成功的同步点」，量测永远比回调早**：
  WelcomeTaskWindow 在 getMaterial 返回后立即读 `this._res.height`
  （:144），挂在实例构造后的任何回调都晚于首测。SymbolClass 直 new
  语义下，同步点就是 `SymbolClass.attach`（首只实例异步库拉起的
  onComplete 与 rslCallBack 再构的同步路径都汇到这）；HelpGuideWiring
  那套「赶在 Loader_onComplete 量测之前」的时序账（#77 盲区二）在
  bind 链上的同构物。防：给符号内容做改写时先找「实例树最早被外部
  读」的时刻，修复挂进它之前的最后一个同步点。

## 2026-12 · #141（implement：词表原语的「前缀形态」陷阱与自检有牙的能量前提）

- **词表原语可能只以「前缀形态」存在，issue 说的「现有原语」要对着
  actions 表核**：#141 原文「背包条本身用现有 clickTool 原语打开」，
  但 scenario.mjs 里 `clickTool` 只是 clickLand 的**前置子键**（要求
  place、派发完必须点地）——「点工具、不点地块」在词表里根本没有独立
  步。扩词表的正确形态：同一条派发线（`ToolBar._tools[i].dispatchEvent`）
  抽成独立原语，原 clickLand 前缀保持逐字不动（plant.json 的 harvest 步
  还在用前缀形态，动它即翻基线）。**词表是四处同动的面**：actions 表、
  词表外判红的报错串、文件头格式契约、handbook 场景编写节——漏一处，
  下个 agent 照头注写场景就判红或静默失同步（#141 四处同动 +
  test/BagPlantScenarioContractTest 的源串断言钉住）。
- **同步链场景的 burst 能量前提：全零曲线 = 自检空转，录制后必读
  curve**：应答屏障（inFlight==0 + 200ms 静默）会把**同步落地链的全部
  可见变化**（出苗、瓦片角标 16→15、光标换相）连同应答触发的素材库
  XHR（inFlight 计一切 XHR，含 lib/*.zip）都消化在连拍开始之前——链
  自身给曲线贡献恒 0。有牙靠**场景既有环境动画**（warehouse 连拍收尾拍
  仍有 2861 能量、#59 攻关期 enter 快照方差区 x[284-359]y[26-60]——
  冻结钟下随泵帧推进、确定性不破坏）：bag-plant 播种步 8 拍曲线
  [3148,962,885,885,1188,3161,2908] 全非零即此来源。判定链是双向的：
  buildSelfCheck 要求 `pass===false && zeroed && hadEnergy &&
  frameFails>0`——**基线全零时冻住注入也全零，`--self-check` 假绿**。
  防两件：写带 burst 的场景，录完基线先读 curve（全零就换判定面，
  别让门禁空转）；跑 `--self-check` 看的是「注入已红」那行日志，不是
  退出码 0（退出码 0 在自检模式是「有牙」的结论，注入未红会以非零
  退出）。
- **「快照缺的前提」优先用最窄 fixture 层承载，不升 boot 层**：
  uid=1 快照 package=NULL（空背包），「已买种子的用户」这层前提由
  `fixtures/mync-repertory-getUserSeed.json`（mod 级应答）直接提供——
  对位 harvest-all 的 userRunFixture（boot 级覆盖，多地成熟态只能改
  初始态时的选择）。分档优先级：能落在 mod 级就不动 boot 应答（plant
  的单地形态是共享 user_run 的判定前提）。**JSON fixture 带不了注释**，
  偏差登记的三条腿：场景 `desc` 写明、contract test 断言消息写明、
  handbook 场景清单写明（#141 三处同写；drive-bagbadge.mjs 头注是
  第四处历史出处）。
## 2026-12-04 · #177（implement：桩身后的死代码一接线就现形——接线任务是审计点）

- **藏在前向引用桩身后的死代码，一旦接线就在真机上现形**：#9 翻译的
  飘字族（AddMoneyFloating/AddExpFloating）写了 12 天没人跑过——上游
  `updateHostAccount` 还是 stub，整条链死着；#111 把 updateHostAccount
  翻全、链接通，第一次真机跑收获/播种/铲除就闪退在
  `Invalid field:width`（As3.childOf 取出的 Dynamic 裸写 openfl 存取器，
  hxcpp 走 paccNever 绕过 setter 且 openfl 类无同名物理字段）。死在
  stub 身后的代码从没被「翻译完成」证明过任何东西——它只是没被执行。
  防：**凡「填桩/接线」型任务（把 stub 翻真、把断开的事件链接通）**，
  收工自检在机械两项（scan_dyn_writes + cpp typer）之外再加一步：沿
  新接通的链路把下游全部文件的 Dynamic 裸写与
  `Reflect.field(显示对象, <openfl 存取器>)` 读扫一遍，按 CLAUDE.md
  分流逐个处置——真命中当 PR 修掉（本 PR 修法：检查型
  `cast(x, TextField)` 收强类型局部、同 #62；`Reflect.setField` 写
  属性改 `setProperty`，AS3 `obj[attr]` 对 sealed 类存取器照样派发
  setter，setField 全目标静默绕过），链外命中登记 PR 说明不动手。
- **「html5 全绿」对 Dynamic 写这一族没有任何证明力**：openfl 只在
  openfljs 下才往 prototype 装 JS 存取器，本构建没有——js 上裸写
  `dyn.text`/`dyn.width` 是影子字段、不派发 setter，飘字一直显示
  素材占位文本，而占位文本被烤进了基线，所以这条链在 html5 场景
  门禁（plant/harvest-all 连拍基线）里一直是绿的；真机（cpp）连
  影子都不给，直接 Invalid field 一次就崩。`Reflect.setField` 同族
  不派发：js 上同样落影子字段静默绕过 setter（钱条动画写了也到不了
  goldValue，html5 上就是坏的，只是场景 fixture 的 harvest 应答不带
  money 键、钱条支根本没进基线视野），cpp 上 paccNever 同样绕过；
  真正的分界是 `Reflect.setProperty` 才派发（js std 经
  `__properties__["set_"+field]` 派发 setter，匿名结构目标无存取器、
  照旧落物理字段）。防：评估「这条链有没有被门禁照到」时
  先问门禁跑在哪个目标、fixture 把哪条支路引到了；目标特异语义
  （js 影子/cpp Invalid field/eval 裸字段）三端账要分开算，html5 绿
  只证 html5。
## 2026-12 · #178（implement：真机商店闪退——Reflect.field 读向恒 null 与同链扫清）

- **hxcpp 上 `Reflect.field` 读 openfl 存取器属性恒 null（不调 getter），
  html5 因 openfljs 的 `Object.defineProperties` 恰好能读到值**：std 的
  Reflect.hx 明文 "If the field is defined as a property, its accessors
  are ignored"——`Reflect.field` 走 `__Field(f, false)` 不过 getter，
  `graphics` 这类存取器属性返回 null；openfl 只有 `Reflect.getProperty`
  才路由存取器。html5（openfljs）给原型装了真 JS 存取器，`o[f]` 裸下标
  恰好调到 getter，于是**html5 全绿不是证据**：Container.drawBackGround
  的 `content["graphics"]`（Container.as:102）在 html5 上一直读到真
  Graphics，android 上真机点商店即 `Null Object Reference`（#178）。
  修法：接收者按运行实例检查型 cast 类型化读
  （`cast(this.content, Sprite).graphics`——content 不是 Sprite 时 cast
  同点抛，与原文 undefined 上 `.clear()` 抛 TypeError 语义对齐）。
- **读向洞与 #10 的写向 `Invalid field` 同根（Reflect 只见物理字段），
  但 `scan_dyn_writes.py` 只扫写入方向——读向没有机器门禁**，靠手工
  分诊三种形态：① `Reflect.field(显示对象, "<存取器名>")`
  （graphics/width/height/x/y/stage/parent/name/numChildren…）→ cpp
  静默 null，不抛不红，错在下游（null.clear()、位置 0,0、动画当单帧）；
  ② Dynamic **裸读**同一洞（`Event.target` 静态是 Variant）——
  TabBar.tabClick:145 的 `param1.target.name`：Button mouseChildren=false
  下 target 就是 Button 本体，html5 经原型存取器读到真名（同页签再点
  正确 no-op），cpp 恒 null → 同页签再点重选+重发 CHANGE；③ 需要动态
  按名过 getter 的读一律 `Reflect.getProperty`（跨目标都调存取器，
  TileList.hx:88 先例）。**eval 上 Reflect.field 读存取器同样恒 null**
  （和 cpp 一致）——这族洞 eval 单测能抓、html5 场景抓不到，而画面
  门禁在 html5 上跑，所以漏到真机才现形。防：修真机闪退时按
  「#178 读向 + #10 写向」两族把点击入口→管理器→容器→首屏整链扫完
  （同 lesson #10「别只修报出来的那一行」）：grep `Reflect.field(` 配
  接收者声明类型分诊——显示对象接收者改类型化读或 getProperty，纯
  数据对象（JSON/Language/CGI 结果/匿名记录表）上的读不动。
- **链内命中才修，链外真命中只进 PR 清单不动代码**（lessons 是教训
  日志不是工单池，#44 教训）：同族链外真命中要在 PR 里写全文件:行 +
  cpp 侧后果 + 建议修法，供人当场开 issue 跟踪——本次扫出
  ShopController:200 / FarmLandController:312、760 / WarehouseController:90
  （`Reflect.field(CommonData._root, "stage")` 恒 null → 浮动提示落
  (0,0)、判断退化）与 UIController:124（`Reflect.setField(SimpleButton,
  "tfSize", …)` 属 #10 写向 Invalid field 族，水池角标在真机会闪退）
  ——均不在商店开窗→首屏链上，本 PR 只登记不顺手修。

## 2026-12 · #181（implement：生长档 shim 全族——按快照作物登记素材 = 只覆盖测过的作物）

- **「按快照数据里出现的作物登记素材」覆盖不了没测过的作物——类名通道
  必须按数据全族生成**：#8 时代只翻了 uid=1 快照种过的白萝卜（cId=2 的
  Crop_2_1/2/3 三个手写 shim），CI 场景也一直只种 cId=2，于是「非白萝卜
  作物 ≥1 档本体不可见」藏到真机对照实验才现形（2026-12-04 所有者实测：
  种子 0 档可见、作物不可见——0 档在无 m0 作物上走公共分支 Crop_1_0
  恰好已存在，差集逐档吻合）。防：反射查名的素材家族，域的权威是**数据
  表推导**（本族：nc_data.php crops 表 × asset_id.m0..m4 经 assets 表解
  src，折叠与回退规则照 getCropUrl/specialGrow），不是目录枚举、更不是
  快照里出现的作物——**目录有文件 ≠ 可达**（Crop_2_0.swf/Crop_2_4.swf
  就在目录里，cId=2 无 m0/m4，原版永不请求）；反过来**可达也未必有文件**
  （8615/8180/8181/8182 四个 asset 条目指向部署包里不存在的 swf）。
- **同族 swf 的「类名 ≠ 库名 ≠ 文件名」是常态，三元组要逐条实测绑定**：
  6 档类名配 `_4` 库（getCropUrl 的 6→4 折叠，全族 247 条）；缺档回退
  公共库时库导出的是公共类名（27 条回退条目全部拿不到同名符号）；还有
  换名导出（Crop_1011_0.swf 实导 Crop_1009_0）与零导出（Crop_566_3/
  577_3 是部署包内 zlib 损坏文件，swf-code-baseline.json 早有登记——
  「导出为空」和「文件损坏」在这里是同一件事的两面）。34 条异常全部
  跳过不编：原版 Flash 同样拿不到这些类，编出来 = 给原版没有的可见性。

## 2026-12-05 · #180（chore：requestClass 同步短路撞上库异步拉起——回调里量尺寸量到 0）

- **shim 符号类让 requestClass 同步短路，但库还是异步拉起：调用方在
  回调里量尺寸会量到 0**：#139 把 Crop_<id>_Seed 全族 762 个类编译期
  注册后，MaterialProxy.setContent 的 requestClass 不再走 URL 加载——
  getClass 命中即**同步**回调 setCrop → setMaterialByName；但
  `new Crop_<id>_Seed()` 里 SymbolClass.bind 对首次见到的库走 pending
  按需拉起（shim/SymbolClass 头注），构造器返回时时间轴还没挂上，紧随
  其后的 `x = (_w - width)/2` 量到 0——落 x=_w/2、y=_h/2，内容挂上后
  左上角停在格子中心，真机背包种子偏右下即此（issue #180）。原版没有
  这个窗口：Flash 的 requestClass 回调发生在 swf 装载完成之后，类可用
  即内容就绪，量出来的就是真尺寸——「回调即量尺寸」这个隐含前提被
  移植版的同步短路打破。**html5 同样中招**（种子库不 preload，首见构
  造一样进 pending 窗口），只是场景基线把偏移态烤了进去一直「绿」。
  防法：构造后立即依赖内容尺寸的逻辑一律走 afterAttach，读值放进 fn
  ——尺寸必须在 fn 里、attach 之后才读（与 Crop.hx 显隐写「登记时
  定型」的差别就在这：定值登记、活值进 fn）；格子/版面基线这类常量
  按 afterAttach 约定登记时捕获（原版本来就是同步求值）；缩放照原版
  先设（openfl width 含 scaleX/__transform，与 Flash 同语义），顺序
  「先缩放后居中」不变。修点：MaterialProxy（centerChild 助手收
  setMaterialByName/setChildObject + 同族 setDog/setFishFood/setTool）
  与 FarmInfoPlus 两个 setXxxIcon；CursorCropSeed 只 addChild 不量尺寸、
  不同型未动。issue 预判「其余分支都汇到 setMaterialByName」不成立——
  setDog/setFishFood/setTool 各自内联同形居中，逐个确认时同法修掉。
- **修视觉病灶必然漂红烤进病灶态的既有基线——A/B 对照实证后重采样
  是正确动作，不是掩盖回归**：bag-plant/harvest-all/guide 的旧基线都
  是在 width==0 病灶态下采的（种子偏右下、收获飘字素材冻结在格子
  中心、礼物窗素材同）。修好后这些场景的视觉连拍必然与旧基线不符
  ——这不是回归，是修复生效的直接证据。判法（#180 实证流程）：把
  main 的代码换进工作树跑同场景——main 字节级过旧基线、修复版漂红，
  即「漂移由本修复造成」的铁证（排除 #177 之类的环境陈旧假设）；
  再确认终态比旧态更接近原版行为（attach 后居中才是 Flash 原版的
  真尺寸语义），然后 `--update-record` 重采样并在 PR 写明前后对照。
  注意瞬时窗：异步首用的素材在 attach 前停在 (0,0)（修复后 fn 还没
  跑）而不是病灶态的 (_w/2,_h/2)——连拍中段帧的「跳变」是按需加载
  的固有瞬态，终态对就算修复正确。

## 2026-12-06 · #182（类型感知机器门：typed AST 扫 Dynamic/Reflect 存取器访问）

- **hxcpp 上经 Dynamic/Reflect.field 访问 openfl 存取器 = 写抛 Invalid
  field、读恒 null，html5 因 openfljs 存取器掩盖**（#177/#178 一族的
  机制面）：Dynamic 接收者的字段写在 cpp 上按类字段表查找，不走
  setter——openfl 有的属性（width/graphics/…）也抛 `Invalid field`；
  Reflect.field 读不调 getter 恒 null。html5 上两者都不炸是因为 openfl
  只在 `#if openfljs` 下给原型装 JS 存取器（display/DisplayObject.hx:
  1031-1033、text/TextField.hx:732-734、display/Sprite.hx:142-149），
  eval 单测/html5 构建/web-smoke 全绿、唯真机现形。防线机械化在
  `bash tools/scan_dyn_access.sh`（typed AST 判 FDynamic 写/Reflect 常量串
  读写 × openfl 存取器名集合，基线差集报红 + 注入自检——结构与用法见
  [../architecture/dyn-access-gate.md](../architecture/dyn-access-gate.md)）。
  非存取器名的 Dynamic 写不在本门（名字级无法区分素材剪辑与协议匿名
  对象），scan_dyn_writes.py 保留作 triage 线索。
- **Reflect 读在 cpp 上对协议数据对象是好公民、对 openfl 实例是地雷，
  名字级不可分**：src 全量首扫 189 键里约九成是 `Reflect.field(data,
  "type"/"text"/"name")` 读协议匿名对象——读的是数据对象自带的物理
  字段，cpp 上完全合法。但 type/text/name 又恰是 openfl 存取器名，名字
  级无法区分两类接收者（issue 边界自决），所以这些存量全进基线、门
  只拦新增。教训：翻译里要读协议键就照原版用 Reflect.field（合法），
  要碰 openfl 实例的存取器就走强类型（cast 后 FInstance）——本门的
  差集正是逼你二选一，别为躲门把合法的数据读也改掉。
- **eval 上 `Reflect.isObject(字符串)` 为 true**——JSON 形状校验
  「须是对象」必须显式排 String/Array（BaselineFile 只排了 Array，
  顶层 `'"x"'` 在那款判式里静默放行；DynAccessVerdict 初版照搬踩中，
  单测当场抓出）。写 JSON 形状校验时三个排除（null/Array/String）
  一个不能少。

## 2026-12-06 · #181（场景基线债：画面修复落地时基线重建必须扫全体受影响场景）

- **修行为的改动（哪怕纯修复）落地时，基线重建要扫全体受影响场景，漏一个
  就在下一个 agent 的轮次里爆成红**：#180 修 MaterialProxy 图标定位（构造即
  量尺寸撞上符号库异步拉起窗口 width==0 → afterAttach 重定位）时重建了
  bag-plant/harvest-all 两条基线，漏了 guide——`module/task/welcome/` 任务
  窗与 GiftItem 的奖励图标正是 MaterialProxy，guide step 5/6 的画面（领取
  任务窗弹出连拍）必然漂移。怎么发现：#181 全量场景复跑时 guide diff 红在
  steps[5].visual.frames[2]——一帧帧排：frame 0/1 图标尚未加载（库异步
  拉起窗口）与旧基线逐比特吻合，frame 2 起图标加载完成按修复后位置渲染
  才不同；请求序列与任务状态断言全绿，只有拍帧漂。定性三连钉死它不是
  抖动也不是回归：① 两份独立 fresh（并发批跑与安静重跑）**逐比特一致**
  （虚拟钟确定性协议下捕获完全确定，「并发导致漂移」假设被否）；② 其余
  5 场景与各自基线逐比特吻合（运行环境无差异）；③ SCENARIO_DUMP_SHOTS
  逐拍 dump 渲染 PNG 实证画面正常（图标居中、窗完整——正是修复的预期
  形态）。防：凡是改动**画面可见**行为的 issue，交付时 checklist 加一条
  「全部 6 个 scenario 的 diff 都跑过」——不是只跑 issue 自己点名的那
  几条；基线重建用 `run --update-record`（手册规定流程，全绿才落盘），
  重建后连跑 3 次验稳（#119 先例）。发现别人的债别顺手大改方案：#181
  只补登了 guide 一条基线，归因链写进 PR 说明。
- **480s 驱动墙钟超时会假阳性，且常在游戏内容出来之前**：与 T2/T3
  全量闸、cpp typer 扫描并跑时，harvest-all 撞 drive 480s 超时（网络
  动作的借连接/应答送达被 CPU 争用拖晚）；guide 验稳重跑两次也倒在
  引导泵送期（`引导 8000 轮仍未完成……pumped=1038`——虚拟钟下引导
  泵送靠墙钟驱动，争用时泵不够帧 ready 永不置位，连游戏内容都没
  出来，与基线/场景内容无关），ENOENT 记录不落地；安静机重跑全部
  run+diff 双绿——与手册 scenario-visual-gate.md 登记的 #111 一过性
  240s 超时同族（重跑即绿）。防：长场景别与全量闸并发跑；单轮先红
  先看是「检查点红」还是「驱动超时/引导未就绪」，后者原样重跑一次
  再排查，别把环境假阳性当回归追。

## 2026-12-06 · #184（真机问题先导日志再读代码——诊断通道本身就是交付物）

- **真机问题（非闪退的卡死/黑屏、偶发闪过、复现不了的现场）先拿会话日志
  再读代码**：旧链路（所有者口述现象 → Claude 读代码猜 → 所有者开 adb
  logcat 重现）对非闪退问题零产出（仓库果实「加载中」/重开黑屏 2026-12-04
  各查半小时收不拢）、对偶发问题丢现场、对全量 logcat 有越权面（所有者明确
  不让 Claude 接触手机——敏感信息）。防：app 自记
  `shim.DiagLog`（#184）——启动即开会话文件（保留 5 个、512K 丢老保尾），
  六类别持续打点，事后一条
  `adb exec-out run-as com.qfarm.openflfarm sh -c 'cat files/diag/session-*.log' > farm-diag.log`
  免 root 导出（命令与读法见
  [../architecture/diag-log.md](../architecture/diag-log.md)）。判「这问题
  从日志能不能定位」先于判「代码哪错了」：黑屏=看 lifecycle 停在哪阶段 +
  net 最后一条（状态/耗时/30s 无收口的卡死 WARN）；图标永远加载中=asset
  行的 pendingStall WARN 与 setContent→requestClass miss 链。
- **给 Claude 的日志=凭据出口，脱敏是硬需求不是加分项**：请求参数的值
  永不落盘（白名单 mod/act/ownerId/cId 之外一律 `key=***`，空值也打码——
  空/非空本身是信息），farmKey/g_tk/cookie/uinY/pastureKey 全族靠「白名单
  之外无幸存者」盖住，键名匹配不区分大小写。防：打点消息里永远不拼参数
  原值，带 URL 就过 sanitizeUrl/netMessage；白名单收键=扩大泄露面，必须
  过 issue 裁决不许顺手加；行为被 test/shim/DiagLogTest.hx 钉死，改脱敏
  语义先过测试。
- **epoch 毫秒不过 Int32**：Math.floor 直接吃 1.7e12 毫秒在 eval 上静默
  回绕（实测 Math.floor(1767274822123.9) → 2043263467，日期错到 1970）；
  Haxe 的 Date 也没有 getUTCMilliseconds（cpp typer 红、eval/html5 容忍）。
  防：秒=Math.floor(ts/1000.0)、毫秒残量=ts-秒×1000.0、Date.fromTime 收
  Float；收工必跑 tools/scan_cpp_typer.sh——本条就是它抓出来的（DiagLog
  会话 id 首版用 getUTCMilliseconds，单测/html5 全绿、扫描红）。
- **打点不进 deviations 但必须留 PORT-NOTE**：诊断打点是平台胶水配套
  （shim.DiagLog），翻译类里一行 `DiagLog.xxx(...)` + `// PORT-NOTE: 诊断
  打点，不改行为（// issue #184）`。防：只在汇聚点加（一类事一个收口），
  级别/类别用词表常量防拼写漂移；html5 侧一律 console.log（console.error
  任一条即 web-smoke FAIL）、CAT_TRACE 不镜像（trace 钩子保留原输出已算
  一份，再镜像=可见输出翻倍，nodeboot 的 [CmdLoadFile] 计数会漂）。
- **assets/legacy 没同步时 nodeboot 必然卡死启动**：容器里
  `export/html5/bin` 起得来但首个 `<library>` 拉取 404（nodeboot 静态回
  bin 目录）→ onFilesLoadFailed -6 → checkStart 停在 mainXML=missing、
  60s 不到 __openflFarmReady。这不是代码回归——892 条 "Could not find
  library file" 构建警告与 bin 里没有库文件都是同一环境事实。防：跑
  nodeboot 排障前先 `find assets/legacy -type f | wc -l`，0 就先
  `bash scripts/sync-legacy-assets.sh` 再构建；判「红是不是本片引入」用
  该环境事实对齐（构建警告条数==未同步库数）。

## 2026-12-06 · #181（implement 收尾：#184 诊断打点让 T1 六场景全红——「打点不改行为」止于游戏逻辑，捕获协议对真实时间 I/O 敏感）

- **症状与定性**：#184 的 shim.DiagLog 并进分支（69377b60 合 a872164e）
  后，六个场景基线**全体红、全部从 steps[0] 起漂**：plant 7 FAIL（能量曲线
  6123→6122、regionCurve 2113→2112）、bag-plant 12 FAIL（curve 3148→3135）、
  harvest-all 6 FAIL（curve 4592→4593）、refresh 3 FAIL、warehouse 9 FAIL
  （windowsTrace alpha 漂到 1e-15 位：0.2604000000000015→0.2603999999999991
  ——**有真实时间量进了显示值**）、guide 15 FAIL（curve 158617→158611）；
  其中五个场景 steps[0] 漂移后的新哈希完全相同（8d268da4…→4d0c246a…）
  ——同内容+同扰动=同漂移，是确定性的系统扰动，不是抖动。归因 A/B（同
  一棵树只翻一个开关）：DiagLog 全关（install 置 return + ioOn=false，
  TEMP 标注、验后还原）→ **六场景全绿、基线逐字节复现**（每条漂移值都
  精确回基线：6123/3148/4592/208920/alpha 逐位稳定）；只关看门狗仍红
  （armWatchdog 排除）；安静机两次 on 态运行 fresh 逐字节一致、CPU 负载
  下 fresh 变另一值（md5 5b475dc4→fce27e26、plant steps[3] 2/8→8/8 张）
  ——**on 态本身负载敏感**。六条基线全录于 #184 进树之前（guide 最近：
  79acf01d，#184 在其后的 69377b60 才进来），无一条「带钩子录的」。
- **机理**：T1 驱动协议不是完全闭环——虚拟钟只管游戏内时间与「逐轮至多
  泵 1 帧」，网络送达是真实时间（BOOT_POLL_MS=25 真实毫秒轮询 + load 回调
  真实 setTimeout(1)，nodeboot）。一个送达落在第几轮泵送之间取决于每个
  事件的真实耗时；DiagLog 在 html5 上 ioOn=true，每条 lifecycle/net/
  asset/debug 事件镜像 console.log（stdout I/O，MaterialProxy 观测链
  debug 级默认开），就足以挪动这个交错。#184 在 trace 钩子上防了「nodeboot
  可见输出不能漂移」（CAT_TRACE 不镜像），但**每事件 stdout 的真实耗时**
  不在它的验证面——PR #199 通篇无场景运行记录。
- **CI 看不见这层**：web.yml 只有 web-build（T2/T3）+ web-smoke，T1 场景
  套件不在 CI——#184 合进 main（a872164e）时无人触发；基线是无钩子形态
  录的、main 上带钩子，**任何本地跑 T1 的下一个 agent 都会撞见全套红**，
  先照本条归因再排查，别把它当自己的回归追（#181 全族 2780 库在自己的
  六场景 off 态对拍里逐字节复现，自己的改动是捕获中立的）。
- **防**：①「每事件写东西」的运行时改动（日志/诊断/埋点/控制台镜像）交付
  checklist 必须含「T1 六场景 diff 跑过」——T1 不在 CI，没人替你跑；
  ② 判红先做**嫌疑人禁用 A/B**再动基线：同一棵树只翻一个开关、其余一字
  不动，全绿才是铁证（#119/#111 先例的推广）；③ 别顺手改别人的交付物：
  DiagLog 归 #184 域，#181 只登记证据链 + 开 issue 跟踪，钩子与捕获协议
  怎么两全（限流/场景态关停开关/捕获端容差）归 #184 与 owner 裁决——
  别重录「带钩子」的基线，那是把负载敏感的抖动焊进基线。

## 2026-12-06 · #185（implement：export 增量坏态的第三形态——截断 zip 条目）

- **被 timeout/信号杀掉的构建会留下截断的 lib/*.zip，增量重建不修复**：
  openfl 的库 zip 是流式写（本地头先行、中央目录在最后），构建进程死在
  写 zip 中途 → 该 zip 条目数据不完整；后续的增量构建看到文件存在就跳过
  重处理，**截断状态被当成品**。症状与 #145 双包裹同样诡异但不同栈：
  nodeboot 在任何游戏日志之前直接 uncaughtException `Error: Eof`（
  haxe_zip_Reader.readZip 扫第一个条目就撞文件尾）。判别：
  `python3 -c` 扫 zip 尾有没有 `PK\x05\x06`（EOCD）——874/892 缺 EOCD
  即此形态（zlib 流式解压能得前半截字节但 eof=False 实锤截断，不是
  「zip 格式差异」）。修法同族：`rm -rf export/html5` 后**让构建跑完**
  （892 库的全量构建在容器里要 10 分钟以上，前台 timeout 给足或直接
  后台跑）；防：被打断过的 export 一律当脏态，别在半成品上判红绿——
  与 lessons #111（lib 空）、#145（双包裹）同一族训：基建态先用 plant/
  裸 nodeboot 验证再修代码。
- **打包类（package shim.xxx）可以直接引用根包类型（FarmLite 等）**：
  Haxe 的类型查找对根包类型全局可见，shim 层回调 host 文档类实例不需要
  import 技巧（eval 实测编译通过）。私有方法仍能跨模块调——
  `@:privateAccess host.method()` 是表达式级元数据，编译期访问旁路。

## 2026-12-08 · #181（implement 收尾：扫描类工具与手动构建并发 = obj 缓存双写，截断 zip 跨构建传染）

- **scan_dyn_access/scan_cpp_typer 在 export 缺位时会自动拉起自己的 html5
  构建，与手动构建并发 = 共享 `export/html5/obj/libraries` 缓存双写**：
  #181 本轮在手动全量构建期间把 scan_dyn_access 起进后台，它发现
  debug.hxml 不在、自动开第二个 `openfl build html5`——两个 `swf process`
  用同一 targetDirectory 写同一 obj 缓存。scan 任务被后台时限杀掉时
  正在写的 zip 截断（恰好 4096 字节单缓冲页、226 个 Seed 家族 + 6 个
  fish_seed 共 232 个）；手动构建后到、看到缓存文件存在跳过重处理，
  把截断品拷贝进 bin/lib——#185 第三形态（截断被当成品）经缓存层的
  跨进程传染版。判别同族：zipfile/EOCD 扫两层（obj/libraries 与
  bin/lib 同 232 个 byte-identical 实锤拷贝链，mtime 全是最终写入
  时刻、认不出肇事时间——**坏态判别靠 EOCD，不靠 mtime**）；修法：
  删两层坏 zip 后增量重建只重处理这 232 个（分钟级），不用全量重来。
- **EOCD 只是第一关：并发双写的交织污染是「结构完好、内容 CRC 坏」
  的第二形态**：截断修完后 nodeboot 仍 `uncaughtException: Invalid
  Zip Data`（readEntryHeader——区别于截断的 `Error: Eof`），全量
  `zipfile.testzip` 扫出 121 个 CRC 坏 zip（EOCD 全绿、obj/bin 两层
  同集），截断集之外再藏一批——交织写把两个构建者的字节流混进同一
  文件，长度/目录都合法、解压校验才现形。全量检测链：EOCD（截断）
  → testzip（CRC 污染）→ nodeboot bare-boot（端到端）；修完每一层
  都复扫全量再进下一步，别把「修了 232」当成「修完了」。并发写污染
  不出 CRC 合法但内容串库的 zip（逐文件交织只在同路径写者间发生），
  所以 testzip 全绿即内容可信，不需要逐资产对账。
- **防**：scan_cpp_typer/scan_dyn_access（与任何「debug.hxml 不在就
  自动构建」的工具）必须等手动构建跑完再启动——export 缺位时它们
  不是纯扫描而是隐身构建者；反过来手动构建前也别让旧 export 里混进
  别的构建产物。并发事故后别信「构建 exit 0」，先 EOCD 扫
  obj/libraries 再判绿——exit 0 只证明编译器没报错，不证明磁盘上
  的 zip 完整（本例构建全绿、232 个坏 zip 静默落盘）。

## 2026-12-08 · #181（implement 收尾：T1 基线重采的归因 A/B 法 + boot-stall flake 与视觉红分层）

- **merge 后六场景全红的归因法＝嫌疑人还原 A/B**：合并进来的改动把捕获
  时序/渲染面动了（#203 BootRetry 的 haxe.Timer(500) 看门狗往虚拟钟队列
  插周期事件、#204 NumAnimation Reflect.setProperty 让金币文本按原版逐帧
  动起来），全场景逐帧哈希翻但 requests/state/指纹逐键全同。归因不要猜：
  `git show <merge-base>:<path> > <path>` 把嫌疑人文件还原到 merge-base
  （**只动 worktree 别动 index**——merge 开着时 `git checkout <ref> --`
  会污染暂存区），增量重编（分钟级）跑一个探针场景：回到基线哈希＝分叉
  全部来自这些已合并改动（「预期内的渲染面演进」，可重采）；回不去＝有
  未登记跑偏，不许重采。guide 这类纯 UI 场景 step0 也翻 = 捕获时序扰动
  的特征（看门狗定时器改网络应答落帧位置），别只盯着「哪张图像素不同」。
- **重采执行三件套**（scenario-visual-gate.md 协议的实操补）：①
  `--update-record` 跳过新旧比对直接重写，没有「收获曲线逐点 >0」的机器
  闸——重采后必须手工校验（curve 全非零、steps/pass 完整）才算落盘合法；
  ②重采必须在**最终交付态**跑（本轮差点把诊断用 hook-off 态烤进基线）；
  ③无旗标复跑验稳：绿＝复跑记录与基线逐字节同（每事件 console 镜像在本
  轮 plant 实测不影响捕获内容——hook-on 重采与 hook-off 观测逐哈希同，
  与 #184 条的负载敏感教训互补：单场景单机的实证，别当普遍结论）。
- **boot-stall flake 与视觉红分层**：`引导 N 轮仍未完成：inFlight=0
  muts=20 ready=undefined`（muts 冻结、ready 永远 undefined、drive 480s
  超时、fresh 不落盘）是驱动级 flake——死在第一个场景步骤之前，与基线
  内容无关，重跑到绿是合法处置（不是「烤不稳定基线」）。判别要点：视觉
  红有 fresh 落盘 + 逐步对比报告；boot-stall 是 ENOENT no fresh。本轮
  10+ 次全场景运行中遇 2 次（warehouse/plant 各一），安静串行下也复现，
  不只 CPU 竞争——CmdLoadFile 已发 farmui_full_v_40.swf 但 zip 请求从未
  发出、done 事件的游戏侧处理链无声断裂，成因未查明，独立修复 issue
  跟进（勿在本轮顺手修）。

## 2026-12-09 · #211（boot-stall 取证链：注入必须自证生效 + inFlight>0 轮询重置陷阱 + 成因静态排查结论）

- **注入复现必须自证生效，证明形式是报告里的标记，不是「我设了变量」**：
  SCENARIO_SWALLOW_LIB 与注册表 id **全等比较**——`farmui` 不等于
  `farmui_full_v_40`，错 id 注入空转，整场跑就是一次普通运行，它的任何
  观察（zip 有没有 send、注册表有什么）都不能当「注入演示」的证据。
  判别钉：recordStart 是**先入表再吞**（LoadForensics.hx），注入真轮到
  ⇒ 注册表必有该 id 的 pending 条目**带注入标记**；报告里没有这条 =
  注入从未生效，整场作废重来（本单前一版手册把一场注入空转的运行写成
  「注入演示活体实锤」，review 驳回——机制上互斥的叙述必然是证据读错）。
  对照演示：错误 id（`farmui`）应跑出健康零输出——若反而 stall，那是又
  撞上有机 flake，不是注入的证明也不是注入的反证。
- **「在途即活跃」的无条件计时重置会废掉发出未答形态的 stall 检测**：
  引导轮询的活动分支 `inFlight>0 || muts 变化` 里若无条件刷新静默计时，
  「send 已见、应答永不到」（#111 借连接家族 boot 同构）形态 inFlight
  恒 >0、muts 冻结——每轮都被当活跃，60s 疑似阈值永远到不了，取证报告
  对该形态不存在。防：计时只随网络动作真正落地（mutations 变化）重置；
  inFlight 只决定「能不能泵」，不参与「网络死没死」的判定。检验手段：
  SCENARIO_HOLD_PATH 注入（mock 服务端永不应答单路径）确定性复现该形态，
  报告必须在 60s 量级出现——没有这条注入，这类逻辑错误只能靠有机 flake
  偶发验证，而 flake 两周才撞一两次。
- **muts 冻结值是断点位置的机器读数（注入对照实证，2026-12-09）**：
  mutations 计 send+done 双端，串行链上断点位置直接映射冻结值——注入
  吞 farmui（zip 未发）冻 20、hold farmui zip（send 已计无答）冻 21，
  恰差 1。#181 有机 flake 冻在 20 ⇒ **断点在 farmui zip send 之前**
  （addon done → completeHandler → loadItem 段内），传输层丢包族（#111
  借连接）在 boot 期会以含 send 的冻结值出现——游戏侧断链与传输挂死
  从此按「冻结值含不含那次 send」可分。读法以最近网络事件尾条为准
  （尾条 done ⇒ 断在下一环发起前；尾条 send ⇒ 断在应答/交付），不以
  20/21 字面值为准——绝对值随 boot 前置链平移。
- **成因静态排查结论（#211 登记，未定位，供下次有机捕获后接续）**。
  已知约束（都核实过）：①flake 现场 inFlight=0 ⇒ 排除 nodeboot FIFO
  释放队列的「更早请求黑洞压住一切」死锁（那样 inFlight 恒 ≥1）；
  ②addon→farmui 链端到端同步（lime readyStateChange → promise.complete
  → openfl COMPLETE 派发 → completeHandler → loadItem，逐层读过
  lime 8.3.2 / openfl 9.5.2 源码）⇒ 健康跑同 drain 跟出 farmui send 是
  结构使然（对照演示实证：网络动作 #21 = send farmui zip、#23 = 同 drain
  内 done+send farmui2），断点在链内部的形态只能是**逻辑性短路**
  （无声，异于异常的 uncaughtException 有声死）——但同步代码两次运行
  输入相同不可能间歇失败，间歇性 ⇒ 必有时序敏感段参与，嫌疑收敛到
  「虚拟化定时器（ImageShim 解码/图片加载完成）与真实 XHR 交付的相位差」
  喂进某个状态分支；③lime 8.3.2 实锤缺陷：HTML5HTTPRequest 图片走 XHR
  的 error 分支漏 activeRequests--/processQueue——出错一张图永久漏一格
  17 并发槽（nodeboot 里头像等 off-origin 图片必走这条），槽位单调
  漏损 + 并发突发是间歇性拥堵的候选燃料，但 nodeboot 图片完成走
  setTimeout 虚拟化、泵帧照走会排空，**拥堵不能构成永久 stall**，
  只能当放大器不是栓子；④BootRetry 看门狗排除：健康 boot 仅 ~90-150
  泵帧（4-6 虚拟秒），25s 阈值在正常路径到不了，stall 后触发只是装
  饰层显示、无行为分支（不重启不清状态），既非栓子也非放大器。
  下一枚钩子位置不变：LoadManager completeHandler 入口 / afterComplete /
  loadItem 三处定点 DiagLog 心跳（「completeHandler 进没进」一层二分），
  但须先想清楚预期捕获什么再立项——静态能确认的都确认了，缺的是有机
  捕获的注册表/recent/lime 探针三源现场（取证链就是为此交付的）。
- **验证方法论补一条**：怀疑「某条链是同步的」别靠读代码印象——
  lime Promise.complete 的监听器同步跑、openfl COMPLETE 同步派发，
  但 lime Promise 是**一次性栓**（complete 在 error 之后静默 no-op，
  反之亦然），事件双发或误发会把后续终态静默吞掉；排「无声断裂」时
  先问「有没有一次性栓在链上」再问「链哪环依赖时序」。

## 2026-12-09 · #213（implement：捕获态关停 DiagLog console 镜像——无人消费的输出不进捕获环境 + 负载判别实验的三层分类）

- **「在捕获里无人消费的每事件输出」不该付它的真实耗时税**：T1 判定
  三个面（帧哈希/能量曲线/请求序列）里，请求序列来自 mock 服务侧
  myncLog、帧哈希来自游戏内视觉模块、TEXTLOG 明记不进记录——stdout
  里的 DiagLog 行进不了任何判定面（逐行核实过 scenario.mjs 的记录
  装配），但它的 console.log 真实 I/O 耗时（pre-measure：p50
  0.016ms/行、尖峰 24.8ms/行）会挪动真实网络交付与泵帧边界的交错，
  CPU 负载下放大成漂移（lessons 2026-12-06 #181 条实证）。处置不是
  限流/缓冲（它把崩溃现场最关键的尾巴行关进 buffer——卡死永不
  flush，恰恰削弱诊断通道存在的意义；且 flush 成本只是移位不是消除），
  是**场景态开关**：宿主（nodeboot --visual）执行 bundle 前置
  window.__openflFarmDiagMirrorOff=true，DiagLog.log() 在 formatLine
  之前整体早退。簿记/看门狗（netInFlight/pendingAssets/5s Timer）
  不关——它们与交付形态一致属捕获中立，基线就在「看门狗在」终态录的；
  sys/android 的 files/diag 落盘通道（#184 真机诊断交付本体）与此开关
  无关、永远开。给捕获环境加「每事件写东西」的运行时行为前先问一句：
  这个输出在捕获里有人读吗？
- **关停开关三件套，缺一就是暗坑**（issue 登记要求「为什么关、何时
  开、不许默认静默」）：①只有视觉捕获宿主显式置标——浏览器
  devtools、web-smoke（playwright 真浏览器，核实过 harness/smoke.mjs
  走 chromium 不经 nodeboot）、非 visual 裸 nodeboot 镜像照旧（本单
  实证：裸跑 36 条镜像行、零关停宣告）；②宿主每次捕获启动打一行
  关停宣告进 stdout（`[nodeboot] DiagLog console 镜像已关停/保留`），
  跑捕获的人从日志直接看到本环境镜像在哪；③排障 override
  `SCENARIO_DIAG_MIRROR=1` 恢复镜像——复刻「嫌疑人禁用 A/B」
  （lessons #181 条同款方法）时必须能回到 on 态。机制四象限全部实证：
  抑制态 0 条 DiagLog 行/恢复态 49 条，安静机与负载下一致。
- **验证方向选在「on/off 两态都逐字节复现」**：基线录于 hook-on 终态
  （镜像在），on 态逐字节一致只证明「没动形态」；off 态（本单落地位）
  也逐字节一致才是「关停后仍是基线录制时那台机器」的实证——安静机
  上每事件成本被 REAL_IDLE 窗吸收、不跨窗（lessons #181 末节预言）。
  本单落定：off 态六场景连跑两轮（12 次捕获）+ on 态六场景一轮
  （6 次，另加早前 A/B 单场景 1 次），全部跑绿且对提交基线逐字节
  一致（曲线逐点回原值：plant harvest [6122,4015,3271,1996,668,
  2100,1922]、warehouse [208919,205552,204169,188287,2858]）。
  防「静默重录」用备份+cmp 字节门——跑绿不够，落盘记录必须和基线
  逐字节同，不一致即判红并恢复基线。
- **负载判别实验先把红分三层再下结论**——三种红机制完全不同：
  ①boot-stall flake（引导未竟、fresh ENOENT，#211 族，驱动级，处置=
  重跑）；②预算耗尽型超时（`ready=true`、步骤在推进只是慢——480s
  预算按安静机校准，3/6 核负载把单场景拖到 10 分钟+，必然撞线；
  `--drive-timeout` 是按墙钟的预算不是判定语义（泵计数确定性不受
  影响），负载实验合法放大到 900s）；③视觉漂移（capture 完成但
  FAIL 行在——唯一的内容级红）。混为一谈会把环境层证据当内容回归
  追、或反过来漏掉真漂移。本单实证：3 burners/6 核 + 900s 预算下
  on/off 两腿都逐字节绿——漂移是负载乘概率（静默窗本就是吸收设计），
  单样本不漂不构成反证也不构成证明，修复的立足点是「零消费+削边际」
  而非「必现漂移」；10 burners 超额订阅档 boot 链本身即断（muts=10/
  muts=22 各见一次、on/off 无差别）——判别实验必须在 boot 能完成的
  负载档做，极端档只能证明「boot 包络外无捕获」。muts=22 是 #211
  家族的新冻结值（farmui2 zip 双端 done、swf 注册链内断），但发生在
  极端负载下，只能算负载放大变体不是有机捕获，不作成因证据。

## 2026-12-09 · #213（implement attempt 2：被截断的 openfl 资产嵌入会把空 zip 当「最新」传给增量构建——捕获前 zip 完整性要验 + attempt 2 复核七轮逐字节绿）

- **harness 杀掉资产嵌入中的 openfl 构建 = export/html5/bin/lib 留下空
  zip，且增量构建不救你**（attempt 2 环境踩坑实录）：全量 html5 构建
  在本容器（6 核）要 25 分钟以上（资产已同步时逐库嵌 zip，CI 上同工作
  11 分钟），撞 harness 默认 10 分钟后台时限被 kill。被 kill 时还没写到
  的库 zip 以**0 字节文件**留在 bin/lib/（实测 1461/3671 个空）——
  重跑构建时 openfl 按时间戳判它们「最新」跳过重写，exit 0 干净收尾，
  运行时 `AssetBundle.loadFromBytes` 在首个 zip 上 EOF 秒崩（
  `haxe_zip_Reader.read` → uncaughtException，boot 未到 ready）。
  症状极其误导：六场景全部 4 秒即崩、形态像 boot 级内容回归，实为构建
  产物残缺。**处置**：`rm -rf export/html5` 干净重建（必须给足时限，
  后台跑要用不限时的最长窗），或至少
  `for f in export/html5/bin/lib/*.zip; do [ -s "$f" ] || echo BAD; done`
  验一遍零字节。**防**：容器里全量构建永远按 30 分钟以上的预算起后台
  任务；跑场景前 zip 空检一行顺手带上。之后复核验证七轮（六场景
  off 态 + plant on 态 SCENARIO_DIAG_MIRROR=1）全部 exit 0 且对提交
  基线**逐字节一致**（cmp 字节门，git 确认 record 零改动），四象限数字
  与 attempt 1 逐字复现（off 态 0 条镜像行/on 态 49 条、关停与保留
  宣告各按态打印、非 visual 裸 nodeboot 36 条镜像行零宣告）——同 commit
  复核级证据，#213 落地位稳。
- **web-smoke 红的归属先看死在哪个步骤**：attempt 1 的 CI 红死在
  `npx playwright install --with-deps chromium` 的 apt 环节（runner 镜像
  换代 26.04，playwright ^1.49 的 --with-deps 包单里 fonts-unifont/
  xfonts-cyrillic/fonts-freefont-ttf 在新镜像已不存在，E: Unable to
  locate package exit 100）——死在**任何项目代码被下载执行之前**，与
  分支内容零关系（web-build 同分支绿）。修法（升 playwright 版本 /
  钉 runner OS 版本 / 拆 --with-deps 手装依赖）三选一都落在
  `harness/package.json` 或 `.github/workflows/web.yml`——agent 写面外，
  归 pipeline:repair 立项。判别法：CI 红先读「红在哪步」，死在环境
  装载步（setup-node/install/apt）的红不要进代码归因。

## 2026-12-10 · #215（android CI 红：dce 锚规模超千后 hxcpp 单 TU 段错误——族级锚一律分块）

- **锚规模超千后 hxcpp 单 TU 会段错误，族级锚一律分块**。#181 生长档族
  2780 个符号 shim 并进 SymbolClass.dceAnchor 后，单数组锚着 **3918 个类
  引用**，SymbolClass.cpp 成为引用近四千个类结构的巨型 TU——NDK clang-17
  （hxcpp 6.0.0-rc.2，android-debug-v7）编 ~60s 后编译进程被 signal 11
  杀，首跑+手动 rerun 同形（run 48199072919）；web 侧全绿（编译列表
  2400→5208 个 cpp、各 Crop_*.cpp 小文件都编过，**唯独 SymbolClass.cpp
  这一个 TU 死**——web CI 看不出这一层，android 绿才是真验收）。实证
  阈值：1138 条（#181 合并前）green，3918 条确定性 segv。修法：族锚
  2785 条按类名序拆进 `src/shim/DceAnchorCropStage*.hx` 分块锚类、每块
  ≤800（对 green 实证留裕量），SymbolClass.bindAny 的合并循环消费各块
  `entries()`——链同形分层（bindAny（启动链必达）→ 块类.entries() →
  族内 shim 各自 @:keep）；**种子族与其余 1133 条锚留 SymbolClass 原位**
  （1138 green 实证形状，最小扰动）。教训：往 dceAnchor 里并族条目时不只
  要算 dce 语义，还要算 **TU 尺寸**——反射查名的符号族（作物分档、鱼
  动画这类上千成员的族）并进前先算类引用总数，超千就分块；生成器
  （tools/gen_crop_stage_shims.py，幂等只补差集、块满开新块）与对账门
  同步把「每块 ≤800、跨块不漏不重、主锚零族条目残留、块类被主锚引用」
  钉进断言（test/CropStageLibrariesTest.hx 不变式 9-12，剥注释词边界扫描
  ——块/主锚的注释提及类名不算数）。

## 2026-12-14 · #230（容器构建竞态：被杀的后台构建与新构建共用输出目录，zip 静默零字节）

- **重建 html5 前先清 export/ 并确认旧构建真死了**。后台全量构建超
  timeout 被 harness 杀时，杀的只是壳进程链上被跟踪的那个——构建
  内部 fork 出的 java/neko 子进程可能继续活着写 export。此时直接起
  新构建，两个进程交错写同一批 lib zip：出来的 zip 一部分零字节
  （#230 implement：1616/3673 零长度），zip 目录损坏在 nodeboot 侧以
  `haxe_zip_Reader.readBytes Eof` 崩 boot，现象和「构建没编完」
  一模一样、极具迷惑性。判别：`ls export/html5/bin/lib/*.zip` 看
  时间戳是否被切割成两批 + 零字节计数非零（既有 #213 条的一行空检
  抓得住零字节、抓不住「看起来都在但目录损坏」——时间戳分两批是
  竞态指纹）。防（与 #213 条互补、不重复）：重建前
  `rm -rf export/html5`（反正全是产物）；`ps aux | grep -E "lime|neko"`
  确认旧构建族真没了再起新的；新克隆侧同样顺序——sync-assets →
  单次构建 → zip 空检，中途不重启。
- **`scan_cpp_typer.sh` 与 html5 构建绝不能并发**（#230 当场上演第二回）：
  debug.hxml 在库处理段（二三十分钟）**之后**才产出，扫描启动时它不在
  就按头注引导「先跑一次 openfl build 生成」——又一个全量构建进同一个
  export/html5，两个构建交错写 zip、互相把对方拖到卡死。机械自检的两条
  扫描必须**串行**排在 html5 构建完成后，不要图快并行起后台。

## 2026-12-14 · #231（implement：触屏悬停合成——openfl 事件派发通道与 Flash 不同构的两处）

- **openfl 的捕获监听有两个结构性死点，且「有意义的 target」经常不是
  命中叶子——合成 roll 必须逐层、无条件、无短路**：
  `__dispatchEvent` 里 `listener.useCapture == capture` 逐监听器判定，
  at-target 期 `capture=false`——**useCapture=true 的监听器在
  at-target 永不触发**（与 Flash 不同：Flash at-target 两类都发）；
  且 `hasEventListener` 把捕获/非捕获监听混记同一张 `__eventMap` 表，
  分不出「只挂捕获」的层。于是照译的 `useCapture=true` roll 监听
  （FarmLandsView.hx:247-248，地块长按出 LandInfoTip 的唯一入口）要
  收到事件，**只有一条路**：事件派在它下方的子孙上，让完整捕获路径
  上行经过它（eval 实证：叶子派发 → parent capture 收到
  `target=leaf` phase=1）。但光保证叶子一发还不够（#231 review-impl
  第一轮修法方向，eval 对照组反证零投递）：作物覆盖的地块上命中
  叶子是 `__crop__` 素材实例（整条地块子树无任何 mouseChildren=false，
  Crop/地块图都是可交互子孙），叶子那发的 target 过不了原版
  onMouseEvent 的 `target.name` 过滤——原版悬停出作物详情靠的是打在
  **LandItemRender 本体**上那一发（target=LandItemRender），而它
  没有任何 ROLL 监听。原版 Flash 桌面这功能是好的，反证 Flash 逐层
  roll 对无监听对象也发——openfl 原生 hasEventListener 短路
  （「ROLL 不冒泡可以跳」的注释）**本身就偏离 Flash 语义**，连在
  html5 桌面上都让这条链死亡（html5 行为冻结、本单只修 android）。
  防：合成 roll 命中链上祖先-or-self（含叶子）逐层各一发、
  外层→内层、无条件无短路；凡「捕获监听器没触发」类问题，先查
  openfl 两个死点、再查 target 是不是命中叶子这个假设，别假设
  openfl 事件派发与 Flash 逐字同构。
- **`Stage.__onMouse` 同一次调用里先派 UP/CLICK、后补 over/out 过渡**：
  触屏手势层若按「手势进行中」判定吞原生 over/out，会在 MOUSE_UP 入口
  结帐回 IDLE 后漏掉同一调用尾段的那发过渡 over——刚合成的 out 收起
  Tip、原生 over 又把它顶出来，症状与要修的 bug 一模一样。防：原生
  MOUSE_OVER/MOUSE_OUT 一律无条件吞（事件在 android 上全是触摸合成、
  本无真悬停），例外只留自家合成（m_synthesizing 闸）；拦截条件别耦合
  手势状态机。**吞不下的型别漏**：ROLL_OVER/ROLL_OUT 原生走
  `__dispatchTarget` 只 at-target、无捕获阶段可走——stage 捕获监听对
  原生 roll 永远收不到，按下即穿透到 at-target 非捕获监听：不只
  hover-state 视觉（LipiSkin 换帧），**直挂 ROLL_OVER 的 showTip 系
  监听（ToolBar/ToolBoxBar/NavigationBar）也穿透**——按下即出小提示。
  好在触屏的 out 有双兜底：原地手势由合成层补发 ROLL_OUT 收掉（模型
  抬起/移出即发 SynthOut），**拖动由原生移动流自然收掉**（lime 按住
  拖动持续合成 mousemove，hit target 一变原生过渡补发 ROLL_OUT）——
  所以「PENDING 期拖出容差、契约钉死无输出」并不会残留穿透出的
  提示。引擎结构约束，只能登记穿透与处置依据，别写「四型无条件吞」
  这种过不了审查的话。

## 2026-12-14 · #229（九宫格皮肤十字缝/发糊：「实查全部 bounds 为整数」是没真查）

- **「实查全部 X 为整数/为零/不存在」类断言，没在底表上逐枚验证过就别写进类头**——它会替后人关掉一整类 bug 的怀疑方向。#107 的 Scale9Skin 类头写「实查全部皮肤符号 bounds 为整数」，实际 farmui_full_v_40 全 44 枚 scale9 符号近半非整（ItemBg y=-0.5、TabSelected x=0.5、WindowBg 502.05×312.1，grid 坐标普遍小数）——真机背包格子十字缝（接缝 0.5 逻辑像素）、页签竖边折点全在这一族上，而补偿代码的取整设计整整一年按「整数前提」免检。防：写这类断言时把逐枚参数底表落进测试常量（FARMUI_GRIDS 先例——44 枚 grid/bounds 全量表驱动跑不变量），类头只引用底表不复述结论。
- **切与铺必须共用同一组取整边界，取整只发生一次**：旧实现切点 round 而落位用未取整 dst（两套边界），任何非整数输入都在接缝漏缝。修法形态：在最终栅格空间（含设备倍率 k）一次性算整数切点，切片位图按它 copyPixels、落位边界用 span/k 反推——相邻片边对边是同一浮点值来源，无缝无叠是构造出来的不是算出来的。同族判据：压缩判式的基准也必须用取整后的位图边条和（自然边条和会漏判 [l+r,(span0+span2)/k) 区间，中心片算成负宽）。
- **按设备倍率栅格化矢量皮肤**：舞台整体放大 k 倍（真机 ≈2.285）时，1x 栅格化的位图皮肤随舞台放大=低分辨率位图，矢量件（按 renderTransform 光栅化）反而清晰——「位图糊、矢量锐」是分辨率链不是滤镜/cacheAsBitmap（滤镜与缓存位图按 __renderTransform 走设备分辨率，#229 共同背景节已证）。修法：BitmapData 尺寸与 draw 矩阵同乘 k（矩阵写法 scale(k,k) 后 translate(−px·k,−py·k)——translate 不分量乘 scale、直接加在 tx/ty 上），切片落屏 scale 除 k 归一；倍率取值与 PlayerBox 视口重映射同公式（windowW/SCENE_WIDTH），html5/桌面固定窗恒 1。

## 2026-12-14 · #239（implement：方法闭包作 Dictionary 键在 hxcpp 不去重——真机确认框正文下移压按钮）

- **AS3 以方法闭包作 Dictionary 键，翻译到 Haxe 静态目标必须用
  `Reflect.compareMethods` 去重**：AVM2 同一方法两次提取的闭包相等，
  `dict[m] = rest` 同键覆盖即去重；Haxe 的 cpp 目标每次 `obj.method` 都
  `new CMemberFunction0(方法名, this, fn)`（hxcpp `include/hx/DynamicImpl.h`
  的 `CreateMemberFunction0`）、eval 同形态实测——ObjectMap 按身份存键 →
  同帧同方法存两条、重放两次。js 是例外：`$bind` 按对象缓存方法闭包，
  恒等身份本就去重——**html5 CI 绿而真机红的分叉形态**（UIComponent.
  renderCalls：CI/PC 只重放一次 setSize，真机重放两次，正文整块下移
  44px ≈ `_confirmIcon.y = 40`、压到按钮上沿）。修法：`set` 前遍历现有
  键 `Reflect.compareMethods(key, 新提取)`，命中复用旧键只更新参数（后写
  覆盖，与 AS3 同键覆盖同义）。三目标语义已核：cpp `__hxcpp_same_closure`
  （`src/hx/StdLibs.cpp`）比 receiver 指针+方法名+函数指针、eval 实测同义
  （不同方法/不同匿名函数/不同实例均 false）、js 恒 `==`。全仓普查：以
  方法闭包为键的 Dictionary/Map 仅 `UIComponent.renderCalls` 一处，其余
  Dictionary 键为 Int/String/DisplayObject/EventDispatcher（身份语义本就
  正确）、TimelineProbe 的函数是 Map 的值不是键。
- **PORT-NOTE 声称「幂等、行为等价」前，先核验被调函数是否依赖执行顺序**：
  UIComponent.hx 曾写「同一方法 delayCall 两次存两条应用两次，setSize/
  setEnabled 幂等行为等价」——ConfirmWindow.setSize 先按 `_confirmIcon.y`
  旧值算正文 y、后才放图标 y=40（先算后放，ConfirmWindow.as:75/:90），
  同帧第二次执行读到已更新的图标 y、正文整块下移，重放两次不等价。逐行
  量像素的定位法：两边行距一致（27 逻辑 px）而整块差 44 ≈ 图标 y 值，即
  「整块平移、非设备字体行高」，先把字体差异排除再查代码。防：写「等价」
  断言时把被调方法的读写顺序过一遍；跨目标 PORT-NOTE 要对它覆盖的每个
  目标有一手证据（当时的「幂等」只有 eval/html5 行为支撑，cpp 从未验过）。

## 2026-12-14 · #240（implement：openfl 挂 styleSheet 先重解析后赋值——商店「交流论坛」真机丢红）

- **openfl 9.5.2 先 text/htmlText 后挂 styleSheet 时样式不生效（set_styleSheet
  先重解析后赋值），挂样式表一律走 shim 辅助函数**：TextField.hx:3092-3114
  在 __isHTML 时调 set_htmlText(__htmlText) 重解析发生在
  `return __styleSheet = value` 赋值之前——重解析消费的还是旧表（首挂 null），
  挂表前已写入的 htmlText 里的 a:link 永不生效；Flash 挂上样式表立即对现有
  htmlText 重新应用（PC 商店「交流论坛」红色，真机深灰即丢此）。缺陷全目标
  共有（html5 同样不红），eval 探针复现形状：不回写时 color=0 黑、
  font="Times New Roman"。修法形态：`As3.setStyleSheet`（先赋值、再在已是
  HTML 时回写一次 `tf.htmlText = tf.htmlText`）；「已是 HTML」用
  @:privateAccess 读私有物理字段 __isHTML——纯 text 字段无条件回写会被
  set_htmlText 拉成 HTML，Flash 挂表不动纯文本的形态就漂了。防顺带：全仓
  `.styleSheet =` 普查只有「先文字后挂表」两处（ShopView.as:427 /
  RedUpWindow.as:601）受影响，先挂表后写文字四处（SimpleConsoleWindow/
  ShopTin/ShopTool/ProfileCost）openfl 原生正确（set_text 在 __styleSheet
  != null 时自带转 set_htmlText），别顺手全改走通道；本修复是还原原版行为，
  不进 deviations。

## 2026-12-15 · #245（implement：移植层计时器错域——eval 上 openfl.Lib.getTimer 与 shim.As3.getTimer 是两个域，直钉 _clientTime 的测试锚点全漂）

- **`flash.utils.getTimer` 的一一映射是 `openfl.Lib.getTimer`，换走 shim 前先想清楚「谁和它对表」**：CommonData.as:133/:147 的 setter 记 `_clientTime=int(getTimer()/1000)`、getter 叠 `floor(getTimer()/1000)-_clientTime`——整套漂移公式的自洽性只要求**同一个**计时器。issue #7 把它换成 shim.As3.getTimer（进程启动毫秒，修 eval 纪元回绕为负时 trunc/floor 差 1 秒），单侧看没问题；但 eval 上 openfl.Lib.getTimer = `Std.int(Sys.time()*1000)` 是**纪元毫秒 Int32 回绕值**（~24.8 天一次符号翻转），与进程毫秒两个域永不相遇——任何按 `openfl.Lib.getTimer` 直钉 `_clientTime` 的测试（CardsGameControllerTest.pinServerTime 式）锚点漂离钉值整整一个计时器读数，签到活动窗判定恒 false、19 连红全是同一根因。修法：CommonData 的 import 归位 `openfl.Lib.getTimer`（js/cpp 上它本就是进程毫秒、与 shim 同义，改写只在 eval 上有意义）。
- **同一计时器做锚还要量化同侧**：原版 setter `int(x/1000)`（向零截断）与 getter `Math.floor(x/1000)`（向下取整）在 flash 上不可分辨（getTimer 恒非负）；eval 纪元回绕为负的日子两者差 1 秒，setter 后回读的定点断言（FRequestTest 的 farmTime="1700000000" 式）半数日期必炸——正常化两侧统一 floor 是不可观察差（负计时器在 flash 上不存在），比「半周期红」强。这是 #7  shim 化本已收掉、归位时差点原样请回来的坑：归位前先把 shim 当时要修的问题重推一遍。
- **eval 解释器对「Int 表示的 Float × Int 字面量」按 Int32 回绕**：`serverTime * 1000`（1332676800×1000）在 eval 得 1236938240 而非 1.33e12——js/cpp 静态类型走 double 无此坑，故只有 eval 测试现形（活动窗比较恒 false）。定式 `* 1000.0` 强制 double 乘（FarmLand.hx:201 先例；AS3 Number 本就是 double，语义不变）。凡纪元秒/毫秒级的乘除在 eval 测试面出现的，字面量一律带 `.0`。

## 2026-12-15 · #245（implement：杀掉后台 openfl html5 构建会让下一次构建的 lib zip 成批截断）

- **后台 html5 构建被 kill 只杀头进程，neko 子进程链（lime tools → swf process）存活**：`haxelib run openfl build` 的进程链是 sh→haxelib→neko run.n→neko tools.n→`haxelib run swf process`（单进程串行处理全部库，本容器 ~35 分钟）。后台任务到时限被停掉时杀的是壳层，底层 `neko swf process` 继续跑；它清库输出的目录是共享的 `export/html5/bin/lib/`，下一次构建的同一步骤会**和它并发写同名 zip**——两写者各 O_TRUNC 后交错写，产物长度按靠后写者定格、其余区段是零洞或混合字节。表征：整目录 zip 呈「完好（全程未受干扰的小文件）/ 4KB 整倍数截断 / 零字节」三态混合，且全部 mtime 同属第二次构建（旧文件全被重写，看不出两个写者）；`haxe.zip.Reader.readZip` 读中央目录直接 Eof。最小复现证伪了「neko FileOutput 不 flush」假说（裸写 zip 全尺寸完好），Concurrency 是唯一解释。修法：`rm -rf export/html5` 后干净重建（必须没有任何旧构建残骸在跑）；**教训：别杀后台 openfl 构建**——宁可等它跑完。要杀先 `pkill -f "swf/3,4,0"` + `pkill -f "lime/8"` 把整条子进程链杀净再清 export。
- **RenderGate 的「缺 zip」报错之外要防「坏 zip」**：`node tools/RenderGate.mjs` 报 `异常: Eof`（zip 读取 Eof）且**多个**资产同犯时，先验目录完整性再怀疑资产内容——一行 python 普查（is_zipfile 全目录）秒级分诊；单资产 Eof 才是素材自身问题。这条与 #245 无关却差点吃掉的排查时间：CardsGameWindow_v_0.swf 审计全绿、结构正常，Eof 纯是 zip 截断。

## 2026-12-16 · #246（implement：Haxe Date 构造器溢出小时自动归一化——AS3 setHours 模式免垫片；Array.reverse() 返回 Void）

- **Haxe `new Date(y,m,d,h,mi,s)` 构造器自动归一化溢出分量**（eval 实证
  `new Date(2009,11,1,30,30,0).getHours()==6`——30 点进位次日 6 点）：
  AS3 的 `new Date(2009,11,1,h); d.setHours(h+8); d.getHours()` 溢出进位
  模式（HealthModel.checkTimeCanPick / HealthView.getEndHour 的
  (hour+8)%24 判定）可免垫片直译为构造器单写
  `new Date(2009,11,1, Std.int(h+8), mi, 0)`，语义逐字等价。防：别再为
  setHours 发明 shim——但注意 Haxe Date **没有** setHours/setTime 方法，
  只有构造器归一化这条路（`new Date()+setTime(ms)` 仍走 Date.fromTime，
  见 #8 条目）。
- **Haxe `Array.reverse()` 返回 Void**（eval 编译期实证 "Variables of
  type Void are not allowed"），AS3 返回数组自身引用：`arr = arr.reverse()`
  的赋值链译成**裸调用**即可——两边都是原地翻转、引用本来就同一数组，
  净语义不变（HealthView ctor 的 _hourArray；DecorateModel.hx:226 先例注释
  早写了同一结论，本次补 eval 实证）。

## 2026-12-16 · #247（implement：Haxe 接口实现严格类型比对 Dynamic 不豁免；同文件次类型访问私有要 @:allow；AS3 String 形参边界强转）

- **`Dynamic` 不满足 Haxe 接口成员的类型比对——接口实现是严格类型匹配**：
  上轮假设「Dynamic 双向合一，接口成员也能用 Dynamic 存取器实现」**是错的**，
  eval 探针实证（最小复现：`interface I { var x(get,set):Xml; }` +
  `class C implements I` 配 Dynamic 存取器 → 编译报 "Field x has different
  type than in I — Dynamic should be Xml"，属性面与存取器面两侧同报）。
  framework BeastAPI implements IBeastAPI 落地时 iniData 撞个正着。修法：
  存取器型参随接口落真型（Xml），背衬槽保持 Dynamic 不动——原版 XML 真型
  本就如此，消费点本就 cast 取用，行为零差。防：给既有 stub 类补
  implements 时，先对照接口成员表逐个核型，别信「Dynamic 万能」。
- **Haxe private 是型级可见性，不是文件级**：AS3 文件内私有类
  （ModuleManager.as 内嵌 ModuleLoader）访问外包类的 private static
  在原版天然合法；Haxe 同文件次类型**不能**访问主类型的 private
  （ModuleLoader 调 ModuleManager.attrStr 编不过）。修法：私有成员加
  `@:allow(包.次类型)` 开口——不落 public、不破坏 API 面。
- **AS3 String 形参是边界强转点**：`function addNickList(param1:String)`
  被数字 uId 调用时 AS3 在调用边界隐式转成 "42"；Haxe 经 Dynamic 通道
  调用不做这个转换，原样数字进函数体——之后拿它当 Reflect/对象键用时
  数字键与字符串键是**两个条目**，查表落空（DataShell nick 表三处）。
  防：原版签名是 String 的形参，凡经 Reflect 键通道/Dynamic 调用进入的，
  用点前 `Std.string()` 收口——这是边界强转的等价物，不是发明行为。
- **数组 vs 字符串的松等有 join(",") 原语化边**：AS3 `[] == ""` 为**真**
  （数组 toPrimitive = join(",") 空串），`attack != ""` 这类判空式在
  attack 是空数组时原版为 false。eqString 只覆盖等值向，不等值要配
  `As3.neString`（本单新增，头注有矩阵）。防：译 `!= "串"` 时先想
  左操作数有没有数组形态，有就走 neString 别用 `!eqString`——
  `!eqString` 漏掉的正是 join 边。

## 2026-12-16 · #247（implement attempt 2：宿主契约空体成员在活启动链上是炸点——XHR 空 URL = 页面自身 → Xml.parse 吃 HTML）

- **「补空体」的成员若被活启动链消费，空体就是行为变更，不是惰性**：
  BeastAPI.addPrefix 空体返 ""，WildShell.initConfig 拿它包野兽配置
  URL 进 URLLoader——**浏览器把空字符串相对 URL 解析为文档自身地址**
  （WHATWG URL 语义，node `new URL("", base)` 可证），XHR 以 200 拉回
  index.html，`Xml.parse` 在 HTML 上抛 haxe_xml_XmlParserException
  （doctype/未闭合 void 元素，eval 实证），整站 pageerror、web-smoke
  必红。教训：反射拉起链从「恒 null 空转」变「真走」后，链上每个宿主
  契约成员都要按「它现在真的会跑」重新审——上一轮按「壳消费面补空体」
  一刀切，漏了 addPrefix 就在 initConfig 的第一行。防：**stub 成员返回
  String/URL 类值时，先想消费方拿它干什么**——进 URLRequest/XHR 的
  "" 不是无害默认值，是基址重写。原文是一行透传（Utils.addPrefix 在
  main3 内、已译）就照翻透传——这不是发明行为，是空体反而造了行为。
- **静态 XHR 404 在 web-smoke 是判死的 console.error，不是「静默」**
  （本条第一版在此写错了结论，同日第三版更正）：冒烟 harness 只转发
  *.php，nc_addon.php 下发的 beastLoaderUrl/wildXML 是绝对 URL
  （common.php:15-17 用 HTTP_HOST+PHP_SELF 拼出
  `http://<host>/home/qqfarm/core/...`，Host 头透传后指回冒烟服自己）
  ——请求回冒烟服本地文件树，export/html5/bin/ 里没有即 404。游戏侧
  openfl 对 404 走 promise error → IOErrorEvent、无监听不抛（与 Flash
  Error #2044 不同，游戏内确实无声）——**但浏览器把网络 404 记为
  console.error（"Failed to load resource"），harness 的
  `page.on("console")` 抓到即判 FAIL**（assets.md「缺一个 = CI web-smoke
  console.error FAIL」是同机理的既有判据；nodeboot 的 missing 计数
  也对齐它——本单实证：nodeboot 对 404 的 wild_v_37.xml 退 1）。
  **正确等价态不是静默 404，而是把数据 xml 当构建资产服侍**：原版
  后端在同一 www 树静态服侍 wild_v_37.xml（nginx 无 rewrite，PHP_SELF
  带 /home/qqfarm/core 全路径），移植侧部署语义的对偶是
  `<assets path="legacy/deploy/...原文件" rename="home/qqfarm/core/..."/>`
  （libraries.xml，构建拷贝到产物树同路径，直引 legacy 零副本——
  **不进 legacy-assets.txt 清单**：RenderGate/TimelineGate 全量迭代
  清单行、非 swf 行即红）。服侍后 init→setup→render 链在空 beast
  （user_run 恒发 `"beast":{"drop":[],"info":[],"return":[]}`，
  _beast 非 null——spec note 0「发现 _beast 非空才装配」与 Main.as:354
  无条件 loadAsyncWildModule 并存，后者先到）下完整存活：FarmStage
  ctor 三 API 交互全安全（getMaterial→null cast 安全、ISFARM stub 恒 1
  与原文农场极性一致、dy1 JSON 配置齐全），空舞台入 animalContainer
  即原版空账号行为，画面零变化。验证手段：nodeboot 喂毒对照实验
  （服好 xml 退 0 / 喂坏 xml 退 1 且炸 haxe.xml.XmlParserException
  与 CI 签名逐字一致 / 不喂退 1 missing）——三态齐备才证明链真跑通，
  单看退 0 无法分辨「跑通」与「没跑」。
- **pageerror 只有一行构造函数名时，用构造名反查 Haxe 类**：
  `haxe_xml_XmlParserException` = `haxe.xml.XmlParserException`，下划线
  是包段点号的 JS 标识符化。全仓 Xml.parse 调用点有限（rg 一屏），
  逐个问「本分支让哪个输入变了」比猜栈快——CI 日志下载要 admin 权限，
  agent 容器拿不到全文，报错行本身就是全部线索。

## 2026-12-16 · #247（implement round-1 驳回修：Date.fromString 只认 ISO——AS3 `new Date(串)` 手译一律走 As3.dateOf 斜杠/连字双通道）

- **Haxe `Date.fromString` 是 ISO-only 解析器，不是 AS3 `new Date(串)` 的
  等价物**：实配 `wild_v_37.xml:4,7` 写 `start="1/1/2010 00:00:00"`（m/d/Y
  美式斜杠形），`Date.fromString` 对它直接抛 `Invalid date format`（eval
  实测，长度 17≠19 走 default 分支即抛）；即使串长凑上，它的手解也只认
  ISO 字段位。try/catch 吞异常落 NaN 看着「优雅降级」，实则把 spec note 7
  写死的恒真窗翻成恒假窗——wildmodule 时间窗 `start<t<end` 两端 NaN，
  ModuleLoader 永不创建，scene/tool 模块加载链整体哑掉。**这坑的隐蔽性
  在于引导自己写错**：类头 PORT-NOTE 曾把实配错记成 ISO 形
  `"2010-01-01"`，后续核对全在错的前提上做——translating 前先看
  deploy 原文件的逐字串形态（fixture 逐字拷贝就是干这个的），别先写
  PORT-NOTE 再让注释带着实现跑偏。修法：`As3.dateOf`（src/shim/As3.hx，
  m/d/Y[ H:M[:S]] 斜杠 + Y-M-D 连字双通道，FarmLand.as:233/NPCView 同款
  先例）——注意 dateOf 失败返 **null 不是 NaN**（裸 `null.getTime()` 会
  抛），调用点先判 null、失败归一 NaN 才保 AS3 invalid-Date 恒假语义。
  时区口径同构：AS3 斜杠串与 dateOf 都按本地时区解析，无偏移。
- **`if(obj.falsy)` 是真值门不是 null 判，falsy 非 null 的形态别漏**：
  WildAnimal.as:359 `if(param1.currentTarget.attackInfo)`——attackInfo
  是 Dynamic 攻击计数，服务端下发 0/"" 时原版**抑制**伤痕提示，译本写
  `!= null` 会弹出「0造成的伤痕」。防：AS3 `if(x)`/`if(!x)` 门里 x 是
  Dynamic/Object/Number/String 任一可 falsy 形态的，落 `As3.truthy`，
  `!= null` 只在 x 的静态类型就是对象引用（null 即唯一 falsy）时等价。

## 2026-12-17 · #249（牧场素材收口 attempt-2：门禁规模化修组）

- **`swf process` 单体转换的 FD 泄漏是系统性的，不是腐败**：openfl 构建
  4598 库时 `AnimateLibraryExporter` 用 `File.write` + `haxe.zip.Writer`
  写 zip 但**从不 close FileOutput**——中央目录只在 GC finalize/进程退出
  时冲刷，构建中途 obj zips 全是无 EOCD 的半成品（实测 ~2970 个泄漏 FD）。
  这不是资产坏了，别去修 zip。本地产证替代路：standalone 转换
  `neko /usr/local/lib/haxelib/swf/3,4,0/run.n process <swf> <out> <dummy>`
  ——**最后一个参数恒被 pop 成「工程目录」**（haxelib 调用约定），尾部
  必须跟一个 dummy 目录参数，否则输出路径被当工程目录吃掉、zip 落在
  输入 swf 旁边（会污染 assets/legacy！）；输出以 .zip 结尾逐字使用，
  否则落 `<outdir>/<stem>.zip`。缓存有效判定只看 mtime（zip.mtime 比
  swf 与 run.n 都新即命中）——standalone 转出的完整 zip 拷进
  obj/libraries 与 bin/lib 后，warm-cache 构建秒级过。
  **补充（2026-12-18 #249 attempt-3 实证）：standalone 转换有低率随机
  腐败**——4598 并行转换出 166 件 zip 容器结构完好但 data.json CRC 错/
  内容串味（`7,,132` 空槽畸形 JSON，解压长度与声明不符——出口序列化
  本身的偶发垃圾，neko 运行时内部机理，非资产固有：同资产串行连转三次
  全好，20 件并行压力复测全好）。防御只能是**转换后校验+重试收敛**：
  zipfile.testzip CRC + data.json/library.json 必须真 JSON.parse 通过，
  坏件重转（166/166 件一轮内收敛）。校验别只查 EOCD/namelist——那种
  验不出 CRC 层腐败。另注：`openfl build html5` 在本容器**不吃**
  obj/libraries 的 warm cache（mtime 关系明明命中仍全量重转重写，
  cache-miss 机理未查明，haxelib 只读不可修）——构建后 bin/lib 的 zip
  必须重新校验再用于门禁。
- **探针帧事件归属要按「脚本所在时间轴」记，不能按「当前推进根」记**：
  aswf 素材里嵌套的 SymbolClass 绑定子件（`_fla.Timeline_N`）成片存在，
  它们的帧脚本在父级目标的树内随 stepTree 执行——原实现把树内一切事件
  记在根目标名下，而期望侧 scriptFrames 是逐剪辑建模（父级没有这些帧
  的脚本条目）→ 「期望无帧事件，实测有」假红 11 资产。修正（recordRoot
  判等，只有 scope==记录目标才录）后假红全灭，剩下的红全是真
  gotoAndPlay 族——归属修正后剩红反而成了豁免登记的干净候选面。
- **frameCount=0 的 DefineSprite 原版存在**（wild_ui_v_10 字节级实证
  id=7/16）：Flash 当惰性空对象，swf 库 AnimateTimeline.enterFrame 没设防
  （`frames[0].objects` 直索引）整树崩。资产级错误的归因路径：probe JSON
  error 字段里的栈帧 `attachMovieClip → init → enterFrame` + zip 内
  library.json 查 `frames:[]` 符号 + 原 swf 字节扫 DefineSprite frameCount。
  修法是探针侧 monkeypatch 补 Flash 原义惰性（不进 src/shim——运行时库
  的缺陷不是游戏胶水）。
- **openfl JS 帧脚本转写没有 AS3 全局 `int()` 转换函数**：p1527 的
  `gotoAndPlay(int(Math.random()*70))` 求值报 `int is not defined`、脚本
  整体不执行——T3 上偶然出绿是**覆盖率缺口**不是行为一致。盘点红绿时
  「绿」也要问一句为什么绿；scriptLog 里的 `Error evaluating frame script`
  是这类缺口的路标。
- **随机帧脚本的探针必须钉种子，且 runOne 每资产重装**：RenderProbe 早
  有 installDeterministicRandom，TimelineProbe 缺——p1512 的红每跑数值
  都漂（第 88 步实测 38/9/15 三跑三样），批量与单跑对不上、红行不可
  复现。种子装在 runOne 入口（批量逐资产重置），不是 main（否则资产 N
  的随机序列依赖前面 N-1 个资产消耗了多少次随机）。
- **自回归门禁的规模化正确修法是「输入指纹跳探」，不是更快探针**：
  T2 全量重探 4598 资产 ≈5s CPU/资产（软光栅化大头），2 核容器 36 分钟、
  CI 必撞 60m 墙。但自回归基线的语义本来就把「输入没变 ⇒ 输出=基线」
  当定义性事实——重探未变资产是同义反复。指纹（swf/zip/probe.js SHA1+k）
  入库、变的才探 + 金丝雀 1/32 固定样例保确定性证据 + --probe-all 逃逸口。
  zip 必须入指纹：vendored swf 库升级改变转换结果时 zip 变而 swf 不变，
  不按 zip 跳会漏掉转换层行为变化。CI 工作流（.github/）对 agent 是只读
  ——不能加分片 job、不能挂 actions/cache，所以唯一出路是让单 job 内
  的稳态成本本身够小；这条约束决定方案形状，先认清再动手。

## 2026-12-18 · #249（门禁批量隔离修复 attempt-3）

- **openfl CanvasGraphics 的 scratch 静态是跨渲染串态通道，render() 自己
  不复位**：9.5.2 的 render() 只初始化 fill/stroke 命令缓冲与
  hasFill/hasStroke/bitmapFill/bitmapRepeat/windingRule——
  pendingMatrix/inversePendingMatrix/strokePattern/bitmapStroke/
  bitmapStrokeMatrix/fillScale9Bounds/strokeScale9Bounds 七个私有 static
  是「填充进行中」的暂存，openfl 假定渲染一口气跑完即弃。资产尾部最后
  一笔填充留下的 pendingMatrix 会被**下一个 render() 的第一笔填充**照吃
  （apply 点 :1961-1966），单进程跑资产序列时逐资产串毒。像素级机制：
  apply 是 `transform(M); fill(); transform(M⁻¹)`，浮点上 M·M⁻¹≠I 精确
  成立——CTM 末位漂移 1e-16，路径累积坐标第 15 位有效数字移位，抗锯齿
  覆盖率翻转一个像素，MD5 就变。实证链：CardsGameWindowActivity_v_0 →
  Crop_2_2|#2|f1（row 20 col 19 单像素 66,143,52→129,171,50），单跑绿/
  批量红/逆向序绿三态逐位复现。**排障方法**：bisect 二分 chunk 找毒源对
  （毒源+受害者最小对 2 资产复现）→ 探针插 ctx 调用日志比对 fill 前的
  transform 序列（多出的一对 transform/inverse 即残留矩阵）→ openfl
  源码对照 render() 复位清单。凡给「批量逐字节同构单跑」做契约的工具，
  复位清单要抄**库自身不初始化**的静态，不是抄库里初始化的那批。
- **Sprite.__constructor 是符号实例化的静态钩子，实例化中途炸会留残渣**：
  AnimateSpriteSymbol.__init 每符号设值、Sprite new() 消费即清——但
  createInstance 中途抛异常时钩子残留，下一资产的下一个裸 `new Sprite`
  会被附上前资产的时间轴（静默错绑，不报错）。逐资产复位连同上一条
  一起进 resetCrossAssetStatics。
- **swf 库的 unload() 就是进程级清理的 canonical 答案**
  （AnimateLibrary.hx:447-469）：instances.remove(uuid) + 逐 className
  unregisterBinding + 逐位图符号 Assets.cache.removeBitmapData。批量
  探针每资产收尾照调——位图路径跨资产撞名（不同 swf 导出同名 images/x.png）
  不清缓存会吃到前资产的像素；unload 失败不否决已定型结果（像素先提取
  后卸载）。
- **zip 转换内容对构建机不确定：uuid 只是冰山一角，连总字节数都变**：
  swf 库每次转换把新随机 20 字符 uuid 写进 data.json 并在 library.json
  libraryArgs 回声——两 JSON 条目是 deflate 压缩，输入变压缩流全变
  （实测同 swf 两 zip 差 2 字节总长度）。「zip 字节 SHA1 入指纹」跨
  构建机永不命中。修法：内容语义指纹——中心目录逐条目解压（zlib
  inflateRawSync，node 内置）、uuid 串归一化、条目名排序后哈希链；
  原始字节/mtime/条目序全不进指纹。验证方法：同 swf 连转两次 +
  第三次独立转换，三个 zip 归一化后哈希必须一致（轻资产 + 含位图
  重资产各验一遍）。
- **既有 25652 条单进程时代基线是天然的清洁 oracle**：批量污染只影响
  attempt-2 新采的条目；旧条目 pre-#249 就是单进程（无污染态）采集且
  attempt-2 零变更——修复态批量重采与它们逐字节比对，一致即隔离完备
  的全资产面证据，差异即遗漏的串态通道清单。排查门禁「批量/单跑不一致」
  类问题时，先找这样的天然对照面再动手，省掉逐资产人工比对。

## 2026-12-18 · #249（review-impl 驳回：补偿原语的动态属性读写通道分裂）

- **帧脚本补偿原语写读各挑一条通道，帧间往还即恒 null、画面印字面
  "null"**：InitSelfProp 写 ClipProps 侧表、SetText 只读 As3.childOf
  （实例字段/具名子件）——wild_ui_v_10 WildMaoPaoFlag frame1 置
  talkInfo=""、frame24 印 infoTxt.text=talkInfo，接上就渲染 "null" 而
  不是气泡文本；消费方（wild FarmStage.hx:205 的侧表写）也永远接不进
  同一条属性。缺陷从 write-tests 到两轮 implement 全绿、漏到
  review-impl 才现形：查表门（fixture 逐行精确匹配）只钉「登记了
  什么」，钉不住「执行时走哪条通道」。判定方法：把原版 frameN 体的
  this.<prop> 当**一条**属性看，先问端口里它落在哪条通道（符号有
  Haxe 镜像类 → 声明字段，消费方写面是真字段写；纯素材剪辑 →
  ClipProps 侧表，消费方写面认同一张表），再让补偿原语读写都走那条。
  修法：SetText 先查侧表键在则读侧表、缺则回 childOf——两通道按
  端口纪律互斥（有真声明字段时不用侧表，GrassCutter.hx:41
  PORT-NOTE），任一实例只有一条真通道，farm 分支不受优先序影响。
  红测按 #202 窄门注册进 TestMain
  （FrameScriptCompensationChannelTest——驱动 run() 跑真登记行，run
  因此对单测公开；eval 构造剪辑/文本件不渲染、Stop 无 Timeline 静默
  都是 eval 安全面）。今后给补偿原语加新形态：登记门与执行语义的
  红测一起补，只钉数据不钉执行就会重演这一坑。

## 2026-12-19 · #262（机器门差集收口：#182 门交付后三个批次合并漏网）

- **门交付 ≠ 门生效**：#182 扫描器、基线、注入自检都进了 main，但
  scan_dyn_access 没接 ci-gates.sh——「门在、牙齿没装」，#245/#246/#247
  三个翻译批次合并把 19 笔 Dynamic 裸读全数带进 main（基线登记面外零
  拦截，机器差集事后才补收口）。防：新机器门必须**同一改动**里接进
  CI 聚合步（tools/ci-gates.sh 加步、一步之差就是门与建议的差），验收
  标准里写「门在 CI 实跑红过」而不只是「扫描器可跑」。
- **dyn-access 命中不都是要修的，登记分支要逐笔对照反编译原文**：CLAUDE.md
  三选一（cast 真类型 / ClipProps 侧表 / As3.childOf）都是 openfl 显示对象
  的通道；接收者若是协议回包、Settings 配置对象、事件 data 这类**数据
  载荷**（cpp 上匿名对象是真字段读：不炸、不改语义），就是 issue 原文的
  「by-design 安全」登记分支——`--register` 进基线并在 PR 说明逐笔写理由。
  判据一句话：看该属性在原版 AS3 里挂在什么上。#262 的 19 笔全是数据
  载荷读（零修复、全登记），#182 基线里的 171 键 reflectGet 同构——登记
  不是遮羞布，是分类账，接收者类型对不上时基线条目就是误登。
- **`--register` 整盘重建基线**：再登记不保留「可摘」键——登记前先看
  judge 输出有没有可摘行（有＝存量键缩水/消失，register 会静默摘掉），
  正常收口的 diff 必须是纯增量；顺手教训：基线文件是工作树改动，对它的
  git checkout 会连登记一起回退（#262 实现中真实踩到，靠 register 幂等
  重跑恢复——扫描确定性是这种恢复的前提）。

## 2026-12-19 · 环境（kill 全量 html5 构建 → obj/libraries zip 静默腐蚀）

- **不要 kill 全量 html5 构建——拿不到还能用的半成品，拿到的是隐形损坏
  的半成品**：lime 写 `export/html5/obj/libraries/*.zip` 是渐进写流（分批
  落盘、收尾才补 central directory），中途杀掉时整个**已处理集合**的 zip
  全是坏件（entry 截断/零长度/无 EOCD——不是只有正在写的最后一个）。
- 腐蚀是**静默的**：增量构建按「zip 在 obj 里存在」跳过该库重处理，坏 zip
  的 mtime 又比源 swf 新，每次重 build 都照例跳过；T3/T2 探针装库时才以
  莫名其妙的 `Eof`（probe .new 抛出）炸出来——表象是「门禁基建坏了」，
  根因是本地缓存。诊断方法：python zipfile 逐个 `infolist()`，解不开
  的就是腐蚀件（`export/html5/bin/lib` 与 `obj/libraries` 两树按名对拷、
  同坏同好，任扫一树即可）。
- 修法（正确且收敛）：删掉 obj/libraries 里的坏 zip 再增量重 build（坏件
  集合只缩不增）；全量 html5 构建是分钟级到小时级长任务，**后台超时给到
  最大**（7200 s），中途杀掉的代价比耐心等它跑完大得多。#262 实现中
  真实踩到（build2 被杀 → 3538 个 zip 腐蚀 → 删件重build 修复后
  ci-gates 全链路绿）。

## 2026-12-19 · #263（T2 基建加固：RenderGate zip 腐蚀防护）

- **「转换后校验+重试收敛」必须是机器件不是人工舞**：#249 的 166/166
  收敛证明（/tmp 未入库脚本）和上面那条「kill 构建 → 删坏件重 build」
  的手工修法说的是同一件事——腐蚀处置靠人记得做就总会在某轮 CI 里
  漏掉。固化进 RenderGate 后的形状：三关校验（CRC+解压长度、data.json
  与 library.json 各自真 JSON.parse 且非空对象）与内容指纹**同一趟
  解压**（validateRepairZips 产物同时出 valid 判定和 contentHash），
  校验的边际成本只有 CRC 一遍流（~128MB/s 纯 JS，全资产面 4-12s），
  inflate 本来就是指纹跳探的既有成本——防护几乎零额外墙钟。
- **修 zip 类腐蚀问题先分清「容器坏」与「内容坏」，两族检出层不同**：
  容器坏（EOCD 找不到/中心目录签名错/deflate 流解压失败）在解析层
  现形；内容坏（CRC 合法但 JSON 畸形——#249 实证的空槽 `7,,132`）
  容器层全绿，只有真 JSON.parse+结构检查能抓。自检注入要两族各打
  一针（deflate 流翻字节 vs 重写 zip 换 CRC 合法垃圾），只打一族
  证明不了另一族的门还在。重写 zip 制造腐蚀时，重写器自身必须过
  python zipfile.testzip 金标准对照——否则自检红的可能不是校验
  牙齿而是注入件本身写错了。
- **重试收敛的实验缝放「转换成功后、校验前」**：持续腐蚀的反例
  （证明 4 轮上限响亮红）需要一个在每次重转换后再注入的钩子；放错
  位置（转换失败也回调）会让腐蚀件写进不存在的文件/写到半成品上，
  试验语义全乱。生产调用恒不传，形状同闸内既有的 --inject scale。
- **响亮红的三要素要可机检**：资产名、第几轮、最后一轮错误形态——
  自检反例不能只看 exit code，要正则断言详情串里这三样都在（/zip
  腐蚀修复 4 轮不收敛/、/第 4 轮/、/data\.json JSON\.parse/），
  不然「响亮」退化成「红了一声但不知道哪只资产」就等于静默缺行。
- **FD 泄漏族的「腐蚀」要分活着的中程伪象与死后的真实腐蚀**：
  AnimateLibraryExporter 的 FileOutput 全程不 close——构建进程**活着时**
  读 obj/bin 里的 zip 会见到零字节/截断/CRC 错（本任务实跑：构建中程
  采样 4 只全零字节、bin/lib 与 obj 同件字节不一致），进程**退出后**
  neko 运行时的 FD 清理把缓冲全部落盘，同一只 zip 字节长大且三关全绿
  （本任务实跑：退出后 obj 4598/4598 全 valid）。推论两条：① 在构建
  进程还活着时修复 zip 是纯浪费——修复落位后构建尾声的 obj→bin 复制
  步会用缓冲态字节再覆盖一遍（本任务实跑撞见，中途杀的 gate 修复量
  全作废）；② 进程被 SIGKILL（不是自然退出）时缓冲永不落盘——磁盘上
  留下的截断件才是真实腐蚀，#262 的「kill 构建 → 3538 个 zip 腐蚀」
  正是这族。防护闸门放在消费方（gate 开跑前校验+修复）而不是生产侧
  修补，两族都兜得住。

## 2026-12-19 · #264（write-tests：eval 静态换装捕获缝与首次使用整类 JIT 编译）

- **eval 目标上 `Reflect.setField` 静态换装能否生效，取决于换装与调用方
  类编译的先后**：eval 的类是**首次使用即整类 JIT 编译**——静态调用在
  编译时固化为当时读到的字段引用，之后换装对该类永久无效。实证三针：
  ① 换装先于首用 → 捕获对之后所有调用永久生效；② 同类任何一个方法先跑
  （UpgradeBlackWindowTest 跑 formatNumber 就把整类编译掉，onShare 体内的
  QzoneJSAPI.openWindow 引用随之固化）→ 之后换装捕获恒空；③ 换装-复原-
  再换装 → 已编译调用方固化的是第一枚闭包，第二枚闭包的捕获静默落空
  （round1 有 round2 归零）。防：测试要截获静态出口时，换装必须注册期
  一次到位、永不复原、持久槽 mark/since 增量读（test/support/
  QQOutletCapture.hx 先例，配注册在最前的安装器看门狗用例）；出口真身
  本来无副作用（QQOutlets.call 恒返 null）时换装语义透明，否则这条
  路根本走不通——别以为「用例内 patch/restore」是稳妥形态。
- **被测串期望字面量用独立 oracle 生成再验证粘贴**：百分号编码的期望串
  若从 shim（As3.encodeURIComponent）生成，测试与实现互为循环证据——
  shim 错则两边同错全绿。用 python3 urllib.parse.quote(safe="-_.!~*'()")
  （与 AS3 encodeURIComponent 保留字集、UTF-8 字节、百分号大写逐点同义）
  从 legacy .as 源文件正则抽取原文串再编码，零转写误差；粘贴进测试后
  再跑一遍重组比对（剥 // 注释→var expected 拼装重组↔oracle 逐字节）。
- **issue 正文与本仓库既有口径矛盾时按原版/规格为准并登记**：#264 正文
  写「百分号小写」，但 AS3 encodeURIComponent 与 As3.hx shim 及 #246
  QuickShootControllerTest 的既有钉死口径都是大写——大写才有出处
  （语言参考 + shim 头注 + 独立 oracle 三方互证），小写无据。期望按
  大写钉，矛盾进 PR 说明、代码为准（CLAUDE.md 依据优先级）。

## 2026-12-19 · #265（implement：hxcpp 单函数巨型字面量炸 clang 资源）

- **cpp 目标的红分两层：typer 错与编译器资源崩，前者全绿不代表后者不在**：
  cpp typer 扫描（scan_cpp_typer.sh）只证类型层干净——1622 项单函数匿名
  结构数组字面量类型完全正确，hxcpp 照样把它编成一个单体巨型 .cpp 函数，
  android armv7 debug（-fwrapv -g）下 clang-17 编译 2 秒即 signal 11，
  obj 缺失、链接红（android CI run 50293582526；web/eval/html5 不走 cpp
  全绿，扫描也绿——红只有 android CI 看得见）。防：机械生成的巨型登记
  表按 ≤250 行分块函数出（rows() 只做 concat，块边界纯机械切分、内容
  逐字节不变——gen_pasture_frame_registry.py 的 CHUNK_TARGET）；生成器
  写新表时就分块，别等 android 红了再拆。若 250 仍崩先对半再试。
## 2026-12-19 · #269（compile-scale 尺度门：阈值锚定与机器侧兜底）

- **生成器/手写代码的输出受编译尺度约束，机器门兜底而不是靠记忆**：#265
  的教训（巨型单函数炸 clang）只解决了「这一个生成器要分块」，挡不住
  未来任何新登记表/新手写巨函数再走一遍 #249 的老路（android 合并后红
  一天才抓到）。登记表类生成物必须分块出（#265 先例：rows() 纯 concat
  若干 ≤250 行 chunkN）是规矩，尺度门（scan_compile_scale.py 进
  ci-gates.sh [4/5]）是让规矩不再依赖自觉的机器件——与 #262「门交付 ≠
  门生效」同一条：扫描器和 CI 接线同 commit 落地，裸门等于没门。
- **阈值不是建议数字，是实测分布的夹层**：落地前必须量一遍全树现状再
  定阈值。issue 建议数组 >500 项红，但 main 上 801 项×3 块（DceAnchor
  CropStage）与 1135 项（SymbolClass.dceAnchor 类引用）是常年绿的既有
  件——500 一落地 main 自己红、每张 PR 全停（belt stop，正是本门要防
  的形状）。锚死条款「阈值在绿锚与红锚之间 + 门落地 main 全树绿」要靠
  实测分布兑现：函数 1262 绿/8164 红取 2000，数组 1135 绿/1622 红取
  1300。改阈值的人必须同 commit 更新锚点论证，裸改数字等于拍脑袋。
- **项数是粗粒度，维度互补才是真设计**：同为 N 项，匿名结构条目比类
  引用重得多（1622 项结构表炸、1135 项类引用绿）——单靠项数维要么
  误伤绿件要么漏放真病。行数维天然补这块：结构表一项一行，百级项数
  行数先触线（1622 项结构表单体 8164 行，两维双杀）。多维度门里每维
  都要能说清「它兜住另一维的哪个盲区」，说不出来就是凑数。
- **扫描器自检注入件要「只该被本门抓住」**：注入件语法保持合法（不是
  乱码残片）——被 SIGKILL 残留的注入件不该把 openfl 构建/单测带红，
  它存在的唯一意义是被门抓住；残留本身在任何后续扫描里都是响亮红，
  藏不住，无需额外看护。
## 2026-12-19 · 环境（swf 转换僵进程 × 内存累积：全量资产构建的微批拆法）

- **swf 转换进程会在构建返回后活成僵进程，它是内存累积与 zip 腐蚀双料
  元凶**：`haxelib run openfl build` 里的 `neko run.n process`（haxelib swf
  库的资产转换器）转换期间内存按资产累积（单进程全量 4598 库实测 8.7GB
  RSS+swap），构建命令返回后进程**不一定死**——本任务实证 batch1/2 的
  转换器僵在后台各挂 3GB+（D 态），后续所有构建在其内存阴影下 swap
  颠簸（6 zip/分钟 vs 无颠簸 170 zip/分钟）。FD 缓冲（#263 lesson 同族）
  在僵进程里**永不落盘**：它写过的 zip 全是截断坏件（本件头合法、无
  EOCD），自然退出才是缓冲落盘的唯一通道——**kill 僵进程本身制造坏件，
  正确姿势是等它自然死或根本别让它变僵**。
- **全量资产构建的容器内可行姿势：微批拆构建 + 批间等死透**：把
  libraries.xml 按 <library> 行切成 8 份（每批 ~575 库，其余行替换为空行
  ——注意匹配必须带 `path=`，头注释里有一句「<library> 一行一库」会被
  裸 `<library` 匹配误伤，曾因此产生 invalid XML），逐批替换构建再恢复
  （trap 兜底）；每批构建返回后**轮询等 swf 转换进程自然退出**（ps 看
  RSS>10MB 的 `run.n process`），再 python zipfile 校验 obj/libraries、
  删坏件（下批/后续批增量重转——lime 按 zip 存在跳过已转库，好件零
  重转成本）。本任务实证：3185 好件保留 + 8 微批补齐，全量 4598/4598
  zip 校验全 valid。驱动脚本没入库（/tmp/microbuild.sh——环境 workaround
  不是工程资产），下次全量构建要重造时按本节抄。
  **（2026-12-23 #304 起 recipe 机械化，手抄作废）**：`python3
  tools/microbuild.py`——每 swf 一个独立短命 neko 进程（本节「批间等死透」
  原语的极限形态，批大小 1），产物原子落位 + 三关校验 + swf sha1 登记，
  重跑只补差集；mtime 失效但字节未变的 zip touch 复温（#302 rerun 复温法
  的机械化）替代重转。`--scan` 只看差集、`--convert-only` 只转换、`-j N`
  调并行（默认 4，单转换峰值实测 ~124MB，-j4 合计 <1GB）。libraries.xml
  切片手艺整个废弃——工具不动 libraries.xml（缓存命中靠 obj zip，不靠
  切片）。后台姿势：Bash run_in_background + 超时按全量转换 45-90 分钟
  量给（2 核节流容器实证 2026-12-23：4655 件 43.5 分钟 ≈107 件/分均值、
  前慢后快，子进程峰值 RSS 121MB——-j4 合计 <0.5GB，对比单体 8.7GB 量级
  差 20 倍；内存阴影已消除，瓶颈只剩 CPU 配额）；被超时杀掉直接原命令
  重跑，差集续转零浪费（#287 实证形状的固化：好件保留、只补未完成件——
  SIGKILL 进程组实证：已落位件 zero touch 存活，中断件下次重转）。
  缓存命中后的 openfl 构建本体 30 秒级（2026-12-23 实证 4656 库全命中
  0.5 分钟，含真实 haxe 编译与 bin/lib 复制）。**病型资产实证**：
  `diy/1.swf`（150KB，id `1`）单件无争用 73.4s、并行争 CPU 下 >120s——
  exporter 对特定输入形状的病态耗时，不是工具缺陷；工具默认超时 300s
  按此校准（120s 的 RenderGate 口径在并行场景会假超时 4 轮全灭，本单
  实证），RenderGate 单修这类资产时 120s 余量仍在但无余粮。用法细节
  在 tools/microbuild.py 文件头注释。
- **后台 Bash 任务超时的 kill 是整树杀**：setsid/detach/nohup 全保不住
  子进程（本任务实测：setsid 的 sleep 与组内 sleep 同灭）。所以「后台
  任务 2h 上限 + 长构建」的组合里，超时即全灭，别指望进程树残部续命
  ——要么拆成每次都能在时限内完成的批次，要么接受重跑。

## 2026-12-20 · #274（真机闪退：素材待绑壳短路 RSLLoader 等待闸 → 裸取具名子件 null 链式硬崩）

- **SymbolClass 壳实例把原版「就绪才开门」的时序闸短路成恒过**：
  main3/Master2 的升级窗靠 RSLLoader 等待分支守门——getClass 非空
  即 swf 内容就绪、具名子件恒在。且短路后 requestClass 自己连拉取
  都不发起——库的按需拉起只在首个壳构造的 bind 里才开始
  （CardsGameWindow 的 10ms 定时器远短于此，#245 的等待链全断）。
  端口里类是编译期注册的 shim 壳
  （@:native 点路径），getClass/getMaterial 恒解析非空、按需库在途时
  实例是**待绑壳**（非空 Sprite、时间轴未挂、numChildren=0）——
  `!= null` 门放行后 As3.childOf 恒 null，eval/html5 是 Null Object
  Reference，cpp 真机 `null.addEventListener` 进程级闪退（logcat 顶帧
  即 createPanel）。单测全绿拦不住：eval 无库，农场窗实例非空壳（三
  形测试曾一路裸崩进改）、牧场窗实例 null 走不到接线面——真正在途
  时序只在真机/有库目标现形。防：素材消费点的子件接线经
  `SymbolClass.afterAttach` 重放（Crop.hx:213-226 先例），接线值在
  登记时定型（原版同步求值语义）；摘听（closeWin）与传参的
  holder/holdr 逐件判空——关窗/装配可发生在 attach 完成之前。
- **afterAttach 的「值在登记时定型」是还原原版同步求值的唯一通道**：
  原版在判空门内同步算 htmlText/tip 串（含 getLandTip 只在两形下求值
  ——ONLY_SEEDS 形 `_landInfo` 为 null，提前读反而引入原版没有的崩）。
  闭包内再求值会让时序漂到 attach 完成时，与原版不一致。防：能在
  登记点算出来的串/开关/分支值全部在登记点定型进捕获，闭包里只做
  子件取出与写。
- **永久空壳要「判空跳过 + 留痕不抛」，不是抛**：库加载失败丢弃
  待绑条目（SymbolClass.hx:527-535）、部署包缺符号（Update.landPanel/
  nextLandPanel/landRender 无 swf 导出）两条路都会让 attach 永不到来——
  afterAttach 此时立即在空壳上执行（第三分支）。接线体对缺子件逐件
  判空跳过 + trace 留痕；原版在这些点同样 null 后抛 #1009，是原版
  既有缺陷路径，端口用「可观测的跳过」保住窗口其余功能（偏差留痕，
  详注在方法体 PORT-NOTE）。
- **afterAttach 同参 FIFO 序可保原版跨方法的「先写后读」求值序**：
  多个方法在同一素材壳上各自接线（RedUpWindow：refreshJPLand 写
  chanceTime → updateBtnStatus 读它定型 _goldCarFlag →
  updateGoldLandTimeShow 定 _landFlag → updateGoldLandBtn 按两标志算
  confirmEnable——原版全程同步链）时，各自包一层 afterAttach 登记到
  同一目标，重放按登记 FIFO 执行即原版序；派生状态（confirmEnable）
  绝不能在登记点就地计算——会在未定型的标志上钉死。接线值在登记时
  定型只适用于值参/快照，状态标志的正确读点在重放内。
- **同族普查要按「库加载时序」分类而不是按调用点形态**：素材消费
  childOf 调用点逐文件平摊看不出哪些真雷——判据是：消费点构造时
  所在库是否已在 Assets。boot 预载库（lime preload / FarmLite 开局
  CmdLoadFile / 开局 0.5-1.4s 定时器批）消费方非雷；**在消费链内部
  构造**的渲染件（createLandView/createSeedsView 里的 LandRender/
  SeedItemRender）不是雷——它们只在 afterAttach 重放内构造，库彼时
  已在 Assets 壳同步绑定。真雷是「用户首次触发即按需拉库、构造点
  在等待完成之前」的窗口级装配面。缺壳类（无任何 shim 注册的符号，
  #300 前的 Update.denShedPanel/denShedRender 即此类，已补壳收口）
  是缺壳另案、不是本族时序雷，别把两类混在一张工单里——但补壳
  后消费点 ctor 的裸取子件立即变本族竞速雷，接线守卫须与壳同单
  落地（#300 条）。
- **接线进重放后，尺寸相关定位也是接线**：凡量面板/窗口宽高定位置
  的代码留在重放外同步执行，竞速路径量到的是空壳 0 宽高——农场
  LevelUpWindow 尾部 addPopUp 默认居中把空壳窗钉在 stageW/2（右偏
  半面板，PopUpLayer 无 resize 重排、**永久**错位，真机首开必现）；
  牧场窗 `_panelUI.x=-width/2` 钉死 0,0 同理。这不是「首开等一拍」
  的登记 trade-off——内容晚到可接受，位置错了不会自己回来。修法：
  定位随接线进重放（牧场窗负半宽高两行直进；农场窗在重放末段——
  createLandView/createSeedsView 扩完包围盒后——补一次
  `PopUpManager.centerPopUp(this)`）。就绪路径重放同步执行、求值点
  与原版逐字同位或被后续居中覆写，零差；竞速路径 attach 时宽高已
  真。判据一句话：**重放外只留不依赖素材尺寸的步骤**（addChild/
  open/reportClick），依赖尺寸的（居中/偏移/锚定）一律进重放。

## 2026-12-21 · #275（诊断日志加固：crash 钩子覆盖面按派发链核实——lime 原语回调是无 catch 缝）

- **「挂在 uncaughtErrorEvents 就能接到一切未捕获异常」的假设在 lime 原语
  回调上失效**：#274 真机闪退零 CAT_CRASH，事后逐链对读源码才发现 openfl
  派发器自带逐监听器 catch（EventDispatcher.hx:437/:449 → Stage.__handleError
  → 派进 loaderInfo.uncaughtErrorEvents），覆盖**所有** openfl 事件监听回调；
  而 lime 侧完全相反——Event.dispatch 是宏生成直调无 catch
  （EventMacro.hx:91）、Future.onComplete 直调 listener（Future.hx:130），
  hxcpp 也无从 Haxe 注册全局未捕获钩子。两条派发体系一墙之隔，覆盖面却
  是全量与零。防：shim 里凡把回调注册到 lime 原语（Future/Event）或裸
  haxe.Timer 上的，闭包体一律 `DiagLog.guardNative`（记录后原样重抛）；
  openfl 事件通道别包（会双记）。覆盖面/接线规则在 diag-log.md
  「崩溃钩子覆盖面」节，新接线点按节内表补录。
- **崩溃处理器自身必须全函数不抛，且退化标记行好过零记录**：处理器里
  `Std.string(error)` 会调错误对象 toString 并原样传播自爆（eval 实测），
  不守护的实现在崩溃处理器里二次崩＝现场全丢；#274 的教训是零记录时
  连「崩在哪条链」都要靠 logcat 猜。防：crash 汇聚漏斗（reportCrash）外层
  try 全函数，crashLines 里 toString 自爆时落 `<unprintable error>` 退化行
  ——带挂点词汇的退化行仍指得出崩在哪条链。帧渲染直接用 haxe std 的
  `CallStack.itemToString`（@:privateAccess），与 hxcpp 顶层 logcat 的
  Called-from 同构可对读；别手抄一份分支逻辑，抄会漂移。
- **「档丢了还是钩子没记」要在采集 SOP 里先分诊**：零 CAT_CRASH 的第一
  个疑点应是采集面——会话保留策略（N=5、闪退重启不丢旧档、512K 只丢最
  老行保尾巴）核实没丢档之后，才轮到查钩子覆盖面。防：采集 SOP 先
  `adb shell run-as … ls -l files/diag/` 看档在不在、几个会话，再整目录
  cat（诊断手册「崩溃钩子覆盖面」节）；原生硬崩（SIGSEGV）Haxe 层无
  C++ signal handler 确实记不了，采集命令 `adb logcat -b crash -d`。

## 2026-12-21 · #289（反射符号 shim 覆盖：缺口静默空白，机器门扫在编译前）

- **反射取用（getMaterial/getClass 字符串）的符号缺 shim 时零报错、静默
  空白**：Type.resolveClass null → getMaterial null → null 门早退——
  MaterialProxy 宽 0，TaskOverWindow 的 `50/width` 缩放算得 Infinity，
  领奖窗图标位置空白；PostWindowBG 同病（公告窗背景空白）。html5/node
  冒烟全绿、单测全绿，只有真机画面才看得见——#289 即所有者截图才发现。
  防：`test/shim/SymbolShimCoverageTest.hx` 文件扫描机器门（反射链六
  入口名的字符串字面量 ⇒ shim+锚或白名单带理由）；新反射消费点/新符号
  入库前先想「这名字有没有同名类 + dceAnchor」。
- **「符号原版链接类 extends Sprite」不必纠结 shim 基类**：单帧
  DefineSprite 符号 shim 一律 MovieClip（ExpBlue/GoldIcon 等 20+ 先例）
  ——MovieClip 是 Sprite 子类、`as Sprite` 消费兼容，openfl 的
  AnimateSpriteSymbol.__constructor 对 MovieClip 走 attachTimeline、对
  纯 Sprite 走 initializeSprite 是两条都存在的路径，但 SymbolClass.bind
  签名收 MovieClip，统一 MovieClip 形状最省分派。判符号定义类型别信
  FFDec 的 extends：那是编译器壳的链接基类，真凭据是 swf 的 tag——
  DefineSprite → MovieClip 形状、DefineButton2 → SimpleButton（bindButton）、
  DefineBits* → BitmapData（bindBitmap）。
- **「反射名在库里、库在部署包里」不等于「可用」**：plane_v_0.swf 实存
  且导出 LandCropEffect/PlaneAnimation/PlaneWindow 三符号，但没进
  libraries.xml/清单——第二个清单层级（入库对账）没过，符号照样取不到。
  原版走 secondList 按需加载，部署包有文件、玩家网好就能用；本地化是
  「只消费入库资产」，未入库 = 分流「库未入库」白名单登记、调用点
  null 支照译（本就是原版「类取不到」等价路径），不在补缺 shim 的
  批次里顺手入库——入库要带 T2 基线补采与加载链对账，是另一个规格的活。

## 2026-12-21 · #290（implement：GDI 字体链接——行度量跟着字形走，字体名是假的）

- **Windows 设备字体的「字体名」在 Flash 排版里不是排版字体**：Verdana
  里的纯中文文本，原版 Flash 经 GDI 字体链接用**回退字体（宋体）自己的
  行度量**排版——#137 拿「Verdana 度量」去解释中文行的几何，得出「原版
  本身偏上 1.78px」的残差矛盾，耗了一轮「字形视觉重心」的错误解释；
  换成宋体度量 (1.005859375−0.859375)×12=1.7578125 恰好消解（差 0.02px）。
  防：**凡用设备字体行度量做几何归因/对拍，先问文本是什么文种**——
  纯中文行的度量字体不是 TextFormat.font 写的那个名字；中英混排按
  行内各字体 ascent 取大。度量表（DeviceFontMetrics.flashMetrics）按名
  查只是第一步，选行要过 DeviceFontLink 的分类。
- **「内容相关」的修复在字体层只有格式通道一条活路**：别名通道
  （Font 实例 ascender/descender）是**按字体名全局**的——同一个
  「Verdana」别名既要给拉丁文本 1.0059em 又要给中文文本 0.859em，物理
  不可能；qui Label/Button 无 shim 挂钩点、翻译类禁改、hxcpp 静态方法
  不可运行期换装、lime window.onRender 的自有监听注册晚于 openfl 的
  （插不进渲染前）。唯一全口径插入点是 openfl 帧广播段（ENTER_FRAME→
  FRAME_CONSTRUCTED→EXIT_FRAME 之后才 __render）——ENTER_FRAME 最高
  优先级 + EXIT_FRAME 最低优先级的显示树扫描，配 applyToTextField 的
  幂等跳过（同值不重写不标脏）做稳态零重排。防：想给「无挂钩点的
  显示对象族」加按内容行为，别去找构造/置位拦截——找帧相位；逐帧
  重入的逻辑必须先做幂等短路，否则每帧全量重排把设备烧掉。
- **hxcpp 无弱引用 ObjectMap，「突变指纹缓存」会把死对象钉活**：
  扫描优化本想按对象缓存文本指纹跳过重扫，cpp 上 ObjectMap 键是强
  引用——TextField 离树后永不释放（ClipProps 侧表同款强引用教训在案，
  它接受是因为键少且静态）。扫描量本身（数百节点 + 每字段微秒级
  substring/分类）已低于簿记复杂度预算，索性不缓存。防：给帧扫描类
  机制做缓存前，先算清楚缓存的内存语义（弱引用在目标平台存不存在），
  别用「js 上有 WeakMap」的形状想 cpp。
- **资产颜色/形状的形状假设，渲染实量优先于静态 tag 猜读**：issue 原文
  说 WindowBg 标题栏是「金色渐变带」，写探针时把静态 swf.xml 翻到的几个
  金色 fill 端色当依据嵌进了注释；真渲染一量，标题带是**蓝青渐变**
  （#38C8F6→#3AC0FB），金色列恒 0、那几个金色 fill 属于 ButtonOrange
  一类按钮皮肤——静态 tag 流里 fill 与几何归属的对应关系靠 regex 猜
  极易错配（本单静态分析还在嵌套标签与 DoABC 区上反复翻车）。防：量
  资产几何/颜色时，先把**最低成本的真实渲染**跑起来再看 tag；swf.xml
  的 DefineScalingGrid 这类结构坐标可信，fill 颜色归属不可信。

## 2026-12-21 · #291（implement：隐藏/替换原版显示件前，先查它承载了哪些行为）

- **「这层只是画出来的」极少成立——原版自绘件往往同时是唯一的反馈通道**：
  #231 把游戏自绘工具光标层整层隐藏时按「光标＝装饰件」处理，裁决里写的
  「工具态由工具栏按钮选中态表达」在原版**根本不存在**——ToolBar.as 的
  onToolClick 只调 setCursor 换光标，不给按钮换帧、不加滤镜，「选中了什么
  工具」与「铲地/浇水动作动画」两种反馈全由光标剪辑一个件承载（动作段
  就是剪辑自己：stageClick 的 gotoAndPlay(2)）。整层一藏两种反馈同归于尽，
  真机上「点铲子没反应、铲地没动画」——全绿 CI 完全看不见（html5 上
  适配层编译不出去，视觉门拍的都不是触屏形态）。防：**隐藏/替换任何一个
  原版显示件之前，先枚举它的监听器与时间轴承载了哪些行为**（grep 它对
  stage/输入事件的响应、gotoAndPlay 的播放段、别处的轮询/状态机读它的
  什么状态）；「它承载的行为已经由别的件表达」这个前提要对着原版代码验，
  不要顺手假设——裁决文字自己可能就是错的，错的前提会在事件数据缺失的
  平台（触屏无 hover）上放大成真机事故。
- **状态机观察「时间轴已播完」用帧号回绕，比超时可靠一档，但超时必须仍
  在**：瞬显的收层判定是「剪辑 currentFrame 绕回第 1 帧（被帧脚本 stop()
  停住）」——它把「播完」钉在剪辑自己的时间轴语义上，不依赖对每种光标
  帧数/帧率的静态盘点（盘点只用来定超时上限的安全网值）；deadline 超
  时只兜「帧信号因故永不出现」的病态（剪辑卡死/剪辑停留在某帧不播）。
  防：凡「等一段动画结束」的需求，先看有没有**剪辑自身的状态信号**
  （帧号/停止帧/循环点），别上来就用固定毫秒数猜动画时长。
- **openfl 的 __enterFrame 广播不判 visible——「层级隐藏不影响播放」是
  结构事实，可以成为设计底座**：DisplayObjectContainer.__enterFrame 对全
  子级无条件逐层下传，visible=false 的剪辑照常步进时间轴（与 Flash 原版
  「visible 不冻结时间轴」同形）。这决定了瞬显的实现形可以只是「拨层
  可见性」而不必暂停/恢复/重驱动任何时间轴——最薄的接入往往是不用接
  入时间轴的那一个。防：设计适配层时先确认宿主引擎的帧驱动是否被
  visible 冻结，别按直觉引入不必要的播放状态机。

## 2026-12-22 · #292（implement：缓存通道的成本登记必须覆盖「恒 miss」路径）

- **「缓存 + 失效重扫」在目标可能缺席的场景里，miss 就是常态——重扫
  必须限进周期任务，每帧路径只许读**：牧场光标层的发现做成缓存通道时，
  头注登记为「命中缓存零成本……失效才全树遍历（低频：装载/重建才
  发生）」——但「失效」有两种：实例离队（真低频）与**树上根本没有该
  实例**（恒 miss）。牧场层在该教训落笔时的构建里不存在（彼时 mcloader
  未翻译、进牧场走 QzoneJSAPI.toApp 外跳；#512/#513/#516 落地后牧场层
  进场即存在、农场默认态未命中仍是常态——恒 miss 的成本论证不变），
  缓存为 null 于是**每次**调用（每帧
  心跳 ~24 次/秒 + 每个 CLICK）都是一次全树递归扫描，10 倍超出 #231/
  #291 登记的扫描频次上限（复扫周期 10 帧 ≈0.4s 一次）——登记句与
  实际成本完全相反，而真机农场默认状态的唯一运行时足迹恰是它。
  正当化理由也失真：「帧迹观察每帧要读、复扫周期太粗」——帧迹观察
  实际读 Cursor.currentCursor 静态位、根本不消费层缓存（先核实消费方
  再写理由）。防：做缓存结构时把 miss 路径单算一笔——「低频失效」
  只在「目标真的会出现」的前提下成立；目标可能缺席（模块未装载/
  功能未接线）时，缓存等于没缓存。成本登记句落笔前先回答：缓存为
  null 时这个函数每秒被调多少次、每次实际做什么。修法先例：每帧
  路径只读缓存（null 即 no-op），扫树并进复扫周期的既有全树遍历
  （TouchInput sweepToolbars 三件同扫零增量），失效即时作废、重扫
  等周期。

## 2026-12-22 · #300（牧场窝棚升级链确定性闪退：缺符号壳——补壳与消费点接线守卫必须同单落地）

- **「壳缺位」与「壳 pending」是同根不同病：确定性 NPE vs #274 竞速
  NPE，别拿时序思路修缺壳、也别只补壳不修时序**：#274（升级窗
  createPanel）是壳**在**而时间轴未挂的竞速崩——首开按需拉库的在途
  窗口里偶发；#300（牧场树同名窗）是壳类**根本没编译进产物**——
  `MaterialLib.getMaterial` → `Type.resolveClass` 恒 null，
  `_panelUI`/`_ui` 恒缺位，开窗即崩、100% 复现。症状同族（升级链
  闪退）、修法同根（afterAttach 重放），但只补壳会把「每开必崩」
  变成「首开竞速崩」——从可稳定复现的缺陷变成偶发缺陷，比不修更
  难查。防：补符号壳时必须同单审查该壳**每个消费点的 ctor 装配面**
  ——凡「getMaterial 后立即裸取具名子件/直调 setData」的构造器照
  #274 课判据过一遍（构造点是否可能发生在库加载完成之前），守卫
  随壳同 commit。DenShedItemRender 即例：ctor 直调 setData（原版
  语义=素材就绪后同步执行，DenShedItemRender.as:18-24）在壳落地后
  立即变 #274 族 NPE，接线进 afterAttach 后还要管「恰好一次」——
  重放体内不得再登记（Loader 远程图副作用与 addChild 双跑是
  #300 的显式约束）。
- **「符号在 swf 导出表里」≠「壳在 src 里」：resolveClass 查的是编译
  期类表，不是 swf**：levelUpUI_v_1 早已入库（#274 修复实证在用），
  symbols.csv 45/56/59/64 四行同表——59/64（Update.denShedRender/
  denShedPanel）无 shim 类即整条窝棚升级链闪退，且 @:keep 救不了
  零编译期引用的类（dceAnchor 头注已证）、dceAnchor 也不自动覆盖
  新类——三件套（导出表符号 ↔ src 壳类 ↔ dceAnchor 锚）缺一环就是
  resolveClass null。防：模块接入「按名取材」消费链时先做三件套
  对账（本仓验法：`grep 导出名 legacy/decompiled/<库>/symbolclass/
  symbols.csv` ↔ `src/` 同名 @:native 壳 ↔ SymbolClass.hx dceAnchor
  行），零引用符号走 `tools/swf_code_audit.py` 先分流素材/代码
  （CLAUDE.md 资产节）；测试侧 eval 编译表锚（MaterialFakes 类头
  机制）是同一坑的 eval 面——root 包符号类零静态引用不进 eval 编译
  表，假域 resolveClass 同样恒 null。

## 2026-12-22 · #301（看门狗矢量符号族：逐号核实拼接前缀白名单的方法与命名陷阱）

- **「拼接前缀误报」的白名单条目不核就是豁口藏身处，逐号核实只能走
  配置链推导不能走扫描**：扫描器只见 `getMaterial("FDog" + this._id)`
  的前缀字面量，逐号反射名实体（FDog1…FDog100）它永远看不见——白名单
  一句「逐号解析」就把整族豁口盖过去了（#289 落地时的原话「是否属真实
  豁口需立项核实」挂了 21 天）。核实的正确路径是从配置链推全号域：
  dog_info（nc_data.php CDATA）× asset_id → asset 表 → 落盘核验 ×
  dump_swf.php 实测导出表——四层证据各自可独立复查，然后按「swf 在 =
  入库+shim+锚 / 不在 = 登记」分流（issue #301 的分流模板）。防：凡是
  运行时拼名的反射族（前缀白名单条目都是），立项时先写「家族域从哪
  推」——配置表推导写进对账门（FDogMaterialLibrariesTest 的
  enumerateDogFamily 与生成器逐字同构），别抄死清单：配置变更（增号/
  换档）即家族定义变更，门自己先红。
- **素材文件名 ≠ 反射键 ≠ 符号名，狗族三件事全部错位**：库 id 是 swf
  文件名去 .swf 逐字（含误拼尾巴 `FDog10_v_1_v_1`）；FDog20 的 b 档
  文件名是 `Dog20_v_1.swf`、FDog18 的 s 档是 `Dog18b_v_1.swf`——但
  导出符号名（= 反射键）全族零例外是 `FDog<num>`/`Dog<num>`。另外
  b 档 swf 普遍另导出 `Dog => char#0` 的 Flash IDE 文档类——看着像
  立绘档符号其实是文档类残留，无人消费。防：生成器/对账一律以
  dump_swf.php 的 SymbolClass 导出实测为绑定依据（fish_10 教训同款），
  库 id 逐字取文件名，两端都不按命名约定脑补；逐号审计时把「同族
  未引用的旁版本文件」（FDog13_v_1 vs 配置指向的 FDog13_v_2）标清，
  别按目录最新版入库。
- **同号双档双族：缺一个档的「半族」就是没修**：狗素材一件两档——
  场景矢量（FDog 键）与小店立绘（Dog 键），两条反射消费链各自独立
  （DogRender.hx:62 场景位 / MaterialProxy.hx:157 店铺预览），键空间
  不同、宿主 swf 不同，缺任一档该号该面静默空白且互不报警。这是
  #139「半族=没修」判据的双族版：族的定义域不是「号」而是「号 × 档」。
  防：反射族的逐号覆盖门先枚举**档面**再逐档对账（FDogMaterialLibrariesTest
  的 pairs 摊平法）；生成器输出按档排，单档失败不许半绿收官。

## 2026-12-22 · #301 attempt-2（exporter 惰性可达性 vs T3 全枚举：死多帧 sprite 的 clipMissing 红形与分流）

- **T3 clipMissing 红的第一反应不是「剪辑真丢了」，先判「期望侧在要求一个
  运行时本就不存在的字符」**：swf 库 exporter（haxelib 3.4.0，只读）的
  `processTag` 是惰性导出——字符只在**被某条已放置时间轴引用**或**带
  SymbolClass 绑定**时进 zip；零 PlaceObject 引用、零绑定的多帧
  DefineSprite（FLA 库删改残留）在**原版 Flash 运行时同样无任何实例化
  路径**（AS3 只能按导出名取类）——zip 合法缺件不是缺素材。但期望侧
  结构提取按「多帧 DefineSprite」全枚举，clipMissing 照红不误（#301
  FDog96_v_1 实证：#26/35 帧、#29/12 帧，全片 75 条 PlaceObject 无一指向，
  58 件狗 swf 仅此一件）。**核查配方**：走查 tag 流扫 PlaceObject 族
  （4/26/70，flags1&2→depth 后 UI16；P3 记得先跳 hasClassName 的串）+
  根级 SymbolClass(76)/ExportAssets(56) 绑定表 + 递归进 DefineSprite
  （cid:fcount 各 UI16）——三件套都空就是死字符（本教训落地时一次性
  扫描器在 /tmp 未入库；ship 侧资料足以手拼）。**分流**：死字符 → 按
  render-gate.md 裁决流登记 GateExemptions（期望侧盲区候选待人裁，非
  deviations——原版与移植同不显示，无行为偏差）；有引用却丢 → 真回归
  或转换器缺陷，不许豁免。防：新素材入库后 T3 全量撞 clipMissing，别在
  翻译侧找根因（探针编译线无 -cp src，src 侧一律进不去），先扫可达性。
- **手拼字节级扫描器先读 header 位图——RECT 是变长位域不是固定偏移**：
  CWS 解压后第 8 字节起不是第一个标签，是 RECT（5+4*nbits 位，nbits 在
  首字节高 5 位）+ frameRate/fcount 各 UI16——直走 tag 流 100% 脱同步
  （#301 一次性扫描器第一版即踩，喂出全 0 假阴性）。另 DefineSprite 的
  frameCount 是 UI16 不是 UI32，读 4 字节会错 2 字节进子标签流、子树
  全崩。**对照系**：format 3.7.0 Reader.hx 的 TClip/readPlaceObject/
  readSymbols 与 dump_swf.php 输出双对照，字段序存疑先查 Reader.hx 再写。

## 2026-12-22 · #302（时间轴实例名→成员字段：PlaneWindow 形符号 shim 的 FVar 镜像义务——镜像只救稳态，首用 pending 崩溃链是已知遗留）

- **原版导出类「时间轴实例名接进成员变量」的接线，openfl 侧藏在
  `AnimateTimeline.__updateInstanceFields`——shim 不镜像 FVar 成员，
  消费点直查字段就恒 null**：Flash SymbolClass 把导出符号的时间轴
  具名子件直接接进 AS3 类里声明的 FVar（PlaneWindow.as:11-21 六个：
  tfQD/btnOK/tfHrs/tfSum/btnClose/tf1）；openfl swf 3.4.0 的等价物是
  `AnimateTimeline.__updateInstanceFields`——时间轴挂上后按
  `Type.getInstanceFields` × 同名子件回挂实例字段（js 目标实例 var
  同样出现在 getInstanceFields，容器 haxe 实测过）。shim 里**照原类
  声明这些字段**即恢复**稳态**接线（attach 后的构造全靠它）。防：给
  反编译出**带成员字段**的原版符号写 shim，字段清单照 ABC FVar 逐个
  镜像，别只 bind 时间轴。
- **镜像与否由消费方取件通道裁决，不看符号本身；`dynamic` 类消费方
  自造的字段不在此列**：MaoPaoFlag 的 infoTxt「不落字段」先例成立，
  正因其消费方走 `As3.childOf`（字段后回退 getChildByName）；PlaneWindow
  消费点全部 Reflect.field 直查零回退，就得镜像——判据是消费点怎么取件
  （已落 assets.md 符号 shim 义务 ⑦）。原类 `dynamic`、消费方临时造的
  动态字段（PlaneWindow 的 `__mask__`，FarmLandController.hx:321
  setField、:776 读/:780 摘）**不要**镜像：js/html5 落实例影子字段
  读写成立（CI 门所在目标），cpp 侧 `Reflect.setField` 对无声明字段
  抛 Invalid field 是消费点翻译形态的既有缺口（另行立项），shim 侧补
  字段救不了 cpp 也歪曲 js 语义。
- **【已知遗留（review-impl round 1 驳回补登记，2026-12-23）】镜像只
  保证稳态，救不了首用——attach 前镜像字段一样是 null，「未镜像＝窗体
  全空白但不炸」的闭环写法是错的**：attempt 1 本条曾写「不声明则……
  撒肥窗文本/按钮全空白但不炸、#301 半族同形的静默缺件」，驳回纠正：
  (a) PlaneWindow 的消费点 onPlaneLoaded（FarmLandController.hx:304-359，
  逐字照译、#295 判语冻结）拿到实例后**无判空**直写
  `cast(Reflect.field(_loc1_, "tfHrs"), TextField).text`（:332-333）——
  字段为 null 即 TypeError（html5/js 的 undefined.text），镜像与否两态
  都不存在「空白窗」中间态；「不炸」只属于库未入库的 null 支（:307
  getMaterial 返 null → :309 早退、无窗静默——#295 认可的原版「类取
  不到」等价路径），壳一旦落地、这个消费面就只剩「炸」。(b) 首用崩溃
  链（确定性、每次冷启动首点飞机必中）：壳类编译期注册 → onPlaneClicked
  （:404，:410 requestClass）的 getClass 命中、短路**同步**直回调
  （RSLManager.hx:127-137）→ 此刻 plane_v_0 必未装载（非 preload；库内
  另两个符号的消费全在飞机流程内部、晚于开窗——PlaneAnimation 的
  EVENT_PLAY_PLANE 由撒肥 CGI 应答派发（FarmLandModel.hx:353），
  LandCropEffect 的 animation:true EVENT_LAND_CHANGED 只在
  onReloadLandsSuccess 的 _refreshLands 支（:965）派发，该数组唯一
  填充点 countNoneMatureLands（:591-609）仅两处调用、全在飞机流程内
  （onPlaneLoaded :326 开窗装配、callPlane FarmLandModel.hx:1266 确认
  下单）——开窗之前零暖库路径）→ getMaterial 构造 shim 时
  SymbolClass.bind 入 pending、异步拉库（SymbolClass.hx:507-509），
  构造器返回空剪辑、六字段全 null → :333 TypeError，先于 :359 的
  addEventListener(CLICK) 崩，而 :317-319 的模态遮罩已铺满 stage——
  窗口永不可关、全 UI 锁死。(c) 原版无此形态：AS3 里 PlaneWindow 类只在
  swf 网络加载完成后才注册进 ApplicationDomain，onPlaneLoaded 运行时
  时间轴必然已挂——编译期类注册 vs 按需网络加载的时序冲突族（#274
  CardsGameWindow 同族；#300 条「补壳必须同单审查消费点 ctor 装配面」
  防的正是本形态）。修法方向＝消费点接线进 `SymbolClass.afterAttach`
  待绑窗口重放（Crop.hx:213-226 先例）——消费点被冻结，本单登记不修
  （shim 头注点名 + follow-up 随本单收口立项，deviations 落账归人）；
  库装载完成后的后续构造走同步 attach（SymbolClass.hx:504）即恢复，
  「首用一拍之差」。防：给「消费点无判空直取子件」的符号落壳时，先照
  #274 课判据过一遍构造点时序（构造是否可能发生在库加载完成之前）——
  消费点在冻结名单上（调用点照译不动）就先登记已知遗留再开工，别让
  补壳把静默 null 支推进成用户可达的确定性崩溃。

## 2026-12-23 · #302 implement rerun（html5 构建冷缓存记忆死亡：swf zip 缓存的 mtime 失效链与 touch 复温法）

- **构建产物 zip 缓存靠 mtime 判新，fresh checkout 才全库失效（2026-12-24
  #319 更正本条初稿的归因：sync 的 cp -p 不刷 mtime）**：swf 3.4.0
  processLibraries 的缓存判据是 `export/html5/obj/libraries/<库>.zip` 的
  mtime 同时晚于源 swf 与 run.n（swf/3,4,0/scripts/Tools.hx:~1045 的
  sourceDate<cacheDate && toolDate<cacheDate）。初稿曾判「
  scripts/sync-legacy-assets.sh 每次跑都 re-cp 全部资产副本（源 swf
  mtime 全量刷新），于是每次同步后首次构建纯冷磨」——与现状不符：该
  脚本自骨架起文件拷贝就是 `cp -p` 保 mtime（:39），实证 resync 只传
  原件 mtime、副本 mtime 与原件逐秒相同（2026-12-24 #357 复测同形），
  同步不刷缓存；真正的失效源是 **fresh 容器 checkout 给 legacy/deploy
  原件盖了当下 checkout 时刻，cp -p 原样传播到 assets/legacy/**——
  checkout 时刻晚于既有 zip 的 mtime 即全库 sourceDate<cacheDate 翻转
  （冷磨观察与数字照旧成立，因果链在 checkout 不在同步）。冷磨时
  generateClasses 只往 `output.assets` 内存数组推、不落盘（zip 之外的
  产物要到最后资产拷贝阶段才写），每库滞留 ~4-5MB、4658 库累计 20GB
  量级——8GB 盒 + 满 swap 上 RSS 到 5-6GB 后吞吐从 ~70 库/分崩到
  3 库/分、活进程卡死态 D（disk sleep），实测 30 分钟只磨掉 1182 库、
  一生一死跑不完。后果面不受更正影响：touch 复温对两种机理都正确
  （zip 内容由源 swf 字节决定、与 mtime 无关——mtime 变旧而字节未变
  即可秒级复温），microbuild 的 sha1 核验+touch 复温（tools/
  microbuild.py scan_diff：mtime 失效不直接重转、先三关校验+swf sha1
  裁决）对两种机理都兜底。反直觉处：CI ubuntu-latest 的构建步只要
  ~11 分钟（web.yml 注释实测 11m01s），因为 CI 每次干净 checkout、
  缓存目录是 GitHub 的 ~/haxelib 缓存不含 obj——所以 CI 全程走不到
  zip 缓存命中，但 CI 的盒子也一样大……真正的差别待考（容器内核
  I/O 与 swap 形态）。
- **修法（复温，成本秒级，语义严格正确）**：`export/html5/obj/libraries/`
  里已有 zip 的内容由源 swf 字节决定、与 mtime 无关——源 swf 是 legacy
  原件拷贝（bytes 不会变），所以对**所有已存在且非空的 zip `touch`**
  一次（mtime 刷新到当下）就全部恢复缓存命中；**0 字节的 zip 是被杀的
  构建在 File.write(cacheFile, true) 打开后（Tools.hx 的
  AnimateLibraryExporter ctor :177）没落盘就被杀的残骸**——这批必须
  `find -size 0 -delete` 强制重走（实测残骸 1658 个）。命中时单库成本
  ~零：跳过解析与导出、只推一条 BUNDLE Asset 引用；冷处理才进 SWF
  解析 + AnimateLibraryExporter。复温后实测：2870 个命中库 ~2 分钟过
  （峰值 1383 库/分），剩下 1788 个真冷库磨完即绿，BUILD-EXIT=0，
  全程 worker RSS ≤2.2GB。
- **教训防法**：动过 `assets/legacy-assets.txt` 的任务在跑 html5 构建门
  之前，先 `find export/html5/obj/libraries -name '*.zip' -size 0 -delete`
  再 `touch` 存量 zip；后台跑门用 ≥1h 的 timeout（默认 600s 必砍死，
  本单两轮 10 分钟墙各牺牲一次全量冷磨）。同一经验同时适用于
  `scan_dyn_access.sh`（其内部自跑一遍 html5 构建）与一切依赖
  export/html5/haxe/debug.hxml 的后续门（scan_cpp_typer.sh）。

## 2026-12-23 · #305 implement（mc/wild 反射符号普查收口：撞名包 mcSym、导出表对叙述、SWF 手解析起点、moduleList 绑定序）

- **test 树同名假面类会拦住 root 包 shim——落 mcSym 包 + @:native 换键**：
  新符号 shim 要在 root 包建 `<符号名>.hx` 时，先核 `test/` 是否已有同名
  假面类（scan_module_paths 跨树重复模块路径门拦重复，eval 每引用点独立
  收集模块路径所以测试本身不炸——**门不炸不等于可以建重名类**，编进同一
  html5 产物时 $hxClasses 键互踩）。撞了就落 `src/mcSym/` 包 + 类上
  `@:native("符号名")` 回键（wild.com.shell 大写包段钉名先例），门按
  @:native 通道解析类。本单实测撞名 11 件（Animalnfo/DataLoading/
  ErrorTips/Grass/GrassPointNew/HelpAdd/HouseIcon1/HouseIcon2/LExpTitle/
  ProductInfo/Tool_2_34）。**叙述注释 ≠ 实测**：write-tests 阶段头注把
  Tool_5_101 列进撞名集（实测 test/ 并无该假面）、漏了真撞名的
  Tool_2_34——照叙述建表会漏键撞名会错包，逐件用 scan_module_paths
  /ls 实测为准。
- **前缀族的「N 件」计数不可信，逐号枚举认导出表**：白名单 CursorTool_
  条目理由写「八件」，dump 出的导出表实为 11 件（CursorTool_4_3/4_18/
  4_72 三件被叙述漏数）——按计数建族会漏三个符号（运行期静默 null、
  不崩不留痕，CI 全绿也查不出）。防：凡是「前缀族」清单，以 probe/
  dump_swf.php 的逐符号导出表为准生成，条目理由里的计数只当线索。
- **SWF 手解析：tag 流起点 = 文件头 8 字节 + 变长 RECT + 4**（u16 帧率 +
  u16 帧数—— RECT 后面还有 4 字节才到第一个 tag）：RECT 是 5bit nbits +
  4×nbits 的位域、长度随内容变，先 skip_rect 再 +4 才是 tag 流。漏掉 +4
  会把帧率帧数当 tag 头解析，walk 直接走偏、全部 tag 读成乱码。tools/
  probe_symbol_types.py:37 固化此判；结构速查优先复用 dump_swf.php。
- **多库同导符号的绑定库按 moduleList 先到先得**：mc 侧
  MaterialLib.searchClass 按 materialArray 顺序解析，即 mc_main.php
  moduleList 序（farmui1_v_42 → farmui2_v_44 → commonui_v_12 →
  wild_ui_v_10 → title_v_7，moduleList2 更后）。shim 建给哪个库不是
  自由裁量：绑后库 = 原版解析拿不到该库符号（bind 键对不上）。次生
  判定——**前库绑走后，后库同符号的帧脚本登记行是「休眠」不是「漏」**
  （CursorShouHuoAll 的 wild_ui 副本：原版同样解析不到它，别补挂）；
  同名符号跨链双库（nc_main.php 的 farmui2_v_58 vs mc_main.php 的
  farmui2_v_44 都导 Arrow 等）同理各链各绑，@:native 键全局唯一。

## 2026-12-23 · #321 implement（合成 over/out 的容器级副作用 + #if android 接线盲区：触屏工具反馈两缺陷漏网）

- **合成的 over/out 会触发容器级监听器的业务副作用——「每个祖先都收」
  不只是 Tip 收尾通道**：#231 的合成 roll 逐层无条件派发为「父级捕获监听
  自然收到」与叶子/中层 Tip 收尾而设计，但逐层＝命中链上**每个**祖先的
  roll 监听都会跑——FarmLayer.onRollOut 这种容器级监听里藏着
  useSystemCursor(true) 的业务副作用，抬指那发合成 ROLL_OUT 把光标剪辑
  visible 藏掉，紧跟的 CLICK 里 CursorLayer.stageClick 早退，铲子动作段
  从此不播（#291 合入即带着这个缺陷上真机，两周才由所有者反馈发现）。
  防两条：(1) 给合成事件加新收件方时，先 grep 命中链上层级的 roll/out
  监听器看有没有业务副作用，Tip 系之外的有副作用的容器进排除名单
  （#321：FarmLayer/RollCollection，只排 ROLL_OUT 不排 ROLL_OVER——
  over 路径与原生按下过渡状态幂等）；(2) **接线必须有测试**：判定核
  再怎么钉契约，接线错一样全灭——「合成 ROLL_OUT 派给 FarmLayer」这种
  缺陷单测走不到，因为接线整段包在 `#if android` 里。#321 的解法是把
  接线提取成可构造的实例类（TouchInputRuntime.new(stage, app)），eval
  替身 Stage + 真实 FarmLayer/CursorLayer 就能在单测里走「按下→抬起→
  CLICK」全链（test/shim/TouchInputWiringTest.hx，修复前红）。凡是
  `#if <目标>` 包住的整段接线，提取入口比事后真机反馈便宜一个数量级。
- **SimpleButton 本体的 filters 永不上屏（openfl 9.5.2 全渲染器同病）**：
  Context3DSimpleButton/CanvasSimpleButton/CairoSimpleButton 的
  renderDrawable 直接渲染 `__currentState`、**不经 `__updateCacheBitmap`**
  ——按钮本体 filters 完全不参与渲染，写了也是白写（#291 工具栏高亮
  真机上「铲子钮没亮」的根因，html5/web-smoke 一样测不出——冒烟不验
  视觉）。防：给 SimpleButton 加视觉反馈，写它的**显示态**
  （upState/overState/downState——AnimateButtonSymbol 每实例新建的普通
  显示对象，走常规 cacheBitmap 滤镜路径）；判定用参数级 indexOfGlow
  （set_filters 逐件 clone，身份比对恒假）。同类教训推广：**openfl 渲染
  器对特殊显示类（SimpleButton/Video 等）有旁路渲染路径，先查渲染器
  源码再选写入面**，别按「filters 是通用属性」想当然。

## 2026-12-23 · #322 implement（requestClass 变量名是覆盖门盲区：25 符号静默缺 shim）

- **反射覆盖门只扫字面量，变量中转的反射取用整族漏网**：`SymbolShimCoverageTest`
  扫 `getMaterial("字面量")` 形，而 MaterialProxy 道具/武器链是
  `requestClass(变量,…)`——`GetCropID.idToToolName(id)` 查 `_toolList` 表、
  `getWeaponName("Small", id)` 拼字符串——编译期类表缺哪个 shim 门都看不见，
  25 个缺口带着「补一个 Fertilizer 先例 shim 就以为收工」的假象躺了两个月，
  直到所有者真机看见「商店道具全是加载中/免费」。防：凡枚举域在配置/表里的
  反射家族（_toolList 21 名、weapon1-7 目录枚举），门照
  `ToolMaterialLibrariesTest` 模式从权威源**解析**枚举（不抄死表），每个名字
  要么有 shim + 锚、要么进带普查证据的豁免表（dump_swf.php 全量导出表扫描
  零命中才算「部署包无此素材」）。「补一例先例 shim」不等于家族收工——
  #139/#181/#249/#301 的「全族一次建齐」纪律在变量中转形态同样成立。
- **AS3 松等 `x == 1` 对 Boolean 数值化**：`param1["saleOut"] == 1`（Item.as:78）
  在 AS3 里 `true == 1` 为真（Boolean→Number 强转后比）；Haxe `Dynamic(true)
  == 1` 是假（严格类型比较，eval 实测），直译会把「售罄」永远译成 false。
  防：Dynamic 对数值字面量的比较统一 `As3.floatOf(x) == n`（DecorateController
  先例），Boolean 一侧真值化是 toNumber 的本职，别自己发明 `x == true || x == 1`。
- **microbuild 转换批在跑时别并行启动任何会自拉 openfl build 的门**
  （scan_dyn_access.sh/scan_cpp_typer.sh 在 debug.hxml 缺席时自动先跑全量
  构建）：两个进程的 lime 内嵌转换器对同一批 `obj/libraries/*.zip` **非原子**
  覆写（microbuild 自己的 convert_one 是 临时件+校验+rename 原子链，lime
  内嵌的不是），赢家的整 zip 被输家的半 zip 盖掉——133 件 4K 整数边界截断
  zip（2026-12-23 实证：microbuild 状态簿记 size 63015/有效，6 秒后 mtime
  被覆成 61440/无中央目录），microbuild 收尾校验「bin/lib 未收敛 133 件」
  响亮红。与 #108 条（kill 后重启竞争）同族不同形：那条是死进程遗留写，
  这条是两个**活**进程的正常写交叉。防：debug.hxml 生成前扫描门一律串行
  等 microbuild 收工（hxml 在则扫描门不再拉构建，可并行——它们只写各自
  tmp 目录）；撞上了不用全量重建：microbuild 校验报告即损坏清单，逐件
  `neko run.n process` 重转 + obj→bin 原子拷贝即收敛（本单实证 133/133 修复，
  4656/4656 全量校验通过）。
  **（2026-12-25 #359 起「防」段机械化，纪律作废）**：两边都接了
  `tools/buildmutex.py` 互斥锁——microbuild mutating 形全程持锁、扫描门
  自拉构建段持锁，并发变成等待/拒跑而不是腐蚀；本条机理（为什么必须
  互斥）仍然是锁的存在理由，「撞上后差集重转」的收敛法对锁上线前的
  旧腐蚀面仍有效。

## 2026-12-24 · #323 implement（swf 吸收丢摆放矩阵：scale9 皮肤滚动条歪/到不了底）

- **swf 3.4.0 的 scale9 吸收分支 copyFrom 只搬 graphics，子件的摆放矩阵随
  removeChild 一起丢**——损失是**静默**的：VScrollBarThumb 把 65×14 横条
  char#628 旋转 90° 摆成 14×65 竖条、grid 也按摆放后形态定义，吸收后补偿
  量到的是未变换的 65×14——宽越窗（「歪」）+ grid 底缘越界负跨度钳 0
  （「到不了底」）双双跑偏，而恒等摆放的 HScrollBarThumb（同一子件！）
  渲染正常，排查时极易误以为是滚动逻辑错。实查全库 94 枚 scale9 符号
  census：非恒等摆放仅 6 枚（farmui 滚动条族 3、Fertilizer 化肥罐族 2、
  arborDayLv2 1；逐枚清单与例外形态见
  test/shim/Scale9SkinPlacedBoundsTest.hx 类头）——**此类「子件摆放矩阵
  非恒等」的符号极少但全坏**，census 必须全库扫（#323 的「其他库须补扫」
  抓到了 Fertilizer/arborDay 两族，farmui-only 视角会漏）。
- **恢复结构比变换测量便宜且更忠**：吸收是无条件 graphics.clear() 后
  copyFrom 的形状搬运——本体 graphics 里剩的**恰好**是被吸收子件未变换
  的原始内容。修法不是「测量时乘矩阵、栅格化时合矩阵」两头改（draw 矩阵
  合成、切片坐标系、origin 对齐全要跟着调），而是把内容原样搬回一个带
  摆放矩阵的临时 Shape 挂回 mc——恢复后与吸收前结构逐值等价，下游
  getBounds/draw/layout/relayout **零改动**，矩阵既进测量也进栅格化是
  结构恢复的自然推论。多子件符号（Fertilizer：被吸收首件 + 未吸收次件）
  的并集测量由 getBounds 语义自动正确。
- **复刻 haxelib 私有时间轴逻辑时按「数据形态的保守边界」分流，不做全语义
  复刻**：AnimateTimeline.init/enterFrame 的实例集合构造（CREATE 去重 →
  帧一 CREATE 矩阵重应用 → 深度排序取首）在 census 实查形态下是纯 CREATE
  单帧列表；UPDATE/DESTROY/多帧符号的有效矩阵复刻成本不值——**命中即放弃
  恢复、走修复前原路径**（行为逐值不变的兜底）。同理 clipDepth>0（遮罩）
  与 visible=false 的摆放也放弃恢复——census 零命中的形态不值得验证成本。
  放弃恢复 ≠ 缺陷：这些形态修复前后的行为一致，只是没变好。
- **BitmapData.draw 的子件变换照常合成，只丢对象自身变换**——恢复挂回的
  Shape 的摆放矩阵在 draw 时生效，不需要把矩阵合进 draw 的 matrix 参数
  （#107 探针「draw 不带矩阵不应用对象自身变换」的另一半：子件链的相对
  变换是显示的本来语义）。draw(mc, m) 的 m 只管栅格化的像素原点/倍率。

## 2026-12-24 · #324 implement（qui 纵向滚动条同一 API 表面下有两套单位：按像素接入前必须查 scrollMode）

- **`vScrollBar.scrollPosition` 的单位随 scrollMode 分裂（行/像素），「纵向
  滚动条可见且可用」不是统一介入面**：#324 内容拖动 attempt 1 把任何可用
  纵向宿主都当像素滚动面，漏了 ComboBox 下拉件 `new List`（健康模式窗
  小时/分钟两下拉可达）——ListBase 构造置 `vScrollMode = "line"`
  （ListBase.hx:82）、showVScroll 拷进滚动条（ScrollBase.hx:130），其
  scrollPosition 单位是**行**（legacy ScrollBase.as:341-353 _scroll 的 LINE
  支写 _scrollPositionV、pixel 支写 _scrollRect.y）：手指 13px 被写成 13
  行（约 81% 行表全程）、每个 move 还同步触发 ListBase.onScrollChange→
  整表 rebuild（legacy ListBase.as:473-475/:130-188）销毁命中条目——
  且行表在 issue 批准面（商店/仓库）之外。review-impl 2026-12-24 驳回，
  模型/接线级 4 用例红点收口（`usableVBar` 追加 scrollMode 读，LINE 排除）。
  防：接入 qui 滚动通道（写入 scrollPosition/thumbPosition、或把滚动条当
  手势介入面）前先读 `scrollMode`——TileList/Canvas 的私储恒 null 照拷
  （pixel 缺省形态），只有 ListBase 族是 LINE；「宿主可用」与「宿主在
  批准面内」是两道独立的闸，后者看 issue 原文的「要做什么」清单。
## 2026-12-24 · #328 implement（真机位图缓存不含舞台放大倍率：朦胧根修与四个引擎层坑）

- **真机上位图缓存不含舞台放大倍率**（issue 验收要求的 lessons 一行）：
  openfl 的缓存位图尺寸 = 对象逻辑尺寸 × `renderer.__pixelRatio`，而
  `__pixelRatio` 取自 `window.scale`——真机恒 1；舞台放大 k 活在
  `__worldTransform` 里不进缓存尺寸。凡走缓存路径的对象（带滤镜即
  自动缓存，DisplayObject.hx:2054——弹窗族全中）先按 1 倍画小图再被
  舞台拉大 k 倍，朦胧根因。修法是改渲染器密度（引擎摆放代数对
  pixelRatio 是不变量），不是 cacheAsBitmapMatrix——矩阵分支把缓存
  像素单位的偏移加在父空间坐标里且用户矩阵平移被清零，结构性无解。
- **改 openfl 渲染器全局参数前先全量追它的消费点**：`__pixelRatio`
  的隐患不在缓存路径本身而在 OpenGLRenderer 裁剪区（glScissor 在
  `__backBufferWantsBestResolution` 下除以 pixelRatio，密度改 k 裁剪
  区就错）——化解靠翻 flag，且 `configureBackBuffer` 每次 resize 重写
  flag，必须**每帧重申**。单看「缓存密度」一个消费点会漏掉裁剪面。
- **对账幂等要用值签名，实例同一性在引擎 clone 链上不可用**：
  openfl `set_filters` 逐项 clone，写进去的数组/滤镜实例和读回来的
  永远不是同一对象——按实例对账的幂等机制第一帧就失效（每帧叠乘 k，
  阴影几帧糊满屏）。值签名对账之外还有第二重坑：**剪除注册表条目
  不等于对象复原**——离树对象身上的克隆保持已缩放值，复用实例再
  入树会 entryless 重扫叠乘；防线是有界缩放记忆（recentSigs），命中
  重建条目不重写。涉「重写游戏侧数据」的 shim 都要过这两问：重复
  施加幂等吗？对象生命周期跨接线状态吗？
- **openfl 的监听 priority 只在同一 dispatcher 内排序，广播按注册序跨
  dispatcher 派发**——「挂 stage + priority -1000 就能排进所有对象的
  ENTER_FRAME 之后」是错觉（EventDispatcher.__addListenerByPriority 只
  排自己的 list；Stage.__broadcastEvent 按 __broadcastEvents 数组的
  push 序即注册序逐个 dispatcher 派发）。帧末扫描的正确挂钩点是
  EXIT_FRAME：Stage.hx:2433-2439 三广播（ENTER_FRAME → FRAME_CONSTRUCTED
  → EXIT_FRAME）同段连发后才 __enterFrame/__render，无论注册早晚一切
  帧内写入必先落定（DeviceFontLink.hx:182 先例）。本单实存反例：
  ResearchWin.enterframe 呼吸 glow 每帧重写 timeTxt.filters——ENTER_FRAME
  挂钩若跑在重写前，缩放结果被同帧覆盖，不是一帧滞后而是**永久变细**。
  凡「扫描-修正」型 shim 选挂钩相位时先问：写入方在哪个相位，相位序
  是结构保证还是注册序巧合。
- **量化「模糊/清晰」别用边缘过渡带宽度，也别用 bbox 宽度**：
  SoftCanvas 软光栅的 drawImage 是最近邻采样（逐像素 floor），欠采样
  放大呈块状而非涂抹——块状保边缘锐度，按边缘 ramp 判清晰度会漏判；
  blur 尾巴在低阈值下延伸到缓存分配边界被裁，bbox 量的是 padding 不
  是粗细。干净证据是**梯度段的 distinct alpha 值数**（1x 缓存尾巴
  量化成单档 {153} 硬色块 vs k 密度 10 档平滑）+ 缓存位图尺寸比
  （密度机制本身）。渲染探针的判据设计先于探针实现想清楚「什么算
  退化」——欠采样的直接证据是量化，不是糊。
- **scan_compile_scale.py 对 src/ 里的「无花括号 lambda」配对错乱退 2**
  （#328 implement attempt-1 CI 红形）：`foo(function(_) bar(), x);` 形态
  下，扫描器为找函数体的 `{` 会跳过「返回类型」，无花括号时把 lambda 体
  连同后续实参一路吞到第一个 `;`——外层调用的闭 `)` 被跳掉，配对栈上
  残留的 `(` 与后续 `}` 不配对，解析失败响亮红（与尺度命中同红，但定位
  行是配对错乱不是超阈值）。防：src/ 内事件监听/回调 lambda 一律写
  花括号体 `function(_) { … }`（单行也不例外）；收工自检别忘跑
  `python3 tools/scan_compile_scale.py`——本扫描在「机械自检必跑」清单
  之外（CLAUDE.md 只点名 dyn_writes/cpp_typer/dyn_access），但 web-build
  门禁 [4/5] 步有它，本地漏跑到 CI 才红就是一轮往返。
  （2026-12-26 #360 更新：**扫描器已修、约束解除**——无花括号 lambda 体改
  按表达式边界收口，上述配对样例全形态转绿，全树测量面零变化；新代码写
  单行 `function(_) bar()` 不再受限，2026-12-24 workaround 期已按本条改写成
  花括号体的旧代码**不改**（顺手改超范围）。配对样例随 `--self-check` 与
  CI [4/5] 步 `--ci-injection` 常驻，解析面回退当场红。）

## 2026-12-24 · #358（RenderGate/TimelineGate 转换面耐受：超时参数化 + T3 zip 闸同源）

- **转换耗时存在与字节量无关的病态形状——按字节缩放超时救不了，按「病型
  封顶×争用倍率」校准**：ZIP_CONVERT_TIMEOUT_MS 原值 120s 按重资产 7s×17
  倍定，语义假设是「耗时∝资产规模」；#304 实证 diy/1.swf（150KB 轻件）
  无争用单转 73.4s、并行争 CPU 下 >120s——exporter 对特定输入形状（不是
  大小）的病态耗时。分叉方案「按资产字节量缩放」恰救不了病型本体（轻件
  的病最重），否决；缺省抬 300s 的校准式是「病型单件值 × 修复池争用
  倍率」：池宽 min(jobs*2,16) 在核少盒上把单件墙钟吃 ~3.3 倍（实测同
  swf 空载 11s→4 并行 36s），73.4×3.3≈242s，300 与 microbuild.py 的
  CONVERT_TIMEOUT_SEC 同源（同一实证出同一真值，仓内不留两个超时口径）。
  240s 恰卡零余量不取——余量参数的意义就是余量。
- **「有进展即续等」在缓冲式产物上没有可靠的进展信号**：续等判据要求
  能中途观测「转换在往前走」，但 swf 导出器的产物落盘是缓冲式的、
  自然退出才 flush（2026-12-19 条：kill 僵进程本身制造坏件）——临时
  件大小中途恒 0/残缺，盯它等于猜。超时兜底 + 轮次重试 + env 覆写三层
  已覆盖实证病型时，别为理论上的挂死节省加不可靠的观测面。
- **同一份进程原语在两处拷贝，漂移从一行注释级差异就开始**：#249 把
  spawnCapture 移植进 TimelineGate 时两份代码体一致（SIGTERM→SIGKILL
  兜底两边都有），但 RenderGate 侧的「兜底 SIGKILL」注释没跟过去——
  两份「逐字同款」的拷贝从诞生起就漂了一行注释，代码级漂移（改一处
  忘另一处）只是时间问题，只是一直没踩到死循环进程把它踩实。共享
  原语的正确形态是模块单源（tools/ZipGate.mjs）而不是注释里的「同款」
  二字；两闸共用面（spawn/runPool/zip 闸）今后只改一处。
- **自检的响亮红模板跟行为参数走，不许硬编码参数值**：反例 C 校验
  「恰 N 轮转换后响亮失败」时正则写死「4 轮」，ZIP_CONVERT_MAX_ROUNDS
  一旦被 env 覆写成非 4，自检把自己人按生效参数产出的正确响亮红误判成
  失牙——参数化一个值时必须同步审它全部字面量回声（报告行、断言正则、
  注释）。
## 2026-12-25 · #359 implement（扫描门×microbuild 构建互斥：lockfile 陈锁自愈锁的落法）

- **#322 条的「撞上后按校验报告差集重转」是事后收敛，事前互斥在
  tools/buildmutex.py**（pid+starttime 双锚 lockfile，裁决登记在头注）：
  microbuild mutating 形全程持锁、扫描门只圈自拉构建那一小段、
  --scan/--dry-run 纯读形不入锁。同一锁顺带盖住扫描门 vs 扫描门与
  microbuild vs microbuild 两族同形竞争（两个活进程的正常写交叉，
  与 #108 死进程遗留写不同族）。拒跑侧（扫描门默认等 30s，
  SCAN_BUILD_LOCK_TIMEOUT 调）给「等 microbuild 收工再跑」指引；
  等待侧（microbuild --lock-timeout 默认 1800s）按扫描门一次冷构建的
  量级给上限。撞锁报错里的 pid 就是核实对象——超时仍拒跑先查持锁
  进程是不是僵尸（lessons 2026-12-19 实证存在 D 态不死的构建进程）。
- **lockfile 别用 flock**：flock 的 fd 会被子进程继承——本仓库实证过
  构建僵尸进程（D 态不死的 run.n process），它们拿着继承 fd 不放时
  锁比持有者的命还长，恰恰在最需要自愈的场景失效。pid 文件 + 判活
  的弱点是 pid 复用，用 /proc/<pid>/stat 的 starttime（field 22，comm
  段可含空格括号必须以最后一个 ) 切）做双锚：锚不符＝原主已死 pid
  被回收，按陈锁收。锚读不到时**保守按活论**——错杀活锁（两人同进
  临界区腐蚀 zip）比错等死锁（超时拒跑）代价大得多，不对称性决定
  默认方向。
- **陈锁回收的竞争收口是「原子摘尸」不是「判死后删」**：判死到删锁
  之间是两个操作，两个竞争者同时判死后都删都建＝都拿到锁。
  os.replace(lock, corpse) 改名原子——改名成功的一方独占回收权，
  失败方回循环重判（要么锁没了别人在建、要么原主其实活着又写了
  一手）。O_EXCL 创建与内容写完之间有微秒级空窗：读到空/半 JSON
  的锁件按 mtime 宽限 5s 内按「写入中」论不抢，超宽限按残骸回收——
  没有这个宽限，抢锁的会把写了一半的锁当陈锁摘掉，刚拿到锁的人
  锁就没了。
- **CLI 工具拿锁必须传调用方长命进程的 pid**（bash 传 $$）：acquire
  型的 CLI 拿完锁进程就退出——写自己的 pid 等于没锁（下一个竞争者
  立即把「陈锁」收走）。python 库内调用（microbuild）os.getpid()
  天然是长命进程不用传。放锁用随机 token 验主，不用 pid 验——
  release 也是短命 CLI，pid 对不上任何锁。
- **bash 脚本里 trap 链式覆盖的坑**：扫描门的 EXIT trap 在 WORK 清理
  段会被重设覆盖——覆盖点之前必须显式 release 并清空 token（覆盖后
  的 trap 里 release 拿空串是幂等 no-op），别把唯一的放锁指望在会被
  覆盖的 trap 上。SIGKILL 反正谁也拦不住，靠陈锁自愈兜底（这就是
  「显式放锁只是优化不是正确性」的含义——拿放毫秒级，无竞争逐字节
  不变的验收实测 cpp/dyn 两扫描门 stdout/stderr/rc 全同）。

## 2026-12-25 · #326 implement（requestClass 同步回调撞上未初始化字段）

- **requestClass 在移植版会同步回调，不能在依赖字段建好之前调用**。
  原版 RSLManager 代码逐字相同但行为不同：原版素材类不在预载域、
  init 时必走 miss 分支（回调排在网络装载完成后，永远晚于开窗链的
  init+首个 setData）；移植版素材符号编译期注册进 ApplicationDomain，
  命中分支（RSLManager.hx:141）**当场同步执行回调**——RedUpWindow.init
  第一步发请求，回调里 `_confirmButton.visible`/`_tabNav.selectedIndex`
  落在还没 new 出来的字段上，cpp 真机点「升级土地」即崩。防：凡是
  「回调里用到调用之后才创建的字段」的 requestClass 调用点，回调换
  包装只置待旗，真正执行移到首个数据齐备点（RedUpWindow 是首个
  setData 尾部，原版回调时点的等价物——原版此刻回调排进队列接下来
  就执行）。离场守卫同族：关窗时作废待旗，不然 miss 分支晚到的回调
  对已 removePopUp 的窗口裸写字段。甄别方法：回调体里每个 `this.X`
  字段对照创建点行号，凡创建点在 requestClass 调用行之后的都是同族
  雷（#326 全仓普查：MaterialProxy/LandInfoTip/RequestErrorWindow/
  DogRender/WelcomeView/WelcomeTaskWindow/PoolInfoWindow/CardsGameWindow/
  WildAnimal/Pasturelands/GrassCutter/Animal/MaterialLoaderProxy 全部
  「依赖先就位」或「自含无副作用」，RedUpWindow 是唯一命中）。
- **修法别照搬「推迟一帧」的直觉**：setTimeout(0)/下一帧在 eval 的
  utest 里是全套测试跑完才排进自然 drain——回调在测试季后开火，
  污染无关断言甚至崩在报告之后。绑定「首个数据齐备点」而不是「墙钟/
  帧」既还原原版时序（回调永远在 data 可用之后）又让单测可在
  setData 完成后同步断言。

## 2026-12-25 · #329 implement（时间轴滤镜两症状：白光暗晕 + 弹窗透底）

- **Haxe 模块 import 会把 enum 构造器带进短名作用域、遮蔽同名类**：
  `import shim.TimelineFilters`（为拿模块子类型 enum TimelineFilter）
  之后，裸写 `GlowFilter` 解析到 **enum 构造器**而不是
  openfl.filters.GlowFilter 类——`Std.isOfType(f, GlowFilter)` 编译成
  对 enum 构造器对象的 instanceof，**恒 false 且编译器零警告**
  （enum 构造器在 js 里是普通对象，instanceof 语义上合法）。探针实锤
  路径：手工复制同一函数体返回 true、调真身返回 false，同输入一真
  一假才定位到编译产物里的 `js_Boot.__instanceof(f, shim_TimelineFilter
  .GlowFilter)`。防：凡 import 了带 enum 的模块且 enum 构造器名与类
  撞名，该文件一切类型判断/构造/cast 用**全限定类名**
  （openfl.filters.GlowFilter），enum 构造器只在 `EnumType.Ctor` 全
  限定形态出现；类头注释登记此坑（TimelineGlowRuntime.hx import 段
  即范例）。
- **k=1 容器内不可见的顺序雷：多 shim 同挂一相位时，顺序是正确性
  契约要实锤不能靠猜**。TimelineGlowRuntime 与 CacheHiResRuntime 同
  挂 EXIT_FRAME：族签名按 census 原值（blur 3）匹配，CacheHiRes 在
  android 把 blur ×k——CacheHiRes 先跑则 TimelineGlow 永不着火，
  症状 1 修复在真机整链死掉；而 html5/容器 k=1 时 CacheHiRes 恒等
  零干预、顺序不可见，**全部本地验证（探针/单测/扫描门）全绿照藏
  此雷**。防：（1）多 shim 相位耦合时写 OrderSim 式最小模拟（构造
  滤镜 → 按两序各跑一遍 → 断言终态），把顺序差变成可证伪的实锤
  而不是推理；（2）顺序契约会进 priority 数字（-999 先于 -1000）
  与 install 序双重锚定，并在两处注释互指；（3）单测同时钉正序
  复合正确与**反序即死的反向证据**（test_reverse_order_kills_
  expansion）——反向用例是后来者改顺序时的报警器。
- **lime 软件路 gaussianBlur 丢 strength（8.3.2 ImageDataUtil.hx:644
  形参从不传给 StackBlur.blur :661）**：一切 strength>1 的时间轴
  glow 在软件路被画成强度 1。引擎缺陷不能改 haxelib 时的 shim 侧
  等效画法 = 把滤镜展开成 N=round(strength) 遍同参数副本叠进
  filters 数组（alpha 多遍累乘 ≈ Flash strength 后处理）；N 扫描
  验证取 round 不能少（strength 10：N=7 晕只到 225、N=10 才 255
  实心）。注意**不能**改 strength 字段放大——GPU 路 BlurAlphaShader
  只在最后模糊遍应用 strength，放大会把 alpha 早钳成实心色块。
- **openfl 滤镜渲染两路的合成语义不同，修一路前必须两路都量**：
  症状 2 阴影垫底在软件路（canvas）引擎本来就对（板心 237,241,243
  ≈ PC），GPU 路 CombineShader `src + glow*(1-src.a)` 才把板下阴影
  衰减到近零——最初设计「无条件插垫层」在软件路双重压暗
  （232,236,238 偏暗违验收）。防：filter/合成类 shim 的介入闸门
  按 `stage.context3D != null` 分路（openfl 只在 GL 系上下文建
  Context3D，Stage.hx:1376-1389）；探针场景必须覆盖「软件路零
  干预」 verdict（s2_swZeroIntervention）而不只是「GPU 路修了」。
- **zip 构建期 mid-write 腐蚀**：openfl build 的库 zip 是逐个重写
  的，扫 zip 内容（普查/审计）撞上构建窗口会读到半写文件
  （python zipfile 报 "File is not a zip file" 但魔数 PK 正常——
  中央目录在文件尾、尾部还没写）。防：资产普查类扫描等构建结束
  再跑，或对 BadZipFile 按「写入中」跳过重试，别当数据损坏。

## 2026-12-25 · #329 implement round 2（review-impl round 1 驳回回炉）

- **shim 私插显示件的生命周期没人替你管——插入者必须自剪**：往显示树
  里插兄弟件（弹窗垫层之类）时，原版清理链（removePopUp/removedEffectEnd/
  ToolTipLayer 收尾）只删它认识的子件，shim 插的第三个兄弟**永远留在
  层里**——每次关窗漏一块、逐次累积；而「现有测试全绿」照藏此病，因为
  套件根本没建模「载体离树」这条路径。防：插入面（ensureX）必须配对账
  剪除面（扫描里「上方邻居不再是载体/本代未见」即 removeChild），
  生命周期测试要真开真关（addPopUp/removePopUp 真路径）走一遍——
  契约测试要覆盖的不是插入的形状，是**移除的形状**。
- **「行为特征识别」的假阳性面：同值元组可能不止一处挂点**：用
  `filters == Style.getShadowFilter 同值` 当「进 PopUpLayer 的弹窗」
  识别器，前提是「同值只此一处挂」——实际 rg 出**三处**
  （PopUpLayer.hx:112 / ToolTip.hx:81 / FarmLandController.hx:324），
  值匹配器无法区分，tooltip 底下被垫出黑方块 Artifact。防：落值特征
  识别前先全 src rg 同 API 挂点核实唯一性；多处挂点时改**身份甄别**
  （父容器 Std.isOfType(parent, PopUpLayer)——import 翻译类是
  TouchInputRuntime 既有先例，别为洁癖留假阳性面）；也别用结构特征
  代替身份——「modal 兄弟在场」两头判错（ComboBox.hx:251 非 modal
  下拉仍是载体，PlaneWindow 反而带 modal 兄弟）。

## 2026-12-25 · #354 implement（serverTime 受控注入：0 纯分支是定点断言的唯一无窗锚）

- **定点哈希/定点等值断言对 serverTime 没有「宽余量」逃法——#91 的
  「唯一正解是宽余量」只救区间/布尔断言**：#91 记的漂移钟（非零分支
  `_serverTime + (floor(getTimer()/1000) - _clientTime)`，
  CommonData.hx:163-167）上，「注入后立刻读」的任何非零锚都留着
  墙钟窗——floor(getTimer()/1000) 项随真实时钟整秒走，跨秒即漂。
  #91 的宽余量（±120 秒）对 `SHA1(String(serverTime))` 类定点哈希
  （MainData.getKey2，MainData.as:343-346）救不了——期望值是单点，
  无区间可放宽（#328 run 首轮 sha1('1700000001') 红、二轮复绿的
  flaky 即此）。真正的无窗通道是 getter 的 `_serverTime == 0` 早退支
  （CommonData.hx:164-165：直接 return 0，**根本不读 getTimer**）——
  受控值锚 0 即彻底无窗。防：定点断言把 serverTime 钉 0（tools/
  ServerTimePin 直写静态位），区间/布尔断言仍按 #91 宽余量——两族
  各走各的，别用宽余量的结论反推「定点钉死不可能」。
- **公共 setter 做不了注入面：±1 同值守卫静默吞 0 邻域赋值、setter
  自带真表读**：`CommonData.serverTime = 0` 走 set_serverTime
  （CommonData.hx:142-155）——`|旧-新| <= 1` 时 no-op（残留 0.5 时
  赋值不落位、纯分支没钉上、墙钟窗**悄悄回归**不报错），落位时又写
  `_clientTime = floor(getTimer()/1000)`（真表读）。防：测试注入直写
  两个静态位（`@:access(common.CommonData)` + `CommonData._serverTime
  /_clientTime`，HealthModelTest/CardsGameControllerTest 先例）；「跨秒
  边界不再影响期望」的自证不 sleep 不读真钟——直写 `_clientTime -= n`
  把漂移项等效推进 n 秒（tools/tools/ServerTimePin.hx 即此面，选型
  登记在其类头；stub 归 tools/ 树的规矩见 #56 / test.hxml 注）。

## 2026-12-26 · #384 implement（静态图标永续缓存：IconCache 核 + ExtLoader 接线）

- **openfl 9.5.2 从不写 LoaderInfo.bytes——Flash 的「网络加载完成后
  contentLoaderInfo.bytes 给原始字节」语义在 openfl 上根本不存在**：
  Loader.hx 全文只赋 bytesLoaded/bytesTotal，BitmapDataLoader 内部的
  URLLoader.data 不外露，COMPLETE 时手上只有已解码的 Bitmap——从位图
  反推不出逐字节一致的原文（压缩格式有损往返）。要原始字节（落缓存/
  校验哈希/转发字节流）必须走 URLLoader(BINARY) 旁路自取同一 URL，
  再 loadBytes 展示——展示内容与网络取回逐字节一致由这条链钉住。
  防：凡设计里出现「bytes＝contentLoaderInfo.bytes」，先在 openfl 源码
  里 grep `bytes` 赋值点——Flash 语义默认不可得的清单上这一条级别
  最高（write-tests 阶段的类头按 Flash 语义立约，实现期才发现取不到，
  裁决改写链见 shim.IconCache 类头「implement 补记」节）。
- **`Std.isOfType(x, ByteArray)` 在 cpp typer 直接红「Cannot use abstract
  as value」**：openfl 的 ByteArray 是 `abstract ByteArray(ByteArrayData)`
  ——abstract 不能当值进类型判定。判底层类
  `Std.isOfType(x, openfl.utils.ByteArrayData)`（com/minutes/net/
  HTTPRequest.hx:108、framework/net/protocol/Protocol.hx:82 仓内先例），
  cast 目标保持 abstract 写字面（abstract 的 to-转换直通）。eval/html5
  对此宽容（abstract 擦除早），cpp 扫描才抓——又一条「eval 绿≠静态
  目标过」的实例，scan_cpp_typer 必跑。
- **翻译仓里「图标每次重新走网络」的真受益面要先核实到达链，别按
  issue 枚举面照单全收**：#384 枚举面给了种子/鱼苗/背景三族，落地
  核实发现种子/鱼苗 swf 图标在本部署根本不经 ExtLoader——消费链是
  MaterialProxy → RSLManager.requestClass → LocalSwfLoader，URL 对上
  module 库后 Assets 本地化取根时间轴，**不发网络请求**（资产已按
  legacy-assets.txt 入库）。真正每次进店 curl 的只有 vipseeds 四张
  jpg/png（secondList 原文相对路径、非 swf 不入库）。族表仍按规格
  宽登记三族（锚定匹配下永不命中的前缀只是死行），但「缓存了谁」
  的验收叙事必须按到达面讲——不然真机验收会去找永远不存在的
  CAT_NET 种子图标取图行。防：凡「某 URL 每次走网络」类 issue，
  先把 URL 的消费链追到底（谁 new 的 Loader/URLLoader、经不经过
  本地化映射），再定缓存面。
- **lime/curl 只认绝对 URL，相对 URL 的缓存族必须补基再取**：
  vipseeds 族的到达形态是相对路径（secondList 原文无 $url 前缀），
  URLLoader 直交 curl 必失败。补基语义与 CGI 的 *.php 改写同一部署
  事实（build.sh:40 source/core → www/home/qqfarm/core/——仓内第四份
  拷贝：SwfUrlBase.CORE_BASE、AndroidBackend.CORE_PATH、
  IconCacheRuntime.joinCore），但后缀门不同（图标是 .jpg/.png 不是
  .php）——判式只查「相对」（无 scheme/不以 / 开头），族命中已由
  上游闸滤过。防：仓内凡新增「URL 进 lime 网络栈」的消费点，先问
  到达形态是绝对还是相对；相对的补基走哪份拷贝要登记同形性。

## 2026-12-26 · #327 implement（设备字体度量表普查：fontName 出现 ≠ 要登记，判别三件套 hasLayout/glyph 数/useOutlines）

- **「swf 里出现的字体名」不等于「要进设备字体度量表」**：#327 普查
  全仓 57 个 swf 的 fontName，最初按「有 fontAscent 出处就该登记」的
  直觉会把 FZCuYuan-M03S/方正粗圆简体/Arial Black 等一串装饰字体也收进
  `DeviceFontMetrics.flashMetrics`——那是错的。判别一个名是否设备字体
  度量补偿的正当对象看三件套：
  1. **`fontFlagsHasLayout`**：true 的（嵌入字体通例）度量经 swf 导出器
     `DynamicTextSymbol`/`AnimateDynamicTextSymbol`（haxelib swf 3.4.0
     :92-95，`#if !flash` 下 `(font.ascent/20)/1024` 写进 `format.__ascent`）
     已直接落进文本格式——设备度量表对它们是死字母，不收。false 的
     （「黑体」fontID 20）ascent=0 → `__ascent=0`、行高算错，才是要补偿的。
  2. **glyphShapeTable 的 glyph 数**：几十~几百（embedFontA 653、FZCuYuan
     194）是真嵌入轮廓字体，字形随 swf 走、两平台同按内嵌轮廓渲染，不走
     设备字体系统；个位数（「黑体」5、SimHei 4）是占位/空格 glyph 档，
     实质是设备引用。
  3. **消费端 `useOutlines`**：true=用嵌入轮廓、false=用设备字体——cropName
     char#569 是 false 坐实「黑体」走设备渲染。
  真嵌入（glyph 多 + hasLayout true + useOutlines true）一条不占才收。
  防：往度量表加名前先做这层分流，别按「仓内找得到出处」照单全收——
  表纪律「不发明度量」的另一面是「出处对设备渲染无意义的也不收」。
- **无 fontAscent 出处的纯设备引用（Times New Roman/Tahoma/_sans/微软雅黑
  Bold/方正准圆等）保持表外是对的**：它们 `hasLayout="false"` 且字形档
  空/占位，仓内无权威度量可推，按「不发明度量」不收——运行时回落替代
  字体是原版自身的平台差异（Flash 时代这些机子上也没装对应字体），shim
  不补偿。Times New Roman 已被 DeviceFontHeiTest 锚定 null。防：「表里
  没有 X」不一定是漏登记——先问仓内有没有它的 fontAscent 出处，没有
  就是按纪律不收，不是缺陷。
- **swf 里 fontName 的尾部 `\u0000` 运行时不存在**：swf.xml 字面量是
  `"黑体\u0000"`，但 haxelib swf 3.4.0 TagDefineFont2.hx:57-66 对 fontNameRaw
  尾部 0 字节 len-- 剥离，`format.font` 端产物是无尾空字符的 `"黑体"`——
  度量表按名匹配必须用剥离后的形态，带 \u0000 的键永远匹配不上（issue
  任务书第 2 条「确认运行时字体名没有 swf 里的尾部空字符」的坐实）。

## 2026-12-26 · #403 implement（锚注释行号系统性失准：初写目测不可信，对账走 tools/fix_anchor_lines.py）

- **`// X.as:N-M` 锚的行号是初写目测、不是工具产出，review 拿它指行前先对账**：
  legacy/decompiled 只提交过一次、从未再生成，src 里锚区间从一开始就是
  手写估计，漂移是静态系统性的（#377 判定重灾区：Pasture.hx 27 处函数域
  锚 20 漂、Master2.hx 46 处 35 漂，普遍偏高且越往后差越大——findLoginFrom
  锚 :539-550 实为 :519-530；根因不是再生成漂移，是初写就没有对过）。
  全仓普查 11325 处 `.as:N` 引用：行首锚 8158，其中函数域 5114——verified-only
  重写 987（258 文件）、本就对 3800，未修 327 全带原因分类（单号形 92/
  跨类引用 14/多根区间不一致 214/无同名函数 3/同名多处 1/接口无体 3）。
  防：写完/改完锚跑 `python3 tools/fix_anchor_lines.py`（默认 dry-run 普查、
  --write 重写、--hx <file> 单文件逐锚明细；verified-only 闸门：区间形 +
  锚类=本类 + .as 逐段大小写不敏感解析 + 同名函数唯一命中才动，多根
  不一致/跨类/单号一律进差集不动，重跑幂等全「本就对」）；review 对照
  反编译原文抽查时若锚指的行不对，先怀疑锚号而不是原文。
## 2026-12-26 · #407 implement（转换 zip 写面原子化：temp+rename 不变式 + bin 预发布）

- **「写中途被杀」的正确不变式是「最终面只被 rename 触碰」，不是「写完再
  校验」**：#108 族的既有兜底（三关校验事后拦）只保证坏件被**发现**，不保证
  它没在最终面暴露过——半文件躺在 `bin/lib` 的窗口内，任何并发的消费
  （T3 消费、web-smoke、人手 bin 拷贝）都能读到它。修法是把不变式放进
  写通道本身：obj 侧 `convert_one` 早就 part+rename（#304），bin 侧的裸写
  面在 **lime 构建复制层**——`HTML5Platform.hx:468` 对每个资产
  `AssetHelper.copyAssetIfNewer` → `hxp System.isNewer` 判 mtime →
  `File.copy` 直写目标（swf 库的资产 sourcePath 是 `obj/libraries/<id>.zip`、
  targetPath 是 `lib/<id>.zip`，swf Tools.hx:1097 钉死）。lime/hxp 只读不可
  修（修复归上游），仓侧的根治形态是 **bin 预发布**：构建前把 lime 的判据
  先算一遍、凡它会裸拷的由我们 temp+rename 落位并把 bin mtime 拨到严格新于
  obj——lime 复查全跳、构建段对 zip 零写，孤儿化构建树碰不到最终面。
  验收①的 SIGKILL 实测两形态（kill neko 本体 / kill 锁主孤儿化）最终面都
  无半文件；`tools/microbuild.py --self-test` 的 bare 对照面证明夹具真能
  造出半文件形态（牙齿证明）。
- **mtime 判据的镜像必须在 neko 的截断层比**：实测 neko `FileSystem.stat`
  把 mtime **截到整秒**（毫秒位恒 .000——utime 到 `…716.317`，neko 读回
  `…716000`），而 hxp `isNewer` 的跳过条件是截断后**严格小于**（相等也拷，
  System.hx:476 原文）。两个推论：① 预发布把 bin mtime 拨到 obj+**≥1s**
  （拨 0.5s 可能同秒截断相等 → lime 照裸拷，白干）；② 镜像判据
  `_lime_would_copy` 若只比浮点，「同秒内浮点更新」的件会说跳过而 lime 实
  拷——漏一件裸写。防：所有跨 lime 的 mtime 判据按 `int(mtime)` 截断比；
  本条的实验探针值得留着（haxe -neko 一行 trace getTime()）。
- **swf 工具的输出路径必须 `.zip` 结尾，否则按**目录**处理（Tools.hx:658）**：
  part 临时件名带 pid+随机段防孤儿互踩（pid 复用撞名：死孤儿与后来者互相
  覆写），随机段必须放在 `.zip` **之前**——`<id>.part-<pid>-<rand>.zip` 合法、
  `<id>.part-<pid>-<rand>` 会被当目录名在 obj 侧开目录。bin 侧无此约束，
  反而故意**不带** `.zip` 后缀（`<id>.zip.prepub-<pid>-<rand>`）——任何
  `*.zip` glob/消费面都取不到残骸。两处残骸清场分别扫 `.part-*.zip` 与
  `_BIN_TMP_RE`（兼容 #407 前的 `.repair-<pid>` 老命名）。
- **预 unlink 是自造缺件窗口**：ZipGate `repairZip` 原来转换前先
  `unlinkSync(zipPath)`——旧件再腐蚀也是完整件，POSIX `rename(2)` 对已存在
  目标是原子覆写，预先 unlink 只把「旧件→新件」的原子换面拉长成「删件→
  缺件窗口→新件」，被杀时最终面留**缺件**。防：最终面上删文件前先问一句
  「rename 能不能直接盖」——能就别删；目录残渣例外（rename 撞
  ENOTEMPTY，先 rmSync 是必要的）。
- **microbuild→neko 转换链的孤儿死于 capture 管道 EPIPE**：锁主被 SIGKILL
  后其 neko 转换子进程孤儿化，但 `convert_one` 用 `capture_output=True`
  ——管道读端随锁主关闭，孤儿在下一次 stdout 写入即死于 EPIPE，实测连
  part 残骸都没留下（两次实验同形态）。这不是可靠机制（锁主死在两次
  stdout 写之间孤儿就活到写完 part），只是纵深：真要「续跑」的孤儿是
  **构建子进程**（main() 里 `haxelib run openfl build` 不 capture、stdout
  继承终端/日志，无管道依赖）——那正是 #322 实证 133 件截断 zip 的家族，
  也是预发布要接走 bin 写面的原因；obj 侧残余（扫描门自拉构建/CI 直接
  build/--build-only 对陈旧 obj 的内嵌转换器裸写）是登记的暴露面。
- **不拿锁的纯读形不能做写操作**：`--scan`/`--dry-run` 不入锁（#359 裁决），
  但 part 清场原来排在它们早退**之前**——并发在跑的转换（持锁方）的活
  part 会被不持锁的 --scan 当残骸删掉，白烧一轮转换。防：清场（任何写
  操作）只放 mutating 形路径上，与转换天然互斥于锁。
- **未经校验的写通道绝不能 mark_good**：预发布镜像纯 mtime 判据、不校验
  内容（#407 裁决「rename 前不过校验，校验仍归三关」），因此它**不碰**
  ValidateState——若把未校验的落位登进记忆簿，收尾三关的
  `is_known_good` 短路会变成盲区。修复通道（repair）可以 mark_good，
  因为它 rename 之后**过了** validate 才登。判据：记忆簿的每一笔都必须
  溯源到一次真实的 validate 调用。

## 2026-12-26 · #408 implement（时间轴滤镜全资产普查）

- **openfl eval 目标的 ByteArray 装载恒空**：`ByteArray.fromBytes` 在
  `--interp` 下产出的 ByteArray 读回全空（源 Bytes 首字节是 'C'，
  ByteArray 首字节是无关数）——openfl 9.5.2 `ByteArray.__setData` 的
  `#if eval` 分支在 `__length` 尚为 0 时 copy `min(bytes.length,
  __length)`，上游自留 TODO 承认不对。防：字节级探针（swf/zip 原文
  直读）一律 js 目标 + `node tools/run-openfl-node.js` 垫片（仓库既有
  惯例，FontLinkTitleProbe/Issue329Probe 同款），别图 eval 快；eval
  只留给不碰 ByteArray 的纯逻辑测试。
- **microbuild 单件 300s 超时可被并发争用顶穿**：`-j 16` 下库 `1` 的
  转换连续 4 轮 >300s 超时红，同一件 `-j 4 --timeout 1500` 下 22.6s
  转完——超时红≠件坏，先降并发/加大 timeout 重试再怀疑 zip 本身。
  lessons 早有「漂移随并发涨」的记录，这里给出的是顶穿实例；默认值
  与 -j 的交互归所有者调（followup 已登记）。
- **同数据集两轮手扫两个数，谜底是口径没写清**：196 库 11441 行 vs
  194 库 11422 行都「对」——差集是导出器把 GradientGlow/Bevel 丢型成
  `"filters": []`，宽口径（键在场）照数、严口径（有产出）不数。防：
  普查数字必须连口径一起交付，且工具化固化（
  `tools/scan_timeline_filters.py`，口径写在模块头注）；手写脚本各扫
  各的正是两数对不上号的根因。

## 2026-12-26 · #409 implement（非零定点锚的确定性：给「读真实钟」的读取开注入面——0 纯分支救不了非零定点数）

- **#354 的 0 纯分支锚与「断具体非零数」互斥，别把两族混用**：0 锚无窗
  是因为 get_serverTime 的 `_serverTime == 0` 早退支根本不读计时器；
  断言一旦钉具体非零数（farmTime=="1700000000"、pastureKey=SHA1(同)，
  FRequest.as:145-147），锚就得非零、漂移项 floor(getTimer()/1000)
  必然参与读数——锚定（公共 setter）与读数（装饰段 getter）之间的墙钟窗
  是结构性的，重跑/缩窗都救不了；#91 的宽余量救区间/布尔断言、救不了
  定点哈希（#328 首轮 sha1('1700000001') 红二轮绿即此）。正解是把
  「读真实钟」的读取本身注入化（shim.ServerTimeClock）：未 pin 逐值直通
  openfl.Lib.getTimer（生产行为零差、唯一可观察差异只在测试 pin 之后）、
  pin 后 setter 落位 _clientTime 与 getter 漂移项同钟源、窗恒为零——
  断言值照钉具体数，跨秒边界与断言无关，「单测不读真实时间」纪律由此
  恢复（0 锚族走 tools.ServerTimePin #354、非零锚族走受控钟，两族各走
  各的注入面）。
- **「读数随受控钟推进」才是注入面真接线的守卫，「读数等于锚」不是**：
  只填 ServerTimeClock 而不接 CommonData（空壳转发）时，边沿三相用例
  （999/1000/1001）照旧概率绿——真实钟在用例执行内不跨秒；推进用例
  （pin 改钉到锚+n 整秒，n∈{1,3,3600}）确定性红——真实钟在用例执行内
  推进不了 n≥2 秒（实测 9 断言全红：读数停在锚，farmTime/pastureKey
  跟着错）。凡「读真实钟的读取注入化」类改造，守卫面钉「读数随受控钟
  精确推进」，别只钉等值——等值用例对空壳转发不设防。
- **注入面归 src/shim 不是 tools/：生产读点的改造必须进生产构建**：
  CommonData（翻译类）的计时器读取改经 ServerTimeClock，受控值状态只能
  挂产品可见代码——Project.xml 只 -cp src，tools/ 类不进生产构建，受控态
  挂 tools/ 会让生产读点直通、测试 pin 无效（#56 归树规矩的产品面变体）。
  调用位保持原调用形态：`import shim.ServerTimeClock.getTimer` 顶替
  `import openfl.Lib.getTimer`、调用行零改动——Loader→Assets「包一层
  同名方法」先例同款；#245 在同两行上改计时器量化也是只配 PORT-NOTE，
  本条的 deviations.json 登记型候选（头注点名）走人维护路径代登。

## 2026-12-26 · #410 implement（LandPickIcon 懒建失败 null 崩：原版「资产恒在」前提只在 Flash Player 成立）

- **懒建链裸用的判据是 getMaterial null 分支可达性，不是调用点形态**：
  `getMaterial(...) as MovieClip` 后不判空即写 mouseChildren
  （LandPickIcon.as:50-51）、play() 首段 if 外裸用末两行（:40-41）——
  Flash Player 里符号编译进主 swf 恒解析、null 分支不可达，原版自然无
  防护；android 上资产库加载可失败（#274 升级窗同族 getMaterial-null
  崩的真机先例），hxcpp null 字段访问进程闪退，eval/html5 只是可捕获
  异常、单测拦不住静态目标。防：新模块/新活动翻译懒建链时核对结果 null
  分支——要防护即登记型偏差候选（PR 正文备全文、合并后代登
  spec/deviations.json），防护形状钉「只在原本会崩的路径生效、功能路径
  语句序零变化」：判空早退或并入既有 if 合并扩面。
- **「判空早退」要早到赋值之前，重试门语义才不被污染**：先
  `this._canPickIcon = <null>` 再 return 与「从未懒建」在构造态起点等价，
  但字段被写就是半态——moveTo 的 `if (_canPickIcon == null)` 重试门
  （LandPickIcon.as:66-69）靠字段保持原值（null 或既有成功件）才能在
  资产迟到后的下一次 showPickIcon 重试懒建。引入局部变量判空、过门再
  赋值，失败路径一字段不写。
- **eval 无库态是 getMaterial-null 的天然 stub，但锚定互斥要把成功
  路径让给 CI**：@:native 回键的小写符号类（CanPickIcon.hx 形）eval 按
  引用收模块——测试代码不引用时 resolveClass 回 null、getMaterial 回
  null，失败路径零 stub 可测；任何测试一引用/锚定该类，整个编译单元
  收进它、getMaterial 恒回真实例，失败断言全体空转。防：失败路径测试配
  夹具前提 canary（断言 getMaterial 回 null，前提破了先红并指认拆锚，
  LandPickIconTest 先例）；成功懒建+play 的功能路径归 CI
  web-build/web-smoke 与画面门，别在 eval 硬锚。
- **issue 点名几处就修几处，同链残余崩点登记 followup 不顺手修**：
  moveTo 的 `alpha = 1`（LandPickIcon.as:70）是同链第三处裸用，两处
  修复后仍可达（moveTo→play 入场链 FarmLandsView.hx 上 moveTo 先行）；
  越点名范围修会夹带未验收的行为面，单独开 followup。

## 2026-12-27 · #427 implement（LandPickIcon 懒建失败链第三处 moveTo：#410 后崩溃只移位不消失）

- **同链残余崩点的可达序按真实调用链判，不按类定义序**：#410 修了
  play() 判空，但入场链 moveTo 先于 play（FarmLandsView.hx:464-465、
  count=1 放置行 :473 之前），真机资产加载失败时先崩在 moveTo 的
  `alpha=1`（LandPickIcon.as:70）、#410 两处防护根本轮不到——「修了
  两处还崩」不是防护无效，是崩点在运行链上更靠前。收口多崩点链先画
  真实调用序再定修哪处；立项前用 sim-fix 探针（模拟修复后重跑）先
  坐实移位崩点（#424 判定即此形），别靠静态读码推断「修完就不崩」。
- **判读面的措辞是「当下构建」的合同，修复落地时同步翻转**：diag-log
  「放置失败」态曾写「仍伴 crash 行＋归因到 moveTo followup 落地后
  世界」——#427 落地时该句收掉、期望翻成「count=0 且无网络行且无
  crash 行」（旧包仍按旧形态对读，判读页留了一句锚）。判读页停在
  落地前的世界，新包的正常静默会被误读成异常、或反把旧包已知形态
  当新缺陷排查。
- **链中防护落地时核对防护点下游的审计行——de-crash 让下游行进入
  从未可达的状态**：FarmLandsView 扫描分支 :473 的 wirePickIconPlaced
  无条件传 count=1，语义是「moveTo+play 已调」而非「星标可见」；#427
  前懒建失败崩在 moveTo 内、这行写不到，防护后同路径走完——count=1
  从此覆盖空转调用，资产失败面在放置行上与成功面同形。防：给会崩
  路径加防护时顺藤摸它下游的打点/审计行，新增可达形态要么补判读
  口径（本单在 diag-log 落「盲区披露」句），要么单独立项加强打点。

## 2026-12-27 · #428 implement（microbuild 临时件卫生两处对齐 #407 约定：state save 唯一名 + convtmp 目录形态）

- **「去 .zip 后缀」对转换器直写的临时件不是纯改名——swf 工具的硬约束
  （Tools.hx:658 非 .zip 输出按**目录**处理）决定了对齐只能是目录形态**：
  convtmp 是 neko run.n 的输出路径，去掉 .zip 后缀后工具会在该路径开目录、
  把 zip 落成 `<dir>/<swfStem>.zip`——「单文件改名」根本做不到。正解是把
  这条要绕开的约束反过来当机制：convtmp 就是目录（不带 .zip 名，bin 面
  扁平 `*.zip` glob 取不到残骸，#407 约定达成），rename 的源必须是**内件**
  不能是目录（rename(dir→file) 撞 ENOTEMPTY，2026-12-19 亲踩），落位后
  删空目录。判据：对齐命名约定的工单先看临时件**由谁写**——工具直写的面
  受其硬约束（obj/libraries 的 part 恒保 .zip 结尾、convtmp 只能目录），
  自写的面（microbuild prepub/repair、state save）才自由选形。内件名
  `path.basename(asset, extname)` 与 Tools.hx 的
  `Path.withoutExtension(Path.withoutDirectory(inputPath))` 逐一等值
  （含 stem 带点情形），真转换夹具（最小 734B swf，~1s）钉机制。
- **并发互踩的守卫钉「共享名不被消费」，不赌竞态窗口**：--scan（不入锁）
  × mutating 的 save 互踩是概率窗口，实测并发跑绿证明不了修复（窗口没
  撞上而已）。守卫改成哨兵不变式：预置「并发方写一半的固定名 .tmp」，
  save 后哨兵原样还在 = 写通道不经过共享名（pre-fix 必红：open(tmp,"w")
  截断哨兵再把它 replace 进最终路径）；目录形状断言（状态件+哨兵+zip 恰
  三件）顺带钉「成功路径零残骸」。真并发跑（6 个 --scan 分三对 × mutating
  microbuild 同时转换落盘）只作实证补面：状态件完整 JSON、无 .tmp-* 残骸。
- **旧残骸兼容 = 清残扫按 stem 前缀 + rmSync 目录/文件通吃**：#428 前的
  convtmp 残骸是 `<id>.convtmp-<pid>-<rand>.zip` 文件、新形态是同名目录，
  两者共享 stem 前缀——清残（repairZip 响亮红路径顺带清，固化为
  sweepConvTmpResidue）用 `startsWith(stem)` 匹配 + `rmSync(recursive)`
  删除，一次兼容两形态（文件形态 unlink 也能删，但目录形态只有 recursive
  删得掉）；pre-fix unlink 版对目录残骸静默跳过（EISDIR 被吞），守卫钉
  「目录残骸没扫掉」。

## 2026-12-28 · #437 implement（背包选中辉光与 CacheHiRes 互咬：识别参数被缩放 + 读改写把缩放值当新基值）

- **新增会改写显示对象属性的 shim 时，消费面普查范围必须包含 src/shim/
  本目录**：#328 的「滤镜读回消费点普查」只看了翻译代码（qui 族只写
  不读），登记「无人消费」还写进了手册——漏了 src/shim/ 里 TouchInput
  辉光三写点的「读 filters → 增删一枚 → 整组写回」。#437 真机爆掉
  （辉光每 10 帧叠一枚、blur 指数叠乘到 1952、缓存 ≈3.4GB 闪退）才
  发现普查面本身就错。改显示对象属性（filters/transform/尺寸……）的
  shim 落地时，读回消费普查 = 翻译代码 **+ src/shim/ 全部**，缺半边
  的普查结论写进文档就是误导。
- **识别/匹配不得依赖会被别的 shim 改写的参数**：indexOfGlow 比
  blur==6 识别自己加的辉光，CacheHiRes 把 blur ×k 后它认不出自己——
  「识别失配 + 读改写」两件叠起来才是完整缺陷链（失配只叠件数，
  写回缩放值才叠 k）。识别参数要选介入面不动的那组（color/alpha/
  strength/quality/inner/knockout）；介入表里没有「稳定参数」可挑时，
  匹配就得按双值域（PopUpShadowPadRuntime matchScaled 先例）或改读
  未缩放基值。
- **各测各的绿不等于合起来绿——k=1 会把 shim 交互整个藏掉**：
  CacheHiRes 的密度门在 k=1 恒等零介入（html5/桌面/现有单测全是
  k=1），两 shim 各自单测全绿、真机 k≈2.285 才爆。新增 shim 与既有
  shim 的作用面有交集时，组合测试必须**显式传真机密度 k=2.28515625**
  按真机帧序（ENTER_FRAME 心跳 + EXIT_FRAME 扫描）交替驱动——
  不组合，交互面一个测试都测不到（本单 write-tests 的六用例照此，
  修复前五面红）。

## 2026-12-28 · #438 implement（#436 GL 缓存开关的配套：探针看不见的 Cairo 路差异 + 补偿 shim 的时效性 + #if 极性 + 普查半边自封全量）

- **「逻辑共享」不等于「行为相同」——探针通道外的子渲染器差异容器内
  探不到**：CacheHiResProbe 曾断言「缓存密度逻辑在 Canvas/GL 两族
  渲染器间共享同一份 __updateCacheBitmap 代码，canvas 通道上确认的
  机制对 GL 同样成立」——共享的只是密度/摆放代数；GL 渲染器给缓存
  位图的软件回退是 Cairo 子渲染器（DisplayObjectRenderer.hx:275 的
  降支），自身挂滤镜的 TextField 在那条路上放大 k 倍
  （CairoTextField.hx:179 的 __bitmapScaleX 被 CairoGraphics.hx:1859
  重置后整面贴图），而 canvas 路的 drawImage(canvas, 0, 0, width,
  height) 按目标尺寸贴、缩放自动抵消——**同一缺陷在探针上永远绿**
  （#436 真机才现形）。防：跨渲染器的机制断言必须标明探针通道的
  覆盖面；覆盖不到的面机器面退化为工程文件守卫
  （test/shim/ProjectXmlGlCacheGuardTest 读 Project.xml 冻结
  haxedef——渲染结果探不了，就守住开关本身）。
- **按引擎缺陷设计的补偿 shim，要防「上游把缺陷修掉的那天」**：
  #329 的白光展开 N=round(strength) 遍按「lime 软件路丢 strength」
  设计，是等效画法不是补强；#436 打开 openfl_force_gl_cacheasbitmap
  后 android 走 GPU 着色器路、strength 真生效，同一展开从修复变
  叠乘过粗（土地详情三行字白边）。防：给引擎缺陷写补偿时在类头写清
  「按哪条缺陷行为设计」；上游开关/haxedef/升级改变引擎行为时，复查
  该缺陷锚点上的一切 shim 是否需要编译期闸停用（本单：
  TimelineGlowRuntime.install → installGated，闸开构建零接线）。
- **编译期 #if 的极性在 eval/html5 全绿下可以写反**（#321 教训第三次
  现形）：install 里 `#if openfl_force_gl_cacheasbitmap` 分支在 eval
  编译期不存在，`installGated(stage, true)` / `(stage, false)` 极性
  写反时全套测试照绿（html5 整链回归）。防：闸值提成显式参数 +
  直调 install 的接线用例钉住默认构建落点 + 函数体源文本契约
  （剥注释/字符串后花括号配平提取 install 体，断言 define 名在
  代码区内——转调式/early-return 式都满足，注释里提及不算）。
- **issue 要求普查 A+B 两面时，交付清单必须两面都在、不得把任一面
  自封为全量**（#438 attempt 1 被驳回的直接原因）：issue 写「src/ 的
  代码写入，加 TimelineFilters.census() 的时间轴滤镜」，交付只有
  时间轴 27 行、还标注成「= 真机核对清单」——而 issue 自己点名的
  五个已确认放大项（NameText/PropertyText/商店 CropItem/
  PlantRenderItem/UIController「0/6」）全是代码写入，照那张清单真机
  一个已确认缺陷都核不到。防：普查类交付先逐条对回 issue 原文的
  每个要求面；「核对清单」的覆盖面声明要与清单实际来源对账。另：
  逐处判定时值经参数传入的写点要看穿到值——LipiButton 的
  `labelText.filters = cast this._filters` 在 rg 命中里，但值与实例数
  在调用链上（labelFilters ← JerryTabNavigation/JerryNavigation.
  addItem ← 4 窗 12 页签），不追就是漏；rg 字面外的反射通道
  （DisplayUtil.setEnabled 的 Reflect.setProperty "filters"）要单独
  排查有没有活调用方（本例：无，死代码）。

## 2026-12-29 · #442 implement（弹窗动画真窗化）

- **Haxe 的 `private` 是类私有，不是 AS3 的 internal/模块私有**：同文件
  的伴随类（`PopUpRealMove.hx` 文件级 private class `PopUpRealMoveHandle`）
  访问主类的 private 静态（PENDING_ALPHA/emitLine/forget）直接编译红
  `Cannot access private field`——AS3 背景会默认同文件互通（internal 语义）
  ，Haxe 的 private 只到本类+子类。怎么发现：implement 首轮
  `haxe test.hxml` 编译红三处。防：跨类私有访问两条路——翻译类（不能
  增公共 API）配 `@:allow(包.类)`（#7 lesson 先例）；shim 新代码可走
  「协作面 public + 行注释登记为什么」（本单走这条，三个成员各带
  「public 是句柄协作面」注）。判定核+句柄分两类写文件时，先把跨类要
  碰的成员列出来再定可见性，别写完才被编译器点名。
- **判定核/wiring 分层时，wire 侧收窄类型再收发**（scan_dyn_writes 的
  规矩在 shim 里同样成立）：ADDED 捕获监听里 `e.target` 是 openfl
  `Event.hx:742` 声明的 `Object`（= Dynamic）——不要顺手
  `e.target.effect = …`（Dynamic 裸写，cpp 真闪退），先
  `maybeSwapEffect(cast e.target, …)` 过类型闸、函数内
  `Std.isOfType + cast` 收窄成 BaseWindow 再碰字段。本单的
  scan_dyn_writes/scan_dyn_access 双扫零新增命中就是这条的验收面。

## 2026-12-29 · #442 implement round 2（prime 拍时序更正）

- **openfl 的帧循环是「ENTER_FRAME 广播 → 本帧渲染」**：挂在 ENTER_FRAME
  上的推进函数，任何一拍都落在**当帧渲染之前**——「prime 一帧再开始
  计时」的第一帧协议里，prime 拍起表是错的：起表时刻先于首帧渲染，
  首建 GPU 缓存的开销（它在 prime 拍之后的渲染里发生）会落进起表后的
  第一个帧间隔、从动画计时里扣掉，「起步吞帧」换个相位原样回来。怎么
  发现：review-impl round 2 驳回 round 1 契约（首拍即 t0），write-tests
  visit 2 按更正后的时序重写契约（开窗两拍制：prime 拍不消费时间、
  不起表、不动 alpha/y，第二拍才起表；关窗无 prime——起步态早已在屏
  已缓存，prime 只会插一整帧可见死时间）。防：凡「先做 X 一帧再开始
  计时」的协议，先把 openfl 帧循环里 X 实际发生在哪一拍搞清楚——
  ENTER_FRAME 拍与渲染的先后位是语义，不是实现细节；eval 单测没有渲染，
  这类时序契约只能靠状态机形状（几拍制）承载，推理时挂点相位要画全。
- **测量口径随状态机形状走**：firstShow/maxFrame 分工（构建耗时归
  firstShow、动画推进期掉帧归 maxFrame）要求 maxFrame 只数起表拍之后
  的样本——prime 区间混进来会把「构建慢」误读成「动画掉帧」，两个数字
  要分开正是 issue 立测量的目的。改时序契约时诊断行口径同步重推一遍，
  别只改动画不改测量。

## 2026-12-29 · #442 implement round 3（判读帧率口径更正）

- **诊断行的期望帧数/帧预算要按「该日志出现的目标」的真实帧率推**：
  popupmove 行只在 native GPU 路出现（html5 install 即返、软件路照走
  原版 Move），而两个目标的帧率链不同——native 消费 Project.xml 的
  fps="24"（lime 生成入口模板 ApplicationMain 的 `frameRate: ::fps::`
  → NativeWindow.hx:176 构造即 setFrameRate → CFFI
  lime_application_set_frame_rate 底层节流），html5 不消费该属性正是
  #111 的坑（HTML5Window 构造不落 framePeriod、恒 -1，rAF 60Hz）；
  FrameRateGlue.applyAtFirstFrame 又无目标条件把 stage.frameRate 钉
  24。真机开关窗动画跑的就是 24fps：一拍 41.67ms，300ms 补间按离散
  计数（frames 连起表拍、完成拍都计）＝ceil(300/41.7)＝8 个推进拍，
  关窗 frames＝9、开窗＝10（再含 prime 拍）。怎么发现：round 1/2 的
  判读行误写「@60fps 约 18±1 帧、16.7ms 预算」——拿浏览器 rAF 心智
  推了 native-only 类别的期望值，review round 3 驳回。防：往判读行
  落「期望 N 帧、M ms 预算」前先对齐三件事——这行日志只在哪个目标
  出现、那个目标的帧率由哪条链决定（fps 属性谁消费谁不消费）、帧数
  怎么计（起表拍/完成拍/prime 拍计不计）——基准错了整行白写，人按
  数字读出来的结论全是歪的。

## 2026-12-29 · #473 implement（openfl parseCSS 空规则：一条不带样式的规则炸掉整个窗）

- **`StyleSheet.parseCSS` 的样式文字不能含空规则 `x{}`**：openfl 9.5.2 的
  CSSParser 对空规则走 `getMatches` 零匹配返 null（openfl/text/_internal/
  CSSParser.hx:616），`parseRules` 不判空直接读 `arr.length`（:54）空引用
  ——没人接，android 整进程退出；eval 同抛（"Null Access"）。Flash 的
  parseCSS 接受空规则，所以原版带空规则的样式文字没事：ProfileCost.as:141
  的 "a:link{} a:hover{text-decoration:underline;}" 让点头像/左侧消息图标
  开「个人信息」窗必闪退（真机 2026-12-29 报障，模拟器 run 52516653706
  两次点击同栈）。防：翻译传给 parseCSS 的样式文字时去掉空规则（空规则
  不带任何样式、外观不变），`// PORT-NOTE:` 写明原文与 :54/:616 出处、
  样式文字提成类常量供测试引用；openfl 将来修好时引擎钉板用例
  （test/module/messages/widgets/ProfileCostTest）转红提醒恢复原文。
  `src/` 里另两处 parseCSS（RedUpWindow.hx:648、ShopView.hx:398）规则都
  有内容、不受影响——再遇到新的 parseCSS 调用先查每条规则体非空。

## 2026-12-29 · #478 implement（九宫格补偿登记生命周期：全局表只留舞台上的实例）

- **以显示对象为键的全局表、ENTER_FRAME 监听都是强引用，列表格子会
  不断重建——登记必须在 REMOVED_FROM_STAGE 时撤销**：Scale9Skin 的
  states/compensated 静态表和实例级 ENTER_FRAME（openfl 把带帧监听
  的对象推进静态 DisplayObject.__broadcastEvents，DisplayObject.hx
  :1171-1186）#107 以来永不清理，前提是「皮肤/窗口实例长寿命，数量
  有界」——这个前提对**会重建的列表**根本不成立：仓库每次打开
  cropDirty 置真重新取数、TileList.rebuild 丢掉全部旧格子重 new 一批，
  每格 createBackground("ItemBg") 各登记一次；旧格子从列表移除后，
  ItemBg 仍是它的子件，**子件的 parent 指针把整个格子（文字、图标、
  滤镜缓存位图）一起留住**——开关仓库一次约多占 10 MB（真机实测，
  商店格子复用不重建所以不涨）。怎么发现：自动测试反复开关仓库内存
  单调上涨、商店对照稳定；临时分支把登记改成舞台期间存活后 60 次开关
  内存平稳。防：① 凡「以显示对象为键的静态表/数组 + 帧事件监听」
  三件套，默认就是泄漏结构——只有「实例全集封闭有界」（皮肤符号
  sliceCache 这类按符号名存的缓存）才配常驻；② 实例级状态长在实例
  自己的子件树上（Scale9Host 宿主子类），不经过任何全局表，回收链
  唯一通道是实例自身；③ 上下舞台用 ADDED_TO_STAGE/REMOVED_FROM_STAGE
  静态监听驱动登记/清账（openfl 递归派发：祖先进出舞台时整个后代链
  都收到，DisplayObjectContainer.__dispatchChildren），登记幂等、
  监听 openfl 自身按 (listener,useCapture) 去重，20 次上下叠不出双份。
- **「防重复补偿」的判据不能依赖登记簿**——离屏实例不在簿里，而
  补偿改造是永久的（scale9Grid 已置 null、内容已换切片）。用形态
  判据（scale9Grid==null + 唯一子件是宿主子类）而不是存在性判据；
  判据要比「单子件 Sprite」严一格（宿主是模块私有子类），普通单子件
  结构不误判。
- **离屏改宽高的收敛链换轨后，直绘消费者全部要改用显式入口**：帧
  广播对不在舞台上的对象也派发（Stage.hx:1344）这条曾是离屏实例的
  兜底通道，登记收到舞台期间后兜底消失——ADDED_TO_STAGE 里的立即
  relayout 兜住「离屏改宽高、回舞台首帧即新铺装」（比修复前还早半
  帧收敛，原先进舞台后还要等一拍 ENTER_FRAME）；永远不上舞台的
  BitmapData.draw 消费者（TweenEffect.getSnap 快照、探针）走
  relayoutNow。排查顺序：先枚举「谁会在对象离屏时 draw 它」，再动
  登记生命周期——Move.In/Out 快照的目标恒在屏（快照前刚 addChild），
  不动；probe 类工具手动 dispatchEvent(ENTER_FRAME) 的全部换轨。
- **ClipProps 侧表同款结构、同款修法（按目标分流）**：对象键侧表
  换弱键——cpp 用 haxe.ds.WeakMap（hxcpp 对象哈希原生弱键）、js 用
  js.lib.WeakMap（注意 haxe 4.3.6 的 extern 只有值类型一个参数，写
  两个类型参数编译报 Too many type parameters）、eval 的 haxe 标准库
  WeakMap 基体抛 NotImplementedException 未实现——做不到的目标按
  issue 裁决保持 Map 存法（eval 只在短命单测进程里跑）。迁移时逐条
  钉死读写/覆盖/删除/存在性/对象隔离的语义不变门再动手。
- **eval 单测里垫舞台的手法**：Type.createEmptyInstance(Stage) 跳
  ctor + Reflect 补钉 stage/__children/__uncaughtErrorEvents/window
  四字段（window 恒 null → PlayerBox.rasterScale() 早退恒 k=1，切片
  几何与 k=1 底表逐值一致），真 Sprite 当根容器挂上去（真 ctor 才带
  全 __children/__removedChildren——removeChild 落 __removedChildren）。
  ADDED_TO_STAGE/REMOVED_FROM_STAGE 的触发条件是**父容器的 stage 非
  null**（DisplayObjectContainer.hx:250/:471——child.stage 为 null 且
  容器 stage 非 null 才派），挂在假舞台上的子树进出都会收到。

## 2026-12-30 · #482 implement（鱼塘不出现：原版「网络必慢于主循环」的先后顺序，素材本地化后反过来）

- **靠「加载走网络必慢于主循环」才成立的先后顺序，本地化后会反过来
  ——加载成功回调里要用的状态，不能指望主循环/定时器已经补好**：
  ModuleWater 注册时容器传 null（`loadLater([MSG_LOAD_WATER], null)`，
  FarmApplication.as:1055），`m_container` 平时只由 `onGameLoop` 补
  （ModuleWater.as:38-40；主循环首 tick 还被 `m_idleRun` 跳过，
  FarmApplication.as:140-144），而 `WaterController.initialze` 的
  `m_module.container != null` 守卫（WaterController.as:390）在容器空时
  **静默跳过 addChild、无任何提示**。原版从网络下载 pool_v_13 必晚于
  主循环，这条「主循环先到」恒成立；移植后素材本地化，启动 500ms 派
  的 MSG_LOAD_WATER 加载抢在主循环下一次 tick 之前完成（启动头几帧
  一帧可达几百毫秒，首 tick 与 500ms 触发同帧），容器还是 null →
  鱼塘整个不出现、本次会话不恢复（模拟器连续重开 20 次中 14 次，
  日志逐行相同且无错误——加载全成功，错的是挂层）。防：①「容器或状态
  由主循环/定时器补、加载成功回调里直接用」的模块逐个过——农场侧
  只有 ModuleWater 这一处（shop/decorate/quickshoot/freegift/
  cardsgame 的控制器不碰 `m_module.container`，warehouse 的 loadLater
  传的是实层，mainScene/uitools/friends/task 全是注册时同步
  `load(container)`，都无竞态）；②牧场（`src/mc/` + Master2/Pasture）
  是另一套组装架构——场景在 init 里同步建、MoudeLoader 加载只推
  ApplicationDomain，无此模式。修法在 `onModuleLoadSuccess` 创建控制器
  之前补取场景层（与 `onGameLoop` 同一句），标 PORT-NOTE、偏差候选
  「鱼塘模块加载完成时补取场景层」由人登记 spec/deviations.json。

## 2026-12-30 · #470 implement（点击丢失：本地素材会立即完成，原版按异步写的代码把回调之后才保存的状态丢了）

- **本地素材会立即完成，原版代码按异步写，回调之后才保存的状态会丢**：
  重开游戏后第一次点商店没反应、要点第二次（自动测试 5 次重开全中）。
  机制：原版 `Loader.load()` 跨网络，COMPLETE/IO_ERROR **绝不早于 load() 返回**
  是 Flash 契约，`Module.onLoadModuleFile` 按这个契约把 `_loadEvent/_loading`
  记在 `requestFile` 返回**之后**（Module.as:137-142）；移植后 LocalSwfLoader 走
  `Assets.loadLibrary`，shop_v_7 是 libraries.xml 预载库——Future 已完成，lime
  `Future.onComplete` 对已完成结果**注册即同步回调**（lime 8.3.2 Future.hx:124-132），
  完成处理抢在 load() 返回之前跑完：`_loadEvent` 还是 null 不重派（点击丢失），
  `_loading` 又置 true 永不清（之后更没救）。同族三件套：#482 是「网络必慢于
  主循环」反过来、#326 是 requestClass 命中分支同步回调（原版 miss）、
  LoadManager 的 open-sync PORT-NOTE 是 openfl 连 Event.OPEN 都同步派发——
  **「原版异步、移植同步」是本地化的一类系统性时序翻转，见加载回调先想一遍
  「这条回调同步跑会读到什么」**。防：①状态在加载回调里用到的，必须在
  `requestFile/load()` 返回前全部落位（照 Flash 契约写就对了）；
  ②LocalSwfLoader 已把该契约在 shim 层复原（#470）：同步到达的完成/失败
  通知推迟到下一帧（stage 一次性 ENTER_FRAME 泵，eval 单测走
  `LocalSwfLoader.pumpDeferred()` 显式泵；异步到达的就地执行不推迟），
  `LocalSwfLoaderTest`/`ModuleTriggerRedispatchTest` 钉契约——调用方不必
  自设防线；③其余通道没人复原：`RSLManager.requestClass` 命中分支仍当场
  回调（素材类编译期注册），「回调之后才保存状态」这个形状照样会坏——
  审计见 #470 PR 说明；挂账的只有 WelcomeTaskWindow（`requestClass`
  之后才落 `this._id`，回调开头 `this._id <= 0` 早退），经核**非现行
  bug、只是形状隐患**：走到该处必因 getMaterial 刚才为 null，而两者
  解析同走 `ApplicationDomain.currentDomain.hasDefinition`（Main.hx:242
  赋值链），命中分支随之必然 miss、回调只能异步到达（届时 `_id` 已落
  位）。已列范围外事项跟踪形状。

## 2026-12-30 · #497 implement（收获提醒迟到：原版有「数据回包后 UI 由鼠标移动顺带刷新」的隐通道，触屏没有鼠标移动）

- **原版这类「数据到达后 UI 才更新」的刷新口，常常根本不是数据到达本身，
  而是「鼠标移动顺带重扫」——PC 上用户手不离鼠标、刷得比任何定时器都勤；
  触屏没有鼠标移动，数据到达处就是唯一且最早的正确刷新时刻，要主动补**：
  成熟地块的可摘星标在产量回包后长时间不出现（真机现象），原版
  `onReGetOutput`/`onGetOutput` copyFrom 后只派 `EVENT_LAND_CHANGED`、
  无任何扫描触发——PC 上没人发现，是因为鼠标划过农田的 ROLL_OVER 补偿链
  （`FarmLayer` → `MSG_SET_LAND_CURSOR` → `onSetLandCursor` → `showPickIcon`）
  几乎每次移动都重扫一遍，星标「顺便」出现。这就是一类跨平台翻转（与
  #470「本地素材立即完成」、#482「主循环先于加载完成」同族，但翻的是
  **输入源**不是时序源）：原版行为在 PC 语境下被高频事件掩盖，换平台后
  该事件消失、同一份代码从「碰巧对」变「确定性错」。排查「数据变了 UI
  没跟上」形的问题先找原版的真实刷新源——找到「顺带通道」（鼠标移动/
  悬停/窗口聚焦这类 PC 专属输入）就照它的效果在数据到达处补发同语义触发，
  而不是把触发逻辑另起炉灶搬进翻译类。**补发前的两件事别省**：①触发后
  会不会重复执行已有效果——#497 去重靠「已放置」记号整段跳过重扫（多块
  地回包先后到达，星标不该来回滑）；②旧语境的身份会不会跟着回包过期——
  重扫一旦加上，「切农场/重载前的在途回包迟到」就成了新可见面，身份要
  随请求体带（响应本体不带身份时，比对只能拿请求体做载体；切农场用
  ownerId、同农场重载用代际戳，机制见 farmscene.md 收获提醒节）。顺带通道
  的候选清单也别漏：滚轮/右键在 interaction-map 里另有映射，但 ROLL_OVER
  是最隐蔽的——它不在任何显式交互表上，却常是 PC 的事实刷新节拍。

## 2026-12-30 · #451 write-tests（测试直接 new 一个「反射专用」类，会把别的测试的「反射找不到」前提打破）

- **eval 的 `ApplicationDomain.hasDefinition` 只看得见已编译进程序的模块，而
  Haxe 只编译从入口可达的模块——测试代码一写 `new 某类()`，这个类就进了程序、
  `Type.resolveClass`/`hasDefinition` 从此非空；原版靠「字符串反射 + 定义不在
  就走缺省」写的类，测试里永远不能直接 new**：PostWindowBG 只被字符串反射取用
  （PostWindow.hx:65 `Utils.getClass("PostWindowBG")` → ResourceManager.hx:120
  `ApplicationDomain.currentDomain.hasDefinition`），base 程序里无直接引用 →
  模块不被编译 → hasDefinition 为 null → PostWindow 构造器的皮肤守卫走缺省
  分支，PostWindowTest 正是拿这个当前提（其类头「测试环境无库加载」注）。
  #451 给垫层写「非 WindowBg 皮肤不垫」负例时直接 `new PostWindowBG()`，
  模块被编进程序、hasDefinition 非空、守卫落地——PostWindowTest 五断言齐红
  （margins 10/10/35/10 + `_defaultSkin=false`，即 PostWindow.hx:66-71 的
  落地分支值）。**注册顺序救不了**：PostWindowTest 在 TestMain:274、新套件
  在 1423，红照样发生——可达性是编译期属性，程序一起动 resolveClass 就找得
  到，与运行先后无关。防：负例选**已被翻译代码直接引用、本来就可达**的真类
  （本例换 PanelSkin——Panel.hx:64 经 PanelDefaultSkin 静态表直接引用），或
  裸 Sprite 替身；动不了的语义用注释钉住去向（公告 PostWindowBG 的甄别结论
  归 implement 按 issue 裁决写明，不由负例替它表态）。反向也成立：看到没改
  过的既有套件莫名红，先查自己这轮有没有新引用「只被字符串反射取用」的类。

## 2026-12-30 · #451 implement（控制点在角心的二次贝塞尔圆角：弧深远比半径直觉浅，「视觉最小收幅」要按真路径算不能按圆弧近似）

- **SWF 素材的圆角常用「控制点 = 角心」的二次贝塞尔弧（端点在邻边内侧），
  这类弧的实际凸出深度 ≈ 端点距/4，而不是圆弧直觉的「半径 r 处弧深
  (1−1/√2)r ≈ 0.29r」**——char#551 WindowBg 的顶角：端点 (0,8.75)/(8.8,0)、
  控制点角心 (0,0)，按「半径 8.8 圆弧」直觉弧最深点在距角心 8.8/√2≈6.2
  处、对角线穿越 ≈6.2px；真路径（二次贝塞尔 t=0.5 处 = 端点中点与控制点
  的中点）对角线穿越只有 ≈2.2px（最深 3.1px），差了 2 倍。垫层「收进圆角
  内不外露」的几何最小收幅按圆弧近似算出来是 ~9px、按真路径是 ~3px——
  错用近似会把垫层收得过多（板下四角出现 6px 宽的透底条，验收恰好挂掉）。
  防：凡是「按素材视觉边界收/扩」的几何推导，先把 shape 的笔迹真路径回放
  出来（tools/DumpWindowBgPath.hx 逐记录回放 + 分段 fillStyle/lineStyle 选择）
  再算，别拿端点距当半径用圆弧公式。二次贝塞尔的中点定理：t=0.5 的点是
  「控制点与弦中点的中点」——控制点压到角心时整条弧贴在角平分线附近。

## 2026-12-30 · #477 write-tests（eval 命中退化与 hitArea 语义差、utest 数组断言）

- **eval 的 `Graphics.__hitTest` 不做形状精确命中，一律退化为外接矩形**：
  shapeFlag=true 的精确路径只在 js-html5（CanvasGraphics）与 lime_cffi
  （CairoGraphics）两个实现分支里（openfl 9.5.2 Graphics.hx:1692），eval
  两者都不是——椭圆角点（图形外、外接矩形内）在 eval 也命中。防：eval 上
  「水面实际形状 vs 外接矩形」的像素级曲线精确性**不可证**，测试只能钉
  bbox 层契约（命中域不空/不大/跟随变换/不换目标）；精确性由 html5/cpp
  引擎路径承担，CI 画面比对兜底。写曲线命中测试前先把这条退化写进测试
  类头，别像 probe 那样先怀疑实现错了。
- **openfl 的 `Sprite.hitArea` 与 Flash 语义不同但正好是本任务要的**：
  Flash 的 hitArea **替换**容器全部命中判定；openfl 先测子件、子件全miss
  才回退测 hitArea（Sprite.__hitTestHitArea，且把 hitObject 而非 hitArea
  本身压栈）——所以交互子件（木牌/成熟旗内容）照常优先命中、容器区域
  其余部分不命中、命中目标是容器自己。写契约时别把 Flash 的「hitArea
  吞掉一切」当预期。另：openfl 过滤式命中
  `interactive || (mouseEnabled && !hitTest)` 里 Shape 恒非交互——
  mouseEnabled=false 的 MovieClip 内嵌 Shape 时**整片图形不参与检测**
  （#477 根因），不是「子件失能父件兜底」。
- **utest `Assert.equals` 是 `==` 引用等值，数组/对象一律失败**：拿字面量
  数组 `[2]` 对录到的调用表必红，不是实现错了。数组深比较用
  `Assert.same`（递归结构比较）或拆长度+逐元素断言。
- **`Type.resolveClass`（= ApplicationDomain.getDefinition）在 eval 只找得到
  编译期可达的类**：生产链走字符串反射构造（WaterPool.createPool 的
  `getDefinition("WaterLand3")`）的素材 shim 类，测试必须写一行静态锚
  `static var anchorX:Class<Dynamic> = X;` 把它编进程序，否则
  hasDefinition 恒 false、createPool 静默建空剪辑（与 #451「反射专用类
  被 new 后打破别的测试前提」是同一枚硬币的两面：可达性是编译期属性，
  测试引用即改变）。

## 2026-12-30 · #477 implement（mouseEnabled=false 命中分歧的精确边界、水面接线选型与全仓普查）

- **fatal 模式比「mouseEnabled=false」窄得多——按图形的宿主形态分流**：
  openfl 里失鼠标子件是否还参与检测，取决于图形长在哪。自绘图形的 Sprite
  （`graphics.drawRect` 一族，如仓库格底皮 ItemBg、MainCommand 三处浮窗
  `mouseChildren=false`+自绘 Sprite）**照常命中**——`Sprite.__hitTest` 不看
  mouseEnabled 就测自身 `__graphics`，只是不把自己压栈，父容器认领（与
  Flash「点击算给父」同结果）。TextField 失鼠标两引擎一致不命中。真正整片
  蒸发的是**时间轴符号 MovieClip**（图形=内嵌 Shape 子件，Shape 恒非交互，
  `DisplayObjectContainer.__hitTest` 的 `interactive || (mouseEnabled &&
  !hitTest)` 过滤用的是**中间件自己的** mouseEnabled=false）：WaterPool._water
  是全仓唯一 fatal 实例。普查时别见 mouseEnabled=false 就报——先问图形
  宿主是哪一类。
- **水面接线选型：openfl 的 Sprite.hitArea，弃「透明可点垫层」**。垫层方案要
  往显示树塞原版没有的显示对象，画面对拍门禁面无谓扩大；hitArea 一个属性
  原语到位且语义正合适（子件优先→全 miss 才按 hitArea 图形→压栈 hitObject
  即容器自己）。**openfl 特有启用闸**：`Sprite.__hitTestHitArea` 只在
  `hitArea.mouseEnabled == false` 时才回退（mouseEnabled=true 直接 return
  false、静默失效），Flash 对 hitArea 自身的 mouseEnabled 不敏感——
  HitAreaBridge.wire 显式钉 `shapeSource.mouseEnabled = false`，既是
  「点击算给父」语义的前提（形状源本就是禁鼠标子件），也满足这道闸。
- **与 Flash 的已知收窄要写进 PR 别藏**：Flash 里点在石框圈（StoneFrame1
  外圈 ~14px 环带）也算 WaterPool（持鱼苗点框圈同样放鱼）；接线后命中域
  钉在水面实际形状上（issue #477 验收原文），框圈点击穿透给背景。合同
  要求的收窄，不是 bug——但 diff 里不写，下一个人会当回归报上来。
- **挂失鼠标剪辑的监听未必是死代码——看符号里有没有嵌套 sprite**：
  WaterPool 的 onClickMatureFlag 挂在 `mouseEnabled=false` 的 `_matureFlag`
  上，粗看不可达；但旗子符号 HarvestFishFlag(#49) 内嵌一个未具名 sprite
  (char#36)，Flash 里它是点击目标、事件冒泡照样触发监听。openfl 里被
  `_matureFlag.mouseEnabled=false` 挡死（根因同型、深一层）。接线后旗子
  区域经水面 hitArea 落回 onClick 路径，旗子每帧贴着自己的鱼——点测与
  绑定鱼 harvest 收敛同结果。判这类「死代码」前先用 dump 工具看符号的
  PlaceObject 序列，别只看反编译脚本。

## 2026-12-30 · #459 write-tests（eval 测试读 MB 级 legacy 文本禁 matchedRight 循环：对账门 4 用例 ×49 秒冲破 5 分钟验收门）

- **`EReg.matchedRight()` 逐次推进是大文本上的 O(n²)**：matchedRight 每次
  把余串整段复制一份，对 990 KB 的 nc_data.php 扫 5920 行 `<asset>` 实测
  一次 48.9 秒（haxe --interp 同机对拍：按字面量 split 后逐片锚定匹配
  38 ms，~1300 倍）。write-tests attempt 1 栽在这里：四个对账用例各提取
  一遍 ≈196 秒，叠加 ~200 秒的既有套件基线，`haxe test.hxml` 5 分钟验收
  门超时整轮报废——测试逻辑全对，死在遍历形状上。防：凡测试要「读配置
  对账」，先看文本尺寸再选遍历；大文本一律单遍 `split(字面量)` + 逐片
  锚定判式（等价性依据：分隔字面量含引号就不可能落在 `[^"]+` 值域内部，
  切片点要么恰是匹配起点、要么是本就会被跳过的出现处，见
  test/DecorAssetReconcileTest.hx assetTable 注释），提取结果加进程内
  静态缓存让同一轮多用例共用一次。

## 2026-12-31 · #459 implement（转换耗时测量口径：超售并发 wall 是争用数；neko run.n 目录模式崩 max_string_size）

- **超售并发实测的 per-件 wall 不能直接当转换成本**：write-tests visit 3 记
  「728 件 5 并发实测 37 分钟、diy/1 单件 301.7s」——5 进程压 2 核（cgroup
  cpu.max 200000/100000）是 2.5 倍超售，重件 wall 被争用放大近 3 倍。
  implement 净室 -j2 重测同件 wall 113.3s，但 wall 仍带邻进程争用——
  终值用 **os.wait4 rusage 的 user+sys CPU**（争用无关）：729 件
  Σcpu 1052.7s（17.5min），diy/1 CPU 94.3s、diy/59 CPU 458.4s。
  防：转换耗时结论必须写测量口径；超售实测只能当上界，预算裁决用
  rusage CPU 数。
- **neko run.n 单件 wall/cpu 含 ~0.4s VM 启动地板**（最小件 849B：wall
  0.469s、CPU 0.38-0.45s），而构建内嵌转换是 lime→swf handler 单进程
  串行 in-process（AssetHelper.processLibraries 一次性 `haxelib run swf
  process`，无 per-件启动）——Σcpu 高估 CI 成本时按
  Σcpu − N×启动CPU 扣下界（729 件扣 0.38s×729≈4.6min：17.5 →
  12.9min），反方向的内存累积劣化（microbuild 文档实证 4656 库
  in-process 8.7GB RSS）无法纯理论相抵，净成本区间只能这么报
  （12.9~17.5min），精确单值只有实测在跑构建一途。
- **`neko run.n process <目录>` 批量模式崩 `alloc.c(177) max_string_size`**
  （微缩 3 件即现）——swf 3.4.0 Tools.hx 目录遍历路径在生产链路从未被
  走过（lime 喂的是序列化工程文件走 processLibraries），逐件独立进程是
  唯一可用调用形（microbuild.py 同款）。

## 2026-12-31 · #459 implement visit 2（CI「取消」≠ 超时：cancel-in-progress 会掐死慢跑；声明顺序就是转换顺序——重件先转是预算杠杆）

- **`concurrency: cancel-in-progress` 的 CI 取消不能当预算证据**：#459
  implement visit 1 的 web-build 构建步在 25m55s 被 cancelled、job 全程
  26m52s——远不及 60min timeout，是**外部取消**（同 ref 新 push 掐死旧跑，
  或人工/编排器重推）。visit 1 拿它当「逼近上限」的 BLOCKED 证据链是
  地基错。防：判 CI 时长证据先看 job 的 conclusion 是 `cancelled` 还是
  `failure`/`timed_out`、再看超时阈值——`cancelled` 步的耗时对预算模型
  零信息量（既非上界也非下界）。复核还要看分支 workflow 是否落后于
  main（workflow 文件来自 pushed commit 自己）——分支没合 main 时跑的
  是旧 workflow，拿新流水线的结构去解释旧流水线的行为是错配。
- **libraries.xml 声明顺序 = 串行转换顺序 = 并行派单顺序，重件先转两头
  受益**：lime AssetHelper.processLibraries 按文档序逐库 in-process 串行
  转换，堆随已转库数单调劣化（4656 库累积 8.7GB RSS，microbuild.py 文档
  实证）——同一件在堆大时转更慢，重排不等式（劣化因子单调增 ⇒ 重量级
  降序总成本最低）决定**重件排最前**。microbuild 并行转换按同一文档序
  派单：diy/59（388-458s 单件病型）若排在 4600+ 件之后才启动，单件即成
  关键路径尾巴裸烧 6.5 分钟；排第一则第一秒开工、被长任掩蔽。#459
  implement visit 2 把装饰块整体 canonicalize 到 libraries.xml 最前 +
  块内重件（write-tests 转换普查 CPU top5）先转（生成器幂等维护）。
  防：以后凡一次入库几十件以上的资产族，生成器都要做 canonical 排序
  （重件先），别把「追加在 </project> 前」当默认——那个位置是串行
  劣化最重、并行派单最晚的双重最差位。
- **「45min 基线」要落到步级实测再外推**：main 绿跑步级实测（run
  52877339749）：构建 9.5min（#518 并行+zip 缓存命中）、单测 1.1min、
  **T2/T3 双闸 ~23min 是 web-build 固定成本大头**——转换优化到头，
  60min 帽里装不装得下其实看双闸。write-tests 两轮（无装饰 4658 库
  串行转换）构建步 19m18s/19m36s 一致——串行基线应该用这对数，
  不是凭印象的 45min。防：预算模型每条输入都要能指到某次 run 的步级
  时间戳（runs/jobs API 未认证可读），估数标「估」、实测标 run id。

## 2026-12-31 · #459 implement visit 2 补（microbuild 默认 300s 超时 < diy/59 的 388s 本征转换时长：默认参数下它永远转不完）

- **「转换慢件」与「单件转换超时」要对账**：diy/59 本征 388-458s（无争用
  实测），microbuild 的 CONVERT_TIMEOUT_SEC=300（为 ZipGate 并行假超时
  调的余量，不是按最慢件设的）——默认参数跑微批，diy/59 每次都 300s 被
  杀、按腐蚀轮重转 4 次全烧完、最终报「损坏」或永远在差集里。CI 的
  convert-swf.sh 已用 `--timeout 1200`（#518 落地时按 diy/59 实测调的），
  本地手工跑 microbuild 也得带 `--timeout 1200`——默认 300 是「本仓
  最慢件进来之前」时代的余量。防：以后再入库转换病型慢件，先看
  CONVERT_TIMEOUT_SEC 盖不盖得住它；慢件名单（diy/59 388s、diy/1 94s
  rusage）在 assets.md 装饰族节。

## 2026-12-31 · #460 implement（图片相对地址的后端补全；两族下发形态与 eval 的 #if 判）

- **服务端下发的图址有两族形态，判「是否可能相对」先认下发通道**：
  nc_data 的 assets 表 `<asset src="$url/module/ui/…"/>` 服务端展开成
  **绝对地址**（common.php:14-17 `$url = http://HTTP_HOST/…/core`，xml.php
  echo 时 PHP 插值）——idToDiyUrl/idToBoardUrl/getHarvrstUrl 消费链永远不
  相对；nc_addon 的 secondList/fishTutorial 与 mync 应答的 flowerPath 是
  **相对原文**（nc_addon.php:98 "module/ui/fish_tutorial.jpg"、
  cgi_farm_getusercrop.php:38 "module/ui/flower"）——裸 Loader 直拉在
  android/cpp 必挂。防：新模块碰到「图不来」先 grep 下发的 PHP 原文，
  别按「配置在 nc_data 就绝对/在应答就相对」猜。
- **eval（haxe --interp）上 `#if linux` 不成立**：haxe 4 eval/interp 实测
  只定义 eval+sys 两个标——`#if linux` 是 cpp linux 目标的标，写
  「linux 优先、eval 后置」的目标分派链时 eval 不会被 linux 分支截走
  （两分支不相交，顺序安全；但别想当然 eval 会吃到 linux 的环境变量
  行为）。防：单测要镜像 android 生产路径的分派链，`#elseif (android || eval)`
  支排在 `#elseif linux` 前并实测验证（/tmp 一次 --interp 即证）。

## 2026-12-31 · #461 implement（android 软键盘黑边：取证链怎么走；恢复腿 resize 落在门关之后；弃用回调不等于「还触发」）

- **lime/SDL 的原生证据链不在 haxelib 里，分层取，一层都不能跳**：lime 8.3.2
  的 haxelib 包只有 Haxe 源（backend 在 `src/lime/_internal/backend/`——
  老资料说的 `src/lime/_backend/` 已不存在），C++ 不随 haxelib 交付，
  要从 GitHub openfl/lime 对应 tag 拉 `project/src/backend/sdl/
  SDLWindow.cpp`；随 ndll 交付的 Android `liblime-*.so` 用 strings 能
  实证符号在不在（`lime_window_set_fullscreen`、SDL 版本串 2.28.7）；
  SDL 源没有 `release-2.28.7` tag，用 libsdl-org/SDL 的 `SDL2` 分支。
  r1 教训（评审证伪）：首轮链只核到 lime C++（`SDLWindow::SetFullscreen`
  无早退）与 Java 模板两个端点就下「链上没有一层按已全屏短路」的结论——
  早退恰恰在被跳过的中间层 `SDL_video.c`：`SDL_SetWindowFullscreen`
  开头 `flags == (window->flags & FULLSCREEN_MASK)` 即 return 0，第二
  个 episode 起「重申 =true」在 SDL 层静默 no-op、到不了 setWindowStyle
  （lime 不检返回值、日志无信号），不完整的取证链差点被记成成功范例。
  防：判「Haxe 侧重设有没有短路」必须把调用真正流经的**每一层**核到底
  ——任何一层「已在目标态就早退」都会让 Haxe 侧重设失效，光读 lime
  Haxe 源不够（NativeWindow 之下全是黑盒），lime C++ 与 Java 模板之间还
  隔着 SDL_video.c / SDL_androidwindow.c 这些真早退所在层；对抗手法＝
  **翻转状态再设回**（false→true，两腿各自越过等值检查），别信「重申同一
  状态也有效」。**#533 修正：此手法只回答「取证链有没有短路」，不是黑边
  的修法**——实测键盘弹出/收起全程窗口尺寸不变、系统导航栏一直隐藏，
  翻转恢复整个动作已删（它每次执行都让状态栏露出 0.1~0.5 秒），详见末尾
  #533 条，别按本条把它加回来。
- **跨 JNI 的 resize 常在触发它的代码返回之后才到 lime（下个事件泵）**：
  全屏恢复的 Java 侧 sendCommand 在调用线程上等 surface 变化（最多
  500ms），但 SDL 的 resize 事件要等下一次事件泵才进 lime——所以
  「episode 门控的视口重算」会漏掉恢复腿自己的 resize（窗口已变回、
  逻辑视口停在压矮值），#461 因此加了恢复后 3s 宽限。防：凡「原生
  层主动改窗口/surface」的接线，别假设当帧同步收尾；resize 类收口
  一律考虑「触发点已返回、事件后到」的形态（宽限期或独立的迟到窗口）。
- **`setOnSystemUiVisibilityChangeListener` 在 Android 14 上不触发**：
  SDL 模板自带的沉浸式恢复链（onSystemUiVisibilityChange → 2s 后重隐
  系统栏）挂在这个 API 30 起弃用的回调上——弃用不等于「还能用」，新
  平台上回调干脆不来，系统栏就此常驻（#461 黑边的无人恢复腿）。防：
  依赖系统回调做恢复的模板代码，在新 API level 真机上要按「可能永远
  不触发」设计（app 层要有独立的恢复通道，别把宝押在框架回调上）。

## 2026-12-31 · #463 implement（静态共享计时器被单个请求停掉；事件派发期间的对象复用是不可见的重入点）

- **静态共享计时器被单个请求停掉，之后所有等待者再无超时**：HttpOperationEx
  的 `_timer` 是进程级静态 Timer，原版 clearAll/httpStatusHandler 里
  `_timer.stop()` 一刀切——游戏里第一个请求（任何 mod）完成后，之后发出
  的所有请求都不再有超时兜底；浏览器 Flash 里回包总会来（完成或 ioerror），
  手机上网络切换/断续会「无声消失」，「等回复期间不许再点」的标记就此永远
  置真（扩建点不动、直到重开游戏）。这类 bug 测试期根本看不见：它要求
  「某个请求完成」+「另一个请求无回音」两个条件同时成立，而本地调试的
  网络永远有回音。防：**共享资源上挂「每个消费者一条」的计数/监听，收尾
  只摘自己的那条，没人再用才停**；发送路径要幂等地确保资源已启动（Timer
  的 start() 两平台对运行中实例都无操作，反复调无副作用，不用加门）。
  openfl 的监听去重按 `Reflect.compareMethods` 判同实例同方法（eval 实测：
  同一实例两次取 `this.timerFn` 是不同闭包对象但 compareMethods 判等），
  所以同一 op 重发不会叠监听、不同 op 是两条——这套语义是整个判据的根基。
- **事件派发期间的对象复用是不可见的重入点**：派发 RESULT/FAULT 不是「
  通知完了再收尾」——监听链上 CmdServiceRequest.destroy 同步把对象 free
  回池，同一条派发链上的回调（onGetOutput → reGetOutput 这类）可以再发新
  请求、借回**同一个对象**、open()+send() 全部重置，然后派发返回、旧的
  收尾代码才继续跑。一切「先派发再写回/清理」的代码在这个形态下都会把
  新请求的状态当旧请求的清掉。防：派发前捕获判别物（加载器实例——复用
  链上 open() 必换它，是最可靠的信号），派发后比对，不一致就跳过全部
  写回与收尾；**摘共享计时器监听也算收尾**（复用期间新请求已把同名监听
  挂回去，摘掉它等于摘掉新请求的超时，httpStatusHandler 原版连这个都算）。

## 2026-12-31 · #533 implement（按未证实推断加的恢复动作被实测证伪：连判读面带对抗手法一起作废）

- **推断支撑的恢复动作，被数据证伪时整个删掉；凡引用该推断的判读、
  「对抗手法」同 commit 作废**：#461 按 issue 标明未证实的推断（键盘弹出
  时系统退出沉浸式全屏、收起后无人重新进入）给 KeyboardRestoreRuntime.
  restore() 加了「window.fullscreen 先 false 再 true」的翻转恢复；#533
  模拟器六段录屏 + 日志实测证伪——键盘弹出/收起全程窗口尺寸不变
  （2272×1080）、系统报告导航栏一直隐藏，#461 的黑边只在**实体键盘按键**
  后出现、加不加翻转都在。删除时连带把 diag-log「win 不变而黑边在 ⇒
  全屏状态丢失」判读和本日志 #461 条的「翻转状态再设回」对抗手法一并
  收掉——那条手法只对「取证链有没有短路」的教训成立，不是黑边的修法；
  判读面停在落地前的世界，下一个人会把旧手法当先例加回来（#427「判读
  面的措辞是当下构建的合同」的反向应用：不止判读句，**手法建议也会
  过期**）。防：诊断行落地后回头核推断；推断错了，凡引用它的判读、
  手法、文档同一个 commit 收干净。
- **副作用只在真机可见的回归，机器面只能钉源码形状**：翻转恢复每次执行
  都真的退出一次全屏——输入框失焦时系统状态栏露出 0.1~0.5 秒、画面顶部
  闪一下（六段录屏六次三闪），比它要修的黑边还常见；但容器无 android
  运行时、CI web-build/画面比对全绿，行为面根本测不到。防：这类「真机
  才可见」的禁令用源码扫描门钉住（FullscreenWriteScanTest：src/ 去注释
  后禁写 .fullscreen/.displayState，只匹配赋值不匹配 == 比较、扫 0 件
  判失败——判定核复用 test/support/SrcScan），别指望行为测试或 CI 画面
  门禁。

## 2027-01 · #468 implement（eval 单测间单例状态持久：「宿主未装配」闸挡不住所有测试；Haxe 闭包不能在变量自己的初始化式里捕获该变量）

- **Session/NetHelper 这类进程级单例在 eval 单测全序列里状态持久，给 shim
  接线写的「宿主未装配即静默返回」闸只挡得住装配前的用例，挡不住「别的
  测试设过 host」**：#468 的元宝付款出口按 ShopModelTest:1205（直驱
  getInGamePay 的 code==1 路径）设计 host==null 早退，但 CardsGameModelTest/
  LevelUpWindowTest 往 Session.getInstance().host 写过真 Player、单例不重置
  ——ShopModelTest 若排在其后，host 非空、闸穿过去一路开到 registerCmd/
  开窗链。防：闸后面的整链都必须 eval 安全（纯逻辑判定、registerCmd 只是
  填 map、开窗经 theApp==null 的 no-op 收口）而不是只靠一道早退闸；写完
  把「单例被测试污染后的路径」在脑里走一遍。
- **Haxe 闭包捕获局部变量，但不能在「该变量自己的初始化式」里引用它**
  （报 `Unknown identifier` + 一条无关的 `For function argument` 附注，
  附注指到的是别处同名参数，别被误导）：标准写法两行——先 `var x:T = null`
  再 `x = new Foo(function() { use(x); })`，闭包读的是调用时刻的值。

## 2027-01 · #483 implement（视口重算全时段化：boot 一次读数不可靠；openfl 的 stage RESIZE 是逻辑尺寸信号不是窗口信号）

- **android 启动时窗口读数不可信——系统栏还没隐藏**：PlayerBox.install 一次
  性读到的高度约 954（状态栏/导航栏还占着），随后系统栏隐藏窗口变 1080——
  「启动读一次、算好就不再动」的一次性适配必留白边（issue #483 现象本体，
  且那次不用重开也修不掉，因为平时没人再调重算）。防：尺寸类适配必须有
  后续修正通道（稳定窗防抖后重算），boot 读数只能当初值不能当终值。
- **openfl 的 stage `Event.RESIZE` 只在逻辑尺寸真变了才派发**：window
  resize 而逻辑尺寸不变（逻辑盒固定）时不派发——翻过来这正是「视口真的
  变了」的精确信号（`__setLogicalSize` → Stage.__resize 只在宽高与缓存
  不同才派发），UI 跟随接线听它零噪声；想要「窗口动过」得听 lime
  window.onResize——一个层一个事件源，别混（ViewportFollowRuntime 类头）。
- **「建窗时读一次 stageHeight」的约定来自原版 Flash 固定盒子**：AS3 全树
  只有一处监听 RESIZE（FriendsView），AppStage.handleResized 是空方法——
  在视口可重算的机器上这个约定默默破掉，工具栏/背包栏锚在旧高上浮空。
  修它不要改各件的定位公式：把各自现成的 adjustPosition/居中公式重跑
  一遍（ViewportFollowRuntime 的树扫描接线，公式本体零改动）——改公式
  等于违背「不改它们的定位」的 issue 硬要求。

## 2027-01 · #492 implement（瓦片重建的成本在首渲染不在新建；同一性跳过重建的两层合同）

- **android 上重建一批格子，贵在第一次渲染（~30ms/格），不在新建对象**：
  打点（issue #492，run 52647758709）拆开 `TileList.rebuild` 整体只有
  60~75ms，紧接着的**首渲染**才是 ~510~520ms——矢量图、文字、发光滤镜、
  缓存位图都要重新生成；优化「新建过程」没有用，能沿用已画好的格子就不要
  重建（商店瓦片留着复用、重开最长一帧只有 ~160ms 即为对照）。防：性能
  问题先拆「建对象 vs 首渲染」两段打点再动手；沿用已渲染格子永远优先于
  重建提速。
- **按对象同一性跳过重建是两层合同，缺一层都出回归**：页签层「同一数组
  对象就跳过」只有在模型层保证「内容没变 ⇒ 下发同一对象、**内容变了 ⇒
  新对象到达**」时才安全——仓库自己的三条原地改仓流程（removeSeed/
  removeMyFlower/onFlowerSentSuccess，原版靠无条件重建把变化刷出来）就是
  反例，页签加了闸不改模型就会送花不扣数、删花束不消失。防：给页签/视图
  加任何「跳过刷新」闸时，全模块扫一遍「原地改数据 + 原对象再下发」的
  流程（splice/字段回写 + 派发再赋值），逐个要么换新数组、要么走实体
  同一性的定点刷新（refreshLock 式）；沿用实体对象本身是硬需求——
  `refreshLock` 用 `data == param1` 找瓦片，对象换了全失明。
- **issue 里的原版行为断言要先对照反编译核一眼**：#492 写「原版每次打开
  都回到列表顶部」，但 `TileBase.set_dataProvider` 的归零门在 `_inited`
  上、`UIComponent.addedFn` 自摘监听 `init()` 一生只跑一次——重开仓
  从来就不归零滚动。防：issue 的「原版行为」描述当假设不当依据，动
  滚动/可见性这类状态前先读对应基类的置位时序。

## 2027-01 · #509 implement（Flash 网络时序掩护下的「闭包读字段」形态，换 LocalSwfLoader 后变成串牌/null deref）

- **原版 Loader 的 COMPLETE 闭包读实例可变字段，靠的是网络时序掩护，
  不是代码正确**：MaterialProxy.loadBillBoard 原文闭包写
  `childObjcet.width = …`——Flash 里 COMPLETE 晚于 load() 到达，格子若
  已换牌，childObjcet 指向**新** loader、回调改的是新 loader（值恰好
  相同，看不出错）；格子若被清空则 childObjcet 是 null、回调当场
  TypeError（原版概率极小：清格子与 COMPLETE 撞在同一瞬）。换
  LocalSwfLoader 后 COMPLETE 固定推迟一帧（#470），「load() 与完成之间
  插一整帧」是语义保证不是竞态——复用/清格子落进这帧就是常态路径，
  照译原闭包等于把小概率竞态放大成确定性串牌/崩溃。防：译
  LocalSwfLoader 调用方的 COMPLETE 闭包时，闭包里读的每个可变实例字段
  问一句「推迟窗内会不会被换」；会换的捕获自己的 loader/参数
  （loadBillBoard 先例：`ld.width` 替代 `childObjcet.width`，语句序照
  原文——换牌时 `_loaded`/`hideLoading` 时序与原版逐点一致，issue #509
  注意事项「回调不会改到别的牌子」即此约）。
- **「豁免 = 整机不入打包链」要两头 hygiene、且要在写之前查**：生成器
  把未过滤的全集喂给清单追加器，首跑就把豁免件写进了
  assets/legacy-assets.txt——好在 hygiene 检查读的是写后的现状，重跑
  当场红出来。防：豁免过滤放在传参处（main 过滤完再喂 update_*），
  hygiene 检查保留当第二道闸；对账门的「豁免件不得声明/不得有清单行」
  两不变式就是这个闸的测试面。

## 2027-01 · #512 implement（mcloader 配置层：三个长得像的空值分支只有一个是死门；「声明默认+覆写」里转型失败值会顶掉默认；嵌套 sprite 的帧标签不是根帧序）

- **同一文件里三个 `if(x == "")` 形态，死活各不同，要逐个判类型组合**：
  INI.as 里 getModuleUrl 的 `if(returnValue == "") throw "模块地址出错"` 是
  恒假死分支（returnValue 是 `new Object()`，AS3 `Object == String` 恒
  false，Error 永不抛——FFDec 反编译看起来是活门）；getCommonUrl/
  loadingUrl/getMaterialTip 的 `if(x == "") trace("请求地址出错")` 是活
  trace；getPostUrl 的 `if(_loc1_ == ""){}` 原文空分支。防：译空值分支
  先看操作数静态类型（XMLList/Object vs String），Object/XMLList 对
  String 的 == 是 E4X/引用语义不是值比较；死门留注释别落可执行
  throw（Haxe Dynamic=="" 跨目标语义也不等价），活 trace 照留。
- **「声明默认 + 有条件覆写」里，转型失败值会顶掉声明默认**：
  getPort 的 `var _loc1_:int = 9999; if(data != null) _loc1_ = int(security.@port)`
  ——data 在位而 port 属性缺失时，E4X 空 XMLList 的 String 化是 ""，
  `int("")` 归 **0**，9999 只在 data 整个为 null 时生效。防：别把
  「属性缺失」读成「保留默认」；条件分支里的隐式转型（""→0、NaN→0）
  都是可达值，译文要经 As3.intOf 这类通道把转型语义显式化。
- **Haxe `static final` 字面量可以当 switch-case 模式**：JSProxy 原文
  `switch(param2){case SIZE_30: …; case SIZE_50: …}` 的 case 写常量名，
  Haxe 里 `static final SIZE_30:Int = 30` 直接可用作 case 模式，不用
  改写 if-chain、也不用把常量内联进 case（内联会丢「原文 case 写的
  就是常量名」的对应关系）。
- **嵌套 sprite 的帧标签不是根时间轴帧序**：loading2_v_3 的标签
  start(1)/loading(33)/complete(58) 挂在嵌套 sprite#30（75 帧）里，根
  时间轴 100 帧零标签——`gotoAndStop(_percent)` 驱动的是根帧序。
  防：问「gotoAndStop 帧序语义」时先 `php tools/dump_swf.php` 分清
  根/嵌套时间轴（FrameLabel 行标 sprite# 号），别把标签帧号记到根上。

## 2027-01 · #513 implement（牧场启动链：spec/summary 的「待译」标注会滞后于 src 实际，写类注前先 rg src；非文档类的 stage 语句迁移是一次性 ADDED_TO_STAGE）

- **spec/summary 的「待译」括注滞后于仓库实际，写「类未翻译」的
  PORT-NOTE 前先 `rg "class <名>" src/`**：#513 按规划注记把
  `module.Master2` 当「后续模块未翻译」（spec classes 的 subsystem 括注
  就是「待译」），译成「getClassInstance 现返 null」的类注——实际
  Master2 早由 #93 全量落地（`src/module/Master2.hx`，@:keep+init 齐全）。
  反射覆盖门（SymbolShimCoverageTest）当场红并点名，但它的可见面只有
  **反射字面量**：同样把「已译类」写成「未译」进 BLOCKED、或给已译类
  再落一个重复 stub，没有任何机器门会拦。防：翻译前对每个「范围外
  依赖」先 rg src（与 lessons「Master2 缺类先 rg 整个
  legacy/decompiled/」正好是同一坑的 src/ 镜像——decompiled 树管
  「原文在哪」，src 树管「译文是否已在」），spec 括注只是规格提取时点
  的快照，不是仓库现状。
- **openfl 非文档类的 ctor stage 语句，迁移模式是一次性 ADDED_TO_STAGE
  （首行摘监听再干活）**：原版文档类 ctor 里 stage 恒在（FarmWorld.as
  :105-110/:345-346/:357/:292-293 四处直用），openfl 里 `new FarmWorld()`
  时 stage==null（FarmWorld 不是应用入口、由后续入口 issue 接线）。
  迁移件全部落方法 `addedToStage`（`removeEventListener` 首行）、
  myLoaderIoError 的定位在 offstage 时挂一次性闭包——别用「判 null 后
  直接跳过」：跳过会让 stage 属性永不设置，入口接线后行为静默漂移。
  测试经 Type.createEmptyInstance 绕过 ctor，此迁移对测试零影响，
  但别因此把 stage 语句删了（入口接上它们就得在）。

## 2027-01 · #514 implement（eval matchSub 的 pos 是字节位、matchedPos 回字符位：中文文本上前进式迭代器全错；门谓词要逐句复刻运行期公式，结构性近似会造出假门；旧注释里的计数口径要重推别引用）

- **eval 的 `EReg.matchSub(s, pos)` 把 pos 当 UTF-8 字节位解释、
  `matchedPos()` 却回字符位**——纯 ASCII 文本两种坐标重合看不出来，
  含中文的配置（mc_main.php heredoc）上就错层：同一个命中会对一串连续
  pos 重复上报，按 matchedPos 前进的循环推不出去（#514 实测：整测试
  进程 99% CPU 吃到 5GB 才发现）。CropStageLibrariesTest.hx:189-199 记
  过一半（「不带 g 永远只回第一个命中」「带 g 同一命中对连续多个 pos
  重复上报」），但根因是**字节/字符坐标错层**，带 g + max(end, pos+1)
  护栏在中文文本上照样重复上报。防：eval 上要迭代全部命中，每轮把
  余串**切成新 String** 再整体 `re.match(rest)`——命中状态随字符串
  换新而重置（CropStage 逐行扫 5920 行即此证），matched()/matchedPos()
  对单次调用恒报对值；文本 ≤ 数百 KB、命中数十个时 O(n·k) 切片成本
  毫秒级。
- **对账的门谓词必须逐句复刻运行期公式，结构性近似会造出假门**：
  #514 首版把叫声声道 2 的门近似成「凡有 `<tip>` 元素即过」推出「299
  全过」，写测试逐句复刻 `("小贴士："+tip).indexOf("    ")` 真公式
  时抓出 7 条行内 tip（6291-6294/1497-1499，无首部缩进也无内部 4 连
  空格）门不开——292/299 才对。防：门驱动生成地址域时，谓词逐句从
  消费方代码抄（ShopSeedWindow.hx:470-471），别拿「元素存在性」当门；
  两份独立推导（python 工具 + Haxe 测试）对不上就是有假门或提取漂了。
- **旧注释里的计数口径要重推、别引用**：#89 的「59 件」是双门并集
  口径（sound="1" 门 ×2 声道 − 盘缺），盘上真相 89 件（声道 1 33 +
  声道 2 56），且 #89 把两声道都记成 idToSound 门——本单全量对账时
  重推更正。防：对账任务先重推历史注释里的每个数字的口径再引用；
  更正要写进被更正注释的同一位置（libraries.xml / legacy-assets.txt
  的 #89 注释块），别只在新注释里说旧注错了。

## 2027-01 · #514 implement attempt-2（入库批次漏采 T2 基线：CI 红在「缺基线·新冒出的渲染面」，红行资产清一色本批新增就是签名）

- **清单加资产的改动，收尾固定加一步「按新增族跑
  `node tools/RenderGate.mjs --update-baseline --only <族子串>`」**——这条
  规则早写在 assets.md「牧场素材五族」#249 节（「入库当轮必须补采 T2
  基线」）和 render-gate.md「#94 接线复核」节，#514 attempt-1 还是漏了：
  217 件入库、audit/单测/openfl build 全绿即交付，CI web-build 红在 217
  资产每笔拍点「缺基线（本次实拍有、基线没有；新冒出的渲染面）」、
  web-smoke 因 required 被连带跳过。**诊断签名**：T2 红行里的资产全部
  是本次新增的清单行＝缺基线（跑子集重建即消）；新旧混杂＝真回归先查
  渲染面。**预判 T3**：素材批入库前先用 `tools/DumpFrameScriptEvidence.hx`
  全扫一遍（#514 批 217 件零帧脚本→零新增豁免），有 gotoAndPlay 族的
  按裁决流进 GateExemptions。**配套坑**：全量转换用 microbuild 时，
  `ui/farm/diy/1.swf`/`59.swf`（#304 病态耗时件）在 `-j 6` 争 CPU 下顶穿
  缺省 300s 转换超时、4 轮不收敛响亮红不进构建——补转 `--timeout 900
  -j 2`（实测 391.9s 收敛），别反复重跑同参数。

## 2027-01 · #515 implement（#305 字面量门的盲区是参数直传取材；结构对拍先剥自身 char id；issue 名单数字与活体推导的差集要机械对账）

- **按名取材的字面量门只认直接形态，参数直传是盲区**：#305 普查扫
  `getMaterial("X")`/`getClass("X")` 字面量，而 mc 树 MainCommand.hx:3250
  `getFloatTip(param1, "ErrorFloatWindow")` 把名字穿进 helper（:541 才
  getMaterial(param2)）——符号取用事实存在、门看不见，shim 漏了 4 个 issue
  才由「去注释后按带引号名字扫描消费树」的活取用差集门抓到（census 的
  「mc 树活取用缺口」，ErrorFloatWindow 一件在册）。防：给 mc/wild 树加
  按名取材代码时跑 `python3 tools/pasture_skin_census.py`；新的符号普查
  门别再只对直接字面量正则，至少把带引号名字扫描留作兜底差集。
- **两侧内容对拍，先想清楚「可比产物」再选通道**：按钮/位图不进 T2 渲染
  基线（叶子）；库不在 FFDec 反编译批次（farmui2_v_58）时连 button/
  images/ 产物都没有——只能回原始 swf 做结构对拍，而**每条 Define 体首
  u16 是它自己的 char id，不剥掉就比，连 935B 逐字节相同的位图也会在
  偏移 0 「有差」**（#515 实跑第一枪就 FATAL 在这）。正确姿势：
  body[2:] 对比、差位读 u16 对照「farm id → 牧场 id」映射链（
  pinned_packclose_chain），叶子要求零差。
- **issue 写的名单数字和活体推导对不上时，先机械重推找差集再对质**：
  #515 名单「78 错绑」「~67 无类」，活体是 79（newIconTip——@:native
  大写变体类文件 src/NewIconTip.hx，按 src/<精确名>.hx 匹配的普查漏数）
  与 47 真 + 20 个类文件在非 src/<名>.hx 路径被漏数。两边都不是错，
  是口径差——照抄会把 newIconTip 静默吞进分流表（跨侧消费类，
  #516/#517 才有权裁决），自行「修正」则丢掉对账线索。防：差集逐个给
  去向（域外裁决表/口径差清单），让门禁把口径钉死。

## 2027-01 · #516 implement（openfl 监听/广播三件事都要实测：闭包身份、捕获段 ADDED/REMOVED、广播注册表手术）

- **Haxe 方法闭包的身份跨目标不同形，都要实测再设计**：eval 上
  `obj.method == obj.method` 是 false（每次新闭包）、js 上是 true，但
  `Reflect.compareMethods` 两目标都判等（eval 按对象+方法分解比对）——
  openfl 的 add/removeEventListener 去重靠它，所以「存下回调引用、事后
  按身份比对/摘除」的机械件（#516 的 stage 输入监听剥离/幸存豁免）用
  compareMethods 就两个目标都对。防：写这类机制前先在 eval 与
  `tools/run-openfl-node.js` 双跑探针（闭包身份/
  剥离回架/广播手术三件探针都是二十行内的一次性脚本），别按单目标直觉。
- **openfl 的 ADDED/REMOVED 捕获观察要 useCapture=true，且离树也派发**：
  ADDED/REMOVED 的派发只走捕获下行 + AT_TARGET（无冒泡回程）——祖先想
  看深子件的挂/摘必须注册捕获段；且它们**不要求在 stage 上**（offstage
  的 addChild 同步派发）。探测「装配完成」类时序钩子（#516 牧场起机链
  的 Loading/Master2 入树、InitLoading 出树）这是唯一通道，因为
  ADDED_TO_STAGE 只在挂到 stage 链时发。防：时序探测钩子一律 capture
  注册 + 类型分流（同事件名会带一堆无关子件）。
- **visible=false/摘树都拦不住 openfl 的帧广播，想暂停只能动注册表**：
  `Stage.__broadcastEvent` 派给 `stage == this || stage == null` 的一切
  注册对象——ENTER_FRAME/EXIT_FRAME 等六型不走显示树。隐藏侧「帧循环
  停」的唯一通道是对 `DisplayObject.__broadcastEvents` 做原位手术
  （splice 请出 + 恢复时按快照精确重建）。**数组要原位改**（splice/push
  保持身份）不要整组替换——openfl 分发循环按引用迭代现行数组。恢复用
  「暂停时快照 ∪ 暂停期新注册」重建才能保住同型多监听间的原始相对次
  序（注册表数组是有序的，次序即派发序）。
- **openfl 没有计时器注册表，「停掉隐藏侧 Timer」天然只能尽力而为**：
  openfl.utils.Timer 在 html5 上是原生 setInterval、haxe.Timer/
  As3.setTimeout 一无注册——全覆盖必须 patch openfl 或翻译代码（不许）。
  能做的两件：全树反射扫显示对象自持的 Timer 字段（Type.getInstanceFields
  + Reflect.field，存取器读不到自然跳过——误伤面为零）+ 显式策展非显示
  心跳（m_mainLoop）；stop() 保 currentCount、start() 续跑正是暂停语义。
  扫不到的要写进类头「不在册」清单并逐条给无害理由，别让后来者以为全
  暂停了。
