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
 *   币不足」否则空；**`if(errorText.visible)` → 居中重算 + 确认键
 *   enable=false :96-99——ErrorText.set_text 非空置 visible=true
 *   （ErrorText.as:57-63），金币不足时确认键真的会被禁**；触发面：
 *   setData :220-222 已把 get_num 夹进 min(10, max(1, floor(money/
 *   60)))，floor(money/60)*60 ≤ money 恒成立 → 唯一走「不足」支的是
 *   money < 60（保底 1 → 1*60 > money）；尾段 setHalfMoney）；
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
 * 跳过 ctor（连字段初始化器也跳，eval 实证）+ 控件真身注入（同
 * SelectWindowTest 手法，ErrorTips 锚）+ _width/_confirmEnable 两个
 * ctor 直存位注入（numChange :96-99 的 visible 支要读 `this.width`
 * 居中、setData 尾段 :227-229 把 confirmEnable 落 confirmButton——
 * 缺注入实现后一处抛一处把确认键闸 :197 恒关死）。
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
		// createEmptyInstance 连字段初始化器一起跳过（eval 实证 `= true`
		// 初始化器读出 null），补 ctor 直存位（BuyFoodWindow.as:55/:62）：
		// _width——numChange :96-99 visible 支 `(this.width - …)/2` 读
		// null 抛；_confirmEnable——setData 尾段 :227-229
		// `confirmButton.enable = this.confirmEnable` 写入 null 会把
		// confirmButtonClick :197 的 `enable == true` 闸恒关死
		Reflect.setField(win, "_width", 376.0);
		Reflect.setField(win, "_confirmEnable", true);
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

	// numChange 金币不足提示（:88-95——get_num*60 > money）。触发面只有
	// money < 60：setData :220-222 先把 get_num 夹进 min(10, max(1,
	// floor(money/60)))，而 floor(money/60)*60 ≤ money 恒成立——money 500
	// 时 get_num=8 → 480 ≤ 500 走不到这支（NumbericStepper 实测）；
	// money 50 → 保底 1 → get_num=1 → 1*60=60 > 50 → 提示；money 600 →
	// get_num=10 → 600 ≤ 600 → 清空
	public function test_numChange_money_insufficient_text() {
		var win = makeWindow("50");
		win.data = {};
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("对不起，您的金币不足", win.errorText.text);
		var win2 = makeWindow("600");
		win2.data = {};
		win2.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.equals("", win2.errorText.text);
	}

	// numChange 确认键闸（:96-99——金币不足：errorText.text 非空 →
	// ErrorText.set_text 副作用置 visible=true（ErrorText.as:57-63，
	// init :120 置假救不了——set_text 每次重写）→ `if(errorText.visible)`
	// 成立 → confirmButton.enable=false；足额：text="" → visible=false
	// → 闸跳过 → enable 保持 setData 尾段 :227-229 写入的
	// confirmEnable（true））
	public function test_numChange_insufficient_money_disables_confirm() {
		var win = makeWindow("50");
		win.data = {};
		win.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.isFalse(win.confirmButton.enable);
		var win2 = makeWindow("600");
		win2.data = {};
		win2.numChange(new UIEvent(UIEvent.TEXT_CHANGE));
		Assert.isTrue(win2.confirmButton.enable);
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
