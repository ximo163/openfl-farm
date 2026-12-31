# 帧脚本清查与补偿（#58）

资产 swf 帧脚本（`addFrameScript` 登记的 `frameN` 方法体）在 openfl 侧的
复原机制：原版素材符号类把行为写在帧脚本里（进帧即执行），本地化管线
把这层丢了，本页是查出来、补回去的通路。

## 问题：scriptSource 为什么不生效

原版符号类（如 farmui_full 的 `MaoPaoFlag`）构造器里
`addFrameScript(0, frame1, 23, frame24)`：播放头进帧 1/24 时执行对应
`frameN` 方法体（`infoTxt.text = talkInfo; stop()`）。

openfl 侧（swf 3.4.0 的 AnimateLibraryExporter/AnimateTimeline，容器内
`/usr/local/lib/haxelib/swf/3,4,0` 实测）：

- 只有 **SymbolClass 绑定的符号**才带 `scriptSource`（FrameScriptParser
  把 ABC 转成 JS 源码挂在 AnimateFrame 上）；根时间轴（cid 0）没有。
- 该 JS 只在 **html5** 目标 eval，且在 Haxe 实例上跑不动（引用动态属性
  抛错，异常被 lime Log 吞）；非 js 目标整体丢弃。

结果是一族「静默跑偏」：气泡文本不出现、RedUp 不自报 "end"、光标不停在
帧 1、加载环不回跳 "loop"、水花不自摘、背包页签按钮点不动（整条切换链
死）。这些偏差 CI 冒烟不报错——行为对了没有显式断言，只有画面比对能抓。

## 通路：登记表 + 接线

**登记表 `src/shim/FrameScriptCompensation.hx`**：

- `entriesFor(libraryId, symbolKey)` 查表（symbolKey 空串 = 根时间轴，
  T3 约定）；`FrameScriptAction` 动作原语（`Stop` / `DispatchEvent` /
  `SetText` / `GotoAndPlay` / `GotoAndStop` / `RemoveSelf` /
  `AddClickListener`，牧场族又加九个——见 #249 节）——**只列已登记
  方法体里实际出现的形态**，新形态须先扩枚举（带字节码出处）再登记，
  不得并入近似原语。
- 表分两处：农场侧手写 `entries`（出处逐条在行内注释）+ 牧场族生成的
  `pastureEntries`（`src/shim/PastureFrameScriptRegistry.hx`，`entriesFor`
  经 `allEntries()` 合查，查表侧调用点零变化）。
- 表内容逐条出自 legacy 字节码，出处分两层：**issue 点名两例**（MaoPaoFlag
  frame24、RedUp 主轴 frame134）的红测门在
  `test/shim/FrameScriptCompensationTest.hx`（删登记/改帧号/改动作必红）；
  **清查批次 2 的 32 条**出处写在登记表行内注释（可指到反编译 `.as` 的写
  行号，swf 未反编译的 farmui2 写 FrameScriptAudit 的 op 流）+ PR 说明的
  清查报告——`test/TestMain.hx` 对 implement 是 append-only，新测试文件
  注册不进 main 永不编译（#56/#58 attempt 各被驳回一次），下一轮
  write-tests 把它们补进红测。**空体不登记**（frame1 只有 return 的类无
  行为可补，FarmInfoPlus 先例）；不虚造（收获动画第三例：`*_movie.swf`
  不在部署包，无字节码）。

**接线 `attach(target, libraryId, symbolKey)`**：查表后按原 0 基实参
`target.addFrameScript(frame - 1, …)` 回挂。调用点只有两处，都在
Timeline 已挂上之后（`addFrameScript` 在无 Timeline 的实例上静默丢弃）：

- `SymbolClass.attach` / `bindRoot`（符号 shim 构造路径）；
- `LocalSwfLoader.attachContent`（`Loader.load` 的根时间轴路径，
  symbolKey 空串）。

**时序坑（为什么必须在 bind 之后）**：openfl `Timeline.__attachMovieClip`
在 `scripts` 数组非空时**重建** `__frameScripts`（html5 上 scriptSource
转出的 scripts 恒非空）——先挂的 addFrameScript 会被整体顶掉；绑完再挂
则 `__addFrameScript` 同帧是 **set**，把跑不动的 scriptSource 残骸顶掉、
不双跑。早退分支（时间轴已挂上）重复登记也幂等。

