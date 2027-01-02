package shim;

import OneClickHand;
import ToolFishNet;
import ToolFishNetAll;
import ToolHand;
import ToolHoe;
import ToolInsect;
import ToolTheft;
import ToolWeed;
import com.qzone.qui.controls.VScrollBar;
import com.qzone.qui.controls.scrollClasses.ScrollBase;
import common.Consts;
import common.view.cursor.CursorControl;
import common.view.cursor.CursorTool;
import common.view.tip.DiyMouseTip;
import common.view.tip.LandInfoTip;
import common.view.tip.MouseTip;
import entities.BagItem;
import events.CursorEvent;
import events.TipEvent;
import framework.layers.FarmLayer;
import framework.layers.TipLayer;
import mc.control.ViewControl;
import mc.events.CursorEvent as PastureCursorEvent;
import mc.view.farm.RollCollection;
import mc.view.farm.ToolBar as PastureToolBar;
import mc.view.main.cursor.BaseCursor as PastureBaseCursor;
import mc.view.main.cursor.Cursor as PastureCursor;
import mc.view.main.cursor.CursorLayer as PastureCursorLayer;
import mc.view.farm.toolBar.Tool_ClearBB;
import mc.view.farm.toolBar.Tool_Flapper;
import mc.view.farm.toolBar.Tool_Fly;
import mc.view.farm.toolBar.Tool_ShengChan;
import mc.view.farm.toolBar.Tool_ShouHuoAll;
import mc.view.farm.toolBar.Tool_Theft;
import module.FarmApplication;
import module.mainScene.farmLand.widgets.LandItemRender;
import module.messages.widgets.HistoryItemTip;
import module.uitools.widgets.ToolBar as FarmToolBar;
import module.warehouse.bag.PackItem;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.InteractiveObject;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.filters.BitmapFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Point;
import shim.TouchGestureModel.TouchGestureAction;

