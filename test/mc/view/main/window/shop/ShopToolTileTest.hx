package mc.view.main.window.shop;

import mc.view.ViewEvent;
import mc.view.main.window.shop.ShopToolWindow;
import mc.view.main.windowControl.WindowClassLib;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopToolTile 纯逻辑（issue #89 write-tests，对
 * stub 失败）：「食物」页签瓦件容器的子件点击开窗派发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopToolTile.as
 * —— tileChildClick :51-59（register "ShopToolWindow" + WindowEvent.OPEN
 * windowName="ShopToolWindow"、windowArgument=param1.data 经 ViewControl
 * 派发；:53 死本地 `_loc2_` 是原版冗余，忠实翻译噪音不进钉面）。
 *
 * 覆盖面说明：本类是全家族最薄——set dataList（:35-39）=tile.dataList
 * 透传+resetSize、errText/loadingVisible 全落 dataLoading 素材面
 *（DataLoading ctor 拉 MaterialLib.getMaterial("DataLoading")，空实例
 * NPE，write-tests 无假面）——均不可纯逻辑驱动，唯 tileChildClick 可钉。
 *
 * 驱动说明：ctor 依赖 LipiTile2（eval 撞 #2024，lesson #87）——
 * Type.createEmptyInstance 跳过；tileChildClick 不触 tile/dataLoading，
 * 空实例直调安全。
 */
@:access(mc.view.main.window.shop.ShopToolTile)
class ShopToolTileTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
	}

	// tileChildClick（:51-59）：注册 ShopToolWindow + OPEN 派发，
	// windowArgument 即 param1.data 本体
	public function test_tileChildClick_registers_and_opens_tool_window() {
		var t:ShopToolTile = cast Type.createEmptyInstance(ShopToolTile);
		var payload = {tId: 1, tName: "牧草"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = payload;
		t.tileChildClick(e);
		Assert.equals(ShopToolWindow, WindowClassLib.getClass("ShopToolWindow"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.equals("ShopToolWindow", env.windowEvents[0].name);
		Assert.same(payload, env.windowEvents[0].arg);
	}
}
