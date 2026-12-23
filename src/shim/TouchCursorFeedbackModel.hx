package shim;

import common.Consts;

/**
 * shim.TouchCursorFeedbackModel —— 触屏工具反馈的判定核（// issue #291 的
 * 纯逻辑面；write-tests 阶段立契约，implement 原地填实）。
 *
 * 为什么存在：#231 按所有者 12-08 裁决把触屏上的光标层整层隐藏（TouchInput.
 * hideCursorLayers），把原版只由自绘光标承载的两种反馈一起吞掉了——原版工具栏
 * 没有选中态（ToolBar.as 的 onToolClick 只调 setCursor 换光标，不给按钮换帧
 * 不加滤镜），「选中了什么工具」与「铲地动作」全由光标表达，后者就是光标剪辑
 * 本身：CursorLayer.as:106-121 stageClick 在光标可见且非箭头时
 * gotoAndPlay(2)，从第 2 帧播到末帧绕回第 1 帧、被第 1 帧帧脚本的 stop()
 * 停住（如 CursorHoe＝farmui_full_v_40 char 398，frameCount=10，
 * swf.xml:53807，scripts/CursorHoe.as frame1=stop()）。层被隐藏后剪辑照播
 * 只是看不见，于是真机上「点铲子没反应、铲地没动画」（issue #291 所有者
 * 2026-12-19 真机反馈）。所有者 2026-12-20 修订 spec/interaction-map.json
 * hover-cursor 条（PR #288，approved:true，按表实现）改为两条：
 * ①动作瞬间显示——非箭头工具光标在到达 stage 的 CLICK 时于触点显示、播
 * 原版动作段（帧序列逐字照原版，CursorLayer 的 stageClick 照常驱动时间轴，
 * 本模型不重复驱动）、播完自动回隐藏不残留在最后触点；②工具选中态由工具栏
 * 按钮高亮表达（原版无此视觉，高亮样式是实现参数，implement 在 TouchInput
 * 头注登记取值与理由）。
 *
 * 偏差候选点名（spec/deviations.json 的 touch-input-hover-longpress 条由
 * 所有者合并后代登，agent 不写 spec/）：「动作瞬间显示」「工具栏按钮高亮」。
 *
 * 本类只装纯逻辑：显示状态机 + 光标名→工具栏按钮下标映射 + 补位规则（单测
 * 受测面，契约由 test/shim/TouchCursorFeedbackModelTest.hx 钉死）。以下归
 * implement 的 src/shim/TouchInput.hx + CI 场景/真机验收，不进单测：
 * - 触发 CLICK 的监听位置必须在 stage **非捕获**位——点工具栏按钮的 CLICK
 *   被 ToolBar.onToolClick 末尾的 stopPropagation 挡在 stage 之外（ToolBar.hx
 *   :332，issue 已核实「选工具那一下原版也不播动作动画」），挂捕获位会连
 *   按钮点击一起闪光；非捕获位看到的 CLICK 人群与 CursorLayer.stageClick
 *   所见严格同集（CursorLayer 在 stage 非捕获位听 CLICK，CursorLayer.hx:148）。
 * - 农场光标层 visible 的实际拨动与周期复扫（从「整层常隐」改为「常态隐 +
 *   显示窗口开」）、CursorControl.name 读取（CursorControl.hx:71-73）与
 *   msgCenter 的 SET_CURSOR 接线（CursorLayer 同一事件，CursorLayer.hx:141-
 *   149，装载时点补喂一次现值——事件只对未来发生）、光标剪辑帧号的观察通道。
 * - 工具栏实例发现与「下标→按钮实例」解析（issue：照 TouchInput 拿光标层的
 *   getLayerByName 通道找层，找不到可靠通道就在 PR 说明选型；不往 ToolBar.hx
 *   加代码）、高亮视觉样式的落地。
 * - 触点定位的实测与补位调用（lime 合成链 CLICK 前未必有 MOVE 到触点，不够
 *   就用 cursorPositionAt 补一次）。
 * - #if android 目标闸（install 体同款整段闸，html5/桌面逐字节不变）与牧场
 *   半边不动：牧场光标层（mc.view.main.cursor.CursorLayer）的整层隐藏保持
 *   #231 原样，本单只做农场（另单跟进）。
 *
 * —— 显示状态机（两只钟均由 wiring 喂，模型不读真实时间）——
 * timerMs＝As3.getTimer() 运行毫秒同钟（src/FarmLite.hx:408 先例，测试喂合成
 * 值）；cursorFrame＝农场光标层当前剪辑的 currentFrame，0＝无剪辑哨兵
 * （MovieClip 帧号从 1 计，空名/未注册名经 onSetCursor 回落系统光标并 remove()
 * 后层上无剪辑，CursorLayer.as:161-199）。
 *
 * - onClick(cursorName, suppressed, timerMs)：到达 stage 的 CLICK（光标名由
 *   wiring 读 CursorControl.name 传入，issue 指定通道）。suppressed=true＝被
 *   TouchGestureModel 长按武装在捕获位 stopImmediatePropagation 掐死的那发
 *   ——它对光标层「不存在」（原版 stageClick 同样收不到）：不触发显示，也
 *   **不打断**进行中的动作段（自然接线形态下这发 CLICK 到不了非捕获位触发
 *   器、参数恒 false；参数保留是把 issue 测试要求原文行「长按被吞的 CLICK
 *   不触发显示」钉进模型自含规则，防接线形态漂移）。未被吞时：光标名非空、
 *   非 Consts.CURSOR_STYLE_ARROW → 显示（已在显示中则保持并重置计时——issue
 *   「动画期间来了新点击……shim 的隐藏计时跟着重置」）；箭头/空名/null →
 *   收层（spec「箭头光标始终隐藏」；空名/null 时层上无剪辑可显示。可达路径
 *   上这三种名到达前必有 SET_CURSOR 已先取消显示，此处是防御位兜底不残留）。
 * - onCursorChange(cursorName)：CursorEvent.SET_CURSOR 到达。语义＝换了新
 *   光标剪辑——onSetCursor 无条件新建剪辑挂层（同名也重挂：WaterPool.hx:756
 *   从 _mouseState 重发同名的实证），新剪辑停在第 1 帧，保持显示＝残留在最后
 *   触点，违反 spec「播完自动回到隐藏」→ 一律终止进行中的动作显示（裁决登记：
 *   不看新旧名是否相同）；同时刷新高亮映射的当前光标名。换光标本身不触发
 *   显示（原版选工具那一下不播动作段，见上）。
 * - tick(cursorFrame, timerMs)：wiring 的 ENTER_FRAME 心跳。显示中：帧回第
 *   1 帧（cursorFrame==1，动作段播完——农场全部工具光标剪辑第 1 帧帧脚本
 *   都是 stop()，legacy/decompiled/farmui_full_v_40/scripts/Cursor*.as 与
 *   water_ui_v_0/scripts/CursorFishNet{,All}.as 逐个核过；会循环的光标绕回
 *   时经过第 1 帧同样命中此判定，正是「播完」）或无剪辑（0）或 timerMs >=
 *   deadline（超时上限，安全网：第 1 帧信号因故永不出现——如剪辑卡死——
 *   的收口；到点即收 >=，BootRetryModel 看门狗同款先例）→ 收层。隐藏中：
 *   无动作（显示严格由 CLICK 触发，tick 不复活——裁决登记：防帧驱动复活）。
 * - 超时上限 flashTimeoutMs 是 issue 明示的 agent 自决项，经构造注入：注册值
 *   与推导归 implement 在 TouchInput 头注登记（须盖过最长动作段 CursorWater
 *   24 帧@24fps≈1000ms，farmui_full_v_40/swf.xml:60226 frameCount=24）；
 *   测试只注入合成值驱边界，契约不钉注册值（TouchGestureModel 容差同款纪律）。
 *   deadline 锚在最后一发被接受的 CLICK 上（重播即重置）。
 *
 * —— 固定窗族（#321：CURSOR_STYLE_CROPSEED/CURSOR_STYLE_TOOL 两名）——
 * 种子/道具光标的外层是纯代码 MovieClip 无资产时间轴（openfl currentFrame
 * 恒读 1，// legacy/decompiled/main3_v_221/scripts/common/view/cursor/
 * CursorCropSeed.as:21-55 内层是 Utils.getMaterial 的静态 Sprite、同目录
 * CursorTool.as:34-61 的动作段在内层素材 m_cursor），#291 的「帧回 1 即
 * 收层」对这两名失真——CLICK 后首个心跳就收层，闪显不可见（issue #321
 * 根因 2，所有者 2026-12-23 真机反馈「点地直接落下通用的种子堆，不知道
 * 种的是什么」）。窗口注册时（构造二参非空）这两名改走牧场
 * TouchPastureFeedbackModel 同文分流：帧离开过 1 再回 1＝动作段播完即收
 * （播完优先于固定窗）；帧从未离 1＝无动作段，固定窗 noSegmentWindowMs
 * 到期收（注册值 600＝牧场同值，issue 原文「时长沿用牧场的 600ms」）；
 * 超时只兜「离 1 不回」的病态；重 CLICK 两钟与帧迹一并归零（新动作从
 * gotoAndPlay(2) 重新起播，旧帧迹属于上一段）。与牧场两处登记差异：
 * (1)族内 frame==0 是**中性读数不收层**——种子内层是静态 Sprite 本无
 * 「动作段帧号」可读，wiring 读不到内层剪辑时喂 0（若 0 即收则种子闪显
 * 被哨兵吞掉，正是根因 2 的另一形态）；牧场 0 是「无剪辑」哨兵才收层，
 * 农场家族读 0 的成因是「无段可读」不是「无剪辑」，同名不同源。(2)族
 * 规则按 CLICK 时光标名钉进当前显示回合（m_fixedWindowActive，换光标
 * 必经 SET_CURSOR 先收回合，名与规则不会中途漂移）；一参构造（窗口未
 * 注册）时族不激活，#291 行为逐字节不变——TouchCursorFeedbackModelTest
 * 的一参构造钉的就是这条，族行为另由 test/shim/
 * TouchCursorFixedWindowTest.hx 钉死。
 *
 * —— 背包格子选中判据（#321 静态 bagCellMatches）——
 * 触屏上背包无悬停反馈，选中了哪粒种子看不出（issue 所有者 2026-12-23
 * 真机反馈）；选中格＝格子数据的 Std.string(_type) + "," + Std.string(_cId)
 * 与 CursorControl.cursorArgument 严格相等——两侧是写入处 MyBagView.
 * onChildClick setCursor 第二参的同一公式（// src/module/warehouse/bag/
 * MyBagView.hx:163-168 种子/鱼苗 CROPSEED 支与道具/鱼食 TOOL 支同式），
 * 现实数据本就同形。严格相等不模糊（不等子串/前后空白/前导零不归一，
 * 裁决登记：宁可严不可宽——模糊只会把「12,3」式多格串扰引进来）；未选
 * （cursorArgument ""/null——CursorControl 初值或点工具栏回箭头的回落
 * 值）无格命中。换光标即灭高亮的机理在判据层面零逻辑：setCursor 每次
 * 重写 cursorArgument，参数串不再等于任何格子 → 相等判据自然假。type/cId
 * 形参取 Dynamic 对齐扫描侧 data 载荷的读取形态（wiring 按 Std.isOfType
 * (data, BagItem) 强转后喂入，字段本体是 Int，entities/BagItem.hx:15/:17）。
 *
 * —— 光标名→工具栏按钮下标（静态映射 buttonIndicesForCursor）——
 * 高亮候选＝ToolBar._tools 槽位下标（legacy ToolBar.as:30-56：TOOL_HAND=1/
 * TOOL_ONECLICK=2/TOOL_HOE=3/TOOL_INSECT=4/TOOL_THEFT=7/TOOL_WEED=9/
 * TOOL_FISHNET=11/TOOL_FISHNET_ALL=12），wiring 对在场候选逐个加高亮、其余
 * 去掉；同一光标名可对应多个按钮（按 myHome 互斥不会同时在场，候选全给）。
 * 查无（含 null/空名/表外名）回空表不回 null（形态统一，调用方免判）。表：
 * - HOE→[3]、ONEHAND→[2]、INSET→[4]、WEED→[9]、FISHNET→[11]、
 *   FISHNET_ALL→[12]——ToolBar.as onToolClick 的 setCursor 行：HOE :299 /
 *   ONEHAND :333 / INSET :294 / WEED :289 / FISHNET :365 / FISHNET_ALL :377。
 * - HAND→[1,7]——TOOL_HAND（:327，自己农场收获）与 TOOL_THEFT（:346，好友
 *   农场偷摘）同设 CursorHand，addTools 按 myHome 二选一在场。
 * - ARROW→[]（裁决登记：箭头＝中性态。TOOL_ARROW/TOOL_PACK/TOOL_TOOLBOX/
 *   TOOL_WILD 点完都回箭头（:272/:305/:312/:351），高亮箭头会把「刚点了
 *   背包」也表达成「选中了移动工具」；spec 例外①也只给非箭头光标）。
 * - WATER/HOOK/PESTICIDE→[]（裁决登记：从工具箱浮条 ToolBoxBar.as:212-221
 *   或键盘 Q/W/E（ToolBar.as:390-413）选，农场工具栏无对应按钮，动作瞬显
 *   本身即反馈）。
 * - CROPSEED/TOOL→[]（裁决登记：背包种子/道具光标，无工具栏按钮）。
 * - 野场四光标（FarmStage.as:141-144 注册）→[]：野场无农场工具栏按钮。
 *
 * —— 高亮查询 highlightButtonIndices ——
 * 当前光标名（onCursorChange 最近喂入；初始未喂入按 null 名）的候选表**拷贝**
 * （bootReport 拷贝语义同款：调用方改动不得串进后续返回）。高亮跟光标名走、
 * 显示跟 CLICK 走，两路互不拖累（换光标取消动作显示但不取消高亮）。
 *
 * —— 补位规则（静态 cursorPositionAt）——
 * 触摸合成的事件序列里 CLICK 前未必有 MOVE 到触点（实测归 implement），不足
 * 时由 wiring 补一次定位，规则照译 CursorLayer.setPosition（legacy
 * CursorLayer.as:123-139，翻译侧 CursorLayer.hx:116-127）：CROPSEED 光标按
 * 自身宽高居中（x=stageX-宽*0.5、y=stageY-高*0.5），其余光标原点落位。
 * stageX/stageY 与翻译侧调用形一致取整（cursorMove 的 Std.int(stageX) 先例，
 * CursorLayer.hx:66）。
 */
