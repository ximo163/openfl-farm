# 弹窗开关动画真窗化（#442，shim 平台件，原版没有）

所有者真机反馈「弹窗开关动画卡顿」：开窗起步吞帧、过程发糊、收尾骤清晰
还顿一下，关窗点下去先卡再动。根因不在动画参数，在原版动画的**实现载体**
——GPU 路上换掉载体、语义逐字保持，是本页子系统。

- 判定核＋动画本体：`src/shim/PopUpRealMove.hx`
- 接入面（effect 字段替换）：`src/shim/PopUpShadowPadRuntime` 的姊妹
  `src/shim/PopUpRealMoveRuntime.hx`
- 阴影垫 alpha 跟随增补：`src/shim/PopUpShadowPadRuntime.hx` `syncPad`
- 诊断类别：`shim.DiagLog` `CAT_POPUPMOVE`（"popupmove"）
- 契约：`test/shim/PopUpRealMoveTest.hx`（动画语义 16 用例）、
  `test/shim/PopUpRealMoveRuntimeTest.hx`（替换闸六用例）、
  `test/shim/PopUpShadowPadAlphaFollowTest.hx`（垫层 alpha 跟随三用例）

## 为什么 android 不走原版快照动画

原版 `Move.as`（legacy/decompiled/main3_v_221/scripts/com/qzone/qui/effects/
Move.as:19-80）不直接动窗口：`getSnap` 先 `BitmapData.draw` 截 1 倍快照、
`setSnap` 隐藏真窗、移动快照 0.3 秒（`TweenEffect.duration=300`）淡入/淡出
加 30 像素（`Move.distance`）位移，收尾 `setPosition` 把终点位拷回真窗。
Flash 里截图便宜；openfl 的 android 目标上四宗罪（源码定位见
PopUpRealMove 类头「为什么存在」节）：

1. `getSnap` 的 BitmapData 可读 → `draw` 走 Cairo 软件渲染，窗口矢量/
   文字/滤镜在主线程重算一遍；
2. 补间起点取自上一次时间轴更新时刻（com/greensock/core/TweenCore.as:91），
   截图发生在其后 → 截图耗时从动画里扣，起步吞帧；
3. 收尾换回真窗：1 倍快照上屏被放大 k 倍（PlayerBox.rasterScale）发糊，
   真窗还要按 k 倍密度重建缓存（CacheHiRes 介入面）——骤清晰 + 再顿一次；
4. 关窗同构（Move.Out 先截图）→ 点关闭先顿一下。

**为什么直接动真窗就快**：进 PopUpLayer 的弹窗都挂阴影滤镜
（PopUpLayer.hx:112），#436 后本就建 GPU 缓存纹理；改 y 只标记位置变化，
改 alpha 对有缓存的对象不标记重画（openfl 9.5.2 DisplayObject.hx:2037
set_alpha 的 `!cacheAsBitmap` 条件）——动画每帧只是把同一张缓存贴到新
位置，窗口内容零重算。原本贵在「截图 + 重建缓存」，这两步全消失。

## 替换条件与接入面（翻译类一个字不动）

替换借 `TitleWindow.hx:26` 的 effect 物理字段（`BaseWindow.hx:41` ctor 赋
`effect = Move`）：`PopUpLayer.addPopUp` 先 addChild 再 `EffectManager.In`
（PopUpLayer.as:111-118），`playEffect` 读 effect 字段按名静态派发
（EffectManager.as:33-36）——窗口进弹窗层的一瞬把字段换成 PopUpRealMove，
派发一字不改就走新实现。挂点是 stage 的 **ADDED 捕获监听**：openfl 的
addChild 先落 `child.parent` 再派 ADDED，捕获链直达 stage，挂点时刻
parent 已就位、必早于随后的 EffectManager.In。

`maybeSwapEffect` 四条全中才换（单测逐条钉死）：GPU 路（`isGpuPath`，
与阴影垫同判据 `stage.context3D != null`，启动时算一次）+ 是 BaseWindow
+ 父级是 PopUpLayer + effect == Move（null/已换/其他形态都不动——幂等）。
渲染路判据成立时刻有讲究：android 的 Context3D 在窗口创建时落位
（Stage.__createRenderer 跑在 Application.createWindow 链、早于 Main
构造），故 install 时判一次即已定；html5 canvas 恒 null → install 直接
返回，零监听零行为差，原版 Move 照走。

