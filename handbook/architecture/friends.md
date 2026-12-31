# 好友列表栏（module.friend）

屏幕右侧好友面板：页码/排序/搜索/刷新 + 每行头像、等级底图、状态角标；
点击行 → SwitchingUser 进好友农场，偷菜/浇水（scrounge）由此进入。
#20 整片翻译，`decompiled main3_v_221/scripts/module/friend/`。

**android 上整层隐藏（#465，所有者 2026-12-29）**：「好友和同学」侧边栏
（收起时的竖条和展开后的面板）在 android 真机上看不见也点不到，**功能
不动**——本模块照常加载、照常跑，只是宿主层 `Consts.LAYER_FRIEND` 整层
`visible = false`（收起竖条与展开面板同层，一并隐掉；`visible = false`
的对象 openfl 命中测试跳过，点不到）。实现在 `src/shim/AndroidHiddenUi.hx`
（`#if android` 闸；html5 不隐——场景对拍与画面基线依赖侧边栏可见），
接线点 `FarmApplication.startup` 末尾 `shim.AndroidHiddenUi.install(this)`
一行。**本目录（module/friend）与 FarmStage 一行不改**。普查结论（#465
实现时）：全 src 没有任何代码对好友层整层写 `visible`——visible 写入全在
FriendsView 子件（open_btn/close_btn/loading/backEndButton）与其他模块的
窗口/光标件上，整层翻转一次即稳定，不需要守护。好友农场的进出不受影响
——侧边栏隐藏后只是没了入口 UI；`MSG_SWITCH_USER` 导航链本身不依赖
侧边栏可见。

## 类与职责

- `ModuleFriends`：模块壳（Module 形态，#7 约定）。字段名 `m_firendsCtrl`
  的拼写错误照抄原版。load 建控制器并 initialze，unload finalize。
- `FriendsController`：事件装配层。应用消息（召回应答/鱼塘/野兽/精灵/地块
  状态）→ 模型更新 + 对应行角标刷新；视图事件（翻页/搜索/排序/开合）→
  模型动作。**限流**：`limitedTimes=3`、`getFriendListDelay=3000`ms 窗口内
  最多 3 次、超了重置计时（onRefreshStatus/onReloadFriends 同款）。
- `FriendsModel`（单例，EventDispatcher）：数据源。EVENT_ALERT_WINDOW 等
  六个事件常量原版 internal → private，**跨类读（控制器 registerListeners、
  视图构造器）靠 `@:access(module.friend.FriendsModel)`**。六个 mod
  （friend/addFilter/delFilter/getstatus_filter 等）走 CommandDefs 常量
  中央映射，不自己拼 URL。`friendListFilter` getter 供视图置灰判定。
- `FriendsView`：面板（Sprite）。VIEW_EVENT_* 同为 internal→private + @:access。
  行渲染池 `_itemCache` 构造器先备 10 只；`buildPage` 先 `del()` 清容器再按页
  add。开合动画是 ENTER_FRAME 每帧走剩余距离的 0.4（effHandler，floor 到 0
  即完成并派发 Collapse）。微博态（`QzoneJSAPI.WB`）换 List_Close/Open_WB
  皮肤、搜索提示文案换「按微博昵称查找」。onCollapseView 首次展开先过
  `FeartureManager.friendListMod()` 公告位提示（回 false/空串不弹）。
- `FriendItemRender`：行。`updateStatusFlag`（:236-413）是全模块最密的一段：
  按好友数据键 "1"…"8"/preYellowlevel 挑状态角标类（Utils.getClass 反射），
  键读全是 AS3 松散比较——**每种形态的译法**见类头注释与 `As3.hx`
  （`=== 1||=== true` 的 isOf 形、`== 1||== true` 的 floatOf==1、cookie 与
  Number 的 null→0 三元等）。头像加载走 `QQOutlets.loadImage`（宿主头像
  出口，deviations qqoutlets-shim；取不到 → IOError 吞掉 → 空头像框，
  与原版跑本部署包同视觉）。
