package mc.view.main.window.warehouse;

import common.INI;
import mc.events.TipEvent;
import mc.control.ViewControl;
import mc.view.ViewEvent;
import mc.view.main.window.warehouse.FruitItem;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.FruitItem 纯逻辑（issue #90 write-tests，
 * 对 stub 失败）：仓库条目瓦件的 type 分流、isLock 规范化四分支与
 * 悬停提示文案。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/FruitItem.as
 * —— set data type 分流 :127-137（type=="11" → materialProxy.setContent(
 * "11",cId)；type=="9" → setContent("wild_drop",cId,data)；其余 →
 * setContent("2",cId)——"2" 是缺省支非显式判等）。
 * —— type"11" isLock 规范化 :152-168（isLock=="2"（字符串）→ data
 * ["isLock"]=0；=="1" → 1；否则 isFirstSetLock 真 → GetCropID
 * .idToCardLockStatus(cId)（卡表 isLock 属性——fixture mc-ini.xml 的
 * card 2001/2002 isLock="1"，缺位 id 空串 parseInt NaN→0，
 * GetCropID.hx:497-516）；否则 0；末段 isFirstSetLock=false——**首设
 * 后才翻转**：第一条 data 走卡表支，第二条起走 0 支）。
 * —— USER_MATERIAL_RELOAD 复位 :111-114（onUserMaterialReload 把
 * isFirstSetLock 重置 true——材料重拉后下一条 data 重走卡表支）。
 * —— lv 标签 :143-147（lv!=undefined → _levelLabel.text=lv+"级"）。
 * —— amountText :125（amountText.text=amount 直写）。
 * —— onOver :222-229（TIP_SHOW tipType "MouseTip"；tipArgument=
 * lock||isLock ? cName+" 已锁定不能卖出" : cName——锁定后缀逐字含
 * 前导空格）。
 * —— onOut :104-109（TIP_HIDE MouseTip）；onClick :98-102（CHILD_CLICK
 * bubbles=true、data 本体）。
 *
 * 驱动说明：set_data 是素材装配面（materialProxy 加载链 + LockIcon
 * 素材帧），stub 期掷 not implemented——write-tests 对 stub 必败；
 * 充真身后测试经真 ctor（CropItemTest 同款——MaterialLoaderProxy eval
 * 可构造）+ item.data = payload 触发 setter，读回 data.isLock/
 * amountText.text/_levelLabel.text 与 materialProxy 的私有 _type/_id
 * 通道（@:access 挖取——setContent :200-205 写位即存）。fixture 卡表
 * isLock="1" 供卡表支断言。isLock 规范化在「同一条目连喂两条 data」
 * 与 USER_MATERIAL_RELOAD 事件两个时序面各钉一例。
 */
