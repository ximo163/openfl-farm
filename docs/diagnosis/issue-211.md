# issue #211 诊断：交付完整、verify/CI 全绿，卡在 chore 流水线三处预算——它们在校准后发生了 #181 资产 4.1× 膨胀，运行时验证类 chore 的每容器税费（同步+全量构建）已吃光阶段窗

- 诊断对象：#211「T1 场景 boot-stall flake：CmdLoadFile 后 zip 请求无声断裂——拦截取证 + 成因排查（CI 同形态假红风险）」（chore 流水线，issue 正文本轮经 API 读取）。完成标准：注入演示可复现取证报告 + handbook CI 误红处置行 + 全场景零漂 + 成因排查（修不了则登记 lessons，取证链本身是产物）。
- 结束方式：budget.max_time 6h 耗尽，停在「review: review 4eee2f04, round 2, visit 6, retry 2 after no verdict」。总耗 6h39m / $17.65（implement 2 轮 4h3m、review 3 轮 2h20m）。
- 结论先行：**任务自身的工作没有可修的错——交付物 622 行八件套（取证注册表/双注入开关/60s 疑似判定/handbook 处置协议/lessons/92 行单测）两轮 verify 全绿、两笔 head 的 CI web 检查全 success；round 1 审核驳回的逻辑错误（`inFlight>0` 形态永远触发不了 60s 报告）在 visit 2 已修。它卡在结构性夹缝：chore.yaml 的 implement 120m / review 60m / max_time 6h 三处预算全部校准于 #181 之前，而 #181 合并后（2026-12-08）任何运行时验证都要先付「同步 3672 资产 + 全量构建 html5」的每容器税费（CI 实测构建步 11m01s、agent 容器外推 21-26m，#194 量测）——工作本身装得下，工作+验证装不下。修复落点 `.orchestrator/`（AlwaysProtected，任何流水线写面开不了），且「调多大、是否顺手修构建成本」是多旋钮裁决。**

## 一、交付核实：该做的都做了（克隆侧本轮逐一核）

分支 `task/issue-211@4eee2f04`，两笔提交，`git diff origin/main...4eee2f04 --stat`：**8 文件 +622/−8**：

| 件 | 本轮核实 |
|---|---|
| `src/shim/LoadForensics.hx`（185 行，新） | boot 期 swf 加载注册表：发起/完成/报错/吞掉标记 + lime html5 请求层探针（activeRequests/17 并发/排队 uri），挂 `__openflFarmLoadReport` |
| `tools/scenario.mjs`（+93） | 60s 疑似取证报告（`BOOT_STALL_SUSPECT_MS`/`REPORT_EVERY`）：三源合一回答 issue 要的四问（哪个 swf/发起多久/请求层见过它吗/最后 load 事件）；`lastNetAt` 只在网络动作落地时重置——**正是 round 1 驳回点的修复**，diff 内注释逐字写明「无条件重置会把 stallIdleMs 永远刷回 ~BOOT_POLL_MS……该形态的取证报告就此废掉（#211 review 实证）」 |
| `tools/nodeboot/nodeboot.mjs`（+53） | 两种确定性注入：`SCENARIO_SWALLOW_LIB`（inFlight=0「请求从未发出」族）与 `SCENARIO_HOLD_PATH`（inFlight>0「send 已见、应答永不到」族）；drive 超时 dump 引导取证 |
| `src/shim/LocalSwfLoader.hx`（+9）、`test/LoadForensicsTest.hx`（92 行）、`test/TestMain.hx`（+6） | 注册表接线与纯逻辑单测 |
| `handbook/architecture/scenario-visual-gate.md`（+133） | 「CI 误红处置」节：ENOENT/引导 N 轮未完成/无视觉 diff 三特征判别句 + 分形态判读表 + 注入标记防误读——issue 完成标准 3 逐条落地 |
| `handbook/lessons/index.md`（+59） | 成因排查登记（muts 冻结值是断点位置的机器读数等）——issue 允许「修不了则登记 lessons 仍算交付」 |

