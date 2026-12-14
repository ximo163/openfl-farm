#!/usr/bin/env node
// scenario —— 场景运行器（issue #17 T1；issue #59 T1b 视觉升级）。场景 = 一串
// 带检查点的操作（点工具→点地块→收获……），声明在 tools/scenarios/<name>.json；
// 本运行器把它在**新版 html5 产物**上执行（nodeboot 垫 DOM/Canvas/XHR 真跑
// export/html5/bin），拦截记录全部 mync XHR（mod/act/参数/顺序），按检查点判定
// （请求/状态 + 视觉），输出通过/失败清单 + 请求序列快照 + 视觉段（自录基线
// = diff 模式的基线格式，Ruffle 侧人工导出同格式接入）。
//
// 用法：
//   node tools/scenario.mjs run <scenario.json> [--out <record.json>]
//        [--settle <秒>] [--drive-timeout <秒>] [--timeout <秒>]
//        [--self-check] [--update-record]
//     拉起 node tools/nodeboot/nodeboot.mjs --drive --visual 本文件执行场景并
//     落盘记录，收尾对落盘记录离线复验（judge 语义见下）。退出码 0 = 全绿。
//     --out 缺省 <场景所在目录>/<场景名>.record.json。
//     视觉：run 先编 export/scenario-gate/visual-boot.js（tools/ScenarioVisual.hx）
//     再跑；记录的每步带 visual 段（拍法 + 帧指纹 + 能量曲线，见格式契约）。
//     旧记录存在且带 visual 段时，跑完对它做视觉自回归判定（逐张哈希 +
//     曲线逐点），红则退 1 且**不覆盖旧基线**（新鲜记录落 <out>.fresh.json 供
//     检视）；--update-record 跳过比对直接重写基线（首次/有意重建用）。
//     排障：SCENARIO_DUMP_SHOTS=<目录> 时每张快照另存原始 RGBA（两次跑的
//     dump 逐像素比出漂移坐标；gitignore 外的临时目录用完即删）；
//     SCENARIO_DEBUG=on 时 clickSymbol 前后打 enabled/_confirmFn 等探针行
//     （「点了没反应」时定位断在 enabled 门/confirmFn 缺位/监听未挂）。
//   node tools/scenario.mjs --self-check <scenario.json> [...]
//     注入式自检（issue #59 完成标准 2）：正常跑（含视觉自回归判定）之外，
//     驱动在首个 burst 检查点补一轮「冻住连拍」（不泵帧连拍 → 能量归零），
//     compareBurst 两级判定必须红、且基线侧本来在动——红不了 = 门禁失牙。
//   node tools/scenario.mjs diff <a.record.json> <b.record.json>
//     两份运行记录对比，指出第一处不一致（requests 先比、视觉 meta 后比、
//     steps 最后比，都是逐条比对，params/state/visual 深比且键序无关）。退出
//     码 0 = 完全一致。
//
// 双重身份：run 时本文件作为 nodeboot --drive 的驱动模块被动态 import（argv[1]
// 是 nodeboot.mjs，下面的 CLI 块不执行），export default(ctx) 在游戏进程里跑
// 「执行操作→等请求→应答处理屏障→拍视觉快照（连拍泵帧）→等状态」，把记录写进 RECORD_OUT 再交回
// 退出码。
//
// 格式契约（场景声明 = 判定输入，基线记录 = 判定输出，两侧同构；键名路径与
// test/ScenarioRunnerContractTest.hx / test/tools/SceneShot*Test.hx 钉死的一致，
// 改格式两边要一起动）：
//   scenario = { "name": "...",
//       // 可选：boot 初始态覆盖（// issue #112）——nodeboot fixtures/ 下的
//       // user_run 变体文件名；uid=1 快照初始态不满足场景前提时用（一键
//       // 收获需要多块成熟地），共享 fixture 不动
//       "userRunFixture": "mync-user-run-<variant>.json",
//       // 可选：整名 mod 应答的场景级覆盖（// issue #228）——{ mod →
//       // fixtures/ 文件名 }；runner 按 mod 透传 MYNC_MOD_FIXTURE_<mod>，
//       // nodeboot 无 act 的整名层里覆盖文件优先于共享 mync-<mod>.json 命中
//       //（userRunFixture #112 立场向整名 mod 的推广：共享快照不动，场景
//       // 必需的非空数据走变体——仓库 7 件果实夹具即此形态）
//       "modFixtures": { "<mod>": "mync-<mod>-<variant>.json" },
//       "steps": [ {
//       "name": "...",
//       // 操作步骤：执行器原语词表——waitForReady（等启动链就绪）| clickLand
//       //（点地块；前置一步可选：setCursor 设光标 / keyUp 按键 / clickTool 点
//       // 工具条按钮，与「点工具→点地块」的操作序列一一对应）| clickTool
//       //（点工具条第 index 个按钮——独立成步的「点工具、不点地块」原语，
//       // // issue #141；可选子键 stageMouse={x,y} 点击前钉舞台鼠标，背包条
//       // adjustPosition 读 stage.mouseX 定位、不钉落画布外，见 actions 表注）|
//       // clickBagItem（点背包格瓦片：显示树定位 MyBagView 列表的 PackItem
//       // 实例、往第 index 个派 CLICK，// issue #141）| clickGuide
//       //（issue #108：驱动 help 引导——kind "next" 点当前可见页 nextButton
//       // 翻页（MainTimeline.frame1 的裸串事件链，page1_9.as:23-26），
//       // kind "close" 点 page5.closeButton2 关闭（page5_1.as:26-29
//       // bubbles=true closeEvent → WelcomeView.as:56-75 onGuideFinished））|
//       // clickSymbol（按类名沿显示树找实例、沿字段路径点目标：
//       // className + path 数组，task 窗口的「接受」钮即 _confirmButton）|
//       // clickRefresh（点农场刷新悬浮按钮：LAYER_TOPMOST 里
//       // name=="__refresh__" 的孩子，shim.RefreshButton，// issue #143）|
//       // openWindow（点导航条 NavigationBar 第 index 个按钮——开窗原语，
//       // // issue #145；index 定位绕开按钮 name 的 openfl get/set 存取器
//       // 裸读坑（裸 JS 读恒 undefined，与 clickRefresh 的 get_name 注记
//       // 同款；#144 探针 acc() 通道实证按钮在树 = 非翻译缺陷，不另开 issue）
//       "action": { "type": "...", "place": <数>, "setCursor": { "name", "args" },
//                   "keyUp": { "keyCode": <数> }, "clickTool": { "index": <数> },
//                   "kind": "next|close",
//                   "className": "...", "path": ["<字段>", ...] },
//       "checkpoint": {
//         // 期望发出的 mod 请求及参数（params 值一律字符串字面）
//         "requests": [ { "mod": "...", "act": "...", "params": { "k": "v" } } ],
//         // 期望的界面状态：判定期望 ⊆ 实测递归深比（数值语义）。
//         // lands：地块号 → FarmLandModel.m_farmlandData[place] 的
//         // _cId/_cropStatus/_humidity；task（issue #108）：WelcomeModel 的
//         // m_currentTaskID/m_currentTaskFlag（onGuideFinished → startNewTask
//         // 装 {id:0,flag:2}、task_accept 应答 onAccepted 置 flag=1 的落点）。
//         // 定时器驱动链（一键收获的 400ms 节拍）在等待窗口内按「网络静默才
//         // 泵」协议逐轮至多泵 1 帧推进虚拟钟——同步落地链一帧不泵
//         "state": { "lands": { "<place>": { "cId|cropStatus|humidity": <数> } },
//                    "task": { "taskId": <数>, "taskFlag": <数> },
//                    // 可选键 hostMoney（// issue #230，opt-in 同 task）：
//                    // host._money 标量（金币账户）——读取通道是 harness 注入
//                    // 的 readHostMoney 窄口（shim/Harness.hx 类头注：Session
//                    // 单例非显示对象沿树走不到、host 是存取器裸读 undefined）。
//                    // 0 是合法金币值，声明存在性判定必须 hasOwnProperty（真值
//                    // 判会把 hostMoney:0 当未声明静默丢键）。refresh-money
//                    // 场景的「卖果实本地增值 → 刷新回落快照值」判定键
//                    "hostMoney": <数> },
//         // 视觉拍法（issue #59；未声明 = screenshot 单张）：交互瞬间的连拍
//         // 声明 "burst": { "intervalMs": ≥1, "count": ≥2 }，或显式单张
//         // "screenshot": true。解析/校验归 tools.SceneShotPlan（错值抛）。
//         // burst 可选子键 region（// issue #112）= {x, y, width, height}
//         // 半开矩形：全帧曲线之外再录区域内能量曲线（regionCurve）
//         // checkpoint 顶层可选键 windows（// issue #145，opt-in——缺省不进
//         // 声明也不进记录，region 同款）= [窗口名, ...]（按 windowName 追踪
//         // 的窗口观察通道；windowName 是 get/set 存取器，BaseWindow.hx:104，
//         // 运行器走 get_windowName() 通道找窗）：记录侧 visual 段同形带
//         // windows 回声（两侧同构）+ windowsTrace 逐帧观察（长度 = 拍数+1：
//         // 条目 0 = 应答屏障后、settle 泵前的 t0 样本，其后每拍一采样），
//         // 条目形 {"win":{x,y,visible}|null, "bmp":{x,y,alpha}|null}——win 是
//         // 真窗（centerPopUp 落点不动摇），bmp 是开窗效果位图（Move.In 以
//         // 位图代位渲染、真窗隐藏，TweenLite.from alpha/y 滑入 onComplete
//         // 离场复位，Move.hx:23-49）；bmp 关联 = 窗的父容器（PopUpLayer，
//         // modal 遮罩是 Sprite 不误中）里 openfl.display.Bitmap 的最新一个
//         "windows": ["warehouse"],
//         // checkpoint 顶层可选键 tiles（// issue #228，opt-in——缺省不进
//         // 声明也不进记录，windows 同款）= [瓦件渲染器全类名, ...]：按类名
//         // 沿显示树收集实例（clickSymbol/clickBagItem 的定位通道同款），
//         // 应答处理屏障后单次采样——数据绑定随应答同步落地，而瓦片物料图
//         // 走 FrameTimer setIconDelay 延迟挂载、拍点未必落在挂载后，所以
//         // 钉 data 不钉像素、不做逐帧采样。记录侧 visual 段带 tiles 回声 +
//         // tilesObserved（每格一条 {x,y,data}，data={"id","lvl","amount"|
//         // null}——瓦件绑定对象（BaseTileItem.data → _item）的观察名，
//         // null ⇔ set_data 未触发），按 (y,x) 升序 = 行主序 = 平铺绑定序；
//         // 多类名时各按 (y,x) 排、按声明序拼接
//         "tiles": ["module.warehouse.house.widgets.PlantRenderItem"],
//         "screenshot": true | "burst": { "intervalMs": 200, "count": 8,
//             "region": { "x": 80, "y": 10, "width": 340, "height": 70 } } } } ] }
//   record   = { "scenario": "...",
//       // 拦截到的全部 mync mod 请求按发送顺序；启动期 user/getNotice、
//       // farmlandstatus/getoutput 等额外请求照录、判定不计红
//       "requests": [ { "mod": "...", "act": "...", "params": { "k": "v" } } ],
//       // 视觉采集的环境指纹（协议漂移即红）：帧时长/泵帧数/采集常量（含泵前置
//       // 静默窗——它直接决定确定性，见 REAL_IDLE_BEFORE_PUMP_MS）/覆盖计数。
//       // 键集固定 = VISUAL_FINGERPRINT_KEYS / VISUAL_FINGERPRINT_COVERAGE_KEYS
//       // 两条声明常量（// issue #113：声明即 visualMeta 构造的驱动源，三方
//       // 互锁的契约门见文件常量处注释与 test/ScenarioRunnerContractTest.hx）
//       "visual": { "frameStepMs": 41.66…, "settleShot": 6, "settleBurstPre": 1,
//                   "bootIdleStreak": 24, "realIdleBeforePumpMs": 200,
//                   "pumpedFrames": <数>, "coverage": {...} },
//       // --self-check 时的注入结论（正常跑不带）
//       "selfCheck": { "step": "...", "pass": true, ... },
//       "steps": [ { "name": "...", "pass": true, "failures": ["..."],
//                    // 实测状态只记场景声明过的键（lands 逐声明地块、task 仅
//                    // 声明过才出现）——未声明不落键，plant 基线形态不变
//                    "state": { "lands": { "<place>": { "cId": <数>,
//                              "cropStatus": <数>, "humidity": <数> } },
//                              "task": { "taskId": <数>, "taskFlag": <数> } } },
//                    // 记录侧同形携带拍法 + 连拍帧指纹 + 能量曲线（帧数 =
//                    // count、曲线点数 = count-1，对齐门 SceneShotDiff.
//                    // recordMatches；screenshot 1 帧 0 点同一条规则）。
//                    // 声明了 region 的连拍（// issue #112）再带 region 回声
//                    //（逐字）+ regionCurve（区域内能量曲线，长度同为
//                    // count-1——附属飘字的机器钉）
//                    "visual": { "kind": "screenshot"|"burst", "intervalMs": <数>,
//                                "count": <数>,
//                                "frames": [ { "hash": "<md5>", "width": <数>,
//                                              "height": <数> } ],
//                                "curve": [<数>, ...],
//                                "region": { "x": <数>, "y": <数>, "width": <数>,
//                                            "height": <数> },
//                                "regionCurve": [<数>, ...],
//                                // 声明了 windows 的步（// issue #145）再带
//                                // windows 回声（逐字）+ windowsTrace（长度 =
//                                // 拍数+1：t0 样本 + 每拍一采样；条目
//                                // {win:{x,y,visible}|null, bmp:{x,y,alpha}|null}）
//                                // ——居中/可见性断言的机器钉：位图 x/y/alpha
//                                // 逐帧钉滑入轨迹与居中落点，#119「先左上角闪
//                                // 再居中」回归形态（copyProperties 静默跳过
//                                // → 位图 (0,0)/终值 30）逐条必红
//                                "windows": ["<窗口名>", ...],
//                                "windowsTrace": [ { "win": { "x": <数>, "y": <数>,
//                                    "visible": <布尔> }|null, "bmp": { "x": <数>,
//                                    "y": <数>, "alpha": <数> }|null }, ... ],
//                                // 声明了 tiles 的步（// issue #228）再带 tiles
//                                // 回声（逐字）+ tilesObserved（每格
//                                // {x,y,data:{"id","lvl","amount"}|null}，按
//                                // (y,x) 升序）——TileList 绑定的机器钉：
//                                // 格子 i 绑第 i 个数据（#228 行主序平铺），
//                                // 键串拼接误译形态下全格 data null 逐格必红
//                                "tiles": ["<渲染器全类名>", ...],
//                                "tilesObserved": [ { "x": <数>, "y": <数>,
//                                    "data": { "id": <数>, "lvl": <数>,
//                                    "amount": <数> }|null }, ... ] } } ] }
//
// 判定语义（离线复验与驱动内判定同款，ScenarioRunnerContractTest 交叉复验）：
//   - 每步期望请求在记录 requests 里按步序出现（子序列，游标只进不退），期望
//     参数逐键字面相等；body 的公共参数（uIdx/tName/fName 等额外键）不判红；
//   - 每步期望状态 ⊆ 检查点时刻实测状态（逐字段数值相等）；
//   - 期望的 farmlandstatus 操作 act 整份记录恰好声明的次数；记录里的
//     farmlandstatus act 只容场景操作 + 启动期 getoutput（FarmLandModel.
//     reGetOutput 对 step==5 && output==0 的地块在启动窗口发，
//     CropLifecycleLibrariesTest 类头有记录）——出现 scarify 之类即运行器
//     多驱动了一步，判红。
//   - 视觉（issue #59）：驱动侧按 checkpoint 拍法逐拍（SceneShotPlan 解析、
//     记录对齐门 recordMatches 判红）；离线侧要求每步记录带 visual 段（缺
//     = 记录没录上，不许静默绿）；基线判定 = 新旧记录 visual 段深比（帧
//     指纹逐张、曲线逐点）——像素级容差比对（PixelDiff/compareBurst）留在
//     进程内（--self-check 注入与同帧数据可用时），跨进程基线只有指纹与
//     曲线（#57 render-baseline 同款立场）。
//
// 记录剥掉 farmKey/farmTime 两个参数（VOLATILE_PARAMS）：farmTime =
// CommonData.serverTime 随墙钟走（CommonData.hx:144-148，get_serverTime =
// _serverTime + 经过秒数；实测 user_run 是 0、操作请求随引导后秒数漂移）、
// farmKey = MD5(farmTime+盐)（Main.hx:230-236 getKey），同一次行为两次运行
// 必然不同。它们是传输层校验材料不是行为语义，留在基线里 diff 永远先红在这
// 两个键上；原版（Ruffle）侧导出基线时同样剥这两个键（handbook/
// architecture/scenario-runner.md）。其余参数逐字照录。

