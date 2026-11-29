# 牧场动物与地块（mc/view/farm/{animals,land}，Master2）

牧场（Master2_v_142）的动物场景件族与地块容器族，issue #91 翻译
（15 类 ~3.7k 行）。legacy 出处
`decompiled/Master2_v_142/scripts/mc/view/farm/animals/` 与
`mc/view/farm/land/`。命令层派单（动物操作 CGI、serial/下标双键控）
见 [pasture-commands.md](pasture-commands.md)；科研所族（HouseStatus/
升级槽位研究的消费侧在 land 提示件里）见
[pasture-research.md](pasture-research.md)；光标/素材底座见
[pasture-cursor.md](pasture-cursor.md) /
[pasture-libs.md](pasture-libs.md)。

## 动物族（animals，6 类）

- **Animal**（477 行，游走红肉状态机）：`changeState` 的速度算术
  `_movx/_movy` 先重置 1.6 再 `+= (status-5)/6`——status 越接近 6
  走越快；方位表 `_posArray=["upleft","upright","downleft","downright",
  "stop"]` 指名下标（!=-1）优先、否则 `random>0.4` 落 stop。`_x/_y`
  是**步进量非坐标**（AnimalManager.onTimer 里 `x += _x` 累加）。
  `setStatus` 换装：素材 `Animal_<type>_<status>` 缺位时挂
  dataLoading 并 `RSLManager.requestClass` 回补——**回调就是
  setStatus 自己**（素材到位后整段重跑）；SHENGCHAN(4) 状态重挂
  层件 [0] 后清 delay 链早退不 mov。`stopMov` 的
  stop+摘监听+置 null+waitingShengChan=false **全在
  `if(_delayTime)` 块内**、setState(4) 恒行——别把赋值挪出 if。
- **AnimalManager**（458 行）：Timer(100) 心跳 `onTimer` 全体游走
  +越界压回 `_moveRectagle` 四边。`animals` setter 为**每个**
  status==4 动物写 `farmData.farmOperate`——**循环无 break**，多只
  生产动物时末只生效（后写覆盖先写是钉点）。`getTime` 三档格式化：
  >=3600 → `toFixed(1)+"小时"`、>=60 → `toFixed(0)+"分钟"`、
  <=60 → 原值+"秒钟"。
- **Hunter**（407 行，看守员）：`mp` 气泡文案从 GetCropID.getHunterMP
  取（ini guard 表），`stopWork` 的 `setTimeout(this.mp,5200,"nowork")`
  是 AS3 **多余传参**形态——As3.setTimeout 不收参数，闭包包裹
  （PORT-NOTE 在类内）。
- **HunterInfo/HunterFoodWindow/Fly**：悬停提示（工资倒计时
  天/小时分段 html，mY 上抬 70）、工资卡购买窗（Tool_5_101 素材位）、
  蚊子件（百步匀速 flyTo，`distory` 原文拼写照抄）。

## 地块族（land，9 类）

- **Pasturelands**（860 行，地块容器）——见下方「容器件」节。
- **ProductContainer/GrassCutter/NPContainer/House**：产物容器（内联
  `product` 类同文件——**命名落大写 Product**：Haxe 类型名在一切类型
  位置（var 标注/cast/new/typedef）都必须大写字母开头，小写段被语法
  按模块路径解析（probe 实证三态全 Unexpected）——先例
  AddButtonWindow 的 winButton→WinButton）、食槽四级 gotoAndStop、
  NPC/广告容器、窝棚外壳（34 行，addAnimal/onMouseUp 是原版空体照抄）。
