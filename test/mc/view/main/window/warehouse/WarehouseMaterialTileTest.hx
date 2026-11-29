package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiTile2;
import mc.model.MainData;
import mc.model.MData;
import mc.view.ViewEvent;
import mc.view.main.head.PropertyText;
import mc.view.main.window.warehouse.WarehouseMaterialTile;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.WarehouseMaterialTile 纯逻辑（issue #90
 * write-tests，对 stub 失败）：「材料」页签的锁跳过总价、childClick 窗型
 * 分流与 allSellFn 的 cIds 收集。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseMaterialTile.as
 * —— userMaterial :169-201（lipiTile.dataList=param1；逐行 **isLock 跳过**
 * ——锁项不进总价也不抬 enable 面；MainData.sPrice 真时
 * Number(sprice||price)*Number(amount)、假时 Number(price)*Number(amount)
 * ——材料区无半价；goldValue=总价（**不除 2**——与幼仔页不同）；length==0
 * 显 emptyText 隐 lipiTile，非空反之——材料区显隐只有两键）。
 * —— coutMaterialSumGoldValue :140-166（读 mainData.userMaterial 同款
 * 累加；进循环前 _button 在则 enable=false，首个非锁项抬 true；末尾
 * _propertyText 在则 goldValue=总价——**两字段都判空**，与 userMaterial
 * 不判空不同）。
 * —— childClick :94-107（param1.data["type"]==9 → new SellCrystalWindow
 * 否则 new SellCropWindow，喂 param1.data 经 WControl.open——窗型分流）。
 * —— allSellFn :284-298（收集非 isLock 的 cId 进数组——锁项不进；
 * saleAllMaterial(数组)）。
 * —— saleAllMaterial 发帖出处 MainCommand.as:2720-2735（{cIds:join(",")}
 * → ""+version+"repertory&act=saleAll"——version 空串前缀）。
 *
 * 驱动说明：ctor 是显示装配面（stub 期掷 not implemented），测试经
 * Type.createEmptyInstance 跳过 ctor，@:access 注入 lipiTile/
 * _propertyText/emptyText。childClick 的窗型观测走 McCommandEnv 的
 * captureViewControl(WControl open 记录)——WControl.open 收真窗对象，
 * 记 win 的类名/传入 data。allSellFn 发帖观测 RecordingRequest——
 * cIds join(",") 在 value 里。MainData.sPrice setup 显式锚 false、
 * teardown 归位 true（MainData.hx:103 初值）。
 */