class TouchCursorFeedbackModel {
	// 超时上限（毫秒，构造注入；注册值推导归 TouchInput 头注）
	private var m_flashTimeoutMs:Int;

	// 固定显示窗口（毫秒，构造注入；null＝未注册——固定窗族整族不激活，
	// #291 行为不变。注册值 600 与推导见类头「固定窗族」节）
	private var m_noSegmentWindowMs:Null<Int>;

	// 动作瞬显窗口开着（显示状态机唯一被写状态位）
	private var m_showing:Bool;

	// 隐藏截止钟（锚在最后一发被接受的 CLICK，毫秒；BootRetryModel 看门狗
	// 同款到点即收 >= 判定）
	private var m_deadlineMs:Int;

	// 固定窗终点钟（#321，锚在最后一发被接受的 CLICK；固定窗族回合内有效）
	private var m_noSegmentEndMs:Int;

	// 帧离开过 1（动作段起播）——固定窗族内「播完」与「无段」的分流位
	//（#321，牧场 TouchPastureFeedbackModel.m_leftFrame1 同文）
	private var m_leftFrame1:Bool;

	// 当前显示回合走固定窗族规则（#321：CLICK 时光标名是 CROPSEED/TOOL
	// 且窗口已注册——回合内钉死，换光标必经 onCursorChange 先收回合）
	private var m_fixedWindowActive:Bool;

