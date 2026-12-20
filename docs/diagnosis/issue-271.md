# 诊断报告：issue #271（swf-audit 并入 legacy-decompile 尾部）needs-human 根因

诊断依据：#281 正文（无「第二次诊断」标记，四选一全开）、#271 正文与收尾评论（GitHub API 实查）、#270 收尾评论与其 NEEDS-OWNER 转贴、本仓 git 历史与 `.orchestrator/pipelines/repair.yaml` 原文。`/task-logs` 未挂载，implement 会话内部日志不可得（见末节 UNVERIFIED）。

## 一、任务要做什么

#271 正文（所有者亲述，标签 `pipeline:repair`，来源 `source:follow-up`）：反编译重建的 bot 提交带 `[skip ci]`，所有 push 触发的工作流对它静默——包括 `swf-code-audit`；重建产物入库后的零 LEAK 审计悬空到「下一笔人工 push」才顺带补跑。方案 A（推荐，少一个机器件）：在 `.github/workflows/legacy-decompile.yml` 尾部（merge 步之后）加 swf-audit 同款审计步（workflow_dispatch 触发不受 `[skip ci]` 影响，产物刚落盘即审；若 audit 逻辑目前在 workflow 内联则抽成可双调用的脚本复用）；方案 B 备选为独立 `workflow_run` 监听器。验收含**探针纪律**：落 main 前探针分支实弹 audit 步真跑且绿、对已知 LEAK 形态证红。**方案的两种形态都要求改 `.github/workflows/` 下的文件**——方案 A 改 `legacy-decompile.yml`，方案 B 新增监听器工作流；落点没有任何不撞合同层的退路。

## 二、停在哪

probe/preflight 绿后进入 implement，约 51 分钟后死于 implement 的 push 阶段（#271 收尾评论，2026-12-20T01:03:27Z）：

```
push phase exit 1: To https://github.com/ximo163/openfl-farm.git
 ! [remote rejected] a0bc189310ce2a331f32e19667ec499780cdb367 -> task/issue-271
   (refusing to allow a Personal Access Token to create or update workflow
    `.github/workflows/legacy-decompile.yml` without `workflow` scope)
```

push 原子拒绝：`git ls-remote origin`（本诊断容器实测）无 `refs/heads/task/issue-271`——implement 的工作产品随已死容器灭失，分支从未存在。报错点名 `.github/workflows/legacy-decompile.yml`，证明 agent 按方案 A 实现了 spec 且已提交成 commit `a0bc1893`，死在推送这一步。

## 三、根因：与 #270 同一堵墙——编排器 PAT 缺 `workflow` scope，且所有者尚无回应机会

报错文本与 22 小时前诊断过的 #270 逐字同构（仅文件名从 `android.yml` 换成 `legacy-decompile.yml`）——这不是新问题，是 `docs/diagnosis/issue-270.md` 已全链路论证的同一根因的**第二次实证**。逐环证据：

1. **墙是确定性的、与任务质量无关**：GitHub 服务端规则——任何创建/修改 `.github/workflows/**` 的推送，凭证必须带 `workflow` scope。重跑同一推送必得同一拒绝。
2. **#270 的诊断已立案、已转贴、尚无所有者动作**：#270 收尾评论 2026-12-19T23:43:33Z → 自动诊断 #278 判 NEEDS-OWNER、转贴评论 2026-12-20T**00:05:36**Z（#270 评论流实测）→ 该诊断报告合入 main（3d003aaf，00:05 UTC）→ **4 分钟后**（00:09:45 UTC）任务 #271 已调度开跑。凭证问题的处置权在仓外（编排器部署侧），所有者在这 4 分钟里没有任何加 scope 的时间窗——#271 从起跑那一刻就注定撞墙。这 51 分钟是「机器在已知未愈的伤员上又烧了一轮」。
3. **repair 流水线的设计假定该路径能走**：`.orchestrator/pipelines/repair.yaml` implement 段 `allowed_paths: [".github/", "handbook/"]`（第 61 行），merge 段注释明言合同层「PR 恒停人工合并位」——但 push 发生在 PR 创建之前，人工合并闸够不着。#270 诊断 §三.3 已论证，本次原样复现。
4. **#271 的方案空间不存在绕行**：不同于一般修复可议「换个落点」，本 issue 正文两案（A 改 legacy-decompile.yml / B 新增 workflow_run 监听器）**都**必须写 `.github/workflows/`——连「请 agent 改用不撞墙的实现」这条路都不存在。且探针验收（探针分支实弹 audit 步）同样要求把改后的工作流推上探针分支，是双重前置（#270 诊断 §三.5 同款结构）。
5. **规模提示**：repair 流水线立项（2026-12-06）以来全部合同层工单中，落点在 `.github/workflows/` 的必撞此墙。#270/#271 两连撞相隔不到 24 小时；在凭证问题解决前，repair 对该层实质瘫痪——此类工单派 agent 等于定时烧钱（#270 烧 4h25m，#271 烧 51m，均死于最后一分钟）。

