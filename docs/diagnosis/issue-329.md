# issue #329 诊断：write-tests 起跑 6 分钟、25 轮正常推进后被服务商间歇性 400 击倒——「Devin … try a different model」事故家族第三次现身（前两次 #326/#327 为凌晨窗），零提交、分支从未创建；同组模型前后几分钟连续跑通大上下文会话，纯属供应商侧瞬时事故，重跑即解

- 诊断对象：#329「[真机滤镜失真] 土地详情文字白描边变暗晕看不清 + 弹窗阴影没垫在半透明底板下导致透底发白」（默认流水线；issue 正文经 write-tests 阶段提示词逐字携带，`/task-logs/write-tests-attempt-1-try-1.log` 的 prompt 节行 9-46）。
- 结束方式：2026-12-24 17:47:24 UTC needs-human——write-tests attempt 1 的第 25 个模型调用被接口以 HTTP 400 拒（`API Error: 400 Devin: There is an issue with this request, please try a different model.`），编排器判为确定性拒绝、不烧重试直接转人工，CreateDiagnosisIssue 开出本单 #367（`/task-logs/activities/00215-CreateDiagnosisIssue-try-1.json`）→ SetStatus needs-human → Notify。
- 结论先行：**任务的工作面是零——没有分支、没有 commit、没有任何阶段产物可抢救；任务本体也没有暴露任何仓内缺陷**（main 基线 preflight 绿：History「preflight: passed on main」）。死因是服务商侧间歇性 400——与 #326/#327 凌晨窗（03:29–03:36 UTC）同文同事，但这次是 17:47 UTC 的**第二次独立事故窗**。同组 group/auto-glm-5-3 在事故点前后几分钟连续跑通同量级会话（事故前 9 分钟 #325 诊断会话整体合流、事故后 4 分钟起本诊断会话自身一直正常工作），证明墙不是确定性的——编排器收尾词「重试多少次、换多强的模型都只会撞同一面墙」对本案例是误判。**RERUN（不带 from）**：write-tests 本就是首阶段，零提交下从头重跑无任何损失。

## 一、本轮实际发生了什么（每条有日志出处）

| 时刻 (UTC) | 事件 | 结果 |
|---|---|---|
| 17:38:17 | （同窗背景）#325 的诊断任务整体合流 main（commit `484575a2`，PR #366）——一次完整的大上下文 agent 会话在同一模型组上正常跑完 | git log origin/main 首行 |
| 17:40:01 | **Run 1**（fresh，无 -from）：BranchAhead(task/issue-329, base main, allowMissingBranch: true) | OK——分支不存在被明确允许，output 0, error null（`00131-BranchAhead-try-1.json`） |
| 17:40:02–05 | ProbeModel(strong) | ok：`probe-strong-20261224-174006-t1.log` result "OK"，同组 group/auto-glm-5-3，3 秒——探针照常探不出实跑的死法（与 #326/#327 同形） |
| 17:40:07–17:41:10 | preflight（main） | passed：manifest 3s / compile 6s / test 36s / json-facade 3s（`preflight-attempt-0-verify-try-1.log` 尾部 VERIFY_EXIT 0）——**基线干净，无仓内缺陷** |
| 17:41:13 | StageAgent write-tests attempt 1 起跑（`00209-StageAgent-write-tests-try-1.json`） | clone 9s 后 agent 会话开始 |
| 17:41:24–17:45:20 | agent **正常推进 24 个模型调用、25 个 turn**：读 handbook 路由表、读 CLAUDE.md、定位 FarmInfoPlus/WindowBg/Style.getShadowFilter 等关键类、列 test/ 目录查注册先例 | 全部工具结果正常返回，零仓库阻碍（`write-tests-attempt-1-try-1.log` 行 145-196：turn 时间链完整、tools 往返健康，p50 单调用 2.4s） |
| 17:45:20→17:46:57 | 第 25 个模型调用（~97 秒） | **400**：synthetic assistant 消息「API Error: 400 Devin: There is an issue with this request, please try a different model.」，api_error_status 400（同 log 行 197-198：is_error=true，num_turns=25，duration_ms=333142） |
| 17:47:24 | StageAgent 收口 | noChanges: true，commitSha 空，costUsd $0.82，turns 25，limitResetHint 零值（**编排器不认为这是限流**——`00209` output 节逐字段） |
| 17:47:24–30 | CreateDiagnosisIssue → 本单 #367；SetStatus needs-human；Notify | 400 被判确定性：「重试多少次、换多强的模型都只会撞同一面墙，所以任务不烧任何尝试，直接转人工」（`00215` input.comment） |

