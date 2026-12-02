package;

import haxe.Json;
import sys.io.File;
import utest.Assert;

/**
 * 种植场景收获步连拍能量曲线的判定契约（issue #111，write-tests 阶段）：
 * 收获飘字帧驱动动画「在动」的机器钉——连拍能量曲线**每点 > 0**。
 *
 * 出处：
 * - 契约文本：tools/scenarios/plant.json:56（harvest 步 desc：应答触发
 *   FarmLandsView.onHarvestData openFloat → HarvestAnimation 收获飘字，
 *   苗图 + 金色 +16、ENTER_FRAME 缓升 easingY 0.2，「连拍 8 张×200ms
 *  （间隔泵 12 帧，framesForMs(200)=12）覆盖整段上浮，能量曲线>0 即
 *   在动，冻住注入归零必须红」）+ 拍法声明 plant.json:67
 *   burst {"intervalMs": 200, "count": 8}；
 * - 动画帧语义：legacy/decompiled/main3_v_221/scripts/common/view/
 *   floating/HarvestAnimation.as:55-64（_currentValue 自 59 向 60 收敛
 *   ×0.2、每帧 y 降 60-_currentValue、< 0 摘帧听自关——23 帧内必然逐帧
 *   有位移）；
 * - 曲线语义与形状规则（帧数 = count、曲线点数 = count-1、曲线点 =
 *   相邻帧变化像素数）：tools/scenario.mjs 头注的格式契约（:73-76）
 *   与 MotionEnergy（test/tools/MotionEnergyTest.hx 钉死计数语义，
 *   // issue #59）；
 * - 记录路径与形状（visual.kind/intervalMs/count/frames/curve 五件）：
 *   tools/scenario.mjs:63-80 的格式契约。
 *
 * 判定立场（// issue #111）：连拍能量曲线每点 > 0 是「覆盖窗口内画面
 * 始终在动」的必要条件——冻住的回归形态（相邻帧差归零，#59 注入自检
 * 的判定点）任何一点变 0 必须红。本用例对现行基线即绿（现行基线七
 * 点全 > 0）——回归护网立场同 #93 PropertyTextTest；#111 修复落地后
 * implement 重建基线（--update-record），本钉继续守门。曲线的**数值**
 * 不钉（基线深比由场景运行器自己判，recordMatches 逐帧指纹+逐点曲线，
 * scenario.mjs:86-89），这里只钉形状（帧数/点数对齐 count）与每点 > 0
 * 的运动性判定。
 */
class HarvestBurstCurveContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/plant.json";
	static final RECORD_PATH:String = "tools/scenarios/plant.record.json";

	public function new() {}

	static function loadJson(path:String):Dynamic {
		try {
			return Json.parse(File.getContent(path));
		} catch (e:Dynamic) {
			Assert.fail('读不到 $path（测试须从仓库根目录跑）：$e');
			return null;
		}
	}

	static function stepByName(scenario:Dynamic, name:String):Dynamic {
		for (step in (scenario.steps : Array<Dynamic>)) {
			if (step.name == name) {
				return step;
			}
		}
		Assert.fail('场景里没有 $name 步');
		return null;
	}

	// 场景声明侧：harvest 步的连拍拍法逐字钉死（plant.json:67）——曲线
	// 的形状语义（8 帧 7 点、200ms × 12 帧间隔）都从这两个数派生，拍法
	// 被改弱（count 变小/变单张）曲线判定就失去覆盖窗口
	public function test_harvest_step_declares_burst_eight_shots_at_200ms() {
		var scenario = loadJson(SCENARIO_PATH);
		if (scenario == null) {
			return;
		}
		var step = stepByName(scenario, "harvest");
		var burst:Dynamic = Reflect.field(step.checkpoint, "burst");
		Assert.isTrue(burst != null, "harvest 步 checkpoint 必须声明 burst（plant.json:67，// issue #59）");
		if (burst == null) {
			return;
		}
		Assert.equals(200, Reflect.field(burst, "intervalMs"),
			"intervalMs 200（plant.json:67；间隔泵 12 帧 framesForMs(200)=12，plant.json:56 desc）");
		Assert.equals(8, Reflect.field(burst, "count"),
			"count 8（plant.json:67；覆盖整段上浮——easingY 0.2 自 59 收敛到 0 以下约 23 帧自关，HarvestAnimation.as:55-64）");
	}

	// 基线侧形状：harvest 步 visual 段五件齐全、kind 是 burst、intervalMs/
	// count 与声明侧一致、帧数 == count、曲线点数 == count - 1（记录对齐
	// 门 recordMatches 的同一条规则，scenario.mjs:73-76）
	public function test_record_harvest_burst_shape_matches_declaration() {
		var record = loadJson(RECORD_PATH);
		if (record == null) {
			return;
		}
		var step = stepByName(record, "harvest");
		var v:Dynamic = Reflect.field(step, "visual");
		Assert.isTrue(v != null, "harvest 步必须录有 visual 段（缺 = 记录没录上，不许静默绿，scenario.mjs:90-91）");
		if (v == null) {
			return;
		}
		Assert.equals("burst", Reflect.field(v, "kind"), "kind=burst（scenario.mjs:74；harvest 步是连拍非单张）");
		Assert.equals(200, Reflect.field(v, "intervalMs"), "intervalMs 与 plant.json:67 声明一致");
		Assert.equals(8, Reflect.field(v, "count"), "count 与 plant.json:67 声明一致");
		var frames:Array<Dynamic> = Reflect.field(v, "frames");
		var curve:Array<Dynamic> = Reflect.field(v, "curve");
		Assert.equals(8, frames.length, "帧数 = count（scenario.mjs:73-76 的对齐规则）");
		Assert.equals(7, curve.length, "曲线点数 = count - 1（同一条规则；screenshot 1 帧 0 点同款推导）");
	}

	// **每点 > 0**（// issue #111 钉死的核心判定）：连拍覆盖窗口内画面
	// 始终在动——收获飘字 ENTER_FRAME 缓升（easingY 0.2 自 59 收敛，
	// HarvestAnimation.as:55-64）+ 金币雨等场景动效在 8×200ms 窗口内
	// 必然产生相邻帧差；任何一点归零 = 冻住的回归形态（#59 注入自检的
	// 判定基点：「原版在动、移植版冻住」在曲线上立刻分叉，MotionEnergyTest
	// 类头）
	public function test_harvest_burst_curve_every_point_positive() {
		var record = loadJson(RECORD_PATH);
		if (record == null) {
			return;
		}
		var step = stepByName(record, "harvest");
		var v:Dynamic = Reflect.field(step, "visual");
		Assert.isTrue(v != null, "harvest 步必须录有 visual 段");
		if (v == null) {
			return;
		}
		var curve:Array<Dynamic> = Reflect.field(v, "curve");
		Assert.equals(7, curve.length, "曲线点数 = count - 1（形状前置，点位置全才有意义）");
		for (i in 0...curve.length) {
			var point:Float = curve[i];
			Assert.isTrue(point > 0,
				'连拍能量曲线第 $i 点必须 > 0（实际 $point）——冻住归零即 #111 回归形态'
				+ '（plant.json:56 desc 契约 + HarvestAnimation.as:55-64 帧驱动缓升）');
		}
	}
}
