package mc.view.main.window.shop;

import com.minutes.ui.core.UIEvent;
import mc.model.MData;
import mc.view.main.window.shop.ShopSeedTile;
import mc.view.main.window.shop.ShopWindow;
import openfl.events.Event;
import support.McCommandEnv;
import utest.Assert;

/**
 * 测试专用 dataList 捕获瓦。Type.createEmptyInstance 跳过 ShopSeedTile 的
 * 素材/HBox ctor；override 只记录 seedInfo 过滤结果，不进入 LipiTile2/
 * CropItem 显示装配面。这样 implement 充真身后本测试仍是纯逻辑测试，
 * 不依赖素材或瓦件 ctor。
 */
class CapturingSeedTile extends ShopSeedTile {
	public var capturedDataList:Array<Dynamic>;

	override private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.capturedDataList = param1;
		return param1;
	}
}

/**
 * mc.view.main.window.shop.ShopWindow 纯逻辑（issue #89 write-tests，对
 * stub 失败）：牧场商店主窗的页签派单与幼仔过滤排序。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopWindow.as
 * —— tabSelect :288-320（param1.data==0 → mainCommand.getSeedInfo
 * （cgi_get_animals，MainCommand.as:672-678 postRequest2）；==1 →
 * `OpenControl.open("tool") || true` ——||true 原版死代码，恒走
 * getToolsInfo（cgi_get_food，MainCommand.as:1244-1251）；==2 →
 * tinTile 非空 tinCommand.getTinsInfo（cgi_get_toollist，
 * TinItemCommand.as:46-58）否则 getDiyInfo；==3 → getDiyInfo）；
 * seedInfo :366-415（按 mainData.seedType 四路过滤 seedInfo：
 * vipAnimal——hasOwnProperty("isvip") && isvip.toString()=="1"（:380-382，
 * **字符串相等**——isvip 数值 1 的 toString() 也是 "1"，两边都进；
 * 是 "01" 不进）；
 * limitSales——hasOwnProperty("cType")&&cType==6 &&
 * hasOwnProperty("deadline")&&deadline>0（:384-390），末尾
 * sortOn("deadline", DESCENDING|NUMERIC)（:409-412）；
 * normal——(无 isvip 或 isvip!=1) && (无 cType 或 cType!=6) && cType!=4
 * （:392-400）；
 * 其余 seedType——同上前两条件 && cType==4（:401-405））；
 * getStringWidth :146-155（LipiUtil.getTextLangth(param1)+param3*2，
 * 不足 param2(55) floor 到 param2）。
 *
 * 驱动说明：ctor 只读 titleIMG/尺寸 eval 可跑（probe 实证）；seedInfo 写
 * cropTile.dataList——ShopSeedTile.dataList 真身是素材瓦装配（stub），
 * 测试经 @:access 注入 dataList 只存不装的**假 tile**（Type.createEmptyInstance
 * 跳过 ctor + 直接写私有字段不可行——dataList 是 get/set 属性；故改为注入
 * 后从同一属性读回验证——见 makeWindow 注释）。tabSelect 的派单经
 * McCommandEnv 的 RecordingRequest 截获（getSeedInfo/getToolsInfo/
 * getTinsInfo 都是 #88 已充真身的命令层，发帖即出 mod 串）。
 *
 * changed for #89（attempt 2 新写）：seedInfo 经 mainData.seedInfo setter
 * 喂数组——seedInfo 是 MainData 的 public get/set（#87 充真身，
 * MainData.as seedInfo 存取派发 SEED_INFO 事件，写入不依赖素材）。
 * changed for #89（attempt 3，review 驳回点）：driveSeedInfo 补注
 * win.mainData——legacy 只在 init()（ShopWindow.as:82）赋 this.mainData，
 * 测试不走 init 而 seedInfo 首行即读它，漏注则忠实实现 Null Access。
 */
