# 类型感知机器门（dyn-access，issue #182）

typed AST 扫 src 里「经 Dynamic / Reflect 访问 openfl 存取器属性」的差集
机器门——hxcpp 真机闪退族（#177/#178）的收口。原版没有对应物（机器门，
无 legacy 出处；判式出处 issue #182）。被动进 `src/` 的 Dynamic/Reflect
代码、或被 `bash tools/scan_dyn_access.sh` 拦下时读本页。

## 为什么存在

- **同一族真机闪退，三层防线全漏**：#177（`AddMoneyFloating` ctor 的
  `addValue.width = 100`，接收者 Dynamic——hxcpp 上 Dynamic 字段写不走
  setter，抛 `Invalid field:width` 闪退）与 #178（`Container.drawBackGround`
  的 `Reflect.field(this.content, "graphics")`——hxcpp 上 Reflect.field 不
  调 getter **恒 null**，下一行空引用）都是「在 hxcpp 上经 Dynamic 访问
  openfl 存取器属性」。html5 上两者都不炸：openfl 只在 `#if openfljs` 下给
  原型装 JS 存取器（openfl 9.5.2 display/DisplayObject.hx:1031-1033、
  text/TextField.hx:732-734、display/Sprite.hx:142-149），所以 eval 单测、
  html5 构建、web-smoke 全绿，**只有真机现形**，每轮复现超 15 分钟。
- 三层防线各自漏的理由：CLAUDE.md 的「禁止 Dynamic 接收者字段裸写」靠自觉
  （#9 写飘字代码时规矩已在照样写出）；`tools/scan_dyn_writes.py` 是无类型
  正则（强类型接收者也报、全仓数百条命中淹没真问题，且只扫写不扫读）；
  `tools/scan_cpp_typer.sh`（#61）只抓 typer 错误（Dynamic 访问类型层合法）。
- 这正是根因定式第 4 步「机器门收口」：规矩机械化成带类型信息的门，
  基线登记既有命中、差集报红。

## 交付形态：判式单源的三层 + 宏半边

| 层 | 文件 | 职责 |
|---|---|---|
| 判式（纯逻辑） | `tools/tools/DynAccessVerdict.hx` | DYN-ACCESS 扫描行解析、基线键、差集判定、首跑登记、注入自检恰等判据、基线 JSON 形状；契约由 `test/tools/DynAccessVerdictTest.hx` 钉死（`haxe test.hxml`） |
| 扫描器（宏） | `tools/tools/DynAccessMacro.hx` | cpp typer 全量 include（#61 同一 recipe，行变换复用 `CppTyperPlan`）的同一次 typer 运行挂 `Context.onAfterTyping`，遍历 TypedExpr；存取器名集合从 openfl 类型**机械导出**（不手写清单） |
| 脚本侧胶水 | `tools/tools/DynAccessScan.hx` | 扫描 hxml 装配、差集/自检收尾、首跑登记、ci-injection 临时件生成与两腿判定收尾、退出码 |
| 入口壳 | `tools/scan_dyn_access.sh` | 一条命令；退出码 0 干净 / 1 命中或自检红 / 2 环境错 |

**改判式只能改 `DynAccessVerdict`**；扫描面（哪些 AST 形状算命中）只能改
`DynAccessMacro`——两侧的分工边界：宏管「类型感知的发射」，判式管「文本
通道的判定」，判式不持存取器名单、不解释 kind（不透明键段）。

## 扫描面与命中判据

- **写**：`TBinop(OpAssign 或 OpAssignOp, TField(_, FDynamic(name)), _)`——
  接收者静态类型是 Dynamic 的字段写。强类型接收者是 `FInstance` 不是
  `FDynamic`，**天然不命中**（scan_dyn_writes 的误报问题就此消掉）。
- **读**：`Reflect.field(_, "<常量串>")` 与 `Reflect.setField(_, "<常量串>", _)`
  调用；字段名非常量串（变量拼出来的）静态不可判，不发射。
- 命中判据：`name ∈ openfl 存取器属性名集合`。集合由宏在 init-macro 期
  机械导出：classpath 上 openfl/display/ 与 openfl/text/ 直接 .hx（不含
  `_internal` 子树）中，**DisplayObject 及其子类**的 read 或 write 为
  AccCall 的 FVar 字段名。导出结果（多少个名、来自多少个类）打在扫描输出
  的 `dyn-access-props:` 行（非命中行，不进判式）。
- **fn（键里的外层函数名）**＝命中所在的类字段名：方法是方法名、构造器是
  `"new"`、字段初始化挂字段名；局部闭包不单独开归属（issue「外层函数」）。

## 明确不收的面（边界，扩面只动宏）

