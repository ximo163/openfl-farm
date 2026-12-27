# 资产渲染对拍门禁（T2）

给下一个 agent / 接线的人：issue #57 的 T2 门禁怎么跑、通道为什么是软画布、
判定语义是什么、盲区和换源口在哪。画面比对的「静态帧 + 播放抽帧」半边归它
管（另一边 T3 管播放头行为序列，[timeline-gate.md](timeline-gate.md)）；它
**比像素**（逐拍点软光栅化截图 → 哈希对拍），不管帧序列。

## 职责与组成

现状是**自回归基线**（基线＝首跑 openfl 截图，证明「没变」不证明「和原版
一致」）——真 Flash 参考采集是人的 TODO，采集就位后走换源口同管道重建（见
「换源口」节）。资产范围 = `assets/legacy-assets.txt` 全清单。

| 文件 | 内容 |
|---|---|
| `tools/RenderGate.mjs` | 编排 CLI：编探针 → 读清单/libraries.xml → **zip 腐蚀防护闸门**（#263，见下「zip 腐蚀防护」节）→ 批量模式跑探针（BATCH_SIZE=40 资产一进程摊掉 node boot，`--jobs N` 限宽并发池，缺行/坏行降级回单资产重跑归因；结果按清单序聚合逐字节同构）→ 聚合大报告（stdout + `export/render-gate/report.txt`）。`--only <子串>` 调试、`--update-baseline` 重建、`--source self\|references` 换源口、`--self-check` 注入自检（渲染注入 + zip 腐蚀防护牙齿证明两组）、`--probe-all` 全量重探（跳过指纹分流，见下） |
| `tools/render-inputs.json` | 输入指纹账本（**入库**，#249 规模修正 2026-12-17）：比对模式下指纹未变（swf 字节 SHA1 + zip 内容 SHA1 + probe.js SHA1 + k）的资产**不重探**——自回归基线的「输入没变 ⇒ 输出=基线」是定义性事实。重探收敛三面：指纹变了的资产、金丝雀样例（资产键 SHA1 首字节 %32==0，固定 ~1/32 子集跨跑恒同——栅格化链路的跨运行确定性保实探证据）、`--probe-all` 全量。基线缺条目不跳（残缺以 missing 红现身）。指纹随 `--update-baseline` 同程更新（同生同灭）；`--update-inputs` 是只算指纹不重探的首建/手工对齐口（常规路径不走它）。为什么不入基线本体：BaselineFile 形状被 write-tests 契约钉死，加字段要动 append-only 的 test/**。**zip 指纹是内容语义哈希不是原始字节**（2026-12-18 #249 attempt-3 修正）：每次转换把新随机 uuid 写进 data.json/library.json，原始字节 SHA1 跨构建机永不命中、跳探永远不生效——zipContentHash 解压逐条目、归一化 uuid 后按条目名排序哈希（实证：同 swf 两次转换解压内容仅 uuid 一处差异，连 zip 总字节数都会变） |
| `tools/RenderProbe.hx` | 实拍侧探针（编译到 `export/render-gate/render-probe.js`，单行 JSON）。装库 → 逐记录目标拍静态/播放拍点 → 软画布截图 → 哈希/比对（`--update` 吐基线条目、`--baseline` 对拍）。推进语义逐字复用 T3（stopTree/stepTree/根 `(currentFrame % totalFrames) + 1`）。**批量行间隔离（2026-12-18 #249 attempt-3，像素级实证后补）**：`runOne` 入口 `resetCrossAssetStatics()` 复位 openfl CanvasGraphics 七个 scratch 静态 + `Sprite.__constructor`，尾部 `lib.unload()` 清 swf 库三处进程级全局（instances/bindings/位图缓存）——缺这层时隔壁资产会串态，见「批量隔离」节 |
| `tools/SoftCanvas.hx`/`SoftCanvasElement.hx`/`SoftCanvasContext.hx`/`SoftPath2D.hx`/`SoftDOMMatrix.hx`/`SoftGradient.hx`/`SoftPattern.hx`/`SoftImageData.hx`/`SoftTypes.hx` | 自研软画布（node 无浏览器）：`installNode()` 换掉 `document.createElement('canvas')` 并注册 Path2D/DOMMatrix/HTMLCanvasElement 全局，BitmapData.draw(clip) → openfl CanvasRenderer → CanvasGraphics → 软画布 context 着色（fill/stroke/gradient/pattern/drawImage/clip/arc）。光栅在纯 Haxe，逐字节可复算 |
| `tools/DecodingImage.hx` | 位图解码钩子：顶替 `globalThis.Image`（原型上定义 `src` 访问器接住 lime 的裸 js 赋值）+ `URL.createObjectURL → null` 逼 lime 走 data URI 分支，PNG 真解码（format.png）、JPEG 取尺寸黑像素兜底（format 3.7.0 无解码器），计数进报告 |
| `tools/tools/BaselineFile.hx`、`RenderDiff.hx`、`RenderPlan.hx`、`RenderHash.hx`、`PixelDiff.hx`、`RenderTypes.hx` | 纯逻辑契约（test/tools 五个契约测试钉死）：基线序列化（键升序/紧凑/字段序 hash-width-height）、拍点计划、MD5 哈希、容差像素差 |
| `tools/render-baseline.json` | 基线（**入库**，先例 swf-code-baseline.json）：4598 资产 144330 拍点（#249 入库全量重采后，2026-12-17）。重建 `--update-baseline`（`--only` 子集替换），序列化两侧（Haxe/js）逐字节同构。2026-11-24 首跑 69 资产 6251 拍点；RedUp.swf 是 #58 后加清单的资产，2026-11-26 `--update-baseline --only RedUp.swf` 补采 973 拍点（增量纯加：旧键零变更零删除，脚本核过） |
| `test/tools/*Test.hx`（5 个） | 契约门（write-tests 钉死，只读） |

