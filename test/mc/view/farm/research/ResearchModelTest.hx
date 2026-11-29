package mc.view.farm.research;

import common.CommonData;
import common.INI;
import mc.model.MData;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.farm.research.ResearchModel 纯逻辑（issue #91 write-tests，
 * 对 stub 失败）：科研所数据模型——倒计时格式化、槽位可收获判式、
 * 常量表逐字、请求拼装、事件派发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchModel.as
 * —— endTimeDate :260-311（"hour" → h+"小时"；min 式 `ceil(ceil(s/60)
 *   -h*60)` 满 60 进位 h+1 分归 0、<10 零垫 → "h小时mm分"；默认 h:mm:ss
 *   三段零垫——h 段不垫零、分秒 <10 垫 "0"）；
 * —— getAnimalNeedTime :475-478（`int(param1/60/60)`——秒转小时向零
 *   截断：129600→36、57599→15 舍尾、28800→8）；
 * —— canGetDenAnimal/canGetShedAnimal :486-496/:558-568（槽 endtime
 *   非零 && serverTime>=endtime 才可收——endtime 0 空槽恒假、相等
 *   边界取真）；
 * —— isDenCanShouhuo/isShedCanShouhuo :245-258/:543-556（遍历首中即
 *   真——中空槽跳过、全空/全未到期假）；
 * —— isDenUpdateToTop/isShedUpdateToTop :225-232/:498-505（
 *   DenShedLevel.den/shed==13 封顶）；
 * —— setHGNum :570-587（命中 tId 项 amount+=param2、扣到恰 0 先派
 *   UPDATA_HOUR_GLASS_NUM_0 再恒派 UPDATA_HOUR_GLASS_NUM；扣过零/加数
 *   不派 _0；未命中不中断派发）；
 * —— getAniamlDate :323-338（_animaldate 未缓存 → postRequest2(
 *   "cgi_get_animals",{op:1})——op 恒 1，mod 与应答形出处
 *   legacy/deploy/QFarmFlash/source/core/source/mc/mod/cgi_get_animals.php:31-33；
 *   已缓存 → 直派 DENSHED_RESEARCH_ANIMAL {animals} 不发帖）；
 * —— useHourGlass :346-349（postRequest2("cgi_pasture_hourglass",
 *   param1,param2) 直通——入参体原样转发、成功应答形 {ecode:0,endtime}
 *   出处 cgi_pasture_hourglass.php:26）；getHourGlass :361-371（
 *   reloadUserSeed 真 → postRequest2("cgi_get_package",null)；假 →
 *   回喂 farmData.userSeed 不发帖）；
 * —— pastureResearch :533-541（{action,aid,target:researchType,index}
 *   四键——target 读模型位非入参，mod 应答形出处
 *   cgi_pasture_research.php:57 `{"endtime":ts+hours*3600,"aid":aid,
 *   "ecode":0}`）；pastureResearchOK :428-438（同 mod 加 denlv/shedlv
 *   两键——收成应答形 {researchext,aid:0,ecode:0,flag:1,animals} 出处
 *   cgi_pasture_research.php:50）；
 * —— shouComplete :378-383（派 DENSHED_RESEARCH_SHOUCOMPLETE 载荷
 *   {animals:param1} 原数组）；
 * —— openFirstBox :403-414（三闸：expToGrade(host.exp)>=int(INI.data
 *   .levels) 且 >=24 且 house1/house2 均 <=8 → postRequest2(
 *   "cgi_fetch_strategy_rules",{bitpos:12})——策略应答 bit_flag 恒
 *   false 出处 cgi_fetch_strategy_rules.php:22；fixture 无 levels
 *   元素 int() 为 0 恒过首闸）；
 * —— 常量表 :20-185（zuyong/doubleAnimal/contentNum/tinPro 四档/
 *   upMoneyNum/openAnimalLev/openResearchSize/upMoney/userConditionp/
 *   userConditionw 逐字——static final 落位见 ResearchModel.hx 类头
 *   PORT-NOTE，tinPro 四档 e 值 3600/10800/28800/43200 与
 *   cgi_pasture_hourglass.php:20 `endtime -= effect` 扣减语义互证）。
 *
 * 驱动说明：ctor 原文只建 ResearchController（:192）无其他副作用，
 * 但 stub 期成员体掷——测试经 Type.createEmptyInstance 真空实例驱动，
 * private backing（_updataW2/_animaldate/_myhg 等）经 @:access 注入。
 * 格式化/判式方法不触 backing 或只读注入槽，请求拼装发帖观测
 * RecordingRequest（McCommandEnv 三件套——serverTime 锚 1700000000
 * 与 canGet* 的边界样本同基准）。
 */
