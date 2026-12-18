# issue #249 诊断：牧场素材收口死于预算超支（cheap 模型两轮 7h 超时烧光 12h，attempt 3/strong 未获运行），终局两笔 T2 红是任务自产的 `--batch` 模式跨资产串态——单跑绿/批量红已逐比特复现，修复面全在任务自己的 `tools/` 里，从 implement 重跑

- 诊断对象：#249「牧场素材收口」（默认流水线，issue 正文经 API 本轮读取；/task-logs 未挂载，正文证据索引 + 克隆核实）。完成标准：注册台账五族对账（product 293 / aswf 594 / submodule 16 / intel / enemy / mc-main 功能件 / wild）→ 素材入库 → #58 式帧脚本审计 + 真语义补偿，CI 双闸全绿。
- 结束方式：2026-12-17 14:35:00 `needs a human: the task ran longer than its budget of 12h0m0s (budget.max_time)`——同一时刻流水线已记录 `escalating from model cheap to strong after 2 failures`，即 implement attempt 3（strong 模型）**从未运行**。终局 CI：`audit: success`、`web-build: failure`（T2 资产渲染对拍 exit 1，两笔未豁免红）、`web-smoke: skipped`。

## 一、分支交付物（3 提交、23 文件、+27129/-160，merge-base = main 头 e98fcfef）

| 件 | 核实 |
|---|---|
| `c52fd445` write-tests a1 → `90674719` impl a1 → `c37920cd` impl a2（分支头，保险提交） | `git log/diff origin/main...origin/task/issue-249` |
| 素材入库：`assets/legacy-assets.txt` 3829→4761 行、`libraries.xml` 4598 条 `<library>`；swf-audit 门禁绿（CI `audit: success`） | 克隆逐行 |
| 门禁规模化：`tools/RenderProbe.hx`（+164，新增 `--batch`：runBatch/runOne/清单行 `<swf>\t<zip>`）、`tools/RenderGate.mjs`（+398，BATCH_SIZE=40、并发池、输入指纹跳探、金丝雀集） | 克隆逐行 |
| 基线：`render-baseline.json` 25652→144330 条（**+118678、0 改 0 删**——main 全部旧条目逐字节未动，本轮 python 全量 diff 实证）；`render-inputs.json` 新增（探针指纹+每资产 swf/zip sha1） | 克隆全量 diff |
| 帧脚本收口：`PastureFrameScriptRegistry.hx`(+8163)、`FrameScriptCompensation.hx`（+8 原语）、`test/fixtures/pasture-frame-scripts.json`(+14723)、`gen_pasture_frame_registry.py`(+312)、`DumpFrameScriptEvidence.hx`(+151)；`GateExemptions.hx` 2→18 条（全为 T3 gotoAndPlay 族登记型裁决候选，CI 实跑 `↑已豁免——登记裁决：a1608_1 的 7 个 Timeline 剪辑帧脚本本是 gotoAndPlay 族循环回放…` 等） | 克隆逐行 |

任务的主体工作**是成立的**：对账、入库、T3 帧脚本审计/豁免登记全部过关（audit 绿、T3 全量对拍经豁免判定通过）。遗留给 attempt 3 的只有 T2 的两笔红。

## 二、终局红在哪（正文 web-build 日志摘录，逐字）

```
红 source/core/module/ui/allcrops/Crop_2_2.swf|#2|f1：哈希不符（基线 cbb5696d8af4f23c9e1e6acd18bb38b2 实拍 fae03f88c16a0b91ca7b0117aac8dd5c）
红 source/core/module/ui/allcrops/Crop_2_3.swf|#2|f1：哈希不符（基线 9a7a447d8db1ebf2cdd1bd314bd9061d 实拍 a1f6600e1591965bb159635f5b02beac）
```

两笔都是**裸红**（无 `↑已豁免`），属 render-gate 未豁免红；时间轴门禁的红全部带豁免标记。基线侧无嫌疑：Crop_2_2/2_3 条目与 main 逐字节相同（本轮 diff 实证），且 main 的 CI 用同一基线常年绿。

## 三、本轮逐比特复现：单跑绿、批量红——模式差异决定性

复现环境全部在 `/tmp/repro249`（分支 checkout + legacy symlink + `sync-legacy-assets.sh` 4598 ok；探针按 RenderGate.mjs 同款 haxe 命令行编译；zip 走分支 lessons 记载的 standalone 转换 `neko $HAXELIB/swf/3,4,0/run.n process <abs-swf> <abs-zip> <dummy>`；`diy/board/1.swf` 按 `libraries.xml` 的 `id="board_1"` 避撞名）。**仓库内零残留。**

