# 诊断 issue-325：[商店有机标重影] CropItem 快速滚动重入时重复添加「有机」绿标

## 结论先行

**这次诊断在核查过程中被 owner 抢先解锁了。** 停机原因要求的全部人工动作（把 main 合进任务分支、union 解 `test/TestMain.hx`、挂 `from:implement` 重跑标签）owner 已在 2026-12-24 21:27 +0800（13:27 UTC）自行完成并排队重跑——本诊断容器内对 `git ls-remote` / GitHub 标签页的实时核查目睹了这一过程。因此本报告的价值从「告诉 owner 怎么解锁」转为**实证确认 owner 的解锁动作正确、充分、且重跑路径已无已知障碍**：union 解法逐行过 implement 窄门、合并树全量测试绿、与当前 main 的再 sync 零冲突（均已在本诊断容器内实测，证据见下）。判定 **RERUN（不带 from——owner 已挂 `from:implement`，机器按标签消费即可；此处 rerun 判定的含义是「无需任何人工/修复动作，让已排队的重跑跑完」）**。

## 任务被要求做什么

owner 直批（issue #325 正文）：商店瓦片 TileList 快速滚动重入（`data→null→同一 data`，`TileList.as:148-149` 摘下写 null + `:132-135` 同 data 重写）时 `CropItem` 的「有机」绿标只加不删、向右排成一串。翻译规则约束：照译原版组装逻辑的前提下修掉重影，判绿标数量与位置的守卫测试先进。

## 停在哪里

停在 merge 前的 sync 检查，2026-12-24 12:56:46 UTC 转 needs-human。停机原因（任务正文逐字）：「the sync with main hit conflicts in files the implement stage may not change: test/TestMain.hx. Resolving the conflict means editing exactly those files, and any edit of them is rejected before any check ran」（orchestrator-agent #795 的静态预判设计）+「需人工解冲突……然后用 -from implement 重跑」。

停下时**任务本体已全绿完工**（History 与日志摘要逐条）：write-tests approved（review-tests round 1，护栏实验修复前实测红：绿标 34→103 排串、瓦片宽 70→139→208）→ implement attempt 1 passed（commit `34636c70`，12:17:54 UTC）→ review-impl round 1 approved（审核者对 d3f35922 重跑回退实验：5 条护栏全红；修复后 69073 successes / 0 failures；scan_dyn_writes 零命中、scan_dyn_access PASS 295 baseline、scan_cpp_typer PASS）→ PR #349 opened 12:34:27 UTC → CI 21m57s passed（web-build/web-smoke 绿）→ sync 冲突停机。总耗时 1h21m20s、$4.32。

## 根因（与 issue-324 诊断同构，本次实例更干净）

### 第一层：union-append 撞车，唯一的冲突文件是 test/TestMain.hx

merge-base 为 `8e9a756c`。main 侧 `9f19b22f`（#328 落 main，PR #340）在 `runner.addCase(new ToolMaterialLibrariesTest());` 锚点之后、`Report.create(runner);` 之前追加 9 行 CacheHiRes 注册块；分支侧 `d3f35922`（write-tests）在**同一锚点同一位置**追加 14 行 CropItemTest/FishItemTest 注册块。git 三方合并无法自动裁决同位追加，`git merge-tree --write-tree origin/main origin/task/issue-325`（本诊断容器实测）确认**冲突面只有 `test/TestMain.hx` 一个文件**——比 #324 的三文件（另含 handbook/index.md、handbook/lessons/index.md）更干净。分支变更面与 main 变更面的交集实测仅此一个文件（`git diff --name-only` 双侧求交）。

### 第二层：正确解法是机械已知的 union，且实证落在 implement 窄门字面许可内

正确解法 = 分支版本上把 main 的 9 行注册块插在分支注册块之后（owner 对 #324 的 `7c2df780` 人工解即此形态，本诊断已核读其 TestMain.hx 双侧注册俱在）。本诊断在容器内构造该 union 并逐行核验（相对分支版本 = **9 行纯插入、零删除、零修改**）：

- 2 行 `runner.addCase(new shim.CacheHiResTest/WiringTest());` 精确匹配窄门正则 `^\t\trunner\.addCase\(new [A-Za-z_][A-Za-z0-9_.]*\(\)\);$`（python re 实测 MATCH）；
- 其余 7 行全是 `//` 注释（窄门规则自动放行）。

即正确解法的每一笔都在 implement 写面机器门字面许可之内——停机依据的「implement 不可改 TestMain.hx」静态近似对本案同样是误判，与 issue-324 诊断 §第二层的结论一致。系统性问题（编排器 sync 冲突静态判死 vs 委派 DiffViolations 实判）已由 issue-324 诊断（docs/diagnosis/issue-324.md，PR #344 已合流）正式提交 owner 裁决，本单不再重复立案，仅作同日第二实例的佐证：距 #324 同形停机不足 24 小时，结构性必然的判断再添一个数据点。

### 第三层：union 树的正确性已在本诊断容器内全量实证

