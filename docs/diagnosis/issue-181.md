# issue #181 诊断：20 分钟 CI 预算装不下本 issue 要求的资产全族——代码侧已全绿，停在所有者保留的 timeout 裁决上

- 诊断对象：#181「[真机作物不可见] 作物生长档符号 shim 全族生成入库（Crop_<cId>_<档>，
  三元组按 nc_data asset_id 推导 + dump 实测）+ 一致性门测试」。症状机制（分支上生成
  shim 的头注原文，`src/Crop_1000_1.hx`）：作物素材走类名通道——`Crop.setState` 的
  `requestClass("Crop_<cId>_<step>")`（`Crop.hx:108` = `Crop.as:74-124`）在 shim 缺席时
  getClass 恒 null、`RSLLoader._urls` 去重吞掉二次加载，`onCropLoaded` 永不回调——地里
  看不见作物本体、「可摘」标记照常。修复＝全族生长档 shim 生成入库。
- 结束方式：implement attempt 2 主动 BLOCKED（49m32s，2026-12-06 00:38:31），未烧
  attempt、未升级模型、未打回；保险提交 7b95a2c2 已按 round 1 审核附注把 lessons 重复块
  （131 行）去掉（本轮 `git show --stat` 核实）。
- 结论先行：**任务自身没有可修的错——代码侧交付完整、容器内全绿、审核对翻译正确性
  全量独立复核全绿；它卡在一面任何 agent 都翻不过的墙上：`web.yml` web-build 的
  `timeout-minutes: 20` 装不下 issue 要求的 4.1× 资产清单。** 该文件在本仓全部流水线
  写面之外，且 issue 正文与 handbook 双重把这项预算裁决预约给所有者。attempt 2 按
  issue 自己的 BLOCKED 协议正确收口——这是要求的出口，不是失败。

## 一、交付核实：该做的都做了（克隆与日志，本轮逐一核）

分支 `task/issue-181` 四提交，`git diff origin/main...origin/task/issue-181 --stat`：
**2789 文件 / 68927 行**。

| 件 | 本轮核实 |
|---|---|
| 生成 shim | 2780 个 `src/Crop_*.hx`（抽样 `src/Crop_1000_1.hx`：`@:keep` + `SymbolClass.bind(this,"Crop_1000_1","Crop_1000_1")`，头注带导出符号出处与消费点）+ `src/shim/SymbolClass.hx`（按需拉起侧） |
| 生成器 | `tools/gen_crop_stage_shims.py`（417 行，幂等只补差集） |
| 一致性门测试 | `test/CropStageLibrariesTest.hx`（733 行）+ `test/TestMain.hx` 接线 |
| 四件套注册 | 清单 892→3672 行、`libraries.xml` 894→3674 行（无 preload）、render-baseline 11807→**25625** 条（+13818 纯增量，0 删 0 改） |

验证矩阵全绿（implement-attempt-1-closing-1.log 与 verify 日志）：`haxe test.hxml`
**38738 通过 / 0 错**；`openfl build Project.xml html5` exit 0；json-facade、
test-stub/module-path 扫描、`scan_dyn_writes`（Crop_ 零命中）、`scan_cpp_typer`、
`swf_code_audit` 全过；T3 全量对拍 3670 资产绿（红 2＝已在 GateExemptions 登记的
farmui1_v_42/farmui2_v_44 裁决豁免，非本次引入）；T2 双闸注入自检精确红＋比对管道抽样
绿＋基线逐字节 diff（旧 11807 条零漂移）。审核 round 1
（review-impl-round-1-try-1.log）用 nc_data+assets 表独立重推族形（753 行/2817 类名/
2790 库/34 异常）并对全部库独立 dump，与测试钉死常量逐一相符、34 条异常成因逐个核实
（公共回退库/悬空 asset/损坏 swf/换名导出）——**驳回点自始至终只有成本协议一项，
代码零驳回点**。

## 二、卡在哪：20 分钟 CI 预算墙（两次实测撞墙，不是外推拍脑袋）

- 墙的本体：`.github/workflows/web.yml:26` web-build `timeout-minutes: 20`。该 job
  串行装下构建＋门禁：haxe 安装/缓存/资产同步 → `openfl build Project.xml html5` →
  `haxe test.hxml` → `bash tools/ci-gates.sh`（`web.yml:73`；实体 [2/3] 全量对拍
  **不短路、逐资产串行**，`tools/ci-gates.sh:71-75` 本轮核实）→ 上传产物。
- 两次 run 全部撞墙取消：run #516（b86f552）/ #523（349456d），标注 "The job has
  exceeded the maximum execution time of 20m0s"（review-impl 日志）；attempt 2 记的墙
  为 20m14s/20m16s，其中**构建步 11m01s、双闸全量 ≥8m13s 仍未跑完 [2/3]**（BLOCKED
  理由；停点解码的 CI 尾部确认取消点落在 [2/3] 全量对拍中）。web-smoke
  （`web.yml:86-87`，15m、`needs: web-build`）从未被触及。