1. **单资产模式**（同一条 probe.js、同一个 baseline、**与批量红所用的同一个 `/tmp/chunk0/Crop_2_2.zip`**）：`pass:true，自回归比对通过：3 个拍点全绿`，一次 2.98s。zip 文件差异这个混杂因子就此关闭。
2. **批量模式**（`--batch`，manifest[0:40] 精确重建 CI 的 chunk-0 清单）：Crop_2_2 红 `fae03f88…`、Crop_2_3 红 `a1f6600e…`——**两值与 CI 实拍逐比特一致**（本机独立转换的 zip、独立编译的探针，红值不抖），其余 38 资产绿。
3. **非单资产毒**：chunk 内 20 个前驱逐个与 Crop_2_2 组两资产批（20 批）→ 全绿；5 个 allcrops 组批（Crop_1_0/1_4/2_1/2_2/2_3）→ 全绿。串态需要多资产混合上下文累积，不是某一前驱单独可触发。

结论：这不是素材问题、不是基线问题、不是 flaky——是**确定性的批量模式进程内跨资产串态**，attempt 2 自产。

## 四、根因一：`--batch` 复位清单不完整（修复面 = 任务自己的 tools/）

- `tools/RenderProbe.hx:145-155`（分支）runOne 入口的复位清单只盖：随机种子、`DecodingImage.resetCounters()`、instantiateFails、`SoftCanvasContext` 两计数器、日志缓冲增量基线——注释自称「批量模式逐资产调用时行间不串态」，§三实测不成立。
- 进程级全局状态实际存在多条，复位清单外：① swf 库 `AnimateLibrary.hx:56` `private static var instances`（`:89` 构造器 `instances.set(uuid, this)`，唯一清除点 `:449` unload 路径——探针从不调用，逐资产只增不减）；② openfl `Assets.hx:879` `libraryBindings.set(className, library)`（装库时 `AnimateLibrary.hx:303` 逐符号注册；**全部 allcrops swf 都导出同名 SymbolClass `qzone.ui.Crop`**，跨资产同名覆盖是活通道）；③ lime `AssetCache` 全局缓存（探针编译产物里带随机骰子 `this.version = 224969`，RenderGate.mjs 的 probeFingerprint 已对其归一化——门禁自己就知道它是抖动源）。单配绿说明②单独不构成红因；**精确漏因留给 attempt 3 用模式差分法定位**（修复后逐资产「单跑哈希 == 批量哈希」即是验收线）。
- **连带风险**：update 模式同样走批量（`RenderGate.mjs:498` `runBatched(assets, jobs, 'update')`）→ 新增 118678 条基线全部是**批量态捕获**，属脏捕获嫌疑；隔离修复后须在修复态下重验/重采（部分哈希会变，这是预期而非回归）。main 的 25652 条旧基线是单跑态来源、已证干净，若修复后对旧条目红才是真回归信号。

## 五、根因二：死于预算——两轮 7h 超时烧光 12h，strong 的 attempt 3 没排上

History（正文逐字摘录）：12-16 20:19 preflight 绿 → 21:03 write-tests a1 1h30m53s（前有 20:33–20:58 约 30m 的 probe limited 限流段）→ 22:36 review-tests approved → 22:55 implement a1 **7h1m28s 超时**（302 调用，median 4s，max 1h55m56s，~1.5M 字符上下文——大调用按 ~3 tok/s 爬）→ 12-17 05:56 verify 过 / review-impl 1h0m1s no verdict → 06:57 implement a2 **7h1m41s 超时**（411 调用，median 22s，max 11m37s，~1699k 字符）→ 13:58:56 会话死；**13:58:58 verify 过、14:00:49 wait CI 34m11s 失败**——a2 的会话先于自己的 CI 结果死掉 36 分钟，**两笔红从未被任何 implement 会话看见过**；14:35:00 attempt 2 判负 + 升级 strong + 预算判负（elapsed 18h15m14s > 12h）。合计 model 16h52m50s。cheap 模型的吞吐（~3 tok/s、单调用最长近 2h）在本任务体量（23 文件、+27k 行）下两轮 7h 都到不了收口线；预算按尝试边界结算，超支 6h 才在 14:35 被拦下。

## 六、attempt-3 修复方向（全部在任务自身写面 `tools/` 内）

