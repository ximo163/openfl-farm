# 签到翻牌（cards_v_1 功能 swf：module.cardsgame）

签到翻牌游戏界面本体。#245 整片翻译，`decompiled cards_v_1/scripts/`，5 类见
`spec/modules/cards-game-ui.json`。**休眠交付**：模块壳 ModuleCardsGame 是
main3 侧 V3b/V3c 翻译的闭包 stub（issue #7），#245 不动它——onModuleLoadSuccess
反射接入（`Utils.getClass("module.cardsgame.CardsGameController")`）未接线，
翻译真身全族编译期零引用，功能不可达属预期，接线是后续独立立项的事。

## DCE 锚与符号 shim

- `module.cardsgame.CardsGameController` 休眠零引用，必须锚住否则 -dce full
  被裁——进 `src/shim/DceAnchorCardsGame.hx`（手写 12 条族锚块，经
  SymbolClass.bindAny 合并循环消费；不上主数组是 #215 巨型 TU 段错误教训）。
  Model/Window/WindowItem 经控制器可达，不入表；CardsGameWrapper 空壳
  （swf 文档类，never instantiated）不锚。
- 窗口素材**不在 cards_v_1.swf 本体**（该 swf 除文档类外无导出符号）：
  CardsGameWindow.initalize 按活动态经
  `Settings.getSecondUrl("CardsGameWindow"/"CardsGameActivityWindow")` 选
  `module/ui/cardgames/` 两 swf 之一（nc_addon.php:291-292 secondList）。
  两库撞名导出 CardsGameWindow/TurnOverBg1/TurnOverBg2/BoxButton_1/BoxButton_2
  ——原版靠 ApplicationDomain 先到先得消歧，移植侧类表编译期固定，撞名
  分流集中在 **`src/shim/CardsGameLibs.hx`**（首绑复刻 initalize 的活动态
  判定，一经决定全会话粘住；详见该文件头注）。
- 符号 shim 11 个全在根包/小写包（反射字符串取用，@:keep + 同族锚）：
  撞名五件 + 活动档专有 CardsGameActivityDH + 嵌套时间轴
  `cardsGameWindowActivity_fla.Timeline_7/8/9/10/22`。嵌套符号由库实例化
  （时间轴在 super() 里已挂，**不走 SymbolClass.bind**），帧脚本 stop()
  补偿在构造器里直挂 FrameScriptCompensation.attach——openfl 首帧评估在
  首个 ENTER_FRAME（`__lastFrameScriptEval` 初值 -1），此时登记仍生效。
- 帧脚本登记（FrameScriptCompensation）：两库的 CardsGameWindow 各一条
  frame1（closeBtn/yellowBtn/yellowBtn_vip 三监听转发
  "closeCardsGameWindow"/"openVipLink" 事件——窗口 addWindow 监听这两串）+
  五条 Timeline stop()。根时间轴不登记（永不实例化，登记即死条目）。

## 类与职责

- `CardsGameController`：入口与分流。initialze 监听
  `MSG_SHOW_CARDSGAMEWINDOW`（工具栏 __cards__ 按钮）+ 拉签到板。
  openCardsGameWindow 按 code/bonus/remainPlays 分流：bonus>0 走连续签到
  礼包链（openCardsGameWindow2 的 GiftWindow + 「以资鼓励!」半角叹号文案），
  有牌开窗，无牌 removeIcon 隐藏入口；`iconAddListener` 的 setTimeout(500)
  延时重挂入口监听（原文轮询式）。
- `CardsGameModel`：协议。cardsGameQuery=cgi_farm_login_home（CMD 58）；
  领奖/连续签到礼包同走 cgi_pasture_signin（CMD 59，flag=2/1）；实物卡
  ActivityClickGet=cgi_farm_login_draw（CMD 652——**不在 mync.php 白名单，
  服务端不可达**，客户端照发，spec note 3）。onReward 先发
  CARDSGAME_LOADED（载荷透传）再做 code 分支入账，顺序钉死。
- `CardsGameWindow`：530 行主窗。initalize 活动期把九宫格 itemPos 覆写为
  左移 100 网格（x -313/-219/-125，给右侧实物卡区让位）；addWindow 装载
  素材窗（黄钻两文案、按黄钻态摘另一枚 yellowBtn、三礼包图标 x=163
  y=-78/20/114），活动期实物卡 giftBtn1-3 按 isGetDraw/loginDays 三态
  （已领/可领 gotoAndStop(1)+ID+CLICK，不足 gotoAndStop(2)+type="noin"
  +悬停提示）。翻牌应答 onReward：本格翻面装奖励 + 悬停换真值文案，
  翻尽后其余格从 _tempArr 随机补揭。`.ID`/`.type` 素材动态属性走
  shim.ClipProps 侧表。
