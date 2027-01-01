# 诊断 issue-469：[触屏] 地块详情收起时先跳到手指位置再消失，应在原地消失

## 任务被要求做什么

owner 在 issue #469 正文给的规格（经 write-tests 契约文件 `test/shim/TouchGestureMoveDismissTest.hx` 类头逐字引用，branch `task/issue-469` 上）：触屏按下前必有一次归位 MOUSE_MOVE（openfl `Stage.__onLimeMouseDown` 先派发积压的移动再派 DOWN），把还在显示的常显地块详情挪到新触点、然后才被收起——观感是「先跳到手指位置再消失」。要求的修复（实现方向原文）：「手指没有按着（m_gestureActive == false），且有正在保持的详情（模型的 held 不为空）时，收到**位置与上次触点不同**的 MOUSE_MOVE，就立即按 held 冲账的同一条路径收起……这个判断写进纯模型 TouchGestureModel，接线处只转发」「不要对 MOUSE_MOVE 调用 stopPropagation」。测试节原文含「坐标没变的移动不收起」。这是 shim 适配任务，不是翻译任务。

## 停在哪里

停在 implement 阶段。write-tests 两轮后 approved（2027-01-01 06:03，review-tests round 2 verdict approve，见 `review-tests-visit-2-round-2-try-1.log`）；implement attempt 1 推送 commit `41de4b06` 后 verify 红，`haxe test.hxml` 唯一失败是 base 上就存在、本任务未新增的旧测试：

```
shim.TouchGesturePersistentTest.test_held_survives_stray_idle_inputs_until_next_down
  test/shim/TouchGesturePersistentTest.hx:197: IDLE 杂散 move 不冲账
  test/shim/TouchGesturePersistentTest.hx:204: held 只在下一次 onDown 冲账
```

implement attempt 2 零改动（agent 判定无实现侧解，输出 NEEDS-TESTS），同一 commit 复检同样红，流水线按「same failure twice」提前放弃，needs-human。除这 2 条断言外全量 72976 断言全绿（implement 收尾原文，与 verify 日志尾部一致——`implement-attempt-2-verify-try-1.log` 尾部 junit 里 `TouchGestureMoveDismissTest` 六个用例、`TouchLandInfoMoveDismissWiringTest` 四个用例全部在册无 failure 标记）。

## 根因：两份规格在字面上互斥，且流水线没有任何一个阶段有权落笔解开

### 第一层：旧断言与 owner 新规格对同一输入要求相反的输出

`test/shim/TouchGesturePersistentTest.hx`（main 版，#440 落地）`test_held_survives_stray_idle_inputs_until_next_down`：

- line 196 `model.onMove(500, 500, 1200)` → line 197 断言 `[]`「IDLE 杂散 move 不冲账」；
- line 204 断言「held 只在下一次 onDown 冲账」。

该用例类头注释（main 版 line 185-189）自承这是「**裁决登记**」：「wiring 拦截链上无配对 down 的杂散 up/move/tick 常见，若杂散 up 冲账，详情在手指拖回原位的一瞬被收掉」——即 #440 的 write-tests 假设了触屏 IDLE 态的移动是**无意义的杂散噪声**，应予免疫。

issue #469 的 owner 规格**明示证伪了这个假设**：触屏上非手势期的 MOUSE_MOVE 不是噪声，是每次按下前必然发生的归位移动，且对它要求的语义是「位置与上次触点不同就立即按 held 冲账同一路径收起」。新契约 `test/shim/TouchGestureMoveDismissTest.hx`（branch，`test_idle_move_flushes_held_exactly_once_and_stays_silent`）喂 `onMove(300, 200, 1200)` 后断言恰一条 `[SynthOut(landA)]`。

两侧输入序列逐一同构（`onDown(100,100,landA,1000,true)` → `onUp(1050)` → 出详情 → IDLE 态 `onMove(x,y,1200)`），唯一差别是移动坐标。**onMove 只携 `(x, y, timerMs)` 三个通道**（main `src/shim/TouchGestureModel.hx:205` 签名可证），任何实现要兼绿只能按坐标分流。逐项核验坐标窗口：

- 新契约 `test_anchor_is_last_fed_position_not_down_position`：位移 5.385px（105,102→100,100）必须**收**；
- 新契约 `test_idle_move_flushes...`：位移 223.6px（100,100→300,200）必须**收**；
- 旧断言：位移 565.7px（100,100→500,500）必须**不收**。

「位移大才收」的正向阈值要求 T < 5.385 且 T ≥ 565.7，不可能；「位移小才收」的反向窗口（223.6 < T ≤ 565.7）在算术上存在，但它与 owner 判据原文「位置与上次触点不同**就**收」（严格不等、无距离限定）直接相抵，且属针对测试输入写特判——CLAUDE.md 与任务规则都禁止。implement 收尾的 NEEDS-TESTS 论证（正文引用）逐字成立：**对任何忠于 owner 规格的实现，两侧不可兼绿**。

### 第二层：实现是对的，旧断言才是该改的一侧

