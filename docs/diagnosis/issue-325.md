# 诊断 issue-325（第二次）：sync 冲突复发——#324 落地 main 又把注册块撞进同一个 append 点

## 结论先行

**本任务是 48 小时内第三个同形实例，且是同一任务的第二次复发**：sync 冲突的唯一落点又是 `test/TestMain.hx`，冲突形态又是双侧纯追加（union-append），正确解法又是逐行落在 implement 窄门字面许可内的纯插入——本诊断已在容器内逐行实证（33 行插入块：31 行 `//` 注释自动放行 + 2 行 `runner.addCase(...)` 精确命中窄门正则，零删除零修改零非标行）。任务本体（implement 修复 + 守卫测试 + review-impl 批准 + CI 全绿）**不需要任何重做**；union 解法树已在本诊断容器内全量实测：**69324 successes / 0 failures / ALL TESTS OK**，分支的 CropItemTest/FishItemTest 与 main 的 TouchListScroll\*/CacheHiRes\* 六件注册全部实际入跑。

**但判 NEEDS-OWNER 而非 RERUN**，原因是结构性的：停机原因自己要求的动作是「人工把 main 合进分支解冲突再 `-from implement` 重跑」——这个人工动作机器替代不了（RERUN 只会原样再撞同一堵墙：冲突仍在，静态预判仍在，重跑烧完 implement+review-impl+CI 全程后于 sync 再次停机，本轮已实证这一循环跑完一整圈 1h2m/$1.56）。而病根修复（sync 冲突静态判死 → 委派 DiffViolations 实判）的落点在 `.orchestrator/`（AlwaysProtected，任何流水线开不了，repair.yaml 头注逐字写明自动落 needs-owner）。该裁决已经随 #324 诊断（PR #344，12-24 19:54 落 main）送达 owner 超过 24 小时，期间又发生了两例同形停机（本任务首轮 #352 诊断、本轮复发）——owner 需要裁决的不再是「是否修」，而是「在修复落地前，是否接受每个并行任务都必然烧一轮全链再停机」。**本报告同时给出零裁决成本的过渡解法**（见「怎么办」第 2 条），owner 一句话即可启用。

## 任务被要求做什么

owner 直批（issue #325 正文）：商店瓦片 TileList 快速滚动重入（`data→null→同一 data`）时 `CropItem` 的「有机」绿标只加不删、向右排成一串。照译原版组装逻辑的前提下修掉重影，判绿标数量与位置的守卫测试先进。

## 停在哪里（第二轮）

2026-12-25 01:27:21 +0800 停在 merge 前 sync 检查，冲突文件单件 `test/TestMain.hx`（`/task-logs/activities/00281-SyncBase-try-1.json`：baseCommit `385926af`、files=[test/TestMain.hx]、status=conflict）。停下时**第二轮的任务本体再次全绿完工**：implement attempt 1 passed（`7bf19c78`，01:27:08）→ review-impl round 1 approved（审核者独立核实 ToolItem/CropItemVip 不受影响、回退实验 7 failures 全在 5 条守卫、修复后 69191 successes 全绿）→ CI 40m47s passed。总耗 1h2m49s、$1.56——全部烧在「重走一遍第一轮已经批准过的工作」上。

## 根因（与第一轮同构，本轮实证增量）

### 第一层：冲突又是 union-append，唯一差异是 main 侧换了追加者

merge-base `d1bcc5bd`（第一轮 owner 人工合并 `37e295e8` 的第二父）。main 侧自那时起前进了 3 个 commit：`3c733435`（#327 诊断，仅 docs）、`96b50ed5`（#325 第一轮诊断，仅 docs）、`385926af`（**#324 触屏滚动特性落地 main**——它带着自己的 `TouchListScrollModelTest`/`TouchListScrollWiringTest` 注册块，追加在 `test/TestMain.hx` 同一个锚点：issue #328 注册块之前、`ToolMaterialLibrariesTest` 之后）。分支侧 #325 的注册块仍在原处。`git merge-tree --write-tree origin/main origin/task/issue-325`（本诊断容器实测）确认冲突面单件 `test/TestMain.hx`、冲突区 1194-1243 行，双侧各为纯追加块——形态与第一轮逐字同构，只是 main 侧的追加者从 #328 换成了 #324。

