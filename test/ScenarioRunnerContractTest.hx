package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import tools.VisualFingerprintKeys;
import utest.Assert;

/**
 * 场景运行器（issue #17：tools/scenario.mjs 种植场景对拍）的数据契约门。
 *
 * 本门钉的是运行器**可判定的交付物**，不是运行器进程本身：utest 只测纯逻辑
 * （不碰显示对象/网络/真实时间），执行器在 node 里跑 nodeboot 产物、驱动
 * 「进农场→种→浇→收」、拦截 XHR——那由实现阶段真跑产出证据、CI（人工配套）
 * 兜底；issue #17 自己把「改坏一处被 diff 指出」定性为「测试或 PR 说明演示」，
 * diff 算法演示按 PR 说明走。可以在 eval 里钉死的是三份交付物与其相互一致性：
 *
 *   1. tools/scenario.mjs —— issue 点名的运行器本体（// issue #17）。
 *   2. tools/scenarios/plant.json —— 种植场景（V3 种浇收链路，#9 的
 *      drive-chain9 证据链声明式化）：四步，每步 action + 检查点。
 *   3. tools/scenarios/plant.record.json —— 运行器自录基线（请求序列快照
 *      + 每步判定与检查点时刻的界面状态），即 diff 模式的基线格式
 *      （issue：基线格式按新版自录设计）。
 *
 * 格式契约（实现按此构造，键名与路径一字不差；场景声明是判定的输入、基线是
 * 判定的输出，两侧同构）：
 *
 *   plant.json = { "name": "plant", "steps": [ {
 *       "name": "enter|plant|water|harvest",
 *       // 操作步骤：执行器原语。词表归执行器（点工具/设光标/按键/点地块），
 *       // 门只要求 type 是非空字符串——能驱动出基线即证明原语可用
 *       "action": { "type": "<非空>", ... },
 *       "checkpoint": {
 *         // 期望发出的 mod 请求及参数（issue #17）。params 取 POST body 的
 *         // k=v 字面，值一律字符串；判定语义=期望参数逐键字面相等，body 的
 *         // 公共参数（tName/fName 等额外键）不判红
 *         "requests": [ { "mod": "...", "act": "...",
 *                          "params": { "<k>": "<v>" } } ],
 *         // 期望的界面状态断言：地块号 → 模型字段（数值语义）
 *         "state": { "lands": { "<place>": { "cId|cropStatus|humidity": <数> } } }
 *       } } ] }
 *
 *   plant.record.json = {
 *     "scenario": "plant",
 *     // 拦截到的全部 mync mod 请求按发送顺序（mod/act 取 URL 查询、params 取
 *     // POST body 字面）；启动期 getoutput 等额外请求照录、判定不计红；整名
 *     // dispatch 条目（mync.php:176-177 dispatch 拼 mod+'_'+act、act 可选，
 *     // $mod_list 整名条目如 :131 'cgi_fish_index'）URL 字面无 act——act 照录
 *     // 为空串，不得为形状门合成 act（#59 起水模块入场初始化发的 cgi_fish_index
 *     // 即此形态，spec/protocol.json:3574 query="mod=cgi_fish_index"）
 *     "requests": [ { "mod": "...", "act": "...", "params": { "<k>": "<v>" } } ],
 *     // 通过/失败清单 + 检查点时刻实测状态
 *     "steps": [ { "name": "...", "pass": true,
 *                  "state": { "lands": { ... } } } ] }
 *
 * 检查点判定语义（运行器 judge 按此实现；本门按此对三份交付物交叉复验）：
 *   - 每步期望请求在基线 requests 里按步序出现（子序列），期望参数逐键相等；
 *   - 三个操作 act（planting/water/harvest）整份基线恰好各一次；
 *   - 每步 pass==true（完成标准 1「全绿退出」），期望状态字段逐个落地。
 *   基线里出现场景没操作的 farmlandstatus 动作 = 运行器多驱动了一步，判红。
 *
 * 视觉环境指纹键集契约（// issue #113「键漂移静默」防呆，本文件末三个
 * 测试）：
 *   - scenario.mjs 必须声明两条机器可读常量 `VISUAL_FINGERPRINT_KEYS` /
 *     `VISUAL_FINGERPRINT_COVERAGE_KEYS`（采集键集的声明形态——utest 不
 *     能跑 node，键集一致性只能从源码文本提取复验；声明是 visualMeta 构
 *     造的驱动源，杜绝「声明一套采集另一套」）；
 *   - 声明提取值 == tools.VisualFingerprintKeys 的 CANONICAL_* 登记账；
 *   - tools/scenarios/*.record.json 全场景基线的 record.visual 顶层键集与
 *     coverage 子键集 == 同一登记账。登记账要增删指纹键时三方一起改 +
 *     全量重采基线——任何单方漂移都红在这里，不许靠 --update-record
 *     静默换键集。
 *
 * 期望值出处（断言处随消息再标一次）：
 *   - mod 序列（「请求序列与 mync.php 的 mod 定义一致」）：mync.php $mod_list
 *     'user_run' :94（访问农场）、'farmlandstatus_planting' :41、
 *     'farmlandstatus_water' :46、'farmlandstatus_harvest' :39、
 *     'cgi_fish_index' :131（整名条目：dispatch 不拼 act，URL 无 act）；
 *     dispatch 拼 mod+'_'+act 走白名单 mync.php:175-183（act 可选，:176-177）。逐 mod 的 dispatch_query 与参数
 *     规格以 spec/protocol.json（issue #14 的 S1 协议清单，人审过；CLAUDE.md
 *     依据优先级 spec 高于反编译）。
 *   - 地块数值（「参数以 legacy/snapshot uid=1 为准」）：legacy/snapshot/
 *     initialized.sql:5718 uid=1 六块地 status——land0 a=2 b=6 m=16（唯一可收：
 *     farmlandstatus_harvest.php:23-26 守卫 b==6 且 m>=1，land1-3 b=1 全被挡）、
 *     land2 a=2 h=0（唯一可浇：farmlandstatus_water.php:23-25 对 h==1 静默
 *     exit，land1/3 h=1、新种地 planting.php:33 h 置 1）、land4/5 a=0（仅有
 *     空地：farmlandstatus_planting.php:12-13 要求 status[place].a==0）。
 *   - 键映射 a→cId、b→cropStatus、h→humidity：entities/FarmLandTest 逐键
 *     断言（FarmLand.as:187-223 importObject；farmlandstatus_getoutput.php:62
 *     "cId":$a 定死 a 是作物号）。
 *   - 状态转移（应答 echo 的客户端落地）：planting echo farmlandstatus_
 *     planting.php:79 cId:2；water echo :65 humidity:1（farmChange 落
 *     _humidity，FarmLandModel.as:963-971）；harvest :50-53 j+1==maturingTime
 *     （白萝卜=1，cropstype.php:5）→ b=7，echo :94-95 status.cropStatus。
 *   - ownerId：FarmLandModel.as:300-326 buildCommonPostParams 恒带
 *     ownerId=当前 uid；快照 uid=1（uid1_user_run.json user.uId=1）。
 *   - 路径/键名/字符串化等格式细节：// issue #17（原版没有的运行器，按
 *     「基线格式按新版自录设计」授权由本门钉死）。
 */