验证矩阵（#217 正文摘要 + GitHub API 本轮实查）：两笔 head 的 verify 全绿（compile/test/json-facade exit 0）；**CI web 检查 41441a50 与 4eee2f04 均 success**（run 48217687520：03:01:38→03:34:47 共 33m09s；run 48237313529：05:36:35→06:23:56 共 47m21s）；round 1 驳回（19m39s 出 verdict）是**实质审核**且已被 visit 2 修复。离出口只差一步：round 2 的 review verdict。

## 二、卡在哪：两轮 review round 2 都在「活着干活」中被 60m 硬切

两轮 no-verdict 的形态完全一致（#217 正文 History ×2）：`reviewer timed out after 1h0m0s without a verdict`，最后一次模型响应在超时前 17-24 秒——不是端点挂死、不是模型失联，是干到一半被预算墙切断。第二次 attempt 的尾部日志（review-visit-5-round-2-retry-1-try-1.log 摘录）给出微观现场：

- 07:34:10 demo B（`SCENARIO_HOLD_PATH` 注入，inFlight>0 形态）**刚验证完**：报告与手册判读行逐字一致、lime 探针/注册表终态/recent 尾条全对上；
- 07:35:15 drive 120s 超时 dump 与 ENOENT 复验落齐（复现的正是 #211 要拦截的 CI 同形态）；
- 07:35:26 启动 demo A（`SCENARIO_SWALLOW_LIB` 注入，验证 round 1 核心驳回点是否真的修好）；
- 07:35:50 思考块自述：「**I have about 30 turns left**」+ 规划对照组（错误 id 注入零取证 + 基线零漂对照跑）——验证清单还剩 demo A、对照组、生成监控三件套；
- 07:36:58 停在轮询 sleep 中，07:37:29 60m 到点。

即：**60 分钟装不下这轮验证的 2/3**。单场景演示跑一轮就是 130-200s+ 墙钟（场景驱动真实等待），双形态注入 + 对照组 + 零漂抽跑 ≈ 15-25 分钟纯场景时间；此前还有读 diff、读 handbook、环境准备（同步资产 + 全量构建 + 验证 export 完整性——reviewer 自写 zip 批生成脚本补齐 export 缺口，后台任务「Resume batch zip generation」「reverse-order zip generation sweep」3600 zips 在案）与单测。

## 三、根因：预算校准基线过期——#181 资产 4.1× 膨胀后，「工作+运行时验证」越过 chore 三处预算线

- **预算本体**（`.orchestrator/pipelines/chore.yaml`，本轮读取）：implement `timeout: 120m`（:66 注记 2026-11-21 校准）、review `timeout: 60m`（:93-97 注记 2026-12-02 依 #108 校准，当时「场景验收审核单轮实测 15-22m 模型延迟 + 最高 14.8m 工具等待」）、`budget.max_time: 6h`（:21 注记「≥ 4 attempts × 120m 的最坏情况」）。
- **校准后的环境变化**：#181（2026-12-08 合并）把资产清单 892→3672（**4.1×**）、构建产物变成 zip 全族。此后任何「要在容器里真跑场景」的验证都要先付：sync-legacy-assets（本诊断容器实测 45s，3672 条目落盘）+ `openfl build Project.xml html5` 全量构建（CI 实测构建步 11m01s、agent 容器实测 21m01s-26m21s，#194 量测，`docs/diagnosis/issue-181.md` §二）。场景运行时本身没变慢——**变慢的是进门前的那道税**，且每个容器（implement 每次 attempt、review 每次 attempt）各付一次。
- **算术**（本轮实测/外推拼账）：
  - implement 一轮：编码 30-60m + 构建税 ~20m + 演示双形态（130-200s×2~4）+ 全场景零漂扫 6 场景（plant/harvest-all/refresh/warehouse/bag-plant/guide，串行各数分钟，#211 完成标准硬性要求）≈ **贴满或超过 120m**——实测两轮 implement 全部打满 cap（2h1m38s、2h1m36s，结束时仍在推进：visit 2 最后一次模型响应在超时前 18s/3m41s）。注意：cap 打满不等于失败，交付照旧 commit、verify 照旧绿——但意味着 implementer 没有任何余量吸收 flake 重跑或补充证据。
  - review round 2 一轮：读 diff/handbook ~10m + 构建税 ~20m + demo A/B + 对照组 + 零漂抽跑 ~20m+ ≈ **60-90m > 60m**——两次实证。
  - 干净一遍过全程：implement 120m（打满）+ CI 33-47m + review 60-90m ≈ **3.5-4.2h，占 6h 的 60-70%**——round 1 一次合法驳回（-19m 审核 + 完整 implement 返工 +13-47m CI + 完整复审）直接把任务推出预算。实测总耗 6h39m 正好是这个形态。