探针编译线（RenderGate.mjs 里）：`haxe -cp tools -cp test -lib format -lib
swf -lib openfl -lib lime -js render-probe.js -main RenderProbe`。

## 用法

```sh
haxelib run openfl build html5        # 前置：产出 export/html5/bin/lib/*.zip
node tools/RenderGate.mjs             # 全量对拍：报告 + 退出码（红/错=1；比对模式按输入指纹跳探）
node tools/RenderGate.mjs --self-check           # 注入自检（完成标准 2）
node tools/RenderGate.mjs --update-baseline     # 重建基线（--only 子集替换）
node tools/RenderGate.mjs --only fish_01        # 调试单资产
bash tools/ci-gates.sh                # CI 接线一条命令：双闸 + 注入自检 + 豁免判定
                                      # （issue #94，见「CI 接线与裁决流」节）
```

退出码：0 全过；1 有红或有错；2 基建（探针编译失败/缺基线/重建有资产错——
**不写残缺基线**，失败资产的拍点会从门禁里悄悄消失）。

## 通道（探路结论，2026-11-24 容器内实测）

- **web-smoke 浏览器截图通道 CI-only**（容器无浏览器）——本地不可用。
- **node 侧唯一可行 = 软光栅化**：openfl 在 js 上的渲染出口是
  CanvasRenderer → CanvasGraphics → ctx 调用（arc/drawImage/fillText…），
  把 canvas 元素换成软画布，整条既有着色路径原样落进自研栅格化器——不重
  写 openfl、不碰翻译侧。四个环境钩子（`SoftCanvas.installNode` +
  `DecodingImage.install`）：① createElement('canvas') 替换；②
  globalThis.HTMLCanvasElement 注册（lime `ImageBuffer.set_src` 的
  instanceof 分流）；③ globalThis.Image + 原型 `src` 访问器（lime 生成的
  js 是裸赋值 `image.src = uri`，不走 Haxe set_src 方法）；④
  `URL.createObjectURL → null`（node 的 URL 没这函数，逼 lime 走 data URI
  分支进钩子③）。四个钩子缺一，圆/位图/缓存画布三族就静默消失或崩。

## 拍点与判定语义（改语义要连契约测试一起看）

- **拍点**（RenderPlan 契约）：静态 = 起点帧 + 各标签帧（gotoAndStop）；播
  放 = 0 基步号 {0 起点、中间、回绕、k 网格}，域 [0, steps]，推进语义与
  T3 一字不差。单帧符号也拍（T2 与 T3 的差别——「逐资产」覆盖单帧）。
- **记录目标** = 主时间轴（键 `""`，含单帧）+ 每个 sprite 符号实例化（含
  单帧）+ 非 MovieClip 的容器符号。位图/形状/文本/按钮是叶子，不单独实例
  化——由引用者截图间接覆盖，census 计数进报告。主轴符号本体跳过（T3 同
  款防 clipExtra 假红）。
- **比对单元** = 拍点键 `<asset>|<symbol>|<shotId>` 的截图哈希（MD5 over
  像素）。基线缺失 = missing 红（基线有键没实拍 = extra 红）——改拍点计划/
  记录目标面会大面积 missing/extra，属「改了覆盖面」信号，不是渲染跑偏。
- **确定性**：探针装库前把 `Math.random` 换成定种子 mulberry32——69 个
  bundle 的 scriptSource 全量扫描只有 farmui1 一处非确定源（a_151 第 1 帧
  `this.gotoAndPlay(Math.floor(Math.random()*100))`，原版本意就是随机相位；
  T3 步进从第 2 帧起恰不进第 1 帧而躲过，T2 的 f1 拍点进第 1 帧必须钉住）。
  脚本照原样执行、行为语义不动，只是每次取同值——自回归基线才可比。

