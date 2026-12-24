# issue #327 诊断：任务从未起跑——write-tests 唯一一次实质会话死于服务商 400「Devin … try a different model」事故窗（同窗连杀 #326/#327 及诊断 #338 本身），零提交、分支从未创建；9 小时后 owner 以 from:write-tests 标签恢复，撞上续接路径的 BranchHead 前置硬错转 needs-human。解法是编排器错误信息自己写的：不带 -from 从头重跑

- 诊断对象：#327「[种子详情页] 名称下半截被裁（度量表缺「黑体」）+ 缺「季作物/成熟时间」（GetCropID.cropTime 仍是空壳）」（默认流水线，label agent:ready / status:needs-human；issue 正文经 write-tests 阶段提示词逐字携带，`/task-logs/write-tests-attempt-1-try-1.log` prompt 节）。
- 结束方式：2026-12-24 12:32 UTC needs-human——恢复运行（"continue at stage write-tests"）第一个动作 BranchHead 报不可重试 ConfigError：「ximo163/openfl-farm has no branch task/issue-327 to continue from; run without -from to start from the beginning」（`/task-logs/activities/00131-BranchHead-try-1.json`）→ CreateDiagnosisIssue 开出本单 #348 → SetStatus needs-human → Notify（`00137`/`00149`/`00155`）。
- 结论先行：**任务的工作面是零——没有分支、没有 commit、没有任何阶段产物可抢救；任务本体也没有暴露任何仓内缺陷**（run 1 preflight 绿：History 首屏「重用 2026-12-24 03:18 任務 issue-335 在 8e9a756c 上的 preflight 結果」，`00203-CreateDiagnosisIssue` comment 节）。死因两层：① 03:32–03:36 的模型服务商 400 事故窗连杀本轮 write-tests（agent 已正常起跑、读完手册路由表，第三次模型调用被拒）；② 恢复走的是 -from 续接语义（GitHub #327 时间线：owner 移除 status:needs-human、加 from:write-tests 标签），其 BranchHead 前置假设「分支已存在」——而本轮死得太早从未建分支。编排器错误信息自带正确解法（run without -from），机器重跑一轮 fresh 路径即可解锁（BranchAhead + allowMissingBranch，run 1 已实证放行缺失分支）。**RERUN，不带 from**——同形故障 #326 的诊断（docs/diagnosis/issue-326.md，d1bcc5bd/PR #346 已合流）同款判定。

## 一、两轮运行实际发生了什么（每条有日志出处）

| 时刻 (UTC) | 事件 | 结果 |
|---|---|---|
| 03:27–03:36 | （同窗背景）兄弟任务 #326 的 write-tests 同因 400 死于 03:29；本任务诊断前单 #338 的 diagnose 阶段第一跑也被同一 400 拒 | owner 关闭 #338：「同墙双死，零诊断产出」，注记 orchestrator-agent #914（模型事故不再派生诊断单），「#324–#327 俟模型侧修复后恢复」（GitHub #338 时间线与关闭评论） |
| 03:32:26 | **Run 1**（fresh）：BranchAhead(task/issue-327, base main, allowMissingBranch: true) | OK——**分支不存在被明确允许**（`00131-BranchAhead-try-1.json`，output 0, error null） |
| 03:32:27–31 | ProbeModel(strong) | ok：`probe-strong-20261224-033231-t1.log` result "OK"，同组 group/auto-glm-5-3，3 秒——**探针照常探不出实跑请求的死法** |
| 03:32:38–03:36:39 | StageAgent write-tests attempt 1 起跑（`00197-StageAgent-write-tests-try-1.json`） | |
| 03:32:48→03:34:34 | agent 第一次模型调用成功（~105 秒） | thinking 规划正确（cropTime/flashMetrics 测试方向），并行发两个 Bash：读 `handbook/index.md` 路由表、列 `test/` 与 `src/common/`——**工具结果正常返回，仓库无任何阻碍**（`write-tests-attempt-1-try-1.log` 行 130-134） |
| 03:34:34→03:36:11 | 第二次模型调用（上下文 22548 token，~97 秒） | **400**：synthetic「API Error: 400 Devin: There is an issue with this request, please try a different model.」，api_error_status 400，terminal_reason api_error，num_turns 3（同 log 行 135-136） |
| 03:36:39 | StageAgent 收口 | noChanges: true，commitSha 空，costUsd $0.098，limitResetHint 零值（编排器不认为这是限流）；attempts 预算 4 只烧 1，escalate 未触发 |
| 03:36:39–49 | CreateDiagnosisIssue → **#338**；SetStatus needs-human；Notify（runs 1, took 4m1s） | 400 被编排器判为确定性接口拒绝：「重试多少次、换多强的模型都只会撞同一面墙，所以任务不烧任何尝试，直接转人工」（`00203`/`00215`/`00221`） |
| （03:36→12:32 之间的处理轨迹见 UNVERIFIED） | | |
| 12:32:35 | **Run 2**（continue at stage write-tests，-from 语义；触发面是 GitHub #327 时间线上 owner 账号「移除 status:needs-human + 加 from:write-tests 标签」）：LoadProject | 正常加载；stages[0] 即 write-tests——**「从 write-tests 续」与「从头跑」在语义上等价**（`00019-LoadProject-try-1.json`） |
| 12:32:40 | BranchHead(task/issue-327) | **ConfigError**：分支不存在，retryable: false（`00131-BranchHead-try-1.json`） |
| 12:32:40–48 | CreateDiagnosisIssue → 本单 #348；SetStatus needs-human；Notify | 本诊断任务的由来（`00137`/`00149`/`00155`） |

