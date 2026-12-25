# 诊断 issue-325（第三次）：交付已随 PR #349 落 main——终局 needs-human 是重复执行拿陈旧入口基线误判

> 本文件覆盖第二次诊断（其全文存于 main `484575a2`；第一次诊断全文存于 `96b50ed5`）。

## 结论先行

**任务本体在终局失败前 3 小时 21 分就已完工并合并进 main。** 第三次重跑里有一个执行把它做完了：`runId 01a2ab39`（`/task-logs/activities/00019-LoadProject-try-1.json`，2026-12-25T03:23:17Z 起）完整走完 implement→review→CI→sync→merge——

- implement attempt 1 真实做工（`00221-StageAgent`：03:24:45–04:11:04Z，66 turns，$1.98，`noChanges:false`，提交 `e5c18f77`：CropItem.hx +2 行注释、lessons +7）；写面检查零违例（`00227-DiffViolations`：判 `5fa71eed→e5c18f77`，`output: []`）；
- review-impl round 1 批准（`00247-Review`：`approved:true`，04:17:52Z；逐句对照 + 守卫红实验 + 全部机械自检过）；
- 复用第二轮开出的 PR #349（`00259-EnsurePR`：`created:false, number:349`）→ CI 过 → SyncBase 干净合入 main@`26ff4f7a`（`00281`：commit `895ee087`，`status:"merged"`，无冲突）→ 合并后树上全量 verify 再绿（`/task-logs/implement-visit-2-attempt-1-verify-try-1.log`：各 suite `VERIFY_EXIT 0`）；
- **MergePR `merged:true`，squash sha `6a9c5d45`（`00319`，05:42:35Z）**——即 main 上 12-25 13:42:34 +0800 的 `task issue-325 … (#349)`；`git show 6a9c5d45:src/module/shop/widgets/CropItem.hx` 含全部修复（`_markIcon` 追踪、重入清标段）。PR 终态 7 文件全增量（`00313-PRFileStats`，含 test/TestMain.hx +14/-0 纯插入），SetStatus 置 `merge`（`00307`，05:42:31Z）。其后 main 继续前进（#387 `2761eaf9`，07:58:17Z 合并）。

**终局的 needs-human 是同任务另一次并发执行的陈旧账本误判，不是任何真实缺陷。** issue 正文 History（UTC）记录的那次执行 01:37:33Z 以入口基线 `5fa71eed` 进 implement——比完工执行早 1 小时 46 分，两者读同一个 stop mark（`00137-ReadStopMark`：commit `7bf19c78`、stage `review-impl`）。它的 agent 直到 09:01:05Z 才碰到模型端点（429「free model rate limit」，与完工执行当晨的模型消耗相容），09:02:09Z 续接被中断会话 09be9a18，09:03:41Z「attempt 1 changed nothing」。它压栈的提交 `dfb52f1b`（09:01:01Z，相对 `895ee087` 仅多 2 行 CropItem.hx 头注释）被编排器按**陈旧入口基线**判全区间 `5fa71eed..dfb52f1b`：区间内含编排器自己 SyncBase 合并的 `895ee087`（main@`26ff4f7a`，带 #373 `ed129c8f` 对 test/TestMain.hx 的**非纯插入**改动——junit 报告器 4 行注释改写 +1 行删除），于是「test/TestMain.hx (modified; existing files are append-only)」驳回。同一区间在完工执行自己的 DiffViolations 面前是零违例——**被驳回的从来不是任务的工作，是编排器自己的同步**；驳回给出的「修复建议」`git checkout 5fa71eed -- test/TestMain.hx` 更等于要求回撤 #373 已合进 main 的工作。

## 任务被要求做什么

owner 直批（issue #325 正文）：商店瓦片 TileList 快速滚动重入（`data→null→同一 data`）时 `CropItem` 的「有机」绿标只加不删、向右排成一串；照译原版组装逻辑的前提下修掉重影，守卫测试先进。三轮里该本体工作只做过一次（12-24），此后全部停机都是簿记与同步冲突。

## 三轮全程（UTC；git 与活动记录核实）