## 清查器（tools/）

- `tools/FrameScriptSurvey.hx`：纯逻辑（test.hxml 可编译，无 format 依赖）——
  `ctorBindings`（构造器 op 流 → addFrameScript 登记表：多对单调用、
  FindPropStrict+GetProp / OGetLex / OThis+GetProp 三型方法取法、0 基实参
  → 1 基帧号）与 `isBodyEmpty`（剥 OThis/OScope/调试 op 后无行为 op 即
  空体；未映射 op 按实义不猜）。`FrameScriptOp` 是 format OpCode 的镜像
  枚举（测试 fixtures 逐字抄字节码）。
- `tools/FrameScriptAudit.hx`：一次性 CLI（**容器内跑，报告贴 PR 说明/
  issue 评论、不提交文件**——报告类产物不入库）：
  `haxe -cp tools -lib format -main tools.FrameScriptAudit --interp`。
  扫 `assets/legacy-assets.txt` 全部 swf 的根级 DoABC（72/82 全收——清查
  要「原版有什么」，#56 只认最后一枚是「openfl 运行侧看得到什么」），
  逐类解构造器与 frameN 方法体，按 空体/实义 分流打印 op 流；SymbolClass
  的 cid 0 = 主时间轴文档类；format Reader 读不动的走 a6291_1 同款长度
  走查 fallback。**#404（2026-12-26）起第二面同器：帧级 AS2 动作 tag
  DoAction(12)/DoInitAction(59)**——root 与 DefineSprite 嵌套时间轴都收
  （AS2 帧动作写在所在层自己的标签流里，只扫根级会把嵌套时间轴重新变成
  盲区）；DoAction 按所在层 ShowFrame 计数标 1 基帧号、DoInitAction 标
  sprite cid；tag 体经 format.as1.Reader 解成动作概要（常量池 push 项
  解析成串）逐资产报条数+内容，与 DoABC 面同形（空体/实义分流 + 汇总
  命中面）；format.as1 对 AFunction/AFunction2/ATry/AWith 只读头不跳
  嵌套体——报告点名「人工 raw 走查」，不冒充解码；raw 走查 fallback 路
  递归 DefineSprite 同面同收。#353 人工 raw 走查的盲区工序（见下节）由此
  工具化收口：未来族清查跑本工具即覆盖此面。

## #249 牧场素材族：登记先行收口（2026-12-16）

牧场五族素材（入库对账见 [assets.md](assets.md) #249 节）的帧脚本收口把
上文「补偿随符号接线」的纪律改成了**登记先行**：清查全量分处置后逐条
登记（1622 行），接线（符号 shim 构造路径）仍随后续符号立项。为什么允许
预登记：这批登记是清查提取的机械产物（不是人翻的），且 write-tests 先行
把权威数据钉进了 `test/fixtures/pasture-frame-scripts.json`（1622 行，逐行
cite = 字节码 op 流原文）——登记门因此从「行内注释 + PR 报告」升格为
红测门：`test/shim/PastureFrameScriptCompensationTest.hx` 逐行钉
(libraryId, symbol, frame, actions) 四元组（删/改任何一行即红，#58 完成
标准 3 的全量形态）。代价是登记了暂时无人查表的行——嵌套 `_fla.*`
时间轴符号不经 SymbolClass.bind，其 attach 靠后续符号 shim/树遍历接线
立项时补。

- **生成器**：`tools/gen_pasture_frame_registry.py` 从 fixture 整体重写
  `src/shim/PastureFrameScriptRegistry.hx`（~8k 行勿手改），同 commit 只补
  差集地补入库三件套（清单行 + libraries.xml 声明）。