class ScenarioRunnerContractTest {
	// 交付物路径：scenario.mjs 由 issue #17 点名；场景/基线路径是本门契约
	static final RUNNER_PATH:String = "tools/scenario.mjs";
	static final SCENARIO_PATH:String = "tools/scenarios/plant.json";
	static final RECORD_PATH:String = "tools/scenarios/plant.record.json";
	// issue #108 引导关闭链场景三件套：声明 + 自录基线 + fixtures（echo 形状
	// 出处逐字抄自对应 php，断言消息里再标一次）
	static final GUIDE_SCENARIO_PATH:String = "tools/scenarios/guide.json";
	static final GUIDE_RECORD_PATH:String = "tools/scenarios/guide.record.json";
	static final GUIDE_FIXTURE_WELCOME:String = "tools/nodeboot/fixtures/mync-user-welcome.json";
	static final GUIDE_FIXTURE_ACCEPT:String = "tools/nodeboot/fixtures/mync-task-accept.json";
	static final GUIDE_FIXTURE_UPDATE:String = "tools/nodeboot/fixtures/mync-task-update.json";
	static final GUIDE_FIXTURE_GIFT:String = "tools/nodeboot/fixtures/mync-Feast-getPackageList.json";
	// S1 协议清单（issue #14）：dispatch_query 与参数规格的 spec 侧权威
	static final PROTOCOL_PATH:String = "spec/protocol.json";
	// 全场景基线所在目录（// issue #113 键集契约的枚举面——当前 plant +
	// harvest-all 两份，未来新场景的 *.record.json 自动进门）
	static final SCENARIOS_DIR:String = "tools/scenarios";

	// issue #17「进农场→种→浇→收」四步
	static final STEP_NAMES:Array<String> = ["enter", "plant", "water", "harvest"];

	// record 里允许出现的 farmlandstatus 动作：三个场景操作 + 启动期 getoutput
	// （FarmLandModel.getOutputs 对 step==5 && output==0 的地块在启动窗口发，
	// CropLifecycleLibrariesTest 类头记录的三条 POST；时序不定，不判红）
	static final ALLOWED_FARM_ACTS:Array<String> = ["planting", "water", "harvest", "getoutput"];

	// 四步期望的 mod 请求（每步恰好一条：进农场/种/浇/收各一个主操作）
	static final STEP_REQUESTS:Array<StepReq> = [
		{
			step: "enter",
			mod: "user",
			act: "run",
			params: [],
			src: "mync.php:94 'user_run'（访问自己和别人农场）；spec/protocol.json user_run.dispatch_query mod=user&act=run"
		},
		{
			step: "plant",
			mod: "farmlandstatus",
			act: "planting",
			params: [
				{
					k: "place",
					vs: ["4", "5"],
					src: "farmlandstatus_planting.php:12-13 空地守卫 status[place].a==0；initialized.sql:5718 仅 land4/5 a=0"
				},
				{
					k: "cId",
					vs: ["2"],
					src: "cropstype.php:5 cId=2 白萝卜（#9 V3 链路的种子，drive-chain9 种植步 POST cId=2）"
				}
			],
			src: "mync.php:41 'farmlandstatus_planting'；spec/protocol.json farmlandstatus_planting.dispatch_query mod=farmlandstatus&act=planting"
		},
		{
			step: "water",
			mod: "farmlandstatus",
			act: "water",
			params: [
				{
					k: "place",
					vs: ["2"],
					src: "farmlandstatus_water.php:23-25 h==1 静默 exit → 只剩 land2 a=2 h=0 可浇（initialized.sql:5718）"
				},
				{
					k: "ownerId",
					vs: ["1"],
					src: "spec/protocol.json farmlandstatus_water.params.ownerId required=true；FarmLandModel.as:300-326 恒带 ownerId=当前 uid；快照 uid=1"
				}
			],
			src: "mync.php:46 'farmlandstatus_water'；spec/protocol.json farmlandstatus_water.dispatch_query mod=farmlandstatus&act=water"
		},
		{
			step: "harvest",
			mod: "farmlandstatus",
			act: "harvest",
			params: [
				{
					k: "place",
					vs: ["0"],
					src: "farmlandstatus_harvest.php:23-26 守卫 b==6 且 m>=1；initialized.sql:5718 唯一 land0 b=6 m=16（land1-3 b=1）"
				}
			],
			src: "mync.php:39 'farmlandstatus_harvest'；spec/protocol.json farmlandstatus_harvest.dispatch_query mod=farmlandstatus&act=harvest"
		}
	];

	// 每步检查点的界面状态期望（数值=模型字段语义；plant 的地块读场景声明值）
	static final STEP_STATES:Array<StepState> = [
		{
			step: "enter",
			land: "0",
			field: "cId",
			v: 2,
			src: "initialized.sql:5718 land0 a=2；a→cId（entities/FarmLandTest，FarmLand.as:187-223）"
		},
		{
			step: "enter",
			land: "0",
			field: "cropStatus",
			v: 6,
			src: "initialized.sql:5718 land0 b=6；b→cropStatus（同上映射）"
		},
		{
			step: "enter",
			land: "2",
			field: "cId",
			v: 2,
			src: "initialized.sql:5718 land2 a=2"
		},
		{
			step: "enter",
			land: "2",
			field: "humidity",
			v: 0,
			src: "initialized.sql:5718 land2 h=0；h→humidity（同上映射）"
		},
		{
			step: "plant",
			land: null, // 场景 plant 步声明的 place（仅 land4/5 合法，见 STEP_REQUESTS）
			field: "cId",
			v: 2,
			src: "farmlandstatus_planting.php:79 echo cId:2 → 客户端 _cId=2（drive-chain9 种植步验证）"
		},
		{
			step: "water",
			land: "2",
			field: "humidity",
			v: 1,
			src: "farmlandstatus_water.php:25 h=1 → echo :65 humidity:1 → farmChange 落 _humidity（FarmLandModel.as:963-971）"
		},
		{
			step: "harvest",
			land: "0",
			field: "cropStatus",
			v: 7,
			src: "farmlandstatus_harvest.php:50-53 j+1==maturingTime（白萝卜=1，cropstype.php:5）→ b=7；echo :94-95 status.cropStatus"
		}
	];

	public function new() {}

