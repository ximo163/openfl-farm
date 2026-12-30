package module.water;

import common.CommonData;
import common.Consts;
import common.Session;
import common.Settings;
import common.view.cursor.CursorControl;
import entities.Player;
import entities.PoolFish;
import framework.base.BaseLayer;
import module.FarmApplication;
import module.FarmStage;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.system.ApplicationDomain;
import support.FakeConfigModel;
import support.FakeStage;
import utest.Assert;

/**
 * WaterPool 水面点击接线的显示树集成契约（issue #477，write-tests）。
 *
 * 与 test/shim/HitAreaBridgeTest 的分工：那套测 shim 机制本身（合成复现件）；
 * 本套测「WaterPool 真树接上 shim 后」产品链路的端到端行为——命中解析 →
 * 事件目标 → onClick 光标分流（issue #477 测试节 4/5 原文：开通状态点水面
 * 后 onClick 恰好执行一次；选中鱼苗走放鱼分支，捞网走捞鱼分支）。
 *
 * 复现环境口径（ModuleWaterContainerTest 同族 + write-tests 探针逐条实证）：
 * - 装配链全程真实：ModuleWater.onModuleLoadSuccess 反射装配 WaterController
 *   → initialze → new WaterPool(this) 挂场景层（容器补丁 #482 已落地）。
 *   createPool 经 @:access 直调（生产触发链是 loadRes → 素材加载完成 →
 *   onCheckLoaded，eval 无库永不触发——但 createPool 本体逐字可跑：
 *   CommonData.applicationDomain 钉 currentDomain 后 getDefinition 解析出
 *   编译锚住的 WaterLand3 shim，SymbolClass.bind 在 eval 保持空剪辑不抛）。
 * - eval 无素材：_water 是空剪辑。测试往 _water 里注入一个画了 200×100
 *   椭圆图形的 Shape——issue #477 测试节 1 的复现件形态（「子 MovieClip
 *   mouseEnabled=false、内有画了图形的 Shape」），也是生产素材 WaterLand3
 *   的结构形态（矢量形状子件）。eval 命中精度边界见 HitAreaBridgeTest
 *   类头（shapeFlag 精确命中 eval 退化外接矩形，像素级曲线精确性不在
 *   本层证明）。
 * - onClick 的观测面：_controller.module.app.farmView.cursorCtrl 注入真
 *   CursorControl（FarmStage.createLayerControls 的同款构造，绕过 init
 *   其余件）；model 换成 RecWaterModel（WaterModel 子类，record 不转发——
 *   请求侧参数拼装在 eval 本就不可观测，WaterModelTest 头注同口径）。
 *   grow/harvest/harvestAll/feed 的调用记录即「onClick 走哪个分支」的
 *   可观察证据（分支判据出处 legacy/decompiled/pool_v_13/scripts/module/
 *   water/WaterPool.as:70-112 onClick：CROPSEED+fish→operatePlant :80-84、
 *   FISHNET→operateHarvest :85-87、FISHNET_ALL→operateHarvestAll :88-90、
 *   TOOL+fishfeed→operateFeed :91-95）。
 * - 鱼命中链：operateHarvest/operateFeed/operateHarvestAll 按 mouseX/mouseY
 *   换算全局坐标后对每条 FishMover 调 hitTest（WaterPool.as:634-669/
 *   509-548/288-326）→ FishMover.hitTest 是 _mc.hitTestPoint
 *   （FishMover.as:479-486）。eval 无鱼动画库，注入合成 _mc（30×20 矩形
 *   MovieClip）+ 假舞台钉 stage 字段（hitTestPoint/mouseX 的 stage 判空
 *   与 __mouseX/__mouseY 读取，write-tests 探针实证：hitTestPoint true、
 *   mouseX 逆变换正确）。
 * - Session/Settings 同 WaterModelTest 口径：me=true（host/currentUser 同
 *   uId 1），fish_info 钉小丑鱼行（nc_data.php:7565 逐字：id 2 cycle
 *   "21600,50400,82800" output 15 pool_size 1——p=-82800 即 level 3 成熟
 *   可捞、p=-1000 即 level 0 幼鱼，PoolFishTest/WaterModelTest 同值）。
 *   operatePlant 读 Settings.getFishByID 的 pool_size（WaterPool.as:765-785）
 *   ——配置行必须钉，否则早退走不到 model.grow。
 * - fakeStage：support.FakeStage.make()（issue #44 既有垫子）+ 每次点击前
 *   钉 __mouseX/__mouseY 为全局点击点——pool.mouseX/mouseY 的逆变换
 *   （DisplayObject.get_mouseX，openfl 9.5.2 DisplayObject.hx）与
 *   operateHarvest 内 localToGlobal 的正变换同链往返，鱼 hitTestPoint 收到
 *   的全局坐标即点击点。
 *
 * write-tests 阶段失败形态：分流用例先过命中门（命中栈空即「水面点不中」
 * 的逐字节复现，issue #477 现象节）——修复前 createPool 无接线
 *（src/module/water/WaterPool.hx:430-465 现状），命中栈恒空，断言红。
 */
