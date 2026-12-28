# Brief: openfl-farm 开机冒烟（M0 首跑）

先读 AGENT_BRIEF.md 的 Tools、Rules、Final report 三节——全部适用，本 brief 只收窄任务。
你测的是 QQ 农场移植版（中文怀旧农场游戏；独立部署的后端已在本地起好——
加载不出来时不要怀疑网络配置，照实报告即可）。
农场账号是 CI 快照里的测试号：种、收、买随便操作，不会影响任何真实用户。

## 任务（约 30 步预算）

1. app（包名 com.qfarm.openflfarm）已随手机启动流程拉起；若不在前台，
   `adb shell monkey -p com.qfarm.openflfarm -c android.intent.category.LAUNCHER 1`。
2. 等预加载与模块加载完成，每个加载屏都截图（01、02…，编号连续）。
3. 确认进入农场主界面：地块、顶栏、工具条可见，截图为证。
4. 主界面逛 5-10 步：点一块地看详情、打开商店、点一颗种子看「购买种子」详情窗。
5. 重点核对三处（近期修复，本次验收目标）：
   - 种子名称（绿色大字）下半截有没有被裁掉——不应裁；
   - 「购买种子」详情窗有没有「作物类型：一季作物」与「成熟时间」两行——应有；
   - 弹窗（半透明底板+阴影）里的文字是否发白/发暗看不清——应清晰。
6. 中途闪退的话：截屏后立刻取诊断日志尾部放进 report.md：
   `adb shell run-as com.qfarm.openflfarm sh -c 'cat files/diag/session-*.log' | tail -40`
7. 进不了农场（卡加载、黑屏、闪退）本身就是最重要的发现——如实报告并附日志。

## 报告

report.md 与 findings.json 照 AGENT_BRIEF.md 的格式；每个 issue 带 screenshot 号。
report.md 最后单独一行写明结论：`进入农场主界面: yes`（或 `no` / `unclear`）。
