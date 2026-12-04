# tasks 模块（新手任务/欢迎引导）

11 项新手任务（收获/松土/出售/播种/浇水/除草/打药，后 4 项在好友农场做）+
首次进入的新手引导。`spec/modules/tasks.json` 的 5 个类 2026-11（#21）译完，
ModuleTask 壳同时从 stub 转正。

## 关键类与 legacy 出处

均出自 `legacy/decompiled/main3_v_221/scripts/module/task/`：

- `module/task/ModuleTask.hx` ← `ModuleTask.as`：模块壳。FarmApplication
  `initModules`（FarmApplication.hx:927 一带，LAYER_TASK）**急加载**，不走
  RSL 懒加载链——和 messages 等窗口模块不同。`onNetRequestStopped` 把停摆
  通知转给 `WelcomeModel.resetLoadingFlags`（updateTask 的 m_taskUpdating
  防重入门位在此复位），load/unload 挂 WelcomeController 的创建/销毁。
- `module/task/welcome/WelcomeModel.hx` ← `WelcomeModel.as`（223 loc）：纯
  数据层，单测覆盖（`test/module/task/welcome/WelcomeModelTest.hx`）。核心
  是 `taskList`（11 行 name+me 表，`taskComp` 完成判定的全部输入）、
  `newIDToOldID`（新 id 空间→旧 id 反查，下标即旧 id）、`currentTask`
  setter（装载即派发 TaskChanged，`_taskId < 20` 分流决定
  `Session.isNewGuideTask` 极性）和 `taskComp` 三门（flag==1 + name/me
  对表 + code==1 → updateTask）。
- `WelcomeController.hx` ← `WelcomeController.as`：监听 MSG_STARTUP_DATA
  （建 WelcomeView；`_welcome==true` 走 showNewGuide，否则装载存量的
  `_task`）和 MSG_CHECK_TASK（各处农事完成后把动作名转发给
  `model.taskComp`）。
- `WelcomeView.hx` ← `WelcomeView.as`（338 loc）：书页按钮
  （taskAwokeButton 64×49@(105,500) / taskingButton 46×36@(105,506)）、
  showNewGuide（help.swf 引导 + 0.3 白罩压底）、onTaskCompleted（开
  TaskOverWindow 领奖、addReward、MSG_LEVELUP 派发）。
- `WelcomeTaskWindow.hx` / `TaskOverWindow.hx` ← 同名 .as：任务窗（领取
  mode=0 双按钮 / 进行中 mode=1 单按钮）与完成领奖窗，都建在
  ConfirmWindow 上。

## 任务推进语义（容易读错）

task_update 应答回显的是**刚完成的旧任务**且 taskFlag=2（待领下一个）；
「id+1」发生在下一个 task_accept 应答（`task_accept.php:5-6` /
`task_update.php:6-15`）。taskid==11 完成后回 0/0，走 onTaskAllOver
（「您已完成全部新手任务！」）。onTaskUpdated 里 `taskId==0&&taskFlag==0`
的自赋值是原版死分支，照抄未删。

## 素材（task_v_2 + help 两库）

- **fresherTask 库**：运行期 URL 由 config secondList 决定（`nc_data.php:39`
  → `module/ui/main/task_v_2.swf`）。注意 `spec/modules/tasks.json` 的
  assets ref 写的是 `mc/main/task_v_1.swf`——那是规格抽样元数据，不是
  运行期 URL；两个 swf 都导出 task1..task11 + taskAwokeButton/taskingButton，
  按配置译 task_v_2（libraries.xml 注释同款说明）。
- **符号 shim**：`src/Task1.hx`..`Task11.hx` + `src/TaskAwokeButton.hx` +
  `src/TaskingButton.hx`，全部注册在 `SymbolClass.dceAnchor`。导出符号名
  小写开头（task1/taskAwokeButton/…）→ 类名大写 + `@:native("原名")`
  回键（assets.md 的 ②）。requestClass/getMaterial 经 `Type.resolveClass`
  先命中 shim 类、同步回调，不走网络窗口。
