package mc.fBridge;

import com.adobe.crypto.SHA1;
import com.minutes.net.HTTPRequest;
import common.CommonData;
import support.RecordingRequest;
import shim.ServerTimeClock;
import tools.ServerTimePin;
import utest.Assert;

/**
 * mc.fBridge.FRequest 装饰段非零定点断言的确定性重造（issue #409，
 * write-tests 阶段对 shim.ServerTimeClock 的 throw stub 失败——本文件钉的
 * 就是那条链：stub 填充 + CommonData 计时器调用位（set :153 / get :167）
 * 改指注入面，两件同属 implement 一个交付，缺一照红）。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/FBridge/
 * FRequest.as 装饰段——:145 `int(CommonData.serverTime)` → :146
 * `String(_timeValue)` 落 farmTime；:147 `MainData.getKey2()` 落
 * pastureKey（MainData.as:343-346 `SHA1.hash(String(serverTime))`，PORT-NOTE
 * src/mc/model/MainData.hx:203-207：Std.string 整数浮点无小数点，eval 实测
 * "1700000000"）；锚点写入面＝公共 setter（CommonData.as:126-134：±1 守卫
 * 外落位 _serverTime、_clientTime=int(getTimer()/1000)——本仓 src/common/
 * CommonData.hx:142-155 两侧已统一 floor，#245 同源量化先例）。
 *
 * 为什么另立文件（#396 判定，#354 同族非零定点残余——MainDataGetKey2Test
 * 类头「FRequestTest 另单跟进」的预告即本件）：FRequestTest 类头:32-37 自认
 * 「已知 eval 时间面耦合」——非零锚下 get_serverTime 叠
 * `floor(getTimer()/1000)-_clientTime` 整秒漂移（CommonData.as:141-148 /
 * src/common/CommonData.hx:163-167），锚定（setter）与读数（装饰段 getter）
 * 之间开着墙钟窗，跨整秒边界即红；#354 的 0 纯分支锚用不了——本套件断言的
 * 就是具体非零数（1700000000 及其 SHA1，issue 验收「断言值仍可钉具体数」）。
 * #409 方向（issue 原文）：把被测路径里「读真实钟」的读取注入化——受控钟
 * shim.ServerTimeClock（选型与归树理由见该类头）钉住后，setter 落位
 * _clientTime 与 getter 漂移项同钟源、窗恒为零；锚面仍是公共 setter（先例即
 * FRequestTest 旧 setup :48 的 `CommonData.serverTime = 1700000000`）。
 * 定点断言已从 FRequestTest 迁出（// changed for #409），本文件钉三件：
 *   1. 钉住态装饰段定点在整秒边沿各相位恒等于锚——受控钟相位表驱动
 *      999/1000/1001（边沿前 1ms / 边沿上 / 边沿后 1ms）：旧竞态的触发
 *      条件「锚定与读数之窗跨过边沿」在此被显式构造为三相走查；
 *   2. 受控钟改钉推进 n 整秒（1 最小一跳 / 3 连跨 / 3600 小时级——#354
 *      crossSecondBoundaries 同款表）后读数随受控钟精确推进到锚+n：证明
 *      被测路径读的确实是受控钟、不是真实钟——任何时钟耦合的实现（未
 *      接线的空壳转发、「非零锚 + 钉当下 _clientTime」的旧 flaky 钉法）在
 *      本用例确定性转红（真实钟在用例执行内推进不了 n≥2 秒），与真实
 *      墙钟无关；
 *   3. 装饰 null-value 分支（FRequest.as:150-157 新对象三件、:160 uIdx
 *      无条件补）在钉住态同样定点——相位取 500（秒中段，边沿三相之外的
 *      常态相位）。
 *
 * 本文件头声明（「单测不读真实时间」纪律，CLAUDE.md 测试规则；#354
 * MainDataGetKey2Test 同款声明）：期望值全部为纯字面量/受控值导出，受控钟
 * 经注入面钉住、不 sleep、不读真实钟、不碰显示对象、不联网（HTTPRequest
 * 经 support.RecordingRequest 截获——FRequestTest 同款手法：
 * Type.createEmptyInstance 跳过真身 ctor 的单例守卫与常驻 Timer(1000)
 * .start()，@:access 置换 HTTPRequest.instance 私有静态位）。
 *
 * 结构注记（MainDataGetKey2Test 同款）：utest 在 eval 目标上 setup/
 * teardown 抛异常会让 handler 永不完成（整个测试进程死等），方法体内抛
 * 只记 ERROR——stub 期 armAt 在 ServerTimeClock.pin 掷 not implemented，
 * 故 save/inject/pin/锚定全部经 armAt()/disarm() 放用例方法体内，不设
 * setup/teardown；红路径掷在 getKey 函数桩与截获换入之前，只经
 * ServerTimePin.inject 落了 0 纯分支（初始态同形、用例间自愈），下一用例
 * 的 armAt 重钉。
 */
@:access(com.minutes.net.HTTPRequest)
class FRequestDecorationTimeTest {
	var savedInstance:HTTPRequest;
	var savedGetKey:Dynamic;
	var rec:RecordingRequest;

	public function new() {}

	// 截获换入（FRequestTest.swapInRecorder 同款）：@:access 写入
	// HTTPRequest.instance 私有静态位
	function swapInRecorder():RecordingRequest {
		savedInstance = HTTPRequest.instance;
		var r:RecordingRequest = cast Type.createEmptyInstance(RecordingRequest);
		HTTPRequest.instance = r;
		return r;
	}

