package shim;

import openfl.text.TextField;
import openfl.text.TextFieldType;

/**
 * HTML 文字框光标归零（停在第一行）——issue #467 的统一处理。为什么在
 * shim：openfl 9.5.2 给字段设置 htmlText 时把光标放到文末（TextField.hx
 * :2602-2604 的 __isHTML 分支；set_text 的 else 分支则归 0，:2606-2610
 * ——陷阱只在 HTML 字段上发生），此后每次重新排版收尾都重放
 * setSelection(__selectionIndex, __caretIndex)（:2388）→ __updateScrollV
 * 把 scrollV 滚到光标所在行（:2509-2557）；文字总高超过字段高时首行被滚
 * 出可见带，Canvas/DOM/Cairo 三后端的 `group.lineIndex < scrollV - 1`
 * 跳过条件（CanvasTextField.hx:216 等）把它整行跳过。Flash 设置
 * htmlText 不自动滚动，原版没有这个行为——平台差异薄胶水，非新架构。
 *
 * 症状（issue 现象节）：商店点「牧草」，购买窗详情从「成熟时间：8 小时」
 * 开始，少了第一行「作物类型：一季作物」；白萝卜正常。cropDetail 高 188、
 * 行距 10（farmui_full_v_40/swf.xml characterID 572），牧草多一行「特殊
 * 用途」后文字总高超框 → 滚到末行；白萝卜 7 行放得下。同样会中招的：多季
 * 作物（多一行「再次成熟」）、鱼苗详情、活动种子详情、道具详情，以及任何
 * 文字比框高的 HTML 文字框——本类是这些窗口的统一收口，不要逐个窗口补
 * （#97 HelpGuideWiring.repairChild、#136 FresherTaskWiring 的
 * setSelection(0,0) 已修各自窗口，保留不动；此后新窗口不用再单独归零）。
 *
 * 契约（write-tests 阶段钉死，test/shim/HtmlTextFirstLineTest.hx）：
 * - 只处理「不可选中（selectable == false）、不可输入（type != INPUT）、
 *   没有焦点（stage 为 null 或 stage.focus 不是该字段）、内容是 HTML
 *   （set_htmlText 置位的 __isHTML）、光标不在 0」的文字框：
 *   setSelection(0, 0) 把光标归 0——光标行回第 1 行，scrollV 回 1。
 *   判据按光标位、不按「文字是否超高」：查超高（numLines/maxScrollV/
 *   textHeight 任一）都会强制 __updateLayout，帧扫描稳态里每帧置脏违背
 *   下条；caretIndex 是纯字段读，O(1) 无副作用。selectable == false 是
 *   「被动伪滚动」与「代码主动滚动」的判别面：swf 侧说明字段 noSelect →
 *   selectable=false（swf.xml cid 572），代码建的滚动字段（控制台/滚动
 *   条文本区）裸 new TextField() 默认 selectable=true（TextEngine.hx:130）
 *   ——eval 上两者除 selectable 外形态全同，不查它就分不出来（控制台
 *   对照用例在此红）。
 * - 幂等且无副作用：光标已是 0 就什么都不做，不发起任何会触发排版/渲染
 *   状态变化的调用（每帧扫描重入的稳态零成本前提，DeviceFontMetrics.
 *   applyToTextField 的幂等跳过同款）。返回是否本次实际归了光标；
 *   false ＝光标已在 0 或字段不合格。
 * - 不动这些字段（issue 原文）：可输入的（caret 是真实的打字位置）、正在
 *   选字的（非空选区）、代码主动设置了 scrollV 的（SimpleConsoleWindow/
 *   DebuggerWindow 滚到最新一条、LipiTextArea 与 qui TextArea 滚动条——
 *   这些字段都是裸 new TextField()，openfl 默认 selectable=true，
 *   TextEngine.hx:130；swf 侧说明字段 noSelect → selectable=false，
 *   farmui_full_v_40/swf.xml cid 572）。用户拖滚动条/滚轮滚过的长文本
 *   不被拉回顶部（光标已归 0 后的重复处理什么都不做）。
 *
 * 运行时接线（implement 阶段裁决，issue 原文「具体接在哪由实现者决定，
 * 在 PR 说明写理由」）：
 * - android：DeviceFontLink.scanTree 的帧相位显示树扫描（ENTER_FRAME
 *   +512 首扫 / EXIT_FRAME -512 末扫）本就遍历全部 TextField，本类的
 *   调用接在 DeviceFontMetrics.applyToTextField 之后（不另开第二趟全树
 *   遍历——数百节点 ×2 相位 ×2 趟是白付的成本）。次序是正确性契约：
 *   setSelection(0, 0) 经 __updateScrollV → __updateLayout 可能是该字段
 *   首次真实布局，落点必须已按修正过的字体度量排（#136「setSelection
 *   必须在 range 补洞之后」同族教训）。
 * - html5：本类 install() 自带同款双相位扫描（#if html5，Main 构造链在
 *   DeviceFontLink.install 之后调用）。html5 没有 DeviceFontLink 的扫描
 *   （#290 只修 android——字体度量 html5 走兜底 ascent=size 偏差肉眼不可
 *   辨），而本陷阱 Canvas/DOM/Cairo 三后端同在、issue 明示 html5 也要
 *   覆盖；扫描形态、相位与优先级照抄 DeviceFontLink（±512——两 install
 *   在对方目标上都是空体，监听不叠）。
 * - eval 不接线（单测直调 applyToTextField）；桌面 cpp 目标本仓不构建，
 *   不声明覆盖（Cairo 路陷阱同在，谁构建谁接 install）。
 */