import { spawn, execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join, resolve } from "node:path";

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO = resolve(HERE, "..");
const NODEBOOT = join(REPO, "tools/nodeboot/nodeboot.mjs");
const BASE_URL = "http://127.0.0.1:8123/";
const VISUAL_BOOT = join(REPO, "export/scenario-gate/visual-boot.js");

const REQ_TIMEOUT_MS = 10000; // 每步期望请求的等待上限
const STATE_TIMEOUT_MS = 10000; // 每步期望状态落地（应答处理完）的等待上限

// 视觉采集协议常量（issue #59；两侧同构地写进记录 visual 段——换值=全量
// 视觉基线重录，和 #57 换哈希算法同权重）：
const BOOT_POLL_MS = 25; // 引导轮询周期（真实毫秒；等网络交付用，不进游戏钟）
const BOOT_IDLE_STREAK = 24; // 就绪 + 网络静默连续轮数（引导 settle：此后开始确定性泵帧）
// 每次泵帧前的最小真实静默窗（#59 实证收敛）：泵是同步 JS，但泵与泵之间的真实
// 间隙里仍可能有「不走红绿黄三计数」的真实异步收尾在跑（Assets.loadLibrary 的
// onComplete 链——素材库字节经虚拟 XHR 交付后，解析/挂树/COMPLETE 都在真实
// tick 上落地，无网络计数可观测）。窗不够大时它落在第 k 泵前还是后就是掷硬币，
// 画布烤进两种离散状态（boot 末方差区两族指纹 2b77e3c8/59d6ed93，引导期逐泵
// 探针实测计数全同而像素分叉）。窗下限要盖住解析/事件循环的真实时延——泵前置
// 200ms 静默后，任何 ≤200ms 的真实异步收尾恒在「触发它的那泵」与「下一泵」之
// 间落地，泵上的画面状态退化为泵计数的纯函数。
const REAL_IDLE_BEFORE_PUMP_MS = 200;
// #211 boot-stall 疑似判定与取证（真毫秒）：引导未就绪 + 上次网络动作落地后
// 持续静默超过 SUSPECT（含 inFlight>0 的「发出未答」形态）→ 驱动打取证报告。
// 健康引导的最长静默段是「真实异步收尾 → 下一请求」的交接窗（毫秒～秒级，
// 见 REAL_IDLE_BEFORE_PUMP_MS 注释），60s 只可能是链已断——远小于 480s 驱动
// 预算，复报留足空间。报告只在疑似 stall 分支出现（正常引导零输出，lessons
// #184：逐事件镜像会挪交付时序红基线）；第一份后每 REPEAT 再报一份，防
// 日志截断丢证。
const BOOT_STALL_SUSPECT_MS = 60_000;
const BOOT_STALL_REPORT_EVERY_MS = 120_000;
const SETTLE_SHOT_FRAMES = 6; // 单张检查点前置泵帧（应答后的动画走到的定格点）
const SETTLE_BURST_PRE = 1; // 连拍检查点前置泵帧（渲染应答里刚生成的动画首帧）
// 捕获前排干网络（issue #108 协议修复）：boot 的静默协议只管到就绪为止；
// 步骤点击触发的新请求链（欢迎窗关闭 → Feast/鱼 CGI/资产 zip）是真实异步，
// 它们的完成处理器落在「捕获泵帧的虚拟时刻」上——落第几帧由真实时延掷硬币，
// 双峰烤基线（#59 同款病，boot 外复发）。修法同构 boot：视觉捕获前按真实钟
// 等到网络静默（inFlight=0 且 mutations 静默一扇窗）再泵——完成链全部钉进
// 捕获前，泵上的画面状态重新成为泵计数的纯函数。#112 合并后这层语义与
// 「应答处理屏障」是同一道门（步骤流水线注释 3 有合并说明）：屏障的静默窗与
// 超时上限取下面两个常量。排干只花真实时间、不进游戏钟，对记录内容零影响
// （影响的是跨跑一致性）。上限是防真死循环（游戏侧轮询永不静默）——排到
// 上限还静不下来按步失败判红，不许烤不稳定基线。
const DRAIN_IDLE_MS = 300; // 静默判定窗（mutations 不涨持续这么久才算静）
const DRAIN_TIMEOUT_MS = 30000; // 排干上限（真实毫秒）

// 视觉环境指纹键集的**机器可读声明**（// issue #113「键漂移静默」防呆）：
// 这两条常量是下面 visualMeta 构造的**驱动源**——写进记录 visual 段的键
// 逐一从这两张表按声明序取出，杜绝「声明一套采集另一套」。utest 不能跑
// node，test/ScenarioRunnerContractTest.hx 用 tools.VisualFingerprintKeys.
// extractDeclaredKeys 从本文件源码提取这两个声明，与 CANONICAL_* 登记账
//（tools/tools/VisualFingerprintKeys.hx）及全场景 *.record.json 基线键集
// 三方互锁——增删指纹键的合法路径只有「登记账/声明/基线重采同一改动」，
// 任何单方漂移都红在契约门。形态契约（提取判式按此最小解析）：数组内只有
// 双引号字符串字面/逗号/空白，元素无注释、无表达式、无嵌套。
const VISUAL_FINGERPRINT_KEYS = ["frameStepMs", "settleShot", "settleBurstPre", "bootIdleStreak", "realIdleBeforePumpMs", "pumpedFrames", "coverage"];
const VISUAL_FINGERPRINT_COVERAGE_KEYS = ["png", "jpg", "decodeFail", "fillTextCalls", "fallbackImageSources"];

// ---------------------------------------------------------------- 记录格式

const VOLATILE_PARAMS = ["farmKey", "farmTime"];

// POST body（URLVariables 的 k=v&…）→ params 对象（值一律字符串字面）
function parseBody(body) {
  const params = {};
  for (const [k, v] of new URLSearchParams(body || "")) params[k] = v;
  for (const k of VOLATILE_PARAMS) delete params[k];
  return params;
}

// myncLog 条目（nodeboot 服务侧记的 { url, body }）→ 记录条目
function logEntryToRequest(entry) {
  const u = new URL(entry.url, BASE_URL);
  return {
    mod: u.searchParams.get("mod") || "",
    act: u.searchParams.get("act") || "",
    params: parseBody(entry.body),
  };
}

// ---------------------------------------------------------------- 判定

// 期望请求是否被实际条目满足：mod/act 相等 + 期望参数逐键字面相等；
// 额外键（body 公共参数）不参与判定
function matchRequest(entry, expMod, expAct, expParams) {
  if (!entry || entry.mod !== expMod || entry.act !== expAct) return false;
  for (const [k, v] of Object.entries(expParams || {})) {
    if (entry.params[k] !== String(v)) return false;
  }
  return true;
}

// 期望状态 ⊆ 实测状态：递归深比（嵌套对象逐键下钻，叶子值全等）。
// 顶层 shape 见文件头契约——lands.<place>.<字段> 是数值叶子；task（#108）
// 同形。扩展只加键不改既有键语义：声明多少判多少，未声明的键不参与。
function matchState(expected, observed) {
  for (const [k, v] of Object.entries(expected || {})) {
    const obs = observed == null ? undefined : observed[k];
    if (v != null && typeof v === "object") {
      if (!matchState(v, obs)) return false;
    } else if (obs !== v) {
      return false;
    }
  }
  return true;
}

// 场景声明的 farmlandstatus 操作计数（"act" -> 次数）
function expectedFarmActs(scenario) {
  const acts = {};
  for (const step of scenario.steps) {
    for (const exp of step.checkpoint.requests) {
      if (exp.mod === "farmlandstatus") {
        acts[exp.act] = (acts[exp.act] || 0) + 1;
      }
    }
  }
  return acts;
}

// 离线复验：record 对 scenario 的判定（驱动内判定同语义）。返回失败消息数组。
// opts.visual = true（run 的视觉模式）时加判：每步的 visual 段必须在且形状
// 自洽（帧数=声明的 count、曲线点数=count-1、screenshot 恒 1 帧 0 点）——
// 「记录没录上」不许静默绿；selfCheck 段（--self-check 跑出来的）结论为否
// 也在这里判红（门禁失牙 = 红修）。
export function judgeRecord(scenario, record, opts) {
  const errs = [];
  const reqs = record.requests || [];
  // 步序子序列：期望请求按步序出现，游标只进不退
  let cursor = 0;
  for (const step of scenario.steps) {
    for (const exp of step.checkpoint.requests) {
      let found = -1;
      for (let i = cursor; i < reqs.length; i++) {
        if (matchRequest(reqs[i], exp.mod, exp.act, exp.params)) {
          found = i;
          break;
        }
      }
      if (found < 0) {
        errs.push(`step ${step.name}：requests[${cursor}] 起没有 ${exp.mod}/${exp.act}` +
          `（期望参数 ${JSON.stringify(exp.params)}，顺序：${scenario.steps.map((s) => s.name).join("→")}）`);
        return errs; // 后续子序列已无意义
      }
      cursor = found + 1;
    }
  }
  // farmlandstatus 操作恰好声明的次数；其余动作只容启动期 getoutput
  const acts = expectedFarmActs(scenario);
  const counts = {};
  for (const r of reqs) {
    if (r.mod === "farmlandstatus") counts[r.act] = (counts[r.act] || 0) + 1;
  }
  for (const [act, n] of Object.entries(acts)) {
    if (counts[act] !== n) {
      errs.push(`farmlandstatus act=${act} 共 ${counts[act] || 0} 次，期望恰好 ${n} 次`);
    }
  }
  for (const act of Object.keys(counts)) {
    if (!acts[act] && act !== "getoutput") {
      errs.push(`farmlandstatus act=${act} 在场景操作+启动 getoutput 之外（多驱动了一步）`);
    }
  }
  if (record.selfCheck && record.selfCheck.pass !== true) {
    errs.push(`selfCheck 注入未红（step ${record.selfCheck.step}）——门禁失牙`);
  }
  // 判定清单：步名按序、全 pass、期望状态 ⊆ 实测
  if ((record.steps || []).length !== scenario.steps.length) {
    errs.push(`steps 共 ${(record.steps || []).length} 步，期望 ${scenario.steps.length}`);
  }
  for (let i = 0; i < Math.min((record.steps || []).length, scenario.steps.length); i++) {
    const got = record.steps[i];
    const st = scenario.steps[i];
    if (got.name !== st.name) errs.push(`steps[${i}].name = ${got.name}，期望 ${st.name}`);
    if (got.pass !== true) errs.push(`step ${st.name} pass != true（${(got.failures || []).join("；")}）`);
    const want = st.checkpoint.state || {};
    if (!matchState(want, got.state || {})) {
      errs.push(`step ${st.name} 实测状态不满足期望：want ${JSON.stringify(want)} got ${JSON.stringify(got.state || {})}`);
    }
    if (opts && opts.visual) {
      const v = got.visual;
      const shapeOk = v && typeof v.kind === "string" && Array.isArray(v.frames)
        && Array.isArray(v.curve) && typeof v.count === "number";
      if (!shapeOk) {
        errs.push(`step ${st.name} 的 visual 段缺失或形状不对（视觉模式跑出来的记录必须带视觉段——没录上不许静默绿）`);
      } else {
        // 拍法自洽（对齐门 SceneShotDiff.recordMatches 的同语义复验）：帧数 =
        // 声明的 count、曲线点数 = count - 1（screenshot 恒 1/0）
        const wantCount = v.kind === "burst" ? v.count : 1;
        if (v.kind !== "burst" && v.kind !== "screenshot") {
          errs.push(`step ${st.name} 的 visual.kind=${v.kind}（只容 screenshot|burst）`);
        } else if (v.frames.length !== wantCount || v.curve.length !== wantCount - 1) {
          errs.push(`step ${st.name} 的 visual 段与拍法不对齐（帧 ${v.frames.length}/${wantCount}、曲线 ${v.curve.length}/${wantCount - 1}）`);
        }
        // 窗口观察通道（// issue #145）：声明了 windows 的步，记录侧必须带
        // windows 回声（两侧同构逐字）+ windowsTrace（长度 = 拍数+1：t0 样本
        // + 每拍一采样）——没录上不许静默绿，与 visual 段同一条规则
        const winDecl = (st.checkpoint || {}).windows || null;
        if (winDecl != null) {
          const echoD = firstDiff(winDecl, v.windows || null, `step ${st.name} visual.windows`);
          if (echoD) {
            errs.push(`step ${st.name} 的 windows 回声与声明不一致（${echoD}）`);
          }
          const trace = v.windowsTrace;
          if (!Array.isArray(trace) || trace.length !== wantCount + 1) {
            errs.push(`step ${st.name} 的 windowsTrace 缺失或长度不对（${Array.isArray(trace) ? trace.length : "缺失"}/${wantCount + 1} = 拍数+1：t0 样本 + 每拍一采样）`);
          }
        }
        // 瓦片数据观察通道（// issue #228）：声明了 tiles 的步，记录侧必须带
        // tiles 回声（两侧同构逐字）+ tilesObserved（数组）。条数由数据量/视口
        // 实例化决定、不由拍法推导——长度门不在此设（合同测试按夹具钉）
        const tileDecl = (st.checkpoint || {}).tiles || null;
        if (tileDecl != null) {
          const echoT = firstDiff(tileDecl, v.tiles || null, `step ${st.name} visual.tiles`);
          if (echoT) {
            errs.push(`step ${st.name} 的 tiles 回声与声明不一致（${echoT}）`);
          }
          if (!Array.isArray(v.tilesObserved)) {
            errs.push(`step ${st.name} 的 tilesObserved 缺失或非数组（TileList 绑定的观察没录上——不许静默绿，与 visual 段同一条规则）`);
          }
        }
      }
    }
  }
  return errs;
}

