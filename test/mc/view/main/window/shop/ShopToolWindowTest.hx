package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.qzone.qui.controls.CheckBox;
import common.INI;
import mc.model.MData;
import mc.view.main.window.shop.ErrorText;
import mc.view.main.window.shop.ShopToolWindow;
import openfl.text.TextField;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopToolWindow 纯逻辑（issue #89 write-tests，
 * 对 stub 失败）：食物/道具购买窗的黄钻折价、金币/元宝/牧草上限门禁与
 * 买入派单。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopToolWindow.as
 * —— getRealPrice :362-371（host.yellowstatus 存在且>=1 → param1/2 int
 * 截断（AS3 int 除法——5/2=2），否则原值）；
 * numChange :166-184（price!=0 → loc2=price*get_num；否则 loc2=FBPrice*
 * get_num 且 diamondPriceText 首项写 YFBPrice*get_num、节省项 (FBPrice-
 * YFBPrice)*get_num（:170-174）；priceText "金币价：<font color=
 * '#FF6600'><b>"+loc2+"</b></font> 金币"（:176）；halfMoneyText "特惠价：
 * VIP "+"<b>"+loc2/2+"</b>"+" 金币 (节省 "+"<b>"+loc2/2+"</b>"+" 金币)"
 * （:177-181，**loc2/2 是 Number 除法不截断**——loc2 奇数出 .5）；
 * 末尾 overflow(get_num)（:183））；
 * overflow :81-164（price!=0：userMoney<realPrice*param1 → 禁+
 * "对不起，您的金币不足。"（:96-100），否则放+清（:106-112）；
 * tId==1 && cb.selected && param1+host.animalFood>MAX_FOOD → 禁+
 * loc3==MAX_FOOD-animalFood，loc3==0 "饲料丰足，无需添加。" 否则
 * "牧场最多需要添加"+loc3+"棵牧草"（:118-139）；
 * price==0 && (userFB>0||SNS!=QQ)：userFB<FBPrice*param1 → 禁+
 * "您的元宝不足。"（:147-152）否则放+清）；
 * confirmButtonClick :193-218（enable==true：loc3=(price==0)；
 * yellowstatus>=1 → buyTool(tId,get_num,type,loc3,tName,YFBPrice,
 * cb.selected)，否则 FBPrice（:206-212）；再派 CLOSE）。
 *
 * buyTool 发帖形态（MainCommand.hx:2761-2799，#88 已充真身）：
 * useFB=false && tId!=1 → cgi_buy_tool {tId,number}；tId==1 && cb 未选
 * → cgi_buy_food {tId,foodnum}；tId==1 && cb.selected → farmCommand.
 * addFood（cgi_feed_food，FarmCommand.as:535-557）；useFB=true → fbRequest 通道 12 键
 * （payitem=type*10000+tId+"-"+number+"-"+tName，payvalue=10*单价*number）。
 *
 * 驱动说明：同 ShopSeedWindowTest——绕过 set_data（素材面 stub）经
 * @:access 注入 numbericStepper/errorText/priceText/halfMoneyText/
 * diamondPriceText/confirmButton/cb/realPrice/userMoney/userFB 私有件，
 * 直写 BaseWindow data 存储位。errorText 依赖 ErrorTips 素材假面
 * （MaterialFakes + 本类静态锚）。cb 是 CheckBox（eval 可构造，probe
 * 实证）。MAX_FOOD=1000（MainData.as:136 常量区，src MainData.hx:84）。
 *
 * changed for #89（attempt 3，review 驳回点）：test_numChange_fb_price_
 * diamond_text 首项期望 16→10——:172 首项字段是 YFBPrice（5*2），不是
 * FBPrice（8*2，那是 loc2/priceText 用的）；节省项 (8-5)*2=6 原本就对。
 */
@:access(mc.view.main.window.shop.ShopToolWindow)
@:access(mc.view.common.BaseWindow)
class ShopToolWindowTest {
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
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0, "FB": 100,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		MaterialFakes.reset();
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

