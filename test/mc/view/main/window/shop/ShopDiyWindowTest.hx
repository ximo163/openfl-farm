package mc.view.main.window.shop;

import com.qzone.qui.controls.RadioButton;
import com.qzone.qui.makers.RadioGroup;
import common.INI;
import mc.control.Command;
import mc.model.MData;
import mc.model.MainData;
import mc.view.main.window.shop.ShopDiyWindow;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopDiyWindow 纯逻辑（issue #89 write-tests，
 * 对 stub 失败）：装饰购买窗的四电台分派、金币/黄钻免费/元宝/财付通
 * 下单参数与财付通折价。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopDiyWindow.as
 * —— confirmButtonClick :204-208（mainCommand.buyDiy(itemId,skin,msg,
 * false)+WControl.close）；
 * diyByYellowLvl :450-454（buyDiy(itemId,skin,msg,false,0,"",0,true)——
 * param8 yellow=true）；
 * useFbBuy :488-504（yellowstatus>=1→loc3=int(YFBPrice) 否则 int(FBPrice)；
 * diyCommand.verifyQBRequest(itemId,DIYTYPE=6,true,itemName,loc3,this,exp)
 * +WControl.close+QD_BUYZS 埋点）；
 * cftBuyThing :178-195（verifyCFTRequest(itemId,itemName,6,1)，
 * inGameBuyType="DIY"，inGameBuyObject.itemID/exp +WControl.close）；
 * okButtonClick :519-537（selectedTarget rbtnDiy/JB/QB/CFT 四分派）；
 * getCftPrice :461-470（param1*0.88*0.1 → toFixed(3) → substr 去末位 →
 * *param2；与 Tin 版差异是**无**末尾 toFixed(2)，原版如此）。
 *
 * 命令层出处：MainCommand.hx buyDiy（param8 yellow=true → cgi_buy_item
 * 四键且 yellow=1；普通 param4=false → cgi_buy_item 四键 yellow=0）；
 * DiyItemCommand.hx verifyQBRequest（payitem=type*10000+itemId+"-"+number+
 * "-"+diyName，number 缺省 1，投 fixture postUrl verifyRequest="shop_verify"）；
 * MainCommand.hx verifyCFTRequest（type6 同三段式）。
 *
 * 驱动说明：绕过 set_data 素材面，经 @:access 注入 radioGroup/rbtnDiy/
 * rbtnJB/rbtnQB/rbtnCFT 并直写 BaseWindow data 存储位。setRadioButton 的
 * 皮肉装配面不在本测试驱动；这里钉纯派单与公式。
 */
@:access(mc.view.main.window.shop.ShopDiyWindow)
@:access(mc.view.common.BaseWindow)
@:access(mc.control.DiyItemCommand)
class ShopDiyWindowTest {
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

	function diyData():Dynamic {
		return {
			itemId: 321, skin: "skinA", msg: "msgA", itemName: "喷泉",
			exp: 12, price: 1000, FBPrice: 8, YFBPrice: 5, itemValidTime: 86400
		};
	}

	function makeWindow():ShopDiyWindow {
		var win = new ShopDiyWindow();
		win.rbtnDiy = new RadioButton("VIP免费");
		win.rbtnJB = new RadioButton("金币买");
		win.rbtnQB = new RadioButton("元宝买");
		win.rbtnCFT = new RadioButton("财付通买");
		win.radioGroup = new RadioGroup();
		win.radioGroup.addTarget(win.rbtnDiy);
		win.radioGroup.addTarget(win.rbtnJB);
		win.radioGroup.addTarget(win.rbtnQB);
		win.radioGroup.addTarget(win.rbtnCFT);
		win._data = diyData();
		return win;
	}

	function select(win:ShopDiyWindow, which:String):Void {
		win.radioGroup.selectedTarget = switch (which) {
			case "diy": win.rbtnDiy;
			case "jb": win.rbtnJB;
			case "qb": win.rbtnQB;
			default: win.rbtnCFT;
		};
	}

	function diyPostValue():Dynamic {
		return Command.getInstance().diyCommand._postValue;
	}

	// confirmButtonClick（:204-208 + MainCommand.as:694-716）：普通金币买
	// cgi_buy_item 四键——itemId/skinBool/msgBool/yellow=0，且无 useFB
	public function test_confirmButtonClick_posts_cgi_buy_item_gold() {
		var win = makeWindow();
		win.confirmButtonClick();
		Assert.equals("cgi_buy_item", env.rec.postedUrl);
		Assert.equals(321, Reflect.field(env.rec.postedValue, "itemId"));
		Assert.equals("skinA", Reflect.field(env.rec.postedValue, "skinBool"));
		Assert.equals("msgA", Reflect.field(env.rec.postedValue, "msgBool"));
		Assert.equals(0, Reflect.field(env.rec.postedValue, "yellow"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "useFB"));
	}

