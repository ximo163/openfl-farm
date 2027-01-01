# 装饰/DIY（decorate_v_0 功能 swf：module.decorate）

DIY 装饰编辑窗（我的装饰：激活/取消、告示牌、插件页签位）。#38 整片翻译，
`decompiled decorate_v_0/scripts/`，9 类见 `spec/modules/farm-decorate-ui.json`；
模块壳 ModuleDecorate 是 main3 侧翻译（issue #29），反射接入点在
`ModuleDecorate.onModuleLoadSuccess`。

## 拉起链与 DCE 锚

ModuleDecorate 经 `loadLater([Consts.MSG_SHOW_DIY], null)` 延迟装载 →
Module.onLoadModuleFile → RSLManager.requestFile（nc_main.php:17 moduleList
"Decorate Module" → `module/ui/decorate_v_0.swf`，LocalSwfLoader 按文件名
映射库名 `decorate_v_0`）→ onModuleLoadSuccess →
`Utils.getClass("module.decorate.DecorateController")` → `Type.createInstance`
+ `.module = this` + `.initialze()`（反射字符串一字不差）。

- `module.decorate.DecorateController` 编译期零引用——`SymbolClass.dceAnchor`
  的 #38 段锚住（LandTile 先例）；View/Model/widgets 经控制器可达，不入表。
  eval 无锚（表 `#if !eval`）：ModuleDecorateTest 以 getClass 恒 null 为前提。
- swf 本体无视觉符号（SymbolClass 只有 frame0 文档类 DecorateWrapper，
  9 类全是 scripts）：库声明是「原 swf 随包保留 + 加载链对账」，无符号 shim。
- app 三入口（MSG_SHOW_DIY 的 data）：null → 开窗 + loadItems；
  `openBillBoard == true` → 开窗 + loadBoards + switchTab(1)；`plugin_tab`
  存在 → 开窗 + switchTabByName（按页签文字找 Button）。
- `module/ui/main/decorate_v_0.swf` 是同文件另一份拷贝（md5 相同），moduleList
  引的是**非 main** 那份（spec notes），入库也只入后者。

## 类与职责

- `DecorateController`：装配 + `NOTIFY_REFRESH_MAINSCENE` →
  `MSG_REFRESH_SCENE` 转发（刷主场景背景）+ `DATA_DECORATE_RELOAD_FLAG`
  置脏。view/model 访问器自持（base Controller 的 m_view/m_model 是
  Dynamic）。
- `DecorateModel`：协议状态机（见下）。EVENT_*/NOTIFY_* 原文 internal 译
  private，同包消费方（Controller/View）类级 `@:access`。
- `DecorateView`：BaseWindow 400×420，TabBar 两页签（装饰/告示牌，高 24，
  y=30，宽 WIDTH-2）+ PluginManager 第三页签挂点（页签 2 时窗高 -100、
  `PluginManager.onTabSwitched`——#38 补的 no-op stub）。条目点击分流：
  狗（id > 80000 且已装备且狗未饿）先弹「隐藏狗」确认框（380×270）；默认
  背景（id == -1）已装备时点击直接吞掉；其余 selectDecorate。
- `widgets/DecorsPage`：两 Canvas 分区（当前装饰 y=65 h=80 装
  DecorHeadRenderItem / 已购买 y=188 h=160 装 DecorRenderItem；宽 param2-4、
  滚动全关）。**不用 TileList**——onCreateTile 只把基类懒建的 _tile 摘掉。
  arrangeItems 按类型分列（x=20/90/160/230/300，y 起 12 步进 60+15），尾上
  无条件 `validateNow()`（两次 arrange 各一记，含当前区那次——原文如此）。
  initCurrentDivChildCache 的换装缓存有「_loc5_（下标）> _loc7_（子件数）
  比大小」的怪逻辑，照抄。
- `widgets/BoardsPage`：TileList（100×100 格、paddingH 8、x=25 y=21、宽
  -30 高 -85、横向滚动关）。`_sumPrice:PropertyText` 是从仓库页复制的死
  字段（声明后从未赋值，原版如此）。changeBoard 遇首个非 BoardRenderItem
  条目是 `break` 不是 continue（原文如此）。
- `widgets/DecorRenderItem/DecorHeadRenderItem`：60×60（ItemBorder 底 +
  遮罩），「已装饰」/「点击装饰」角标（Verdana 12 / 13369344 / 居中 +
  辉光）。Head 版角标可见性与 setContent 反灰参**与基类相反**（原文复用
  反着用）；狗类 itemId 走 `- 80000` 硬编码（原文如此，不是
  DECOR_DOG_BASE_ID 常量）。