@:access(openfl.text.TextField)
class HtmlTextFirstLine {
	/**
	 * issue #467 测试节的共用函数。判据见类头契约条，全是纯字段读
	 * （selectable/type/stage/focus/getter、__isHTML/caret/selection 纯
	 * 内存读，谁都不强制 __updateLayout——noop 路径零副作用，帧扫描稳态
	 * 每帧重入零成本的前提）。返回是否本次实际归了光标；false ＝光标
	 * 已在 0 或字段不合格。
	 */
	public static function applyToTextField(tf:TextField):Bool {
		if (tf == null) {
			return false;
		}
		if (tf.selectable) {
			// 「被动伪滚动」与「代码主动滚动」的判别面（类头契约条）：swf
			// 侧说明字段 noSelect → false；代码建的滚动字段（src 里
			// scrollV 写点四族：控制台/DebuggerWindow/qui TextArea/
			// LipiTextArea）裸 new TextField() 默认 true——日志滚到最新
			// 一条的不被拉回
			return false;
		}
		if (tf.type == TextFieldType.INPUT) {
			// 可输入字段的 caret 是真实打字位置（NumbericStepper 的全选
			// 等），归 0 会挪走用户光标
			return false;
		}
		if (tf.stage != null && tf.stage.focus == tf) {
			// 有焦点＝用户操作态（输入/选字），不动
			return false;
		}
		if (!tf.__isHTML) {
			// 陷阱只在 HTML 字段：set_text 的 else 分支把 caret 归 0
			//（TextField.hx:2606-2610），裸文本字段从不出这个形态
			return false;
		}
		if (tf.selectionBeginIndex != tf.selectionEndIndex) {
			// 非空选区＝正在选字，归 0 会清掉用户选区
			return false;
		}
		if (tf.caretIndex == 0) {
			// 光标已 0：什么都不做（幂等）——noop 路径不发起任何会触发
			// 排版/渲染状态变化的调用（issue「不要每帧触发重新排版」）
			return false;
		}
		// 光标归 0——setSelection 内联的 __updateScrollV（:1424 → :2509
		// -2557 的 lineIndex+1 < scrollV 回落分支）同步把 scrollV 落回 1，
		// 此后每次布局收尾重放 setSelection(0, 0)（:2388）都维持顶部
		tf.setSelection(0, 0);
		return true;
	}

	// ======= html5 运行时接线（android 面由 DeviceFontLink.scanTree 携带）=======

	/**
	 * 帧相位显示树扫描安装（#if html5 内生效，DeviceFontLink.install 同款
	 * 形态；android/eval 空体——android 的调用由 DeviceFontLink.scanTree
	 * 携带，eval 单测直调 applyToTextField）。双相位与优先级照抄
	 * DeviceFontLink：ENTER_FRAME +512 首扫——帧外突变（网络/定时器回调
	 * 设置的 htmlText）在游戏帧处理器量测前修正；EXIT_FRAME -512 末扫——
	 * 帧内突变在 __render 前补齐，像素渲染永不出现滚离首行形态（广播段
	 * 「三广播后才 __render」的结构保证见 DeviceFontLink.install 头注）。
	 * 幂等闸防重复调用叠监听。
	 */
	public static function install():Void {
		#if html5
		if (installed) {
			return;
		}
		var stage = openfl.Lib.current != null ? openfl.Lib.current.stage : null;
		if (stage == null) {
			return;
		}
		installed = true;
		// ±512 只排 stage 自己的监听表（DeviceFontLink 同款——先/后于同挂
		// stage 的默认 0 监听；先于/晚于树内各 dispatcher 实际靠安装最早+
		// 广播序结构，见 DeviceFontLink.install 行注）
		stage.addEventListener(openfl.events.Event.ENTER_FRAME, onFrameScanEnter, false, 512, false);
		stage.addEventListener(openfl.events.Event.EXIT_FRAME, onFrameScanExit, false, -512, false);
		#end
	}

	#if html5
	private static var installed:Bool = false;

	private static function onFrameScanEnter(e:openfl.events.Event):Void {
		scanTree(openfl.Lib.current.stage);
	}

	private static function onFrameScanExit(e:openfl.events.Event):Void {
		scanTree(openfl.Lib.current.stage);
	}

	/** 显示树全遍历，对每个 TextField 跑一次光标归零（幂等——光标已 0
	 *  零成本，见 applyToTextField）。SimpleButton 的四态对象不是容器
	 *  子件、递归穿不进——沿用 DeviceFontLink.scanTree 的原版核验结论：
	 *  SimpleButton 状态里不放 TextField，按钮旁文字是兄弟件，覆盖无
	 *  缺口。嵌套容器由递归自然覆盖。 */
	private static function scanTree(obj:openfl.display.DisplayObject):Void {
		if (obj == null) {
			return;
		}
		if (Std.isOfType(obj, openfl.text.TextField)) {
			applyToTextField(cast obj);
			return;
		}
		if (Std.isOfType(obj, openfl.display.DisplayObjectContainer)) {
			var container:openfl.display.DisplayObjectContainer = cast obj;
			var n = container.numChildren;
			for (i in 0...n) {
				scanTree(container.getChildAt(i));
			}
		}
	}
	#end
}