| 轮 | 事件 | 证据 |
|---|---|---|
| 1（12-24）| write-tests `d3f35922`（03:24）→ implement `34636c70` → review-impl 批准（12:34 会话日志）→ PR #349 开出 → merge 前 sync 撞 TestMain.hx（main 侧 #328 注册块）停机 | 分支图；摘要索引里 12-24T12:34Z 的 review-impl 日志 |
| 诊断 1 | issue #352 判 RERUN（PR #364 → main `96b50ed5`，12-24 21:45 +0800） | 第二诊断「第一轮诊断判 RERUN」节 |
| 2（12-24）| owner 第一次 union 合并 `37e295e8` → 重跑：implement `7bf19c78`（16:38）→ verify 绿 → review 批 → CI 40m47s → sync 再撞（main 侧 #324 `385926af` 注册块）17:27:08 停机（runId `01a2a8de`） | `00287-CreateDiagnosisIssue` 内嵌第二轮 History（Asia/Shanghai）与 stop{`7bf19c78`,review-impl} |
| 诊断 2 | issue #365 判 NEEDS-OWNER（PR #366 → main `484575a2`，12-25 01:38 +0800）：请 owner union 合并 + `-from implement` 重跑，或裁决根修（已随 #324 诊断递达 24h+，orchestrator issue #795） | docs/diagnosis/issue-325.md 旧版（存于 484575a2） |
| 3（12-25）| owner 第三次 union 合并 `5fa71eed`（00:56:47Z，AsusQ「sync 冲突人工解（第三次同形）」）→ **两次执行并发**：01:37:33Z 入口的失败执行（本文「幽灵」）与 03:23:17Z 起的完工执行 `01a2ab39` | 下节 |

## 根因

### 第一层：两次并发执行是实锤，不是推断

两次执行不可能是同一个：(a) 完工执行的 implement 是 03:24:45–04:11:04Z、66 turns、真实改动、`noChanges:false`；issue 正文的 Timeline/Usage 只记一次 implement attempt（09:02:11Z、1m29s、2 turns、「no changes」、$1.05）。(b) 完工执行的 probe 是 `probe-cheap-20261225-032443-t1.log`（03:24:43Z，在挂载日志里）；正文日志索引点名的是 `probe-cheap-20261225-013733`（01:37:33Z）与 `probe-cheap-20261225-090209`（09:02:09Z）。(c) 正文收尾错误引用的 `dfb52f1b`（09:01:01Z）比完工执行的 MergePR（05:42:35Z）晚 3 小时 19 分。幽灵执行的一生（01:37:33Z 入口 → 09:03:46Z 失败）把完工执行（03:23:17Z → 05:42:35Z）完整包在里面——并发、且活得比它长。收尾错误自己写明了竞态：「branch task/issue-325 was pushed to while the agent ran (it is at dfb52f1b now, the agent started from 895ee087)」——推到分支上的正是完工执行的工作。

### 第二层：驳回的内容全部来自编排器自身的 SyncBase

幽灵执行的 agent 实际改动只有 2 行注释（`git diff 895ee087 dfb52f1b`：CropItem.hx 头部「兄弟瓦片核对结论…见 handbook/architecture/shop.md『已知偏差/待裁决』节」——该结论在 main 的 shop.md:101-116 与 TestMain 注释里已有，零信息量），不碰 test/。被判区间 `5fa71eed..dfb52f1b` 共 24 文件 2480+/618-，其中 test/TestMain.hx 的唯一改动来源是 `895ee087` 带进的 main@`26ff4f7a` 三提交（#380/#373/#379），即 `ed129c8f`（#373，12-25 01:42:26Z 合进 main）的 junit 接线：4 行注释改写 +1 行删除 + 23 行插入。`git diff 5fa71eed e5c18f77 -- test/TestMain.hx` 为空——任务自己的 implement 从没碰过它。也就是说：**append-only 违规的每一行都来自 main 已合并的别家工作，经编排器 SyncBase 进区间**；写面检查把「入口基线之后的一切」都记在 agent 头上，这是该判定的设计前提在并发场景下的失效。

### 第三层：为什么幽灵执行会存在、且拖到完工之后才跑

无法从幸存日志完全判定（幽灵执行自身的日志未挂载，UNVERIFIED 已登记），但可见机制相容：完工执行占着同一任务的 implement 泳道（03:24–05:42）并烧掉了当晨的免费模型额度，幽灵执行 01:37:33Z probe 时额度尚可（正文 History「probed model cheap before starting: ok」），09:01:05Z 真正起跑时已 429（「Reached free model rate limit」）。正文 Timeline 的「overlap or unrecorded -10h17m51s」正是这 7.4 小时无记录间隔的痕迹。无论触发者是 owner 双触发还是编排器重试双发，「同任务双执行无互斥」这一事实不依赖于答案。

### 第四层：为什么不能再判 RERUN

RERUN 的前提是有东西可重跑。本任务交付已在 main（`6a9c5d45`），且 main 已在其上继续前进（#387）。重跑第 4 轮：implement 在 `dfb52f1b` 上只会再次「changed nothing」（前两轮已两次实证这个形态），merge 阶段要面对「PR #349 已合并」的无先例边缘（编排器行为不可查证，UNVERIFIED 已登记），最好结局是烧 1–2 小时 + CI 换一个本就存在的「完结」状态，最坏结局是第 4 次同形停机再开一次诊断。三轮撞车税已累计：1h21m/$4.32 + 1h2m/$1.56 + 本轮完工执行 2h19m——前两次纯烧，第三次至少交付了。