	// 装配测试窗：注入私有件并直写 data 存储位（绕过 set_data → setData
	// 素材面）；realPrice 缺省按非黄钻=price 由调用方摆
	function makeWindow(data:Dynamic):ShopToolWindow {
		var win = new ShopToolWindow();
		win.numbericStepper = new NumbericStepper();
		win.errorText = new ErrorText();
		win.priceText = new TextField();
		win.halfMoneyText = new TextField();
		win.diamondPriceText = new TextField();
		win.confirmButton = new LipiButton();
		win.cb = new CheckBox();
		win._data = data;
		return win;
	}

	// getRealPrice（ShopToolWindow.as:362-371）：非黄钻原值
	public function test_getRealPrice_non_vip_returns_same() {
		var win = makeWindow({tId: 2, price: 100, type: 2, tName: "x"});
		Assert.equals(100, win.getRealPrice(100));
	}

	// getRealPrice 黄钻半价（:366-369）：yellowstatus 1 → param1/2 int 截断
	// ——101/2=50.5 截 50（AS3 int 除法语义）
	public function test_getRealPrice_vip_halves_truncated() {
		hostWith({"yellowstatus": 1});
		var win = makeWindow({tId: 2, price: 101, type: 2, tName: "x"});
		Assert.equals(50, win.getRealPrice(101));
	}

	// numChange 金币价合成（:166-184）：price 100、num 3 → loc2=300；
	// priceText "金币价：…300…金币"；halfMoneyText 特惠价 loc2/2=150
	// （/2 Number 不截断——300/2=150 整数无 .5 分支干扰）
	public function test_numChange_gold_price_texts() {
		var win = makeWindow({tId: 2, price: 100, type: 2, tName: "x", FBPrice: 0, YFBPrice: 0});
		win.numbericStepper.get_num = 3;
		win.userMoney = 5000;
		win.realPrice = 100;
		win.numChange();
		Assert.equals("金币价：<font color='#FF6600'><b>300</b></font> 金币", win.priceText.htmlText);
		Assert.equals("<font color='#895313'>特惠价：VIP </font><font color='#FF6600'><b>150</b></font><font color='#895313'> 金币 (节省 </font><font color='#FF6600'><b>150</b></font><font color='#895313'> 金币)</font>",
			win.halfMoneyText.htmlText);
	}

	// numChange 特惠价奇数不截断（:177-181）：price25*num3=75，loc2/2
	// 是 AS3 Number 除法 37.5——若误写 int 截断会得 37
	public function test_numChange_half_price_keeps_fraction() {
		var win = makeWindow({tId: 2, price: 25, type: 2, tName: "x", FBPrice: 0, YFBPrice: 0});
		win.numbericStepper.get_num = 3;
		win.userMoney = 5000;
		win.realPrice = 25;
		win.numChange();
		Assert.equals("<font color='#895313'>特惠价：VIP </font><font color='#FF6600'><b>37.5</b></font><font color='#895313'> 金币 (节省 </font><font color='#FF6600'><b>37.5</b></font><font color='#895313'> 金币)</font>",
			win.halfMoneyText.htmlText);
	}

	// numChange 元宝通道 diamondPriceText（:170-174）：price==0、num 2、
	// FBPrice 8 YFBPrice 5 → 首项是 YFBPrice*num=5*2=10（:172 首项字段
	// 是 YFBPrice，不是 FBPrice——loc2 的 FBPrice*num=16 只进 priceText），
	// 节省项 (8-5)*2=6 → "10</b></font> 元宝 (节省 …<b>6</b>… 元宝)"
	// ——注意原文缺开头的 <font><b> 开放标签（:172 逐字，原版笔误照译）
	public function test_numChange_fb_price_diamond_text() {
		var win = makeWindow({tId: 2, price: 0, type: 2, tName: "x", FBPrice: 8, YFBPrice: 5});
		win.numbericStepper.get_num = 2;
		win.userFB = 100;
		win.numChange();
		Assert.equals("10</b></font> 元宝 (节省 <font size=\"11\" color=\"#FF6600\"><b>6</b></font> 元宝)",
			win.diamondPriceText.htmlText);
	}