@:access(mc.view.main.window.warehouse.FruitItem)
@:access(mc.view.common.MaterialLoaderProxy)
class FruitItemTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.getInstance().data = Xml.parse(FIXTURE);
		// ctor 的 SellLockIcon 与 set_data 预规范化 zip（getChildByName
		// 再 addChild——生产等价推顶 no-op）在素材缺位环境抛 #2007（AVM
		// 同语义）——注册假域让符号命中即正常路径；eval 退化只包
		// setContent 装载链，zip 不在其内
		support.MaterialFakes.install();
	}

	function teardown() {
		support.MaterialFakes.reset();
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeItem(payload:Dynamic):FruitItem {
		var item = new FruitItem();
		item.data = payload;
		return item;
	}

	// type 分流 "11"（:128-129）：setContent 收 type "11" 与 cId
	public function test_setData_type11_material_content() {
		var item = makeItem({cId: 2001, type: "11", amount: 3, isLock: "1"});
		Assert.equals("11", item._material._type);
		Assert.equals(2001, item._material._id);
	}

	// type 分流 "9"（:130-132）：wild_drop + data 本体进 param3
	public function test_setData_type9_wild_drop_content() {
		var payload = {cId: 5001, type: "9", amount: 2};
		var item = makeItem(payload);
		Assert.equals("wild_drop", item._material._type);
		Assert.equals(5001, item._material._id);
		Assert.same(payload, item._material._addOn);
	}

	// type 分流缺省（:133-135）：type "2" 与缺位同落 "2" 支
	public function test_setData_other_type_product_content() {
		var item = makeItem({cId: 1001, type: "2", amount: 5});
		Assert.equals("2", item._material._type);
		Assert.equals(1001, item._material._id);
		var item2 = makeItem({cId: 1002, amount: 5});
		Assert.equals("2", item2._material._type);
	}

	// amountText 直写（:125）：amount 5 → text "5"
	public function test_setData_amount_text() {
		var item = makeItem({cId: 1001, type: "2", amount: 5});
		Assert.equals("5", item.amountText.text);
	}

	// isLock 规范化 "2"→0（:154-156）：字符串 "2" 归数值 0——解锁态
	public function test_setData_isLock_string2_normalizes_zero() {
		var payload = {cId: 2001, type: "11", amount: 1, isLock: "2"};
		makeItem(payload);
		Assert.equals(0, Reflect.field(payload, "isLock"));
	}

	// isLock 规范化 "1"→1（:157-159）：字符串 "1" 归数值 1
	public function test_setData_isLock_string1_normalizes_one() {
		var payload = {cId: 2001, type: "11", amount: 1, isLock: "1"};
		makeItem(payload);
		Assert.equals(1, Reflect.field(payload, "isLock"));
	}

	// isLock 首设走卡表（:160-163）：isLock 缺位 + 首设 → GetCropID
	// .idToCardLockStatus——fixture card 2001 isLock="1" → 1
	public function test_setData_first_set_reads_card_table() {
		var payload = {cId: 2001, type: "11", amount: 1};
		makeItem(payload);
		Assert.equals(1, Reflect.field(payload, "isLock"));
	}

	// isLock 非首设归 0（:164-167）：同一条目连喂两条缺 isLock 的
	// data——第一条走卡表（1），第二条 isFirstSetLock 已翻 false → 0
	public function test_setData_second_set_falls_to_zero() {
		var item = makeItem({cId: 2001, type: "11", amount: 1});
		var payload2 = {cId: 2001, type: "11", amount: 2};
		item.data = payload2;
		Assert.equals(0, Reflect.field(payload2, "isLock"));
	}

	// USER_MATERIAL_RELOAD 复位（:111-114）：重拉事件后 isFirstSetLock
	// 回 true——再喂缺位 data 重走卡表支得 1
	public function test_material_reload_resets_first_flag() {
		var item = makeItem({cId: 2001, type: "11", amount: 1});
		var payload2 = {cId: 2001, type: "11", amount: 2};
		item.data = payload2;
		Assert.equals(0, Reflect.field(payload2, "isLock"));
		// 派材料重拉事件——MainData.USER_MATERIAL_RELOAD 常量名出处
		// MainData.as 事件表（FruitItem.as:90 监听同串）
		mc.model.MData.getInstance().mainData.dispatchEvent(new openfl.events.Event(mc.model.MainData.USER_MATERIAL_RELOAD));
		var payload3 = {cId: 2001, type: "11", amount: 3};
		item.data = payload3;
		Assert.equals(1, Reflect.field(payload3, "isLock"));
	}

	// lv 标签（:143-147）：lv 3 → "3级"
	public function test_setData_lv_label() {
		var item = makeItem({cId: 1001, type: "2", amount: 5, lv: 3});
		Assert.equals("3级", item._levelLabel.text);
	}

	// onClick 转发（:98-102）：CHILD_CLICK bubbles=true、data 本体
	public function test_onClick_dispatches_child_click() {
		var payload = {cId: 1001, type: "2", amount: 5, cName: "鸡蛋"};
		var item = makeItem(payload);
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}

	// onOver 非锁提示（:226——tipArgument=cName 本体）：TIP_SHOW +
	// MouseTip + "鸡蛋"
	public function test_onOver_unlocked_tip_plain() {
		var item = makeItem({cId: 1001, type: "2", amount: 5, cName: "鸡蛋"});
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("MouseTip", tips[0].tipType);
		Assert.equals("鸡蛋", tips[0].tipArgument);
	}

	// onOver 锁定后缀（:226——lock||isLock ? cName+" 已锁定不能卖出"）：
	// lock 真 → "鸡蛋 已锁定不能卖出"（前导空格逐字）
	public function test_onOver_locked_tip_suffix() {
		var item = makeItem({cId: 1001, type: "2", amount: 5, cName: "鸡蛋", lock: 1});
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("鸡蛋 已锁定不能卖出", tips[0].tipArgument);
	}

	// onOut（:104-109）：TIP_HIDE + MouseTip
	public function test_onOut_hides_tip() {
		var item = makeItem({cId: 1001, type: "2", amount: 5, cName: "鸡蛋"});
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_HIDE, listener);
		item.onOut(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_HIDE, listener);
		Assert.equals(1, tips.length);
		Assert.equals("MouseTip", tips[0].tipType);
	}
}