	// 高亮映射的当前光标名（onCursorChange 最近喂入；初始 null）
	private var m_cursorName:String;

	/** 触摸按下后动作瞬显的超时上限（毫秒，语义与推导见类头「显示状态机」节）。
	 * // changed for #321: 追加可选形参 noSegmentWindowMs——无动作段光标
	 *（CURSOR_STYLE_CROPSEED/CURSOR_STYLE_TOOL）的固定显示窗口（毫秒），
	 * 规则与裁决见类头「固定窗族」节（窗口未注册即 null 时族不激活，
	 * TouchCursorFeedbackModelTest 的一参构造行为不变）。 */
	public function new(flashTimeoutMs:Int, ?noSegmentWindowMs:Int) {
		this.m_flashTimeoutMs = flashTimeoutMs;
		this.m_noSegmentWindowMs = noSegmentWindowMs;
		this.m_showing = false;
		this.m_deadlineMs = 0;
		this.m_noSegmentEndMs = 0;
		this.m_leftFrame1 = false;
		this.m_fixedWindowActive = false;
		this.m_cursorName = null;
	}

	/** CursorEvent.SET_CURSOR 到达：换光标剪辑＝终止进行中的动作显示 + 刷新
	 * 高亮当前名（语义见类头「显示状态机」节；同名重发同样收层）。 */
	public function onCursorChange(cursorName:String):Void {
		// 换剪辑＝新剪辑停第 1 帧，保持显示＝残留在最后触点（违反 spec「播完
		// 自动回到隐藏」）——一律终止，不看新旧名是否相同（裁决登记见类头）
		this.m_cursorName = cursorName;
		this.m_showing = false;
	}