1. **修批量隔离**：补全 runOne 的复位或干脆逐资产卸载——swf 库的 unload 路径已示范该清的三处全局（`AnimateLibrary.hx:449` instances.remove、`:461` unregisterBinding、`:467` Assets.cache.removeBitmapData），探针逐资产照做即可。验收：chunk-0 单跑与批量的逐资产哈希逐字节一致，两笔 Crop 红自然转绿。**不要走豁免捷径**——豁免账本语义是「非移植跑偏的诚实红」资产偏差候选（T3 gotoAndPlay 族）；这两笔是探针自身 bug，豁免即掩盖。
2. **重验/重采 118678 条新基线**（§四连带风险），在修复态下重建；旧 25652 条必须保持 0 改 0 删。
3. **zip uuid 指纹归一化**：standalone/openfl 转换每次把新随机 uuid 写进 data.json/library.json → zip 字节每次不同 → `render-inputs.json` 的 zip sha1 在新 CI builder 上**永远不匹配** → 比较模式跳探从不生效、每轮 CI 全量重探 4598。照 probeFingerprint 归一化版本骰子的先例对 uuid 归一化（或转换侧定值），稳态 CI 才能落到金丝雀子集。此为本任务规模化目标的收尾，不是新立项。
4. 收尾自检照 CLAUDE.md：`scan_dyn_writes.py`、`tools/scan_cpp_typer.sh`、`swf_code_audit.py`（本任务动了素材入库，CI audit 已绿要保住）。

## 七、为什么是 RERUN（四选一排除）

- **不是 FILE-FIX**：main 是绿的（同基线常年过闸），坏代码只在本任务分支上且就是本任务的交付物（attempt 2 的 `--batch`）——implement 阶段自己的写面，无需另立修复单。
- **不是 FILE-OPT**：无合同层墙。CI 60m 装得下（全量批量对拍在 34m11s 窗口内跑完，CI 死于红不是死于超时）；uuid 归一化也落在任务自己的 tools/ 里，随 attempt 3 一并完成。
- **不是 NEEDS-OWNER**：正文无第二次诊断标记；无 owner-only 靶（不动 `.github/`、`.orchestrator/`）；16 条 T3 豁免走的登记型候选流，不需要裁决即可继续；strong 升级编排器已记录，重跑的 attempt 3 自然吃上。
- **重跑成本低**：保险提交 `c37920cd` 在分支头，重跑续作不重写——剩的活就是 §六 的 1–4。

证据来源：#249 正文（History 表/stop-mark/CI 日志摘录）、克隆 `git log/diff origin/main...origin/task/issue-249` + 基线全量 python diff、main/分支 RenderProbe.hx、RenderGate.mjs、GateExemptions.hx 逐行、swf 3,4,0 `AnimateLibrary.hx`、openfl 9,5,2 `Assets.hx`、lime 8,3,2 `AssetLibrary.hx`/编译产物、`legacy/deploy/.../allcrops/Crop_2_*.swf`（tools/dump_swf.php）、本轮 /tmp 复现三组实验。本次诊断仅新增本文件；未提交、未推送，由编排器收口。

UNVERIFIED: /task-logs 未挂载，implement 两会话的模型日志不可得——五节的调用统计、超时形态全部转录自正文 History/stop-mark，1h55m56s 大调用里模型在做什么无从独立核实
UNVERIFIED: 批量串态的精确漏变量——模式差分（单跑绿/批量红逐比特同 CI）已证进程级串态，但四节三候选未逐一定位；留给 attempt 3 按六.1 的验收线定位
UNVERIFIED: 118678 条新基线中脏捕获的实际占比——未逐条单跑核验（需数小时）；按构造（update 亦批量）整体判嫌疑
UNVERIFIED: CI 上全量 4598 批量对拍的精确墙钟——由 wait CI 34m11s 窗口与 job 未超时反推，CI 步级时长日志未挂载不可直读

FOLLOW-UP: `AnimateLibraryExporter` 的 FD 泄漏（haxelib swf 3,4,0 侧，~2970 FD、zip 截断、中央目录靠 GC/退出落盘）在本容器全量 `openfl build html5` 时产出大量 0 字节 zip（本轮实测）——CI 侧幸存、本地构建线受害；修复落点在库仓不在本仓，分支 lessons 已记 standalone 绕行
FOLLOW-UP: 预算按尝试边界结算——两轮 7h（合计 14h）+ 前段把 elapsed 推到 18h15m 才被拦，超支 6h 的窗口内 strong 升级永远排不上；引擎侧（本仓写面外）是否需要尝试内预算心跳或 cheap→strong 提前升级，供所有者参酌

```json
{"verdict":"rerun","from":"implement"}
```
