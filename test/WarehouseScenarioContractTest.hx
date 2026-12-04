package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 仓库开窗场景（warehouse）的数据契约门（issue #145 write-tests 阶段——
 * tools/scenarios/warehouse.json、warehouse.record.json、scenario.mjs 的
 * openWindow 原语与 windowsTrace 采集通道都不存在，本文件按依赖项**预期
 * 失败**；①件的 nodeboot 整名路由层与应答 fixture 已由 #144 交付，对应
 * 断言是即绿的回归护网）。RefreshScenarioContractTest /
 * HarvestRegionEnergyContractTest 同款口径：场景声明是判定输入、基线记录
 * 是判定输出，两侧同构（tools/scenario.mjs 头注的格式契约）；判定语义
 * 不改，只加场景与窗口观察通道。
 *
 * 三件套对位（issue #145「仓库开窗场景验收三件套」）：
 * ① mod 无 act 全名请求 fixture 通道（#144 已交付，本文件钉回归护网）：
 *   nodeboot 对无 act 的整名 mod 加一层 fixtures/mync-<mod>.json 匹配
 *   （tools/nodeboot/nodeboot.mjs:152；:140-145 注记缺省回落的崩溃链——
 *   user_run 整包被 WarehouseCropsParser 解析出 crops:null，
 *   WarehouseModel.onCropsLoaded 的 [].concat(null)=[null] 读 _id 即崩），
 *   fixtures/mync-cgi_farm_getusercrop.json 的内容按 PHP echo 逐字
 *   （legacy/deploy/QFarmFlash/source/core/source/nc/mod/
 *   cgi_farm_getusercrop.php:38）。
 * ② openWarehouse 执行件：场景动作表新原语 openWindow——点导航条第
 *   index 个按钮（仓库 = BUTTONS[5]，NavigationBar.hx:76）；索引定位绕开
 *   name 的 openfl get/set 存取器裸读坑（裸 JS 读 o.name 恒 undefined，
 *   clickRefresh 同款注记 scenario.mjs:684-687）。「name=="warehouse" 查
 *   不到」疑点已由 #144 探针 acc() 存取器通道实证按钮在树（恰 1 个）＝
 *   非翻译缺陷，不另开 issue——issue 指令「在场景里先用索引定位绕过」。
 * ③ 居中/可见性断言基线：开窗步 checkpoint 声明 windows（按 windowName
 *   追踪的观察通道，opt-in——缺省不进声明也不进记录，#112 region 同款；
 *   windowName 同是 get/set 存取器（BaseWindow.hx:104），运行器按名找窗
 *   走 get_windowName() 通道——clickRefresh 的 get_name 注记同款坑）
 *   + burst 连拍；记录侧 visual 段带 windows 回声（两侧同构）+
 *   windowsTrace 逐帧观察。关窗 Move.Out 不在本基线（单开场景、无关窗
 *   原语——issue「若录制覆盖」的条件不成立，Out 的对称断言不进本门）。
 *
 * 开窗链（场景点击路径，逐环源码）：openWindow index=5（NavigationBar
 * BUTTONS[5]="ButtonWarehouse" :76、BUTTONS_NAME[5]="warehouse" :77、
 * NAV_WAREHOUSE=5 :45）→ 按钮 CLICK else 支 ViewEvent.CHILD_CLICK →
 * FarmApplication.hx:939 loadLater([…, MSG_SHOW_WAREHOUSE, …]) 懒加载
 * 仓库模块（首次点击只触发模块下载，onModuleLoadSuccess 补发被存起的
 * 消息——窗口在补发里开）→ WarehouseController.onShowWarehouse
 * data==null 支（:337-342）：winCtrl.open(m_view) 先开窗、后
 * cropDirty=true + loadCrops()——WarehouseModel.loadCrops（:411-414
 * cropDirty 门）单发 CMD_GET_WAREHOUSE_CROPS（__body=null，
 * Utils.buildRequest src/common/misc/Utils.hx:33-44）；loadFishs/
 * loadCrystal 只在 currentPage 是 WarehouseFishPage/CardsPage 才发
 * （:343-349），默认 tab 0 =「蔬果」PlantsPage（WarehouseView.hx:269）→
 * 首开整份记录 cgi_farm_getusercrop 恰 1 次。请求 URL 模板无 act
 * （ServerServices.hx:78）；服务端整名分发（mync.php:68 $mod_list 整名
 * 条目 + :176-177 拼 mod.'_'.act、act 可选、:182 in_array($mod_list)
 * 白名单门）；
 * spec/protocol.json entries/nc/mods/cgi_farm_getusercrop.dispatch_query
 * =["mod=cgi_farm_getusercrop"]（无 act=）——ScenarioRunnerContractTest.hx
 * :552-572 整名形状门同源。
 *
 * 居中公式（③件断言值全部由此推导；html5 舞台 860×500，Project.xml:11）：
 *   PopUpManager.addPopUp param3 缺省 true → centerPopUp（:130）：
 *   x=int(middle(860,500))=int(860/2-500/2)=180、
 *   y=int(middle(500,392))=int(500/2-392/2)=54（middle=a/2-b/2，
 *   AlignUtil.hx:35-37；窗体 500×392 WarehouseView.hx:99-100；y<0 钳 0
 *   不生效 54>0）。真窗落点 (180,54) 全程不动摇。
 *   开窗效果 Move.In（BaseWindow.hx:41 effect=Move；Move.hx:23-49）：
 *   快照位图 setPosition 拷真窗 x/y → TweenLite.from(bitmap, 0.3s,
 *   {alpha:0, y:bitmap.y+Move.distance})——distance=30（Move.hx:16）→
 *   位图起点 y=54+30=84、alpha=0（from 的 immediateRender 起点，
 *   TweenLite.hx:231-237）；缓动 easeOut=1-(1-t/d)²（TweenLite.hx:240-243，
 *   defaultEase :73）、duration=300ms（TweenEffect.hx:18）→
 *   y(t)=84-30*(1-(1-t/300)²) 单调滑到 54；onComplete（Move.hx:36-45）
 *   setSnap 复位真窗 visible=true、removeChild(bitmap)——位图在场期间
 *   真窗一直 visible=false（Move.hx:31 setSnap 以位图代位、隐藏真窗）。
 *   「#119 先左上角闪再居中」的回归形态 = copyProperties 被静默跳过：
 *   位图留在 (0,0)（x=0 幽灵帧、y 终值 0+30=30）——本文件逐帧钉 x/y，
 *   两种形态都必红。
 *
 * windowsTrace 的采样契约（implement 侧接线按此，条目形
 * {"win":{x,y,visible}|null, "bmp":{x,y,alpha}|null}）：
 *   - 条目 0 = t0 样本：应答处理屏障（网络静默、一帧不泵）之后、
 *     SETTLE_BURST_PRE 泵之前（scenario.mjs:153，泵 1 帧 = 41.67ms）——
 *     冻结钟下 from Tween 建立后未泵过帧，p=0：bmp=(180,84,alpha 0)、
 *     win=(180,54,visible false)。这是「y 从 84 起」唯一可观测点：settle
 *     前置泵之后再采，首见帧已是 p=41.67/300 → y=84-30*(1-(1-0.1389)²)
 *     ≈76.24，84 的起点被泵吃掉（#144 探针为同一目的做了第二跳同步开窗
 *     才捕到帧 0）。
 *   - 条目 1..count = 每拍一采样。拍点时刻：framesForMs(100)=
 *     round(100/41.667)=2 帧/拍（ScenarioVisual.framesForMs；frameStepMs
 *     =1000/24，Project.xml fps=24 → #111 FrameRateGlue 钉 stage.frameRate
 *     24）→ 拍点在累计泵 1/3/5/7/9/11 帧 = 41.67/125/208.33/291.67/375/
 *     458.33ms；count=6 连拍窗 [0,458.33ms] ⊇ 300ms 开窗动效 + 末两拍
 *     （375/458.33ms，均已过 300ms）停稳定格帧——issue「burst 覆盖整个
 *     开窗动效 + 一张停稳定格帧」。补间在第 8 泵（333.3ms）过 300ms →
 *     条目 5/6 已 onComplete（bmp=null、真窗 visible=true）。
 *   - 本场景开窗先于检查点（请求在 winCtrl.open 之后才发、应答处理不泵
 *     帧），全部条目 win 非 null；windowsTrace 长度 = count+1 = 7。
 */
class WarehouseScenarioContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/warehouse.json";
	static final RECORD_PATH:String = "tools/scenarios/warehouse.record.json";
	// ①件：#144 交付的整名应答 fixture（按 mod=cgi_farm_getusercrop 整名匹配）
	static final FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-cgi_farm_getusercrop.json";
	// 源串断言沿 ScenarioRunnerContractTest 的 scenarioMjsSource idiom（:743-749）
	static final RUNNER_PATH:String = "tools/scenario.mjs";
	static final NODEBOOT_PATH:String = "tools/nodeboot/nodeboot.mjs";

	public function new() {}

	static function loadJson(path:String, what:String):Dynamic {
		if (!FileSystem.exists(path)) {
			// utest 的 Assert 记录后不中断方法：返回 null，由调用方的空值守卫收尾
			Assert.fail('${what}缺失：${path}（issue #145 交付物，implement 阶段按 issue 生成/自录）');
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

	// 两步序列 enter→openWarehouse：enter 同 plant.json 的进农场步（等启动
	// 链就绪、boot 请求已发、单张定格基线）；openWarehouse 是仓库开窗步
	//（issue 原文「openWarehouse 执行件」）
	public function test_scenario_declares_enter_then_openwarehouse_sequence() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		Assert.equals("warehouse", Std.string(Reflect.field(scenario, "name")), "场景 name == warehouse");
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		Assert.notNull(steps, "steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(2, steps.length, '两步 enter→openWarehouse（issue #145 开窗场景面），got ${steps.length}');
		if (steps.length != 2) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")), "第一步 enter（同 plant 的进农场步）");
		Assert.equals("openWarehouse", Std.string(Reflect.field(steps[1], "name")), "第二步 openWarehouse（issue「openWarehouse 执行件」）");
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

	// openWarehouse 步的执行器原语：openWindow 点导航条第 index 个按钮，
	// index=5 = 仓库。索引定位是 issue 指令：按钮 name 是 openfl get/set
	// 存取器，裸 JS 读恒 undefined（#144 探针 acc() 通道实证按钮在树——
	// 非翻译缺陷），场景不按名定位
	public function test_openwarehouse_action_is_openwindow_clicking_nav_index_five() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "openWarehouse");
		Assert.notNull(st, "场景有 openWarehouse 步");
		if (st == null) {
			return;
		}
		var action:Dynamic = Reflect.field(st, "action");
		Assert.notNull(action, "openWarehouse 步有 action");
		if (action == null) {
			return;
		}
		Assert.equals("openWindow", Std.string(Reflect.field(action, "type")),
			"action.type=openWindow（issue「场景动作表新增开窗原语」——现状词表 waitForReady|clickLand|clickRefresh，scenario.mjs:713）");
		Assert.equals(5, Reflect.field(action, "index"),
			"index=5：导航条仓库按钮 BUTTONS[5]=\"ButtonWarehouse\"（NavigationBar.hx:76；NAV_WAREHOUSE=5 :45、BUTTONS_NAME[5]=\"warehouse\" :77）——索引定位绕开 name 存取器裸读坑（issue 指令）");
	}

	// openWarehouse 步恰声明一条整名 mod 请求：mod=cgi_farm_getusercrop、
	// act=""（URL 模板无 act）、params 不钉键（__body=null，wire 公共参数
	// farmKey/farmTime 剥除、uIdx/uinY 额外键不判红）
	public function test_openwarehouse_checkpoint_declares_whole_name_mod_request() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "openWarehouse");
		Assert.notNull(st, "场景有 openWarehouse 步");
		if (st == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(Reflect.field(st, "checkpoint"), "requests");
		Assert.notNull(reqs, "openWarehouse 步 checkpoint.requests 是数组");
		if (reqs == null) {
			return;
		}
		Assert.equals(1, reqs.length,
			'开窗步恰一条期望请求（首开 null-data 支只发 loadCrops 一条——WarehouseController.hx:340-342 先开窗后单发），got ${reqs.length}');
		if (reqs.length != 1) {
			return;
		}
		var req = reqs[0];
		Assert.equals("cgi_farm_getusercrop", Std.string(Reflect.field(req, "mod")),
			"mod=cgi_farm_getusercrop（ServerServices.hx:78 cmdMap[CMD_GET_WAREHOUSE_CROPS]，URL 模板无 act——①件的整名请求）");
		// act 键缺失时 Std.string(null)=="null" 会悄悄过等值门，先取值再比
		var actRaw:Dynamic = Reflect.field(req, "act");
		var act:String = actRaw == null ? "null" : Std.string(actRaw);
		Assert.equals("", act,
			'act=""（整名 dispatch：mync.php:68 mod_list 整名条目 + :176-177 拼 mod."_".act、act 可选、:182 白名单门；记录侧 act 照录空串——plant.record.json 的 cgi_fish_index 同形态，ScenarioRunnerContractTest.hx:634 test_record_whole_name_dispatch_request_recorded_without_act 镜像），got "${act}"');
		var params:Dynamic = Reflect.field(req, "params");
		Assert.notNull(params,
			"请求声明有 params 对象（可为空——__body=null，Utils.buildRequest src/common/misc/Utils.hx:33-44；wire 公共参数 farmKey/farmTime 是 VOLATILE_PARAMS 剥除（scenario.mjs:169/:175）、uIdx/uinY 额外键不判红（matchRequest 只判期望键，scenario.mjs:193-201））");
	}

	// 开窗步声明 windows 观察通道（按 windowName 追踪，opt-in——缺省不进
	// 声明也不进记录，#112 region 同款）与覆盖动效的 burst：6 拍×100ms
	// 连拍窗 [0,458.33ms] ⊇ 300ms 开窗动效 + 末两拍停稳定格帧
	public function test_openwarehouse_declares_window_trace_and_effect_covering_burst() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(scenario, "steps"), "openWarehouse");
		Assert.notNull(st, "场景有 openWarehouse 步");
		if (st == null) {
			return;
		}
		var checkpoint:Dynamic = Reflect.field(st, "checkpoint");
		Assert.notNull(checkpoint, "openWarehouse 步有 checkpoint");
		if (checkpoint == null) {
			return;
		}
		var windows:Dynamic = Reflect.field(checkpoint, "windows");
		Assert.notNull(windows, "checkpoint.windows 是数组（窗口观察通道声明——记录侧按此采 windowsTrace，缺省不采集）");
		if (windows == null) {
			return;
		}
		Assert.isTrue(Std.isOfType(windows, Array), "checkpoint.windows 是字符串数组（按 windowName 声明要追踪的窗口）");
		if (!Std.isOfType(windows, Array)) {
			return;
		}
		var names:Array<Dynamic> = cast windows;
		Assert.equals(1, names.length, 'windows 恰 1 个窗口名（本场景只开仓库窗），got ${names.length}');
		if (names.length != 1) {
			return;
		}
		Assert.equals("warehouse", Std.string(names[0]),
			'windows[0]="warehouse"（WarehouseView windowName=WINDOW_NAME_WAREHOUSE，WarehouseView.hx:102；Consts.hx:245 值 "warehouse"）');
		var burst:Dynamic = Reflect.field(checkpoint, "burst");
		Assert.notNull(burst, "checkpoint 有 burst（连拍——开窗动效的判定面）");
		if (burst == null) {
			return;
		}
		Assert.equals(100, Reflect.field(burst, "intervalMs"),
			"intervalMs=100（framesForMs(100)=round(100/41.667)=2 帧/拍——拍点 41.67/125/…/458.33ms，frameStepMs=1000/24）");
		Assert.equals(6, Reflect.field(burst, "count"),
			"count=6（连拍窗 [0,458.33ms] ⊇ 300ms 开窗动效（TweenEffect.hx:18 duration=300）+ 末两拍 375/458.33ms 停稳定格帧——issue「burst 覆盖整个开窗动效 + 一张停稳定格帧」）");
	}

	// 复用共享 boot fixture：场景**不得**声明 userRunFixture 覆盖——仓库
	// 场景的判定前提就是 uid=1 快照原样（fruit=NULL → crop:[]），没有偏离
	// 快照的初始态需求（harvest-all 要多块成熟地才用覆盖口，// issue #112
	// 场景级机制）
	public function test_scenario_reuses_shared_boot_fixture() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		Assert.isNull(Reflect.field(scenario, "userRunFixture"),
			"不声明 userRunFixture：走缺省共享 fixtures/mync-user-run.json（nodeboot.mjs:109）——enter 同 plant、仓库窗数据来自整名 fixture 而非 boot 应答");
	}

	// ②③件的执行器侧存在性：scenario.mjs 收编 openWindow 原语 + 有
	// windowsTrace 采集通道。源串断言沿 scenarioMjsSource idiom（:743-749）——
	// 词表/通道归属执行器，该门只要求存在，不钉实现形态
	public function test_runner_declares_openwindow_primitive_and_window_trace_channel() {
		if (!FileSystem.exists(RUNNER_PATH)) {
			Assert.fail('${RUNNER_PATH} 缺失：场景运行器本体（#17 点名）');
			return;
		}
		var source = File.getContent(RUNNER_PATH);
		Assert.isTrue(source.indexOf("openWindow") >= 0,
			"scenario.mjs 收编 openWindow 执行器原语（issue #145 ②件：openWarehouse 步 action.type=openWindow 点导航条按钮——现状词表 waitForReady|clickLand|clickRefresh，scenario.mjs:713）");
		Assert.isTrue(source.indexOf("windowsTrace") >= 0,
			"scenario.mjs 有 windowsTrace 采集通道（issue #145 ③件：checkpoint.windows 声明 → 记录 visual 段带 windows 回声 + windowsTrace 逐帧观察——居中/可见性断言的载体；缺它基线只剩像素指纹，「闪到左上」的回归只能靠人眼比对截图）");
	}

	// ①件回归护网（#144 已交付即绿）：nodeboot 对无 act 的整名 mod 有
	// mync-<mod>.json 匹配层——抽掉它，cgi_farm_getusercrop 只能吃
	// user_run 整包 → WarehouseCropsParser crops:null → onCropsLoaded
	// 的 [].concat(null) 崩，场景根本跑不到视觉对拍段
	public function test_nodeboot_routes_whole_name_mod_fixture() {
		if (!FileSystem.exists(NODEBOOT_PATH)) {
			Assert.fail('${NODEBOOT_PATH} 缺失：nodeboot 垫层（#17 点名）');
			return;
		}
		var source = File.getContent(NODEBOOT_PATH);
		Assert.isTrue(source.indexOf("mync-${mod}.json") >= 0,
			"nodeboot 有 mync-<mod>.json 整名匹配层（#144：无 act 的 CGI 模——cmdMap 里 mod=cgi_farm_getusercrop 这族 URL 模板本就不带 act，nodeboot.mjs:152；崩溃链注记 :140-145）");
		Assert.isTrue(FileSystem.exists(FIXTURE_PATH),
			'整名应答 fixture 存在：${FIXTURE_PATH}（按 mod=cgi_farm_getusercrop 整名命中，#144 交付）');
	}

	// ①件回归护网（#144 已交付即绿）：fixture 内容按 PHP echo 逐字——
	// 键 {allFlower, crop, flowerPath}（cgi_farm_getusercrop.php:38 三段
	// 拼接）、crop=[]（uid=1 fruit=NULL → $fruitarr='[]'）、allFlower 20 条
	//（allflower.php）、flowerPath 字面
	public function test_warehouse_crops_fixture_is_php_echo_shape() {
		var fixture:Dynamic = loadJson(FIXTURE_PATH, "仓库整名应答 fixture");
		if (fixture == null) {
			return;
		}
		var fields:Array<String> = Reflect.fields(fixture);
		Assert.equals(3, fields.length,
			'fixture 恰三键 allFlower/crop/flowerPath（echo :38 三段拼接），got ${fields}');
		// crop：[] —— 空仓库的诚实快照值，也是探针/场景跑得起来的前提
		var crop:Dynamic = Reflect.field(fixture, "crop");
		Assert.notNull(crop, "crop 键在（echo :38 \"crop\":$fruitarr）");
		Assert.isTrue(Std.isOfType(crop, Array),
			"crop 是 JSON 数组（php :33-36 空 fruit 走 else 支给整串 '[]'——不是 null、不是对象数组）");
		if (Std.isOfType(crop, Array)) {
			Assert.equals(0, cast(crop, Array<Dynamic>).length,
				"crop 空数组（uid=1 快照 fruit=NULL，initialized.sql:5681 列定义 :5718 行 → qf_decode 不出条目 → foreach 不进 → $fruitarr='[]'；null 会被 WarehouseModel.onCropsLoaded 的 [].concat(null)=[null] 读 _id 崩——nodeboot.mjs:140-145 注记）");
		}
		// allFlower：全部花束配置（mync.php:187 qf_getCache('allflower','/nc/')
		// → config/nc/allflower.php 恰 20 条，键 1..20）
		var allFlower:Dynamic = Reflect.field(fixture, "allFlower");
		Assert.notNull(allFlower, "allFlower 键在（echo :38 qf_jsonCode(array_values($allflower))）");
		if (allFlower == null || !Std.isOfType(allFlower, Array)) {
			Assert.fail("allFlower 是 JSON 数组（array_values 输出）");
			return;
		}
		var flowers:Array<Dynamic> = cast allFlower;
		Assert.equals(20, flowers.length,
			'allFlower 20 条（config/nc/allflower.php 恰 20 个花束条目），got ${flowers.length}');
		if (flowers.length != 20) {
			return;
		}
		var first:Dynamic = flowers[0];
		Assert.equals("隐藏在心中的爱，纯洁的祝福。", Std.string(Reflect.field(first, "desc")),
			"首条 desc（allflower.php:4 逐字）");
		Assert.equals(1, Reflect.field(first, "fId"), "首条 fId=1（allflower.php:4）");
		Assert.equals("最爱纯真", Std.string(Reflect.field(first, "fName")), "首条 fName（allflower.php:4 逐字）");
		var need:Dynamic = Reflect.field(first, "need");
		Assert.notNull(need, "首条 need 是数组（allflower.php:4 array(array(\"amount\"=>33,\"cId\"=>105))）");
		if (need != null && Std.isOfType(need, Array)) {
			var needArr:Array<Dynamic> = cast need;
			Assert.equals(1, needArr.length, "首条 need 恰 1 项（allflower.php:4）");
			if (needArr.length == 1) {
				Assert.equals(33, Reflect.field(needArr[0], "amount"), "首条 need[0].amount=33（allflower.php:4）");
				Assert.equals(105, Reflect.field(needArr[0], "cId"), "首条 need[0].cId=105（allflower.php:4）");
			}
		}
		Assert.equals(20, Reflect.field(flowers[19], "fId"),
			"末条 fId=20（allflower.php 键 1..20，array_values 保序）");
		// flowerPath：echo 字面
		Assert.equals("module/ui/flower", Std.string(Reflect.field(fixture, "flowerPath")),
			"flowerPath=\"module/ui/flower\"（echo :38 字面——客户端花束资源路径，protocol.json fields 同源）");
	}

	// ---------------------------------------------------------------- 基线记录侧

	// 记录两步全绿 + scenario 回声（判定语义同 plant：期望 ⊆ 实测，
	// scenario.mjs judgeRecord）
	public function test_record_all_steps_green() {
		var record = loadJson(RECORD_PATH, "仓库开窗基线记录");
		if (record == null) {
			return;
		}
		Assert.equals("warehouse", Std.string(Reflect.field(record, "scenario")), "基线 scenario == warehouse（命名场景的自录快照）");
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		Assert.notNull(steps, "基线 steps 是数组");
		if (steps == null) {
			return;
		}
		Assert.equals(2, steps.length, '基线判定清单两步一判，got ${steps.length}');
		if (steps.length != 2) {
			return;
		}
		Assert.equals("enter", Std.string(Reflect.field(steps[0], "name")));
		Assert.equals("openWarehouse", Std.string(Reflect.field(steps[1], "name")));
		for (st in steps) {
			Assert.isTrue(Reflect.field(st, "pass") == true,
				'step ${Std.string(Reflect.field(st, "name"))} pass == true（请求/状态/视觉全命中——懒加载开窗新异步链验稳的前提是先全绿）');
		}
	}

	// 请求序列：整份记录 cgi_farm_getusercrop 恰 1 次（act 空串——整名
	// dispatch 照录）+ user/run 恰 1 次（boot 单发——开窗不触发重载）
	public function test_record_journal_has_whole_name_getusercrop_exactly_once() {
		var record = loadJson(RECORD_PATH, "仓库开窗基线记录");
		if (record == null) {
			return;
		}
		var reqs:Array<Dynamic> = cast Reflect.field(record, "requests");
		Assert.notNull(reqs, "基线 requests 是数组（拦截记录的全部 mync mod 请求）");
		if (reqs == null) {
			return;
		}
		var getusercrop = 0;
		var userRun = 0;
		for (r in reqs) {
			var mod:String = Std.string(Reflect.field(r, "mod"));
			var actRaw:Dynamic = Reflect.field(r, "act");
			var act:String = actRaw == null ? "null" : Std.string(actRaw);
			if (mod == "cgi_farm_getusercrop") {
				getusercrop++;
				Assert.equals("", act,
					'cgi_farm_getusercrop 的 act 是空串（URL 模板无 act，ServerServices.hx:78；照录不合成假 act——cgi_fish_index 同形态，ScenarioRunnerContractTest test_record_whole_name_dispatch_request_recorded_without_act），got "${act}"');
			}
			if (mod == "user" && act == "run") {
				userRun++;
			}
		}
		Assert.equals(1, getusercrop,
			'cgi_farm_getusercrop 整份记录恰 1 次（onShowWarehouse null-data 支 winCtrl.open 后单发 loadCrops——WarehouseController.hx:340-342 + WarehouseModel.hx:411-414 cropDirty 门；默认 tab 0 蔬果 PlantsPage 不进 loadFishs/loadCrystal 支，:343-349 + WarehouseView.hx:269），got ${getusercrop}');
		Assert.equals(1, userRun,
			'user/run 恰 1 次（boot 单发——开窗不触发 MSG_SWITCH_USER/reloadGameData，那是 #143 刷新按钮的链），got ${userRun}');
	}

	// 记录侧开窗步 visual 段：burst 对齐门（帧数 = count、曲线点数 =
	// count-1）+ windows 回声（两侧同构）+ windowsTrace 长度 = count+1
	//（t0 样本 + 每拍一采样）；enter 步未声明 windows → 不采集（opt-in
	// 缺省值不进记录，既有基线不受影响）
	public function test_record_openwarehouse_visual_carries_burst_windows_echo_and_trace() {
		var record = loadJson(RECORD_PATH, "仓库开窗基线记录");
		if (record == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		if (steps == null) {
			Assert.fail("基线 steps 缺失");
			return;
		}
		var st = stepByName(steps, "openWarehouse");
		Assert.notNull(st, "基线有 openWarehouse 步");
		if (st == null) {
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		Assert.notNull(v, "openWarehouse 步必须录有 visual 段（缺 = 记录没录上，不许静默绿，scenario.mjs:90-91）");
		if (v == null) {
			return;
		}
		Assert.equals("burst", Std.string(Reflect.field(v, "kind")), "拍法 kind=burst（场景声明）");
		Assert.equals(100, Reflect.field(v, "intervalMs"), "intervalMs 回声 = 场景声明 100");
		Assert.equals(6, Reflect.field(v, "count"), "count 回声 = 场景声明 6");
		var frames:Array<Dynamic> = cast Reflect.field(v, "frames");
		Assert.notNull(frames, "frames 是数组");
		if (frames != null) {
			Assert.equals(6, frames.length, "连拍帧数 = count = 6（对齐门 SceneShotDiff.recordMatches）");
		}
		var curve:Array<Dynamic> = cast Reflect.field(v, "curve");
		Assert.notNull(curve, "curve 是数组");
		if (curve != null) {
			Assert.equals(5, curve.length, "能量曲线点数 = count-1 = 5（同一条对齐规则）");
		}
		var windowsEcho:Dynamic = Reflect.field(v, "windows");
		Assert.notNull(windowsEcho, "visual 带 windows 回声（两侧同构——拍法如实携带，#112 region 回声同款）");
		if (windowsEcho != null && Std.isOfType(windowsEcho, Array)) {
			var names:Array<Dynamic> = cast windowsEcho;
			Assert.equals(1, names.length, "windows 回声恰 1 个窗口名");
			Assert.equals("warehouse", Std.string(names[0]), 'windows 回声与场景声明逐字一致（"warehouse"）');
		}
		var trace:Dynamic = Reflect.field(v, "windowsTrace");
		Assert.notNull(trace, "visual 带 windowsTrace（issue #145 ③件居中/可见性断言基线的载体）");
		if (trace != null && Std.isOfType(trace, Array)) {
			Assert.equals(7, cast(trace, Array<Dynamic>).length,
				'windowsTrace 长度 = count+1 = 7（t0 样本 + 每拍一采样），got ${cast(trace, Array<Dynamic>).length}');
		}
		// enter 步未声明 windows → 不采集（opt-in 语义，缺省值不进记录）
		var enter = stepByName(steps, "enter");
		if (enter != null) {
			var enterV:Dynamic = Reflect.field(enter, "visual");
			if (enterV != null) {
				Assert.isFalse(Reflect.hasField(enterV, "windowsTrace"),
					"enter 步 visual 不带 windowsTrace（windows 是 opt-in 声明——缺省不采集，既有基线不受影响）");
			}
		}
	}

	// 判定核心（③件原文逐条，公式推导见类头）：t0 位图 (180,84,alpha 0)、
	// 真窗 (180,54,隐藏)；动效期位图 x 恒 180、y 单调滑 84→54、全程无一帧
	// 比居中值小、真窗 (180,54) 位置不动 visible=false；动效完成位图离场、
	// 真窗显形 visible=true 位置不变。#119 回归形态（copyProperties 静默
	// 跳过 → 位图 (0,0) / y 终值 30）逐条必红
	public function test_record_window_trace_pins_centered_slide_semantics() {
		var record = loadJson(RECORD_PATH, "仓库开窗基线记录");
		if (record == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(record, "steps");
		if (steps == null) {
			Assert.fail("基线 steps 缺失");
			return;
		}
		var st = stepByName(steps, "openWarehouse");
		if (st == null) {
			Assert.fail("基线有 openWarehouse 步");
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		if (v == null) {
			Assert.fail("openWarehouse 步 visual 段缺失");
			return;
		}
		var traceRaw:Dynamic = Reflect.field(v, "windowsTrace");
		if (traceRaw == null || !Std.isOfType(traceRaw, Array)) {
			Assert.fail("windowsTrace 缺失或非数组（长度须 = count+1 = 7，形状见上一测试）");
			return;
		}
		var trace:Array<Dynamic> = cast traceRaw;
		if (trace.length != 7) {
			Assert.fail('windowsTrace 长度 = 7（t0 样本 + 6 拍），got ${trace.length}');
			return;
		}
		// —— t0 样本（条目 0）：应答处理屏障后、settle 泵前——冻结钟下
		//    TweenLite.from 的 immediateRender 起点，p=0
		var t0:Dynamic = trace[0];
		var bmp0:Dynamic = Reflect.field(t0, "bmp");
		Assert.notNull(bmp0, "t0 条目有 bmp（开窗在检查点前已发生——请求在 winCtrl.open 之后才发，屏障时窗已在层、位图在场）");
		if (bmp0 != null) {
			Assert.equals(180, Reflect.field(bmp0, "x"),
				"t0 位图 x=180（setPosition 拷真窗 x——centerPopUp 落点 int(860/2-500/2)=180，PopUpManager.hx:148；拷贝被静默跳过即 #119 的 (0,0) 幽灵，x 直接红）");
			Assert.equals(84, Reflect.field(bmp0, "y"),
				"t0 位图 y=84 = 54+Move.distance 30（Move.hx:16/:35 y:bitmap.y+distance；TweenLite.from immediateRender 起点值，TweenLite.hx:231-237）——84 是「y 从 84 起」唯一可观测点：settle 前置泵后再采已是 p=41.67/300 → y≈76.24");
			Assert.equals(0, Reflect.field(bmp0, "alpha"), "t0 位图 alpha=0（TweenLite.from {alpha:0} 的 immediateRender 起点，Move.hx:34）");
		}
		var win0:Dynamic = Reflect.field(t0, "win");
		Assert.notNull(win0, "t0 条目有 win（窗口先于检查点开——见上）");
		if (win0 != null) {
			Assert.equals(180, Reflect.field(win0, "x"), "t0 真窗 x=180（centerPopUp 落点）");
			Assert.equals(54, Reflect.field(win0, "y"), "t0 真窗 y=54（int(500/2-392/2)，PopUpManager.hx:149 + WarehouseView.hx:100 height=392）");
			Assert.isTrue(Reflect.field(win0, "visible") == false, "t0 真窗 visible=false（Move.In setSnap 以位图代位、隐藏真窗，Move.hx:31）");
		}
		// —— 全程逐条目：真窗每条 (180,54)；位图在场期间真窗隐藏、
		//    位图离场后显形；位图 x 恒 180、y 单调不升、全程 ≥54
		var bmpCount = 0;
		var settledCount = 0;
		var lastBmpY:Float = 0;
		for (i in 0...trace.length) {
			var e:Dynamic = trace[i];
			var win:Dynamic = Reflect.field(e, "win");
			Assert.notNull(win, '条目 ${i} 有 win（窗开到检查点起、全程在层不离场）');
			if (win != null) {
				Assert.equals(180, Reflect.field(win, "x"), '条目 ${i} 真窗 x=180（centerPopUp 后位置不动摇——居中值逐字）');
				Assert.equals(54, Reflect.field(win, "y"), '条目 ${i} 真窗 y=54（同上）');
			}
			var bmp:Dynamic = Reflect.field(e, "bmp");
			if (bmp != null) {
				bmpCount++;
				Assert.equals(180, Reflect.field(bmp, "x"),
					'条目 ${i} 位图 x=180 恒定（缓动只动 y/alpha；任何一帧 x<180 即左上角幽灵帧——#119 回归形态）');
				var y:Float = cast Reflect.field(bmp, "y");
				Assert.isTrue(y >= 54,
					'条目 ${i} 位图 y=${y} ≥ 54（没有一帧 y 比居中值小——easeOut 单调逼近不过冲，TweenLite.hx:240-243；y<54 即滑过头/错终值）');
				if (bmpCount > 1) {
					Assert.isTrue(y <= lastBmpY + 1e-9,
						'条目 ${i} 位图 y 单调不升（84→54 的滑入，easeOut 单调）：前位图帧 ${lastBmpY} → ${y}');
				}
				lastBmpY = y;
				if (win != null) {
					Assert.isTrue(Reflect.field(win, "visible") == false,
						'条目 ${i} 位图在场、真窗 visible=false（动效期真窗隐藏——位图代位渲染）');
				}
			} else {
				settledCount++;
				if (win != null) {
					Assert.isTrue(Reflect.field(win, "visible") == true,
						'条目 ${i}（无位图）真窗 visible=true（Move.In onComplete setSnap 复位显形，Move.hx:36-37——「动效结束后真窗 visible=true 位置不变」）');
				}
			}
		}
		Assert.isTrue(bmpCount >= 2,
			'位图在场条目 ≥2（t0 + 动效拍——bmp 只在 Move.In 效果窗口在场），got ${bmpCount}');
		Assert.isTrue(settledCount >= 1,
			'有无位图的定格条目 ≥1（动效完成后 bmp=null 的停稳定格帧——issue「+ 一张停稳定格帧」），got ${settledCount}');
		if (bmpCount >= 2 && settledCount >= 1) {
			// 末位图帧收敛居中位 + 淡入收尾（#144 探针同容差：y |Δ54|<0.6、
			// alpha |Δ1|<0.02——末拍 p=291.67/300 → y=54.02、alpha≈0.999）
			var lastBmp:Dynamic = Reflect.field(trace[trace.length - settledCount - 1], "bmp");
			if (lastBmp != null) {
				var yEnd:Float = cast Reflect.field(lastBmp, "y");
				Assert.isTrue(Math.abs(yEnd - 54) < 0.6,
					'末位图帧 y=${yEnd} 收敛居中位 54（|Δ|<0.6：末拍 p=291.67/300，y=84-30*(1-(1-p)²)=54.02；y 终值 30/0 即 #119 错终值回归形态）');
				var aEnd:Float = cast Reflect.field(lastBmp, "alpha");
				Assert.isTrue(Math.abs(aEnd - 1) < 0.02,
					'末位图帧 alpha=${aEnd} ≈1（from alpha 0→1 的淡入收尾，|Δ|<0.02）');
			}
		}
	}
}