	/** 到达 stage 的 CLICK：非箭头非空且未被吞 → 显示并重置计时；箭头/空名/
	 * null → 收层；被吞 → 对光标层不存在（语义见类头）。 */
	public function onClick(cursorName:String, suppressed:Bool, timerMs:Int):Void {
		if (suppressed == true) {
			// 长按吞灭的那发对光标层不存在：不触发显示，也不打断进行中的
			// 动作段、连 deadline 都不碰（整发不存在，裁决登记见类头）
			return;
		}
		if (cursorName == null || cursorName == "" || cursorName == Consts.CURSOR_STYLE_ARROW) {
			// spec 例外①原文「箭头光标始终隐藏」；空名/null 时层上无剪辑
			// 可显示（onSetCursor 回落系统光标并 remove()）——防御位收层
			this.m_showing = false;
			return;
		}
		// 非箭头工具光标的 stage CLICK：显示（已在显示中则保持）、deadline
		// 锚到本发被接受的 CLICK（动画期间再点计时重置，issue 原文行）；
		// 固定窗族名（#321）另把窗口终点重锚、帧迹归零（新动作从
		// gotoAndPlay(2) 重新起播，旧帧迹属于上一段——牧场同文规则）
		this.m_showing = true;
		this.m_deadlineMs = timerMs + this.m_flashTimeoutMs;
		this.m_fixedWindowActive = this.isFixedWindowCursor(cursorName);
		if (this.m_fixedWindowActive == true) {
			this.m_noSegmentEndMs = timerMs + this.m_noSegmentWindowMs;
			this.m_leftFrame1 = false;
		}
	}

