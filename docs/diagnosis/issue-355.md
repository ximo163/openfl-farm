# issue #355 诊断：write-tests 起跑后第一个模型调用（94 秒）被服务商间歇性 400 击倒——「Devin … try a different model」事故家族第四次现身（#326/#327 凌晨窗、#329 17:47 UTC、本次 19:23 UTC），零提交、分支从未创建；本诊断会话自身在事故点后几分钟于同一模型组连续正常工作，纯属供应商侧瞬时事故，重跑即解

- 诊断对象：#355「[DiagLog 加固] assetLibraryFailed 的 Std.string(err) 同属敌意 toString 家族未守护（:624）——照 #303 守护边界同款收口」（默认流水线；标签面经 WebFetch 核实：agent:ready / source:follow-up / status:needs-human，无 from:*）。
- 结束方式：2026-12-24 19:23:34 UTC needs-human——write-tests attempt 1 的**第 1 个**模型调用被接口以 HTTP 400 拒（`API Error: 400 Devin: There is an issue with this request, please try a different model.`），编排器判为确定性拒绝、不烧重试直接转人工，CreateDiagnosisIssue 开出本单 #370（正文首行「自动诊断（#376）」）。
- 结论先行：**任务的工作面是零——没有分支、没有 commit、没有任何阶段产物可抢救；任务本体也没有暴露任何仓内缺陷**（preflight 重用通过，收尾评论里单元测试全绿、VERIFY_EXIT 0、json-facade ok）。死因与 #326/#327/#329 同文同事：服务商侧间歇性 400，文案逐字相同。同组 group/auto-glm-5-3 在事故点前 3 分钟探针正常、事故点后几分钟本诊断会话自身连续正常调用，证明墙不是确定性的——编排器收尾词「重试多少次、换多强的模型都只会撞同一面墙」对本案例是误判。**RERUN（不带 from）**：write-tests 本就是首阶段，零提交下从头重跑无任何损失，与 issue-326/327/329 三份已合流诊断同款判定。

## 一、本轮实际发生了什么（每条有出处）

本轮 /task-logs 挂载缺席（目录已被清理），证据以诊断单正文携带的日志摘要为准，逐条对应：

| 时刻 (UTC) | 事件 | 结果 |
|---|---|---|
| 19:20:27–36 | ProbeModel(strong) | ok：`probe-strong-20261224-192037-t1.log` result "OK"，同组 group/auto-glm-5-3，8 秒——探针照常探不出实跑的死法（与 #326/#327/#329 同形） |
| 19:20:38 | preflight | **reused**（重用既有通过结果）；收尾评论携带的测试输出全绿（utest 各用例 OK、`VERIFY_EXIT 0`、`json-facade-only.sh` exit=0）——**main 基线干净，无仓内缺陷** |
| 19:20:41 | write-tests attempt 1 起跑 | clone 18s 后 agent 会话开始 |
| 起跑后 ~94s | **第 1 个模型调用** | **400**：编排器 Usage 表 write-tests runs=1 / turns=1；Model performance 表 calls=1 / median 1m34s / retries=0 / stream errors=0；结果「refused」 |
| 19:23:34 | StageAgent 收口 | 「attempt 1 was refused by the model endpoint (HTTP 400)」→ CreateDiagnosisIssue 开出 #370 → SetStatus needs-human |

分支状态本轮实查：`git ls-remote origin refs/heads/task/issue-355` → 空（本诊断容器内执行，19:27 UTC）——**task/issue-355 从未存在过**。Timeline 分解里 refusal 之后仍列 generate 39s / push 15s，是 StageAgent 的固定收尾步骤在零提交下空跑（push 无 commit 可推），与 ls-remote 为空互证。agent 一个 turn 都没走完就死了，一行测试都没开始写。

任务本体在当前 main（64e20afa）仍未动工：#355 是 #303 守护边界的 follow-up（source:follow-up 标签），DiagLog 的 assetLibraryFailed 处 `Std.string(err)` 守护任务有完整、未受污染的工作可做。

## 二、根因

### 第一层（真正的事故）：服务商间歇性 400，同家族第四次独立事故

「API Error: 400 Devin: There is an issue with this request, please try a different model.」这个文案在本仓已出现四次：#326（03:29 UTC，docs/diagnosis/issue-326.md §二）、#327（03:36 UTC，docs/diagnosis/issue-327.md §二）、#329（17:47 UTC，docs/diagnosis/issue-329.md §二）、本次 #355（19:23 UTC）。四起同构：probe 探针全活、实跑被拒、retries=0 且无 limitReset 迹象（非限流）、同组模型在事故点前后连续正常工作。

本次与 #329 的形态差异只在死亡位置：#329 死于第 25 个调用（24 个已成功），本次死于第 1 个调用。但死亡签名一致——#329 死亡调用耗时 ~97 秒，本次 ~94 秒（1m34s）。**90 秒量级的延迟后返回 400 是后端处理中途故障的签名，不是请求校验拒绝**（载荷非法的确定性校验在毫秒内返回）。再叠加：事故点前 3 分钟同组探针活、17:38 与 17:54 UTC 两小时后窗内同组大上下文诊断会话连续合流 main（git log：484575a2 于 17:38:17 UTC、64e20afa 于 17:54:51 UTC，均为 +0800 时间戳换算）、事故点后几分钟本诊断会话自身在同一模型组上连续正常调用（本会话模型标识 group/auto-glm-5-3，你正在读的这份报告就是证据）——间歇性钉死，「请求本身违法」排除。

### 第二层（为什么直接 needs-human 而不是重试）：编排器把间歇性拒绝误判为确定性拒绝

