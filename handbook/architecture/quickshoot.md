# 快速拍照与健康模式（quickshoot_v_0 功能 swf：module.quickshoot + module.health）

一个 swf 装两个功能：快速拍照（截屏合成/上传）与健康模式（定时防沉迷开关
窗）。#246 整片翻译，`decompiled quickshoot_v_0/scripts/`，15 类见
`spec/modules/quickshoot-ui.json`。**休眠交付**：main3 侧入口桩
ModuleQuickShoot 是 activities 模块保留批的 stub（不在本清单），#246
零改动——原版 onModuleLoadSuccess 反射接入**两个**控制器
（`module.quickshoot.QuickShootController` 与 `module.health.HealthController`，
spec note 0/8）未接线，翻译真身全族编译期零引用，功能不可达属预期，
接线是后续独立立项的事。

## DCE 锚与符号 shim

- 两控制器 + 入口壳 `QuickShootWrapper`（swf 文档类空壳）+ 素材符号
  `CameraShootWindow`/`CameraShootLogo` 五项零引用，必须锚住否则 -dce full
  被裁——进 `src/shim/DceAnchorQuickShoot.hx`（手写 5 条族锚块，经
  SymbolClass.bindAny 合并循环消费；不上主数组是 #215 巨型 TU 段错误教训）。
- 其余类**不重复进锚**，走控制器构造链编译期可达：HealthModel/
  HealthView/HealthConfirmWindow（HealthController initialze/onOpenWindow
  new）、QuickShootWindow（QuickShootController:127 new）、ComboBox
  （HealthView createComboBoxes new）、List（ComboBox.showDropdwon new）、
  ComboBoxDefaultSkin + 三个皮肤符号 shim（ComboBox 构造器赋值链）。
- 皮肤符号 shim 三个（com.qzone.qui.skins 包，farmui_full_v_40 char#661/
  662/664，带包全名绑定）+ 拍照符号两个（根包，char#168/157，裸名绑定）
  ——反射字符串取用（Utils.getMaterial/ComboBoxDefaultSkin 的 Class 表
  经 Type.createInstance 实例化），@:keep 保命，ListItemOverSkin/
  ButtonGreen 先例同形。

## qui 本地副本 6 类（spec note 2）

main3 的 qui 组件库**没有** ComboBox/List 一族（main3 com/qzone/qui/
controls 下无这两类），quickshoot_v_0.swf 自带编译副本供 HealthView
小时/分下拉用。翻译口径：ComboBox/List/ComboBoxDefaultSkin 三类是新增
（`src/com/qzone/qui/controls/{ComboBox,List}.hx`、
`src/com/qzone/qui/skins/ComboBoxDefaultSkin.hx`）；ListBase/
ListItemRenderer/ListItemDefaultSkin 三类与 warehouse_v_23 副本**字节一致**
（diff 实证），沿用 #36 既有翻译不重复建文件。注意 main3 宿主翻译里的
Label/ScrollBase/Style/PopUpManager 等基类是 farm-basic 公共面——副本与
宿主的继承链在移植侧合一，原版 swf 内编译副本 vs 宿主的潜在分歧不存在
（字节级已核）。

## 类与职责

### 拍照族（module.quickshoot）

- `QuickShootController`：截屏合成/上传/计数。MSG_CAMERA 触发：农场景层
  LAYER_SCENE_CONTENT 1000×768 BitmapData.draw 截屏（大模式缩放 1.3）
  + 玩家栏 __playerbar__ + 好友栏 __friendbar__ + CameraShootLogo 水印
  合成预览；确认后 QzoneJSAPI.getUpUrl 经宿主 JS 异步取上传 URL，
  JPGEncoder(80) 压缩 POST application/octet-stream 直连上传（**不经
  mync.php 命令通道**，spec note 5）。每日计数 Cookies "CameraShoot"
  格式 `<toDateString>_<counter>`，>=5 弹「每天最多拥有5次拍照留念
  机会。」。**死链口径**（spec note 4/5）：Settings quick_shoot_url 空
  + getUpUrl 恒 null（no-qzone-jsapi deviations 族）→ 独立部署上传必走
  error 分支，postScreen 只可能经 onSetUrlByJS 回调到达——原版即如此，
  照译不补。`errno` 缺陷照抄（success 判 `errno != null` 而非恒真）。