	// 布景：保存 CommonData 静态位 → inject() 归零（±1 同值守卫
	// （CommonData.as:128-131）会静默吞同值重锚——迭代/跨套件残留态须先
	// 归零，setter 才落位、_clientTime 才从受控钟刷新）→ 钉受控钟 → 经
	// 公共 setter 重锚 1700000000（先例面，见类头）→ getKey 函数桩
	// （Dynamic 函数位，未赋值时 FRequest.as:146 调用即抛——AppHelper
	// sendRequest 先例同款理由）
	function armAt(clockMs:Int):Void {
		ServerTimePin.save();
		ServerTimePin.inject();
		ServerTimeClock.pin(clockMs);
		CommonData.serverTime = 1700000000;
		savedGetKey = CommonData.getKey;
		CommonData.getKey = function() return "TESTKEY";
	}

	// 收尾：getKey 还原 → 解除受控钟 → 还原 CommonData 静态位 → 归还
	// 截获的单例（受控态不泄漏给后续用例/套件）
	function disarm():Void {
		CommonData.getKey = savedGetKey;
		ServerTimeClock.unpin();
		ServerTimePin.restore();
		if (savedInstance != null) {
			HTTPRequest.instance = savedInstance;
			savedInstance = null;
		}
	}

	// —— 1. 钉住态四键定点（整秒边沿三相表驱动）：farmTime 期望
	// "1700000000"（FRequest.as:145-146 String(int(serverTime))，受控钟下
	// serverTime 恒等于锚）；pastureKey 期望同库 SHA1.hash 对同锚点串推算
	// （MainData.as:343-346——SHA1 本身有 RFC 向量测试钉
	// test/com/adobe/crypto/SHA1Test.hx，FRequestTest 旧款推导）；farmKey
	// 走 armAt 函数桩；uIdx=mainData.getHostId——host 未置 → ""
	// （MainData.hx getHostId，MainData.as:1317-1320）
	public function test_decoration_four_keys_across_edge_phases() {
		for (phase in [999, 1000, 1001]) {
			armAt(phase);
			rec = swapInRecorder();
			var value:Dynamic = {op: "harvest"};
			FRequest.getInstance().postRequest("http://x/?mod=cgi_harvest", value, function(res:Dynamic) {});

			Assert.equals(1, rec.postCount);
			Assert.equals("harvest", Reflect.field(rec.postedValue, "op"));
			// 受控钟相位无关：setter 落位 _clientTime=floor(phase/1000)、
			// getter 漂移项=floor(phase/1000)-floor(phase/1000)=0——窗恒为
			// 零，边沿前后哪一侧都不影响定点
			Assert.equals("1700000000", Reflect.field(rec.postedValue, "farmTime"));
			Assert.equals("TESTKEY", Reflect.field(rec.postedValue, "farmKey"));
			Assert.equals(SHA1.hash("1700000000"), Reflect.field(rec.postedValue, "pastureKey"));
			Assert.equals("", Reflect.field(rec.postedValue, "uIdx"));
			disarm();
		}
	}

	// —— 2. 受控钟推进自证（守卫面）：锚定在相位 0，随后改钉受控钟到
	// n 整秒——「锚定后时钟跨过 n 个整秒边界」的旧竞态形态被显式构造。
	// 读数必须随受控钟精确推进到锚+n（CommonData.as:141-148 漂移公式语义
	// 原样保留：serverTime=锚+受控流逝）：被测路径读的确实是受控钟——
	// 真实钟在用例执行内推进不了 n≥2 秒，任何时钟耦合实现（未接线空壳、
	// 旧 flaky 钉法）在本表确定性转红，与真实墙钟无关
	public function test_decoration_follows_controlled_clock_across_boundaries() {
		armAt(0);
		rec = swapInRecorder();
		for (n in [1, 3, 3600]) {
			ServerTimeClock.pin(n * 1000);
			Assert.equals(1700000000 + n, CommonData.serverTime);
			var value:Dynamic = {op: "harvest"};
			FRequest.getInstance().postRequest("http://x/?mod=cgi_harvest", value, function(res:Dynamic) {});
			// 两处消费同步跟进：farmTime=String(int(serverTime))
			// （FRequest.as:145-146）、pastureKey=SHA1(String(serverTime))
			// （MainData.as:343-346）
			Assert.equals(Std.string(1700000000 + n), Reflect.field(rec.postedValue, "farmTime"));
			Assert.equals(SHA1.hash(Std.string(1700000000 + n)), Reflect.field(rec.postedValue, "pastureKey"));
		}
		Assert.equals(3, rec.postCount);
		disarm();
	}

	// —— 3. null-value 分支钉住态定点（FRequest.as:150-157：value null →
	// 新建仅三件 farmKey/farmTime/pastureKey，:160 uIdx 无条件补）
	public function test_decoration_null_value_new_object_pinned_anchor() {
		armAt(500);
		rec = swapInRecorder();
		FRequest.getInstance().postRequest("http://x/?mod=gb_buy", null, function(res:Dynamic) {});

		Assert.equals(1, rec.postCount);
		Assert.notNull(rec.postedValue);
		Assert.equals("1700000000", Reflect.field(rec.postedValue, "farmTime"));
		Assert.equals("TESTKEY", Reflect.field(rec.postedValue, "farmKey"));
		Assert.equals(SHA1.hash("1700000000"), Reflect.field(rec.postedValue, "pastureKey"));
		Assert.isTrue(Reflect.hasField(rec.postedValue, "uIdx"));
		disarm();
	}
}
