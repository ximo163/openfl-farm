package mc.view.main.window.warehouse;

import com.minutes.ui.core.UIEvent;
import mc.view.main.window.warehouse.WarehouseWindow;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.WarehouseWindow 纯逻辑（issue #90 write-tests，
 * 对 stub 失败）：仓库主窗的页签分派、首开命令序列与页签宽公式。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseWindow.as
 * —— tabSelect :222-236（param1.data 0 → mainCommand.getUserCrop()、
 * 1 → getUserCub()、2 → getUserMaterial()——三命互斥，无 default 支）；
 * addedToLayer :66-75（super 后恒发 getUserCrop()；_firstOpen 仍 true
 * 时**不**发 getUserMaterial——首开后翻转 false，第二次起才补发；
 * _firstOpen 初值 true 出处 :32）；
 * getStringWidth :196-205（LipiUtil.getTextLangth(param1)+param3*2，
 * 小于 param2 时钳到 param2——eval 无字体渲染，getTextLangth 实测返
 * 4（ShopWindowTest 同款 probe 实证），4+10*2=24 恒小于缺省 55 被钳；
 * param2 自定义小时可测 padding 面）；
 * 命令发帖出处 MainCommand.as——getUserCrop :1359-1371（reloadUserCrop
 * true 时 postRequest2 "cgi_get_repertory?target=animal"）、getUserCub
 * :601-613（reloadUserSeed true 时 postRequest2 "cgi_get_package"）、
 * getUserMaterial :1499-1513（reloadUserMaterial true 时 postRequest2
 * ""+version+"cgi_farm_getusercrop"）。
 *
 * 驱动说明：窗构造即 stub（ctor 掷 not implemented 前的显示装配面）——
 * 测试经 Type.createEmptyInstance 跳过 ctor，按需注入私有位后直调被测
 * 方法。命令观测走 McCommandEnv 的 RecordingRequest——reloadUserCrop/
 * reloadUserSeed/reloadUserMaterial 三静态位在 setup 显式置 true 保
 * 发帖路（缺省 true 出处 MainData.hx:160/166/191 初始值，但前序测试
 * 可能已翻转，逐用例显式锚定）。getUserCub 有 farmData.userSeed 缓存闸
 * ——reloadUserSeed=true 恒进发帖支。
 * 隔离：MData/FarmData 单例位 setup 重锚、teardown 复位。
 */
@:access(mc.view.main.window.warehouse.WarehouseWindow)
class WarehouseWindowTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		var md = mc.model.MData.getInstance().mainData;
		md.reloadUserCrop = true;
		md.reloadUserMaterial = true;
		mc.model.MData.getInstance().farmData.reloadUserSeed = true;
	}

	function teardown() {
		env.restoreRecorder();
	}

	function makeWindow():WarehouseWindow {
		var win:WarehouseWindow = cast Type.createEmptyInstance(WarehouseWindow);
		win._firstOpen = true;
		return win;
	}

	function tabEvent(idx:Int):UIEvent {
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = idx;
		return e;
	}

	// tabSelect 页签 0（:224-226）：data==0 → getUserCrop →
	// cgi_get_repertory?target=animal（MainCommand.as:1365 postRequest2）
	public function test_tabSelect_zero_posts_crop() {
		var win = makeWindow();
		win.tabSelect(tabEvent(0));
		Assert.equals("cgi_get_repertory?target=animal", env.rec.postedUrl);
	}

	// tabSelect 页签 1（:228-230）：data==1 → getUserCub → cgi_get_package
	// （MainCommand.as:606 postRequest2）
	public function test_tabSelect_one_posts_package() {
		var win = makeWindow();
		win.tabSelect(tabEvent(1));
		Assert.equals("cgi_get_package", env.rec.postedUrl);
	}

	// tabSelect 页签 2（:232-234）：data==2 → getUserMaterial →
	// cgi_farm_getusercrop（MainCommand.as:1507 `""+version+`——version
	// 空串前缀，Version.value 初值 ""）
	public function test_tabSelect_two_posts_material() {
		var win = makeWindow();
		win.tabSelect(tabEvent(2));
		Assert.equals("cgi_farm_getusercrop", env.rec.postedUrl);
	}

	// addedToLayer 首开（:66-75）：_firstOpen=true 时只发 getUserCrop
	// 一单（cgi_get_repertory?target=animal），**不**补 getUserMaterial；
	// 末置 _firstOpen=false
	public function test_addedToLayer_first_open_only_crop() {
		var win = makeWindow();
		win.addedToLayer();
		Assert.equals(1, env.rec.postCount);
		Assert.equals("cgi_get_repertory?target=animal", env.rec.postedUrl);
		Assert.isFalse(win._firstOpen);
	}

	// addedToLayer 二开（:70-73）：_firstOpen=false 后补发 getUserMaterial
	// ——两单齐备（RecordingRequest 只记末单，postedUrl 落 material 串、
	// postCount=2 证 crop+material 双发；次序由 :69-72 行序钉——crop 先
	// material 后，末单即 material）
	public function test_addedToLayer_second_open_adds_material() {
		var win = makeWindow();
		win.addedToLayer();
		env.rec.postCount = 0;
		win.addedToLayer();
		Assert.equals(2, env.rec.postCount);
		Assert.equals("cgi_farm_getusercrop", env.rec.postedUrl);
	}

	// getStringWidth 钳下限（:198-204）：eval 无字体渲染——getTextLangth
	// 实测返 4（ShopWindowTest 同款 probe 实证，空串与任意串同值：
	// TextField.width 的 eval 平台底座），4+10*2=24 < 55 → 钳 55
	public function test_getStringWidth_clamps_min() {
		var win = makeWindow();
		Assert.equals(55, win.getStringWidth("动物产品"));
	}

	// getStringWidth 不钳（:198-204）：param2=10 自定义下限时 24 > 10
	// → 24（padding param3*2=20 逐字出处 :200）
	public function test_getStringWidth_above_min_returns_padded() {
		var win = makeWindow();
		Assert.equals(24, win.getStringWidth("动物产品", 10));
	}
}
