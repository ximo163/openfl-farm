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
 *
 * issue #228 回归门（TileList 数据绑定——显示层不进 eval 单测，本节是
 * 场景对拍侧的合同；先例 #141 背包夹具、#145 仓库开窗三件套）：
 *   缺陷与修复面：TileList.hx:144-145 把原文 `_data[_loc2_ + _loc3_ *
 *   maxGrop]`（TileList.as:134）译成了字符串拼接。原文 for-in 的键来自
 *   TileList.as:92 按 int 写入 groupChild 槽位——AVM2 里键保持写入时的
 *   int 形态，+ 是**数值加**（PC 原版商店/仓库的完整有序画面即行为证据，
 *   legacy 行为优先于推演）；拼接形态下首列键 "00"/"05" 非正则数字串
 *   （As3.arrayIndex :182-184 前导零 → null）、行内键 "10".."40" 越界
 *   （:189-191 → null）→ 全格 data null、set_data 不触发、格子停构造态
 *   （MaterialProxy 沙漏占位 BaseTileItem.hx:44、数量默认 "20"
 *   PlantRenderItem.hx:67——真机 2026-12-07 商店/仓库截图的形态）。修复
 *   只改取值表达式（键转 int 相加再按 As3.arrAt 取，As3.hx:201 越界
 *   null 与 AS3 undefined 同形），本门把「格子 i 绑定第 i 个数据」钉进
 *   基线，恢复行主序平铺绑定。
 *   机制决定（issue 授权「具体形状 agent 自决并登记」，登记于此）：
 *   - 非空果实夹具走场景级 modFixtures 覆盖：scenario 顶层 mod → 文件名
 *     映射（userRunFixture #112 先例向整名 mod 的推广）——uid=1 快照
 *     fruit=NULL（initialized.sql uid=1 行按表序解析：fruit=NULL、
 *     nclock=NULL）→ 共享 mync-cgi_farm_getusercrop.json 的 crop:[] 是
 *     诚实快照，不动它；仓库场景声明变体
 *     mync-cgi_farm_getusercrop-7crops.json（runner 经 env 透传，
 *     nodeboot 整名层 MYNC_MOD_FIXTURE_<mod> 优先于 mync-<mod>.json
 *     命中），变体的 allFlower/flowerPath 逐字镜像共享件（#112「最小
 *     偏离」立场：只造场景必需的那一份偏差）。
 *   - 夹具 7 件（2 行×5 列，跨行跨列）：列数 maxGrop = floor((width -
 *     paddingH) / tileWidth) = floor((494-30)/90) = 5（页宽 496
 *     WarehouseView.hx:263 → onCreateTile _tile.width=494
 *     PlantsPage.hx:210、paddingH=30 :201、tileWidth=90 :204）；7 > 5 →
 *     第 1 行存在（ceil(7/5)=2 行，TileList rebuild :92）——同时覆盖
 *     「首列非法键」（"00"/"05"）与「行内越界键」（"10".."40" ≥ 7）两种
 *     错位；7 ≤ 视口容量（_tile.height=260、行高 90，两行全在视口内实例
 *     化为真瓦件）→ 观察得到 7 格。
 *   - 夹具条目按 (level,id) 升序预排：WarehouseModel.sort（:552-558
 *     _lvl 升、同 _lvl 按 _id 升）在 onCropsLoaded :968 对连接表排序、
 *     seperateFlowers :1123 过滤（isCrop：_isFlower<=0 && _type!=11——
 *     7 件全 cropstype cType=1 蔬菜、无 ln 花卉标记）→ model.crops[i]
 *     == fixture.crop[i]，格子 i 的绑定断言直连夹具序、不经过排序间接层
 *     （排序语义另由 WarehouseModelTest 单测钉）。
 *   - 观察通道：checkpoint.tiles（opt-in，#145 windows 同款——缺省不进
 *     声明也不进记录）= 瓦件渲染器类名数组；记录侧 visual.tiles 回声
 *     （两侧同构）+ visual.tilesObserved = 每格一条 {"x","y","data"}
 *     （data = {"id","lvl","amount"}|null——WarehouseCrop._id/_lvl/
 *     _amount 的观察名；null ⇔ set_data 未触发的 bug 形态），按 (y,x)
 *     升序 = 行主序 = 绑定平铺序，应答处理屏障后单次采样（数据绑定随
 *     应答同步落地；瓦片物料图走 FrameTimer setIconDelay 延迟挂载
 *     PlantRenderItem.hx:144-149，拍点未必落到挂载后——所以钉 data
 *     不钉像素，windowsTrace 式逐帧采样对静态绑定无信息量）。基线 diff
 *     门（compareVisualBaseline）对 tilesObserved 的覆盖与 windowsTrace
 *     同款（缺失即红、值漂移 firstDiff 红）。
 */