## 换源口（真 Flash 参考就位后）

`--source references` + `--update-baseline`：基线 JSON 顶上有 `source`
字段（`"self"|"references"`）记录来源，比对逻辑**不按它分支**——换源就是
同一管道重建一遍（真 Flash 侧采集的截图按同拍点键入库）。现状
source=self，报告头会提示这一立场。

## 全清单现状（2026-11-24 首跑；2026-11-26 #94 接线复核）

69/69 通过、双跑逐字节一致；注入自检红在注入目标的拍点键上。覆盖数：PNG
解码 112、JPEG 黑兜底 104、动态文本字形盒 fillText 877、位图兜底采样 0、
实例化失败符号 3（levelUpUI 的 #13/#26/Update.bigPanel——`frames: []` 空
帧表符号，AnimateTimeline.init 读 `frames[0].objects` 必炸，T3 的
`< 2 帧`门从未实例化过它们；如实计数不判红，修法归人裁决）。

#94 接线复核（2026-11-26）：清单已长到 70（#58 加了 RedUp.swf），首跑基线
没有它的条目——双闸全量跑如实红在 973 笔缺基线上（门禁把「基线落后于
清单」这种基建缺口也拦下了），按 `--update-baseline --only RedUp.swf`
补采后 70/70 双闸全绿（见 `CI 接线与裁决流` 节）。**清单加了资产要记得
跑基线子集重建**，否则接线 CI 会红在缺基线。

## 非显然约定

- **探针 stdout = 单行 JSON**，且 `println` 走 **writeSync 写循环**
  （`Buffer.from` 按字节偏移循环到写完）不走 `process.stdout.write`（管道上
  异步，紧随的 process.exit 截掉大 JSON 尾巴——farmui2 的 280KB 实测丢
  60KB）。writeSync 单发也不够：POSIX 管道 write 不保证全量（实测 reader
  早退时 1MB 只落 219KB，2026-11-29 #89 复验）——返回值必须看、循环到写完。
- **每资产一个独立 node 进程**——批量模式下由探针内复位代偿（见「批量隔离」
  节），单资产模式仍是裸跑。
- **`run-openfl-node.js` 传探针绝对路径**（相对路径 require 解析失败）。
- **js 上 `Bytes.get` 被内联进 `.b[i]`**：像素读出来要静态定型
  `var px:haxe.io.Bytes` 再 `px.get()`——Dynamic 接收者找不到运行时方法
  （DCE 不发射）。
- **注入目标选「首个有可见画面的」**：空渲染目标（Crop_1056_3 主轴 0×0
  ——该资产本身是 #212 清理掉的零消费点孤儿，此处仅作「空渲染目标」的
  历史实例）缩放后仍空，注入不红造成自检假阴——`getBounds` 先筛。
- 基线两侧序列化（probe 的 BaselineFile.stringify / gate 的 writeBaseline）
  必须逐字节同构，否则二次重建自产生假 diff。
- **T2 拍不到 LocalSwfLoader 库级接线的修复**（#128 实证，2026-12-02）：
  RenderProbe 直接 `lib.getMovieClip("")` 实例化、不经 LocalSwfLoader，
  且探针编译线（RenderGate.mjs 里）无 `-cp src`——挂在
  LocalSwfLoader.attachContent 上的库级 shim（HelpGuideWiring 的补洞/
  度量写入）与翻译类实例化都不进 T2 管道，help 文本在 T2 里定格在
  补洞前破洞+兜底 ascent 的形态（基线自洽、前后不动）。凡「修复只在
  生产加载链上接线」的资产，T2 哈希翻转与否都不再是该修复生效与否的
  证据——别被「基线不翻转」误导成「修复没生效」，也别指望 T2 拦住
  这类修复的跑偏；真实流验收归 tools/HelpRealFlowProbe.hx 一类探针。

## zip 腐蚀防护（issue #263，2026-12-19）

**为什么必须有**：转换器 AnimateLibraryExporter（haxelib swf 3.4.0，只读
不可修——修复归上游/所有者）的出口序列化有**非确定性腐败**：#249 实证
166/4598（~3.6%）zip 容器结构完好（EOCD/namelist 粗检拦不住）但条目
CRC 错/data.json 内容畸形（空槽 JSON `7,,132` 等）；同资产串行重转即好。
构建侧（`openfl build html5` 内嵌的 swf process）同受感染——FD 泄漏族
（FileOutput 不 close）在本容器还产零字节/截断 zip。不验就用 = 每轮 CI
全量批量跑被同一只坏 zip 反复打断（重建基线整体中止不写库是保全语义，
但白烧一轮 4598 资产的构建+对拍）。