/**
 * shim.TouchInputRuntime —— 触屏输入适配层的接线实现（// issue #321 把
 * TouchInput 的 #if android 接线提成各目标可调用的实例入口；既有设计与
 * 参数登记全在 shim/TouchInput.hx 类头——拦截设计/合成事件形态/接线选型/
 * 实现参数，本类照此执行，本头注只登记 #321 的增量裁决）。
 *
 * 为什么存在：#291/#292 的接线整段包在 TouchInput.install 的 #if android 里，
 * 「按下 → 抬起 → 合成 ROLL_OUT → CLICK」的链路没有任何测试能走——于是
 * 「合成 ROLL_OUT 派给 FarmLayer 触发 useSystemCursor(true) 把光标剪辑藏掉」
 * 这个接线缺陷漏网到真机（issue #321 根因 1，所有者 2026-12-23 反馈：点地
 * 时铲子/收获手光标看不见、动作段不播）。stage/app 由构造注入（android 接线
 * 传真实例，接线级测试传 eval 自建的替身链——test/shim/TouchInputWiringTest.hx
 * 用真实 FarmLayer + CursorLayer 走全链），install 幂等闸与 #if android 目标闸
 * 仍归 TouchInput。构造前置：stage/app 非空由调用方保证（install 的既有前置
 * 检查、测试 rig 同）。重复构造＝每个实例各自接线各自持态（生产由 install
 * 幂等闸保证单实例；测试每 rig 一实例——静态全局面正是 #291 接线测不了的
 * 根由，本类不保留任何静态状态）。
 *
 * —— #321 根因 1 修复：合成 ROLL_OUT 的场景层排除 ——
 * 普通点击收尾的合成 ROLL_OUT 不派给场景滚动层（synthRoll 逐层派发时跳过
 * FarmLayer/RollCollection），链上其余对象照发——issue 原文；抬指≠指针离开
 * 场景层。缺陷链（接线级测试钉死）：触屏抬起 → TouchGestureModel PENDING
 * 支产 SynthOut → 合成 ROLL_OUT 逐层派到 FarmLayer → 真实 FarmLayer.
 * onRollOut 调 useSystemCursor(true)（// legacy/decompiled/main3_v_221/
 * scripts/framework/layers/FarmLayer.as:140-146）→ SWITCH_CURSOR "system" →
 * CursorLayer.onSwitchCursor 把 m_currentCursor.visible 置 false → 合成
 * ROLL_OUT 在 MOUSE_UP 的 pump 内同步派发、先于 lime 紧跟的 CLICK →
 * CLICK 到达时 CursorLayer.stageClick 在 visible==false 上早退，
 * gotoAndPlay(2) 永不触发。牧场同形：RollCollection.onRollOut 调
 * Cursor.useSystem(true)（// legacy/decompiled/Master2_v_142/scripts/mc/
 * view/farm/RollCollection.as:170-172）——issue 验收第 2 条核对属实，同单修。
 * 类型排除覆盖农场与野场两个场景层（FarmStage 建层时 LAYER_SCENE_CONTENT
 * 与 LAYER_WILD 都是 FarmLayer 实例）。只排除 ROLL_OUT 不排除 ROLL_OVER：
 * issue 只点名 ROLL_OUT；长按期的合成 ROLL_OVER 派到 FarmLayer 走的是
 * useSystemCursor(false)＋空名时 MSG_SET_LAND_CURSOR 的重派，与原生按下
 * 过渡已产生的状态幂等（FarmLandController.onSetLandCursor 的
 * showPickIcon(true) 重入 + 空名才 setCursor(ARROW)），桌面悬停语义原样
 * 保留面不动。
 *
 * —— #321 根因 2 接线：固定窗 + CursorTool 内层帧号通道 ——
 * farmCursorFrame 对 CursorTool 读内层素材剪辑帧号（外层是纯代码
 * MovieClip 无资产时间轴，openfl currentFrame 恒读 1——gotoAndPlay/
 * gotoAndStop 全量转发内层 m_cursor，// legacy/decompiled/main3_v_221/
 * scripts/common/view/cursor/CursorTool.as:18-32，issue 原文「CursorTool
 * 的动作段在内层子件上，要播完再收，应读内层帧号」）；cursorArgument==""
 * 或取件失败无内层归 0 哨兵（固定窗族内 0 是中性读数，模型类头裁决）。
 * CursorCropSeed 不走内层读：外层恒 1 → 固定窗族的「帧从未离 1」分支，
 * 正是根因 2 要修的「种子光标无显示窗口」。窗口注册值与推导在 TouchInput
 * 头注（FARM_NO_SEGMENT_WINDOW_MS——// changed for #452：600 → 250，
 * 种子图闪显 250ms≈6 帧@24fps 即收，所有者真机反馈 600ms 拖沓）。
 *
 * —— #321 验收第 3/4 条：工具栏高亮真渲染面 + 背包格子高亮 ——
 * 农场工具栏高亮改写按钮的三个显示态（upState/overState/downState），不写
 * SimpleButton 本体——openfl 9.5.2 全渲染器（Context3DSimpleButton/
 * CanvasSimpleButton/CairoSimpleButton 的 renderDrawable）直接渲染
 * __currentState、不经 __updateCacheBitmap，**按钮本体的 filters 永不上屏**
 * （#291 的 TOOL_GLOW 写在按钮本体上，真机上铲子钮高亮因此不可见——issue
 * 所有者反馈；Context3DDisplayObject.renderDrawable 对普通显示对象走
 * __updateCacheBitmap，滤镜经 cacheBitmap 生效，态对象走的就是这条路径）。
 * 态是 swf 库 AnimateButtonSymbol.__constructor 每实例新建的显示对象
 *（绑壳按钮互不共享，逐态写滤镜无串扰）；hitTestState 无渲染面不写。
 * 背包格子高亮（#321 第 3 项）：扫树时路过每个在场 PackItem 即对账——
 * Std.isOfType(data, BagItem) 强转读 _type/_cId（ListItemRenderer.data 是
 * Dynamic，强转后是实体 Int 字段，不走 Dynamic 裸读），判据＝
 * TouchCursorFeedbackModel.bagCellMatches（写入处 MyBagView.onChildClick
 * 的同一公式）；高亮/去高亮随复扫重施 + SET_CURSOR 即施（换选即换格、
 * 换光标即全灭——参数串失配的机器面），列表重建格子对重施不敏感。
 * 辉光增删走参数级识别只动本层那一件：背包格子的宿主
 * ListItemRenderer 有游戏侧滤镜写入方（onRollOver/onRollOut 写 Style 的
 * 悬停滤镜，ListItemRenderer.hx:150-151/:167-168），「filters 非空 ⇔ 本层
 * 高亮」会误伤——牧场 ToolBase 置灰滤镜的同款处理。
 * // changed for #452：背包格滤镜从 TOOL_GLOW 换成专用的 BAG_GLOW
 *（GlowFilter(0xFF6600, 1, 8, 8, 6, 1, true)，橙色内侧发光——黄边在透出
 * 草地的背包底板上对比弱是 issue #452 现象 1「看不出选中了哪一格」的根因），
 * 识别同步换 indexOfBagGlow 按新滤镜参数认（issue 指令原文「识别函数必须
 * 一起改」——只换滤镜不改识别，复扫认不出自己加的高亮每 10 帧叠一枚，
 * #437 复发形态）；工具栏钮态与牧场钮仍用 TOOL_GLOW 与 indexOfGlow 不动，
 * 两判据互不认对方的形（「互不误认」的机器面）。
 *
 * —— #437 辉光识别与基值读取（k>1 与 CacheHiRes 的互咬修复）——
 * 三写点（背包格 applyBagCellGlow / 农场钮态 applyButtonStateGlow /
 * 牧场钮 applyPastureHighlightIn）在 android 与 CacheHiResRuntime 的缩放
 * 互相打架：识别认 blur 6/6 而 CacheHiRes 已把 blur 乘 k——复扫
 * 认不出自己的辉光每 10 帧再叠一枚，写回的整组签名变化又让 CacheHiRes
 * 整组再乘 k，指数叠乘到 blur 1952/缓存 ≈3.4GB 闪退（缺陷链与修复
 * 要求见 // issue #437）。修复两件：识别只比 CacheHiRes 不缩放的
 * 参数（color/alpha/strength/quality/inner/knockout，不含 blur——#452 起
 * 背包格由 indexOfBagGlow 按橙色参数走同款纪律，工具栏/牧场走 indexOfGlow）；
 * 读取面走 CacheHiResRuntime.baseFiltersFor 取未缩放基值——写回的整组恒是
 * 基值，CacheHiRes 按新基值重缩放一次即幂等（k=1 时入口回 obj.filters
 * 当前值，行为不变）。
 *
 * —— #324 列表内容拖动接线（TouchListScrollModel 的派发面）——
 * 原版 qui 列表滚动只响应滚动条拖拽与滚轮，触屏按住内容区拖动没有反应
 *（TouchListScrollModel 类头）；本节把该判定核接进既有捕获优先位链路：
 * 按下经 findScrollBase 解析宿主并读「按下起始位 × 1 次」（fold 形态——
 * 起始位在按下时读、此后本手势不再读，对 scrollChange 的窄化回读天然免疫，
 * 见模型类头「为什么折叠是 wiring 的手」节）；每个 move 喂判定核后取走增量
 * 流，逐条按 clampContentPosition(起始位, 全量位移, max, pageSize) 钳写
 * vScrollBar.scrollPosition（不写 thumbPosition——issue 第 2 条第 2 款；
 * 上界钳制是 shim 的责任面，模型测试的 clamp 表）。写入通道即滚动条自身的
 * 写通道：scrollPosition setter 同步跑 contentChange→scrollChange 派 SCROLL
 *（ScrollBar.hx:297-303）→ 宿主 _scroll 移 scrollRect（ScrollBase.hx:288
 * ——滑块拖动同路，拇指同步不需要额外接线天然成立）。max/pageSize 随起始
 * 位同刻快照（手势内内容重建属下一次按下的事，mid-gesture 不重读）。
 * CLICK 吞灭闸两核并联（onTouchClick）：#231 长按与 #324 拖动各武装各的
 * 一次性吞灭，同一次 CLICK 双武装时一次消费两清（武装严格绑定本发，两核
 * 的 onDown 清残留纪律不受影响）。
 *
 * —— #324 长按链喂养裁决（对 write-tests 登记手部的 implement 更正）——
 * 模型类头 onUp 节登记的机器面是「DRAGGING 期间不向 TouchGestureModel 喂
 * move/up」＝字面冻结长按链。implement 期核实该手部机械上不可用，落地为
 * **喂养照常**（onDown/onMove/onUp/tick 全不受 inContentDrag 门控），三条：
 * (1) 字面冻结只断 move/up 不断 tick——onEnterFrame 的 m_model.tick 照跑，
 * PENDING 状态在拖动中途满 500ms 时 checkDeadline 照发 SynthOver＝拖动中
 * 出 Tip，正是 issue 第 4 条禁止的事；要真冻结得连 tick 一起门控，接线面
 * 更大且与既有「到点判定在每个输入事件入口」的裁决相抵。
 * (2) 长按已出 Tip 再转拖动（模型类头自己点名的唯一时序交叠面）：onset
 * 那 move 必须到达 TouchGestureModel 才能触发其移出容差支的 SynthOut 收
 * Tip——字面冻结恰恰把这步饿死，Tip 卡死不收。
 * (3) 喂养照常在 PENDING 交叠面是自洽的：onset 判据 |v| 严格 > 12 与
 * TouchGestureModel 的移出容差同源同值（两核构造都注 TouchInput.
 * TOLERANCE_PX），其度量是欧氏（>= |v|）——onset move 必然同时把长按链
 * PENDING→CANCELLED（无输出），CANCELLED 后续 move/tick 全静默
 *（TouchGestureModel.hx:154-178），500ms 到点判定只看 PENDING——「拖动
 * 期间不触发长按 Tip」不靠冻结、由判据同源于容差自然成立。模型侧
 * inContentDrag 观察面保留为单测契约与未来观察位（本节喂养照常下生产
 * 无消费者）。
 *
 * —— #440 地块详情常显接线（spec hover-detect 条所有者 2026-12-28 修订，
 * 判定核分叉登记在 TouchGestureModel 类头「#440 常显支」节）——
 * 农场地块轻点即合成 over 调出详情、抬起后不消失，下一次任意按下合成 out
 * 收起。接线裁决三条：
 * (1) **喂判定核的 target 是渲染器本体不是命中叶子**：onTouchDown 经静态
 *     解析 findLandInfoTarget 沿 parent 找非荒地 LandItemRender（waste 门
 *     覆盖「荒地与扩建牌不适用」——扩建牌只挂 waste 渲染器），找到即以
 *     本体 + persistentTarget=true 喂 m_model；命中叶子常是 __crop__ 作物
 *     素材，收获/铲除后离树，记住叶子则收起用的 SynthOut 派不到
 *     FarmLandsView 的 useCapture 监听、详情永远残留。审计（hitChainOf 的
 *     候选 4 判据段 __crop__）与列表拖动核（宿主解析）仍喂原始命中叶子——
 *     常显改写只作用在手势判定核，观测面与滚动面以真实命中面为准。
 * (2) **离树兜底严格绑定按下批**：冲账 SynthOut 是按下产的唯一动作形态
 *    （常显手势的 over 在抬起才产）——pump(fromDown=true) 只在 onTouchDown
 *     末尾传，batch 内 SynthOut 的目标 stage==null（好友农场切换重建场景
 *     树、逐层派发只停在离链子树内）时整发跳过、改调 FarmApplication.hideTip
 *    （FarmApplication.hx:835，issue 兜底行）；抬起/移出的普通 SynthOut
 *    （fromDown=false）行为一字不动。#321 场景层排除在 synthRoll 内对两条
 *     派发支原样生效。
 * (3) **派发与审计回报**：SynthOverPersistent 派发形态与 SynthOver 逐字同
 *    （synthRoll(ROLL_OVER) + synthMouse(MOUSE_OVER)），唯一差异是审计回报
 *     走 m_audit.onPersistentTipFired——#382 词表 tip=1 含义「配对 CLICK
 *     会被吞」，常显不吞点击不得误记长按（tip=persist、不武装配对账，词表
 *     登记在 TouchGestureAuditModel 类头）。onUp 结账在 pump 后的契约 (1)
 *     对常显支同构成立（帧饿不适用——常显无到点判定，但回报次序不依赖
 *     这个差异）。
 *
 * —— #382 手势审计接线（观测面，不改行为；判定核 shim.TouchGestureAuditModel）——
 * issue 现象（所有者 2026-12-25 真机，旧包）：选收获手后点地块无反应。四候选
 * 互斥、静态排查裁决不了，本节只做日志接线：把拦截链上的手势/CLICK 观测喂给
 * 审计核、行经 drainLines→DiagLog 落盘（CAT_GESTURE + SWALLOW_* 词表在
 * DiagLog），吞灭决定权一字不动（仍在本类 onTouchClick 的两核 consume——喂
 * 审计的是回报，不是判定）。喂入面＝onTouchDown/onUp/onClick 的坐标+命中链、
 * pump 泵出 SynthOver 时的 onTipFired 回报；move/tick 不喂（事件量裁决在模型
 * 类头「事件量」节）。三个接线契约：
 * (1) **onUp 结账必须在 pump 之后**：帧饿路径的长按（tick 没来得及跑、抬起才
 *     满 500ms）其 SynthOver 由 m_model.onUp 的到点复检入队、pump 派发时才
 *     回报 onTipFired——先结账会把 tip=1 丢成 tip=0，该手势的配对 CLICK 被
 *     吞后在日志里误归 armed-residue（候选 1 的判据面破，真机日志直接误导
 *     裁决）。down/move/tick 的 pump 无此约束（手势仍 open，回报落在账上）。
 * (2) 命中链＝按下/CLICK 目标沿 parent 到根的逐层段（段构造 TouchGestureAudit
 *     Model.chainSegment：instanceN 自动名换类名——工具栏按钮实例无手名，裸
 *     记 name 会把候选 3 的判据段记成 instance17 不可辨识；手名照抄——候选 4
 *     的 __FarmlandItem__<r>.<c>/__crop__ 段）。非显示目标（防御位）交空链，
 *     模型渲染 unknown。
 * (3) cursor 名农场读 farmView.cursorCtrl.name（CursorControl.hx:71，onTouch
 *     ClickFlash 同通道）、农场通道未装载时读牧场 Cursor.name 静位兜底
 *     （mc.view.main.cursor.Cursor.hx:21，初值空串→模型渲染 unknown）——本单
 *     验收现象在农场工具链，牧场静态位只是未装载期的诚实空值不是第二判据面。
 * 薄记面：eval 上 DiagLog 整体关停（ioOn=false），接线级测试构造本类零日志
 * 副作用；行落盘走 DEBUG 级过 DiagLog.debug 的 debugEnabled 开关（diag-log.md
 * 打点规则 4，吞灭/预警 WARN 不受开关管）。
 *
 * —— #462 长按提示摆放到手指左上方（spec/interaction-map.json hover-tip 条
 * 所有者 2026-12-29 修订，判定核/纯函数 shim.TouchTipPlacement）——
 * 桌面摆放公式「左缘指针左 5、顶边指针下 20」（// legacy/decompiled/
 * main3_v_221/scripts/common/view/tip/MouseTip.as set_mX/set_mY）在真机上把
 * 提示放进手指右下方——手掌正对位置（issue #462 所有者 2026-12-29 反馈）。
 * TipLayer 与各个 Tip 类是翻译类不能改（issue 边界「只改 src/shim/」），接缝
 * = EXIT_FRAME 帧钩子（PopUpShadowPadRuntime.install 先例——EffectManager/
 * Timer/MOUSE_MOVE 的位置写在帧内落定，EXIT_FRAME 在帧末、同帧渲染之前，
 * 改写后渲染看不到旧摆位——「首次可见位置不能闪一帧旧位置」的机器面）。
 * 接线裁决五条：
 * (1) **窗口＝长按合成 over 活跃期**（issue 原文「只在长按调出期间生效」）：
 *     pump 泵出 SynthOver 即置位、泵出 SynthOut 即复位——合成 ROLL_OVER 把
 *     提示链拉起（TipControl.show → TipLayer 300ms Timer）与该链的 ROLL_OUT
 *     收尾（hideTip）都在窗口内，常显支 SynthOverPersistent 不置位（不是长按
 *     手势）。穿透面如实登记：原生 ROLL_OVER 不可拦截（TouchInput.hx 类头
 *     拦截设计第 1 条），按下瞬间的穿透提示（show 于长按到点前、窗口未开）
 *     保持桌面摆位——它落在手指正下方被手掌整个挡住，issue 的现象与验收
 *     （「信息在手指左上方，不被手挡住」）不受影响，严格照 issue 字面不收
 *     编；长按到点后 onTipShow 整链 remove+重排，该瞬态随之消失。
 * (2) **族判定＝类型白名单**（issue 原文「只管跟随手指的提示」）：MouseTip/
 *     CropInfoTip/DiyMouseTip/HistoryItemTip 四类——框架 TipLayer 按 mX/mY
 *     定位的那批，加载面逐类核实：MouseTip 装商店/仓库/背包/工具栏/牌类
 *     （ShopView/WarehouseView/MyBagView/ToolBar/ToolBoxBar/CardsGameWindow/
 *     NPCView/PersonInfo/UIController/GiftWindow 的 TIP_NAME_MOUSE 系），
 *     CropInfoTip 装仓库作物详情（TIP_NAME_CROPINFO_MOUSE 系），DiyMouseTip
 *     装装饰编辑悬停（DecorateView TIP_NAME_DIY_MOUSE），HistoryItemTip 装
 *     成果/成鱼瓦片（TIP_NAME_PROFILE_HISTORY）。**LandInfoTip 显式排除**
 *     （extends Tip 直支不继承 MouseTip——类型白名单本就不含它，显式判负
 *     是继承链漂移的防御钉）：它已是左上摆放（mX−60/mY−120，LandInfoTip.
 *     as:387-397）且自 #440 起轻点常显不挡手（issue 原文「保持不变」）。
 *     牧场半边（mc/view/main/tip 族 + mc/view/farm/{animals,land} 提示族）
 *     不在农场框架 TipLayer 链上（宿主是牧场自己的窗口/提示层），scope
 *     外不触碰。判定核不放进 TouchTipPlacement（纯函数入参表是 issue
 *     逐字枚举的，族知识是接线面的）——静态白名单 isFollowTip 在本类。
 * (3) **发现通道＝TipLayer 类型扫描 + 子件遍历**：TipLayer 是翻译类无私有
 *     面可读（m_tip 私有不碰）——子件即当前在显提示（TipLayer.as:72-88
 *     getTip addChild + :51-58 remove 的结构不变量：任何时刻至多一个在显
 *     提示是层子件，缓存副本移除不离子件表即不可能——removeChild 在
 *     remove() 里逐字做了）。层缓存 + stage==null 即时作废（牧场层
 *     findPastureLayer 同款纪律），缓存未命中期全树扫描每帧至多一次且
 *     命中即终（生产层随 FarmStage 长存，扫描只在 boot 窗口重复）；
 *     TipLayer 在 FarmStage 坐标系原点无变换（FarmStage 建层直挂、
 *     PlayerBox 只动舞台逻辑尺寸不动树内变换——显示对象坐标全走舞台
 *     逻辑单位，PlayerBox.hx 类头），层局部坐标 = 舞台逻辑坐标，摆放
 *     输出直写子件 x/y 无需换算（桌面公式 mX−5/mY+20 直写 x/y 同一
 *     坐标系前提，MouseTip.as:44-88）。
 * (4) **改写＝喂实测宽高的纯函数输出**：TouchTipPlacement.place(
 *     m_lastX, m_lastY, child.width, child.height, stageWidth, stageHeight)
 *     ——触点即 m_lastX/m_lastY（合成事件坐标载体的同一份读数，长按手势
 *     内 down/move 更新；抬起后不再喂，长按窗内恒是「手指当前/最后位置」）；
 *     宽高读 child.width/height（eval TextField 量宽退化是 rig 事实不是
 *     缺陷——真机 autosize 文本量宽真实，改写对拍同函数同输入逐位相等）。
 *     每帧无条件重算重写：同值赋值幂等（openfl x/y setter 同值仍走赋值，
 *     无重排脏标放大——每帧两写对静止手指是恒等写），移动跟随由「触点
 *     更新 → 下一帧末重写」承载（spec「移动时跟随（同样的规则）」——
 *     stageMove 的桌面写 mX/mY 同帧先落、帧末被改写覆盖，渲染只见新位）。
 * (5) **html5/桌面不变**：install 目标闸（TouchInput.hx）保证本类只在
 *     android 接线——帧钩子构造即挂但本类实例只存在于 android；eval 测试
 *     直接构造走同一接线（TouchInputWiringTest 先例）。
 *
 * —— #484 悬停提示准入闸（没有手指按着、又不是触屏层自己合成的，拦下；
 * 判定核 shim.TouchTipGateModel，单测 test/shim/TouchTipGateModelTest.hx，
 * 接线级契约 test/shim/TouchTipGateWiringTest.hx）——
 * 缺陷链（issue 现象 1，所有者 2026-12-29 自动测试 run 52522446062 实机
 * 录像与坐标推导）：商店点「确定」→ 购买窗关闭 → 手指位置底下露出商店
 * 格子 → openfl 抬起后段的 over/out 过渡（或补的鼠标移动）给格子派**原生
 * ROLL_OVER**（不可拦截，TouchInput.hx 类头拦截设计第 1 条——穿透登记
 * 当时只算了「按下期穿透瞬态提示」一种形态，漏掉的就是这种**没有手指
 * 按着**的穿透）→ onTileItemOver → showTip → 手指早已抬起、永不产生配对
 * 的 ROLL_OUT，说明一直残留；商店/仓库/背包/工具栏/右上角图标所有挂
 * ROLL_OVER 出说明的监听同受其害。接线裁决四条：
 * (1) **拦截点＝m_app 的 TIP_SHOW，priority 1000**：TipControl.show 把
 *     TIP_SHOW 派到 msgCenter（生产上即 FarmApplication 本体——
 *     FarmApplication implements IMsgCenter 转发 m_dispatcher，
 *     FarmApplication.hx:417-421/:510-513），TipLayer 注册在 priority 0
 *     （TipLayer.hx:111）且本闸的 install 晚于 TipLayer 注册
 *     （FarmApplication.startup 末尾）——同优先级按注册序派发会落在
 *     TipLayer 后面失去拦截面，只能靠 priority > 0 抢前。stopImmediate
 *     Propagation 终止同事件的剩余监听循环＝「TipLayer 同位的 priority-0
 *     监听收不到」的净效果。牧场的 mc/view/main/tip 族（McAPI 通道的
 *     静态 TipControl.show）不走农场 TIP_SHOW 总线，天然在闸外，与 #462
 *     「牧场半边 scope 外不触碰」同款边界。
 * (2) **拦下联动一发 TIP_HIDE**（issue 要做什么第 1 条末行「商店、仓库
 *     等窗口关闭时，若它带出的说明还在，也要收掉」）：穿透 show 被拦下时
 *     前一个合法提示可能仍在屏（含 TipLayer 300ms 待显窗内已暂存未建的
 *     那一发）——收编走 FarmApplication.hideTip（FarmApplication.hx:835，
 *     #440 离树兜底同款通道，内部判 farmView/tipCtrl 非空）；TipLayer.
 *     onTipHide 对空表/无提示 no-op（TipLayer.hx:97-104），无提示时无害。
 *     TIP_HIDE 与 TIP_SHOW 异型，重入派发不会回到本闸。
 * (3) **喂入面与时机**（判定核类头「输入」节的纪律镜像）：手指态在
 *     onTouchDown/onTouchUp 的捕获优先位入口喂（m_gestureActive 的镜像
 *     ——捕获位先于同事件后段的 over/out 过渡跑，穿透 show 到达闸时手指
 *     状态已就位；onTouchUp 里喂在 pump 之前，与 m_gestureActive 的结帐
 *     序同款）；合成授权在 pump 的 SynthOver/SynthOverPersistent/
 *     SynthOut 三支**派发前**喂（m_tipFollowWindow 置位先于派发的同款
 *     纪律——合成派发链上的监听同步 showTip 时准入状态须已就位）；
 *     #440 离树兜底跳过的冲账 SynthOut 照样喂——hideTip 兜底已收详情，
 *     授权不能跟着悬案残留。
 * (4) **html5/桌面不变**：install 目标闸保证本类实例只存在于 android
 *     （与帧钩子同一句裁决 (5)）——闸监听构造即挂但 html5 上无人构造
 *     本类，桌面悬停配对语义逐字节不变。
 * 穿透面登记：闸只灭「无手指、非合成」的 show——按下期的穿透瞬态提示
 * （结构保留面，拦截设计第 1 条）由手指通道放行，其收编仍归配对 out
 * 不归本闸；代码主动显示的提示经接线普查（issue PR 说明的逐处归类）
 * 全部是 hover 驱动监听或牧场半边静态通道，无误伤面。
 */
