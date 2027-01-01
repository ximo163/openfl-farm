package com.qzone.corelib.js;

import com.qzone.corelib.js.JSProxy;
import utest.Assert;

/**
 * com.qzone.corelib.js.JSProxy 缺方法的宿主不可用分支纯逻辑（issue #512
 * write-tests，对 stub 失败）。JS 出口统一走 shim.QQOutlets（available
 * 恒 false——独立部署无宿主，spec/deviations.json no-qzone-jsapi，与
 * src/com/qzone/corelib/js/JSProxy.hx 已在位 10 方法同一决策族），所以
 * 可测的行为面是：
 *  1. 宿主不可用的兜底返回值（available==false 支，逐字 JSProxy.as 行号）；
 *  2. 不依赖宿主的纯拼接/换算逻辑——getUserPortraitUrl 的数字 uin 分片
 *     公式与 campus 支的尺寸档位。
 * 真实时间不进测试：getSevTime/setSevTime（JSProxy.as:156/:186，墙钟
 * 依赖）不在本类断言。
 *
 * 期望值出处：legacy/decompiled/mcloader_v_53/scripts/com/qzone/corelib/js/
 * JSProxy.as（行号标在各测试注释）；getUserPortraitUrl 经 ABC 字节码复核
 * FFDec 忠实（issue #512 write-tests 一次性探针，format 3.7.0 tools/
 * DumpAbcMethod.hx 同款 retarget——返回串的拼件与 switch 档位逐 op 对上，
 * _loc3_ 计算后不用是原文死代码）。
 */
class JSProxyTest {
	public function new() {}

	// ===== 宿主不可用兜底（available==false 支）=====

	// JSProxy.as:101-108（get isQzone——宿主 eval "SwfAppLib.platform.
	// isQzone"，available=false → false）
	public function test_isQzone_false_without_host() {
		Assert.isFalse(JSProxy.isQzone);
	}

	// JSProxy.as:208-220（checkLogin——available=false 时 _loc1_ 保持
	// 初值 0：`return int(_loc1_) || int(DEFAULT_DEBUG_QQ)`，0||NaN 的
	// AS3 || 取右操作数 → int(NaN)==0（AS3 int() 对 NaN 得 0；
	// DEFAULT_DEBUG_QQ :10 声明未初始化 → NaN）→ 0）
	public function test_checkLogin_returns_zero_without_host() {
		Assert.equals(0, JSProxy.checkLogin());
	}

	// JSProxy.as:203-206（getLoginUin——checkLogin().toString()）
	public function test_getLoginUin_returns_zero_string_without_host() {
		Assert.equals("0", JSProxy.getLoginUin());
	}

	// JSProxy.as:169-184（getSex——`if(!ExternalInterface.available)
	// return 1`（:172-174）：available=false 直返 1，走不到 try/catch 的
	// 0 支）
	public function test_getSex_returns_one_without_host() {
		Assert.equals(1, JSProxy.getSex());
	}

	// JSProxy.as:222-229/:231-238/:352-359/:312-315（取值型四件+getSKey
	// ——available=false 各返 ""；getSKey 是 getCookie("skey") 的转发）
	public function test_string_getters_return_empty_without_host() {
		Assert.equals("", JSProxy.getCookie("skey"));
		Assert.equals("", JSProxy.getAppParams());
		Assert.equals("", JSProxy.getParameter("p"));
		Assert.equals("", JSProxy.getSKey());
	}

	// JSProxy.as:374-381（getParams——available=false 落穿返 **null**：
	// 与其他取值型的 "" 不对称，原文如此）
	public function test_getParams_returns_null_without_host() {
		Assert.isNull(JSProxy.getParams());
	}

	// JSProxy.as:278-282（isFull——无 available 守卫原文直调
	// ExternalInterface.call("C.isFull")；无宿主时该调用得 null，
	// Boolean(null)==false。trace 行无语义）
	public function test_isFull_returns_false_without_host() {
		Assert.isFalse(JSProxy.isFull());
	}

	// JSProxy.as:317-324（getOnLineTime——available=false → 0）
	public function test_getOnLineTime_returns_zero_without_host() {
		Assert.equals(0, JSProxy.getOnLineTime());
	}

	// JSProxy.as:119-125/:148-154/:161-167/:240-247/:366-372/:344-350
	// （void 六件——available=false 时整体不执行：不掷错、无观测面）
	public function test_void_methods_are_noop_without_host() {
		JSProxy.inviteFriend();
		JSProxy.flashInit();
		JSProxy.switchToFarm();
		JSProxy.selectFriend(function() {});
		JSProxy.goBack();
		JSProxy.setCookie("k", "v", "d", "p", 0);
		Assert.pass();
	}

	// ===== getUserPortraitUrl 纯拼接逻辑（JSProxy.as:249-267/:284-310）=====

	// JSProxy.as:253-258 数字 uin 分片支：!isNaN(Number(param1)) 且
	// param1 != getLoginUin()（无宿主恒 "0"，见上）→ 首支命中。
	// `_loc3_ = parseInt(param1,10) % 4 + 1`（:255），返回
	// ""+_loc3_+".store.qq.com/qzone/"+param1+"/"+param1+"/"+param2（:256——
	// 返回串无协议头/host 前缀是原文死代码形态，ABC 复核忠实，见类头）。
	// 分片取模表驱动（uin%4+1 全四档）：
	public function test_getUserPortraitUrl_numeric_uin_shards_by_mod4() {
		// 10000 % 4 = 0 → 片 1
		Assert.equals("1.store.qq.com/qzone/10000/10000/30", JSProxy.getUserPortraitUrl("10000"));
		// 10001 % 4 = 1 → 片 2
		Assert.equals("2.store.qq.com/qzone/10001/10001/30", JSProxy.getUserPortraitUrl("10001"));
		// 10002 % 4 = 2 → 片 3
		Assert.equals("3.store.qq.com/qzone/10002/10002/50", JSProxy.getUserPortraitUrl("10002", 50));
		// 10003 % 4 = 3 → 片 4
		Assert.equals("4.store.qq.com/qzone/10003/10003/100", JSProxy.getUserPortraitUrl("10003", 100));
	}

	// JSProxy.as:259-266：param1 == getLoginUin()（恒 "0"）——数字支首条
	// 件 `param1 != getLoginUin()` 为假、第二条件要 isQzone 真（宿主不可
	// 用恒 false）→ 落到 :259 支：available=false → return ""（:264）
	public function test_getUserPortraitUrl_login_uin_zero_returns_empty() {
		Assert.equals("", JSProxy.getUserPortraitUrl("0"));
	}

	// JSProxy.as:267 → :284-310 campus 支：非数字 uin 落 getUserPortraitOnCampus。
	// `:296 if(param1)` 空串为假 → ""；非空串拼 param1+档位后缀——switch
	// （:298-308）：SIZE_30/SIZE_50 → 2，SIZE_100/default → 0（_loc3_
	// 的 charCodeAt%10 计算后不用是原文死代码，见类头）
	public function test_getUserPortraitUrl_campus_branch_size_suffix() {
		Assert.equals("abc2", JSProxy.getUserPortraitUrl("abc", 30));
		Assert.equals("abc2", JSProxy.getUserPortraitUrl("abc", 50));
		Assert.equals("abc0", JSProxy.getUserPortraitUrl("abc", 100));
		// 默认尺寸 param2=30（JSProxy.as:249 签名默认参）→ 同 30 档后缀 2
		Assert.equals("abc2", JSProxy.getUserPortraitUrl("abc"));
	}
}
