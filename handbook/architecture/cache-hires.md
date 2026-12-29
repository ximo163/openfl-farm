# 位图缓存高清化（cache-hires：真机发糊的根修）

> 子系统：`src/shim/CacheHiRes.hx`（纯逻辑）+ `src/shim/CacheHiResRuntime.hx`
> （对象级接线）+ `tools/CacheHiResProbe.hx`（等比放大环境实证探针）。
> 出处 issue #328（2026-12-23 所有者真机反馈：画面朦胧 vs PC 原版清晰）。
> 平台胶水，无 legacy 对应物——修的是 openfl 与 Flash 播放器的引擎行为差。

## 根因机制（先把这条读进脑子里，后面所有决策都是它的推论）

Flash 播放器的位图缓存按**屏幕实际分辨率**生成；openfl 9.5.2 的缓存位图按
对象逻辑尺寸 × `renderer.__pixelRatio` 生成，而 `__pixelRatio` 取自
`window.scale`（Stage.hx:1413）——**真机上 window.scale 恒 1**。舞台的
整体放大 k（1024 逻辑宽 → 2340 物理像素，k ≈ 2.28515625，
`PlayerBox.rasterScale()` 同公式）活在 `renderer.__worldTransform` 里，
**不进缓存位图尺寸**。于是凡走缓存路径的对象先按 1 倍画成小图、再被舞台
放大 k 倍——欠采样发糊。受影响面：

- **所有弹窗**：`PopUpLayer.addPopUp` 给每窗挂 DropShadowFilter，而
  openfl 的 `get_cacheAsBitmap()` 对带滤镜对象**恒 true**
  （DisplayObject.hx:2054）——弹窗族全部走缓存路径；
- **农场背景**：`BackgroundScreen.as:54 cacheAsBitmap = true`；
- 作物/地块/道具图标、带描边文字（缓存内的 TextField 栅格化密度同样
  受 pixelRatio 控制，CanvasTextField.hx:111/Context3DTextField.hx:20）。

「朦胧感」在真机 GL 双线性放大下是涂抹；在本仓 node 软画布探针的最近邻
放大下是量化色块（阴影尾巴只剩一档 alpha，无渐变）——两种表现同一根因，
探针是保守方向（真机只会更糊）。

## 方案选型（为什么不是 cacheAsBitmapMatrix）

issue 给了两个候选。**cacheAsBitmapMatrix ×k 被否决**（核实链在
CacheHiRes.hx 类头「implement 阶段补记」）：引擎的矩阵分支
（DisplayObjectRenderer.hx:491-500）把缓存像素单位的 offsetX/offsetY 直接
加在父空间坐标里，摆放结构性错位；用户矩阵的平移分量在 :365-367 被清零，
无解空间。选的是 **`__pixelRatio = k`**——引擎本为这个用途设计：摆放代码
（:484-489 恒等分支）对 pixelRatio 是**不变量**（探针实证：cacheAsBitmap
面修复前后墨迹逐像素相同，`cachePlacementInvariant`）。

随附坑与裁决（全部已核实/化解，细节在 CacheHiRes.hx 类头）：

1. **裁剪区除法**：OpenGLRenderer 的 glScissor 计算在
   `__backBufferWantsBestResolution` 为 true 时除以 `__pixelRatio`
   （:772/:843/:1014-1018）——密度改 k 后裁剪区会错。化解： shim 把该
   flag 置 false（glScissor 用物理后缓冲像素，恰是正确语义）；注意
   `configureBackBuffer` 每次 Stage.__resize 都重写 flag（Context3D.hx），
   所以必须**每帧重申**——这是 tick 里 applyRendererDensity 逐帧跑的原因
   之一。
2. **滤镜半径/偏移以像素计**：缓存密度 ×k 后，不缩放滤镜则阴影/描边
   视觉粗细变细为 1/k（issue 原文警告，探针对照实验
   `unscaledFilterIsThinner` 实证）。所以扫描把 Glow/DropShadow/Blur/
   Bevel 的 blurX/blurY/distance 乘 k（缩放表与逐项裁决在 CacheHiRes.hx
   类头——strength/quality/angle/color/alpha 等非像素量纲不动，其余
   滤镜类型原实例透传）。