- **对照**：review 60m 校准时的 #108（2026-12-02）场景验收没有双注入演示义务、构建产物还是 892 资产量级（构建税 <10m）；implement 120m 校准时（2026-11-21）chore 的典型任务根本没有场景验证面。#211 是**第一类「取证链必须活体演示」的 chore**（完成标准 a 明文：「复现路径或注入模拟可演示拦截报告的产出形态」），验收成本与旧校准不再匹配——结构性，不是本轮运气差。
- ** exacerbate 因子（非根因，但吃同一本账）**：#211 要取的证正是 boot-stall flake 本身——demo 复验跑出了 `missing=1` + ENOENT（review 摘录 07:35:15），验证环境自身会间歇性吃掉分钟级重跑。

## 四、为什么不是 RERUN、不是 FILE-FIX 进 repair

- **RERUN from review**：review 每次 attempt 都是全新容器，验证税全额重付；60m 上限不改，第三轮做同一套验证大概率同点再死（两轮实证同形态、第二次死时验证清单还剩三件）。靠「换一个审核者少验证一点」过关等于要求审核放水——不是可接受的胜利路径。
- **RERUN from implement**：更糟——烧掉已通过的 verify 与绿 CI，重付 2h implement，到头还是撞同一面 review 墙。
- **FILE-FIX pipeline:repair**：修复落点是 `.orchestrator/pipelines/chore.yaml`——`.orchestrator/` 是编排器 AlwaysProtected（repair.yaml:7 头注引 internal/pipeline/project.go:25：任何流水线配置开不了它；diagnose_apply.go 的写面对照会把 files: 全落写面之外的修复单自动改派 needs-owner）。既然终点同样是所有者，且修复内容不是单点机械改（见下），直接 NEEDS-OWNER 省一轮空转。
- **为什么不把修复写成纯机械 spec**：需要动的不是一个数。①review timeout 60→?（实证缺口 +15-25m，120m 与 implement 对齐是自然候选，但翻倍后单轮成本上限同步翻倍——是价值裁决）；②max_time 6h→?（干净路径实证已占 60-70%，对齐默认流水线 12h 还是保守 10h——裁决）；③implement 120m 要不要动（本轮非阻塞但同类验证重 chore 必撞）；④**更根本的岔路**：是不停加预算喂构建税，还是修构建税本身（跨阶段复用构建产物/增量构建/审核改走 CI artifact——这是体系级优化，归所有者定方向）。单点 FILE-FIX 规格盖不住这个决策面；#194 先例（docs/diagnosis/issue-181.md 第一节）同款「预算与任务要求不匹配 + 落点在写面之外」判的正是 NEEDS-OWNER。

## 五、给所有者的裁决建议（报告即依据；均不阻塞「先看住 #211」）