- `framework.net.parsers.FriendsDataParser`：17 loc 小解析器。
- `entities.Friend`：本片补齐 me/sort/status/_headPic 等字段与
  importObject/exportObject/importFromCache。

## 状态角标与动态属性

FriendItemRender 把挑好的角标类名挂进 `status_mc["s_name"]`
（ClipProps 侧表，读写同通道）；FriendsView 的点击/悬停分发按
`ClipProps.get(param1.target, "s_name")` 读回（Status_z 召回、Status_u 野兽、
Status_6 鱼塘、Status_7 精灵、else 进农场）。**别把这类读译成
Reflect.field 或 As3.childOf**——写入走侧表，读 Reflection 永远 miss。

## 符号与素材（全在已声明库，无新资产）

MovieClip/精灵符号（`Utils.getMaterial` 反射构造）：List_Item、List_UI、
Status_1/2/3/pre/u/z（farmui_full_v_40），List_Close_WB/List_Open_WB/Status_6
（farmui2_v_58，非 preload，bind 走按需 loadLibrary 窗口）。

**BitmapData 链接符号**（`Utils.getCachedBitmapData` 反射 new）：Sort0-3/
SortMe 等级底图 (24,24)、VipL1-7 黄钻徽标 (16,13)——farmui_full_v_40 的
SymbolClass 绑 flash.display.BitmapData 子类。垫片形态：根包类
`extends BitmapData`，`super(w,h,true,0)`（0 全透明——Flash 对链接位图 new
无视传入宽高、实例即图像自身像素，AS3 BitmapData 默认的 0xFFFFFFFF 白
不能露）+ `SymbolClass.bindBitmap` 从 `Assets.getBitmapData("库:名")`
copyPixels（解析链 AnimateLibrary bitmapClassNames，见 SymbolClass.hx
bindBitmap 头注）。全部进 dceAnchor（#20 段）。

**Status_7 部署包无符号**（小仙供奉角标由精灵插件 swf 运行期供类）——
无垫片，`Utils.getClass("Status_7")` 恒 null 即原版无插件行为，别补类。

## 已知偏差/待裁决

- BeastAPI.showFarmStage/showWildStage 是空 stub（#pasture 牧场片接线）；
  ButtonMaker 真身在 #44 落地（本片调 addTarget/setEnabled 自此有状态
  机行为）。
- 好友头像、vip_mc 的 `ExternalInterface.call("window.open", …)`、召回
  `QzoneJSAPI.sendGameRequest` 全走 shim.QQOutlets（deviations
  qqoutlets-shim/no-qzone-jsapi 族，PR 列候选）。
- approved 测试 `FriendsModelTest.hx` 三处期望值曾与原版行为相反，attempt 2
  走完裁决链定案（xfl/scripts 两份反编译逐字一致 + `tools/DumpAbcMethod.hx`
  retarget 后读部署 swf 字节码：goBackPage 的 JNotGt 分支跳转、
  onFriendsDataLoaded 同步循环的 break、processFriendList 对参数寄存器
  `OCallPropVoid(sort,1)` 就地排——FFDec 忠实，实现照译，错在测试）：
  :379 回绕到页 1 后 goBackPage 无操作不派发（作者注释「3→2→1」漏钉页）；
  :845 同步 break，fOther 保持创建值 3（5 是 fMe 创建值的笔误，同文件别名
  用例按创建值断言可佐证）；:1149 复用路径 processFriendList 按默认
  m_sortField="exp"（ctor :79，同文件 :171 已断言该默认）原地降序，
  local[0] 是 fB 不是 fA。write-tests 回流轮已把三处原断言改对（各带
  `// changed for #20` 注释），修正钉板 `FriendsModelFollowupTest.hx`
  同轮注册进 TestMain，两文件并存留裁决记录。
