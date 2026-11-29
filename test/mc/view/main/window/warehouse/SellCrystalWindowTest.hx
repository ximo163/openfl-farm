package mc.view.main.window.warehouse;

import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.UIEvent;
import mc.view.main.window.warehouse.SellCrystalWindow;
import openfl.display.MovieClip;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.SellCrystalWindow 纯逻辑（issue #90
 * write-tests，对 stub 失败）：水晶卖出窗的全价收入公式、WildCommand
 * 派单线与无锁判 keyEnter——**与 SellCropWindow/SellCubWindow 两族的
 * 三处原版差异是核心钉点**。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCrystalWindow.as
 * —— numChange :67-70（income.text=**data["price"]\*get_num**——无半价
 * 无 sprice 分支无 MainData.sPrice 门——水晶是野生动物掉落材料，定价
 * 与农牧产品/幼仔两族无关）。
 * —— confirmButtonClick :175-181（**WildCommand.getInstance()
 * .saleCrystal(cId,get_num)**——非 mainCommand.sale/saleMaterial——
 * 野生动物独立命令线；发帖形 INI.getPostUrl()+"cgi_farm_sell_crystal"
 * {id,num}（WildCommand.as:64-70——键名 **id**）；派 WindowEvent.CLOSE）。
 * —— keyEnter :49-52（**无条件** confirmButtonClick()——无 lock/isLock
 * 判：水晶没有锁概念，与两族锁态门相异——data 带 lock 也照样确认）。
 *
 * 驱动说明：同 SellCropWindowTest——Type.createEmptyInstance + @:access
 * 注入 stepper/_form（MovieClip + income 具名子件）+ win._data 直写。
 * 发帖观测 RecordingRequest——WildCommand 充真身后 saleCrystal 走
 * FRequest.postRequest 同栈（WildCommand 本体是跨子系统 stub，但其
 * saleCrystal 只需落到 HTTPRequest 记录面）。INI.getPostUrl 在 eval
 * 无配置时返空串/缺省前缀——断言用 indexOf("cgi_farm_sell_crystal")
 * 匹配尾部。
 */
@:access(mc.view.main.window.warehouse.SellCrystalWindow)
@:access(mc.view.common.BaseWindow)
class SellCrystalWindowTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeWindow(data:Dynamic):SellCrystalWindow {
		var win:SellCrystalWindow = cast Type.createEmptyInstance(SellCrystalWindow);
		win.numbericStepper = new NumbericStepper();
		var form = new MovieClip();
		var income = new TextField();
		income.name = "income";
		form.addChild(income);
		win._form = form;
		win._data = data;
		return win;
	}

	function incomeText(win:SellCrystalWindow):TextField {
		return cast shim.As3.childOf(win._form, "income");
	}

	function closeCount():Int {
		var n = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.CLOSE) n++;
		}
		return n;
	}

	// numChange 全价直乘（:68）：price 80x3 → "240"——无半价（幼仔族
	// 会是 120）、无 sprice 支
	public function test_numChange_full_price_no_half() {
		var win = makeWindow({cId: 5001, price: 80, amount: 3});
		win.numbericStepper.get_num = 3;
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("240", incomeText(win).text);
	}

	// numChange 奇价不截（:68——无 int()/2 段）：price 25x3 → "75"
	// ——幼仔族同参数会得 int(12.5)x3=36
	public function test_numChange_odd_price_no_truncate() {
		var win = makeWindow({cId: 5001, price: 25, amount: 3});
		win.numbericStepper.get_num = 3;
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("75", incomeText(win).text);
	}

	// confirmButtonClick 派单形（:176——WildCommand.saleCrystal 发帖
	// cgi_farm_sell_crystal {id,num}，WildCommand.as:64-70）：键名 id
	// 非 cId；紧接 CLOSE（:178-180）
	public function test_confirm_posts_sell_crystal_and_closes() {
		var win = makeWindow({cId: 5001, price: 80, amount: 3});
		win.numbericStepper.get_num = 3;
		win.confirmButtonClick();
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_farm_sell_crystal") >= 0);
		Assert.equals(5001, Reflect.field(env.rec.postedValue, "id"));
		Assert.equals(3, Reflect.field(env.rec.postedValue, "num"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "cId"));
		Assert.equals(1, closeCount());
	}

	// keyEnter 无锁判（:50-51——无条件 confirmButtonClick）：data 带
	// lock 也照样发帖关窗——与 SellCropWindow 锁态门的原版差异
	public function test_keyEnter_ignores_lock() {
		var win = makeWindow({cId: 5001, price: 80, amount: 3, lock: 1});
		win.numbericStepper.get_num = 3;
		win.keyEnter();
		Assert.isTrue(env.rec.postCount > 0);
		Assert.equals(1, closeCount());
	}

	// keyEnter 基本放行（:50-51）：无锁 data 同样确认
	public function test_keyEnter_confirms_unconditionally() {
		var win = makeWindow({cId: 5001, price: 80, amount: 3});
		win.numbericStepper.get_num = 3;
		win.keyEnter();
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_farm_sell_crystal") >= 0);
	}
}