	/** wiring 的 ENTER_FRAME 心跳：显示中按当前回合的规则收层；隐藏中无动作
	 *（显示严格由 CLICK 触发）。#291 原规则（有动作段光标）：帧回 1/无剪辑
	 * 哨兵 0/超时 → 收层；#321 固定窗族：见类头「固定窗族」节。 */
	public function tick(cursorFrame:Int, timerMs:Int):Void {
		if (this.m_showing == false) {
			// 显示严格由 CLICK 触发——隐藏中杂散帧观察不复活（裁决登记见类头）
			return;
		}
		if (this.m_fixedWindowActive == true) {
			// #321 固定窗族（CROPSEED/TOOL）：牧场 TouchPastureFeedbackModel 同文
			// 分流。frame==0 中性不收层（与牧场的差异，裁决登记见类头）；帧离开
			// 过 1 再回 1＝播完即收（优先于固定窗与超时）；从未离 1＝无动作段，
			// 固定窗到期收；离 1 不回由超时兜底
			if (cursorFrame > 1) {
				this.m_leftFrame1 = true;
			} else if (cursorFrame == 1 && this.m_leftFrame1 == true) {
				this.m_showing = false;
				return;
			}
			if (this.m_leftFrame1 == false) {
				if (timerMs >= this.m_noSegmentEndMs) {
					this.m_showing = false;
				}
			} else if (timerMs >= this.m_deadlineMs) {
				this.m_showing = false;
			}
			return;
		}
		// cursorFrame==1：动作段播完绕回第 1 帧被帧脚本 stop() 停住；==0：无
		// 剪辑哨兵（层上无剪辑可显示）；timerMs >= deadline：超时安全网
		//（第 1 帧信号因故永不出现的收口，BootRetryModel 到点即收同款）
		if (cursorFrame <= 1 || timerMs >= this.m_deadlineMs) {
			this.m_showing = false;
		}
	}

