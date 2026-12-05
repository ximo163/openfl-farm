package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 背包选种播种全链路场景（bag-plant）的数据契约门（issue #141——
 * [背包种子加载与播种 3/3] 场景回归：开背包→点种子→点地播种全链路。
 * plant.json 的种植步用 setCursor 前缀直接注入 CursorCropSeed 光标、
 * 绕过背包，issue #118 的背包断链就漏在这种盲区里；本场景把「开背包→
 * 点种子」的用户真实链路整体纳入回归。依赖件：#139/#167 的种子物料
 * shim 全族（PackItem 素材装载门 PackItem.hx:49-53 过不去时点种子无
 * 任何效果、场景不可能绿）+ #168 的 repertory 应答 fixture（本文件钉
 * PHP echo 逐字形状）。判定输入（场景声明）/判定输出（基线记录）两侧
 * 同构（tools/scenario.mjs 头注格式契约）；WarehouseScenarioContractTest
 * 同款口径，本文件在 implement 阶段交付（四件全在库即绿）。
 *
 * 链路对位（场景点击路径，逐环源码）：
 * ① 开背包：clickTool 新原语直点 ToolBar._tools[5]（TOOL_PACK=5，
 *   ToolBar.hx:47；与 clickLand 的 clickTool 前缀同一派发形态——
 *   「点工具、不点地块」此前没有独立成步的原语）→ onToolClick
 *   （ToolBar.hx:278-281）派 MODULE_EVENT_CLICK_PACK（"PackBtnClicked"
 *   :38）→ UIController.onPackClicked（:604-610）派 MSG_SHOW_PACK(null)
 *   → MyBagController.onShowMyPack（:58-78）model.dirty 支：
 *   _openLater=true + model.reload()（MyBagModel.hx:244-252 → NetHelper
 *   CMD_GET_BAG_DATA=32）→ mod=repertory&act=getUserSeed
 *   （ServerServices.hx:72，URL 模板无 act 外参数 → params 不钉键）
 *   → 应答整包 JSON（repertory_getuserseed.php:61 echo '[' . implode
 *   . ']'）→ EVENT_INITIALZED → onDataLoaded（:97-104 _openLater 支
 *   view.show(true)）→ selectNormal：m_list.dataProvider =
 *   fillterType("normal")（MyBagView.hx:142-145，只留 ITEM_TYPE_SEED="1"
 *   Consts.hx:299）→ HList 建 PackItem 瓦片（createList :280-293）。
 * ② 点种子：clickBagItem 新原语直点显示树里第 index 个 PackItem
 *   （issue 指令：与 clickTool 的 _tools[i].dispatchEvent 同形）→
 *   PackItem.onChildClick 素材装载门（PackItem.hx:49-53；#139/#167
 *   Crop_<id>_Seed shim 类表使 MaterialProxy 同步装载）→ weapon/
 *   tool-34 禁点守卫（:55-58，type "1" 种子放行）→ ViewEvent.CHILD_CLICK
 *   （:62）冒泡 → MyBagView.onChildClick 种子支（:156-166）
 *   setCursor(CURSOR_STYLE_CROPSEED, "1," + cId)——与 plant.json 种植步
 *   setCursor("CursorCropSeed","1,2") 同一落点：背包选种与直设光标在
 *   种植点击处汇合（issue #118 断链的复归面）。本步无任何 mync 请求
 *   （requests 空——光标态只能靠下一步的 planting 请求反证）。
 * ③ 播种：clickLand place=4、无 setCursor 前缀（与 plant.json 种植步的
 *   差别仅在光标来源）→ farmlandstatus_planting.php:12-13 a==0 守卫
 *   （uid=1 仅 land4/5 空，initialized.sql:5718）→ 应答 :79 落地
 *   → FarmLandModel.onOperateSuccessPlant（:976 起，:988-994 _cId=2/
 *   _step=0 + EVENT_LAND_CHANGED、:995-998 EVENT_REMOVE_MYBAG_ITEM
 *   {id:2,type:"1"}）→ MyBagController.onBagRemoved（:137-156）本地
 *   扣量 amount 16→15、m_view.updateBag(1) 不 reload（_buyType="" 不进
 *   onBagDirty 的 reload 支 :70-79）→ 整份记录 repertory/getUserSeed
 *   恰 1 次；amount>0 光标不复位（onBagRemoved 只在 amount≤0 才
 *   CURSOR_STYLE_ARROW）。
 *
 * 背包条定位前提（openBag 步 stageMouse 钉点的出处）：MyBagView.
 * adjustPosition（:414-421，ADDED_TO_STAGE :207-208）x = stage.mouseX -
 * 宽/2 居中——nodeboot 没有真鼠标（mouseX 恒 0，不钉则 x=-225 落画布
 * 外、背包条在截图里整个不可见），openfl Stage 的 __mouseX/__mouseY 是
 * @:noCompletion 私有背存字段、node 侧直写等价「点背包按钮时鼠标在
 * (430,300)」（#140 drive-bagbadge.mjs:112-125 探针证形）。钉点随场景
 * 声明走（不进共享前缀代码，plant.json 等既有场景不声明不受扰）。
 *
 * fixture 偏差登记（uid=1 快照 package=NULL 空背包，initialized.sql
 * :5718；repertory_getuserseed.php:11-15 对空包 echo "[]"）：场景前提是
 * 「已买种子的用户」，fixtures/mync-repertory-getUserSeed.json 直接提供
 * 白萝卜 16 粒（cropstype.php:5 真值：cLevel=0 → level=0、
 * growthCycle=36000 → $hour=10 → lifecycle=10、amount=16=单块收成
 * output），行形状按 :12 的串接模板逐字、整包按 :61 echo 逐字——
 * test_repertory_fixture_is_php_echo_shape 钉死。
 */
class BagPlantScenarioContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/bag-plant.json";
	static final RECORD_PATH:String = "tools/scenarios/bag-plant.record.json";
	// #168 交付的 repertory 应答 fixture（nodeboot 按 mync-<mod>-<act>.json 匹配）
	static final FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-repertory-getUserSeed.json";
	// 源串断言沿 ScenarioRunnerContractTest 的 loadRunner idiom（:743-749）——
	// 词表归属执行器，该门只要求存在、不钉实现形态
	static final RUNNER_PATH:String = "tools/scenario.mjs";

	public function new() {}

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			// utest 的 Assert 记录后不中断方法：返回 null，由调用方的空值守卫收尾
			Assert.fail('${what}缺失：${path}（issue #141 交付物，implement 阶段生成/自录）');
			return null;
		}
		return Json.parse(File.getContent(path));
	}

	static function stepByName(steps:Array<Dynamic>, name:String):Dynamic {
		for (st in steps) {
			if (Std.string(Reflect.field(st, "name")) == name) {
				return st;
			}
		}
		return null;
	}

	// ---------------------------------------------------------------- 场景声明侧

	// 四步序列 enter→openBag→clickSeed→plantSeed（issue「开背包→点种子→
	// 点地播种」逐段对位）；enter 同 plant.json 的进农场步
	public function test_scenario_declares_four_step_sequence() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		Assert.equals("bag-plant", Std.string(Reflect.field(scenario, "name")), "场景 name == bag-plant");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps, "steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(4, steps.length, '四步 enter→openBag→clickSeed→plantSeed（issue #141 全链路），got ${steps.length}');
		if (steps.length != 4) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")), "第一步 enter（同 plant.json 进农场步）");
		Assert.equals("openBag", Std.string(Reflect.field(steps[1], "name")), "第二步 openBag（开背包）");
		Assert.equals("clickSeed", Std.string(Reflect.field(steps[2], "name")), "第三步 clickSeed（点种子）");
		Assert.equals("plantSeed", Std.string(Reflect.field(steps[3], "name")), "第四步 plantSeed（点地播种）");
		Assert.equals("waitForReady", Std.string(Reflect.field(Reflect.field(steps[0], "action"), "type")),
			"enter 步等启动链就绪（plant.json:8 同款原语）");
		var enterReqs:Array<Dynamic> = cast Reflect.field(Reflect.field(steps[0], "checkpoint"), "requests");
		Assert.notNull(enterReqs, "enter 步 checkpoint.requests 是数组");
		if (enterReqs == null || enterReqs.length != 1) {
			Assert.fail('enter 步恰一条 boot 请求（plant.json:10-12 同款 user/run），got ${enterReqs == null ? "null" : Std.string(enterReqs.length)}');
			return;
		}
		Assert.equals("user", Std.string(Reflect.field(enterReqs[0], "mod")), "enter boot mod=user（mync.php:94 白名单）");
		Assert.equals("run", Std.string(Reflect.field(enterReqs[0], "act")), "enter boot act=run");
		Assert.isTrue(Reflect.field(Reflect.field(steps[0], "checkpoint"), "screenshot") == true,
			"enter 步 screenshot 单张（plant.json:19 同款——进农场定格基线）");
	}

	// openBag 步的执行器原语：clickTool 直点工具条第 5 个按钮（背包，
	// TOOL_PACK=5）+ stageMouse 钉舞台鼠标——背包条 adjustPosition 按
	// stage.mouseX 居中，nodeboot 无真鼠标不钉则落画布外（#140 探针证形）
	public function test_openbag_action_is_clicktool_index_five_with_stage_mouse_pin() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "openBag");
		Assert.notNull(st, "场景有 openBag 步");
		if (st == null) {
			return;
		}
		var action:Dynamic = Reflect.field(st, "action");
		Assert.notNull(action, "openBag 步有 action");
		if (action == null) {
			return;
		}
		Assert.equals("clickTool", Std.string(Reflect.field(action, "type")),
			"action.type=clickTool（issue #141：背包条用工具条按钮打开——「点工具、不点地块」此前只有 clickLand 前缀形态，无独立成步原语）");
		Assert.equals(5, Reflect.field(action, "index"),
			"index=5：工具条背包按钮 TOOL_PACK=5（ToolBar.hx:47；onToolClick :278-281 → MODULE_EVENT_CLICK_PACK）");
		var pin:Dynamic = Reflect.field(action, "stageMouse");
		Assert.notNull(pin, "clickTool 声明 stageMouse 钉点（MyBagView.adjustPosition :414-421 在 ADDED_TO_STAGE 读 stage.mouseX 居中背包条——nodeboot 无真鼠标，不钉则 x=-225 落画布外、视觉检查点里背包条不可见）");
		if (pin == null) {
			return;
		}
		Assert.equals(430, Reflect.field(pin, "x"), "stageMouse.x=430（#140 drive-bagbadge.mjs:118 同款钉点——openfl Stage __mouseX 背存字段 node 侧直写）");
		Assert.equals(300, Reflect.field(pin, "y"), "stageMouse.y=300（同上）");
	}

	// clickSeed 步的执行器原语：clickBagItem 直点显示树里第 index 个
	// PackItem 瓦片（issue 指令：与 clickTool 的 _tools[i].dispatchEvent
	// 同形）；fixture 单行白萝卜 → index 0 即 cId=2
	public function test_clickseed_action_is_clickbagitem_index_zero() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "clickSeed");
		Assert.notNull(st, "场景有 clickSeed 步");
		if (st == null) {
			return;
		}
		var action:Dynamic = Reflect.field(st, "action");
		Assert.notNull(action, "clickSeed 步有 action");
		if (action == null) {
			return;
		}
		Assert.equals("clickBagItem", Std.string(Reflect.field(action, "type")),
			"action.type=clickBagItem（issue #141 建议名：定位 MyBagView 列表的 PackItem 实例派 click——setCursor 直注的替代，#118 盲区的补口）");
		Assert.equals(0, Reflect.field(action, "index"),
			"index=0：fillterType(\"normal\") 只留种子、fixture 单行白萝卜 → 首瓦片即 cId=2（MyBagView.hx:142-145）");
	}

	// plantSeed 步的执行器原语：clickLand place=4 且**无 setCursor 前缀**——
	// 光标必须由上一步真实背包链装好。这是本场景与 plant.json 种植步的唯一
	// 差别、也是 #118 复归面：若回头加 setCursor 注入，背包链就又被绕过
	public function test_plantseed_action_is_clickland_without_cursor_injection() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "plantSeed");
		Assert.notNull(st, "场景有 plantSeed 步");
		if (st == null) {
			return;
		}
		var action:Dynamic = Reflect.field(st, "action");
		Assert.notNull(action, "plantSeed 步有 action");
		if (action == null) {
			return;
		}
		Assert.equals("clickLand", Std.string(Reflect.field(action, "type")),
			"action.type=clickLand（点地播种——plant.json:24 种植步同款原语）");
		Assert.equals(4, Reflect.field(action, "place"),
			"place=4（farmlandstatus_planting.php:12-13 要求 a==0，uid=1 仅 land4/5 空，initialized.sql:5718）");
		Assert.isFalse(Reflect.hasField(action, "setCursor"),
			"plantSeed 步不声明 setCursor（光标由 clickSeed 步真实背包链装好——MyBagView.onChildClick :156-166 setCursor(CURSOR_STYLE_CROPSEED,\"1,\"+cId)；再注入就是绕过背包，#118 盲区回归）");
		Assert.isFalse(Reflect.hasField(action, "clickTool"),
			"plantSeed 步不带 clickTool 前缀（工具条/背包在 openBag 步已点过；本步只有点地）");
	}

	// 检查点请求序与参数：openBag 恰一条 repertory/getUserSeed（无参数）；
	// clickSeed 请求期望为空（背包选种不发请求）+ land4 仍空的负断言；
	// plantSeed 恰一条 farmlandstatus/planting {place:"4", cId:"2"}
	public function test_checkpoints_declare_request_sequence_and_params() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		// openBag：恰一条 repertory/getUserSeed
		var openBag = stepByName(steps, "openBag");
		Assert.notNull(openBag, "场景有 openBag 步");
		if (openBag == null) {
			return;
		}
		var bagReqs:Array<Dynamic> = cast Reflect.field(Reflect.field(openBag, "checkpoint"), "requests");
		Assert.notNull(bagReqs, "openBag 步 checkpoint.requests 是数组");
		if (bagReqs == null) {
			return;
		}
		Assert.equals(1, bagReqs.length, '开背包步恰一条期望请求（首开 model.dirty 支单发 reload），got ${bagReqs.length}');
		if (bagReqs.length == 1) {
			Assert.equals("repertory", Std.string(Reflect.field(bagReqs[0], "mod")),
				"mod=repertory（ServerServices.hx:72 cmdMap[CMD_GET_BAG_DATA=32]）");
			Assert.equals("getUserSeed", Std.string(Reflect.field(bagReqs[0], "act")), "act=getUserSeed（URL 模板字面）");
			var bagParams:Dynamic = Reflect.field(bagReqs[0], "params");
			Assert.notNull(bagParams,
				"请求声明有 params 对象（URL 模板无 act 外参数——wire 公共参数 farmKey/farmTime 是 VOLATILE_PARAMS 剥除（scenario.mjs:169/:175）、uIdx/uinY 额外键不判红（matchRequest 只判期望键））");
		}
		// clickSeed：无请求期望 + land4 仍空的负断言
		var clickSeed = stepByName(steps, "clickSeed");
		Assert.notNull(clickSeed, "场景有 clickSeed 步");
		if (clickSeed == null) {
			return;
		}
		var seedReqs:Array<Dynamic> = cast Reflect.field(Reflect.field(clickSeed, "checkpoint"), "requests");
		Assert.notNull(seedReqs, "clickSeed 步 checkpoint.requests 是数组（可为空——点种子全在客户端内完成）");
		if (seedReqs != null) {
			Assert.equals(0, seedReqs.length,
				'点种子步期望零请求（PackItem 装载门→CHILD_CLICK→setCursor 全客户端链；素材经 #139/#167 shim 同步装载，无网络面），got ${seedReqs.length}');
		}
		var seedState:Dynamic = Reflect.field(Reflect.field(clickSeed, "checkpoint"), "state");
		Assert.notNull(seedState, "clickSeed 步声明 state（land4 仍空的负断言——点种子只装光标不动地）");
		if (seedState != null) {
			var lands:Dynamic = Reflect.field(seedState, "lands");
			Assert.notNull(lands, "clickSeed 步 state.lands 在");
			if (lands != null) {
				var land4:Dynamic = Reflect.field(lands, "4");
				Assert.notNull(land4, "clickSeed 步 state.lands[\"4\"] 在（land4 空地）");
				if (land4 != null) {
					Assert.equals(0, Reflect.field(land4, "cId"),
						'land4 cId=0（entities/FarmLand.hx:154 land JSON a→_cId，land4 a=0——若点种子就动了地，此处即红）');
				}
			}
		}
		// plantSeed：恰一条 planting + place/cId 参数 + land4 cId=2 落地
		var plantSeed = stepByName(steps, "plantSeed");
		Assert.notNull(plantSeed, "场景有 plantSeed 步");
		if (plantSeed == null) {
			return;
		}
		var plantReqs:Array<Dynamic> = cast Reflect.field(Reflect.field(plantSeed, "checkpoint"), "requests");
		Assert.notNull(plantReqs, "plantSeed 步 checkpoint.requests 是数组");
		if (plantReqs == null) {
			return;
		}
		Assert.equals(1, plantReqs.length, '播种步恰一条期望请求，got ${plantReqs.length}');
		if (plantReqs.length == 1) {
			Assert.equals("farmlandstatus", Std.string(Reflect.field(plantReqs[0], "mod")), "mod=farmlandstatus");
			Assert.equals("planting", Std.string(Reflect.field(plantReqs[0], "act")), "act=planting");
			var params:Dynamic = Reflect.field(plantReqs[0], "params");
			Assert.notNull(params, "请求声明有 params 对象");
			if (params != null) {
				Assert.equals("4", Std.string(Reflect.field(params, "place")),
					'params.place="4"（字符串字面——plant.record.json 同键同形态）');
				Assert.equals("2", Std.string(Reflect.field(params, "cId")),
					'params.cId="2"（fixture 白萝卜 cId=2，cropstype.php:5）');
			}
		}
		var plantState:Dynamic = Reflect.field(Reflect.field(plantSeed, "checkpoint"), "state");
		Assert.notNull(plantState, "plantSeed 步声明 state");
		if (plantState != null) {
			var lands:Dynamic = Reflect.field(plantState, "lands");
			Assert.notNull(lands, "plantSeed 步 state.lands 在");
			if (lands != null) {
				var land4:Dynamic = Reflect.field(lands, "4");
				Assert.notNull(land4, 'plantSeed 步 state.lands["4"] 在');
				if (land4 != null) {
					Assert.equals(2, Reflect.field(land4, "cId"),
						"land4 cId=2（应答 farmlandstatus_planting.php:79 落地 _cId=2 → onOperateSuccessPlant FarmLandModel.hx:988-994）");
				}
			}
		}
	}

	// 拍法：前三步 screenshot 单张（背包条/种子光标定格）；plantSeed 步
	// burst 8 拍×200ms（同 plant.json 收获步拍法）——播种后画面的整幅连拍，
	// 能量曲线是 --self-check 门禁有牙的判定面（buildSelfCheck 要求基线
	// 曲线有非零点：curveBaseline.some(v => v!==0)）
	public function test_plantseed_declares_burst_and_earlier_steps_screenshots() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		for (name in ["enter", "openBag", "clickSeed"]) {
			var st = stepByName(steps, name);
			Assert.notNull(st, '场景有 ${name} 步');
			if (st == null) {
				return;
			}
			Assert.isTrue(Reflect.field(Reflect.field(st, "checkpoint"), "screenshot") == true,
				'${name} 步 screenshot 单张（定格基线——openBag 钉 stageMouse 后背包条必须上屏、clickSeed 种子光标必须在场）');
			Assert.isFalse(Reflect.hasField(Reflect.field(st, "checkpoint"), "burst"),
				'${name} 步不声明 burst（连拍只在播种步）');
		}
		var plantSeed = stepByName(steps, "plantSeed");
		Assert.notNull(plantSeed, "场景有 plantSeed 步");
		if (plantSeed == null) {
			return;
		}
		var burst:Dynamic = Reflect.field(Reflect.field(plantSeed, "checkpoint"), "burst");
		Assert.notNull(burst, "plantSeed 步 checkpoint 有 burst（播种画面连拍——视觉判定面）");
		if (burst == null) {
			return;
		}
		Assert.equals(200, Reflect.field(burst, "intervalMs"),
			"intervalMs=200（framesForMs(200)=5 帧间隔泵，plant.json:67 收获步同款拍法）");
		Assert.equals(8, Reflect.field(burst, "count"), "count=8（连拍窗 ~1.4s 覆盖播种后画面）");
	}

	// 复用共享 boot fixture：场景**不得**声明 userRunFixture 覆盖——场景
	// 判定前提就是 uid=1 快照原样（land4/5 空地可播种）；「已买种子」的
	// 前提走 repertory 应答 fixture（nodeboot mync-<mod>-<act>.json 匹配
	// 层），不动共享 user_run（// issue #112 场景级机制同款边界）
	public function test_scenario_reuses_shared_boot_fixture() {
		var scenario = loadJson(SCENARIO_PATH, "背包选种播种场景");
		if (scenario == null) {
			return;
		}
		Assert.isNull(Reflect.field(scenario, "userRunFixture"),
			"不声明 userRunFixture：走缺省共享 fixtures/mync-user-run.json（uid=1 快照原样是判定前提；背包数据的偏离在 repertory fixture 层，不进 boot 应答）");
	}

	// 执行器词表收编（issue「词表/格式契约变更须两侧同动」的执行器侧）：
	// scenario.mjs 有 clickTool 独立原语（含 stageMouse 钉点通道）与
	// clickBagItem 原语。源串断言沿 ScenarioRunnerContractTest 的
	// scenarioMjsSource idiom——词表归属执行器，该门只要求存在、不钉
	// 实现形态
	public function test_runner_declares_clicktool_and_clickbagitem_primitives() {
		if (!FileSystem.exists(RUNNER_PATH)) {
			Assert.fail('${RUNNER_PATH} 缺失：场景运行器本体');
			return;
		}
		var source = File.getContent(RUNNER_PATH);
		Assert.isTrue(source.indexOf("clickBagItem: async") >= 0,
			"scenario.mjs 收编 clickBagItem 执行器原语（issue #141 交付物：定位 PackItem 实例派 click——词表缺它则 clickSeed 步 action.type 判红）");
		Assert.isTrue(source.indexOf("clickTool: async") >= 0,
			"scenario.mjs 收编独立 clickTool 执行器原语（issue #141：开背包的「点工具、不点地块」此前只有 clickLand 前缀形态）");
		Assert.isTrue(source.indexOf("stageMouse") >= 0,
			"scenario.mjs 的 clickTool 原语有 stageMouse 钉点通道（openfl Stage __mouseX/__mouseY 背存字段直写——背包条 adjustPosition 的定位前提，#140 探针证形）");
		Assert.isTrue(source.indexOf("waitForReady|clickLand|clickTool|clickBagItem|clickGuide|clickSymbol|clickRefresh|openWindow") >= 0,
			"词表报错串已收编两个新原语（判红信息与词表同步——报错串还是旧词表会把新原语的用法误报为词表外；#147 合并后串含 clickGuide|clickSymbol，2026-12-05 解冲突时对齐）");
	}

	// 应答 fixture 按 PHP echo 逐字（issue #141 交付物 1，#168 交付、本门
	// 钉回归护网）：整包 '[' . implode(',', (array)$packagearr) . ']'
	// （repertory_getuserseed.php:61），单行白萝卜按 :12 的串接模板
	// '{"type":1,"cId":<key>,"cName":"<cName>","amount":<value>,"lifecycle":
	// <hour>,"level":<cLevel>}'——键序是 PHP 模板序、trim 后整串逐字。
	// 值出处：cropstype.php:5 cId=2（cName=白萝卜、cLevel=0、
	// growthCycle=36000 → :11 $hour=36000/3600=10）、amount=16
	// （单块收成 output=16）。偏差登记：uid=1 快照 package=NULL 空背包
	// （initialized.sql:5718），fixture 直接提供「已买种子」态
	public function test_repertory_fixture_is_php_echo_shape() {
		if (!FileSystem.exists(FIXTURE_PATH)) {
			Assert.fail('${FIXTURE_PATH} 缺失：repertory/getUserSeed 应答 fixture（issue #141 交付物 1）');
			return;
		}
		var raw = StringTools.trim(File.getContent(FIXTURE_PATH));
		Assert.equals('[{"type":1,"cId":2,"cName":"白萝卜","amount":16,"lifecycle":10,"level":0}]', raw,
			"fixture 整包 = PHP echo 逐字（repertory_getuserseed.php:61 '[' . implode . ']'，单行 :12 串接模板的键序——白萝卜：cropstype.php:5 cName/cLevel=0/growthCycle=36000→lifecycle=10、amount=16=output；uid=1 package=NULL 的偏离已在 issue 登记：fixture 代表「已买种子」用户）");
		var fixture:Dynamic = loadJson(FIXTURE_PATH, "repertory 应答 fixture");
		if (fixture == null) {
			return;
		}
		Assert.isTrue(Std.isOfType(fixture, Array), "fixture 是 JSON 数组（echo 整包形态）");
		if (!Std.isOfType(fixture, Array)) {
			return;
		}
		var rows:Array<Dynamic> = cast fixture;
		Assert.equals(1, rows.length, '恰 1 行种子（fixture 只供白萝卜），got ${rows.length}');
		if (rows.length != 1) {
			return;
		}
		var row:Dynamic = rows[0];
		Assert.equals(1, Reflect.field(row, "type"), "type=1（PHP 字面——客户端 Consts.ITEM_TYPE_SEED=\"1\" 同值，Consts.hx:299）");
		Assert.equals(2, Reflect.field(row, "cId"), "cId=2（白萝卜，cropstype.php:5）");
		Assert.equals("白萝卜", Std.string(Reflect.field(row, "cName")), "cName=白萝卜（cropstype.php:5）");
		Assert.equals(16, Reflect.field(row, "amount"), "amount=16（单块收成 output=16，cropstype.php:5；播种后 onBagRemoved 本地扣到 15）");
		Assert.equals(10, Reflect.field(row, "lifecycle"), "lifecycle=10（growthCycle=36000 → $hour=36000/3600=10，repertory_getuserseed.php:11）");
		Assert.equals(0, Reflect.field(row, "level"), "level=0（cLevel=0，cropstype.php:5）");
	}

	// ---------------------------------------------------------------- 基线记录侧

	// 记录四步全绿（判定语义同 plant：期望 ⊆ 实测，scenario.mjs judgeRecord）
	public function test_record_all_steps_green() {
		var record = loadJson(RECORD_PATH, "背包选种播种基线记录");
		if (record == null) {
			return;
		}
		Assert.equals("bag-plant", Std.string(Reflect.field(record, "scenario")), "基线 scenario == bag-plant（命名场景的自录快照）");
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(4, steps.length, '基线判定清单四步一判，got ${steps.length}');
		if (steps.length != 4) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")));
		Assert.equals("openBag", Std.string(Reflect.field(steps[1], "name")));
		Assert.equals("clickSeed", Std.string(Reflect.field(steps[2], "name")));
		Assert.equals("plantSeed", Std.string(Reflect.field(steps[3], "name")));
		for (st in steps) {
			Assert.isTrue(Reflect.field(st, "pass") == true,
				'step ${Std.string(Reflect.field(st, "name"))} pass == true（请求/状态/视觉全命中——#118 断链形态若回归，clickSeed 后的 planting 请求发不出、此步必红）');
		}
	}

	// 请求序列（整份记录）：repertory/getUserSeed 恰 1 次（首开拉数据后
	// 全程本地维护——播种的扣量走 onBagRemoved 的 updateBag 本地刷新、
	// 不 reload）；farmlandstatus/planting 恰 1 次且 wire 参数含 place=4/
	// cId=2；user/run 恰 1 次（boot 单发）
	public function test_record_journal_counts_and_planting_params() {
		var record = loadJson(RECORD_PATH, "背包选种播种基线记录");
		if (record == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组（拦截记录的全部 mync mod 请求）");
		if (reqs == null) {
			return;
		}
		var bagSeed = 0;
		var planting = 0;
		var plantingParams:Dynamic = null;
		var userRun = 0;
		for (r in reqs) {
			var mod:String = Std.string(Reflect.field(r, "mod"));
			var act:String = Std.string(Reflect.field(r, "act"));
			if (mod == "repertory" && act == "getUserSeed") {
				bagSeed++;
			}
			if (mod == "farmlandstatus" && act == "planting") {
				planting++;
				plantingParams = Reflect.field(r, "params");
			}
			if (mod == "user" && act == "run") {
				userRun++;
			}
		}
		Assert.equals(1, bagSeed,
			'repertory/getUserSeed 恰 1 次（首开 model.dirty 支单发；播种后 MyBagController.onBagRemoved :137-156 本地扣量 updateBag 不 reload、_buyType="" 不进 onBagDirty reload 支 :70-79——多次即背包数据链回归），got ${bagSeed}');
		Assert.equals(1, planting, 'farmlandstatus/planting 恰 1 次（只播种 land4 一次），got ${planting}');
		Assert.equals(1, userRun, 'user/run 恰 1 次（boot 单发），got ${userRun}');
		Assert.notNull(plantingParams, "planting 请求的 wire 参数在记录里");
		if (plantingParams != null) {
			Assert.equals("4", Std.string(Reflect.field(plantingParams, "place")),
				'planting wire params.place="4"（UID=1 仅 land4/5 空地；farmKey/farmTime 是 VOLATILE_PARAMS 剥除）');
			Assert.equals("2", Std.string(Reflect.field(plantingParams, "cId")),
				'planting wire params.cId="2"（光标参数 "1,2" 的 cId 段——背包链装的光标与 plant.json 直注光标在 wire 面逐字同形）');
		}
	}

	// 记录侧播种后的观察状态：land4 cId=2 落地（应答处理器当帧落地，
	// FarmLandModel.hx:988-994）；其余三步 visual 是 screenshot 单张形态
	public function test_record_plantseed_state_and_visual_shapes() {
		var record = loadJson(RECORD_PATH, "背包选种播种基线记录");
		if (record == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		if (steps == null) {
			Assert.fail("基线 steps 缺失");
			return;
		}
		var plantSeed = stepByName(steps, "plantSeed");
		Assert.notNull(plantSeed, "基线有 plantSeed 步");
		if (plantSeed == null) {
			return;
		}
		var state:Dynamic = Reflect.field(plantSeed, "state");
		Assert.notNull(state, "plantSeed 步记录观察状态");
		if (state != null) {
			var lands:Dynamic = Reflect.field(state, "lands");
			Assert.notNull(lands, "plantSeed 步 state.lands 在");
			if (lands != null) {
				var land4:Dynamic = Reflect.field(lands, "4");
				Assert.notNull(land4, 'plantSeed 步 state.lands["4"] 在（观察快照含声明地块）');
				if (land4 != null) {
					Assert.equals(2, Reflect.field(land4, "cId"),
						"观察 land4 cId=2（播种应答落地——cropStatus 落 0 不另钉，声明面只钉 cId）");
				}
			}
		}
		// 拍法回声：前三步 screenshot（1 帧 0 曲线点）、播种步 burst
		//（8 帧 7 点，对齐门 SceneShotDiff.recordMatches 同语义）
		for (name in ["enter", "openBag", "clickSeed"]) {
			var st = stepByName(steps, name);
			if (st == null) {
				Assert.fail('基线缺 ${name} 步');
				continue;
			}
			var v:Dynamic = Reflect.field(st, "visual");
			Assert.notNull(v, '${name} 步必须录有 visual 段（缺 = 记录没录上，不许静默绿）');
			if (v == null) {
				continue;
			}
			Assert.equals("screenshot", Std.string(Reflect.field(v, "kind")), '${name} 步拍法 kind=screenshot（场景声明）');
			var frames:Array<Dynamic> = cast Reflect.field(v, "frames");
			Assert.notNull(frames, '${name} 步 frames 是数组');
			if (frames != null) {
				Assert.equals(1, frames.length, '${name} 步帧数 = 1（screenshot 单张）');
			}
		}
		var v:Dynamic = Reflect.field(plantSeed, "visual");
		Assert.notNull(v, "plantSeed 步必须录有 visual 段（缺 = 记录没录上，不许静默绿）");
		if (v == null) {
			return;
		}
		Assert.equals("burst", Std.string(Reflect.field(v, "kind")), "plantSeed 步拍法 kind=burst（场景声明）");
		Assert.equals(200, Reflect.field(v, "intervalMs"), "intervalMs 回声 = 场景声明 200");
		Assert.equals(8, Reflect.field(v, "count"), "count 回声 = 场景声明 8");
		var frames:Array<Dynamic> = cast Reflect.field(v, "frames");
		Assert.notNull(frames, "plantSeed 步 frames 是数组");
		if (frames != null) {
			Assert.equals(8, frames.length, "连拍帧数 = count = 8（对齐门 SceneShotDiff.recordMatches）");
		}
		var curve:Array<Dynamic> = cast Reflect.field(v, "curve");
		Assert.notNull(curve, "plantSeed 步 curve 是数组");
		if (curve != null) {
			Assert.equals(7, curve.length, "能量曲线点数 = count-1 = 7（同一条对齐规则）");
			var hasEnergy = false;
			for (c in curve) {
				if ((Std.isOfType(c, Int) || Std.isOfType(c, Float)) && c != 0) {
					hasEnergy = true;
				}
			}
			Assert.isTrue(hasEnergy,
				"播种步连拍曲线有非零能量点（--self-check 的有牙前提：buildSelfCheck 要求 curveBaseline.some(v=>v!==0)——全零曲线下冻住注入也全零、门禁空转必假阴；能量来自场景既有环境动画，见场景 desc）");
		}
	}
}