	// ---------------------------------------------------------------- helpers

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			// utest 的 Assert 记录后不中断方法：返回 null，由调用方的空值守卫收尾
			Assert.fail('${what}缺失：${path}（issue #17 交付物，由实现阶段生成/自录，格式契约见本类头注释）');
			return null;
		}
		return Json.parse(File.getContent(path));
	}

	static function scenarioJson():Dynamic {
		return loadJson(SCENARIO_PATH, "种植场景");
	}

	static function recordJson():Dynamic {
		return loadJson(RECORD_PATH, "自录基线记录");
	}

	static function stepByName(steps:Array<Dynamic>, name:String):Dynamic {
		for (st in steps) {
			if (Std.string(Reflect.field(st, "name")) == name) {
				return st;
			}
		}
		return null;
	}

	// 地块键 "0"/"2" 以数字开头：Dynamic 下标直取在 eval 报 "String should be
	// Int"（handbook/lessons #8），一律 Reflect.field
	static function landState(state:Dynamic, land:String):Dynamic {
		if (state == null) {
			return null;
		}
		var lands:Dynamic = Reflect.field(state, "lands");
		if (lands == null) {
			return null;
		}
		return Reflect.field(lands, land);
	}

	// 场景 plant 步声明的 place（state 期望里 plant 的地块号用它）
	static function declaredPlantPlace(scenario:Dynamic):String {
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		var st = stepByName(steps, "plant");
		if (st == null) {
			return null;
		}
		var cp:Dynamic = Reflect.field(st, "checkpoint");
		if (cp == null) {
			return null;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(cp, "requests");
		if (reqs == null || reqs.length < 1) {
			return null;
		}
		return Std.string(Reflect.field(Reflect.field(reqs[0], "params"), "place"));
	}

	static function countAct(reqs:Array<Dynamic>, mod:String, act:String):Int {
		var n = 0;
		for (r in reqs) {
			if (Std.string(Reflect.field(r, "mod")) == mod && Std.string(Reflect.field(r, "act")) == act) {
				n++;
			}
		}
		return n;
	}

	// legacy 整名 dispatch 的 mod 集——这些 mod 的请求 URL 字面无 act、记录里
	// act 照录空串（合法缺位，形状门容它）。出处：mync.php:176-177 dispatch 拼
	// $mod_name = mod .'_' .act（act 空则不拼）后对 $mod_list 匹配，整名条目如
	// :131 'cgi_fish_index'；整名与否以 spec/protocol.json entries.nc.mods.
	// <mod>.dispatch_query 无 "act=" 判定（S1 人审提取，CLAUDE.md 优先级
	// spec > 反编译；两形态互斥，无 mod 兼具两种 dispatch_query）。spec 读不
	// 到时返回空集——形状门随之收紧变红，不放水
	static function wholeNameDispatchMods():Array<String> {
		var out:Array<String> = [];
		var protocol = loadJson(PROTOCOL_PATH, "S1 协议清单");
		if (protocol == null) {
			return out;
		}
		var mods:Dynamic = Reflect.field(Reflect.field(Reflect.field(protocol, "entries"), "nc"), "mods");
		if (mods == null) {
			return out;
		}
		for (key in Reflect.fields(mods)) {
			var dq:Array<String> = cast Reflect.field(Reflect.field(mods, key), "dispatch_query");
			if (dq == null) {
				continue;
			}
			for (q in dq) {
				if (q.indexOf("act=") < 0) {
					out.push(key);
					break;
				}
			}
		}
		return out;
	}

	// 期望请求（mod/act + 期望参数逐键字面相等）是否被 record 条目满足；
	// 额外键是 body 的公共参数（tName/fName 等），不参与判定
	static function matchReq(entry:Dynamic, expMod:String, expAct:String, expParams:Dynamic):Bool {
		if (entry == null) {
			return false;
		}
		if (Std.string(Reflect.field(entry, "mod")) != expMod) {
			return false;
		}
		if (Std.string(Reflect.field(entry, "act")) != expAct) {
			return false;
		}
		var actual:Dynamic = Reflect.field(entry, "params");
		for (k in Reflect.fields(expParams)) {
			var av = Reflect.field(actual, k);
			if (av == null) {
				return false;
			}
			if (Std.string(av) != Std.string(Reflect.field(expParams, k))) {
				return false;
			}
		}
		return true;
	}

	static function checkpointRequest(step:Dynamic):Dynamic {
		var cp:Dynamic = Reflect.field(step, "checkpoint");
		if (cp == null) {
			return null;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(cp, "requests");
		if (reqs == null || reqs.length < 1) {
			return null;
		}
		return reqs[0];
	}

	// ---------------------------------------------------------------- tests

	// issue #17 点名的三份交付物到位（内容契约由下面各测试逐项钉）
	public function test_issue17_deliverables_present() {
		Assert.isTrue(FileSystem.exists(RUNNER_PATH), '${RUNNER_PATH} 缺失：issue #17 点名的场景运行器本体');
		Assert.isTrue(FileSystem.exists(SCENARIO_PATH), '${SCENARIO_PATH} 缺失：种植场景（进农场→种→浇→收）的声明式描述');
		Assert.isTrue(FileSystem.exists(RECORD_PATH), '${RECORD_PATH} 缺失：运行器自录的基线（请求序列快照，diff 模式的基线格式）');
	}

	// 场景四步 enter→plant→water→harvest，每步有操作原语与检查点
	public function test_scenario_steps_are_enter_plant_water_harvest() {
		var scenario = scenarioJson();
		Assert.notNull(scenario, "种植场景可加载（issue #17 交付物，缺失详情见 test_issue17_deliverables_present）");
		if (scenario == null) {
			return;
		}
		Assert.equals("plant", Reflect.field(scenario, "name"), "场景 name == plant（契约 // issue #17）");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps, "steps 是数组（操作步骤 + 每步检查点，issue #17）");
		if (steps == null) {
			return;
		}
		Assert.equals(STEP_NAMES.length, steps.length, '四步（issue #17「进农场→种→浇→收」），got ${steps.length}');
		for (i in 0...STEP_NAMES.length) {
			Assert.equals(STEP_NAMES[i], Std.string(Reflect.field(steps[i], "name")), '第 ${i} 步 name == ${STEP_NAMES[i]}');
			var action:Dynamic = Reflect.field(steps[i], "action");
			Assert.notNull(action, 'step ${STEP_NAMES[i]} 的 action 是对象（操作步骤）');
			var type:Dynamic = action == null ? null : Reflect.field(action, "type");
			Assert.isTrue(type != null && Std.isOfType(type, String) && StringTools.trim(cast(type, String)).length > 0,
				'step ${STEP_NAMES[i]} 的 action.type 是非空字符串（执行器原语词表归执行器，本门只要求可辨识）');
			var cp:Dynamic = Reflect.field(steps[i], "checkpoint");
			Assert.notNull(cp, 'step ${STEP_NAMES[i]} 有检查点（期望请求 + 界面状态断言，issue #17）');
			if (cp == null) {
				continue;
			}
			var reqs:Array<Dynamic> = cast Reflect.field(cp, "requests");
			Assert.notNull(reqs, 'step ${STEP_NAMES[i]} checkpoint.requests 是数组');
			Assert.notNull(Reflect.field(cp, "state"), 'step ${STEP_NAMES[i]} checkpoint.state 存在（期望的界面状态断言）');
		}
	}

	// 每步的 mod 请求都在 mync.php 白名单（经 spec/protocol.json 核对）且声明
	// 了协议要求的必填参数——「请求序列与 mync.php 的 mod 定义一致」
	public function test_scenario_request_mods_match_mync_whitelist_and_required_params() {
		var protocol = loadJson(PROTOCOL_PATH, "S1 协议清单");
		var mods:Dynamic = Reflect.field(Reflect.field(Reflect.field(protocol, "entries"), "nc"), "mods");
		var scenario = scenarioJson();
		Assert.notNull(scenario, "种植场景可加载（issue #17 交付物）");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps);
		if (steps == null) {
			return;
		}
		for (row in STEP_REQUESTS) {
			var st = stepByName(steps, row.step);
			Assert.notNull(st, '场景有 ${row.step} 步');
			if (st == null) {
				continue;
			}
			var reqs:Array<Dynamic> = cast Reflect.field(Reflect.field(st, "checkpoint"), "requests");
			Assert.notNull(reqs, 'step ${row.step} checkpoint.requests 是数组');
			if (reqs == null) {
				continue;
			}
			Assert.equals(1, reqs.length, 'step ${row.step} 期望恰好一条 mod 请求（每步一个主操作，// issue #17），got ${reqs.length}');
			var req = reqs[0];
			Assert.equals(row.mod, Std.string(Reflect.field(req, "mod")), 'step ${row.step} mod == ${row.mod}（${row.src}）');
			Assert.equals(row.act, Std.string(Reflect.field(req, "act")), 'step ${row.step} act == ${row.act}（${row.src}）');
			var declared:Dynamic = Reflect.field(req, "params");
			Assert.notNull(declared, 'step ${row.step} checkpoint.params 是对象');
			// 系统核对：mod_act 在协议清单里、已 dispatch、查询串逐字一致
			var key = row.mod + "_" + row.act;
			var entry:Dynamic = Reflect.field(mods, key);
			Assert.notNull(entry, 'spec/protocol.json entries.nc.mods.${key} 存在（mync.php 白名单的 S1 提取）');
			if (entry == null) {
				continue;
			}
			Assert.isTrue(Reflect.field(entry, "dispatched") == true, '${key} dispatched==true（在 mync.php 的 $$mod_list 白名单内，mync.php:175-183）');
			var dq:Array<String> = cast Reflect.field(entry, "dispatch_query");
			Assert.isTrue(dq != null && dq.indexOf("mod=" + row.mod + "&act=" + row.act) >= 0,
				'${key}.dispatch_query 含 mod=${row.mod}&act=${row.act}（客户端拼网关的字面串，ServerServices cmdMap）');
			// 协议里 required=true 的参数必须全部声明进检查点
			var pdef:Dynamic = Reflect.field(entry, "params");
			for (pk in Reflect.fields(pdef)) {
				var pd:Dynamic = Reflect.field(pdef, pk);
				if (Reflect.field(pd, "required") == true) {
					Assert.isTrue(Reflect.hasField(declared, pk), 'step ${row.step} 检查点声明参数 ${pk}（protocol.json ${key}.params.${pk} required=true）');
				}
			}
		}
	}

	// 检查点参数值逐键对上 uid=1 快照推得的合法值——「参数以 legacy/snapshot uid=1 为准」
	public function test_scenario_request_param_values_match_uid1_snapshot() {
		var scenario = scenarioJson();
		Assert.notNull(scenario, "种植场景可加载（issue #17 交付物）");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps);
		if (steps == null) {
			return;
		}
		for (row in STEP_REQUESTS) {
			var st = stepByName(steps, row.step);
			if (st == null) {
				continue; // 缺步由 shape 测试报错，这里不重复报
			}
			var req = checkpointRequest(st);
			if (req == null) {
				continue;
			}
			var declared:Dynamic = Reflect.field(req, "params");
			for (p in row.params) {
				var v:Dynamic = declared == null ? null : Reflect.field(declared, p.k);
				Assert.isTrue(v != null && Std.isOfType(v, String) && p.vs.indexOf(cast(v, String)) >= 0,
					'step ${row.step} params.${p.k} ∈ {${p.vs.join("|")}}（字符串字面，POST body 真值；${p.src}），got ${v}');
			}
		}
	}

	// 每步检查点的界面状态期望逐字段对上 PHP echo / 快照——「录检查点的请求序列与界面状态」
	public function test_scenario_state_expectations_match_php_echoes() {
		var scenario = scenarioJson();
		Assert.notNull(scenario, "种植场景可加载（issue #17 交付物）");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps);
		if (steps == null) {
			return;
		}
		var plantPlace = declaredPlantPlace(scenario);
		for (row in STEP_STATES) {
			var land = row.land == null ? plantPlace : row.land;
			Assert.notNull(land, "场景 plant 步声明了 place（state 期望里 plant 的地块号取它）");
			if (land == null) {
				return;
			}
			var st = stepByName(steps, row.step);
			if (st == null) {
				continue;
			}
			var cp:Dynamic = Reflect.field(st, "checkpoint");
			var landObj = landState(cp == null ? null : Reflect.field(cp, "state"), land);
			Assert.notNull(landObj, 'step ${row.step} 期望状态里有 lands.${land}（契约 // issue #17）');
			if (landObj == null) {
				continue;
			}
			Assert.equals(row.v, Reflect.field(landObj, row.field),
				'step ${row.step} 期望 lands.${land}.${row.field} == ${row.v}（${row.src}）');
		}
	}

	// 基线的请求序列：形状合法、四个检查点按步序命中（子序列）、三个操作各恰好
	// 一次、没有场景之外的 farmlandstatus 动作——judge 语义对基线的复验
	public function test_record_request_sequence_matches_checkpoints() {
		var scenario = scenarioJson();
		Assert.notNull(scenario, "种植场景可加载（issue #17 交付物）");
		if (scenario == null) {
			return;
		}
		var record = recordJson();
		Assert.notNull(record, "自录基线可加载（issue #17 交付物）");
		if (record == null) {
			return;
		}
		Assert.equals("plant", Std.string(Reflect.field(record, "scenario")), "基线 scenario == plant（命名场景的自录快照）");
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组（拦截记录的全部 mync mod 请求，issue #17）");
		if (reqs == null) {
			return;
		}
		Assert.isTrue(reqs.length >= STEP_REQUESTS.length, '基线至少录到四个检查点请求，got ${reqs.length}');

		// 形状：mod 非空；act 非空，除非 mod 是 legacy 整名 dispatch 条目（URL
		// 字面无 act，act 照录空串）；params 值一律字符串（POST body 的 k=v 字面）
		// changed for #59: 原门「每条请求有非空 mod/act」是 5 请求年代冻结的前提
		// （那时水模块入场链死在录制窗前、从未被录到）；#59 确定性协议修复后该
		// 链在录制窗内跑通，类头契约「全部 mync 请求照录」要求忠实含
		// mod=cgi_fish_index 无 act 的条目。legacy 原样：mync.php:176-177
		// dispatch 拼 mod+'_'+act 且 act 可选、$mod_list 整名条目 :131
		// 'cgi_fish_index'；spec/protocol.json:3574 client query 字面
		// "mod=cgi_fish_index"（ServerServices.as:157）。整名集从 spec 的
		// dispatch_query 推导（无 "act=" 即整名），其余 mod 仍要求非空 act——
		// farmlandstatus 丢了 act 照样红，门不放水
		var wholeName = wholeNameDispatchMods();
		for (r in reqs) {
			// 键缺失时 Std.string(null)=="null"（长度 4）会悄悄过非空门，先归一
			var modRaw = Reflect.field(r, "mod");
			var mod = modRaw == null ? "" : Std.string(modRaw);
			var actRaw = Reflect.field(r, "act");
			var act = actRaw == null ? "" : Std.string(actRaw);
			Assert.isTrue(mod.length > 0, "每条请求有非空 mod（mync.php:176 dispatch 以 mod 起拼模块名）");
			Assert.isTrue(act.length > 0 || wholeName.indexOf(mod) >= 0,
				'act 非空，除非 mod 是 legacy 整名 dispatch 条目（protocol.json dispatch_query 无 act=；mync.php:131/:176-177），got mod=${mod}');
			var params:Dynamic = Reflect.field(r, "params");
			Assert.notNull(params, "每条请求有 params 对象（可为空对象）");
			if (params == null) {
				continue;
			}
			for (k in Reflect.fields(params)) {
				Assert.isTrue(Std.isOfType(Reflect.field(params, k), String),
					'请求参数 ${mod}/${act} 的 ${k} 是字符串字面（POST body wire 真值，契约 // issue #17）');
			}
		}

		// 三个操作 act 恰好各一次（每步一次点击）；其余 farmlandstatus 动作只
		// 容启动期 getoutput——出现 scarify 之类即运行器多驱动了一步
		for (act in ["planting", "water", "harvest"]) {
			var n = countAct(reqs, "farmlandstatus", act);
			Assert.equals(1, n, '基线里 farmlandstatus act=${act} 恰好 1 次（每步一个主操作），got ${n}');
		}
		for (r in reqs) {
			if (Std.string(Reflect.field(r, "mod")) == "farmlandstatus") {
				var act = Std.string(Reflect.field(r, "act"));
				Assert.isTrue(ALLOWED_FARM_ACTS.indexOf(act) >= 0,
					'基线的 farmlandstatus act=${act} 在场景操作+启动 getoutput 之外（${ALLOWED_FARM_ACTS.join("/")})——多驱动了场景外的操作');
			}
		}

		// 四个检查点按步序出现（子序列匹配）：期望参数逐键字面相等，额外键是
		// body 公共参数（tName/fName 等）不计红
		var cursor = 0;
		for (row in STEP_REQUESTS) {
			var st = stepByName(cast Reflect.field(scenario, "steps"), row.step);
			var req = st == null ? null : checkpointRequest(st);
			Assert.notNull(req, '场景 ${row.step} 步有期望请求（缺步由 shape 测试报错）');
			if (req == null) {
				return;
			}
			var expMod = Std.string(Reflect.field(req, "mod"));
			var expAct = Std.string(Reflect.field(req, "act"));
			var expParams:Dynamic = Reflect.field(req, "params");
			var found = -1;
			for (i in cursor...reqs.length) {
				if (matchReq(reqs[i], expMod, expAct, expParams)) {
					found = i;
					break;
				}
			}
			Assert.isTrue(found >= 0,
				'基线 requests 从位置 ${cursor} 起出现 step ${row.step} 期望的 ${expMod}/${expAct}（顺序：进农场→种→浇→收，issue #17；期望参数逐键字面相等）');
			if (found < 0) {
				return;
			}
			cursor = found + 1;
		}
	}

	// changed for #59（新增门）：整名 dispatch 请求照录、不合成 act。#59 确定性
	// 协议（泵前置真实静默窗）让水模块入场初始化链（FarmApplication.startup
	// 500ms → MSG_LOAD_WATER → WaterController 装配 → checkWhiteList →
	// loadFishes）在录制窗内跑通，发 CMD_GET_FISHES：URL 字面 mod=cgi_fish_index
	// 无 act（spec/protocol.json:3574，ServerServices.as:157）。基线须忠实含该
	// 条目且 act 为空串——给记录补假 act 字面来过形状门 = 改原版行为迁就过时
	// 前提，判红
	public function test_record_whole_name_dispatch_request_recorded_without_act() {
		var record = recordJson();
		Assert.notNull(record, "自录基线可加载（issue #17 交付物）");
		if (record == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组（拦截记录的全部 mync mod 请求，issue #17）");
		if (reqs == null) {
			return;
		}
		// 整名集推导自 spec，先证推导不退化成全容：cgi_fish_index 在集内
		// （dispatch_query "mod=cgi_fish_index" 无 act，protocol.json:3508/:3574；
		// mync.php:131 整名条目 + :176-177 act 可选），拆名 mod（farmlandstatus/
		// user 的 dispatch_query 带 act=）不在
		var wholeName = wholeNameDispatchMods();
		Assert.isTrue(wholeName.indexOf("cgi_fish_index") >= 0,
			'cgi_fish_index 在整名集（protocol.json cgi_fish_index.dispatch_query="mod=cgi_fish_index" 无 act=；mync.php:131 + :176-177）');
		Assert.isTrue(wholeName.indexOf("farmlandstatus") < 0,
			'farmlandstatus 不在整名集（dispatch_query "mod=farmlandstatus&act=planting" 带 act=，protocol.json）');
		Assert.isTrue(wholeName.indexOf("user") < 0,
			'user 不在整名集（dispatch_query "mod=user&act=run" 带 act=，protocol.json）');
		// 忠实记录：入场初始化恰好一条 cgi_fish_index，act 是空串
		var n = 0;
		for (r in reqs) {
			if (Std.string(Reflect.field(r, "mod")) == "cgi_fish_index") {
				var actRaw = Reflect.field(r, "act");
				Assert.equals("", actRaw == null ? "" : Std.string(actRaw),
					'cgi_fish_index 的 act 是空串（URL 查询字面无 act，照录不合成；spec/protocol.json:3574 query="mod=cgi_fish_index"）');
				n++;
			}
		}
		Assert.equals(1, n,
			'基线恰好 1 条 cgi_fish_index（水模块入场初始化发一次，#59 确定性协议后记录固定 6 请求之一），got ${n}');
	}

	// 基线的判定清单：每步 pass==true（全绿退出）+ 检查点时刻的实测状态逐字段
	// 满足场景期望（期望 ⊆ 实测）
	public function test_record_steps_all_green_with_observed_states() {
		var scenario = scenarioJson();
		Assert.notNull(scenario, "种植场景可加载（issue #17 交付物）");
		if (scenario == null) {
			return;
		}
		var record = recordJson();
		Assert.notNull(record, "自录基线可加载（issue #17 交付物）");
		if (record == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组（通过/失败清单 + 每步实测状态，issue #17）");
		if (steps == null) {
			return;
		}
		Assert.equals(STEP_NAMES.length, steps.length, '基线判定清单四步一判，got ${steps.length}');
		for (i in 0...STEP_NAMES.length) {
			Assert.equals(STEP_NAMES[i], Std.string(Reflect.field(steps[i], "name")), '基线第 ${i} 步 name == ${STEP_NAMES[i]}');
			Assert.isTrue(Reflect.field(steps[i], "pass") == true,
				'step ${STEP_NAMES[i]} pass == true（完成标准 1「全绿退出」；失败路径=改坏基线由 diff 演示，见类头）');
		}
		var plantPlace = declaredPlantPlace(scenario);
		for (row in STEP_STATES) {
			var land = row.land == null ? plantPlace : row.land;
			Assert.notNull(land, "场景 plant 步声明了 place");
			if (land == null) {
				return;
			}
			var st = stepByName(steps, row.step);
			Assert.notNull(st, '基线判定清单里有 ${row.step} 步');
			if (st == null) {
				continue;
			}
			var landObj = landState(Reflect.field(st, "state"), land);
			Assert.notNull(landObj, '基线 step ${row.step} 实测状态里有 lands.${land}（检查点时刻的界面状态）');
			if (landObj == null) {
				continue;
			}
			Assert.equals(row.v, Reflect.field(landObj, row.field),
				'基线 step ${row.step} lands.${land}.${row.field} == ${row.v}（${row.src}）');
		}
	}

	// ---------------------------------------------------------------- issue #108 引导关闭链

	static function guideScenarioJson():Dynamic {
		return loadJson(GUIDE_SCENARIO_PATH, "引导场景");
	}

	static function guideRecordJson():Dynamic {
		return loadJson(GUIDE_RECORD_PATH, "引导基线记录");
	}

	// guide 场景声明/基线/四个 fixture 全到位（issue #108 三件套缺一不可）
	public function test_issue108_guide_deliverables_present() {
		Assert.isTrue(FileSystem.exists(GUIDE_SCENARIO_PATH), '${GUIDE_SCENARIO_PATH} 缺失：引导关闭链场景声明（issue #108 三件套之一）');
		Assert.isTrue(FileSystem.exists(GUIDE_RECORD_PATH), '${GUIDE_RECORD_PATH} 缺失：引导场景自录基线（run --update-record 生成入库）');
		for (f in [GUIDE_FIXTURE_WELCOME, GUIDE_FIXTURE_ACCEPT, GUIDE_FIXTURE_UPDATE, GUIDE_FIXTURE_GIFT]) {
			Assert.isTrue(FileSystem.exists(f), '${f} 缺失：issue #108 点名的应答 fixture（形状逐字抄 php echo 行）');
		}
	}

	// guide 七步 enter→flip1..4→close→accept；执行器原语在词表
	// （clickGuide kind next|close / clickSymbol className+path，scenario.mjs 头注契约）
	public function test_guide_scenario_steps_and_actions() {
		var scenario = guideScenarioJson();
		Assert.notNull(scenario, "引导场景可加载（issue #108 交付物）");
		if (scenario == null) {
			return;
		}
		Assert.equals("guide", Reflect.field(scenario, "name"), "场景 name == guide");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps);
		if (steps == null) {
			return;
		}
		var names = ["enter", "flip1", "flip2", "flip3", "flip4", "close", "accept"];
		Assert.equals(names.length, steps.length, '七步（翻页 1→5→关闭→接受，issue #108 检查点链），got ${steps.length}');
		for (i in 0...names.length) {
			Assert.equals(names[i], Std.string(Reflect.field(steps[i], "name")), '第 ${i} 步 name == ${names[i]}');
		}
		var enter = stepByName(steps, "enter");
		Assert.equals("waitForReady", Std.string(Reflect.field(Reflect.field(enter, "action"), "type")), "enter 步 waitForReady（进场）");
		for (n in ["flip1", "flip2", "flip3", "flip4"]) {
			var st = stepByName(steps, n);
			var action:Dynamic = Reflect.field(st, "action");
			Assert.equals("clickGuide", Std.string(Reflect.field(action, "type")), '${n} 步用 clickGuide（help 引导原语，page1_9.as:18-26 翻页帧脚本链）');
			Assert.equals("next", Std.string(Reflect.field(action, "kind")), '${n} 步 kind == next（点当前可见页 nextButton）');
		}
		var close = stepByName(steps, "close");
		Assert.equals("close", Std.string(Reflect.field(Reflect.field(close, "action"), "kind")),
			"close 步 kind == close（点 page5.closeButton2，page5_1.as:26-29 closeEvent bubbles=true 是全引导唯一冒泡点）");
		var accept = stepByName(steps, "accept");
		var acceptAction:Dynamic = Reflect.field(accept, "action");
		Assert.equals("clickSymbol", Std.string(Reflect.field(acceptAction, "type")), "accept 步用 clickSymbol（点领取任务窗的接受钮）");
		Assert.equals("module.task.welcome.WelcomeTaskWindow", Std.string(Reflect.field(acceptAction, "className")),
			"accept 步类名 = WelcomeTaskWindow（WelcomeView.as:164-188 acceptNewTask → winCtrl.open）");
		var path:Array<Dynamic> = cast Reflect.field(acceptAction, "path");
		Assert.isTrue(path != null && path.length == 1 && Std.string(path[0]) == "_confirmButton",
			"accept 步 path == [\"_confirmButton\"]（ConfirmWindow.as:126-134 init 建的确认钮，CLICK 挂 confirmButtonClick :146-157）");
	}

	// guide 期望请求逐键对表：enter 钉 user/run、close 钉 user/welcome、
	// accept 钉 task/accept；状态锚 task {taskId,taskFlag} 的期望值随步序
	// 0/2 → 0/2 → 0/1（WelcomeModel preSetTaskFlag/startNewTask/onAccepted 链）
	public function test_guide_scenario_requests_and_task_states() {
		var scenario = guideScenarioJson();
		Assert.notNull(scenario, "引导场景可加载（issue #108 交付物）");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps);
		if (steps == null) {
			return;
		}
		var enter = stepByName(steps, "enter");
		var enterReq = checkpointRequest(enter);
		Assert.notNull(enterReq, "enter 步声明了期望请求");
		if (enterReq != null) {
			Assert.equals("user", Std.string(Reflect.field(enterReq, "mod")), "enter 钉 user/mod（mync.php:94 'user_run'）");
			Assert.equals("run", Std.string(Reflect.field(enterReq, "act")), "enter 钉 user&act=run");
		}
		var close = stepByName(steps, "close");
		var closeReq = checkpointRequest(close);
		Assert.notNull(closeReq, "close 步声明了期望请求");
		if (closeReq != null) {
			Assert.equals("user", Std.string(Reflect.field(closeReq, "mod")), "close 钉 user/mod");
			Assert.equals("welcome", Std.string(Reflect.field(closeReq, "act")),
				"close 钉 user&act=welcome（WelcomeView.as:56-75 onGuideFinished 发 CMD_WELCOME_END，ServerServices.as:123；user_welcome.php:4 echo '' 空响应）");
		}
		var accept = stepByName(steps, "accept");
		var acceptReq = checkpointRequest(accept);
		Assert.notNull(acceptReq, "accept 步声明了期望请求");
		if (acceptReq != null) {
			Assert.equals("task", Std.string(Reflect.field(acceptReq, "mod")), "accept 钉 task/mod（mync.php:76 'task_accept'）");
			Assert.equals("accept", Std.string(Reflect.field(acceptReq, "act")),
				"accept 钉 task&act=accept（WelcomeModel.as:123-126 acceptTask 发 CMD_ACCEPT_TASK，ServerServices.as:124）");
		}
		// task 状态锚（期望值出处逐条）：
		//  enter/close {taskId:0, taskFlag:2}——welcome=1 走 showNewGuide 末两行
		//   preSetTaskFlag（WelcomeModel.as:164-167 直写 2）；startNewTask 装
		//   {id:0,flag:2}（WelcomeController.as:19-25，close 步值不变）
		//  accept {taskId:0, taskFlag:1}——onAccepted（WelcomeModel.as:92-104）
		//   装 taskFlag=1；taskId 回显旧 id 0（task_accept.php:5-6 uid=1 快照
		//   initialized.sql:5718 taskid=0）
		for (row in [
			{step: "enter", taskId: 0, taskFlag: 2},
			{step: "close", taskId: 0, taskFlag: 2},
			{step: "accept", taskId: 0, taskFlag: 1}
		]) {
			var st = stepByName(steps, row.step);
			var state:Dynamic = Reflect.field(Reflect.field(st, "checkpoint"), "state");
			Assert.notNull(state, '${row.step} 步 checkpoint.state 存在');
			if (state == null) {
				continue;
			}
			var task:Dynamic = Reflect.field(state, "task");
			Assert.notNull(task, '${row.step} 步声明了 state.task（WelcomeModel 状态锚）');
			if (task == null) {
				continue;
			}
			Assert.equals(row.taskId, Reflect.field(task, "taskId"),
				'${row.step} 步期望 taskId == ${row.taskId}（uid=1 快照 taskid=0；startNewTask 装 0，WelcomeController.as:22-23）');
			Assert.equals(row.taskFlag, Reflect.field(task, "taskFlag"),
				'${row.step} 步期望 taskFlag == ${row.taskFlag}（WelcomeModel.as:164-167 preSetTaskFlag=2 / :92-104 onAccepted=1）');
		}
	}

	// fixture 形状逐字对 php echo 行（issue #108 点名要求）：
	//  user_welcome.php:4 echo '' —— 空响应（零字节或仅空白）
	//  task_accept.php:5-6 echo '{"taskId":'.$taskid.'}' —— uid=1 快照 taskid=0
	//  task_update.php:6-15 —— taskid=0 → upmoney=0、taskFlag=2、item 经验 100 金币 0
	//  feast_getpackagelist.php:4-8 —— taskid==0 新手礼包分支（title 新手礼包）
	public function test_guide_fixture_shapes_match_php_echoes() {
		var welcome = File.getContent(GUIDE_FIXTURE_WELCOME);
		Assert.isTrue(StringTools.trim(welcome).length == 0,
			'mync-user-welcome.json 是空响应（user_welcome.php:4 echo "" 后文件直接 ?>，echo 形状逐字）');
		var acceptResp:Dynamic = Json.parse(File.getContent(GUIDE_FIXTURE_ACCEPT));
		Assert.equals(0, Reflect.field(acceptResp, "taskId"),
			'mync-task-accept.json taskId == 0（task_accept.php:5-6 echo {"taskId":$$taskid}；uid=1 快照 initialized.sql:5718 taskid=0）');
		var update:Dynamic = Json.parse(File.getContent(GUIDE_FIXTURE_UPDATE));
		var updateTask:Dynamic = Reflect.field(update, "task");
		Assert.notNull(updateTask, "task_update fixture 带 task 键（task_update.php:15 echo 形状）");
		if (updateTask != null) {
			Assert.equals(0, Reflect.field(updateTask, "taskId"), "task_update task.taskId == 0（回显刚完成的旧 id——echo 用未自增的 PHP 变量，DB 自增在 :9，task_update.php:15）");
			Assert.equals(2, Reflect.field(updateTask, "taskFlag"), "task_update task.taskFlag == 2（task_update.php:10 $taskFlag = 2）");
		}
		var items:Array<Dynamic> = cast Reflect.field(update, "item");
		Assert.notNull(items, "task_update fixture 带 item 键（task_update.php:15 echo 形状）");
		if (items != null) {
			Assert.equals(2, items.length, "task_update item 两条：eNum:100 经验 + eNum:$upmoney 金币（task_update.php:15 echo item 数组）");
			if (items.length == 2) {
				Assert.equals(7, Reflect.field(items[0], "eType"), "item[0].eType == 7 经验（task_update.php:15 echo eType:7）");
				Assert.equals(100, Reflect.field(items[0], "eNum"), "item[0].eNum == 100 经验（task_update.php:15 echo eNum:100，与 :9 exp+100 同源）");
				Assert.equals(6, Reflect.field(items[1], "eType"), "item[1].eType == 6 金币（task_update.php:15 echo eType:6）");
				Assert.equals(0, Reflect.field(items[1], "eNum"), "item[1].eNum == 0（taskid=0 → $upmoney=0，task_update.php:7 计算、:15 回显）");
			}
		}
		var gift:Dynamic = Json.parse(File.getContent(GUIDE_FIXTURE_GIFT));
		Assert.equals("新手礼包", Std.string(Reflect.field(gift, "title")),
			'Feast/getPackageList fixture title == 新手礼包（feast_getpackagelist.php:4-8 taskid==0 新手分支 echo 形状）');
		var vip:Dynamic = Reflect.field(gift, "vip");
		Assert.equals(0, vip, "Feast fixture vip == 0（feast_getpackagelist.php:6 非 vip）");
	}

	// guide 基线记录契约：七步全绿；user/run、user/welcome、task/accept 按序
	// 出现；实测 task 状态随步序迁移 0/2 → 0/2 → 0/1
	public function test_guide_record_contract() {
		var scenario = guideScenarioJson();
		Assert.notNull(scenario, "引导场景可加载");
		if (scenario == null) {
			return;
		}
		var record = guideRecordJson();
		Assert.notNull(record, "引导基线可加载（issue #108 交付物）");
		if (record == null) {
			return;
		}
		Assert.equals("guide", Reflect.field(record, "scenario"), "基线 scenario == guide");
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(7, steps.length, '基线七步一判，got ${steps.length}');
		for (st in steps) {
			Assert.isTrue(Reflect.field(st, "pass") == true,
				'基线 step ${Reflect.field(st, "name")} pass == true（完成标准「全绿退出」）');
		}
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组");
		if (reqs == null) {
			return;
		}
		var cursor = 0;
		for (exp in [
			{mod: "user", act: "run", src: "mync.php:94 'user_run'"},
			{mod: "user", act: "welcome", src: "WelcomeView.as:56-75 onGuideFinished → CMD_WELCOME_END（user_welcome.php:4）"},
			{mod: "task", act: "accept", src: "WelcomeModel.as:123-126 acceptTask → CMD_ACCEPT_TASK（task_accept.php:5-6）"}
		]) {
			var hit = -1;
			for (i in cursor...reqs.length) {
				if (matchReq(reqs[i], exp.mod, exp.act, {})) {
					hit = i;
					break;
				}
			}
			Assert.isTrue(hit >= 0, '基线 requests 里 ${exp.mod}/${exp.act} 按序出现（${exp.src}）');
			if (hit >= 0) {
				cursor = hit + 1;
			}
		}
		// 实测 task 状态迁移（出处同 test_guide_scenario_requests_and_task_states）
		for (row in [
			{step: "enter", taskId: 0, taskFlag: 2},
			{step: "close", taskId: 0, taskFlag: 2},
			{step: "accept", taskId: 0, taskFlag: 1}
		]) {
			var st = stepByName(steps, row.step);
			Assert.notNull(st, '基线判定清单里有 ${row.step} 步');
			if (st == null) {
				continue;
			}
			var task:Dynamic = Reflect.field(Reflect.field(st, "state"), "task");
			Assert.notNull(task, '基线 step ${row.step} 实测状态里有 task（检查点时刻的 WelcomeModel）');
			if (task == null) {
				continue;
			}
			Assert.equals(row.taskId, Reflect.field(task, "taskId"), '基线 step ${row.step} task.taskId == ${row.taskId}');
			Assert.equals(row.taskFlag, Reflect.field(task, "taskFlag"), '基线 step ${row.step} task.taskFlag == ${row.taskFlag}');
		}
	}

	// ----------------------------------------------------------------
	// // issue #113：视觉环境指纹「键漂移静默」防呆契约
	//
	// 为什么需要这门：--update-record 跳过新旧比对直接重写基线（scenario.mjs
	// 头注）——采集侧键集若在历次改动里悄悄变了，重采把变化后的键集静默烤进
	// 新基线，基线与采集侧永远一致、运行期深比（compareVisualBaseline 的
	// firstDiff 逐键）永远绿，被丢掉的监控维度无人察觉。三门互锁：
	//   声明常量（scenario.mjs 源码）↔ CANONICAL_* 登记账 ↔ 入库基线键集，
	// 任一方漂移都红。增删指纹键的合法路径：三方同一改动 + 全量重采基线。

	// Dynamic 对象的键排序副本（keysetDiff 是集合语义，排序只为报告可读）
	static function sortedKeysOf(obj:Dynamic):Array<String> {
		if (obj == null) {
			return [];
		}
		var keys = Reflect.fields(obj);
		keys.sort(Reflect.compare);
		return keys;
	}

	static function sortedCopy(keys:Array<String>):Array<String> {
		var out = keys.copy();
		out.sort(Reflect.compare);
		return out;
	}

	static function scenarioMjsSource():String {
		if (!FileSystem.exists(RUNNER_PATH)) {
			Assert.fail('${RUNNER_PATH} 缺失：issue #17 点名的场景运行器本体');
			return null;
		}
		return File.getContent(RUNNER_PATH);
	}

	// issue #113 契约一：scenario.mjs 声明机器可读的采集键集常量。声明形态
	// 契约（键名/形状逐字，提取判式见 tools.VisualFingerprintKeys 类头）：
	//   const VISUAL_FINGERPRINT_KEYS = [ … ];
	//   const VISUAL_FINGERPRINT_COVERAGE_KEYS = [ … ];
	// 数组内只有双引号字符串字面/逗号/空白。声明必须存在且是 visualMeta
	// 构造的驱动源——utest 不能跑 node 验证「驱动源」这一半，那一半由
	// implement 在 scenario.mjs 头注写明 + 复核两道键集门（声明与基线键集
	// 任一不符即红）兜住
	public function test_scenario_mjs_declares_visual_fingerprint_key_constants() {
		var src = scenarioMjsSource();
		if (src == null) {
			return;
		}
		var top = VisualFingerprintKeys.extractDeclaredKeys(src, VisualFingerprintKeys.DECLARED_TOP_CONST);
		Assert.notNull(top,
			'scenario.mjs 缺 const ${VisualFingerprintKeys.DECLARED_TOP_CONST} 声明（// issue #113：采集键集必须有机器可读声明，否则键漂移只能在 --update-record 里静默换基线）');
		var cov = VisualFingerprintKeys.extractDeclaredKeys(src, VisualFingerprintKeys.DECLARED_COVERAGE_CONST);
		Assert.notNull(cov,
			'scenario.mjs 缺 const ${VisualFingerprintKeys.DECLARED_COVERAGE_CONST} 声明（// issue #113，同上）');
	}

	// issue #113 契约二：声明提取值 == CANONICAL_* 登记账（集合语义逐字，
	// 顺序无关——JS 数组序与登记账序不同不是漂移）。登记账出处：scenario.mjs
	// visualMeta 构造处 2026-12-02 在库键集（tools.VisualFingerprintKeys
	// 类头），test/tools/VisualFingerprintKeysTest.hx 逐字钉死
	public function test_scenario_mjs_declared_keys_match_canonical_registry() {
		var src = scenarioMjsSource();
		if (src == null) {
			return;
		}
		for (pair in [
			{constName: VisualFingerprintKeys.DECLARED_TOP_CONST, canonical: VisualFingerprintKeys.CANONICAL_TOP_KEYS},
			{constName: VisualFingerprintKeys.DECLARED_COVERAGE_CONST, canonical: VisualFingerprintKeys.CANONICAL_COVERAGE_KEYS}
		]) {
			var declared = VisualFingerprintKeys.extractDeclaredKeys(src, pair.constName);
			if (declared == null) {
				continue; // 缺位由上一测试报错，这里不重复报
			}
			var gap = VisualFingerprintKeys.keysetDiff(pair.canonical, declared);
			Assert.isTrue(gap.missing.length == 0 && gap.extra.length == 0,
				'scenario.mjs 的 ${pair.constName} 与 CANONICAL 登记账漂移'
				+ '（missing=${gap.missing.join(",")} extra=${gap.extra.join(",")}）'
				+ '——// issue #113：增删指纹键必须登记账/声明/基线三方同一改动，单方漂移不许静默');
		}
	}

	// issue #113 契约三（原文点名的核心断言）：**全场景**基线记录的视觉环境
	// 指纹键集与 scenario.mjs 当前采集键集一致。枚举 tools/scenarios/*.record.json
	//（plant + harvest-all 现两份，新场景自动进门；<name>.record.json.fresh.json
	// 不以 .record.json 结尾，天然排除）。键序无关（JSON 对象键序不是语义）、
	// 键值不判（值漂移由运行期 compareVisualBaseline 深比负责，本门只管键集形状）
	public function test_all_scenario_records_visual_fingerprint_keys_match_scenario_mjs() {
		var src = scenarioMjsSource();
		if (src == null) {
			return;
		}
		var declaredTop = VisualFingerprintKeys.extractDeclaredKeys(src, VisualFingerprintKeys.DECLARED_TOP_CONST);
		var declaredCov = VisualFingerprintKeys.extractDeclaredKeys(src, VisualFingerprintKeys.DECLARED_COVERAGE_CONST);
		Assert.notNull(declaredTop, 'scenario.mjs 缺 ${VisualFingerprintKeys.DECLARED_TOP_CONST} 声明（缺位详情见 test_scenario_mjs_declares_visual_fingerprint_key_constants）');
		Assert.notNull(declaredCov, 'scenario.mjs 缺 ${VisualFingerprintKeys.DECLARED_COVERAGE_CONST} 声明（同上）');
		if (declaredTop == null || declaredCov == null) {
			return;
		}
		Assert.isTrue(FileSystem.exists(SCENARIOS_DIR), '${SCENARIOS_DIR} 缺失（场景基线所在目录）');
		if (!FileSystem.exists(SCENARIOS_DIR)) {
			return;
		}
		var records = [
			for (f in FileSystem.readDirectory(SCENARIOS_DIR))
				if (StringTools.endsWith(f, ".record.json")) f
		];
		records.sort(Reflect.compare);
		Assert.isTrue(records.length >= 2,
			'至少 plant + harvest-all 两份基线（// issue #112 场景扩容后的在库形态），got ${records.length}（枚举失灵的红与键集漂移的红要分得开）');
		for (file in records) {
			var path = '${SCENARIOS_DIR}/${file}';
			var record = Json.parse(File.getContent(path));
			var visual:Dynamic = Reflect.field(record, "visual");
			Assert.notNull(visual,
				'${file} 缺 visual 段（视觉环境指纹没录上不许静默绿——scenario.mjs 头注「视觉采集的环境指纹（协议漂移即红）」是记录的固定段）');
			if (visual == null) {
				continue;
			}
			var topGap = VisualFingerprintKeys.keysetDiff(declaredTop, sortedKeysOf(visual));
			Assert.isTrue(topGap.missing.length == 0 && topGap.extra.length == 0,
				'${file} 的 visual 顶层键集与 scenario.mjs 当前采集键集漂移'
				+ '（missing=${topGap.missing.join(",")} extra=${topGap.extra.join(",")}）'
				+ '——// issue #113「键漂移静默」防呆：缺键 = 监控维度在重采时静默丢失，多键 = 烤进了不再采集的键；'
				+ '有意增删走登记账/声明/基线三方同一改动');
			var coverage:Dynamic = Reflect.field(visual, "coverage");
			Assert.notNull(coverage, '${file} 的 visual.coverage 缺失（解码覆盖计数面——fillTextCalls 等计数漂移的定性锚点，// issue #113 定性窗口键）');
			if (coverage == null) {
				continue;
			}
			var covGap = VisualFingerprintKeys.keysetDiff(declaredCov, sortedKeysOf(coverage));
			Assert.isTrue(covGap.missing.length == 0 && covGap.extra.length == 0,
				'${file} 的 visual.coverage 子键集与 scenario.mjs 当前采集键集漂移'
				+ '（missing=${covGap.missing.join(",")} extra=${covGap.extra.join(",")}）'
				+ '——// issue #113：fillTextCalls 计数变化即定性窗口，覆盖键集本身更不许静默换');
		}
	}
}

typedef StepReq = {
	step:String,
	mod:String,
	act:String,
	params:Array<{k:String, vs:Array<String>, src:String}>,
	src:String,
};

typedef StepState = {
	step:String,
	land:Null<String>, // null = 取场景 plant 步声明的 place
	field:String,
	v:Int,
	src:String,
};
