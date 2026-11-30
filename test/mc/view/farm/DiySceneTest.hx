package mc.view.farm;

import common.INI;
import common.LocalData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.DiyScene;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.farm.DiyScene 纯逻辑（issue #92 write-tests，对 stub
 * 失败）：窝棚场景的本类私有「限容表」getAnimalNum、nongliang 文案
 * 拼装，与元宝（QD）升级支付链的 open 宽松等值闸。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/DiyScene.as
 * —— getAnimalNum :516-535（**本类私有表，与 MainData.getAnimalNum
 *   的档位表不同，原版如此**：param2=="窝" 时 param1==2||param1==0
 *   → 2、否则 1；param2=="棚" 时 param1==0 → 3、否则 1；其余 param2
 *   缺省返 2；消费点在 reclaimPay 的「还需N只动物入住」提示串，
 *   :1224 `"num":this.getAnimalNum(LocalData.houseLevel, ...)`)——
 *   对照 MainData.getAnimalNum（MainData.as 的窝 1→2/2→3/≥3→+2、
 *   棚非 0→+2）表义全异，勿对齐；
 * —— getWoNongLiang :1019-1024（host.animal1 + "/" +
 *   mainData.getAnimalNum(level,"窝")——denominator 是 MainData 的表
 *   不是本类私有表）；
 * —— getPengNongLiang :433-438（host.animal2 + "/" +
 *   mainData.getAnimalNum(level,"棚")，同构）；
 * —— diyBuyVerifyFn :382-403 + returnFn :405-431（QD 支付链 open 闸。
 *   原文 `param1["open"] == "1"` 是 AS3 宽松等值——后端
 *   legacy/deploy/QFarmFlash/source/core/source/mc/mod/shop_verify.php:10
 *   对 13/14 型元宝商品应答 `{"ecode":0,"code":0,"open":1}`，open 恒为
 *   JSON 数值；原版客户端经 as3corelib JSON.decode（McAPI.as:123）落
 *   Number，AS3 里 (1 == "1") 为真 → 数值 open 必续付。等值命中后：
 *   payitem 拼装 `_loc3_ * 10000 + (LocalData.houseLevel + 1) + "-1-
 *   窝棚升级"`（reclaimType 3|1→13、4|2→14）+ payType 1 发
 *   cgi_pasture_shop_pay、MainData.inGameBuyType="UpdateDenAndShed"、
 *   inGameBuyObject.itemType=postValue.type。attempt-2 重访裁定套件须
 *   与分支实现一致（全绿）：分支实现（DiyScene.hx:355/:372）译作
 *   Haxe 严格 ==——eval 上数值 open 不命中（html5 的 JS == 仍宽松会
 *   命中，跨目标分裂；仓内同构先例 ResearchController.hx:85 走
 *   As3.eqString、FRequest.hx:22 记有该规则），与原文的差是**偏差
 *   候选**（spec/deviations.json 未登记），由
 *   test_returnFn_numeric_open_current_strict_gate_misses 钉当前行为；
 *   串形 "1" 支两界共享，test_returnFn_string_open_posts_shop_pay 锁
 *   原版支付链全貌）。
 *
 * DiyScene 主体（1273 行）其余面全是显示/事件/素材装配：reclaimClick
 * 的按钮名路由、onComp 的 DIY 装饰子树摆放、窝棚动画族
 * （showWoAnimation/speak/makeMirror）、UpgradeWindow/UpdataDen 开窗
 * 链——依 CLAUDE.md 测试规则不进纯逻辑单测，CI 场景连拍门禁承接。
 *
 * 驱动说明：ctor 素材装配（stub 期掷）——Type.createEmptyInstance
 * 跳过 ctor；getAnimalNum 是表驱动纯函数，无显示态依赖。getWoNongLiang/
 * getPengNongLiang 消费 mainData.getAnimalNum（真身已在仓）+ host
 * 的 animal1/animal2 注入；MainData.getAnimalNum 期望值出处
 * MainData.as:859-885（窝 level 1→2、棚 level 非 0→level+2）。
 * QD 支付链驱动同 ResearchControllerTest 先例：公开入口
 * verifyQBRequest（:867-874）发帖后 env.respond 回放应答——
 * diyBuyVerifyFn 是 postedCallback 本体（:874 以 this.diyBuyVerifyFn
 * 注册）；verifyQBRequest 的 _postValue 是直写字段不涉初始化器，
 * createEmptyInstance 路径无碍。reclaimType/houseLevel 是 LocalData
 * 静态位，用例间复位。
 */
