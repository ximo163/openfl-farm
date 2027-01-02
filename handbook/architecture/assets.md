# 资产声明与本地化加载

原版 swf 资产的入库与加载机制。

- **同步**：`assets/legacy-assets.txt` 一行一个 `legacy/deploy/QFarmFlash/`
  相对路径 → `scripts/sync-legacy-assets.sh` 拷到 `assets/legacy/` 下同样
  相对路径（生成物不入库；流水线在每次 agent 运行后自动同步）。**不手拷
  文件、不改资产内容**，只改清单。
- **声明**：根目录 `libraries.xml` 一行一库（`<library path id/>`），id =
  swf 文件名去 `.swf`，`Assets.getMovieClip("<id>:符号名")` 取符号。
  **必须和 legacy-assets.txt 同 commit 改**——只改 libraries.xml 不同步
  清单时构建打 Warning「Could not find library file」继续出产物（#8 实测，
  并非 CLAUDE.md 说的直接红），运行期库为空。`Project.xml` 本体由人管，
  只通过 include 合并 libraries.xml。
  **入库当轮还要补采 T2 渲染基线**：`node tools/RenderGate.mjs
  --update-baseline --only <新资产子串>` 并入库
  `tools/render-baseline.json` 的 diff——漏跑 = CI web-build 红在「缺
  基线」（#89、#124 两次 attempt 1 都踩过，lessons 有专条；拍点/基线
  语义见 [render-gate.md](render-gate.md)「全清单现状」节）。收工前
  `bash tools/ci-gates.sh` 本地全量过一遍直接预告 CI 红绿。
