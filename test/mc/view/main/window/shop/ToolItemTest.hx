package mc.view.main.window.shop;

import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.ToolItem 纯逻辑（issue #89 write-tests，对 stub
 * 失败）：「食物」买入窗条目瓦件的事件转发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ToolItem.as
 * —— onClick :58-63（ViewEvent(CHILD_CLICK,true)、.data=data、条目自身
 * dispatch）。
 * —— onOver :72-78（TIP_SHOW、tipType "MouseTip"、tipArgument=data.tName
 * ——注意原文用 `.` 访问不是 `[]`，数据对象该键即 tName）。
 * —— onOut :65-70（TIP_HIDE、tipType "MouseTip"）。
 *
 * 不写用例说明：set data 的 FBPrice 分支（:91-124）每支先构造 MoneyIcon
 * ——MaterialLib 空注册表下 ctor 撞 Error #2007，与 TinItemTest 同因跳过
 * set data 面（末尾 `_material.setContent(type,tId)` 的 MaterialProxy 记录
 * 面在 implement 后可补钉，本轮按 write-tests 家族惯例只钉事件转发）。
 *
 * 驱动说明：同 TinItemTest——直接 new（ctor eval 安全），@:access 直写
 * _data，null 传 MouseEvent；TipEvent 经 ViewControl 监听强类型捕获。
 */
@:access(mc.view.main.window.shop.ToolItem)
@:access(com.minutes.ui.collections.LipiListChild)
class ToolItemTest {
	var env:McCommandEnv;
	var tipEvents:Array<TipEvent>;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		tipEvents = [];
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, onTip);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_HIDE, onTip);
	}

	function teardown() {
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, onTip);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_HIDE, onTip);
		env.restoreRecorder();
	}

	function onTip(e:TipEvent):Void {
		tipEvents.push(e);
	}

	// onClick（:58-63）：CHILD_CLICK 冒泡 + data 本体
	public function test_onClick_dispatches_child_click_with_data() {
		var payload = {tId: 1, tName: "牧草"};
		var item = new ToolItem();
		item._data = payload;
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}

	// onOver（:72-78）：TIP_SHOW + tipArgument 即 tName（无换行拼接，
	// 与 TinItem/CropItem 的双行形态不同——逐字差异点）
	public function test_onOver_shows_tip_with_tname() {
		var item = new ToolItem();
		item._data = {tId: 1, tName: "牧草"};
		item.onOver(null);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_SHOW, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
		Assert.equals("牧草", tipEvents[0].tipArgument);
	}

	// onOut（:65-70）：TIP_HIDE + MouseTip
	public function test_onOut_hides_tip() {
		var item = new ToolItem();
		item._data = {tId: 1, tName: "牧草"};
		item.onOut(null);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_HIDE, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
	}
}
