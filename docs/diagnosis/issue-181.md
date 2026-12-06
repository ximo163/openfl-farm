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