- **fresherTask 库的 DefineEditText 文字接线**（issue #136，
  `shim/FresherTaskWiring.hx`，接线在 `SymbolClass.attach` 按
  `libraryId=="task_v_2"`）：11 个任务插图各挂两字段（任务名 cid
  9/14/19/25/… + 说明 cid 12/16/21/26/…，swf.xml 共 22 条
  DefineEditText），11 张说明字段的 htmlText 带 `<sbr />` 软换行（全库
  16 处、仅 task_v_2 命中，唯一形态小写带空格）。openfl 9.5.2
  HTMLParser 只认 `<br>`（:18 正则）：不认识的 `<sbr />` 仍被 push 进
  tagStack，其后所有闭合标签因栈顶失配被 continue 吞掉——全文排成
  一行（char#12 45 字 ≈630px 溢出 362px 字段宽），视觉只剩一段，即
  用户报告的「任务插图描述文字没有显示完全」。修复对每个 TextField
  ① `<sbr />` 重写为 `<br/>` 后重设 htmlText（HTMLParser :39 折成
  "\n"，正是 Flash 的 sbr 软换行语义；不命中 sbr 的任务名字段零改动）
  ② 末 range.end 补到 text.length（#65 同法）——重写让被吞的 `</p>`
  闭合恢复生效，段尾换行不入 range 的洞**随重写出生**（未接线时该洞
  不存在，任务名字段的段尾洞则今天就在），两步必须同包落地。
  ③ `setSelection(0, 0)` caret 归零（#97/HelpGuideWiring 同法）——重设
  htmlText 把 caret 放到文末，此后每次布局重放 setSelection(caret)
  把 scrollV 滚到 caret 行；折行后文本溢出字段高（行高含 swf.xml
  leading 160/20=8，3 行 textHeight 67 > 69.75-4），scrollV=2 时
  Canvas/DOM/Cairo 三后端跳过首行——「只显一段」变「缺首行」。这个
  坑同样随重写出生（未接线单行 25 ≤ height-4 不溢出、scrollV 恒 1），
  三步必须同包。时机：
  bind 成功的同步点（首只实例异步库拉起、rslCallBack 再构都汇到
  `SymbolClass.attach`），早于 WelcomeTaskWindow.hx 的 `this._res.height`
  首个量测；walk 含 SimpleButton 四态（#77 先例，task_v_2 实际无按钮、
  纯防御）。无 deviations 项；FresherTaskWiring 经 SymbolClass 静态可
  达，dceAnchor 不用补行。契约 `test/shim/FresherTaskWiringTest.hx`
  （char#12 折 3 行、45 字逐字保留、range 全覆盖、22 字段全账、幂等、
  未接线对照组）+ `test/shim/FresherTaskScrollTest.hx`（滚动不变量：
  按 swf 库真实实例化次序建字段——bounds 宽高 + defaultTextFormat
  leading 先于 htmlText，否则 eval 行高 17px/行不溢出、滚动陷阱永不
  现形；scrollV==1 且 bottomScrollV==numLines、二次布局稳定、11 说明
  字段全账。注册待 write-tests——implement 碰不得 TestMain.hx），
  fixture `test/fixtures/task-fields.json`（swf.xml
  22 条 DefineEditText 的 initialText/属性全集 + foldedText 期望值）。
  注意 T2 渲染对拍拍不到本修复（probe 编译线无 -cp src，符号不解析
  Task1 shim、FresherTaskWiring 不进 T2 管道——help 库同款盲区，见
  render-gate.md）。
- **help 库**（`nc_data.php:38` → `outswf/help.swf`，1010×780@12fps）：
  WelcomeView.showNewGuide 用 `Loader` 装引导，经 `shim.LocalSwfLoader`
  映射入库。引导结束靠 swf 内部派发 `"closeEvent"` 字符串事件（非
  Event 常量），onGuideFinished 里 removeEventListener 用的也是裸串——
  别「顺手」换成常量。