class TouchInputRuntime {
	// 光标层复扫周期（ENTER_FRAME 帧数）：~0.4s@24fps，推导见 TouchInput.hx
	// 类头「光标层拨动的取法」节
	private static inline var CURSOR_SWEEP_FRAMES:Int = 10;

	// 工具栏按钮高亮滤镜（样式登记在 TouchInput.hx 类头「实现参数登记」节；
	// setter 内 clone，复用单件安全——openfl DisplayObject.set_filters 逐件
	// clone 后入 __filters）。// changed for #452：只服务农场工具栏钮态与
	// 牧场钮两写点——背包格自 #452 起换用 BAG_GLOW，黄边在透出草地的背包
	// 底板上对比弱（issue #452 现象 1）
	private static final TOOL_GLOW:BitmapFilter = new GlowFilter(0xFFFF00, 1, 6, 6, 3, 1);

	// 背包格子选中高亮滤镜（// issue #452 逐字指定：GlowFilter(0xFF6600, 1,
	// 8, 8, 6, 1, true)——橙色是游戏里价格文字的颜色，在白色格子与透出草地
	// 的绿色底板上都清楚；inner=true 画在格子里面，向外发散会染到相邻格子
	//（#437 之前所有者报过的问题），内侧发光不越界；blur 8/strength 6 比
	// TOOL_GLOW 的 6/3 明显更宽）。只落背包格一写点（applyBagCellGlow）——
	// 工具栏与牧场钮继续用 TOOL_GLOW 不动（issue 原文）。识别走 indexOfBagGlow
	// 按同款参数认（只换滤镜不改识别＝复扫认不出自己每 10 帧叠一枚，#437
	// 复发形态）；全仓核实 0xFF6600 无其他 GlowFilter 写入方（src/ 全树
	// grep——0xFF6600 仅以字体颜色串出现在 RedUpWindow 的价格文案，无滤镜
	// 写入），参数同形即本层所施不误伤
	private static final BAG_GLOW:BitmapFilter = new GlowFilter(0xFF6600, 1, 8, 8, 6, 1, true);

	// PORT-NOTE: issue #516——农牧切换（shim.PastureSwitch）剥离开侧 stage
	// 输入监听时，本类的 9 条鼠标族 stage 监听必须**存活**（两侧共用的输
	// 入适配层，牧场侧走牧场分支，剥掉它整个触屏适配随第一次进牧场永久
	// 死亡）。存活面以「本类注册的鼠标族回调集合」对外提供：构造尾一次性
	// 登记，切换布线按 Reflect.compareMethods 逐个比对豁免。ENTER_FRAME/
	// EXIT_FRAME 不在输入族清扫面（帧广播走另一条暂停通道），不入此册。
	public static final STAGE_INPUT_CALLBACKS:Array<Dynamic->Void> = [];

	private var m_app:FarmApplication;

	private var m_stage:Stage;

	private var m_model:TouchGestureModel;

	// #291 动作瞬显 + 高亮的判定核（单测受测面，test/shim/
	// TouchCursorFeedbackModelTest.hx + TouchCursorFixedWindowTest.hx 契约）
	private var m_cursorFeedback:TouchCursorFeedbackModel;

	// #292 牧场动作瞬显 + 高亮的判定核（单测受测面，test/shim/
	// TouchPastureFeedbackModelTest.hx 契约）
	private var m_pastureFeedback:TouchPastureFeedbackModel;

	// #324 列表内容拖动的判定核（单测受测面，test/shim/
	// TouchListScrollModelTest.hx 契约；接线级 test/shim/
	// TouchListScrollWiringTest.hx——头注「#324 列表内容拖动接线」节）
	private var m_listScroll:TouchListScrollModel;

	// #382 手势审计的判定核（单测受测面，test/shim/
	// TouchGestureAuditModelTest.hx 契约——四候选判据行在模型侧组装，本类
	// 只喂观测与落盘，头注「#382 手势审计接线」节）
	private var m_audit:TouchGestureAuditModel;

	// #484 悬停提示准入闸的判定核（单测受测面，test/shim/
	// TouchTipGateModelTest.hx 契约——两通道或允的机器化，本类只喂手指态/
	// 合成授权与执行拦截，头注「#484」节）
	private var m_tipGate:TouchTipGateModel;

	// #324 本次手势的滚动写入面（onDown 经 findScrollBase 解析宿主后读一次；
	// 起始位/上界/页尺寸的快照取法见头注「#324 列表内容拖动接线」节）
	private var m_scrollBar:VScrollBar;
	private var m_scrollStartPos:Float;
	private var m_scrollMaxPos:Float;
	private var m_scrollPageSize:Float;

	// SET_CURSOR 监听已挂标记（cursorCtrl 装载晚于构造时由复扫补挂，见
	// TouchInput.hx 类头接线选型第 2 条）
	private var m_cursorEventAttached:Bool = false;

	// 牧场 CURSOR/API 监听已挂标记（构造即挂——ViewControl 是全局单例事件
	// 总线、早于牧场模块装载存在；与农场「晚装载补挂」不同形是因为牧场无
	// cursorCtrl 通道，事件源本体就是单例）
	private var m_pastureEventAttached:Bool = false;

	// 牧场光标层缓存实例（复扫周期的全树遍历刷新——并进 sweepScene 同一次
	// 扫描；stage==null 离队由 findPastureLayer 即时作废，语义见 TouchInput.hx
	// 类头「光标层拨动的取法」节）
	private var m_pastureLayer:PastureCursorLayer;

	// down→up 之间为 true：喂合成事件 buttonDown 位用（原生同形：按住期间
	// 合成的 over/out 带 buttonDown=true，抬起后的为 false）
	private var m_gestureActive:Bool = false;

	// 自产事件派发期间置位（拦截设计第 4 条，TouchInput.hx 类头）
	private var m_synthesizing:Bool = false;

	// 触点最新舞台坐标（合成事件的坐标载体）
	private var m_lastX:Float = 0;

	private var m_lastY:Float = 0;

	// #462 长按提示摆放窗口：长按合成 over 活跃期为 true（pump 的 SynthOver
	// 置位/SynthOut 复位，常显支不置位——类头「#462」节裁决 (1)）
	private var m_tipFollowWindow:Bool = false;

	// #462 TipLayer 缓存实例（发现通道见类头裁决 (3)——stage==null 即时作废，
	// findPastureLayer 同款纪律）；缓存未命中期 EXIT_FRAME 每帧全树扫描一次
	private var m_tipLayer:TipLayer = null;

	// 光标层复扫倒计帧
	private var m_sweepCountdown:Int = 0;

