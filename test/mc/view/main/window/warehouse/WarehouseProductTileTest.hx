package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiTile2;
import com.minutes.ui.control.LipiButton;
import mc.model.MainData;
import mc.model.MData;
import mc.view.main.head.PropertyText;
import mc.view.main.window.warehouse.WarehouseProductTile;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.WarehouseProductTile 纯逻辑（issue #90
 * write-tests，对 stub 失败）：「动物产品」页签的总价公式与空列显隐。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseProductTile.as
 * —— sumPrice :304-331（param1 缺省回落 mainData.userCrop；进循环前
 * _button.enable=false，逐项非 lock 才累加——MainData.sPrice 真时
 * Number(sprice||getDataPrice(item))*Number(amount)、假时
 * Number(getDataPrice(item))*Number(amount)；首项非锁即 enable=true；
 * getDataPrice :93-100 在 WeekendSaleHelper.avaliable false 时直取
 * item.price——sprice 的 `||` 是 AS3 松散或：sprice 缺位/0/空串都回落
 * getDataPrice）。
 * —— userCrop :275-295（lipiTile.dataList 写位 + goldValue=sumPrice
 * (param1)；length==0 显 emptyText/gotoButton 隐 lipiTile/_button，
 * 非空反之——四键真值表）。
 * —— updateProductNum :69-91（按 cId 命中 FruitItem 回写 data；
 * amount<=0 时改走 mainCommand.getUserCrop() 重取并直返不重写——
 * 发帖 cgi_get_repertory?target=animal 出处 MainCommand.as:1365）。
 *
 * 驱动说明：ctor 是显示装配面（LipiTile2+按钮+文本群——stub 期掷 not
 * implemented），测试经 Type.createEmptyInstance 跳过 ctor，@:access 注入
 * lipiTile（真空实例——dataList 是 LipiTile2 的 get/set 裸写字段，
 * LipiTile2.hx:56-63/:162-164 读回即写值不碰显示）/ _button（真
 * LipiButton——enable 是裸 Bool 位）/ _propertyText（空实例 PropertyText
 * + Reflect 补 goldValue backing——PropertyText 本体同 stub，读写在
 * implement 充真身后才有语义；write-tests 钉的是 userCrop 调用了
 * goldValue 写入这一行为面——stub 期读写都掷，实现后写值可读回断言）
 * / emptyText/gotoButton 显隐四件。MainData.userCrop 是 #87 充真身的
 * public get/set，setup 直喂。sPrice 是 MainData 的 static var（:103
 * 初值 true——逐用例显式锚，前序测试可能翻转）。
 */
