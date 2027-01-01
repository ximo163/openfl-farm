package module.shop.widgets;

import com.qzone.qfa.model.AppData;
import entities.Seed;
import module.FarmApplication;
import common.GetCropID;
import utest.Assert;

/**
 * module.shop.widgets.BuySeedWindow.buildContent 种子详情说明串的纯逻辑契约
 * （issue #327，write-tests 阶段，对修复前实现失败）：商店点开种子的「购买
 * 种子」窗，「作物类型：一」后面直接接「预计产量」，缺了「季作物 / 成熟
 * 时间」；多季作物也不出「再次成熟」。PC 原版对照（issue 现象节逐字）：
 * 牧草显示「作物类型：一季作物 / 成熟时间：8 小时 / 预计产量：25 个」。
 *
 * 根因（issue 钉死）：GetCropID.cropTime 是 stub 恒 ""（src/common/
 * GetCropID.hx:680）。buildContent（src/module/shop/widgets/BuySeedWindow.hx:202-213，
 * 原版逐句出处 legacy/decompiled/shop_v_7/scripts/module/shop/widgets/
 * BuySeedWindow.as:173-183）按逗号拆出的段数不足 5（length>4 永假），
 * 「季作物」与「成熟时间」两行从未出现。cropTime 原版实现出处：
 * legacy/decompiled/main3_v_221/scripts/common/GetCropID.as:725-737——
 * param1 == "0" 或查无作物返回 ""，否则取 getCropByID(param1)["cropGrow"]。
 *
 * 测试形态（先例 test/module/mainScene/npc/widgets/DogFoodWindowTest.hx）：
 * Type.createEmptyInstance 不跑构造器（构造链要 ShopView/皮肤/Locale，
 * 判据无关）；data 经反射写 _data 绕开 setter（setter 调 setData 有
 * 「对不起，您的等级不足」的 Language 表读与素材/宿主链前置，与判据无关）；
 * buildContent 经 @:access 直调——**是真实现不是复刻**：私有层只读
 * `this.data`（Seed）与 GetCropID.cropTime 两个数据依赖，无素材/宿主/网络。
 * crops 配置经 AppData 单例注入（GetCropIDTest 同款 pinCrops 形态）。
 *
 * 期望值出处（逐行标在断言消息里）：
 * - 模板：legacy/decompiled/shop_v_7/scripts/module/shop/widgets/
 *   BuySeedWindow.as:173-183（拼串模板逐字：「作物类型：」+ getChineseNum
 *   +「季作物<br>成熟时间：<font color=\"#0099FF\">…</font> 小时<br>」、
 *   maturingTime>1 出「再次成熟：<font color=\"#0099FF\">…</font> 小时<br>」）
 * - 数据：legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php:6058
 *   （id 40 牧草 cropGrow "7200,14400,21600,28800,28800,2000000000"）、:6020
 *   （id 1 草莓 cropGrow "14400,28800,46800,64800,86400,2000000000"）、
 *   legacy/deploy/QFarmFlash/source/core/config/nc/cropstype.php:42（牧草行：
 *   cLevel 0/cropExp 10/expect 150/maturingTime 1/output 25/price 80/sale 6）、
 *   :4（草莓行：cLevel 10/cropExp 20/expect 1296/maturingTime 2/output 24/
 *   price 605/sale 27）
 * - 下发形状：maturingTime 在商店下发列表里的出处
 *   legacy/deploy/QFarmFlash/source/core/source/nc/mod/usertool_getseedinfo.php:29
 *   （qf_jsonCode(array_values($cropstype)) 整表下发）；Seed.importObject
 *   的 cId→_id/maturingTime→_matureTime/output→_output 映射（src/entities/Seed.hx）
 *
 * 对修复前实现的红绿分布：cropTime stub "" 时「cropTime 返回值」「一季
 * 作物」「成熟时间 8 小时」「二季作物」「成熟时间 24」「再次成熟 11」
 * 「下标钉」七组判据全红——判据本体；「id "0" 边界」「查无作物」「一季
 * 无再次成熟」「查无作物无季作物行」「作物类型：一/二」是对照锚点
 *（修复前即绿——边界/无关行不许被补全翻错）。
 */