分支状态本轮实查：`git ls-remote origin refs/heads/task/issue-329` → 空（本诊断容器内执行，17:51 UTC）；StageAgent 收口 commitSha 空、noChanges: true 两点互证——**task/issue-329 从未存在过**，agent 25 个 turn 全是只读探索（log 中 24 次工具调用全部是 Read/Bash 只读命令），一行测试都还没开始写就死了。

任务本体在当前 main（484575a2）仍未动工，issue 所述缺陷俱在（本轮抽核）：`src/WindowBg.hx` 仍是 13 行的 SymbolClass 薄壳（`write-tests-attempt-1-try-1.log` 行 192 工具结果逐字），`src/com/qzone/qui/styles/Style.hx` 的 `getShadowFilter()`/`getTextGlowFilter()`/`popUpModalAlpha` 都在位（同 log 行 196）——任务有完整、未受污染的工作可做。

## 二、根因

### 第一层（真正的事故）：服务商间歇性 400，与凌晨窗同家族的第二次独立事故

「API Error: 400 Devin: There is an issue with this request, please try a different model.」这个文案已经在本仓出现三次：#326 的 write-tests（03:29 UTC，docs/diagnosis/issue-326.md §二）、#327 的 write-tests（03:36 UTC，docs/diagnosis/issue-327.md §二）、本次 #329 的 write-tests（17:47 UTC）。凌晨窗 owner 已在 #338 关闭评论宣告模型侧修复并恢复 #324–#327（issue-327.md §一表格首行引述）；**17:47 这次是时隔 14 小时后的第二次独立事故窗**，不是凌晨窗的延续。

三起事故同构：probe 探针（小请求）全活、实跑大上下文请求被拒、limitResetHint 零值（非限流）、同组模型在事故点前后正常工作。本轮新增的量化证据把「间歇性」钉死：

- 24 个调用成功→第 25 个死掉，死掉的调用上下文约 136k chars（`write-tests-attempt-1-try-1.perf.json` contextChars）——**不是尺寸门槛**：17:42:12 的第 22 个调用后上下文已在同量级，照样成功；
- 事故点 9 分钟前（17:38:17），同组一次完整大上下文会话（#325 诊断，PR #366）正常合流；
- 事故点 4 分钟后（17:51 起），本诊断会话自身在同一模型组上连续正常调用（本会话 system-reminder 的模型组标识 group/auto-glm-5-3，且你正在读的这份报告就是证据）。

### 第二层（为什么直接 needs-human 而不是重试）：编排器把间歇性拒绝误判为确定性拒绝

收尾词（`00215` input.comment 逐字）：「这不是限流，也不是 agent 的工作失败：接口对这个请求的回答是确定的，重试多少次、换多强的模型都只会撞同一面墙」。这个判断对**本次**是错的——墙不是确定性的，第一节的量化证据证明同组同尺寸请求在事故点前后几分钟连续成功。「接口拒绝即确定性、不烧重试」的策略对真确定性错误（如请求体格式非法）是对的，但 400+「try a different model」这个文案在本仓三次实证全是供应商侧间歇事故。这是 orchestrator 侧的策略薄弱项——但编排器本体在 `.orchestrator/` 的 AlwaysProtected 内（任何流水线写面开不到，issue-324 诊断已成文），且「是否给 400 加重试/退避」是行为设计裁决，不是机械修复，见第四节的 FOLLOW-UP 而非本判定的机器动作。

### 为什么没有 -from 续接陷阱（与 #326/#327 的差别）

#326/#327 的诊断各有一层「恢复撞 BranchHead 前置」的第二层死因，本单没有——#329 尚未被任何恢复动作碰过，标签面无 from:*（本轮 API 核实：agent:ready / priority:0 / pipeline:diagnose 体系外，#329 本体挂 status:needs-human / source:owner / agent:ready）。但同一个陷阱在等着：write-tests 是默认流水线首阶段、分支从未创建，任何带 from 语义的恢复都会逐字重演 #326/#327 的 BranchHead ConfigError。**重跑必须不带 from**——裸 agent:ready 重跑即走 BranchAhead(allowMissingBranch) 的 fresh 路径，run 1 已实证放行缺失分支。

## 三、为什么 RERUN（不带 from），其余三者为什么不适用

