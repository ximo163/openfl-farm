# 时间轴滤镜渲染修复（timeline-filters：真机白描边暗晕 + 弹窗透底发白）

> 子系统：`src/shim/TimelineFilters.hx`（decode + census 登记面，纯逻辑）
> + `src/shim/TimelineGlowRuntime.hx`（症状 1 白光强度补偿的实例级接线）
> + `src/shim/PopUpShadowPad.hx`（症状 2 阴影参数/色彩学纯逻辑）
> + `src/shim/PopUpShadowPadRuntime.hx`（症状 2 阴影垫底的实例级接线，
>   round 2 起含载体甄别与垫层剪除）
> + `tools/Issue329Probe.hx`（双症状渲染实证探针，14 项 verdicts）。
> 出处 issue #329（2026-12-25 所有者真机反馈：长按土地详情浮层白描边
> 变暗晕、叠层弹窗透底发白）。平台胶水，无 legacy 对应物——修的是
> openfl/lime 与 Flash 播放器的引擎行为差。**动手前先把
> [cache-hires.md](cache-hires.md) 读了**——两 shim 同挂 EXIT_FRAME、
> 同用签名幂等 + recentSigs 叠乘防线模式，且相互之间有正确性顺序契约
> （见下「与 CacheHiRes 的顺序契约」节）。

## 两症状的机制（闭案结论，非推测）

### 症状 1：白光描边变暗晕（strength 丢失）

时间轴自带的发光滤镜挂在**文本框**上（farmui_full_v_40 char#184
FarmInfoPlus 的 healthText/growText/stepText，census 白光 3/3/10 族
恰 7 条）。真机上文本滤镜落进软件路 Canvas/Cairo 的 `__applyFilter`——
**lime 8.3.2 ImageDataUtil.gaussianBlur（:644）的 strength 形参从不传
给 StackBlur.blur（:661 调用点丢参）**，强度 10 的白光被画成强度 1，
深色泥地上只剩弱晕（修复前最亮晕像素亮度 59 vs 修复后 255）。
**这是 haxelib 引擎缺陷，issue 硬约束不改 haxelib**——shim 侧等效
画法：把族滤镜展开成 N=round(strength) 遍同一 GlowFilter（strength
字段保持原值）叠进 filters 数组，alpha 多遍累乘 ≈ Flash 的 strength
后处理语义。N 扫描验证：N=10（=strength 10）晕像素达 255 实心白，
N=7 只到 225——展开遍数必须取 round(strength) 不能少。

为什么**不**改 strength 字段放大：软件路根本不读 strength（丢参），
GPU 路 BlurAlphaShader 只在最后一个模糊遍应用 strength，放大会把
alpha 早钳到 1 成实心色块——不是 Flash 的描边语义。

为什么只碰白光 3/3/10 族：差分证据——同一真机上代码路
Style.getTextGlowFilter()（GlowFilter(0xFFFFFF,1,3,3,**7**)）挂的
「金币」描边正常。代码路滤镜不在 census 表内（冻结测试
test_census_disjoint 钉死），按 census 值签名匹配天然不碰它——
「现有描边不变差」的机器面。census 里另有 strength 10 的非白光族
（FFFF99 黄 2/2/10 等 11 条）与低强度 glow 69 条（s=1）——它们的
渲染失真与症状 1 同根（strength 丢失），但**不在 issue 症状内、
无真机带病证据**（黄光是悬停高亮非描边，s=1 无强度可丢），本 shim
不介入；若后续真机报告它们失真，扩容方向是放宽 familySigs 的族键
（census 表已有全量值），须立项。

