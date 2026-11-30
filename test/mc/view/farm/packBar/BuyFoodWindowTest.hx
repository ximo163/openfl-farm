package mc.view.farm.packBar;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.UIEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.packBar.BuyFoodWindow;
import mc.view.main.window.shop.ErrorText;
import openfl.text.TextField;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.packBar.BuyFoodWindow 纯逻辑（issue #92 write-tests，
 * 对 stub 失败）：高价买牧草窗的 floor(money/60) 封顶/60 倍价串/
 * 金币不足提示/半价串/确认的 addFood(num,2) 类型位。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/BuyFoodWindow.as
 * —— numChange :84-103（price2.htmlText 拼装——**「购买共需:」无空格
 *   （init 里的初始串「购买共需: 」有空格——同字面差异原版如此）**；
 *   get_num*60 > Number(host.money) → errorText.text「对不起，您的金
 *   币不足」，否则空；**`if(errorText.visible)` → 确认键 enable=false
 *   ——visible 在 numChange 里从不置真（init 置假），原版 quirks：
 *   金币不足时确认键实际不会被本链禁用** :97-102；尾段 setHalfMoney）；
 * —— setHalfMoney :232-235（「VIP半价特惠 」+「金币" + get_num*60/2
 *   + "  」——半价串两空格收尾）；
 * —— setData :212-231（_loc3_=floor(money/60)>1?floor:1 保底 1；
 *   max_num=min(MAX_FOOD,_loc3_)、get_num=10<_loc3_?10:_loc3_、
 *   min_num=1；alertText「请选择给【"+userName+"】购买牧草的数量」经
 *   formatString）；
 * —— confirmButtonClick :195-201（enable 真 → 先 WControl.close(this)
 *   后 farmCommand.addFood(get_num, 2)——type 2 是高价购买通道位，
 *   发帖 cgi_feed_food {foodnum,type:2}）。
 *
 * 驱动说明：ctor 素材装配（stub 期掷）——Type.createEmptyInstance
 * 跳过 ctor + 控件真身注入（同 SelectWindowTest 手法，ErrorTips 锚）。
 * host.money 注入；me 极性不必——addFood 的 me 分流已在 PackBarTest
 * selectMuCao 覆盖，本条只钉 type==2 与 foodnum==get_num。numChange
 * 经 UIEvent 直派。
 */
@:access(mc.view.farm.packBar.BuyFoodWindow)
class BuyFoodWindowTest {
	static var anchorErrorTips:Class<Dynamic> = ErrorTips;

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		MaterialFakes.install();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		var md = MData.getInstance().mainData;
		md.host = null;
		md.currentUser = null;
		MaterialFakes.reset();
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeWindow(money:String):BuyFoodWindow {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", money: money, userName: "主人"};
		md.currentUser = {uId: "100", uin: 1, userName: "主人"};
		var win:BuyFoodWindow = cast Type.createEmptyInstance(BuyFoodWindow);
		win.confirmButton = new LipiButton();
		win.cancelButton = new LipiButton();
		win.buyButton = new LipiButton();
		win.numbericStepper = new NumbericStepper();
		win.errorText = new ErrorText();
		win.alertText = new TextField();
		win.price2 = new TextField();
		win.halfMoneyText = new TextField();
		return win;
	}

	// setData 封顶（:217-221——floor(3000/60)=50 → max 50、get 10、
	// min 1）
	public function test_setData_caps_by_money() {
		var win = makeWindow("3000");
		win.data = {};
		Assert.equals(50, win.numbericStepper.max_num);
		Assert.equals(10, win.numbericStepper.get_num);
		Assert.equals(1, win.numbericStepper.min_num);
	}

	// setData 保底 1（:218——floor(money/60) 不足 1 → _loc3_=1：money
	// 30 → max 1、get 1）
	public function test_setData_min_floor_one() {
		var win = makeWindow("30");
		win.data = {};
		Assert.equals(1, win.numbericStepper.max_num);
		Assert.equals(1, win.numbericStepper.get_num);
	}

	// setData 大额受 MAX_FOOD 封顶（:219——floor(90000/60)=1500 > 1000
	// → max 1000、get 10）
	public function test_setData_capped_by_max_food() {
		var win = makeWindow("90000");
		win.data = {};
		Assert.equals(Std.int(MainData.MAX_FOOD), win.numbericStepper.max_num);
		Assert.equals(10, win.numbericStepper.get_num);
	}

	// numChange 价串无空格（:86——「购买共需:」后紧跟 <font>；get_num
	// 10 → 金币600）
	public function test_numChange_price_string_no_space() {
		var win = makeWindow("3000");
		win.data = {};
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("<font color='#cc3300'>购买共需:</font><font color='#047d20'><b>金币600</b></font>", win.price2.htmlText);
	}

	// numChange 金币不足提示（:88-95——get_num*60 > money：10*60=600 >
	// 500 → 提示；600<=600 清空）
	public function test_numChange_money_insufficient_text() {
		var win = makeWindow("500");
		win.data = {};
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("对不起，您的金币不足", win.errorText.text);
		var win2 = makeWindow("600");
		win2.data = {};
		win2.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("", win2.errorText.text);
	}

	// numChange visible 门 quirks（:97-102——errorText.visible 在
	// numChange 恒假（init 置假、本链不置真），故确认键不被禁用——
	// 即使金币不足）
	public function test_numChange_confirm_never_disabled_quirk() {
		var win = makeWindow("500");
		win.data = {};
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.isTrue(win.confirmButton.enable);
	}

	// numChange 半价串（:103/:232-235——get_num 10 → 金币300 两空格
	// 收尾）
	public function test_numChange_half_money_string() {
		var win = makeWindow("3000");
		win.data = {};
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("<font color='#cc3300'>VIP半价特惠 </font><font color='#047d20'><b>金币300  </b></font>", win.halfMoneyText.htmlText);
	}

	// confirmButtonClick 发帖链（:195-201——先关窗后 addFood(get_num,
	// 2)：foodnum==get_num、type==2）
	public function test_confirmButtonClick_posts_type2() {
		var win = makeWindow("3000");
		win.data = {};
		win.confirmButtonClick(null);
		var closes = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.CLOSE && e.win == win) closes++;
		}
		Assert.equals(1, closes);
		Assert.equals("cgi_feed_food", env.rec.postedUrl);
		Assert.equals(10, env.rec.postedValue.foodnum);
		Assert.equals(2, env.rec.postedValue.type);
	}
}