- **help 库自带的 6 类已翻译 + 接线**（issue #65 implement 落，
  `src/help0316_fla/`）：help.swf 的 SymbolClass 绑 6 类（文档类
  MainTimeline + page1_9/page2_8/page3_7/page4_5/page5_1，#65 根因 A——
  swf 自带 AS3，openfl 只渲染时间轴不执行 ABC），方法体已按反编译原文
  逐字翻译。契约由 test/help0316_fla/ 钉死：五页 visible 翻页矩阵、按钮
  CLICK → 裸串转发，其中 **page5_1 的 closeButtonClick 是
  `new Event("closeEvent", true)`——bubbles=true 是全引导唯一冒泡点**，
  content 上 WelcomeView 的监听 → onGuideFinished 收尾链全靠它（根上的
  MainTimeline.closeButtonClick 同名事件不带 bubbles，两处极性相反）。
  **页类名小写开头 → Haxe 大写类名、不加 @:native**（write-tests 曾按
  Task 垫片的 ② 法加 `@:native("小写原名")`，implement 探针证伪撤掉：
  库实例化走 `SymbolUtils.formatClassName`——类名段**首字母大写**——
  resolveClass，恰等于 Haxe 默认注册名；@:native 把注册键改成小写原名
  反而让 resolveClass 落 null、库静默回退裸 MovieClip，翻译类永不实例
  化。② @:native 只适用于 ExportAssets 小写符号名直查（getMaterial(
  "task1") 一类）。帧脚本等价执行（frame1 接线）与 41 个 DefineEditText
  的文字修复都归 `shim/HelpGuideWiring.hx`，由
  LocalSwfLoader.attachContent 按 libraryId=="help" 挂（addFrameScript
  在无 Timeline 实例上静默丢弃，FrameScriptCompensation 头注同证）；
  文字根因 B 是 openfl 9.5.2 HTMLParser 的 `</p>` 换行不入 range
  （见 lessons #65 条），修复走 issue 路径 b（range 簿记补洞，不动文字
  内容/格式，无 deviations 项）。41 个字段 = 32 个页直挂 + **9 个
  SimpleButton 状态内字段**（下一页/上一页/我明白了按钮 up/over/down
  态各一份，swf 库 AnimateButtonSymbol 经 SimpleButton.__constructor
  钩子真实例化、真参与布局——#65 教训条「9 个死符号」是误判，#77
  真机复验 41 条告警 = 32 + 9 各一条）。SimpleButton 不是
  DisplayObjectContainer，只在容器上递归的 walk 到按钮就停，修复必须
  特判遍历 upState/overState/downState/hitTestState（#77 盲区一）；
  且**修复必须先于 Loader_onComplete**（#77 盲区二的真正闭合环，
  node 真实流探针实证见 lessons #77 条）：openfl 的完成路径为补
  contentLoaderInfo.width/height 读 content.width/height，递归量测
  整棵子树、逐字段触发首次真实布局——挂在 Loader_onComplete 之后
  的修复都已晚（洞已告警、布局组已残缺）。attachContent 因此把
  HelpGuideWiring.attach 调到 Loader_onComplete 之前；「attach 后第一
  个 ENTER_FRAME」一次性重放仍保留（帧相位 ENTER_FRAME 派发 → 时间轴
  推进 → render，重放落在首帧渲染前）兜帧内挂载形态，幂等无叠加。
  **#128 度量写入（同一遍历通道的第三件事）**：41 个字段全是设备字体
  宋体（help/swf.xml:1212 fontFlagsHasLayout="false"），swf 库只在字体
  符号内嵌时写 format.__ascent（AnimateDynamicTextSymbol.hx:95）→ 运行时
  恒 null，openfl TextEngine 落兜底 ascent=size/descent=size*0.185
  （TextEngine.hx:1085/:772 两处同构），原版 Flash 用设备字体自身度量
  ——16px 标题基线低 2.25px、14px 按钮字低 1.97px（#115 用户报告的
  「靠下」）。writeFontMetrics 把仓内权威出处常量写进每个 range format
  + defaultTextFormat 真身（__textFormat——HTML 解析逐 range 各持一份
  TextFormat 必须全改）并标 __layoutDirty：ascent=0.859375em、
  descent=0.140625em，出处 legacy/decompiled/redUpBanner_v_2/swf.xml:2113
  （Fertilizer_v_7/swf.xml:5788 同源）SimSun_12pt_st fontAscent=17600/
  fontDescent=2880 按 swf 库自己的换算 (x/20)/1024；时机与补洞同轨
  （attach + 首帧重放，都赶在 Loader_onComplete 量测之前）。水平无系统
  性位移（node 探针实证，cid 3/cid 5 双钉）：swf 库把 bounds Xmin(-40
  twips) 存 __offsetX(-2px)，与 openfl/Flash 同款的 2px gutter 相消，
  ink x 精确等于 placeMatrix tx。scrollV 顺手核实归 1（#97 caret 归 0
  修复生效），此前探针观察到的 2 是 attach 前量测时序 artifact。注意
  **T2 渲染门禁拍不到这个修复**（RenderProbe 直 lib.getMovieClip 不
  经 LocalSwfLoader，且编译线无 -cp src，库级接线与翻译类都不进 T2
  管道——help 文本在 T2 里定格在补洞前的破洞+兜底形态，基线自洽）——
  见 render-gate.md 盲区登记。
  node 真实流验收（issue #77 验收 4 第一条；#128 扩展垂直/水平/scrollV
  断言）归 `tools/HelpRealFlowProbe.hx`：走 LocalSwfLoader 真链 +
  Stage 帧相位推进，断言全实例末 range end == text.length、
  console.warn 0 命中、首行 ascent/descent == size×em 比常量、
  scrollV 全 1、cid 3/cid 5 ink 链 == placeMatrix tx——编译必须带
  html5 构建的 define 集（裸 -js 的 Assets.loadLibrary 是
  永不完成的空 Future，见 lessons #77 条）。