**#436 之后 android 不再展开（// issue #438 增补，2026-12-28）**：
#436 在 Project.xml 打开 android 的 `openfl_force_gl_cacheasbitmap`
（带滤镜文字改走 GPU 着色器路的开关，机制与 Cairo 放大链见
[cache-hires.md](cache-hires.md)「文本 backing 的过采样成本」节）——
本族文本框的缓存位图改走 GPU 路，滤镜 strength 在 BlurAlphaShader
**真生效**，「软件路丢 strength」的病不在这条路上；白光再展开
N 遍会与 strength 叠乘、土地详情三行字的白边过粗。因此
TimelineGlowRuntime.install 按编译期开关转调 installGated（开关读值
显式化参数——#if 极性在 eval 编译期不可观测，#321 提线教训）：
定义该 define 的构建（android）**完全不启用**，未定义的构建
（html5 canvas/桌面）照常——**现在只有软件渲染的目标才需要展开**，
html5 行为不变。机器面：test/shim/TimelineGlowGpuGateTest（闸开三无
/闸关全装/幂等/install 转调极性/install 函数体 define 源文本契约）
+ test/shim/ProjectXmlGlCacheGuardTest（haxedef 冻结）。

### 症状 2：弹窗透底发白（GPU 路阴影合成衰减）

Flash 里挂窗口容器上的 DropShadowFilter 阴影**先画在窗口之后的场景
上**，半透明底板（WindowBg 0xF8FDFF alpha 234/255）透出被阴影压暗
的场景——板色发灰压得住背景。openfl 缓存位图管线把窗口整棵子树
连同滤镜合成进自己的缓存纹理，两路命运不同：

- **软件路（html5 canvas，症状不复现）**：阴影在纹理内全强度存在，
  板在其上正常混色——板心实测 237,241,243 ≈ PC 236,241,244，
  引擎自己就是对的；
- **GPU 路（android 真机，症状现场）**：CombineShader
  `out = src + glow*(1-src.a)`——阴影按 (1−板alpha)=0.083 加权，
  板下阴影几乎归零，纹理盖场景时板下无影、透出亮场景——发白。
  真机取色 246,252,252 ≈ 无阴影计算值，是带病证据链。

修法（issue 明示可用等效画法）：**只在 GPU 路**（`stage.context3D
!= null` 闸门）给每个挂 Style.getShadowFilter 同值阴影的弹窗插入
同级前驱垫层 Sprite——在窗口之下、遮罩之上。软件路**零干预**
（再垫会双重压暗：实测 232,236,238 偏暗违验收）。垫层不叠滤镜
（避免重入缓存吞影），是纯色矩形——**#451（2026-12-30）把填充
从 #329 的黑@0.6 改为不透明灰 0x666666 alpha 1、几何改为底板皮肤
视觉边界四边各收 4px、去掉 (3,3) 偏移、并加「皮肤是 WindowBg 才有
垫层」第三闸**。改因与推导：半透明垫层下背景照样透上来，正是真机
「底板透出后面窗口和文字」与「右下硬黑边」的病根；不透明灰垫层把
底板合成钉成 236,241,242（与 PC 236,241,244 每通道 ≤2，落在 ±5
验收带内、且与后面画面无关），四边收幅按 char#551 的贝塞尔圆角
（控制点在角心的二次弧，最深 3.1px）+ 2px 不透明描边推出几何最小
≈3px、取 4px 收口——垫层永不从圆角/边框外露。皮肤非 WindowBg 的
窗口（PostWindowBG 公告板等，填充本就不透明、无透底病）不垫——
不透明灰垫层会从它们的透明区域漏出来。全部依据与 PostWindowBG
裁决写在 PopUpShadowPadRuntime.hx 类头「垫层画法」节；#329 时代的
「硬边矩形」「右下双重阴影」两条偏差候选随本改作废（垫层不再外露，
双重阴影不复存在）。

## 与 CacheHiRes 的顺序契约（正确性，踩过即死的雷）

两 shim 同挂 EXIT_FRAME。**TimelineGlowRuntime 必须先跑**
（install 在 CacheHiResRuntime 之前 + priority -999 先于其 -1000）：

1. 族签名按 census **原值**（blur 3）匹配；
2. CacheHiRes 在 android（k>1）把 blur 缩放 ×k（3→6.86）；
3. 若 CacheHiRes 先跑，TimelineGlow 看到的是缩放值、签名永不命中
   ——症状 1 修复在真机整链死掉，且 **html5 容器内不可见**
   （k=1 时 CacheHiRes 恒等零干预，顺序无所谓，探针全绿照藏雷）。
   OrderSim 模拟实锤（2026-12-25）：反序 count 恒 1。