- `widgets/BoardRenderItem`：100×100（ItemBg 底），DECOR_BILLBOARD.toString()
  通道 + loadBillBoard/showLoading。

## 协议与数据

- 装载：`CMD_GET_DIY_ITEMS 38`（mod=item act=getUserItems）→
  DecorateItemsParser 把 current 拆组 0、items 拆组 1
  （`Dictionary<Int, Array<DecorateItem>>`）。空回包清空全表置 null。
- 激活/取消：`CMD_ACTIVE_DECORATE 86` / `CMD_DEACTIVE_DECORATE 87`
  （item.activeItem/deactiveItem），selectDecorate 按 `_status` 分流、
  selectBoard 按 `myBoardID` 分流（type=1）；`m_requesting` 单飞闩，
  resetLoadingFlags 由 ModuleDecorate.onNetRequestStopped 复位。
- 告示牌：loadBoards 读 `Settings.getBillBoardData()`（boards 配置）
  **原地 reverse——会改配置数组本身，原版如此**，再按 myBoardID 标
  status。
- 回填：ctor 尾 `setMyDecorate(Session.sceneDecorates)`：槽 "9" →
  myBoardID、槽 "8" → myDogID = 80000 + itemId（DECOR_DOG_BASE_ID）。
- 时序怪癖（DecorateModelTest pin 过）：onDataLoadSuccess 里 myDogID
  setter 在组表重灌**前**触发——旧表每键一记 DataChanged{index:0} 先出、
  再 LOADING{show:false}/LOADED{index:0}；重载（旧表非空）因此多两记
  DataChanged，首次装载没有（表空零圈）。

## 语义坑（本片）

- `code == "1"`（协议 code 是 int）→ As3.eqString；`as int` → intOf；
  `data == "reload"` → eqString；`openBillBoard == true` → floatOf == 1。
- for-in/for-each 遍历 null Dictionary/组 → AS3 零圈，判空跳过（本片五处：
  onDeSelectDecorateSuccess/setDefaultBackground/set_myDogID/
  onDataLoadSuccess/onSelectDecorateSuccess）。
- openfl Dictionary（9.5.2）无 keys()：`for (k in dict)` 即键遍历
  （FishMCPoolObjectMgr 先例）。
- instance const WIDTH/HEIGHT → static final，访问去掉 this.。
- `super.data` 读 → `super.get_data()`（water 先例）；`_loc9_.data = _loc4_`
  这类 typed 接收者的 (get,set) 属性写不是 Dynamic 裸写，照写。
- `TextField.filters = Style.getTextGlowFilter()`（Array<Dynamic>）要
  `cast`（ToolItem 先例）。
- 语言表把「农场装饰」映射成「装饰」：标题照 `Reflect.field(Language.L,
  "农场装饰")` 取（取到什么显示什么，原版即如此）。
- WindowControl.open 仍是窗口片 stub：onShowDecorate 的 openBillBoard 路径
  `switchTab(1)` 假定开窗即 init（原版同样假设）——窗未初始化时 m_tabNav
  为 null 会崩，与原版等价，不是要修的 bug（窗口片接手时自然消解）。
- scan_dyn_writes 报的 DecorateModel 四条 `_status` 写：typed 接收者
  （`Array<DecorateItem>` 循环变量直接字段写），cast 生产链让扫描器把组表
  当 Array<Dynamic>——误报，无需分流（`-dce full` codegen 核实是直接
  赋值，不走反射）。

## 测试

- `test/module/decorate/DecorateModelTest.hx`（write-tests 已批）：协议
  状态机全 pin（ctor 默认、setMyDecorate 槽位映射、装载门闩、上文时序
  怪癖、boardArray 重标、selectBoard/selectDecorate 单飞与成败回包事件）。
- `test/module/decorate/ModuleDecorateTest.hx`：壳行为 + eval getClass
  恒 null 前提。

## 装饰素材入库（issue #459：734 件配置引用全量打包）

