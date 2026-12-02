package tools;

import tools.SceneShotTypes.ShotSpec;
import tools.SceneShotTypes.StepSpec;
import utest.Assert;

/**
 * 连拍规格判定的区域维度纯逻辑（issue #112，write-tests 阶段对现行
 * SceneShotPlan 失败——它不解析 region 键）。被测 tools.SceneShotPlan
 * 只做数据进出，不碰文件/显示对象（场景 JSON 的解析归运行器，这里喂
 * 解析后的 Dynamic 形状）。ShotSpec.region 的 @:optional 声明面已在
 * tools/tools/SceneShotTypes.hx 落地（write-tests 交付的最小类型面），
 * 解析逻辑由 implement 原地填充。
 *
 * 期望值出处：
 * - region 是 burst 键内的可选子键 {x, y, width, height}：// issue #112
 *   （顶栏附属飘字 x100,y60/x240,y17（PersonInfo.as:506-510/:518-522
 *   的 openFloat 调用）的可判定信号——全帧曲线被地块/场景动效淹没，
 *   区域内能量曲线才是机器钉；issue 给定判定区 x80-420/y10-80 的半开
 *   像素口径即 x:80,y:10,width:340,height:70）。
 * - 「未声明 region → spec.region 恒 null，既有判定一字不动」：
 *   tools/tools/SceneShotTypes.hx ShotSpec.region 头注（两侧同构，缺省
 *   值不进声明也不进记录——issue #59 边界「只能加严不能删改既有判定」
 *   的区域维度版），// issue #112。
 * - 形状校验（四键齐全且整数、width/height ≥ 1、x/y ≥ 0——错形态抛
 *   haxe.Exception 且消息含 区域）：原版没有的工具行为，// issue #112
 *   （契约钉死：显式声明的错值必须炸，不静默当无区域——错字静默丢
 *   判定等于门禁缺拍，SceneShotPlan 的 连拍/screenshot 错值校验同款
 *   立场）。越出帧边界不在解析层判（帧尺寸运行时才知），归
 *   MotionEnergy.curveRegion（MotionEnergyRegionTest 钉）。
 * - region 只属于连拍：screenshot 单张没有相邻对、无曲线可收（能量
 *   曲线语义见 SceneShotTypes EnergyCurve 头注）——screenshot 声明带
 *   region 是二义/错挂，按 screenshot 错值同一条路径炸（消息含
 *   screenshot，复用既有校验通道不另造）。
 */
class SceneShotPlanRegionTest {
	public function new() {}

	// ---- 未声明 region：spec.region 恒 null（既有判定一字不动） ----

	function test_burst_without_region_yields_null_region() {
		var rows:Array<{src:String, cp:Dynamic}> = [
			{src: "plant.json 现行连拍形态（无 region 键）", cp: {burst: {intervalMs: 200, count: 8}}},
			{src: "最小合法连拍", cp: {burst: {intervalMs: 1, count: 2}}}
		];
		for (r in rows) {
			var spec:ShotSpec = SceneShotPlan.specOfCheckpoint(r.cp);
			Assert.equals("burst", spec.kind, r.src);
			Assert.isNull(spec.region,
				r.src + "：未声明 region → spec.region 恒 null（两侧同构，缺省值不进声明也不进记录，// issue #112）");
		}
		// 单张/默认路径同样恒 null（region 不属于单张语义）
		Assert.isNull(SceneShotPlan.specOfCheckpoint({screenshot: true}).region, "screenshot 无 region 键 → null");
		Assert.isNull(SceneShotPlan.specOfCheckpoint({}).region, "未声明视觉键（默认单张）→ null");
	}

	// ---- 合法 region：逐字进 spec ----

	function test_valid_region_parsed_verbatim() {
		// issue #112 给定判定区的半开像素口径（x80-420/y10-80 → x:80,y:10,
		// width:340,height:70）+ 一般形态两例
		var rows:Array<{src:String, region:Dynamic, x:Int, y:Int, width:Int, height:Int}> = [
			{
				src: "issue #112 给定区（附属飘字位 x80-420/y10-80）",
				region: {x: 80, y: 10, width: 340, height: 70},
				x: 80, y: 10, width: 340, height: 70
			},
			{src: "原点起 1×1（最小合法）", region: {x: 0, y: 0, width: 1, height: 1}, x: 0, y: 0, width: 1, height: 1},
			{src: "一般形态", region: {x: 3, y: 7, width: 11, height: 13}, x: 3, y: 7, width: 11, height: 13}
		];
		for (r in rows) {
			var spec:ShotSpec = SceneShotPlan.specOfCheckpoint({burst: {intervalMs: 200, count: 8, region: r.region}});
			Assert.equals("burst", spec.kind, r.src);
			Assert.notNull(spec.region, r.src + "：声明了 region 必须进 spec");
			if (spec.region == null) {
				continue;
			}
			Assert.equals(r.x, spec.region.x, r.src + "：x 逐字");
			Assert.equals(r.y, spec.region.y, r.src + "：y 逐字");
			Assert.equals(r.width, spec.region.width, r.src + "：width 逐字");
			Assert.equals(r.height, spec.region.height, r.src + "：height 逐字");
			// 既有连拍参数不被区域键挤掉（issue #59 边界：只能加严不能删改）
			Assert.equals(200, spec.intervalMs, r.src + "：intervalMs 不动");
			Assert.equals(8, spec.count, r.src + "：count 不动");
		}
	}