**不受影响的窗**：disableAnimation 恒真的是 MessageView/
WelcomeTaskWindow/ContentWindow 三类（注意：商店/仓库/购买/确认窗**不带**
disableAnimation，是受影响的动画窗族——曾把两类写串，runtime 类头有更正
记录）——PopUpLayer 的 disableAnimation 分支（PopUpLayer.hx:77/:119）先于
派发短路，effect 换不换不可观测。tips/浮层不是 BaseWindow，类型闸天然
不中。

## 动画语义：与原版逐字对应

数值单一来源、创建时取样：时长读 `TweenEffect.duration`、位移读
`Move.distance`，不另抄一份（改静态值只影响之后创建的动画——TweenLite
补间的时长与目标本就创建时固定）。缓动＝TweenLite.defaultEase 的二次
缓出 `1-(1-p)²`（TweenLite.as:183-186）。开窗 from 补间（y 自 base+
distance 收向 base、alpha 0→1）、关窗 to 补间（y 自 base 去 base-
distance、alpha 1→0），x 不动。回调恰一次、参数表原样透传（null 表＝
零参调用，Move.as:43/:75 的 apply 语义）；结束清 `effectInstances`
（Move.as:42/:74）。动画期间屏蔽点击（原版真窗被 setSnap 隐藏点不到的
等价面＝mouseEnabled/mouseChildren 落 false），结束恢复**原来的**值。
关窗收尾 alpha 恢复 1（补间终点是 0，但窗口实例会被复用——半透明残窗
是缺陷）；中途打断走 `EffectManager.playEffect` 的 else 支
（EffectManager.as:38-41：先 complete 旧实例再直调新回调），complete
跳到与自然完成相同的终态且幂等——开关互串不留半透明窗、不启动第二条
动画。

**第一帧协议**（// changed for #442 round 2：review-impl round 2 驳回
「首拍起表」——openfl 的帧循环里 ENTER_FRAME 广播先于本帧渲染，advance
挂在 ENTER_FRAME 上、任何一拍都落在当帧渲染之前，首拍即起表会把首建缓存
的开销扣进起表后第一个帧间隔——正是要消灭的「起步吞帧」形态本身；坑记在
lessons 2026-12-29 round 2 条）：调用即 PENDING——alpha 置近零（**必须
>0**：恰为 0 时引擎跳过渲染，Context3DDisplayObjectContainer.renderDrawable
开头，GPU 缓存不会生成；0.01 是实现自决值，契约只钉 (0,0.1) 区间）、y 落
起点、鼠标屏蔽生效、登记 effectInstances。**开窗两拍制**：调用后第一拍
只做 prime——不消费时间、不起表、不动 alpha/y，这一拍之后的当帧渲染把
窗口以起步态画出、GPU 缓存在此生成，开销吃进近零 alpha 不可见的相位；
第二拍才起表（t0＝第二拍），即「计时从首帧渲染之后开始」的机器化表达。
**关窗无 prime**：起步态就是窗口当前的可见态、自显示以来每帧都在渲染、
缓存早已存在——无可 prime，prime 只会往点击与动画起步之间插一整帧可见
死时间（issue 根因 4 要消灭的「先顿一下」），故关窗首拍即起表；真链上
「开窗途中直关」不存在（EffectManager else 支只 complete+直调回调）。
受控钟（pinClock）与 advance 合成拍是单测观测面，生产 wiring 喂
`As3.getTimer()` 与原版 TweenLite 同钟同相位（ENTER_FRAME 帧驱动，
「帧驱动的不许改成时间驱动」）。

## 与 CacheHiRes / 阴影垫的关系

- **CacheHiRes 暴露面 a 不再适用于这些窗**：cache-hires.md「随附坑」
  第 3 条（关窗过渡快照里阴影粗约 k 倍）的现行可达一例是 BaseWindow 的
  Move.Out 快照——GPU 路换真窗后**关窗不再产生快照**，该瞬态失真对
  BaseWindow 族消失（html5 软件路仍走原版 Move，该条照旧）。
