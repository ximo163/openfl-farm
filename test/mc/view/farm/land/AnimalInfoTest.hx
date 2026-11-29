package mc.view.farm.land;

import common.INI;
import common.LocalData;
import mc.model.MData;
import mc.view.farm.land.AnimalInfo;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.land.AnimalInfo 纯逻辑（issue #91 write-tests，对 stub
 * 失败）：动物悬停提示的成长倒计时碎片拼装、状态文案分支、growBar
 * 宽度推算、mY 上抬 30。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/AnimalInfo.as
 * —— data setter :66-192（时间碎片 :115-128：h=floor(t/3600)>0 →
 *   h+"小时"、m=floor(t%3600/60)>0 → m+"分"；**h 非空 → t=h+m（无秒
 *   段）**、否则 s=floor(t%3600%60)+"秒" t=m+s——h 吞秒是钉点；
 *   status 3 → "可以抓去生产"、5&&statusNext 3 → t+"后可以再次生产"、
 *   4 → "生产中，"+t+"后完成生产"、余 → t+"后到达"+numToNext(cId,
 *   statusNext)（numToNext 三参——statusNext 单键**落入 next 位**，
 *   numToNext 语义出处 GetCropID.hx:428）；hungry →
 *   "<font color='#ff0000'>饥饿</font>" 否则 "优秀"（:143）；全串
 *   idToName+" ("+numToNext(cId,status,statusNext)+")" 起头（:113）；
 *   status==SHOUHUO(6) 且 me → "可以收进仓库"（:150-152）；
 *   growBar 宽 :170-178——档值取 INI animals.nextTime 逗号串按 status
 *   下标（1→[0]、2→[1]、5→[4]、余 0）；档值 0 → 宽恒 138，否则
 *   138*(1-growTimeNext/档值)）；
 * —— mY :200-204（y=param1-30——与 HunterInfo -70/ProductInfo -50
 *   族内不对称钉点）。
 *
 * 驱动说明：ctor 取 MData 单例无显示依赖（:36-39）可直接 new，data
 * setter 内 addFarmInfo 依赖 "Animalnfo" 素材（:43——原文素材名即
 * 缺 I 的 "Animalnfo" 照抄）——test root 假面经 MaterialFakes 假域
 * 补齐；animalInfo.info/.growBar/.bg 是动态子件，读取走
 * shim.As3.childOf 具名子件通道（eval 的 MovieClip 动态反射拿不到
 * 子件须 getChildByName——childOf 先 Reflect 后 getChildByName，
 * As3.hx:86-95）。动物样本经 mainData.animalData 下标直写注入
 * （serial 键）；INI fixture mc-ini.xml 提供鸡(1001) 的
 * nextText/nextTime 表。me 由 host/currentUser 的 uId 同异推导——
 * 两键同 "1" 即 me 真（MainData.hx:1308-1320）。Loader 网络链
 * （:99-103）eval 不出网仅挂对象无断言面。
 */
@:access(mc.view.farm.land.AnimalInfo)
class AnimalInfoTest {
	public function new() {}

	function setup() {
		MaterialFakes.install();
		if (LocalData.rollCollection == null) {
			LocalData.rollCollection = new Sprite();
		}
		LocalData.rollCollection.scrollRect = new openfl.geom.Rectangle(0, 0, 100, 100);
		INI.getInstance().data = Xml.parse(sys.io.File.getContent("test/fixtures/mc-ini.xml"));
	}

	function teardown() {
		MaterialFakes.reset();
	}

	// serial 3 槽注入鸡样本——animalData 是 mainData 公开存取面；
	// host/currentUser uId 同 "1" → me 真
	function setupAnimal(animal:Dynamic):Array<Dynamic> {
		var md = MData.getInstance().mainData;
		var old:Array<Dynamic> = md.animalData;
		var arr:Array<Dynamic> = [];
		arr[3] = animal;
		md.animalData = arr;
		return old;
	}

	function setHostUser():Void {
		var md = MData.getInstance().mainData;
		if (md.host == null || Reflect.field(md.host, "uId") == null) {
			md.host = {uId: "1"};
		} else {
			Reflect.setField(md.host, "uId", "1");
		}
		if (md.currentUser == null || Reflect.field(md.currentUser, "uId") == null) {
			md.currentUser = {uId: "1"};
		} else {
			Reflect.setField(md.currentUser, "uId", "1");
		}
	}

	function readHtml(tip:AnimalInfo):String {
		return cast(shim.As3.childOf(tip.animalInfo, "info"), TextField).htmlText;
	}

	function readGrowWidth(tip:AnimalInfo):Float {
		return cast(shim.As3.childOf(tip.animalInfo, "growBar"), MovieClip).width;
	}

	// —— 时间碎片拼装组（:115-128）——

