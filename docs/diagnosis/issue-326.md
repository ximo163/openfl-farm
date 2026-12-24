# issue #326 诊断：任务从未真正起跑——write-tests 唯一一次模型调用被服务商 400 拒（"Devin … try a different model"），零提交、分支从未创建；8.5 小时后的续接运行按 -from 语义在 BranchHead 前置上硬错转 needs-human。解法就是编排器错误信息自己写的：不带 -from 从头重跑

- 诊断对象：#326「[确定性闪退] 点「升级土地」即崩：RedUpWindow.init 里 requestClass 同步回调，确认按钮和页签还没创建 + 全仓同族普查」（默认流水线；issue 正文经 write-tests 阶段提示词逐字携带，`/task-logs/write-tests-attempt-1-try-1.log` 的 prompt 节）。
- 结束方式：2026-12-24 11:57 UTC needs-human——续接运行（"continue at stage write-tests"）第一个动作 BranchHead 报 ConfigError（retryable: false）：「ximo163/openfl-farm has no branch task/issue-326 to continue from; run without -from to start from the beginning」（`/task-logs/activities/00131-BranchHead-try-1.json`）→ CreateDiagnosisIssue 开出本单 #345 → SetStatus needs-human → Notify（`/task-logs/activities/00149-SetStatus-try-1.json`、`00155-Notify-try-1.json`）。
- 结论先行：**任务的工作面是零——没有分支、没有 commit、没有任何阶段产物可抢救；任务也没有暴露任何仓内缺陷**（main 基线 preflight 绿）。死因是两层基础设施事故：① write-tests attempt 1 的第一个、也是唯一一个模型 API 调用被服务商 400 拒，agent 一行代码没读没写；② 失败后的续接被排成 -from 续接路径，其 BranchHead 前置假设「分支已存在」——而这一轮 attempt 死得太早，从未创建分支。编排器错误信息自带正确解法（run without -from），机器重跑一轮 fresh 路径（BranchAhead + allowMissingBranch，run 1 已实证放行缺失分支）即可解锁。RERUN，不带 from。

## 一、两轮运行实际发生了什么（每条有日志出处）

| 时刻 (UTC) | 事件 | 结果 |
|---|---|---|
| 03:18:30 | preflight（针对 main 8e9a756c） | 结果缓存生成且全绿（03:27:35 ReadPreflightCache 命中，活动无错，流水线随即放行进阶段） |
| 03:27:23 | **Run 1**（fresh，无 -from）：BranchAhead(task/issue-326, base main, allowMissingBranch: true) | OK——**分支不存在被明确允许**（`00131-BranchAhead-try-1.json`） |
| 03:27:24–33 | ProbeModel(strong) | ok：`probe-strong-20261224-032733-t1.log` result "OK"，同一模型组 group/auto-glm-5-3，9 秒 |
| 03:27:41 | StageAgent write-tests attempt 1 起跑（`00197-StageAgent-write-tests-try-1.json`） | |
| 03:27:52–03:29:29 | agent 唯一一次 API 调用 | **400**：synthetic assistant 消息「API Error: 400 Devin: There is an issue with this request, please try a different model.」，api_error_status 400，terminal_reason api_error，num_turns 1（`write-tests-attempt-1-try-1.log`） |
| 03:29:57 | StageAgent 收口 | noChanges: true，commitSha 空，perf.calls 1、contextChars 735——零工具调用、零读写；limitResetHint 零值（编排器不认为这是限流） |
| （03:29–11:57 之间编排器的调度轨迹，活动日志未挂载，见 UNVERIFIED） | | |
| 11:57:19 | **Run 2**（continue at stage write-tests，带 -from）：LoadProject | 正常加载项目配置（`00019-LoadProject-try-1.json`） |
| 11:57:23 | BranchHead(task/issue-326) | **ConfigError**：分支不存在，retryable: false（`00131-BranchHead-try-1.json`） |
| 11:57:23–31 | CreateDiagnosisIssue → #345；SetStatus needs-human；Notify | 本诊断任务的由来（`00137`/`00149`/`00155`） |

分支状态本轮实查：`git ls-remote origin refs/heads/task/issue-326` → 空（本诊断容器内执行，12:15 UTC）；本地 clone 亦无该分支。**task/issue-326 从未存在过**——03:29 的 noChanges 收口、11:57 编排器自己的 BranchHead 错误、本轮 ls-remote 三点互证。

## 二、根因

### 第一层（真正的事故）：服务商 400，模型组一次路由拒绝

write-tests 的 agent 会话初始化完成后，第一个模型调用（也是整个任务唯一一次）被模型组后端以 400 拒绝：「API Error: 400 Devin: There is an issue with this request, please try a different model.」（`/task-logs/write-tests-attempt-1-try-1.log`：is_api_error_message: true、model 为合成占位 `<synthetic>`、单次调用 97 秒、无任何工具调用）。这不是任务的错也不是仓库的错：同一模型组 20 秒前的 ProbeModel 探针正常返回 OK；StageAgent 收口的 limitResetHint 为零值，说明编排器也不认为这是限流窗口；agent 连一行 legacy/反编译代码都没读过。