// ---------------------------------------------------------------- diff

// 深比（对象键序无关，数组按下标）；返回 null（相等）或首处不一致的描述
function firstDiff(a, b, path) {
  if (Array.isArray(a) && Array.isArray(b)) {
    if (a.length !== b.length) {
      const i = a.findIndex((x, k) => firstDiff(x, b[k], "") !== null);
      const at = i >= 0 ? i : Math.min(a.length, b.length);
      return `${path}[${at}] 只在一侧存在或长度不同（a=${a.length} 项、b=${b.length} 项）：a[${at}]=${JSON.stringify(a[at])} b[${at}]=${JSON.stringify(b[at])}`;
    }
    for (let i = 0; i < a.length; i++) {
      const d = firstDiff(a[i], b[i], `${path}[${i}]`);
      if (d) return d;
    }
    return null;
  }
  if (a && b && typeof a === "object" && typeof b === "object") {
    const keys = [...new Set([...Object.keys(a), ...Object.keys(b)])].sort();
    for (const k of keys) {
      if (!(k in a) || !(k in b)) return `${path}.${k} 只在一侧存在：a=${JSON.stringify(a[k])} b=${JSON.stringify(b[k])}`;
      const d = firstDiff(a[k], b[k], `${path}.${k}`);
      if (d) return d;
    }
    return null;
  }
  if (a !== b) return `${path}：a=${JSON.stringify(a)} b=${JSON.stringify(b)}`;
  return null;
}

function diffRecords(a, b) {
  // 先比 scenario 名（命名场景的自录快照，跨场景比没有意义）
  if (a.scenario !== b.scenario) {
    return `scenario：a="${a.scenario}" b="${b.scenario}"（两份记录不是同一场景）`;
  }
  return firstDiff(a.requests, b.requests, "requests")
    || firstDiff(a.visual, b.visual, "visual")
    || firstDiff(a.selfCheck, b.selfCheck, "selfCheck")
    || firstDiff(a.steps, b.steps, "steps");
}

// ---------------------------------------------------------------- 视觉基线比对
// run 的自回归判定（#59）：旧基线 vs 新鲜记录的 visual 段深比——逐张帧指纹
// （#57 render-baseline 同款立场：跨进程只有指纹，像素级容差比对留进程内）+
// 能量曲线逐点 + 环境指纹（root visual）。旧基线无视觉段（#59 之前的记录）
// 返回 legacyOnly：本次跑建立视觉基线，不比。
function compareVisualBaseline(baseline, fresh) {
  const oldSteps = baseline.steps || [];
  if (!baseline.visual || !oldSteps.some((s) => s.visual)) {
    return { legacyOnly: true, errs: [], report: [] };
  }
  const errs = [];
  const report = [];
  const newSteps = fresh.steps || [];
  const n = Math.min(oldSteps.length, newSteps.length);
  for (let i = 0; i < n; i++) {
    const av = oldSteps[i].visual;
    const bv = newSteps[i].visual;
    if (!av || !bv) {
      errs.push(`steps[${i}].visual 缺失（旧 ${av ? "有" : "无"}、新 ${bv ? "有" : "无"}）——视觉段没录上，不许静默绿`);
      continue;
    }
    if (av.kind !== bv.kind || av.intervalMs !== bv.intervalMs || av.count !== bv.count) {
      errs.push(`steps[${i}] 拍法漂移：${av.kind}(${av.intervalMs}ms×${av.count}) → ${bv.kind}(${bv.intervalMs}ms×${bv.count})`);
      continue;
    }
    let stepErr = false;
    if (av.frames.length !== bv.frames.length) {
      errs.push(`steps[${i}].visual.frames 张数 ${av.frames.length} → ${bv.frames.length}`);
      stepErr = true;
    }
    const nf = Math.min(av.frames.length, bv.frames.length);
    for (let k = 0; k < nf; k++) {
      const af = av.frames[k] || {};
      const bf = bv.frames[k] || {};
      if (af.hash !== bf.hash) {
        const sizeDrift = (af.width !== bf.width || af.height !== bf.height)
          ? `，尺寸 ${af.width}×${af.height} → ${bf.width}×${bf.height}` : "";
        errs.push(`steps[${i}] 第 ${k + 1}/${av.frames.length} 张指纹不同（${af.hash} → ${bf.hash}${sizeDrift}）`);
        stepErr = true;
      }
    }
    const ac = av.curve || [];
    const bc = bv.curve || [];
    if (ac.length !== bc.length) {
      errs.push(`steps[${i}].visual.curve 点数 ${ac.length} → ${bc.length}`);
      stepErr = true;
    } else {
      for (let k = 0; k < ac.length; k++) {
        if (ac[k] !== bc[k]) {
          errs.push(`steps[${i}].visual.curve 第 ${k + 1} 点分叉（${ac[k]} → ${bc[k]}）`);
          stepErr = true;
          break;
        }
      }
    }
    // 区域能量拍法（// issue #112）：region 回声与 regionCurve 同曲线一条
    // 规则进自回归——回声漂移 = 拍法声明变了（重录基线的权重），曲线逐点
    // 分叉 = 附属飘字在区域内的运动变了
    const ar = av.region || null;
    const br = bv.region || null;
    if ((ar == null) !== (br == null)) {
      errs.push(`steps[${i}].visual.region 回声缺失漂移（旧 ${ar ? "有" : "无"}、新 ${br ? "有" : "无"}）`);
      stepErr = true;
    } else if (ar && br) {
      const rd = firstDiff(ar, br, "region");
      if (rd) {
        errs.push(`steps[${i}].visual.region 回声漂移：${rd}`);
        stepErr = true;
      }
    }
    const arc = av.regionCurve || null;
    const brc = bv.regionCurve || null;
    if ((arc == null) !== (brc == null)) {
      errs.push(`steps[${i}].visual.regionCurve 缺失漂移（旧 ${arc ? "有" : "无"}、新 ${brc ? "有" : "无"}）`);
      stepErr = true;
    } else if (arc && brc) {
      if (arc.length !== brc.length) {
        errs.push(`steps[${i}].visual.regionCurve 点数 ${arc.length} → ${brc.length}`);
        stepErr = true;
      } else {
        for (let k = 0; k < arc.length; k++) {
          if (arc[k] !== brc[k]) {
            errs.push(`steps[${i}].visual.regionCurve 第 ${k + 1} 点分叉（${arc[k]} → ${brc[k]}）`);
            stepErr = true;
            break;
          }
        }
      }
    }
    // 窗口观察通道（// issue #145）：windows 回声与 windowsTrace 同曲线一条
    // 规则进自回归（opt-in 感知——null-vs-null 跳过，缺失漂移红）。回声漂移
    // = 拍法声明变了（重录基线的权重）；trace 逐条深比——位图 x/y/alpha 与
    // 真窗 visible 的逐帧观察是「先左上角闪再居中」（#119）回归形态的机器钉，
    // 确定性协议下跨跑应逐字节一致，分叉即真漂移
    const aw = av.windows || null;
    const bw = bv.windows || null;
    if ((aw == null) !== (bw == null)) {
      errs.push(`steps[${i}].visual.windows 回声缺失漂移（旧 ${aw ? "有" : "无"}、新 ${bw ? "有" : "无"}）`);
      stepErr = true;
    } else if (aw && bw) {
      const wd = firstDiff(aw, bw, "windows");
      if (wd) {
        errs.push(`steps[${i}].visual.windows 回声漂移：${wd}`);
        stepErr = true;
      }
    }
    const at = av.windowsTrace || null;
    const bt = bv.windowsTrace || null;
    if ((at == null) !== (bt == null)) {
      errs.push(`steps[${i}].visual.windowsTrace 缺失漂移（旧 ${at ? "有" : "无"}、新 ${bt ? "有" : "无"}）`);
      stepErr = true;
    } else if (at && bt) {
      const td = firstDiff(at, bt, "windowsTrace");
      if (td) {
        errs.push(`steps[${i}].visual.windowsTrace 漂移：${td}`);
        stepErr = true;
      }
    }
    // 瓦片数据观察通道（// issue #228）：tiles 回声与 tilesObserved 同 windows
    // 一条规则进自回归（opt-in 感知——null-vs-null 跳过，缺失漂移红）。
    // tilesObserved 逐条深比——格子 x/y 几何与 data.id/lvl/amount 是
    // 「格子 i 绑第 i 个数据」（#228 TileList 行主序平铺）的机器钉，绑定
    // 错位/断链（data null）即真漂移
    const avt = av.tiles || null;
    const bvt = bv.tiles || null;
    if ((avt == null) !== (bvt == null)) {
      errs.push(`steps[${i}].visual.tiles 回声缺失漂移（旧 ${avt ? "有" : "无"}、新 ${bvt ? "有" : "无"}）`);
      stepErr = true;
    } else if (avt && bvt) {
      const ted = firstDiff(avt, bvt, "tiles");
      if (ted) {
        errs.push(`steps[${i}].visual.tiles 回声漂移：${ted}`);
        stepErr = true;
      }
    }
    const ato = av.tilesObserved || null;
    const bto = bv.tilesObserved || null;
    if ((ato == null) !== (bto == null)) {
      errs.push(`steps[${i}].visual.tilesObserved 缺失漂移（旧 ${ato ? "有" : "无"}、新 ${bto ? "有" : "无"}）`);
      stepErr = true;
    } else if (ato && bto) {
      const tod = firstDiff(ato, bto, "tilesObserved");
      if (tod) {
        errs.push(`steps[${i}].visual.tilesObserved 漂移：${tod}`);
        stepErr = true;
      }
    }
    report.push({ step: newSteps[i].name, kind: bv.kind, frames: bv.frames.length, curve: bc, ok: !stepErr });
  }
  if (oldSteps.length !== newSteps.length) {
    errs.push(`steps 步数 ${oldSteps.length} → ${newSteps.length}（基线与新鲜记录不同构）`);
  }
  const meta = firstDiff(baseline.visual, fresh.visual, "visual");
  if (meta) errs.push(`视觉环境指纹漂移：${meta}`);
  return { legacyOnly: false, errs, report };
}

// ---------------------------------------------------------------- 驱动模块
// nodeboot --drive 本文件时被调用：与游戏同进程同 globalThis。交互语义全部
// 沿用 tools/nodeboot/drive-chain9.mjs（#9 全链验证过）：
//  - 构建产物把 Haxe 类关进 lime 的 IIFE，node 侧只有 shim.Harness 挂的
//    __openflFarmDrive 句柄（stage + MouseEvent/KeyboardEvent 构造器）；
//  - 地块点击派发到「地块项的底图子节点」：FarmLandsView 把 CLICK 监听
//    useCapture=true 注册在地块项上（FarmLandsView.hx:143），openfl 的
//    at-target 阶段不放捕获监听，直点地块项一枪不发（lessons #9）；
//  - 工具按钮直点本体（DefineButton2 → SimpleButton 垫片，ToolBar 自挂监听）；
//  - 浇水光标走 stage keyUp Q（ToolBar.onKeyUp 的键盘链）；
//  - 类匹配走 __class__.__name__（bundle 闭包外拿不到类对象本身）。
// --self-check 注入结论（issue #59 完成标准 2）：正常连拍 vs 冻住连拍
//（visual.frozenBurst：不泵帧连拍 → 帧帧全同 → 能量全零）。有牙 = 两级判定
// 红 + 基线侧本来在动（否则注入根本没碰到动画——「红不了」和「没什么可红」
// 都是门禁失牙）。
function buildSelfCheck(stepName, normal, frozen, visual) {
  const d = visual.compareBurst(normal.frames, frozen.frames);
  const zeroed = (d.curveCurrent || []).every((v) => v === 0);
  const hadEnergy = (d.curveBaseline || []).some((v) => v !== 0);
  const pass = d.pass === false && zeroed && hadEnergy && d.frameFails > 0;
  return {
    step: stepName, pass,
    frameFails: d.frameFails,
    curveBaseline: d.curveBaseline, curveCurrent: d.curveCurrent,
    zeroed, hadEnergy,
  };
}

