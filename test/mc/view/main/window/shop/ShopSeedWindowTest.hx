package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import common.INI;
import mc.control.Command;
import mc.model.MData;
import mc.model.MainData;
import mc.view.main.window.shop.ErrorText;
import mc.view.main.window.shop.ShopSeedWindow;
import openfl.text.TextField;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopSeedWindow 纯逻辑（issue #89 write-tests，
 * 对 stub 失败）：幼仔购买窗的购买数推算、价格合成与买入派单。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopSeedWindow.as
 * —— initBuyNumber :550-721（limitSales 早退 get_num=1（:556-559）；
 * 等级不足 → "对不起，您的等级不足。"+canNotBuy（:563-570）；price<=0 →
 * canNotBuy（:575-578）；loc5=min(MAX_SEEDS,floor(money/price))（:580）；
 * 窝位 loc6=getAnimalNum(house1,"窝")-animal1、棚 house2==0→0 否则
 * getAnimalNum(house2,"棚")-animal2（:582-595）；loc5<loc6 分支
 * buyTipText "当前金币最多可买"+loc5+"只"（:604）；loc5>=loc6 分支窝
 * "当前窝最多可住"+loc6+"只"/棚 "当前棚最多可住"+loc6+"只"（:653-660）；
 * loc5<1 → "您的金币不足"+canNotBuy（:684-689）；loc6<1 → 窝 loc7==0
 * "您的窝未开启"/否则 "您的窝已住满"，棚同构 +" _isFull=true"（:691-713））；
 * numChange :748-761（limitSales：VIP价 `int(0.8*qdprice)*num`元宝 + 原价
 * `qdprice*num`元宝（:753-754）；normal："<b>"+price*num+"</b>"（:758-759））；
 * isLimitSales :771-778（cType 存在且==6）；buySomeThing :835-849
 * （limitSales → LimitSaleCommand.verifyPrice(270000+cId+"-"+get_num+"-"
 * +cName, "1")；否则 buySeed(cId, get_num, _isFull)）；canNotBuy :294-300
 * （cropPrice.text="0"、stepper get_num=0、confirmButton.enable=false）；
 * getDataPrice :733-740（WeekendSaleHelper.avaliable false → param1[param2]）。
 *
 * 驱动说明：窗的 data setter 走 setData（素材装配面，write-tests stub 掷
 * not implemented）——测试绕过 setter，经 @:access 直写 BaseWindow 的
 * data 存储位与 numbericStepper/errorText/cropPrice/buyTipText/
 * directionText/confirmButton 私有件（eval 可构造，ProbeShop2 实证），
 * 再直接调被测私有方法。initBuyNumber 的 errorText.text 读写依赖
 * ErrorText 真身（素材 ErrorTips）——MaterialFakes 注入 ErrorTips 假面
 * （test/ErrorTips.hx：带 errorTxt/bg 子件的 MovieClip）。
 * GetCropID.getHouse 依赖 INI 动物表——fixture mc-ini.xml（鸡 1001 house
 * 窝、牛 1502 house 棚）。getAnimalNum 档位表 MainData.as:859-885：
 * house1/house2 是窝棚等级——1 级窝住 3 只（档表出处该函数体）。
 * 隔离：MaterialLib/命令单例，teardown 归位。
 */