- `QuickShootWindow`：快照预览窗口。CameraShootWindow 素材装载
  （tfName/tfDesc/tfNum1/tfNum2/tfInfo 具名子件 As3.childOf 取出）；
  分辨率单选 800×600/1000×768（setRaidoStyle 拼写原版照抄）；标题 30
  字/描述 200 字计数；状态三态 setStatus。textDefaultFormat 缓存共享
  quirk 照抄（头注有记）。
- `QuickShootWrapper`：swf 文档类空壳（[SWF] 元数据宿主，无逻辑）。
- `com.adobe.images.JPGEncoder` + `BitString`：JPEG 编码器本地副本
  （main3/Master2 均无 com.adobe.images 包）。**#246 修了 #86 翻译的
  UV 表缺陷**（:429 基表少一个 99——补回 64 项后 postScreen 两例字节
  级对拍全绿；BitString 原本就对）。

### 健康模式族（module.health）

- `HealthController`：拉起与分流。initialze 建 HealthModel + 监听
  EVENT_HEALTH_MODE_TIMEOUT；MSG_OPEN_WINDOW/MSG_CHECK_HEALTH_MODE/
  好友态变化开窗（440/440/410 三宽度），onGameLoop 按
  HEALTH_MODE_COUNTDOWN(10) 节拍驱动 updateHealthMode 超时检测。
  `@healModeTotalHour` 键名 heal 拼写、:183 关闭失败警告窗 tile 键名笔误
  照抄。
- `HealthModel`：状态机。item&act=healthMode 一个 mod 两用——开
  {time:"h|m"}、关 {close:1}（CommandDefs.CMD_OPEN_HEALTH=110）。
  healthMode(never,set) 属性 setter 全量重算开启态/可取消窗；date 串
  "yyyy-mm-dd|yyyy-mm-dd" 转中文期间串；checkTimeCanPick 按
  (hour+HEALTH_MODE_TOTAL_HOURS(8))%24 区间与分钟边界判定。
- `HealthView`：开/关窗口本体。mode 0（已开启）只读文案 + mode 1（未
  开启）双 ComboBox 拾取——小时数组 "23","00".."22" 逆序排列（23 在首
  是数组字面量顺序+reverse() 净效果）、分钟 00..59 补零。确定钮走
  HealthConfirmWindow 二次确认后**立即 super.close() 自关**（:272 无条件
  执行照抄）。ctor 末尾 `_cbHour = null` 两行恒空操作照抄。
- `HealthConfirmWindow`：二次确认。继承 ConfirmWindow 只改装配：init 双
  按钮重摆、setData 自建居中正文（Verdana 14 色 3355443 leading 10，
  两遍 TextFormat 逐字重复）。

## 协议与数据要点

- 拍照 POST：`URLLoader.load(_saveQuickShootUrl + "?needcompress=0&
  charset=utf-8&output_charset=utf-8&albumid=&picname=<enc>.jpg&desc=
  <enc>")`，URL 先经 `/refer=[a-zA-Z]*/ig` 替换；data 是
  JPGEncoder(80).encode(BitmapData) 字节流。
- 健康模式 mod 参数：`{time:"<小时>|<分钟>"}`（小时分钟都是补零两位串）
  开、`{close:1}` 关；应答 m_extra.date 双日期管串驱动期间文案。
- canCancelHealthMode：仅当服务端 `_set==1 && _canClose==1` 或当日小时
  未过开始时刻为 true（HealthModel 宽松比较族——`== true`/`== 1` 走
  As3.truthy/floatOf）。
- needLevel：Settings hmv2level 黄钻等级门槛，未达走 HM_UPDATING 文案
  （规格 note 7）。

