package mc.view.main.window.diy;

import com.minutes.ui.core.UIEvent;
import mc.model.MData;
import mc.view.main.window.diy.DiyWindow;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.diy.DiyWindow 纯逻辑（issue #90 write-tests，对
 * stub 失败）：牧场装饰主窗的页签分派、tabSelected 手动补发与首开
 * 命令。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/DiyWindow.as
 * —— tabSelect :115-125（param1.data==0 → mainCommand.getUserItems()、
 * ==1 → getUserHunters()——二分互斥无 default；发帖出处 MainCommand.as
 * :4447-4460 getUserItems postRequest2 "cgi_get_useritem"（reloadUserItems
 * 门）、:3490-3503 getUserHunters postRequest2 "cgi_get_userguard"
 ——getUserHunters **无 reload 门**（MainCommand.as:3490-3494
 * 直接 postRequest2，与 getUserItems 的 reloadUserItems 门相异）；
 * URL 以 MainCommand 真身充的为准，write-tests 钉到发帖行为面）。
 * —— setData :86-96（Boolean(data)&&Boolean(data.tabSelected)&&
 * Boolean(tabNav) 三件齐时：tabNav.selectedIndex=data.tabSelected +
 * **手动构建 UIEvent("JerryTabNavigation.TAB_SELECT") data=tabSelected
 * 直调 tabSelect**——JerryTabNavigation 的 selectedIndex setter 不自发
 * 事件（ShopWindow.as 同型先例），tabSelected 0 → 发帖 getUserItems
 * 一单）。
 * —— addedToLayer :159-163（super 后恒发 getUserItems()——不分页签）。
 * —— getStringWidth :75-84（LipiUtil.getTextLangth+param3*2、下限
 * param2——与 WarehouseWindow 同型公式；eval 无字体渲染 getTextLangth
 * 实测返 4（ShopWindowTest probe 实证），4+10*2=24 < 55 被钳）。
 *
 * 驱动说明：ctor 空（super 即返），测试经 Type.createEmptyInstance 跳
 * 过后按需注入 tabNav 假件（selectedIndex 写位可读——真
 * JerryTabNavigation eval 可构造则直用，probe 先行；不行则
 * Type.createEmptyInstance 裸实例）+ win._data 直写。发帖观测
 * RecordingRequest；reloadUserItems/reloadUserHunter 门在 setup 显式
 * 锚 true（MainData 初始缺省真——前序测试可能翻转）。
 */
@:access(mc.view.main.window.diy.DiyWindow)
@:access(mc.view.common.BaseWindow)
class DiyWindowTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		var md = MData.getInstance().mainData;
		md.reloadUserItems = true;
	}

	function teardown() {
		env.restoreRecorder();
	}

	function makeWindow():DiyWindow {
		return cast Type.createEmptyInstance(DiyWindow);
	}

	// tabNav 真构造链驱动（changed for #90 write-tests 修正——implement
	// round 1 驳回点「真空 JerryTabNavigation」）：原驱动用
	// Type.createEmptyInstance(JerryTabNavigation)——字段初始化器未跑，
	// menu/tabContainer 皆 null，`selectedIndex =` 写进 setter 即崩在
	// 底座库内脏（JerryTabNavigation.hx:174 menu null 引用），崩溃点不在
	// 被测代码、实现侧无法守卫（生产真 ctor 恒建两子件——
	// JerryTabNavigation.hx:36-42）。改走真构造链：`new JerryTabNavigation()`
	// + addItem 两页签（生产 addTab 即此形态）——容器内 probe 实证 eval
	// 可全程跑通（ctor/addItemx2/selectedIndex 写读回 1 全绿）；写位本身
	// 不是钉点（selectedIndex setter 不自发事件——手动补发才是），写进
	// 后 tabSelect 被直调即出帖
	function makeTabNav():com.minutes.ui.control.JerryTabNavigation {
		var nav = new com.minutes.ui.control.JerryTabNavigation();
		nav.addItem("装饰", new openfl.display.Sprite());
		nav.addItem("看守员", new openfl.display.Sprite());
		return nav;
	}

	function tabEvent(idx:Int):UIEvent {
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = idx;
		return e;
	}

	// tabSelect 页签 0（:117-119）：data==0 → getUserItems →
	// cgi_get_useritem（MainCommand.as:4452 前后 postRequest2）
	public function test_tabSelect_zero_posts_useritem() {
		var win = makeWindow();
		win.tabSelect(tabEvent(0));
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_get_useritem") >= 0);
	}

	// tabSelect 页签 1（:120-123）：data==1 → getUserHunters →
	// cgi_get_userguard
	public function test_tabSelect_one_posts_userguard() {
		var win = makeWindow();
		win.tabSelect(tabEvent(1));
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_get_userguard") >= 0);
	}

	// addedToLayer 恒发 getUserItems（:161-162）：不分页签——首单一单
	public function test_addedToLayer_posts_useritem() {
		var win = makeWindow();
		win.addedToLayer();
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_get_useritem") >= 0);
	}

	// setData tabSelected 补发（:88-94）：data={tabSelected:1} → selectedIndex
	// 写位 + 手动事件驱动 tabSelect → 发 getUserHunters——手动补发是核心
	// 钉点（selectedIndex setter 不自发事件，缺补发则不派单）
	public function test_setData_tabSelected_fires_tabSelect() {
		var win = makeWindow();
		win.tabNav = makeTabNav();
		win._data = {tabSelected: 1};
		win.setData();
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_get_userguard") >= 0);
	}

	// setData 无 tabSelected 不派单（:88 三件齐判）：data={} → 零帖
	public function test_setData_no_tabSelected_silent() {
		var win = makeWindow();
		win.tabNav = makeTabNav();
		win._data = {};
		win.setData();
		Assert.equals(0, env.rec.postCount);
	}

	// getStringWidth 钳下限（:77-82）：eval 返 4+10*2=24 < 55 → 55
	public function test_getStringWidth_clamps_min() {
		var win = makeWindow();
		Assert.equals(55, win.getStringWidth("装饰"));
	}

	// getStringWidth 不钳（:77-82）：param2=10 → 24
	public function test_getStringWidth_above_min_returns_padded() {
		var win = makeWindow();
		Assert.equals(24, win.getStringWidth("看守员", 10));
	}
}