@:access(module.water.WaterPool)
@:access(module.water.ModuleWater)
@:access(module.water.FishMover)
@:access(module.FarmStage)
@:access(common.Settings)
@:access(framework.base.Controller)
class WaterPoolHitWiringTest {
	public function new() {}

	// 编译锚：createPool 经 CommonData.applicationDomain.getDefinition
	//（openfl 即 Type.resolveClass，只看编译期类表）反射构造——测试文件
	// 引用即锚入（ModuleWaterTest「反射串 ↔ 真身类」同手法）
	static var anchorWaterLand:Class<Dynamic> = WaterLand3;

	var savedHost:Player;
	var savedCurrentUser:Player;
	var savedDomain:ApplicationDomain;

	var app:FarmApplication;
	var farmStage:FarmStage;
	var sceneLayer:BaseLayer;
	var water:ModuleWater;
	var ctrl:WaterController;
	var pool:WaterPool;
	var cursor:CursorControl;
	var model:RecWaterModel;
	var fakeStage:Stage;

	public function setup() {
		var s = Session.getInstance();
		savedHost = s.host;
		savedCurrentUser = s.currentUser;
		savedDomain = CommonData.applicationDomain;

		var mePlayer = new Player({});
		mePlayer._uId = 1;
		s.host = mePlayer;
		s.currentUser = mePlayer;

		// fish_info 配置钉（nc_data.php:7565 小丑鱼行逐字，WaterModelTest 同值）
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().m_configDataModel = new FakeConfigModel({"fish_info": [
			{"crop_name": "小丑鱼", "cycle": "21600,50400,82800", "id": 2, "output": 15, "pool_size": 1}
		]});

		// Main.init 的 applicationDomain 赋值在测试进程不执行（handbook
		// water.md boot 胶水节）：钉 currentDomain 补位
		CommonData.applicationDomain = ApplicationDomain.currentDomain;
		// PoolFish.level 读 CommonData.serverTime——钉 0 走纯分支（不读时钟，
		// PoolFishTest/WaterModelTest 同口径，CommonData.hx:141-148）：elapsed
		// 用负 p 合成（p=-82800 成熟、p=-1000 幼鱼）
		CommonData.serverTime = 0;

		app = new FarmApplication();
		farmStage = new FarmStage(app);
		sceneLayer = new BaseLayer(app);
		sceneLayer.name = Consts.LAYER_SCENE_CONTENT;
		farmStage.m_layers.push(sceneLayer);
		app.view = farmStage;

		water = new ModuleWater(app);
		water.loadLater([Consts.MSG_LOAD_WATER], null);
		water.onModuleLoadSuccess();
		ctrl = cast(water._waterCtrl, WaterController);
		pool = ctrl.view;

		// cursorCtrl 注入（FarmStage.as:145-148 同款构造，绕过 init 的窗口/飘字件）
		cursor = new CursorControl(app);
		farmStage.m_cursorCtrl = cursor;

		// 建池（生产由素材加载完成触发，eval 直调——createPool 本体逐字可跑）
		pool.createPool();
		// eval 无素材：注入水面图形（issue #477 测试节 1 复现件形态）
		var waterShape = new Shape();
		waterShape.graphics.beginFill(0x2266AA);
		waterShape.graphics.drawEllipse(0, 0, 200, 100);
		waterShape.graphics.endFill();
		pool._water.addChild(waterShape);

		// 记录型 model 注入（观测 onClick 分流；WaterModel 请求侧在 eval
		// 不可观测——NetHelper.sendRequest 在 theApp==null 时 no-op）
		model = new RecWaterModel();
		ctrl.m_model = model;

		fakeStage = FakeStage.make();
		Reflect.setField(pool, "stage", fakeStage);
	}

	public function teardown() {
		var s = Session.getInstance();
		s.host = savedHost;
		s.currentUser = savedCurrentUser;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().m_configDataModel = null;
		CommonData.applicationDomain = savedDomain;
	}

	// —— 命中/点击模拟（生产 Stage 鼠标分发同形态）——