	// diyByYellowLvl（:450-454）：param8=true → yellow=1；黄钻免费路径仍
	// cgi_buy_item，不走元宝验价
	public function test_diyByYellowLvl_posts_cgi_buy_item_yellow_one() {
		var win = makeWindow();
		win.diyByYellowLvl();
		Assert.equals("cgi_buy_item", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "yellow"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "useFB"));
	}

	// useFbBuy 非黄钻（:488-504）：loc3=int(FBPrice)=8；DiyItemCommand
	// verifyQBRequest 投 shop_verify，payitem type6*10000+321=60321，
	// number 缺省 1，名称 喷泉
	public function test_useFbBuy_posts_verify_payitem_fbprice() {
		var win = makeWindow();
		win.useFbBuy();
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("60321-1-喷泉", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals(8, Reflect.field(diyPostValue(), "FBPrice"));
		Assert.equals(12, Reflect.field(diyPostValue(), "exp"));
		Assert.isTrue(Reflect.field(diyPostValue(), "userFB"));
	}

	// useFbBuy 黄钻（:493-497）：yellowstatus1 取 YFBPrice5 而非 FBPrice8
	public function test_useFbBuy_vip_uses_yfbprice() {
		hostWith({"yellowstatus": 1});
		var win = makeWindow();
		win.useFbBuy();
		Assert.equals(5, Reflect.field(diyPostValue(), "FBPrice"));
	}

	// cftBuyThing（:178-195 + MainCommand.as:644-670）：财付通验价
	// payitem 60321-1-喷泉；inGameBuyType/object 标记 DIY/itemID/exp
	public function test_cftBuyThing_posts_verify_and_marks_ingame_diy() {
		var win = makeWindow();
		win.cftBuyThing();
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("60321-1-喷泉", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals("DIY", MainData.inGameBuyType);
		Assert.equals(321, Reflect.field(MainData.inGameBuyObject, "itemID"));
		Assert.equals(12, Reflect.field(MainData.inGameBuyObject, "exp"));
	}

	// okButtonClick rbtnDiy 分派（:519-537）：走 diyByYellowLvl——cgi yellow1
	public function test_okButtonClick_rbtnDiy_routes_yellow_free() {
		var win = makeWindow();
		select(win, "diy");
		win.okButtonClick(null);
		Assert.equals("cgi_buy_item", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "yellow"));
	}

	// okButtonClick rbtnJB 分派（:519-537）：useGoldBuy 只是
	// confirmButtonClick——cgi yellow0
	public function test_okButtonClick_rbtnJB_routes_gold_buy() {
		var win = makeWindow();
		select(win, "jb");
		win.okButtonClick(null);
		Assert.equals("cgi_buy_item", env.rec.postedUrl);
		Assert.equals(0, Reflect.field(env.rec.postedValue, "yellow"));
	}

	// okButtonClick rbtnQB 分派（:519-537）：useFbBuy——shop_verify 且
	// inGameBuyType 不变（元宝验价不是财付通 DIY 标记）
	public function test_okButtonClick_rbtnQB_routes_fb_verify() {
		var win = makeWindow();
		select(win, "qb");
		win.okButtonClick(null);
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("60321-1-喷泉", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals("", MainData.inGameBuyType);
	}

	// okButtonClick rbtnCFT 分派（:519-537）：useCFTBuy→cftBuyThing，
	// shop_verify + DIY 静态标记
	public function test_okButtonClick_rbtnCFT_routes_cft_verify() {
		var win = makeWindow();
		select(win, "cft");
		win.okButtonClick(null);
		Assert.equals("shop_verify", env.rec.postedUrl);
		Assert.equals("60321-1-喷泉", Reflect.field(env.rec.postedValue, "payitem"));
		Assert.equals("DIY", MainData.inGameBuyType);
	}

	// getCftPrice（:461-470）：与 Tin 相同前三步；101→8.88→*2=17.76
	public function test_getCftPrice_truncates_third_decimal() {
		var win = makeWindow();
		Assert.floatEquals(17.76, win.getCftPrice(101, 2), 1e-9);
	}

	// getCftPrice 进位路径（:461-470）：22.722→1.999536→toFixed(3)
	// "2.000"→截成 "2.00"→*2=4.0；直接分位截断会是 3.98
	public function test_getCftPrice_rounding_carry_survives_truncation() {
		var win = makeWindow();
		Assert.floatEquals(4.0, win.getCftPrice(22.722, 2), 1e-9);
	}
}