class WarehouseScenarioContractTest {
	static final SCENARIO_PATH:String = "tools/scenarios/warehouse.json";
	static final RECORD_PATH:String = "tools/scenarios/warehouse.record.json";
	// ①件：#144 交付的整名应答 fixture（按 mod=cgi_farm_getusercrop 整名匹配）
	static final FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-cgi_farm_getusercrop.json";
	// issue #228：非空果实夹具变体（场景级 modFixtures 覆盖指向的文件——共享
	// FIXTURE_PATH 不动，#112 userRunFixture「共享快照不动」同款立场）
	static final CROPS_FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-cgi_farm_getusercrop-7crops.json";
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

	// ------------------------------------------------- #228 回归门：TileList 数据绑定
	//
	// 机制与形状决定见类头「issue #228 回归门」节（issue 授权 agent 自决并
	// 登记）。以下四侧合同在当前 main 上全红：变体夹具、modFixtures 覆盖、
	// tiles 观察通道、重建后的 tilesObserved 基线都不存在；implement 阶段按
	// 类头契约交付 + 修复 TileList.hx:144-145 + `--update-record` 重建基线后
	// 全绿。

	// 场景声明侧 ①：顶层 modFixtures 覆盖——mod → fixtures/ 下文件名。uid=1
	// 快照 fruit=NULL（initialized.sql uid=1 行：fruit 列 NULL），共享
	// mync-cgi_farm_getusercrop.json 的 crop:[] 是诚实快照（#144 ①件按
	// cgi_farm_getusercrop.php:38 echo 逐字、本文件上方护网钉着）——有货
	// 仓库是本场景的判定前提，走场景级变体、共享件不动（userRunFixture
	// #112 先例：harvest-all 的 mync-user-run-harvestall.json 同款）
	public function test_scenario_declares_mod_fixture_override_for_getusercrop() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		var overrides:Dynamic = Reflect.field(scenario, "modFixtures");
		Assert.notNull(overrides,
			"场景声明顶层 modFixtures（issue #228：mod → 变体文件名的场景级覆盖口——userRunFixture #112 先例向整名 mod 的推广；boot 整包（user_run）与共享整名 fixture 都不动）");
		if (overrides == null) {
			return;
		}
		var fileName:Dynamic = Reflect.field(overrides, "cgi_farm_getusercrop");
		Assert.notNull(fileName, "modFixtures 有 cgi_farm_getusercrop 条目（开窗步单发的整名请求 mod，ServerServices.hx:78 cmdMap[CMD_GET_WAREHOUSE_CROPS]）");
		if (fileName == null) {
			return;
		}
		Assert.equals("mync-cgi_farm_getusercrop-7crops.json", Std.string(fileName),
			"覆盖指向变体文件名 mync-cgi_farm_getusercrop-7crops.json（共享整名文件名 + 变体后缀——mync-user-run-harvestall.json 命名同款；路径相对 tools/nodeboot/fixtures/，nodeboot 以 env 透传按整名层命中，见 test_runner_declares_mod_fixture_override_and_tiles_channel）");
		Assert.isTrue(FileSystem.exists("tools/nodeboot/fixtures/" + Std.string(fileName)),
			'变体文件在 fixtures/ 下存在：tools/nodeboot/fixtures/${Std.string(fileName)}（覆盖指向的文件缺位 = nodeboot 整名层静默吃回共享件，判定前提无声消失——不许静默绿）');
	}

	// 场景声明侧 ②：变体夹具形状——整包仍是 echo :38 的三键；crop 非空 7 条，
	// 条目键集按 :27 的逐键拼模板，值全部有出处（表内逐行注明）：
	// [cId, cName, level, price, amount]，另 pin isLock "0"/high_price 0/
	// type 1/ext ""。条目序 = (level,id) 升序（模型排序后的序，见类头）
	public function test_crops_fixture_variant_is_php_echo_shape_with_seven_crops() {
		var fixture:Dynamic = loadJson(CROPS_FIXTURE_PATH, "非空果实夹具变体");
		if (fixture == null) {
			return;
		}
		// 整包三键（echo :38 三段拼接，#144 共享件同形——变体只造 crop 这一份偏差）
		var fields:Array<String> = Reflect.fields(fixture);
		Assert.equals(3, fields.length,
			'fixture 恰三键 allFlower/crop/flowerPath（cgi_farm_getusercrop.php:38 echo 逐字），got ${fields}');
		// crop：7 条非空数组
		var crop:Dynamic = Reflect.field(fixture, "crop");
		Assert.notNull(crop, "crop 键在（echo :38 \"crop\":$fruitarr）");
		Assert.isTrue(Std.isOfType(crop, Array), "crop 是 JSON 数组（php :34-36 foreach 逐条拼、:35 implode——非 null 非对象）");
		if (!Std.isOfType(crop, Array)) {
			return;
		}
		var rows:Array<Dynamic> = cast crop;
		Assert.equals(7, rows.length,
			'crop 恰 7 条（issue #228「至少 2 行、跨行跨列，例如 7 件」——列数 maxGrop=5（类头推导），7>5 → ceil(7/5)=2 行跨行跨列；7 ≤ 视口容量 3 行 → 全部实例化为真瓦件可观察），got ${rows.length}');
		if (rows.length != 7) {
			return;
		}
		// 期望值表（表驱动；行号 = legacy/deploy/QFarmFlash/source/core/config/nc/cropstype.php）：
		// [cId, cName, level, price(=sale), amount]
		var expected:Array<Array<Dynamic>> = [
			[2, "白萝卜", 0, 17, 64], // cropstype.php:5 cLevel=0/sale=17；amount=64 = issue 验收线真机件「白萝卜 0级 ×64」
			[3, "胡萝卜", 0, 21, 12], // cropstype.php:6 cLevel=0/sale=21；amount 场景自选（PHP :20 只要求 >0）
			[4, "玉米", 3, 23, 33], // cropstype.php:7 cLevel=3/sale=23
			[5, "土豆", 4, 24, 5], // cropstype.php:8 cLevel=4/sale=24
			[6, "茄子", 5, 25, 40], // cropstype.php:9 cLevel=5/sale=25
			[7, "番茄", 6, 26, 21], // cropstype.php:10 cLevel=6/sale=26；amount=21 = issue 验收线真机件「番茄 6级 ×21」
			[8, "豌豆", 7, 27, 8] // cropstype.php:11 cLevel=7/sale=27
		];
		// 条目键集 = php :27 拼模板的恰 9 键
		var wantKeys:Array<String> = ["amount", "cId", "cName", "ext", "high_price", "isLock", "level", "price", "type"];
		for (i in 0...7) {
			var e:Dynamic = rows[i];
			var keys:Array<String> = Reflect.fields(e);
			Assert.equals(9, keys.length, 'crop[${i}] 恰 9 键（php :27 逐键拼模板：amount/cId/cName/ext/high_price/isLock/level/price/type），got ${keys}');
			for (k in wantKeys) {
				Assert.isTrue(keys.indexOf(k) >= 0, 'crop[${i}] 有键 ${k}（php :27 模板成员）');
			}
			Assert.equals(expected[i][0], Reflect.field(e, "cId"), 'crop[${i}].cId=${expected[i][0]}（cropstype.php:${5 + i}）');
			Assert.equals(expected[i][1], Std.string(Reflect.field(e, "cName")), 'crop[${i}].cName="${expected[i][1]}"（cropstype.php:${5 + i} 逐字）');
			Assert.equals(expected[i][2], Reflect.field(e, "level"), 'crop[${i}].level=${expected[i][2]}（cropstype.php:${5 + i} cLevel——WarehouseCrop._lvl 的源，PlantRenderItem 等级标签 "N级" 用）');
			Assert.equals(expected[i][3], Reflect.field(e, "price"), 'crop[${i}].price=${expected[i][3]}（cropstype.php:${5 + i} sale——php :27 "price":$$cropstype[$$key][sale]）');
			Assert.equals(expected[i][4], Reflect.field(e, "amount"), 'crop[${i}].amount=${expected[i][4]}（>0 是 php :20 的进门条件 $$value>0；64/21 两件 = issue #228 验收线真机数据，其余场景自选——uid=1 快照 fruit=NULL，本夹具即 issue 授权的「非空果实」偏离）');
			Assert.equals(1, Reflect.field(e, "type"), 'crop[${i}].type=1（cropstype.php:${5 + i} cType=1——蔬菜；isCrop 过滤要求 _type!=11，WarehouseModel.hx:1124-1126）');
			Assert.equals("0", Std.string(Reflect.field(e, "isLock")), 'crop[${i}].isLock="0"（uid=1 nclock=NULL → php :13 explode(\',\',null)=[""] → :16 in_array 恒假 → :18 lock=\'0\'；:27 无引号拼入 → JSON 数值 0——Std.string 使数值/字符串两形同过；真机验收「没有锁」）');
			Assert.equals(0, Reflect.field(e, "high_price"), 'crop[${i}].high_price=0（php :21-26 仅促销窗 cId==$$twoid(602) 抬 11*sale，7 件全非 602 → 恒 0）');
			Assert.equals("", Std.string(Reflect.field(e, "ext")), 'crop[${i}].ext=""（php :27 字面拼空串）');
		}
		// 条目序 = (level,id) 升序预排：WarehouseModel.sort :552-558（_lvl 升、
		// 同 _lvl _id 升）在 onCropsLoaded :968 排序后 seperateFlowers 过滤 →
		// model.crops[i] == fixture.crop[i]，格子 i 的绑定钉直连夹具序
		for (i in 1...7) {
			Assert.isTrue(Reflect.field(rows[i], "level") >= Reflect.field(rows[i - 1], "level"),
				'crop[${i}].level ≥ 前条（(level,id) 升序预排：排序对已序表为恒等——否则格子 i 的绑定钉要过排序间接层，WarehouseModel.sort :555-558）');
			if (Reflect.field(rows[i], "level") == Reflect.field(rows[i - 1], "level")) {
				Assert.isTrue(Reflect.field(rows[i], "cId") > Reflect.field(rows[i - 1], "cId"),
					'crop[${i}] 同 level 时 cId 升序（sort :556 同 _lvl 按 _id 升）');
			}
		}
		// allFlower/flowerPath 逐字镜像共享件（最小偏离：变体只造 crop 一份偏差）
		var shared:Dynamic = loadJson(FIXTURE_PATH, "共享整名应答 fixture");
		if (shared == null) {
			return;
		}
		var allFlower:Dynamic = Reflect.field(fixture, "allFlower");
		Assert.notNull(allFlower, "allFlower 键在（echo :38 qf_jsonCode(array_values($allflower))）");
		if (allFlower != null && Std.isOfType(allFlower, Array)) {
			var flowers:Array<Dynamic> = cast allFlower;
			var sharedFlowers:Array<Dynamic> = cast Reflect.field(shared, "allFlower");
			Assert.equals(sharedFlowers.length, flowers.length,
				'allFlower 与共享件同长（${sharedFlowers.length} 条——变体镜像共享件，最小偏离 #112 立场），got ${flowers.length}');
			if (flowers.length > 0) {
				Assert.equals(Reflect.field(sharedFlowers[0], "fId"), Reflect.field(flowers[0], "fId"),
					"allFlower 首条 fId 与共享件一致（逐字镜像）");
				Assert.equals(Reflect.field(sharedFlowers[flowers.length - 1], "fId"), Reflect.field(flowers[flowers.length - 1], "fId"),
					"allFlower 末条 fId 与共享件一致（逐字镜像）");
			}
		}
		Assert.equals(Std.string(Reflect.field(shared, "flowerPath")), Std.string(Reflect.field(fixture, "flowerPath")),
			"flowerPath 与共享件一致（echo :38 字面 \"module/ui/flower\"，逐字镜像）");
	}

	// 场景声明侧 ③：openWarehouse 步声明 tiles 观察通道（opt-in——enter 步
	// 不声明、不采集，#145 windows 缺省语义同款）。场景工具现状读不到瓦片
	// 数据（词表只有 requests/state/windows），按 #141 先例扩词表：声明面 =
	// 瓦件渲染器类名数组（clickSymbol/clickBagItem 的「按类名沿显示树定位」
	// 同一通道），采集面见下一测试
	public function test_openwarehouse_checkpoint_declares_tiles_observation() {
		var scenario = loadJson(SCENARIO_PATH, "仓库开窗场景");
		if (scenario == null) {
			return;
		}
		var steps:Array<Dynamic> = cast Reflect.field(scenario, "steps");
		if (steps == null) {
			Assert.fail("场景 steps 缺失");
			return;
		}
		var st = stepByName(steps, "openWarehouse");
		Assert.notNull(st, "场景有 openWarehouse 步");
		if (st == null) {
			return;
		}
		var checkpoint:Dynamic = Reflect.field(st, "checkpoint");
		Assert.notNull(checkpoint, "openWarehouse 步有 checkpoint");
		if (checkpoint == null) {
			return;
		}
		var tiles:Dynamic = Reflect.field(checkpoint, "tiles");
		Assert.notNull(tiles, "openWarehouse 步 checkpoint 声明 tiles（issue #228：瓦片数据观察通道——收集按类名定位的瓦件实例，读每格绑定数据）");
		if (tiles == null || !Std.isOfType(tiles, Array)) {
			if (tiles != null) {
				Assert.fail("checkpoint.tiles 必须是字符串数组（瓦件渲染器全类名）");
			}
			return;
		}
		var names:Array<Dynamic> = cast tiles;
		Assert.equals(1, names.length, 'tiles 恰 1 个渲染器类名（本场景只有蔬果页有瓦件），got ${names.length}');
		if (names.length != 1) {
			return;
		}
		Assert.equals("module.warehouse.house.widgets.PlantRenderItem", Std.string(names[0]),
			'tiles[0]="module.warehouse.house.widgets.PlantRenderItem"（蔬果页瓦件：PlantsPage.onCreateTile _tile.itemRenderer=PlantRenderItem，PlantsPage.hx:208——类名沿显示树定位，clickBagItem 找 PackItem 同款通道）');
		// opt-in 缺省：enter 步不声明 tiles（同 windows——未声明的步不采集）
		var enter = stepByName(steps, "enter");
		if (enter != null) {
			var enterCp:Dynamic = Reflect.field(enter, "checkpoint");
			if (enterCp != null) {
				Assert.isFalse(Reflect.hasField(enterCp, "tiles"),
					"enter 步不声明 tiles（opt-in——缺省不进声明也不进记录，既有基线不受影响）");
			}
		}
	}

	// 执行器侧：modFixtures 透传 + tilesObserved 采集通道存在（源串断言沿
	// scenarioMjsSource idiom——词表/通道归属执行器，该门只要求存在；具体
	// 实现形态 implement 按 类头「issue #228 回归门」节契约交付）
	public function test_runner_declares_mod_fixture_override_and_tiles_channel() {
		if (!FileSystem.exists(RUNNER_PATH)) {
			Assert.fail('${RUNNER_PATH} 缺失：场景运行器本体（#17 点名）');
			return;
		}
		var source = File.getContent(RUNNER_PATH);
		Assert.isTrue(source.indexOf("modFixtures") >= 0,
			"scenario.mjs 透传场景声明的 modFixtures（runner 读 scenario.modFixtures、按 mod 透传给 nodeboot——MYNC_USER_RUN_FIXTURE 的 env 透传同款通道，scenario.mjs:1572 旁）");
		Assert.isTrue(source.indexOf("tilesObserved") >= 0,
			"scenario.mjs 采集 tilesObserved（checkpoint.tiles 声明的渲染器类名 → 沿显示树收集实例 → 应答屏障后单次采样 {x,y,data:{id,lvl,amount}|null} 按 (y,x) 升序落 visual.tilesObserved；tiles 回声同段落。基线 diff（compareVisualBaseline）对它 windowsTrace 同款覆盖：缺失即红、漂移 firstDiff 红——否则回归只能靠帧指纹，而瓦片物料图是延迟挂载的，像素指纹对绑定错位不敏感）");
		if (!FileSystem.exists(NODEBOOT_PATH)) {
			Assert.fail('${NODEBOOT_PATH} 缺失：nodeboot 垫层（#17 点名）');
			return;
		}
		var nb = File.getContent(NODEBOOT_PATH);
		Assert.isTrue(nb.indexOf("MYNC_MOD_FIXTURE_") >= 0,
			"nodeboot 整名 mod 层有场景级覆盖口 MYNC_MOD_FIXTURE_<mod>（无 act 的 CGI 模：覆盖文件名优先于 fixtures/mync-<mod>.json 共享件命中——共享快照不动，#144 的 modFile 层（nodeboot.mjs:166）之上加覆盖优先级，userRunOverride 拦截同款结构）");
	}

	// 基线记录侧 ①：重建后的 openWarehouse 步 visual 段带 tiles 回声 +
	// tilesObserved（每格一条，7 条 = 夹具 crop 条数）；enter 步不带（opt-in）
	public function test_record_openwarehouse_visual_carries_tiles_echo_and_observed() {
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
		Assert.notNull(v, "openWarehouse 步必须录有 visual 段（缺 = 记录没录上，不许静默绿）");
		if (v == null) {
			return;
		}
		var tilesEcho:Dynamic = Reflect.field(v, "tiles");
		Assert.notNull(tilesEcho, "visual 带 tiles 回声（两侧同构——拍法如实携带，#145 windows 回声、#112 region 回声同款）");
		if (tilesEcho != null && Std.isOfType(tilesEcho, Array)) {
			var echo:Array<Dynamic> = cast tilesEcho;
			Assert.equals(1, echo.length, "tiles 回声恰 1 个渲染器类名");
			Assert.equals("module.warehouse.house.widgets.PlantRenderItem", Std.string(echo[0]),
				'tiles 回声与场景声明逐字一致（"module.warehouse.house.widgets.PlantRenderItem"）');
		}
		var obsRaw:Dynamic = Reflect.field(v, "tilesObserved");
		Assert.notNull(obsRaw, "visual 带 tilesObserved（issue #228 绑定基线的载体——重建记录时若缺，说明 implement 没接采集通道，不许静默绿）");
		if (obsRaw == null || !Std.isOfType(obsRaw, Array)) {
			if (obsRaw != null) {
				Assert.fail("tilesObserved 必须是数组（每格一条 {x,y,data}）");
			}
			return;
		}
		var obs:Array<Dynamic> = cast obsRaw;
		Assert.equals(7, obs.length,
			'tilesObserved 恰 7 条（7 件数据 = 7 个瓦件实例：视口内两行全实例化（类头推导）；多出 = 显示树有同渲染器类名的杂散实例、少了 = 实例化/收集缺格——两者都红），got ${obs.length}');
		// opt-in 缺省：enter 步 visual 不带 tiles/tilesObserved
		var enter = stepByName(steps, "enter");
		if (enter != null) {
			var enterV:Dynamic = Reflect.field(enter, "visual");
			if (enterV != null) {
				Assert.isFalse(Reflect.hasField(enterV, "tiles"),
					"enter 步 visual 不带 tiles（tiles 是 opt-in 声明——缺省不采集，既有基线不受影响）");
				Assert.isFalse(Reflect.hasField(enterV, "tilesObserved"),
					"enter 步 visual 不带 tilesObserved（同上）");
			}
		}
	}

	// 基线记录侧 ②：格子几何钉——tilesObserved 按 (y,x) 升序即行主序，第 i
	// 格坐标 = 行主序网格位 (x=30+90*(i%5), y=10+90*floor(i/5))：7 件两行×
	// 五列、前 5 条同行后 2 条下一行——「跨行跨列」夹具设计的机器证，也是
	// 绑定钉（下一测试）里「格子 i」的序定义
	public function test_record_tiles_observed_pins_two_row_grid() {
		var record = loadJson(RECORD_PATH, "仓库开窗基线记录");
		if (record == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(record, "steps"), "openWarehouse");
		if (st == null) {
			Assert.fail("基线有 openWarehouse 步");
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		if (v == null) {
			Assert.fail("openWarehouse 步 visual 段缺失");
			return;
		}
		var obsRaw:Dynamic = Reflect.field(v, "tilesObserved");
		if (obsRaw == null || !Std.isOfType(obsRaw, Array)) {
			Assert.fail("tilesObserved 缺失或非数组（形状见上一测试）");
			return;
		}
		var obs:Array<Dynamic> = cast obsRaw;
		if (obs.length != 7) {
			Assert.fail('tilesObserved 长度 = 7（夹具 7 件），got ${obs.length}');
			return;
		}
		// 坐标公式出处：TileList.rebuild 的瓦位计算（TileList.hx:97-98 ←→
		// TileList.as:85-86）x = paddingH + tileWidth*col + gapH*col、
		// y = paddingV + tileHeight*row + gapV*row；常数出处：PlantsPage.
		// onCreateTile（paddingH=30 PlantsPage.hx:201、gapH=gapV=0 :202-203、
		// tileWidth=tileHeight=90 :204-205、width=496-2=494 :210）、paddingV
		// 缺省 10（TileBase.hx:59-60）、页宽 496（WarehouseView.hx:263）→
		// 列数 maxGrop=floor((494-30)/90)=5（TileList.hx:91）
		for (i in 0...7) {
			var e:Dynamic = obs[i];
			Assert.equals(30 + 90 * (i % 5), Reflect.field(e, "x"),
				'格子 ${i} x=${30 + 90 * (i % 5)}（第 ${i % 5} 列：paddingH 30 + tileWidth 90*列，TileList.hx:97——列下标越 5 或行错位即红）');
			Assert.equals(10 + 90 * Std.int(i / 5), Reflect.field(e, "y"),
				'格子 ${i} y=${10 + 90 * Std.int(i / 5)}（第 ${Std.int(i / 5)} 行：paddingV 10 + tileHeight 90*行，TileList.hx:98）');
		}
		// 两行钉：前 5 条同 y、后 2 条同 y 且比首行低 90——「至少 2 行」的
		// 机器证（单行排开时 7 格同 y，此断言红）
		Assert.equals(Reflect.field(obs[0], "y"), Reflect.field(obs[4], "y"),
			"第 0/4 格同行（行 0 五列排满——跨列）");
		Assert.equals(Std.int(Reflect.field(obs[5], "y")) - Std.int(Reflect.field(obs[0], "y")), 90,
			"第 5 格比第 0 格低一整行 90（行 1 存在——跨行；TileList.hx:96 行号 = floor(平铺序/列数)）");
		Assert.equals(Reflect.field(obs[5], "x"), Reflect.field(obs[0], "x"),
			"第 5 格与第 0 格同列（行 1 从首列起——正是拼接形态下 \"05\" 非法键必空的格子，夹具把它留给验收线第二件）");
	}

	// 基线记录侧 ③（判定核心）：格子 i 绑定第 i 个数据——tilesObserved[i].
	// data == 夹具 crop[i]（cId→id、level→lvl、amount→amount，WarehouseCrop
	// importObject :43-48 的三向）逐格相等、无 null。拼接形态（当前 main）
	// 下全格 data null（"00"/"05" 前导零非法、\"10\"..\"40\"/\"15\" 越界，
	// As3.arrayIndex 逐格落 null → set_data 不触发）——修复后此门才可能绿
	public function test_record_tile_i_binds_data_i() {
		var fixture = loadJson(CROPS_FIXTURE_PATH, "非空果实夹具变体");
		if (fixture == null) {
			return;
		}
		var crops:Array<Dynamic> = cast Reflect.field(fixture, "crop");
		if (crops == null) {
			Assert.fail("夹具 crop 数组缺失（形状见 test_crops_fixture_variant_is_php_echo_shape_with_seven_crops）");
			return;
		}
		var record = loadJson(RECORD_PATH, "仓库开窗基线记录");
		if (record == null) {
			return;
		}
		var st = stepByName(cast Reflect.field(record, "steps"), "openWarehouse");
		if (st == null) {
			Assert.fail("基线有 openWarehouse 步");
			return;
		}
		var v:Dynamic = Reflect.field(st, "visual");
		if (v == null) {
			Assert.fail("openWarehouse 步 visual 段缺失");
			return;
		}
		var obsRaw:Dynamic = Reflect.field(v, "tilesObserved");
		if (obsRaw == null || !Std.isOfType(obsRaw, Array)) {
			Assert.fail("tilesObserved 缺失或非数组（重建基线须带绑定观察——issue #228 的回归门主体）");
			return;
		}
		var obs:Array<Dynamic> = cast obsRaw;
		Assert.equals(crops.length, obs.length,
			'观察条数 == 夹具 crop 条数（每件数据一格：TileList rebuild 每件建一瓦 TileList.hx:79-104），got ${obs.length}/${crops.length}');
		for (i in 0...Std.int(Math.min(obs.length, crops.length))) {
			var data:Dynamic = Reflect.field(obs[i], "data");
			Assert.notNull(data,
				'格子 ${i} 绑定非 null（拼接形态逐格 null：键 "00"/"05" 前导零非正则数字串（As3.hx:182-184）、"10".."40"/"15" 越界（:189-191）→ set_data 不触发、格停构造态——真机「沙漏加锁数量 20」形态；数据 null ⇔ TileList.hx:144 仍错）');
			if (data == null) {
				continue;
			}
			var want:Dynamic = crops[i];
			Assert.equals(Reflect.field(want, "cId"), Reflect.field(data, "id"),
				'格子 ${i} data.id == 夹具 crop[${i}].cId=${Reflect.field(want, "cId")}（TileList.as:134 `_data[_loc2_ + _loc3_*maxGrop]`：for-in 键按 int 写入（:92）、AVM2 保持 int 形态、+ 是数值加 → 第 列+行×5 个元素，行主序平铺 = 平铺序 i；WarehouseCrop._id ← cId，importObject :43）');
			Assert.equals(Reflect.field(want, "level"), Reflect.field(data, "lvl"),
				'格子 ${i} data.lvl == 夹具 crop[${i}].level=${Reflect.field(want, "level")}（WarehouseCrop._lvl ← level，importObject :46——瓦件等级标签 "N级" 的源，真机「没有等级标签」正是 set_data 未触发的伴生形态）');
			Assert.equals(Reflect.field(want, "amount"), Reflect.field(data, "amount"),
				'格子 ${i} data.amount == 夹具 crop[${i}].amount=${Reflect.field(want, "amount")}（WarehouseCrop._amount ← amount，importObject :48——瓦件数量角标的源；错位时 id/lvl/amount 三元组必不全等）');
		}
		// 验收线两件各就其位：issue #228 真机验收「仓库显示 白萝卜 0级 ×64、
		// 番茄 6级 ×21」——两件在夹具序里恰坐 0/5 位，即拼接形态下两个
		// 首列必空格（"00"/"05"）：修复后白萝卜回行 0 首格、番茄回行 1 首格
		Assert.equals(2, Reflect.field(Reflect.field(obs[0], "data"), "id"),
			"格子 0 = cId 2 白萝卜（issue 验收线「白萝卜 0级 ×64」——夹具序首件；拼接形态下此格键 \"00\" 恒空）");
		Assert.equals(7, Reflect.field(Reflect.field(obs[5], "data"), "id"),
			"格子 5 = cId 7 番茄（issue 验收线「番茄 6级 ×21」——夹具序第 6 件、行 1 首格；拼接形态下此格键 \"05\" 恒空）");
	}
}