判据优先级：owner 规格 > write-tests 裁决登记。#469 的移动即收语义是 owner 在 issue 正文**明示**的（实现方向节逐字引用见上）；「杂散 move 免疫」是 #440 write-tests 的自填裁决（类头自注「裁决登记」），其前提「触屏 IDLE 移动是杂散噪声」已被 owner 证伪。CLAUDE.md「原版行为就是需求」节的出处优先级精神同向：所有者明示规格高于 agent 自填裁决。branch 上的实现（`src/shim/TouchGestureModel.hx` 类头「// changed for #469：冲账口扩为两处」节、IDLE onMove 移动冲账支）正是 owner 规格的忠实落地，新契约 10 个守卫用例全绿即是证据。**这不是改动弄坏了测试，也不是测试不稳定**——测试是确定性的状态机断言，每次运行必然同样红；红的原因是它钉的规格已被 owner 废除。

### 第三层：流水线结构性死角——有权改的一侧够不到，够得到的一侧无权改

- implement 阶段对 `test/**` 是 append-only（`.orchestrator/pipeline.yaml` implement 段），且收尾禁令明示「不要為了它們去改測試文件」——实现侧无权修订旧断言，两次 attempt 正确地把球递出（NEEDS-TESTS），但流水线没有承接 NEEDS-TESTS 的通道。
- write-tests 阶段按编排器停机原文「改不了、也不該改別的任務寫的測試」——`TouchGesturePersistentTest.hx` 是 #440 的交付物，#469 的 write-tests 无权修订它。
- 于是「owner 新规格废除旧裁决登记」这一**必然会反复出现**的事件类型，在流水线里没有任何合法落笔点，只能 needs-human。

### 排除其他解释

- **flaky/不稳定**：否。纯状态机、合成时钟、无真实时间/随机/IO，失败签名两次逐字相同（attempt 1/2 同为 197+204 两行）。
- **本任务改坏了旧行为**：否。除该用例 2 条断言外全绿，含 `TouchGesturePersistentTest` 的其余全部用例（重按冲账、杂散 up/tick 免疫、长按混合序列等）——#440 的其余语义在 branch 上完整保留。且「同位移动不收」有 #469 测试节原文背书，旧用例的核心意图（held 存活到下一次 onDown、杂散 up/tick 不冲账）在修订后完整保留。
- **重跑自愈**：否。规格冲突是确定性的，重跑一万次同样红。

## 怎么办：修复规格（file-fix 的 spec 本体）

**修复对象**：main 上的 `test/shim/TouchGesturePersistentTest.hx`（唯一文件）。最小修订，三笔：

1. **line 196** `model.onMove(500, 500, 1200);` → `model.onMove(100, 100, 1200);`（同位移动——坐标与「上次触点」即按下点相同）。
2. **line 197** 断言消息「IDLE 杂散 move 不冲账」改为同位语义，如「IDLE 同位 move 不冲账（// issue #469：位置变化的移动按 owner 规格冲账，同位不收——测试节原文『坐标没变的移动不收起』）」。
3. **line 185-189 类注/用例注**改写前提：原「杂散 move 免疫」裁决的前提（触屏 IDLE 移动是杂散噪声）已被 #469 owner 明示证伪，位置变化的 IDLE 移动自 #469 起是 held 的第二个冲账口；本用例收窄为「同位移动 + 杂散 up/tick 免疫」。建议加注出处 `// issue #469`。

**不要动的**：用例名（「stray idle inputs」在同位移动+up+tick 语境下仍成立）、line 198-204 的 up/tick/onDown 断言（逐字保留——它们正是 #440 不受影响的核心意图）、`src/shim/TouchGestureModel.hx` 的类头注释（#440 口径节由 #469 分支自己的 diff 负责改写，见其 commit `41de4b06` 类头「// changed for #469」节；修复若同改会在 #469 合并时制造无谓冲突）。

**为什么这个修订在安全意义上严格优于原断言**：修订后的用例在 main 现行实现上**仍然全绿**（main `src/shim/TouchGestureModel.hx:205-208` IDLE 态 onMove 第一行即 return，任何坐标都零输出，同位移动更不例外），在 #469 branch 实现上也全绿（同位移动不收，契约 `test_same_position_idle_move_does_not_flush_but_down_still_does` 钉死同语义）——即它对新旧两态实现都成立，合并窗口内任何落地顺序都不红。它守的仍是真实规格：「同位移动不冲账」有 owner 测试节原文背书，「杂散 up/tick 不冲账、held 存活到 onDown」是 #440 未被废除的部分。

**修复合并后的解锁路径**：`task/issue-469` 分支从未触碰 `TouchGesturePersistentTest.hx`（`git diff origin/main...origin/task/issue-469 --stat` 实证：8 文件清单无此文件），修复落 main 后 sync 零冲突；implement verify 重跑即全绿（该 2 条断言是唯一的红），任务从 implement 续跑即可走完全程。

**流水线选型理由（pipeline: chore）**：修复的交付物是一次测试修订，不存在「先在实现前失败」的红测形态——修订后的用例在 base 上本就是绿的（这正确：它钉的是两态都成立的不变量）。默认流水线的 write-tests verify 含 `{suite: test, expect: fail}`（`.orchestrator/pipeline.yaml` write-tests 段），红形态判定对「无新增红测」的修订单构成死锁风险；chore 流水线头注自陈用途正是「写不出失败测试的改动」，其 implement 写面 `allowed_paths` 含 `test/`、verify 只要求 compile/test/json-facade 绿（`.orchestrator/pipelines/chore.yaml`），结构完全贴合。

```json
{"verdict":"file-fix","pipeline":"chore","files":["test/shim/TouchGesturePersistentTest.hx"]}
```