- **Dynamic 读**存取器（`d.width` 右值）：hxcpp 行为仓内尚无实证（#177 栈
  只证明写；#178 证明的是 Reflect.field 读）——未实证、不发射。
- `d.prop++`/`d.prop--`（TUnop OpIncrement/OpDecrement）：同是写语义但
  issue 点名只收 OpAssign/OpAssignOp；仓内零此形态（2026-12-06 实测）。
- 非存取器名的 Dynamic 写（tipText 类）：hxcpp 同样抛 Invalid field，但
  名字级无法区分「素材剪辑」与「协议匿名对象」（后者 cpp 上合法）——
  scan_dyn_writes.py 保留不删，仍作 triage 线索。
- `#if html5` 分支：cpp 扫描不类型化这些分支——分支里的写本就上不了 cpp。

## 基线与差集

- 基线 `tools/dyn-access-baseline.json`：`{"_comment":…,"entries":{键: 计数}}`，
  键 = `file|fn|kind|prop`（**行号不进键**——行号漂移稳健；计数在值位）。
- 判据：基线外命中（新键，或同键超出登记计数）退 1 打 file:line；基线有、
  现在消失/缩水的只提示「可摘」**不报红**（swf-code-baseline.json 登记账
  形态——修掉存量命中不该被门拦住）。计数覆盖按组内行序前 N 条，与喂入
  序无关（跨运行确定）。
- 再登记：`bash tools/scan_dyn_access.sh --register`（写前打 diff；残树——
  typer 未过全量——胶水拒登退 2，部分树的命中缺失会把存量键全推成可摘，
  差集是假象）。

## 注入自检

- 三个红样本 + 一个绿样本在 `tools/fixtures/dyn-access/`（**不进 src**）：
  两个是 #177/#178 修复前原形（`addValue.width = 100`、
  `Reflect.field(sprite, "graphics")`），第三个补 reflectSet 分支；
  绿样本 `cast(addValue, TextField).width = 100`（强类型 FInstance 写）
  必须零命中。
- fixture 文件与命中行号是契约，**fixture 头注与 `DynAccessScan.
  expectedFixtureHits` 双钉**——改 fixture 行布局必须同步期望面。
- 恰等判据：红样本没红＝门没牙；绿样本命中/红样本多报＝门误伤；都红。
- 独立快跑：`bash tools/scan_dyn_access.sh --self-check`（只扫 fixture 树，
  秒级到十几秒；全量扫描里自检同跑，两面互不埋）。

## CI 接线（#262）

- **门交付 ≠ 门生效**：#182 扫描器与基线都进了 main，但没接
  `tools/ci-gates.sh`——门在、牙齿没装，#245/#246/#247 三个翻译批次合并
  就把 19 笔 Dynamic 裸读带进了 main（全在基线登记面外，机器差集事后
  才补收口，issue #262）。此后本门是 ci-gates.sh 的 [3/5] 步：
  `bash tools/scan_dyn_access.sh --ci-injection`，rc≠0 直接红——内容门
  不走「gate 基建问题非渲染回归」的基建分流标注（它拦的是代码缺陷不是
  基建），定位行在扫描器自己的输出里。
- **ci-injection 的形状**：临时注入件先落 src/（模板与注入笔期望五元组
  双钉在 `DynAccessScan` 的 `INJECT_TEMPLATE`/`INJECT_HIT`，行位是契约），
  同一棵树跑**一次**全量 typer 扫描，跑完即删（trap 兜底，勿入库）；
  命中清单剥两份——剥掉注入件命中即净树面（注入件是独立新模块，不扰动
  其他文件的发射），全量即注入后面——喂 `DynAccessVerdict.ciInjection`
  两腿判定（判式契约 `test/tools/DynAccessCiGateTest.hx`）：
  - **前提腿**＝净树差集（内容门本体）：基线外/超计数命中逐条定位红；
  - **证明腿**＝注入笔恰红：注入后差集与 `[注入笔]` 多重集恰等——
    注入笔没红（门没牙/没造到基线外）、多红（临时件多造/模板行位漂移）
    都红。注入件被登记进基线骗过证明腿也会红（注入笔没红面）。
- fixture 自检在该模式照跑（judge 模式同款）——宏发射面漂移不该只有
  注入笔这一处能抓。

## 登记分流：命中不都是要修的（#262）