**机制**（全在 `tools/RenderGate.mjs`，比对/重建基线/重建指纹三模式共用）：

1. **三关校验** `inspectZip`（与指纹同一趟解压，不重复 inflate）：① CRC
   校验（中心目录声明值 vs 解压内容实测 PKZIP crc32——node 20 无
   `zlib.crc32` 故纯 JS 表驱动，实测 ~128MB/s；同时核解压长度）；
   ② data.json 真实 `JSON.parse` 且结果非空对象；③ library.json 同款。
   健康资产的**指纹语义逐字节不变**（hash 链与 uuid 归一化一字未动，
   三关是纯增的校验维度——已用旧实现对照实证 4 资产哈希全等）。
2. **重转换收敛** `repairZip`：判腐蚀 → 删产物 → standalone 重转
   （`neko <haxelib swf>/run.n process <swf> <zip> <dummy>`，#249 实证
   同一路；产物先落 `*.convtmp-*` **目录**（#428 对齐 #407 bin 面约定：
   目录形态不带 .zip 后缀，`bin/lib/*.zip` 扁平 glob 取不到残骸；swf
   工具对非 .zip 输出按目录处理 Tools.hx:658——这里借它当机制，zip 落
   内件后 rename）再原子 rename——坏输出绝不在正式路径驻留；
   `node tools/ZipGate.mjs --self-test` 钉命名/清残两形态/真转换）→
   复检。至多 4 轮（`ZIP_CONVERT_MAX_ROUNDS`，166/166 一轮收敛
   的安全余量）；4 轮仍腐蚀**响亮红**：错误行 `zip 腐蚀不收敛：zip 腐蚀
   修复 4 轮不收敛——第 4 轮：…（逐轮：…）` 点名资产/轮次/最后一轮错误
   形态，绝不静默跳过（跳过＝基线缺行，比红更糟）。修复并发池
   `min(jobs*2, 16)`——批量腐蚀面（本容器 FD 泄漏族动辄成百上千件）
   串行转不过来。
3. **自检牙齿证明**（`--self-check` 第二组，三组注入同一资产、try/finally
   写回备份字节对磁盘零净效应）：正例 A CRC 层腐蚀（deflate 流翻字节）
   检出+修复收敛且**内容指纹=腐蚀前健康值**（uuid 归一化端到端证据）；
   正例 B JSON 层腐蚀（rewriteZipEntry 换 CRC 合法垃圾）必须红在
   data.json 的 JSON.parse 关；反例 C afterConvert 试验缝持续腐蚀 →
   恰 4 轮转换后响亮失败且详情点名轮次+错误形态。

**边界**（issue 划定）：T3 TimelineGate 消费同一批 zip 但不在本 issue
写面——CI 跑序 T3 在前，T3 遇未修复坏 zip 的归因归后续跟进（T2 修复
先行则同 zip 后续消费方自然受益）。**2026-12-24 #358 起此边界闭合**：
机制本体抽出进 `tools/ZipGate.mjs`（T2/T3 同源复用，不再各抄一份），
T3 自检/全量开跑前同款过闸——T3 遇腐蚀 zip 现在走本机制的修复通道
而不是全量红在不可豁免的错误行；见
[timeline-gate.md](timeline-gate.md)「zip 腐蚀防护（#358 接入）」节。

## 转换超时参数化（issue #358，2026-12-24）

`ZIP_CONVERT_TIMEOUT_MS`（单资产重转换超时）与 `ZIP_CONVERT_MAX_ROUNDS`
（腐蚀重转轮数上限）是行为参数，**env 可覆写**（「一切行为参数用户可改」
普适规），生效值与缺省值都在 `tools/ZipGate.mjs` 文件头：

- **缺省 300s**（#358 从 120s 修正）：120s 是按重资产 7s×17 倍定的，但
  转换耗时存在**与字节量无关的病态形状**——#304 实证 `diy/1.swf`
  （150KB 轻件，id `1`）无争用单转 73.4s、并行争 CPU 下 >120s（exporter
  对特定输入形状的病态耗时，lessons 2026-12-19 环境条）。修复池宽度
  `min(jobs*2,16)` 在核少的 CI 盒上把单件墙钟再吃 ~3.3 倍（#304 实测
  同 swf 空载 11s→4 并行 36s），73.4×3.3≈242s——300s 盖住 73.4s 级病型
  且与 `tools/microbuild.py` 的 `CONVERT_TIMEOUT_SEC=300` 同值同源
  （同一 #304 实证校准出的仓内唯一真值；240s 恰卡零余量不取）。按资产
  字节量缩放的方案分叉时考虑过但否决：病型恰是 150KB 轻件，字节缩放
  救不了它。