	/**
	 * 构造即接线（与提取前 TouchInput.install 的 android 段逐行同形）：
	 * 模型三件 + 原生合成链捕获优先位监听（down/move/up/click 喂模型与吞灭
	 * 闸）+ 非捕获位动作瞬显触发器 + 原生 over/out 拦截 + ENTER_FRAME 心跳
	 * + 复扫一次。注册值常量在 shim/TouchInput.hx（参数登记面）。
	 */
	public function new(stage:Stage, app:FarmApplication) {
		m_app = app;
		m_stage = stage;
		m_model = new TouchGestureModel(TouchGestureModel.LONG_PRESS_MS, TouchInput.TOLERANCE_PX);
		m_cursorFeedback = new TouchCursorFeedbackModel(TouchInput.FLASH_TIMEOUT_MS, TouchInput.FARM_NO_SEGMENT_WINDOW_MS);
		m_pastureFeedback = new TouchPastureFeedbackModel(TouchInput.PASTURE_FLASH_TIMEOUT_MS, TouchInput.PASTURE_NO_SEGMENT_WINDOW_MS);
		// #324：容差沿用 TOLERANCE_PX（issue 原文「沿用 TOLERANCE_PX = 12」，
		// 注册值见 TouchInput.hx 头注）——与长按链移出容差同源，喂养照常下的
		// 自洽性推导见头注「#324 长按链喂养裁决」节
		m_listScroll = new TouchListScrollModel(TouchInput.TOLERANCE_PX);
		// #382：手势审计核（无参构造——不持第二份阈值，长按时长由 m_model 独裁）
		m_audit = new TouchGestureAuditModel();
		// #484：准入闸判定核（无参构造——手指态/合成授权由本类喂入）
		m_tipGate = new TouchTipGateModel();
		// #484：TIP_SHOW 拦截点（类头「#484」节裁决 (1)——priority 1000 抢在
		// TipLayer 的 priority 0 之前；install 晚于 TipLayer 注册，同优先级按
		// 注册序派发会落在它后面失去拦截面）。msgCenter 即 m_app 本体（生产上
		// FarmApplication implements IMsgCenter 转发 m_dispatcher——
		// FarmApplication.addEventListener 判 m_dispatcher 非空，未装配的替身
		// rig 上是 no-op 无害）
		m_app.addEventListener(TipEvent.TIP_SHOW, onTipShowGate, false, 1000);
		m_scrollBar = null;
		m_scrollStartPos = 0;
		m_scrollMaxPos = 0;
		m_scrollPageSize = 0;
		m_cursorEventAttached = false;
		m_pastureEventAttached = false;
		m_pastureLayer = null;
		m_gestureActive = false;
		m_synthesizing = false;
		m_sweepCountdown = CURSOR_SWEEP_FRAMES;
		m_lastX = 0;
		m_lastY = 0;
		// 原生合成链：down/move/up 喂模型、click 过吞灭闸——捕获 + 最高优先，
		// 抢在一切业务监听（含 CursorLayer/ToolTipLayer 的 stage 监听）之前
		m_stage.addEventListener(MouseEvent.MOUSE_DOWN, onTouchDown, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_MOVE, onTouchMove, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_UP, onTouchUp, true, 1000);
		m_stage.addEventListener(MouseEvent.CLICK, onTouchClick, true, 1000);
		// #291 动作瞬显触发器：stage **非捕获**位（priority 0，CursorLayer.
		// stageClick 同位）——到达这里的 CLICK 人群与 stageClick 严格同集，
		// 点工具栏按钮的 CLICK 被 stopPropagation 挡在 stage 之外（TouchInput
		// 类头接线选型第 1 条）
		m_stage.addEventListener(MouseEvent.CLICK, onTouchClickFlash, false, 0);
		// 原生 over/out 拦截注册（TouchInput 类头拦截设计第 1 条）：MOUSE 两
		// 型真吞，ROLL 两型对原生无拦截效果（native 无捕获阶段），保留仅作
		// 对称保险
		m_stage.addEventListener(MouseEvent.MOUSE_OVER, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.ROLL_OVER, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.MOUSE_OUT, onNativeHover, true, 1000);
		m_stage.addEventListener(MouseEvent.ROLL_OUT, onNativeHover, true, 1000);
		// 心跳（长按到点判定 + 瞬显帧观察）+ 光标层周期复扫
		m_stage.addEventListener(Event.ENTER_FRAME, onEnterFrame);
		// #462：提示摆放改写帧钩子——EXIT_FRAME 在帧末、同帧渲染之前（TipLayer
		// onTimer 的 Timer 回调与 stageMove 的 MOUSE_MOVE 都在帧事件外的输入/
		// 定时器段落定，EXIT_FRAME 是它们之后、渲染之前的最后一个公开帧事件，
		// PopUpShadowPadRuntime.install 先例）。priority 0：无其他 EXIT_FRAME
		// 监听写提示位置（PopUpShadowPad 只动弹窗垫层），次序无依赖
		m_stage.addEventListener(Event.EXIT_FRAME, onExitFrame);
		m_tipFollowWindow = false;
		m_tipLayer = null;
		applyCursorLayers();
		// PORT-NOTE: issue #516——切换布线的存活豁免册登记（字段注）。生产单
		// 实例一次性装满；测试 rig 多实例时同方法名回调经 compareMethods 归
		// 并（同一对象+同一方法判等），无害
		if (STAGE_INPUT_CALLBACKS.length == 0) {
			STAGE_INPUT_CALLBACKS.push(onTouchDown);
			STAGE_INPUT_CALLBACKS.push(onTouchMove);
			STAGE_INPUT_CALLBACKS.push(onTouchUp);
			STAGE_INPUT_CALLBACKS.push(onTouchClick);
			STAGE_INPUT_CALLBACKS.push(onTouchClickFlash);
			STAGE_INPUT_CALLBACKS.push(onNativeHover);
		}
	}

	// —— 原生事件入口（stage 捕获优先位）——

	// 按下：喂模型（target=命中子目标，stageX/Y=逻辑视口触点），MOUSE_DOWN
	// 本身放行（press/drag 语义原样）
	private function onTouchDown(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		// #484：手指态喂准入闸（捕获优先位入口——先于同事件后段的 over/out
		// 过渡跑，穿透 show 到达闸时手指状态已就位，类头「#484」节裁决 (3)）
		m_tipGate.onFingerDown();
		m_lastX = param1.stageX;
		m_lastY = param1.stageY;
		// #440：点击常显目标解析——命中落在非荒地 LandItemRender 子树内时，
		// 以渲染器**本体**（不是命中叶子）为 target 走常显支：叶子常是 __crop__
		// 作物素材，收获/铲除后离树，记住叶子则收起用的 SynthOut 派不到
		// FarmLandsView 的捕获监听、详情残留（spec 修订条「改为点击显示」；
		// 解析规则与 waste 门见 findLandInfoTarget 头注）。审计与列表核仍喂
		// 原始命中叶子——hitChainOf 的候选 4 判据段（__crop__）与宿主解析都
		// 以真实命中面为准，常显改写只作用在手势判定核
		var landTarget:LandItemRender = findLandInfoTarget(param1.target);
		if (landTarget != null) {
			m_model.onDown(param1.stageX, param1.stageY, landTarget, As3.getTimer(), true);
		} else {
			m_model.onDown(param1.stageX, param1.stageY, param1.target, As3.getTimer());
		}
		// #382：审计喂入（与 m_model 同一份事件流的镜像 + 按下命中链；观测面
		// 不改行为——吞灭判定仍在本类 onTouchClick 的两核 consume）
		m_audit.onDown(param1.stageX, param1.stageY, hitChainOf(param1.target), As3.getTimer());
		flushAuditLines();
		// #324：列表拖动核喂 target（模型自解析宿主，onMove 才产增量）；
		// 写入面同刻读起始位快照（宿主不可解析即空面，全程零写零吞）
		m_listScroll.onDown(param1.stageX, param1.stageY, param1.target);
		beginListScrollWrite(param1.target);
		m_gestureActive = true;
		// #440：按下收账标记——本批动作里若含 held 冲账的 SynthOut（按下产的
		// 唯一动作形态），离树目标走 hideTip 兜底（pump 头注结构不变量）
		pump(true);
	}

	// 移动：喂模型（容差/移出判定），MOUSE_MOVE 本身放行（拖动滚动、Tip 跟随）
	private function onTouchMove(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		m_lastX = param1.stageX;
		m_lastY = param1.stageY;
		m_model.onMove(param1.stageX, param1.stageY, As3.getTimer());
		// #324：长按链喂养照常（头注「#324 长按链喂养裁决」节——onset move
		// 恰把长按链 PENDING→CANCELLED，无需冻结），随后取走增量流逐条钳写
		m_listScroll.onMove(param1.stageX, param1.stageY);
		applyListScrollWrite();
		pump();
	}

	// 抬起：喂模型后先结 m_gestureActive（随后合成 out 的 buttonDown=false，
	// 与原生「抬后的 out」同形），MOUSE_UP 本身放行
	private function onTouchUp(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		m_lastX = param1.stageX;
		m_lastY = param1.stageY;
		m_model.onUp(As3.getTimer());
		// #324：拖动核在此武装吞灭配对 CLICK（onUp 无增量产出，无需取走）
		m_listScroll.onUp();
		m_gestureActive = false;
		// #484：手指抬起喂准入闸（m_gestureActive 结帐序的镜像——先于下方
		// pump 的合成派发，抬起后段的穿透 show 到达闸时手指已离屏，类头
		// 「#484」节裁决 (3)）
		m_tipGate.onFingerUp();
		pump();
		// #382：审计的 up 结账必须在 pump 之后（头注「#382 手势审计接线」节
		// 契约 (1)——帧饿路径的 SynthOver 由 m_model.onUp 到点复检入队、pump
		// 派发时才回报 onTipFired，先结账会把 tip=1 丢成 tip=0、吞灭来源误归
		// armed-residue）
		m_audit.onUp(param1.stageX, param1.stageY, As3.getTimer());
		flushAuditLines();
	}

	// CLICK：吞灭闸（长按配对的那一发点击在此消失，openfl 的 CLICK 紧跟
	// MOUSE_UP 派发，时序天然在吞灭武装之后）
	private function onTouchClick(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		// #324：两判定核的吞灭闸并联——各武装各的一次性吞灭，同一次 CLICK 双
		// 武装时一次消费两清（武装严格绑定本发，两核 onDown 清残留不受影响）
		var gestureSwallow:Bool = m_model.consumeClickSuppression();
		var listSwallow:Bool = m_listScroll.consumeClickSuppression();
		// #382：审计回报（观测面——两布尔是闸上的判定结果，吞灭仍由下方
		// stopImmediatePropagation 执行，本类不改行为）
		m_audit.onClick(auditCursorName(), hitChainOf(param1.target), gestureSwallow, listSwallow);
		flushAuditLines();
		if (gestureSwallow || listSwallow) {
			param1.stopImmediatePropagation();
		}
	}

	// —— #484 悬停提示准入闸的拦截点（头注「#484」节）——

	// TIP_SHOW 拦截点（类头裁决 (1)/(2)）：准入判定核说拦即拦——
	// stopImmediatePropagation 把本事件挡在 TipLayer 的 priority-0 监听之外
	//（同优先级注册序派发，本闸 priority 1000 恒先跑），并联动一发 TIP_HIDE
	// 收编前一个可能仍在屏的合法提示（商店、仓库等窗口关闭时若它带出的说明
	// 还在也要收掉，issue 要做什么第 1 条末行；TIP_HIDE 幂等——TipLayer.
	// onTipHide 对空表/无提示 no-op）。放行面零干预——事件原样走完剩余监听
	// 循环，本闸不产生任何副作用
	private function onTipShowGate(param1:TipEvent):Void {
		if (m_tipGate.allowTipShow() == true) {
			return;
		}
		param1.stopImmediatePropagation();
		if (m_app != null) {
			m_app.hideTip();
		}
	}

	// —— #324 列表内容拖动写入面（头注「#324 列表内容拖动接线」节）——

	// 按下时经模型静态解析宿主并读「起始位 × 1 次」快照。宿主解析与判定核内部
	// 同走 findScrollBase（同输入同结论，wiring 不另立判据）；bar 只走真
	// ScrollBase 的公共字段通道（宿主可用即真滚动条在场——替身令牌宿主只在
	// 模型层单测出现，经本类永远空写入面）。起始位快照含窄化回读后的当前值，
	// 手势内不再读（对 scrollChange 窄化免疫，模型类头「为什么折叠是 wiring
	// 的手」节）
	private function beginListScrollWrite(target:Dynamic):Void {
		m_scrollBar = null;
		m_scrollStartPos = 0;
		m_scrollMaxPos = 0;
		m_scrollPageSize = 0;
		var node:DisplayObject = Std.isOfType(target, DisplayObject) ? (cast target : DisplayObject) : null;
		var host:DisplayObject = TouchListScrollModel.findScrollBase(node);
		if (host == null || !Std.isOfType(host, ScrollBase)) {
			return;
		}
		m_scrollBar = cast(host, ScrollBase).vScrollBar;
		if (m_scrollBar == null) {
			return;
		}
		m_scrollStartPos = m_scrollBar.scrollPosition;
		m_scrollMaxPos = m_scrollBar.maxScrollPosition;
		m_scrollPageSize = m_scrollBar.pageSize;
	}