@:access(module.shop.widgets.BuySeedWindow)
class BuySeedWindowContentTest {
	public function new() {}

	// 真实 crops 条目（nc_data.php:6058/6020 字段原样，仅省略与本片无关的
	// 文案字段）。crops 经 AppData 单例注入（GetCropIDTest 同款 pinCrops
	// 形态），teardown 把 "crops" 置回 null——单例不携带本用例数据到其他
	// case（FarmLandsViewTest/LandItemRenderTest 以「无 crops 配置」为前提）
	static function pinCrops():Void {
		GetCropID.theApp = new FarmApplication();
		AppData.gi().setData("crops", [
			{
				"id": 40,
				"cropGrow": "7200,14400,21600,28800,28800,2000000000"
			},
			{
				"id": 1,
				"cropGrow": "14400,28800,46800,64800,86400,2000000000"
			}
		]);
	}

	public function teardown():Void {
		AppData.gi().setData("crops", null);
	}

	// cropstype.php:42 牧草行（maturingTime 1 一季作物）；cropGrow 在
	// nc_data.php:6058，与 crops 注入的 40 行对应（_id 相同 40 才拼得上）
	static function grassPayload():Dynamic {
		return {
			cId: 40,
			cLevel: 0,
			cName: "牧草",
			cType: 1,
			cropExp: 10,
			expect: 150,
			growthCycle: 28800,
			maturingTime: 1,
			output: 25,
			price: 80,
			sale: 6
		};
	}

	// cropstype.php:4 草莓行（maturingTime 2 多季作物）；cropGrow 在
	// nc_data.php:6020，与 crops 注入的 1 行对应
	static function strawberryPayload():Dynamic {
		return {
			cId: 1,
			cLevel: 10,
			cName: "草莓",
			cType: 1,
			cropExp: 20,
			expect: 1296,
			growthCycle: 86400,
			maturingTime: 2,
			output: 24,
			price: 605,
			sale: 27
		};
	}

	// 假窗口：空实例 + 反射写 _data（绕开 setter 的 setData——它有 Language
	// 表读/素材/宿主链前置，判据无关）；buildContent 经 @:access 直调真实现。
	// 构造器/addedToLayer/setData 全不跑——窗口 chrome（皮肤/按钮/标题/
	// ItemBg）与判据无关；数据驱动字符串装配只看 _data 里的 Seed 与
	// GetCropID.cropTime 的返回。
	static function fakeWindowWith(payload:Dynamic):BuySeedWindow {
		var win:BuySeedWindow = Type.createEmptyInstance(BuySeedWindow);
		var seed:Seed = new Seed(payload);
		Reflect.setField(win, "_data", seed);
		return win;
	}

	// ============ GetCropID.cropTime 本体（对修复前 stub "" 失败）============

	// cropTime("40")/cropTime("1") 返回该行 cropGrow 原样（GetCropID.as:725-737
	// ——param1 非 "0" 且查得作物，返回 getCropByID(param1)["cropGrow"]）。
	// 修复前 stub 恒 ""，两 Assert 红——判据本体。
	public function test_cropTime_returns_cropgrow_of_pinned_row():Void {
		pinCrops();
		Assert.equals("7200,14400,21600,28800,28800,2000000000",
			GetCropID.cropTime("40"),
			// nc_data.php:6058（id 40 牧草 cropGrow 整行逐字）
			"cropTime(\"40\") 须返回牧草行 cropGrow 原样（GetCropID.as:725-737；"
			+ "nc_data.php:6058）；修复前 stub \"\" 红");
		Assert.equals("14400,28800,46800,64800,86400,2000000000",
			GetCropID.cropTime("1"),
			// nc_data.php:6020（id 1 草莓 cropGrow 整行逐字）
			"cropTime(\"1\") 须返回草莓行 cropGrow 原样（GetCropID.as:725-737；"
			+ "nc_data.php:6020）；修复前 stub \"\" 红");
	}