async function drive(ctx) {
  const { missing, myncLog, sleep, net, realDateNow } = ctx;
  // 视觉模式下全局 Date.now 已是虚拟钟（本模块在 visual-boot 补丁之后才被
  // import，顶层捕获也会拿到虚拟钟）——等待计时必须用 nodeboot 传的真实引用
  const now = realDateNow || Date.now;
  const log = (...a) => console.log("[scenario]", ...a);
  const scenario = JSON.parse(readFileSync(process.env.SCENARIO_PATH, "utf8"));
  const outPath = process.env.RECORD_OUT;
  const selfCheck = process.env.SCENARIO_SELFCHECK === "1";
  const failures = [];
  const visual = globalThis.__openflFarmVisual || null;
  let selfCheckResult = null;
  // SCENARIO_DUMP_SHOTS：每张快照另存原始 RGBA（排障用，见步骤 4 的注释）
  const dumpDir = visual && process.env.SCENARIO_DUMP_SHOTS ? process.env.SCENARIO_DUMP_SHOTS : "";
  if (dumpDir) mkdirSync(dumpDir, { recursive: true });

  // #211 boot-stall 取证报告：只在疑似 stall 分支打（正常引导零输出——lessons
  // #184 逐事件镜像会挪交付时序红基线）。三源合一回答 issue 要的四问
  // （哪个 swf / 发起多久 / 请求层见过它吗 / 最后一次 load 相关事件）：
  //  ① 游戏侧注册表 window.__openflFarmLoadReport（shim/LoadForensics 经
  //     LocalSwfLoader 记 module swf 的发起/完成/报错，附 lime html5 请求层
  //     探针：17 并发上限的 activeRequests/排队 uri——「已发起但从未发出」的
  //     唯一请求层嫌疑）；注册表只覆盖 module swf，xml.php 配置/CGI 走
  //     URLLoader 不在内（注册表空 = 卡在那条链上，报告显式说）。
  //  ② nodeboot net：inFlight/mutations/recent——请求层视角的「见过没有」；
  //    pending swf 在 recent 里搜不到 lib/<id>.zip = zip 请求从未发出
  //   （#211 实测 flake 的形态），搜得到 = 交付/完成回调链断。
  //  ③ missing[]：404/出网（#185 环境损坏家族）——有缺失先修 export/资产，
  //    不是 flake。
  const reportBootStall = (idleMs) => {
    const t = now();
    log(`boot-stall 取证（#211）：引导未就绪、网络已静默 ${(idleMs / 1000).toFixed(1)}s（inFlight=${net.inFlight} muts=${net.mutations} ready=${globalThis.__openflFarmReady}）`);
    let rep = null;
    if (typeof globalThis.__openflFarmLoadReport === "function") {
      try { rep = globalThis.__openflFarmLoadReport(); }
      catch (e) { log(`  注册表读取抛错：${e && e.message}`); }
    }
    if (!rep) {
      log(`  swf 加载注册表不可用（首个 module swf 加载前就停了——卡点在 xml.php 配置/CGI，非 swf 加载，见下方最后一跳）`);
    } else {
      const loads = rep.loads || [];
      const pending = loads.filter((l) => l.endAt == null);
      const settled = loads.filter((l) => l.endAt != null);
      if (!pending.length) {
        log(`  注册表无未完成 swf（已发起 ${settled.length} 个、全部落定）——LoadManager 没轮到下一个 swf，或卡在非 swf 项（xml.php 配置/CGI/addon）：断点在完成回调链，不在请求层`);
      }
      for (const l of pending) {
        const seen = (net.recent || []).some((r) => r.includes(`lib/${l.id}.zip`));
        log(`  swf ${l.id}（${l.url}）已发起 ${((t - l.startAt) / 1000).toFixed(1)}s 未完成${l.swallowed ? "（SCENARIO_SWALLOW_LIB 注入吞掉——取证演示形态，非 flake）" : ""}，请求层见过 lib/${l.id}.zip：${seen ? "是" : "否"}`);
        if (seen && net.inFlight > 0) {
          // send 在 recent 里、在途却恒不清零 = 应答根本没回来（挂死在传输/
          // 服务端——#111「借连接未收到」家族在 boot 期的同构形态），断点不在
          // 游戏回调链。在途计数是全局的（可能是别的请求），stall 终态下挂起
          // 的通常就是它，方向性结论
          log(`    → send 已见但在途恒不清零（inFlight=${net.inFlight}）：应答根本没回来（传输/服务端挂死，#111 借连接家族 boot 同构），断点不在游戏回调链`);
        } else if (seen) {
          log(`    → 请求层见过它且在途已清零：应答已交付、完成回调链断（游戏侧没续跑），看下方最近网络事件的最后一跳`);
        } else {
          log(`    → 请求层从未见过它：zip 请求根本没发出（lime html5 17 并发上限排队 / loadLibrary 链断在请求前），看下方 lime 探针`);
        }
      }
      for (const l of settled.slice(-3)) {
        log(`  ${l.error ? `报错(${l.error})` : "完成"}于 ${((t - l.endAt) / 1000).toFixed(1)}s 前：${l.id}`);
      }
      const q = rep.limeQueue;
      if (q) {
        log(`  lime html5 请求层：activeRequests=${q.activeRequests}/${q.requestLimit} 队列=${q.queueLength} 项${q.queueLength ? `：${q.queuedUris.join(" | ")}` : ""}${q.activeRequests >= q.requestLimit ? "（并发上限打满——排队就是断点）" : ""}`);
      }
    }
    log(`  最近网络事件（尾 8）：${(net.recent || []).slice(-8).join(" | ") || "（无）"}`);
    if (missing.length) {
      log(`  缺失资源 ${missing.length} 条（#185 环境损坏家族）：${missing.slice(-3).join(" | ")}——先修 export/资产再跑，不是 flake`);
    } else {
      log(`  缺失资源 0 —— 排除缺文件/出网，按驱动级 boot-stall flake 处置：重跑即可，不算内容回归（handbook scenario-visual-gate「CI 误红处置」）`);
    }
  };

  // 视觉模式引导协议（#59 确定性虚拟钟的入口，规则见文件头「判定语义」）：
  // 时钟已冻结；真实等待在 sleep（真实毫秒）里发生，游戏无感。网络静默才泵
  // 帧——交付只会发生在驱动的 await 里（泵是同步 JS，单线程下二者不交错），
  // 应答处理器因此恒跑在未前进的虚拟时刻上。**Main 出生前也要泵**：Harness
  // 的 __openflFarmDrive 句柄在 Main 的第一个 ENTER_FRAME 才挂（shim/Harness.hx
  // markMainFirstFrame），而引导链（preloader 进度、xml 配装、Image src 载入）
  // 有真需要帧/定时器推进的环节——「等句柄出现才泵」是死循环（句柄要靠泵才
  // 出现），实测三次挂死两次。就绪 + BOOT_IDLE_STREAK 轮静默视为引导完成——
  // 此后游戏状态完全由泵帧计数决定。泵出的请求（网络静默被打破）自动重置
  // 静默计数，不会出现「边等应答边泵」的竞态。
  if (visual) {
    let streak = 0;
    let lastMuts = net.mutations;
    let lastRecent = 0;
    let rounds = 0;
    let mainAt = -1;
    let lastActivityAt = now(); // 最近一次网络动作/泵帧的真实时刻（静默窗起算点）
    // #211 boot-stall 疑似判定的计时：lastNetAt = 上次网络动作落地的真实时刻
    //（泵帧不重置它——stall 形态恰恰是「泵照走、网络永不动」）；ready 前静默
    // 满 BOOT_STALL_SUSPECT_MS 报取证，此后按 BOOT_STALL_REPORT_EVERY_MS 复报
    let lastNetAt = now();
    let nextStallReportAt = lastNetAt + BOOT_STALL_SUSPECT_MS;
    while (!globalThis.__openflFarmReady || streak < BOOT_IDLE_STREAK) {
      ++rounds;
      await sleep(BOOT_POLL_MS);
      const muts = net.mutations;
      // #211 疑似判定放在活动分支之前：inFlight>0 的「发出未答」形态也要能报
      //（该轮走 continue，放后面就永远测不到）。muts === lastMuts = 本轮静默。
      const stallIdleMs = now() - lastNetAt;
      if (!globalThis.__openflFarmReady && muts === lastMuts
        && stallIdleMs >= BOOT_STALL_SUSPECT_MS && now() >= nextStallReportAt) {
        nextStallReportAt = now() + BOOT_STALL_REPORT_EVERY_MS;
        reportBootStall(stallIdleMs);
      }
      if (net.inFlight > 0 || muts !== lastMuts) {
        if (muts !== lastMuts) {
          // 排障日志：每次网络动作落地时的泵帧计数。两次运行逐条对齐——分叉
          // 的那条就是「真实投递时序写进游戏时刻」的泄漏点（#59 确定性攻关）
          const acts = (net.recent || []).slice(lastRecent).join(" | ");
          lastRecent = (net.recent || []).length;
          log(`网络动作 #${muts} 于第 ${rounds} 轮（已泵 ${visual.stats().pumpedFrames} 帧，inFlight=${net.inFlight}）：${acts}`);
          // lastNetAt 只在网络动作真正落地（send/done 计入 mutations）时重置，
          // 与其头注「上次网络动作落地」的定义一致。**不能**随 inFlight>0 无条件
          // 重置：「发出未答」形态（#111 借连接未收到家族在 boot 期的同构形态）
          // inFlight 恒 >0 而 muts 冻结，无条件重置会把 stallIdleMs 永远刷回
          // ~BOOT_POLL_MS，60s 疑似阈值永远到不了——该形态的取证报告就此废掉
          //（#211 review 实证）。泵帧/静默窗计时（lastActivityAt）不受影响：
          // 它只管「什么时候可以泵」，inFlight>0 时本来就要继续等。
          lastNetAt = now();
        }
        lastMuts = muts;
        lastActivityAt = now();
        streak = 0;
        continue;
      }
      lastMuts = muts;
      // 静默窗（见 REAL_IDLE_BEFORE_PUMP_MS 注释）：窗内只继续轮询，不泵——
      // 真实异步收尾的落点就此从「第 k 泵前后掷硬币」变成「恒在第 k 泵后、
      // 第 k+1 泵前」。轮数不进窗判定（streak 照旧只认网络静默）。
      if (now() - lastActivityAt < REAL_IDLE_BEFORE_PUMP_MS) {
        continue;
      }
      const hd0 = globalThis.__openflFarmDrive;
      if (hd0 && hd0.stage) {
        if (mainAt < 0) {
          mainAt = rounds;
          log(`Main 于第 ${rounds} 轮出现`);
        }
        visual.bindStage(hd0.stage); // 幂等；首绑即校正帧时长（见 ScenarioVisual.hx）
      }
      visual.pump(1);
      lastActivityAt = now();
      if (process.env.SCENARIO_PROBE) {
        // 引导期逐泵探针：分叉的那一轮 = 泄漏发生的真实窗口（#59 确定性攻关）。
        // Main 未生时 stage 未绑、探针抛错——跳过即可（画布还只有 preloader）
        try {
          const ph = visual.probeHash(280, 20, 84, 44);
          log(`BPROBE r=${rounds} p=${visual.stats().pumpedFrames} h=${ph.hash} t=${ph.timers} rand=${ph.rand} m=${muts} e=${ph.elapsed.toFixed(2)}`);
          // SCENARIO_PROBE_DUMP=<目录>：方差区原始像素按泵落盘（家族取证——
          // 两家族各自的区域内容长什么样，逐像素比出差异的视觉成分）
          if (process.env.SCENARIO_PROBE_DUMP) {
            const img = visual.shot();
            const PX = 280, PY = 20, PW = 84, PH = 44;
            const rows = [];
            for (let y = PY; y < PY + PH; y++) {
              const row = [];
              for (let x = PX; x < PX + PW; x++) {
                const i = (img.width * y + x) * 4;
                row.push(`${img.pixels[i]},${img.pixels[i + 1]},${img.pixels[i + 2]},${img.pixels[i + 3]}`);
              }
              rows.push(row.join(" "));
            }
            mkdirSync(process.env.SCENARIO_PROBE_DUMP, { recursive: true });
            writeFileSync(join(process.env.SCENARIO_PROBE_DUMP, `p${visual.stats().pumpedFrames}.txt`),
              rows.join("\n") + "\n");
          }
        } catch { }
      }
      streak = globalThis.__openflFarmReady && net.mutations === muts ? streak + 1 : 0;
      if (rounds % 400 === 0) {
        log(`引导 ${rounds} 轮仍未完成：inFlight=${net.inFlight} muts=${muts} ready=${globalThis.__openflFarmReady} pumped=${visual.stats().pumpedFrames}`);
      }
    }
    log(`引导完成：就绪 + 网络静默 ${BOOT_IDLE_STREAK} 轮（boot 已泵 ${visual.stats().pumpedFrames} 帧，帧时长 ${visual.stats().frameStepMs}ms）`);
    if (process.env.SCENARIO_PROBE) {
      // 排障探针（#59 确定性攻关）：逐帧泵 + 方差区指纹 + 计数器序列，
      // 两次运行的 PROBE 行逐帧 diff，第一个分叉帧即泄漏起点。帧数独立开关：
      // SCENARIO_PROBE 的值同时会被当帧数用（=1 就只探 1 帧），引导期 BPROBE
      // 只想开启时用 SCENARIO_PROBE_FRAMES 控制帧数、SCENARIO_PROBE 写 on。
      const seq = visual.pumpProbe(Number(process.env.SCENARIO_PROBE_FRAMES) || Number(process.env.SCENARIO_PROBE) || 300, 280, 20, 84, 44);
      log(`PROBE ${JSON.stringify(seq)}`);
    }
  }

  const hd = globalThis.__openflFarmDrive;
  if (!hd || !hd.stage) {
    log("FAIL __openflFarmDrive 句柄缺失（shim/Harness.hx 未生效？），无法驱动");
    return 1;
  }
  const stage = hd.stage;

  // 排障心跳（SCENARIO_DEBUG=on）：真实 sleep 链每 5s 一行。死锁定界——
  // 心跳也停 = 进程事件循环被同步死循环卡死（定界在 real-async 完成链里）；
  // 心跳继续而步骤静默 = 等什么永远不来的异步。附网络/泵帧计数佐证在途态
  if (process.env.SCENARIO_DEBUG) {
    (async () => {
      for (let hb = 1; hb <= 120; hb++) {
        await sleep(5000);
        const tail = (net.recent || []).slice(-12).join(" | ");
        log(`HB ${hb} inFlight=${net.inFlight} muts=${net.mutations} pumped=${visual ? visual.stats().pumpedFrames : 0} recent=[${tail}]`);
      }
    })();
  }

  const walk = (o, fn, depth) => {
    if (!o || depth > 60) return;
    fn(o);
    for (const k of o.__children || []) walk(k, fn, depth + 1);
  };
  const findByClassName = (name) => {
    const out = [];
    walk(stage, (o) => {
      if (o.__class__ && o.__class__.__name__ === name) out.push(o);
    }, 0);
    return out;
  };
  // openfl DisplayObject 属性读取通道（// issue #144 探针实证 + #145 窗口
  // 观察复用）：x/y/alpha/visible/name/windowName 在 openfl 是 get/set 存取器，
  // Haxe 的 js 产物不给它们落物理字段、裸 JS 读恒 undefined——先调
  // get_<prop>()（bundle 里保留的物理方法），取不到再回落物理字段。
  // clickRefresh 的 get_name 注记同款坑；错误原样上抛（静默吞会让采样值
  // 变 undefined、JSON 落盘丢键，丢键静默坏基线）
  const acc = (o, prop) => {
    if (o == null) return undefined;
    const g = o[`get_${prop}`];
    if (typeof g === "function") return g.call(o);
    return o[prop];
  };
  // 窗口观察通道（// issue #145）：checkpoint.windows 声明的窗口名 →
  // 一条 {win, bmp} 观察。win = 按 windowName 找到的 BaseWindow（走
  // get_windowName() 存取器通道），采 x/y/visible；bmp = 开窗效果位图
  //（Move.In 的快照位图：TweenEffect.getSnap 位图代位渲染、真窗隐藏，
  // onComplete 离场复位，Move.hx:23-49），取窗的父容器（PopUpLayer——modal
  // 遮罩是 new Sprite()，不误中 Bitmap）的直接孩子里 openfl.display.Bitmap
  // 的**最新一个**（addChild 追加在尾部，效果位图最后上树），采 x/y/alpha。
  // 位图不在场（动效完成/未开）bmp=null——「有无位图」本身就是判定材料
  //（动效期 bmp 在场 ⇔ 真窗 visible=false）。窗没找到 win=null（按名
  // 追踪的诚实缺位——没开/已关，静默当在场会把关窗后的痕迹钉成开窗值）。
  // 多窗口（声明不止一个名字）：首个声明窗占 win/bmp 键，其余按窗口名挂
  // 同名键（本条只兑现单窗场景，键形规则先钉死防漂移）
  const sampleWindows = (names) => {
    const entry = { win: null, bmp: null };
    for (let widx = 0; widx < names.length; widx++) {
      const wname = names[widx];
      let winObj = null;
      walk(stage, (o) => {
        if (winObj == null && typeof o.get_windowName === "function" && o.get_windowName() === wname) winObj = o;
      }, 0);
      let winSample = null;
      let bmpSample = null;
      if (winObj != null) {
        const wx = acc(winObj, "x");
        const wy = acc(winObj, "y");
        const wv = acc(winObj, "visible");
        if (typeof wx !== "number" || typeof wy !== "number" || typeof wv !== "boolean") {
          throw new Error(`窗口 ${wname} 的 x/y/visible 存取器读取缺位（x=${wx} y=${wy} visible=${wv}）——通道坏了不许静默落盘`);
        }
        winSample = { x: wx, y: wy, visible: wv };
        const par = acc(winObj, "parent");
        if (par && par.__children) {
          let bmpObj = null;
          for (const c of par.__children) {
            if (c && c.__class__ && c.__class__.__name__ === "openfl.display.Bitmap") bmpObj = c;
          }
          if (bmpObj != null) {
            const bx = acc(bmpObj, "x");
            const by = acc(bmpObj, "y");
            const ba = acc(bmpObj, "alpha");
            if (typeof bx !== "number" || typeof by !== "number" || typeof ba !== "number") {
              throw new Error(`窗口 ${wname} 的效果位图 x/y/alpha 存取器读取缺位（x=${bx} y=${by} alpha=${ba}）——通道坏了不许静默落盘`);
            }
            bmpSample = { x: bx, y: by, alpha: ba };
          }
        }
      }
      if (widx === 0) {
        entry.win = winSample;
        entry.bmp = bmpSample;
      } else {
        entry[wname] = { win: winSample, bmp: bmpSample };
      }
    }
    return entry;
  };
  // 瓦片数据观察通道（// issue #228）：checkpoint.tiles 声明的渲染器类名 →
  // 按类名沿显示树收集实例（findByClassName 同一通道，clickBagItem 找
  // PackItem 同款），逐件采 {x, y, data}。x/y 走 acc() 存取器通道
  // （#144 同款坑，缺位即炸不许静默落盘）；data 走 acc() 先调 get_data()
  // （BaseTileItem 的 _item get/set 对），null ⇔ set_data 未触发（#228
  // 误译形态的格停构造态——null 本身就是判定材料，照录不判错），非 null 时
  // 读 WarehouseCrop 公开物理字段 _id/_lvl/_amount（importObject :43-48 的
  // cId/level/amount 三向）。每类内按 (y,x) 升序 = 行主序 = TileList 平铺
  // 绑定序（rebuild 瓦位公式 x=paddingH+tileWidth*列、y=paddingV+
  // tileHeight*行），多类各排各的、按声明序拼接。单次采样语义（不逐帧）见
  // visual 步的调用点注
  const sampleTiles = (names) => {
    const out = [];
    for (const cls of names) {
      const found = findByClassName(cls).map((o) => {
        const tx = acc(o, "x");
        const ty = acc(o, "y");
        if (typeof tx !== "number" || typeof ty !== "number") {
          throw new Error(`瓦件 ${cls} 的 x/y 存取器读取缺位（x=${tx} y=${ty}）——通道坏了不许静默落盘`);
        }
        const item = acc(o, "data");
        let data = null;
        if (item != null) {
          const id = item._id;
          const lvl = item._lvl;
          const amount = item._amount;
          if (typeof id !== "number" || typeof lvl !== "number" || typeof amount !== "number") {
            throw new Error(`瓦件 ${cls} 绑定对象缺 _id/_lvl/_amount（WarehouseCrop 公开字段——不是 WarehouseCrop 即通道接错，读到的 ${JSON.stringify(item)} 截头去尾）`);
          }
          data = { id: id, lvl: lvl, amount: amount };
        }
        return { x: tx, y: ty, data: data };
      });
      found.sort((a, b) => (a.y !== b.y ? a.y - b.y : a.x - b.x));
      out.push(...found);
    }
    return out;
  };
  const landsView = findByClassName("module.mainScene.farmLand.FarmLandsView")[0];
  const toolBar = findByClassName("module.uitools.widgets.ToolBar")[0];
  if (!landsView || !toolBar) {
    log("FAIL 启动后显示树里没有 ToolBar / FarmLandsView，无法驱动");
    return 1;
  }
  const model = () => landsView.m_controller.m_model;
  if (process.env.SCENARIO_DUMP_TREE && visual) {
    // 排障钩子（#59 确定性攻关）：打印与「截图方差区」（实测 enter 快照
    // x[284-359] y[26-60] 一带）相交的显示对象——跨跑换相位的到底是哪个
    let shown = 0;
    walk(stage, (o) => {
      try {
        if (typeof o.getBounds !== "function" && typeof o.get_bounds !== "function") return;
        // openfl js 产物的方法名：DisplayObject.getBounds 是驼峰（实测 bundle 里
        // get_bounds 0 处、getBounds 51 处），自家类的 getter 仍是蛇形
        const b = (typeof o.getBounds === "function" ? o.getBounds(stage) : o.get_bounds(stage));
        if (b == null || Number.isNaN(b.x)) return;
        const hit = !(b.x > 364 || b.y > 64 || b.x + b.width < 280 || b.y + b.height < 22);
        if (!hit && shown >= 12 && !process.env.SCENARIO_DUMP_TREE_ALL) return;
        shown++;
        log(`TREE ${o.__class__ && o.__class__.__name__} name=${String(o.name)}` +
          ` bounds=[${b.x.toFixed(1)},${b.y.toFixed(1)},${(b.x + b.width).toFixed(1)},${(b.y + b.height).toFixed(1)}]` +
          ` alpha=${o.alpha} visible=${o.visible}${hit ? " HIT" : ""}`);
      } catch { /* 无 bounds/未上树的跳过 */ }
    }, 0);
  }
  const cursorCtrl = () => landsView.m_controller.m_module.get_app().get_farmView().get_cursorCtrl();
  const landOf = (i) => landsView.m_items.find((it) => it.get_index() === i);
  const clickLand = (land) => {
    const kids = (land.__children || []).filter(Boolean);
    const soil = kids.find((c) => c.parent === land && c.name !== "__reclaim__"
      && !String(c.__class__ ? c.__class__.__name__ : "").match(/Crop$|Byproduct/));
    if (!soil) {
      throw new Error(`地块项下没有可点子节点（LandTile 底图缺失？）：` +
        kids.map((c) => `${c.__class__ && c.__class__.__name__}:${c.name}`).join(", "));
    }
    soil.dispatchEvent(new hd.MouseEvent("click"));
  };
  // 检查点时刻的界面状态：FarmLandModel.m_farmlandData[place] 的模型字段
  const readLand = (place) => {
    const f = model().m_farmlandData[place];
    return { cId: f._cId, cropStatus: f._cropStatus, humidity: f._humidity };
  };
  // task 状态（issue #108）：WelcomeModel 的 m_currentTaskID/m_currentTaskFlag。
  // 读取链与原版对应——WelcomeController.initialze 挂 MSG_STARTUP_DATA 后建
  // WelcomeView（m_view）装进 model（WelcomeController.as:27-39/75-87）；
  // WelcomeView 在模块容器里、随时沿显示树可达。Haxe private 字段在 js 产物
  // 是普通属性（landsView.m_controller 同款先例）
  const readTask = () => {
    const view = findByClassName("module.task.welcome.WelcomeView")[0];
    const m = view && view._controller && view._controller.m_model;
    // 不可达返回 null（matchState 判红在 mismatch 里，比中途崩驱动更能保住记录）
    if (!m) return null;
    return { taskId: m.m_currentTaskID, taskFlag: m.m_currentTaskFlag };
  };
  // help 引导根（help0316_fla.MainTimeline = WelcomeView._helpLoader.content，
  // LocalSwfLoader 装库后的库根时间轴，见 HelpGuideWiring.attach）。
  // 首选类名直查（swf 库实例化按 formatClassName resolveClass 命中翻译类，
  // tasks.md「help 库」节）；查不到回落结构探测（_helpLoader.content 字段链）
  const findGuideRoot = () => {
    const byName = findByClassName("help0316_fla.MainTimeline")[0];
    if (byName) return byName;
    const view = findByClassName("module.task.welcome.WelcomeView")[0];
    const content = view && view._helpLoader && view._helpLoader.content;
    return (content && content.page5 != null) ? content : null;
  };
  // 沿祖先链全 visible：合成点击不做命中测试（clickTool 同形态），
  // 原版 UI 里点不到隐藏按钮——visible 门是「驱动该页」的忠实等价。
  // openfl 的 visible 是 Haxe accessor（编译成 get_visible/set_visible 方法 +
  // __visible 支撑字段），裸读 .visible 在 js 产物上恒 undefined——第一版按
  // 裸属性写，五页全判「可见」、翻页四连全点回 page1（run1 实测）
  const visOf = (o) => {
    if (typeof o.get_visible === "function") return !!o.get_visible();
    if (typeof o.__visible === "boolean") return o.__visible;
    return o.visible !== false;
  };
  const visibleInTree = (o) => {
    for (let p = o; p; p = p.parent) {
      if (!visOf(p)) return false;
    }
    return true;
  };
  const waitFor = async (pred, ms) => {
    const end = now() + ms;
    while (now() < end) {
      if (pred()) return true;
      await sleep(100);
    }
    return pred();
  };
  // myncLog 是追加写，缓存解析结果避免轮询反复 parse
  const reqCache = [];
  const reqAt = (i) => reqCache[i] || (reqCache[i] = logEntryToRequest(myncLog[i]));

  // 操作步骤：执行器原语（词表见文件头格式契约）
  const actions = {
    waitForReady: async (a) => {
      if (!globalThis.__openflFarmReady) {
        throw new Error("__openflFarmReady 未置位（nodeboot --drive 本就在就绪后接管，这里只作守卫）");
      }
    },
    clickLand: async (a) => {
      if (a.setCursor) {
        cursorCtrl().setCursor(a.setCursor.name, a.setCursor.args || "");
        log(`step 光标：${a.setCursor.name}(${a.setCursor.args || ""})`);
      }
      if (a.keyUp) {
        stage.dispatchEvent(new hd.KeyboardEvent("keyUp", true, false, 0, a.keyUp.keyCode));
        log(`step 按键：keyUp keyCode=${a.keyUp.keyCode}`);
      }
      if (a.clickTool) {
        toolBar._tools[a.clickTool.index].dispatchEvent(new hd.MouseEvent("click"));
        log(`step 点工具：ToolBar._tools[${a.clickTool.index}]`);
      }
      const land = landOf(a.place);
      if (!land) throw new Error(`找不到地块 ${a.place}（LandItemRender.index）`);
      clickLand(land);
    },
    // issue #108：驱动 help 新手引导。开窗路径的 legacy 出处：
    //  - 翻页：page1_9.as:23-26（nextButton CLICK → dispatchEvent
    //    "nextButtonClick"）→ MainTimeline.as:48-71 nextClick 五页全隐后
    //    按 currentTarget 显下一页；帧脚本的等价执行归 HelpGuideWiring.attach
    //    （openfl 不执行 swf 内部 ABC，issue #65）。page5 无 nextButton
    //    （五页只有 1-4 翻向下一页，下一页/上一页/关闭的 swf 布线见
    //    help0316_fla 各类头注）
    //  - 关闭：page5_1.as:26-29 closeButton2 CLICK → dispatchEvent(new Event(
    //    "closeEvent", true))——bubbles=true 是全引导唯一冒泡点，沿页 →
    //    content（库根时间轴）冒泡，WelcomeView.onLoadHelpCompleted 挂在
    //    content 上的裸串 "closeEvent" 监听接到（WelcomeView.as:250-256），
    //    onGuideFinished（:56-75）走 CMD_WELCOME_END + startNewTask +
    //    showWindow → acceptNewTask → winCtrl.open 开窗链
    // kind "next"：点当前可见页（1-4）的 nextButton；"close"：点 page5 的
    // closeButton2。合成 CLICK 直派按钮本体（clickTool 同形态，不做命中
    // 测试）；visible 门替代命中测试判「该点哪页」
    clickGuide: async (a) => {
      const root = findGuideRoot();
      if (!root) throw new Error("help 引导不在显示树（showNewGuide 未播？welcome!=1）");
      let target = null;
      let label = "";
      if (a.kind === "next") {
        for (let i = 1; i <= 4; i++) {
          const page = root["page" + i];
          if (page && page.nextButton && visibleInTree(page)) {
            target = page.nextButton;
            label = `page${i}.nextButton`;
            break;
          }
        }
        if (!target) throw new Error("没有可见页可翻（page1-4 全隐或 nextButton 未接线）");
      } else if (a.kind === "close") {
        if (!root.page5) throw new Error("引导根没有 page5（五页子件未回填）");
        if (!visibleInTree(root.page5)) throw new Error("page5 不可见——必须先翻页到末页再关");
        target = root.page5.closeButton2;
        label = "page5.closeButton2";
        if (!target) throw new Error("page5.closeButton2 缺失（帧脚本未接线，HelpGuideWiring？）");
      } else {
        throw new Error(`clickGuide.kind=${a.kind} 不在词表（next|close）`);
      }
      target.dispatchEvent(new hd.MouseEvent("click"));
      log(`step 点引导：${label}`);
    },
    // issue #108：通用符号点击——按类名沿显示树找实例、沿字段路径取目标后
    // 派发合成 CLICK。开窗路径的 legacy 出处（领取任务窗的「接受」钮）：
    // WelcomeTaskWindow.as:165-189 init 建 _confirmButton 挂 CLICK →
    // confirmButtonClick（ConfirmWindow.as:146-157：enabled 门 → close →
    // _confirmFn）→ WelcomeView.onAcceptTask（:306-309）→ WelcomeModel.
    // acceptTask（:123-126）发 CMD_ACCEPT_TASK（ServerServices:129
    // mod=task&act=accept）。路径是字段名数组（沿实例逐段直下），
    // 合成事件形态同 clickTool
    clickSymbol: async (a) => {
      const roots = findByClassName(a.className);
      if (!roots.length) throw new Error(`显示树里没有 ${a.className}（窗口未开/类名不符）`);
      let target = roots[0];
      const segs = a.path || [];
      for (const seg of segs) {
        target = target == null ? null : target[seg];
        if (target == null) throw new Error(`${a.className}.${segs.join(".")} 在 ${seg} 处断链`);
      }
      if (typeof target.dispatchEvent !== "function") {
        throw new Error(`${a.className}.${segs.join(".")} 不是 EventDispatcher（无法派发 CLICK）`);
      }
      // 排障探针（SCENARIO_DEBUG=on）：读 enabled/get_enabled、窗侧 _confirmFn、
      // 监听者簿记——「点了没反应」时定位断在 enabled 门/confirmFn 缺位/监听未挂
      if (process.env.SCENARIO_DEBUG) {
        const en = typeof target.get_enabled === "function" ? target.get_enabled() : target._enabled;
        log(`DBG pre-click enabled=${en} cls=${target.__class__ && target.__class__.__name__}`);
        let w = roots[0];
        log(`DBG win inited=${w._inited} confirmFn=${typeof w._confirmFn} data=${JSON.stringify(Object.keys(w.data || {}))}`);
      }
      target.dispatchEvent(new hd.MouseEvent("click"));
      if (process.env.SCENARIO_DEBUG) {
        log(`DBG post-click returned（dispatchEvent 未抛、未死循环）`);
      }
      log(`step 点符号：${a.className}.${segs.join(".")}`);
    },
    // clickRefresh（// issue #143）：直点刷新悬浮按钮本体——shim.RefreshButton
    // 自挂 CLICK 监听（ToolBar 工具按钮直点同款模式），经 drive 句柄导航到
    // LAYER_TOPMOST（Consts.LAYER_TOPMOST 的层名是原版字面 "Top Most Layer"，
    // FarmStage.hx:233）找 name=="__refresh__" 的孩子。name 不能用裸读
    //（openfl 的 name 是 get/set 存取器，js 产物对裸 JS 无物理字段、
    // 裸读恒 undefined——get_name()/getChildByName 方法名在 bundle 里保留，
    // 与 landOf 的 it.get_index() 同款读取通道）
    clickRefresh: async (a) => {
      let layer = null;
      walk(stage, (o) => {
        if (!layer && typeof o.get_name === "function" && o.get_name() === "Top Most Layer") layer = o;
      }, 0);
      if (!layer) {
        throw new Error("显示树里没有 Top Most Layer 层（FarmStage 未建层？）");
      }
      const target = typeof layer.getChildByName === "function" ? layer.getChildByName("__refresh__") : null;
      if (!target) {
        throw new Error("LAYER_TOPMOST 下没有 name=__refresh__ 的刷新按钮（shim.RefreshButton.install 未挂上？）");
      }
      target.dispatchEvent(new hd.MouseEvent("click"));
      log(`step 点刷新按钮：__refresh__`);
    },
    // openWindow（// issue #145）：直点导航条第 index 个按钮本体——按钮自挂
    // CLICK 监听（ToolBar 工具按钮直点同款模式），真实链：NavigationBar 按钮
    // CLICK else 支派 ViewEvent.CHILD_CLICK → FarmApplication.hx:939 loadLater
    // 懒加载模块（首开先下载模块、onModuleLoadSuccess 补发存起的消息，窗口在
    // 补发里开）→ <Module>Controller.onShow<Window> data==null 支 winCtrl.open。
    // **索引定位是 issue 指令**：按钮 name 是 openfl get/set 存取器，裸 JS 读
    // 恒 undefined（#144 探针 acc() 存取器通道实证按钮在树、恰 1 个——非翻译
    // 缺陷，不另开 issue）；m_buttons 是 Haxe private 字段 = js 产物里的物理
    // 属性（landsView.m_controller.m_model 同款读取通道）
    openWindow: async (a) => {
      const nav = findByClassName("module.uitools.widgets.NavigationBar")[0];
      if (!nav) {
        throw new Error("显示树里没有 NavigationBar（启动链未建导航条？）");
      }
      if (!Array.isArray(nav.m_buttons) || nav.m_buttons.length === 0) {
        throw new Error("NavigationBar.m_buttons 缺失或为空（构造未入列——QPLUS/WB 分支？）");
      }
      const idx = a.index;
      if (typeof idx !== "number" || idx < 0 || idx >= nav.m_buttons.length) {
        throw new Error(`openWindow index=${idx} 越界（m_buttons 共 ${nav.m_buttons.length} 个）`);
      }
      const btn = nav.m_buttons[idx];
      if (!btn || typeof btn.dispatchEvent !== "function") {
        throw new Error(`NavigationBar.m_buttons[${idx}] 不是可派发对象（${btn == null ? "null" : typeof btn}）`);
      }
      btn.dispatchEvent(new hd.MouseEvent("click"));
      log(`step 点导航条按钮：NavigationBar.m_buttons[${idx}]`);
    },
    // clickTool（// issue #141）：直点工具条第 index 个按钮本体——与 clickLand
    // 的 clickTool 前缀同一派发形态（ToolBar._tools[i].dispatchEvent，上面的
    // clickLand 分支），但作为独立步骤原语存在：开背包（TOOL_PACK=5，
    // ToolBar.hx:47 → MODULE_EVENT_CLICK_PACK）这类「点工具、不点地块」的
    // 操作在词表里此前只能当 clickLand 前缀用，背包场景需要它单独成步。
    // 可选子键 stageMouse={x,y}：点击前写 stage.__mouseX/__mouseY（openfl
    // Stage.hx 的 @:noCompletion 私有背字段，js 产物里是物理字段可写）——
    // 背包条 MyBagView.adjustPosition（:414-421）在 ADDED_TO_STAGE 读
    // stage.mouseX 定位（x = mouseX - 宽/2），nodeboot 没有真鼠标、不钉就
    // NaN 落画布外，连拍/快照里背包条整个不可见（#140 drive-bagbadge.mjs
    // 同款钉点 430/300）。钉点随场景声明走、只影响声明它的这一步，
    // plant.json 等既有场景不声明 stageMouse 不受扰（FarmLandsView 的
    // hitTestPoint(mouseX) 命中面同理不波及）
    clickTool: async (a) => {
      const idx = a.index;
      if (typeof idx !== "number" || idx < 0 || !Array.isArray(toolBar._tools) || idx >= toolBar._tools.length) {
        throw new Error(`clickTool index=${idx} 越界（ToolBar._tools 共 ${(toolBar._tools || []).length} 个）`);
      }
      if (a.stageMouse) {
        if (typeof a.stageMouse.x !== "number" || typeof a.stageMouse.y !== "number") {
          throw new Error(`clickTool.stageMouse 要 {x,y} 数值对，实测 ${JSON.stringify(a.stageMouse)}`);
        }
        stage.__mouseX = a.stageMouse.x;
        stage.__mouseY = a.stageMouse.y;
        log(`step 钉舞台鼠标：(${a.stageMouse.x},${a.stageMouse.y})`);
      }
      const btn = toolBar._tools[idx];
      if (!btn || typeof btn.dispatchEvent !== "function") {
        throw new Error(`ToolBar._tools[${idx}] 不是可派发对象（${btn == null ? "null" : typeof btn}）`);
      }
      btn.dispatchEvent(new hd.MouseEvent("click"));
      log(`step 点工具条按钮：ToolBar._tools[${idx}]`);
    },
    // clickBagItem（// issue #141）：点背包格瓦片——显示树里定位 MyBagView
    // 列表的 PackItem 实例（HList 按 dataProvider 建瓦片，MyBagView.hx:280-293
    // createList；种子页 fillterType("normal") 过滤 ITEM_TYPE_SEED="1"
    // （Consts.hx:299）、保持模型序＝应答行序），往第 index 个瓦片派
    // CLICK——与 clickTool 的 _tools[i].dispatchEvent 同形（issue 指令）。
    // 真实链：PackItem.onChildClick 的素材装载门（m_material.loaded==false
    // 早退，PackItem.hx:50-52）在 #139 的 Crop_<id>_Seed shim 类注册
    //（#167，762 个）后同步通过 → ViewEvent.CHILD_CLICK 冒泡（:62）到
    // MyBagView.onChildClick（:156-174）→ setCursor(CURSOR_STYLE_CROPSEED,
    // "1," + cId)——与 plant.json 的 setCursor("CursorCropSeed","1,2") 前缀
    // 同一落点，即「背包选种」与「直设光标」在种植点击处汇合（issue
    // #118 的链路断点由此回归覆盖）。
    // 瓦片在前一步的应答屏障里同步建好，这里仍 waitFor 兜底
    // （drive-bagbadge.mjs:41 同款），超时上抛不静默
    clickBagItem: async (a) => {
      const idx = a.index;
      if (typeof idx !== "number" || idx < 0) {
        throw new Error(`clickBagItem index=${idx} 不是非负整数`);
      }
      const ok = await waitFor(() => findByClassName("module.warehouse.bag.PackItem").length > idx, 8000);
      const items = findByClassName("module.warehouse.bag.PackItem");
      if (!ok || idx >= items.length) {
        throw new Error(`背包瓦片没出现或不足 ${idx + 1} 个（实测 ${items.length} 个——背包数据未到/列表为空？）`);
      }
      items[idx].dispatchEvent(new hd.MouseEvent("click"));
      log(`step 点背包瓦片：PackItem[${idx}]`);
    },
  };

  log(`场景 ${scenario.name}：${scenario.steps.map((s) => s.name).join("→")}`);
  const steps = [];
  let cursor = 0; // 期望请求的步序游标（只进不退）
  for (const step of scenario.steps) {
    const errs = [];
    const stepT0 = now();
    // 1. 执行操作步骤
    const fn = actions[step.action.type];
    if (!fn) {
      errs.push(`action.type=${step.action.type} 不在执行器原语词表（waitForReady|clickLand|clickTool|clickBagItem|clickGuide|clickSymbol|clickRefresh|openWindow）`);
    } else {
      try {
        await fn(step.action);
      } catch (e) {
        errs.push(`action ${step.action.type} 执行异常：${e && e.message}`);
      }
    }
    // 2. 期望请求：按序等到出现（或超时判红）。游标从上一步命中的下一位起，
    //    步间夹杂的启动期请求（getNotice/getoutput）不影响子序列
    const findFrom = (from, exp) => {
      for (let i = from; i < myncLog.length; i++) {
        if (matchRequest(reqAt(i), exp.mod, exp.act, exp.params)) return i;
      }
      return -1;
    };
    for (const exp of step.checkpoint.requests) {
      await waitFor(() => findFrom(cursor, exp) >= 0, REQ_TIMEOUT_MS);
      if (process.env.SCENARIO_DEBUG) log(`DBG step ${step.name} 请求等待结束（命中 ${findFrom(cursor, exp)}）`);
      const idx = findFrom(cursor, exp);
      if (idx < 0) {
        errs.push(`未发出 ${exp.mod}/${exp.act}（期望参数 ${JSON.stringify(exp.params)}）`);
      } else {
        log(`step ${step.name} 请求命中 requests[${idx}]：${exp.mod}/${exp.act} ${JSON.stringify(reqAt(idx).params)}`);
        cursor = idx + 1;
      }
    }
    // 3. 应答处理屏障（// issue #112 顺序重排：视觉检查点先行，状态检查后移）。
    //    定时器驱动链（一键收获的多数组应答进 FarmLandModel harvestAll() 的
    //    400ms 节拍 Timer——onHarvestAllTimer 首地同步、第二块地起的 cropStatus
    //    落地靠虚拟钟推进，FarmLandModel.as:1245/:1864-1900）在冻结钟下只有
    //    泵帧才前进，而连拍本身就是「泵帧 + 拍摄」：先拍后查状态，节拍在连拍
    //    窗内自然推进，连拍窗同时覆盖两地飘字的完整上浮（旧顺序「先等状态」
    //    要么死锁、要么把首地飘字耗尽在等状态的泵帧里，连拍只剩节拍后半）。
    //    同步落地链（种/浇/单收：应答处理器当帧落地）在屏障时点上状态已就位，
    //    先拍后查不改变任何数值、屏障期间一帧不泵——连拍起点的虚拟时刻与旧
    //    顺序逐字一致，既有基线不受这段重排影响。
    //    屏障替代旧顺序里状态等待的隐式副作用（应答处理器已跑完才开拍）：
    //    net.inFlight==0（FIFO 释放语义下 inFlight 归零 = 应答已交付且处理器
    //    已同步跑完，nodeboot.mjs drainPending）+ 最后一次网络动作静默满一扇窗
    //   （应答触发的素材加载等真实异步收尾恒落在屏障内，不进连拍窗——与引导
    //    协议同一层，scenario.mjs 头注）。静默窗与超时取 DRAIN_* 常量（
    //    // issue #108 的排干语义与屏障合并为这一层：net.mutations 覆盖「发送
    //    +完成」两侧，一轮窗内发送又完成的请求也逃不掉；inFlight=0 是必要
    //    条件不是充分条件——完成回调里同步再发新请求时 inFlight 可能恰好
    //    经过 0；排到上限还静不下来按步失败判红，不许烤不稳定基线）。
    //    实测状态只记场景声明过的键（lands 逐声明地块、task 仅声明过才落键，
    //    // issue #108）——未声明不落键，plant 基线形态不变（文件头契约）
    const wantState = step.checkpoint.state || {};
    const wantLands = wantState.lands || {};
    const wantTask = wantState.task || null;
    // hostMoney 词表键（// issue #230，refresh-money 场景的刷新回填金币判定）：
    // host._money 经 harness 注入的 readHostMoney 窄口读取（Session 单例非显示
    // 对象、沿显示树走不到，shim/Harness.hx 类头注）。0 是合法金币值——判
    // 声明存在性用 hasOwnProperty，真值判会把 0 当未声明静默丢键
    const wantHostMoney = Object.prototype.hasOwnProperty.call(wantState, "hostMoney");
    const flatten = (o, prefix) => Object.entries(o || {}).flatMap(([k, v]) =>
      v != null && typeof v === "object" ? flatten(v, `${prefix}${k}.`) : [`${prefix}${k}`]);
    const wantFields = flatten(wantState, "");
    const snapshot = () => {
      const state = { lands: {} };
      for (const p of Object.keys(wantLands)) state.lands[p] = readLand(p);
      if (wantTask) state.task = readTask();
      if (wantHostMoney) state.hostMoney = typeof hd.readHostMoney === "function" ? hd.readHostMoney() : null;
      return state;
    };
    if (visual && errs.length === 0) {
      const bend = now() + DRAIN_TIMEOUT_MS;
      let quietSince = -1; // 网络静默窗起算点（真实毫秒；-1 = 窗口未开）
      let lastMuts = net.mutations;
      let quiet = false;
      while (!quiet && now() < bend) {
        if (net.mutations !== lastMuts) {
          lastMuts = net.mutations;
          quietSince = -1; // 任何网络动作重置静默窗（与引导协议同一条）
        } else if (net.inFlight === 0) {
          if (quietSince < 0) quietSince = now();
          if (now() - quietSince >= DRAIN_IDLE_MS) quiet = true;
        }
        if (!quiet) await sleep(50);
      }
      if (!quiet) errs.push(`应答处理屏障超时（${DRAIN_TIMEOUT_MS / 1000}s 内未静默：inFlight=${net.inFlight} muts=${net.mutations}——应答处理器未跑完或有请求挂着，不许烤不稳定基线）`);
    }
    // 4. 视觉检查点（#59）：按声明的拍法采（screenshot 单张 / burst 连拍，
    //    拍法解析错按步失败处理）。记录只带指纹与曲线；帧像素留在进程内只
    //    供自检注入用（compareBurst 的像素级比对也因此只在进程内做）。
    //    SCENARIO_DUMP_SHOTS=<目录> 时每张另存原始 RGBA（排障用：两次跑的
    //    dump 逐像素比出漂移坐标，不入库）
    let visualSection = null;
    let dumpIdx = 0;
    const dumpShot = (img) => {
      if (!dumpDir) return;
      writeFileSync(join(dumpDir, `${steps.length}-${step.name}.${dumpIdx++}.rgba`),
        Buffer.from(img.pixels));
    };
    if (visual) {
      try {
        const spec = visual.specOf(step.checkpoint);
        // 排干语义已并入步骤 3 的应答处理屏障（DRAIN_* 常量同款闸门，屏障
        // 注释有合并说明——捕获前排干网络是 #108 对 #112 屏障的加强而非
        // 第二道等门：两条件（inFlight=0 且 mutations 静默满窗）在屏障出口
        // 已成立，此处重等只是空转）
        if (process.env.SCENARIO_DEBUG) log(`DBG visual begin ${step.name} spec=${spec.kind}@${spec.count}`);
        // SCENARIO_DEBUG=on 时视觉三步（settle/shot|burst/hash）各打进出
        // 探针行——「步骤末静默超时」类死锁靠最后一行定格在哪定界
        // 窗口观察通道（// issue #145，opt-in——缺省不采集不进记录，既有
        // 基线不受影响）：checkpoint.windows = 按 windowName 追踪的窗口名
        // 数组。错形态按步失败炸（显式声明的错值不静默当无声明——
        // SceneShotPlan 的 screenshot 错值同款立场，静默 = 门禁缺拍）
        let winNames = null;
        if (step.checkpoint && Object.prototype.hasOwnProperty.call(step.checkpoint, "windows")) {
          const w = step.checkpoint.windows;
          if (!Array.isArray(w) || w.length === 0 || w.some((n) => typeof n !== "string" || n === "")) {
            throw new Error(`windows 声明必须是非空字符串数组（收到 ${JSON.stringify(w)}）`);
          }
          winNames = w;
        }
        // 瓦片数据观察（// issue #228，opt-in 同 windows）：checkpoint.tiles =
        // 瓦件渲染器全类名数组，错形态按步失败炸（显式声明的错值不静默当无
        // 声明——静默 = 门禁缺拍）
        let tileNames = null;
        if (step.checkpoint && Object.prototype.hasOwnProperty.call(step.checkpoint, "tiles")) {
          const t = step.checkpoint.tiles;
          if (!Array.isArray(t) || t.length === 0 || t.some((n) => typeof n !== "string" || n === "")) {
            throw new Error(`tiles 声明必须是非空字符串数组（瓦件渲染器全类名；收到 ${JSON.stringify(t)}）`);
          }
          tileNames = t;
        }
        let tileObserved = null;
        const winTrace = [];
        // t0 样本（windowsTrace 条目 0）：应答处理屏障之后、settle 前置泵
        // 之前——冻结钟下开窗 Tween（TweenLite.from immediateRender）建立后
        // 一帧未泵，p=0 起点只有这里可观测（settle 泵之后再采，首见帧已是
        // 41.67/300，84 的起点被泵吃掉——采样契约见
        // test/WarehouseScenarioContractTest.hx 类头）
        if (winNames) winTrace.push(sampleWindows(winNames));
        // tilesObserved 的单次采样（// issue #228）：同在应答处理屏障之后
        // （visual 步开头，排干语义已并入步骤 3 屏障）。绑定随应答同步落地
        // ——onCropsLoaded → EVENT_DATA_CHANGED（WarehouseModel.hx:968）
        // → WarehouseView.onDataChanged :432 → PlantsPage.dataList →
        // TileList.dataProvider（TileBase.hx:235 直调 rebuild+layout 同步链，
        // 无帧延迟；_scrollRect 已在 addChild→ADDED→init→setSize
        // →updateScrollRect 里先行换算成 494×260，首建瓦件不因此丢格）。
        // 不逐帧不拍像素：瓦片物料图走 FrameTimer setIconDelay 延迟挂载
        // （PlantRenderItem.hx:144-149），像素指纹对绑定错位不敏感，钉
        // data 才钉得住 #228 的回归（合同测试 test_runner_declares_…
        // 的采样契约）
        if (tileNames) tileObserved = sampleTiles(tileNames);
        visual.settle(spec.kind === "burst" ? SETTLE_BURST_PRE : SETTLE_SHOT_FRAMES);
        if (process.env.SCENARIO_DEBUG) log(`DBG visual settle done ${step.name}`);
        if (spec.kind === "screenshot") {
          const img = visual.shot();
          if (process.env.SCENARIO_DEBUG) log(`DBG visual shot done ${step.name}`);
          if (winNames) winTrace.push(sampleWindows(winNames));
          dumpShot(img);
          visualSection = {
            kind: "screenshot", intervalMs: 0, count: 1,
            frames: [{ hash: visual.hash(img), width: img.width, height: img.height }],
            curve: [],
          };
        } else {
          const per = visual.framesForMs(spec.intervalMs);
          // 声明了 windows 的连拍走 burstObserved（逐拍完成即同步采样——拍点
          // 的虚拟时刻上采，泵与采样同一原子段；burst 委托同一实现，泵序单一
          // 来源，未声明 windows 的既有场景走原 burst 通道逐字不变）
          const b = winNames
            ? visual.burstObserved(spec.count, per, () => winTrace.push(sampleWindows(winNames)))
            : visual.burst(spec.count, per);
          if (process.env.SCENARIO_DEBUG) log(`DBG visual burst done ${step.name}`);
          for (const f of b.frames) dumpShot(f);
          visualSection = {
            kind: "burst", intervalMs: spec.intervalMs, count: spec.count,
            frames: b.frames.map((f) => ({ hash: visual.hash(f), width: f.width, height: f.height })),
            curve: b.curve,
          };
          // 区域能量拍法（// issue #112）：声明了 region 的连拍在全帧曲线之外
          // 再录区域内曲线——顶栏附属飘字（x100,y60/x240,y17，PersonInfo.as:506/
          // :518）的机器钉，全帧曲线被地块/场景动效淹没不可分离。记录侧同形
          // 携带 region 回声（拍法如实携带，两侧同构）+ regionCurve（长度 =
          // count-1，与全帧 curve 同一条对齐规则）。解析/越界错由 specOf/
          // curveRegion 上抛，按步失败处理
          if (spec.region) {
            visualSection.region = {
              x: spec.region.x, y: spec.region.y,
              width: spec.region.width, height: spec.region.height,
            };
            visualSection.regionCurve = visual.curveRegion(b.frames, spec.region);
          }
          // 对齐门（SceneShotDiff.recordMatches，与离线复验同语义）：拍多少张
          // 就该记多少张、曲线点数恰为张数-1
          if (!visual.recordMatches(spec, b.frames.length, b.curve.length)) {
            errs.push(`连拍记录与声明不对齐（帧 ${b.frames.length}/${spec.count}、曲线 ${b.curve.length}/${spec.count - 1}）`);
          }
          // --self-check 注入（首个 burst 检查点）：冻住连拍 → 能量归零，两级
          // 判定必须红——门禁有牙的证明（issue #59 完成标准 2）
          if (selfCheck && !selfCheckResult) {
            selfCheckResult = buildSelfCheck(step.name, b, visual.frozenBurst(spec.count), visual);
          }
        }
        // windows 回声（两侧同构——拍法如实携带，#112 region 回声同款）+
        // windowsTrace（t0 + 每拍一采样，长度 = 拍数+1）入记录；opt-in——
        // 未声明 windows 的步一个键都不落，既有基线不受影响
        if (winNames && visualSection) {
          visualSection.windows = winNames.slice();
          visualSection.windowsTrace = winTrace;
        }
        // tiles 回声 + tilesObserved（// issue #228 绑定基线）同段落入记录；
        // opt-in——未声明 tiles 的步一个键都不落（judgeRecord 对声明的步缺
        // tilesObserved 判红，不静默绿）
        if (tileNames && visualSection) {
          visualSection.tiles = tileNames.slice();
          visualSection.tilesObserved = tileObserved;
        }
      } catch (e) {
        errs.push(`视觉检查点失败：${e && e.message}`);
      }
    }
    // 5. 期望状态：视觉检查点之后再查（连拍的泵帧已带节拍链走完应走的
    //    虚拟时长，一键收获第二块地此刻已落地）。仍未落地时按「网络静默才
    //    泵」逐帧推进（比连拍窗更长的定时器链——本轮至多 1 帧、闸门与屏障
    //    同款；泵数由链需要的虚拟时长决定而非墙钟，循环出口确定。同步链
    //    首轮即中、一帧不泵）；超时按实测快照判红
    if (wantFields.length && errs.length === 0) {
      const end = now() + STATE_TIMEOUT_MS;
      let quietSince = -1;
      let lastMuts = net.mutations;
      let settled = matchState(wantState, snapshot());
      while (!settled && now() < end) {
        if (net.mutations !== lastMuts) {
          lastMuts = net.mutations;
          quietSince = -1;
        } else if (net.inFlight === 0) {
          if (quietSince < 0) quietSince = now();
          if (visual && now() - quietSince >= REAL_IDLE_BEFORE_PUMP_MS) {
            visual.pump(1);
          }
        }
        await sleep(100);
        settled = matchState(wantState, snapshot());
      }
      if (process.env.SCENARIO_DEBUG) log(`DBG step ${step.name} 状态等待结束（settled=${settled}）`);
      if (!settled) errs.push(`期望状态未落地：${wantFields.join("/")}`);
    }
    const observed = wantFields.length ? snapshot() : {};
    if (errs.length === 0 && wantFields.length && !matchState(wantState, observed)) {
      errs.push(`实测状态不满足期望：${JSON.stringify(observed)}`);
    }
    steps.push({
      name: step.name, pass: errs.length === 0, failures: errs,
      // 无声明状态的步保持 {lands:{}} 旧形态（plant 基线零漂移）；
      // 有声明的步按 snapshot 形态落（lands + 声明过的 task，#108）
      state: wantFields.length ? observed : { lands: {} }, visual: visualSection,
    });
    log(`${errs.length === 0 ? "PASS" : "FAIL"} step ${step.name}` +
      `（${((now() - stepT0) / 1000).toFixed(1)}s）` +
      (wantFields.length ? ` state=${JSON.stringify(observed)}` : "") +
      (errs.length ? ` —— ${errs.join("；")}` : ""));
  }

  // 请求序列快照 + 整份判红（操作计数/白名单，与离线复验同款）
  const requests = myncLog.map(logEntryToRequest);
  const acts = expectedFarmActs(scenario);
  const counts = {};
  for (const r of requests) {
    if (r.mod === "farmlandstatus") counts[r.act] = (counts[r.act] || 0) + 1;
  }
  for (const [act, n] of Object.entries(acts)) {
    if (counts[act] !== n) failures.push(`farmlandstatus act=${act} 共 ${counts[act] || 0} 次，期望恰好 ${n} 次`);
  }
  for (const act of Object.keys(counts)) {
    if (!acts[act] && act !== "getoutput") {
      failures.push(`farmlandstatus act=${act} 在场景操作+启动 getoutput 之外（多驱动了一步）`);
    }
  }
  for (const s of steps) {
    if (!s.pass) failures.push(`step ${s.name}：${s.failures.join("；")}`);
  }

  // 视觉环境指纹（#59）：泵帧数/帧时长/采集常量/解码覆盖计数——协议或通道
  // 漂移（帧率改了、解码少了、settle 常量动了）都会在这里先红，不用等画面
  // 对不上再猜。两侧同构：字段就是驱动用的这组常量与 stats() 计数。
  // 键集由 VISUAL_FINGERPRINT_KEYS / VISUAL_FINGERPRINT_COVERAGE_KEYS 两条
  // 声明常量驱动（// issue #113：声明即采集源——键的增删必须改声明 +
  // CANONICAL 登记账 + 全量重采基线三方同步，否则契约门红）
  let visualMeta = null;
  if (visual) {
    const st = visual.stats();
    const coverageAll = {
      png: st.png, jpg: st.jpg, decodeFail: st.decodeFail,
      fillTextCalls: st.fillTextCalls, fallbackImageSources: st.fallbackImageSources,
    };
    const coverage = {};
    for (const k of VISUAL_FINGERPRINT_COVERAGE_KEYS) coverage[k] = coverageAll[k];
    const metaAll = {
      frameStepMs: st.frameStepMs,
      settleShot: SETTLE_SHOT_FRAMES,
      settleBurstPre: SETTLE_BURST_PRE,
      bootIdleStreak: BOOT_IDLE_STREAK,
      realIdleBeforePumpMs: REAL_IDLE_BEFORE_PUMP_MS,
      pumpedFrames: st.pumpedFrames,
      coverage,
    };
    visualMeta = {};
    for (const k of VISUAL_FINGERPRINT_KEYS) visualMeta[k] = metaAll[k];
  }
  // 自检注入结论判红（门禁失牙 = 红修，不许绿着过）
  if (selfCheckResult) {
    if (selfCheckResult.pass) {
      log(`自检（${selfCheckResult.step}）：冻住连拍注入已红（frameFails=${selfCheckResult.frameFails}、` +
        `曲线 ${JSON.stringify(selfCheckResult.curveBaseline)} → 全零）——门禁有牙`);
    } else {
      failures.push(`自检（${selfCheckResult.step}）：注入未红或基线无动画` +
        `（curveBaseline=${JSON.stringify(selfCheckResult.curveBaseline)}` +
        ` curveCurrent=${JSON.stringify(selfCheckResult.curveCurrent)}` +
        ` frameFails=${selfCheckResult.frameFails}）——门禁失牙`);
    }
  }

  const record = { scenario: scenario.name, requests };
  if (visualMeta) record.visual = visualMeta;
  // fillText 逐字记录（// issue #113 漂移定性；env 门控 SCENARIO_LOG_TEXT=1，
  // 见 SoftCanvasContext.fillTextLog）——TEXTLOG 行给排障 grep/diff，不进记录
  if (visual && visual.textLog && process.env.SCENARIO_LOG_TEXT === "1") {
    for (const line of visual.textLog()) log(`TEXTLOG ${line}`);
  }
  if (selfCheckResult) record.selfCheck = selfCheckResult;
  record.steps = steps;
  writeFileSync(outPath, JSON.stringify(record, null, 2) + "\n");
  log(`记录已写出：${outPath}（${requests.length} 条请求）`);
  if (failures.length) {
    for (const f of failures) log("FAIL " + f);
    return 1;
  }
  return 0;
}

