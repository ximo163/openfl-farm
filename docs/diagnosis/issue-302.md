# issue #302 诊断：实现成品完好、CI 已绿、review 驳回意见可执行，任务死于限流续接后的卷基线过期——push guard 把编排器自己在上一轮推送的分支头误判为「外部并发推送」，agent 未运行即败，从 implement 重跑

- 诊断对象：#302「[飞机功能未入库] plane_v_0.swf 整链接入——LandCropEffect/PlaneAnimation/PlaneWindow 三符号 shim + 清单/libraries.xml + 覆盖门白名单摘行 + T2 影响核对」（默认流水线，issue 正文本轮经 API 读取；/task-logs 未挂载，正文证据索引 + 克隆核实）。
- 结束方式：2026-12-22 22:53:16 needs-human——review-impl round 1 驳回后 implement 重入，`StageAgent` 报 push-phase 错误：「branch task/issue-302 was pushed to while the agent ran (it is at 1b669213 now, the agent started from 2a759c27)」。**该「外部推送」不存在**：分支全程只有编排器自己的两笔提交，`1b669213` 正是编排器上一轮 implement 的推送。agent 一行未跑即死于 phaseFailure（retryable），重试同形态复现（错误文本自我嵌套重复两次），workflow 放弃升级人工。
- 结论先行：**任务自身的工作没有错——round-1 交付物（1b669213）经 review 核实事实/翻译/卫测/T2 基线全部属实，verify 与 CI 全绿；review 驳回只要求「登记崩溃链为已知遗留 + 立项 follow-up + 修 handbook 条目」，实现 agent 范围内可执行。死因是基础设施层的卷状态事故：429 限流中断时保留的工作卷带着 round-1 入卷时的基线（2a759c27），驳回重入复用该卷后 push guard 拿旧基线对照编排器自己推上去的分支头，自伤误报。机器重跑从分支现状（1b669213）重新入 implement，不再继承中毒状态，直接 RERUN。**

## 一、任务被要什么、走到了哪

#302 正文要求四件事：plane_v_0.swf 入库（清单 + libraries.xml 同 commit）、三符号 shim + dceAnchor、覆盖门白名单摘三行、T2 影响核对。流水线轨迹（#302 收尾评论 History/Timeline 节）：

| 时刻 (UTC) | 事件 | 结果 |
|---|---|---|
| 15:06–15:09 | probe / preflight | 全绿（compile 21s/test 1m57s/json-facade） |
| 15:09–15:42 | write-tests attempt 1 | passed，commit 2a759c27，verify 四闸绿 |
| 15:42–15:51 | review-tests round 1 | approved |
| ~17:22:18 | implement round 1 push 阶段落 commit 1b669213 | 提交时间戳经克隆核实 |
| 17:22:24 | implement 会话被 429 限流中断 | 探测循环 17:23 起，1h38m 后恢复 |
| 19:00–19:10 | 续接会话 16c31344（保留卷 orch-work-…-implement） | agent 报 no changes；workflow 按既有 commit 1b669213 核销 |
| 19:10–19:16 | verify + CI | 四闸绿；PR #312 开出；web-build/web-smoke 绿 |
| 19:16–19:57 | review-impl round 1（retry 后） | **rejected**：首用崩溃链零交代（详见 §三） |
| 19:57–22:53 | implement round 2 重入 | push guard 自伤误报，agent 未运行，needs-human |

## 二、根因：push guard 的「外部推送」是编排器自己——基线来自限流保留卷，且无任何第三方触碰过分支

决定性证据三条，全部本轮核实：

