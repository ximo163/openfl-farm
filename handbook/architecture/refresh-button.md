# 农场刷新悬浮按钮（#143 / #120 / #230 / #465，port 层有意偏差）

游戏画面右下角的绿色圆箭头悬浮按钮：点一下不退出重进就把农场重载到服务器
最新状态（好友使坏的草虫、浇水、服务器时间重对齐等）。**原版没有这个 UI**——
`legacy/decompiled/main3_v_221/scripts/` 全量 grep 无农场刷新按钮，只有好友
列表的 `refresh_btn`（刷好友列表）。这是所有者 issue #120 的产品决定，全部
新代码在 `src/shim/RefreshButton.hx`，翻译类唯一接线点是
`FarmApplication.startup` 末尾一行 `shim.RefreshButton.install(this)`
（`// PORT-UI: issue #120`，模块注册之后、setTimeout 族之前）。deviation
候选 `refresh-button-overlay`（按钮本体存在 / 固定占位 / 好友农场刷新 =
原地重进好友家而非回家 / 刷新回填金币）由人在 `spec/deviations.json` 维护，
agent 不写。

**android 上按钮本体隐藏（#465，所有者 2026-12-29）**：`shim.AndroidHiddenUi`
把本体（按名 `__refresh__`）设为 `visible = false`——看不见也点不到，
**功能不动**：照常安装、监听全留（隐藏后它仍是金币同步通道，见下「点农场
图标同步金币元宝」节）。html5 不隐（场景对拍与画面基线依赖可见）。细节与
隐藏面闭集见 [friends.md](friends.md) 的 #465 节与 `src/shim/AndroidHiddenUi.hx`
类头。

## 结构

| 件 | 职责 |
|---|---|
| `src/shim/RefreshButton.hx` | 按钮本体（Sprite + List_Refresh_btn 符号子件，`name="__refresh__"`）：点击分支派发、在飞闸、刷新回填金币（#230）、MSG_SWITCH_USER 监听武装（#465）、位置锚定、`install` 幂等挂载 |
| `src/shim/AndroidHiddenUi.hx` | android 界面隐藏面（#465）：`shouldHide` 闭集判定核（eval 可测）+ `install` 的 `#if android` visible 翻转接线（好友层整层 + 本按钮本体） |
| `src/List_Refresh_btn.hx` | `farmui_full_v_40:List_Refresh_btn`（char#312 DefineSprite 单帧，24×24 绿圆箭头，好友栏刷新按钮同款图）的符号 shim——原版脚本类全空（`decompiled farmui_full_v_40/scripts/List_Refresh_btn.as`），无帧脚本可补 |
| `src/module/FarmApplication.hx` startup | 两个接线点：`shim.RefreshButton.install(this)`（#120）+ 紧随其后的 `shim.AndroidHiddenUi.install(this)`（#465——**顺序契约**：必须先装按钮，AndroidHiddenUi 才按名找得到本体） |
| `tools/scenario.mjs` `clickRefresh` | 执行器原语：walk 显示树找 `name=="__refresh__"` 直点本体（ToolBar 直点同款模式）。html5 专用——android 上本体隐藏后玩家点不到它，但场景对拍只在 html5 跑，不受影响 |
| `tools/scenarios/refresh.json` | 对拍场景：enter→land4 种白萝卜→clickRefresh，钉「新 user/run 请求 + 服务器态覆盖本地种植」 |
| `tools/scenarios/refresh-money.json` | 金币回填对拍场景（#230）：enter→开仓→全部卖出（金币本地增值）→clickRefresh，钉「hostMoney 0→3729→0 回落快照值」（3729 = 六件可卖果实乘和——夹具七件中胡萝卜被 nc_data.php:6022 isLock:"1" 锁仓排除，原版锁仓门顺带被钉）。**为什么不并进 refresh.json**：`RefreshScenarioContractTest` 钉死三步 enter→plant→refresh，而种植应答 echo 无 money 键（`farmlandstatus_planting.php:79`——种植耗种子不耗金币），三步形态下金币检查点恒真空转 |

## 两条 dispatch 分支与 m_backToHost 陷阱