## #274 同族普查去向（逐个点名：非雷）

`As3.childOf(素材壳, …)` 裸链式调用普查（issue #274 完成标准 2）对本片的
书面去向：

- **QuickShootWindow 构造器 13 处链式 childOf（:109-116 等）**：`_ui` 是
  `CameraShootWindow` 壳实例，SymbolClass.bind 绑 **farmui_full_v_40**——
  boot 批库（libraries.xml 注释：V2 预加载器经 CmdLoadFile→LoadManager
  开局拉起），开窗远在开局之后、库已在 Assets，壳构造即同步绑定，判据
  按「消费点构造时所在库是否已在 Assets」**非雷**；QuickShootController.
  buildPreview 的 CameraShootLogo 水印同绑该库同理非雷；HealthView/
  ComboBox 的三枚 qui 皮肤符号 shim 亦同库。
- **quickshoot_v_0 库本体在 src/ 无 bind 消费者**：族内类全是代码类
  （符号消费全指 farmui_full_v_40 的撞名/宿主符号），库只凭
  FarmApplication 500/1400ms setTimeout 的 MSG_LOAD_QUICKSHOOT 链按
  原版时序拉起——无可消费符号即无待绑窗口，非雷。

## 语义坑（本片）


- **Haxe `new Date(y,m,d,h,mi,s)` 构造器自动归一化溢出小时**（eval 实证
  `new Date(2009,11,1,30,30,0).getHours()==6`）——AS3 的
  `new Date(...); d.setHours(h+8)` 模式可免垫片直译为构造器单写
  （HealthModel.checkTimeCanPick、HealthView.getEndHour 两处）。
- **Haxe Array.reverse() 返回 Void**（非数组引用）——AS3 的
  `arr = arr.reverse()` 赋值链译成裸调用即可：原地翻转语义同，引用本来
  就同一数组（HealthView ctor；DecorateModel 先例）。
- **encodeURIComponent 无 Haxe 等价**：StringTools.urlEncode 会逃逸
  `~!*'()`——`As3.encodeURIComponent`（shim，字节级 UTF-8 + 保留字集
  逐字实现）；`Date.toDateString()` → `As3.dateToDateString`（
  "Wed Jun 15 2012" 形，日不补零）。
- **AS3 replace 回调式** → `EReg.map`：`arguments[1]` 分组取键 =
  `e.matched(1)`；`arguments[0]` 整匹配 = `e.matched(0)`。键值空串回退
  语义（`_loc2_ ? _loc2_ : arguments[0]`）用 null/"" 非空判保持
  （HealthView.onComboBoxChanged）。
- **下拉框副本的原版缺陷群照抄**（ComboBox.hx 头注有全表）：dropdwon
  拼写三处、onPress 给 MOUSE_UP 注册的是 onRollOver 而 onRelease 摘
  onRelease（交叉错挂）、onStageMouseUp 注册 MOUSE_DOWN 摘 CLICK
  （摘除恒无效）、setSize/setEnabled 不 super、selectedItem/selectedIndex
  getter 直读 _dropdwon 不判 null（未展开过下拉读必崩——原版崩溃语义
  保留）。
- **openfl addEventListener 泛型槽要求类型参**：AS3 闭包监听忽略事件
  参的写法（`function():Void {...}`）在 Haxe 要补形参
  `function(param1:TimerEvent):Void`（QuickShootController hookJS；
  FarmLandsView 先例）。
- `Utils.getMaterial` **每次调用构造新实例**——`as` 门判型必须取一次
  进局部再判，双调构造两份符号壳（QuickShootController.buildPreview 的
  CameraShootLogo；cardsgame 同款坑）。
- `int(str) == num` 松等双端数值化（As3.floatOf），`String` 入 int 槽
  隐式胁迫 `Std.int(As3.floatOf(...))`——selectedIndex 的两处赋值路径
  不同：healthModeTime 分裂串要胁迫、getMinutes() 本就 Int 直传。