正确序下两者复合：展开（遍数乘）→ 缩放（参数乘），10 枚 blur 3
各缩成 blur 3k，帧 2 双侧幂等（缩放后值不在族签名空间，扫描天然
跳过）。单元测试 test_composes_with_cachehires_scaling_at_android_k
与 test_reverse_order_kills_expansion 钉死这条契约。**改任何一侧的
挂钩点/priority/安装序前，先跑这两个测试理解为什么不能反。**
**#438 增补**：android（GL 缓存路）TimelineGlow 已不 install，本序
契约的实践面只剩 k=1 的 html5/桌面零干预面——但「反序杀链」的机制
结论保留：任何两侧都启用的构建上序仍必须如此，两用例继续在守。

**PopUpShadowPadRuntime 与 CacheHiRes 的值域交互（同族第二雷，
2026-12-25 PadOrderSim 实锤）**：垫层扫描在每帧先于 CacheHiRes 跑
（同 priority -1000、注册序先），帧 1 看到窗口阴影的原值
（5/45/…/5/5）——但 CacheHiRes 当帧把像素量纲 ×k 重写后，**帧 2
起扫描看到的是缩放值**（11.4/45/…/11.4/11.4）。只按原值匹配会让
垫层同步在 android 帧 2 起死掉（窗口移动/进出场后垫层冻结在插入
几何）。化解：isShadowedPopUpAtK 的像素量纲三元（distance/blurX/
blurY）接受**原值或 ×k 缩放值**两元组——缩放是确定性乘算不是
模糊匹配，angle/color/alpha（scale-invariant）仍精确等值，census
时间轴阴影（angle 44.999/distance 0）两值域都不误命中。k 显式化
传参（无参版取 PlayerBox.rasterScale() 但 html5 编译期恒 1，eval/
node 测不出 k>1 形态——单测与探针经 isShadowedPopUpAtK/scanTree
的显式 k 参制造真机形态）。测试 test_match_scaled_tuple_at_android_k
与 test_scaled_tuple_differs_from_original 钉死接受域的存在理由。

## 结构

```
Main.hx 构造链（顺序即契约）：
  TimelineGlowRuntime.install(stage)     ← priority -999，先派
    （#438：定义 openfl_force_gl_cacheasbitmap 的构建——android——
    空转，见症状 1 节；软件渲染目标照常装）
  PopUpShadowPadRuntime.install(stage)   ← priority -1000
  CacheHiResRuntime.install(stage)       ← priority -1000，后派

TimelineGlowRuntime.tick()（每帧 EXIT_FRAME）：
  generation++ → scanObject 全树递归：
    hasFamilyGlow（族签名 O(1) 查）→ entries 签名对账幂等
    → expandFilters：族滤镜原位展开 N=round(strength) 遍、
      非族透传保序 → recentSigs FIFO(256) 记录展开签名（叠乘防线）
  → 剪除本代未见（离树）条目

PopUpShadowPadRuntime.tick()（每帧 EXIT_FRAME）：
  isGpuPath(stage)（context3D != null）→ 非 GPU 整帧零干预
  → scanTree/scanNode 全树递归：
    isCarrier = isShadowedPopUpAtK（filters 逐字段对 Style.getShadowFilter
      同值 5/45/0/0.6/5/5，接受 ×k 缩放值）**且父容器 Std.isOfType(…, PopUpLayer)**
      ——round 2 载体甄别：同值元组三处挂点里只有 addPopUp 的载体父级
      是 PopUpLayer（ToolTip/PlaneWindow 零干预；不按 modal 兄弟结构收窄）
    → ensurePad（父容器硬闸同判据）：同级前驱插入/几何与显隐同步
      （尺寸变化才重画，位置逐帧直写——进出场效果跟随；显隐跟随见
      下「垫层显隐跟随（#439）」节）
    → PopUpLayer 容器 pruneOrphanPads：「上方邻居不再是载体」的垫层当场
      removeChild——原版清理链不认识垫层（removePopUp 只删 modal 与弹窗
      本体），剪除责任在插入者（round 2 缺陷 1 修法）
```

## 垫层显隐跟随（#439，2026-12-28 真机关窗残影）