## 四、为什么是 NEEDS-OWNER（四选一排除）

- **不是 RERUN**：墙是凭证属性，重跑确定性撞死（§三.1）；且 #270 的 NEEDS-OWNER 尚悬而未决——对同一根因的第二张工单重跑，只会产出第三份同文死亡报告。工作产品已灭失，重跑还须从零再烧约 1 小时。
- **不是 FILE-FIX**：修复落点不在本仓任何文件——缺的是 PAT 的 `workflow` scope，凭证在编排器部署侧（仓外）。仓内不存在「补上 scope」的可修文件；机器把 files 对照写面后（无论填什么）也只会发现无 agent 写面可落。
- **不是 FILE-OPT**：file-opt 是不阻塞本任务的优化项，而本任务不解此墙永不可行；阻塞项必须走主判定。（确实存在的系统性薄弱项在 §六记录，不靠 file-opt 立案。）
- **是 NEEDS-OWNER**：凭证/外部系统处置权恒归所有者（任务书原文）。且同 #270：给 PAT 加 `workflow` scope＝授权机器直接改动 CI 验收标准本体，是否放权是只有所有者能裁的安全决策。**本诊断与 #270 诊断是同一问题的两张工单，所有者只需回答一次**——#270 的裁决落地（无论哪条路）即同时解锁 #271。

## 五、给所有者的裁决面

与 `docs/diagnosis/issue-270.md` §五 完全一致，不重复全文，要点：

1. 给编排器 PAT 加 `workflow` scope（或换带 workflows 权限的 GitHub App 安装令牌）——repair 按原设计运转，#270/#271 均可重跑；注意 scope 是令牌级，爆破半径含全部合同层。
2. 退回 #197 人工模式：所有者手工推分支（agent 产物已灭失，需手工实现或重跑 agent 后人工代推）走人工 PR + 过目合并。#271 体量小（一个审计步 + 探针验证），人工成本可控。
3. 无论选哪条，#271 重跑都从 implement 从零开始（分支从未存在，§二）。

另请注意时序事实（§三.2）：#271 是在 #270 的 NEEDS-OWNER 转贴**之后**被调度起跑的——如果所有者打算走「人工模式」或暂不放权，机器侧目前没有任何机制阻止 repair 继续接 `.github/workflows/` 工单白烧；是否给这类工单一个暂停标记/暂缓接单，是所有者可顺手裁的第三问（见 §六）。

## 六、系统性薄弱项（记录在案，不另立案）

- **调度侧无「owner 悬而未决」连锁制动**：NEEDS-OWNER 判定转贴后，同根因的在队列工单（#271 带着 `agent:ready`）照常起跑——00:05 转贴、00:09 开跑，4 分钟内烧掉 51 分钟 agent 工时。编排器侧（仓外）值得加一条：repair 线工单若 spec 落点必触已知凭证墙，接单前挂起待 owner。（#270 诊断 §六已记「接单预检缺失」一条，本条是它的调度面姊妹项，一并呈所有者参酌。）
- **timeline 表负 overlap 再现**：total 53m39s、overlap/unrecorded **-51m49s**，implement 行整行缺失——与 #270 的 -4h23m20s 同一渲染缺陷，排障者读不到 implement 阶段耗时分解（#271 收尾评论 Timeline 节）。已在 #270 诊断 §六立案过，此处仅确认复现。

## UNVERIFIED / FOLLOW-UP

UNVERIFIED: implement 会话约 51 分钟内的具体行为——/task-logs 未挂载，仅知产出 commit a0bc1893（含 legacy-decompile.yml 改动）且 push 被拒；agent 是否曾尝试推探针分支、是否识别过 scope 墙，无从核实
UNVERIFIED: 编排器 PAT 的确切类型与现有 scope 集、以及所有者是否在 #271 失败后已加 scope——诊断容器无凭证可见性；但即便已加，#271 工作产品已灭失，重跑必要性不受影响

FOLLOW-UP: 调度侧连锁制动缺失（§六第一条）——编排器侧（本仓写面外），与 #270 诊断 §六的接单预检建议合并参酌

```json
{"verdict":"needs-owner","question":"与 #270 同一堵墙的第二次实证：编排器 PAT 缺 workflow scope，凡含 .github/workflows/ 改动的推送必被拒（#271 的方案 A/B 与探针验收全部必触该层，spec 无绕行余地）——#270 的 NEEDS-OWNER 裁决（加 scope/换 GitHub App/退回人工模式）尚未落地本单又白烧 51 分钟，所有者一次裁决同时解锁两单，裁决前是否暂缓派发 repair 线的 .github/workflows/ 工单？"}
```
