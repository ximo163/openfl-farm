package mc.view.main.window.shop;

import mc.control.Command;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.view.main.window.shop.PreviewBackWindow;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.shop.PreviewBackWindow 纯逻辑（issue #89 write-tests，
 * 对 stub 失败）：取消预览小窗的三段关闭链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/PreviewBackWindow.as:39-54
 * —— closeHandler：super.closeHandler()（BaseWindow.as:50-61 派
 * WindowEvent.CLOSE 且 window=this）→ ViewControl.dispatchEvent(new
 * ViewEvent("showWindow")) → mainCommand.preview(null)；backShop 与
 * confirmButtonClick 都只是调 closeHandler。
 * preview(null) 出处 MainCommand.as:3729-3743（原文行号按反编译文件函数体：
 * param1==null 时把 mainData.items["1"].id 恢复为此前 preview(item) 保存的
 * _itemId 并重写 items）。
 *
 * 驱动说明：先 preview({itemId:123}) 让命令层保存原 id99 并把预览 id 改
 * 为123，再调被测关闭链，断言 CLOSE+showWindow+id恢复99。无显示渲染、
 * 无网络、无时间依赖。
 *
 * changed for #89（attempt 3，review 驳回点）：plainEvents 断言由
 * Assert.equals(数组) 改为长度+元素逐项——utest 的 equals 即 ==，数组按
 * 引用比较恒 false；CLOSE 携带窗口的同一性由 Assert.same（会深递归
 * openfl 显示对象内部状态，恒 mismatch）改为 Assert.equals 引用相等。
 */
@:access(mc.view.main.window.shop.PreviewBackWindow)
class PreviewBackWindowTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl(["showWindow"]);
		MaterialFakes.install();
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		MaterialFakes.reset();
	}

	function arrangePreviewedItem():Void {
		MData.getInstance().mainData.items = {"1": {id: 99}};
		Command.getInstance().mainCommand.preview({itemId: 123});
		Assert.equals(123, Reflect.field(Reflect.field(MData.getInstance().mainData.items, "1"), "id"));
	}

	function assertCloseChain():Void {
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(WindowEvent.CLOSE, env.windowEvents[0].kind);
		Assert.isTrue(Std.isOfType(env.windowEvents[0].win, PreviewBackWindow));
		// 数组不能 Assert.equals（equals 即 ==，按引用比较）——长度+元素逐项钉
		Assert.equals(1, env.plainEvents.length);
		Assert.equals("showWindow", env.plainEvents[0]);
		Assert.equals(99, Reflect.field(Reflect.field(MData.getInstance().mainData.items, "1"), "id"));
		Assert.equals(0, env.rec.postCount);
	}

	function resetCaptured():Void {
		env.windowEvents = [];
		env.plainEvents = [];
	}

	// closeHandler 三段链（PreviewBackWindow.as:39-44）：CLOSE 先于
	// showWindow；preview(null) 恢复 items[1].id。eval 捕获数组自身即顺序。
	// 末行钉 CLOSE 事件携带的 window 就是本实例：引用相等（Assert.same 会
	// 深递归 openfl 显示对象内部状态，不可用）
	public function test_closeHandler_closes_shows_and_restores_preview_item() {
		arrangePreviewedItem();
		var win = new PreviewBackWindow();
		win.closeHandler();
		assertCloseChain();
		Assert.equals(win, env.windowEvents[0].win);
	}

	// confirmButtonClick（:51-54）：只是 closeHandler，同链完整发生
	public function test_confirmButtonClick_delegates_close_chain() {
		arrangePreviewedItem();
		resetCaptured();
		new PreviewBackWindow().confirmButtonClick();
		assertCloseChain();
	}

	// backShop（:46-49）：同样只是 closeHandler，不另行发帖或开商店窗
	public function test_backShop_delegates_close_chain() {
		arrangePreviewedItem();
		resetCaptured();
		new PreviewBackWindow().backShop();
		assertCloseChain();
	}
}
