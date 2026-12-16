package wild.com.tools;

import utest.Assert;
import wild.com.shell.command.CmdAPI;

/**
 * DataTools 纯逻辑（issue #247 write-tests，对 stub 失败）。出处逐条在
 * 用例注释：legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Tools/
 * DataTools.as（行号按 FFDec 导出文件）。
 * 实例用 `new DataTools()` 直造（ctor :52-55 原文全文 super(param1)）。
 */
class DataToolsTest {
	public function new() {}

	// DataTools.as:127-133 set canReleaseNum：存值 + 经 CmdAPI 单例派发
	// EvtAPI("canReleaseNum")、data={value:param1}——宿主事件桥（CmdSetup.
	// as:199 `++DataTools.getInstance().canReleaseNum` 的生产消费链，
	// spec/modules/wild-shell-ui.json「放养槽/士气经验/可放生数事件总线」）
	public function test_canreleasenum_dispatches_evtapi_on_cmdapi() {
		var capturedType:String = null;
		var capturedValue:Dynamic = null;
		var listener:Dynamic = null;
		listener = function(evt:EvtAPI) {
			capturedType = evt.type;
			capturedValue = evt.data;
		};
		CmdAPI.getInstance().addEventListener("canReleaseNum", listener);
		var dt = new DataTools();
		dt.canReleaseNum = 3;
		CmdAPI.getInstance().removeEventListener("canReleaseNum", listener);
		Assert.equals("canReleaseNum", capturedType, ":130 事件类型串");
		Assert.notNull(capturedValue, ":131 data 载荷");
		Assert.equals(3, capturedValue.value, ":131 data={value:param1}");
		Assert.equals(3, dt.canReleaseNum, ":128 存值可读回");
	}

	// DataTools.as:16-34 常量与静态声明表（本条对 stub 即绿——声明形状
	// 钉板；STATUS 七态与 DataShell.as:34 逐字同表）
	public function test_constants_and_static_declarations() {
		Assert.equals("maxslotid", DataTools.SLOTID); // :16
		Assert.equals("slot_error", DataTools.SLOT_ERROR); // :18
		Assert.equals("sloting", DataTools.SLOTING); // :20
		Assert.equals("get_slot", DataTools.GET_SLOT); // :22
		Assert.equals("get_moralexp", DataTools.GET_MORALEXP); // :24
		Assert.equals("get_wildanimals", DataTools.GET_WILDANIMALS); // :28
		Assert.equals(7, DataTools.STATUS.length); // :26
		Assert.equals("可放养", DataTools.STATUS[1]);
		Assert.equals("可捐赠", DataTools.STATUS[5]);
		Assert.equals(3, DataTools.MaxSlot); // :30
		Assert.equals(0, DataTools.SelectedSlot); // :34
	}
}