- 对照：main 同 workflow 10m42s-12m31s（run #522/#515，review 日志）——20 分钟预算在
  892 资产的 main 上只剩 7-9 分钟余量；本分支 3672 资产（**4.1×**）、基线条目 2.2×。
- 外推（issue 要求的成本项，两路独立实测互证）：CI 边际率 0.14-0.39s/资产（#139 前后
  对照：门禁步 198-201s→311-498s，attempt 1 closing 日志）⇒ +2780 资产门禁步
  +6.9-18m；容器实测构建单项 21m01s-26m21s、T3 全量 ≈0.62s/资产（658 资产抽样
  6m49s）⇒ 3670 资产 ≈38m、T2 基线补采 68min。**合计 job 外推约 27-49 分钟
  （构建 11m01s ＋ 前置/自检 3-6m ＋ 门禁步 10-24m，T2 条目口径向上修正），
  对 20 分钟硬墙超 35%-145%。**
- 结构性而非偶发：两次 run 同点位死（墙差 ≤5s）；门禁成本随清单线性；issue 禁止自行
  改方案（无 preload、无懒注册、不动 `.github/`），清单本身就是 issue 的核心要求——
  **代码侧不存在任何能避开这堵墙的合法改动**。

## 三、为什么不是 RERUN、不是 FILE-FIX

- **RERUN**：墙在 main 的现存配置里，重跑不改它；implement `ci: true`
  （pipeline.yaml:138）＋ `required_checks: [web-build, web-smoke]`（:20），PR 无 CI 绿
  过不了审也合不了，重跑只会再产出同一份 BLOCKED（attempt 2 已把协议要求的实测数据
  给全），纯烧预算。
- **FILE-FIX**：语义前提是「base 在任务开始前已坏」——main 的 checks 全绿（CI
  10m42s-12m31s、preflight 过），不满足；坏的不是 base，是**预算与 issue 要求的
  不匹配**。修复落点 `.github/` 在本仓全部流水线写面之外（pipeline.yaml:36、
  chore.yaml:20、plan.yaml:11、spec.yaml:12、research.yaml:16 五份 protected 明列，
  diagnose.yaml:35/55 写面仅 docs/diagnosis/；另有阶段合同层硬编码只读），任何 agent
  修不了；且「调多大／或改门禁覆盖面／或缩清单」是开放裁决而非单点修复单。#150 先例
  （docs/diagnosis/issue-150.md §四）同款落点已确立：修复 spec 全在 agent 写面之外时
  落 NEEDS-OWNER。
- **NEEDS-OWNER**：双重预约在案——issue #181 正文（review-impl 日志引述）把实测
  不可接受项（点名「例如构建超时」）预约为「不要自己改方案……输出
  `BLOCKED: <实测数据>`，交所有者裁决」；`handbook/architecture/render-gate.md:183-185`
  写明 web-build 的 timeout 要给双闸全量对拍留余量、「资产清单长大会涨，**不够就调**」。

## 四、需要所有者做的事

1. **裁决 CI 预算**（落点 `.github/workflows/web.yml:26`，须直连 main）：
   - 推荐：web-build `timeout-minutes: 20 → ≥60`（实测下限 >20m、外推 27-49m；60 给
     1.2-2.2× 余量，首绿若贴近上限再取 90；GitHub job 上限 360m）。**注意这是稳态
     成本**：`web.yml:13` `on: push: branches: ["**"]`——#181 合并后 main 每次推送都按
     3672 资产跑，预算按稳态给，不是只给这张 PR。
   - 或裁决替代方案（改动更大/有取舍，非本诊断推荐）：门禁抽样/分片/拆独立 job（落点
     web.yml + `tools/ci-gates.sh` + handbook 的 #94 A 案口径，弱化全量对拍须同步裁决
     画面保真硬需求的表述）或缩减入库面（与 #181 全族要求冲突，等于改需求）。
   - 同源预算顺带审视（不阻塞）：`pipeline.yaml:65` compile suite `timeout: 10m` <
     干净容器全量构建实测（main 清单 12m10s、本分支清单 21m01s-26m21s）——至今靠
     agent 在自己轮内先构建、verify 走增量通过；重跑与合并后该惯例必须延续，否则新
     容器首次 verify 会撞 suite 超时。
2. **重启 #181**：timeout 落地后从 implement 重跑。分支 `task/issue-181@7b95a2c2` 即
   完整交付，重跑只欠 CI 绿＋复审：
   - 重跑的 implement 应把成本实测数据登记进交付说明（round 1 驳回点；数据已在
     attempt 2 收口消息与本报告）；timeout 既经所有者上调，「构建超时」即不再是
     BLOCKED 项。
   - 拉起时序无需先并 main：pull_request 的 workflow 定义取自 PR merge ref，PR 不改
     web.yml，main 上调后对这张 PR 直接生效。
   - 该 PR 2789 文件/68927 行远超 merge 上限（20000/250，pipeline.yaml:177-178）——
     按 issue 预期停人工合并位，CI 绿后由所有者审后合并。
   - web-smoke（15m）从未被触及，暂无证据要动；构建产物 ~45MB 在 artifact 限内。