	// h 非空吞秒（t=7265=2h1m5s → h="2小时" m="1分" → "2小时1分"——
	// 秒段被 h 吞掉是钉点；status 2 成长期走 "后到达" 分支）
	public function test_data_hours_swallow_seconds() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 2, statusNext: 3, growTimeNext: 7265, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		// 鸡(1001) "后到达" 分支调 numToNext(cId,statusNext) 两参
		// （AnimalInfo.as:142）——statusNext=3 按下标 num-1 查 nextText
		// 得 statusList[2]="生产期"（numToNext 语义出处
		// GetCropID.as:442-462：`statusList[num-1]`，三参里 next 位仅
		// 在 next==6&&num==5 特判参与，下标恒由 num 位决——本断言只
		// 钉时间碎片不钉状态名，numToNext 推导链见 GetCropIDTest）；
		// 碎片 "2小时1分"
		Assert.isTrue(html.indexOf("2小时1分后到达") >= 0);
		Assert.isFalse(html.indexOf("秒") >= 0);
	}

	// h 空走 m+s（t=125=2m5s → "2分5秒"；h=floor(125/3600)=0 → else
	// 分支 s=floor(125%3600%60)=5）
	public function test_data_minutes_seconds_when_no_hours() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 2, statusNext: 3, growTimeNext: 125, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("2分5秒后到达") >= 0);
	}

	// 纯秒（t=45 → m=0 空串、s="45秒" → "45秒"——m 空不垫位）
	public function test_data_seconds_only() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 2, statusNext: 3, growTimeNext: 45, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("45秒后到达") >= 0);
	}

	// —— 状态文案分支组（:129-145）——

	// status 3 → "可以抓去生产"（:130-132——t 不参与拼装）
	public function test_data_status3_catchable() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 3, statusNext: 4, growTimeNext: 100, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("可以抓去生产") >= 0);
	}

	// status 5 && statusNext 3 → "后可以再次生产"（:133-135——t=3661
	// → "1小时1分"）
	public function test_data_status5_next3_reproduce() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 5, statusNext: 3, growTimeNext: 3661, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("1小时1分后可以再次生产") >= 0);
	}

	// status 4 → "生产中，t后完成生产"（:136-138）
	public function test_data_status4_producing() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 4, statusNext: 5, growTimeNext: 61, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("生产中，") >= 0);
		Assert.isTrue(html.indexOf("后完成生产") >= 0);
	}

	// hungry 真 → 红字饥饿（:143——font 标签逐字）；假 → "优秀"
	public function test_data_hungry_red_vs_fine() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 3, statusNext: 4, growTimeNext: 100, hungry: true});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("<font color='#ff0000'>饥饿</font>") >= 0);

		var arr:Array<Dynamic> = [];
		arr[3] = {serial: 3, cId: "1001", status: 3, statusNext: 4, growTimeNext: 100, hungry: false};
		MData.getInstance().mainData.animalData = arr;
		var tip2 = new AnimalInfo();
		tip2.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html2 = readHtml(tip2);
		Assert.isTrue(html2.indexOf("状态：优秀") >= 0);
	}

	// status 6 收获期 + me → "可以收进仓库"（:150-152——hunger 段不进
	// SHOUHUO 分支是互斥钉点）
	public function test_data_shouhuo_me_storable() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 6, statusNext: 0, growTimeNext: 0, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		var html = readHtml(tip);
		Assert.isTrue(html.indexOf("可以收进仓库") >= 0);
		Assert.isFalse(html.indexOf("状态：") >= 0);
	}

	// —— growBar 宽度推算组（:170-178）——

	// 幼仔档值 14400 半衰宽度（status 1 → timeList[0]=14400——鸡
	// nextTime 出处 test/fixtures/mc-ini.xml:74 `<nextTime value=
	// "14400,14400,129600,15,21585,158400"/>`；growTimeNext 7200 →
	// 138*(1-7200/14400)=69）
	public function test_growBar_half_width() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 1, statusNext: 2, growTimeNext: 7200, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		Assert.equals(69, readGrowWidth(tip));
	}

	// 档值 0 恒满宽 138（:173-176——status 4 不在 1/2/5 下标族 →
	// growTimeNext 档值取 0 → width=138 与进度无关）
	public function test_growBar_zero_bucket_full_width() {
		setHostUser();
		var old = setupAnimal({serial: 3, cId: "1001", status: 4, statusNext: 5, growTimeNext: 5000, hungry: false});
		var tip = new AnimalInfo();
		tip.data = {data: {serial: 3}, x: 100, y: 100};
		MData.getInstance().mainData.animalData = old;
		Assert.equals(138, readGrowWidth(tip));
	}

	// —— mY 定位组（:200-204）——

	// mY 上抬 30（y=param1-30——族内 -30/-50/-70 不对称钉点）
	public function test_mY_offsets_30() {
		var tip = new AnimalInfo();
		tip.mY = 200;
		Assert.equals(170, tip.y);
	}
}
