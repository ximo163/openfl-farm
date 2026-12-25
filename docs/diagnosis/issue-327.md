# 诊断 issue-327（第二次）：rerun 真把工做完了——实现已推上分支（aac6835c，全套 69678 断言仅剩 1 红），但 write-tests 自己提交的验收测试经类型闭包打破了 approved 的 ModuleShopTest:41（implement 写面无忠实解，四轮独立会话同判 NEEDS-TESTS）；终局停机是编排器 attempt-2 拿陈旧入口基线把自己的推送判成「agent 运行期间被推」三连自锁

> 本文件覆盖第一次诊断（其全文存于 main `3c733435`；那轮判 rerun，机器已执行——就是本报告诊断的这轮重跑）。

## 结论先行

- **第一次诊断的 rerun 不是空转**：这轮把 #327 的两个缺陷真做完了。write-tests 产出 0fa62ccb（BuySeedWindowContentTest 273 行 + DeviceFontHeiTest 218 行，review-tests round 1 批准）；implement attempt 1 的首个会话（08:48–08:56 UTC，51 turns，$1.31）实现两缺陷并被自己的 push 阶段推上分支——**aac6835c**（GetCropID.hx cropTime 按 legacy GetCropID.as:725-737 补全 + DeviceFontMetrics.hx `case "SimHei" | "黑体"` 登记 + DeviceFontLink.hx，3 文件 +28/−9）。全套 69678 断言仅剩 1 红。
- **剩下的这 1 红是结构性死墙**：`ModuleShopTest.hx:41 Assert.isNull(shop._shopCtrl)` 是 #29 壳时代的 approved 测试，前提「eval 上 getClass 恒 null」被**本单 write-tests 自己提交的 BuySeedWindowContentTest** 打破——后者必须引用真类 BuySeedWindow（:55 `@:access`、:122 `fakeWindowWith():BuySeedWindow`、类头自述「是真实现不是复刻」），经 `_parent:ShopView`（BuySeedWindow.hx:58＝legacy BuySeedWindow.as:44 逐字）→ `m_controller:ShopController`（ShopView.hx:89＝legacy ShopView.as:55 逐字）的类型闭包把 ShopController 拉进 eval 单编译图，`Utils.getClass`（ModuleShop.hx:53）非 null、`onModuleLoadSuccess`（legacy ModuleShop.as:45-54）照原版构造 ctrl，:41 必红。铁证：**0fa62ccb（实现未动一行）verify 即红同一条**（write-tests-attempt-1-verify-try-1.log:4946-4948）。implement 写面对 test/** append-only（00269/00401 input）、类型链 legacy 逐字、给 getClass 加 eval 特判＝测试特判且毁 html5 生产同一调用——**四轮独立会话同判 NEEDS-TESTS**（00350 summary + attempt-2 三条收尾）。
- **两道本该拦住它的门都没响**：write-tests 收尾自相矛盾（一边声明「EXIT=1 按本阶段要求 FAIL——新测试红、既有测试绿」，一边承认「临时实现实验里它同样是这唯一一红」；极性还预测反了——「implement 把 ShopController 拉进产物→自然转绿」，拉进图恰恰使 :41 转红）；verify 门 `expectFail:true + junit:null`（00233 input）退化为退出码判定——#373 交付的 junit 报告器基建（ed129c8f，09:42 +0800 合流，早于本轮起跑 7 小时）在 `.orchestrator/pipeline.yaml` 的 owner 侧接线仍未落地（pipeline.yaml:80 自注），run 首行警告照响。
- **终局停机面与任务本体无关**：attempt-2 的重启机器以为 attempt-1 的工没推（prompt 自述 e6368648 "attempt-N recovery, not pushed"），把它在陈旧入口基线 0fa62ccb 上重做成本地提交（树与 aac6835c 逐 blob 相同），push 守卫随即把**编排器自己 08:56:49 推的 aac6835c** 当「agent 运行期间被外推」拒绝——三条 try（26m8s/21m25s/18m51s，各重新判出同一 NEEDS-TESTS）同文报错三连（16:06:58/16:29:08/16:48:55）→ phaseFailure 耗尽 → needs-human。implement 配置里的自愈出口 `onExhausted:"write-tests"`——恰好是这堵墙需要的裁决路由——没机会触发。
- **第二次诊断按规则只问**：解锁动作全在 owner 面——按 ShopModelTest 先例（shop.md:132-136，NEEDS-TESTS→write-tests 轮改 approved 测试期望）以 from:write-tests 恢复，让 write-tests 轮三选一改钉 :41。