3. **BitmapData.draw 离屏路径**：draw 自造渲染器 pixelRatio=window.scale
   （BitmapData.hx:967）——被 draw 的树上对象若带 shim 已缩放的像素量纲
   滤镜，缩放值在 1x 密度里栅格化，**截获产物里滤镜渲染得比真实视觉粗
   约 k 倍**（相对截获的逻辑尺度）。消费面普查（2026-12-24 复查，勿再照抄
   旧版「只有 Scale9Skin」的错误结论）：
   - 无暴露：Scale9Skin/S9bmp 皮肤切件、ResourceManager（新载内容未入树）；
   - 无观察面：Debug.bitmap（LocalConnection shim 空体）；
   - 死码：DiyScene.makeMirror（原版 Master2 亦无调用方）；
   - **暴露面 a（现行可达，瞬态；#442 起 GPU 路对 BaseWindow 族已消除）**：
     TweenEffect/Move.getSnap 过渡快照——BaseWindow 构造链 effect=Move
     （TitleWindow 的 popUpEffect 原版即恒 null 未赋值，BaseWindow 后置
     赋值生效），PopUpLayer 关窗走 EffectManager.Out→Move.Out→getSnap，
     快照绘制于 shim 已缩放阴影在树期间——**弹窗关闭过渡位图里阴影粗
     约 k 倍**（开窗不受影响：addPopUp 每次先重写未缩放滤镜再快照）。
     过场淡变短暂，属瞬态失真。**#442（见
     [popup-realmove.md](popup-realmove.md)）**：GPU 路（android）上
     BaseWindow 族的开关动画改移动真窗、不再产生任何过渡快照，本条对
     该族只剩历史意义；html5 软件路仍走原版 Move、本条照旧现行。
   - **暴露面 b（接线后即达）**：QuickShootController.buildPreview /
     ToolCommand.drawPic 农场/牧场场景翻拍——场景内悬停 glow 件
     （rollOverFilter 族 GlowFilter(…,10,10)，ProductContainer/
     GrassCutter/InsectScene/BBScene/Hunter/WildAnimal 悬停写入）点亮
     恰在截屏瞬间时截获产物 glow 偏粗；quickshoot 链路当前休眠未接线
     （牧场 QuickShootWindow 为签名 stub），悬停由触屏长按合成
     ROLL_OVER 触发故 android 可达。
   shim 无法在 draw 路径甄别还原（离屏渲染器引擎自建、改引擎被禁）——
   触发苛刻、范围有界（单张截获产物），登记为已知边缘不修。

## 结构

```
Main.hx 构造链：CacheHiResRuntime.install(stage)（PlayerBox.install 之后）
  └─ k = PlayerBox.rasterScale()（html5 恒 1 → 全链零干预）
  └─ EXIT_FRAME 心跳（挂钩点裁决见下；DeviceFontLink.hx:182 同相位先例）
     └─ tick()：
        1. applyRendererDensity(stage, k)：renderer.__pixelRatio = k +
           context.__backBufferWantsBestResolution = false（k=1 恒等早退）
        2. scanObject 全树递归：带可缩放滤镜的对象把像素参数 ×k 重写回
           filters（幂等靠值签名对账，见下）
        3. 剪除离树对象的注册表条目
```

**挂钩点裁决（ENTER_FRAME 为什么错）**：openfl 广播按 **dispatcher 注册
序**逐个派发，priority 只在同一 dispatcher 的监听列表内排序——「挂
stage + priority -1000」排不进游戏对象的 ENTER_FRAME 之后。游戏对象在
super() 构造链里注册帧监听（早于本 shim install），相对序随对象创建
早晚不一。对**每帧重写滤镜**的对象——实存一例：ResearchWin.enterframe
呼吸 glow（ResearchWin.as:534-547 每帧 `timeTxt.filters = 新 GlowFilter`）
——扫描若跑在重写之前，缩放结果被同帧的未缩放重写覆盖，**永久变细**
（不是一帧滞后）。EXIT_FRAME 结构性正确：Stage.hx:2433-2439 三广播
（ENTER_FRAME → FRAME_CONSTRUCTED → EXIT_FRAME）同段连发后才
__enterFrame/__render——无论注册早晚，一切 ENTER_FRAME 处理器与 tween
写入都在扫描前落定，渲染在后。游戏侧 EXIT_FRAME 用量普查为零。已知
残差：时间轴帧脚本在 __enterFrame（EXIT_FRAME 后）跑，若帧脚本写滤镜
会落后一帧——普查资产帧脚本无滤镜写（stop/play/goto 为主），不出现。