- **超时同样按腐败轮处理**（同族非确定性）：假超时不会再把修复循环
  打成「4 轮全灭响亮红」——真挂死只是多等一会（单转超时上限与真挂死
  的代价见 microbuild.py 同注），病型资产的慢只是慢不是坏。
- 「有进展即续等」判据分叉后弃做（#358 标可选）：转换进程产物落盘是
  缓冲式的、自然退出才 flush（lessons 2026-12-19：kill 僵进程本身制造
  坏件），中途盯临时件大小不是可靠进展信号，续等只能靠猜；env 覆写
  + 300s 余量已覆盖全部实证病型。
- env 值非正整数时打 stderr 警告走缺省（行为参数被忽略必须看得见）；
  修复池开跑行带生效超时值（`单转超时 NNNs`，覆写时标注「env 覆写」）
  ——每次跑可观测，不用翻文档对。
- `ZIP_CONVERT_MAX_ROUNDS` 缺省 4（#249 实证 166/166 一轮内收敛的安全
  余量）；自检反例 C 的响亮红模板跟生效轮数走，不硬编码「4」（覆写
  轮数时自检不会把自己人的响亮红误判成失牙）。
- 用法：`ZIP_CONVERT_TIMEOUT_MS=600000 node tools/RenderGate.mjs`（T3
  同款——两闸同一模块读同一 env）。探针超时 `PROBE_TIMEOUT_MS` 不在
  本次参数化面（#358 只点名转换超时；它 300s 的校准与重资产自然完成
  时间挂钩，issue 未列）。

## zip 腐蚀防护的机制居所（2026-12-24 #358 重构）

`inspectZip`/`repairZip`/`convertZip`/`validateRepairZips`（+ 自检注入件
`rewriteZipEntry`/`corruptZipStreamByte`、两闸共用的 `spawnCapture`/
`runPool` 原语）自 #358 起不再住在 RenderGate.mjs 内联，全部在
`tools/ZipGate.mjs`（T2/T3 同源 import——T3 接入是该 issue 的第二半，
也是抽模块的直接动机；机制本来就把 T2 的批量编排原语建在里面，两闸
探针批量同源一份）。**机制注释的唯一权威是 ZipGate.mjs 文件头**——本页「zip
腐蚀防护」节记动机与事实链，实现细节（三关判式、轮次语义、临时件
命名、响亮红三要素）以该模块为准。T2 侧调用形状不变：三种模式开跑
前 `validateRepairZips` 过闸、`--self-check` 第二组三组注入不变，
validateRepairZips 新增两个尾参（本闸的 zipOf/zipError——各闸自己的
清单→库 id→zip 反查，错误行走各闸既有行形）。T2 自回归语义无变化
面：健康 zip 的内容哈希/指纹账本/基线全不动（机制代码本体逐字搬运）。

**给后来动「zip 腐蚀防护」节的 agent**：本节的「机制」段（上面编号
1/2/3 段）描述的是 #263 落地时的内联实现——概念照准，实现居所与参数
化按上面两节（机制居所 + 超时参数化）读；重写本节而不是叠注是下一个
动机制的人的活，本单保持最小 diff。

## 批量隔离（2026-12-18 #249 attempt-3，像素级根因实证）

批量模式（40 资产一进程）的**逐字节同构契约**——每行 JSON 与同资产单跑
输出一致——在 attempt-2 被 openfl 的进程级静态打破，CI 红在
Crop_2_2/Crop_2_3 的 `#2|f1` 拍点（单跑绿/批量红，逐位复现）。根因链：

1. openfl 9.5.2 `CanvasGraphics.render()`（haxelib 源码 :1987 起）每次渲染
   只初始化 fillCommands/strokeCommands/hasFill/hasStroke/bitmapFill/
   bitmapRepeat/windingRule——**pendingMatrix/inversePendingMatrix/
   strokePattern/bitmapStroke/bitmapStrokeMatrix/fillScale9Bounds/
   strokeScale9Bounds 七个私有 scratch 静态不在复位清单**。它们的语义是
   「一次填充进行中」的暂存，openfl 假定渲染一口气跑完即弃；但资产尾部
   最后一笔填充若留下非空 pendingMatrix，**下一个 render() 的第一笔填充
   会照吃**（:1961-1966 apply 点）。
2. apply 的数学是 `transform(M); fill(); transform(M⁻¹)`——浮点上
   M·M⁻¹≠I 精确成立，逆变换在 CTM 第 15-16 位有效数字留漂移。之后路径
   累积的坐标在末位移位，抗锯齿覆盖率翻转一个像素，MD5 就变。实证：
   CardsGameWindowActivity_v_0（chunk-0 清单位 15）残留的
   `transform(0.842102,…,11.15,15.9)` 被 Crop_2_2（位 20）第一笔填充
   吃进，row 20 col 19 一个像素 66,143,52 → 129,171,50。