## 五、（改进建议，非本任务可执行项）

issue 正文把「成本实测」放在完成标准里，但没要求动手前算：CI 门禁的资产边际率在 #139
已有先例数据（0.14-0.39s/资产），「+2780 资产 ⇒ 20 分钟必破」在 write-tests 阶段即可
算出——实际烧了两轮实现＋一轮审核（$14.59 / 2h57m）才撞上这堵可预测的墙。凡要求扩
清单 ≥N 资产的 issue，建议在计划/研究阶段先做 CI 门禁耗时外推、随 issue 给出预算
提示，把这类裁决前移到动手前。

（本次诊断仅新增本文件，未动任何其他文件；未提交、未推送，由编排器收口。/task-logs
未挂载（worker 未配 mount_logs 或目录已清理），日志证据以诊断 issue 正文摘要的摘录
为准——review-impl-round-1-try-1.log、implement-attempt-1-closing-1.log、attempt 2
的 BLOCKED 理由与停点解码；克隆侧本轮逐一核实：web.yml、pipeline.yaml 与
pipelines/ 五份、ci-gates.sh、render-gate.md、分支 diff 计数（清单/库/基线/shim）、
shim 样本头注、保险提交 stat。）

VERDICT: NEEDS-OWNER web-build 的 timeout-minutes: 20（.github/workflows/web.yml:26；.github/ 在五份流水线 protected＋diagnose 写面之外、合同层只读，agent 不可改）实测装不下 #181 要求的 4.1× 资产清单（run #516/#523 两次撞墙取消：构建步 11m01s＋双闸 ≥8m13s 未完，外推 job 需 27-49 分钟）——可否按 render-gate.md「不够就调」上调至 ≥60（或裁决改门禁覆盖面/缩入库面），随后从 implement 重跑 #181（代码侧已全绿，task/issue-181@7b95a2c2）？

---

# issue #181 第二次诊断（2026-12-06，诊断任务 issue-200）：review 要求的修复恰是 append-only 写面门禁止的——两道机器门互斥，任何 agent 树都过不了

- 诊断对象：同上（#181 全族生长档 shim）。本轮为 #194 诊断→所有者按其裁决升
  timeout（#197）后的 12h 重跑（04:58:08 起，从 implement on 141d8730），结束于
  budget.max_time：「would have continued with: implement: attempt 3, visit 3」。
  总耗 13h3m48s / $54.88（implement 6 轮 618 turns $45.52＋review-impl 271
  turns $9.36）。
- 结束方式：visit 3 attempt 2（ee4bbbc2）本地 verify 全绿，但 wait-CI 30m 未果
  （18:01:50「CI did not report a result within 30m0s」），budget 耗尽转
  needs-human。visit 3 的 review round 1 与 verify 并行启动（约 17:30）后被
  budget 一并杀停、**未出判定**——全部记录里 review 判定恰两次（visit 1
  approve 10:19:34、visit 2 reject 15:31:37；Usage 表 review-impl 恰 2 runs /
  1h9m0s＝16m30s＋52m30s 严丝合缝，容不下第三次）。停点解码所引的驳回文本是
  visit 3 的**开轮指令**（15:31:37 对 4ef86948 那次驳回的原文），不是对
  ee4bbbc2 的新判定。
