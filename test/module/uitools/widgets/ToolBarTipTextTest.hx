package module.uitools.widgets;

import common.Consts;
import module.uitools.UIController;
import openfl.display.DisplayObject;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import shim.ClipProps;
import utest.Assert;

/**
 * ToolBar 工具提示「写读同一通道」的端到端契约（// issue #484 现象 2 +
 * 测试节第 4 条原文：「『升级土地』『爪印』和普通工具，onToolRollOver 都
 * 能取到各自的文字（TOOLS_TIP）」）。write-tests 阶段失败——「升级土地」
 * （initRedUpBtn）与「爪印」（addWildBtn）只写 ToolBase.tipText 自有属性
 *（ToolBar.hx:235/:123），而 onToolRollOver 读的是 ClipProps 侧表
 *（ToolBar.hx:252）——两边不是同一个地方，读出来是空（issue 原因节 2）。
 *
 * 需求源：// issue #484 要做什么第 2 条原文——「在 :123 和 :235 补
 * ClipProps.set，与 :106 一致，保留原来的属性赋值；加 // PORT-NOTE:」。
 * 普通工具（addToolBtn :106 的 ClipProps.set 行）是「一致」的参照面。
 *
 * —— 端到端形态（为什么不拆写/读两截）——
 * 驱动三写入法（addToolBtn/addWildBtn/initRedUpBtn）→ 对装配好的按钮派
 * ROLL_OVER → onToolRollOver（真实监听，写入法内注册）→ 控制器 showTip
 * 记账。拆成「直读 ClipProps.get」会漏掉读侧本身（onToolRollOver 的
 * currentTarget 通道），端到端把「读和写走同一处」钉在一次对拍里。期望
 * 文本用注入的标记数组（TOOLS_TIP 是 final 实例字段——ctor 在 eval 无
 * 素材环境走 initRedUpBtn 缺素材路径抛 #2007 不可构造，ToolBarTest 类头
 * 同款绕行先例；注入标记钉的是「写入下标与读出下标同一」的对应关系，
 * 真实文案是翻译照抄面不属本单）。TOOL_HOE=3/TOOL_UPRED=8/TOOL_WILD=10
 * 下标出处 // ToolBar.hx:45/:50/:52。
 *
 * —— eval 驱动纪律（空实例 + 字段注入 + 崩溃恢复）——
 * Type.createEmptyInstance 绕 ctor（eval 无素材，ctor 必走 #2007 路径），
 * 注入 TOOLS_TIP/TOOLS 标记数组 + _content 空容器（qui Box.addElement 的
 * content.addChild 落点）。addElement 的布局/校验链在空实例上不可完整驱动
 * （validateNow 的 null 算术——qui 容器全链字段注入的成本远超受测面），
 * 三写入法都在写 tipText/注册监听**之后**才调 addElement（ToolBar.hx:106
 * -110/:123-128/:235-239）——驱动以 try/catch 容忍 addElement 的崩溃、
 * 从 _content 子件表恢复按钮（2027-01-01 eval 探针实证：崩溃是 catchable
 * 的 Null Access 且按钮已入子件表）。initRedUpBtn 预注入 _redUpBtn 实例
 * 跳过素材支（:207-233 的 getMaterial/Settings/日期链全是素材与配置面，
 * 不属本单——写入行 :235 在素材支**之外**每次必走，预注入不绕开受测面）。
 *
 * 归 implement 不进本测试的面：「无说明」缺陷在真机的可见面（CI 场景/
 * 真机验收）、PORT-NOTE 注释的落笔（文档面）、触屏准入闸（TouchTipGate*
 * 两测试受测）。
 */
@:access(module.uitools.widgets.ToolBar)
class ToolBarTipTextTest {
	// ToolHoe 静态锚：eval 按引用收模块，root 包符号类零静态引用不进编译
	// 表则 Type.resolveClass 得 null、Utils.getMaterial 取不到（Material
	// Fakes 类头同款机制——本测试走 ApplicationDomain.currentDomain 通道，
	// ResourceManager.hx:120-127，静态锚即够，不需要假域注入）
	static var anchor:Class<Dynamic> = ToolHoe;

	public function new() {}

	// 空实例装配（类头「eval 驱动纪律」节）：标记数组逐位互异——写入/读出
	// 下标错位会被对拍抓出（同值数组会把错位洗平）
	private static function freshTb(ctrl:RecordingUIController):ToolBar {
		var tb = Type.createEmptyInstance(ToolBar);
		Reflect.setField(tb, "TOOLS_TIP", [for (i in 0...13) "marker" + i]);
		Reflect.setField(tb, "TOOLS", ["ToolArrow", "ToolHand", "OneClickHand", "ToolHoe", "ToolInsect", "ToolPack", "ToolBox", "ToolTheft", "ToolUpgradeNew", "ToolWeed", "Tool_Wild", "ToolFishNet", "ToolFishNetAll"]);
		Reflect.setField(tb, "_content", new Sprite());
		Reflect.setField(tb, "_controller", ctrl);
		return tb;
	}

	// 驱动崩溃容忍 + 按钮恢复（类头「eval 驱动纪律」节）：写入/监听注册都
	// 在 addElement 之前落定，崩溃只发生在布局面；恢复通道 = _content 子件
	// 表尾件（addElement 首行 content.addChild 已把按钮挂入）
	private static function recoverLastButton(tb:ToolBar):DisplayObject {
		var content:Sprite = Reflect.field(tb, "_content");
		if (content != null && content.numChildren > 0) {
			return content.getChildAt(content.numChildren - 1);
		}
		return null;
	}