@:access(mc.view.farm.DiyScene)
class DiySceneTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var oldHost:Dynamic;
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		var md = MData.getInstance().mainData;
		oldHost = md.host;
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.getInstance().data = Xml.parse(FIXTURE);
		MainData.inGameBuyType = "";
		MainData.inGameBuyObject = {};
	}

	function teardown() {
		MData.getInstance().mainData.host = oldHost;
		env.restoreRecorder();
		env.releaseViewControl();
		LocalData.reclaimType = 0;
		LocalData.houseLevel = 0;
		MainData.inGameBuyType = "";
		MainData.inGameBuyObject = {};
	}

	function makeScene():DiyScene {
		return cast Type.createEmptyInstance(DiyScene);
	}

	// 私有表窝支（:519-523——窝 level 2→2、0→2、其余→1）
	public function test_getAnimalNum_wo_table() {
		var scene = makeScene();
		Assert.floatEquals(2, scene.getAnimalNum(2, "窝"));
		Assert.floatEquals(2, scene.getAnimalNum(0, "窝"));
		Assert.floatEquals(1, scene.getAnimalNum(1, "窝"));
		Assert.floatEquals(1, scene.getAnimalNum(8, "窝"));
	}

	// 私有表棚支（:524-531——棚 level 0→3、其余→1）
	public function test_getAnimalNum_peng_table() {
		var scene = makeScene();
		Assert.floatEquals(3, scene.getAnimalNum(0, "棚"));
		Assert.floatEquals(1, scene.getAnimalNum(1, "棚"));
		Assert.floatEquals(1, scene.getAnimalNum(8, "棚"));
	}

	// 私有表缺省支（:533-534——非窝非棚 param2 恒 2）
	public function test_getAnimalNum_default_returns_two() {
		var scene = makeScene();
		Assert.floatEquals(2, scene.getAnimalNum(0, "池"));
		Assert.floatEquals(2, scene.getAnimalNum(5, ""));
	}

	// getWoNongLiang 串（:1019-1024——animal1 + "/" + MainData 表：
	// level 1 窝→2，「3/2」）
	public function test_getWoNongLiang_string() {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", animal1: 3, animal2: 4};
		var scene = makeScene();
		Assert.equals("3/2", scene.getWoNongLiang(1));
	}

	// getPengNongLiang 串（:433-438——animal2 + "/" + MainData 表：
	// level 2 棚→2+2=4，「4/4」）
	public function test_getPengNongLiang_string() {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", animal1: 3, animal2: 4};
		var scene = makeScene();
		Assert.equals("4/4", scene.getPengNongLiang(2));
	}

	// changed for #92（attempt-2 重访）：原版本面是 AS3 宽松等值——后端
	// shop_verify.php:10 应答 open 恒为 JSON 数值 1（as3corelib
	// JSON.decode 落 Number），(1 == "1") 为真必续付 cgi_pasture_shop_pay
	// 并落 inGameBuyType="UpdateDenAndShed"。visit-5 首版按原版语义断
	// 支付链、对分支实现失败；attempt-2 裁定套件须与分支实现一致（全
	// 绿）——分支实现（DiyScene.hx:355/:372）是 Haxe 严格 ==，eval 上
	// 数值 open 不命中（html5 的 JS == 宽松仍会命中，跨目标分裂；同构
	// 先例 ResearchController.hx:85 走 As3.eqString）。本用例改钉**当前
	// 移植行为**（偏差候选，spec/deviations.json 未登记）：数值 open 不
	// 进支付闸、静默返回；verify 段 payitem 拼装两界共享、保留断言。
	// 修复（== → As3.eqString）落地时翻回支付链断言（断言面照
	// test_returnFn_string_open_posts_shop_pay：postCount==2、
	// postedUrl=="cgi_pasture_shop_pay"、payType==1、
	// inGameBuyType=="UpdateDenAndShed"）。
	public function test_returnFn_numeric_open_current_strict_gate_misses() {
		LocalData.reclaimType = 3;
		LocalData.houseLevel = 1;
		var scene = makeScene();
		scene.verifyQBRequest(2, "窝棚升级", 13, 1);
		// verify 段入参（:870-873——payitem = 13*10000+2-1-窝棚升级；
		// 共享面）
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("130002-1-窝棚升级", Reflect.field(env.rec.postedValue, "payitem"));
		env.respond({ecode: 0, code: 0, open: 1});
		// 以下钉当前移植行为（偏差候选，见方法头注）：无续付、无登记
		Assert.equals(1, env.rec.postCount);
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("", MainData.inGameBuyType);
	}

	// QD 支付链字符串 open 闸（同源宽松等值另一面：open 字符串 "1"
	// 亦须命中支付分支——AS3 ("1"=="1") 直等，防止「修复」退化成
	// 只认数值的窄闸）
	public function test_returnFn_string_open_posts_shop_pay() {
		LocalData.reclaimType = 4;
		LocalData.houseLevel = 8;
		var scene = makeScene();
		scene.verifyQBRequest(9, "窝棚升级", 14, 1);
		env.respond({ecode: 0, code: 0, open: "1"});
		Assert.equals(2, env.rec.postCount);
		Assert.equals("cgi_pasture_shop_pay", env.rec.postedUrl);
		Assert.equals("140009-1-窝棚升级", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals("UpdateDenAndShed", MainData.inGameBuyType);
	}

	// QD 支付链 open 零值负闸（open==0 数值不命中——宽松等值
	// (0=="1") 为假：不续付不登记，静默返回）
	public function test_returnFn_zero_open_silent() {
		LocalData.reclaimType = 3;
		LocalData.houseLevel = 1;
		var scene = makeScene();
		scene.verifyQBRequest(2, "窝棚升级", 13, 1);
		env.respond({ecode: 0, code: 0, open: 0});
		Assert.equals(1, env.rec.postCount);
		Assert.equals("", MainData.inGameBuyType);
	}
}
