package tools;

import tools.SceneShotTypes.ShotSpec;
import tools.SceneShotTypes.StepSpec;

/**
 * T1b 场景视觉对拍——连拍规格判定（issue #59；write-tests 阶段为 stub，
 * 契约由 test/tools/SceneShotPlanTest.hx 钉死，implement 原地填充）。场景
 * 声明 checkpoint 的视觉键（screenshot/burst）→ ShotSpec；场景 → 逐步
 * 拍法。只做数据进出，不碰文件（场景 JSON 的读写归运行器 scenario.mjs）。
 *
 * 契约（// issue #59；verification.md「场景连拍与运动能量曲线」节的
 * 转述，docs 仓库容器外不可达同 #56）：
 * - checkpoint 未声明视觉键（含 checkpoint 为 null）＝ screenshot 单张
 *   （「未声明的默认单张」）——既有场景不加视觉键也在视觉门里，加
 *   burst 键算加严（issue #59 边界：场景只能加检查点不能删改既有判定）。
 * - "screenshot" == true → 单张；值非 true（false/字符串/数字等错值
 *   形态）抛 haxe.Exception 且消息含 "screenshot"——显式声明必须可用，
 *   错值静默落回默认会让「想要连拍写成错键」悄悄丢判定（门禁缺拍）。
 * - "burst" = { "intervalMs": ≥1, "count": ≥2 } → 连拍。count < 2 抛
 *   （能量曲线至少一个相邻对；单张语义走 screenshot）；intervalMs < 1
 *   抛（同频率连拍的间隔必须为正）；burst 非对象、两键缺一、值非整数
 *   （字符串/浮点）都抛，消息含 "连拍"。
 * - screenshot 与 burst 同时出现抛（二义声明，归一条判定路径的声明不
 *   该有两读），消息含 "连拍"。
 * - 场景级 specsOfScenario：按 steps 顺序逐步出 StepSpec（步的
 *   checkpoint 缺失＝未声明默认单张）；scenario 为 null 或无 steps 返回
 *   []；步内声明错误原样上抛（先炸，不静默跳步）。
 */
class SceneShotPlan {
	/** checkpoint（场景声明解析后的对象）的视觉声明 → 拍法（语义见类头）。 */
	static public function specOfCheckpoint(checkpoint:Dynamic):ShotSpec {
		var hasScreenshot = false;
		var hasBurst = false;
		var hasTopRegion = false;
		if (checkpoint != null && Reflect.isObject(checkpoint) && !Std.isOfType(checkpoint, Array)) {
			hasScreenshot = Reflect.hasField(checkpoint, "screenshot");
			hasBurst = Reflect.hasField(checkpoint, "burst");
			hasTopRegion = Reflect.hasField(checkpoint, "region");
		}
		if (hasTopRegion) {
			// region 只属于连拍（burst 键内的可选子键，// issue #112）：
			// checkpoint 顶层的 region 是错挂——单张没有相邻对、无曲线可收。
			// 按 screenshot 错值同一条路径炸（复用既有校验通道，不另造），
			// 静默当无区域等于门禁缺拍
			throw new haxe.Exception("screenshot 单张没有相邻对/能量曲线可收：region 只能声明在 burst 键内，checkpoint 顶层的 region 是错挂（显式声明的错值必须炸，不静默当无区域）");
		}
		if (hasScreenshot && hasBurst) {
			throw new haxe.Exception("二义声明：checkpoint 同时给了 screenshot 与 burst（单张走 screenshot、连拍走 burst，声明不该有两读）");
		}
		if (hasScreenshot) {
			var v:Dynamic = Reflect.field(checkpoint, "screenshot");
			if (v != true) {
				throw new haxe.Exception('screenshot 声明的值必须为 true（收到 ${Std.string(v)}：显式声明必须可用，错值静默落回默认会让「想要连拍写成错键」悄悄丢判定）');
			}
			return {kind: "screenshot", intervalMs: 0, count: 1};
		}
		if (hasBurst) {
			var burst:Dynamic = Reflect.field(checkpoint, "burst");
			if (burst == null || !Reflect.isObject(burst) || Std.isOfType(burst, Array)) {
				throw new haxe.Exception("连拍声明 burst 必须是对象 {intervalMs, count}（收到 " + Std.string(burst) + "）");
			}
			var intervalMs:Dynamic = Reflect.field(burst, "intervalMs");
			var count:Dynamic = Reflect.field(burst, "count");
			if (!isIntValue(intervalMs)) {
				throw new haxe.Exception('连拍声明 burst.intervalMs 必须是整数（收到 ${Std.string(intervalMs)}）');
			}
			if (!isIntValue(count)) {
				throw new haxe.Exception('连拍声明 burst.count 必须是整数（收到 ${Std.string(count)}）');
			}
			if (intervalMs < 1) {
				throw new haxe.Exception('连拍声明 burst.intervalMs 必须 ≥ 1（收到 ${intervalMs}：同频率连拍的间隔必须为正）');
			}
			if (count < 2) {
				throw new haxe.Exception('连拍声明 burst.count 必须 ≥ 2（收到 ${count}：能量曲线至少要一个相邻对，单张语义走 screenshot）');
			}
			var spec:ShotSpec = {kind: "burst", intervalMs: intervalMs, count: count};
			if (Reflect.hasField(burst, "region")) {
				spec.region = parseRegion(Reflect.field(burst, "region"));
			}
			return spec;
		}
		// 未声明的默认单张（含 checkpoint 为 null / 无视觉键——既有场景不加键也在视觉门里）
		return {kind: "screenshot", intervalMs: 0, count: 1};
	}