- **阴影垫（#329/#439）**：原版动画期间真窗 visible=false，#439 让垫层
  跟随显隐；本实现真窗全程可见，显隐面退化成稳态恒真，跟随面转到
  **alpha**（`syncPad` 增补 `pad.alpha = popup.alpha`，变化计入返回值、
  稳态幂等）——否则 0.3 秒里垫层矩形以满强度抢先于近零 alpha 的窗口
  出现（#329 时是 60% 黑，#451 起是不透明灰，跟随契约不变）。剪除判据
  （pruneOrphanPads）不动：关窗收尾 removedEffectEnd 摘树后垫层照剪。
- **偏差候选（登记型）**：「弹窗动画由移动快照改为移动真窗口」——
  shim 类头已点名，spec/deviations.json 由人登记（agent 不写 spec/）。

## 诊断行（popupmove 类别）

每轮开/关动画结束（含中途打断）恰一行，DEBUG 级：

```
open|close frames=<n> maxFrame=<ms>ms|na firstShow=<ms>ms|na
```

- `frames`＝本动画消费的 advance 拍数（开窗含 prime 拍——它也是推进
  状态机的一拍且 prime 帧确实被渲染；PENDING 中打断＝0、prime 后起表前
  打断＝1）；
- `firstShow`＝起表拍 nowMs−调用时刻（关窗同式）；开窗的起表拍在 prime
  渲染之后，故 firstShow 覆盖缓存构建引发的首次显示延迟——「卡顿来自
  动画还是内容构建」的判读位；未起表被打断渲染 `na`；
- `maxFrame`＝起表拍之后逐拍间隔（nowMs−上一拍）的最大值——纯动画
  推进期内的最长帧（起步吞帧看 firstShow、过程掉帧看 maxFrame）。
  **prime 区间不进样本**——它的开销已由 firstShow 捕获，混进 maxFrame
  会把「构建耗时长」误读成「动画掉帧」（round 2 更正的口径）；起表即
  完成/起表拍后被打断＝无样本渲染 `na`（landpick 的 dur=na 同款防御位
  语义）。

健康判读口径（与 [diag-log.md](diag-log.md) 弹窗动画行同源；round 3
更正——曾按 60fps 写期望帧数/帧预算，与真机帧率矛盾）：本类别只在
native GPU 路出现，而 native 消费 Project.xml 的 fps="24"（lime Window
构造经 CFFI 做底层节流；html5 不消费 frameRate 是 #111 的坑——且 html5
软件路本就不接本类别），FrameRateGlue.applyAtFirstFrame 又无目标条件把
stage.frameRate 钉 24——判读一律按 24fps：一拍 41.7ms、maxFrame 帧预算
41.7ms；期望拍数按离散计数推（frames 连起表拍、完成拍都计）＝300ms
补间需 ceil(300/41.7)＝8 个推进拍——关窗 frames＝9（起表拍+8）、开窗
＝10（再含 prime 拍），节奏抖动 ±1。

期望值逐字钉死在 PopUpRealMoveTest（`drainLines` 取走即清的拷贝语义，
TouchGestureAuditModel 同款纪律）；生产接线在 PopUpRealMoveRuntime 的
ENTER_FRAME 监听里逐条落盘（DEBUG 过 debugEnabled 开关，
TouchInputRuntime.flushAuditLines 同款分流）。

## 测试与盲区（诚实声明）

三个契约文件各钉一半：动画语义（PopUpRealMoveTest，真 EffectManager
派发链驱动打断路径）、替换闸（PopUpRealMoveRuntimeTest，真 BaseWindow/
真 PopUpLayer 手动布父子形态）、垫层 alpha 跟随（PopUpShadowPadAlphaFollow，
真 addPopUp/removePopUp 全链）。**eval 上不可驱动、登记 unverified** 的：
install 的 ADDED 捕获挂点与真帧循环接线（判定核已单测收口）、真机 GPU
路上的动画流畅度与诊断数字（所有者装新包后按上节行格式判读）、html5
画面零差（CI web-build/web-smoke 与画面比对兜底）。