	// overflow 金币不足（:91-104）：userMoney 100 < realPrice 100*num 2=200
	// → 禁 + "对不起，您的金币不足。"
	public function test_overflow_gold_insufficient_disables() {
		var win = makeWindow({tId: 2, price: 100, type: 2, tName: "x"});
		win.userMoney = 100;
		win.realPrice = 100;
		win.confirmButton.enable = true;
		win.overflow(2);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals("对不起，您的金币不足。", win.errorText.text);
	}

	// overflow 金币充足（:106-112）：userMoney 5000 >= 100*2 → 放 + 清文案
	public function test_overflow_gold_sufficient_enables() {
		var win = makeWindow({tId: 2, price: 100, type: 2, tName: "x"});
		win.userMoney = 5000;
		win.realPrice = 100;
		win.confirmButton.enable = false;
		win.overflow(2);
		Assert.isTrue(win.confirmButton.enable);
		Assert.equals("", win.errorText.text);
	}

	// overflow 牧草上限（:118-139）：tId==1、cb.selected、num 5+animalFood
	// 998=1003 > MAX_FOOD 1000 → 禁 + loc3=1000-998=2 →
	// "牧场最多需要添加2棵牧草"
	public function test_overflow_grass_cap_partial() {
		hostWith({"animalFood": 998});
		var win = makeWindow({tId: 1, price: 10, type: 1, tName: "牧草"});
		win.userMoney = 5000;
		win.realPrice = 10;
		win.cb.selected = true;
		win.confirmButton.enable = true;
		win.overflow(5);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals("牧场最多需要添加2棵牧草", win.errorText.text);
	}

	// overflow 牧草已满（:118-139）：animalFood=1000 → loc3=0 →
	// "饲料丰足，无需添加。"
	public function test_overflow_grass_full() {
		hostWith({"animalFood": 1000});
		var win = makeWindow({tId: 1, price: 10, type: 1, tName: "牧草"});
		win.userMoney = 5000;
		win.realPrice = 10;
		win.cb.selected = true;
		win.confirmButton.enable = true;
		win.overflow(1);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals("饲料丰足，无需添加。", win.errorText.text);
	}

	// overflow 元宝不足（:142-152）：price==0、userFB 5 < FBPrice 8*num 1 →
	// 禁 + "您的元宝不足。"
	public function test_overflow_fb_insufficient() {
		var win = makeWindow({tId: 2, price: 0, type: 2, tName: "x", FBPrice: 8, YFBPrice: 5});
		win.userFB = 5;
		win.confirmButton.enable = true;
		win.overflow(1);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals("您的元宝不足。", win.errorText.text);
	}

	// overflow 元宝充足（:154-160）：userFB 100 >= 8*1 → 放 + 清
	public function test_overflow_fb_sufficient() {
		var win = makeWindow({tId: 2, price: 0, type: 2, tName: "x", FBPrice: 8, YFBPrice: 5});
		win.userFB = 100;
		win.confirmButton.enable = false;
		win.overflow(1);
		Assert.isTrue(win.confirmButton.enable);
		Assert.equals("", win.errorText.text);
	}

	// confirmButtonClick 非黄钻金币道具（:193-218）：price 100≠0 → loc3
	// false；yellowstatus 0 → buyTool(tId 2,num 3,type 2,false,tName,
	// FBPrice 字段值（非黄钻分支取 FBPrice 非 YFBPrice——:211-212）,
	// cb.selected)。tId!=1 且 useFB false → cgi_buy_tool {tId,number}
	public function test_confirm_gold_tool_posts_cgi_buy_tool() {
		var win = makeWindow({tId: 2, price: 100, type: 2, tName: "x", FBPrice: 0, YFBPrice: 0});
		win.numbericStepper.get_num = 3;
		win.confirmButton.enable = true;
		win.cb.selected = false;
		win.confirmButtonClick();
		Assert.equals("cgi_buy_tool", env.rec.postedUrl);
		Assert.equals(2, Reflect.field(env.rec.postedValue, "tId"));
		Assert.equals(3, Reflect.field(env.rec.postedValue, "number"));
	}

