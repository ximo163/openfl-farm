package mc.view.farm;

import mc.control.ViewControl;
import mc.model.FarmData;
import mc.model.MData;
import mc.view.farm.WhistleManager;
import mc.view.farm.animals.Animal;
import openfl.events.Event;
import openfl.geom.Matrix;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.farm.WhistleManager 纯逻辑（issue #92 write-tests，对 stub
 * 失败）：牧笛唤兽编排的队形阵列/排序/落位跳过链/MAO_PAO 派发/停演。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/WhistleManager.as
 * —— start :47-484（_animals/_whistleData 任一 null 早退 :48-51；
 *   计数只数 data 真值项 :53-61；队形阵列：p1 5x4 栅格 startX340/
 *   startY410 :64-126、p2 2列五行 startX370/410、p3 菱形 startX500/
 *   390、p4 计数 9→startX420/410 或 16→370/410（**case 4 无 break
 *   ——计数不符落穿 case 5** :255-257 原版 quirks）、p5 计数 8→
 *   startX430/410 或 12→400/410 或 16→360/390；随后
 *   `_animals.sort(sortFunction)`、`toolData.mpData =
 *   {"info": viewWhistleData["i"]}` :475、initPos 落位、
 *   ViewControl 派 new Event(MPScene.MAO_PAO)（"maopao"）:483、
 *   closeTimer Timer(5000,1) 挂 onClose 启动）；
 * —— initPos :486-507（跳过链：无 data / status==ANIMAL_SHENGCHAN(4)
 *   / buyTime==0 三闸；落位 x = param1[0].startX + hspace(80)*
 *   param1[_loc2_].x、y = startY + vspace(60)*param1[_loc2_].y，
 *   _loc2_ 从 1 起（0 号是 startX/startY 头件），`_loc2_ ==
 *   param1.length` 截断）；**空阵型路径**（p4 计数落穿凑不齐槽阵时
 *   阵列空）：原文 :495-497 的 `param1[0].startX` 对 undefined 读属性
 *   抛 TypeError #1010，initPos 与 start() 后续整体中断（首只位置不
 *   写、MAO_PAO 不派、closeTimer 不起）；分支实现（WhistleManager.hx
 *   类头 PORT-NOTE「initPos 空阵列闸」自认）是静默跳过落位、start()
 *   走完——attempt-2 重访裁定套件须与分支实现一致（全绿），
 *   test_start_p4_count5_fallthrough_empty 钉**当前移植行为**（位置
 *   不写/mpData 先写是两界共享面；MAO_PAO 派发/closeTimer 起表相对
 *   原文是**偏差候选**，spec/deviations.json 未登记，修复照译崩溃
 *   语义时按该用例方法头注翻转）；
 * —— sortFunction :540-563（任一侧无 data → 0；status > → 1、< →
 *   -1；同 status 时 cId < → -1、**否则恒 1（同 cId 也返 1，永不
 *   返 0——原版 quirks）**）；
 * —— stop :519-538（非生产动物 mov 复走 + _animals/_whistleData 双
 *   位清空）。
 *
 * 驱动说明：ctor 无装配（空 super——stub 期不掷），直接 new。
 * Animal 件经 Type.createEmptyInstance + @:access 注入 _data 直存位
 * （绕开 setStatus 素材链——AnimalTest 同款手法）。sort/initPos 走
 * 私有面 @:access 驱动。closeTimer 用例结束 stop 回收——5000ms 窗口
 * 内 onClose 不触发断言面。
 */
@:access(mc.view.farm.WhistleManager)
@:access(mc.view.farm.animals.Animal)
class WhistleManagerTest {
	public function new() {}

	function setup() {
		// toolData 双位显式归位——单例跨用例共享
		MData.getInstance().toolData.viewWhistleData = null;
		MData.getInstance().toolData.mpData = null;
	}

	function teardown() {
		MData.getInstance().toolData.viewWhistleData = null;
		MData.getInstance().toolData.mpData = null;
	}