- **分块形状（#265，2026-12-19）**：生成件不是单体 `rows()`——1622 项
  单函数数组字面量被 hxcpp 编成一个巨型 .cpp 函数，android armv7 debug
  的 clang-17 编译段错误（signal 11 → obj 缺失链接红，android CI run
  50293582526；web/eval/html5 不走 cpp 全绿、cpp typer 扫描也绿——类型
  没错，是编译器资源崩，红只有 android CI 看得见）。`rows()` 只做
  concat，登记行分在 7 个私有 `chunkN()` 函数（每块 ≤ 250 行，边界纯
  机械切分，行序/内容与单体版逐字节一致，门禁测试零变化）。若 250 仍
  崩，对半（生成器 `CHUNK_TARGET` 一处改）再试。**教训同类：巨型机械
  生成表按 ≤250 行分块函数出，别出单体字面量。**
- **九个新原语**（枚举项注释带字节码出处，`run()` 执行 case 同批落地）：
  `GotoAndPlayFrame`（数值帧号重载，不并入标签形 `GotoAndPlay`）、
  `DispatchEventOnParent`（动物嵌套时间轴 mov/stop 自报——Animal.hx:467
  状态机的驱动事件）、`ProductNumText`（p.num.text = "X" + num，num 走
  ClipProps 侧表与 ProductContainer.num setter 同通道）、
  `SetNestedVisible` / `NestedGotoAndStop`（tou 部件链）、`TraceLiteral`、
  `GotoAndPlayRandom`（随机起始帧）、`InitSelfProp`、`AddEventListener`
  （wildanimal 悬停双监听，listener 体以 actions 收录）。
- **分流三类不登记**（逐类出处见测试头注）：空体（h_10 唯一）——空体
  不译先例；`Security.allowDomain`（product/aswf 主轴 174 行）——平台
  原语非画面行为，deviations allowdomain-noop 同族；mouse.swf 死功能与
  mc/submodule 16 件（class 级实义 AS3）——后者归 main_swfs 收编裁决，
  硬补偿即越权。

## #353 看门狗族：清查结论的「清空形态」收口（2026-12-24）

#301 狗族入库（[assets.md](assets.md) 狗族节）把 #58 式帧脚本清查跳过了
——生成器注释里那行「DogFrameAudit 58 件全量清查登记 0 条」没有工件、
PR 正文零「帧脚本」字样（issue #353【现状】；swf_code_audit 关键词表
不含 stop()，stub 豁免不证明无帧脚本）。#353 的收口形态与 #249 相反相成：
#249 是 1622 行**有**补偿的登记先行，狗族是 58 件**无**补偿的清空结论——
两者都需要机器账，「查过、无」与「没查」是两回事：

- **权威数据** `test/fixtures/dog-frame-scripts.json`：58 行（dog_info
  29 条 × b/s 双档，与清单狗族行集对账），行内 addFrameScriptCount 出自
  FrameScriptAudit 同款链路限定狗族目录的逐 op 提取——全族零登记
  （58 件 DoABC 构造器只有 OThis/OScope/OConstructSuper/ORetVoid 壳，
  FDog100/FDog4/FDog95 抽样直解核实非假阴性）。
- **implement 复核（2026-12-24，两路独立核验补强「零登记非假阴性」）**：
  (1) 9 件抽样 format.abc 直解构造器原始 op 流——FDog95 族 6 类
  （Dog_1…Dog_5+FDog95）全壳、FDog99 唯一 field 是 FVar 数据字段非
  frameN 方法；(2) 全族 raw 走查 tag 流（length-walk）逐件过：ShowFrame
  计数与 fixture rootShowFrames 逐件一致、**帧级 DoAction(12)/
  DoInitAction(59) tag 全族零命中**。走 raw 面的理由是补 FrameScriptAudit
  只读根级 DoABC 的盲区（AS2 时代帧动作 tag 面）——format 主路本身
  58 件全读通（fixture method 字段同记录），不存在需要「免疫」的
  Reader 故障；清查叙述里不得写未发生过的核验情节（review-impl
  驳回点 A 更正：原文此处曾虚构一处 format/swf 库并不存在的 Reader
  报错）。「查过、无」的结论必须把 AS2 时代帧动作 tag 一并走查，否则
  清查面不完整——**该盲区 #404（2026-12-26）起已收进 FrameScriptAudit
  工具面**（DoAction(12)/DoInitAction(59) root+DefineSprite 嵌套两路
  同收，见「清查器」节）：未来任何族的清空结论跑工具即覆盖此面，人工
  raw 走查不再是必要工序。本节的人工走查是工具化之前（2026-12-24）的
  存量证据，保留原样；#404 已用工具面复跑狗族 58 件核对一致（DoABC ×1、
  登记 0、ShowFrame 与 fixture rootShowFrames 同数、DoAction/DoInitAction
  逐件零命中）。