	// cropTime 边界（GetCropID.as:727-729/733-735）：id "0" 返回 ""、查无
	// 作物返回 ""。修复前 stub 恒 "" 与期望同形——这两行是防回归对照
	//（对修复前即绿）：补全实现不许把边界行为翻错（"0" 走提前返回短路
	// 不进查询、查无作物也 ""）。
	public function test_cropTime_empty_edges_stay_empty():Void {
		pinCrops();
		Assert.equals("", GetCropID.cropTime("0"),
			"cropTime(\"0\") 恒空（GetCropID.as:727-729 param1 == \"0\" 提前返回）");
		Assert.equals("", GetCropID.cropTime("9999"),
			"cropTime(查无作物) 恒空（GetCropID.as:733-735 _loc2_ == null）");
	}

	// ============ buildContent 种子详情说明串（真实现直调）============

	// 牧草（maturingTime 1）对真实 crops 装配：「作物类型：一季作物」「成熟
	// 时间：8 小时」「预计产量：25 个」三行齐全。issue 现象节逐字：「PC 原版
	// 牧草显示『作物类型：一季作物 / 成熟时间：8 小时 / 预计产量：25 个』」。
	// 对修复前实现（cropTime 恒 ""）：length>4 永假 → 「季作物」「成熟时间：」
	// 全缺 → 两判据 Assert 红；「作物类型：一」「预计产量：25 个」是对照
	// 锚点（修复前亦绿——与 cropTime 无关的行不被本单改写）。
	public function test_buildContent_grass_shows_season_and_mature_time():Void {
		pinCrops();
		var win = fakeWindowWith(grassPayload());
		var html = win.buildContent();
		Assert.isTrue(html.indexOf("作物类型：一") >= 0,
			"buildContent 须含『作物类型：一』（对照锚点——getChineseNum(1)=\"一\"，"
			+ "BuySeedWindow.as:173 与 cropTime 无关，修复前亦绿）");
		Assert.isTrue(html.indexOf("一季作物") >= 0,
			// BuySeedWindow.as:173-178 拼链：「作物类型：一」+「季作物」——
			// issue 现象节 PC 原版逐字「作物类型：一季作物」；length>4 永假时
			// 本断言红
			"buildContent 须含『一季作物』（cropGrow 行 6 段>4 才追加「季作物」，"
			+ "BuySeedWindow.as:176-178；issue 现象节逐字）；修复前 cropTime stub \"\" 红");
		// 成熟时间值：cropGrow[4]/3600（BuySeedWindow.as:177 int(_loc4_[4])/3600）。
		// 牧草 cropGrow 下标 4=28800，28800/3600=8 小时（nc_data.php:6058 行
		// cropGrow 倒数第二档即成熟线；issue 现象节逐字「成熟时间：8 小时」）
		Assert.isTrue(html.indexOf("成熟时间：<font color=\"#0099FF\">8</font> 小时") >= 0,
			"成熟时间行须整行落 8（cropGrow[4]=28800/3600，nc_data.php:6058 行；"
			+ "issue 现象节『成熟时间：8 小时』逐字）；修复前红");
		Assert.isTrue(html.indexOf("预计产量：<font color=\"#0099FF\">25</font> 个") >= 0,
			"buildContent 须含『预计产量：25 个』（cropstype.php:42 牧草行 output 25 经 "
			+ "Seed.importObject 落 _output，BuySeedWindow.as:181）；对照锚点，"
			+ "修复前亦绿——本行不被本单改写");
		// 一季作物没有「再次成熟」行（maturingTime=1 不 >1，BuySeedWindow.as:180）
		Assert.isTrue(html.indexOf("再次成熟") < 0,
			"maturingTime 1 的一季作物不出『再次成熟』（BuySeedWindow.as:180 的 >1 门）；"
			+ "对照锚点，修复前亦绿");
	}