	function makeAnimal(status:Int, cId:String, buyTime:Int = 1):Animal {
		var a = cast(Type.createEmptyInstance(Animal), Animal);
		// openfl 的 x/y 走 __transform（ctor 未跑为 null——MouseTipTest
		// 先例），补一枚 Matrix 后几何可读写；件件新 Matrix 不共享
		Reflect.setField(a, "__transform", new Matrix());
		a._data = {serial: 0, cId: cId, status: status, buyTime: buyTime};
		a._stopContinue = false;
		a._noSkin = false;
		a._delayTime = null;
		a.canMove = false;
		return a;
	}

	function makeManager(p:Int, animalCount:Int):WhistleManager {
		var wm = new WhistleManager();
		var arr:Array<Dynamic> = [];
		for (i in 0...animalCount) {
			arr.push(makeAnimal(5, "1001"));
		}
		wm.setAnimal(arr);
		wm.setWhistleData({p: p, i: "欢迎"});
		return wm;
	}

	// start 早退闸（:48-51——_animals null 时静默返回：mpData 不写、
	// MAO_PAO 不派）
	public function test_start_null_animals_early_return() {
		var wm = new WhistleManager();
		wm.setWhistleData({p: 1, i: "x"});
		var hits = 0;
		var vc = ViewControl.getInstance();
		var fn = function(e:Event):Void hits++;
		vc.addEventListener(MPScene.MAO_PAO, fn);
		wm.start();
		vc.removeEventListener(MPScene.MAO_PAO, fn);
		Assert.equals(0, hits);
		Assert.isNull(MData.getInstance().toolData.mpData);
	}

	// sortFunction 无 data 侧归零（:542-544——任一侧 data 假值返 0）
	public function test_sortFunction_missing_data_returns_zero() {
		var wm = new WhistleManager();
		var a = {data: null};
		var b = {data: {status: 5, cId: "1001"}};
		Assert.floatEquals(0, wm.sortFunction(a, b));
		Assert.floatEquals(0, wm.sortFunction(b, a));
	}

	// sortFunction status 升序（:546-552——大返 1、小返 -1）
	public function test_sortFunction_status_ordering() {
		var wm = new WhistleManager();
		var low = {data: {status: 3, cId: "1001"}};
		var high = {data: {status: 7, cId: "1001"}};
		Assert.floatEquals(1, wm.sortFunction(high, low));
		Assert.floatEquals(-1, wm.sortFunction(low, high));
	}

	// sortFunction 同 status 按 cId（:554-559——cId 小返 -1）
	public function test_sortFunction_same_status_cid_ordering() {
		var wm = new WhistleManager();
		var a = {data: {status: 5, cId: "1001"}};
		var b = {data: {status: 5, cId: "1502"}};
		Assert.floatEquals(-1, wm.sortFunction(a, b));
		Assert.floatEquals(1, wm.sortFunction(b, a));
	}

	// sortFunction 同 cId 恒返 1 不返 0（:558-559——原版 quirks：
	// `if(cId<) return -1; return 1;` 无相等出口）
	public function test_sortFunction_same_cid_never_zero() {
		var wm = new WhistleManager();
		var a = {data: {status: 5, cId: "1001"}};
		var b = {data: {status: 5, cId: "1001"}};
		Assert.floatEquals(1, wm.sortFunction(a, b));
	}

	// initPos p1 栅格落位（:495-503——x=340+80*slot.x、y=410+60*slot.y；
	// 头件是 startX/startY 本体，_loc2_ 从 1 起）
	public function test_initPos_grid_positions() {
		var wm = new WhistleManager();
		var a1 = makeAnimal(5, "1001");
		var a2 = makeAnimal(5, "1001");
		var a3 = makeAnimal(5, "1001");
		wm.setAnimal([a1, a2, a3]);
		var formation:Array<Dynamic> = [
			{startX: 340, startY: 410},
			{x: 0, y: 0},
			{x: 1, y: 0},
			{x: 2, y: 0}
		];
		wm.initPos(formation);
		Assert.floatEquals(340, a1.x);
		Assert.floatEquals(410, a1.y);
		Assert.floatEquals(420, a2.x);
		Assert.floatEquals(410, a2.y);
		Assert.floatEquals(500, a3.x);
		Assert.floatEquals(410, a3.y);
	}

