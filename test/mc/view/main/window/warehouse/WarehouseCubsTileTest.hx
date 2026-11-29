package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiTile2;
import com.minutes.ui.control.LipiButton;
import mc.model.MData;
import mc.view.main.head.PropertyText;
import mc.view.main.window.warehouse.WarehouseCubsTile;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.WarehouseCubsTile 纯逻辑（issue #90
 * write-tests，对 stub 失败）：「回收幼仔」页签的键位改写、type==9 过滤
 * 与半价总价公式。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseCubsTile.as
 * —— set dataList :146-172（for-in 逐项：hasOwnProperty("tId") →
 * ["cId"]=tId、hasOwnProperty("tName") → ["cName"]=tName；type==9 才
 * 进 _loc2_ 收集列——**无空滤回落**，全部非 9 时 userCrop 收到空列；
 * 收完调 userCrop(_loc2_)；末段 vScrollPosition=_vscrollPosition>
 * maxScrollPosition?max:_vscrollPosition 钳制）。
 * —— userCrop :259-289（lipiTile.dataList=param1；逐行累加
 * Number(price)*Number(amount)、goldValue=int(总价/2)——半价截断在
 * 总价上不在单价上：12*5+20*3=120/2=60；length==0 显 emptyText/
 * gotoButton 隐 _button/_tValue/_propertyText/lipiTile，非空全反）。
 * —— coutCropSumGoldValue :96-107（mainData.userCrop 同款累加 +
 * int(总/2)）。
 * —— allSell :114-123（_button.enable 门内才开 SellAllCubWin，
 * data={income:_propertyText.goldValue}）。
 *
 * 驱动说明：ctor 是显示装配面（stub 期掷 not implemented），测试经
 * Type.createEmptyInstance 跳过 ctor，@:access 注入 lipiTile（真空
 * 实例——dataList 是 LipiTile2 裸写位）/ _button/_tValue/gotoButton/
 * emptyText/_propertyText。set_dataList 里的 setTimeout(resetSize,200)
 * 与 vScrollPosition 钳制依赖真实 LipiTile2 内部——write-tests 只钉
 * 键位改写+过滤+userCrop 调用面；实现后 lipiTile.dataList 读回即
 * userCrop 收到的收集列（过滤结果），过滤与改写由此可断。
 */