	// Stage 鼠标分发的命中形态（Stage.hx:2802，shapeFlag=true +
	// interactiveOnly=true），根用场景层替身——遍历与过滤语义同一套引擎
	// 代码；坐标经 _water.localToGlobal 进出同一变换链，离屏一致
	private function hitChain(x:Float, y:Float):Array<DisplayObject> {
		var stack:Array<DisplayObject> = [];
		@:privateAccess sceneLayer.__hitTest(x, y, true, stack, true, sceneLayer);
		return stack;
	}

	private function waterPoint(lx:Float, ly:Float):Point {
		return pool._water.localToGlobal(new Point(lx, ly));
	}

	// 一次完整点击：全局点 → 命中解析 → 钉舞台鼠标（mouseX/hitTestPoint
	// 的读取面）→ 在解析出的目标上原生派发 CLICK（DisplayObject.
	// dispatchEvent，生产 __dispatchStack 对非捕获监听的同通道）。
	// 返回命中栈；栈空 = 水面点不中的复现（点击丢失，无派发）
	private function clickAtGlobal(gx:Float, gy:Float):Array<DisplayObject> {
		var stack = hitChain(gx, gy);
		Reflect.setField(fakeStage, "__mouseX", gx);
		Reflect.setField(fakeStage, "__mouseY", gy);
		if (stack.length > 0) {
			stack[stack.length - 1].dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		}
		return stack;
	}

	private function clickAtWater(lx:Float, ly:Float):Array<DisplayObject> {
		var g = waterPoint(lx, ly);
		return clickAtGlobal(g.x, g.y);
	}

	// 注入一条鱼：FishMover 真身 + 合成 _mc（30×20 矩形，中心对齐全局点击
	// 点）。fish 参数是 cgi 应答键原形状（PoolFish.as:62-94 importObject：
	// i/fid/l/o/p/s）
	private function injectFish(fishObj:Dynamic):Void {
		var fish = new PoolFish(fishObj);
		var mover = new FishMover(pool, fish);
		var mc = new MovieClip();
		mc.graphics.beginFill(0xFF8800);
		mc.graphics.drawRect(0, 0, 30, 20);
		mc.graphics.endFill();
		var g = waterPoint(100, 50);
		mc.x = g.x - 15;
		mc.y = g.y - 10;
		Reflect.setField(mc, "stage", fakeStage);
		mover._mc = mc;
		pool._fishMovers = [mover];
	}

	// —— 用例 ——

	// issue #477 测试节 4 主链：开通状态点水面 → 命中解析出 pool（事件目标
	// 与 Flash 一致）→ onClick 恰好执行一次 → CROPSEED+fish 光标走放鱼分支。
	// 鱼苗光标参数出处：onClick 的 `_loc3_.split(",")` 双段 [type,id]
	//（WaterPool.as:80-84），ITEM_TYPE_FISH="23"（Consts.hx:315）
	public function test_click_open_water_targets_pool_and_plants_exactly_once() {
		cursor.setCursor(Consts.CURSOR_STYLE_CROPSEED, Consts.ITEM_TYPE_FISH + ",2");
		var stack = clickAtWater(100, 50); // 水面正中（issue #477 现象节点击位）
		Assert.isTrue(stack.length > 0, "水面正中必须有命中（修复前命中栈恒空＝水面点不中的复现）");
		Assert.equals(cast(pool, DisplayObject), stack[stack.length - 1],
			"命中栈顶必须是 WaterPool——事件目标与 Flash 一致（issue #477 要做什么 1）");
		Assert.equals(1, model.growCalls.length, "选中鱼苗点水面：model.grow 恰好一次");
		Assert.equals(2, model.growCalls[0], "放鱼分支：grow 参数是鱼苗 id 2（WaterPool.as:81-84）");
		Assert.equals(0, model.harvestCalls.length + model.feedCalls + model.harvestAllCalls,
			"放鱼光标：不得触捞/喂分支");
	}