- 冒烟必经：uid=1 fixture `"welcome":1` → StartupData._welcome==true →
  showNewGuide 在 CI web-smoke 一定执行，help 库缺声明就是 404 红叉。
- **引导关闭→礼包弹窗链**（#125 起全链贯通，端到端钉在
  `tools/nodeboot/drive-giftchain.mjs`）：page5 closeButton2 的
  `closeEvent`（bubbles=true，见上）→ onGuideFinished 派发
  `Consts.MSG_ACCEPT_NEW_GIFT` → UIController.onAcceptNewGift →
  UIToolsModel.loadEveryDayGift → mync `mod=Feast&act=getPackageList`
  → ShortcutBar.onEverydayGiftLoaded 补 big=false + confirmHandler 后
  openWindow(WINDOW_NAME_GIFT) → **GiftWindow 真身**（#125 翻译，见
  [farmscene.md](farmscene.md) qui 窗口链节）弹出；点 confirmButton
  → close() + confirmHandler → acceptGifts →
  `mod=Feast&act=getPackage`。注意 onDayGiftAcceptedByServer 只归集
  奖励（concat item/vipItem + Cookies packagetime + Session.addReward）
  **不重开窗**——重开窗的是升级链 onLevelUpGiftAccepted，别混。

## 约定与坑

- ~~ConfirmWindow/WindowControl 还是 stub~~：**两条均已过时**——
  ConfirmWindow 与 WindowControl #41 起全真（逐句翻译，见
  [farmscene.md](farmscene.md) qui 窗口链节），窗口真实布局/弹层/关闭
  都是真行为（#125 端到端驱动实证弹窗离树全链）。
- **AS3 private 同名异型遮蔽**：WelcomeTaskWindow 的 `_mode:int` 撞
  BaseWindow `_mode:Boolean`——AS3 private 不进子类作用域、是两个独立槽，
  Haxe 同名异型重定义直接红。改名 `m_mode` + `PORT-NOTE(shadow)` 拆槽，
  见 lessons（#21）。
- **super 方法取不了闭包**：`addEventListener(CLICK, super.confirmButtonClick)`
  形态 Haxe 编译红（Cannot create closure on super method）；本类未覆写该
  方法时 `this.` 与 `super.` 同一实现，等价替换 + PORT-NOTE。覆写过的
  场景见 lessons（#21）。
- **taskComp 的 me 三门**：`Session.getInstance().me` 是「当前在不在自己
  农场」，与表行的 me（任务该在哪做）比对——好友农场做 me:true 的任务
  不算数。测试这两门的用例见 test 文件（#21 attempt 1 曾有两例自相矛盾
  ——装载后没清 TaskChanged 计数、循环内没复位 Session——attempt 2 已修，
  坑记 lessons）。
- `onNetError` 里小写 `"cmdId"` 读键是原版笔误（请求侧只产 `"cmdID"`，
  该分支恒假），照抄不修；WelcomeModel.hx:96-97 有注。
