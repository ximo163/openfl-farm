package mc.view.main.window.shop;

import common.INI;
import mc.model.MData;
import mc.view.ViewEvent;
import mc.view.main.window.shop.ShopDiyWindow;
import mc.view.main.windowControl.WindowClassLib;
import openfl.events.MouseEvent;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopDiyTile 纯逻辑（issue #89 write-tests，对
 * stub 失败）：「装饰」页签瓦件容器的子件点击开窗派发与「查看我的装饰」
 * 开窗链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopDiyTile.as
 * —— tileChildClick :127-134（register "ShopDiyWindow" + WindowEvent.OPEN
 * windowArgument=param1.data 经 ViewControl 派发）。
 * —— openMyDiyWindow :136-144（WControl.openForName("diy",{tabSelected:0})
 * → WindowEvent.OPEN name "diy" 载荷 {tabSelected:0}（WControl.as:33-39）；
 * setTimeout(closeForName,0,"shop") 时间耦合面不钉（haxe.Timer 无句柄
 * 留存，无网络无 sleep 规则排除）；尾段 `!mainData.me → setUser()`——
 * MainData.me 出处 MainData.as:1140-1151：currentUser 为 null 时 me 恒
 * true，测例默认 me=true 故 setUser 不触发、零发帖）。
 *
 * 不钉说明：updateShopDiyTile（:71-101）匹配算法虽纯，但驱动面全堵——
 * tile.numChildren/getChildAt 空实例 NPE，且 ShopDiyItem.data/
 * updateHaveBuyIcon 同为 #89 stub，真身效果跨阶段不可区分（write-tests
 * 与 implement 同掷）——不立用例。set dataList 尾段 setTimeout
 *（resetSize,200）同时间耦合排除。
 *
 * 驱动说明：ctor 依赖 LipiTile2（eval 撞 #2024，lesson #87）——
 * Type.createEmptyInstance 跳过；tileChildClick/openMyDiyWindow 不触
 * tile/dataLoading，空实例直调安全。MouseEvent 参数未被使用，null 直传。
 */
@:access(mc.view.main.window.shop.ShopDiyTile)
class ShopDiyTileTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.getInstance().data = Xml.parse(FIXTURE);
		MData.getInstance().mainData.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
	}

	// tileChildClick（:127-134）：注册 ShopDiyWindow + OPEN 派发，
	// windowArgument 即 param1.data 本体
	public function test_tileChildClick_registers_and_opens_diy_window() {
		var t:ShopDiyTile = cast Type.createEmptyInstance(ShopDiyTile);
		var payload = {itemId: 321, itemName: "喷泉"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = payload;
		t.tileChildClick(e);
		Assert.equals(ShopDiyWindow, WindowClassLib.getClass("ShopDiyWindow"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.equals("ShopDiyWindow", env.windowEvents[0].name);
		Assert.same(payload, env.windowEvents[0].arg);
	}

	// openMyDiyWindow 开窗（:138）：OPEN name "diy"、windowArgument
	// {tabSelected:0}；me=true（currentUser null，MainData.as:1143-1151）
	// 时尾段 setUser 不触发——零发帖
	public function test_openMyDiyWindow_opens_diy_tab_zero() {
		var t:ShopDiyTile = cast Type.createEmptyInstance(ShopDiyTile);
		t.openMyDiyWindow(null);
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.equals("diy", env.windowEvents[0].name);
		Assert.equals(0, Reflect.field(env.windowEvents[0].arg, "tabSelected"));
		Assert.equals(0, env.rec.postCount);
	}
}
