package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.qzone.qui.controls.RadioButton;
import com.qzone.qui.makers.RadioGroup;
import common.INI;
import mc.control.Command;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.ConfirmWindow;
import mc.view.main.window.shop.ErrorText;
import mc.view.main.window.shop.ShopTinWindow;
import openfl.text.TextField;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopTinWindow 纯逻辑（issue #89 write-tests，
 * 对 stub 失败）：道具/罐头/看守员购买窗的明细文本、财付通折价、元宝
 * 确认文本与 setprice 电台派单。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopTinWindow.as
 * —— formatDetailText :766-836（param1<=0→1；p!=0 金币行 `"<p>金币价：
 * <font size=\"12\" color=\"#FF6600\"><b>"+p*num+"</b></font>&nbsp;<font
 * color=\"#CC3300\">金币</font></p>"`，parseInt(host.money)<p*num →
 * errorText "您的金币不足"+qdBuyButton.enable=false，否则清/放；p==0 元宝
 * 普通 qd*num、VIP y*num、节省 (qd-y)*num 三行模板；t 7/10+appid353/106/
 * 5/12 类型行；tips/d 行；setprice 非空时整段重写为 特供看守员+说明 两行）；
 * getCftPrice :729-739（param1*0.88*0.1 → toFixed(3) → substr 去末位 →
 * Number → *param2 → toFixed(2)；22.722 触发 1.999536→"2.000" 进位，
 * 截成 "2.00"，与直接分位截断 1.99 不同）；
 * buildDogPriceText :599-621（按 radioGroupDog.selectedTarget 是
 * rbtnBuy1/2/3 取 setprice/ysetprice[0/1/2].money，两行 元宝价/特惠价）；
 * useQdBuy :643-712（tp==1 活动早退；qdBuyButton 禁退；p!=0 直购；否则
 * confirmWin text `您购买的物品需要支付&nbsp;<font size="12" color="#FF6600">
 * <b>`+int(get_num*loc3)+`</b></font>&nbsp;元宝，是否确定？<br/>`+`<br>`；
 * setprice 分支 loc3 只用档位 money、**不乘数量**）；
 * confirmWindowClick :252-304（p==0→userFB true；黄钻 loc3=int(y) 否则
 * int(qd)；setprice 电台 1/2/3→idx0/1/2、get_num=month、loc3=money（黄钻
 * ysetprice）；!userFB→buyTool(id,get_num,t,false,n,loc3,this)，否则
 * verifyQBRequest(id,t,true,n,loc3,this,get_num,appid)）；
 * cftBuyThing :229-245（verifyCFTRequest(id,n,t,get_num,appid)，
 * inGameBuyType="Item"，inGameBuyObject.itemType=t）。
 *
 * 命令层出处：TinItemCommand.hx verifyQBRequest（payitem=
 * type*10000+id+"-"+number+"-"+name 投 postUrl.@verifyRequest，fixture
 * mc-ini.xml 为 "shop_verify"）、buyTool t==106→cgi_buy_guard；
 * MainCommand.hx verifyCFTRequest 同 payitem 三段式。
 *
 * 驱动说明：同 ShopSeedWindowTest——绕过 set_data 素材面，经 @:access 注入
 * numbericStepper/errorText/qdBuyButton/cftBuybutton/rbtnBuy1-3/
 * radioGroupDog/contentText 私有件并直写 BaseWindow data 存储位。
 * MaterialFakes+ErrorTips 静态锚供 ErrorText 构造。tp==1 的
 * MissionActivityHelper 分支不写用例：activities 模块永久 stub，「抛错」
 * 在 stub/充真身两阶段不可区分（ShopSeedWindowTest 同决策）。
 */