**幂等机制（核心不变量）**：`set_filters` 在引擎里逐项 clone
（DisplayObject.hx:2092-2117），实例同一性不可用——对账用**值签名**
（`signatureOf`：类名+像素参数串）。条目签名与树上签名一致 = 上次写入
未被覆盖 → 跳过零 churn。游戏重写滤镜（换肤/重建窗）签名必变 → 按**新
基值**重缩放（不是叠乘）。若幂等失效，每帧叠乘 k，24fps 下阴影几帧内
糊满全屏——`test_rescan_is_idempotent_no_double_scaling` 是第一道保险。

**基值表 bases 与读改写方（#437，2026-12-27）**：scanObject 每次缩放写入
时把写入前读到的未缩放数组记进 `bases`（entries 因 Map 类型参数不变性
保持 `{sig, gen}` 结构——冻结测试 pin 住，基值独立成表）；与条目同代
剪除，离树再入树由 recentSigs 行携带的基值恢复（行形状 RecentScaleSig，
sig+base 配对——没有配对基值，重建条目后读改写方会退回缩放克隆当基值）。
「读 filters → 增删一枚 → 整组写回」的代码（现仅存一家：
TouchInputRuntime 辉光三写点）必须经 `CacheHiResRuntime.baseFiltersFor(
stage, obj)` 取基值——直接读 obj.filters 拿到缩放值（blur 13.71 而非 6），
写回后签名变化、扫描把整组（含同组其他可缩放滤镜）再乘一次 k，10 帧
一轮复扫就是指数叠乘（#437 根因表：blur 6 → 1952、缓存 ≈3.4GB，真机
闪退）。读改写方写回的整组恒是基值，扫描按新基值重缩放一次即幂等。
stage→实例注册表填在构造里（两 shim 的 install 顺序不定——Main.hx 里
TouchInput 先装，跨 shim 不能构造注入）。

**blur 255 封顶（#437 修复要求 3，内存兜底）**：缩放后的 blur 不超过
255（openfl 值域上界：GlowFilter.hx:84/:91、DropShadowFilter.hx:86/:92、
BlurFilter.hx:75/:82 文档「Valid values are 0 to 255」；BevelFilter 无该
文档行但引擎按 blur 量滤镜边界 padding 同源，按同规则封——裁决登记在
CacheHiRes.capBlur 头注）。这不是视觉参数，是失配类缺陷的兜底：未来
再有识别失配（#437 形态），blur 停在引擎值域内、缓存位图不再涨到
耗尽纹理内存。distance 无值域文档、照表乘不封。基值 200 用例：缩放
结果 255 而非 457（test_scaled_blur_capped_at_255 钉死）。

**叠乘防线 recentSigs**：对象离树 → 条目剪除，但它身上的引擎滤镜克隆
保持已缩放值；游戏复用原实例再入树（qui 窗体有实例留存用法）时
entryless 重扫无法区分「游戏新写的未缩放滤镜」与「早前缩放过的克隆」，
无记忆会再乘一次 k。recentSigs 是有界 FIFO（256 条 ≈ 10KB）的缩放签名
记忆：命中即重建条目不重写。碰撞面（游戏写出与缩放结果逐位相同的值
被误跳）实测不存在——缩放值是 11.42578125 一类非简单小数，qui 滤镜
构造点全为整数参数。

**k=1 零干预（验收硬行「html5/桌面逐像素不变」的落点）**：不做编译期
目标闸——`densityFor(1)=1` 的门在运行时恒等早退：不写滤镜、不进注册表、
不改渲染器、不碰裁剪 flag。Main.hx 接线在 html5 同样装单例，但每帧只有
两次早退判断的开销。

## 实证探针（tools/CacheHiResProbe.hx）