## 怎么办

1. **确认完结（owner 一次动作）**：#325 按「已合并」收尾/关闭——交付物在 main `6a9c5d45`（PR #349），其内容被 #387 正常叠建。不要再 `-from implement` 重跑。
2. **分支残渣不用动**：task/issue-325 头 `dfb52f1b` 比 `895ee087` 多的 2 行注释，指向的结论已在 main（shop.md:101-116、TestMain 注释）；分支随任务关闭删掉即可，无信息损失。
3. **根修裁决（已递达 24h+，本报告追加同族新证据）**：在 #324/#325 前两诊 + orchestrator issue #795 已递达的「sync 冲突静态判死 → 委派 DiffViolations 实判」之外，本报告新增两条同落点（`.orchestrator/`，AlwaysProtected）证据：(a) 同任务双执行并发无互斥，后完成者覆盖前者状态（本例：`merge` 状态 05:42:31Z 置好后被 09:03:46Z 的 needs-human 覆盖）；(b) 写面判定按陈旧入口基线判全区间，会把编排器自身 SyncBase 带进的 main 侧改动计成 agent 违规，其「修复建议」字面上要求回撤已合并工作。

## 为什么不是其他三种判定

- **不是 RERUN**：见第四层。机器对本 issue 的那一次自动动作（诊断 1 的 RERUN）已经执行过且产生了合并结果；再重跑是负期望。
- **不是 FILE-FIX**：仓内无可修面——main 绿（preflight 本轮两次过）、任务树无未合并交付物、守卫测试已在 main；误判机理落点 `.orchestrator/`（AlwaysProtected，repair.yaml 头注写明此类 FILE-FIX 由编排器对照写面后自动落 needs-owner，第二诊断已论证过这条绕路）。
- **不是 FILE-OPT**：看到的系统性薄弱项（双执行互斥缺失、陈旧基线判定）与 #324/#325 已递达的根修同族同落点，另立案只增噪音（第二诊断以同样理由拒绝过）；证据已并入本报告的 NEEDS-OWNER 问题。
- **是 NEEDS-OWNER**：剩余动作全部 owner-only——完结确认/关闭（机器无通道）、`.orchestrator/` 根修裁决（无流水线可写）。本诊断已是同一停机 issue 的第三次立案，机器的自动动作早已花掉，与「第二次诊断只问」的规则精神一致。

## UNVERIFIED

- 幽灵执行（01:37:33Z 入口那条）自身的完整日志（agent 会话 09be9a18、01:37:33/09:02:09 两个 probe）不在挂载的 /task-logs 里（那里只保留完工执行 `01a2ab39` 的文件与 12-24 的四个收尾活动）：其 7.4 小时入口→agent 间隔的填充机制（泳道排队/额度/挂起）与双执行的触发者无法判定。双执行这一事实本身由 runId/时间戳/提交证据钉死，不受此影响。
- GitHub issue #325 当前的开合状态与 PR #349 页面侧记录：容器无网络/GH 访问；合并事实已由 git 本体证据固定（`6a9c5d45` 在 main、含全部修复内容）。
- 若重跑，编排器对「PR 已合并」边缘的行为：无编排器文档/源码可查（`.orchestrator/` 只读且不在本仓）——这是不判 RERUN 的风险考量之一，非结论依据。

## FOLLOW-UP（不阻塞）

- **编排器双执行并发 + 写面陈旧 entryBase 判全区间**：同上「怎么办」第 3 条，落点 `.orchestrator/`，已并入 NEEDS-OWNER 问题；数据点：本例完工执行置好的 `merge` 状态被幽灵执行的 needs-human 覆盖，任务在交付合并 3h21m 后仍以失败面目立案。
- **task/issue-325 分支头 `dfb52f1b` 的 2 行注释残渣**：未合并、零信息损失（指向的结论已在 main），仅存档；不值得任何动作。
- junit 基线警告（`suite "test" … has no junit baseline`）在本轮两次执行里都还响（01:33:39Z、03:24），佐证 `.orchestrator/pipeline.yaml` 的 owner 侧接线仍未落地（`ed129c8f` 注释自述该接线归所有者手工 PR）——归入同一条根修裁决面，不另立案。

```json
{"verdict":"needs-owner","question":"issue-325 的交付已随 PR #349 落 main（squash 6a9c5d45，12-25 13:42 +0800，完工执行置好的 merge 状态 3h21m 后被并发幽灵执行的陈旧入口基线误判覆盖成 needs-human）——是否确认本任务按已完结处理、不再重跑（第 4 轮只会对已合并工作空转），并把「同任务双执行并发无互斥＋写面按陈旧 entryBase 判全区间」并入 #324/#325 诊断已递达的 .orchestrator/（含 #795）根修裁决？"}
```