- **结论账** `src/shim/DogFrameScriptSurveyNotes.hx`：58 键（反射键
  FDog<num>/Dog<num>）逐件 verdict——产品树登记账（Issue68TriageNotes
  先例），红测门逐件钉非空 + 计数面与 fixture 一致 + 多帧狗五件
  （FDog4/5/7/99/100 根 57/57/695/245/695 帧）必须明写时间轴形状。
  implement 已按上述两路证据逐件填齐（verdict 行内含提取方法与
  复核记录，PR 说明逐件可对账）。
- **行为面结论**：多帧狗是无脚本时间轴**自由循环**——没有 stop() 钉帧、
  没有 gotoAndPlay 回跳、没有自报事件，时序由 swf 结构本体决定（openfl
  Timeline 按帧率推进），原版与移植一致，零补偿义务。登记表对狗族
  58 键 + 根轴键恒 []——**这是正确行为不是遗漏**，测试负断言钉死
  不许虚造；fixture 任何行计数变正（未来重查发现实义脚本）即红并
  指名登记义务（不是永久免责书）。

教训同款（#301 跳过的根因）：**入库批次的「生成器注释宣称已清查」不是
清查**——清查结论必须有工件（fixture/账/PR 逐件记录），否则按没查论。

## 登记纪律（新符号/新库开工时照办）

1. **先跑审计**：`FrameScriptAudit`（或 CI swf-audit 同款差集）看该库有
   无帧脚本族；带交互代码的 swf 先过 `tools/swf_code_audit.py`（LEAK =
   不是素材，见 CLAUDE.md 资产节）。
2. **逐条出处**：能指到反编译 `.as` 的写行号；swf 未反编译的（farmui2）
   写 ABC 清查 op 流；两边都没有的不登记（BLOCKED 级）。
3. **补偿随符号接线**：符号 shim 建到哪条、消费点（getMaterial/new/
   getClass 反射）在哪，登记表就收到哪条。未接线的实义帧脚本（farmui1
   全族、farmui2 wild 系与 farmui2_fla 内部件、farmui_full 的
   AddAnimation/lock_mc_46、Fertilizer CursorTool2x）不预登记，
   登记了也没人查表；符号立项时随符号补。**例外一（#249，见上节）**：
   清查提取有权威数据钉门（fixture + 红测）的族走登记先行，接线仍随
   符号立项。**例外二 help.swf（#65 已完）**：
   6 类方法体是翻页状态机 + 按钮转发，不是本表的原语形态可表达——走
   **翻译类 + 显式接线**的路：`src/help0316_fla/` 1:1 翻译，
   `shim/HelpGuideWiring.attach`（LocalSwfLoader.attachContent 按
   libraryId=="help" 调）先五页 frame1 再根 frame1，不经本登记表。后面
   再遇到「整类 ABC 都要行为」的库照此分派：原语够用进表、整类翻译走
   接线胶水。**例外三 diy/213.swf（#459）**：装饰全族帧级动作面清查
   （gen_decor_libs.py audit_frame_scripts，729 件）DoABC 命中仅两件——
   diy/45 是五 op 空壳构造器（空体无行为可补，不登记），diy/213 文档类
   frame1 是 bg_mc/mask_mc 的 cacheAsBitmap+mask 配对（位图遮罩）。行为
   本身是三行属性写、不是「整类状态机」，但登记表原语通道（侧表/
   childOf 文本/跳转/监听一族）**没有声明存取器属性写形态**——mask/
   cacheAsBitmap 是 openfl 的声明存取器，补原语得扩 FrameScriptAction
   枚举，而 test/shim/PastureFrameScriptCompensationTest.hx 对该枚举做
   穷尽式 switch（值位），扩枚举即编译红，test/ 对 implement 是
   append-only 不可改——死锁。走 `shim/Diy213MaskWiring.attach`
   （LocalSwfLoader.attachContent 按 libraryId=="diy_213" 调，与 help
   同位、同先于 Loader_onComplete 的量测）接线胶水路。再遇到「行为小
   但原语形态不适配」的件照此分派：能进表进表、进不去走接线胶水，
   别为单件扩枚举撞 append-only 测试。