分支状态本轮实查：`git ls-remote origin refs/heads/task/issue-327` → 空（本诊断容器内执行）；task/issue-326、-338、-348 同查皆空；本地 clone 全 refs 无任何提及 327/338 的 commit。**task/issue-327 从未存在过**——03:36 的 noChanges 收口、12:32 编排器自己的 BranchHead 错误、本轮 ls-remote 三点互证。

任务本体在当前 main（d1bcc5bd）仍未动工，issue 所述两缺陷俱在（本轮逐行核实）：`src/common/GetCropID.hx:680-682` cropTime 仍是 `return ""` 的 stub（类注释自认「签名照抄；stub 返回 ""」）；`src/shim/DeviceFontMetrics.hx:78` 仅登记 `case "SimHei"`，而 :67 的 SimSun 已是 `"SimSun" | "宋体"` 双名——「黑体」缺登记如 issue 所述。三处调用方 `BuySeedWindow.hx:202`、`BuyAdSeedWindow.hx:157`、`FarmLandModel.hx:425` 均在位。任务有完整、未受污染的工作可做。

## 二、根因

### 第一层（真正的事故）：服务商 400 事故窗，模型组对实跑请求的路由拒绝

write-tests 的 agent 起跑完全正常：第一次调用成功产出正确的测试规划并读完手册路由表；死于**第二次**调用（03:36:11，上下文 22548 token）——「API Error: 400 Devin: There is an issue with this request, please try a different model.」（`write-tests-attempt-1-try-1.log` 行 135，is_api_error_message）。这不是任务的错也不是仓库的错：同一模型组 1 分钟前的 ProbeModel 探针 OK（小请求活、实跑大请求死，探针探不出）；StageAgent 收口 limitResetHint 零值（非限流）；agent 连一行被测代码都还没读。同窗实证是批量事故而非本任务特异：#326 的 write-tests 03:29 同文死、本任务的诊断前单 #338 的 diagnose 阶段也被同一 400 拒死（owner 关闭评论「同墙双死」）。

### 第二层（为什么 9 小时后转成 BranchHead 硬错）：恢复指令用了 -from 续接语义，撞上「死得太早 ⇒ 无分支」

GitHub #327 时间线：两轮 needs-human 之间，owner 账号「移除 status:needs-human、加 from:write-tests 标签」——恢复指令带 -from 语义。该路径第一个动作 **BranchHead 要求分支存在**（对照：fresh 路径同位置是 BranchAhead 且 allowMissingBranch: true，run 1 于 03:32:26 实证放行缺失分支）。本轮 attempt 死于首个实质模型调用、noChanges，分支从未创建，于是 BranchHead 以不可重试 ConfigError 硬停，按设计转 needs-human 并开出本单 #348。**错误信息自己写明了正确解法：「run without -from to start from the beginning」**——write-tests 本就是默认流水线首阶段（`00019-LoadProject` stages[0]），零提交之下「从 write-tests 续」与「从头跑」唯一差别就是这条 BranchHead 前置；不带 -from 语义恢复即解。当前 #327 标签面已无 from:write-tests（本轮 WebFetch 核实：agent:ready / source:owner / status:needs-human），fresh 重跑无标签阻碍。

## 三、为什么 RERUN（不带 from），其余三者为什么不适用