1. **立即项（解锁 #211）**：`.orchestrator/pipelines/chore.yaml` review `timeout: 60m → 120m`（依据 §二：第二次 attempt 死时离验证收尾估差 15-25m；120 与 implement 同值，chore 注释口径自洽）+ `budget.max_time: 6h → ≥10h`（依据 §三算术：干净路径实证 3.5-4.2h，一次驳回返工 +2.5-3.5h，6h 对「验证重 chore + 一次合法驳回」在数学上装不下；默认流水线 12h 是先例锚）。落地后 #211 从 **review** 重跑（分支 head 4eee2f04 即完整交付，CI 已绿，只欠 verdict——implement/CI 不用重付）。
2. **顺手裁决（非阻塞）**：implement `timeout: 120m` 对「要完成标准含场景扫的 chore」已无余量（两轮打落实证）——可升 180m 或接受「验证尾巴烧进 review 前的 cap 打满」为常态。
3. **方向裁决（体系级，另案）**：每容器 ~20m 构建税是本仓的新稳态成本（#181 后），靠加 timeout 喂它是线性放血。候选：构建产物跨阶段复用（编排器层缓存 export/html5/bin）、或场景验证类任务的审核改以下载 CI artifact 为起点（web-build 已 upload-artifact，web.yml:78-82）。这不是 #211 的阻塞项——但没有它，下一个「必须活体演示」的 chore 还会把账烧穿。

## 六、附：machine 两次自诊断与本诊断一致

#217 正文 History 两次 no-verdict 均附「raise timeout on stage review in .orchestrator/pipeline.yaml」——编排器的自动处置建议与本报告 §五.1 的解锁项同向；它缺的只是 max_time 与构建税这层算术（机器只见 stage 级死因，不见全局账）。

（本次诊断仅新增本文件，未动任何其他文件；未提交、未推送，由编排器收口。/task-logs 未挂载——worker 未配 mount 或目录已清理，日志证据以 #217 正文摘要的摘录为准：review-visit-5-round-2-retry-1-try-1.log 尾部逐条、verify/preflight 日志、History/Timeline/Usage 表；克隆侧本轮逐一核实：分支 diff 八件套内容与 stat、round 1 驳回点的 lastNetAt 修复注释、handbook「CI 误红处置」节成文、chore.yaml/repair.yaml/diagnose.yaml 行号级配置、web.yml artifact 上传步、6 个场景文件清单、docs/diagnosis/issue-181.md 两处先例原文；GitHub API 本轮实查：#211/#217 正文与标签、#211 唯一评论、PR #216 状态、run 48217687520/48237313529 两笔 web 检查 success 与起止时刻、main 近三轮 web success。本诊断容器实测：sync-legacy-assets 45s/3672 条目——未实测全量构建时长，haxe/haxelib 不在诊断容器，见 UNVERIFIED。）

UNVERIFIED: agent 容器全量构建 html5 的本次实测时长 | 诊断容器没有 haxe/haxelib（diagnose 流水线无 preflight、不装工具链）；21m01s-26m21s 采用 #194 在同类容器量测、11m01s 为 CI 实测，两者均已随 #181 落地生效，量级判断不依赖复测

UNVERIFIED: 全场景零漂扫的精确墙钟 | implement 日志未挂载（/task-logs 缺席），6 场景×各数分钟为 scenario-runner 手册与 review 摘录的外推；不影响「120m cap 两轮打满」的实证结论

FOLLOW-UP: 场景验证环境自身被 boot-stall flake 间歇性吃掉 | review 摘录 07:35:15 复验跑出 missing=1+ENOENT（demo 环境 zip 不全/交付中断），验证任务要为被验证的 flake 本身付重跑税——#211 取证链落地后这类现场才有据可查，属预期自愈项，不另开工单

FOLLOW-UP: 构建税（每容器 ~20m）成为 #181 后稳态成本，靠 timeout 喂养是线性放血 | 体系级优化候选在 §五.3（产物跨阶段复用 / 审核走 CI artifact），open issues 未见工单

VERDICT: NEEDS-OWNER chore 流水线三处预算校准于 #181 资产 4.1× 膨胀前，如今装不下验证型 chore：review 60m 被两轮实证截断在验证收尾前（差 15-25m）、max_time 6h 连「干净路径 3.5-4.2h + 一次合法驳回返工」都容不下、落点 .orchestrator/pipelines/chore.yaml 是 AlwaysProtected——可否按报告 §五.1 升 review timeout 60m→120m + max_time 6h→≥10h（并顺手裁决 implement 120m 与构建税体系级方向），随后从 review 重跑 #211（4eee2f04 交付完整、CI 已绿，只欠 verdict）？
