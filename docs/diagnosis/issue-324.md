# 诊断 issue-324：[触屏列表滚动] 商店/仓库支持按住内容区直接拖动滚动

## 任务被要求做什么

owner 2026-12-23 直批（issue #324 正文）：商店/仓库列表除拖滚动条外，支持按住内容区上下拖动滚动。只在 `src/shim/` 实现、`#if android` 门控，判定逻辑写成可单测纯模型；拖动超容差吞配对 CLICK、拖动期不出长按 Tip、写 `vScrollBar.scrollPosition` 不写 thumbPosition。明确「不构成缺映射 BLOCKED」。

## 停在哪里

停在 merge 前的 SyncBase（`/task-logs/activities/00608-SyncBase-try-1.json`：baseCommit `9f19b22f`，conflict files = `handbook/index.md`、`handbook/lessons/index.md`、`test/TestMain.hx`）。收尾原因（正文引用 orchestrator-agent #795）：解冲突必须改 `test/TestMain.hx`，而 implement 阶段对该文件是 append-only（只允许插入匹配窄门正则的注册行），任何解冲突编辑在任何检查跑之前就被拒——任务在此停下，而不是把 implement 轮次和模型升级烧在死胡同上。

停下时分支头 `cd2a598d` 上的**任务本体已完工**：write-tests approved（round 2）→ implement approved（review-impl round 2，visit-5 `/task-logs/review-impl-visit-5-round-2-try-1.log` verdict approve，护栏实验两轮逐项记录：LINE 闸回退 7 条红、真修复前状态全红）→ CI web-build/web-smoke 绿（19:10 起 wait CI 25m56s passed）。卡点纯粹是「main 又前进了一个 commit（`9f19b22f`，#328 落 main），而分支进 merge 前必须再 sync 一次」。

## 根因（逐层，每条注明出处）

### 第一层（直接原因）：sync 冲突落点恰好是 implement 的 append-only 窄门文件

`git merge-tree --write-tree cd2a598d 9f19b22f`（本诊断在容器内实测复现）三个冲突文件全部是**双侧纯追加**型：
- `test/TestMain.hx`：分支侧追加 `TouchListScrollModelTest`/`TouchListScrollWiringTest` 注册块（#324），main 侧追加 `CacheHiResTest`/`CacheHiResWiringTest` 注册块（#328），都在同一个 `runner.addCase` 序列的末尾——正确解法是两块都保留（union-append）。
- `handbook/index.md`：同一行路由表条目，分支侧把 `#324` 补进 touch-input 行，main 侧新增 cache-hires 行——正确解法是 touch-input 行取分支版（含 #324）且 cache-hires 行保留。
- `handbook/lessons/index.md`：分支侧追加 `#324 implement` 新条目，main 侧追加 `#328 implement` 新条目，都在文件末尾——正确解法是两条都保留。

这类「任务-branch 和 main 各自往前累积、在共享 append-only 文件末尾撞车」的冲突是本仓库流水线并跑的**结构性产物**，不是任何一侧写错了。

### 第二层（为什么 agent 解不了）：编排器把整文件判进死角，尽管窄门在字面上其实放行了正确解法

implement 阶段的写面规则（`.orchestrator/pipeline.yaml` 行 141-146）：`append_only: ["test/**"]`，外加 `append_only_insert` 窄门——`test/TestMain.hx` 只许插入匹配 `^\t\trunner\.addCase\(new [A-Za-z_][A-Za-z0-9_.]*\(\)\);$` 的行（`//` 注释与空行自动放行）。编排器的停机理由（正文逐字）：「the sync with main hit conflicts in files the implement stage may not change: test/TestMain.hx. Resolving the conflict means editing exactly those files, and any edit of them is rejected before any check ran」（orchestrator-agent #795 的设计意图：宁可停下也不烧阶段轮次在死胡同上）。

**但本诊断实测发现这个判断对本次冲突是过严的**：我按 union-append 构造出 `test/TestMain.hx` 的正确解法（取分支版、把 main 的 #328 注册块插到分支的 #324 注册块之后），相对分支版本 **9 行纯插入、零删除、零修改**；逐行对窄门正则核验——2 行 `runner.addCase(new shim.CacheHiResTest/WiringTest());` 精确匹配 gate regex，其余 7 行全是 `//` 注释（自动放行）——**正确解法的每一笔都在窄门字面许可之内**。冲突标记行的删除发生在「git 三方合并的工作树」层面而非「分支版本 diff」层面：分支上的文件本体没有标记（已核验 `cd2a598d:test/TestMain.hx` 无 `<<<<<<<`），解法相对分支版本就是纯插入。也就是说，如果编排器把冲突工作树交给 implement、agent 按 union-append 解，DiffViolations 的 append-only-insert 判定**本该放行**——停机决定依据的是「implement 不可改 TestMain.hx」这个粗粒度近似，而不是窄门实际的判定结果。对 `handbook/` 两文件同理（implement 对 handbook/ 本无 append-only 限制，只有根目录 `/*.md` 受保护——`handbook/index.md`、`handbook/lessons/index.md` 不在保护面内，agent 本来就写得）。