讽刺闭环值得记录在案：**#324 自己就是同形停机的第一个受害者**（docs/diagnosis/issue-324.md），它靠 owner 人工解锁落地 main 后 14 分钟，它的注册块就把 #325 撞停在同一面墙上。这不是巧合——只要流水线并跑的任务都带测试（本仓全部任务），`test/TestMain.hx` 末尾的 addCase 序列就是结构性撞车点，issue-324 诊断「结构性必然、非任何一侧写错」的判断现已 3/3 命中。

### 第二层：正确解法逐行落在 implement 窄门字面许可内（本轮逐行实证）

union 解法 = 分支版本上把 main 的 #324 注册块（33 行）插在分支 #325 注册块之后、#328 注册块之前。本诊断构造该解法并逐行核验（python re 实测）：相对分支版本为 **33 行纯插入、零删除、零修改**——31 行 `//` 注释（窄门规则自动放行）+ 2 行 `runner.addCase(new shim.TouchListScrollModelTest/WiringTest());`（精确匹配 `^\t\trunner\.addCase\(new [A-Za-z_][A-Za-z0-9_.]*\(\)\);$`）。非标行数：**0**。分支 tip 的 TestMain.hx 本体无冲突标记（实测 0 处 `<<<<<<<`）——即若编排器把冲突工作树交给 implement 而非静态判死，agent 按 union-append 解出的 diff 在 DiffViolations 面前**本该直接放行**。这与 issue-324 诊断 §第二层、第一轮 #325 诊断 §第二层的结论三连一致，静态近似误判率 3/3。

### 第三层：union 树正确性全量实证（本轮新证据）

在 /tmp 装配 union 树（`git archive origin/main` + 分支五文件 overlay + union TestMain.hx）跑 `haxe test.hxml`：**69324 successes / 0 failures / ALL TESTS OK**（第一轮 union 树为 69191，差额 133 即 #324 两件测试的断言数——双侧新套件真实合流、相互零干扰）。六个注册件（CropItem/FishItem × TouchListScrollModel/Wiring × CacheHiRes/Wiring）在输出中逐一确认实际入跑。即合并结果的正确性没有任何未决疑问，唯一缺的是「有人合法落笔」。

### 第四层（为什么不能再判 RERUN）：停机原因的解锁路径要求人工，机器重跑必再撞墙

第一轮诊断判 RERUN 时，owner 已完成人工合并并挂好 `from:implement`——RERUN 的含义是「让已排队的重跑跑完」。本轮停机时分支头 `7bf19c78` 无合并 commit（parents 已核：单父 `37e295e8`），issue 无 owner 新动作的证据，冲突未解。若机器按 RERUN 重启：implement 在合并后的树上重跑（或按 from:implement 直接进 verify）→ 单测/编译全绿 → review-impl 重审 → CI 40 分钟 → sync 再撞 `test/TestMain.hx`（main 不会回退，冲突是静态的）→ 第三次停机。**本轮已经是这个循环的实证**——第一轮到第二轮之间什么都没变，只有 main 前进了一个必撞的 commit。机器没有替 owner 做人工合并的通道（诊断规则明文禁止诊断修产品代码；implement 的写面机器门按现状会放行解法但编排器的静态预判在进 implement 前就停机）。判 RERUN 等于授权烧第三轮 $1.56/1h 换同一个停机界面。

## 怎么办