## 任务被要求做什么

#327（owner 真机反馈）：种子详情窗名称下半截被裁（度量表缺「黑体」）+ 缺「季作物/成熟时间」（GetCropID.cropTime 空壳）。main 现状逐行核实：`src/common/GetCropID.hx:679-681` 仍 `// stub 返回 ""`；`src/shim/DeviceFontMetrics.hx:78` 仅 `case "SimHei"` 无「黑体」族名。两缺陷在分支 aac6835c 均已按 legacy 出处补全（本报告逐行对照过 legacy GetCropID.as:725-737 与 farmui_full_v_40/swf.xml 引用注释）。

## 这轮重跑实际发生了什么（UTC；git 与 /task-logs 活动记录核实）

| 时刻 | 事件 | 证据 |
|---|---|---|
| 08:00:03 | run 起（probe ok；preflight 于 main 绿；**junit 基线警告照响**） | History 首行 16:00:01 CST |
| 08:01:26–08:41:35 | write-tests a1 → **0fa62ccb**（test 3 文件 +502） | 00209 |
| 08:41:43 | verify **passed**——suite exit 1，**:41 已红**，但 `expectFail:true + junit:null` 退出码回落判过 | 00233 input；verify log :4946-4948 |
| 08:48:16 | review-tests round 1 批准（唯一一次提到 :41 是转抄 followup） | 00251；review log |
| 08:48:19–08:56:54 | implement a1 会话 1：51 turns、$1.31、noChanges:false，**做完实现**，死于 429；push 阶段 08:56:49 推 **aac6835c** | 00269 output（commitSha、limitHit:true） |
| 09:00:04 | 续接会话 d17515ea；编排器暂停窗 09:00–15:02 | 00303-00338 |
| 15:02:30–15:38:51 | 续接会话：75 turns、$4.51、noChanges:true → **NEEDS-TESTS 收尾** | 00350（closingParsed:true） |
| 15:38:53 | verify @aac6835c：**69678 断言仅 :41 一红**（"expected null but it is module.shop.ShopController"）→ a1 failed；review-impl 同刻作废 | 00376/00377 |
| 15:40:15–16:48:55 | attempt 2（00401）三 try：容器重建 0fa62ccb+本地 recovery e6368648（树=blob 级同于 aac6835c）；各跑全量会话再判 NEEDS-TESTS；push 守卫**三连同文拒绝**（"it is at aac6835c now, the agent started from 0fa62ccb"） | 00401 try-1/2/3 error 全同；try-1 log 首 command `git show e6368648` |
| 16:48:58–16:49 | CleanupVolumes → CreateDiagnosisIssue **#389（second:true）** → SetStatus needs-human（stop aac6835c） | 00407/00413/00425 |

## 根因

### 第一层（实质墙）：approved 的 :41 前提被本单自己的验收测试结构性打破

