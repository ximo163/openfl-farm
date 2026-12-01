# issue #108 诊断：chore 流水线两处配置缺陷，把一个已绿的任务钉死在 review

- 诊断对象：#108「[引导空窗修复 2/2] 引导关闭链场景验收三件套」（标签 pipeline:chore，分支
  task/issue-108，头 8c57c5b4），诊断立案见 #148。
- 结束方式：review 阶段连续 5 次无判定（> max_rejects: 4）→ needs-human，每次失败原因
  均为 reviewer 30m 超时未出 VERDICT。
- 结论先行：**实现本身已交付且全绿，卡死任务的完全是任务脚下的流水线配置**，两处缺陷
  都在任务开始前（≤2026-11-21）就存在：
  1. `.orchestrator/pipelines/chore.yaml` 的 review 阶段没有显式 `timeout:`，吃默认
     30m。这类场景验收审核的实际负载（模型 ~4-7.7 tok/s + 场景单跑 2-3 分钟）结构性
     超出预算，5/5 全部超时。同款失败在默认流水线 review-tests 上 2026-11-27 已发生
     过（#88 五连 no-verdict、其中 2 次撞默认 30m），修复（60m/250 turns，commit
     190d220f）从未传播到 chore.yaml（它最后一次改动是 2026-11-21 的 9d123a5a）。
  2. chore.yaml `protected: ["*.md"]`（:15）是全树匹配，把 issue 完成标准明文要求的
     handbook 同 commit 更新拦成不可能：implement attempt 1 带着三个 handbook 改动
     被预检直接拒绝，attempt 2 砍掉后过检，reviewer 又因缺它准备驳回——REJECT 打回
     implement 也补不上，纯死锁。
  两处都只能由所有者改：`.orchestrator/` 在编排器阶段合同里硬编码保护、agent 不可写
  （.orchestrator/pipeline.yaml:68-69 原话）。

## 一、任务要什么、实际交付了什么

issue 三件套（fixture / clickGuide+close 执行器原语 / guide 视觉基线）。8c57c5b4 共
9 文件 +851/−30：

| 交付物 | 状态 | 证据 |
|---|---|---|
| fixture×4（user&act=welcome、task_accept、task_update、Feast getPackageList 备） | ✅ | tools/nodeboot/fixtures/；welcome 是 0 字节，与 legacy `user_welcome.php:4` 的 `echo '';` 逐字一致 |
| `clickGuide(kind=next\|close)` + `clickSymbol` 原语 | ✅ | tools/scenario.mjs:712 起，词表校验与 legacy 出处注释齐全 |
| guide 场景 7 步 + 基线 guide.record.json | ✅ | tools/scenarios/guide.json：enter→flip1-4→close→accept（WelcomeTaskWindow._confirmButton），desc 逐步标注 legacy 出处 |
| ScenarioRunnerContractTest 扩到 guide 契约 | ✅ | test/ScenarioRunnerContractTest.hx +239，`haxe test.hxml` 绿 |
| handbook 同 commit 更新（完成标准第 4 条） | ❌ 被 protected 拦 | attempt 1（289790c4）本来有：scenario-runner.md 14 行、scenario-visual-gate.md 11 行、lessons/index.md 11 行——预检拒绝后 attempt 2 全砍 |

机器门全绿：verify（compile 12s / test 27s / json-facade 3s）与 CI（web-build +
web-smoke）都过。DEPENDS 也满足：#107 的渲染修复 c6ddc54e 是 task/issue-108 的祖先，
基线是修复之后烤的。attempt 2 的 agent 会话虽在 2h（chore implement 的 120m×
escalate 时钟）上超时，但提交已先推出、verify 按推送物判定通过——实现环节无恙。

## 二、停在哪：5 连 30m 超时，每一秒都在干活

