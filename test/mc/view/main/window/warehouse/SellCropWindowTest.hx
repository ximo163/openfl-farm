package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.UIEvent;
import mc.model.MainData;
import mc.view.main.window.warehouse.SellCropWindow;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.SellCropWindow 纯逻辑（issue #90
 * write-tests，对 stub 失败）：动物产品/材料卖出窗的收入公式、派单分流
 * 与锁态门。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCropWindow.as
 * —— numChange :103-113（Boolean(data["sprice"])&&MainData.sPrice==true
 * 时 _form.income.text=data["sprice"]*get_num——**sprice 原价不半价**，
 * 否则 getDataPrice(data)*get_num——写进 TextField.text 隐式 toString：
 * 12*5 → "60"）。
 * —— confirmButtonClick :76-89（data["type"]=="11"（字符串比较）走
 * mainCommand.saleMaterial(cId,get_num)，否则 sale(cId,get_num)；末段
 * 恒派 WindowEvent.CLOSE——sale 发帖 {cId,num}→"cgi_sale_product"
 * （MainCommand.as:842-857），saleMaterial 发帖 {cId,number（注意键名
 * 不是 num）}→""+version+"repertory&act=sale"（MainCommand.as:1726-1733））。
 * —— keyEnter :285-291（!data["lock"]&&!data["isLock"] 时
 * confirmButtonClick()——锁态门：lock 或 isLock 真时不发任何帖）。
 * —— updateLockStatus :239-256（_form.gotoAndStop(lock||isLock?"lock":
 * "unlock") + confirmButton enable/mouseEnabled/mouseChildren/
 * useHandCursor 四件同步——锁假四件全真）。
 * —— onButtonClick :91-101（target.name=="unlock_btn" 走 unLockCrop(
 * cId,type)、=="lock_btn" 走 lockCrop(cId,type)——type 非 "11" 时
 * 发帖 postRequest2 "cgi_get_repertory" {target:"unlock"/"lock",cId}
 * （MainCommand.as:564-569/:926-931）；type=="11" 时走 cgi_farm_set_lock
 * 且 crop 键是 cId+":2"（解锁）/cId+":1"（加锁）拼接）。
 * —— getDataPrice :230-237（WeekendSaleHelper.avaliable 缺省 false →
 * 直取 param1.price）。
 *
 * 驱动说明：ctor 无装配（空 super——stub 期不掷），测试经
 * Type.createEmptyInstance 跳过 ctor 后 @:access 注入 numbericStepper/
 * confirmButton/_form（裸 Sprite + 手工 TextField 子件——_form.income
 * 是原版 WarehouseForm 素材的时间轴具名件，eval 里以裸 TextField
 * addChild 复刻同名读取面）+ win._data 直写存储位（绕过 set_data→
 * setData 素材面）。UIEvent(TEXT_CHANGE) 直派。发帖观测
 * RecordingRequest，关窗观测 captureViewControl 的 WindowEvent.CLOSE
 * 记录。MainData.sPrice setup 显式锚、teardown 归位 true
 * （MainData.hx:103 初值）。
 */
@:access(mc.view.main.window.warehouse.SellCropWindow)
@:access(mc.view.common.BaseWindow)
class SellCropWindowTest {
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

	// 装配测试窗：注入 stepper/confirmButton/_form（MovieClip——原版
	// WarehouseForm 素材是 MovieClip，updateLockStatus 要 gotoAndStop）
	// 并直写 data 存储位
	function makeWindow(data:Dynamic):SellCropWindow {
		var win:SellCropWindow = cast Type.createEmptyInstance(SellCropWindow);
		win.numbericStepper = new NumbericStepper();
		win.confirmButton = new LipiButton();
		var form = new MovieClip();
		var income = new TextField();
		income.name = "income";
		form.addChild(income);
		// 时间轴具名子件的读取通道：As3.childOf 先 Reflect.field 后
		// getChildByName（As3.hx:84-97）——eval 空剪辑 addChild 后
		// getChildByName 可读回，与实现走同一条通道
		win._form = form;
		win._data = data;
		return win;
	}

	function setNum(win:SellCropWindow, n:Int):Void {
		win.numbericStepper.get_num = n;
	}

	function fireNumChange(win:SellCropWindow):Void {
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
	}