**所以停机的真实结构是**：编排器在 sync 冲突后没有「把冲突工作树交给下一阶段、让写面机器门自己判定」的通道，而是用「冲突文件 ∩ 阶段不可写文件 ≠ ∅」的静态近似提前判死。这个近似对本次是误判（TestMain.hx 的窄门实际放行、handbook/ 两文件本就可写），但即便近似放宽，**仍有一类真死角**——若冲突需要删除/修改分支已有行（比如 main 改写了与分支同一行而非纯追加），窄门就真拦了。两层问题都要修。

### 第三层（真正烧掉 5.5 小时的地方，也是本诊断要修的系统性薄弱项）：agent 在冲突前就**已经**被丢进一个无任何指引的冲突工作树里两次，每次都用不同方式踩坑

时间线里 `f9cf9bf4` 这个 commit 是关键物证：它是 **implement visit-3 attempt 1** 产出的 merge commit（parents `ec805128` + `8e9a756c`，message `task issue-324: implement visit 3 attempt 1`），对应 08:11 的第一次 SyncBase conflict（`/task-logs/activities/00349-SyncBase-try-1.json`：当时只冲 `handbook/lessons/index.md` 一个文件）。也就是说编排器在 sync 冲突后**把冲突工作树原样留给了下一个 implement 会话**。而 `.orchestrator/prompts/implement.md`（36 行全文，本诊断逐字读过）和 `prompts/write-tests.md` **通篇没有「冲突/conflict/merge/合并/sync」任何一个字**——agent 被丢进带 `<<<<<<<` 标记的 checkout，手里只有「实现这个任务，让测试通过」的指令。

后果链（每条有日志实证）：
1. **implement visit-3 attempt 1**（`/task-logs/implement-visit-3-attempt-1-try-1.log` 收尾）：agent 自己摸索出正确解法——lessons 冲突两侧条目都保留、语义冲突排查（#323 改 Scale9Skin 皮肤渲染 vs #324 改 shim 手势写入，源码面零交集）、`git add` 标记 resolution 但不 commit（守「不 commit/push」规则）、全套验证绿灯。这是**正确且负责**的处理，但它是 agent 临场推理出来的，不是流程给的。
2. **implement visit-3 attempt 2**（`/task-logs/implement-visit-3-attempt-2-try-1.log` 收尾）暴露更深的坑：merge 把 main 侧的 `Scale9SkinPlacedBoundsTest` 注册带进了 `test/TestMain.hx`，而 append-only 闸以 `protect_since: write-tests` 冻结的 baseline 是**合并前**的版本——agent 实测发现恢复 frozen 版会让 Scale9SkinPlacedBoundsTest「在编译全绿、EXIT=0 的表象下静默不跑」（utest 只跑显式 addCase，无批量发现机制），squash 合回 main 后 issue-323 的修复将永久失去守卫测试。agent 正确判了 NEEDS-TESTS，把「merged content 必须确立为新 baseline」的精确诉求写进了收尾。这轮又要 write-tests 在 merged content 上重跑（19:36 的 `expect: fail relaxed` 判定、review-tests round 2 approved），**整条 write-tests→review-tests→implement→review-impl 链为同一个冲突事实重走了一遍**——时间线里 16:11 sync conflict 到 19:36 第二次 sync conflict 之间的 3.5 小时、约 $13 的模型成本，全部花在给冲突后的 merged content 补合法 baseline 上。
3. 然后 main 又前进了一个 commit（`9f19b22f`），19:36 SyncBase 再冲突——这次冲突文件里出现了 `test/TestMain.hx`（#328 的注册块也落 main 了），implement 的 append-only 窄门连「agent 自己摸索正确解法」的空间都没有了，任务按 #795 的设计正确停下。

### 结论性根因

**冲突解法本身是机械且已知的**（union-append，第一层已逐项验证），但流程把它放进了没有任何 agent 能合法落笔的死角：implement 的 append-only 窄门保护 `test/TestMain.hx` 是对的（防实现阶段偷改已审批测试），write-tests 的 `expect: fail` baseline 冻结也是对的（防测试被实现污染），两个正确的闸门叠在一起，把「main 前进后任务分支必须 sync」这个流水线必然事件变成了必须人工的三向合并。这不是模型能力问题——attempt 1 已经证明模型能解对；这是**流程没有给「sync 冲突」这个必然事件设计任何合法通道**。

## 怎么办

分两层：

**本任务立即解锁**：人工把 main 合进 `task/issue-324` 并解上述三个文件的冲突（全是 union-append，第一层给了逐文件的正确形态；分支上 `f9cf9bf4` 已是上一次同类冲突的正确解理范本，可审读采纳其 lessons 部分），然后 `-from implement` 重跑。任务本体已全绿，重跑只是重走 verify+CI+merge。另外本诊断实证了一个更轻的事实：三个冲突文件的 union-append 解法**全部落在 implement 现有写面之内**（TestMain.hx 的解法 9 行纯插入全部过窄门 regex 或属注释自动放行，handbook/ 两文件本就不在 implement 的保护面内）——若编排器把冲突工作树交给 implement 而不是静态判死，这次根本不需要人工。

