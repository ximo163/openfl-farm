package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.UIEvent;
import mc.model.MainData;
import mc.view.main.window.warehouse.SellCubWindow;
import openfl.display.MovieClip;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.SellCubWindow 纯逻辑（issue #90
 * write-tests，对 stub 失败）：幼仔回收窗的半价收入公式、确认转窗与
 * 锁态门。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCubWindow.as
 * —— numChange :97-107（Boolean(data["sprice"])&&MainData.sPrice==true
 * 时 income.text=**int(data["sprice"]/2)** * get_num，否则
 * **int(data["price"]/2)** * get_num——int() 截断发生在**单价半价**上
 * 再乘数量（与 SellCropWindow 不半价、与幼仔总价 int(总/2) 都不同：
 * price 25 → int(12.5)=12，12x3=36 而非 int(75/2)=37）。
 * —— confirmButtonClick :234-244（new SellCubSureWin() 喂
 * {cId:data["cId"], income:int(_form.income.text), num:numbericStepper
 * .get_num}——income 从表单文本回读再 int()；confirmFn=SellSureFn；经
 * WControl.open 开窗——**本窗自身不发卖出帖**，cgi_sale_cub 在
 * SellCubSureWin 里）。
 * —— keyEnter :174-180（!data["lock"]&&!data["isLock"] 时
 * confirmButtonClick()——同 SellCropWindow 的锁态门）。
 * —— updateLockStatus :67-84（confirmButton 四件同步——帧面 eval 无
 * 观测态，同 SellCropWindowTest 的注释）。
 *
 * 驱动说明：同 SellCropWindowTest——Type.createEmptyInstance 跳过 ctor，
 * @:access 注入 stepper/confirmButton/_form（MovieClip + income 具名
 * 子件，childOf 通道读回）+ win._data 直写。开窗观测 captureViewControl
 * 的 WindowEvent.OPEN（win 载荷是 SellCubSureWin 真身，data/confirmFn
 * 可断言）。MainData.sPrice setup 显式锚、teardown 归位 true。
 */
@:access(mc.view.main.window.warehouse.SellCubWindow)
@:access(mc.view.common.BaseWindow)
class SellCubWindowTest {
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

	function makeWindow(data:Dynamic):SellCubWindow {
		var win:SellCubWindow = cast Type.createEmptyInstance(SellCubWindow);
		win.numbericStepper = new NumbericStepper();
		win.confirmButton = new LipiButton();
		var form = new MovieClip();
		var income = new TextField();
		income.name = "income";
		form.addChild(income);
		win._form = form;
		win._data = data;
		return win;
	}

	function incomeText(win:SellCubWindow):TextField {
		return cast shim.As3.childOf(win._form, "income");
	}

	function fireNumChange(win:SellCubWindow):Void {
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
	}

