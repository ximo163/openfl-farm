package mc.view.main.window.shop;

import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import mc.view.main.window.shop.CropItem;
import mc.view.main.window.shop.ShopSeedWindow;
import mc.view.main.windowControl.WindowClassLib;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.CropItem 纯逻辑（issue #89 write-tests，对
 * stub 失败）：幼仔瓦件 setShopMode 三态四参数表与事件转发/开窗派发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/CropItem.as
 * —— setShopMode :292-338（Boolean(data.isvip)&&isvip==1 → vipAnimal；
 * 否则 Boolean(data.cType)&&cType==6 → limitSales；否则 normal。
 * vipAnimal：houseLoc(105,105)、leveltxtLoca(1,103)、isGetVipPic=true、
 * isSWF=false；limitSales：(102,102)/(1,100)/false/true；
 * normal：(46,46)/(1,44)/false/false）。
 * —— onClick :279-284（ViewEvent(CHILD_CLICK,true)、.data=data、条目
 * 自身 dispatch）。
 * —— confirmButtonClick :82-89（register "ShopSeedWindow" +
 * WindowEvent.OPEN windowArgument=data 经 ViewControl 派发——与
 * ShopSeedTile.tileChildClick 同目标窗，条目级直达路径）。
 * —— onOver :74-80（TIP_SHOW、tipType "MouseTip"、tipArgument=
 * data["cName"]+"\n动物价值："+data["productprice"]）。
 * —— onOut :286-291（TIP_HIDE、MouseTip）。
 *
 * 驱动说明：set_data 是素材装配面 stub；测试经 @:access 直写
 * LipiListChild._data 并调用私有 setShopMode。CropItem ctor 的
 * MaterialLoaderProxy eval 可构造（probe 实证）。MouseEvent 参数未被
 * 使用，null 直传。TipEvent 经 ViewControl 单例监听捕获（强类型读
 * 访问器，eval Dynamic 反射只见物理字段）。
 */
@:access(mc.view.main.window.shop.CropItem)
@:access(com.minutes.ui.collections.LipiListChild)
class CropItemTest {
	public function new() {}

	function makeItem(data:Dynamic):CropItem {
		var item = new CropItem();
		item._data = data;
		item.setShopMode();
		return item;
	}

	function assertMode(item:CropItem, mode:String, hx:Float, hy:Float, lx:Float, ly:Float, vip:Bool, swf:Bool):Void {
		Assert.equals(mode, item._shopMode);
		Assert.floatEquals(hx, item.houseLoc.x);
		Assert.floatEquals(hy, item.houseLoc.y);
		Assert.floatEquals(lx, item.leveltxtLoca.x);
		Assert.floatEquals(ly, item.leveltxtLoca.y);
		Assert.equals(vip, item.isGetVipPic);
		Assert.equals(swf, item.isSWF);
	}

	// vipAnimal 行（CropItem.as:293-310）：isvip 数值1 优先
	public function test_setShopMode_vipanimal_params() {
		var item = makeItem({cId: "1001", isvip: 1});
		assertMode(item, "vipAnimal", 105, 105, 1, 103, true, false);
	}

	// limitSales 行（:297-318）：无 vip、cType 6
	public function test_setShopMode_limitsales_params() {
		var item = makeItem({cId: "1107", cType: 6});
		assertMode(item, "limitSales", 102, 102, 1, 100, false, true);
	}

	// normal 行（:303-333）：isvip/cType 缺位或非真值落默认参数
	public function test_setShopMode_normal_params() {
		var item = makeItem({cId: "1001"});
		assertMode(item, "normal", 46, 46, 1, 44, false, false);
	}

	// 优先级（:293-303）：isvip==1 与 cType==6 同存时先判 vipAnimal
	public function test_setShopMode_vip_wins_over_ctype6() {
		var item = makeItem({cId: "1107", isvip: 1, cType: 6});
		Assert.equals("vipAnimal", item._shopMode);
	}

	// AS3 松等/Boolean 语义（:293-300）：字符串 "1"/"6" 在 AS3 == 数值
	// 时为真且 Boolean(非空串) 为真；cType 0 是假、不进 limitSales
	public function test_setShopMode_as3_loose_numeric_strings() {
		assertMode(makeItem({isvip: "1"}), "vipAnimal", 105, 105, 1, 103, true, false);
		assertMode(makeItem({cType: "6"}), "limitSales", 102, 102, 1, 100, false, true);
		assertMode(makeItem({cType: 0}), "normal", 46, 46, 1, 44, false, false);
	}

	// onClick（:279-284）：条目自身派发 CHILD_CLICK、bubbles=true、data
	// 即条目数据本体——setShopMode 面之外的第二条纯逻辑钉（attempt 2 追加）
	public function test_onClick_dispatches_child_click_with_data() {
		var payload = {cId: "1001", cName: "小鸡", productprice: 300};
		var item = new CropItem();
		item._data = payload;
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}

	// confirmButtonClick（:82-89）：注册 ShopSeedWindow + OPEN 派发，
	// windowArgument 即 data 本体——条目级开窗直达
	public function test_confirmButtonClick_registers_and_opens_seed_window() {
		var env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		var payload = {cId: "1001", cName: "小鸡"};
		var item = new CropItem();
		item._data = payload;
		item.confirmButtonClick(null);
		Assert.equals(ShopSeedWindow, WindowClassLib.getClass("ShopSeedWindow"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.equals("ShopSeedWindow", env.windowEvents[0].name);
		Assert.same(payload, env.windowEvents[0].arg);
		env.restoreRecorder();
		env.releaseViewControl();
	}

	// onOver（:74-80）：TIP_SHOW + tipArgument「cName\n动物价值：productprice」
	// ——productprice 300 按 AS3 Number 拼串无小数点
	public function test_onOver_shows_tip_with_cname_and_price() {
		var tipEvents:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tipEvents.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		var item = new CropItem();
		item._data = {cId: "1001", cName: "小鸡", productprice: 300};
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_SHOW, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
		Assert.equals("小鸡\n动物价值：300", tipEvents[0].tipArgument);
	}

	// onOut（:286-291）：TIP_HIDE + MouseTip
	public function test_onOut_hides_tip() {
		var tipEvents:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tipEvents.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_HIDE, listener);
		var item = new CropItem();
		item._data = {cId: "1001", cName: "小鸡", productprice: 300};
		item.onOut(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_HIDE, listener);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_HIDE, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
	}
}
