# issue #150 诊断：FILE-FIX 把一份「所有者保留区」的修复清单排成了 agent 任务

- 诊断对象：#150「修复：…（自动诊断 #148）」——上一轮诊断（任务 issue-148，报告
  `docs/diagnosis/issue-108.md`）以 `VERDICT: FILE-FIX` 立出的修复 issue，正文即该
  报告 §五 的修复清单（尾注「来自自动诊断 #148 …全文见诊断 issue」）。无 pipeline
  标签，机器排程走默认流水线（activities/LoadProject：`labelSelected: false`，
  budget 30 runs/12h = `.orchestrator/pipeline.yaml:42-47` 默认流水线值），分支
  task/issue-150 从未在 origin 出现——run 无任何推送。诊断立案见 #151。
- 结束方式：write-tests attempt 1 主动 BLOCKED：5m38s / 23 turns / $0.86（12:48:53
  → 12:54:31），未烧 attempt、未升级模型、未打回。
- 结论先行：**任务没有卡在任何可修的环节——它从立案起就不可能由 agent 完成。**
  修复清单四项的文件落点全部在 `.orchestrator/`（编排器阶段合同硬编码 agent 只读，
  `.orchestrator/pipeline.yaml:68-69` 设计原话），本仓库没有任何流水线能承载该改动。
  上一轮诊断 §四（issue-108.md:97-100）已写明「本仓库没有任何 pipeline 标签能承载
  它……修复 issue 由所有者动手实现」并因此不带路由标签；但 FILE-FIX 的机器出口只有
  「开 issue → 排 agent 任务」，没有「所有者实现」这个出口。本轮 BLOCKED 是这条缺口
  的直接后果，不是 agent 或任务脚下的仓库出了新问题。

## 一、任务要什么：落点全部 .orchestrator/，仓库本体零改动

四项与现状逐条核对（本轮独立复核，与阻塞 agent 报告逐行一致）：

| 修复项 | 落点 | 现状核实 |
|---|---|---|
| 1. protected `"*.md"`→`"/*.md"`、merge allowed_paths 加 `handbook/`、review-chore.md 口径同步 | `.orchestrator/pipelines/chore.yaml`、`.orchestrator/prompts/review-chore.md` | chore.yaml:15 现为全树 `"*.md"`；:69-74 allowed_paths（src/、资产清单、libraries.xml、test/、tools/）无 `handbook/`；review-chore.md:6-7 受保护清单同款全树 `*.md` |
| 2. chore review 阶段显式 `timeout: 60m`（max_turns 100→200 可选） | 同上 | chore.yaml:48-60 只有 `max_turns: 100`（:57），无 `timeout:`，吃默认 30m |
| 3.（不阻塞）review-impl 显式 timeout | `.orchestrator/pipeline.yaml` | :136-152 只有 `max_turns: 200`（:148），无 `timeout:` |
| 4. 修复合并后从 review 重跑 #108 | 流程指令 | 非 #150 分支的仓库改动 |

被测对象是编排器 YAML 配置：没有 src/ 类、没有 tools/ 判式、没有可写「失败测试」的
纯逻辑。而 write-tests 的 Done-when 要求 `haxe test.hxml` 因新测试而 FAIL
（/task-logs/write-tests-attempt-1-try-1.log，prompt 段）——对这份清单不存在合法的
满足方式。

## 二、write-tests 为什么拦得对

- **阶段合同不许碰**：该 stage prompt 的 Rules 节（同上日志）：
  `Protected, never add, change, delete or rename: .orchestrator/, .claude/, .mcp.json,
  legacy/, spec/, checks/, scripts/, harness/, ci/, .github/, /*.md, Project.xml, *.hxml`，
  且「违反的 attempt 在一切开始前被拒」。合同层优先于配置层是设计而非疏漏：
  pipeline.yaml:68-69「.orchestrator/ 在编排器阶段合同里硬编码保护（配置层
  pipeline.yaml 的 protected: 不含它，两层以合同层为准），agent 不可写」。
- **仓库自己的先例条就在 agent 引的位置**：handbook/lessons/index.md:1739 起
  #70 收尾——同款两层冲突、同款处置：「合同层与配置层打架时不静默改判归属，
  显式抛给所有者」，当年由人直连 main 落地（f830e635，2026-11-26，:1751）。
- **替代写法逐一排除**（agent 论证，本轮认可）：测试断言「修复后的 YAML 状态」
  只会制造死锁——implement 永远无法在保护路径上把测试变绿（issue-108.md §三 记录
  的 handbook 死锁同构）；凭空发明一个 issue 没要的配置校验器，是 chore review
  明文驳回的「做了 issue 范围以外的事」（review-chore.md:5）。历史同款修改
  （190d220f、9d123a5a、7cd67396、f830e635）全部是所有者 AsusQ 的单亲直连 main
  提交、只碰 .orchestrator/，无一是流水线产物（本轮逐一核实 parent 数与 stat）。