- `CardsGameWindowItem`：格子件。卡背按钮（BoxButton_1 up /
  BoxButton_2 over+down+hitTest 四态 SimpleButton）+ 翻面底板
  （TurnOverBg1 灰/2 彩）+ MaterialProxy CARDSGAME 槽奖励图标 + ×num 角标
  （方正粗圆简体 16 bold，textColor 4358144 **先于** defaultTextFormat
  赋值——原文顺序）。鼠标三事件转发 CHILD_* ViewEvent 冒泡。
- `CardsGameWrapper`：swf 文档类空壳（[SWF] 元数据由资产侧消费，无逻辑）。

## 协议与数据要点

- 剩余翻牌数：黄钻 2-number、普通 1-number（number=当日已翻）。
- loginDays 是 **String 槽收数字**（AS3 隐式强转）——`"5"` 串参与
  `loginDays >= _ActivityDays[i]` 的宽松比较靠数值化；移植用 As3.floatOf
  双转保持宽松语义。
- _tempArr 卡池 = getCardsGameRewardIDs() 挖掉三张礼包位
  （Consts.CARDS_GAME_GIFT_1/2/3="15"/"16"/"17"——它们是 String 字面量，
  挖除用 parseInt 数值化后 indexOf）。
- 活动时间窗：cardActivityStart/End 美式串（"3/13/2012 00:00:00" 形）经
  As3.dateOf 解析，严格开区间；解析失败/缺位 → NaN 语义 → 恒非活动。
  **同名判定逻辑有三处同形**：CardsGameController.isCardGameActivity
  （真身）、CardsGameLibs.isActivity（shim 静态复刻，头注写明同步义务）、
  测试钉值——改一处必须三处同改。

## 语义坑（本片）

- `setMatetialContent` 的 String 形参收动态 id（数字入 String 槽隐式强转）
  ——照抄用判空 + Std.string，裸 Std.string(null) 得 "null" 是错的。
- `getMaterial(...) as MovieClip` 的 as 门：**取一次进局部再判**，双调
  getMaterial 会构造两份符号壳（BaseTileItem/LevelUpWindow 先例注释）。
- 窗口/兑换窗具名子件（loginDays/yellowText/giftText1-3/Activity/giftBtn1-3/
  dhNum/copyBtn/dhBtn/closeBtn）一律 As3.childOf 取出再 cast 真类型读写；
  嵌套访问 `Activity["giftBtn"+n]` 是两次 childOf 链。
- ExternalInterface.call("window.open",url) → shim.QQOutlets（no-op 出口）、
  navigateToURL×3 → shim.NavigateToURL——deviations.json
  `feature-ui-swfs-external-links` 已登记。
- eval 单测驱动面：initalize 直调（事件从哑 Sprite 捕获），
  RSLManager.applicationDomain 钉 currentDomain 使 requestClass 静默 miss
  ——addWindow 永不执行，素材落位面不在单测内（CI 画面比对负责）。
- **addWindow 的 _window 子件接线整体经 SymbolClass.afterAttach（#274
  同族补雷）**：requestClass 的等待闸被编译期壳短路（shim 恒解析命中
  即同步回调、库拉取只在 addWindow 首个壳构造的 bind 里才发起），10ms
  定时器远短于 swf 拉取，壳态裸取子件恒 null 链式硬崩。接线重放到
  attach 完成即还原原版时序；接线值在登记时定型（loginDays/remainPlays/
  _yellowstatus/isGetDraw 同步求值），永久空壳逐件判空 + 留痕不抛。
  MaterialProxy 三件构造/定位、addChildAt、_window 两事件监听、9 格
  addButton 与壳属性 x=-100 不消费具名子件——保持同步原位
  （BoxButton/TurnOverBg 壳实例作 SimpleButton 状态只经 addChild 无
  childOf 链，attach 后渲染自解）。**非雷（可及性论证）**：onReward/
  ActivityDHWindow/closeDHHandler/copyDHNumHandler 的子件链结构上只在
  attach 完成后可达（item 点击监听只在 attach 后挂在有 hitTest 子件的
  BoxButton 上；兑换窗 giftBtn 监听同），且兑换窗与活动窗同一库——
  永久空壳（库加载失败）下窗口永不打开、这些路径不可达。