// ---------------------------------------------------------------- CLI

function usage() {
  console.log(`用法：
  node tools/scenario.mjs run <scenario.json> [--out <record.json>] [--settle <秒>] [--drive-timeout <秒>] [--timeout <秒>] [--self-check] [--update-record]
  node tools/scenario.mjs --self-check <scenario.json> [...同 run 的参数]   # run --self-check 的等价短打
  node tools/scenario.mjs diff <a.record.json> <b.record.json>`);
}

function argOf(args, key, dflt) {
  const i = args.indexOf(key);
  return i >= 0 ? args[i + 1] : dflt;
}

async function cmdRun(args, selfCheckFlag) {
  const selfCheck = selfCheckFlag || args.includes("--self-check");
  const updateRecord = args.includes("--update-record");
  const scenarioPath = resolve(args[0]);
  const scenario = JSON.parse(readFileSync(scenarioPath, "utf8"));
  const outPath = resolve(argOf(args, "--out",
    join(dirname(scenarioPath), `${scenario.name}.record.json`)));
  // 新鲜记录先落 <out>.fresh.json：全绿才搬进 <out>——有红的时候基线不动
  //（自回归的旧基线是诊断材料），新鲜记录留在 fresh 供检视。child 超时/崩了
  // 没落盘时，先删陈货再跑——上次跑剩下的 fresh 不能冒充本次（判绿假阴）
  const freshPath = `${outPath}.fresh.json`;
  if (existsSync(freshPath)) rmSync(freshPath);
  console.log(`[scenario] run：${scenarioPath} → ${outPath}${selfCheck ? "（--self-check）" : ""}`);
  // 视觉引导模块（#59）：先编后跑（nodeboot --visual 在游戏 bundle 前执行它，
  // 顺序语义见 nodeboot.mjs 的 --visual 说明；haxe 失败 = 基建坏，退 2）
  try {
    execFileSync("haxe", ["-cp", "tools", "-lib", "format", "-js", VISUAL_BOOT,
      "-main", "ScenarioVisual"], { cwd: REPO, stdio: ["ignore", "pipe", "pipe"] });
  } catch (e) {
    console.log(`[scenario] FAIL visual-boot 编译失败（haxe -cp tools -lib format -js ${VISUAL_BOOT} -main ScenarioVisual）：${e && (e.stderr || e.message)}`);
    return 2;
  }
  // 自回归基线：跑**之前**读旧记录（跑完要拿它比对；--update-record 是有意
  // 重建，不比）
  let baseline = null;
  if (!updateRecord && existsSync(outPath)) {
    try {
      baseline = JSON.parse(readFileSync(outPath, "utf8"));
    } catch {
      baseline = null; // 旧基线坏了当没有：本次跑重立
    }
  }
  // SCENARIO_PROF=<目录>（排障开关，不入交付语义）：子进程带 --cpu-prof 跑，
  // 死锁/饿死的同步 CPU 栈靠采样说话——信号处理器在 jam 下同样饿死，只有
  // 采样器（独立线程）看得到
  const profArgs = process.env.SCENARIO_PROF
    ? ["--cpu-prof", `--cpu-prof-dir=${process.env.SCENARIO_PROF}`]
    : [];
  const child = spawn(process.execPath, [
    ...profArgs,
    NODEBOOT,
    "--drive", fileURLToPath(import.meta.url),
    "--visual",
    "--settle", String(argOf(args, "--settle", 3)),
    // 预算默认 480s（#108 实证）：node 软件渲染下单场景全链 130-200s 是常态
    // （哈希走 node crypto 快路后；慢路时代 240s 预算被墙钟方差撞线，伪死锁），
    // 翻倍余量只影响真死循环的报案延迟，不影响判定语义
    "--drive-timeout", String(argOf(args, "--drive-timeout", 480)),
    "--timeout", String(argOf(args, "--timeout", 60)),
  ], {
    stdio: "inherit",
    env: {
      ...process.env,
      SCENARIO_PATH: scenarioPath,
      RECORD_OUT: freshPath,
      SCENARIO_SELFCHECK: selfCheck ? "1" : "",
      // boot 初始态覆盖（// issue #112 场景扩容机制）：场景声明
      // userRunFixture 时 nodeboot 用它当 mync user/run 应答与整包回落
      // ——uid=1 快照的初始态不满足场景前提时（一键收获要多块成熟地），
      // 偏离按「最小改动」做进场景专属 fixture，共享的 mync-user-run.json
      // 不动（plant 的单地形态是它的判定前提）
      MYNC_USER_RUN_FIXTURE: scenario.userRunFixture || "",
      // 整名 mod 覆盖（// issue #228 userRunFixture 向无 act CGI 模的推广）：
      // 场景顶层 modFixtures 的每个 mod → nodeboot 整名层的
      // MYNC_MOD_FIXTURE_<mod>（优先于共享 mync-<mod>.json 命中）。uid=1
      // 快照是诚实快照（仓库 fruit=NULL → crop:[]），场景判定前提需要非空
      // 数据时偏离做进变体 fixture，共享整名件不动
      ...Object.fromEntries(Object.entries(scenario.modFixtures || {})
        .map(([mod, fileName]) => [`MYNC_MOD_FIXTURE_${mod}`, fileName])),
    },
  });
  const code = await new Promise((r) => child.on("exit", (c) => r(c ?? 1)));
  // 离线复验落盘的记录（与驱动内判定同语义，双保险：记录文件本身可判定）
  let fresh = null;
  let judgeErrs = [];
  try {
    fresh = JSON.parse(readFileSync(freshPath, "utf8"));
  } catch (e) {
    judgeErrs = [`记录不可读（${e && e.message}）——驱动是否中途崩了？`];
  }
  if (fresh) judgeErrs = judgeRecord(scenario, fresh, { visual: true });
  if (judgeErrs.length) {
    for (const e of judgeErrs) console.log(`[scenario] FAIL(复验) ${e}`);
  } else {
    console.log(`[scenario] 复验通过：${scenario.steps.length} 步全绿`);
  }
  // 视觉自回归判定（#59 完成标准 1 的主体）：旧基线 vs 新鲜记录——逐张帧
  // 指纹 + 能量曲线逐点 + 环境指纹
  let visualErrs = [];
  let report = [];
  if (baseline && fresh) {
    const cmp = compareVisualBaseline(baseline, fresh);
    if (cmp.legacyOnly) {
      console.log("[scenario] 旧基线无视觉段（#59 之前的记录）——本次跑建立视觉基线");
    } else {
      visualErrs = cmp.errs;
      report = cmp.report;
    }
  } else if (!fresh) {
    // 驱动没落 fresh（崩了/超时，见上面的 FAIL(复验) 记录不可读）——别再误报
    // 「无旧基线」，旧基线在不在跟 fresh 缺失是两回事
  } else {
    console.log(updateRecord
      ? "[scenario] --update-record：跳过比对，直接重立基线"
      : "[scenario] 无旧基线——本次跑建立基线");
  }
  if (report.length) {
    console.log(`[scenario] 视觉自回归报告（${report.length} 个视觉检查点）：`);
    for (const r of report) {
      console.log(`  step ${r.step}：${r.kind === "burst"
        ? `连拍 ${r.frames} 张、能量曲线 [${r.curve.join(", ")}]`
        : "单张"} ${r.ok ? "✓" : "✗"}`);
    }
  }
  for (const e of visualErrs) console.log(`[scenario] FAIL(视觉) ${e}`);
  const green = code === 0 && judgeErrs.length === 0 && visualErrs.length === 0;
  // --self-check 是门禁有牙的元验证（记录里多 selfCheck 段），不是基线采集——
  // 绿了也不落盘，基线保持普通跑的干净形态
  if (green && !selfCheck) {
    if (existsSync(freshPath)) renameSync(freshPath, outPath);
    console.log(`[scenario] 基线已落盘：${outPath}`);
  } else if (existsSync(freshPath)) {
    console.log(selfCheck
      ? `[scenario] 自检绿：新鲜记录留在 ${freshPath}（自检不落基线）`
      : `[scenario] 基线未动（有红）：新鲜记录留在 ${freshPath}`);
  }
  return green ? 0 : 1;
}