- **零损失**：没有分支、没有 commit、write-tests 就是首阶段——从头重跑没有任何需要恢复的东西，与 issue-326/327 同款判定形态。
- **瞬态性已实证**：事故是 17:47 UTC 的孤立一击，事故点前后同组模型连续正常工作（17:38 #325 合流、17:51 起本诊断会话自身），没有任何「仍在事故窗内」的迹象。limitResetHint 零值 → 无等待依据，不写 in（默认 10 分钟足够覆盖残余抖动）。
- **失败有下限保护**：write-tests attempts 预算只烧 1 次（`00209`），budget maxRuns 30 / maxTime 12h 几乎无损。若重跑再撞同形 400，说明事故窗比本诊断观测到的更长——届时按规则走第二次诊断，恒转 NEEDS-OWNER 归模型路由/凭证侧，那是重跑才暴露的分叉，不是现在预猜的理由。
- **不是 FILE-FIX**：main 基线 preflight 绿（17:41 实证）；事故点在模型网关（仓外），误诊策略在编排器（`.orchestrator/` AlwaysProtected，仓内无可修文件——判 FILE-FIX 点名它们只会自动落 needs-owner 绕一圈，issue-324/326/327 三份诊断均已成文）。
- **不是 FILE-OPT**：本单唯一的机器动作必须是重跑本身；系统性薄弱项（400 误诊策略 + 同文案三次事故的家族性）登记在文末 FOLLOW-UP，不占判定。
- **不是 NEEDS-OWNER**：本单正文无「第二次诊断」标记（#367 正文本轮核实）；对 #329 机器从未执行过任何判定驱动的自动动作（这是第一次诊断）；解锁路径完全机械——无分支任务免用 from 标签、裸 agent:ready 重跑，与 owner 已在 #326/#327 上执行过的恢复动作同款。

## 四、报告范围与核实手段声明

本轮核实：/task-logs 全量（write-tests-attempt-1-try-1.log 全部 204 行逐条解析——24 次成功调用的时间链、第 25 次死亡调用的 97 秒时长与 synthetic 文案；perf.json 的 contextChars=136238/calls=24/p50=2.4s；活动 JSON 关键事件 BranchAhead/ProbeModel/PauseUntil/StageAgent/CreateDiagnosisIssue/SetStatus/Notify 逐字段）、preflight 日志尾部 VERIFY_EXIT 0、克隆 git ls-remote（origin 无 task/issue-329）、GitHub API（#367 正文无「第二次诊断」、标签面 pipeline:diagnose/diagnoses:329；#329 标签面无 from:*）、既往三份同族诊断报告（issue-324/326/327.md）的判定先例、当前 main git log（484575a2 于 17:38:17 +0800 合流的时间锚点）、WindowBg.hx/Style.hx 现状抽核（经死亡会话自身的工具结果，与 main 一致）。未动任何产品代码，仅新增本文件；未提交、未推送，由编排器收口。

UNVERIFIED: 服务商 400 的供给侧成因（Devin 网关后的路由/凭证/容量哪一层）不可从本容器直读——无网关日志访问权，deploy/dev.sh 与本仓 agent 容器无关（编排器收尾词建议的排障路径在 owner 主机侧）。「间歇性已过去」基于同组模型在事故点后 4 分钟起连续正常工作的实证，而非供应商状态页。
UNVERIFIED: 17:38→17:47 之间是否有其他兄弟任务同撞此窗（凌晨窗曾连杀三个）不可从本容器核实——只看到 #329 一单；不影响判定：单点事故的恢复动作与批量事故相同。
UNVERIFIED: 机器执行 rerun 判定的确切机制（fresh 路径 BranchAhead allowMissingBranch）不可直读编排器源码；fresh 路径放行缺失分支已由 run 1 的 BranchAhead 活动实证，且 #326/#327 诊断同款判定已合流在案并被执行过。

FOLLOW-UP: **编排器对 400「Devin … try a different model」的确定性误判已成家族性**——本仓三起（#326 03:29 / #327 03:36 / #329 17:47）同文案事故全部被「接口拒绝即确定性、不烧重试」策略直接转人工，每次至少烧一轮诊断循环（本单是第三次）。三份诊断已实证该文案全是供应商间歇事故而非请求本身违法：同组探针活、同尺寸请求前后几分钟连续成功、limitResetHint 恒零。可裁决方向：对 api_error_status=400 且文案匹配该家族的收口，给一次短退避（分钟级）后原位重试，或至少把「同组其他会话同期是否健康」纳入确定性判定；引擎侧（`.orchestrator/`，本仓写面外），供所有者参酌，不阻塞本单。
FOLLOW-UP: probe 探针对此类事故无预警能力（小请求活、实跑死，三起事故全部如此）——probe OK 后 2-7 分钟内实跑即死，探针通过不等于通道健康。若 FOLLOW-UP 一的退避重试落地，本项自然消解；否则「probe 通过后短时间内实跑 400」仍是无解盲区。同属编排器行为裁决，一并供所有者参酌。

```json
{"verdict":"rerun"}
```