@:access(mc.view.farm.research.ResearchModel)
class ResearchModelTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
	}

	function teardown() {
		env.restoreRecorder();
		var rm = cast(Type.createEmptyInstance(ResearchModel), ResearchModel);
		// 单例 intence 不可复位（ctor 守卫-free 但 gi() 实例跨用例共享
		// ——本族全部用真空实例驱动，不触单例）
	}

	function makeModel():ResearchModel {
		return cast(Type.createEmptyInstance(ResearchModel), ResearchModel);
	}

	// —— endTimeDate 格式化组（:260-311）——

	// 默认 all 式：h:mm:ss 三段、分秒零垫（:291-308——7200 = 2:00:00
	// 整时零垫双段）
	public function test_endTimeDate_all_pads_min_sec() {
		var m = makeModel();
		Assert.equals("2:00:00", m.endTimeDate(7200));
	}

	// 默认 all 式：混合值 1:02:03（3723s——h 段不垫零、m/s <10 各垫）
	public function test_endTimeDate_all_mixed_segments() {
		var m = makeModel();
		Assert.equals("1:02:03", m.endTimeDate(3723));
	}

	// 默认 all 式：分秒 >=10 不垫（:296/:304 else 分支——3661 =
	// 1:01:01 的边界另测；7265 = 2:01:05……取 3723+6600+6=7329? 用
	// 6717 = 1:51:57 双段超十）
	public function test_endTimeDate_all_no_pad_over_ten() {
		var m = makeModel();
		Assert.equals("1:51:57", m.endTimeDate(6717));
	}

	// hour 式：h+"小时" 无分秒（:272-274——5400 → "1小时" 截尾）
	public function test_endTimeDate_hour_truncates() {
		var m = makeModel();
		Assert.equals("1小时", m.endTimeDate(5400, "hour"));
	}

	// min 式：ceil 分 + 零垫（:275-289——5400 → ceil(90-60)=30 不垫
	// "1小时30分"；3630 → h=1、ceil(ceil(60.5)-60)=1 → "1小时01分"）
	public function test_endTimeDate_min_ceil_and_pad() {
		var m = makeModel();
		Assert.equals("1小时30分", m.endTimeDate(5400, "min"));
		Assert.equals("1小时01分", m.endTimeDate(3630, "min"));
	}

	// min 式满 60 进位（:277-281——3600 → h=1、ceil(60-60)=0 不进位
	// "1小时00分"；3540 → h=0、ceil(59-0)=59 "0小时59分"；3599 →
	// ceil(ceil(59.98)-0)=60 → m=0 h=1 "1小时00分" 进位钉点）
	public function test_endTimeDate_min_carry_at_sixty() {
		var m = makeModel();
		Assert.equals("1小时00分", m.endTimeDate(3599, "min"));
		Assert.equals("0小时59分", m.endTimeDate(3540, "min"));
	}

	// —— getAnimalNeedTime 截断组（:475-478）——

	// 秒转小时向零截断（129600→36 整；57599→15 舍尾；28800→8——129600
	// 是 cgi_get_animals.php:32 经验宝宝/金币宝宝的 researchtime 实值）
	public function test_getAnimalNeedTime_truncates() {
		var m = makeModel();
		Assert.equals(36, m.getAnimalNeedTime(129600));
		Assert.equals(15, m.getAnimalNeedTime(57599));
		Assert.equals(8, m.getAnimalNeedTime(28800));
	}

	// —— canGet*/isXCanShouhuo 槽位判式组（:486-496 等）——

	// canGetDenAnimal 到期真（:488-493——endtime 1700000000 恰等于
	// serverTime 边界取真）
	public function test_canGetDenAnimal_boundary_equal_true() {
		var m = makeModel();
		m._updataW2 = [{endtime: 1700000000, animalid: "1100", index: 0, type: 0}];
		Assert.isTrue(m.canGetDenAnimal(0));
	}

	// canGetDenAnimal 空槽恒假（:488——endtime==0 不进时间判）
	public function test_canGetDenAnimal_empty_slot_false() {
		var m = makeModel();
		m._updataW2 = [{endtime: 0, animalid: 0, index: 0, type: 0}];
		Assert.isFalse(m.canGetDenAnimal(0));
	}

	// canGetDenAnimal 未到期假（endtime = serverTime+120 宽余量——
	// changed for #91 review round 3：原 ±1 秒余量在漂移钟下结构性
	// 抖动，CommonData.serverTime getter 叠加 getTimer 真实流逝
	// （CommonData.hx:153-159，probe 实证 bump+写回冻不住），跨过
	// 1 秒边界即翻转；lessons「serverTime 漂移」条明写 write-tests
	// 期用 ±120 秒级宽余量，120 秒余量下分钟级套件漂移不翻转判式）
	public function test_canGetDenAnimal_future_false() {
		var m = makeModel();
		m._updataW2 = [{endtime: 1700000120, animalid: "1100", index: 0, type: 0}];
		Assert.isFalse(m.canGetDenAnimal(0));
	}

	// canGetShedAnimal 同款棚槽判（:560-566——读 _updataP2 非窝槽；
	// 到期侧锚-120 宽余量，changed for #91 review round 3 见
	// future_false 注——漂移钟向上走，锚-1 恒真虽不失效但语义太贴
	// 边界，宽余量让判式意图显式化；相等边界钉点在
	// boundary_equal_true 独担）
	public function test_canGetShedAnimal_reads_shed_slots() {
		var m = makeModel();
		m._updataP2 = [{endtime: 1699999880, animalid: "1605", index: 0, type: 1}];
		m._updataW2 = [{endtime: 0, animalid: 0, index: 0, type: 0}];
		Assert.isTrue(m.canGetShedAnimal(0));
	}

	// isDenCanShouhuo 遍历首中即真、全空假（:245-258——中空槽跳过、
	// 第二槽到期命中）
	public function test_isDenCanShouhuo_scans_slots() {
		var m = makeModel();
		m._updataW2 = [
			{endtime: 0, animalid: 0, index: 0, type: 0},
			{endtime: 1699999880, animalid: "1100", index: 1, type: 0}
		];
		Assert.isTrue(m.isDenCanShouhuo());
		// 未到期侧同样宽余量 +120（changed for #91 review round 3——
		// 漂移钟翻转防护见 future_false 注）
		m._updataW2 = [
			{endtime: 0, animalid: 0, index: 0, type: 0},
			{endtime: 1700000120, animalid: "1100", index: 1, type: 0}
		];
		Assert.isFalse(m.isDenCanShouhuo());
	}

	// isShedCanShouhuo 同款棚槽遍历（:543-556——未到期侧 +120 宽
	// 余量，changed for #91 review round 3 见 future_false 注）
	public function test_isShedCanShouhuo_scans_slots() {
		var m = makeModel();
		m._updataP2 = [{endtime: 1700000120, animalid: "1605", index: 0, type: 1}];
		Assert.isFalse(m.isShedCanShouhuo());
		m._updataP2 = [{endtime: 1699999880, animalid: "1605", index: 0, type: 1}];
		Assert.isTrue(m.isShedCanShouhuo());
	}

	// —— 封顶判式组（:225-232/:498-505）——

	// isDenUpdateToTop/IsShedUpdateToTop 13 级封顶（DenShedLevel.den/
	// shed==13 才真——12 与 13 两侧）
	public function test_updateToTop_level_thirteen() {
		var m = makeModel();
		m._denshed = {den: 13, shed: 12};
		Assert.isTrue(m.isDenUpdateToTop());
		Assert.isFalse(m.isShedUpdateToTop());
		m._denshed = {den: 12, shed: 13};
		Assert.isFalse(m.isDenUpdateToTop());
		Assert.isTrue(m.isShedUpdateToTop());
	}

	// —— setHGNum 沙漏扣减派发组（:570-587）——

	// setHGNum 命中扣减恒派 UPDATA_HOUR_GLASS_NUM、扣到恰 0 先派 _0
	// （:575-586——amount 3 + (-1) = 2 不派 _0；再两扣到 0 派 _0 且
	// NUM 恒派——事件序 _0 在前）
	public function test_setHGNum_zero_dispatches_zero_event_first() {
		var m = makeModel();
		m._myhg = [{tId: 40, amount: 2, type: 12}];
		var events:Array<String> = [];
		m.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM_0, function(e) events.push("zero"));
		m.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, function(e) events.push("num"));
		// 第一扣 2→1：只派 NUM 不派 _0（:577-581 恰零才进 _0 分支）
		m.setHGNum(40, -1);
		Assert.equals(1, m._myhg[0].amount);
		Assert.equals(1, events.length);
		Assert.equals("num", events[0]);
		// 第二扣 1→0：两事件齐派、_0 先（:583-585 事件序钉点）
		events = [];
		m.setHGNum(40, -1);
		Assert.equals(2, events.length);
		Assert.equals("zero", events[0]);
		Assert.equals("num", events[1]);
		Assert.equals(0, m._myhg[0].amount);
	}

	// setHGNum 非零扣减只派 NUM 不派 _0（:577-581——amount 3-1=2）
	public function test_setHGNum_nonzero_no_zero_event() {
		var m = makeModel();
		m._myhg = [{tId: 41, amount: 3, type: 12}];
		var zeroHit = 0;
		var numHit = 0;
		m.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM_0, function(e) zeroHit++);
		m.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, function(e) numHit++);
		m.setHGNum(41, -1);
		Assert.equals(2, m._myhg[0].amount);
		Assert.equals(0, zeroHit);
		Assert.equals(1, numHit);
	}

	// —— 请求拼装组 ——

	// getAniamlDate 未缓存发帖（:327-331——op 恒 1；mod 应答 17 动物
	// 表出处 cgi_get_animals.php:32）
	public function test_getAniamlDate_posts_when_uncached() {
		var m = makeModel();
		m._animaldate = null;
		m.getAniamlDate();
		Assert.equals(1, env.rec.postCount);
		Assert.equals("cgi_get_animals", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "op"));
	}

	// getAniamlDate 已缓存直派不发帖（:332-337——载荷 {animals} 原数组）
	public function test_getAniamlDate_cached_dispatches_no_post() {
		var m = makeModel();
		var cached:Array<Dynamic> = [{cId: 1100, cName: "雪怪"}];
		m._animaldate = cached;
		var got:Dynamic = null;
		m.addEventListener(ResearchEvent.DENSHED_RESEARCH_ANIMAL, function(e:ResearchEvent) got = e.data);
		m.getAniamlDate();
		Assert.equals(0, env.rec.postCount);
		Assert.notNull(got);
		Assert.equals(cached, Reflect.field(got, "animals"));
	}

	// useHourGlass 直通（:346-349——入参体原样转发 cgi_pasture_hourglass；
	// 成功应答 {ecode:0,endtime} 出处 cgi_pasture_hourglass.php:26、
	// 用尽应答 ecode -50111 "您的沙漏已用完！" 出处 :13）
	public function test_useHourGlass_passthrough() {
		var m = makeModel();
		var body = {id: 41, type: 0, index: 2};
		m.useHourGlass(body, function(e) {});
		Assert.equals("cgi_pasture_hourglass", env.rec.postedUrl);
		Assert.equals(41, Reflect.field(env.rec.postedValue, "id"));
		Assert.equals(0, Reflect.field(env.rec.postedValue, "type"));
		Assert.equals(2, Reflect.field(env.rec.postedValue, "index"));
	}

	// getHourGlass reloadUserSeed 真发帖 cgi_get_package null 体
	// （:363-365）；假回喂 userSeed 不发帖（:368-369）
	public function test_getHourGlass_reload_branch_posts_package() {
		var m = makeModel();
		var fd = MData.getInstance().farmData;
		var oldReload = fd.reloadUserSeed;
		var oldSeed = fd.userSeed;
		fd.reloadUserSeed = true;
		m.getHourGlass(function(e) {});
		fd.reloadUserSeed = oldReload;
		fd.userSeed = oldSeed;
		Assert.equals(1, env.rec.postCount);
		Assert.equals("cgi_get_package", env.rec.postedUrl);
	}

	public function test_getHourGlass_cached_branch_feeds_userSeed() {
		var m = makeModel();
		var fd = MData.getInstance().farmData;
		var oldReload = fd.reloadUserSeed;
		var oldSeed = fd.userSeed;
		fd.reloadUserSeed = false;
		var seed:Array<Dynamic> = [{tId: "40", amount: 2, type: 4}];
		fd.userSeed = seed;
		var got:Dynamic = null;
		m.getHourGlass(function(e) got = e);
		var postsAfter = env.rec.postCount;
		fd.reloadUserSeed = oldReload;
		fd.userSeed = oldSeed;
		Assert.equals(0, postsAfter);
		Assert.equals(seed, got);
	}

	// pastureResearch 四键（:535-540——target 读 researchType 模型位
	// 非入参；mod 应答 {endtime,aid,ecode:0} 出处 cgi_pasture_research.php:57）
	public function test_pastureResearch_keyset() {
		var m = makeModel();
		m.researchType = 1;
		m.pastureResearch(0, 1100, 2, function(e) {});
		Assert.equals("cgi_pasture_research", env.rec.postedUrl);
		var v = env.rec.postedValue;
		Assert.equals(0, Reflect.field(v, "action"));
		Assert.equals(1100, Reflect.field(v, "aid"));
		Assert.equals(1, Reflect.field(v, "target"));
		Assert.equals(2, Reflect.field(v, "index"));
	}

	// pastureResearchOK 六键（:430-437——同 mod 加 denlv/shedlv；
	// 收成应答形 {researchext,aid:0,ecode:0,flag:1,animals} 出处
	// cgi_pasture_research.php:50）
	public function test_pastureResearchOK_keyset() {
		var m = makeModel();
		m.researchType = 0;
		m.pastureResearchOK(1, 0, 2, 9, 10, function(e) {});
		Assert.equals("cgi_pasture_research", env.rec.postedUrl);
		var v = env.rec.postedValue;
		Assert.equals(1, Reflect.field(v, "action"));
		Assert.equals(0, Reflect.field(v, "aid"));
		Assert.equals(0, Reflect.field(v, "target"));
		Assert.equals(2, Reflect.field(v, "index"));
		Assert.equals(9, Reflect.field(v, "denlv"));
		Assert.equals(10, Reflect.field(v, "shedlv"));
	}

	// —— shouComplete 派发组（:378-383）——

	// shouComplete 派 DENSHED_RESEARCH_SHOUCOMPLETE 载荷 {animals}
	// 原数组直通
	public function test_shouComplete_event_payload() {
		var m = makeModel();
		var list:Array<Dynamic> = [{id: "1100", num: 2}];
		var got:Dynamic = null;
		m.addEventListener(ResearchEvent.DENSHED_RESEARCH_SHOUCOMPLETE, function(e:ResearchEvent) got = e.data);
		m.shouComplete(list);
		Assert.notNull(got);
		Assert.equals(list, Reflect.field(got, "animals"));
	}

	// —— openFirstBox 三闸组（:403-414）——

	// 三闸齐开发帖（expToGrade>=levels(0) 且 >=24 且 house1/house2<=8
	// ——expToGrade = int(sqrt((exp+25)/100)-0.5)：N 级门槛 exp>=
	// 100*N*(N+1)——grade 24 需 exp>=100*24*25=60000，用 exp 60000
	// 恰为 24 级门槛；house1 8 house2 8 边界取等号放行；
	// mod 与 bitpos 12 出处 :411，应答 bit_flag:false 出处
	// cgi_fetch_strategy_rules.php:22）
	public function test_openFirstBox_posts_when_gates_pass() {
		var m = makeModel();
		INI.getInstance().data = Xml.parse(sys.io.File.getContent("test/fixtures/mc-ini.xml"));
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {exp: 60000, house1: 8, house2: 8};
		m.openFirstBox();
		md.host = oldHost;
		Assert.equals(1, env.rec.postCount);
		Assert.equals("cgi_fetch_strategy_rules", env.rec.postedUrl);
		Assert.equals(12, Reflect.field(env.rec.postedValue, "bitpos"));
	}

	// 等级 <24 不发（exp 59999 → sqrt(600.24)-0.5=23.999 int 23 级——
	// 门槛下一级的贴界样本）
	public function test_openFirstBox_low_grade_no_post() {
		var m = makeModel();
		INI.getInstance().data = Xml.parse(sys.io.File.getContent("test/fixtures/mc-ini.xml"));
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {exp: 59999, house1: 8, house2: 8};
		m.openFirstBox();
		md.host = oldHost;
		Assert.equals(0, env.rec.postCount);
	}

	// house1>8 不发（:409 棚窝均 <=8 闸——house1 9 越界）
	public function test_openFirstBox_high_house_no_post() {
		var m = makeModel();
		INI.getInstance().data = Xml.parse(sys.io.File.getContent("test/fixtures/mc-ini.xml"));
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {exp: 60000, house1: 9, house2: 8};
		m.openFirstBox();
		md.host = oldHost;
		Assert.equals(0, env.rec.postCount);
	}

	// —— 常量表逐字组 ——

	// tinPro 四档逐字（:48-92——e/qd/id/o/y 档位互证
	// cgi_pasture_hourglass.php:20 扣减语义）
	public function test_tinPro_verbatim() {
		Assert.equals(4, ResearchModel.tinPro.length);
		var expectIds = [40, 41, 42, 43];
		var expectE = [3600, 10800, 28800, 43200];
		var expectQd = [5, 12, 23, 36];
		var expectN = ["迷你沙漏", "普通沙漏", "高速沙漏", "极速沙漏"];
		for (i in 0...4) {
			Assert.equals(expectIds[i], Reflect.field(ResearchModel.tinPro[i], "id"));
			Assert.equals(expectE[i], Reflect.field(ResearchModel.tinPro[i], "e"));
			Assert.equals(expectQd[i], Reflect.field(ResearchModel.tinPro[i], "qd"));
			Assert.equals(expectN[i], Reflect.field(ResearchModel.tinPro[i], "n"));
		}
	}

	// zuyong/upMoney/upMoneyNum/openResearchSize/openAnimalLev/
	// contentNum/doubleAnimal 逐字（:20-185）
	public function test_const_tables_verbatim() {
		Assert.equals(69, Reflect.field(ResearchModel.zuyong, "qd"));
		Assert.equals(7, Reflect.field(ResearchModel.zuyong, "day"));
		Assert.equals(5, ResearchModel.contentNum);
		var sizes = [1, 2, 3, 4, 5];
		for (i in 0...5) {
			Assert.equals(sizes[i], ResearchModel.openResearchSize[i]);
		}
		var levs = [38, 46, 54, 57, 64];
		for (i in 0...5) {
			Assert.equals(levs[i], ResearchModel.openAnimalLev[i]);
		}
		var nums = [0, 8, 7, 6, 5];
		for (i in 0...5) {
			Assert.equals(nums[i], ResearchModel.upMoneyNum[i]);
		}
		var moneys = ["无", "8折", "7折", "6折", "5折"];
		for (i in 0...5) {
			Assert.equals(moneys[i], ResearchModel.upMoney[i]);
		}
		var doubles = ["5%", "6%", "7%", "8%", "10%"];
		for (i in 0...5) {
			Assert.equals(doubles[i], ResearchModel.doubleAnimal[i]);
		}
	}

	// userConditionp/w 条件表逐字抽钉（:127-179——p 首条 32 级 85w /
	// w 首条 30 级 80w、p 末条 52 级 160w / w 末条 49 级 150w——p/w
	// 不对称是钉点）
	public function test_user_condition_tables_verbatim() {
		Assert.equals(5, ResearchModel.userConditionp.length);
		Assert.equals(5, ResearchModel.userConditionw.length);
		Assert.equals("32", Reflect.field(ResearchModel.userConditionp[0], "l"));
		Assert.equals("85w", Reflect.field(ResearchModel.userConditionp[0], "g"));
		Assert.equals("30", Reflect.field(ResearchModel.userConditionw[0], "l"));
		Assert.equals("80w", Reflect.field(ResearchModel.userConditionw[0], "g"));
		Assert.equals("52", Reflect.field(ResearchModel.userConditionp[4], "l"));
		Assert.equals("49", Reflect.field(ResearchModel.userConditionw[4], "l"));
	}

	// —— setter 事件面组（#88 已充真身段的回归钉）——

	// UpdataW2 setter 派 UPDATA_DEN（:517-521）
	public function test_updataW2_setter_dispatches_den() {
		var m = makeModel();
		var hit = 0;
		m.addEventListener(ResearchEvent.UPDATA_DEN, function(e) hit++);
		m.UpdataW2 = [{endtime: 0, animalid: 0, index: 0, type: 0}];
		Assert.equals(1, hit);
	}

	// MyHG setter 派 UPDATA_HOUR_GLASS_NUM（:480-484）
	public function test_myhg_setter_dispatches_num() {
		var m = makeModel();
		var hit = 0;
		m.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, function(e) hit++);
		m.MyHG = [{tId: 40, amount: 1, type: 12}];
		Assert.equals(1, hit);
	}
}