	// 固定窗族适用名单（#321）：CROPSEED 与 TOOL——外层纯代码 MovieClip 恒 1
	// 帧（类头「固定窗族」节）；窗口未注册（一参构造＝旧接线形态）时族整族
	// 不激活，#291 行为逐字节不变
	private function isFixedWindowCursor(cursorName:String):Bool {
		if (this.m_noSegmentWindowMs == null) {
			return false;
		}
		return cursorName == Consts.CURSOR_STYLE_CROPSEED || cursorName == Consts.CURSOR_STYLE_TOOL;
	}

	/** 农场光标层当前应否可见（动作瞬显窗口开着＝true；牧场半边不经本模型）。 */
	public function shouldShowCursorLayer():Bool {
		return this.m_showing;
	}

	/** 当前光标名的高亮候选按钮下标（拷贝语义；无喂入/查无＝空表不回 null）。 */
	public function highlightButtonIndices():Array<Int> {
		// buttonIndicesForCursor 每次新建字面量返回——拷贝语义直接满足
		//（bootReport 同款纪律：调用方改动不得串进后续返回）
		return buttonIndicesForCursor(this.m_cursorName);
	}

	/** 光标名 → ToolBar._tools 下标候选（静态映射表，逐项出处与裁决登记见类头
	 * 「光标名→工具栏按钮下标」节）。 */
	public static function buttonIndicesForCursor(cursorName:String):Array<Int> {
		if (cursorName == null) {
			return [];
		}
		if (cursorName == Consts.CURSOR_STYLE_HOE) {
			return [3]; // ToolBar.as:299 TOOL_HOE
		}
		if (cursorName == Consts.CURSOR_STYLE_HAND) {
			return [1, 7]; // ToolBar.as:327 TOOL_HAND + :346 TOOL_THEFT（myHome 互斥）
		}
		if (cursorName == Consts.CURSOR_STYLE_ONEHAND) {
			return [2]; // ToolBar.as:333 TOOL_ONECLICK
		}
		if (cursorName == Consts.CURSOR_STYLE_INSET) {
			return [4]; // ToolBar.as:294 TOOL_INSECT
		}
		if (cursorName == Consts.CURSOR_STYLE_WEED) {
			return [9]; // ToolBar.as:289 TOOL_WEED
		}
		if (cursorName == Consts.CURSOR_STYLE_FISHNET) {
			return [11]; // ToolBar.as:365 TOOL_FISHNET
		}
		if (cursorName == Consts.CURSOR_STYLE_FISHNET_ALL) {
			return [12]; // ToolBar.as:377 TOOL_FISHNET_ALL
		}
		// 箭头/水壶/杀虫剂/钩子/种子/道具/野场/空名/表外名 → 无候选（逐项
		// 裁决登记见类头「光标名→工具栏按钮下标」节）
		return [];
	}

	/** 补位规则：CROPSEED 按自身宽高居中，其余原点落位（照译
	 * CursorLayer.setPosition，语义见类头「补位规则」节）。 */
	public static function cursorPositionAt(cursorName:String, stageX:Int, stageY:Int, cursorWidth:Float, cursorHeight:Float):{x:Float, y:Float} {
		if (cursorName == Consts.CURSOR_STYLE_CROPSEED) {
			return {x: stageX - cursorWidth * 0.5, y: stageY - cursorHeight * 0.5};
		}
		return {x: cast(stageX, Float), y: cast(stageY, Float)};
	}

	/** 背包格子高亮判据（// issue #321）：格子数据的 Std.string(type) + "," +
	 * Std.string(cId) 与 CursorControl.cursorArgument（写入处 MyBagView.hx:
	 * 163-168 同一公式）相等即选中格；严格相等不模糊，未选（""/null）无格
	 * 命中——语义与裁决见类头「背包格子选中判据」节。type/cId 取 Dynamic 是
	 * 为对齐 PackItem 的 data 载荷形态（wiring 侧 Std.isOfType(data, BagItem)
	 * 强转后喂入，BagItem._type/_cId 是 Int）。 */
	public static function bagCellMatches(type:Dynamic, cId:Dynamic, cursorArgument:String):Bool {
		// 未选（CursorControl 初值 null / 点工具栏回箭头的回落 ""）无格命中
		if (cursorArgument == null || cursorArgument == "") {
			return false;
		}
		// 两侧同一 Std.string 化路径的逐字对齐（写入处公式），子串/空白/
		// 前导零一律失配（裁决登记：宁可严不可宽）
		return Std.string(type) + "," + Std.string(cId) == cursorArgument;
	}
}