点击经 `m_app`（FarmApplication 的 IMsgCenter 面——UserChangingBar.m_app 同款
约定，按钮本体上 dispatchEvent 冒泡到不了监听者）直发 **MSG_SWITCH_USER**
（活频道，`FarmApplication.hx:960` 监听注册）：

- **在家**（`Session.me == true`）：载荷 **null** → onSwitchUser 尾分支
  cast null 落 `switchUser(null)` → 预置 `m_switchUser=null` +
  `m_backToHost=true` 再 `reloadGameData("0")`（`FarmApplication.hx:234-242`）。
  **陷阱**：冷启动态直接 `reloadGameData("0")`（绕过 switchUser 预置）会因
  `m_backToHost=false && m_switchUser=null` 在 onReloadGameSuccess 的
  null-player 分支**静默丢弃**（`:651-654`）——这是原版「重载只从好友往返
  发起」的隐藏前提，在家刷新必须发 null 载荷走 switchUser 预置链。
- **在好友农场**（`me == false`）：载荷 `{"__reload__": true}` → onSwitchUser
  首分支在 cast Friend 之前拦截（`:731`）→ `reloadGameData(m_switchUser._uId)`
  原地重进好友农场。**此时发 null 会把人带回自己家**（`switchUser(null)`
  首支），不要用。

**UserChangingBar 死链不许修**：原版 `UserChangingBar.as:80` 的 `__reload__`
重试链接发的是 `MSG_USER_SWITCH_FLAG` 频道，而监听在 `MSG_SWITCH_USER`——
原版即是死链。UserChangingBar 是翻译类，照译保留原样；本按钮是 shim 新代码，
直发活频道，不抄死链。

**在飞闸**（防连点刷请求）：`MSG_USER_SWITCH_FLAG` 的 `showLoading:true`
（reloadGameData 派发，`FarmApplication.hx:827`）到 `false`（`:619` 成功 /
`:580` 失败 / `:445` / `:428` 收口）之间忽略点击。读法是 UserChangingBar
onUserSwitchResult 的同频道同键口径：Bool 才收、缺位落 false——
UserChangingBar.as:80 的 `__reload__` 重试载荷真实落在本频道且无
showLoading 键，「缺位开闸」不是假设输入。

## 刷新回填金币（#230，port 层扩展行为）

原版重载链的盲区：`onReloadGameSuccess` 回家分支只回填
`_pf/_healthMode/_moralExp/_exp`、**从不赋 `_money`**（`FarmApplication.hx:640-649`，
原版 `FarmApplication.as:669-770` 同盲区），顶栏金币读 `host._money` 只在
启动时赋一次、之后只经 `updateHostAccount` 本地增量——跨端（PC）花金币后
真机点刷新看不到新账，只有杀进程重进才更新（原版 Flash 靠浏览器 F5 整页
重载绕开，我们的刷新按钮没有这条逃生通道）。修复全在 shim 本类，翻译类
一行不动：

- 在家分支点击置「待回填」标志 `m_pendingMoneyBackfill`（被在飞闸吞掉的
  点击不置——吞掉的是无效点击，置了会污染下一次不相干的回家重载；好友
  农场分支不置——应答 user 块是好友账户）。
- 监听 `MSG_RELOAD_GAME_RESULT`（`onAddedToStage` 里经 `m_app` 弱引用
  `false, 0, true` 注册——农场控制器同款先例 `FarmLandController.hx:791`；
  派发点 `FarmApplication.hx:677`，回家分支回填完成后才派，data 即
  StartupData）。**不要去挂 reloadGameData 的请求回调**——那条链是回调
  形态，事件总线才是给外围观察者的面。
- 其后**第一条**应答消费标志即清（无视在家位与 data 形状）：置位且在家时
  按服务器 `_user._money` − 本地 `host._money` 差值走
  `Session.updateHostAccount`（增量口径 `Session.hx:342`，先例
  `FarmApplication.hx:394`）——派发 `MSG_HOST_CHANGED`，顶栏钱条
  NumAnimation 与「±N」飘字都由它起；直接赋值 `_money` 终值相同却什么都不
  派，正是 #230 的真机症状本身，单测两行断言（终值 + 恰一条派发）合起来
  才钉住。消费即清是「只回填一次」语义：连点各发一发的双应答形态下第二
  条会把账改飞。