装饰**素材**（区别于本页上面的 decorate_v_0 编辑窗模块）的消费链：
`BackgroundModel.buildDecor`（BackgroundModel.as:174-218）逐槽调
`GetCropID.idToDiyUrl2`（:81-108）——item_info 条目 asset_id.m 经 assets
表解出 `$url/module/ui/farm/diy/<n>.swf` 整条 URL，经 RSLLoader 组加载
**整个 swf 的根时间轴**（不逐符号取件——无 shim/dceAnchor 义务，
issue #459「装饰是整个 swf 根时间轴，不需要逐个写符号类」）。#459 前只
打包了 4 件（diy/1-4），买/预览其余装饰画面不变（issue 现象本体）。

- **入库域 = nc_data.php item_info 各条 asset_id.m**（不是目录枚举：
  目录里另有 30 件孤儿 swf 无消费点，打包白占转换时间）。734 件去重集
  的提取逻辑在生成器（Python）与对账门（Haxe）里**独立实现两份**——
  对账的意义就是两份独立推导必须得出同一结论。
- **生成器 `tools/gen_decor_libs.py`**（幂等）：libraries.xml 声明
  + legacy-assets.txt 行两件套（无 shim 件套）；库 id `diy_<n>`。装饰块
  canonicalize 到 libraries.xml 最前、块内重件（59/1/74/16/49）先转——
  声明顺序 = 串行转换顺序（堆劣化）= microbuild 并行派单顺序，预算面
  见下；diy_1..diy_4 留在 V2/启动链叙事组原位（注释指涉对象）。内置
  audit_frame_scripts 帧级动作面走查（tag 流计 DoABC/DoAction/DoInitAction
  + ShowFrame），命中即红字列出让 agent 按 frame-scripts.md 裁决。
- **库 id 消歧**：裸数字文件名与 module/ui/flower/（20 件同为纯数字）撞库
  ——board_ 先例目录前缀消歧，装饰加 `diy_` 前缀（旧四件 id="1".."4"
  同批**改名** diy_1..diy_4——并存是撞库温床，issue 原文「同步改……
  现有的 4 个 id」）。映射侧 `LocalSwfLoader.libraryIdForUrl` 的 diy 特判
  必须排在 board 特判**后**（diy/board/ 同含 diy/ 段，次序反了看板错配
  diy_1）。flower 不加前缀（issue 只授权装饰让出裸数字号段）。
- **豁免五件**（对账门 `test/DecorAssetReconcileTest.hx` EXEMPTIONS 与
  生成器同集，计数钉 5——扩豁免必须重写钉并附逐件转换实证）：
  missing 627/669（部署包无文件，原版同样 404）、corrupt 265（zlib
  adler32 坏）、pipeline 62/64（内嵌 JPEG 无 SOF/SOS，exporter JPEG3
  分支崩 Invalid field access width——haxelib swf 3.4.0 只读不可修）。
  **diy/59 不是豁免件**：转换病型慢（CPU 实测 458s≈7.6 分钟，write-tests
  不限时 388s 同量级）但可转换，「不要自行只打包一部分」禁止摘件；
  构建时间预算问题走 issue 明文保留的 BLOCKED 出口，不走豁免。
  **预算面（2026-12-31 implement visit 2 复核，推翻 visit 1 BLOCKED）**：
  #518（main 已合）把 CI 转换改并行 + zip 级 sha1 缓存，main 绿跑实测
  全 job 中 T2/T3 双闸 ~23min 才是固定成本大头，转换缓存命中后构建步
  9.5min；装饰首跑只有 729 件新 zip 要转（并行 ~7min 量级），入库后
  零边际成本，web-build 估 35min 量级远未撞 60min。串行退路（分支未
  合 main 的旧 workflow）靠「装饰块移 libraries.xml 最前 + 重件先转」
  （生成器 canonicalize 幂等维护）把增量压到 intrinsic ~12min，全 job
  估 ~50min 紧但能过——visit 1 的取消是外部取消（非 60min 超时），
  BLOCKED 前提不成立（证据与逐口径推导详见 architecture/assets.md
  装饰族节）。
- **对账门 `test/DecorAssetReconcileTest.hx`**（#459 write-tests）五条
  不变式：提取锚 734、声明/清单逐件在册且每路径恰一条、豁免精确
  （missing 集合 == 部署包缺失集合）、库 id 全局唯一。
  `test/shim/LocalSwfLoaderIdTest.hx` 钉消歧映射：diy_ 前缀、装饰/看板/
  鲜花三族同号互异、board/snd1/snd2 现有映射不变。