	function openedWin():Dynamic {
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.OPEN) return e.win;
		}
		return null;
	}

	// numChange 半价支（:103-105）：price 20 → int(10)=10，10x5 → "50"
	public function test_numChange_half_price_times_num() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5});
		win.numbericStepper.get_num = 5;
		fireNumChange(win);
		Assert.equals("50", incomeText(win).text);
	}

	// numChange 截断先于乘（:103 int(data["price"]/2)——截断在单价上）：
	// price 25 → int(12.5)=12，12x3=36——**不是** int(25x3/2)=int(37.5)=37
	public function test_numChange_truncates_unit_price_before_multiply() {
		var win = makeWindow({cId: 1001, type: "9", price: 25, amount: 3});
		win.numbericStepper.get_num = 3;
		fireNumChange(win);
		Assert.equals("36", incomeText(win).text);
	}

	// numChange sprice 支（:99-101）：sprice 9 且 sPrice=true → int(4.5)
	// =4，4x5 → "20"——原价 20 不进算式
	public function test_numChange_sprice_half_preferred() {
		MainData.sPrice = true;
		var win = makeWindow({cId: 1001, type: "9", price: 20, sprice: 9, amount: 5});
		win.numbericStepper.get_num = 5;
		fireNumChange(win);
		Assert.equals("20", incomeText(win).text);
	}

	// numChange sprice 假值回落（:99 Boolean(data["sprice"])——0 假）：
	// sprice 0 → 回 price 支 int(10)x5 → "50"
	public function test_numChange_sprice_zero_falls_back() {
		MainData.sPrice = true;
		var win = makeWindow({cId: 1001, type: "9", price: 20, sprice: 0, amount: 5});
		win.numbericStepper.get_num = 5;
		fireNumChange(win);
		Assert.equals("50", incomeText(win).text);
	}

	// confirmButtonClick 转窗载荷（:236-241）：开 SellCubSureWin 喂
	// {cId, income:int(income.text), num:get_num}——income 回读表单文本
	// 再 int()：文本 "36" → 36
	// changed for #90 write-tests 修正（implement round 1 驳回点——eval
	// Dynamic 读 openfl 访问器恒 null 族）：`Reflect.field(opened,"data")`
	// 在 eval 恒 null——data 是 BaseWindow 的 (get,set) 访问器非物理字段，
	// Dynamic 反射只见物理位（probe 实证：写入经 `cw.data =` 类型化通道
	// 落位正确、Dynamic 读回恒 null；support/McCommandEnv.hx:88-96 头注
	// 同款判据）。断言改走类型化通道：cast 回 SellCubSureWin 后读公开
	// 访问器 data——getter 直返 _data backing（BaseWindow.hx:136-138），
	// 载荷三键在匿名对象上 Reflect 读回不受影响
	public function test_confirm_opens_sure_win_with_payload() {
		var win = makeWindow({cId: 1001, type: "9", price: 25, amount: 3});
		win.numbericStepper.get_num = 3;
		fireNumChange(win);
		win.confirmButtonClick();
		var opened = openedWin();
		Assert.notNull(opened);
		Assert.equals("SellCubSureWin", Type.getClassName(Type.getClass(opened)).split(".").pop());
		var data:Dynamic = cast(opened, SellCubSureWin).data;
		Assert.equals(1001, Reflect.field(data, "cId"));
		Assert.equals(36, Reflect.field(data, "income"));
		Assert.equals(3, Reflect.field(data, "num"));
	}

	// confirmButtonClick confirmFn 接线（:240）：SellSureFn 本体装入
	// confirmFn——非 null 且是函数
	// changed for #90 write-tests 修正（implement round 1 驳回点，同上
	// eval Dynamic 读访问器恒 null 族）：confirmFn 是 SellCubSureWin 的
	// (get,set) 访问器（SellCubSureWin.hx:195-199），Reflect.field 读回
	// 恒 null。改走类型化通道读回——getter 直返 _confirmFn backing
	public function test_confirm_wires_confirmFn() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5});
		win.numbericStepper.get_num = 5;
		fireNumChange(win);
		win.confirmButtonClick();
		var opened = openedWin();
		var fn:Dynamic = cast(opened, SellCubSureWin).confirmFn;
		Assert.notNull(fn);
		Assert.isTrue(Reflect.isFunction(fn));
	}

	// confirmButtonClick 本窗不发帖（:234-244——cgi_sale_cub 在
	// SellCubSureWin 里，本窗只开窗）：rec 零帖
	public function test_confirm_posts_nothing_itself() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5});
		win.numbericStepper.get_num = 5;
		fireNumChange(win);
		win.confirmButtonClick();
		Assert.equals(0, env.rec.postCount);
	}

	// keyEnter 非锁放行（:176-178）：双假 → 开 SellCubSureWin
	public function test_keyEnter_unlocked_opens_sure_win() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5});
		win.numbericStepper.get_num = 5;
		fireNumChange(win);
		win.keyEnter();
		Assert.notNull(openedWin());
	}

	// keyEnter lock 门（:176）：lock 真 → 不开窗
	public function test_keyEnter_lock_blocks() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5, lock: 1});
		win.keyEnter();
		Assert.isNull(openedWin());
	}

	// keyEnter isLock 门（:176）：isLock 真 → 不开窗
	public function test_keyEnter_isLock_blocks() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5, isLock: true});
		win.keyEnter();
		Assert.isNull(openedWin());
	}

	// updateLockStatus 锁态四件（:73-76）：enable/mouseEnabled/
	// mouseChildren/useHandCursor 全 false
	public function test_updateLockStatus_locked_disables_fourfold() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5, lock: 1});
		win.updateLockStatus();
		Assert.isFalse(win.confirmButton.enable);
		Assert.isFalse(win.confirmButton.mouseEnabled);
		Assert.isFalse(win.confirmButton.mouseChildren);
		Assert.isFalse(win.confirmButton.useHandCursor);
	}

	// updateLockStatus 解锁四件（:80-83）：双假 → 全 true
	public function test_updateLockStatus_unlocked_enables_fourfold() {
		var win = makeWindow({cId: 1001, type: "9", price: 20, amount: 5});
		win.updateLockStatus();
		Assert.isTrue(win.confirmButton.enable);
		Assert.isTrue(win.confirmButton.mouseEnabled);
		Assert.isTrue(win.confirmButton.mouseChildren);
		Assert.isTrue(win.confirmButton.useHandCursor);
	}
}