- **每笔先对照反编译原文**（该属性在原版 AS3 里挂在什么上）再选通道：
  - 挂在 **openfl 显示对象**上（DisplayObject/TextField 存取器，#178 形
    读恒 null、#177 形写抛 Invalid field）→ 必须修，CLAUDE.md 三选一：
    openfl 真属性 `cast` 真类型 / 原版动态属性 `shim.ClipProps` 侧表 /
    时间轴具名子件 `As3.childOf`；
  - 挂在**数据载荷**上（协议回包、Settings 配置对象、事件 data、窗口
    data 参数——cpp 上匿名对象是真字段读：不炸、不改语义，即 issue 原文
    的「by-design 安全」）→ `--register` 登记进基线，PR 说明逐笔写理由。
    登记不是遮羞布，是分类账：接收者类型对不上时基线条目就是误登，
    下一轮对账会现形。
- **#262 批次**：#245/#246/#247 带入的 19 笔全是 reflectGet 数据载荷读
  （折 14 键；登记后基线 202 键/295 计数，2026-12-19）——cards 五文件是
  `Settings.getCardsGameReward(...)` 配置对象读 name/type
  （CardsGameController.as:93-99 原形）、HealthConfirmWindow 是窗口 data
  载荷读 text（HealthConfirmWindow.as:81-83）、wild 四文件是 EvtAPI 事件
  data 载荷与动物数据载荷读 type（CmdSetup.as:164-167、
  FarmStage.as onChange、WildAnimal.as:211/338/402）。零修复、全登记，
  逐笔理由见该 PR 说明。
- **`--register` 整盘重建基线**（不保留可摘键）：登记前先看 judge 输出
  有没有「可摘」行——有就是有存量键缩水/消失，register 会把它们静默
  摘掉；正常收口（只增不改）时 diff 应是纯增量。基线文件是工作树改动，
  对它的 git checkout 会连登记一起回退。

## 用法

```bash
bash tools/scan_dyn_access.sh              # 全量扫描 + 差集 + 自检（分钟级）
bash tools/scan_dyn_access.sh --self-check # 只跑自检（快，迭代扫描器用）
bash tools/scan_dyn_access.sh --register   # 全量扫描后把 src 命中再登记进基线
bash tools/scan_dyn_access.sh --ci-injection # 净树差集 + 注入笔恰红两腿判定（CI 步）
```

前置：`export/html5/haxe/debug.hxml` 不在时壳侧先跑
`haxelib run openfl build Project.xml html5` 生成（scan_cpp_typer.sh 同一段）。

**构建互斥（#359）**：自拉构建那一小段在 `tools/buildmutex.py` 锁的临界区
里——microbuild 在跑（或另一扫描门在自拉构建）时扫描门等
`SCAN_BUILD_LOCK_TIMEOUT`（默认 30s，0=立即拒跑）后拒跑退 2 并给指引，
反过来 microbuild 会等扫描门的构建收工（--lock-timeout 默认 1800s）。
typer 扫描本体只写各自 /tmp 工作目录、不入锁；无竞争拿放毫秒级。并发
不互斥会把 obj/libraries/*.zip 交叉腐蚀（lessons 2026-12-23 #322 条实证
133 件截断 zip）；锁语义/陈锁自愈/伪进程夹具自检
（`python3 tools/buildmutex.py --self-test`）都在该文件头注。

## 坑

- **cpp typer 未过全量时本门退 2 拒绝判定**：include 树有 typer 错误时
  类型化不完整、命中缺失，差集会把存量键全推成「可摘」假象。尾巴判据
  （hxcpp 未装的 Build failed 两行）在场才进差集——先过
  `bash tools/scan_cpp_typer.sh` 把类型层修绿再来。
- **命中落在 src/ 与 fixture 前缀之外＝装配漂移退 2**：install 的 scopes 与
  胶水分拣前缀是同一对常量；出现第三前缀说明 include/cp 装配漂移，命中
  会静默落出判定面（假绿），失败方向一致走环境错。
- **openfl/lime 库内部的 Dynamic 用法不进扫描面**：库 classpath 是绝对路径，
  pos.file 前缀天然不匹配 `src/`——作用域过滤靠前缀白名单不靠黑名单。
- eval 上 `Reflect.isObject(字符串)` 为 true——基线 JSON 形状校验要显式排
  String/Array（`'"x"'` 这类顶层形状不然静默放行，DynAccessVerdict 类头
  同钉）。
- **inline 函数的命中归属可能算在调用点函数上**：Haxe 的 `inline` 方法在
  typed AST 里把函数体拷贝进调用方表达式树——被内联函数体里的 Dynamic
  写会在调用方字段名下再 emit 一次（fn 归属偏移、计数偏多）。基线是同一
  扫描器产出的自洽账（同源同形重扫不差），拦新增的牙不受影响；真要精确
  归属时按行号回看源码，别按 fn 段机械对账。
- 闭包（TFunction）不单独开归属：局部函数里的命中归包住它的类字段
  （issue 原文「外层函数」），所以 fn 段不一定是有名方法本身。