	// issue #477 测试节 4：捞网光标走捞鱼分支。成熟小丑鱼（p=-82800 →
	// level 3 成熟，canHarvest true——nc_data.php:7565 cycle "21600,50400,
	// 82800" 三段全过）被点击命中 → model.harvest(id, true)（WaterPool.as
	// :655-661：主人+可收获直捞，不走 askDelete 确认窗）
	public function test_click_open_water_with_fishnet_routes_to_harvest() {
		injectFish({i: 5, fid: 2, l: 15, o: 15, p: -82800, s: []});
		cursor.setCursor(Consts.CURSOR_STYLE_FISHNET);
		var stack = clickAtWater(100, 50);
		Assert.isTrue(stack.length > 0, "水面正中必须有命中");
		Assert.equals(cast(pool, DisplayObject), stack[stack.length - 1], "命中栈顶必须是 WaterPool");
		Assert.equals(1, model.harvestCalls.length, "捞网点中熟鱼：model.harvest 恰好一次");
		Assert.equals(5, model.harvestCalls[0], "捞鱼分支：harvest 参数是鱼 id 5（WaterPool.as:658）");
		Assert.equals(0, model.growCalls.length + model.feedCalls + model.harvestAllCalls,
			"捞网光标：不得触放/喂/一键捞分支");
	}

	// 一键捞（FISHNET_ALL）走 operateHarvestAll → 有鱼被点中时
	// model.harvestAll()（WaterPool.as:294-311：param1 翻 false 后 :308
	// 调 model.harvestAll()；返回非 -1 不弹「做人不能贪得无厌！」）
	public function test_click_open_water_with_fishnet_all_routes_to_harvest_all() {
		injectFish({i: 5, fid: 2, l: 15, o: 15, p: -82800, s: []});
		cursor.setCursor(Consts.CURSOR_STYLE_FISHNET_ALL);
		var stack = clickAtWater(100, 50);
		Assert.isTrue(stack.length > 0, "水面正中必须有命中");
		Assert.equals(1, model.harvestAllCalls, "一键捞点中鱼：model.harvestAll() 恰好一次");
		Assert.equals(0, model.growCalls.length + model.harvestCalls.length + model.feedCalls,
			"一键捞光标：不得触放/单捞/喂分支");
	}

	// 喂食（TOOL+fishfeed）走 operateFeed → 点中未满级未喂过的鱼时
	// model.feed(id, tid)（WaterPool.as:509-548；幼鱼 p=-1000 → level 0
	// 未满级、_fertilize false 未喂——不到两条 openLandFloatTip 早退）。
	// 光标参数 [type,tid] 双段（WaterPool.as:91-95），ITEM_TYPE_FISHFEED="24"
	//（Consts.hx:316）
	public function test_click_open_water_with_fishfeed_routes_to_feed() {
		injectFish({i: 6, fid: 2, l: 0, o: 0, p: -1000});
		cursor.setCursor(Consts.CURSOR_STYLE_TOOL, Consts.ITEM_TYPE_FISHFEED + ",42");
		var stack = clickAtWater(100, 50);
		Assert.isTrue(stack.length > 0, "水面正中必须有命中");
		Assert.equals(1, model.feedCalls, "喂食点中幼鱼：model.feed(…) 恰好一次");
		Assert.equals(6, model.feedFishIds[0], "feed 第一参是鱼 id（WaterPool.as:530）");
		Assert.equals(42, model.feedTids[0], "feed 第二参是鱼食 id（WaterPool.as:530）");
		Assert.equals(0, model.growCalls.length + model.harvestCalls.length + model.harvestAllCalls,
			"喂食光标：不得触放/捞分支");
	}

	// 反向门：箭头光标点水面——onClick 到得了（命中接线正常）但四个分支
	// 都不进（WaterPool.as:80-95 无 ARROW 支），证明分流断言读的是光标
	// 路由、不是「点击即全调」的假阳性
	public function test_click_open_water_with_plain_arrow_invokes_no_operation() {
		cursor.setCursor(Consts.CURSOR_STYLE_ARROW);
		var stack = clickAtWater(100, 50);
		Assert.isTrue(stack.length > 0, "水面正中必须有命中（接线健康前提）");
		Assert.equals(cast(pool, DisplayObject), stack[stack.length - 1], "命中栈顶必须是 WaterPool");
		Assert.equals(0, model.totalCalls(), "箭头光标：onClick 不触任何操作分支");
	}

	// issue #477 要做什么 2「水面旁边的地块、背景、拖动场景都不能受影响」：
	// 水面图形之外的点（石框区/荒地）不得命中 pool。取水面外接矩形右下之外
	// 的全局点（water 局部 (250,150)）——修复前（无接线）本就命中不到，
	// 本用例钉的是修复不得把命中域撑出水面（修复前后皆绿的方向门）
	public function test_click_beside_water_does_not_hit_pool() {
		cursor.setCursor(Consts.CURSOR_STYLE_CROPSEED, Consts.ITEM_TYPE_FISH + ",2");
		var stack = clickAtWater(250, 150);
		Assert.isFalse(stack.indexOf(cast(pool, DisplayObject)) >= 0,
			"水面图形之外：WaterPool 不得进命中栈（命中域不得外溢到旁边地块/背景）");
		Assert.equals(0, model.totalCalls(), "水面图形之外：不得触任何鱼塘操作");
	}