关窗走 `Move.Out`：`TweenEffect.setSnap` 把真窗口设为 `visible=false`、
换快照位图用 0.3 秒（`TweenEffect.duration=300`）上浮淡出，结束后才把
窗口移出显示树。这 0.3 秒里**窗口仍在树上、仍挂着阴影滤镜——isCarrier
照样判真、垫层不会被剪除**：垫层若不看显隐，会以全强度独留屏幕到
动画结束（真机现象：窗口先消失，原地留一块垫层色矩形过一会才没——
#329 时是 60% 黑，#451 起是不透明灰，机制与显隐契约不变）。开窗
`Move.In` 同构：快照淡入期间真窗 hidden，垫层插入即满强度可见则矩形
先于窗口出现。

修法（issue 硬约束：只改 shim，不改 Move/TweenEffect/PopUpLayer 翻译类；
不改 isCarrier/pruneOrphanPads 判据；不靠删建垫层实现显隐）：`syncPad`
在几何同步之外**同步 `pad.visible = popup.visible`**——隐藏变化计入
「是否有变更」返回值、两个稳态（可见/隐藏）重扫幂等。过渡期阴影由
快照位图自带，垫层**不做淡入淡出**（快照本身就是窗口+阴影的位图，
垫层只须在整个过渡期间完全退场）。「隐藏」与「离树」是两件事：
隐藏期间垫层留在树上（test_pad_hides_*），补间结束真离树后仍由
pruneOrphanPads 照剪（test_hidden_window_removed_still_prunes_pad）——
两条机制互不替代，契约钉在
`test/shim/PopUpShadowPadVisibilityTest.hx`。

**#442 增补（GPU 路跟随面转到 alpha）**：#442 把 GPU 路的开关动画换成
移动真窗（shim.PopUpRealMove，见
[popup-realmove.md](popup-realmove.md)）后，真窗**全程可见**——本节的
显隐跟随在 GPU 路退化成稳态恒真（仍保留，软件路照走原版 Move 用它），
跟随面转到**alpha**：`syncPad` 另同步 `pad.alpha = popup.alpha`（垫层随
窗口淡入淡出，不以满强度抢先/独留——本节现象语言的 alpha 通道版；
垫层色随 #451 换不透明灰，跟随契约不变），契约钉在
`test/shim/PopUpShadowPadAlphaFollowTest.hx`（手写相位 + 真开/关窗链
两半）。

幂等机制与 CacheHiRes 同模式：set_filters 逐项 clone，实例同一性
不可用，一切对账靠值签名；recentSigs 防离树重入叠乘（对象离树剪
条目后引擎克隆保持展开值，复用再入树凭签名命中记忆不重新展开——
无记忆会 ×N²）。

## review-impl round 1 驳回面（write-tests 回炉 2026-12-25，契约已钉死）

implement attempt 1 的 **PopUpShadowPadRuntime 侧**被 review-impl
round 1 以两条代码级缺陷驳回（症状 1 侧 TimelineGlowRuntime 的实现、
契约、普查登记均过硬，未驳回）：

1. **垫层永不清除**：原版清理链不认识垫层——removePopUp 只删 modal
   （PopUpLayer.hx:60）与弹窗本体（:87-94 removedEffectEnd），ToolTipLayer
   收尾只删提示本体（:148-155 removeEffectEnd）。attempt 1 全类无任何
   removeChild 路径，每次关窗/收 tooltip 都把 60% 黑、窗口原尺寸的垫层
   永久留在层里，逐次累积。
2. **值元组匹配假阳性**：「addPopUp:112 是唯一的批量挂阴影点」不成立
   ——Style.getShadowFilter 同值元组在移植代码有**三处**挂点
   （PopUpLayer.hx:112 / ToolTip.hx:81 QUI 工具提示 / FarmLandController
   .hx:324 PlaneWindow 直挂 stage），值匹配器无法区分，tooltip 底下被
   塞全包围盒黑方块（ToolTipSkin 圆角透明角+3px 外扩全是黑边）——在
   没病灶的地方制造 Artifact，违「现有不变差」。

implement round 2 的验收契约已落 test/shim/PopUpShadowPadLifecycleTest
（对 attempt 1 即红，13 断言；round 2 落地后全绿）：