收尾词（诊断单正文逐字）：「这不是限流，也不是 agent 的工作失败：接口对这个请求的回答是确定的，重试多少次、换多强的模型都只会撞同一面墙……414 这类『请求本身被拒』的确定性错误通常出在网关侧」。这个判断对**本次**是错的——墙不是确定性的，第一节的证据链证明同组请求在事故点前后几分钟连续成功；且收尾词建议的排障路径（`deploy/dev.sh agent-check`）在本仓不存在（`ls deploy` → No such file），是模板化文案。该误诊策略的家族性已在 issue-329.md §四 FOLLOW-UP 成文（三起时已登记，本次是第四起），编排器本体在 `.orchestrator/` AlwaysProtected 内，仓内无可修文件。

### 为什么没有 -from 续接陷阱

#355 标签面无 from:*（WebFetch 核实），尚未被任何恢复动作碰过。但同一个陷阱在等着：write-tests 是默认流水线首阶段、分支从未创建，任何带 from 语义的恢复都会逐字重演 #326/#327 的 BranchHead ConfigError（issue-327.md §一）。**重跑必须不带 from**——裸 agent:ready 重跑即走 BranchAhead(allowMissingBranch) 的 fresh 路径。

## 三、为什么 RERUN（不带 from），其余三者为什么不适用

- **零损失**：没有分支、没有 commit、write-tests 就是首阶段——从头重跑没有任何需要恢复的东西，与 issue-326/327/329 同款判定形态。
- **瞬态性已实证**：事故是 19:23 UTC 的孤立一击；本诊断会话自事故点后几分钟起在同一模型组连续正常工作，没有任何「仍在事故窗内」的迹象。无 limitResetHint → 无等待依据，不写 in（默认 10 分钟足够覆盖残余抖动）。
- **失败有下限保护**：write-tests attempts 预算只烧 1 次。若重跑再撞同形 400，说明事故窗比本诊断观测到的更长——届时按规则走第二次诊断，恒转 NEEDS-OWNER 归模型路由/凭证侧，那是重跑才暴露的分叉，不是现在预猜的理由。
- **不是 FILE-FIX**：main 基线 preflight 绿（reused 通过，收尾评论 VERIFY_EXIT 0）；事故点在模型网关（仓外），误诊策略在编排器（`.orchestrator/` AlwaysProtected，仓内无可修文件——issue-324/326/327/329 四份诊断均已成文）。
- **不是 FILE-OPT**：本单唯一的机器动作必须是重跑本身；系统性薄弱项（400 误诊策略 + probe 探针盲区）已在 issue-329.md §四登记两条 FOLLOW-UP 且该报告已合流（64e20afa），本次无新增薄弱项，重复立案只造噪音。
- **不是 NEEDS-OWNER**：#370 正文与评论均无「第二次诊断」标记（WebFetch 核实）；对 #355 机器从未执行过任何判定驱动的自动动作（这是第一次诊断，`git log --all -- docs/diagnosis/issue-355.md` 为空）；解锁路径完全机械——无分支任务免用 from 标签、裸 agent:ready 重跑，与 owner 已在 #326/#327 上执行过、#329 诊断同款判定的恢复动作一致。

## 四、报告范围与核实手段声明

本轮核实：诊断单正文携带的日志摘要（probe 日志全部输出逐条：result "OK"、同组模型标识、8 秒时长；Timeline 分解；Usage 与 Model performance 表逐字段；收尾评论的测试输出与 VERIFY_EXIT 0）、克隆 git ls-remote（origin 无 task/issue-355）、git log origin/main 合并时间锚点、WebFetch GitHub 公开页（#355 标签面无 from:*、state open；#370 无「第二次诊断」、标签 diagnoses:355 / pipeline:diagnose）、既往三份同族诊断报告（issue-326/327/329.md）的判定先例、`.orchestrator/` 写面保护惯例、deploy/ 目录不存在之实查。/task-logs 挂载本轮缺席（容器内 `ls /task-logs` → No such file），write-tests 死亡调用的逐行日志不可直读——以正文摘要为准，已在上表标注。未动任何产品代码，仅新增本文件；未提交、未推送，由编排器收口。

UNVERIFIED: 服务商 400 的供给侧成因（Devin 网关后的路由/凭证/容量哪一层）不可从本容器直读——无网关日志访问权，收尾词建议的 deploy/dev.sh 排障路径在 owner 主机侧且本仓无此文件。「间歇性已过去」基于同组模型在事故点后几分钟起连续正常工作的实证，而非供应商状态页。
UNVERIFIED: 17:54→19:23 UTC 之间是否有其他兄弟任务同撞此窗（凌晨窗曾连杀三个）不可从本容器核实——只看到 #355 一单；不影响判定：单点事故的恢复动作与批量事故相同。
UNVERIFIED: 机器执行 rerun 判定的确切机制（fresh 路径 BranchAhead allowMissingBranch）不可直读编排器源码；该路径已由 #326/#327/#329 三份同款判定诊断的合流与执行先例实证。

FOLLOW-UP: 本起是「Devin … try a different model」家族第四起（#326/#327/#329/#355），issue-329.md §四已登记的两条 FOLLOW-UP（400 确定性误诊策略宜加短退避原位重试、probe 探针对此类事故无预警能力）全部继续适用且再添一例实证，不重复登记；本次新增的唯一信息是死亡位置前移到第 1 个调用——说明该间歇故障与会话进度无关，进一步支持「供应商侧容量/路由抖动」而非「上下文尺寸门槛」的定性（94 秒延迟签名与 #329 的 97 秒一致）。

```json
{"verdict":"rerun"}
```