issue 要求「先在真机或等比放大的环境确认机制」。真机不可达，探针在
node + SoftCanvas 软光栅通道复刻真机结构（worldTransform = k·I，
pixelRatio 分别 1/k，十场景对照：pcReference/uncached/preFix/postFix/
k1WithShim/postNoFilterScale/cacheAsBitmap 三态/text 两态），单行 JSON
出 10 项 verdicts。编译运行法在探针类头。关键实测数（k = 2.28515625）：

| 量 | 修复前 | 修复后 | 含义 |
|---|---|---|---|
| cacheAsBitmap 缓存宽 | 41px | 94px（×k） | 密度机制生效 |
| 阴影下落剖面 distinct alpha | 1 档（{153} 硬色块） | 10 档平滑渐变 | 清晰度修复的直接证据 |
| 硬墨迹 bbox（alpha≥250） | — | 与 uncached 逐边差 ≤1px | 位置/大小不变 |
| cacheAsBitmap 墨迹 | 8099px bbox[94,46,182,136] | 逐字节相同 | 摆放恒等式实证 |
| 不缩放滤镜对照尾巴 | — | 1.75 逻辑 px（细到实心核内） | 滤镜缩放必要性 |
| 文本 backing 宽 | 35px | 79px（×k） | TextField 面同样受益 |
| k=1 + shim 扫描整图哈希 | 1f32b1c0（未介入参照） | 1f32b1c0（逐位相同） | 「html5/桌面逐像素不变」端到端证 |

探针判据设计的两个坑（后来者勿踩）：墨迹 bbox 宽度**不能**做粗细判据
（blur 尾巴低阈值下延伸到缓存分配边界被裁，bbox 量的是 padding 不是
blur）；等值平台游程会被阴影实心核的常值段污染，distinct alpha 计数
才是欠采样的干净证据。

## 显存与帧率估算（issue 验收第 4 条）

RGBA32 每像素 4 字节。无滤镜缓存面积 ×k² ≈ **5.2 倍**；**带滤镜缓存的
分配随滤镜缩放进一步放大**——缓存分配含按逻辑 blur 量出的滤镜 padding，
blur ×k 后 padding 也 ×k（探针实证：40×40 内容 + blur 5 阴影的分配从
54×54 长到 **167×167**，放大 9.6×；不缩放滤镜的对照只到 124×124）：

| 缓存对象 | 修复前 | 修复后 | 依据 |
|---|---|---|---|
| 农场背景（1024 逻辑宽满幅，无滤镜 cacheAsBitmap） | ~3.2MB | **~16.5MB**（×5.2） | 逻辑尺寸直接 ×k² |
| 中型弹窗 ~400×300 + 阴影 | ~0.5MB（414×314） | **~3MB**（987×758，×5.8） | 内容 ×k² 为主；padding 双边各 +7→+37 设备 px，大窗占比小 |
| 图标/物料小件 ~60×60 + 阴影 | ~22KB（74×74） | ~180KB（212×212，×8.2） | 小件 padding 占比大：212 中 padding 贡献过半 |
| 探针件 40×40 + 阴影（实测锚） | 54×54 | **167×167（×9.6）** | 极端小件形态，padding 主导（对照不缩放滤镜只到 124） |
| 单 TextField backing | ~5.6KB（35×40 实测） | ~147KB（181×203 实测，×26） | 引擎 backing 合成 k²/维过采样，见下节 |

同屏稳态（背景 + 2-3 个弹窗 + 若干小件）增量约 **25-30MB**。分配放大
倍数随对象尺寸变化：**大对象趋近 ×5.2（内容主导），小对象可到 ×10
量级（滤镜 padding 主导）**——小件绝对量小（百 KB 级），大头是背景。
2016 年后中端机（GPU 共享内存 1-2GB 级）可承受，是「清晰」的必要成本；
低端机回退面是 k 门本身（windowW ≤ 860 时 rasterScale 回 1 自动零干预）。
若实机出现显存压力，唯一的 shim 内杠杆是密度钳制（densityFor 加上限），
属行为变更须立项——本单不做。