- **diy/213 帧脚本接线**：全族 729 件里仅两件带 DoABC——diy/45 是
  五 op 空壳（空体不补），diy/213 文档类 1_fla.MainTimeline frame1 是
  bg_mc/mask_mc 的 cacheAsBitmap+mask 配对（位图遮罩）。走
  `shim/Diy213MaskWiring` 接线胶水路（help.swf 先例，LocalSwfLoader.
  attachContent 按 libraryId=="diy_213" 挂载），不进 FrameScriptCompensation
  登记表——登记表原语没有声明存取器属性写形态，扩枚举会破
  PastureFrameScriptCompensationTest 对 FrameScriptAction 的穷尽式
  switch（该测试 append-only 不可改，lessons 有专条）。
- **看板（diy/board/）不在本族**：boards 段配置（nc_data.php:5974-6014）
  35 条，部署目录 34 件 swf，#459 只打包了 board/1.swf——同型缺口由
  #509 收口（见下节）。

## 告示牌素材入库与 loadBillBoard 本地化（issue #509）

#459 只修装饰页素材、明文不含告示牌；本单补看板族全件 + 修「告示牌页
格子全空白」的加载方式洞。

- **素材来源**：`nc_data.php <boards>` 段（:5974-6014）35 条，各条
  `asset_id` 是**字符串直键**（不嵌套 m/s，与 item_info 不同型）经
  assets 表解出 `$url/module/ui/farm/diy/board/<n>.swf`。两条消费链同
  一 URL（`GetCropID.idToBoardUrl`，GetCropID.as:739-772）：告示牌页
  格子 `BoardRenderItem` → `MaterialProxy.loadBillBoard`；农场左侧木牌
  `BackgroundModel` 的 DECOR_BILLBOARD 分支。入库域 = 配置引用集
  （不是目录枚举；目录另有 20 件 .png 小图非本族 swf 义务），
  生成器 `tools/gen_board_libs.py`（幂等只补差集，#459 gen_decor_libs
  同款；豁免/提取域不同故另立脚本），libraries.xml 的 issue #509 组
  在 board_1（issue #8 叙事组）之后、legacy-assets.txt 末组注释，
  两文件同 commit。
- **`loadBillBoard` 本地化**（MaterialProxy.hx:225）：
  `new Loader()` → `new LocalSwfLoader()`，标 `// PORT-NOTE(load-swf)`
  （WaterPool/NPCView 先例）；94×94 居中、`_loaded`、`hideLoading`
  顺序逐句照原文。**完成回调只碰捕获的 `ld`、不读 `this.childObjcet`**：
  原版闭包读字段的形态在 Flash 网络时序下无害（COMPLETE 晚于格子换装，
  childObjcet 恒指自己），LocalSwfLoader 的 COMPLETE 推迟到下一帧
  （#470），推迟窗内格子被 TileList 复用换牌/清格子时字段已是后一只
  或 null——读字段会改到别的牌子 / null deref（issue #509 注意事项
  明文要求回调不落到别的牌子上）。直排捕获式与守卫式皆可（测试只钉
  可见结果，`_loaded` 不钉）；取捕获式：换牌时 `_loaded`/`hideLoading`
  的时序与原版逐点一致。**别的 LocalSwfLoader 调用方译 COMPLETE 闭包
  时同样警惕**：闭包里读的可变实例字段都可能被推迟窗换掉，捕获自己的
  loader/参数最稳。
- **对账门** `test/BoardAssetReconcileTest.hx` 四不变式：提取锚 35、
  声明（id == libraryIdForUrl 同条公式、每路径恰一条、豁免件不得声明）、
  同步清单精确行、豁免精确（部署包缺失集 == missing 豁免集、计数钉 1）。
  `test/shim/LocalSwfLoaderBoardIdTest.hx` 钉映射（恒绿）：
  `diy/board/5.swf` → `board_5`、与 `diy/5.swf` 互异、90020/90473 号段。
  `test/common/view/MaterialProxyBillBoardTest.hx` 钉行为（走本地库、
  94×94 居中、回调内 hideLoading、换牌显后一个、移除格零伤害——
  `libraryLoader` 注入缝 + `pumpDeferred` 显式泵，#470 同款驱动）。
- **豁免恰 1 件**：`board/90019.swf`（missing）——boards 90019（:5995）
  → asset 4227（:2293），部署包无文件，原版这一格同样 404 没有图
  （零保真债）。扩豁免必须重写对账门计数钉并附逐件普查证据
  （write-tests 已做同口径普查：swf_code_audit 零 LEAK、zlib 全过、
  34 件转换全过——豁免域恰为部署缺失集，别无借口件）。