	function closeCount():Int {
		var n = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.CLOSE) n++;
		}
		return n;
	}

	// numChange 原价支（:109-111）：sprice 缺位时 income=price*get_num——
	// 12x5 → "60"（TextField.text 字符串化）
	public function test_numChange_plain_price_times_num() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5});
		setNum(win, 5);
		fireNumChange(win);
		Assert.equals("60", cast(shim.As3.childOf(win._form, "income"), TextField).text);
	}

	// numChange sprice 支（:105-107）：sprice=8 且 MainData.sPrice=true →
	// income=sprice*get_num 不半价——8x5 → "40"
	public function test_numChange_sprice_preferred_full_price() {
		MainData.sPrice = true;
		var win = makeWindow({cId: 1, type: "2", price: 12, sprice: 8, amount: 5});
		setNum(win, 5);
		fireNumChange(win);
		Assert.equals("40", cast(shim.As3.childOf(win._form, "income"), TextField).text);
	}

	// numChange sprice 假值回落（:105 Boolean(data["sprice"])——sprice=0
	// 是假）：sPrice=true 但 sprice 0 → 回 price 支 12x5 → "60"
	public function test_numChange_sprice_zero_falls_back() {
		MainData.sPrice = true;
		var win = makeWindow({cId: 1, type: "2", price: 12, sprice: 0, amount: 5});
		setNum(win, 5);
		fireNumChange(win);
		Assert.equals("60", cast(shim.As3.childOf(win._form, "income"), TextField).text);
	}

	// numChange sPrice 静态门（:105 MainData.sPrice==true 是合取项）：
	// sPrice=false 时即使 sprice 在也走 price 支——12x5 → "60"
	public function test_numChange_sPrice_off_ignores_sprice() {
		var win = makeWindow({cId: 1, type: "2", price: 12, sprice: 8, amount: 5});
		setNum(win, 5);
		fireNumChange(win);
		Assert.equals("60", cast(shim.As3.childOf(win._form, "income"), TextField).text);
	}

	// confirmButtonClick 普通产品支（:82-84）：type "2" → sale(cId,num)
	// ——发帖 cgi_sale_product {cId:1,num:5}（MainCommand.as:844-855）
	public function test_confirm_posts_sale_for_crop() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5});
		setNum(win, 5);
		win.confirmButtonClick();
		Assert.equals("cgi_sale_product", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "cId"));
		Assert.equals(5, Reflect.field(env.rec.postedValue, "num"));
	}

	// confirmButtonClick 材料支（:78-80）：type=="11"（字符串）→
	// saleMaterial——发帖 repertory&act=sale 且键名是 **number** 不是 num
	// （MainCommand.as:1728-1732）
	public function test_confirm_posts_saleMaterial_for_type11() {
		var win = makeWindow({cId: 3001, type: "11", price: 50, amount: 3});
		setNum(win, 3);
		win.confirmButtonClick();
		Assert.isTrue(env.rec.postedUrl.indexOf("repertory&act=sale") >= 0);
		Assert.equals(3001, Reflect.field(env.rec.postedValue, "cId"));
		Assert.equals(3, Reflect.field(env.rec.postedValue, "number"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "num"));
	}

	// confirmButtonClick 恒派 CLOSE（:86-88）：发帖之后 WindowEvent.CLOSE
	// 落 ViewControl——win 载荷是本窗
	// changed for #90 write-tests 修正（implement round 1 驳回点——
	// Assert.same 深递归伪证）：same 深比较会递归进 openfl 显示对象内脏
	// （numbericStepper.rightButton.__iterators[addedToStage][0] 的
	// DispatchIterator 结构态比对恒 mismatch——#89 review 驳回同款形态，
	// PreviewBackWindowTest.hx:30 先例）。改引用相等 `==`——eval 堆对象
	// 引用语义稳定（ probe 实证 a==a true），所钉即「CLOSE 携带的 window
	// 就是本实例」的同一性
	public function test_confirm_dispatches_close() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5});
		win.confirmButtonClick();
		Assert.equals(1, closeCount());
		Assert.isTrue(win == env.windowEvents[0].win);
	}

	// keyEnter 非锁放行至确认（:287-289）：lock/isLock 双假 → 发帖 +
	// CLOSE 各一
	public function test_keyEnter_unlocked_confirms() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5});
		setNum(win, 5);
		win.keyEnter();
		Assert.equals("cgi_sale_product", env.rec.postedUrl);
		Assert.equals(1, closeCount());
	}

	// keyEnter lock 门（:287 `!data["lock"]` 合取）：lock 真 → 不发帖
	// 不派 CLOSE
	public function test_keyEnter_lock_blocks() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5, lock: 1});
		win.keyEnter();
		Assert.equals(0, env.rec.postCount);
		Assert.equals(0, closeCount());
	}

	// keyEnter isLock 门（:287 `!data["isLock"]` 合取）：isLock 真 →
	// 同样全堵
	public function test_keyEnter_isLock_blocks() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5, isLock: 1});
		win.keyEnter();
		Assert.equals(0, env.rec.postCount);
		Assert.equals(0, closeCount());
	}

	// updateLockStatus 帧切换（:241 gotoAndStop(lock||isLock?"lock":
	// "unlock")）：eval 空剪辑无帧标签——gotoAndStop 不掷也无观测态
	// （probe 实证：label-less 剪辑跳帧恒 no-op，currentLabel 恒 null），
	// 帧面正确性归 CI 画面比对门禁；write-tests 钉的是调用不掷 +
	// 三分支（lock 真/isLock 真/双假）都能过 _form 访问面不炸
	public function test_updateLockStatus_frame_call_survives() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5, lock: 1});
		win.updateLockStatus();
		Reflect.setField(win._data, "lock", 0);
		Reflect.setField(win._data, "isLock", 1);
		win.updateLockStatus();
		Reflect.setField(win._data, "isLock", 0);
		win.updateLockStatus();
		Assert.isTrue(win.confirmButton.enable);
	}

	// updateLockStatus 锁态四件（:244-247）：enable/mouseEnabled/
	// mouseChildren/useHandCursor 全 false
	public function test_updateLockStatus_locked_disables_button_fourfold() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5, lock: 1});
		win.updateLockStatus();
		Assert.isFalse(win.confirmButton.enable);
		Assert.isFalse(win.confirmButton.mouseEnabled);
		Assert.isFalse(win.confirmButton.mouseChildren);
		Assert.isFalse(win.confirmButton.useHandCursor);
	}

	// updateLockStatus 解锁四件（:251-254）：全 true
	public function test_updateLockStatus_unlocked_enables_button_fourfold() {
		var win = makeWindow({cId: 1, type: "2", price: 12, amount: 5, lock: 1});
		win.updateLockStatus();
		// 翻转 data 后再刷——锁态四件 false 后回 true 的往返面
		Reflect.setField(win._data, "lock", 0);
		win.updateLockStatus();
		Assert.isTrue(win.confirmButton.enable);
		Assert.isTrue(win.confirmButton.mouseEnabled);
		Assert.isTrue(win.confirmButton.mouseChildren);
		Assert.isTrue(win.confirmButton.useHandCursor);
	}

	// onButtonClick 解锁支（:93-95）：target.name=="unlock_btn" →
	// unLockCrop——type "2" 时发帖 cgi_get_repertory {target:"unlock",
	// cId}（MainCommand.as:564-569）
	public function test_onButtonClick_unlock_posts_unlock_target() {
		var win = makeWindow({cId: "1", type: "2", price: 12, amount: 5});
		var btn = new Sprite();
		btn.name = "unlock_btn";
		var e = new MouseEvent(MouseEvent.CLICK);
		Reflect.setField(e, "target", btn);
		win.onButtonClick(e);
		Assert.isTrue(env.rec.postedUrl.indexOf("cgi_get_repertory") >= 0);
		Assert.equals("unlock", Reflect.field(env.rec.postedValue, "target"));
		Assert.equals("1", Reflect.field(env.rec.postedValue, "cId"));
	}

	// onButtonClick 加锁支（:96-99）：name=="lock_btn" → lockCrop——
	// {target:"lock"}
	public function test_onButtonClick_lock_posts_lock_target() {
		var win = makeWindow({cId: "1", type: "2", price: 12, amount: 5});
		var btn = new Sprite();
		btn.name = "lock_btn";
		var e = new MouseEvent(MouseEvent.CLICK);
		Reflect.setField(e, "target", btn);
		win.onButtonClick(e);
		Assert.isTrue(env.rec.postedUrl.indexOf("cgi_get_repertory") >= 0);
		Assert.equals("lock", Reflect.field(env.rec.postedValue, "target"));
	}

	// onButtonClick 材料锁拼接（MainCommand.as:555-562/:919-925）：
	// type=="11" 时走 cgi_farm_set_lock，crop 键是 cId+":2"（解锁）——
	// 拼串逐字
	public function test_onButtonClick_unlock_type11_crop_suffix() {
		var win = makeWindow({cId: "3001", type: "11", price: 50, amount: 3});
		var btn = new Sprite();
		btn.name = "unlock_btn";
		var e = new MouseEvent(MouseEvent.CLICK);
		Reflect.setField(e, "target", btn);
		win.onButtonClick(e);
		Assert.isTrue(env.rec.postedUrl.indexOf("cgi_farm_set_lock") >= 0);
		Assert.equals("3001:2", Reflect.field(env.rec.postedValue, "crop"));
	}

	// onButtonClick 材料加锁拼接（MainCommand.as:921）：crop 是 cId+":1"
	public function test_onButtonClick_lock_type11_crop_suffix() {
		var win = makeWindow({cId: "3001", type: "11", price: 50, amount: 3});
		var btn = new Sprite();
		btn.name = "lock_btn";
		var e = new MouseEvent(MouseEvent.CLICK);
		Reflect.setField(e, "target", btn);
		win.onButtonClick(e);
		Assert.equals("3001:1", Reflect.field(env.rec.postedValue, "crop"));
	}

	// getDataPrice 缺省直取（:233-236）：WeekendSaleHelper.avaliable
	// false（初值）→ param1.price
	public function test_getDataPrice_direct_price() {
		var win = makeWindow(null);
		Assert.floatEquals(99, win.getDataPrice({price: 99}));
	}
}