- **场景窗口请求的 module swf 逐项入库**：翻译把加载链接通后，凡是启动/
  场景窗口内会 `Loader.load` 的 module swf 都必须入库（uid=1 快照数据实际
  触发的集合），缺一个 = html5 运行期对未声明库 404 → CI web-smoke
  console.error FAIL。表格式门三个（新窗口接入新 URL 时照式加条目，别等
  CI）：`test/StartupModuleLibrariesTest.hx`（#7 启动窗口）、
  `test/SceneDecorLibrariesTest.hx`（#8 场景装饰窗口）与
  `test/CropLifecycleLibrariesTest.hx`（#8 作物生命周期 + 看板窗口），
  三门现均注册在 TestMain 里跑批（后两门注册前曾靠 CI web-smoke 的
  404 计数兜底、各用 /tmp 侧 harness 对当前树跑过全绿，见 lessons 的
  append-only 条目）。implement 阶段对 test/ 既有文件 append-only；
  其中 `test/TestMain.hx` 有纯插入注册窄门（#202，2026-12-08）——只
  允许插入形状为 `^\t\trunner\.addCase\(new [A-Za-z_][A-Za-z0-9_.]*\(\)\);$`
  的注册行，`//` 注释行与空行自动放行，删行、改行或插入不合形状的行
  照旧整单驳回；其余 test/** 既有文件不变（仍 append-only）。
  作物窗口的数据链
  从 farmlandstatus 字母协议起读（a=作物号，b=cropStatus——见 lessons 的
  字母协议条目），别按字母猜。
- **加载**：原版运行期网络加载的库**不** `preload`（只有 V1 探路样本
  preload="true"——其中 Crop_1056_3 是零消费点孤儿，#212 已移除；
  FDog100_v_1 于 #301 去 preload 归一入狗族（原版按需网络加载），preload
  样本剩 a6291_1/shop_v_7 两个）；代码里的 `Loader.load(远端URL)` 只在加载器类里换成
  `src/shim/LocalSwfLoader.hx`（`libraryIdForUrl` 按 URL 尾段映射库名），
  其余代码保持原调用形态。文件名做库名的约定遇**同名文件撞库**时（已发生：
  `diy/board/1.swf` vs `diy/1.swf`，nc_data.php:2260/:51）以目录前缀消歧
  （LocalSwfLoader 的 diy/board/ 特判 → 库名 `board_1`，libraries.xml 同款
  id）——撞库不 404、槽位装错图，CI 冒烟拦不住，新撞库照式扩特判 +
  CropLifecycleLibrariesTest 那样的消歧断言。onComplete 把字段补齐 + 显示
  挂载 + COMPLETE 派发整体交给 openfl 原生完成路径 `Loader_onComplete`
  （`@:access` 调私有成员）。不能在子类里照抄原生路径的
  `super.addChildAt(content, 0)`：super 只上溯一层，从本子类调命中的是
  Loader 自己的 #2069 覆写（#21 attempt 2 的 CI web-smoke 红在这，细节
  见 lessons #21 的 super 条目）。help.swf 引导是首个把 **loader 本身**
  addChild 的调用方，不挂内容就整屏空白（#21）；只读字段的调用方
  （RSLManager 等）不受挂载影响。
- **完成通知绝不早于 load() 返回**（#470，Flash `Loader.load()` 约定的
  shim 侧复原）：素材已预载/已被别处载入时，`Assets.loadLibrary` 返回的
  Future 已完成，lime `Future.onComplete` 注册即同步回调——完成处理会抢在
  `load()` 返回之前，调用方在 `requestFile` 返回后才记的状态全部丢在后面
  （Module.onLoadModuleFile 的 `_loadEvent`：首击丢失、`_loading` 卡死，
  重开后第一次点商店没反应）。LocalSwfLoader 把「load() 库分支执行期间
  到达的完成/失败通知」全部推迟到**下一帧**执行（stage 一次性 ENTER_FRAME
  泵，`#if !eval`；eval 单测走 `pumpDeferred()` 显式泵）；异步到达的（未
  预载素材的正常路径）就地执行、不额外推迟。**新调用方照 Flash 语义写**
  （监听先挂、content 只在 COMPLETE 里读）即可；「load() 之后马上有结果」
  不可依赖——WaterGrayOpen 那种 load() 之后才挂 COMPLETE 监听的形态在
  原版靠网络异步成立，修复前对已载入素材会整段丢失（监听挂上时 COMPLETE
  已发完）。**完成回调里也别读会被推迟窗换掉的可变实例字段**：回调晚于
  load() 整整一帧，这帧里调用方状态可能已被换（MaterialProxy.childObjcet
  ——格子被 TileList 复用换牌/清格子后，回调照原版闭包读字段就改到后一只
  或 null deref；#509 loadBillBoard 先例：捕获自己的 loader，详见
  [decorate.md](decorate.md) 告示牌节）。
- **全量 html5 资产构建走微批工具**（#304，`python3 tools/microbuild.py`）：
  `haxelib run openfl build` 的冷资产转换在单 neko 进程里按资产累积内存
  （全量实测 8.7GB+swap 颠簸，8GB 容器顶死；generateClasses 每库滞留
  ~4-5MB 是主凶，lessons 2026-12-19/#302 rerun 条）且被杀即全重来。
  工具把转换拆出构建：每 swf 一个独立短命 neko 进程、产物原子落位 +
  三关校验 + swf sha1 登记，重跑只补差集（kill/中断后零坏件），mtime
  失效但字节未变的 zip touch 复温（秒级）替代重转。全量转换完成后构建
  按 mtime 缓存命中、内嵌转换零工作量（swf/3,4,0 Tools.hx:1023-1041
  判据：zip.mtime 同时晚于源 swf 与 run.n）。**动了 legacy-assets.txt
  的任务本地验证构建前先跑它**，别裸 `openfl build` 撞冷磨。用法细节
  在工具文件头注释；后台长跑姿势见 lessons 2026-12-19 微批条。
  **超时口径（#459，2026-12-31）**：手工跑必须带 `--timeout 1200`——
  默认 300s 盖不住 diy/59 的本征 388-458s（转换病型最慢件），默认参数下
  它每次超时按腐蚀轮白转 4 次、永远出不了差集（lessons 2026-12-31 补条；
  CI 的 scripts/convert-swf.sh 已是 1200 同值）。
  **构建互斥（#359）**：microbuild 的 mutating 形全程持
  `tools/buildmutex.py` 锁（`export/html5/.build-mutex`，pid+starttime
  双锚陈锁自愈），扫描门（scan_dyn_access/scan_cpp_typer）自拉构建与
  另一 microbuild 会等/拒跑而不是并发腐蚀 obj/libraries/*.zip（lessons
  2026-12-23 #322 条实证的事前互斥化）；--scan/--dry-run 纯读形不入锁。
  锁竞争拒跑时按报错指引等持锁方收工；`--lock-timeout` 调等待上限
  （默认 1800s）。
- **SymbolClass 符号 shim**（`src/shim/SymbolClass.hx` + 各同名类）：原版
  swf 的 SymbolClass 把导出符号绑到同名 AS3 类，视图 `new Farmland_Lite()`
  直构带时间轴；openfl 只有 `Assets.getMovieClip` 实例化才挂时间轴。同
  名 Haxe 类（`@:keep`）构造器里补 `SymbolClass.bind(this, 库id, 符号名)`
  挂回。**绑定的符号可能带帧脚本**（原类构造器 addFrameScript 登记的
  frameN 方法体——stop/gotoAndPlay/自摘/挂监听一族，本地化管线不生效）：
  新符号 shim 建完先按 [frame-scripts.md](frame-scripts.md) 的登记纪律
  跑清查、按需进 `shim/FrameScriptCompensation` 登记表（接线在
  SymbolClass.attach 里，符号侧零额外代码）。**三个登记义务**：① 新符号 shim 必须同步加进
  `SymbolClass.dceAnchor` 数组（仅生产目标，`#if !eval`）——零引用的
  `@:keep` 类不进 `-dce full` 产物（见 lessons）；生长档族是例外——族锚
  分块进 `DceAnchorCropStage*.hx`（见下节，#215），别往单数组里并；
  ② 符号名小写开头的
  （如 canPickIcon）类名大写 + `@:native("原名")` 回键——**仅限「代码
  直构/getMaterial 直查符号」的消费形态**；若符号是被**时间轴放置**、由
  库实例化（AnimateSpriteSymbol.__createObject 经
  SymbolUtils.formatClassName 把类名段首字母大写再 resolveClass），则
  不加 @:native 才对——加了注册成小写原名、resolveClass 落 null、库静默
  回退裸 MovieClip（help 的 5 个页类，#65 探针实证，详见 lessons）；
  ③ 库**首次**拉起
  是异步窗口，构造器返回后立即对符号**子件**的写（显隐/定位）会被吞
  （时间轴还没挂上）——一律经 `SymbolClass.afterAttach(target, fn)`
  登记、attach 后重放（已挂上则立即执行）；写实例自身属性（name/
  cacheAsBitmap）不受影响。先例：Crop.onCropLoaded 的 step1/2/3 显隐
  （#8 review round 1，见 lessons）。④ **DefineButton2 符号的 shim 基类是
  SimpleButton**（#9）：tag 是 DefineButton2（按钮符号——
  AnimateButtonSymbol.__constructor 往实例写 downState/hitTestState/
  overState/upState 四态）的导出符号，同名 Haxe 类必须 `extends
  SimpleButton` + `SymbolClass.bindButton(this, 库id, 符号名)`；MovieClip
  基类在 js 上炸 `set_downState is not a function`（#9 工具条 11 枚素材全
  如此：ToolHand/ToolHoe/… 及 ToolBoxBar/UIController 的角标按钮）。判法：
  新增符号 shim 前先用 /tmp 侧 probe 看 swf 的 DefineButton/DefineButton2
  char id 与 SymbolClass 对应关系（CWS 解压 + fps/frameCount 跳过即可），
  别按 MovieClip 惯例写完再撞运行期。bind/bindButton 共用 pending 队列
  （target 放宽到 DisplayObject；afterAttach 登记只有 MovieClip 路径会走，
  SimpleButton 恒空数组）。⑤ **位图符号（DefineBitsJPEG/Lossless 导出，
  BitmapData shim，VipL1/RequestError 四图先例）**：`SymbolClass.bindBitmap
  (this, 库id, 符号名)`，构造底全透明、库图 copyPixels 补像素；#41 起
  位图路径也有按需拉起（pendingBitmaps 队列，与 pending 合并一次
  loadLibrary——lime 的 loadLibrary 不去重并发请求，ensureLibraryLoaded
  的在途表兜着），此前「库未加载即留痕丢弃」的缺口消除。**部署包缺符号
  的**（#9：ButtonMaker 表引用的
  ButtonSuperMarket/ButtonMill1/NavigationLeftArrow/NavigationRightArrow
  全部署 swf 都不导出——main3 代码比部署包的 farmui_full 新一个版本位）：
  保空 MovieClip 垫片让 getMaterial 反射可构造、启动不炸（原版跑这份
  部署包同样 null 后 NPE），不渲染是 deviations 候选。
  ⑥ **带 DefineScalingGrid 的皮肤符号（PanelSkin/WindowBg/ButtonOrange
  等，全部库共 58 枚）由 `shim/Scale9Skin` 九宫格渲染补偿接管**（#107，
  2026-11-30）：openfl 自己的 scale9 渲染链（CanvasGraphics 顶点重映射
  + backing canvas 合成）在 BitmapData.draw 软画布通道上双重求逆、
  backing 画布按父级变换分配不含自身 scale——拉伸越大内容越缩，窗口
  底板呈空白框（issue #107 用户报告；haxelib 库不能改，方向①「置 null
  换普通拉伸」是行为偏差被否）。补偿接在 SymbolClass 绑定漏斗的三个
  attach 路径上（bindAny 早退支、attach 早退支、attach 尾部），对该
  实例幂等跑一次：scale9Grid 置 null 绕开坏链 → 素材天然尺寸整只栅格
  化 → 按 `Scale9Skin.layout()` 的九宫格**整数边界**切 9 张切片位图
  （按符号+栅格倍率 k 缓存，#229 起切/铺同源）→ 清空本体 graphics/摘
  子件 → 换反缩放宿主 Sprite（模块私有子类 Scale9Host，**单实例补偿
  状态长在宿主上**——见下 #478 条）挂切片；尺寸跟随
  由实例级 ENTER_FRAME + stage 级 RENDER priority -1000（晚于 qui
  delayCall 的 priority 0 延迟写，同帧收敛）驱动——**width/height 写后
  不是当写即重排，无帧循环的探针走 `Scale9Skin.relayoutNow(clip)`
  显式收敛**（#478 起离屏实例不挂帧监听，手动 dispatchEvent
  (ENTER_FRAME) 对离屏补偿实例不再有效）。
  **#478（2026-12-29）登记只在舞台期间存活**：#107 以来的三处全局
  登记（states/compensated 静态表 + 实例级 ENTER_FRAME 强引用）曾
  永不清理，仓库等**会重建的列表**每开一次整批格子被钉死、内存
  ~10 MB/次只涨不落（issue #478）。现在：补偿完成挂
  ADDED_TO_STAGE/REMOVED_FROM_STAGE 静态监听；上舞台才登记
  states/compensated + ENTER_FRAME 并**立即 relayout**（离屏期间改
  的宽高加回舞台第一帧就是对的，不闪旧尺寸）；下舞台三处全摘。
  重复补偿判据从 states.exists 换成形态判据（scale9Grid==null +
  唯一子件是 Scale9Host）——离屏实例不在登记簿里也能认出已补偿。
  离屏直绘消费者（TweenEffect.getSnap 快照、Scale9RenderProbe/
  Scale9PlacedProbe 探针）用 relayoutNow 显式入口。防坑细则与
  「为什么不能靠全局表」见 lessons 的 #478 条。
  #229（2026-12-14）两升级：①栅格化按设备倍率 k＝`PlayerBox.rasterScale()`
  （真机 ≈2.285，html5/桌面 860 窗口恒 1）出图、落屏反缩放 1/k——矢量
  皮肤不再 1x 栅格化后被舞台放大成低分辨率位图（真机窗口/页签发糊的
  根因）；②切点只取整一次——layout() 在 k 倍栅格空间算 4×4 整数切点，
  切片（rasterizeSlices）与落位（relayout，dst 边界＝origin±span/k）共
  用同一组边界，相邻片边对边无缝无叠（修掉背包格子十字缝/页签竖边折
  点：旧实现切点取整、落位用 slices() 未取整 dst 两套边界，非整数
  grid/bounds 素材接缝留 0.25~0.75 逻辑像素缝）；固定轴（角/边条的条
  带轴，未压缩时）恒 1.0 逐设备像素落屏（#107 ButtonOrange 圆角重采样
  教训不回归），压缩判式按取整后位图边条和（不用自然边条和——target
  落进 [l+r,(span0+span2)/k) 区间时未压缩分区会把中心片算成负宽）。
  **皮肤符号 bounds/grid 普遍非整数**——#107 类头「实查全部 bounds 为
  整数」不成立：ItemBg y=-0.5、TabSelected x=0.5、WindowBg 502.05×312.1，
  44 枚参数底表见 test/shim/Scale9SkinTest.hx 的 FARMUI_GRIDS。
  #323（2026-12-24）补回**被吸收 shape 子件的摆放矩阵**：swf 3.4.0 的
  吸收分支 copyFrom 只搬 graphics、子件的 PlaceObject2 摆放矩阵随
  removeChild 一起丢——符号里带旋转/缩放/平移摆放的皮肤（全库 census
  94 枚 scale9 符号中非恒等仅 6 枚：farmui_full char#625/629/632 滚动
  条族、Fertilizer char#82/83 化肥罐族、arborDayLv2 char#38；清单与
  矩阵值底表见 test/shim/Scale9SkinPlacedBoundsTest.hx 类头）量到的
  是未变换的子件 bounds——VScrollBarThumb 按 65×14 横条而非摆放后的
  14×65 竖条进九宫格：宽越窗（「歪」）、grid 底缘 61 越出内容高 14
  负跨度钳 0（「到不了底」）。compensateSelf 在测量前先把本体
  graphics 里残留的原始内容搬回一个带摆放矩阵的临时 Shape
  （restoreAbsorbedPlacement）——吸收是无条件 graphics.clear() 后
  copyFrom 的搬运，本体 graphics 恰好只剩被吸收子件的未变换内容，
  恢复后测量（getBounds）与栅格化（draw）自然都是摆放后形态，下游
  零改动；恒等/null 矩阵、非 Shape 首件、遮罩/不可见摆放、多帧或
  UPDATE/DESTROY 符号一概不碰（#107/#229 原路径逐字节不变）。测量
  半边的纯几何形态（raw bounds × 摆放矩阵 → AABB）钉在
  `Scale9Skin.placedChildBounds` 单测。
  目标尺寸小于边条和的收缩态（经验条低百分比，ExpBar 写 119×percent%
  的小宽度）沿 slices() 的自然坐标压缩分区：边条同
  比例缩、中心归零。护栏：子件含 MovieClip 的符号不补偿（不冻结动
  画）；无 scale9Grid 的符号（PanelCloseButton 对照）零行为改变。新
  增皮肤符号 shim 不用做任何事——漏斗自动覆盖；验证用
  `tools/Scale9RenderProbe.hx`（编译/运行命令见文件头，extent 填满
  目标 + 四角不缩放为正确重铺的判据；量拉伸态必须经恒等父级包裹
  再 draw，见 lessons #107 的 draw 变换中和条）。
  ⑦ **原类声明 FVar 成员、消费方经实例字段取件的符号（PlaneWindow 形，
  #302）必须把成员照原类镜像进 shim**：swf 3.4.0
  `AnimateTimeline.__updateInstanceFields` 在时间轴挂上后按
  `Type.getInstanceFields` × 同名子件回挂实例字段——Flash SymbolClass
  「时间轴实例名→成员变量」语义的 openfl 等价物（js 目标实例 var 同样
  出现在 getInstanceFields 里，容器 haxe 实测）。消费方
  `Reflect.field(_loc1_, "tfHrs")` 直查字段、无 getChildByName 回退
  （ValidateCodeWindow 的 `getChildByName` 消费形不受此约束），字段
  缺席即恒 null——消费点无判空直写（onPlaneLoaded :332-333
  tfHrs.text）当场 TypeError，**不存在「窗体全空白」的静默中间态**；
  「不炸」只属于库未入库的 null 支（#295 判语的原版「类取不到」等价
  路径）。镜像恢复的只是**稳态**：attach 前（首用按需拉库的 pending
  窗口）字段一样是 null，PlaneWindow 首用崩溃链（requestClass 短路
  同步回调 + 空剪辑直写 + 模态遮罩锁屏）是本单登记的已知遗留——
  lessons #302 末条 + src/PlaneWindow.hx 头注，follow-up 立项裁决。
  镜像与否由**消费方取件通道**
  决定，不是符号本身的属性——MaoPaoFlag 的 infoTxt「不落字段」先例
  成立正因为消费方走 `As3.childOf`（字段后回退 getChildByName）。
  原类 `dynamic`、消费方自造的动态字段（PlaneWindow 的 `__mask__`）
  **不要**镜像：js/html5 落实例影子字段读写成立（CI 门所在目标），
  cpp 侧 `Reflect.setField` 对无声明字段抛 Invalid field 是消费点
  翻译形态的既有缺口，另行立项不走 shim。
  **反射取用的符号必须有 shim + dceAnchor，由
  `test/shim/SymbolShimCoverageTest.hx` 把关**（#289，2026-12-21）：
  扫 src/（除 mc/wild）传给 getMaterial/getClass/getClassInstance/
  setChildObjectByMaterialName/setMaterialByName/setChildObject 的
  字符串字面量，每个名字要么有同名/@:native 同名类且在锚里，要么进
  测试内白名单带理由（拼接前缀误报/库未入库/编译期直引可达/牧场注册
  表路径出 scope）。领奖窗经验/金币图标空白（ExpIcon/GoldCardsGame
  缺 shim）与公告窗无背景（PostWindowBG）是该门防的故障形态本体——
  缺口不报错、静默空白，只有真机/画面比对看得见，机器门扫在编译前。
- 当前已入库的库和每个库的来源依据，看 `libraries.xml` 和
  `assets/legacy-assets.txt` 里的分组注释（V1/V2/V3a/V3b/V3c 只是早期
  组名，此后每个 issue 自成一组、组注释里写来源依据，不在此枚举）。
- **反射查名的素材家族全族一次建齐，别手写**（#139 种子物料链先例）：
  MaterialProxy 对 ITEM_TYPE_SEED 按 `Crop_<cId>_Seed` 反射查类——家族域
  内缺一个 id 的 shim，该 id 的种子瓦就死在「加载中」且点击被 PackItem
  守卫吞掉（lessons #37 的 requestClass 死锁条），所以半族=没修。域以
  部署包目录为权威（allcrops 的 `Crop_<id>_Seed.swf` 762 个 =
  repertory_getuserseed.php:11 背包种子 $key<2000 的完整域），生成器
  `tools/gen_seed_shims.py`（幂等可重跑、只补差集；符号名逐文件
  dump_swf.php 实测，异常导出写进对应 shim 头注释）出齐 shim +
  legacy-assets.txt 行 + libraries.xml 声明 + dceAnchor 锚四件套，对账门
  `test/SeedMaterialLibrariesTest.hx` 逐 id 核对（eval 无资源环境，测试
  走文件文本扫描不走反射）。日后别的素材家族（牧场物料等）照此模式出
  生成器+门，别手写几百个同形文件；T2 基线补采的 `--only` 子串大小写
  敏感（`_Seed.swf` 恰好全中本族、不中 fish_seed_XX 小写族）。

### 画面适配与视口重算（PlayerBox + KeyboardRestoreRuntime，#461/#533/#483）

屏幕适配的唯一落点是 `src/shim/PlayerBox.hx`（启动把逻辑视口重映射成
1024×自适应高、SHOW_ALL 铺满全屏——终态裁决与代价见该文件头；html5/桌面
860 盒子不动）。重入口两个：install 启动一次 + `remapToWindow()`（与
install 同门同公式，`viewportHeightFor` 单源）——**何时**被调全归判定核
（见下「视口重算」）。

- **键盘与全屏的关系（#533 实测口径）**：android 上沉浸式全屏不是
  Project.xml/theme 给的（BootTheme 只到 NoTitleBar），是 SDL 的
  setWindowStyle 拉起的系统 UI flags。#461 曾推断「软键盘弹出时系统整组
  撤销这些 flags 退到非全屏、收起后无人重新进入」——#533 实测证伪：键盘
  弹出、收起的全程窗口尺寸不变（2272×1080），系统报告导航栏一直隐藏
  （visible=false）；#461 的黑边只在收到**实体键盘按键**后出现（自动测试
  用 adb 发按键打字，等同实体键盘），黑边由 Claude 另行处理、不归键盘
  episode 接线。
- **恢复**：`shim.KeyboardRestoreRuntime`（判定核
  `shim.KeyboardRestoreModel` 三态机，契约钉在
  `test/shim/KeyboardRestoreModelTest.hx`）在**输入结束**时喂视口判定核的
  补算口——尺寸真变了立即补算一次 `PlayerBox.remapToWindow`（没变零产出，
  见下「视口重算」），恢复动作本身不再直接重算。
  #461 曾按上面的推断在这里加过「退出再进入全屏」两行（`window.fullscreen`
  先 false 再 true），#533 删掉：它每次执行都真的退出一次全屏——输入框
  失焦时系统状态栏露出 0.1~0.5 秒、画面顶部闪一下（模拟器六段录屏六次
  三闪），又消不掉黑边，**不要加回来**（「src/ 去注释后禁写
  .fullscreen/.displayState」的源码扫描门钉在
  `test/shim/FullscreenWriteScanTest.hx`）。两个结束信号：输入型
  TextField 失焦（返回键收键盘不走这条腿——SDL 层收的，openfl 焦点簿记
  不动，实际常由收起后的下一次点按补上）+ 窗口重获焦点（切桌面回来路径）。
  **恢复时机**：判定核防抖 300ms（连续切输入框的 out→in 对不误触发），
  注册值与理由登记在 KeyboardRestoreRuntime 类头「恢复时机」节。#461 时代
  曾配「恢复后视口重算宽限 3s」（resize 进 lime 要等下一次事件泵、常在
  判定核关门后才到）——#483 起整条宽限路径已被判定核收编（下条），想盖的
  迟到 resize 现在走 episode 外的稳定窗。
- **视口重算（#483 起平时 resize 也进覆盖，「旋转/分屏不在覆盖」的旧边界
  作废）**：`shim.ViewportRemapModel` 纯判定核（契约钉死
  `test/shim/ViewportRemapModelTest.hx`）接管 KeyboardRestoreRuntime 喂进
  来的每个 window resize，产出 Remap 动作才执行 `remapToWindow()`：
  - **何时重算**：尺寸**稳定满 STABLE_REMAP_MS＝1000ms**（注册值，issue
    原文「约 1 秒」；24fps 心跳粒度下实际到点 1000~1042ms）没再变，才按
    最后的尺寸重算恰一次；重复同尺寸通知不重置钟、尺寸没变零产出。稳定
    窗的存在理由：切桌面回来的 transient（1080→954→1080，中间 0.3~0.6
    秒，run 53036685643）一到就重算会让画面缩一下再弹回。
  - **键盘期间为什么不重算**：软键盘可能真把窗口压矮（adjustResize 机型；
    #533 实测的那台全程不变，但不可假定），期间重算＝按被压矮的窗口铺满、
    收起又弹回，画面压扁。所以 episode 内（输入型 TextField 焦点落下 →
    Restore 执行点，**不是** focusOut——防抖窗内 focusIn 会取消那次
    Restore）resize 只记账不发；episode 结束尺寸真变了立即补算恰一次——
    这口正是 #461「输入结束后按当前窗口重算」的等价物，窗口没变零产出。
  - **归因（#483 现象，run 52522446062）**：启动时系统栏还没隐藏、install
    读到 ≈954 的矮窗口、随后窗口变 1080 无人再调重算 → 底部 ≈125px 白边
    （install 一次性时代的行为；现在走稳定窗 1 秒内自动追平）。宽度同理
    不可假定固定（同一模拟器避让打孔读 2273/占满读 2400）。
- **UI 跟随（#483）**：`shim.ViewportFollowRuntime`（`#if android` 闸内，
  Main 构造接线在 KeyboardRestoreRuntime 之后）监听 stage
  `Event.RESIZE`——openfl 只在**逻辑尺寸真变了**才派发它（窗口 resize 而
  逻辑尺寸不变不派发），install/remapToWindow 走的 `__setLogicalSize`
  恰好必派发，这条通道即「视口真的变了」的精确信号。issue 点名的五件
  跟随者（工具栏/背包栏/右上角图标/弹窗居中/场景拖动范围）各自**现成的**
  定位公式重跑一遍（adjustPosition/centerPopUp/FarmLayer 宽高 +reRoll），
  公式本体零改动；已监听 RESIZE 的（FriendsView——原版自带；
  RefreshButton——自家 onStageResized）自动跟。原版 Flash 盒子钉死、舞台
  永不 resize，「建窗时读一次 stageHeight」因此无害（AS3 全树只有
  FriendsView 一处监听 RESIZE，AppStage.handleResized 是空方法）——这个
  约定在视口会重算的机器上破了，本类就是补的那条通知线。范围外（followup
  登记，类头「范围外」节）：UserChangingBar 遮罩、ToolBoxBar、Sprite
  浮件弹窗、模态遮罩、牧场同族件。
- **rasterScale 宽度面（范围外）**：CacheHiRes/Scale9Skin 的缓存按启动 k
  生成（`PlayerBox.rasterScale()` 本身现读现算会跟着变），窗口宽度真变了
  （分屏/折叠屏）只影响清晰度不影响布局——重建面按 issue 原文写成范围外
  事项（issue #483 要做什么 5）。
- **日志格式**：四行 `focusIn`/`focusOut`/`winResize`/`restore
  reason=<focusOut|windowFocus>`（`win=` 物理像素 × `stage=` 逻辑像素），
  加 `install|remap win=<W>x<H> scale=<S> stage=1024x<H>`（INFO 级，
  `ViewportRemapLog` 渲染——install 行落 PlayerBox.install 重映射生效
  路径、remap 行落 runtime 执行 Remap 处，白边归因：install 行＝启动装了
  多矮的画面、remap 行＝后来重算到多高），判读口径与行渲染单源见
  [diag-log.md](diag-log.md)「键盘与全屏行」节。全部接线 `#if android`
  闸内，html5/桌面行为零变化。

### 生长档族（#181：`Crop_<cId>_<档>`，三元组按数据推导）

作物本体素材（地里长出来的那棵）的消费通道是 `Crop.setState` 自家分支的
`requestClass(_cropName + "_" + _classStep)`（Crop.hx:108）——和种子族同
一个 requestClass 死锁机制，但**家族域不能按目录枚举**（种子族那种
「`allcrops/Crop_<id>_Seed.swf` 文件名即类名」的捷径在这里不成立）：

- **可达类名域 = nc_data.php crops 表 × asset_id 推导**。档位域
  {0,1,2,3,6}（3/4/5 折叠进 3，Crop.hx:89-93——4 档类名不可达）；0 档自家
  ⟺ m0 可解、6 档自家 ⟺ m4 可解（specialGrow 判据即 getAssetUrl(m0/m4)，
  GetCropID.hx:464-488；「列了键但 assets 表无该条目」= 无该档，cId=454
  的 m0="9712" 即此）；1/2/3 档恒自家（else 支不带 specialGrow 条件）。
  **目录有文件 ≠ 可达**：allcrops 里躺着 Crop_2_0.swf/Crop_2_4.swf，但
  cId=2 无 m0/m4，原版对它走公共分支，这两个类名永不出现——按目录生成
  就会造出原版没有的死 shim。
- **库 ≠ 类名的两种形态**：① 6 档类名配 `_4` 库（getCropUrl 的 6→4 折叠，
  GetCropID.hx:161-162——`Crop_1_6` 绑 `Crop_1_4` 库的先例形态，全族 247
  条 6 档都如此）；② asset_id 缺 m1/m2/m3 的作物 URL 回退公共库
  `Crop_1_<n>.swf`（nc_addon.php:94-95）——公共库导出的是公共类名，这
  27 条回退条目全部落进异常清单（见下），不建 shim。
- **异常清单**：dump_swf.php 逐库实测导出，找不到与类名同名符号的条目
  **不编**（原版 Flash 同样拿不到类，按实际导出名编绑 = fish_10 教训）。
  首跑 34 条四类：换名导出（Crop_1011_0.swf 实导 Crop_1009_0）、公共回退
  （cId=120/2001-2008 的 27 条）、asset 悬空（8615/8180/8181/8182 指向不
  存在的 swf——262/570/567/572 各 m3）、库零导出（Crop_566_3/577_3 在
  swf-code-baseline.json 登记为部署包内损坏、zlib 解压失败，原版同样读
  不了）。清单全文在生成器输出与 test/CropStageLibrariesTest.hx 的
  ANOMALIES 注释（两者须一致，门里有自洽断言）。
- 生成器 `tools/gen_crop_stage_shims.py`（#139 同模式：幂等只补差集，
  四件套同发；手写先行件 Crop_1_0/Crop_1_6/Crop_2_1/2/3 保留不覆盖只对账），
  对账门 `test/CropStageLibrariesTest.hx`（推导规则在测试里重写了一份
  Haxe 版——生成器改推导规则必须两边同步）。
- **族锚分块（#215，2026-12-10）**：生长档族的 dce 锚**不进**
  `SymbolClass.dceAnchor` 单数组——全族并进后该数组锚 3918 个类引用，
  SymbolClass.cpp 成为巨型 TU，NDK clang-17 编 ~60s 后确定性段错误
  （android CI 红；1138 条时代 green，实证阈值在两者之间）。族锚 2785
  条（非异常 2783 + 公共分支 Crop_1_0/Crop_1_6）按类名序拆进
  `src/shim/DceAnchorCropStage*.hx` 分块锚类，**每块 ≤800、块满另开**
  （生成器自动管：补差集进尾块、开新块时同步在 SymbolClass.bindAny 的
  合并循环补 `entries()` 引用）；链同形分层：bindAny（启动链必达）→
  块类.entries() → 族内 shim（各自 @:keep）——锚数组字面量放在被调用
  的静态方法体内才保证不进 dce full 产物。种子族与其余 1133 条锚留
  SymbolClass 原位（gen_seed_shims.py 的单数组机制不变）。

### 看门狗矢量符号双族（#301：`FDog<num>`/`Dog<num>` 双档按配置链推导）

狗素材族是**双符号族**：同一狗号两件 swf——场景矢量档（反射键
`FDog<num>`，DogRender.hx:62 `RSLManager.getMaterial("FDog" + this._id)`，
NPC 位看门狗）与小店立绘档（反射键 `Dog<num>`，MaterialProxy.hx:157
ITEM_TYPE_DOG 支 `requestClass` 的类名；该支的 URL 键仍是 `"FDog"+id`、
`GetCropID.idToDogUrl` 按 asset_id.s 取）。两条链都经 ApplicationDomain→
Type.resolveClass 反射：shim 缺席即狗静默消失，不崩不留痕（issue #301
故障形态本体）。**缺一个档 = 该号该面静默空白**，双档全族一次建齐。

- **家族域 = 配置文件推导，不是目录枚举**（生长档族同款约束）：
  `nc_data.php:7525-7559` dog_info 29 条（FDog1-7/10/12-18〔缺 8/9/11/19/21〕
  /20/22/23/90-100）× asset_id.b/s 经同文件 asset 表解出 58 件 swf，
  全部署包 module/ui/dogs/ 内。装饰狗 id 跨位（DogRender.hx:34-36
  `>Consts.DECOR_DOG_BASE_ID` 80000 减基值）落回同一序号域，无额外 id。
  推导逻辑与对账门 `test/FDogMaterialLibrariesTest.hx` 逐字同构——改
  推导必须两边同步。
- **库 id ≠ 反射键的错位形态全族最甚**：文件名逐字（含误拼尾巴
  `FDog10_v_1_v_1` 等）做库 id；FDog20 的 b 档文件名是 `Dog20_v_1.swf`、
  FDog18 的 s 档是 `Dog18b_v_1.swf`——文件名不且不必等于反射键，绑定
  的符号名只按 dump_swf.php 实测导出表（58 件零例外：b 档导出
  `FDog<num>`、s 档导出 `Dog<num>`；b 档另导出 `Dog => char#0` 文档类，
  无人消费不处理）。
- **帧脚本零登记义务**（#353 收口）：#301 生成器注释曾写「DogFrameAudit
  （FrameScriptAudit 克隆）58 件全量清查 addFrameScript 登记 0 条
  （2026-12-22，报告贴 PR）」——**该清查实际未做**（PR #310 正文零
  「帧脚本」字样、无工件，issue #353【现状】），本行是改对后的状态：
  清查结论的机器账在 `test/fixtures/dog-frame-scripts.json`（58 件逐 op
  提取全零登记，含根多帧 5 件 FDog4/5/7/99/100）+ 产品树结论账
  `src/shim/DogFrameScriptSurveyNotes.hx`（58 键逐件 verdict），红测门
  `test/shim/DogFrameScriptCompensationTest.hx`（详见
  [frame-scripts.md](frame-scripts.md) 狗族节）。多帧狗（FDog4/FDog5 各
  57 帧、FDog99 245 帧、FDog7/FDog100 各 695 帧根时间轴）是**无脚本
  时间轴自由循环**——时序由 swf 结构本体决定，无补偿义务。dog_info
  变更（增号/换档）即家族定义变更——重跑生成器 + 对账门先红提示对账。
- 生成器 `tools/gen_dog_shims.py`（幂等、只补差集）：shim + 清单行 +
  libraries.xml 声明（不 preload；FDog100_v_1 的 V1 探路存量行由生成器
  同轮去 preload 归一）+ `src/shim/DceAnchorDogs.hx` 族锚分块（58 条不
  并进 SymbolClass.dceAnchor 单数组——#215 巨型 TU 先例的防洪；
  SymbolClass.bindAny 合并循环的 `DceAnchorDogs.entries()` 引用行由
  生成器同步维护）。eval 无锚（块体 `#if !eval`）：狗族行为测试走编译
  期假面 FDog9999（`test/module/mainScene/npc/widgets/DogRenderTest.hx`
  头注的机制说明）。

### 道具/武器符号族（#322：GetCropID._toolList + Weapon_Icon_Small）

农场道具图标的反射链**不是** `getMaterial("字面量")`——`MaterialProxy.
setContent` 按 `GetCropID.idToToolName(id)`（`_toolList` 表）查出素材名
**变量**喂给 `requestClass`/`getMaterial`（MaterialProxy.hx:141-148），
武器页同链（`getWeaponName("Small", id)` 拼 `Weapon_Icon_Small_<id>`，
MaterialProxy.hx:133/:264-268，**该路无 Sprite 空回落**）。
`test/shim/SymbolShimCoverageTest.hx` 的字面量扫描扫不到变量中转的反射
取用——这是覆盖门的盲区形态，#322 的 25 个缺口（17 个 _toolList 名 +
2 个 Tin + 7 个武器图标）全在这条盲区里静默存在（所有者真机反馈
「商店道具全是加载中/免费」才发现）。对账门
`test/ToolMaterialLibrariesTest.hx` 的模式：**枚举权威从配置/表本身
解析不抄死**（`_toolList` 从 legacy/src 两侧正则解、武器域从部署目录
`mc/farm/wild/weapon<num>.swf` 枚举），豁免表逐条带普查证据
（FriendManure/HitDogStick/BetterSpraying/FertilizerMagic 四名是下架旧
道具，dump_swf.php 全量扫部署包 6309 件 swf 导出表零命中——「部署包
无此素材」登记，找到宿主即摘豁免补 shim）。25 件锚进
`SymbolClass.dceAnchor` 单数组（#322 段），不进分块。宿主库
Fertilizer_v_7/weapon1-7 早已入库（V3c/牧场批）；帧脚本清查：18 个
Fertilizer 符号反编译类体全空 Embed stub，武器 swf 的帧脚本只在
Action_Gun 族（#249 已登记），Weapon_Icon 系零登记义务。日后新反射家族
先想「消费方是字面量还是变量」——变量中转的族一律照本模式建枚举门，
别指望字面量扫描。

**node 探针注意**：FertilizerFastTin/FertilizerVeryFastTin 是全族**唯二**
带 scale9Grid 的符号（原 swf 数据 [250,260,500,520]，twips——图标素材上
的网格是原版既成事实，不改）。node 探针（run-openfl-node.js）里 new 这两
个 shim 会撞 `ReferenceError: HTMLCanvasElement is not defined`——attach
路径的 `Scale9Skin.compensate`（#107）切片要走 openfl 软件画布管线，
node 垫片无真 DOM canvas。**浏览器（html5 正式目标）不受影响**，其余
17 件无 grid 不触发、绑定干净；探针里见到这报错是环境伪影不是 shim 缺陷
（2026-12-23 实证：库直 new 同符号、读 frames/children/width/height 全
正常）。

### 装饰素材全族（#459：734 件配置引用去重集，整根时间轴消费）

装饰（DIY）素材的消费链与上面所有反射符号族**不同型**：
`BackgroundModel.buildDecor`（BackgroundModel.as:174-218）逐槽调
`GetCropID.idToDiyUrl2`（:81-108）——item_info 条目 asset_id.m 经 assets
表解出整条 URL `$url/module/ui/farm/diy/<n>.swf`，经 RSLLoader 组加载
**整个 swf 的根时间轴**（`getMovieClip("")` 根路径，不逐符号取件）——
所以本族**没有 shim/dceAnchor 件套**，入库两件套只有 libraries.xml 声明 +
legacy-assets.txt 行。#459 前只打包 4 件（diy/1-4），买/预览其余装饰画面
不变（issue 现象本体）。

- **入库域 = nc_data.php item_info 各条 asset_id.m 经 assets 表解出的
  .swf src 去重集（734 件）**，不是目录枚举——部署目录里另有 30 件孤儿
  swf（10/15/20/32/33/34/289-292/400-419）item_info 不再引用，无消费点
  不入库（白占构建转换时间）。提取逻辑生成器（Python，
  `tools/gen_decor_libs.py`）与对账门（Haxe，
  `test/DecorAssetReconcileTest.hx`）**独立实现两份**——「对账」的意义
  就是两份独立推导必须得出同一 734 件集。
- **库 id 消歧 = `diy_<n>` 前缀**：裸数字文件名与 module/ui/flower/（20 件
  同为纯数字）撞库——照 board_ 先例目录前缀消歧，旧四件 id="1".."4"
  同批**改名** diy_1..diy_4（issue 原文「同步改……现有的 4 个 id」，
  并存是撞库温床）。映射侧 `LocalSwfLoader.libraryIdForUrl` 的
  `ui/farm/diy/` 特判必须排在 `diy/board/` 特判**后**（board 路径同含
  diy/ 段，次序反了看板错配 diy_1）；flower 不加前缀（#459 只授权装饰
  让出裸数字号段）。`test/shim/LocalSwfLoaderIdTest.hx` 钉三族同号互异
  + board/snd1/snd2 既有映射不变。
- **豁免五件**（生成器与对账门 EXEMPTIONS 同集，计数钉 5）：missing
  627/669（部署包无文件，原版玩家同样 404——零保真债）、corrupt 265
  （zlib adler32 校验错，732 件全量扫唯一一件）、pipeline 62/64（内嵌
  JPEG 无 SOF/SOS 帧数据，exporter JPEG3 分支崩 Invalid field access
  width——haxelib swf 3.4.0 只读不可修）。**diy/59 不是豁免件**：
  write-tests visit 3 复核推翻「无限挂起」——不限时实测 388 秒转换成功
  （exporter 超线性耗时病型，与 diy/1 同族，diy/1 单件 301.7s），慢 ≠
  不可转换，「不要自行只打包一部分」禁止摘件；预算问题走 issue 保留的
  BLOCKED 出口不走豁免。扩豁免必须重写对账门计数钉并附逐件转换实证。
- **转换耗时病型**（#459 implement 实测，测量口径 lessons 2026-12-31
  专条——wall 数被并发争用放大，结论一律以 rusage CPU 数为准）：
  729 件 standalone **Σcpu 17.5min**（per-件 user+sys，争用无关）——
  重件头部 diy/59 CPU 458.4s（write-tests 不限时 388s 同量级）、
  diy/1 94.3s、diy/74 15.5s、diy/16 10.4s、diy/49 9.6s；最小件 CPU
  0.38s（≈纯 neko VM 启动）。构建内嵌转换是 lime→swf handler 单进程
  串行 in-process（AssetHelper.processLibraries 一次性
  `haxelib run swf process`），无 per-件 VM 启动但有**内存累积劣化**
  （microbuild.py 文档实证 4656 库 in-process 累积 8.7GB RSS，重件在
  累积堆上更慢）。
- **CI 预算面（2026-12-31 implement visit 2 复核，推翻 visit 1 的
  BLOCKED 前提）**：visit 1 的「web-build 45+12.9~17.5 ≈ 57.9~62.5min
  撞 60min 上限」模型两条前提都不成立——
  1. **#518（main 已合）把 CI 转换改并行 + zip 级 sha1 缓存**
     （`scripts/convert-swf.sh` → microbuild `-j nproc` 转进 ~/swf-zips，
     actions/cache 键 `swf-zips-v1-hashFiles(libraries.xml,assets/legacy-assets.txt)`，
     未变件按 sha1 跳转）。main 绿跑实测（run 52877339749）：构建步
     9.5min（缓存命中近零转换）、单测 1.1min、T2/T3 双闸 ~23min
     （固定成本大头）。装饰入库的首跑（cache miss 但 restore-keys 前缀
     命中 main 缓存）：只有 729 件装饰 zip 需要新转，microbuild 并行
     ~7min 量级（#518 实测 4656 件 7min）；装饰 zip 一转进缓存后所有
     后续构建零成本。重跑（cache hit）web-build 估 35min 量级，远未撞
     60min。
  2. **串行退路（分支未合 main 的 web.yml 形态，无并行无缓存）**：
     visit 1 的「45min 基线」高估——write-tests 两轮 CI（4658 库无装饰）
     构建步实测 19m18s/19m36s（含串行转换），而全 job（build+test+T2
     双闸）≈ 19.5+1+23+2 ≈ 45min。implement visit 1 的取消是**外部
     取消**（构建步 cancelled at 25m55s，job 全程 26m52s——非 60min
     超时），不构成预算证据。装饰块的声明顺序 = 串行转换顺序（堆随
     已转库数劣化）——**装饰块整体移到 libraries.xml 最前 + 块内重件
     （59/1/74/16/49）先转**（生成器 canonicalize 幂等维护，why 见
     gen_decor_libs.py HEAVY_FIRST 头注）：重件在堆最小时转完，串行
     增量成本压到 intrinsic（扣 VM 启动净 ~12min）量级而不是劣化放大
     值，串行全 job 估 ~50min 上下、在帽内但无余量。串行退路因此是
     「能过但紧」而不是「必撞帽」。
  3. **T2 边际成本 ≈ 0**：装饰 730 件的 render-inputs/render-baseline
     已随本单入库，指纹（swf sha1 + zip 内容 sha1 归一 + probe sha1）
     命中即跳过重采，只留 ~1/32 canary 抽样的常数级成本。
  结论：合并主流水线（并行+缓存）下预算充足；纯串行退路下紧但能过；
  真正的不确定性在编排器推 PR 前是否把 main 合进分支（决定跑哪条
  转换路径）——这是流水线结构性问题，不在本单写面。
  本地验证构建前**必须先跑 microbuild**
  预转换（见上文通用规则），裸 openfl build 在 729 件新增库上会串行
  磨光超时。
- **帧脚本面**：生成器内置 audit_frame_scripts（tag 流计 DoABC/DoAction/
  DoInitAction + ShowFrame）全族走查：729 件里 381 件根时间轴多帧（无
  脚本时靠结构推进零补偿义务——多帧 ≠ 要补偿），DoABC 命中仅两件——
  diy/45 是五 op 空壳构造器（无行为可补，不登记），diy/213 文档类
  frame1 是 bg_mc/mask_mc 的 cacheAsBitmap+mask 位图遮罩配对，走
  `src/shim/Diy213MaskWiring.hx` 接线胶水路（why 见其头注：
  FrameScriptCompensation 登记表原语通道没有声明存取器属性写形态，
  扩枚举会破 PastureFrameScriptCompensationTest 对 FrameScriptAction
  的穷尽式 switch——该测试 append-only 不可改）。
- **T2 基线补采**：入库当轮必须
  `node tools/RenderGate.mjs --update-baseline --only farm/diy`
  （子串同时命中 `farm/diy/<n>.swf` 与 `farm/diy/board/1.swf`——
  board 基线已存在，diff 只落新增装饰件）。
- **看板（diy/board/）不在 #459 族**：boards 段配置 35 条、部署目录 34 件，
  #459 只打包了 board/1.swf——同型缺口由 #509 收口（来源/对账/豁免见
  [decorate.md](decorate.md) 告示牌节；生成器 gen_board_libs.py）。

### 牧场素材五族（#249：对账入库 + 帧脚本登记先行）

上面「反射查名家族」预测的牧场批就是这一单：**入库按消费对账，登记
按清查**，两条线分开走。五族 926 件（product 293 / aswf 594 / hunter 13
/ 单件 6 / wild 素材 20）逐件消费链与不入库件（enemy/mouse 死功能、
hunter_v_1 旧壳、tmptitle×2、flopGift×2+nokia_v_0、updataDen_v_4+
firstIn_v_0 死副本、Hallow 双件、submodule 16 件）的处置全部钉在
`test/PastureMaterialLibrariesTest.hx` 类头，负断言把「不入库」也钉死。
入库枚举**只认部署目录**（三目录全收 + 六单件 + wild 目录减四模块——
四模块是 #248 的 main_swfs 翻译批次资产），生成器
`tools/gen_pasture_frame_registry.py` 同时补三件套缺行（清单 + libraries.xml
声明，不 preload；a6291_1 是 V1 探路 preload 遗留豁免）与帧脚本登记表
`src/shim/PastureFrameScriptRegistry.hx`（机制、分流与「登记先行」的
理由见 [frame-scripts.md](frame-scripts.md) #249 节）。**入库当轮必须补采
T2 基线**（上文 #89/#124 教训）：五族 `--only` 子串九个跑
`node tools/RenderGate.mjs --update-baseline --only <子串>`
（`mc/farm/product`、`mc/farm/aswf`、`mc/farm/hunter`、`mc/farm/intel`、
`mc/farm/wild`、`mc/main/upgrade_v_1`、`mc/main/task_v_1`、`mc/main/title_v_7`、
`mc/main/updateDen`——子串即清单路径段，无大小写坑）。

### 牧场 #514 对账补缺（217 件：z 装饰/幼仔叫声/卡牌/限购瓦）

#249 五族之后按 #514 的对账工具（`tools/pasture_asset_reconcile.py`，
结论账在 [pasture-mainframe.md](pasture-mainframe.md) #514 节）补进 217
件：`mc/farm/diy/z` 装饰 178（库 id 文件名原形，`diy_` 前缀归农场
`ui/farm/diy` 族不冲突）、声道 2 幼仔叫声 27（`snd2_` 前缀）、
`ui/allcards/Card_2001..2008` 卡牌 8、`farm/animal/a<b>_s` 限购瓦 4。
**入库当轮已补采 T2 基线**（同上文 #249 纪律）：四族 `--only` 子串
`mc/farm/diy/z`、`sound/animal/2/`（子串含 #89 旧件 29，重采逐字节
同值）、`allcards/Card_200`、`b_s.swf`，共 1153 拍点、旧键零变更零
删除（对账脚本核过）。批内 217 件 `DumpFrameScriptEvidence` 全扫无
帧脚本——T3 全量对拍零新增红、零新增豁免。本地全量转换的坑：
`ui/farm/diy/1.swf`/`59.swf` 是 #304 实证过的病态耗时件（单转 73s+
级），`microbuild -j 6` 争 CPU 下顶穿缺省 300s、4 轮不收敛响亮红——
补转用 `--timeout 900 -j 2`（实测 391.9s 收敛）。

### mc/wild 反射符号普查收口（#305：176 件符号 shim + mcSym 撞名包 + DceAnchorPasture 分块锚）

门 `test/shim/SymbolShimCoverageTest.hx` 扩面到 src/mc + src/wild 树后全量
枚举反射字面量（直查 + 变量中转双形态，门即规格）：115 个独立符号无 shim
（noClass）、MaoPaoFlag/Navigate 有类无锚（noAnchor）。本族一次收口，
生成器 `tools/gen_pasture_symbol_shims.py`（幂等，#139/#301 生成器先例）
出 **176 件符号 shim**（161 MovieClip + 14 SimpleButton + 1 BitmapData）+
`src/shim/DceAnchorPasture.hx` 分块锚（178 条 = 176 + 两个补锚既有类，
不并单数组——#215 巨型 TU 防洪，DceAnchorDogs 先例）+ SymbolClass.bindAny
合并循环的 `DceAnchorPasture.entries()` 接线行。分布：farmui1_v_42×54 /
farmui2_v_44×62 / commonui_v_12×11 / title_v_7×18 / Fertilizer_v_7×8 /
updataDen_v_7×4 / wild_ui_v_10×2 / upgrade_v_1×2 / h_1-h_18×13（hunter）/
task_v_1×1 / intel_134×1。

- **绑定库裁决 = moduleList 先到先得**（原版行为就是需求）：mc 侧
  MaterialLib.searchClass 按 materialArray 顺序解析，即 mc_main.php
  moduleList 序 farmui1_v_42 → farmui2_v_44 → commonui_v_12 →
  wild_ui_v_10 → title_v_7（moduleList2 的 task/upgrade/intel/hunter
  更后）。多库同导符号绑先者，别按「哪个库顺眼」挑：GoldBigIcon（farmui1
  而非 task_v_1）、ITips1/ErrorTips（farmui1 而非 commonui/wild_ui）、
  CursorShouHuoAll（commonui 而非 wild_ui——wild 副本在
  PastureFrameScriptRegistry 的帧脚本行随之**休眠**，原版同样解析不到它，
  不是漏登记）。另注意**同名符号跨链双库**：农场 nc_main.php 链的
  farmui2_v_58（module/ui/main/）与牧场链的 farmui2_v_44
  （module/mc/main/）都导 Arrow/NewIconTip 等同名符号——src/ 既有农场侧
  类绑 v_58，mc 树字面量按 mc_main.php 序绑 v_44，互不覆盖（@:native
  注册键全局唯一，一类不可两库）。
- **命名/包规则三形态**：符号名小写开头（cbSkin/pengPaiZi/monthBeginArrow/
  researchItem/researching/up_jiantou 等 10 件）→ 类名大写 +
  `@:native("原名")` 回键（canPickIcon 先例；仅限 getMaterial/getClass
  直查形态，cites 逐件核实过）；test/ 树已有同名假面类（跨树模块路径门
  scan_module_paths 拦重复）→ 落 **`src/mcSym/` 包** + @:native 改键
  （11 件：Animalnfo/DataLoading/ErrorTips/Grass/GrassPointNew/HelpAdd/
  HouseIcon1/HouseIcon2/LExpTitle/ProductInfo/Tool_2_34；对照
  wild.com.shell 大写包段钉名先例；eval 每引用点独立收集模块路径，
  假面与生产类不同模块互不干扰）；其余 root 包、类名 = 符号名。
- **白名单 hygiene 是硬约束**：白名单条目必须保持「全树无同名类」才有效
  （门的 hygiene 断言），生成器自断言 176 个类名无一与白名单撞名——
  日后给白名单条目（Animal_/Product 逐号族等）建 shim 摘行时，先核这份
  非撞名约束再动。
- **帧脚本登记零新增**：本族符号里带 DoABC 帧脚本的
  （researchItem/researching/Grass_134/Upgrade1/Upgrade2/SellCrystalForm）
  #249 已全部在 PastureFrameScriptRegistry 登记，绑定漏斗自动挂；
  farmui1/farmui2/commonui/title/task/Fertilizer/h_* 清查零帧脚本行。
- **留白名单的（本单不建 shim）**：Animal_/Product 逐号族（规模护栏，
  白名单条目理由写明 follow-up 立项）；wild 树字面量——原版
  BeastAPI.as:405-408 的 getMaterial 是一行 `Utils.getMaterial(param1)`
  宿主桥，现状 BeastAPI.hx:358-361 是返回 null 的编译契约 stub（#247
  落地），**宿主桥接线是 followup，不属符号门缺口**；Sound_1_/2_（#86
  R12 裁决的管线能力缺口）；module.Main/com.qzone.ui（编译期直引可达）。

## 音效（#86 R12 探针结论：时间轴 StartSound 全链缺位，但牧场音频不依赖它）

**openfl 侧时间轴音效三链全缺**（haxelib swf 3.4.0 + openfl 9.5.2 源码核实）：

1. `SWFTimelineContainer.processTag`（:375-401）没有 TagStartSound 分支——
   解析即丢；
2. `AnimateLibraryExporter.addSound`（:1054-1074）函数体整体注释掉、返回
   null——就算标签进了时间轴也不导出；
3. `AnimateFrame` 模型只有 labels/objects/script/scriptSource 四面，openfl
   9.5.2 的 Timeline/MovieClip 零音效引用——运行期无消费通道。

**但牧场 89 个音效 swf 全员零 StartSound 标签**（
`legacy/deploy/QFarmFlash/source/core/module/mc/main/sound/animal/{1,2}/sXXXX.swf`，
1/ 33 个 + 2/ 56 个，probe 逐文件清点）：每个文件的 tag 构成为
DefineSound（MP3 11025Hz 16bit mono）×1 + SymbolClass（`Sound_1_<cId>`/
`Sound_2_<cId>` → char#1）+ DoABC + 空 SoundStreamHead2。**消费是纯代码
通道**：`ShopSeedWindow`（mc/view/main/window/shop/ShopSeedWindow.as:520/
:789）先 `MaterialLib.getClass("Sound_2_"+cId)` 探测，未载则裸 Loader 加载
`main/sound/animal/{1,2}/s<cId>.swf`，COMPLETE 后 push applicationDomain，
`getMaterial("Sound_X_"+cId) as Sound` 实例化再 `.play()`——符号即声音，
**不经过时间轴**。

结论：StartSound 缺位**不阻塞**牧场音频翻译（#89/#91 的音效播放可以照译
原调用形态）；真正的缺口是 **DefineSound 资产在本地化管线里整体被丢**
（exporter 不导出任何声音资产，库里没有 Sound 符号可绑）——音效 swf 入库
后 `getMaterial` 拿不到 Sound 类。这属于管线能力缺口，登记由人裁决（
候选方向：swf 库补 DefineSound 导出、或 shim 通道按 id 直接播 MP3 字节），
**不要自行发明播放通道**（R12 裁决口径）。MaterialLib 本体不在 Master2
（mcloader_v_53 加载链提供，见 pasture spec 外部依赖节），属后续模块。

## CI 里的 swf 转换：并行转、结果缓存

openfl 构建自带的 swf 转换是单进程逐个转，几千个图库要十几分钟。CI 在构建前先跑
`scripts/convert-swf.sh <export/html5 或 export/android>`：用 `tools/microbuild.py --convert-only` 并行转好，
放进 `obj/libraries/`，构建时直接取用。

- 结果存在 `~/swf-zips`，由 `web.yml`、`android.yml`、`agent-testers.yml` 用同一个缓存键共用；
  键里是 `libraries.xml` 和 `assets/legacy-assets.txt` 的内容，变了会从最近一份开始，只转新增的。
- swf 内容变了会重转（microbuild 按 sha1 判断）。
- 换 swf 库的版本时，把三处缓存键的 `swf-zips-v1` 改成 `v2`，否则会继续用旧版本转出来的结果。
- 实测（2026-12-31，4656 个图库，没有缓存时）：全部转完 7 分钟；html5 构建 20 → 7 分钟，android 34 → 21 分钟。

## 同步时修好的三件装饰

`scripts/sync-legacy-assets.sh` 拷贝后，对下面三件调用 `scripts/repair-swf.py`。swf 转换器读不了它们。
只改 `assets/legacy/` 里的副本，原件不变。

| 素材 | 转换器为什么读不了 | 怎么修 |
|---|---|---|
| `diy/62`（鼎园别墅）、`diy/64`（炫彩狗窝） | JPEG 的表和图像之间多了一对 `FFD9 FFD8`，读到第一个结束标记就停 | 去掉这四个字节 |
| `diy/265`（碧海风情） | 文件里有一个比特翻了，校验不过 | 改回那个比特；改后与文件自带的校验值一致 |

2026-12-31 查过清单里全部 swf 的 213 个 JPEG 标签，只有这两件有多余的标记。判断「素材坏了」之前，先看完整个数据：
第一次看到结束标记不等于后面没有图；校验不过也可能只坏了一个比特。
`Crop_566_3`、`Crop_577_3` 是文件被截断，救不回来。