帧率：**静态缓存对象零新增开销**——缓存命中时每帧只是把缓存位图贴上屏
（修复前后一样，甚至因为不缓存就逐帧矢量重绘，缓存本来就是赚的）。
**动画对象每帧重绘的像素成本 ×5.2**（同一张缓存位图变大）：draw call
数不变，但缓存重拍的栅格化像素量按比例涨。农场上真正每帧 invalidated
的缓存对象很少（飘字/收获动画是短生命周期件），弹窗/背景是静态缓存。
**每帧全树扫描**是本 shim 引入的新开销，实测锚（合成树 1201 节点/
50 挂滤镜，eval 解释器）：稳态 7.2ms/帧——eval 是解释器，比 hxcpp
native 慢一到两个数量级；成本分解实测显示**逐节点开销主导**（防御性
children.copy() 已按实测移除，只省 ~10%），稳态下 signatureOf 仅对
50 个带滤镜对象拼字符串。native 外推（每节点 ~30-100ns 的简单字段读
+ isOfType）≈ **0.04-0.12ms/帧**，占 24fps 帧预算（41.7ms）的
~0.2%——与 DeviceFontLink 在 android 同相位每帧两扫的既有开销同级。
若实机 profiling 显示扫描超预期，shim 内降本空间是签名缓存表（成本
换复杂度，本单不做）。html5/桌面 k=1 时扫描整链早退（零成本）。

**文本 backing 的过采样成本（实测，登记为已知低效非缺陷）**：探针实测
TextField backing 每维放大 5.17 ≈ **k²**（面积 ×26：35×40 → 181×203）。
引擎代数：栅格空间宽 `__width` 已随缓存渲染 scale 乘了 k，backing 分配
`round(__width × pixelRatio)`（CanvasTextField.hx:111）再乘一次 k——
合成 k²/维。**「视觉正确」只对 canvas 路成立**（blit 时按
renderTransform 缩回缓存纹素密度，等于超采样抗锯齿；2026-12-28 #438
更正——旧文本把这句写成无条件成立）：Cairo 路（android 原生文本路径）
对**自身挂滤镜**的 TextField 是放大 k 倍不是过采样——
CairoTextField.render 刚写好的 `graphics.__bitmapScaleX = pixelRatio`
（openfl 9.5.2 CairoTextField.hx:179）被 CairoGraphics.render 的非
scale9Grid 分支重置回 1（CairoGraphics.hx:1859），CairoShape 再按整面
paint() 贴图——backing 实际纹素是 pixelRatio 倍密度、贴图却按密度 1
的整面画（#436 真机 2026-12-27 实证：昵称/金币/等级角标放大 k 倍）。
**node 探针（canvas 通道）覆盖不到 Cairo 与 GPU 路的差异**：canvas 路
用 `drawImage(canvas, 0, 0, width, height)` 显式按目标尺寸贴、缩放自动
抵消，同一缺陷在探针上不可见——Cairo 路的文字放大只在真机现形，仓库
里的机器面只有 Project.xml 的 haxedef 冻结守卫
（test/shim/ProjectXmlGlCacheGuardTest，#436/#438）。#436 用
`openfl_force_gl_cacheasbitmap`（仅 android，Project.xml 的 haxedef）
令缓存位图统一走 GPU 路、绕开 Cairo 子渲染器。过采样本身（每维多光栅化
k 倍像素）是引擎自身的文本栅格化合成方式（未缓存文本在放大舞台下同样
合成）， shim 无干净杠杆不改引擎就消不掉——绝对量可控（单个
TextField backing ≈ 147KB，一窗十件 ≈ 1.5MB，对比背景缓存 16.5MB 是
小头）。

## 已知边界与未验证面

- **CairoTextField**（cpp 桌面/移动原生文本路径）同样按 pixelRatio
  栅格化（类头核实），但其写好的 __bitmapScaleX 被 CairoGraphics.render
  重置——自身挂滤镜的 TextField 整面贴图**放大 k 倍**（#436 真机实证，
  机制与开关见上「文本 backing 的过采样成本」节；本条旧版「方向正确；
  未实测」已被真机推翻）。容器内无 cpp 运行环境，探针照旧测不到。
- **GL 专属面**（裁剪 flag、glScissor 行为）以引擎源码核实覆盖，真机
  GL 上未跑过——CI 的 android 构建只验证编译。