1. **本任务立即解锁**（与第一轮逐字相同的人工动作）：把 main 合进 `task/issue-325`，`test/TestMain.hx` 取 union（#325 块后插 #324 的 33 行注册块，第一层给了逐行形态与插入点；本诊断在 /tmp 验证过的 union 树 69324 全绿可作对照），commit 后 `-from implement` 重跑。重跑只重走 verify+CI+merge，零风险。
2. **过渡解法（零裁决成本，建议 owner 立即考虑）**：在修复编排器之前，owner 可以考虑授权诊断流水线对「union-append 型 TestMain.hx 冲突」直接代行合并——但这本身也是 `.orchestrator/` 改动，归入第 3 条裁决。更轻的过渡：owner 养成「并行任务落地 main 后，主动给在跑任务的冲突文件做一次 union 合并」的习惯——本次 #324 落地后若 owner 顺手把 `385926af` 合进 `task/issue-325`（same as 第一轮操作），本轮 1h/$1.56 就不存在。
3. **根修裁决（已递达超 24h，现升级紧急度）**：issue-324 诊断 NEEDS-OWNER 的裁决——「是否授权修改编排器把 sync 冲突从静态判死改为委派给阶段由 DiffViolations 实判，并裁决 merged content 的 baseline 自动推进」——至今无公开裁决痕迹，而实例已从 1 例（#324）累积到 3 例（#324/#325 首轮/#325 次轮），每例成本 1-5.5 小时。本诊断不再重复展开论证（docs/diagnosis/issue-324.md「怎么办」三条方向依然逐字适用），只追加一个数据点：**三例的正确解法无一落在 implement 窄门之外**——静态预判在真实样本上的误判率是 100%，它目前保护的不是写面完整性，只是「不解冲突」本身。

## 为什么不是其他三种判定

- **不是 RERUN**：见第四层——冲突未解、owner 无新动作、重跑路径上 sync 墙是静态必然，RERUN 等于授权烧第三轮换同一停机界面。第一轮 RERUN 的前提是「owner 已完成人工动作」，本轮该前提不成立。
- **不是 FILE-FIX**：修复落点 `.orchestrator/`（编排器 sync 静态预判行为、pipeline.yaml/prompts 的冲突节）是 AlwaysProtected——repair.yaml 头注逐字写明此类 FILE-FIX 由编排器对照写面后自动落 needs-owner，绕一圈仍递 owner 且白开一个排不了 agent 的修复 issue。仓内无可修文件：任务本体全绿、冲突解法机械已知、union 树 69324 全绿实证。
- **不是 FILE-OPT**：本诊断看到的系统性薄弱项与 #324 诊断完全同一件（sync 静态判死），已随该诊断的 needs-owner 裁决递达，重复立案只增噪音。
- **是 NEEDS-OWNER**：唯一剩下的动作全部归 owner——(a) 人工解冲突解锁本任务（机器无通道）；(b) 裁决根修方向（落点 AlwaysProtected）；(c) 在裁决落地前裁决「并行任务撞车税」是否可接受。先例存在但裁决本身从未作出，这正是 owner-only 事项。

## UNVERIFIED

- `/task-logs` 本轮已挂载并核读（SyncBase/ReadStopMark/BranchAhead 活动记录逐字引用）；implement/review-impl 全量日志未逐行重读——审核结论引自其收尾 JSON 块与日志摘要。
- 真机/触屏滚动画面（绿标不再排串）容器不可验，归 CI 与 owner 真机——与第一、二轮评审登记一致。
- html5 全量编译未在 union 树上重跑（容器时限），但 union 树 src/ 与 main/分支两侧各自 CI 全绿内容一致，且重跑 verify 自带 compile 闸。

## FOLLOW-UP（不阻塞）

- **结构性建议存档**：若 owner 长期不修编排器，可考虑的仓内减负方向是「TestMain.hx 注册从单点 append 改为按目录扫描自动发现」——但 utest 只跑显式 addCase、eval 无批量发现机制（issue-324 诊断已录），改造涉及 test.hxml（人管）与测试基建，非本诊断裁决面，仅存档备查。
- 撞车税数据点累计：#324 烧 5.5h+$13+（首轮诊断录）、#325 首轮烧 1h21m/$4.32、#325 次轮烧 1h2m/$1.56。三例共性：全绿完工后停机、解法 union-append、误判率 100%。

```json
{"verdict":"needs-owner","question":"sync 冲突第三次同形停机（union-append 解法三例全部实证落在 implement 窄门内、静态预判误判率 100%，本轮再烧 1h/$1.56 重走已批准的工作）：是否裁决 issue-324 诊断已递达超 24h 的根修（.orchestrator/ 委派 DiffViolations 实判），或先行授权一个过渡机制——在那之前请按报告第一层人工合并 main 进 task/issue-325 解 TestMain.hx 的 union 冲突并以 -from implement 重跑解锁本任务？"}
```