- **AnimalInfo/ProductInfo/HunterInfo 悬停提示三件套**：name/status
  分支拼 html。要点：
  - AnimalInfo 的时间碎片 **h 非空吞秒**（t=h+m 无秒段，h 空才
    m+s）——7265 秒拼 "2小时1分" 不带秒；素材名 **"Animalnfo" 缺
    I 是原文**照抄。growBar 宽度档值按 status 1/2/5 取 INI
    `nextTime` 逗号串 [0]/[1]/[4] 下标、余 0——档值 0 恒满宽 138。
    **整个 data setter 主体包在 try{}catch 空体里**（原文如此）——
    缺素材/缺 xml/缺子件全部静默。
  - ProductInfo 的 food 分支 `"饲料 剩余:"+n` 是 **ASCII 冒号**；
    house1/2 分支从 HouseStatus den/shed 串 `substring(lastIndexOf
    ("_")+1, lastIndexOf("."))` 取尾段分 ok/ing/余三态；尾扫动物表
    追加 "动物生产中，请稍后收获！" **无 `<br>` 直拼**。
  - 三件套 mY 上抬量不对称：AnimalInfo -30、ProductInfo -50、
    HunterInfo -70——族内钉点，别「统一」。
- **ClockOperateFloating/FarmOperateFloating**（浮动钟/操作反馈条）：
  生产倒计时钟 start 的 `_timer==null && _t>0` 双闸——_t<=0 或已有
  表走 `Float.close` 自闭链；onTimer 的 growTimeNext==0 或 >15 同样
  自闭。`mc.view.main.floating.Float` **与 Haxe 内建 Float 撞名**——
  一律全限定调用（见下「坑」）。

## 容器件的结构约定

- **ProductContainer** 内联 `product` 类与宿主同文件
  （ProductContainer.hx 内二类，Haxe 侧落大写 `Product`——语法约束
  见上）；`num` 等动态属性写走 `shim.ClipProps` 侧表。静态
  `mouseE/_foodClick` 是跨实例共享位。
- **Pasturelands** 是地块显示树总装：动物槽位/窝棚/食槽/蚊子/广告
  的挂接序与坐标全部原文逐字——视觉参数零自由。

## 本族特有的坑

- **eval 的 Dynamic 存取器抹平**（#91 实测新坑）：`Array<Dynamic>`
  元素经 Dynamic 接收者读 `.data` 时，**属性存取器（get/set）被抹平
  成字段查找返 null**——AnimalManager 原文 `this._animals[i].data`
  裸动态链在 eval 全灭（typed 直读正常）。分流：逐元素先
  `cast arr[i]` 入 **Animal 类型化槽位**再读写（onTimer/animals
  setter/beatAnimal/farmOperate 的查表环全部此法，PORT-NOTE 在
  onTimer 头注）。scan_dyn_writes 对同文件多作用域同名 `_locN_`
  的跨作用域误报是已知形态（lessons 既有条）——Hunter.hx 三条
  hit（confirmFn/tipType/tipArgument）皆为此类，接收者声明行是真
  类型，不修。
- **openfl Loader.load 在 eval 无应用实例环境裸调用崩**：load 首行
  读 `Lib.current.loaderInfo.url`——eval 下 Lib.current 是裸
  MovieClip、loaderInfo 为 null。所有 `new Loader().load(...)` 调用
  点（HunterInfo/ProductInfo/AnimalInfo 的图标链）加
  `if (Lib.current != null && Lib.current.loaderInfo != null)` 闸 +
  PORT-NOTE——真部署进棚后恒非空，行为零偏差；test/support 的
  RecordingLoader 替身条同款根因。
- **字段初始化器在 createEmptyInstance 真空实例上跳过**（ctor 也跳）
  ——测试真空驱动时 `_posArray` 等带初值字段为 null，point-of-use
  懒回填（`// PORT-NOTE(初值回填)`，Animal.changeState/ResearchModel
  fr 同款先例）。这不是测试特判：原文 ctor 路径必过初始化，懒回填
  是同一语义的等价物。
- **As3.toFixed 的 digits==0 曾全量 +1**（#91 修掉）：旧实现小数段
  进位判 `fracStr.length > 0` 在 digits==0 时恒真（"0" 长度 1）——
  AnimalManager.getTime "1分钟"→"2分钟"。修复后 digits==0 走专用
  通道直返 rounded 整数。**main 上依赖 toFixed(x, 0) 错误行为的
  代码不存在**（getTime 是首个 digits=0 消费方）。
- **ClockOperateFloating 的 `_t:Float = 10`**：ctor 原文
  `sec.text = param1` 先写初值再存 `_animal/_t`——顺序照抄（素材
  子件写在数据前）。