	// 草莓（maturingTime 2 多季作物）对真实 crops 装配：除「季作物」「成熟
	// 时间」外，还须出「再次成熟：<font>11</font> 小时」。issue 验收节逐字：
	// 「多季作物额外显示『再次成熟』一行，与原版一致」。公式出处
	// BuySeedWindow.as:181-182：(cropGrow[4]-cropGrow[2])/3600 =
	// (86400-46800)/3600 = 11 小时——cropGrow 下标 2=46800 第三档、下标 4=
	// 86400 倒数第二档（成熟周期）；11 是原版原文照抄的值（nc_data.php:6020
	// 行 cropGrow 逐字；maturingTime 2 在 cropstype.php:4 草莓行）。修复前
	// cropTime "" 时 length>4 永假 → 「再次成熟」缺 → 判据 Assert 红；
	// 「作物类型：二」是对照锚点。
	public function test_buildContent_multi_season_shows_regrow_time():Void {
		pinCrops();
		var win = fakeWindowWith(strawberryPayload());
		var html = win.buildContent();
		Assert.isTrue(html.indexOf("作物类型：二") >= 0,
			"buildContent 须含『作物类型：二』（对照锚点——getChineseNum(2)=\"二\"，"
			+ "BuySeedWindow.as:173 与 cropTime 无关，修复前亦绿）");
		Assert.isTrue(html.indexOf("二季作物") >= 0,
			"buildContent 须含『二季作物』（草莓 cropGrow 6 段>4，BuySeedWindow.as:176-178）；"
			+ "修复前 cropTime stub \"\" 红");
		// 成熟时间：cropGrow[4]=86400/3600=24 小时（草莓最后一档成熟周期，
		// nc_data.php:6020 行 cropGrow 下标 4）
		Assert.isTrue(html.indexOf("成熟时间：<font color=\"#0099FF\">24</font> 小时") >= 0,
			"成熟时间行须整行落 24（cropGrow[4]=86400/3600，nc_data.php:6020 行）；"
			+ "修复前红");
		// 再次成熟：(cropGrow[4]-cropGrow[2])/3600 = (86400-46800)/3600 = 11 小时
		//（BuySeedWindow.as:181-182 原文公式；arrAt(4)="86400"/arrAt(2)="46800"
		// 字符串经 As3.intSub 数值化——字符串与 int 混写是原版的松散语义）
		Assert.isTrue(html.indexOf("再次成熟：<font color=\"#0099FF\">11</font> 小时") >= 0,
			// issue 验收节「多季作物额外显示『再次成熟』一行，与原版一致」
			"buildContent 须含『再次成熟：…11… 小时』（maturingTime 2>1，"
			+ "BuySeedWindow.as:180-182 原文公式 (cropGrow[4]-cropGrow[2])/3600"
			+ "=(86400-46800)/3600=11；nc_data.php:6020 行 cropGrow 下标 2=46800/"
			+ "下标 4=86400）；修复前红");
	}