- implement 自决登记（issue 第 4 条）：**FB（元宝）一并差值同步**——同
  盲区同症状类（issue 现象原文「没有刷新金币等信息」），差值数学同款、
  一次性语义天然限定影响面；`_exp` 原版已回填不重复加（issue 明确不要
  重复），`_moralExp` 同由原版回填。
- 零差仍算「调用」（decide 返回 0 不是 null）：`updateHostAccount(0,…)`
  自带 `param1 != 0` 闸什么都不派，实例层本就不可观测，语义由纯函数表
  驱动钉（`test/shim/RefreshButtonTest.hx`）。

场景对拍：`refresh-money.json`（结构表行）；`hostMoney` 词表键的读取通道
是 harness 注入的 `readHostMoney` 窄口（`src/shim/Harness.hx` 类头注——
Session 单例非显示对象沿显示树走不到、host 是 Haxe 存取器 js 裸读恒
undefined，不给整个 Session 类出闭包是防 harness 变通用后门）。nodeboot
快照 `money=0`（uid=1 初始账）：卖果实增值 3729 后刷新回填差值 −3729
落回 0。**卖出的 cIds 实发 2,4,5,6,7,8**——7crops 夹具里胡萝卜被
nc_data 作物配置 `isLock:"1"` 锁仓排除（`source/xml/mod/nc_data.php:6022`：
胡萝卜是 cId 2-8 里唯一带锁的，onCropsLoaded 合并进 `_isLock=1`
过不了 `collectNotLockedIDs` 的 `_isLock<=0` 门，WarehouseModel.hx:943-946/:455）
——原版「锁仓果实不进全部卖出」顺带被本场景钉住，首跑实测记录证实。
诚实局限：nodeboot 静态 fixture 无服务器状态机，卖出后仓库重拉
仍回 7 件夹具——只钉金币面不钉仓库内容面。

## 点农场图标同步金币元宝（#465，不限 android——html5 一起生效）

**为什么需要**：顶栏农场图标的 `"farm"` 分支与在家点本按钮派发的是同一个
`MSG_SWITCH_USER + null`（`src/module/uitools/UIController.hx:271-273`）。
#465 把按钮在 android 上隐藏后，在家刷新的触发面只剩农场图标，而「待回填」
标志此前只有按钮点击一个置位点——没人置标志，图标刷新的金币/元宝不回填，
#230 在 android 上等于失效。补挂第二个置位点（**两个触发点**：按钮点击 +
MSG_SWITCH_USER 监听），全部在 shim，翻译类不动：

- `RefreshButton` 经 `m_app` 监听 `MSG_SWITCH_USER`（`onAddedToStage`），
  按 `shouldArmBackfillOnSwitchUser` 三条件武装：在飞闸开 + 在家
  （`Session.me == true`）+ 载荷 null。三条件逐字对应 issue：从好友农场
  点图标回家时 `me` 为 false（currentUser 到应答落地才换），不置标志；
  载荷是 Friend（好友列表行点击去好友农场）或 `{"__reload__":true}`
  （好友农场原地重进）都不是回家的全量重载，不置。
- **优先级接线契约**：监听必须以高于 `FarmApplication.onSwitchUser`
  （优先级 0）的优先级注册（实现取 1）——否则其同步链（switchUser →
  reloadGameData → `MSG_USER_SWITCH_FLAG showLoading:true`）先跑完，
  同优先级后注册的本监听读到的闸恒关、永远不武装。eval 单测直接调方法
  钉不到这条，真接线的防错只在注册优先级。
- 「两处不能重复处理」：按钮自己点击时先武装（#230 语义）再派发，同一条
  派发也会流到自己的新监听——两处武装同一个 Bool 标志**幂等**，消费即清
  的「只回填一次」不变。消费面一条不改，复用 #230 的 `onGameDataReloaded`
  （金币 FB 同一次 `updateHostAccount` 调用同生共死——金币零差不挡元宝差）。