### 第二层（为什么没有自动重试、而是 needs-human）：续接路径的前置假设撞上「死得太早」

默认流水线五阶段：write-tests → review-tests → implement → review-impl → merge（ReadPreflightCache/LoadProject 的 stages 数组）——**write-tests 是首阶段**。正常一轮 attempt 会提交测试并推送分支（origin 上大量 task/issue-* 分支即此机制的产物）；attempt 1 死于首个 API 调用、noChanges，分支从未创建。编排器把失败后的下一步排成「continue at stage write-tests」（-from 语义），该路径的第一个动作是 **BranchHead——要求分支存在**（对照：fresh 路径同位置是 BranchAhead 且 allowMissingBranch: true，run 1 实证放行缺失分支）。于是 BranchHead 以不可重试的 ConfigError 硬停，按设计转 needs-human 并开出诊断 #345。**错误信息自己写明了正确解法：「run without -from to start from the beginning」。**

## 三、为什么 RERUN（不带 from），其余三者为什么不适用

- **零损失**：没有分支、没有 commit、没有比 write-tests 更早的阶段——从头重跑没有任何需要恢复的东西。
- **必须不带 from**（本判定与 issue-249/#302 的带 from rerun 不同之处，原因写明）：带 from 的重跑走的就是撞墙的 -from 续接路径（BranchHead 前置）；分支不存在时逐次同形 ConfigError。不带 from 的新一轮走 BranchAhead(allowMissingBranch)，run 1 已实证放行。
- **瞬态性**：400 发生在 03:29，距本诊断 8 小时 46 分；同组 20 秒前 probe OK；本诊断会话自身就跑在同一模型组 group/auto-glm-5-3 上（大体量提示词，正常工作）；同一时期兄弟任务正常合流（#340 在任务起跑前已合入 main 8e9a756c，#344 其后合入 019956c2——main 在 #326 卡死期间照常前进）。无 limitResetHint → 无等待依据，in 走默认。
- **失败有下限保护**：write-tests attempts 4、escalate after 2 → strong2；budget maxRuns 30 / maxTime 12h，只烧掉 1 轮。若重跑仍确定性 400（说明该模型组对大体量请求的路由坏了），按规则第二次诊断恒转 NEEDS-OWNER，届时归模型路由/凭证侧——那是重跑才暴露的分叉，不是现在预猜的理由。
- **不是 FILE-FIX**：main 基线 preflight 绿；事故点在模型服务商路由（仓外）与编排器续接语义（`.orchestrator/`，AlwaysProtected，任何流水线写面开不到）——无可修文件。
- **不是 FILE-OPT**：阻塞本体不是仓内可立项的系统性薄弱项；引擎侧的续接语义边角按 issue-302 先例记 FOLLOW-UP 呈所有者，不占本判定的唯一动作。
- **不是 NEEDS-OWNER**：没有凭证/外部系统/价值裁决要现在问；解锁路径完全在机器自治范围内——编排器错误信息自己写明了它。

## 四、报告范围与核实手段声明

本轮核实：/task-logs 全量活动 JSON（两个 runId 各自关键事件：BranchAhead / ProbeModel / StageAgent / BranchHead / CreateDiagnosisIssue / SetStatus / Notify）、write-tests attempt-1 全文日志（含 issue #326 正文逐字）、probe 日志、克隆 git ls-remote（origin 无 refs/heads/task/issue-326）与 git branch -a、既往诊断报告的判定先例与格式（issue-249/#302 rerun、issue-324 needs-owner）。未动任何产品代码，仅新增本文件；未提交、未推送，由编排器收口。

UNVERIFIED: 03:29→11:57 之间编排器的调度轨迹——挂载活动日志只覆盖两轮 run 的关键事件（03:18 的 preflight 缓存时间戳暗示更早还有一次启动，其活动日志未挂载）；不影响判定：分支从未被创建由 03:29 的 noChanges 收口、11:57 的 BranchHead 错误、本轮 ls-remote 三重钉死。
UNVERIFIED: 服务商 400（"Devin"）的供给侧成因不可从本容器直读（无服务商日志/路由访问权，gh 不在容器内）；「瞬态」判断基于同组 probe 20 秒前 OK、本诊断会话同组正常、任务零接触仓库，原错误无法在本环境复现。

FOLLOW-UP: 编排器续接语义边角——首阶段 attempt 在创建任何提交/分支之前死于 API 错误（noChanges）时，排定的「continue at stage X」第一步 BranchHead 即硬错转 needs-human，白烧一轮诊断循环，而正确自动动作就是错误信息自己写的「run without -from」。候选方向：BranchHead 遇分支缺失的 ConfigError 时自动降级为 fresh start（fresh 路径本就 allowMissingBranch）。引擎侧、本仓写面外，供所有者参酌，不阻塞本单。

```json
{"verdict":"rerun"}
```