@:access(mc.view.main.window.shop.ShopTinWindow)
@:access(mc.view.common.BaseWindow)
@:access(mc.control.TinItemCommand)
class ShopTinWindowTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	// ErrorTips 模块锚（MaterialFakes 锚表不含——见 ShopSeedWindowTest 同注）
	static var anchorErrorTips:Class<Dynamic> = ErrorTips;

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		MaterialFakes.install();
		INI.getInstance().data = Xml.parse(FIXTURE);
		MainData.inGameBuyType = "";
		MainData.inGameBuyObject = {};
		MData.getInstance().mainData.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0, "FB": 100,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		MaterialFakes.reset();
		MainData.inGameBuyType = "";
		MainData.inGameBuyObject = {};
	}

	function hostWith(extra:Dynamic):Void {
		var base:Dynamic = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0, "FB": 100,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		for (k in Reflect.fields(extra)) {
			Reflect.setField(base, k, Reflect.field(extra, k));
		}
		MData.getInstance().mainData.host = base;
	}

	function makeWindow(data:Dynamic):ShopTinWindow {
		var win = new ShopTinWindow();
		win.numbericStepper = new NumbericStepper();
		win.errorText = new ErrorText();
		win.qdBuyButton = new LipiButton();
		win.cftBuybutton = new LipiButton();
		win.contentText = new TextField();
		win.rbtnBuy1 = new RadioButton("1个月");
		win.rbtnBuy2 = new RadioButton("3个月");
		win.rbtnBuy3 = new RadioButton("6个月");
		win.radioGroupDog = new RadioGroup();
		win.radioGroupDog.addTarget(win.rbtnBuy1);
		win.radioGroupDog.addTarget(win.rbtnBuy2);
		win.radioGroupDog.addTarget(win.rbtnBuy3);
		win._data = data;
		return win;
	}

	function selectRadio(win:ShopTinWindow, idx:Int):Void {
		var target = idx == 0 ? win.rbtnBuy1 : idx == 1 ? win.rbtnBuy2 : win.rbtnBuy3;
		win.radioGroupDog.selectedTarget = target;
	}

	function tinPostValue():Dynamic {
		return Command.getInstance().tinCommand._postValue;
	}

	// formatDetailText null/数量下限（:768-775）：data null→""；param1<=0
	// 先归 1，所以金币 100*1=100
	public function test_formatDetailText_null_and_num_floor() {
		var win = makeWindow(null);
		Assert.equals("", win.formatDetailText(2));
		win._data = {id: 60, t: 106, p: 100, qd: 0, y: 0, n: "看守", d: "说明", appid: 358};
		var got = win.formatDetailText(0);
		Assert.isTrue(got.indexOf("<b>100</b>") != -1);
	}

	// formatDetailText 金币不足门禁（:777-793）：money 90 < p100*num1 →
	// errorText "您的金币不足"、qdBuyButton 禁、可见
	public function test_formatDetailText_gold_insufficient_gate() {
		hostWith({"money": "90"});
		var win = makeWindow({id: 60, t: 106, p: 100, qd: 0, y: 0, n: "看守", d: "说明", appid: 358});
		win.qdBuyButton.enable = true;
		var got = win.formatDetailText(1);
		Assert.equals("<p>金币价：<font size=\"12\" color=\"#FF6600\"><b>100</b></font>&nbsp;<font color=\"#CC3300\">金币</font></p><p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：看守员</textformat></p><p><textformat blockindent=\"47\" indent=\"-39\" leading=\"-1\">说&nbsp;明：说明</textformat></p>", got);
		Assert.equals("您的金币不足", win.errorText.text);
		Assert.isFalse(win.qdBuyButton.enable);
		Assert.isTrue(win.errorText.visible);
	}

	// formatDetailText 金币充足门禁（:784-792）：money 5000 >= 100*2 →
	// 清文案、放钮、隐藏 errorText
	public function test_formatDetailText_gold_sufficient_gate() {
		var win = makeWindow({id: 60, t: 106, p: 100, qd: 0, y: 0, n: "看守", d: "说明", appid: 358});
		win.qdBuyButton.enable = false;
		win.formatDetailText(2);
		Assert.equals("", win.errorText.text);
		Assert.isTrue(win.qdBuyButton.enable);
		Assert.isFalse(win.errorText.visible);
	}

	// formatDetailText 元宝三行模板（:795-800）：qd8/y5/num3 → 普通24、
	// VIP15、节省9；t7 追加罐头类型行，tips/d 逐字
	public function test_formatDetailText_fb_template_and_type_lines() {
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "恢复", tips: "每日限购", appid: 358});
		var got = win.formatDetailText(3);
		var expected = "<p><textformat indent=\"2\">元宝价</textformat>：普通&nbsp;<font size=\"12\" color=\"#FF6600\"><b>24</b></font>&nbsp;元宝</p>"
			+ "<p><textformat leading=\"1\">特惠价：VIP&nbsp;<font size=\"12\" color=\"#FF6600\"><b>15</b></font>&nbsp;元宝&nbsp;(节省 <font size=\"12\" color=\"#FF6600\"><b>9</b></font>&nbsp;元宝)&nbsp;&nbsp;&nbsp;<a href=\"event:upgrade\"><font size=\"12\" color=\"#FF6600\"><u>成为VIP</u></font></a></textformat><br/>"
			+ "<textformat indent=\"48\"><font size=\"12\" color=\"#666666\"></font></textformat></p>"
			+ "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：罐头</textformat></p>"
			+ "<p><textformat blockindent=\"47\" indent=\"-39\" >提&nbsp;示：每日限购</textformat></p>"
			+ "<p><textformat blockindent=\"47\" indent=\"-39\" leading=\"-1\">说&nbsp;明：恢复</textformat></p>";
		Assert.equals(expected, got);
	}

	// formatDetailText 类型矩阵（:802-822）：t10+appid353 驱赶武器、t5 工资、
	// t12 科研沙漏；t10 但 appid 非353 不落武器行
	public function test_formatDetailText_type_matrix() {
		var win = makeWindow({id: 1, t: 10, p: 0, qd: 1, y: 1, n: "x", d: "d", appid: 353});
		Assert.isTrue(win.formatDetailText(1).indexOf("类&nbsp;型：驱赶武器") != -1);
		win._data = {id: 1, t: 10, p: 0, qd: 1, y: 1, n: "x", d: "d", appid: 358};
		Assert.isFalse(win.formatDetailText(1).indexOf("类&nbsp;型：驱赶武器") != -1);
		win._data = {id: 1, t: 5, p: 0, qd: 1, y: 1, n: "x", d: "d", appid: 358};
		Assert.isTrue(win.formatDetailText(1).indexOf("类&nbsp;型：工资") != -1);
		win._data = {id: 1, t: 12, p: 0, qd: 1, y: 1, n: "x", d: "d", appid: 358};
		Assert.isTrue(win.formatDetailText(1).indexOf("类&nbsp;型：科研沙漏") != -1);
	}

	// formatDetailText setprice 重写（:828-834）：普通/特惠/类型/tips 全部
	// 丢弃，只留 特供看守员+说明 两行
	public function test_formatDetailText_setprice_overrides_all_lines() {
		var win = makeWindow({
			id: 70, t: 106, p: 0, qd: 8, y: 5, n: "看守", d: "档位说明", tips: "不该出现", appid: 358,
			setprice: [{month: 1, money: 30}], ysetprice: [{month: 1, money: 20}]
		});
		Assert.equals("<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：特供看守员</textformat></p><p><textformat blockindent=\"47\" indent=\"-39\" leading=\"-1\">说&nbsp;明：档位说明</textformat></p>",
			win.formatDetailText(4));
	}

	// getCftPrice 普通折价（:729-739）：101*0.88*0.1=8.888 → toFixed3
	// "8.888" 截末位 "8.88" → *2 → 17.76
	public function test_getCftPrice_truncates_third_decimal() {
		var win = makeWindow({id: 1, t: 7, p: 0, qd: 8, y: 5, n: "x", d: "d"});
		Assert.floatEquals(17.76, win.getCftPrice(101, 2), 1e-9);
	}

	// getCftPrice toFixed3 进位再截（:729-739）：22.722*0.088=1.999536 →
	// toFixed(3)="2.000"（第三位进位到整数）→ 截末位 "2.00" → *2=4.00；
	// 直接分位地板会是 1.99*2=3.98，钉住原版怪异路径
	public function test_getCftPrice_rounding_carry_survives_truncation() {
		var win = makeWindow({id: 1, t: 7, p: 0, qd: 8, y: 5, n: "x", d: "d"});
		Assert.floatEquals(4.0, win.getCftPrice(22.722, 2), 1e-9);
	}

	// buildDogPriceText 电台档位（:599-621）：选 rbtnBuy2→idx1，普通80、
	// VIP60，两行逐字
	public function test_buildDogPriceText_selected_second_tier() {
		var win = makeWindow({
			id: 70, t: 106, p: 0, qd: 8, y: 5, n: "看守", d: "d",
			setprice: [{month: 1, money: 30}, {month: 3, money: 80}, {month: 6, money: 150}],
			ysetprice: [{month: 1, money: 20}, {month: 3, money: 60}, {month: 6, money: 110}]
		});
		selectRadio(win, 1);
		Assert.equals("<textformat indent=\"2\">元宝价</textformat>：普通 <font size=\"11\" color=\"#0099FF\"><b>80</b></font> <font color=\"#003366\">元宝</font><br>特惠价：VIP <font size=\"11\" color=\"#FF6600\"><b>60</b></font> <font color=\"#003366\">元宝</font>",
			win.buildDogPriceText());
	}

	// confirmWindowClick 元宝验价（:252-304）：p==0→userFB true；非黄钻
	// qd 8；verifyQBRequest 投 fixture shop_verify，payitem
	// type7*10000+id50=70050 + "-3-罐头"；_postValue.FBPrice=8
	public function test_confirmWindowClick_qd_posts_verify_payitem() {
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "d", appid: 358});
		win.numbericStepper.get_num = 3;
		win.confirmWindowClick();
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("70050-3-罐头", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals(8, Reflect.field(tinPostValue(), "FBPrice"));
		Assert.equals(3, Reflect.field(tinPostValue(), "number"));
	}

	// confirmWindowClick 黄钻价（:261-267）：yellowstatus1 取 y5 不取 qd8
	public function test_confirmWindowClick_vip_uses_y_price() {
		hostWith({"yellowstatus": 1});
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "d", appid: 358});
		win.numbericStepper.get_num = 3;
		win.confirmWindowClick();
		Assert.equals(5, Reflect.field(tinPostValue(), "FBPrice"));
	}

	// confirmWindowClick setprice 电台（:269-288）：选 rbtnBuy2→idx1，
	// get_num 改写 month3、非黄钻 money80；payitem 的数量位是 month3
	public function test_confirmWindowClick_setprice_radio_sets_month_and_money() {
		var win = makeWindow({
			id: 70, t: 106, p: 0, qd: 8, y: 5, n: "看守", d: "d", appid: 358,
			setprice: [{month: 1, money: 30}, {month: 3, money: 80}, {month: 6, money: 150}],
			ysetprice: [{month: 1, money: 20}, {month: 3, money: 60}, {month: 6, money: 110}]
		});
		win.numbericStepper.get_num = 9;
		selectRadio(win, 1);
		win.confirmWindowClick();
		Assert.equals(3, win.numbericStepper.get_num);
		Assert.equals("1060070-3-看守", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals(80, Reflect.field(tinPostValue(), "FBPrice"));
	}

	// confirmWindowClick setprice 黄钻覆盖（:283-287）：同档位改取
	// ysetprice[1].money60
	public function test_confirmWindowClick_setprice_vip_overrides_money() {
		hostWith({"yellowstatus": 1});
		var win = makeWindow({
			id: 70, t: 106, p: 0, qd: 8, y: 5, n: "看守", d: "d", appid: 358,
			setprice: [{month: 1, money: 30}, {month: 3, money: 80}, {month: 6, money: 150}],
			ysetprice: [{month: 1, money: 20}, {month: 3, money: 60}, {month: 6, money: 110}]
		});
		selectRadio(win, 1);
		win.confirmWindowClick();
		Assert.equals(60, Reflect.field(tinPostValue(), "FBPrice"));
	}

	// confirmWindowClick 金币看守员（:255-259/:291-295）：p!=0→userFB
	// false；TinItemCommand.buyTool t106 非FB→cgi_buy_guard {id,type,number}
	public function test_confirmWindowClick_gold_guard_posts_cgi_buy_guard() {
		var win = makeWindow({id: 60, t: 106, p: 100, qd: 0, y: 0, n: "看守", d: "d", appid: 358});
		win.numbericStepper.get_num = 2;
		win.confirmWindowClick();
		Assert.equals("cgi_buy_guard", env.rec.postedUrl);
		Assert.equals(60, Reflect.field(env.rec.postedValue, "id"));
		Assert.equals(106, Reflect.field(env.rec.postedValue, "type"));
		Assert.equals(2, Reflect.field(env.rec.postedValue, "number"));
	}

	// useQdBuy 元宝确认文本（:643-712）：非黄钻 qd8*num3 → int24；模板
	// `<br/>`+`<br>` 逐字，confirmFn=confirmWindowClick，WControl.open
	public function test_useQdBuy_posts_confirm_window_exact_text() {
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "d", appid: 358});
		win.numbericStepper.get_num = 3;
		win.qdBuyButton.enable = true;
		win.useQdBuy(null);
		Assert.equals(1, env.windowEvents.length);
		var confirm:ConfirmWindow = cast env.windowEvents[0].win;
		Assert.equals("您购买的物品需要支付&nbsp;<font size=\"12\" color=\"#FF6600\"><b>24</b></font>&nbsp;元宝，是否确定？<br/><br>",
			Reflect.field(confirm.data, "text"));
	}

	// useQdBuy 黄钻确认价（:662-667）：yellowstatus1 取 y5*3=15 而非 qd24
	public function test_useQdBuy_vip_confirm_uses_y_price() {
		hostWith({"yellowstatus": 1});
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "d", appid: 358});
		win.numbericStepper.get_num = 3;
		win.qdBuyButton.enable = true;
		win.useQdBuy(null);
		var confirm:ConfirmWindow = cast env.windowEvents[0].win;
		Assert.isTrue(Reflect.field(confirm.data, "text").indexOf("<b>15</b>") != -1);
	}

	// useQdBuy setprice 文本不乘数量（:671-695）：选 rbtnBuy2 money80，
	// 即使 stepper get_num=3，确认文本只写 80（原版分支单独重写 loc3）
	public function test_useQdBuy_setprice_confirm_does_not_multiply() {
		var win = makeWindow({
			id: 70, t: 106, p: 0, qd: 8, y: 5, n: "看守", d: "d", appid: 358,
			setprice: [{month: 1, money: 30}, {month: 3, money: 80}, {month: 6, money: 150}],
			ysetprice: [{month: 1, money: 20}, {month: 3, money: 60}, {month: 6, money: 110}]
		});
		win.numbericStepper.get_num = 3;
		win.qdBuyButton.enable = true;
		selectRadio(win, 1);
		win.useQdBuy(null);
		var confirm:ConfirmWindow = cast env.windowEvents[0].win;
		Assert.equals("您购买的物品需要支付&nbsp;<font size=\"12\" color=\"#FF6600\"><b>80</b></font>&nbsp;元宝，是否确定？<br/><br>",
			Reflect.field(confirm.data, "text"));
	}

	// useQdBuy 禁钮门禁（:651-654）：qdBuyButton.enable=false 整段不进，
	// 无开窗无发帖
	public function test_useQdBuy_disabled_button_noop() {
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "d", appid: 358});
		win.qdBuyButton.enable = false;
		win.useQdBuy(null);
		Assert.equals(0, env.windowEvents.length);
		Assert.equals(0, env.rec.postCount);
	}

	// cftBuyThing 验价派单（:229-245 + MainCommand.as:644-670）：id50/t7/
	// num3/appid358 → verifyCFTRequest payitem 70050-3-罐头 投 shop_verify；
	// MainData.inGameBuyType="Item"、inGameBuyObject.itemType=7
	public function test_cftBuyThing_posts_verify_and_marks_ingame_item() {
		var win = makeWindow({id: 50, t: 7, p: 0, qd: 8, y: 5, n: "罐头", d: "d", appid: 358});
		win.numbericStepper.get_num = 3;
		win.cftBuyThing();
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("70050-3-罐头", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals("Item", MainData.inGameBuyType);
		Assert.equals(7, Reflect.field(MainData.inGameBuyObject, "itemType"));
	}

	// cftBuyThing appid353 农场验价（MainCommand.as:657-668）：四键
	// shopType/itemType/itemId/itemNum 投 cgi_farm_shop_verify，而非 payitem
	public function test_cftBuyThing_appid353_posts_farm_verify_four_keys() {
		var win = makeWindow({id: 51, t: 10, p: 0, qd: 8, y: 5, n: "武器", d: "d", appid: 353});
		win.numbericStepper.get_num = 2;
		win.cftBuyThing();
		Assert.equals("cgi_farm_shop_verify", env.rec.postedUrl);
		Assert.equals(10, Reflect.field(env.rec.postedValue, "shopType"));
		Assert.equals(10, Reflect.field(env.rec.postedValue, "itemType"));
		Assert.equals(51, Reflect.field(env.rec.postedValue, "itemId"));
		Assert.equals(2, Reflect.field(env.rec.postedValue, "itemNum"));
	}
}