	/** burst.region 声明 → Region（// issue #112）：四键齐全且整数、
	 * width/height ≥ 1、x/y ≥ 0，逐字进 spec。错形态抛消息含 区域——显式
	 * 声明的错值必须炸，不静默当无区域（错字静默丢判定等于门禁缺拍）。
	 * 越出帧边界不在解析层判（帧尺寸运行时才知），归 MotionEnergy.curveRegion。 */
	static function parseRegion(region:Dynamic):tools.SceneShotTypes.Region {
		if (region == null || !Reflect.isObject(region) || Std.isOfType(region, Array)) {
			throw new haxe.Exception('连拍区域声明 burst.region 必须是对象 {x, y, width, height}（收到 ${Std.string(region)}）');
		}
		for (key in ["x", "y", "width", "height"]) {
			if (!Reflect.hasField(region, key)) {
				throw new haxe.Exception('连拍区域声明 burst.region 缺 ${key}（四键齐全才是合法矩形，缺键静默当无区域等于门禁缺拍）');
			}
			if (!isIntValue(Reflect.field(region, key))) {
				throw new haxe.Exception('连拍区域声明 burst.region.${key} 必须是整数（收到 ${Std.string(Reflect.field(region, key))}：像素坐标没有小数口径）');
			}
		}
		// 积分性已逐键判过（含 js 的浮点整数形态），Std.int 收口双目标一致
		var x:Int = Std.int(Reflect.field(region, "x"));
		var y:Int = Std.int(Reflect.field(region, "y"));
		var width:Int = Std.int(Reflect.field(region, "width"));
		var height:Int = Std.int(Reflect.field(region, "height"));
		if (width < 1 || height < 1) {
			throw new haxe.Exception('连拍区域声明 burst.region 宽高必须 ≥ 1（收到 ${width}x${height}：无像素口径的区域不是合法声明）');
		}
		if (x < 0 || y < 0) {
			throw new haxe.Exception('连拍区域声明 burst.region 坐标必须 ≥ 0（收到 x=${x} y=${y}：半开口径下负坐标无像素意义）');
		}
		return {x: x, y: y, width: width, height: height};
	}

	/** 场景（tools/scenarios/<name>.json 的解析结果）→ 逐步拍法，按步序。 */
	static public function specsOfScenario(scenario:Dynamic):Array<StepSpec> {
		var steps:Dynamic = scenario == null ? null : Reflect.field(scenario, "steps");
		if (steps == null) {
			return [];
		}
		var out:Array<StepSpec> = [];
		var n:Int = steps.length;
		for (i in 0...n) {
			var step:Dynamic = steps[i];
			// 步内声明错误原样上抛（先炸，不静默跳步——跳步丢的是判定）
			out.push({step: Std.string(Reflect.field(step, "name")), spec: specOfCheckpoint(Reflect.field(step, "checkpoint"))});
		}
		return out;
	}

	/** 数值积分判定（跨目标一致）：eval 上 Int/Float 分家、js 上同为 number——
	 * 两条目标语义合并成「是数且积分」：字符串/布尔/null 都不是，2.5 不是，
	 * 2 是。js 的 JSON.parse 出来的整数与浮点都进 Float 分支积分再判。 */
	static function isIntValue(v:Dynamic):Bool {
		if (v == null || Std.isOfType(v, String) || Std.isOfType(v, Bool)) {
			return false;
		}
		if (Std.isOfType(v, Int) && !Std.isOfType(v, Float)) {
			return true; // eval 的真 Int
		}
		if (Std.isOfType(v, Float)) {
			var f:Float = cast v;
			return Math.floor(f) == f; // js 的 number（含 JSON 浮点）积分再判
		}
		return false;
	}
}
