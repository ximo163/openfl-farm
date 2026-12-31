# 自动测试（模拟器上由模型操作游戏）

每晚自动跑一轮：在 Android 模拟器上装 main 的安装包，由模型像玩家一样玩，
发现问题后再由另一个模型核实，成立的提成 issue（标签 `source:test`）。它和开发流水线只通过 issue 交接。

什么时候开始（都在 `.github/workflows/auto-test.yml`）：

- 定时：北京时间 02:17。GitHub 的定时会丢，也会晚很多：2026-12-30 没有触发，12-31 晚了 5 个多小时。
- 备用：02:00–08:00 之间，main 的安卓包构建成功后。
- 两条一晚合计最多一轮。都没赶上时手动运行 `auto-test`。

任务 agent 一般不需要动这里。**拿到带 `source:test` 的 issue 时**：现象有截图为证，但「原因」一节可能是推断，
先核实再改。

## 开关（仓库变量，由所有者定）

| 变量 | 取值 |
|---|---|
| `AUTO_TEST` | `on` 才会每天自动跑；从上一轮成功的测试以来游戏没有变化时跳过 |
| `FILE_ISSUES` | `off` 只在结果里写明；`open` 提 issue 但不标 `agent:ready`；`ready` 提了就开工。每轮最多 3 条 |

手动发起：`gh workflow run agent-testers.yml --ref main`。常用参数：`focus=B,D` 指定功能区；
`brief=none` 不用模型，只跑反复开关和随机点击；`monkey_minutes=0` 两者都不跑。
测别的分支用 `--ref <分支>`，不要用 `ref` 参数（`source_repo` 为空时它不起作用）。

## 一轮的步骤

1. `scripts/farm_brief.py` 生成本轮范围：轮到哪些功能区、最近合并的改动、还没修的单。
2. 测试模型照 `briefs/farm.md` 操作，自己安排场景，手法见 `briefs/methods.md`。
3. 不用模型的检查：`boot.py` 启动录像、`repeat.py` 反复开关窗口并量内存和快慢、`monkey.py` 随机点击。
4. 核实模型照 `briefs/judge.md` 逐条查图、查日志、查代码，写出 `judge/issues.json`。
5. `scripts/file_findings.py` 按 `FILE_ISSUES` 提 issue。结果加密后上传，保留 14 天。

## 改功能时要顺手更新的

| 情况 | 改哪里 |
|---|---|
| 新增或改变玩家看得到的功能 | `briefs/farm/features.md` 对应一节，只写应有的表现 |
| 某个现象核实过不是问题 | `briefs/farm/not-bugs.md`，写清现象、理由、依据 |
| 新增会反复打开的窗口，或有意改变动画时长 | `briefs/farm/loops.json` |

这些文件由人（或 Claude 的手工 PR）改。流水线任务写不到 `briefs/`，需要改时写进 PR 说明的范围外事项。

## 不能破坏的约定

- 测试靠游戏自己的诊断日志判断点中了什么、有没有崩溃：`[gesture] click …chain=`、`[crash]`、
  `[session] start`、`bootRetry disarmed scene ready` 这几行的格式不能随意改（见 [diag-log.md](diag-log.md)）。
  要改就同时改 `scripts/android/farm_log.py` 和 `boot.py`。
- 「变慢」「内存一直涨」由 `scripts/android/perf.py` 的固定规则判定，不靠模型感觉。模拟器的绝对快慢不代表真机。