- 结论先行：**这次不是成本墙，是合同层的门与门互斥。review-impl 唯一一次有记录
  的驳回（15:31:37）要求把 #199 已合入 main 的 `runner.addCase(new
  shim.DiagLogTest())` 注册块带进分支；而 implement 写面门（`append_only:
  ["test/**"]`＋`protect_since: write-tests`，.orchestrator/pipeline.yaml:134-135）
  对同一改动整单拒绝。agent 能 push 的每棵树要么被写面门毙（带注册，3 次），要么
  过门后撞 review 的驳回判据（不带注册：4ef86948 已被驳一次，ee4bbbc2 与之树
  全等、判据确定性同适用）——可行域为空。#181 交付物本身两轮 review 均判「全部
  正确」，卡死的不是工作是合同；修复落点 .orchestrator/（AlwaysProtected，任何
  流水线写面开不了），属 FILE-FIX 的「全部落点在写面之外」类。**

## 一、死锁的机械证明（git 逐提交核实；/task-logs 未挂载，日志证据=issue #200 正文摘要）

七棵树的 TestMain.hx 注册态与两道门的结果（`git show <sha>:test/TestMain.hx |
grep -n DiagLogTest`、`git diff --stat` 本轮逐一核实）：

| 提交 | #199 注册块 | 写面门（push 前拒） | review-impl |
|---|---|---|---|
| 141d8730 stage 入口（**人工**合并 7b95a2c2+main@#197，04:44 UTC，注记「TestMain 双注册并集」；并集=CropStage＋BagPlant(#141)＋DynAccess(#182)，#198/#199 于 04:54/04:57 才落 main、都晚于这次人工合并） | 无 | —（非 agent push） | — |
| 79acf01d visit1 a1 | 无（TestMain 与 stage 入口逐字节同） | 过 | **approve** 10:19:34；PR 开出、CI 19m10s 绿 |
| 69377b60 visit2 a1（同步合并 79acf01d＋main@a872164e，并集带入 main 侧块） | **有**（:891；即 review 要求的原文） | **整单驳回** 11:10:33 | 未跑到 |
| cfdd9de4 visit2 a2 | **有** | **整单驳回** 13:50:28 | 未跑到 |
| 4ef86948 visit2 a3 | 无（丢 main 注册） | 过；verify 绿 | **驳回** 15:31:37（唯一有记录的驳回） |
| 8d022dd8 visit3 a1 | **有**（照 review 要求恢复） | **整单驳回** 16:10:16 | 未跑到 |
| ee4bbbc2 visit3 a2（停止点） | 无（树与 4ef86948 **全等**，`git diff` 空） | 过；verify 绿 | **未出判定**（round 1 约 17:30 随 verify 并行启动，18:01:50 被 budget 杀停——任何记录无其 verdict；实际死因＝wait-CI 30m 未果＋budget 耗尽） |

写面门三次拒绝原文（History）：「rejected before any check ran … test/TestMain.hx
(modified; existing files are append-only)」。review 唯一一次有记录的驳回
（15:31:37，对 4ef86948）驳点唯一：「commit 4ef86948 deletes origin/main's
`runner.addCase(new shim.DiagLogTest());` registration — the 10-line block from
issue #184 / PR #199 … Required fix: restore the deleted 10-line registration
block — verified zero-risk … All #181 deliverables themselves are correct; only
this unrelated deletion blocks.」判据文字确定，ee4bbbc2 与 4ef86948 树全等
（`git diff 4ef86948 ee4bbbc2` 空，本轮核实）——同一判据钉死同一棵树，只是
budget 在 review 出判定前杀停，未及留下第二次驳回记录。

即：**review 要求的树＝被写面门毙过 3 次的并集树；写面门放行的树＝已被 review
驳过的树（4ef86948）或与之树全等的树（ee4bbbc2）。** ee4bbbc2 是 agent 被逼出的
「最优解」——树全等于已驳回的 4ef86948，收尾
消息自认「唯一需要的修复＝恢复 stage-entry 基线」：它已无合法着法。若机器采信其
done，squash 合并将静默摘掉 #184 的 DiagLogTest（`test/shim/DiagLogTest.hx` 在、
17 个 test 方法，本轮核实；`-main TestMain` 只编译可达用例，verify/CI 照样全绿）
——是 review 拦下的静默回归，review 没有错。

## 二、怎么走进死锁的

1. 12-05 03:01 run 1 的 write-tests 186a4cd6 定稿 test/**（TestMain 0 处
   DiagLog——#199 尚未存在）。本轮「earlier stages taken as passed」从 implement
   重启，append-only 保护随之锚在**本轮 stage 入口树（141d8730）**上，不是
   186a4cd6：4ef86948 的 TestMain 与 186a4cd6 差 BagPlant/DynAccess 两块（那两块
   是 04:44 人工并集从 main 侧带进 stage 入口的，186a4cd6 没有）却过门，而全部
   过门树（79acf01d/4ef86948/ee4bbbc2）的 TestMain 与 141d8730 逐字节相同
   （`git diff 141d8730 <sha> -- test/TestMain.hx` 全空，本轮核实）——只有
   stage 入口基线能同时解释过门与被拒。
2. 12-06 04:58 任务从 implement 重启（141d8730，人工合并 stage 入口；#199 于
   04:57 落 main、比人工合并晚 13 分钟，stage 入口里没有 DiagLog 注册）。visit 1
   一路全绿：79acf01d → review approve → PR → CI 19m10s 绿。**#181 全部交付物
   到此已完成并获批准。**
3. 10:19 sync：main 在窗口内前进两笔（9e7859cc/#198、a872164e/#199），#199 给
   main 的 test/TestMain.hx 加了 10 行注册块（:880）→ sync 冲突（History 记
   lessons 冲突为表象，TestMain 同需解并）。merge-base 随并入跳到 a872164e
   （本轮 `git merge-base` 核实；visit 1 审核时还是 3cb62124，注册块在 diff 里
   尚不存在——review 的驳回判据自此才可见）。
4. 此后约 8h 全烧在夹缝里：并集解×3（69377b60/cfdd9de4/8d022dd8）被写面门整单
   毙；弃注册解×2 过门——4ef86948 被 review 驳（15:31:37，唯一有记录的驳回），
   ee4bbbc2 与之树全等、同一判据确定性适用（review 被 budget 抢先杀停未及出
   判定）；模型 cheap→strong→strong2 亦无解——不是能力问题，是可行域为空。

## 三、根因：append_only 对「sync 带入他任务注册」零豁免

- 规则本体：`.orchestrator/pipeline.yaml:134-135`。设计意图正当（`prompts/
  write-tests.md:15-17`「implement 阶段 append_only 挡着它补这个」，#8/#56 防改
  定稿），但基线（本轮＝stage 入口树 141d8730，见 §二.1）**没为「main 在任务
  运行中给 test/** 加了新内容、sync 必须带入」留任何通道**。
- 人工在 141d8730 做过一次正确解（注记「TestMain 双注册并集」，该树后被编排器
  接受为本轮 stage 入口）；agent 对 #199 的新块复用同一解法（注册并集）三次全被
  机器毙——**这道门否决的正是它自己的 stage 入口所依据的人工先例**。
- review 侧无错：merge-base=origin/main（a872164e，本轮 `git merge-base` 核实），
  分支 diff 相对 main 就是删注册——squash 合并会把删除带进 main，#184 的 17 个
  测试方法静默消失。

## 四、次级墙两堵（同属所有者层，随同一张修复单一并裁决）

1. **wait-CI 窗 30m < job 实测**：#197 已把 web-build timeout 升到 60
   （`.github/workflows/web.yml:31` 本轮核实），编排器等待窗仍 30m（本仓 yaml 查
   无该旋钮——本轮 grep 核实，疑为引擎默认；review 旧默认 30m 同源，
   pipeline.yaml:157 注记）。实测带证：visit 1 CI 19m10s 绿（10:00:25-10:19:35）、
   visit 3 的 wait-CI 30m 到期无结果（17:31:50-18:01:50）；#194 外推 27-49m。job
   不再被 GitHub 杀、编排器却先放弃——每轮重跑约半概率白烧 30m＋一个 attempt。
2. **merge 保险丝必停人工**（非缺陷，预期终点）：PR 非豁免文件 2786 个（2781 src
   ＋3 tools＋libraries.xml＋assets 清单，本轮 `git diff --name-only` 计数）>>
   `max_changed_files: 250`，+69004/−19 行 >> 20000（本轮 `--stat` 核实；
   pipeline.yaml:177-178，exclude 仅 test/handbook）。全绿后按设计停人工合并
   位——第一份诊断 §四.2 已预期；届时分支 TestMain 已含并集，所有者直接合并即可。

## 五、为什么不是 RERUN

- **from implement（History 停点）**：机械死循环——review 的驳回与写面门的判据都
  是确定性的，唯一能过写面门的树就是被 review 驳的树（`git diff 4ef86948
  ee4bbbc2` 为空）。重跑＝再烧一轮预算复现同一夹缝，本轮后 8h/$40 即实证。
- **from write-tests（唯一可合法写 test/TestMain.hx 的阶段）**：两重不可验赌注——
  ① 其 prompt 写死「只写这个任务的测试」「只有 issue 改变了某个已有测试检查的行为
  时，才能改那个测试」：#181 不改 DiagLogTest 的行为，照 prompt 它无权动那 10 行；
  ② write-tests 的 verify 带 `{ suite: test, expect: fail }`（pipeline.yaml:99）：
  重启时实现已在，新测试无法红、不写新测试则该判据语义在引擎内部不可查。赌错＝
  再烧半天。且结构性缺陷留着，下一个「main 动了 test/**」的 sync 必再咬人
  （编排器常态合 main——#199 就是任务运行中合进来的）。

## 六、修复规格（fix issue 正文用；落点全部在 agent 写面之外）

**落点：`.orchestrator/pipeline.yaml`（append_only 语义），files: 唯一点名它。**
.orchestrator/ 是编排器 AlwaysProtected（repair.yaml 头注引 internal/pipeline/
project.go:25：任何流水线配置开不了；FILE-FIX 的写面对照会把本单自动落
needs-owner 递所有者）。语义要求三选一（均消除死锁，推荐 A）：

- **A（语义最小，推荐）**：写面门对 test/** 的 append-only 判据加「main 携带豁免」
  ——与 origin/main 当前内容一致的 hunk（纯 sync 并入）不算修改。等效于把
  141d8730 人工并集解合法化。
- **B**：sync 步骤遇 test/** 冲突由编排器按并集自解（注册块皆纯追加、无重叠行），
  把解完的树交 implement，agent 只处理其余冲突。与 141d8730 先例同构。
- **C（最窄，不推荐）**：per-file 豁免 test/TestMain.hx 允许携带 main 侧内容——
  只治本文件，下一个 test/** 既有文件冲突仍死。

**验收判据**：修复后，含 `runner.addCase(new shim.DiagLogTest());` 的
test/TestMain.hx 变更须过 implement 写面门；#181 从 implement 重跑后 review-impl
唯一驳回点消失（交付物两轮已判「全部正确，仅此一处无关删除」）。
**重启路径**：修复合入后从 implement 重跑（分支 head ee4bbbc2；首个动作＝把
#199 注册块带回，修复后的门应放行）；预期终点＝全绿后停人工合并位（§四.2）。
**同单一并裁决（非阻塞）**：wait-CI 窗 30m 与 web.yml 已升的 60m 对齐；handbook
描述该门的行（frame-scripts.md:98、test-tree-gates.md:9、assets.md:28）随所选
语义补一句——handbook 在 repair 写面内，可另开 repair 单跟进，不入本 files:。

（本次诊断为第二节的重写重提：首轮被 review-diagnosis 以「断言了 History 里不
存在的 review 驳回」驳回，本版只改 review 点名的该处误差与基线树归属等精度项，
其余经 review 核实为真的结论未动；第一节历史诊断未动。未提交未推送，由编排器
收口。/task-logs 未挂载，日志证据以诊断 issue #200 正文摘要为准——History/
时间线/停点解码、review-impl 唯一一次驳回原文（15:31:37）、写面门三次拒绝原文、
visit3 attempt2 收尾消息；克隆侧本轮逐一核实：七提交 TestMain.hx 注册态
（69377b60/cfdd9de4/8d022dd8 有、在 :891，其余无；origin/main 在 :880）、
`git diff 4ef86948 ee4bbbc2` 空、全部过门树 TestMain 与 141d8730 逐字节同、
merge-base(4ef86948, main)=a872164e 而 merge-base(79acf01d, main)=3cb62124、
186a4cd6 零 DiagLog、141d8730 人工合并注记与并集内容（BagPlant/DynAccess 自
main 侧）、pipeline.yaml:20/:65/:99/:134-135/:138/:157/:177-178、repair.yaml 头注
（.orchestrator/ AlwaysProtected，FILE-FIX 写面对照自动落 needs-owner）、
prompts/write-tests.md:15-17、web.yml:31、test.hxml:27、test/shim/DiagLogTest.hx
17 方法、PR 非豁免文件 2786、diff 总量 2790 文件/+69004/−19。）

VERDICT: FILE-FIX pipeline:repair files: .orchestrator/pipeline.yaml

---

# issue #181 第三次诊断（2026-12-08，诊断任务 issue-208）：交付全绿，死在编排器 merge 阶段自家活动——2795 文件 PR 的文件统计负载超引擎错误上限（TMPRL1103），连设计中的「停人工合并位」都没走到

- 诊断对象：同前两节（#181 全族生长档 shim）。本轮为 #200 判 FILE-FIX → #202 →
  #206（`.orchestrator/pipeline.yaml` +6 行纯插入窄门，2026-12-08 13:58:44 UTC
  合入 main，`git show 6506cc78 --stat` 本轮核实）之后的重跑：14:03:50 从
  implement on ee4bbbc2 起跑（#208 正文 History），与合入仅隔 5 分钟——死锁已解、
  窄门放行后的「只剩 CI＋合并」轮。
- 计数说明：本文按本文件既有编号记第三次诊断 issue；#208 正文按机器动作计数标
  「第二次诊断」——此前唯一已执行机器动作是 #200 的 FILE-FIX（#194 判
  NEEDS-OWNER 只问不消耗）。
- 结束方式：**stage merge**——第一步要读 PR 全量改动文件集的活动即死（#208 正文
  「为什么结束」原文）：activity error (type: PRFileStats, scheduledEventID: 299,
  startedEventID: 300, identity: 1@843c26c1ffdd@): [TMPRL1103] Attempted to
  upload payloads with size that exceeded the error limit. (type:
  payloadSizeError, retryable: true)。
- 结论先行：**任务侧没有任何未竟工作，也没有任何 agent 可修的东西**。本轮
  implement×2、review-impl round 1 approve×2、wait CI×2 全绿，sync 后与 main up
  to date；GitHub 侧 PR #192 open、mergeable clean、三检查全 success（本轮 API
  实查）。死点在编排器引擎自家：PRFileStats 活动传 2795 个文件的统计负载，超
  引擎后端错误负载上限（TMPRL 系错误码族）。而这张 PR 按保险丝（250 文件/
  20000 行，豁免 test/handbook）**设计终点本来就是停人工合并位**
  （pipeline.yaml:172-174 注释「超出范围的 PR 留着并说明原因，不强行合并」
  「超限只是停下等人工合并，不烧模型轮次」；#194 §四.2 与 #200 §四.2 已两次
  预告）——引擎崩溃只是把「设计好的干净停」变成错误形态的 needs-human，多烧
  了本轮诊断。

## 一、本轮跑到哪（#208 正文 History/Timeline + GitHub API 实查）

| 步骤 | 结果（来源） |
|---|---|
| implement visit 1 → c0ede1e2（14:30:30 passed） | 3 文件 +504：test/TestMain.hx +30（:891 带回 #200 判据要求的 DiagLogTest 注册块、:911 增 BootRetryModelTest 注册——窄门 #206 放行）＋ src/shim/BootRetryModel.hx、test/shim/BootRetryModelTest.hx（#203 的 main 侧内容，分支基线早于 #203、随注册并集一并带入，与 main 现内容逐字节一致——`git diff c0ede1e2 origin/main -- <两文件>` 空，故不出现在 PR diff） |
| review-impl round 1 | approved（History） |
| open PR | exists：**PR #192**，2026-12-05 08:20:12Z 由首轮开出（API created_at） |
| wait CI | passed 13m47s（History） |
| sync（15:07:08） | conflict：handbook/lessons/index.md——main 窗口内前进（#203/#204/#205） |
| implement visit 2 → b704d57a（19:20:51 passed） | `Merge: c0ede1e2 6506cc78`（本轮核实）：并入 main 侧全部内容＋lessons 冲突并集解 |
| review-impl round 1 | approved（History） |
| wait CI | passed 1m4s；head b704d57a 三检查全 success：audit 19:20:52→19:21:04、web-build 19:20:49→20:02:51（**42m02s**）、web-smoke 20:02:54→20:05:07（check-run 起止时刻本轮 API 实查） |
| sync（20:05:43） | up to date（PR base=main@6506cc78＝当前 main tip，API 实查） |
| **merge** | **PRFileStats TMPRL1103 payloadSizeError——任务以此收 needs-human** |

## 二、死点机械分析：PRFileStats 在这张 PR 上必死、重跑必复现

- 体量三源一致：PR #192 changed_files=2795、+69129/−74（GitHub API）＝本地
  `git diff --stat origin/main...origin/task/issue-181`（2795 files, 69129(+),
  74(-)）。文件名清单裸 50,289 字节（`--name-only | wc -c` 实测）。
- merge 阶段要按 pipeline.yaml:183-184 的上限（20000 行/250 文件）先算全量统计，
  PRFileStats 的天然数据源是 GitHub PR files 列表：实测每 100 条一页 186,446
  字节、98/100 条带 patch 字段 ⇒ 全量 2795 条约 **5.2MB**；即便只传路径＋增删
  计数也是数百 KB 量级。无论引擎取哪种口径，负载随文件数线性、由 PR 本身决定
  ——错误标 retryable: true，但重试不改变负载大小，重跑确定性复现（与 #194
  §二「两次 run 同点位死」同构：结构性、非瞬态）。
- 引擎不在此仓：`.orchestrator/` 仅配置（agent.Dockerfile、pipeline.yaml、
  pipelines/、prompts/，本轮 ls 实查，无任何引擎代码），PRFileStats 的实现在
  编排器引擎里（repair.yaml:7 注明 AlwaysProtected 引引擎仓路径
  internal/pipeline/project.go:25）——本仓任何流水线写面都开不了，FILE-FIX
  无处落（#200 §六 同款结论）。

## 三、按设计本该停在哪（前两节已两次预告的终点）

- 本 PR 非豁免口径 **2791 文件 / +68201 行**（本地 `git diff` 带 exclude 实算）
  ＝保险丝（250/20000）的 **11.2× / 3.4×**——保险丝设计为「停下等人工合并，
  不烧模型轮次」，自动合并自始不在计划内。
- #194 §四.2 与 #200 §四.2 均已预告：全绿后停人工合并位，「届时分支 TestMain
  已含并集，所有者直接合并即可」。#200 警告的 squash 陷阱（ee4bbbc2 缺注册、
  squash 会静默摘掉 #184 测试）对当前 head 不成立：b704d57a:891 已含注册块
  （本轮核实）。**交付物已处于预期终态，缺的只是编排器永远无权执行的那个
  动作：人工合并。**

## 四、为什么不是 RERUN、不是 FILE-FIX

- RERUN：同一张 PR、同一文件数、同一负载——merge 阶段确定性复现 TMPRL1103，
  只会再烧一轮 6 小时级运行费复现同一错误（本轮实测 6h3m34s / $46.36，#208
  正文 Usage）。且 #208 正文标「第二次诊断」——本轮按规矩只问不动。
- FILE-FIX：修复落点在引擎仓（本仓外、.orchestrator/ AlwaysProtected），FILE-FIX
  的写面对照会自动落 needs-owner（#200 §六）；且 FILE-FIX 每任务只执行一次，
  配额已耗在 #202 上（#208 正文「第二次诊断」节）。
- NEEDS-OWNER：#181 的设计终点（人工合并）只能由所有者执行；引擎侧修复只能由
  引擎维护方执行。双归所有者。

## 五、给所有者的合并前清单（全部本轮已验，可直接手合 PR #192）

- PR #192（https://github.com/ximo163/openfl-farm/pull/192）：open、
  mergeable=True、mergeable_state=clean、base=main@6506cc78（当前 main tip）——
  与 sync「up to date」一致，合并前无需再并 main。
- 检查（head b704d57a）：audit / web-build / web-smoke 全 success。web-build
  实跑 42m02s，落在 #197 裁定的 60 分钟内（余约 30%）——#194 §四.1 的稳态
  提醒合并后依然成立（web.yml:13 `on: push: ["**"]`，main 每次推送按 3672
  资产跑）。
- #200 判据要求的注册并集在位：b704d57a:test/TestMain.hx:891（DiagLogTest）、
  :911（BootRetryModelTest），squash 不会丢任何 main 侧注册；#181 自身交付物
  两轮 review 均判「全部正确」（#194 §一、#200 §一）。
- 合并方式按保险丝设计为 squash（pipeline.yaml:177）——保险丝超限只是拒绝
  编排器自动合并，不阻碍人工合并（设计注释原文）。
- 随 PR 一并落 main 的还有本轮两条 lessons（b704d57a:handbook/lessons/index.md
  :3234 obj 缓存双写、:3265 boot-stall flake 证据链）；#207（repair）另行同步
  handbook 三处旧文，不依赖本 PR。
- 合并后按 #181 issue 归属做真机验收（android CI APK，非白萝卜作物在地可见）。

## 六、引擎侧可选修复（不阻塞 #181，防未来同形假红）

未来任何 ≥250 文件的 PR（牧场模块、任何族级 shim 登记——本仓方法论决定了
这种 PR 会再来）都会在 merge 阶段确定性撞同一堵墙：保险丝本想让它们「干净停
人工合并位」，现状是 PRFileStats 先死、以 needs-human 假红形态结束＋烧一轮
诊断。建议引擎侧给 PRFileStats 加分页/截断/超限时只传计数不传明细；落点
internal/pipeline/（引擎仓），.orchestrator/ 侧现无旋钮（本轮 grep 无相关
配置项）。同族次级项：wait-CI 等待窗 30m < 本 PR CI 实测 42m——若 review 先于
CI 完成，窗口会先到期（#200 §四.1 已记；本轮查 open issues 无工单）。

（本次诊断仅在本文件追加第三节；未动任何其他文件；未提交未推送，由编排器
收口。/task-logs 未挂载（worker 未配置或已清理），日志证据＝#208 正文摘要
（History/Timeline/结束原因原文）；克隆与 GitHub API 侧本轮逐一实查：分支
diff 计数（2795/+69129/−74、非豁免 2791/+68201、文件名 50,289 字节）、PR #192
状态与三检查起止时刻、files 列表每页 186,446 字节/98 带 patch、c0ede1e2 与
b704d57a 两笔提交结构（stat/合并双亲/首父 diff）、TestMain :891/:911、
BootRetryModel 两文件与 main 逐字节一致、pipeline.yaml:172-184、repair.yaml:7、
#206 合入时刻与重跑起点仅隔 5 分钟、分支版 lessons 2026-12-08 两条、open issues
清单（#207 在册；boot-stall/wait-CI/PRFileStats 无工单）。）

UNVERIFIED: 编排器引擎内部——PRFileStats 活动的实现、负载构成与 TMPRL1103 所指错误负载上限的具体数值 | 引擎代码不在本仓库（.orchestrator/ 仅配置，repair.yaml:7 指向引擎仓 internal/pipeline/）、/task-logs 未挂载；只能凭 #208 正文错误原文＋GitHub 侧体量实测定性

UNVERIFIED: 合并 #192 后 main 的稳态 CI 时长与真机表现 | 容器无浏览器/无旧后端/无 Android SDK；b704d57a 上 web-build 42m02s 是 PR merge ref 实测，main 合入后首推需 GitHub 侧观察；真机验收归 #181 原有安排

FOLLOW-UP: boot-stall 场景启动卡死 flake（14+ 次场景运行遇 2 次：CmdLoadFile 已发起 farmui_full_v_40.swf 但 zip 请求未发、muls 冻结 20，安静串行也复现） | 证据链在 PR #192 的分支版 handbook/lessons/index.md:3265（合并后才落 main）；任务报告要求独立修复 issue，本轮查 open issues 未见工单

FOLLOW-UP: 编排器 merge 阶段 PRFileStats 对大 PR 负载超限（TMPRL1103） | 未来 ≥250 文件 PR（牧场模块、族级 shim）将确定性以 needs-human 假红死在 merge 而非设计中的干净停人工位；修复落点在引擎仓 internal/pipeline/（分页/截断），本仓无旋钮

FOLLOW-UP: wait-CI 等待窗 30m 与 web.yml 已升的 60m/实测 42m 不对齐 | #200 §四.1 与 #208 正文 FOLLOW-UP 节均已录、裁决随修复单走 repair 写面，open issues 未见工单

VERDICT: NEEDS-OWNER PR #192（task/issue-181@b704d57a，2795 文件/+69129，三检查全绿、mergeable clean、注册并集在 TestMain:891）按保险丝本就该停你手合，但编排器 merge 阶段 PRFileStats 读它时超引擎错误负载上限（TMPRL1103，确定性、重跑必复现）——请人工合并 #192 完成 #181，并裁决是否在引擎侧修 PRFileStats（分页/截断）让未来超限 PR 干净停人工位？