- **滤镜读回消费面（2026-12-27 #437 修订——旧版这句「普查 src/ 无
  滤镜读回消费点」是错的）**：2026-12-24 那次普查只看了翻译代码
  （qui 族只写不读），**漏了 src/shim/**——TouchInputRuntime 辉光三
  写点正是「读 filters → 增删一枚 → 整组写回」的读改写方，k>1 时
  读到缩放值写回触发整组再乘 k，叠乘到真机闪退（#437）。现况三家
  读 filters/__filters 的消费方与化解（**新代码读滤镜照此三选一**）：
  1. 要未缩放基值的读改写方 → `CacheHiResRuntime.baseFiltersFor`
     （TouchInputRuntime 辉光三写点已接，基值机制见上节）；
  2. 按「原值或 ×k 值」双兼容匹配的 → PopUpShadowPadRuntime.
     isShadowedPopUpAtK（matchScaled，timeline-filters.md 顺序契约节）；
  3. 帧序先于本扫描、永远读未缩放值的 → TimelineGlowRuntime
     （priority -999 先于 -1000，正确性顺序契约，**不要动 Main.hx
     三 shim 的安装序与 priority**）。
  读回面今后不再视为无人消费——新增读滤镜的代码按上列分流并登记。
- recentSigs 碰撞面见上「叠乘防线」节。
- **截获类产物滤镜偏粗**（`BitmapData.draw` 消费面——场景翻拍/过渡快照
  里的像素量纲滤镜比真实视觉粗约 k 倍）：**现行可达的一例**是
  BaseWindow 弹窗的关闭过渡（Move.Out 快照，见「随附坑」第 3 条暴露面 a）
  ——关窗淡变位图里阴影粗约 k 倍，瞬态；**#442 起 GPU 路该例已消除**
  （开关动画不再走快照，见 [popup-realmove.md](popup-realmove.md)），
  html5 软件路照旧。普查逐件与其余暴露面评估见该
  条；调查截获渲染回归（拍照合成、窗口过渡快照）时先读该条，不要往
  缓存密度方向查——路径不同源。
- **k 在 install 时取一次**——旋转/分屏改变窗口尺寸不重新取值：与
  PlayerBox.install 的一次性语义同级（其类头已登记「旋转/分屏不在
  覆盖」），不是本 shim 新引入的限制。
- **HiDPI 桌面（window.scale > 1 的 cpp/mac 视网膜类）的相干性**：
  该形态下引擎原生 pixelRatio = window.scale（如 2），而实际放大倍率
  k = windowW/1024（如 1.68）——引擎原生态是过采样（密度 2 放大
  1.68，锐利但费显存）。shim 介入后 density = k 恰好匹配放大倍率
  （理想采样点，同样锐利且更省显存），滤镜按 k 缩放与密度一致——
  方向全是改进；该形态不在验收「k=1 逐像素不变」的保护范围（k≠1），
  且无真机验证面，登记为方向正确未实测。html5 永不介入
  （rasterScale 的 `#if html5` 恒 1）。

## 测试面

- `test/shim/CacheHiResTest.hx`（write-tests 阶段冻结）：纯逻辑契约——
  密度门四态、缩放表逐型逐项、恒等透传、null 入 null 出、新实例不改
  输入。
- `test/shim/CacheHiResWiringTest.hx`（implement 阶段新增）：对象级接线
  ——树上缩放、嵌套到达、幂等不叠乘、游戏重写按新基值、k=1 全链零干预、
  透传型零干预、剪除、**离树再入树不叠乘**（recentSigs 防线）、无滤镜
  跳过。
- 渲染面不在 eval 单测（无渲染通道）——归探针 + CI/真机。
- 端到端运行时零干预实证（2026-12-24，A/B 对拍）：nodeboot 场景 harness
  逐字节确定（同二进制两次独立 boot 三帧哈希全同）；shim 装/不装两版
  二进制分别跑 refresh 场景（k=1 html5），3 个视觉检查点帧哈希逐位
  相同、请求序列一致——「html5/桌面逐像素不变」在真实游戏 boot 链上
  成立。注意 scenario 基线记录陈旧时视觉自回归红是**基线漂移**（如
  #321/#322/#323 改画面）而非本 shim 干扰：判读前先用同二进制双跑
  确认 harness 确定性，再做装/不装 A/B 归因。