	// 每个 move 后取走增量流逐条钳写 scrollPosition（fold 形态：每条增量都折
	// 进按下起始位而非上一读回值——读回值带窄化误差，逐条读会把它滚进手势）。
	// 增量流无条件先取走再判写入面：判定核已解析出宿主而写入面缺席（令牌替身
	// 宿主）时丢弃，不留积压
	private function applyListScrollWrite():Void {
		var deltas:Array<Float> = m_listScroll.drainDeltas();
		if (deltas.length == 0) {
			return;
		}
		if (m_scrollBar == null) {
			return;
		}
		for (delta in deltas) {
			var pos:Float = TouchListScrollModel.clampContentPosition(m_scrollStartPos, delta, m_scrollMaxPos, m_scrollPageSize);
			m_scrollBar.scrollPosition = As3.intOf(pos);
		}
	}

	// —— #440 地块详情常显目标解析（契约见 test/shim/TouchLandInfoWiringTest.hx）——

	/** 触摸按下命中是否落在「点击常显目标」上、落在哪个（// issue #440）。
	 *
	 * 从命中叶子沿 parent 往根走，找到 module.mainScene.farmLand.widgets.
	 * LandItemRender 即它是常显目标本体：轻点地块调出详情（LandInfoTip）、
	 * 抬起后不消失，下一次在任意位置按下时先合成 out 收起（spec/
	 * interaction-map.json hover-detect 条所有者修订原文）。三个硬语义：
	 * - 返回的是 LandItemRender **本体**，不是命中的叶子——地块上常被命中的
	 *   是作物剪辑 `__crop__`，收获/铲除后叶子离树，若记住叶子，收起用的
	 *   SynthOut 就派不到 FarmLandsView 的 useCapture 监听（FarmLandsView.
	 *   hx:248-249），详情残留；
	 * - 荒地与扩建牌不适用：LandItemRender.waste == true 的渲染器返回
	 *   null（spec 修订条原文「荒地与扩建牌不适用本例外」——扩建牌只挂在
	 *   waste 渲染器上，FarmLandsView.hx:763-773，waste 门天然覆盖）。waste
	 *   判据读 get_waste 惰性字段（LandItemRender.hx:86-90）；
	 * - 离树的渲染器按结构解析不受影响（walk 只看 parent 链——切场景后整
	 *   棵子树离树时由 wiring 的 stage==null 兜底走 FarmApplication.hideTip
	 *   （// issue #440 兜底行），本函数不掺和显示判断。
	 * 非显示目标/null 是防御位（拦截链上 target 恒为显示对象，单测喂令牌
	 * 走 null 支）。命中链上没有 LandItemRender → null（普通手势原样）。 */
	public static function findLandInfoTarget(hit:Dynamic):LandItemRender {
		// 非显示目标/null 防御位（拦截链上 target 恒为显示对象，单测喂令牌走
		// 本支——hitChainOf 同款型检先行纪律，不盲转）
		if (!Std.isOfType(hit, DisplayObject)) {
			return null;
		}
		var node:DisplayObject = cast(hit, DisplayObject);
		while (node != null) {
			if (Std.isOfType(node, LandItemRender)) {
				var render:LandItemRender = cast(node, LandItemRender);
				// 荒地与扩建牌不适用（spec 修订条原文——扩建牌只挂 waste 渲染
				// 器，waste 门天然覆盖）。waste 是强类型存取器读（get_waste，
				// LandItemRender.hx:86-90），不走 Dynamic 裸读；渲染器不嵌套
				//（FarmLandsView 逐格平铺），首个命中即结论
				if (render.waste) {
					return null;
				}
				return render;
			}
			node = node.parent;
		}
		return null;
	}

	// —— #382 手势审计接线（观测面，头注「#382 手势审计接线」节）——

	// 命中链构造（契约 (2)）：目标沿 parent 到根的逐层段、根→叶序；段构造走
	// TouchGestureAuditModel.chainSegment（instanceN 自动名换类名/手名照抄）。
	// 非显示目标（防御位——模型 target 载荷在 wiring 侧才保证是显示对象）交
	// 空链，模型渲染 unknown。cast 前必型检（无查盲转不裸做，beginListScroll
	// Write 同款纪律）
	private function hitChainOf(target:Dynamic):Array<String> {
		var chain:Array<String> = [];
		var node:DisplayObject = Std.isOfType(target, DisplayObject) ? (cast target : DisplayObject) : null;
		while (node != null) {
			var cls:Class<Dynamic> = Type.getClass(node);
			chain.unshift(TouchGestureAuditModel.chainSegment(node.name, cls == null ? null : Type.getClassName(cls)));
			node = node.parent;
		}
		return chain;
	}

	// CLICK 时刻的 cursor 名（契约 (3)）：农场 cursorCtrl.name 优先（本单验收
	// 现象在农场工具链——收获手选没选上正是候选 3 的判据），农场通道未装载
	// （boot 期/替身 rig）读牧场 Cursor.name 静位兜底、初值空串由模型渲染
	// unknown——不是第二判据面，是未装载期的诚实空值
	private function auditCursorName():String {
		if (m_app != null && m_app.farmView != null && m_app.farmView.cursorCtrl != null) {
			return m_app.farmView.cursorCtrl.name;
		}
		return PastureCursor.name;
	}

	// 审计行落盘：drainLines 逐条经 DiagLog 落 CAT_GESTURE。DEBUG 级过
	// DiagLog.debug 的 debugEnabled 开关（diag-log.md 打点规则 4——常态观测点
	// 受开关管），WARN/INFO 直落（吞灭/预警是本单裁决面，不受开关管）；eval 上
	// DiagLog 整体关停，接线级测试零日志副作用。每喂必冲——缓冲不积压，会话
	// 512K 上限的丢老保尾永远只面对在途的一两行
	private function flushAuditLines():Void {
		for (line in m_audit.drainLines()) {
			if (line.level == DiagLog.LEVEL_DEBUG) {
				DiagLog.debug(line.category, line.message);
			} else {
				DiagLog.log(line.level, line.category, line.message);
			}
		}
	}

	// #291 动作瞬显触发器（stage 非捕获位）：被长按吞灭的 CLICK 在捕获位就被
	// stopImmediatePropagation 掐死、走不到这里——suppressed 实参恒 false
	//（模型仍按契约带该形参，自含「长按被吞的 CLICK 不触发显示」规则防接线
	// 形态漂移）。箭头/空名/null 的 CLICK 经模型收层是防御位（可达路径上
	// SET_CURSOR 已先收）。本层不驱动时间轴：动作段由 CursorLayer 自己的
	// stageClick 照常 gotoAndPlay(2)——同位监听同发 CLICK，谁前谁后都不影响
	//（stageClick 判子剪辑自身 visible 不判层，剪辑照播）
	private function onTouchClickFlash(param1:MouseEvent):Void {
		// 农场半边（#291；#321 的固定窗与排除修复都在判定/接线面）
		if (m_cursorFeedback != null
			&& m_app != null && m_app.farmView != null && m_app.farmView.cursorCtrl != null) {
			m_cursorFeedback.onClick(m_app.farmView.cursorCtrl.name, false, As3.getTimer());
			if (m_cursorFeedback.shouldShowCursorLayer() == true) {
				positionCursorAt(Std.int(param1.stageX), Std.int(param1.stageY));
			}
			applyFarmCursorVisible();
		}
		// 牧场半边（#292）：光标名读 Cursor.name 静态位（CURSOR 与 API 两路
		// setCursor/setCursorForAPI 都先写 name 再派事件，覆盖两路；牧场无
		// 农场式 cursorCtrl 通道）。补位：牧场 cursorMove 逐帧把 currentCursor
		// 挪到 stageX/Y 但 lime 合成链 CLICK 前未必有 MOVE 到触点，受理 CLICK
		// 时原点补一次定位（牧场无农场 CROPSEED 式居中特例）；已在触点时同值
		// 赋值，幂等无害
		if (m_pastureFeedback != null) {
			m_pastureFeedback.onClick(PastureCursor.name, false, As3.getTimer());
			if (m_pastureFeedback.shouldShowCursorLayer() == true) {
				positionPastureCursorAt(Std.int(param1.stageX), Std.int(param1.stageY));
			}
			applyPastureCursorVisible();
		}
	}

	// 牧场 CURSOR/API 事件接线：换光标＝新实例停首帧——保持显示＝残留在最后
	// 触点（违反 spec「播完自动回到隐藏」），模型一律收层（同名重发同收，
	// setCursorHandler 同名也重建实例），随即拨可见性；高亮跟光标名走，
	// 换名即刷新（CURSOR 事件的 cursorName 与 Cursor.name 同步，API 事件同带
	// cursorName 字段，Cursor.setCursorForAPI 逐行核实）
	private function onPastureCursorSet(param1:PastureCursorEvent):Void {
		m_pastureFeedback.onCursorChange(param1.cursorName);
		applyCursorLayers();
	}

	// #291 SET_CURSOR 接线（TouchInput 类头接线选型第 2 条）：换光标＝新剪辑
	// 停第 1 帧——保持显示＝残留在最后触点（违反 spec「播完自动回到隐藏」），
	// 模型一律收层，随即拨可见性；高亮跟光标名走，换名即刷新；#321 背包
	// 格子高亮同在 applyCursorLayers 的复扫里刷新（换光标参数串失配即全灭）
	private function onCursorSet(param1:CursorEvent):Void {
		m_cursorFeedback.onCursorChange(param1.cursorName);
		applyCursorLayers();
	}

	// 原生合成 over/out 拦截（MOUSE 两型真吞，ROLL 两型原生不走捕获、此处
	// 对它们实际收不到）；m_synthesizing 闸放行自产事件
	private function onNativeHover(param1:MouseEvent):Void {
		if (m_synthesizing) {
			return;
		}
		param1.stopImmediatePropagation();
	}

	// 心跳：按住不动时到点判定全靠它（24fps 下最坏 ~42ms 迟到，spec「约
	// 500ms」内；各事件入口的到点复检兜底帧饿），顺路 #291 瞬显帧观察 +
	// 光标层周期复扫
	private function onEnterFrame(param1:Event):Void {
		m_model.tick(As3.getTimer());
		pump();
		// #291：动作瞬显状态机心跳——按当前回合规则收层（#321 固定窗族按帧迹/
		// 窗口，其余按「帧回 1/哨兵 0/超时」），随后立即拨层可见性（不等复扫）。
		// openfl Stage.__render 里 ENTER_FRAME 广播先于 __enterFrame 时间轴步进，
		// tick 看到的是本帧步进前的帧号（落后一步，多保显一帧 ~42ms，收层语义
		// 不变）
		m_cursorFeedback.tick(farmCursorFrame(), As3.getTimer());
		applyFarmCursorVisible();
		// #292：牧场同款心跳——帧迹观察走当前光标实例的第 0 子件（选型见
		// pastureCursorFrame 头注）；帧离开过 1 再回 1/无剪辑/固定窗到期/超时
		// → 模型收层，随后立即拨层可见性（不等复扫）
		if (m_pastureFeedback != null) {
			m_pastureFeedback.tick(pastureCursorFrame(), As3.getTimer());
			applyPastureCursorVisible();
		}
		m_sweepCountdown--;
		if (m_sweepCountdown <= 0) {
			m_sweepCountdown = CURSOR_SWEEP_FRAMES;
			applyCursorLayers();
		}
	}

	// —— #462 长按提示摆放改写（类头「#462」节逐条裁决）——

	// EXIT_FRAME 帧钩子（构造即挂，类头裁决引言）：帧末、同帧渲染之前把在显
	// 的跟随族提示改写到手指左上方——TipLayer 的桌面写（onTimer 的 mX/mY 装载
	// 与 stageMove 的跟随写）在帧事件外的输入/定时器段落定，帧内任何写位都不
	// 逃得过帧末改写（「首次可见位置不能闪一帧旧位置」的机器面）。窗口外整帧
	// 零成本早退（单次布尔判）
	private function onExitFrame(param1:Event):Void {
		if (m_tipFollowWindow != true) {
			return;
		}
		rewriteTipPlacement();
	}

	// 摆放改写本体（类头裁决 (3)/(4)）：TipLayer 子件即当前在显提示，跟随族
	// 逐个按纯函数输出直写 x/y——触点即 m_lastX/m_lastY 的合成事件坐标载体
	// 同一份读数；宽高读 child.width/height；舞台读数 stageWidth/stageHeight
	// 是逻辑舞台单位（PlayerBox 重映射口径，与触点同坐标系）。每帧无条件重算
	// 重写：静止手指下是恒等写（openfl x/y setter 幂等），移动跟随由「触点
	// 更新 → 下一帧末重写」承载——帧内 stageMove 的桌面写先落、帧末被覆盖，
	// 渲染只见新位
	private function rewriteTipPlacement():Void {
		var layer:TipLayer = findTipLayer();
		if (layer == null) {
			return;
		}
		var i:Int = 0;
		while (i < layer.numChildren) {
			var child:DisplayObject = layer.getChildAt(i);
			if (isFollowTip(child)) {
				var pos = TouchTipPlacement.place(m_lastX, m_lastY, child.width, child.height, m_stage.stageWidth, m_stage.stageHeight);
				child.x = pos.x;
				child.y = pos.y;
			}
			i++;
		}
	}

