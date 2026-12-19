# 诊断报告：issue #270（android 红自动开工单接线）needs-human 根因

诊断依据：#278 正文（无「第二次诊断」标记，四选一全开）、#270 正文与收尾评论、本仓 git 历史与 `.orchestrator/pipelines/repair.yaml` 原文、GitHub API 实查。`/task-logs` 未挂载，implement 会话内部日志不可得（见末节 UNVERIFIED）。

## 一、任务要做什么

#270 正文（所有者亲述，标签 `pipeline:repair`）：在 `.github/workflows/android.yml` 尾部加 `if: failure()` 步骤——android 只在 main 跑、不是 required check，它的红目前全靠人工例行盯（#37/#249/#262 三次滞后一天的教训）；failure 步负责去重建单（`ci:red-android` 标签，红期多笔推送只开一张、后续失败追加评论），并显式声明 `permissions: issues: write`。验收含**探针纪律**：合并前在探针分支实弹一轮 failure 步（探针分支引入编译错 + `gh workflow run`），PR 说明贴探针 run 链接。这是 repair 流水线立项（2026-12-06）以来**首个落点在 `.github/workflows/` 的修复任务**。

## 二、停在哪

probe/preflight 绿后进入 implement，约 4 小时 25 分后死于 implement 的 push 阶段（#270 收尾评论，2026-12-19T23:43:33Z）：

```
push phase exit 1: To https://github.com/ximo163/openfl-farm.git
 ! [remote rejected] ea5ce20010df61c919a11a079d4c54e79fc578d6 -> task/issue-270
   (refusing to allow a Personal Access Token to create or update workflow
    `.github/workflows/android.yml` without `workflow` scope)
```

push 是原子拒绝：`git ls-remote origin`（本诊断容器实测）无 `refs/heads/task/issue-270`——**implement 的全部工作产品随已死的工作容器灭失，分支从未存在**。报错点名 `.github/workflows/android.yml`，证明 agent 确实按 spec 改了该文件且已提交成 commit `ea5ce200`，是推送这一步被 GitHub 服务端拒。

## 三、根因：编排器推送凭证（PAT）缺 `workflow` scope，repair 写面与推送权限从未对齐

GitHub 的硬规则：任何推送若创建/修改 `.github/workflows/**` 下的文件，所用凭证必须带 `workflow` scope（无论仓库读写权限如何）；不带则服务端按引用逐字拒绝——报错原文即此规则的标准文本。逐环证据：

1. **墙是确定性的、与任务质量无关**：重跑同一推送必得同一拒绝。它不是抖动、不是限流、不是 CI 红。
2. **本仓从未有任何自动化推送碰过 `.github/workflows/`**：`git log -- .github/workflows/` 全部提交为人类署名——`AsusQ`（所有者本机，如 4e83aa2c、8e1ff5e0、579f64d9）或 `GitHub <noreply>` 网页合并（如 3cb62124）。107 个 `task/issue-*` 分支全部不触工作流文件。换言之，**「编排器 PAT 推工作流改动」这条路径在 #270 之前从未被实走过**，墙是第一次撞出来，不是退化。
3. **repair 流水线的设计假定该路径能走**：`.orchestrator/pipelines/repair.yaml` implement 段 `allowed_paths: [".github/", "handbook/"]`（写面注释：「合同层写面（且仅此）：.github/ 工作流 + 引用其数值的 handbook 行」），merge 段注释明言合同层「PR 恒停人工合并位」——但 **push 发生在 PR 创建之前**，人工合并闸根本够不着。流水线设计者预期的是「agent 推分支 → 自动开 PR → 人工合并」；实际死在第 1 步。
4. **先例早已暗示、但未连成线**：诊断 #194 对同类合同层改动判过 NEEDS-OWNER，其裁决件 PR #197（web-build timeout 20→60）由所有者手工推分支 `ci-web-build-timeout-60` 落地，PR 正文明写「`.github/` 在五份流水线 protected＋diagnose 写面之外……受保护路径按既有模式走人工 PR + 所有者过目合并」。repair 流水线（2026-12-06 立）正是为了把这类收进机器，但**写面放开了 `.github/`，推送凭证的 scope 没有同步放**——机器件齐了，凭证没齐。
5. **任务本身的探针要求也被同一堵墙封死**：#270 验收第 1 条要求探针分支实弹 failure 步，而探针分支同样必须携带修改后的 `android.yml` 才能真跑——推送探针分支会撞同一面墙。即**就算主推送能过，任务也无法按其验收标准完成**：凭证问题是本任务的双重前置。
6. **4h25m 的花费去向不可考但有上限**：implement 阶段 `timeout: 420m`（repair.yaml），总时长 4h24m58s 与之一致——agent 干满约 4.4 小时（编辑工作流 + handbook + 可能反复尝试推送/探针）后在 push 阶段一次性死亡。若凭证问题能在第一分钟暴露，这 4.4 小时全部可省。