:41 的前提注释自述（ModuleShopTest.hx:19-25）：「openfl 不执行外部 swf 的 AS3（probe 验证 eval 上 hasDefinition 恒 false → getClass null）……这是后续『功能 swf 翻译』批次的接入点」。shop.md「拉起链与 DCE 锚」早已写明边界：「eval 无锚（表本身 `#if !eval`）：ModuleShopTest:41 以 getClass 恒 null 为前提，**别把锚弄进 eval**」（SymbolClass.hx:75-76 `#if !eval`、:190/:202 注释同义）。锚表堵住了，但**类型闭包是第二条路**：BuySeedWindowContentTest 同包引用真类即把 ShopController 编进 eval 图——write-tests 踩的正是这条，且 0fa62ccb 的 verify 红先于任何实现存在。implement 侧无忠实解三重钉死：test/** 对该阶段 append-only；类型链是 legacy 逐字翻译（改字段＝偏离 1:1）；eval 特判 getClass 破坏 html5 生产同一条拉起链。

### 第二层：两道门都没拦

write-tests 收尾两处自相矛盾（引文见「结论先行」第 3 条）说明它**看见了**（followup 里写「本组即触发」）却判成不阻塞；verify 门因 junit 接线未落地只能看退出码——「新测试按设计红」与「既有测试被搞红」在 exit 1 里不可分；review-tests 逐条核了新测试的红绿分布后照单批准。

### 第三层（停机面）：陈旧入口基线自锁，无并发版

attempt-2 prompt 写着前次工「not pushed」并令其从 e6368648 起步（挂在 0fa62ccb 上），但 00269 的 push 阶段 08:56:49 已把同一棵树推成 aac6835c——编排器一只手推的，另一只手当外推拒掉。三条 try 复用同一陈旧 input，错误逐字相同，attempts 预算 4 只烧到 2，`onExhausted:"write-tests"` 的设计路由被 phaseFailure 短路。与 issue-325 第三诊断的「陈旧入口基线判全区间」同族（那边是并发双执行版）；本例证明**不需要并发**——限流续接路径的 mid-stage 推送就足以让 attempt-N 自锁。

### 第四层：这堵墙的裁决面是 write-tests，流水线自己已两处写明

先例：ShopModelTest 自相矛盾按 NEEDS-TESTS 报告在 write-tests 轮改期望（shop.md:132-136）；配置：implement 的 `onExhausted:"write-tests"`（00401 stage input）。四轮会话共识的三个改法：:41 改钉反射成功分支（eval 实证构造干净）/ 删 isNull 行保留壳语义与 null 控制器不崩面（另一方法 onNetRequestStopped 不受影响）/ 换控制器确实不在 eval 图的姊妹模块（ModuleWarehouse/ModuleWater/ModuleDecorate 现均绿）钉反射失败分支。

## 怎么办

1. **owner 一次动作解锁**：按 first-diagnosis 时 owner 已演示过的机制（去 status:needs-human、挂 from:write-tests——首次该操作死于 BranchHead「无分支」，现在分支在 aac6835c，前置可过）恢复 #327；write-tests 轮按第四层三选一改 :41。
2. **恢复后的剩余面**：aac6835c 的实现从未过 review-impl（同刻作废）、CLAUDE.md 机械自检从未对这份 diff 跑过（429 先杀）——新 cropTime 里 `Reflect.field(_loc2_, "cropGrow")` 是 Dynamic 裸读，dyn-access 门登记分流、scan_dyn_writes/cpp-typer、handbook 度量表与 cropTime 页、issue 第 2 条普查账，全归该轮 implement+review-impl。
3. **顺手的 owner 面卫生（不阻塞）**：junit 基线接线落地（#373 基建已在 main）；本例「无并发版陈旧基线自锁」并入 #324/#325 诊断 + orchestrator issue #795 已递达的根修裁决面。

## 为什么是 NEEDS-OWNER（其余三种为什么不适用）

- **不是 RERUN**：第二次诊断按规则只问；实质上 attempt-2 三 try 已免费实证 rerun 只会第五次重判同一堵墙——实现侧四轮一致 NEEDS-TESTS，机器动作解锁不了 test/** 写面。
- **不是 FILE-FIX**：修改点 test/** 归 write-tests 阶段写面（本任务流水线开不进去）；停机机理落点 `.orchestrator/`（AlwaysProtected，任何修复 issue 点名它只会自动落 needs-owner 绕一圈——issue-324 诊断 :57 已成文）。
- **不是 FILE-OPT**：junit 接线与陈旧基线族均已递达 owner（#373 自述接线归 owner 手工；issue-325 第三诊断已并入 #795 根修面）——另立案只增噪音，证据并入本报告。

## UNVERIFIED

- attempt-2 三个被弃工作卷的逐文件终态不可读（push 守卫拒绝即弃）；「无内容损失」由 aac6835c 逐 blob 持有同树实现 + 三条收尾同判 NEEDS-TESTS 侧证，非逐文件核验。
- push 守卫「the agent started from 0fa62ccb」的内部账目字段（00401 input 的 startFrom 为空串）不可直读——引擎源不在仓内；行为由三条同文错误 + 容器 git 实况（recovery 前像 blob b497fb6d＝0fa62ccb＝main，后像 7a70b9ca＝aac6835c）钉死。
- from:write-tests 恢复后 write-tests 阶段的 expect:fail 判定形态：实现已在分支、:41 修好后全套绿，若重入仍按 expectFail 判退出码会反绿为红——编排器重入语义无文档可查，owner 恢复时自会面对。
- aac6835c 能否过机械自检/review-impl/CI 画面比对（从未跑过，归恢复后的轮次与 CI）。
- GitHub #327 当前标签面与 #389 之外的 issue 状态：容器无网络，以任务正文与 git/日志为准。

## FOLLOW-UP（不阻塞）

- **junit 基线接线**（`.orchestrator/pipeline.yaml`，owner 手工）：本轮是这条缺口最贵的一次实害——结构性冲突测试树穿过 write-tests verify 与 review-tests，烧掉四轮 implement 会话（run 记账 $11.30，attempt-2 三 try 共 66 分钟未入 Usage 表）。证据并入既有根修面，不另立案。
- **陈旧入口基线族新证据**：无需并发的自锁实例（限流续接路径 mid-stage 推送 → attempt-N restart 拿旧基线判「被外推」三连拒绝，preempt onExhausted 自愈环）——并入 #324/#325 诊断 + orchestrator issue #795 递达的根修裁决面。
- 四壳测试同前提腐蚀、字体名普查账：run 自己的收尾 FOLLOW-UP 节已登记，恢复后的 write-tests/implement 轮承接，不另立案。

{"status":"done","unverified":[{"surface":"attempt-2 三个被弃工作卷的逐文件终态","reason":"push 守卫拒绝即弃，无终态检查记录；无损失由 aac6835c 同树持有 + 三条收尾同判 NEEDS-TESTS 侧证"},{"surface":"编排器 push 守卫内部账目与 from:write-tests 重入语义","reason":"引擎源不在仓内、无编排器文档可查；行为由日志与容器 git 实况钉死"},{"surface":"GitHub issue/标签面实时状态","reason":"容器无网络"},{"surface":"aac6835c 过机械自检/review-impl/CI 的能力","reason":"从未跑过（429 先杀、review-impl 同刻作废），归恢复后的轮次与 CI"}],"followups":[{"title":"junit 基线接线仍未落地（owner 手工面）","detail":"#373 基建在 main，.orchestrator/pipeline.yaml 接线未做；本轮实害：冲突测试树穿两道门烧四轮 implement 会话——并入既有根修面"},{"title":"陈旧入口基线族：无并发版自锁实例","detail":"限流续接 mid-stage 推送使 attempt-2 拿旧基线三连拒推、preempt onExhausted:write-tests 自愈环——并入 #324/#325 诊断与 orchestrator issue #795"}]}

```json
{"verdict":"needs-owner","question":"批准按 ShopModelTest 先例（shop.md:132-136）以 from:write-tests 恢复 #327（分支 aac6835c 已含两缺陷实现、仅 ModuleShopTest:41 被本单验收测试的类型闭包结构性搞红且 implement 无忠实解，BranchHead 现可过），由 write-tests 轮三选一改钉 :41（改钉反射成功分支/删 isNull 行/换姊妹模块钉反射失败分支）后走完 review→implement→merge 吗？"}
```