	// TipLayer 发现通道（类头裁决 (3)）：缓存只读 + stage==null 即时作废
	//（findPastureLayer 同款纪律），缓存未命中期递归扫全树——命中即终
	//（生产层随 FarmStage 长存，重复扫描只在 boot 窗口）；本函数只在长按
	// 窗内被帧钩子走，窗内每帧至多一次扫描的成本与一次渲染同量级
	private function findTipLayer():TipLayer {
		if (m_tipLayer != null && m_tipLayer.stage == null) {
			// 即时作废：好友农场切换重建场景树后旧引用不能继续改写死树
			m_tipLayer = null;
		}
		if (m_tipLayer == null) {
			m_tipLayer = scanTipLayer(m_stage);
		}
		return m_tipLayer;
	}

	// 递归扫树找 TipLayer 实例（sweepScene 同款先见先得）；type-check 先
	// 于 cast 不盲转
	private function scanTipLayer(container:DisplayObjectContainer):TipLayer {
		if (container == null) {
			return null;
		}
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			if (Std.isOfType(child, TipLayer)) {
				return cast(child, TipLayer);
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				var nested:TipLayer = scanTipLayer(cast(child, DisplayObjectContainer));
				if (nested != null) {
					return nested;
				}
			}
			i++;
		}
		return null;
	}

	// 跟随族白名单（类头裁决 (2)）：MouseTip/CropInfoTip（继承 MouseTip，
	// 一次 isOfType 同覆）/DiyMouseTip/HistoryItemTip——框架 TipLayer 按
	// mX/mY 定位的那批。LandInfoTip 显式判负：它 extends Tip 直支本就不
	// 命中白名单，显式排除是继承链漂移的防御钉（issue 原文「保持不变」——
	// mX−60/mY−120 已是左上摆放且 #440 轻点常显不挡手）。非显示对象/
	// null 防御位（isOfType 对 null 恒 false 自然落 false）
	private static function isFollowTip(child:DisplayObject):Bool {
		if (child == null || Std.isOfType(child, LandInfoTip)) {
			return false;
		}
		return Std.isOfType(child, MouseTip) || Std.isOfType(child, DiyMouseTip) || Std.isOfType(child, HistoryItemTip);
	}

	// —— 合成派发（模型指令 → 显示树事件）——

	// 喂完模型的统一收账：drainActions 按发生序派发。派发序对齐原生过渡
	//（MOUSE_OUT → ROLL_OUT 们；ROLL_OVER 们 → MOUSE_OVER，openfl
	// Stage.__onMouse 同序）。fromDown 标记本批动作泵自按下收账（onTouchDown
	// 末尾）——#440 冲账 SynthOut 是按下产的**唯一**动作形态（常显手势的
	// over 在抬起才产），兜底资格由这个结构不变量划出，普通抬起/移出的
	// SynthOut 不落进兜底面
	private function pump(fromDown:Bool = false):Void {
		var actions:Array<TouchGestureAction> = m_model.drainActions();
		if (actions.length == 0) {
			return;
		}
		m_synthesizing = true;
		// 无异常护栏：唯一的运行目标 android（cpp）上，游戏监听器里抛的异常
		// 被 openfl EventDispatcher.__dispatchEvent 的逐监听器 try/catch 吞掉
		//（cpp 分支静默），到不了本层——m_synthesizing 不会被中途卡死；其余
		// 目标本类只被测试构造，异常传播不破坏生产
		for (action in actions) {
			switch (action) {
				case SynthOver(target):
					// #382：Tip 已出的回报（头注「#382 手势审计接线」节——「Tip
					// 已出」是 m_model 的判定结果，审计核只记账不重算 500ms；先回报
					// 再判派发面，替身/非显示目标派不出去不影响记账）
					m_audit.onTipFired();
					// #484：合成授权开，**派发前**喂——合成派发链上的监听同步
					// showTip 时准入状态须已就位（类头「#484」节裁决 (3)，
					// m_tipFollowWindow 置位先于派发的同款纪律）
					m_tipGate.onSynthOver();
					// #462：长按摆放窗口开（类头裁决 (1)——置位先于派发，派发链
					// 内若同步出提示（非 Timer 延时的直挂监听）也已覆窗）
					m_tipFollowWindow = true;
					var hit:InteractiveObject = asInteractive(target);
					if (hit == null) {
						continue;
					}
					synthRoll(hit, MouseEvent.ROLL_OVER);
					synthMouse(hit, MouseEvent.MOUSE_OVER);
				case SynthOut(target):
					// #484：合成授权冲账关，**派发前**喂——含下方离树兜底整发
					// 跳过的冲账 out（hideTip 兜底已收详情，授权不能跟着悬案
					// 残留，类头「#484」节裁决 (3)）；out 之后到达的 show 已被
					// 配对的 ROLL_OUT→hideTip 收编，重显的是死提示
					m_tipGate.onSynthOut();
					// #462：长按摆放窗口收（同批复位——hideTip 的 ROLL_OUT 链与
					// 窗口同生共死；非长按手势的配对冲账复位恒 false 幂等无害）
					m_tipFollowWindow = false;
					var hit:InteractiveObject = asInteractive(target);
					if (hit == null) {
						continue;
					}
					// #440 兜底行：按下产的冲账 SynthOut（记住的常显目标）若离树
					//（好友农场切换重建场景树），逐层派发只停在离链子树内、
					// FarmLandsView 的捕获监听收不到——改调 FarmApplication.hideTip
					//（FarmApplication.hx:835-839，内部判 farmView/tipCtrl 非空）
					// 直接收详情，合成派发整发跳过（synthMouse 与 synthRoll 同弃——
					// 离树派发本就无监听可达）。资格严格绑定按下批（fromDown——
					// 头注结构不变量），抬起/移出的普通 SynthOut 行为一字不动
					if (fromDown && hit.stage == null) {
						if (m_app != null) {
							m_app.hideTip();
						}
						continue;
					}
					synthMouse(hit, MouseEvent.MOUSE_OUT);
					synthRoll(hit, MouseEvent.ROLL_OUT);
				// #440 常显支的 over——派发形态与 SynthOver 逐字同
				//（synthRoll(ROLL_OVER) + synthMouse(MOUSE_OVER)，#321 场景层
				// 排除在 synthRoll 内原样生效），唯一差异是审计回报走
				// m_audit.onPersistentTipFired：长按的 onTipFired 在 #382 词表
				// 记 tip=1＝「配对 CLICK 会被吞」，常显不吞点击不得误记长按
				//（tip=persist 词表见 TouchGestureAuditModel 类头）
				case SynthOverPersistent(target):
					m_audit.onPersistentTipFired();
					// #484：常显支同喂合成授权开（**派发前**，准入语义不区分
					// 长按支与常显支——#440 的异步详情链 TIP_SHOW 晚于整次手势
					// 到达闸，授权必须在手指抬起后仍有效，类头「#484」节
					// 裁决 (3)）
					m_tipGate.onSynthOver();
					var hit:InteractiveObject = asInteractive(target);
					if (hit == null) {
						continue;
					}
					synthRoll(hit, MouseEvent.ROLL_OVER);
					synthMouse(hit, MouseEvent.MOUSE_OVER);
			}
		}
		m_synthesizing = false;
	}

	// 模型的 target 载荷只在 wiring 侧是显示对象（单测喂匿名对象令牌）；
	// 非显示目标直接弃单——没有可走的派发路径，静默优于抛错
	private function asInteractive(target:Dynamic):InteractiveObject {
		if (Std.isOfType(target, InteractiveObject)) {
			return cast target;
		}
		return null;
	}

	// MOUSE_OVER/MOUSE_OUT：在命中子目标上 3 相派发（拦截设计第 2 条，
	// TouchInput.hx 类头）
	private function synthMouse(hit:InteractiveObject, type:String):Void {
		var local:Point = hit.globalToLocal(new Point(m_lastX, m_lastY));
		var event:MouseEvent = new MouseEvent(type, true, false, local.x, local.y, null, false, false, false, m_gestureActive, 0);
		hit.dispatchEvent(event);
	}

	// ROLL_OVER/ROLL_OUT 合成：命中链上祖先-or-self（含叶子）逐层各一发完整
	// 捕获→at-target 派发，target=item、外层→内层、无 hasEventListener 短路
	//（依据三条逐条核实，登记在 TouchInput.hx 类头拦截设计第 2 条）。发序
	// 外层→内层与原生 __rollOutStack 压栈序一致。
	// #321 根因 1 修复：ROLL_OUT 跳过场景滚动层（FarmLayer/RollCollection）
	//——抬指≠指针离开场景层，FarmLayer.onRollOut→useSystemCursor(true)
	// 会把光标剪辑藏掉挡掉紧跟 CLICK 的 stageClick 动作段；链上其余各层照发
	//（#231 的 Tip 收尾不回退）。ROLL_OVER 不排除（类头「根因 1 修复」节）
	private function synthRoll(hit:InteractiveObject, type:String):Void {
		var chain:Array<DisplayObject> = [];
		var node:DisplayObject = hit;
		while (node != null) {
			chain.unshift(node);
			node = node.parent;
		}
		for (item in chain) {
			if (type == MouseEvent.ROLL_OUT && isSceneRollContainer(item)) {
				continue;
			}
			var local:Point = item.globalToLocal(new Point(m_lastX, m_lastY));
			var event:MouseEvent = new MouseEvent(type, false, false, local.x, local.y, null, false, false, false, m_gestureActive, 0);
			item.dispatchEvent(event);
		}
	}

	// 合成 ROLL_OUT 的排除名单（#321，issue 原文「不派给 FarmLayer」+ 牧场
	// 同形核对）：农场/野场场景层（FarmStage 建层时 LAYER_SCENE_CONTENT 与
	// LAYER_WILD 都是 FarmLayer 实例）与牧场滚动容器（RollCollection 构造
	// 即注册 ROLL_OUT，onRollOut → Cursor.useSystem(true)）。
	// 更小的修法不可得：排除位只能在 wiring 侧——改 FarmLayer/RollCollection
	// 的监听（翻译类）与改 openfl 引擎（仓库外）都越权；吞整发（含叶子/
	// 中层）会回退 #231 的 Tip 收尾
	private function isSceneRollContainer(item:DisplayObject):Bool {
		return Std.isOfType(item, FarmLayer) || Std.isOfType(item, RollCollection);
	}

	// —— 光标层拨动（hover-cursor 条：农场/牧场同款「常态隐 + 瞬显窗口开」）——

	// SET_CURSOR 监听挂载（TouchInput 类头接线选型第 2 条）：cursorCtrl 是
	// FarmStage.init 的 createLayerControls 才建的（构造时 farmView.stage 非空
	// 即 init 已跑，正常路径直接挂上），晚装载路径由复扫补挂——幂等闸。装载
	// 时补喂一次现值（事件只对未来发生，挂载前已切换过的名只能靠现值补）
	private function attachCursorFeedback():Void {
		if (m_cursorEventAttached == true || m_cursorFeedback == null) {
			return;
		}
		if (m_app == null || m_app.farmView == null || m_app.farmView.cursorCtrl == null) {
			return;
		}
		var center = m_app.farmView.cursorCtrl.getMsgCenter();
		if (center == null) {
			return;
		}
		center.addEventListener(CursorEvent.SET_CURSOR, onCursorSet, false, 0, true);
		m_cursorEventAttached = true;
		m_cursorFeedback.onCursorChange(m_app.farmView.cursorCtrl.name);
	}

	// 农场光标层当前剪辑帧号（ENTER_FRAME 心跳观察通道，TouchInput 类头接线
	// 选型第 3 条）：层的唯一子件就是 m_currentCursor；numChildren==0 回 0
	// 哨兵。#321：CursorTool 转发内层（类头「根因 2 接线」节）；其余光标读
	// 外层——CursorCropSeed 外层纯代码无时间轴恒读 1，正落固定窗族的「帧
	// 从未离 1」分支
	private function farmCursorFrame():Int {
		if (m_app == null || m_app.farmView == null) {
			return 0;
		}
		var layer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
		if (layer == null || layer.numChildren == 0) {
			return 0;
		}
		var child:DisplayObject = layer.getChildAt(0);
		// 防御：cast 是无查盲转，万一子件不是 MovieClip（静态目标上按
		// MovieClip 形状读 currentFrame 会炸）——型不符也归 0 哨兵
		if (Std.isOfType(child, MovieClip) == false) {
			return 0;
		}
		var clip:MovieClip = cast(child, MovieClip);
		// CursorTool（common.view.cursor——农场族；牧场同名类不 import 不参
		// 与本判定）的动作段在内层素材剪辑，读内层帧号；cursorArgument==""
		// 或取件失败无内层归 0（固定窗族内 0 中性，模型类头裁决）
		if (Std.isOfType(clip, CursorTool)) {
			var toolClip:CursorTool = cast(clip, CursorTool);
			if (toolClip.numChildren == 0) {
				return 0;
			}
			var inner:DisplayObject = toolClip.getChildAt(0);
			if (Std.isOfType(inner, MovieClip)) {
				return cast(inner, MovieClip).currentFrame;
			}
			return 0;
		}
		return clip.currentFrame;
	}

	// 触点补位（TouchInput 类头接线选型第 4 条）：lime 合成链 CLICK 前未必有
	// MOVE 到触点，受理 CLICK 时按模型补位规则写剪辑 x/y（CROPSEED 居中、
	// 其余原点落位；已在触点时同值赋值，幂等）。stageX/Y 取整对齐 cursorMove
	// 的 Std.int(stageX) 先例（CursorLayer.hx:66）
	private function positionCursorAt(stageX:Int, stageY:Int):Void {
		if (m_app == null || m_app.farmView == null) {
			return;
		}
		var layer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
		if (layer == null || layer.numChildren == 0) {
			return;
		}
		var child:DisplayObject = layer.getChildAt(0);
		if (Std.isOfType(child, MovieClip) == false) {
			return;
		}
		var clip:MovieClip = cast(child, MovieClip);
		var name:String = null;
		if (m_app.farmView.cursorCtrl != null) {
			name = m_app.farmView.cursorCtrl.name;
		}
		var pos = TouchCursorFeedbackModel.cursorPositionAt(name, stageX, stageY, clip.width, clip.height);
		clip.x = pos.x;
		clip.y = pos.y;
	}

	// 农场层 visible = 模型状态（开/收两路立即拨动不走复扫）；层自身工具态
	// 逻辑不动，只拨层可见性
	private function applyFarmCursorVisible():Void {
		if (m_app == null || m_app.farmView == null || m_cursorFeedback == null) {
			return;
		}
		var farmCursorLayer = m_app.farmView.getLayerByName(Consts.LAYER_CURSOR);
		if (farmCursorLayer != null) {
			farmCursorLayer.visible = m_cursorFeedback.shouldShowCursorLayer();
		}
	}

	// —— #292 牧场半边：层发现/可见性拨动/帧观察/触点补位 ——

	// 牧场层发现（缓存只读＋失效即时作废，**不扫树**——语义与推导全在
	// TouchInput.hx 类头「光标层拨动的取法」节）：本函数被每帧心跳走，
	// 未命中必须零成本 no-op
	private function findPastureLayer():PastureCursorLayer {
		if (m_pastureLayer != null && m_pastureLayer.stage == null) {
			// 即时失效：离队旧引用立刻停拨，重扫等下一复扫周期
			m_pastureLayer = null;
		}
		return m_pastureLayer;
	}

	// 牧场层 visible = 模型状态（开/收两路立即拨动不走复扫，农场同款）——
	// 翻译的 CursorLayer 只拨子剪辑 visible、从不写层自身 visible，层级拨动
	// 不会被翻回来；剪辑在层隐藏期间照播（openfl __enterFrame 广播不判
	// visible——多帧素材常态循环的帧迹观察正靠这个）
	private function applyPastureCursorVisible():Void {
		if (m_pastureFeedback == null) {
			return;
		}
		var layer:PastureCursorLayer = findPastureLayer();
		if (layer != null) {
			layer.visible = m_pastureFeedback.shouldShowCursorLayer();
		}
	}

	// 牧场当前光标内层素材剪辑的帧号（ENTER_FRAME 帧迹观察通道，选型登记
	// #292）：读 mc.view.main.cursor.Cursor.currentCursor 静态公共位的第 0
	// 子件；哨兵规则：无实例/实例离队/无子件/子件非 MovieClip → 0
	private function pastureCursorFrame():Int {
		var inst:PastureBaseCursor = PastureCursor.currentCursor;
		if (inst == null || inst.stage == null) {
			return 0;
		}
		if (inst.numChildren == 0) {
			return 0;
		}
		var child:DisplayObject = inst.getChildAt(0);
		// 防御：cast 是无查盲转（farmCursorFrame 同款先例）——型不符也归 0
		if (Std.isOfType(child, MovieClip)) {
			return cast(child, MovieClip).currentFrame;
		}
		return 0;
	}

	// 牧场触点补位：cursorMove 只在 currentCursor.visible 时挪位且 lime 合成
	// 链 CLICK 前未必有 MOVE，受理 CLICK 时原点写一次实例 x/y（牧场无居中
	// 特例；已在触点时同值赋值幂等）。x/y 是 openfl 真属性，强类型写
	private function positionPastureCursorAt(stageX:Int, stageY:Int):Void {
		var inst:PastureBaseCursor = PastureCursor.currentCursor;
		if (inst == null) {
			return;
		}
		inst.x = stageX;
		inst.y = stageY;
	}

	// 牧场 CURSOR/API 监听挂载：构造后即挂（ViewControl 全局单例早于牧场模块
	// 存在，无农场 cursorCtrl 式晚装载通道问题）；装载时补喂一次 Cursor.name
	// 现值——构造之前已切换过的名只能靠现值补（事件只对未来发生）
	private function attachPastureFeedback():Void {
		if (m_pastureEventAttached == true || m_pastureFeedback == null) {
			return;
		}
		ViewControl.getInstance().addEventListener(PastureCursorEvent.CURSOR, onPastureCursorSet, false, 0, true);
		ViewControl.getInstance().addEventListener(PastureCursorEvent.API, onPastureCursorSet, false, 0, true);
		m_pastureEventAttached = true;
		m_pastureFeedback.onCursorChange(PastureCursor.name);
	}

	// 周期复扫全件：农场层拨回模型态（重建新实例兜底）+ 牧场层缓存刷新与
	// 拨回模型态 + 两工具栏高亮刷新（按钮实例重建后重施）+ 背包格子高亮
	// 对账（#321——列表重建格子后重施）
	private function applyCursorLayers():Void {
		applyFarmCursorVisible();
		attachCursorFeedback();
		attachPastureFeedback();
		var toolbar:FarmToolBar = null;
		var pastureToolBar:PastureToolBar = null;
		if (m_stage != null) {
			// #321 背包格子判据的参数串（通道未装载回 null＝「未选」，全场
			// 去高亮——bagCellMatches 对 null/"" 判全失配）
			var bagCursorArgument:String = bagCursorArgument();
			// 唯一的全树遍历（复扫时机见 TouchInput 类头）：发现两工具栏 +
			// 牧场层缓存刷新，顺路对账背包格子（遍历本就路过每个在场 PackItem，
			// 零额外扫描成本）
			var sweep = sweepScene(m_stage, bagCursorArgument);
			toolbar = sweep.farm;
			pastureToolBar = sweep.pasture;
			// 牧场层缓存刷新——扫树唯一时机在这里（并进 sweepScene 同一次
			// 遍历）；无条件先见先得覆盖＝每周期重新发现的同款语义
			m_pastureLayer = sweep.pastureLayer;
		}
		applyPastureCursorVisible();
		applyToolBarHighlight(toolbar);
		applyPastureToolBarHighlight(pastureToolBar);
	}

	// 全树遍历：发现两工具栏实例 + 牧场光标层（各先见先得，TouchInput 类头
	// 接线选型第 5/6 条）+ 背包格子高亮对账（#321，路过即 reconcile——
	// 匹配加辉光/失配去辉光）。**唯一的扫树面**：只被 applyCursorLayers
	// 复扫周期走——牧场层缓存由此刷新，每帧心跳的 findPastureLayer 只读
	// 缓存不扫树
	private function sweepScene(container:DisplayObjectContainer, bagCursorArgument:String):{farm:FarmToolBar, pasture:PastureToolBar, pastureLayer:PastureCursorLayer} {
		var foundFarm:FarmToolBar = null;
		var foundPasture:PastureToolBar = null;
		var foundLayer:PastureCursorLayer = null;
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			if (Std.isOfType(child, FarmToolBar) && foundFarm == null) {
				foundFarm = cast(child, FarmToolBar);
			}
			if (Std.isOfType(child, PastureToolBar) && foundPasture == null) {
				foundPasture = cast(child, PastureToolBar);
			}
			if (Std.isOfType(child, PastureCursorLayer) && foundLayer == null) {
				foundLayer = cast(child, PastureCursorLayer);
			}
			if (Std.isOfType(child, PackItem)) {
				applyBagCellGlow(cast(child, PackItem), bagCursorArgument);
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				var nested = sweepScene(cast(child, DisplayObjectContainer), bagCursorArgument);
				if (foundFarm == null) {
					foundFarm = nested.farm;
				}
				if (foundPasture == null) {
					foundPasture = nested.pasture;
				}
				if (foundLayer == null) {
					foundLayer = nested.pastureLayer;
				}
			}
			i++;
		}
		return {farm: foundFarm, pasture: foundPasture, pastureLayer: foundLayer};
	}

	// 背包格子选中判据的参数串读取（#321）：CursorControl.cursorArgument
	// 公共 getter（写入处 MyBagView.onChildClick 的 setCursor 第二参，
	// CursorControl.hx:59-66）；通道未装载/无 app 回 null
	private function bagCursorArgument():String {
		if (m_app == null || m_app.farmView == null) {
			return null;
		}
		var ctrl:CursorControl = m_app.farmView.cursorCtrl;
		if (ctrl == null) {
			return null;
		}
		return ctrl.cursorArgument;
	}

	// 背包格子的高亮对账（#321 第 3 项）：data 按 Std.isOfType(BagItem) 强转
	// 读 _type/_cId（ListItemRenderer.data 是 Dynamic——空 data（列表重建中的
	// 占位格）不匹配不报错；强转后是实体 Int 字段，不走 Dynamic 裸读），判据＝
	// TouchCursorFeedbackModel.bagCellMatches。辉光增删走参数级识别只动本层
	// 那一件：宿主 ListItemRenderer 的悬停滤镜是游戏侧写入方
	//（ListItemRenderer.hx:150-151/:167-168），身份式判定会误伤——牧场
	// ToolBase 置灰滤镜的同款处理；幂等短路，复扫不反复触发重光栅化。
	// // changed for #452：滤镜换 BAG_GLOW、识别换 indexOfBagGlow（橙色内侧
	// 发光取代黄色外描边——黄边在透出草地的背包底板上对比弱，issue #452
	// 现象 1「看不出选中了哪一格」）；写入与识别必须同改，否则复扫认不出
	// 自己加的高亮、每 10 帧叠一枚并指数叠乘（#437 复发形态——issue 指令
	// 原文）。格上出现的黄色 TOOL_GLOW 形滤镜**不是**本层高亮（生产无向
	// 背包格写黄色的写入方，串扰面核实见 indexOfGlow 头注）——识别不认它、
	// 摘除不伤它，增删照旧只动橙色那一件。
	// #437 修复要求 2：读取面走 CacheHiResRuntime.baseFiltersFor 取**未缩放
	// 基值**——直接读 item.filters 在 android（k>1）拿到的是 CacheHiRes
	// 缩放过的值，写回后签名变化会让它把整组（含宿主悬停滤镜）再乘一次 k，
	// 指数叠乘到闪退（基值入口三分支语义见 CacheHiResRuntime.baseFiltersOf）
	private function applyBagCellGlow(item:PackItem, cursorArgument:String):Void {
		var matches:Bool = false;
		var data:Dynamic = item.data;
		if (Std.isOfType(data, BagItem)) {
			var bagItem:BagItem = cast(data, BagItem);
			matches = TouchCursorFeedbackModel.bagCellMatches(bagItem._type, bagItem._cId, cursorArgument);
		}
		var filters:Array<BitmapFilter> = CacheHiResRuntime.baseFiltersFor(m_stage, item);
		var glowIndex:Int = indexOfBagGlow(filters);
		if (matches == (glowIndex >= 0)) {
			return;
		}
		if (matches) {
			var next:Array<BitmapFilter> = filters == null ? [] : filters.copy();
			next.push(BAG_GLOW);
			item.filters = next;
		} else {
			var next2:Array<BitmapFilter> = filters.copy();
			next2.splice(glowIndex, 1);
			item.filters = next2;
		}
	}

	// —— 农场工具栏按钮高亮（#291 spec 例外② + #321 真渲染面修正）——

	// 当前光标名的高亮候选槽（模型按 SET_CURSOR 名驱动）逐个加辉光、其余
	// 去掉；不在场的候选（myHome 互斥：TOOL_HAND/TOOL_THEFT 二选一）因树
	// 里无按钮自然落空
	private function applyToolBarHighlight(toolbar:FarmToolBar):Void {
		if (toolbar == null || m_cursorFeedback == null) {
			return;
		}
		var candidates:Array<Int> = m_cursorFeedback.highlightButtonIndices();
		applyHighlightIn(toolbar, candidates);
	}

	// #321 修正：辉光不写 SimpleButton 本体、写它的三个显示态——openfl
	// 9.5.2 全渲染器直接渲染 __currentState、不经 __updateCacheBitmap，
	// 按钮本体的 filters 永不上屏（#291 真机上铲子钮高亮不可见的根因，
	// 证据链见类头「验收第 3/4 条」节）；态走常规 DisplayObject 渲染路径
	//（filters 经 cacheBitmap 生效），且是 AnimateButtonSymbol 每实例新建、
	// 逐态写无串扰。判定按参数级 indexOfGlow（按钮本体无游戏侧滤镜写入方，
	// 但身份式「filters 非空 ⇔ 高亮」对本体已失效，参数级与牧场/背包同一
	// 形态）
	private function applyHighlightIn(container:DisplayObjectContainer, candidates:Array<Int>):Void {
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			var slot:Int = toolSlotOf(child);
			if (slot >= 0) {
				var want:Bool = candidates.indexOf(slot) >= 0;
				var button:SimpleButton = cast(child, SimpleButton);
				applyButtonStateGlow(button.upState, want);
				applyButtonStateGlow(button.overState, want);
				applyButtonStateGlow(button.downState, want);
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				applyHighlightIn(cast(child, DisplayObjectContainer), candidates);
			}
			i++;
		}
	}

	// 单个按钮显示态的辉光增删（幂等短路：只在状态变化时写——setter 内
	// clone + 标脏触发重光栅化）；hitTestState 无渲染面不写；态为 null（素材
	// 符号缺该态）时跳过本周期，复扫重施自然接上。#437 修复要求 2：读取面
	// 走 baseFiltersFor 取未缩放基值（直接读 state.filters 会把 CacheHiRes
	// 缩放值写回、触发整组再乘 k——背包格 applyBagCellGlow 同款缺陷面）
	private function applyButtonStateGlow(state:DisplayObject, want:Bool):Void {
		if (state == null) {
			return;
		}
		var filters:Array<BitmapFilter> = CacheHiResRuntime.baseFiltersFor(m_stage, state);
		var glowIndex:Int = indexOfGlow(filters);
		if (want == (glowIndex >= 0)) {
			return;
		}
		if (want) {
			var next:Array<BitmapFilter> = filters == null ? [] : filters.copy();
			next.push(TOOL_GLOW);
			state.filters = next;
		} else {
			var next2:Array<BitmapFilter> = filters.copy();
			next2.splice(glowIndex, 1);
			state.filters = next2;
		}
	}

	// 「下标→按钮实例」解析（TouchInput 类头接线选型第 5 条）：槽位对照
	// legacy ToolBar.as:30-56 的 TOOL_* 下标；素材类即 Tools 表 getMaterial
	// 反射构造的符号绑定 shim（ToolHand/ToolTheft/OneClickHand/ToolHoe/
	// ToolInsect/ToolWeed/ToolFishNet/ToolFishNetAll 全为根包 SimpleButton
	// 绑壳）；TOOL_ARROW/PACK/TOOLBOX/UPRED/WILD 不是光标工具不参与高亮
	private function toolSlotOf(child:DisplayObject):Int {
		if (Std.isOfType(child, ToolHand)) {
			return 1; // TOOL_HAND
		}
		if (Std.isOfType(child, ToolTheft)) {
			return 7; // TOOL_THEFT
		}
		if (Std.isOfType(child, OneClickHand)) {
			return 2; // TOOL_ONECLICK
		}
		if (Std.isOfType(child, ToolHoe)) {
			return 3; // TOOL_HOE
		}
		if (Std.isOfType(child, ToolInsect)) {
			return 4; // TOOL_INSECT
		}
		if (Std.isOfType(child, ToolWeed)) {
			return 9; // TOOL_WEED
		}
		if (Std.isOfType(child, ToolFishNet)) {
			return 11; // TOOL_FISHNET
		}
		if (Std.isOfType(child, ToolFishNetAll)) {
			return 12; // TOOL_FISHNET_ALL
		}
		return -1;
	}

	// —— 牧场工具栏按钮高亮（#292 spec 例外②的牧场半边；样式复用农场
	// 同款 TOOL_GLOW 黄辉光，issue 原文「样式与农场保持一致」）——

	// 与牧场 ToolBase.enabled 置灰滤镜（ToolBase.as:21-29 的
	// ColorMatrixFilter）区分：参数级识别本层辉光（openfl set_filters 逐件
	// clone，身份比对恒假），写动只增删本层那一件、游戏自身滤镜原位保留，
	// 被置灰覆盖的高亮由复扫自然重施
	private function applyPastureToolBarHighlight(toolbar:PastureToolBar):Void {
		if (toolbar == null || m_pastureFeedback == null) {
			return;
		}
		var candidates:Array<String> = m_pastureFeedback.highlightButtonKeys();
		applyPastureHighlightIn(toolbar, candidates);
	}

	private function applyPastureHighlightIn(container:DisplayObjectContainer, candidates:Array<String>):Void {
		var i:Int = 0;
		while (i < container.numChildren) {
			var child:DisplayObject = container.getChildAt(i);
			var key:String = pastureToolKeyOf(child);
			if (key != null) {
				var want:Bool = candidates.indexOf(key) >= 0;
				// #437 修复要求 2：读取面走 baseFiltersFor 取未缩放基值
				//（直接读 child.filters 会把 CacheHiRes 缩放值写回、触发
				// 整组再乘 k——置灰 ColorMatrix 与辉光同组时被拖进叠乘）
				var filters:Array<BitmapFilter> = CacheHiResRuntime.baseFiltersFor(m_stage, child);
				var glowIndex:Int = indexOfGlow(filters);
				var has:Bool = glowIndex >= 0;
				if (want != has) {
					// 幂等短路（农场同款纪律）：setter 内 clone + 标脏会触发
					// 重光栅化，只在状态变化时写
					if (want) {
						var next:Array<BitmapFilter> = filters == null ? [] : filters.copy();
						next.push(TOOL_GLOW);
						child.filters = next;
					} else {
						var next2:Array<BitmapFilter> = filters.copy();
						next2.splice(glowIndex, 1);
						child.filters = next2;
					}
				}
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				applyPastureHighlightIn(cast(child, DisplayObjectContainer), candidates);
			}
			i++;
		}
	}

	// 参数级识别本层辉光（openfl set_filters clone 后身份比对恒假——判定
	// 只认参数同形）。**识别只比 CacheHiRes 不缩放的参数**（// issue #437
	// 修复要求 1）：color/alpha/strength/quality/inner/knockout——blurX/
	// blurY 在 android 被 CacheHiRes ×k（6→13.71），旧判据连 blur 一起比
	// 会认不出自己加的辉光，复扫每 10 帧再叠一枚并整组指数叠乘（#437
	// 根因表：blur 6 → 1952、缓存 ≈3.4GB，真机闪退）；换选摘除同因失效。
	// 串扰面（全仓核实）：0xFFFF00/alpha 1/strength 3/quality 1 的
	// GlowFilter 写入方仅本类 TOOL_GLOW 一处——最近邻 Utils.hx:21 的
	// GlowFilter(0xFFFF00,1,6,6,**4**,1)（stroke 用）strength 4 ≠ 3 且
	// 只挂鱼塘 FishMover；census 时间轴族无 0xFFFF00 行（16777113 等
	// 近值均不同色）——不误伤。// changed for #452：本判据只服务农场工具
	// 栏钮态与牧场钮两写点——背包格改走 indexOfBagGlow 的橙色判据，**两个
	// 判据互不认对方的形**（背包侧不认黄＝选中有橙必补加/摘除不伤黄件；
	// 工具栏侧不认橙＝照加黄件/摘除不伤橙件，「互不误认」的机器面，契约
	// 钉在 test/shim/TouchBagGlowStyleTest.hx 测试 2/4）
	private function indexOfGlow(filters:Array<BitmapFilter>):Int {
		if (filters == null) {
			return -1;
		}
		var i:Int = 0;
		while (i < filters.length) {
			var filter:BitmapFilter = filters[i];
			if (Std.isOfType(filter, GlowFilter)) {
				var glow:GlowFilter = cast(filter, GlowFilter);
				if (glow.color == 0xFFFF00 && glow.alpha == 1 && glow.strength == 3 && glow.quality == 1
					&& glow.inner == false && glow.knockout == false) {
					return i;
				}
			}
			i++;
		}
		return -1;
	}

	// 背包格高亮的参数级识别（// issue #452）：按 BAG_GLOW 的参数认——
	// 0xFF6600/alpha 1/strength 6/quality 1/inner true/knockout false。
	// 与 indexOfGlow 同款纪律**只比 CacheHiRes 不缩放的参数**：blur 8 在
	// android 已被 ×k 成 8k≈18.28，连 blur 比会认不出自己加的高亮（复扫
	// 每 10 帧叠一枚并整组指数叠乘，#437 复发形态）；换选摘除同因失效。
	// 识别不认黄色 TOOL_GLOW 形——格上若出现黄色滤镜它不是本层所施（生产
	// 无向背包格写黄色的写入方，串扰面核实见 indexOfGlow 头注），判「无
	// 高亮」照加橙色、摘除时只摘橙色那一件不伤黄件
	private function indexOfBagGlow(filters:Array<BitmapFilter>):Int {
		if (filters == null) {
			return -1;
		}
		var i:Int = 0;
		while (i < filters.length) {
			var filter:BitmapFilter = filters[i];
			if (Std.isOfType(filter, GlowFilter)) {
				var glow:GlowFilter = cast(filter, GlowFilter);
				if (glow.color == 0xFF6600 && glow.alpha == 1 && glow.strength == 6 && glow.quality == 1
					&& glow.inner == true && glow.knockout == false) {
					return i;
				}
			}
			i++;
		}
		return -1;
	}

	// 「光标名→按钮类键」的类型解析（write-tests 契约的类键对照）：按钮
	// 是 mc/view/farm/toolBar/Tool_* 符号绑定类的实例（ToolBar.as:331-411
	// addTool 逐件装配；showMe setter 只拨 visible 不增删子件，按类型即时
	// 解析对显隐不敏感，且不往 ToolBar.hx 加一行代码——issue 边界）；
	// Tool_Arrow/Pack/Tools/Wild 不是光标工具不参与高亮
	private function pastureToolKeyOf(child:DisplayObject):String {
		if (Std.isOfType(child, Tool_ShengChan)) {
			return "Tool_ShengChan";
		}
		if (Std.isOfType(child, Tool_Theft)) {
			return "Tool_Theft";
		}
		if (Std.isOfType(child, Tool_Fly)) {
			return "Tool_Fly";
		}
		if (Std.isOfType(child, Tool_Flapper)) {
			return "Tool_Flapper";
		}
		if (Std.isOfType(child, Tool_ClearBB)) {
			return "Tool_ClearBB";
		}
		if (Std.isOfType(child, Tool_ShouHuoAll)) {
			return "Tool_ShouHuoAll";
		}
		return null;
	}
}