@:access(mc.view.main.window.shop.ShopWindow)
@:access(mc.view.common.BaseWindow)
@:access(mc.control.TinItemCommand)
@:access(mc.model.MainData)
class ShopWindowTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		clearDiyInfo();
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		clearDiyInfo();
	}

	// getDiyInfo 的 `diyInfo != null` 早退闸（MainCommand.hx:2635-2637）：
	// diyInfo setter 一旦有值就再也不发 cgi_get_items——单例跨用例共享，
	// 本测试与 MainCommandTest 的应答驱动都可能置位，setup/teardown 清闸。
	// _diyInfo 是 private 字段（MainData.hx 对照 MainData.as:694-700 的
	// diyInfo 存取），经 @:access 直写 null
	function clearDiyInfo():Void {
		MData.getInstance().mainData._diyInfo = null;
	}

	// TinItemCommand.m_pending 闸复位（TinItemCommand.as:18）——
	// TinItemCommandTest 同款手法（见其 setup 注释）
	function resetTinPending():Void {
		mc.control.Command.getInstance().tinCommand.m_pending = false;
	}

	function makeWindow():ShopWindow {
		return new ShopWindow();
	}

	function seedEvent():Event {
		return new Event("seedInfo");
	}

	// 驱动 seedInfo：把数组喂进 mainData.seedInfo、seedType 置位后直调私
	// 有 seedInfo(null)，再从注入的 cropTile.dataList 读回过滤结果。
	// win.mainData 手动补注：legacy 里 this.mainData 只在 init() 赋
	// （ShopWindow.as:82，取 MData 单例），init 属素材装配面测试不走；
	// seedInfo 首行即读 this.mainData.seedInfo（:366），不补注忠实实现
	// Null Access（attempt-3 review 驳回点）。
	// cropTile 注入 Type.createEmptyInstance 空壳——dataList 属性 stub 期
	// 掷 not implemented，本用例在 write-tests 阶段恒失败（规则满足）；
	// implement 充真身后，seedInfo 过滤表是本测试的钉面。
	function driveSeedInfo(win:ShopWindow, seedType:String, seeds:Array<Dynamic>):Array<Dynamic> {
		var md = MData.getInstance().mainData;
		win.mainData = md;
		md.seedType = seedType;
		md.seedInfo = seeds;
		var tile:CapturingSeedTile = cast Type.createEmptyInstance(CapturingSeedTile);
		win.cropTile = tile;
		win.seedInfo(null);
		return tile.capturedDataList;
	}

	// tabSelect 页签 0（ShopWindow.as:293-295）：派 getSeedInfo →
	// cgi_get_animals（MainCommand.as:678 postRequest2——Recorder 只记
	// postRequest 不记 postRequest2？——不，FRequest.postRequest2 同走
	// HTTPRequest.postRequest 出网（FRequest.as:149 统一出口），Recorder
	// 截获在 HTTPRequest 层，两壳都落）
	public function test_tabSelect_zero_posts_cgi_get_animals() {
		var win = makeWindow();
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = 0;
		win.tabSelect(e);
		Assert.equals("cgi_get_animals", env.rec.postedUrl);
	}

	// tabSelect 页签 1（:296-304）：`OpenControl.open("tool") || true`
	// ——||true 原版死代码照译，**恒**走 getToolsInfo → cgi_get_food
	// （OpenControl 无论开不开 tool 都不影响；fixture mc-ini.xml 的
	// openControl 无 "tool" 项，open() 返 false 也拦不住）
	public function test_tabSelect_one_posts_cgi_get_food() {
		var win = makeWindow();
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = 1;
		win.tabSelect(e);
		Assert.equals("cgi_get_food", env.rec.postedUrl);
	}

	// tabSelect 页签 2、tinTile 非空（:305-311）：tinCommand.getTinsInfo
	// → cgi_get_toollist（TinItemCommand.as:56 postRequest2）。
	// m_pending 闸复位：getTinsInfo 发帖后置 true、应答才复位（:43-57），
	// TinItemCommandTest 的顺序残闸会吞掉首发——#88 测试同款复位手法
	public function test_tabSelect_two_with_tintile_posts_cgi_get_toollist() {
		resetTinPending();
		var win = makeWindow();
		win.tinTile = cast Type.createEmptyInstance(mc.view.main.window.shop.ShopTinTile);
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = 2;
		win.tabSelect(e);
		Assert.equals("cgi_get_toollist", env.rec.postedUrl);
	}

	// tabSelect 页签 2、tinTile 为 null（:305-311 else 分支）：落
	// getDiyInfo → cgi_get_items（MainCommand.hx:2634-2641 postRequest2）。
	// getDiyInfo 有 `diyInfo != null` 早退闸——前置用例若已拉过 diyInfo
	// 会吞掉发帖，setup 清闸
	public function test_tabSelect_two_without_tintile_posts_diy_items() {
		clearDiyInfo();
		var win = makeWindow();
		// tinTile 缺省 null——ctor 不造（造在 init/addTab 素材面）
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = 2;
		win.tabSelect(e);
		Assert.equals("cgi_get_items", env.rec.postedUrl);
	}

	// tabSelect 页签 3（:312-316）：getDiyInfo → cgi_get_items
	public function test_tabSelect_three_posts_diy_items() {
		clearDiyInfo();
		var win = makeWindow();
		var e = new UIEvent("JerryTabNavigation.TAB_SELECT");
		e.data = 3;
		win.tabSelect(e);
		Assert.equals("cgi_get_items", env.rec.postedUrl);
	}

	// seedInfo vipAnimal 过滤（:380-382）：只留 isvip.toString()=="1"——
	// 数值 1 与字符串 "1" 的 toString 都是 "1" 都进；isvip 0/"0"/缺位不进
	public function test_seedInfo_vipAnimal_filters_isvip1() {
		var win = makeWindow();
		var got = driveSeedInfo(win, "vipAnimal", [
			{cId: "1001", isvip: 1},
			{cId: "1002", isvip: "1"},
			{cId: "1003", isvip: 0},
			{cId: "1004"},
			{cId: "1005", isvip: "0"}
		]);
		Assert.equals(2, got.length);
		Assert.equals("1001", Reflect.field(got[0], "cId"));
		Assert.equals("1002", Reflect.field(got[1], "cId"));
	}

	// seedInfo limitSales 过滤+排序（:384-390/:409-412）：cType==6 &&
	// deadline>0 才进，按 deadline NUMERIC DESCENDING——deadline 0/缺位/
	// cType 非 6 不进；降序钉死（3,1,2 → 3,2,1）
	public function test_seedInfo_limitSales_filters_and_sorts_desc() {
		var win = makeWindow();
		var got = driveSeedInfo(win, "limitSales", [
			{cId: "1107", cType: 6, deadline: 1},
			{cId: "1108", cType: 6, deadline: 3},
			{cId: "1109", cType: 6, deadline: 2},
			{cId: "1110", cType: 6, deadline: 0},
			{cId: "1001", cType: 1, deadline: 5},
			{cId: "1111", deadline: 9}
		]);
		Assert.equals(3, got.length);
		Assert.equals("1108", Reflect.field(got[0], "cId"));
		Assert.equals("1109", Reflect.field(got[1], "cId"));
		Assert.equals("1107", Reflect.field(got[2], "cId"));
	}

	// seedInfo normal 过滤（:392-400）：非 vip、非 cType6、非 cType4——
	// cType 4 是餐厅/加工类（归 restaurant 路）不进 normal
	public function test_seedInfo_normal_excludes_vip_limit_ctype4() {
		var win = makeWindow();
		var got = driveSeedInfo(win, "normal", [
			{cId: "1001", cType: 1},
			{cId: "1002"},
			{cId: "1003", cType: 4},
			{cId: "1004", cType: 6, deadline: 3},
			{cId: "1005", isvip: 1, cType: 1},
			{cId: "1006", cType: 0}
		]);
		Assert.equals(3, got.length);
		Assert.equals("1001", Reflect.field(got[0], "cId"));
		Assert.equals("1002", Reflect.field(got[1], "cId"));
		Assert.equals("1006", Reflect.field(got[2], "cId"));
	}

	// seedInfo 其余 seedType（restaurant 路，:401-405）：非 vip 非 cType6
	// 且 cType==4 才进——normal 的 cType!=4 恰好互补
	public function test_seedInfo_other_type_keeps_only_ctype4() {
		var win = makeWindow();
		var got = driveSeedInfo(win, "restaurant", [
			{cId: "1001", cType: 1},
			{cId: "1003", cType: 4},
			{cId: "1004", cType: 6, deadline: 3},
			{cId: "1005", isvip: 1, cType: 4}
		]);
		Assert.equals(1, got.length);
		Assert.equals("1003", Reflect.field(got[0], "cId"));
	}

	// getStringWidth（:146-155）：宽 = getTextLangth + param3*2，floor param2。
	// eval 无字体渲染——getTextLangth 实测返 4（probe 实证，空串与 "幼仔"
	// 同值：TextField.width 的 eval 平台底座），4+10*2=24 < 55 → 55
	public function test_getStringWidth_floors_to_min_width() {
		var win = makeWindow();
		Assert.equals(55, win.getStringWidth("幼仔"));
	}

	// getStringWidth 自定义下限（:146-155）：param2=10 时 24 > 10 → 24
	public function test_getStringWidth_above_min_returns_padded() {
		var win = makeWindow();
		Assert.equals(24, win.getStringWidth("幼仔", 10));
	}
}