function cmdDiff(args) {
  const a = JSON.parse(readFileSync(resolve(args[0]), "utf8"));
  const b = JSON.parse(readFileSync(resolve(args[1]), "utf8"));
  const first = diffRecords(a, b);
  if (!first) {
    console.log(`[scenario] diff 一致：${(a.requests || []).length} 条请求、${(a.steps || []).length} 步全同`);
    return 0;
  }
  console.log(`[scenario] diff 第一处不一致：${first}`);
  return 1;
}

// 直接作为主程序执行时才跑 CLI（被 nodeboot --drive import 时 argv[1] 是
// nodeboot.mjs，跳过）
const isMain = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  let argv = process.argv.slice(2);
  // --self-check 可作首参短打（完成标准 2 的验牙入口，等价 run --self-check）。
  // 只剥随后的 run 不够：usage() 文档的「--self-check <scenario.json>」形态
  // 会把场景路径当 sub 命令落 usage 退 1（实测复现）——无 run 时补回 run
  let selfCheck = false;
  if (argv[0] === "--self-check") {
    selfCheck = true;
    argv = argv.slice(1);
    if (argv[0] !== "run") argv = ["run", ...argv];
  }
  const [sub, ...rest] = argv;
  let code = 1;
  if (sub === "run" && rest[0]) code = await cmdRun(rest, selfCheck);
  else if (sub === "diff" && rest[0] && rest[1]) code = cmdDiff(rest);
  else usage();
  process.exit(code);
}

export default drive;
