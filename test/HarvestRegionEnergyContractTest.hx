package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 收获单收场景（plant）的区域能量契约门（issue #112，write-tests 阶段
 * ——plant.json 的 region 声明与 plant.record.json 的 regionCurve 都
 * 还不存在，本文件**预期失败**）：顶栏附属飘字（金币/经验，
 * PersonInfo.as:506-510 的 x100,y60 与 :518-522 的 x240,y17）的可判定
 * 信号。
 *
 * issue #112 原文（「单收飘字补强」节）：「连拍前两张在 x80-420/y10-80
 * 区（附属飘字位）必须有能量」——这句话写进 plant.json 收获步 desc
 * 契约注释（人读），并由本文件钉成机器断言：声明侧 burst 键带 region
 * {x:80, y:10, width:340, height:70}（半开 [80,420)×[10,80)，即
 * 「x80-420/y10-80 区」的像素口径）；记录侧 harvest 步 visual 段带
 * region 回声（两侧同构，sceneShot 两侧同构契约的场景级先例）与
 * regionCurve 数组（长度 = count-1，与全帧 curve 同一条对齐规则），
 * regionCurve[0] > 0。
 *
 * 为什么是全帧曲线之外的第二条曲线：全帧 curve 被地块收获飘字
 *（HarvestAnimation.as:55-64 的 ENTER_FRAME 缓升）与场景底噪淹没，
 * 「附属飘字在动」在全帧曲线上不可分离；区域内曲线才是机器钉
 *（issue #112 的判定立场——x80-420/y10-80 区内没有地块动效，能量
 * 只能来自顶栏附属飘字）。
 *
 * 坐标出处（逐字，不再派生——issue 给定区即契约）：
 * - FLOAT_TYPE_MONEY payload x:100 y:60（PersonInfo.as:506-510 的
 *   openFloat 调用）——(100,60) ∈ [80,420)×[10,80)；
 * - FLOAT_TYPE_EXP payload x:240 y:17（PersonInfo.as:518-522 的
 *   openFloat 调用）——(240,17) ∈ [80,420)×[10,80)。
 * 收获应答不带 money 键（farmlandstatus_harvest.php:95 echo 行无
 * money——对比 water echo farmlandstatus_water.php:65 "money":2），
 * plant 场景里金币附属飘字不点（无差值）。经验侧逐环：uid=1 初始
 * exp=0（fixture mync-user-run.json）→ 种植应答 exp=2
 *（farmlandstatus_planting.php:79）是账户首次经验变动，面板 _exp=0
 *（ctor 初值 PersonInfo.as:71）被 :516 的 _exp != 0 守卫压住不开飘
 *（尾段 :525 同步为 2）；浇水应答 exp=2（farmlandstatus_water.php:65，
 * 2→4）时 _exp=2 过守卫——浇水步自己开一枚 AddExpFloating；收获应答
 * exp=15（farmlandstatus_harvest.php:95 echo cropExp，白萝卜
 * cropstype.php:5 cropExp=15，4→19）时 _exp=4≠0 → FLOAT_TYPE_EXP
 * 开飘，(240,17) 落在区域内——区域内首点能量正是这枚附属飘字的机器钉
 *（客户端链环：FarmLandModel.as:1188-1217 种植应答 parseInt(exp) →
 * :1217 updateHostAccount；浇水 :241 同款；Session.as:377 累加 → :412
 * MSG_HOST_CHANGED → UIController.hx:446 挂听 → updateHostInfo →
 * EVENT_PLAYER_ACCOUNT_CHANGED——write-tests 对 legacy 链的推断，
 * 逐环出处如上）。
 *
 * 契约格式沿用 tools/scenario.mjs 头注与 test/ScenarioRunnerContractTest.hx
 * /test/HarvestBurstCurveContractTest.hx（判定语义不改，只加区域维度）。
 */
class HarvestRegionEnergyContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/plant.json";
	static final RECORD_PATH:String = "tools/scenarios/plant.record.json";

	public function new() {}

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			Assert.fail('${what}缺失：${path}');
			return null;
		}
		return Json.parse(File.getContent(path));
	}

	static function harvestStep(steps:Array<Dynamic>):Dynamic {
		for (st in steps) {
			if (Std.string(Reflect.field(st, "name")) == "harvest") {
				return st;
			}
		}
		return null;
	}

	// ---------------------------------------------------------------- 场景声明侧

	// 收获步 burst 声明带 region 键：x80-420/y10-80 的半开像素口径
	// {x:80, y:10, width:340, height:70}（issue #112 给定区——宽 420-80
	// =340、高 80-10=70）。区域形状的四键整数/宽高 ≥1/坐标非负校验归
	// SceneShotPlan（SceneShotPlanRegionTest 钉解析层），这里只钉场景
	// 级逐字值。
	public function test_plant_harvest_burst_declares_region_covering_accessory_float_zone() {
		var scenario = loadJson(SCENARIO_PATH, "plant 场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null) {
			return;
		}
		var st = harvestStep(steps);
		Assert.notNull(st, "plant 场景有 harvest 步");
		if (st == null) {
			return;
		}
		var burst:Dynamic = Reflect.field(Reflect.field(st, "checkpoint"), "burst");
		Assert.notNull(burst, "harvest 步 checkpoint 有 burst（plant.json 既有连拍声明）");
		if (burst == null) {
			return;
		}
		var region:Dynamic = Reflect.field(burst, "region");
		Assert.notNull(region, 'burst 必须声明 region（issue #112「x80-420/y10-80 区（附属飘字位）必须有能量」的机器口径——半开 [80,420)×[10,80)）');
		if (region == null) {
			return;
		}
		Assert.equals(80, Reflect.field(region, "x"),
			"region.x=80（issue #112 给定区 x80-420 左端；FLOAT_TYPE_MONEY x:100（PersonInfo.as:507）与 FLOAT_TYPE_EXP x:240（:519）都落在其中）");
		Assert.equals(10, Reflect.field(region, "y"),
			"region.y=10（issue #112 给定区 y10-80 上端——顶栏附属飘字位）");
		Assert.equals(340, Reflect.field(region, "width"),
			"region.width=340（半开 [80,420)：420-80=340）");
		Assert.equals(70, Reflect.field(region, "height"),
			"region.height=70（半开 [10,80)：80-10=70）");
		// 既有连拍参数不许被区域声明挤掉（issue #59 边界：只能加严不能删改）
		Assert.equals(200, Reflect.field(burst, "intervalMs"), "intervalMs 200 不动（#59/#111 既有连拍窗）");
		Assert.equals(8, Reflect.field(burst, "count"), "count 8 不动（同上）");
	}

	// desc 契约注释：issue #112 要求「这句话写进场景 desc 契约注释」——
	// 人读的判定意图与机器钉同源，desc 里必须出现给定区坐标字面
	public function test_plant_harvest_step_desc_carries_region_energy_contract() {
		var scenario = loadJson(SCENARIO_PATH, "plant 场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null) {
			return;
		}
		var st = harvestStep(steps);
		Assert.notNull(st, "plant 场景有 harvest 步");
		if (st == null) {
			return;
		}
		var desc = Std.string(Reflect.field(st, "desc"));
		Assert.isTrue(StringTools.contains(desc, "x80-420"),
			'harvest 步 desc 必须写进「x80-420」区坐标字面（issue #112「连拍前两张在 x80-420/y10-80 区（附属飘字位）必须有能量」写进场景 desc 契约注释）');
		Assert.isTrue(StringTools.contains(desc, "y10-80"),
			"harvest 步 desc 必须写进「y10-80」区坐标字面（同上）");
	}

	// ---------------------------------------------------------------- 基线记录侧

	// 记录回声：harvest 步 visual 段带 region（与场景声明逐字一致——两侧
	// 同构，拍法如实携带的报告契约）与 regionCurve 数组（长度 = count-1
	// =7，与全帧 curve 同一条对齐规则，scenario.mjs:73-76 的场景级先例）
	public function test_plant_record_harvest_visual_echoes_region_and_carries_region_curve() {
		var record = loadJson(RECORD_PATH, "plant 基线记录");
		if (record == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		if (steps == null) {
			return;
		}
		var st = harvestStep(steps);
		Assert.notNull(st, "基线有 harvest 步");
		if (st == null) {
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		Assert.notNull(v, "harvest 步必须录有 visual 段（缺 = 记录没录上，不许静默绿，scenario.mjs:90-91）");
		if (v == null) {
			return;
		}
		var region:Dynamic = Reflect.field(v, "region");
		Assert.notNull(region, "visual 必须录有 region 回声（拍法如实携带——两侧同构，sceneShot 契约的场景级先例）");
		if (region == null) {
			return;
		}
		Assert.equals(80, Reflect.field(region, "x"), "回声 region.x 与场景声明逐字一致");
		Assert.equals(10, Reflect.field(region, "y"), "回声 region.y 与场景声明逐字一致");
		Assert.equals(340, Reflect.field(region, "width"), "回声 region.width 与场景声明逐字一致");
		Assert.equals(70, Reflect.field(region, "height"), "回声 region.height 与场景声明逐字一致");
		var rc:Array<Dynamic> = cast Reflect.field(v, "regionCurve");
		Assert.notNull(rc, 'visual 必须录有 regionCurve 数组（区域内能量曲线——「附属飘字在动」的机器钉，issue #112）');
		if (rc == null) {
			return;
		}
		Assert.equals(7, rc.length, 'regionCurve 长度 = count-1 = 7（与全帧 curve 同一条对齐规则，scenario.mjs:73-76），got ${rc.length}');
	}

	// 判定核心：连拍前两张（第 0 个相邻对）区域内必须有能量
	//（regionCurve[0] > 0）——issue #112 原文逐字。区域内没有地块动效，
	// 能量只能来自顶栏附属飘字（经验 +15 的 FLOAT_TYPE_EXP 在 (240,17)
	// 开飘，链环出处见类头）；归零 = 附属飘字冻住/丢帧的回归形态。
	// 其余点不钉 >0：附属飘字上浮时长不归本契约派生（首点是 issue 给定
	// 的判定面，加钉超出 issue 的形状是发明行为）
	public function test_region_curve_first_point_positive() {
		var record = loadJson(RECORD_PATH, "plant 基线记录");
		if (record == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		if (steps == null) {
			return;
		}
		var st = harvestStep(steps);
		if (st == null) {
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		if (v == null) {
			Assert.fail("harvest 步 visual 段缺失");
			return;
		}
		var rc:Array<Dynamic> = cast Reflect.field(v, "regionCurve");
		if (rc == null || rc.length < 1) {
			Assert.fail("regionCurve 缺失或为空（长度须 = count-1 = 7）");
			return;
		}
		var first:Float = rc[0];
		Assert.isTrue(first > 0,
			'连拍前两张在 x80-420/y10-80 区必须有能量（issue #112 原文逐字——区域内能量是 FLOAT_TYPE_EXP 附属飘字在动'
			+ '（x:240,y:17，PersonInfo.as:518-522 的 openFloat 调用）的机器钉；实际 regionCurve[0] = $first，归零即附属飘字冻住/丢帧的回归形态）');
	}
}
