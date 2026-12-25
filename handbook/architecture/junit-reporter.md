# junit XML 测试报告器（issue #356）

`haxe test.hxml` 跑完在仓库根落 `test-report.xml`（junit XML，已入 .gitignore
——它是编排器 junit baseline 的输入，不是仓内基线，勿入库）。原版没有对应物
（测试基建件，出处 issue #356）。动 TestMain 收尾段、tools/tools/Junit*.hx，
或报告内容/形态要变时先读本页。

## 为什么存在

编排器 write-tests 阶段的 `{ suite: test, expect: fail }` 判定需要 junit XML
做**逐测试**红形态判定——「哪条新测试红了」。本仓此前没有报告器，expect:fail
一直回落整包退出码（机器只看红/绿，看不到红的是哪条），#244/#250 的
junit+baseline 逐测试判定机制在本仓从未生效（每次任务 History 首行的
「no junit baseline」告警即此）。yaml 侧接线（`.orchestrator/pipeline.yaml` 给
test suite 配 `junit:` 路径 + `preflight:`）是保护路径、流水线写不进，**由
所有者/Claude 手工 PR 落地**——本仓交付的只是产出端。

## 结构：两层分工

| 层 | 文件 | 职责 |
|---|---|---|
| 序列化纯逻辑 | `tools/tools/JunitXml.hx` | `Array<TestResult>` → XML 文本，零 IO 零全局态；契约 `test/tools/JunitXmlTest.hx` |
| runner 接线 | `tools/tools/JunitReporter.hx` | `install(runner, path)`：订阅 onProgress 收集 TestResult、记墙钟、onComplete 时落盘；契约 `test/tools/JunitReporterWiringTest.hx` |
| 接线行 | `test/TestMain.hx` 收尾段 | `tools.JunitReporter.install(runner, "test-report.xml");` 在 `Report.create(runner)` **之前** |

判式/schema 细节（计数按 testcase 归账、failure/error 合并、五字符+非法字符
转义、Surefire 单 testsuite 根方言）全部钉在测试里，此处不展开。

## 不能破坏的约定

- **install 必须排在 Report.create 之前**：utest 的 PlainTextReport 在 eval
  目标 onComplete 里直接 `Sys.exit`，`utest.Dispatcher` 按订阅序派发——订阅
  比它晚的报告器永远执行不到。这个行序由
  `JunitReporterWiringTest.test_xml_written_before_later_oncomplete_handlers`
  背书，不许换序。
- **报告器只读不写**：不碰 Sys.exit、不碰 runner 红绿归账——退出码语义不变
  （红仍非零），junit 是叠加的机器面。写文件失败不吞异常：静默丢报告等于
  机器面悄悄回到退出码回落态。
- **覆写语义**：每次跑整份重写（junit baseline 消费面按「这一轮」读文件）。
- **suiteName 固定 "test"**：与 .orchestrator/pipeline.yaml 的 suite id 对齐；
  消费面按套件归属分拣。
- schema 方言是 Surefire 单 `<testsuite>` 根（最大公约数选型——编排器消费面
  不可读）。yaml 接线侧若要 testsuites 包裹等定制，改 JunitXml + 测试常数
  即可，别在接线层后处理 XML 文本。

## 踩过的坑

- `Ignore(null)`（utest ignoringInfo 无 reason 的实产形态）会让「用 null 做
  无 Ignore 哨兵」的实现把跳过测试判成裸通过——「见过 Ignore」和「reason
  内容」必须是两个变量（implement 首轮在此红过一次，现在是
  `test_ignore_empty_reason_bare_skipped` 的覆盖面）。
- 嵌套 Runner 实跑（WiringTest 的探针面）会触发 utest.TestHandler.unbindHandler
  把静态 `Assert.results` 置 null，外层用例的后续断言变 'out of context'
  假红——嵌套跑法必须捕获/恢复现场（`JunitReporterWiringTest.runNested`）。
- 控制字符转义别用 `charCodeAt` 逐字符判：eval 目标对非 ASCII 串的逐字符
  语义有平台坑，ASCII 键的 `StringTools.replace` 链三目标（eval/cpp/js）
  行为一致（JunitXml.stripInvalid 的选型理由）。