- **生命周期**：垫层随载体离树移除（扫描对账）——真 addPopUp/
  removePopUp 路径后垫层必须消失、开关循环不累积、关顶层只剪顶层垫
  （底层垫不误剪）；
- **甄别按父容器身份**（确为 PopUpLayer），ToolTip/PlaneWindow 同值
  元组零干预；**非 modal 弹窗同样是载体**（ComboBox.hx:251
  `addPopUp(this._dropdwon, false, false, …)` 无遮罩兄弟）——不得改用
  「modal 兄弟在场」结构特征收窄：PlaneWindow 真实形态就带 modal 兄弟
  （FarmLandController.hx:318-325 modal 先挂 stage、plane 后挂）。

round 2 落地形态（2026-12-25，PopUpShadowPadRuntime.hx 类头同述）：

- 甄别 = `isCarrier`（isShadowedPopUpAtK **加** 父容器
  `Std.isOfType(parent, PopUpLayer)`——import 翻译类是 TouchInputRuntime
  既有先例，attempt 1「不 import 翻译类」的洁癖给假阳性面让路）；
  ensurePad 自身再闸一次同判据，「垫层只进 PopUpLayer」是函数级不变式。
- 剪除 = scanNode 对每个 PopUpLayer 跑 pruneOrphanPads：「上方邻居不再是
  载体」的垫层当场 removeChild（自愈面：双垫叠一个载体、垫落到非载体
  兄弟上，同判据一并清掉）。
- 修法不碰「值元组匹配」本体：isShadowedPopUpAtK 保持原值/×k 两元组
  接受域不变（CacheHiRes 交互契约、PopUpShadowPadRuntimeTest 五断言
  原样绿）——甄别是**加在值匹配之上**的父容器闸，不是改匹配键。

**tools/Issue329Probe.hx 的 structureScene 已同步**（round 2）：GPU/软
两景的父级从裸 Sprite 换真 PopUpLayer 实例（甄别落地后裸 Sprite 父级
不再是载体，不换则 s2_gpuPad* 三 verdicts 翻红）；新增两条 verdicts：
s2_padPrunedOnCarrierExit（载体离树重扫垫层清零——pre-fix 实证红）、
s2_tooltipZeroIntervention（ToolTip 同值元组零干预——pre-fix 实证红），
共 14 项。

## 全资产普查清单（issue 要做什么 #3 的机器面）

census() 范围钉在**主界面常驻六库**（129 行：farmui2_v_58 ×42、
lite_ui_v_0 ×24、farmui_full_v_40/farmui1_v_42 各 ×20、water_ui_v_0
×15、commonui_v_12 ×8；116 glow + 14 shadow，有一行同时两型）。

**全资产普查**（#408 已机器化交付，完整清单见
[timeline-filters-census.md](timeline-filters-census.md)——196 库逐行
表、两口径对账、全局分布与重跑方法都在那页，工具
`tools/scan_timeline_filters.py`）：宽口径 **196 库 11441 行**、严口径
**194 库 11422 行**。此前两轮手扫各报一数、差 2 库 19 行的谜底是
口径差——Crop_1043_3（1× GradientGlow）与 h_4（18× Bevel）的原版
滤镜被 haxelib swf 导出器丢型成 `"filters": []`，宽口径（filters 键
在场）照数、严口径（有解码产出）不数。实例分布：glow 8442 / blur
2759 / colormatrix 287 / shadow 49。glow 强度分布大头：s=1 五千余、
s=3 ×1782、s=10 ×58。行数大库：plane_v_0 ×2305、a1593_1 ×898、
a1119/1120/1121_1 各 ×498（活动/作物库主导）。

关键裁决事实（全资产面）：

- **白光 3/3/10 文字族在全资产内恰 7 行——与六库 census 完全同集**
  （FarmInfoPlus healthText/growText/stepText、MCFishTip growText/
  stepText、Animalnfo info、ProductInfo info）。症状 1 族不存在于
  六库之外——census 范围裁决被全量数据后验证实，无漏网成员。