@:access(mc.view.main.window.warehouse.WarehouseMaterialTile)
class WarehouseMaterialTileTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		MainData.sPrice = false;
	}

	function teardown() {
		env.releaseViewControl();
		env.restoreRecorder();
		MainData.sPrice = true; // 归位初值（MainData.hx:103）
	}

	function makeTile():WarehouseMaterialTile {
		var t:WarehouseMaterialTile = cast Type.createEmptyInstance(WarehouseMaterialTile);
		t.mainData = MData.getInstance().mainData;
		t.lipiTile = cast Type.createEmptyInstance(LipiTile2);
		t._propertyText = cast Type.createEmptyInstance(PropertyText);
		t.emptyText = new TextField();
		return t;
	}

	// userMaterial 基本累加（:175-187）：两项非锁，sPrice false →
	// price*amount 直乘且不除 2：50x2+80x3=340 → goldValue 340
	public function test_userMaterial_full_price_no_half() {
		var t = makeTile();
		t.userMaterial([
			{cId: 1, price: 50, amount: 2},
			{cId: 2, price: 80, amount: 3}
		]);
		Assert.floatEquals(340, t._propertyText.goldValue);
	}

	// userMaterial 跳过 isLock（:178-179）：锁项不进总价——80x3=240 不计，
	// 只剩 50x2=100
	public function test_userMaterial_skips_isLock() {
		var t = makeTile();
		t.userMaterial([
			{cId: 1, price: 50, amount: 2},
			{cId: 2, price: 80, amount: 3, isLock: 1}
		]);
		Assert.floatEquals(100, t._propertyText.goldValue);
	}

	// userMaterial sPrice 真时 sprice 优先（:181-183）：sPrice=true →
	// sprice 30 优先于 price 50：30x2+80x3=300
	public function test_userMaterial_sprice_preferred() {
		MainData.sPrice = true;
		var t = makeTile();
		t.userMaterial([
			{cId: 1, price: 50, sprice: 30, amount: 2},
			{cId: 2, price: 80, amount: 3}
		]);
		Assert.floatEquals(300, t._propertyText.goldValue);
	}

	// userMaterial sprice 缺位回落（:183 `||` 松散或）：sPrice=true 但
	// sprice 键缺位 → price——50x2=100
	public function test_userMaterial_sprice_missing_falls_back() {
		MainData.sPrice = true;
		var t = makeTile();
		t.userMaterial([{cId: 1, price: 50, amount: 2}]);
		Assert.floatEquals(100, t._propertyText.goldValue);
	}

	// userMaterial 空列显隐（:190-193）：length==0 → emptyText 显、
	// lipiTile 隐（材料区只有两键——无按钮/总价显隐，与幼仔页六键不同）
	public function test_userMaterial_empty_visibility() {
		var t = makeTile();
		t.userMaterial([]);
		Assert.isTrue(t.emptyText.visible);
		Assert.isFalse(t.lipiTile.visible);
	}

	// userMaterial 非空显隐（:195-198）：两键全反
	public function test_userMaterial_non_empty_visibility() {
		var t = makeTile();
		t.userMaterial([{cId: 1, price: 50, amount: 2}]);
		Assert.isFalse(t.emptyText.visible);
		Assert.isTrue(t.lipiTile.visible);
	}

	// userMaterial 写 dataList（:171）：lipiTile.dataList 收 param1 本体
	public function test_userMaterial_feeds_lipiTile_dataList() {
		var t = makeTile();
		var arr:Array<Dynamic> = [{cId: 1, price: 50, amount: 2}];
		t.userMaterial(arr);
		Assert.same(arr, t.lipiTile.dataList);
	}

	// childClick type==9 开水晶窗（:98-101）：data.type==9 → SellCrystalWindow
	// ——窗经 WControl.open 收 param1.data 本体
	// changed for #90 write-tests 修正（implement round 1 驳回点——eval
	// Dynamic 读 openfl 访问器恒 null 族）：`Reflect.field(win,"data")`
	// 在 eval 恒 null——data 是 BaseWindow 的 (get,set) 访问器非物理
	// 字段（support/McCommandEnv.hx:88-96 头注同款判据）。断言改走类型
	// 化通道：窗型分流已断后 cast 具体窗类读公开访问器 data——getter
	// 直返 _data backing（BaseWindow.hx:136-138）；「喂本体非拷贝」的
	// 同一性钉点用 == 引用相等（Assert.same 会深递归 openfl 显示对象
	// 内部状态假阳性——#89 PreviewBackWindowTest.hx:30 先例），此处
	// data 是匿名对象不涉及 openfl 内脏，== 语义即所钉
	public function test_childClick_type9_opens_crystal_window() {
		var t = makeTile();
		var data:Dynamic = {cId: 5001, type: 9, cName: "蓝水晶"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = data;
		t.childClick(e);
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("SellCrystalWindow", Type.getClassName(Type.getClass(env.windowEvents[0].win)).split(".").pop());
		Assert.isTrue(data == cast(env.windowEvents[0].win, SellCrystalWindow).data);
	}

	// childClick 非 9 开普通卖出窗（:102-105）：type 11/其他 → SellCropWindow
	// （data 读回通道修正同 type9 案注）
	public function test_childClick_other_opens_crop_window() {
		var t = makeTile();
		var data:Dynamic = {cId: 3001, type: 11, cName: "活动卡片"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = data;
		t.childClick(e);
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("SellCropWindow", Type.getClassName(Type.getClass(env.windowEvents[0].win)).split(".").pop());
		Assert.isTrue(data == cast(env.windowEvents[0].win, SellCropWindow).data);
	}

	// allSellFn 收集非锁 cId（:284-295）：锁项不进数组——[1,3]；发帖
	// {cIds:"1,3"}（join(",") 出处 MainCommand.as:2729）
	public function test_allSellFn_posts_unlocked_cids() {
		var t = makeTile();
		MData.getInstance().mainData.userMaterial = [
			{cId: 1, price: 50, amount: 2},
			{cId: 2, price: 80, amount: 3, isLock: 1},
			{cId: 3, price: 60, amount: 1}
		];
		t.allSellFn();
		Assert.isTrue(env.rec.postedUrl.indexOf("repertory&act=saleAll") >= 0);
		Assert.equals("1,3", Reflect.field(env.rec.postedValue, "cIds"));
	}

	// allSellFn 全锁空数组（:289-295——原版无空列短路，锁全即空串 cIds）
	public function test_allSellFn_all_locked_posts_empty_cids() {
		var t = makeTile();
		MData.getInstance().mainData.userMaterial = [
			{cId: 1, price: 50, amount: 2, isLock: 1},
			{cId: 2, price: 80, amount: 3, isLock: true}
		];
		t.allSellFn();
		Assert.isTrue(env.rec.postedUrl.indexOf("repertory&act=saleAll") >= 0);
		Assert.equals("", Reflect.field(env.rec.postedValue, "cIds"));
	}
}