- 载荷 null 的派发点不止图标一个（Session 狗/狗粮道具、扩建成功、狗买入、
  免费装饰、UIController decorate 回家分支——`RefreshButton.hx` 类头列全）：
  按 issue 原文口径「载荷为 null 且当时在自己农场」判，不按派发点白名单。
- 在飞闸同样覆盖图标触发：重载进行中（`showLoading:true` 到 false 之间）
  的触发是无效触发不置标志——否则先前发起的那条重载（若是去好友农场的
  导航）的应答会先消费标志，而 `switchUser(null)` 已把 `m_backToHost`
  覆写成 true、该应答按回家分支处理照派 MSG_RELOAD_GAME_RESULT，回填它
  会把 host 的账改成好友的钱。单测
  `test_switchUserDuringInFlightReloadCannotCorruptHostAccount` 钉死全序列。

deviation 候选「点农场图标同步金币」在 `RefreshButton.hx` 类头点名，由人
登记，agent 不写 spec/。

## 位置锚定约定

右下、底部工具条上方：`x = stageWidth - width - 38`、
`y = stageHeight - height - 72`。x 向的 38 = issue 参考值 12 + 好友列表
收起态条宽 24 + 2px 缓冲——参考值原样锚位 x=824 会压进收起态条带 13px
（收起态 FriendsView 条带贴舞台右缘，宽 24px 是 hideRight 布局常量，
nodeboot 860×500 探针实测条带占 x∈[835,860]、按钮 [824,848]×[404,428]
与之相交；y 向 [404,428] 落条带 y∈[79,481] 内躲不开，只能横向让），
违反 issue 的「不许压好友列表面板」。24 是固定像素非比例，1024 宽视口
同式成立；ToolBar x∈[199,710] 横向本就无冲突。ToolBar 自身 y 锚在
`stageHeight - height + 1` 居中横排（`module/uitools/widgets/ToolBar.hx
:149-152`），72px 的底距为按钮留出工具条上方的净空。三个锚定时机：
ADDED_TO_STAGE 首锚 → stage RESIZE 重锚（ToolBar.adjustPosition /
FriendsView.onResized 同款模式）→ `SymbolClass.afterAttach` 重锚补
（farmui_full 按需拉起的异步窗口里 `width==0`，首锚会偏出右下；启动链
常态下库已在 Assets 里走同步绑定，afterAttach 立即执行、幂等无害）。

## 场景对拍的机制要点（refresh.json）

- nodeboot 对 `mod=user/act=run` **恒发共享 fixtures/mync-user-run.json 初始
  快照**（按 mod/act 键路由，nodeboot.mjs:109/:146-154）——所以场景不得声明
  `userRunFixture` 覆盖：覆盖会把「点击后的重载应答 = 初始快照原样」这个
  判定前提偷空。land4 本地种的 cId=2 被服务器态覆盖回 0 正是「不退出重进
  看到最新状态」的机器证据。
- 重载请求与冷启动 boot 请求的判别键：boot 无 body 参数，reload 带
  `ownerId="0"+flag="1"`（`FarmApplication.hx:820-822`——ownerId=="0" 时
  补 flag）。整份记录 user/run 恰两发：boot 一发 + 点击一发。
- 落地链：onReloadGameSuccess 派 MSG_RELOAD_GAME_RESULT →
  `FarmLandController.onGameDataReloaded == onStartupData` 整建地块模型
  （`:711-715`）——模型就地重建，scenario.mjs 的 `model()` 读法依然有效。

## 派发与显示分层

按钮挂在 `Consts.LAYER_TOPMOST`（UserChangingBar 同层），addChild 序位在
UserChangingBar 之后（遮罩在 startup 前的 FarmStage.initTopLayer 就进层，
按钮在 startup 才挂上）——重载期间转圈遮罩亮起时按钮在遮罩之上仍可点，
防连点完全靠在飞闸（showLoading:true→false 之间忽略点击），不靠显示树
挡输入。别反过来指望遮罩拦截点击。