- strength≥10 的滤镜在全资产面共 **90 枚（glow 61 + shadow 29）**：
  最大族是 shadow E2B28B/1/1/s10 ×25（作物库投影，阴影型不受本
  shim 管——症状 2 只涉代码路 Style 阴影）与 glow 709C32/5/5/s10
  ×15、62892C/5/5/s10 ×7（绿色装饰光，作物/活动库）。本节旧文的
  「96 例（glow 71 + shadow 25）」是 implement 阶段手扫的合计错数
  ——#408 机器化复扫后废弃（族级点名全部复现，错只在合计）。这些
  与症状 1 同根（strength 丢失）但**不在 issue 症状内、无真机带病
  证据**，本 shim 不介入——介入面收窄理由见下。

六库内分布（census 表值）：

| 滤镜参数族 | 条数 | 介入？ |
|---|---|---|
| FFFFFF/1/3/3/**10** 白光文字描边 | 7 | **是**——症状 1 族，展开 10 遍 |
| FFCC00/1/5/5/1 黄光（产量/标题装饰） | 48 | 否——s=1 无强度可丢 |
| FFFF66/1/3/3/1 浅黄 | 7 | 否——同上 |
| FFFF99/1/2/2/**10** 黄 2/2 | 5 | 否——非症状族，无带病证据 |
| FFFFFF/1/5/5/**10** 白光 blur 5（FishUnlockBg） | 2 | 否——非症状族（blur 不同键） |
| strength 10 其他（E7E0E7/FB1FFF 等） | 4 | 否——同上 |
| s=1 其余 glow | 69 | 否——无强度可丢 |
| DropShadow 时间轴阴影（distance 多 0） | 14 | 否——症状 2 只涉代码路 Style 阴影 |

「确认一起修好」的裁决（implement 阶段，2026-12-25）：**strength 丢失
是全 strength>1 时间轴 glow 的同根病**（全资产面 s=3 ×1782 与 s=10
×58 在软件路全都渲染成 s=1），但 issue 验收只钉白光 3/3/10 文字族，
其余高强度族无真机带病证据（装饰性发光非深色底描边，strength 差异
肉眼不可辨；作物/活动库的 green glow 挂在彩色内容上非文字描边）。
介入面刻意收窄在症状族——familySigs 从 census 表按值派生，扩容是
改键不改进制。若真机后续报告其他族失真（候选排头兵：s=3 大队列
1782 例——它们渲染成 s=1 后发光范围不变只变稀，视觉差微弱；
709C32/62892C 绿色 strength 10 族），按 census 值逐族放宽即可，
不必再普查。

## 实证探针（tools/Issue329Probe.hx）

node + SoftCanvas 软光栅通道（CacheHiResProbe 同款），14 项 verdicts
单行 JSON（round 2 加 s2_padPrunedOnCarrierExit /
s2_tooltipZeroIntervention 两条）。关键实测数：

| 量 | 修复前 | 修复后 | 判据 |
|---|---|---|---|
| 症状 1 halo 最亮像素亮度 | 59（弱晕） | **255**（实心白描边） | s1_postHaloBrighter |
| 代码路 GlowFilter(…,7) 哈希 | 53d43a30 | 53d43a30（逐字节不变） | s1_codePathUnchanged |
| 症状 2 板心色 | 249,253,255（发白） | **236,240,242** | s2_postMatchesPC：与 PC 236,241,244 每通道 ≤5 |
| GPU 路垫层插入/幂等/位置 | — | 插入 1 枚、重扫不重复、紧随窗下 | s2_gpuPad* 三 verdict |
| 软件路干预 | — | 零（padCount 恒 0） | s2_swZeroIntervention |
| 载体离树后垫层 | 留（永久黑块） | 重扫清零 | s2_padPrunedOnCarrierExit |
| ToolTip 同值元组 | 被垫黑方块 | 零干预 | s2_tooltipZeroIntervention |

RED-before-fix 实证：neuter 两 runtime 后 s1_preHaloWeak/
s1_postHaloBrighter/s2_gpuPad*/s2_padDirectlyBelowWindow 五项转红，
恢复后全绿；round 2 两条对 attempt 1 实证红（pre-fix 运行
padPrunedOnCarrierExit=false / tooltipZeroIntervention=false）、round 2
落地后 14 项全绿——验收第 3 条「渲染测试修复前红」的机器面。