4. **登记表钉死**：红测门（删表行必红）覆盖两块——issue 点名两例
   （FrameScriptCompensationTest）与牧场 1622 行
   （PastureFrameScriptCompensationTest，write-tests #249 已升格）。
   批次 2 靠行内注释 + 清查报告钉出处；write-tests 轮动到时照 #249
   形态升格为期望值断言（出处写在期望值上方注释，CLAUDE.md 测试规则）。
   implement 阶段
   对 `test/TestMain.hx` 有纯插入注册窄门（#202，2026-12-08）：只允许
   插入形状为 `^\t\trunner\.addCase\(new [A-Za-z_][A-Za-z0-9_.]*\(\)\);$`
   的注册行（`//` 注释行与空行自动放行）；删行、改行或插入不合形状的
   行照旧整单驳回，其余 test/** 既有文件仍 append-only。#58 attempt-1
   被该门整单驳回（2026-11-25）是豁免落地前的旧状态，事故与教训本身
   仍为真。

## 分工（别踩别人的田）

- **#56（T3 时间轴门禁）**：只推得出「脚本在哪些帧」（scriptFrames
  镜像），不管方法体内容与 src 补偿。
- **#57（T2 渲染对拍）**：逐资产截图与播放抽帧，管画面跑偏的发现侧。
- **本页（#58）**：方法体提取（ABC 字节码）+ src 补偿登记表 + 接线。

## 关键行为细节（补偿写法前先核对）

- **动态属性类原语（`SetText` 读 / `InitSelfProp` 写）的读写必须同通道**
  （#249 review-impl 驳回点）：原版 frameN 体里 `this.<prop>` 是**一条**
  属性，端口里它落在哪条通道取决于符号宿主——有 Haxe 镜像类 → 声明字段
  （farmui_full `MaoPaoFlag.talkInfo` → `src/MaoPaoFlag.hx:18`，消费方写真
  字段：LandTalkTip.hx:65 `Reflect.setField` 形），纯素材剪辑 → ClipProps
  侧表（wild_ui_v_10 `WildMaoPaoFlag`，消费方写面 wild
  `FarmStage.hx:205` 同侧表，原文 ToolScene_v_24/scripts/wild/com/Shell/
  stage/FarmStage.as:179）。补偿原语写读各挑一条通道（曾发生：InitSelfProp
  写侧表、SetText 只读 childOf）即静默断链：帧间往还恒 null、画面印字面
  "null" 而不是气泡文本，且查表门（fixture 逐行匹配）全绿发现不了——
  它只钉「登记了什么」。SetText 的读法：先查侧表键在则读侧表、缺则回
  `As3.childOf`；两通道按端口纪律互斥（有真声明字段时不用侧表，
  GrassCutter.hx:41 PORT-NOTE），任一实例只有一条真通道，farm 分支不受
  优先序影响。执行通道的红测：`test/shim/FrameScriptCompensationChannelTest`
  （驱动 `run()` 跑真登记行——`run` 因此自 #249 起对单测公开）。
- `gotoAndStop(N)` / `gotoAndPlay(标签)` 在帧脚本或其闭包里跳帧后，
  openfl `Timeline.__goto` 会评估目标帧**自己的**帧脚本（含再挂监听）
  ——与 Flash 进帧即跑帧脚本同序。PackageTab 的页签帧脚本每进帧重挂按钮
  CLICK（闭包每次重建、监听器累积）是**原版行为**，补偿照抄不「优化」。
- 帧标签（"loop"/"GiftMove"）在 swf 的 FrameLabel tag，`dump_swf.php` 可
  证；`gotoAndPlay(标签)` 标签不存在时 openfl 抛 ArgumentError——登记
  前先 dump 一下。
- 帧脚本执行时该帧的子件已实例化（`__evaluateFrameScripts` 先
  `__updateSymbol` 再跑脚本），`As3.childOf` 取得到 PlaceObject 命名的
  具名子件（infoTxt/btnTool）。