3. 单跑/逆向序全绿：单跑进程进场时这批静态是 null（初态）；批量进程里
   它们带着前资产的残渣。attempt-2 的批量采集基线因此混着**脏拍**条目
   （哪个资产脏取决于它在 chunk 里的前驱——同一资产在不同 chunk 切分
   下哈希不同，这正是 CI 比对 chunk 与采集 chunk 不同构时两笔 Crop 红、
   其余凑巧全绿的机制）。

修法全在探针内（运行时库是公共 haxelib 不能改）：

- `RenderProbe.runOne` / `TimelineProbe.probeRecord` 入口
  `resetCrossAssetStatics()`：上述七个静态 + `Sprite.__constructor`（符号
  实例化钩子，实例化中途炸会留残渣——下一资产的下一个裸 `new Sprite`
  会被附上前资产的时间轴）全部 null 回新进程初态。首个资产调用是无操作
  （本就全 null），幂等。
- 每资产收尾 `lib.unload()`：swf 库自带的 canonical 进程级清理
  （AnimateLibrary.hx:447-469——instances.remove(uuid)、逐 className
  unregisterBinding、逐位图符号 `Assets.cache.removeBitmapData`）。不清
  的话位图路径跨资产撞名会吃到前资产的缓存像素，且内存随 chunk 长度
  单调涨。卸载失败不否决已定型结果（像素/条目在卸载前已全部提取）。

**验收**（attempt-3 实证）：毒对（CardsGameWindowActivity_v_0 →
Crop_2_2/Crop_2_3）批量正逆序均回到干净值 cbb5696d…/9a7a447d…。隔离
完备性的端到端证据链：pre-#249 的 25652 条基线是**单进程时代**采集的
（天然无污染），attempt-2 入库时这批旧键零变更零删除——修复态批量
重采若与它们逐字节一致，即证明批量==单跑在全资产面上成立（任何遗漏
的串态通道都会在旧条目里现形为差异）。**给后来者的规则**：往探针/
render 链路加任何进程级状态时，必须同时进 `resetCrossAssetStatics` 或
证明它初态即新进程值；批量与单跑输出不一致一律按探针 bug 修，**不许
走豁免捷径**（红的是探针不是资产）。

## CI 接线与裁决流（issue #94）

两闸机器件并入 main 后零调用、渲染/时间轴跑偏的 PR 照常合并的问题由
`tools/ci-gates.sh` 收口：**A 案**（web-build 内加一步，红＝web-build 红，
不加新 check 名）。本页是这条接线的语义权威（T3 的豁免登记也归这里——
`GateExemptions.hx` 头注释的路由）。

| 文件 | 内容 |
|---|---|
| `tools/ci-gates.sh` | CI 步实体：环境前置 → 两闸 `--self-check`（注入红过闸的 CI 同跑）→ 两闸全量对拍（**不短路**，一闸基建错不埋另一闸）→ 判定 + step 日志块 → 退出码 0/1 |
| `tools/tools/CiGatesVerdict.hx` | 判定纯逻辑（契约 `test/tools/CiGatesVerdictTest.hx` 钉死）：退出码分流、定位行提取（T2 拍点键三形/错误行、T3 跑偏两形/错误行）、豁免匹配、step 日志块拼装 |
| `tools/tools/GateExemptions.hx` | 已裁决豁免登记表（「红≠一律修」的机器面，见下） |
| `tools/tools/CiGatesScan.hx` | 机读胶水（BootSmokeScan 同款分层）：bash 侧采退出码与报告路径 → `judge` → `pass=`/`line=` 键值行 |

退出码分流（两闸契约 0/1/2 → CI 红绿）：0 绿；1 红·错 → CI 红；2（探针
编译失败/缺基线）与一切未声明非零（node 崩溃/被信号杀的 137/139——闸没按
契约说话＝闸失灵）→ **也判 CI 红**，但状态行标注「gate 基建问题非渲染
回归」，先修基建别查渲染回归。基建坏的闸**不吐报告红行**（两闸 exit(2)
位点都在落盘之前，盘上只可能是陈旧报告）。exit 1 而报告里提取不出定位行
的照红（看不见的红不当绿）；报告红行压过退出码绿（闸内不一致照红）。
step 日志 = 两闸状态行（闸名+退出码+报告路径）+ 定位行（豁免的照打、带
登记理由）；聚合大报告在 `export/timeline-gate/report.txt`、
`export/render-gate/report.txt`（gitignored）。

### 红≠一律修的裁决流

CI 红了先定性再动手，**豁免不是静默放行**（step 日志照打红行 + 登记理由，
复审可追）：

