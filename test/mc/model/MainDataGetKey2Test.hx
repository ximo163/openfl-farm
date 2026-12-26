package mc.model;

import com.adobe.crypto.SHA1;
import common.CommonData;
import tools.ServerTimePin;
import utest.Assert;

/**
 * mc.model.MainData.getKey2 的确定性重造（issue #354，write-tests 阶段对
 * tools.ServerTimePin 的 throw stub 失败，implement 原地填充后转绿）。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/model/MainData.as
 * :343-346——`return SHA1.hash(String(CommonData.serverTime))`（PORT-NOTE
 * src/mc/model/MainData.hx:203-207：AS3 String(Number) 与 Std.string(Float)
 * 在整数浮点上同构，eval 实测 "1700000000" 无小数点）。
 *
 * 为什么另立文件：#87 落的 MainDataTest.test_getKey2_sha1_of_server_time
 * 期望值对定点 1700000000 求 SHA1，但 get_serverTime 非零分支随
 * Math.floor(getTimer()/1000) 整秒漂移（src/common/CommonData.hx:163-167）
 * ——setter 与 getter 调用跨整秒边界即红（#328 run 首轮实证
 * sha1('1700000001')、二轮 failures:0 复绿），墙钟竞态 flaky，且传递性
 * 违反「单测不读真实时间」纪律。#354 把 server time 注入成受控值
 * （tools.ServerTimePin——选型「注入面 + 直写静态位 + 纯分支锚 0」的
 * 登记与理由见该类头），本文件钉它两件：
 *   1. getKey2 哈希的是受控值的字符串形（SHA1("0")——受控值恒 0，
 *      get_serverTime 的 _serverTime==0 早退支不触 getTimer，
 *      CommonData.hx:164-165）；
 *   2. 两次调用跨整秒边界不再影响期望——用例内经
 *      ServerTimePin.crossSecondBoundaries 把漂移项等效推过边界再读，
 *      哈希纹丝不动（完成标准「测试自身可证」的机器面）。
 *
 * 本文件头声明（完成标准 2）：本测试不读真实时间——期望值全部为纯字面量
 * /受控值导出，注入面只写静态位，纯分支使 get_serverTime 不触 getTimer；
 * 不碰显示对象、不联网、不 sleep（CLAUDE.md 测试规则）。旧定点 1700000000
 * 锚的取舍（登记）：非零锚下 getter 的 floor(getTimer()/1000) 项随真实
 * 时钟推进，「注入后立刻读」的任何钉法都留着墙钟窗口，确定性不可达，
 * 受控值必须走 0 纯分支；整数浮点串化（无 ".0"）在 0 锚上同样被钉住
 * （SHA1("0") 进期望）。同族非零定点断言留在 FRequestTest（farmTime/
 * pastureKey 锚 1700000000，其类头:32-37 自认「已知 eval 时间面耦合」）
 * ——#354 只收口 MainDataTest 面，FRequestTest 另单跟进。
 *
 * 结构注记（AppHelperTest/GameProxyTest 同款）：utest 在 eval 目标上
 * setup/teardown 抛异常会让 handler 永不完成（整个测试进程死等），
 * 方法体内抛只记 ERROR——所以 save/inject 全部经 arm()/disarm() 放用例
 * 方法体内，不设 setup/teardown；stub 期两用例各自在首行掷 not
 * implemented 即红，implement 充真身后路径照旧。
 */
class MainDataGetKey2Test {
	public function new() {}

	// 布景：保存静态位并注入受控值，返回受控值（stub 期在此掷
	// not implemented——见类头结构注记）
	function arm():Float {
		ServerTimePin.save();
		return ServerTimePin.inject();
	}

	// 收尾：还原保存的静态位（全绿路径的用例末行；红路径未写任何位，
	// 下一用例的 arm() 会重钉）
	function disarm():Void {
		ServerTimePin.restore();
	}

	// getKey2（MainData.as:343-346）= SHA1.hash(String(serverTime))：
	// 受控值注入后 serverTime 恒为注入面返回值。期望值用同库 SHA1.hash
	// 对同一受控值串求值（SHA1 本身有独立测试钉 RFC 向量，
	// test/com/adobe/crypto/SHA1Test.hx——旧 MainDataTest 同款推导）
	public function test_getKey2_hashes_string_of_controlled_server_time() {
		var t = arm();
		// 受控值锚身份：纯分支锚 0（非零锚的结构性不可确定性见类头——
		// 这是「两次调用跨秒边界不再影响期望」的全部根据）
		Assert.equals(0, t);
		// 注入经真实系统可见：getter 此后恒报受控值（纯分支，不触时钟）
		Assert.equals(t, CommonData.serverTime);
		// 关系：getKey2 哈希的是受控值的字符串形
		Assert.equals(SHA1.hash(Std.string(t)), MainData.getKey2());
		// 字面锚：受控值串就是 "0"（Std.string 整数浮点无小数点——
		// MainData.hx:203-205 PORT-NOTE 的 0 锚钉点）
		Assert.equals(SHA1.hash("0"), MainData.getKey2());
		disarm();
	}

	// 完成标准 1 的自证：两次调用跨整秒边界不再影响期望——旧竞态的
	// 形态（setter 与 getter 跨秒边界）在这里被显式走过一遍：漂移项
	// floor(getTimer()/1000)-_clientTime 由注入面等效推进 n 秒，期望
	// 纹丝不动。表驱动：1（最小一跳）、3（连跨）、3600（小时级流逝）。
	// 任何时钟耦合的注入（非零锚 + 钉当下 _clientTime 的旧 flaky 钉法）
	// 在本用例确定性转红——跨秒把哈希推走，与真实墙钟无关
	public function test_getKey2_unchanged_across_second_boundaries() {
		var t = arm();
		var expect = SHA1.hash(Std.string(t));
		var first = MainData.getKey2();
		Assert.equals(expect, first);
		for (n in [1, 3, 3600]) {
			ServerTimePin.crossSecondBoundaries(n);
			// 第二次调用：跨过整秒边界后期望不变
			Assert.equals(expect, MainData.getKey2());
			// 受控值本身不被边界推移（注入面没把漂移写回 _serverTime、
			// 也没写出纯分支）
			Assert.equals(t, CommonData.serverTime);
		}
		disarm();
	}
}