	// ---- region 校验：错形态必须炸（消息含 区域），不静默当无区域 ----

	function test_region_validation_throws() {
		var rows:Array<{src:String, region:Dynamic}> = [
			{src: "region 不是对象", region: true},
			{src: "region 是数组", region: [80, 10, 340, 70]},
			{src: "缺 x", region: {y: 10, width: 340, height: 70}},
			{src: "缺 y", region: {x: 80, width: 340, height: 70}},
			{src: "缺 width", region: {x: 80, y: 10, height: 70}},
			{src: "缺 height", region: {x: 80, y: 10, width: 340}},
			{src: "x 是字符串", region: {x: "80", y: 10, width: 340, height: 70}},
			{src: "y 是浮点", region: {x: 80, y: 10.5, width: 340, height: 70}},
			{src: "width 是字符串", region: {x: 80, y: 10, width: "340", height: 70}},
			{src: "height 是浮点", region: {x: 80, y: 10, width: 340, height: 70.5}},
			{src: "width=0（无像素口径）", region: {x: 80, y: 10, width: 0, height: 70}},
			{src: "width 为负", region: {x: 80, y: 10, width: -340, height: 70}},
			{src: "height=0", region: {x: 80, y: 10, width: 340, height: 0}},
			{src: "height 为负", region: {x: 80, y: 10, width: 340, height: -70}},
			{src: "x 为负（越出左界——半开口径下负坐标无像素意义）", region: {x: -1, y: 10, width: 340, height: 70}},
			{src: "y 为负", region: {x: 80, y: -1, width: 340, height: 70}}
		];
		for (r in rows) {
			var msg:String = null;
			try {
				SceneShotPlan.specOfCheckpoint({burst: {intervalMs: 200, count: 8, region: r.region}});
			} catch (e:haxe.Exception) {
				msg = e.message;
			}
			Assert.isTrue(msg != null && StringTools.contains(msg, "区域"),
				r.src + "：须抛消息含 区域 的 haxe.Exception（显式声明的错值必须炸，不静默当无区域——错字静默丢判定等于门禁缺拍，// issue #112）");
		}
	}

	// ---- region 只属于连拍：单张挂 region 按 screenshot 错值路径炸 ----

	function test_region_on_screenshot_throws() {
		var msg:String = null;
		try {
			SceneShotPlan.specOfCheckpoint({screenshot: true, region: {x: 80, y: 10, width: 340, height: 70}});
		} catch (e:haxe.Exception) {
			msg = e.message;
		}
		Assert.isTrue(msg != null && StringTools.contains(msg, "screenshot"),
			"screenshot 单张挂 region：须抛消息含 screenshot 的 haxe.Exception（单张没有相邻对、无曲线可收——错挂按 screenshot 错值同一条路径炸，不另造通道，// issue #112）");
	}

	// ---- 场景级：region 解析随 StepSpec 逐字携带，步内错区域原样上抛 ----

	function test_specs_of_scenario_carries_region_per_step() {
		// 合成场景（形状沿 plant.json）：harvest 步连拍带 region（issue
		// #112 的 plant 扩容形态），enter 步默认单张 region 恒 null
		var enter:Dynamic = {name: "enter", action: {type: "waitForReady"}, checkpoint: {requests: [], state: {}}};
		var harvest:Dynamic = {name: "harvest", action: {type: "clickLand"},
			checkpoint: {requests: [], burst: {intervalMs: 200, count: 8, region: {x: 80, y: 10, width: 340, height: 70}}}};
		var scenario:Dynamic = {name: "syn", steps: [enter, harvest]};
		var specs:Array<StepSpec> = SceneShotPlan.specsOfScenario(scenario);
		Assert.equals(2, specs.length, "每步一个拍法");
		if (specs.length != 2) {
			return;
		}
		Assert.isNull(specs[0].spec.region, "enter 未声明视觉键 → region 恒 null");
		Assert.notNull(specs[1].spec.region, "harvest 声明了 region 必须随 StepSpec 携带");
		if (specs[1].spec.region != null) {
			Assert.equals(80, specs[1].spec.region.x, "x 逐字随步骤携带");
			Assert.equals(340, specs[1].spec.region.width, "width 逐字随步骤携带");
		}
	}

	function test_specs_of_scenario_propagates_bad_region() {
		// 步内的区域声明错误原样上抛（先炸，不静默跳步——跳步丢的是判定，
		// SceneShotPlan 类头同一条规矩）
		var step:Dynamic = {name: "boom", action: {type: "clickLand"},
			checkpoint: {burst: {intervalMs: 200, count: 8, region: {x: 80, y: 10, width: 0, height: 70}}}};
		var scenario:Dynamic = {name: "bad", steps: [step]};
		var msg:String = null;
		try {
			SceneShotPlan.specsOfScenario(scenario);
		} catch (e:haxe.Exception) {
			msg = e.message;
		}
		Assert.isTrue(msg != null && StringTools.contains(msg, "区域"),
			"场景级解析须上抛步内区域声明错误（消息含 区域）");
	}
}