- **零损失**：没有分支、没有 commit、write-tests 就是首阶段——从头重跑没有任何需要恢复的东西。
- **必须不带 from**（与 issue-249/#302 的带 from rerun 不同，原因与 issue-326 诊断 §三 相同）：带 from 的恢复走的就是撞墙的续接路径（BranchHead 前置）；分支不存在时逐次同形 ConfigError。不带 from 的新一轮走 BranchAhead(allowMissingBranch)，run 1 已实证放行。若 owner 侧手工恢复，同样免用 from:* 标签，裸 agent:ready 重跑。
- **瞬态性**：400 发生在 03:36，距本诊断 9 小时；事故窗后同组 group/auto-glm-5-3 已连续跑通三个大上下文会话——#324 诊断（PR #344，11:54 UTC 合流）、#326 诊断（PR #346，12:29:44 UTC 合流）、本诊断会话自身——且 owner 在 #338 关闭评论已宣告模型侧修复并恢复 #324–#327。无 limitResetHint → 无等待依据，不写 in。
- **失败有下限保护**：write-tests attempts 4、escalate after 2 → strong2；budget maxRuns 30 / maxTime 12h（`00019-LoadProject` budget 节），只烧掉 1 轮。若重跑仍确定性 400，按规则第二次诊断恒转 NEEDS-OWNER，届时归模型路由/凭证侧——那是重跑才暴露的分叉，不是现在预猜的理由。
- **不是 FILE-FIX**：main 基线 preflight 绿（History 首屏行）；事故点在模型网关（仓外）与编排器续接语义（`.orchestrator/`，AlwaysProtected，任何流水线写面开不到——判 FILE-FIX 点名它们只会自动落 needs-owner 绕一圈，issue-324 诊断 :57 已成文）——无可修文件。
- **不是 FILE-OPT**：阻塞本体不是仓内可立项的薄弱项；续接语义边角已在 issue-326 诊断登记 FOLLOW-UP，本轮只补新证据（见文末），不占本判定唯一的机器动作——那个动作必须是重跑本身。
- **不是 NEEDS-OWNER**：本单正文无「第二次诊断」标记（#348 正文已核实）；对 #327 机器从未执行过任何判定驱动的自动动作（首个诊断 #338 死于判定产出之前、被 owner 零产出关闭）；模型侧已修复（owner 自己的行动 + 三个后续会话实证）；解锁路径完全机械——编排器错误信息自己写明了它。

## 四、报告范围与核实手段声明

本轮核实：/task-logs 全量活动 JSON（两轮 runId 各自关键事件：BranchAhead / ProbeModel / StageAgent / CreateDiagnosisIssue×2 / BranchHead / SetStatus / Notify）、write-tests attempt-1 全文日志 142 行（含 issue #327 正文逐字与 agent 两次模型调用的完整轨迹）、probe 日志、克隆 git ls-remote（origin 无 task/issue-327/-326/-338/-348）与全 refs 提交检索、GitHub #327/#338/#348 页面（web 读取：标签流、owner 评论、#338 关闭记录、#348 无「第二次诊断」）、当前 main 两缺陷代码逐行（GetCropID.hx:680、DeviceFontMetrics.hx:67/78 及三调用方）、既往诊断报告的判定先例与格式（issue-249/#302 带 from rerun、issue-326 同形 rerun、issue-324 needs-owner）。未动任何产品代码，仅新增本文件；未提交、未推送，由编排器收口。

UNVERIFIED: 03:36→12:32 的恢复轨迹细节——挂载活动日志只覆盖两轮 run 的关键事件，from:write-tests 标签由谁的手发出（owner 控制台批量恢复 #324–#327，还是其工具代发；时间上紧随 #326 诊断 PR 合流 12:29:44 之后 2m51s、#326 的 run 2 11:57 同样紧随 #344 合流 11:54，但相关不等于因果）从容器内不可分；不影响判定：续接语义（BranchHead 前置）与零提交事实由活动日志 + ls-remote 钉死。
UNVERIFIED: 服务商 400 的供给侧成因与「模型侧修复」的具体内容不可从本容器直读（无网关日志/路由访问权；仅有 owner 在 #338 关闭评论的陈述）。「已恢复」基于同组三个大上下文会话全正常 + owner 恢复动作本身；原 400 无法在本环境复现。
UNVERIFIED: 机器执行 rerun 判定的确切机制（是否走 BranchAhead allowMissingBranch 的 fresh 路径）不可直读；fresh 路径放行缺失分支已由 run 1 的 BranchAhead 活动实证，且 #326 诊断同款判定已合流在案。

FOLLOW-UP: 编排器续接语义/恢复 UX 边角（issue-326 诊断 :51 已登记候选方向：BranchHead 遇缺失分支 ConfigError 自动降级 fresh start）——本轮新增实证：触发面已从「机器排程」扩大到「owner 手工 from:<stage> 标签恢复」：零提交任务（首阶段 attempt 死于 API 错误、noChanges）任何 from 恢复必然同形硬错，一小时内同墙烧掉两轮诊断循环（#345 11:57、#348 12:32）。补充建议：恢复入口对「无分支任务」提示免用 from 标签（或消费 from 标签前先查分支存在性）。引擎侧（`.orchestrator/`，本仓写面外），供所有者参酌，不阻塞本单。

```json
{"verdict":"rerun"}
```