## 已知边界与未验证面

- **GPU 路行为在容器内无法实证**（无 GL 上下文）——isGpuPath 闸门、
  垫层在真机合成序中的实际表现只有真机验收能定。探针的 popupScene
  是 GPU 现实的**模型**（filterless 窗 + 垫层），不是真 GPU 渲染。
- 症状 1 的机制链「真机文本滤镜落软件路」以引擎源码核实（文本框不
  走 GPU 滤镜管线），真机渲染器分流未实测。
- 帧脚本写滤镜落后一帧的残差与 CacheHiRes 同（FarmInfoPlus 单帧素材
  实例化即落定，不受影响）。
- 游戏代码读回 filters 值会读到展开的 10 遍数组（长度变形）——普查
  src/ 无 filters 长度/枚举消费点（qui 只写不读），登记为已知失真。
- ~~垫层硬边 vs Flash 柔边的差异~~ **（#451 作废）**：垫层自 #451 收进
  底板皮肤边界内、不再外露——边缘锐度问题不复存在。
- ~~右下双重阴影（round 1 补披露，deviations 候选第二条）~~ **（#451
  作废）**：双重阴影的前提「垫层在 (3,3) 偏移处外露」随收幅/去偏移
  消除，窗外圈只剩窗口自身滤镜画的那圈软阴影（与原版一致）。
- **#451 新偏差候选（登记型，shim 头注已点名事实照抄）**：弹窗底板
  由半透明改为**视觉上不透明**——垫层 0x666666 alpha 1 把板色与后面
  画面解耦，效果等同底板不透明但不改素材。色彩天花板：底板 234/255
  盖灰 102 的 B 通道算术上限 242.40，PC 实测基准 244 差 1.6（在 ±5
  验收带内，「视觉上不透明」是结构保证、色值是近似锚）。公告窗
  （PostWindowBG 皮肤）填充本就不透明、无透底病，按裁决不垫。全画法
  与推导登记在 PopUpShadowPadRuntime.hx 类头「垫层画法」节。

## 测试面

- `test/shim/TimelineFiltersTest.hx`（write-tests 冻结）：decode 表
  四型 + census 登记面（六库 129 行/族完整性/代码路不相交）。
- `test/shim/PopUpShadowPadTest.hx`（write-tests 冻结）：阴影参数单一
  来源/偏移截断/底板事实/over 合成四列表（236,241,244 ≤5）。
- `test/shim/TimelineGlowRuntimeTest.hx`（implement 新增）：展开表/
  族识别/扫描幂等/×N² 防线/**CacheHiRes 顺序契约两测试**。
- `test/shim/PopUpShadowPadLifecycleTest.hx`（write-tests 回炉 round 1，
  对 attempt 1 即红，round 2 落地后全绿）：载体生命周期（真 addPopUp/
  removePopUp 路径——垫层随载体离树剪除、开关循环不累积、关顶层只剪
  顶层垫）与载体甄别（ToolTip.hx:81/FarmLandController.hx:324 同值元组
  零干预、非 modal 弹窗 ComboBox.hx:251 仍是载体）。
  PopUpShadowPadRuntimeTest 三处树测试的父级同步换真 PopUpLayer 实例
  （// changed for #329）。
- `test/shim/PopUpShadowPadVisibilityTest.hx`（// issue #439）：垫层
  显隐跟随——hidden 后垫层隐藏仍在树上、恢复可见同步恢复、首扫
  hidden 插入即不可见、双稳态重扫幂等、隐藏窗口离树照剪（机制与
  契约见上「垫层显隐跟随」节）。
- `test/shim/PopUpShadowPadOpaqueTest.hx`（// issue #451）：不透明灰
  垫层契约——padFill 0x666666@1、背景无关的合成钉死 236,241,242
  且与 PC 236,241,244 ≤5、垫层矩形严格收进皮肤视觉边界四边、移动/
  缩放跟随、越界子件不影响几何、非 WindowBg 皮肤（PanelSkin/裸
  Sprite）零垫层、过小底板（2×2）不画也不报错。
- 渲染面归探针 + CI/真机（eval 无渲染通道）。