- **止损质量**：5m38s / $0.86 / 未花 attempt / 工作树干净 / 未推送，第一轮就给出
  带完整证据链的 BLOCKED。其报告里的每一处行号引用本轮都独立复核过，无失实。
  不需要更强模型或更多 attempt 重跑这个阶段——结论不会变。

## 三、根因：FILE-FIX 没有「所有者实现」出口

- **上一轮诊断的意图与判定行有落差**：issue-108.md:97-100 明写「给 pipeline:chore
  立修复 issue 只会在第一步就被同一个 protected 预检拒掉……修复 issue 由所有者
  动手实现，合并后 #108 自动重跑」，判定行却是 `VERDICT: FILE-FIX`（不带标签）。
  机器只执行判定行：开 #150（正文=报告修复清单）、排程为任务。默认流水线对无标签
  issue 生效，第一个 agent 阶段恰是 write-tests（pipeline.yaml:80）——「所有者直改」
  的清单落在了「写失败测试」的岗位上。
- **main 没坏，坏的在编排器自己的配置**：preflight 四项全绿（manifest 3s /
  compile 18s / test 30s / json-facade 3s，2026-12-01 12:48:51 passed）——不满足
  「base 先坏」的 FILE-FIX 语义；坏的是 .orchestrator/ 配置，而它在所有流水线的
  写面之外。
- **没有任何流水线能承载**（本轮核对全部 yaml）：merge 的 allowed_paths——默认
  流水线（pipeline.yaml:170-176：src/、资产清单、libraries.xml、test/、tools/、
  handbook/）、chore（chore.yaml:69-74，比默认少 handbook/）、spec（spec.yaml:53，
  仅 spec/）、diagnose（diagnose.yaml:28、48，仅 docs/diagnosis/），plan/research
  无 merge——无一含 .orchestrator/；合同层又对所有 agent 阶段硬编码保护。
  RERUN、换标签、再 FILE-FIX 三条路都通向同一堵墙。

## 四、为什么不是 RERUN、不是 FILE-FIX

- **RERUN**：墙是结构性的（合同层保护），且任务零产出（分支未创建、工作树干净），
  重跑任何阶段都在同一位置再 BLOCKED 一次，纯烧预算。
- **FILE-FIX**：会再开一个 spec 相同的修复 issue（「改 .orchestrator/」）→ 再排程
  → 再 BLOCKED → 再诊断，无限回归；#150 本身就是这条环路的第一圈实证。本仓库也
  不存在能承载 .orchestrator/ 改动的路由标签可给。
- **NEEDS-OWNER**：.orchestrator/ 本就是所有者保留区（合同层 + pipeline.yaml:68-69
  设计注释 + #70 先例 + 历史同款提交全部人直连 main），修复只能由所有者落地。

## 五、需要所有者做的事

1. 直连 main 按 `docs/diagnosis/issue-108.md` §五 落地三处 .orchestrator/ 修复：
   chore.yaml（protected `"*.md"`→`"/*.md"`、merge allowed_paths 加 `handbook/`、
   review 阶段加 `timeout: 60m`，max_turns 100→200 可选）、review-chore.md 口径同步、
   pipeline.yaml review-impl 加显式 timeout。
2. 落地后关闭 #150（注明所有者直改）。#108 的重启：issue-108.md:100 假设「合并后
   #108 自动重跑」，但所有者直连 main 不产生 #150 的合并事件——请确认触发器收到
   信号，否则手动从 review 重跑 #108（预期路径见该报告 §五.4）。
3.（改进建议，非本任务可执行项）自动诊断的判定面缺「所有者实现」出口：修复 spec
   落在 agent 写面之外时，FILE-FIX 只会开 issue 排 agent 任务、空转到 BLOCKED。
   若给 FILE-FIX 增加该语义（或约定此类判定一律落 NEEDS-OWNER），可消灭这条
   「立 issue → agent 拒 → 诊断」的环路。本轮空转成本：7m3s / $0.86 + 一次诊断
   立案，小但纯耗。

（本次诊断仅新增本文件，未改任何其他文件；未提交、未推送，由编排器收口。证据
来源：/task-logs 全量日志（write-tests-attempt-1-try-1.log 的 prompt 段与 result
事件、activities/LoadProject 的 labelSelected/budget）、docs/diagnosis/issue-108.md、
.orchestrator/ 六份 yaml 与 prompts/、handbook/lessons/index.md:1739、git 历史
（190d220f/9d123a5a/7cd67396/f830e635 均为单亲直连 main 提交）、origin 分支表
（task/issue-150 不存在）。）

VERDICT: NEEDS-OWNER .orchestrator/ 合同层对全部 agent 阶段只读、六份流水线无一可承载——可否由所有者直连 main 按 docs/diagnosis/issue-108.md §五 落地三处修复（chore.yaml：protected "*.md"→"/*.md"、merge allowed_paths 加 handbook/、review 加 timeout: 60m；review-chore.md 口径同步；pipeline.yaml review-impl 加显式 timeout），然后关闭 #150 并确认 #108 从 review 重跑？