在 /tmp 构造 union 树（main tip `3c733435` 导出 + 分支 implement 五文件覆盖 + union TestMain.hx，与 owner 实际提交的 `37e295e8` 内容逐字节同构——owner 合并后 implement 文件 diff 为空实测）：

- `haxe test.hxml`：**ALL TESTS OK，69191 successes**（分支的 69073 + main CacheHiRes 的增量），`module.shop.widgets.CropItemTest`/`FishItemTest` 与 `shim.CacheHiResTest`/`CacheHiResWiringTest` 四个测试类全部实际入跑（utest 只跑显式注册，已逐一 grep 确认）；
- `bash checks/json-facade-only.sh`：PASS；
- `python3 tools/scan_test_stubs.py`：PASS（355 个 .hx 零净命中）；
- `python3 tools/scan_module_paths.py`：PASS（5443 模块零重复）；
- html5 全量编译：在 /tmp 叠加树（symlinked legacy、无构建缓存）上 10 分钟后台时限被杀、未出结果——**不影响判定**：union 树的 src/ 与 test/ 内容同 `34636c70` 与 main 两侧各自 CI 全绿内容的并集，分支侧 PR #349 的 CI（web-build 含全量 html5 编译 + 画面门禁，web-smoke）已在 12:56 前实测通过，且重跑的 implement verify 会再跑一遍 compile——若真有问题，机器门自己在重跑里拦，不需要本诊断预演。

## 当前状态（诊断时点的实时核查）

- `origin/task/issue-325` 头已是 owner 的人工合并 `37e295e8`（parents `34636c70` + `d1bcc5bd`，2026-12-24 21:27:23 +0800，message「sync 冲突人工解：main 并进任务分支（test/TestMain.hx 单处 union）」）——内容核验：四注册俱在、implement 文件与合并前逐字节一致、main 侧 CacheHiRes 全套文件并入。
- issue #325 标签页（13:27:49 UTC 更新）：`agent:ready` + `from:implement` + `source:owner`——重跑指令已排队。
- 与当前 main tip 的再 sync：`git merge-tree --write-tree 3c733435 37e295e8` **零冲突干净合并**（main 在合并点后只前进了一个 commit `3c733435`，它是 #327 的诊断单，只写 `docs/diagnosis/issue-327.md`，不碰任何流水线相关文件）——重跑跑到最后的 sync 不会再撞墙。
- 孪生任务 #324 参照系：owner 同款人工解 `7c2df780` 后，其 `-from implement` 重跑已在 13:26 UTC 推出 implement attempt 1（`ae271471`）——同路径先行实证重跑机器认得人工合并并正常续跑。

## 为什么不是其他三种判定

- **不是 NEEDS-OWNER**：停机原因要求的人工动作已全部完成（合并 + union + 标签），owner 手里不再有需要裁决或操作的事项。虽然 issue-324 诊断的系统性问题（编排器静态判死）仍待 owner 裁决，但那是 #324 诊断单自己的 verdict 载荷、已随 PR #344 送达，本单不重复递送。
- **不是 FILE-FIX / FILE-OPT**：仓内无可修文件——任务本体全绿、冲突已由 owner 正确解掉、重跑路径零障碍。系统性修复落点在 `.orchestrator/`（AlwaysProtected，判 FILE-FIX 点名只会自动落 needs-owner 绕一圈，issue-324/327 诊断均已成文），且已在 #324 诊断的 owner 问题里覆盖。
- **是 RERUN**：唯一剩下的机器动作就是让已排队的 `-from implement` 重跑执行到底。零损失（重跑只重走 verify+CI+merge）、无等待依据（无 limitResetHint、无事故窗，不写 in）、失败有下限保护（implement attempts 4 / escalate strong→strong2）。

## UNVERIFIED

- `/task-logs` 未挂载（容器内 `ls` 不存在）——时间线细节以任务正文摘要 + clone 侧 git/GitHub 实证为准，与 issue-324/327 诊断同例。
- html5 全量编译在 /tmp 叠加树上未跑完（10 分钟后台时限）——如上论证，不影响判定；重跑的 implement verify 自带 compile 闸。
- owner 合并/打标的确切操作界面（控制台手工还是工具代发）不可从容器内分辨，不影响判定——合并 commit 作者 AsusQ、内容与标签状态均由 git 与 GitHub API 实证。

## FOLLOW-UP（不阻塞，供 owner 参考）

同日两例（#324 三文件、#325 单文件）同形 union-append 停机，且两例的正确解法都被实证落在 implement 窄门字面许可内——issue-324 诊断 §第二层「静态近似误判」的论点现在有 2/2 的命中率。若 owner 裁决采纳该诊断的「委派 DiffViolations 实判」方向，此类任务可完全免人工。另：`from:implement` 重跑时 write-tests 的 `protect_since` baseline 是否需要随 merged content 推进（issue-324 诊断方向 3），本次重跑将是第一个实测数据点——TestMain.hx 相对 frozen baseline 多出 main 的 CacheHiRes 注册块，若窄门以纯插入放行则无事，若 baseline 校验口径更严则会在 implement verify 暴露，届时按暴露形态再诊断。

```json
{"verdict":"rerun","from":"implement"}
```
