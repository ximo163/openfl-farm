package shim;

/**
 * shim.TouchTipPlacement —— 长按调出提示的**摆放纯逻辑**（// issue #462，
 * write-tests 阶段立契约，throw stub，真身随 implement 原地填实；契约钉死
 * 在 test/shim/TouchTipPlacementTest.hx，接线面钉死在 test/shim/
 * TouchTipPlacementWiringTest.hx）。
 *
 * 为什么存在（issue #462 现象，所有者 2026-12-29 真机反馈）：桌面摆放公式
 * 是「左缘在指针左 5px、顶边在指针下 20px」（// legacy/decompiled/
 * main3_v_221/scripts/common/view/tip/MouseTip.as set_mX/set_mY——DIY/
 * HistoryItemTip 同款 +15~+20 下移）——长按调出提示时提示落在手指**右下
 * 方**，真机上被手挡住看不见。触屏摆放规则（spec/interaction-map.json
 * hover-tip 条，approved:true，所有者 2026-12-29 修订原文）：「长按调出、
 * 跟随手指的 Tip 显示在手指左上方：右边不超过手指位置，下边在手指上方至
 * 少 45 个逻辑单位；左边放不下就贴屏幕左边、仍在手指上方，上方放不下就
 * 放到手指左侧；任何情况都不放在手指右下方（会被手挡住）」。issue #462
 * 实现方向把「放到手指左侧」实现化为「提示右边离手指至少 45 个单位，上边
 * 贴住屏幕顶」。
 *
 * 适用范围（issue 原文）：**只管跟随手指的提示**——MouseTip、CropInfoTip、
 * DiyMouseTip、HistoryItemTip 这一族（框架 TipLayer 按 mX/mY 定位的那批）；
 * LandInfoTip 已是左上摆放（mX-60/mY-120，LandInfoTip.as:387-397）且是轻点
 * 常显（#440），**保持不变**；桌面/html5 行为一字不动（目标闸归
 * TouchInput.install）。牧场半边（mc.view.main.tip 族）不在 issue 点名的
 * 摆放链上，scope 归 implement 的 PR 说明逐类登记，本类不做类归属判定
 * （issue 未给出判定核形态——归属面由 wiring 接线 + PR 说明承担）。
 *
 * —— 输入输出（issue 实现方向原文「位置计算提成纯函数（入参：手指位置、
 * 提示宽高、舞台宽高；出参：左上角坐标）」）——
 * - place(fingerX, fingerY, tipWidth, tipHeight, stageWidth, stageHeight)
 *   → {x, y}：提示左上角坐标。入参全是逻辑舞台单位（openfl 的 stage 坐标
 *   系——wiring 用触点 stageX/stageY 与 stage.stageWidth/stageHeight 喂）。
 *   纯函数：不读显示对象、不读真实时间、无副作用；输出只由入参决定——
 *   同一输入序列输出逐位一致（跟随断言依赖它）。
 *
 * —— 几何契约（spec 修订条原文 + issue #462 实现方向的逐条实现化）——
 * 记 tip 矩形 [x, x+w] × [y, y+h]（w/h = tipWidth/tipHeight）：
 *  1. 默认左上摆放：右边不超过手指位置（x+w ≤ fingerX），下边在手指上方
 *     至少 45（y+h ≤ fingerY − 45——「仍在手指上方」的 45 净高不因横摆
 *     变化，贴指尖宽度按所有者「移动端我们手是会遮挡住右下角的信息的」
 *     断，45 ≈ 6mm @2.29 物理px/逻辑单位，TouchInput.hx TOLERANCE_PX
 *     同款换算口径）。
 *  2. 左边放不下（x+w ≤ fingerX 与 x ≥ 0 不可兼得）→ 贴住屏幕左边
 *     （x = 0——spec 原文「贴住屏幕左边」），仍在手指上方（第 1 条的
 *     竖直约束不变）。
 *  3. 上方放不下（y+h ≤ fingerY − 45 与 y ≥ 0 不可兼得）→ 放到手指左侧：
 *     提示右边离手指至少 45 个单位（x+w ≤ fingerX − 45——// issue #462
 *     实现方向原文；指尖净空在竖直放不下时移用为水平净空），上边贴住屏
 *     幕顶（y = 0）。左边与上方同时放不下时第 2/3 条合成 x = 0 且 y = 0
 *     ——两条「贴住」原文是逐字成立的退化位，issue 测试节点名的「左上
 *     角」用例即此（x+w ≤ fingerX − 45 在该退化位受舞台左缘钳制未必成
 *     立，「任何时候都不在右下方」由第 4 条独立兜底）。
 *  4. 任何情况都不放在手指右下方（spec 原文）：输出矩形不与开象限
 *     {X > fingerX ∧ Y > fingerY} 相交——机器面：x+w ≤ fingerX 或
 *     y+h ≤ fingerY 至少成立其一（边界贴齐不算相交，与第 1 条「不超过」
 *     的等号边界相容）。第 3 条的 x 钳位退化位靠 y+h ≤ fingerY 一肢
 *     满足（「左上角」用例的几何事实——fy ≥ h 即整段高度放得下在手指
 *     上方的输入才进表；右下角角域同样两肢皆不可行（x+w ≤ fx 与
 *     y+h ≤ fy 互不兼容）时 spec 沉默、不设计）。
 *  5. 舞台边界：x ≥ 0、y ≥ 0 恒成立；x+w ≤ stageWidth / y+h ≤ stageHeight
 *     在提示比舞台小（同维）时成立。提示比舞台还宽/还高时该维放不进舞台
 *     是几何不可能——宽向按第 2 条贴左（x = 0）、高向按第 3 条贴顶
 *     （y = 0），超出的那维自然溢出（issue 测试节点名「提示比舞台还宽」
 *     的钉法；spec 未对双溢出给话，不设计）。
 *  6. 跟随：手指移动时输出跟着动（spec 原文「移动时跟随（同样的规则）」）
 *     ——未钳位的输入域内，fingerX/fingerY 单调变化 ⇒ 输出的 x/y 同向
 *     严格变化（钳位贴边位不严格——贴住即恒值，契约只钉未钳位域）。
 *
 * 常量 45 的出处：spec hover-tip 条修订原文逐字（不是 agent 自决项——
 * 规格数值，与 TouchGestureModel.LONG_PRESS_MS=500 同性质）；wiring 侧
 * 的取值登记（TouchInput.hx 类头）是 implement 的交付面（// issue #462
 * 实现方向原文「取值（45）登记在 TouchInput.hx 类头」）。本类静态常量
 * CLEARANCE 承载该字面量，place 内部消费——入参表是 issue 逐字枚举的
 * （不含净空参数），净空不是注入项。
 *
 * 归 implement 不进本类/本契约的面：摆放改写的接线（TipLayer 写完位置
 * 之后、同帧渲染之前改 tip.x/y——入口自选，EXIT_FRAME 的
 * PopUpShadowPadRuntime.install 先例；issue 原文「首次可见位置不能闪一
 * 帧旧位置」）、帧钩子在 TouchInputRuntime 的接入、跟随/常显族的判定
 * 通道、html5/桌面不变（目标闸）、牧场族 scope。单测只钉本纯函数的输入
 * 输出；接线行为钉在 TouchTipPlacementWiringTest（真实长链）。
 */