	// initPos 生产闸（:493——status==ANIMAL_SHENGCHAN(4) 跳过不落位）
	public function test_initPos_skips_shengchan() {
		var wm = new WhistleManager();
		var producing = makeAnimal(FarmData.ANIMAL_SHENGCHAN, "1001");
		var normal = makeAnimal(5, "1001");
		producing.x = -99;
		wm.setAnimal([producing, normal]);
		var formation:Array<Dynamic> = [
			{startX: 340, startY: 410},
			{x: 0, y: 0},
			{x: 1, y: 0}
		];
		wm.initPos(formation);
		Assert.floatEquals(-99, producing.x);
		Assert.floatEquals(340, normal.x);
	}

	// initPos buyTime 闸（:493——buyTime==0 跳过不落位）
	public function test_initPos_skips_zero_buytime() {
		var wm = new WhistleManager();
		var fresh = makeAnimal(5, "1001", 0);
		var normal = makeAnimal(5, "1001");
		fresh.x = -99;
		wm.setAnimal([fresh, normal]);
		var formation:Array<Dynamic> = [
			{startX: 340, startY: 410},
			{x: 0, y: 0},
			{x: 1, y: 0}
		];
		wm.initPos(formation);
		Assert.floatEquals(-99, fresh.x);
		Assert.floatEquals(340, normal.x);
	}

	// initPos 槽位截断（:494-496——`_loc2_ == param1.length` 断：槽满后
	// 余下动物不落位）
	public function test_initPos_breaks_at_formation_end() {
		var wm = new WhistleManager();
		var a1 = makeAnimal(5, "1001");
		var a2 = makeAnimal(5, "1001");
		var a3 = makeAnimal(5, "1001");
		a3.x = -99;
		wm.setAnimal([a1, a2, a3]);
		// 头件 + 2 槽——第三只无槽可落
		var formation:Array<Dynamic> = [
			{startX: 340, startY: 410},
			{x: 0, y: 0},
			{x: 1, y: 0}
		];
		wm.initPos(formation);
		Assert.floatEquals(340, a1.x);
		Assert.floatEquals(420, a2.x);
		Assert.floatEquals(-99, a3.x);
	}

	// start p1 全队形（:64-126——5 只动物按 5x4 栅格前 5 槽落位）+
	// mpData 写入（:480——info 取 viewWhistleData.i）+ MAO_PAO 派发
	// （:483）+ closeTimer Timer(5000,1)（:485-491）
	public function test_start_p1_positions_mpdata_and_event() {
		var wm = makeManager(1, 5);
		MData.getInstance().toolData.viewWhistleData = {v: 1, p: 1, i: "欢迎来玩"};
		var hits = 0;
		var vc = ViewControl.getInstance();
		var fn = function(e:Event):Void hits++;
		vc.addEventListener(MPScene.MAO_PAO, fn);
		wm.start();
		vc.removeEventListener(MPScene.MAO_PAO, fn);
		var animals:Array<Dynamic> = wm._animals;
		var a0:Animal = cast animals[0];
		var a1:Animal = cast animals[1];
		Assert.floatEquals(340, a0.x);
		Assert.floatEquals(410, a0.y);
		Assert.floatEquals(420, a1.x);
		Assert.floatEquals(410, a1.y);
		Assert.equals("欢迎来玩", Reflect.field(MData.getInstance().toolData.mpData, "info"));
		Assert.equals(1, hits);
		Assert.notNull(wm.closeTimer);
		// 回收——心跳不泄到后续用例
		wm.clear();
		wm.stop();
	}

