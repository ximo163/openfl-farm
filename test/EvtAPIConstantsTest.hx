package;

import utest.Assert;

/**
 * EvtAPI 常量逐字核对（issue #247 write-tests——spec「宿主契约编译闭环」
 * 第 3 条：`src/EvtAPI.hx` 已有（牧场批次所建），「与 main3 的 EvtAPI.as
 * 逐常量核对，缺的补在同一份里」。本测试即核对记录：逐常量钉 main3 原文
 * 值，src/EvtAPI.hx 若有缺漏/串值漂移即红；全绿 = 核对通过零改动）。
 * 出处：legacy/decompiled/main3_v_221/scripts/EvtAPI.as:8-26
 * （行号按 FFDec 导出文件）。
 */
class EvtAPIConstantsTest {
	public function new() {}

	public function test_evtapi_constants_match_main3_verbatim() {
		Assert.equals("show_Beast_Pack", EvtAPI.SHOW_BEAST_PACK); // EvtAPI.as:8
		Assert.equals("hide_Beast_Pack", EvtAPI.HIDE_BEAST_PACK); // :10
		Assert.equals("animals_Change", EvtAPI.BEAST_DATA_CHANGE); // :12
		Assert.equals("show_wild_stage", EvtAPI.SHOW_WILD_STAGE); // :14
		Assert.equals("show_farm_stage", EvtAPI.SHOW_FARM_STAGE); // :16
		Assert.equals("reward_change", EvtAPI.REWARD_CHANGE); // :18
		Assert.equals("hunter_change", EvtAPI.HUNTER_CHANGE); // :20
		Assert.equals("host_Change", EvtAPI.HOST_CHANGE); // :22
		Assert.equals("current_user_change", EvtAPI.CURRENT_USER_CHANGE); // :24
		Assert.equals("refreshCrystal", EvtAPI.REFRESH_CRYSTAL); // :26
	}

	// EvtAPI.as:31-43 data 存取面（set/get 纯存取——CmdSetup.as:189-190 的
	// `_loc5_.data = "3"` 生产消费链即此通道）
	public function test_evtapi_data_roundtrip() {
		var evt = new EvtAPI(EvtAPI.REWARD_CHANGE);
		Assert.isNull(evt.data, "未写前 null");
		evt.data = "3";
		Assert.equals("3", evt.data);
		Assert.equals(EvtAPI.REWARD_CHANGE, evt.type);
	}
}
