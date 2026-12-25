# 时间轴行为对拍门禁（T3）

给下一个 agent / 接线的人：issue #56 的 T3 门禁怎么跑、判定语义是什么、
盲区和诚实红怎么读。画面比对的「时间轴行为」半边归它管（另一边是场景
连拍）；它**不渲染**、不比像素，只比播放头行为序列。

## 职责与组成

期望序列从 swf **结构**静态提取（帧数/标签表/脚本帧位），实跑序列由探针在
html5 同一套运行时上**固定步长推进**录得，逐项 diff，报告定位到「哪个符号
哪一步哪一项」。全清单（2026-12-17 #249 后 4598 资产）一条命令跑完。

| 文件 | 内容 |
|---|---|
| `tools/TimelineGate.mjs` | 编排 CLI：编探针 → 读清单/libraries.xml → **zip 腐蚀防护闸门**（#358，见下「zip 腐蚀防护」节）→ **批量模式**跑探针（BATCH_SIZE=40 资产一进程摊掉 node boot，限宽并发池 `--jobs N`，缺省 `os.availableParallelism`；缺行/坏行资产降级回单资产重跑归因）→ 聚合大报告按清单序逐字节同构（stdout + `export/timeline-gate/report.txt`）。`--only <子串>` 调试、`--self-check` 注入自检（单资产语义，不走批量）。为什么批量：#249 入库把清单拉到 4598 资产，单资产一进程的 boot 开销（~0.5s CPU/资产）在 CI 撞 60m 作业墙——attempt-1 实证门禁步 40 分钟未跑完被砍（2026-12-17） |
| `tools/TimelineProbe.hx` | 实跑侧探针（编译到 `export/timeline-gate/timeline-probe.js`，出口单行 JSON；期望侧提取同进程）。步进语义逐字复用 `tools/StepAnimate.hx`（stopTree/stepTree/根 `(currentFrame % totalFrames) + 1`）。`--batch <listfile>`（行 `<swf>\t<zip>`）逐资产一行 JSON 即时落 stdout（writeSync），每资产重置步号/事件归属/日志缓冲增量——每行与同资产单跑逐字节同构 |
| `tools/tools/TimelineExtract.hx` | 期望侧提取器：swf 字节 → 结构 JSON。format 3.7.0 Reader 主路 + 自带标签走查 fallback（a6291_1） |
| `test/tools/TimelineTypes.hx` | 两侧共用的纯数据形状（typedef） |
| `test/t3/TimelineSpec.hx` | 期望侧派生：多帧剪辑/步数/每步 currentFrame/标签命中/圈数终点（公式钉死，见下） |
| `test/t3/TimelineDiff.hx` | 比对器 + 人读报告渲染；探针与单测复用同一份 |
| `test/tools/import.hx` | 布局钥匙：把 package tools 里契约测试的未限定名 `TimelineSpec`/`TimelineDiff` 默认 import 到 t3 包（import 优先于同包类型）——`test/tools/TimelineSpec.hx`/`TimelineDiff.hx` 是 write-tests 留的 stub，test/** append-only 改不得、类路径又被它占死，实现只能换包再靠这里接线。stub 不被任何链加载，留作文档 |
| `test/tools/TimelineSpecTest.hx`、`test/tools/TimelineDiffTest.hx` | 契约门（write-tests 钉死，只读） |
| `tools/run-openfl-node.js` | node 垫片；本轮补了 `window.Image`（见 lessons） |

探针/提取器编译线（TimelineGate.mjs 里）：`haxe -cp tools -cp test -lib
format -lib swf -lib openfl -lib lime -js timeline-probe.js -main
TimelineProbe`——`-cp test` 是为了 t3.Spec/Diff 和 tools.TimelineTypes。

## 用法

```sh
haxelib run openfl build html5        # 前置：产出 export/html5/bin/lib/*.zip
node tools/TimelineGate.mjs           # 全量对拍：报告 + 退出码（红/错=1）
node tools/TimelineGate.mjs --self-check --only fish_01.swf   # 注入自检
```

退出码：0 全过；1 有红或有错；2 基建（探针编译失败/缺 lib）。报告 artifact
落 `export/timeline-gate/report.txt`（gitignored，贴 issue 评论，不提交）。

## zip 腐蚀防护（#358 接入，2026-12-24）

T3 消费与 T2 RenderGate 同一批转换 zip（`export/html5/bin/lib/<id>.zip`）。
#263 的校验/重转换机制（三关校验、standalone 重转收敛、响亮红）落地时
只接在 T2 写面，T3 侧是登记过的空白——而 **CI 跑序 T3 在 T2 之前**
（ci-gates.sh [2/5] `node tools/TimelineGate.mjs` 先行）：沾染同族腐蚀
（#304 容器实证转换腐蚀率 ~4.4%）时 T3 会先全量红在**不可豁免**的错误
行（judge 判式钉死：错误行是闸的执行失败，不是比对偏差候选），且 T2
修复步跑序在后永远轮不到救。#358 起机制本体抽进 `tools/ZipGate.mjs`
（动机、行为参数 env 覆写、超时 300s 校准全见
[render-gate.md](render-gate.md)「转换超时参数化」节与该模块文件头），
本闸同源复用：

- **全量模式开跑前** `validateRepairZips` 逐只过三关（CRC + 解压长度 +
  data.json/library.json 真 JSON.parse 非空对象）：腐蚀的进并发重转换
  修复池（`min(jobs*2,16)`，与 T2 同宽），收敛后照常进探针（**红在真
  腐蚀不收敛（四要素点名资产/轮次/错误形态）而不是消费窗口红在不可
  豁免错误行**）；闸错误资产走与 zip 缺失同形状的错误行，不进批量
  清单，探针只喂三关全过的 zip。
- **自检模式同款前置**：自检目标资产单只先修（RenderGate 自检同款，
  ci-gates.sh 跑序 T3 自检是两闸里最先消费 zip 的一步）。
- 报告形状/判定语义/红绿通道**逐字节不变**：健康资产零干预；批量
  编排、降级盲区、豁免登记全部不动。机制的消费成本（三关校验一遍）
  与 T2 同型——全量 4655 zip 实测秒级到十几秒级，远小于探针成本。
- 两闸同源连带收益：TimelineGate 本地的 `spawnCapture`/`runPool` 副本
  删除。两份旧副本代码体一致——SIGTERM 杀不动时的 SIGKILL 兜底（死循环
  进程不响应 SIGTERM，5s 后补 SIGKILL）两边都有，差异仅 RenderGate 多
  一行「兜底 SIGKILL」注释。单源化的真实收益是消除**未来**漂移的风险面
  （同一原语两处拷贝，改一处忘另一处只是时间问题），不是修复既有漂移
  ——统一后原语只此一份，两闸 spawn/zip 语义不可能再分叉。

## 判定语义（改语义要连契约测试一起看）

- **比对单元**＝多帧剪辑（frames>1；StepAnimate.hx:122 的门同款）。单帧剪辑
  不记录不比对——help 的 `help0316_fla.pageN` 一族全是**单帧带脚本**符号，
  按此契约天然不进比对面。键：主时间轴 `""`、有 SymbolClass 名用名、否则
  `#<charId>`。
- **步进公式**（两侧同一式，与帧率无关）：第 s 步后 currentFrame =
  `(s % frames) + 1`；loops = `floor(steps/frames)`；endFrame =
  `(steps % frames) + 1`；steps = 期望侧多帧剪辑最大帧数（两侧步数不一致
  本身就是资产级红项）。
- **序列项四件**逐项独立判红：currentFrame（逐位，长度不等也红）、
  labelHits（{step,name} 逐位；命中 = 恰落在标签帧上）、loops/endFrame、
  frameEvents。外加对齐项 clipMissing/clipExtra（只报存在性）。
- **盲区降级**（不判红不假绿）：期望侧只推得出脚本在**哪些帧**（scriptFrames），
  推不出脚本**干了什么**（ABC frameN 体是编译后的 AS3，js 目标经
  FrameScriptParser 转 JS 执行、非 js 直接丢）。scriptFrames 非空的剪辑，
  frameEvents 项降级：openfl 侧事件照录进报告、计入 GateReport.downgraded。
  **降级只护 frameEvents 一项**——脚本改播放头造成的 currentFrame/loops/
  endFrame/labelHits 红照红（诚实红，见下）。
- **帧事件归属**（2026-12-17 #249 修正）：事件只记给「脚本所在时间轴 ==
  当前记录目标」的剪辑（探针 wrapScripts 的 recordRoot 判等）。原实现把树内
  一切嵌套子件的帧事件都记在根目标名下，而期望侧 scriptFrames 是逐剪辑建模
  ——嵌套 SymbolClass 绑定子件（aswf 素材里成片存在）的 stop() 在父级目标里
  冒泡成「期望无帧事件，实测有」假红（a1528_0/h_10/wildanimal_1 等 11 资产
  实证）。修正后子件事件只在自己作为记录目标推进时录入（每个多帧 sprite
  都是独立目标，不漏不双记），这些假红资产当场转绿——剩的红全是真
  gotoAndPlay 族脚本驱动播放头（诚实红，登记见 render-gate.md 裁决记录）。
- **随机帧脚本钉种子**（2026-12-17 #249，RenderProbe 同款）：
  p1512 的 frame1 脚本 `gotoAndPlay(Math.floor(Math.random()*70))` 让红行数值
  每跑漂移、批量与单跑对不上。installDeterministicRandom 装在 runOne 入口
  （批量逐资产重置，行间不串态），mulberry32 定种子——脚本照原样执行，只是
  每次取同值。
- **零帧 sprite**（frameCount=0 的 DefineSprite，wild_ui_v_10 字节级实证
  id=7/16）：原版 Flash 当惰性空显示对象；swf 库 AnimateTimeline.enterFrame
  没设防（`frames[0].objects` 直索引），挂它的时间轴 attachMovieClip 瞬间
  整树崩成资产级错误。运行时库改不得，探针补丁（patchZeroFrameTimeline）
  按 Flash 原义补惰性：frames 空的 enterFrame 直返、非空逐位透传——探针
  环境胶水，不进 src/shim。T2 首例先例是 levelUpUI 的 `frames:[]` 三符号
  （T2 侧如实计 instantiateFail，见 render-gate.md）。

## 期望侧提取的两条读法

- format Reader 主路（68/69）；a6291_1.swf 在 Reader 上抛 Eof
  （PlaceObject3 className，Reader.hx:961）→ fallback 自带**长度走查**
  （只解 ShowFrame/FrameLabel/DefineSprite/SymbolClass/DoABC/86，其余按
  长度跳过——这就是它能活过坏标签的原因），`via=raw` 在报告里可见。
- scriptFrames 镜像运行侧三条规则（都从 haxelib swf 3.4.0 源码核实）：
  ① 只扫**最后一枚根级 DoABC(82)**（SWFTimelineContainer.processAS3Tag
  每枚都覆盖 abcData）；② 只认 **SymbolClass(76)** 绑定名（运行侧
  symbolsByClassName 只来自它；ExportAssets(56) 全清单 0 枚且 exporter 不采）；
  ③ 类名匹配镜像 AVM2.findClassByName（拆最后一段为类名、其余为包名，
  namespace 只认 public/internal/private/protected 家族），方法名
  `frame(\d+)` 取 1 基帧号。

## 全清单现状

2026-12-17 #249 牧场素材收口后（清单 4598 资产，批量+归属修正+零帧补丁
就位）全量实测：**4580 通过 / 18 红 / 0 错误**，降级剪辑 1154 个分布 731
资产，via=raw 238 个。18 红全是 gotoAndPlay 族诚实红（farmui1_v_42、
farmui2_v_44 两旧 + p1512 与 aswf a1501/a1588-a1592/a1608 系 14 件 +
intel_134 共 16 新——字节级证据逐条登记在 GateExemptions，红行定位的剪辑
即证据里 addFrameScript 的符号）。p1527 的同型脚本
（`gotoAndPlay(int(Math.random()*70))`）因 `int()` 截断恒定得 0（种子
mulberry32 首值 < 1/70），播放头未被改走而偶然出绿——不是豁免对象也不
是绿的证明力，种子换了它会红，届时照裁决流登记。

2026-12-22 #301 狗素材入库（清单 +57 → 4655 资产）后 T3 全量新增一族红
（判定与裁决记录详 [render-gate.md](render-gate.md)「CI 接线与裁决流」节
的 FDog96_v_1 行）：FDog96_v_1.swf 的 `clipMissing`——DefineSprite #26
（35 帧）/#29（12 帧）是原版运行时死字符（零放置零绑定，字节级扫描实证，
58 件狗 swf 仅此一件），exporter 惰性规则不导出、探针无从记录而期望侧
全枚举照计。这是本闸首例**非 gotoAndPlay 族**的豁免登记：红形不是播放头
跑偏而是「期望侧全枚举 vs 运行时可达集」的覆盖齿差，定性是期望侧盲区
非行为偏差（原版与移植同不显示）；在册红资产因此是 19 件（18 gotoAndPlay
族 + FDog96_v_1），其余 57 件狗资产全量通过（批跑实测 57 pass/0 错误）。

历史：2026-11-24 首跑 68/69（唯一红 farmui1_v_42）；#94 接线后 70 资产
（#58 RedUp）红仍 farmui1 一处；#89 入库 farmui2 第二处。这些红已全部
按裁决流登记进 `tools/tools/GateExemptions.hx`（CI wrapper 判定豁免、step
日志照打红行带理由），所以 CI 全量对拍出绿而**本闸本身仍照实红**
（exit 1）——裸跑 `node tools/TimelineGate.mjs` 看到的红是预期，不是 CI
状态漂移。裁决流程与记录见 [render-gate.md](render-gate.md)「CI 接线与
裁决流」节（#94 把两闸的裁决面统一归那页）。

## 非显然约定

- **探针 stdout = 单行 JSON**。库侧日志两条路（haxe trace 的缺字体警告、
  lime.utils.Log → console.info 的帧脚本求值错）都被探针拦进 JSON 的
  `scriptLog` 字段（截断 400 条/条 300 字，**同款重复行去重为「…（本行同款
  共 N 次）」原位一条**——farmui2 的帧脚本求值错 300 步步步同一句，不去重
  stdout ~162KB，体积越大管道短写暴露面越大）。println 走 **writeSync 写循环**
  （`Buffer.from` 按字节偏移循环到写完——writeSync 短写实测 1MB 只落 219KB；
  更不能用 `process.stdout.write`，异步缓冲紧随 process.exit 截尾）。
  给探针加输出时保持这条。
- **每资产一个独立 node 进程**（gate spawnSync），DisplayObject/静态表不跨
  资产串。
- **run-openfl-node.js 的 `require(script)` 相对 tools/ 解析**——探针 js 要
  传**绝对路径**。
- **记录目标 = 库里每个多帧 sprite 符号单独实例化**（`__createObject`），
  外加多帧主轴（键 `""`）：fish_01 一族符号根本没放进主轴，逐个实例化是
  全覆盖的唯一办法；主轴符号本体跳过（避免以文档类名重复记一条 →
  clipExtra 假红）。