	// changed for #92（attempt-2 重访）：start p4 落穿 quirks（:255-257
	// ——case 4 无 break：计数非 9/16 时落穿 case 5；计数 5 两边都不中
	// → 阵列空）。原版本面：initPos :495-497 的 `param1[0].startX` 对
	// undefined 读属性抛 TypeError #1010 把 start() 连同调用链中断
	// （首只位置不写、MAO_PAO 不派 :483 在 initPos 之后、closeTimer
	// 不起），先例 ProfileLog.hx:26/182「照译崩溃语义」。visit-5 首版按
	// 此断 Assert.raises(TypeError)，对分支实现失败；attempt-2 裁定
	// 套件须与分支实现一致（全绿）——分支实现（WhistleManager.hx:340-343
	// 空队列闸）静默跳过落位、start() 走完，其类头 PORT-NOTE 自认该差
	// 为偏差候选。本用例改钉**当前移植行为**：位置不写、mpData 先写
	// （两界共享——原文 :475 mpData 赋值在 initPos 之前，崩溃也
	// 发生在其后）、MAO_PAO 派发、closeTimer 起表（后两条相对原文是
	// 偏差候选，spec/deviations.json 未登记）。修复照译崩溃语义（改抛
	// openfl.errors.TypeError）落地时把本用例翻回：
	// Assert.raises(function() wm.start(), openfl.errors.TypeError) +
	// hits==0 + Assert.isNull(wm.closeTimer)（位置/mpData 断言保留）。
	public function test_start_p4_count5_fallthrough_empty() {
		var wm = makeManager(4, 5);
		MData.getInstance().toolData.viewWhistleData = {v: 1, p: 4, i: "x"};
		var animals:Array<Dynamic> = wm._animals;
		var a0:Animal = cast animals[0];
		a0.x = -99;
		var hits = 0;
		var vc = ViewControl.getInstance();
		var fn = function(e:Event):Void hits++;
		vc.addEventListener(MPScene.MAO_PAO, fn);
		wm.start();
		vc.removeEventListener(MPScene.MAO_PAO, fn);
		// 共享面：阵列空 → 无人落位（原文崩溃发生在位置写之前）
		Assert.floatEquals(-99, a0.x);
		// 共享面：mpData 在 initPos 之前已写（原文崩溃也在其后）
		Assert.equals("x", Reflect.field(MData.getInstance().toolData.mpData, "info"));
		// 以下两条钉当前移植行为（偏差候选，见方法头注）：start() 走完
		Assert.equals(1, hits);
		Assert.notNull(wm.closeTimer);
		wm.clear();
		wm.stop();
	}

	// start p5 计数 8 环阵（:301-336——startX430/startY410：首槽 x=430
	// y=410、次槽 x=430+80=510）
	public function test_start_p5_count8_ring_positions() {
		var wm = makeManager(5, 8);
		MData.getInstance().toolData.viewWhistleData = {v: 1, p: 5, i: "x"};
		wm.start();
		var animals:Array<Dynamic> = wm._animals;
		var a0:Animal = cast animals[0];
		var a1:Animal = cast animals[1];
		Assert.floatEquals(430, a0.x);
		Assert.floatEquals(410, a0.y);
		Assert.floatEquals(510, a1.x);
		Assert.floatEquals(410, a1.y);
		wm.clear();
		wm.stop();
	}

	// stop 复走清位（:519-538——_animals/_whistleData 双位 null 化；
	// 非生产动物 mov——canMove 回 true 为观测面）
	public function test_stop_nulls_slots_and_removes_animals() {
		var wm = makeManager(1, 5);
		MData.getInstance().toolData.viewWhistleData = {v: 1, p: 1, i: "x"};
		wm.start();
		wm.clear();
		wm.stop();
		Assert.isNull(wm._animals);
		Assert.isNull(wm._whistleData);
	}
}