- **真回归**（渲染面变了/播放头行为变了）→ 开修复 issue，不进登记表。
- **原版差异/工具误差**（T2：盲区兜底一类；T3：脚本驱动播放头、期望侧
  推不出脚本行为）→ 按闸分流：
  - T2 走**换源口**：`--update-baseline`（必要时 `--source references`）
    重采、基线 `source` 字段登记来源；重采后红即消失，不进登记表。
  - T3 登记 `tools/tools/GateExemptions.hx` 条目（`gate: Timeline` + 资产键
    = `assets/legacy-assets.txt` 清单路径整串 + 裁决理由含技术根因与
    状态）——本表只在 T3 侧生效（豁免按闸按资产整串匹配）。
- **执行错误行**（`资产 …：错误——…`，探针没跑成/清单外资产）不可豁免：
  错误是闸的执行失败，要么修基建要么修资产，judge 判式已钉死。
- 登记条目失效自爆：`GateExemptionsTest` 钉了资产键必须在清单里整行存在
  ——资产改名/键写错当天测试就红，不会静默漏豁免。

### 裁决记录（登记表的本账）

| 登记条目 | 闸 | 定性 | 状态 |
|---|---|---|---|
| `source/core/module/mc/main/farmui1_v_42.swf` | T3 | GiftIcon、farmui1_fla.Timeline_39、farmui1_fla.a_151 三剪辑帧脚本是 gotoAndPlay 族（含 `gotoAndPlay(Math.floor(Math.random()*100))`），脚本驱动播放头、期望侧 swf 结构静态提取推不出——非移植跑偏的诚实红（#56 全清单首跑发现，[timeline-gate.md](timeline-gate.md)「全清单现状」节） | 偏差候选待人裁（deviations 候选）；#94 接线（2026-11-26）按裁决流登记豁免，CI 照打红行带理由 |
| `source/core/module/mc/main/farmui2_v_44.swf` | T3 | SpecialFeedEnd/SpecialFeedCanEnd 两剪辑末帧帧脚本是 `stop()+gotoAndStop(1)+parent.removeChild(this)`（scriptFrames=[1,33,60]/[1,31,45]，swf 字节实证），脚本驱动播放头+脚本卸载自身、期望侧静态提取推不出——与 farmui1 同型的诚实红（#89 入库首次进清单即暴露，2026-11-28 同片登记） | 偏差候选待人裁（deviations 候选）；按裁决流登记豁免，CI 照打红行带理由 |
| `source/core/module/mc/farm/product/p1512.swf` | T3 | Timeline_10/Timeline_4 两剪辑第 1 帧脚本是 `gotoAndPlay(Math.floor(Math.random()*70))`（字节码实证 `OGetLex(Math) OCallProperty(random,0) OSmallInt(70) OOp(OpMul) OCallProperty(floor,1) OCallPropVoid(gotoAndPlay,1)`）——入场随机跳转，脚本驱动播放头、期望侧静态提取推不出（#249 牧场素材入库全量首跑发现，2026-12-17 同片登记） | 偏差候选待人裁（deviations 候选）；按裁决流登记豁免，CI 照打红行带理由 |
| `source/core/module/mc/farm/aswf/a1501_0.swf` 等同族 14 件（a1501_0/1、a1588_0/1、a1589_0/1、a1590_0/1、a1591_0/1、a1592_0/1、a1608_0/1） | T3 | 每件 6–10 个 Timeline 剪辑的帧脚本是 gotoAndPlay 族末帧回跳循环（字节码实证逐件登记在 GateExemptions 条目理由里：`OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1|7) OCallPropVoid(gotoAndPlay,1)`，帧/参分布 frame25→(1)、frame16/19→(7)、frame17→(1) 三型）——脚本驱动播放头、期望侧静态提取推不出（#249 全量首跑发现，2026-12-17 同片登记；a1501_0 另有 Timeline_20 frame1 对嵌套子件的 gotoAndStop 指挥，同族定性）。探针帧事件归属修正（TimelineProbe recordRoot 判等）排掉 11 资产的嵌套子件假红后，这 14 件是当前切片上仅剩的 aswf 诚实红 | 偏差候选待人裁（deviations 候选）；按裁决流登记豁免（14 行逐资产条目在 GateExemptions.registered），CI 照打红行带理由 |
| `source/core/module/mc/farm/intel/intel_134.swf` | T3 | Timeline_3 第 82 帧脚本是 `gotoAndPlay(2)`（字节码实证 `OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(2) OCallPropVoid(gotoAndPlay,1)`）——末帧回放循环，同族定性（#249 全量首跑发现，2026-12-17 同片登记） | 偏差候选待人裁（deviations 候选）；按裁决流登记豁免，CI 照打红行带理由 |
| `source/core/module/ui/dogs/FDog96_v_1.swf` | T3 | 红形是 clipMissing 而非播放头跑偏：DefineSprite #26（35 帧）/#29（12 帧）在期望侧是多帧剪辑、转换 zip 里不存在。字节级扫描实证两剪辑是**原版运行时的死字符**——全片 75 条 PlaceObject 族引用无一指向 26/29，亦无 SymbolClass/ExportAssets 绑定（全片仅 `FDog96`=>#39、`霸王龙`=>#14 两笔），原版 Flash 无任何实例化路径（时间轴不放置、AS3 只能按导出名取类），从不实例化从不显示，疑似 FLA 库删改残留；haxelib swf 3.4.0 exporter（只读不可修）`processTag` 惰性规则只导出已放置/SymbolClass 绑定字符，zip 合法缺件、探针无从记录，期望侧结构全枚举仍按多帧剪辑计 → clipMissing。期望侧盲区（全枚举推不出运行时可达性），**非移植跑偏、非行为偏差——原版与移植同样不显示这两个剪辑**；58 件狗 swf 全扫仅此一件含死多帧剪辑（#301 狗素材入库 T3 全量首跑发现，2026-12-22 同片登记） | 期望侧盲区候选待人裁；按裁决流登记豁免，CI 照打红行带理由。若真回归（被引用剪辑消失/播放头跑偏）该类红会带 Placement 面差异，真回归不适用本条 |