class TouchTipPlacement {
	/** 指尖净空（逻辑舞台单位）：spec/interaction-map.json hover-tip 条
	 * 所有者 2026-12-29 修订原文「至少 45 个逻辑单位」——规格数值（非
	 * 自决项）。约 6mm @2.29 物理px/逻辑单位（TouchInput.hx TOLERANCE_PX
	 * 头注同款换算口径）。 */
	public static final CLEARANCE:Float = 45;

	/** 提示左上角坐标计算（契约见类头「几何契约」节）。入参单位：逻辑
	 * 舞台坐标（手指 = 触点 stageX/stageY；宽高 = 提示显示对象的 width/
	 * height；舞台 = stage.stageWidth/stageHeight）。
	 *
	 * 实现化（// issue #462 实现方向逐条落点）：
	 * - 默认左上摆放：x = fingerX − tipWidth（右缘恰贴手指——「不超过」
	 *   的等号边界），y = fingerY − 45 − tipHeight（下缘在手指上方恰 45）。
	 * - 左边放不下（fingerX − tipWidth < 0）→ x = 0 贴屏幕左边，竖直约束
	 *   不变（spec「贴屏幕左边、仍在手指上方」）。
	 * - 上方放不下（fingerY − 45 − tipHeight < 0）→ y = 0 贴屏幕顶，
	 *   水平改按「手指左侧」：x = fingerX − 45 − tipWidth（右缘离手指恰
	 *   45），受舞台左缘钳制（x = 0——两条「贴住」同时放不下时的退化位，
	 *   类头第 3 条）。宽高比舞台大时宽向贴左/高向贴顶自然溢出（类头
	 *   第 5 条——几何不可能不设计）。 */
	public static function place(fingerX:Float, fingerY:Float, tipWidth:Float, tipHeight:Float, stageWidth:Float, stageHeight:Float):{x:Float, y:Float} {
		// 上方放得下 ⇔ 默认左上的竖直约束可行（y+h ≤ fingerY−45 且 y ≥ 0
		// 可兼得——y 取 fingerY−45−h 时 y ≥ 0 即此式）。宽/高溢出舞台时该
		// 式直接判放不下、落贴边退化位（类头第 5 条——不另开分支）
		if (fingerY - CLEARANCE - tipHeight >= 0) {
			// 竖直：默认左上摆放（第 1 条）——下缘恰在手指上方 45
			return {x: Math.max(0, fingerX - tipWidth), y: fingerY - CLEARANCE - tipHeight};
		}
		// 上方放不下（第 3 条）：放到手指左侧——右缘离手指 45、上边贴屏幕
		// 顶；左缘钳 0 是两钳位同时触发的退化位（类头「左上角」用例）
		return {x: Math.max(0, fingerX - CLEARANCE - tipWidth), y: 0};
	}
}
