package mc.view.farm.research;

import common.INI;
import common.LocalData;
import mc.model.MainData;
import mc.view.farm.research.ResearchController;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.farm.research.ResearchController 纯逻辑（issue #91 write-tests，
 * 对 stub 失败）：科研所租用槽位 Q 点支付链——payitem 拼装、verify
 * 应答整形、付款接续与 inGameBuy 登记。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchController.as
 * —— verifyQBRequest :21-37（url = INI.data.postUrl.@verifyRequest——
 *   fixture "shop_verify"；reclaimType 3||1 → 档位 15、4||2 → 16——
 *   **0/其他值档位不赋保持 0**（_loc3_ int 默认 0）；payitem =
 *   `档*10000+1 + "-" + 1 + "-租用槽位"`——150001/160001/1 三段骨架）；
 * —— diyBuyVerifyFn :73-94（code 在 → {code:1, postValue}、open=="1"
 *   透传 open；errorType 在 → {code:0, errorType, direction:errorContent}
 *   ——整形后调 returnFn）；
 * —— returnFn :45-71（open=="1" → payitem 同式 + payType:1 发
 *   cgi_pasture_shop_pay、MainData.inGameBuyType="UpdateHireSlot"、
 *   inGameBuyObject.itemType = postValue.type；errorType logic/system →
 *   alertWindow("error", direction)）；
 * —— shouComplete :96-99（直通 ResearchModel.gi().shouComplete——
 *   单例上派 DENSHED_RESEARCH_SHOUCOMPLETE）。
 *
 * 驱动说明：ctor 空体原文（:16-19——super() 而已），直接 new 即可；
 * 请求发帖观测 RecordingRequest。diyBuyVerifyFn/returnFn 是 private，
 * 驱动经公开入口 verifyQBRequest 发帖后 respond() 回放应答——
 * diyBuyVerifyFn 是 postedCallback 本体（:36 以 this.diyBuyVerifyFn
 * 注册）。reclaimType 是 LocalData 静态位，用例间复位。
 */
@:access(mc.view.farm.research.ResearchController)
class ResearchControllerTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.getInstance().data = Xml.parse(FIXTURE);
		var md = MainData.inGameBuyType;
		MainData.inGameBuyType = "";
		MainData.inGameBuyObject = {};
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		LocalData.reclaimType = 0;
		MainData.inGameBuyType = "";
		MainData.inGameBuyObject = {};
	}

	// —— verifyQBRequest 拼装组（:21-37）——

	// reclaimType 3 → 档 15（:26-29——窝升级通道；payitem
	// "150001-1-租用槽位" 逐字）
	public function test_verifyQBRequest_type3_slot15() {
		LocalData.reclaimType = 3;
		new ResearchController().verifyQBRequest();
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("150001-1-租用槽位", Reflect.field(env.rec.postedValue, "payitem"));
	}

	// reclaimType 1 → 同档 15（:26 `||` 并联）
	public function test_verifyQBRequest_type1_slot15() {
		LocalData.reclaimType = 1;
		new ResearchController().verifyQBRequest();
		Assert.equals("150001-1-租用槽位", Reflect.field(env.rec.postedValue, "payitem"));
	}

	// reclaimType 4 → 档 16（:30-33——棚升级通道）
	public function test_verifyQBRequest_type4_slot16() {
		LocalData.reclaimType = 4;
		new ResearchController().verifyQBRequest();
		Assert.equals("160001-1-租用槽位", Reflect.field(env.rec.postedValue, "payitem"));
	}

	// reclaimType 2 → 同档 16
	public function test_verifyQBRequest_type2_slot16() {
		LocalData.reclaimType = 2;
		new ResearchController().verifyQBRequest();
		Assert.equals("160001-1-租用槽位", Reflect.field(env.rec.postedValue, "payitem"));
	}

	// reclaimType 0/其他 → 档不落 _loc3_ 保持 0（:23 int 默认——
	// payitem "1-1-租用槽位"：0*10000+1=1 是边界钉点）
	public function test_verifyQBRequest_type0_slot0() {
		LocalData.reclaimType = 0;
		new ResearchController().verifyQBRequest();
		Assert.equals("1-1-租用槽位", Reflect.field(env.rec.postedValue, "payitem"));
	}

	// —— diyBuyVerifyFn→returnFn 链组（:73-94/:45-71）——

	// 成功且 open=="1" → cgi_pasture_shop_pay 接续（:49-65——payitem
	// 同式 + payType 1、inGameBuyType "UpdateHireSlot" 登记、
	// itemType 取 postValue.type）
	public function test_returnFn_open_posts_shop_pay() {
		LocalData.reclaimType = 3;
		var c = new ResearchController();
		c.verifyQBRequest();
		env.respond({code: 1, open: "1"});
		Assert.equals(2, env.rec.postCount);
		Assert.equals("cgi_pasture_shop_pay", env.rec.postedUrl);
		var v = env.rec.postedValue;
		Assert.equals("150001-1-租用槽位", Reflect.field(v, "payitem"));
		Assert.equals(1, Reflect.field(v, "payType"));
		Assert.equals("UpdateHireSlot", MainData.inGameBuyType);
		// itemType 取 param1.postValue.type——postValue 是控制器自存
		// 的 _postValue（只有 payitem 一键，:34-35），type 恒 undefined
		// →null（原文语义钉点：不是应答里的 type 字段）
		Assert.isNull(Reflect.field(MainData.inGameBuyObject, "itemType"));
	}

	// 成功但无 open 键 → 不续付不报错（:81 open 透传闸——无 open 键
	// returnFn 两分支都不进，静默）
	public function test_returnFn_no_open_silent() {
		LocalData.reclaimType = 3;
		var c = new ResearchController();
		c.verifyQBRequest();
		env.respond({code: 1});
		Assert.equals(1, env.rec.postCount);
		Assert.equals("", MainData.inGameBuyType);
		Assert.equals(0, env.windowEvents.length);
	}

	// errorType 应答 → {code:0} 整形后 logic/system 分支 alertWindow
	// （:86-92/:67-70——direction 取 errorContent 原串）
	public function test_returnFn_error_alerts() {
		LocalData.reclaimType = 3;
		var c = new ResearchController();
		c.verifyQBRequest();
		env.respond({errorType: "logic", errorContent: "余额不足"});
		Assert.equals(1, env.rec.postCount);
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("AlertWindow", env.windowEvents[0].name);
		Assert.equals("error", Reflect.field(env.windowEvents[0].arg, "type"));
		Assert.equals("余额不足", Reflect.field(env.windowEvents[0].arg, "text"));
	}

	// —— shouComplete 直通组（:96-99）——

	// shouComplete 直通 ResearchModel.gi() 单例派
	// DENSHED_RESEARCH_SHOUCOMPLETE 载荷 {animals} 原数组
	public function test_shouComplete_delegates_to_model() {
		var list:Array<Dynamic> = [{id: "1100", num: 1}];
		var got:Dynamic = null;
		ResearchModel.gi().addEventListener(ResearchEvent.DENSHED_RESEARCH_SHOUCOMPLETE, function(e:ResearchEvent) got = e.data);
		new ResearchController().shouComplete(list);
		Assert.notNull(got);
		Assert.equals(list, Reflect.field(got, "animals"));
	}
}