@:access(mc.view.main.window.warehouse.WarehouseCubsTile)
class WarehouseCubsTileTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
	}

	function teardown() {
		env.restoreRecorder();
	}

	function makeTile():WarehouseCubsTile {
		var t:WarehouseCubsTile = cast Type.createEmptyInstance(WarehouseCubsTile);
		t.mainData = MData.getInstance().mainData;
		t.lipiTile = cast Type.createEmptyInstance(LipiTile2);
		t._button = new LipiButton();
		t.gotoButton = new LipiButton();
		t._propertyText = cast Type.createEmptyInstance(PropertyText);
		t._tValue = new TextField();
		t.emptyText = new TextField();
		t._vscrollPosition = 0;
		return t;
	}

	// dataList 键位改写（:152-159）：tId→cId、tName→cName——原键保留
	// （AS3 只加不删），type==9 进列
	public function test_dataList_rewrites_tId_tName_keys() {
		var t = makeTile();
		var item:Dynamic = {tId: 1001, tName: "小鸡仔", type: 9, price: 30, amount: 2};
		t.dataList = [item];
		Assert.equals(1001, Reflect.field(item, "cId"));
		Assert.equals("小鸡仔", Reflect.field(item, "cName"));
		Assert.equals(1, t.lipiTile.dataList.length);
	}

	// dataList type==9 过滤（:161-164）：type 7 的整条弃——收集列只剩
	// type 9 两项
	public function test_dataList_filters_type_nine_only() {
		var t = makeTile();
		t.dataList = [
			{tId: 1001, type: 9, price: 30, amount: 1},
			{tId: 1002, type: 7, price: 99, amount: 1},
			{tId: 1003, type: 9, price: 40, amount: 1}
		];
		Assert.equals(2, t.lipiTile.dataList.length);
		Assert.equals(1001, Reflect.field(t.lipiTile.dataList[0], "cId"));
		Assert.equals(1003, Reflect.field(t.lipiTile.dataList[1], "cId"));
	}

	// dataList 无空滤回落（:161-168——原版：滤完直接 userCrop(_loc2_)，
	// 没有任何 if(_loc2_.length==0) 回退原列）：全部 type 非 9 时
	// lipiTile 收到空列——**与 DiyTile.myDiy 的空滤回落不同，勿混淆**
	public function test_dataList_all_filtered_out_gives_empty() {
		var t = makeTile();
		t.dataList = [
			{tId: 1001, type: 7, price: 30, amount: 1},
			{tId: 1002, type: 8, price: 40, amount: 1}
		];
		Assert.equals(0, t.lipiTile.dataList.length);
		// 空列显隐面（userCrop :271-277）
		Assert.isTrue(t.emptyText.visible);
		Assert.isTrue(t.gotoButton.visible);
		Assert.isFalse(t.lipiTile.visible);
	}

	// userCrop 半价总价（:266-270）：累加 price*amount 后 int(总/2)——
	// 30x2+40x3=180 → goldValue 90；截断发生在总价（奇数总价验证：
	// 30x1+40x1=70 → 35，另案）
	public function test_userCrop_goldValue_half_total() {
		var t = makeTile();
		t.userCrop([
			{cId: 1001, price: 30, amount: 2},
			{cId: 1002, price: 40, amount: 3}
		]);
		Assert.floatEquals(90, t._propertyText.goldValue);
	}

	// userCrop 半价截断（:270 int(_loc3_/2)——先加总再截）：奇数总价
	// 30+41=71 → int(35.5)=35——**不是**逐项 int(price/2) 再加
	public function test_userCrop_half_truncates_after_sum() {
		var t = makeTile();
		t.userCrop([
			{cId: 1001, price: 30, amount: 1},
			{cId: 1002, price: 41, amount: 1}
		]);
		Assert.floatEquals(35, t._propertyText.goldValue);
	}

	// userCrop 空列显隐（:271-277）：length==0 → emptyText/gotoButton 显、
	// _button/_tValue/_propertyText/lipiTile 隐（六键真值表）
	public function test_userCrop_empty_visibility() {
		var t = makeTile();
		t.userCrop([]);
		Assert.isTrue(t.emptyText.visible);
		Assert.isTrue(t.gotoButton.visible);
		Assert.isFalse(t._button.visible);
		Assert.isFalse(t._tValue.visible);
		Assert.isFalse(t._propertyText.visible);
		Assert.isFalse(t.lipiTile.visible);
	}

	// userCrop 非空显隐（:279-287）：六键全反
	public function test_userCrop_non_empty_visibility() {
		var t = makeTile();
		t.userCrop([{cId: 1001, price: 30, amount: 1}]);
		Assert.isFalse(t.emptyText.visible);
		Assert.isFalse(t.gotoButton.visible);
		Assert.isTrue(t._button.visible);
		Assert.isTrue(t._tValue.visible);
		Assert.isTrue(t._propertyText.visible);
		Assert.isTrue(t.lipiTile.visible);
	}

	// userCrop 写 dataList（:261）：lipiTile.dataList 收 param1 本体
	public function test_userCrop_feeds_lipiTile_dataList() {
		var t = makeTile();
		var arr:Array<Dynamic> = [{cId: 1001, price: 30, amount: 1}];
		t.userCrop(arr);
		Assert.same(arr, t.lipiTile.dataList);
	}

	// coutCropSumGoldValue（:96-107）：读 mainData.userCrop 同款半价——
	// 30x2+40x3=180 → 90
	public function test_coutCropSumGoldValue_reads_mainData() {
		var t = makeTile();
		MData.getInstance().mainData.userCrop = [
			{cId: 1001, price: 30, amount: 2},
			{cId: 1002, price: 40, amount: 3}
		];
		t.coutCropSumGoldValue();
		Assert.floatEquals(90, t._propertyText.goldValue);
	}
}