	// 对按钮派 ROLL_OVER 并断言 showTip 记账（端到端对拍的公共尾段）：
	// 记账恰一条、TIP_NAME_MOUSE 型、载荷 = 期望文本（// ToolBar.hx:252
	// 读侧原文的逐环节对应）
	private static function assertRollOverShows(ctrl:RecordingUIController, btn:DisplayObject, expectText:String, label:String):Void {
		var before = ctrl.tips.length;
		btn.dispatchEvent(new MouseEvent(MouseEvent.ROLL_OVER, false));
		Assert.equals(before + 1, ctrl.tips.length,
			label + "：ROLL_OVER 触发 onToolRollOver 并到达 showTip（// issue #484 测试节第 4 条——「长按……却没有说明」的机器面是读出空串被 Controller.showTip 的 null 守卫吞掉，Controller.hx:27-29）");
		if (ctrl.tips.length > before) {
			Assert.equals(Consts.TIP_NAME_MOUSE, ctrl.tips[before].type, label + "：提示型 = TIP_NAME_MOUSE");
			Assert.equals(expectText, ctrl.tips[before].arg,
				label + "：onToolRollOver 取到各自的文字（// issue #484 测试节第 4 条原文——读和写走同一处）");
		}
	}

	// 「爪印」（TOOL_WILD=10，// ToolBar.hx:52）端到端：addWildBtn 装配
	//（:120-129——写入行 :123 是缺陷处，只写 ToolBase.tipText 自有属性）
	// → ROLL_OVER → 取到 TOOLS_TIP[10]。属性原样保留的对拍（issue 原文
	// 「保留原来的属性赋值」）一并钉：读后两处同值
	public function test_wild_tool_roll_over_reads_written_tip() {
		var ctrl = Type.createEmptyInstance(RecordingUIController);
		ctrl.tips = [];
		var tb = freshTb(ctrl);
		try {
			tb.addWildBtn();
		} catch (e:Dynamic) {} // addElement 布局面崩溃容忍（类头纪律）
		var wild:Tool_Wild = Reflect.field(tb, "_wildTool");
		Assert.notNull(wild, "addWildBtn 装配出爪印按钮");
		if (wild == null) {
			return;
		}
		assertRollOverShows(ctrl, wild, "marker10", "爪印");
		Assert.equals("marker10", wild.tipText,
			"原来的 ToolBase.tipText 属性赋值保留（// issue #484 要做什么第 2 条原文「保留原来的属性赋值」——读后两处同值）");
	}

	// 「升级土地」（TOOL_UPRED=8，// ToolBar.hx:50）端到端：initRedUpBtn
	// 装配（预注入 _redUpBtn 跳过素材支，类头纪律——写入行 :235 在素材支
	// 之外每次必走，受测面不绕开）→ ROLL_OVER → 取到 TOOLS_TIP[8]
	public function test_red_upgrade_button_roll_over_reads_written_tip() {
		var ctrl = Type.createEmptyInstance(RecordingUIController);
		ctrl.tips = [];
		var tb = freshTb(ctrl);
		Reflect.setField(tb, "_redUpBtn", new ToolBase());
		Reflect.setField(tb, "_tools", [for (i in 0...13) null]);
		try {
			tb.initRedUpBtn();
		} catch (e:Dynamic) {} // addElement 布局面崩溃容忍（类头纪律）
		var redUp:ToolBase = Reflect.field(tb, "_redUpBtn");
		Assert.notNull(redUp, "initRedUpBtn 的升级土地按钮在场");
		if (redUp == null) {
			return;
		}
		assertRollOverShows(ctrl, redUp, "marker8", "升级土地");
		Assert.equals("marker8", redUp.tipText,
			"原来的 ToolBase.tipText 属性赋值保留（// issue #484 要做什么第 2 条原文「保留原来的属性赋值」）");
	}

	// 普通工具（TOOL_HOE=3，// ToolBar.hx:45）端到端：addToolBtn 装配
	//（:99-112——:106 的 ClipProps.set 是「与 :106 一致」的参照面，issue
	// 要做什么第 2 条原文）→ ROLL_OVER → 取到 TOOLS_TIP[3]。本行 pre-fix
	// 即绿——参照面契约：implement 若在补写时动了 :106 的既有写入面即红
	public function test_normal_tool_roll_over_reads_written_tip() {
		var ctrl = Type.createEmptyInstance(RecordingUIController);
		ctrl.tips = [];
		var tb = freshTb(ctrl);
		var btn:DisplayObject = null;
		try {
			btn = cast tb.addToolBtn(3);
		} catch (e:Dynamic) {
			btn = recoverLastButton(tb);
		}
		Assert.notNull(btn, "addToolBtn(TOOL_HOE) 装配出锄头按钮（素材经静态锚解析，类头 eval 纪律）");
		if (btn == null) {
			return;
		}
		assertRollOverShows(ctrl, btn, "marker3", "普通工具（锄头）");
	}
}

// showTip 记账替身（ToolBarTest 的 RecordingCursor 同款选型——覆写只记账
// 不走真链：真链 Controller.showTip 带 null 守卫会吞掉缺陷形态的空读数，
// 「读出来是空」恰恰是本单的判据面，观察通道必须在守卫之前）。空实例化
// 绕 ctor（ctor 链带模块/视图装配——记账面只读自身 tips 字段，测试首行
// 补注空数组）
class RecordingUIController extends UIController {
	public var tips:Array<Dynamic> = [];

	public function new() {
		super(null);
	}

	override public function showTip(param1:String, param2:Dynamic):Void {
		tips.push({type: param1, arg: param2});
	}
}