	// confirmButtonClick 牧草金币（同上路径，tId==1 && cb 未选）：
	// cgi_buy_food {tId,foodnum}（buyTool 三分支第二支，
	// MainCommand.hx:2761-2799）
	public function test_confirm_gold_food_posts_cgi_buy_food() {
		var win = makeWindow({tId: 1, price: 10, type: 1, tName: "牧草", FBPrice: 0, YFBPrice: 0});
		win.numbericStepper.get_num = 7;
		win.confirmButton.enable = true;
		win.cb.selected = false;
		win.confirmButtonClick();
		Assert.equals("cgi_buy_food", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "tId"));
		Assert.equals(7, Reflect.field(env.rec.postedValue, "foodnum"));
	}

	// confirmButtonClick 牧草 cb.selected（:207 cb.selected 传入 buyTool
	// param7——tId==1&&param7 → farmCommand.addFood(num,1)，**不发帖**）：
	// addFood 是 FarmCommand 真身（#88）——它发 cgi_add_food（查
	// FarmCommand.as）；钉的是 cb.selected 参数路由本身
	public function test_confirm_food_cb_checked_routes_addfood() {
		var win = makeWindow({tId: 1, price: 10, type: 1, tName: "牧草", FBPrice: 0, YFBPrice: 0});
		win.numbericStepper.get_num = 7;
		win.confirmButton.enable = true;
		win.cb.selected = true;
		win.confirmButtonClick();
		// addFood 出处 FarmCommand.as:535-557：统一 cgi_feed_food，
		// foodnum=num、type=param2（此处 buyTool 传 1）
		Assert.equals("cgi_feed_food", env.rec.postedUrl);
		Assert.equals(7, Reflect.field(env.rec.postedValue, "foodnum"));
		Assert.equals(1, Reflect.field(env.rec.postedValue, "type"));
	}

	// confirmButtonClick 元宝通道（:206-212）：price==0 → loc3 true（useFB）；
	// yellowstatus 0 → 单价取 FBPrice 8；buyTool useFB true → fbRequest
	// 12 键——payitem=type*10000+tId+"-"+num+"-"+tName（type 2 tId 2 num 3
	// → "20002-3-x"）、payvalue=10*8*3=240（MainCommand.hx buyTool useFB
	// 分支）。fixture postUrl fbRequest="gb_buy"
	public function test_confirm_fb_tool_posts_fbrequest_payitem() {
		var win = makeWindow({tId: 2, price: 0, type: 2, tName: "x", FBPrice: 8, YFBPrice: 5});
		win.numbericStepper.get_num = 3;
		win.confirmButton.enable = true;
		win.cb.selected = false;
		win.confirmButtonClick();
		Assert.equals("gb_buy", env.rec.postedUrl);
		Assert.equals("20002-3-x", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals(240, Reflect.field(env.rec.postedValue, "payvalue"));
	}

	// confirmButtonClick 黄钻元宝单价（:206-210）：yellowstatus 1 → 单价取
	// YFBPrice 5 而非 FBPrice 8——payvalue=10*5*3=150
	public function test_confirm_fb_tool_vip_uses_yfbprice() {
		hostWith({"yellowstatus": 1});
		var win = makeWindow({tId: 2, price: 0, type: 2, tName: "x", FBPrice: 8, YFBPrice: 5});
		win.numbericStepper.get_num = 3;
		win.confirmButton.enable = true;
		win.cb.selected = false;
		win.confirmButtonClick();
		Assert.equals(150, Reflect.field(env.rec.postedValue, "payvalue"));
	}

	// confirmButtonClick 门禁（:195）：enable==false 整段不进——零发帖
	public function test_confirm_disabled_posts_nothing() {
		var win = makeWindow({tId: 2, price: 100, type: 2, tName: "x"});
		win.numbericStepper.get_num = 3;
		win.confirmButton.enable = false;
		win.confirmButtonClick();
		Assert.equals(0, env.rec.postCount);
	}
}