1. **分支只有两笔提交、全是编排器所推**（克隆 `git log origin/main..origin/task/issue-302`）：`2a759c27`（write-tests，15:39:44）与 `1b669213`（implement attempt 1，**17:22:18**）。没有任何第三笔、没有人手推送——PR #312 正文自带「Do not push to this branch by hand while the task is running」，GitHub API 本轮实查 PR head 即 1b669213、无任何后续更新。
2. **1b669213 的提交时刻（17:22:18）在 429 中断（17:22:24）前 6 秒**：implement round 1 的工作在限流打断会话**之前**已经提交并推送；429 打断的是 verify/CI/审核段。1h38m 后续接同一会话（History 原文「续接被中断的 Claude Code 会话 16c31344…（保留的工作卷 orch-work-ximo163-openfl-farm-issue-302-implement）」），agent 自然报告「changed nothing」——活早在中断前做完了；workflow 正确地按既有 commit 核销（19:10:27「checking commit 1b669213 again」）。**到这一步为止编排器行为全部正确**，限流恢复链完好无损。
3. **round-2 的基线是 round-1 入卷时刻的分支头**：错误文本自述「the agent started from **2a759c27**」——可 round-2 重入时分支头已是 1b669213。正常重入（克隆或快进）基线必是 1b669213；唯一能让 round-2 「从 2a759c27 出发」的解释是**复用了 429 保留卷**——该卷在 round-1 起跑、分支尚在 2a759c27 时克隆，此后编排器自己把分支推到了 1b669213，卷内基线从未跟进。push guard 拿旧基线对照新分支头，把**编排器自己的 round-1 推送**判成「agent 运行期间的外部并发推送」。既无外部推送、也非瞬态竞态——对这份卷状态是**确定性误报**：retryable 重试复用同一卷、同一旧基线，逐次同形失败（错误文本自我嵌套重复 = ActivityError 包裹重试后的同一 cause），workflow 放弃升级人工。3 小时间隙（19:57→22:53）与免费档小时级限流窗吻合，重试大概率还穿插了限流等待。

对照实验（旁证，非孤证）：**#292 在同一天（00:42 驳回 → 01:34 visit 2 pass → 02:11 visit 3 pass）两度完好走过同一个 review-impl 驳回 → implement 重入路径**（#292 评论 History 本轮经 API 读取）；#300/#301/#291 同日同流水线各阶段全绿。**全仓 GitHub 检索「was pushed to while the agent ran」仅命中 #302 与 #313 两单**——此失败形态不是普遍回归，独属「429 保留卷 × 驳回重入」的叠加态：#292 没有限流中断、没有保留卷，重入克隆/快进基线正确；#302 有保留卷，重入继承旧基线。

## 三、review 驳回本身：合法、实质、可执行——不是驳回质量把任务逼死的

驳回意见（#302 收尾评论全文）本轮对照分支代码逐条核过，成立且可执行：

- **崩溃链结构属实**：`FarmLandController.hx:307` `onPlaneLoaded`（分支版本本轮读取）在 `_loc2_.addChild(_loc1_)` 之后同步直读 `tfHrs/tfQD/tf1` 并写 `.text`（:325 起，`cast(Reflect.field(_loc1_, "tfHrs"), TextField)` 后 `.text` 直写——首用库未装载时时间轴子件未挂，cast 得 null，html5/js 上 `null.text` 即 TypeError）；崩溃点在 `addEventListener(CLICK, …)` 挂上之前，模态遮罩 `_loc3_` 已铺满 stage——锁屏形态成立。
- **时序冲突的机理属实且仓内已有成文机制**：`src/shim/SymbolClass.hx` 头注（分支版本本轮读取）自述「构造器只把实例入队，构造器返回后的写落在空剪辑上丢失……afterAttach 把这类写登记进待绑窗口」——review 援引的 #274 修法在仓内确实存在；本单消费点被 #295 判语冻结、范围明示「调用点照译不动」，故 review 不要求修崩溃本体，只要求**登记**（PR 说明 + 测试头注 + handbook 条目写明首用崩溃链为已知遗留）+ 立项 follow-up，并修正 handbook/lessons 新条目把镜像机制写成闭环的误导句。这是纯文书量级的 actionable feedback，round-2 agent 完全做得动。
- **review 同时核实的通过面免除了重审全盘的必要**：事实对账（四符号导出表/secondList 条目/swf 字节数/75 帧）、shim 三类逐字对照、卫测实验红绿对偶、T2 基线纯新增，全部「属实」——round-2 的增量极小。

**即：驳回是流水线质控在正常工作，杀死任务的是驳回之后的基础设施事故，两者不可混为一谈。**

## 四、为什么 RERUN from implement 是正解，其余三者为什么不适用