reviewer 模型 group/auto-glm-5-3（judge/judge2 升级后仍路由到同一 group，升级对吞吐
无效），p50 5.5-9.5s/call、~4-7.7 tok/s。perf 文件（/task-logs/*.perf.json）逐轮：

| 无判定 | 日志 | calls | 模型时间 | 工具时间 | 最后事件距墙 | 结果 |
|---|---|---|---|---|---|---|
| 1 | review-round-1-try-1 | 114 | 15.4m | 10.8m | 0.7s | timedOut |
| 2 | review-visit-3…retry-1 | 86 | 22.4m | 7.2m | 16.5s | timedOut |
| 3 | review-visit-4…retry-2（try-1+2） | 50+78 | 10.4m / 13.9m | 6s / 14.8m | 0.7s / 14.3s | try-1 11 分钟即终（期间发现容器 assets/legacy/ 未同步致场景挂起，自行跑 sync 脚本救回）；try-2 timedOut |
| 4 | review-visit-5…retry-3 | 88 | 16.0m | 13.1m | 25.2s | timedOut |
| 5 | review-visit-6…retry-4 | 100 | 19.4m | 9.1m | 27.0s | timedOut |

五轮各自跑了 9-20 次 `node tools/scenario.mjs`（guide 单跑 2-3 分钟，close 步实测
89.7-92s；self-check ~3 分钟），外加大量 `sleep 100-180` 的等待循环——30m 里
15-22m 是模型延迟、最高 14.8m 是工具等待，没有一轮是躺平超时。issue 的验收项
（连跑 3 次字节级稳定、--self-check 注入判红）本身就邀请这套实证，reviewer 照做
并不算跑偏；#88 的既有裁决也是「按实测负载给预算」（250 turns/60m，190d220f），
而不是要求 reviewer 少验证。最后一轮 12:18:08 已在 thinking 里定稿驳回理由，只差
最后的稳定性复验（sleep 110）没跑完——离出口约差 2-5 分钟，而前四轮差得更远。

## 三、更深一层：就算审出判定，任务也过不去——handbook 死锁

issue 完成标准原文（review prompt 内嵌的 issue 正文，
/task-logs/review-round-1-try-1.log:27）：

> handbook/architecture/scenario-visual-gate.md 的「场景扩容排队方向」节在同
> commit 更新（引导 #52 已落地划掉）；若新增执行器原语，scenario-runner.md 或
> scenario-visual-gate.md 的词表说明同 commit 补齐。

这与 CLAUDE.md「边实现边补」同向，与默认流水线的既有决定也同向
（.orchestrator/pipeline.yaml:30-31：`/*.md` 只保根目录，注释明写 handbook 自
2026-11-19 所有者决定起放开「边实现边补」，merge 的 allowed_paths 也含 handbook/）。
但 chore.yaml:15 是 `"*.md"` 全树，且它 merge 的 allowed_paths（:70-75）不含
handbook/。第一轮 reviewer 在 09:42:50 就点破了这个矛盾
（/task-logs/review-round-1-try-1.log:228）：

> the review criteria say "改动了受保护的内容（…*.md…）" is a reject reason, but
> CLAUDE.md says handbook/ is agent-writable, and this issue explicitly REQUIRES
> handbook updates in the same commit.

死锁的闭环：

- attempt 1 按要求写了三个 handbook 文件 → 「rejected before any check ran:
  touch files you may not change: handbook/architecture/scenario-runner.md」；
- attempt 2 砍掉 handbook 过检 → 至少三轮 reviewer 独立点名缺失（visit-1 记录
  「第二次尝试把手册更新砍了而第一次有」；visit-4-try-2「missing handbook updates
  is clear」；visit-6 12:18:08 定稿「rejecting … handbook update was explicitly
  required but is missing」）；
- 而 `on_reject: implement` 打回去也补不上：implement 一碰 .md 就被同一个预检拦。
  现行配置下这个任务**不存在任何可通过审核的 diff**——重跑只会把 max_rejects
  再烧一遍。

## 四、为什么不是 RERUN、为什么没有路由标签

- RERUN 不解决问题：墙 1（30m）5/5 撞、结构性；墙 2（handbook 死锁）即使审核出
  判定也只会进 REJECT→implement→再被拦的循环。重跑的期望结果是再烧 ~2.5h/$3 后
  回到 needs-human。
- 修复全部落在 `.orchestrator/`（合同层硬编码保护），本仓库没有任何 pipeline 标签
  能承载它——给 pipeline:chore 立修复 issue 只会在第一步就被同一个 protected 预检
  拒掉。历史同款修改（190d220f、7cd67396、9d123a5a）都是所有者直连 main 的提交。
  故本判定不带 `[pipeline:*]`，修复 issue 由所有者动手实现，合并后 #108 自动重跑。

## 五、修复清单（本报告即修复 issue 的 spec；均为所有者直改 .orchestrator/）

1. `.orchestrator/pipelines/chore.yaml` protected：`"*.md"` → `"/*.md"`（只保根
   目录），对齐默认流水线 2026-11-19 决定与 CLAUDE.md；同文件 merge.allowed_paths
   增加 `handbook/`；`.orchestrator/prompts/review-chore.md` 的受保护清单同步改
   口径（现在也写着全树 `*.md`）。
2. 同文件 review 阶段加显式 `timeout: 60m`（#88 口径；max_turns 100→200 可选——
   最后一轮 100 calls 刚好打满，对齐 review-impl 的 200）。
3. 顺带（不阻塞本任务）：默认流水线 review-impl 同样没有显式 timeout、也吃默认
   30m（.orchestrator/pipeline.yaml:136-152）——#3 审 6.8k 行 diff 已用到
   105/120 水位，大 diff 迟早撞同款墙。
4. 修复合并后从 review 重跑 #108。预期路径：reviewer 按缺失 handbook 驳回 →
   implement attempt 3 把 289790c4 里现成的三个 handbook 文件恢复进 commit →
   过审合并。若所有者反向裁定「chore 类任务不碰 handbook」，需在 issue 正文明示
   豁免该条再重跑——但这与 CLAUDE.md「边实现边补」相抵，不推荐。

## 附注：给重跑的 reviewer/实现（本报告会附到 issue 正文，重跑时可见）

- verify/CI 已绿；本报告已核实三件套齐、fixture 忠实、DEPENDS 满足。重跑审核不
  需要重放 9-20 次场景：抽查一次 `run` + 一次 `--self-check` 足够，预算留给判定
  本身——30m（或修复后的 60m）是硬墙，先写 VERDICT 再继续查。
- 最后一轮 reviewer 在 self-check 语义上烧了考古时间：issue 的「--self-check 必须
  红」指注入改动被判红（此时退出码 0），不是退出码非零——plant.json 既有语义
  （tools/scenario.mjs:1104-1115，task/issue-108 版）。措辞建议改为「注入必须被
  判红」，免得下一轮再烧一遍。
- 结束信息里「raise timeout on stage review in .orchestrator/pipeline.yaml」的路径
  不对：本任务跑的是 pipeline:chore，配置在 `.orchestrator/pipelines/chore.yaml`
  （编排器的失败话术指了默认文件）。

（本次诊断仅新增本文件，未改任何其他文件。证据来源：/task-logs 全量日志与
*.perf.json、origin/task/issue-108 的 git diff（8c57c5b4/289790c4）、两份流水线
配置及其提交历史、legacy `user_welcome.php`。）

VERDICT: FILE-FIX