## 四、为什么是 NEEDS-OWNER（四选一排除）

- **不是 RERUN**：墙是凭证属性，重跑确定性撞死（§三.1）；且工作产品已灭失，重跑等于从零再烧 4+ 小时后再次死于同一点。
- **不是 FILE-FIX**：修复落点不在本仓任何文件——缺的是 PAT 的 `workflow` scope，凭证存放在编排器部署侧（仓外）。仓内不存在「补上 scope」的可修文件；`.orchestrator/` 即便能改也无法变出 scope。诊断报告本身也证明机器侧路由已正确工作（repair 接单、agent 正确实现了 spec），坏的是凭证这一层。
- **不是 FILE-OPT**：file-opt 的定义是不阻塞本任务的优化项，而本任务不解此墙永不可行；阻塞项必须走主判定。
- **是 NEEDS-OWNER**：凭证/外部系统/推送身份的处置权恒归所有者（诊断任务书原文：credentials、external systems 属 owner-only）。且存在价值选择——给 PAT 加 `workflow` scope 意味着授权机器直接改动 CI 验收标准本体（工作流即本仓的验收闸），是否放权、以何种形式放权，是只有所有者能裁的安全决策。

## 五、给所有者的裁决面（按侵入性排序，供参考非约束）

1. **给编排器 PAT 加 `workflow` scope**（或换用带 workflows 权限的 GitHub App 安装令牌）——repair 流水线按原设计运转，#270 重跑即可。注意 scope 是令牌级不是仓库级：加上后**所有**流水线推送都携带该权限，爆破半径含全部合同层。
2. **本任务退回 #197 人工模式**：所有者手工推 agent 产物（或手工实现）→ 走人工 PR + 过目合并。#270 体量小（一个 failure 步 + 探针验证），人工成本可控；但这放弃 repair 流水线对 `.github/` 的立项初衷，且探针实弹仍需所有者手工推探针分支。
3. **架构绕行（大改，不推荐为本任务采用）**：开工单的机器件移出 GitHub Actions——编排器侧轮询 main 的 android.yml run 状态、红了自己建单。不动 `.github/workflows/` 即不碰 scope 墙，但这是 orchestrator 引擎侧的新功能，且偏离 #270 正文明示的方案 A（「比独立 workflow_run 监听器少一个机器件」——方案比较本身说明所有者倾向 in-Actions 实现）。

无论选哪条，#270 重跑都需从 implement 重新开始（工作产品灭失，§二）。

## 六、系统性薄弱项（记录在案，不另立案）

- **repair 写面缺少推送权限的活体预检/金丝雀**：写面（`allowed_paths`）与凭证能力是两层，本仓门禁纪律（探针先行）恰恰没有覆盖「编排器自身推送权限」这一层。repair.yaml 注释自夸「PR 自己的 CI 用分支副本真跑工作流＝活验针」，却连分支都推不上去。编排器侧（仓外）值得加一道接单时的干跑预检——或至少把本次教训写进部署文档：repair 接 `.github/workflows/` 单前核凭证 scope。
- **timeline 表渲染算术错误**：total 4h24m58s、overlap/unrecorded **-4h23m20s**（负值），implement 阶段行整行缺失——收尾评论的耗时表对 implement 死亡型任务失真，排障者读不到「4.4 小时烧在哪」的任何分解（#270 收尾评论 History/Timeline 节）。

## UNVERIFIED / FOLLOW-UP

UNVERIFIED: implement 会话约 4.4 小时内的具体行为——/task-logs 未挂载，仅知产出 commit ea5ce200（含 android.yml 改动）且 push 被拒；agent 是否曾尝试推送探针分支、是否识别过 scope 墙，无从核实
UNVERIFIED: 编排器推送所用 PAT 的确切类型（classic/fine-grained）与现有 scope 集——诊断容器无凭证可见性，结论基于 GitHub 报错文本的标准语义

FOLLOW-UP: timeline 表负 overlap 渲染缺陷（#270 收尾评论，见 §六第二条）——编排器侧（本仓写面外）的报表算术，供所有者参酌
FOLLOW-UP: repair 流水线接单预检缺失（§六第一条）——若所有者选五.1 加 scope，建议顺手立此预检，防下一个写面/凭证错位

```json
{"verdict":"needs-owner","question":"编排器推送 PAT 缺 workflow scope，凡含 .github/workflows/ 改动的推送必被 GitHub 拒（repair 写面与凭证从未对齐，#270 的 spec 与探针验收双重要求改 android.yml）——是给 PAT 加 workflow scope/换 GitHub App 让 repair 流水线按设计走，还是本任务退回 #197 人工推分支模式？"}
```