- **工作产品完好且在分支头**：1b669213（11 文件 +183/−2：三符号 shim、清单/libraries.xml 同 commit、FrameScriptCompensation/SymbolClass/dceAnchor、handbook、T2 基线）经 verify 四闸 + CI 双检 + review 事实核查三重验证。write-tests/review-tests 已绿无争议，重跑**从 implement** 而不是从头——分支头就是 round-2 的正确起点，review 反馈原文在案，agent 续作不重写。
- **重跑不继承中毒状态**：诊断流水线的 rerun 语义（#249 先例，`docs/diagnosis/issue-249.md` 末行同款判定）是为同一 issue 起新一轮运行——新运行不再携带旧运行 429 中断时保留的卷；implement 重入从分支现状（1b669213）克隆，基线与分支头一致，push guard 的对照前提恢复成立，自伤误报不发生。限流事件早已过去（magpie 窗口 19:01 重置，此后 #300/#301 等单正常跑完），无等待依据，`in` 走默认。
- **失败成本有下限保护**：push guard 在 agent 起跑前/推送前执行，若重跑仍撞同形错误（说明卷状态按某种未知键复用），agent 轮次零燃烧即快速失败，按规则第二次诊断恒转 NEEDS-OWNER——重跑是通向升级路径的低成本一步，不是赌局。
- **不是 FILE-FIX**：main 的 preflight 在本单起跑前绿、此后 #300/#301 正常合入，仓内无先坏的面；事故点在编排器引擎的卷生命周期/push guard 基线管理——仓外（本仓任何流水线写面都开不到它），无可修文件。
- **不是 FILE-OPT**：file-opt 是不阻塞本任务的优化项；卷基线自伤是本次阻塞本体，且修复落点在仓外引擎侧，开到本仓的优化单无落点。引擎侧薄弱项按先例记入下方 FOLLOW-UP 呈所有者参酌。
- **不是 NEEDS-OWNER**：无需所有者裁决——没有凭证/外部系统/价值选择问题；工作物在、反馈可执行、重跑路径全在机器自治范围内。rerun 是诊断任务书对「a kill by infrastructure」的明文归宿。

## 五、报告范围与核实手段声明

本轮核实：#302/#312/#313 正文与评论（GitHub API 未认证读取）、克隆 `git log/diff`（分支父子链、两笔提交的作者与时间戳、1b669213 的 11 文件清单）、分支版 `FarmLandController.hx:300-340` 与 `src/shim/SymbolClass.hx` 头注逐行、`docs/diagnosis/` 八份既往报告（rerun/needs-owner 判定先例与格式）、`.orchestrator/pipeline.yaml`+`pipelines/diagnose.yaml`（重入路径 `on_reject: implement`、rerun 执行语义）、#292/#300/#301/#291 评论 History 的对照核实、全仓「was pushed to while the agent ran」检索。未动任何产品代码，仅新增本文件；未提交、未推送，由编排器收口。

UNVERIFIED: implement round 2 的 StageAgent 全程日志与编排器卷管理 internals——/task-logs 未挂载（本容器无此目录），「round-2 复用 429 保留卷」是从错误文本基线自述（started from 2a759c27）+ 无第三笔推送 + #292 对照反推的最自洽解释；卷复用的确切键（issue/stage 还是 run）与 clone-ffwd 行为不可直读
UNVERIFIED: review 崩溃链的真机复现——诊断容器无浏览器/html5 运行时；但链上每一环（编译期类注册短路、pending 异步绑定、cast null 后 .text 直写、遮罩先于监听上树）都有分支代码与 SymbolClass 头注的成文佐证，且 review 本身只要求登记不要求修复，不影响判定
UNVERIFIED: 19:57→22:53 的 3 小时间隙构成——限流窗反推（免费档小时级重置），probe 日志未挂载不可逐条核对

FOLLOW-UP: 编排器 push guard 在「429/中断保留卷 × review 驳回重入」叠加态下拿卷的入卷基线对照编排器自己推送的分支头，确定性自伤误报且 retryable 重试逐次同形复现——引擎侧（本仓写面外）。候选方向：重入时卷内 clone 快进/重克到分支头后再开 agent，或 push guard 基线改取本轮起跑时刻的分支头而非卷入卷时刻。本轮 #302 是唯一实证，供所有者参酌
FOLLOW-UP: `suite "test" is used by an expect: fail check but has no junit baseline`（History 首行，15:06:15）——流水线启动即报的既有配置瑕疵，引擎建议给 test 配 junit 路径并加进 preflight；不阻塞本单（expect:fail 回落退出码判定在本单工作正常），按 `docs/pipeline/suites.md` 归编排器/所有者侧处置

```json
{"verdict":"rerun","from":"implement"}
```