	// 下标钉：若实现把下标抄串（cropGrow[5]/3600=555555 或 cropGrow[3]/3600
	// 之类），本用例把「成熟时间」与「再次成熟」两行各自落值单独钉死。
	// cropGrow 6 段形态出处 nc_data.php:6020；判据锚同一根轴 cropGrow[4]/3600
	//（issue 现象节「8 小时」在牧草行同位置——下标 4 即两作物的成熟周期档）。
	public function test_buildContent_mature_time_index_pin():Void {
		pinCrops();
		var win = fakeWindowWith(strawberryPayload());
		var html = win.buildContent();
		// 「成熟时间：<font color="#0099FF">24</font> 小时」整行逐字
		//（cropGrow[4]=86400/3600，修复前红）
		Assert.isTrue(html.indexOf("成熟时间：<font color=\"#0099FF\">24</font> 小时") >= 0,
			"成熟时间行整行落 24（cropGrow[4]/3600，BuySeedWindow.as:177）——下标 4 即"
			+ "成熟周期档（nc_data.php:6020 行 cropGrow 倒数第二档）；修复前 cropTime "
			+ "stub \"\" 红");
		// 负例钉：末档 2000000000 是哨兵不是成熟线（idState 的档位表同形——
		// 末档垫无上限），错取下标 5 出 555555。无出处负例防回归
		Assert.isTrue(html.indexOf("555555") < 0,
			"成熟时间不得是 cropGrow[5]/3600=555555（nc_data.php:6020 行 cropGrow 末档 "
			+ "2000000000 是哨兵档非成熟线——钉死下标 4 防串行）；无出处负例防回归");
		// 不得用 cropGrow[3]=64800/3600=18 当成熟时间（下标抄错一位的对照钉）
		Assert.isTrue(html.indexOf("成熟时间：<font color=\"#0099FF\">18</font> 小时") < 0,
			"成熟时间不得是 cropGrow[3]/3600=18（下标串行防错对照，nc_data.php:6020 行 "
			+ "cropGrow 下标 3=64800）");
	}

	// cropTime 为 "" 时 buildContent 不出「季作物」/「成熟时间」（对照：
	// 修复前现状的负面语义——实现补全后本断言对「查无作物」仍须成立）。
	// 防实现把空 cropGrow 行也拼出「季作物<br>成熟时间：0</font>」的反例。
	// cId 9999 不在 crops → cropTime "" → length>4 永假 → 两行全缺。
	public function test_buildContent_unknown_crop_no_season_rows():Void {
		pinCrops();
		var payload = grassPayload();
		Reflect.setField(payload, "cId", 9999);
		var win = fakeWindowWith(payload);
		var html = win.buildContent();
		Assert.isTrue(html.indexOf("季作物") < 0,
			"查无作物（cropTime \"\"）时不出『季作物』（cropGrow 拆段不足 5，"
			+ "BuySeedWindow.as:176 的 length>4 门）；对照锚点，修复前亦绿");
		Assert.isTrue(html.indexOf("成熟时间：") < 0,
			"查无作物时不出『成熟时间：』行；对照锚点，修复前亦绿");
	}

	// ============ issue #467 追加用例（write-tests，对照锚点）============

	// issue #467 现象节「少了第一行『作物类型：一季作物』」的内容侧锚点：
	// 牧草详情串本身永远以作物类型行开头（BuySeedWindow.as:173-178 拼串
	// 模板首行在前，其后才是成熟时间/预计产量等行），购买窗里看不到它
	// 是 openfl 给 htmlText 落光标到文末、排版收尾把 scrollV 滚到光标行
	// 所致（滚动面的契约钉在 test/shim/HtmlTextFirstLineTest.hx）——本用例
	// 钉死「首行＝作物类型」，防后续改动把行序重排后滚动判据失去前提。
	// 既有各用例只断 indexOf(...) >= 0（包含），首行位置从未被钉。
	// 对照锚点：#327 修复后本断言即绿（issue #467 不改 buildContent）。
	public function test_buildContent_grass_first_line_is_crop_type_row():Void {
		pinCrops();
		var win = fakeWindowWith(grassPayload());
		var html = win.buildContent();
		Assert.equals(0, html.indexOf("作物类型：一季作物"),
			"牧草详情串第 0 位起就是『作物类型：一季作物』（getChineseNum(1)=\"一\"，"
			+ "BuySeedWindow.as:173 + :176-178 的「季作物」追加；issue #467 现象节的内容侧锚点"
			+ "——窗口里看不到是滚动所致，非拼串缺行）；对照锚点");
		Assert.equals("作物类型：一季作物", html.substr(0, html.indexOf("<br")),
			"第一个 <br 前的整行是『作物类型：一季作物』（行序防重排钉：作物类型行永远第一，"
			+ "其后才是成熟时间/预计产量等——BuySeedWindow.as:173-183 模板行序）；对照锚点");
	}
}