**p1527 未登记在案（2026-12-17 备注）**：`Timeline_5` frame1 脚本同族
（`gotoAndPlay(int(Math.random()*70))`），但 openfl 侧的 JS 转写运行时没有
AS3 全局 `int()` 转换函数——脚本求值报 `int is not defined`、gotoAndPlay 从未
执行，资产在 T3 上**工具误差偶然出绿**（覆盖率缺口，不是行为一致）。哪天
转换层补了 int() 它会照实红，届时按裁决流补登记；现在登记反而是豁免一个不
红的资产，无的放矢。

### 人管线（.github/、.orchestrator/，agent 不改）

A 案接线 = `web.yml` 的 web-build job、单测步之后加一步（haxe/node 已在
job 里就位、html5 产物本地在位；`format` 探针编译线要——web-build 原本
只装 lime/openfl/swf/utest）：

```yaml
      - name: T2/T3 画面门禁（双闸 + 注入自检 + 豁免判定）
        run: |
          haxelib install format
          bash tools/ci-gates.sh
```

注意 web-build 的 `timeout-minutes: 60`（2026-12-06 从 20 调，#181 全族登记把
清单拉到 3.7×：实测撞 20m 墙、外推 job 需 27-49 分钟，自动诊断 #194）要给
双闸全量对拍留余量（一轮自检+全量+判定在 883 规模实测约 2.5 分钟，
2026-11-26 容器实测；随清单线性放大——3822 行规模外推一轮 ≈10 分钟），
不够就调。**#249 入库（2026-12-17）把清单拉到 4598 资产后的规模化事实**：
单体构建（swf process FD 泄漏）本地 2 小时级，CI 构建步实测 19 分钟；门禁
步串行形态在 attempt-1 实证 40 分钟未跑完被作业级超时砍掉。修法全在工具
侧（.github/ 对 agent 只读，不能分片不能挂 cache，唯一出路是让单 job 稳态
成本本身够小）：① 两闸批量模式（40 资产一进程摊掉 node boot ~0.5s CPU/资产
的固定开销）+ `--jobs` 限宽并发池；② T2 输入指纹跳探（`tools/render-inputs.json`，
「职责与组成」表里有账本条目）——重探收敛到指纹变了的资产 + 金丝雀 1/32
样例，稳态 PR（不动素材/探针）的 T2 成本从全量重探塌缩到样例量级；T3 单
资产成本轻（~0.5s CPU/资产批量后）保持全量重探，兼作运行链路的跨运行
确定性证据。**探针超时（RenderGate/TimelineGate 的 PROBE_TIMEOUT_MS）是
抓挂死的兜底、不是渲染耗时预算**：重资产（a6291_1 141 shape 133 步 /
farmui2_v_58 2106 拍点 300 步）在节流容器 CPU 上自然完成要 165–175s
（2026-12-02 #128 实测，两资产内容比对本身全绿），120s 曾在这类机器上
必出 ETIMEDOUT 假错误行——T2 已按此校到 300s（RenderGate.mjs 常量处有
同注）；批量模式超时按 chunk 资产数等比放大。红＝web-build 红，无需新增
check 名；`required_checks` 不动。收口两处注释为事实陈述：
`pipeline.yaml:15`（「T2 后加 visual-diff」的许诺——A 案没有独立
visual-diff check，画面门禁在 web-build 内）与 `:19`（required_checks
行尾注释）。`port-tree` 的 #57 行按实况更新、#59 解锁（在
openfl-farm-docs 仓库，人管）。