@:access(mc.view.main.window.shop.ShopSeedWindow)
@:access(mc.view.common.BaseWindow)
class ShopSeedWindowTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		MaterialFakes.install();
		INI.getInstance().data = Xml.parse(FIXTURE);
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		MaterialFakes.reset();
	}

	// 装配测试窗：注入私有件（stepper/errorText/文本群/confirmButton）
	// 并直接写 data 存储位（绕过 set_data → setData 素材面）
	function makeWindow(data:Dynamic):ShopSeedWindow {
		var win = new ShopSeedWindow();
		win.numbericStepper = new NumbericStepper();
		win.errorText = new ErrorText();
		win.cropPrice = new TextField();
		win.buyTipText = new TextField();
		win.directionText = new TextField();
		win.confirmButton = new LipiButton();
		win._data = data;
		return win;
	}

	// isLimitSales（ShopSeedWindow.as:771-778）：cType 6 → true
	public function test_isLimitSales_ctype6_true() {
		var win = makeWindow({cId: "1107", cType: 6, qdprice: 10, cName: "x"});
		Assert.isTrue(win.isLimitSales());
	}

	// isLimitSales（:771-778）：cType 缺位/非 6 → false
	public function test_isLimitSales_normal_false() {
		var win = makeWindow({cId: "1001", price: 700});
		Assert.isFalse(win.isLimitSales());
	}

	// numChange 限时特卖（:748-755）：qdprice 10、num 3 → VIP价 int(0.8*10)*3
	// =8*3=24 元宝 + 原价 10*3=30 元宝。htmlText 逐字出处 :754
	public function test_numChange_limitSales_price_text() {
		var win = makeWindow({cId: "1107", cType: 6, qdprice: 10, cName: "x"});
		win.numbericStepper.get_num = 3;
		win.numChange();
		Assert.equals("<font color='#895313'>VIP价</font><b>" + 24 + "元宝</b> <font color='#895313'>原价</font><b>" + 30 + "元宝</b>",
			win.cropPrice.htmlText);
	}

	// numChange 常规（:757-759）：price 700、num 2 → "<b>1400</b>"
	public function test_numChange_normal_price_text() {
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.numbericStepper.get_num = 2;
		win.numChange();
		Assert.equals("<b>1400</b>", win.cropPrice.htmlText);
	}

	// initBuyNumber 限时特卖早退（:556-559）：get_num 置 1 即返—— money
	// 不足也不走 canNotBuy（confirmButton.enable 不被置 false）
	public function test_initBuyNumber_limitSales_early_return() {
		var win = makeWindow({cId: "1107", cType: 6, qdprice: 10, cName: "x", price: 0});
		win.numbericStepper.get_num = 5;
		win.confirmButton.enable = true;
		win.initBuyNumber();
		Assert.equals(1, win.numbericStepper.get_num);
		Assert.isTrue(win.confirmButton.enable);
	}

	// initBuyNumber 等级不足（:563-570）：host.exp 200 → 等级 1（expToGrade
	// sqrt((200+25)/100)-0.5=1.0，MainData.as:893-895）；cLevel 5 →
	// errorText "对不起，您的等级不足。" + canNotBuy（enable false、get_num 0）
	public function test_initBuyNumber_level_insufficient() {
		var win = makeWindow({cId: "1001", price: 700, cLevel: 5});
		win.numbericStepper.get_num = 3;
		win.confirmButton.enable = true;
		win.initBuyNumber();
		Assert.equals("对不起，您的等级不足。", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals(0, win.numbericStepper.get_num);
	}

	// initBuyNumber 金币足且窝有余位、loc5<loc6（:598-626）：money 5000、
	// price 700 → floor(5000/700)=7；窝 1 级住 3 只（MainData.getAnimalNum
	// 档表）、animal1 0 → loc6=3；loc5=7 >= loc6=3 → 走 else 分支（loc5>=loc6）
	// ——get_num=3、buyTipText "当前窝最多可住3只"
	public function test_initBuyNumber_house_capacity_caps() {
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals(3, win.numbericStepper.get_num);
		Assert.equals(3, win.numbericStepper.max_num);
		Assert.equals("当前窝最多可住3只", win.buyTipText.text);
		Assert.isTrue(win.confirmButton.enable);
	}

	// initBuyNumber 金币瓶颈 loc5<loc6（:600-626）：money 1000、price 700 →
	// floor(1000/700)=1；窝余位 3 → loc5=1 < loc6=3：get_num=1、
	// buyTipText "当前金币最多可买1只"
	public function test_initBuyNumber_money_caps() {
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "1000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals(1, win.numbericStepper.get_num);
		Assert.equals("当前金币最多可买1只", win.buyTipText.text);
	}

	// initBuyNumber 金币不足（:684-689）：money 100 < price 700 → loc5=0 →
	// "您的金币不足" + canNotBuy
	public function test_initBuyNumber_money_insufficient() {
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "100", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals("您的金币不足", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
	}

	// initBuyNumber 窝已住满（:691-713）：animal1=3 住满 1 级窝（3 只档）→
	// loc6=0、loc7=3≠0 → "您的窝已住满" + _isFull=true
	public function test_initBuyNumber_wo_full() {
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 3, "animal2": 0, "animalFood": 0
		};
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals("您的窝已住满", win.errorText.text);
		Assert.isTrue(win._isFull);
	}

	// initBuyNumber 窝未开启（:695-697）：house1=0 → getAnimalNum(0,"窝")=0
	// （档表无 0 级）→ loc7=0 → "您的窝未开启"
	public function test_initBuyNumber_wo_not_open() {
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 0, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals("您的窝未开启", win.errorText.text);
		Assert.isTrue(win._isFull);
	}

	// initBuyNumber 棚已住满（:704-711）：牛 1502 house 棚；animal2 住满
	// 1 级棚（棚 1 级档位 getAnimalNum(1,"棚")——MainData 档表）→
	// "您的棚已住满"
	public function test_initBuyNumber_peng_full() {
		var md = MData.getInstance().mainData;
		var cap = Std.int(md.getAnimalNum(1, "棚"));
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": cap, "animalFood": 0
		};
		var win = makeWindow({cId: "1502", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals("您的棚已住满", win.errorText.text);
		Assert.isTrue(win._isFull);
	}

	// initBuyNumber 棚未开启（:587-589/:704-706）：house2=0 → loc6=0、
	// loc7=0 → "您的棚未开启"
	public function test_initBuyNumber_peng_not_open() {
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 0, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		var win = makeWindow({cId: "1502", price: 700, cLevel: 1});
		win.initBuyNumber();
		Assert.equals("您的棚未开启", win.errorText.text);
		Assert.isTrue(win._isFull);
	}

	// initBuyNumber price<=0（:575-578）：price 0 → canNotBuy——cropPrice
	// "0"、enable false、get_num 0
	public function test_initBuyNumber_zero_price_cannot_buy() {
		var win = makeWindow({cId: "1001", price: 0, cLevel: 1});
		win.numbericStepper.get_num = 2;
		win.confirmButton.enable = true;
		win.initBuyNumber();
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals(0, win.numbericStepper.get_num);
		Assert.equals("0", win.cropPrice.text);
	}

	// canNotBuy（:294-300）：cropPrice.text="0"、get_num=0、enable=false
	public function test_canNotBuy_disables() {
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		win.numbericStepper.get_num = 4;
		win.confirmButton.enable = true;
		win.canNotBuy();
		Assert.equals("0", win.cropPrice.text);
		Assert.equals(0, win.numbericStepper.get_num);
		Assert.isFalse(win.confirmButton.enable);
	}

	// buySomeThing 常规（:845-848）：buySeed(cId, get_num, _isFull) →
	// cgi_buy_animal 三键（MainCommand.as 队形——cId/number/isFull，
	// 见 src/mc/control/MainCommand.hx:379-385）。cId 1001、num 2、
	// _isFull false
	public function test_buySomeThing_normal_posts_cgi_buy_animal() {
		var win = makeWindow({cId: 1001, price: 700, cLevel: 1});
		win.numbericStepper.get_num = 2;
		win.buySomeThing();
		Assert.equals(1, env.rec.postCount);
		Assert.equals("cgi_buy_animal", env.rec.postedUrl);
		Assert.equals(1001, Reflect.field(env.rec.postedValue, "cId"));
		Assert.equals(2, Reflect.field(env.rec.postedValue, "number"));
		Assert.isFalse(Reflect.field(env.rec.postedValue, "isFull"));
	}

	// buySomeThing 限时特卖（:839-844）：LimitSaleCommand.verifyPrice
	// 通道——getCommand() 是 activities stub（掷 not implemented）：
	// 本用例钉「走限时分支」即抛 stub 错（证明没走 buySeed 通道——
	// cgi_buy_animal 零发帖）。implement 充真身后改钉 verifyPrice 的
	// payitem 拼装（270000+cId+"-"+num+"-"+cName）
	public function test_buySomeThing_limitSales_goes_limitsale_channel() {
		var win = makeWindow({cId: 1107, cType: 6, qdprice: 10, cName: "麒麟"});
		win.numbericStepper.get_num = 1;
		var threw = false;
		try {
			win.buySomeThing();
		} catch (e:Dynamic) {
			threw = true;
		}
		Assert.isTrue(threw);
		Assert.equals(0, env.rec.postCount);
	}

	// getDataPrice（:733-740）：WeekendSaleHelper.avaliable 缺省 false →
	// 直取 param1[param2]
	public function test_getDataPrice_direct_field() {
		var win = makeWindow({cId: "1001", price: 700, cLevel: 1});
		Assert.equals(350, win.getDataPrice({productprice: 350}));
		Assert.equals(99, win.getDataPrice({price: 99}, "price"));
	}
}