	// issue #477 测试节 5「点水面旁边的荒地，目标仍然是地」：场景层上水面
	// 旁边有地（替身 Sprite）时，点地命中地、不进 pool、不触鱼塘操作——
	// 地替身在水面外接矩形右下之外（水面 bbox 全局 x 513-713/y 512-612 量级，
	// 地中心按 water 局部 (250,150) 换算即右下之外），修复前后皆绿的不破坏门
	public function test_click_on_wasteland_beside_water_targets_land_not_pool() {
		cursor.setCursor(Consts.CURSOR_STYLE_CROPSEED, Consts.ITEM_TYPE_FISH + ",2");
		var landPt = waterPoint(250, 150); // 水面 bbox 右下之外的全局点
		var land = new Sprite();
		land.name = "land";
		land.graphics.beginFill(0x775533);
		land.graphics.drawRect(0, 0, 80, 60);
		land.graphics.endFill();
		land.x = landPt.x - 40;
		land.y = landPt.y - 30;
		sceneLayer.addChild(land);

		var stack = clickAtGlobal(landPt.x, landPt.y);
		Assert.equals(cast(land, DisplayObject), stack[stack.length - 1],
			"点水面旁荒地：命中栈顶是地（目标仍然是地，issue #477 测试节 5）");
		Assert.isFalse(stack.indexOf(cast(pool, DisplayObject)) >= 0,
			"点水面旁荒地：WaterPool 不得进命中栈");
		Assert.equals(0, model.totalCalls(), "点水面旁荒地：不得触任何鱼塘操作");
	}

	// issue #477 要做什么 1 注记「开通前的木牌……能否照常点中要核实」：
	// 交互子件（木牌/素材按钮同形态）盖在水面上时，点后目标是子件、
	// pool 在冒泡链内——接线不得吞掉既有交互子件（修复前后皆绿的不破坏门，
	// 与 HitAreaBridgeTest.test_interactive_child_remains_hit_target_after_wiring
	// 的引擎层契约互证）
	public function test_interactive_child_on_water_remains_target_after_wiring() {
		var board = new Sprite();
		board.name = "board";
		board.graphics.beginFill(0x996633);
		board.graphics.drawRect(0, 0, 60, 40);
		board.graphics.endFill();
		board.x = 40;
		board.y = 30; // 盖在水面区域内（同 HitAreaBridgeTest 几何）
		pool.addChild(board);

		var g = pool.localToGlobal(new Point(70, 50)); // 木牌中心
		var stack = clickAtGlobal(g.x, g.y);
		Assert.equals(cast(board, DisplayObject), stack[stack.length - 1],
			"点木牌：目标是木牌自己（交互子件不被命中桥吞掉）");
		Assert.isTrue(stack.indexOf(cast(pool, DisplayObject)) >= 0,
			"点木牌：WaterPool 在命中栈内（冒泡链触达，与 Flash 一致）");
	}
}

// WaterModel 记录型子类：grow/harvest/harvestAll/feed 只记录不转发——
// 请求侧参数拼装在 eval 不可观测（NetHelper.sendRequest 在 theApp==null
// 时 no-op，WaterModelTest 头注同口径）；canSteal/checkSize/poolSize 等
// 判定面继承真身。分支调用记录即 onClick 路由的可观察证据
private class RecWaterModel extends WaterModel {
	public var growCalls:Array<Int> = [];
	public var harvestCalls:Array<Int> = [];
	public var feedCalls:Int = 0;
	public var feedFishIds:Array<Int> = [];
	public var feedTids:Array<Int> = [];
	public var harvestAllCalls:Int = 0;

	public function new() {
		super(null);
	}

	public function totalCalls():Int {
		return growCalls.length + harvestCalls.length + feedCalls + harvestAllCalls;
	}

	override public function grow(param1:Int):Void {
		growCalls.push(param1);
	}

	override public function harvest(param1:Int, param2:Bool):Void {
		harvestCalls.push(param1);
	}

	override public function feed(param1:Int, param2:Int):Void {
		feedCalls++;
		feedFishIds.push(param1);
		feedTids.push(param2);
	}

	override public function harvestAll():Int {
		harvestAllCalls++;
		return 0; // 非 -1：不发「做人不能贪得无厌！」飘字（WaterPool.as:308-311）
	}
}