**系统性修复方向**（落点 `.orchestrator/pipeline.yaml` + `.orchestrator/prompts/implement.md` + `.orchestrator/prompts/write-tests.md`）。按本诊断实证排序：

1. **修编排器 sync 冲突的静态误判（根修，收益最大）**：现在 sync 冲突后用「冲突文件 ∩ 阶段不可写文件 ≠ ∅」的粗粒度近似直接停机（本次三文件中两个 handbook/ 文件 implement 本就可写、TestMain.hx 的正确解法实证在窄门之内——三重误判叠出的停机）。改成把冲突工作树交给下一阶段、让 DiffViolations 的机器门在实际 diff 上判定——门本来就放行合法解法、拦住真越界。这一层的判定逻辑在编排器（orchestrator-agent #795 引入），它在 `.orchestrator/` 的合同层配置里没有对应旋钮——裁决点是在 pipeline.yaml 加配置（如 `sync_conflict: delegate`）还是纯改编排器行为。
2. **给 implement/write-tests 提示词补「冲突工作树」节**（成本最低）：明说「你可能被放进一个带冲突标记的 checkout——这是 sync 冲突的正常状态，不是代码错误」；给出 union-append 冲突（TestMain.hx 注册块、lessons 末尾新条目、index.md 路由表行）的标准解法形态；明说 `git add` 标记 resolution 后验证、不 commit（implement visit-3 attempt 1 已自发走对这条路，应变成明文流程）。两个提示词全文（各 36 行/已逐字读）目前连「冲突/conflict/merge/合并」一个字都没有。
3. **裁决 baseline 错位**：implement visit-3 attempt 2 实证——`protect_since: write-tests` 冻结的 TestMain.hx baseline 是合并前版本，sync 把 main 的新注册行（Scale9SkinPlacedBoundsTest）带进 merged content 后，「恢复 frozen 版」会让该测试在编译全绿、EXIT=0 的表象下静默不跑（utest 只跑显式 addCase，无批量发现），squash 回 main 后对应修复永久失去守卫测试。本次靠「write-tests 在 merged content 上重跑确立新 baseline」解掉，但代价是 3.5 小时/$13 重走全链。需要裁决：sync 合并后 `protect_since` 的 baseline 是否应自动推进到 merged content（对 append-only 文件而言 merged content 严格是 frozen 的超集，推进无损），或至少把「sync 后 baseline 错位」列为 write-tests 重跑的明确触发条件写进配置/提示词，避免每个任务各自临场推理。

**为什么不是 FILE-FIX 而是 NEEDS-OWNER**：修复落点全部在 `.orchestrator/`（pipeline.yaml + 两个提示词），而 `.orchestrator/` 是编排器内置的 AlwaysProtected——`.orchestrator/pipelines/repair.yaml` 头注逐字写明：「真正修不了的仍走原路：`.orchestrator/`、`.claude/`、`.mcp.json` 是编排器内置的 AlwaysProtected（internal/pipeline/project.go:25，**任何流水线配置都开不了**），此类 FILE-FIX 由编排器的写面对照自动落 needs-owner 递所有者」。repair 流水线的 implement 写面是 `allowed_paths: [".github/", "handbook/"]`，不含 `.orchestrator/`——判 FILE-FIX 并点名这三个文件，机器对照全部流水线写面后会自动落 needs-owner，等于绕一圈还是递到 owner 手里、且开了一个永远排不了 agent 的修复 issue。诊断规则（`.orchestrator/prompts/diagnose.md`）同样逐字：「targets no agent may ever write（`.orchestrator/`、`.claude/`、`.mcp.json`——the machine's own protection, no pipeline opens them）」归 NEEDS-OWNER。值裁量也存在：方向 1「sync 冲突是否改成委派给阶段」是编排器行为设计裁决，方向 3「baseline 是否自动推进」涉及 protect_since 语义——两者都没有仓内先例可直接推导，正是 owner-only 事项。

解锁本任务本身不需要等任何修复：人工把 main 合进 `task/issue-324` 解三个文件的 union-append 冲突（第一层给了逐文件形态，`f9cf9bf4` 是同类解理范本）后 `-from implement` 重跑即可，任务本体已全绿。owner 要裁决的是系统层：是否/如何给「sync 冲突」这个流水线必然事件开合法通道，避免下一个并行任务再烧一遍 5.5 小时。

```json
{"verdict":"needs-owner","question":"sync 冲突是流水线并行跑任务的结构性必然（本次三文件全是 union-append 且实证全在 implement 写面内，编排器却按静态近似停机烧 5.5h），而解法落点 .orchestrator/pipeline.yaml 与 implement/write-tests 提示词是 AlwaysProtected、任何流水线开不了——是否授权修改编排器把 sync 冲突从静态判死改为委派给阶段由 DiffViolations 实判，并裁决 merged content 的 baseline 自动推进？"}
```