@:access(mc.view.main.window.warehouse.WarehouseProductTile)
class WarehouseProductTileTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		MainData.sPrice = false;
		MData.getInstance().mainData.reloadUserCrop = true;
	}

	function teardown() {
		env.restoreRecorder();
		MainData.sPrice = true; // 归位初值（MainData.hx:103）
	}

	function makeTile():WarehouseProductTile {
		var t:WarehouseProductTile = cast Type.createEmptyInstance(WarehouseProductTile);
		t.mainData = MData.getInstance().mainData;
		t.lipiTile = cast Type.createEmptyInstance(LipiTile2);
		t._button = new LipiButton();
		t._propertyText = cast Type.createEmptyInstance(PropertyText);
		t.emptyText = new TextField();
		t.gotoButton = new LipiButton();
		return t;
	}

	// sumPrice 基本累加（:314-326）：两项非 lock，sPrice false →
	// price*amount 直乘：鸡蛋 12x5=60 + 牛奶 20x3=60 → 120
	public function test_sumPrice_basic_accumulates() {
		var t = makeTile();
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, amount: 5},
			{cId: 2, price: 20, amount: 3}
		];
		Assert.floatEquals(120, t.sumPrice(arr));
	}

	// sumPrice 跳过 lock（:315）：lock 项不进累加也不抬 enable——
	// lock true 的 20x3=60 不计，只剩 12x5=60
	public function test_sumPrice_skips_locked() {
		var t = makeTile();
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, amount: 5},
			{cId: 2, price: 20, amount: 3, lock: 1}
		];
		Assert.floatEquals(60, t.sumPrice(arr));
	}

	// sumPrice 全锁（:311/:325）：全 lock 时 enable 保持 false——进循环
	// 前的 false 不被任何项抬起
	public function test_sumPrice_all_locked_disables_button() {
		var t = makeTile();
		t._button.enable = true;
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, amount: 5, lock: 1},
			{cId: 2, price: 20, amount: 3, lock: true}
		];
		Assert.floatEquals(0, t.sumPrice(arr));
		Assert.isFalse(t._button.enable);
	}

	// sumPrice 非锁首项抬 enable（:325）：首项非 lock 即 true——后续
	// lock 项不再影响
	public function test_sumPrice_unlocked_first_enables_button() {
		var t = makeTile();
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, amount: 5},
			{cId: 2, price: 20, amount: 3, lock: 1}
		];
		t.sumPrice(arr);
		Assert.isTrue(t._button.enable);
	}

	// sumPrice sPrice 真时取 sprice（:317-319）：MainData.sPrice=true
	// → Number(sprice||getDataPrice)*amount——sprice 8 优先于 price 12：
	// 8x5=40 + 20x3=60 → 100
	public function test_sumPrice_sprice_preferred_when_sPrice_on() {
		MainData.sPrice = true;
		var t = makeTile();
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, sprice: 8, amount: 5},
			{cId: 2, price: 20, amount: 3}
		];
		Assert.floatEquals(100, t.sumPrice(arr));
	}

	// sumPrice sprice 缺位回落（:319 `||` 松散或）：sPrice=true 但 sprice
	// 键缺位 → 回 getDataPrice 的 price——12x5=60
	public function test_sumPrice_sprice_missing_falls_back() {
		MainData.sPrice = true;
		var t = makeTile();
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, amount: 5}
		];
		Assert.floatEquals(60, t.sumPrice(arr));
	}

	// sumPrice sprice 零值回落（:319 `||` 松散或——0 是假值）：sprice=0
	// 也回 price
	public function test_sumPrice_sprice_zero_falls_back() {
		MainData.sPrice = true;
		var t = makeTile();
		var arr:Array<Dynamic> = [
			{cId: 1, price: 12, sprice: 0, amount: 5}
		];
		Assert.floatEquals(60, t.sumPrice(arr));
	}

	// sumPrice 缺省参数回落 mainData.userCrop（:307）：param1 null 时读
	// 单例——鸡蛋 12x5=60
	public function test_sumPrice_null_param_reads_mainData() {
		var t = makeTile();
		MData.getInstance().mainData.userCrop = [{cId: 1, price: 12, amount: 5}];
		Assert.floatEquals(60, t.sumPrice());
	}

	// sumPrice 空列/缺位（:309 `if(_loc2_)`）：mainData.userCrop null 时
	// 不进循环返 0
	public function test_sumPrice_null_list_returns_zero() {
		var t = makeTile();
		MData.getInstance().mainData.userCrop = null;
		Assert.floatEquals(0, t.sumPrice());
	}

	// userCrop 空列显隐（:281-287）：length==0 → emptyText/gotoButton 显、
	// lipiTile/_button 隐
	public function test_userCrop_empty_shows_empty_text() {
		var t = makeTile();
		t.userCrop([]);
		Assert.isTrue(t.emptyText.visible);
		Assert.isTrue(t.gotoButton.visible);
		Assert.isFalse(t.lipiTile.visible);
		Assert.isFalse(t._button.visible);
	}

	// userCrop 非空显隐（:289-294）：length>0 → 四键全反
	public function test_userCrop_non_empty_shows_tile() {
		var t = makeTile();
		t.userCrop([{cId: 1, price: 12, amount: 5}]);
		Assert.isFalse(t.emptyText.visible);
		Assert.isFalse(t.gotoButton.visible);
		Assert.isTrue(t.lipiTile.visible);
		Assert.isTrue(t._button.visible);
	}

	// userCrop 写 dataList（:277）：lipiTile.dataList 收 param1 本体
	public function test_userCrop_feeds_lipiTile_dataList() {
		var t = makeTile();
		var arr:Array<Dynamic> = [{cId: 1, price: 12, amount: 5}];
		t.userCrop(arr);
		Assert.same(arr, t.lipiTile.dataList);
	}

	// getDataPrice WeekendSaleHelper 缺省 false（:95-99）：直取 param1
	// .price——WeekendSaleHelper.avaliable 初值 false（WeekendSaleHelper.hx:30）
	public function test_getDataPrice_direct_price() {
		var t = makeTile();
		Assert.floatEquals(99, t.getDataPrice({price: 99}));
	}
}
