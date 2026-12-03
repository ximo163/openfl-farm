package common.view.window;

import com.qzone.corelib.net.RSLManager;
import com.qzone.qfa.model.AppData;
import com.qzone.qui.containers.HBox;
import com.qzone.qui.controls.Button;
import com.qzone.qui.controls.Label;
import common.Consts;
import common.GetCropID;
import common.view.window.GiftItem;
import common.view.window.GiftWindow;
import module.FarmApplication;
import openfl.display.DisplayObject;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.system.ApplicationDomain;
import openfl.text.TextField;
import utest.Assert;

/**
 * GiftWindow 礼包窗纯逻辑（issue #125 write-tests，对骨架失败）：ctor 常量、
 * setData 逐键映射（direction/vipText/title/levelup/item/vipItem/confirmHandler）、
 * adjustLayout big/非 big 尺寸分支、confirmButtonClick 的关窗/回调/清空三
 * 断言、新手礼包数据形状（feast_getpackagelist.php taskid==0 分支）的两条
 * item 进 giftList 且标签「化肥×4」「番茄×2」。
 *
 * 出处：legacy/decompiled/main3_v_221/scripts/common/view/window/GiftWindow.as
 * - ctor :57-67（width=440 :60、height=330 :61、mode=true :62、
 *   title=Language.L["礼包"] :63、windowName=Consts.WINDOW_NAME_GIFT :64、
 *   _confirmHandler/_giftData=null :65-66）
 * - vipText setter :69-75（`<font size="12">`+param1+`</font>`）
 * - giftItemList setter :77-104（big 探 data :81-90、removeAllElements :94、
 *   height=big?150:100 :95、逐条 new GiftItem(big)+data+addElement :97-102）
 * - vipGiftItemList setter :278-315（null/空 → removeAll+visible=false
 *   :310-314；非空 → 逐条铺 + visible=true :297-308）
 * - confirmButtonClick :317-325（close() :319 → handler :320-323 → 清空 :324）
 * - adjustLayout :336-382（非 everyDayGift 摘黄钻件 :342-345、非
 *   cardsGameGift 摘 txt :355-362、big → vipText/direction 宽 390 +
 *   width=440/height=330 :363-372、否则宽 340 + width=385 :376-378、
 *   尾调 setSize :381）
 * - setData :384-450（null data 全清 :388-395、big→size12/否则14 :397-407、
 *   title 覆盖 :408-411、direction 直赋 :412、levelup==true→"领取" :413-416、
 *   item is Array 判定 :417-424、vipText hasOwnProperty :425-432、vipItem
 *   is Array :433-440、confirmHandler :441-448、尾调 adjustLayout :449）
 * - 数据形状：legacy/deploy/QFarmFlash/source/core/source/nc/mod/
 *   feast_getpackagelist.php:5-7（taskid==0 新手分支 echo 逐字——direction
 *   含「亲爱的用户admin」（uname，legacy/snapshot/initialized.sql uid=1 行
 *   'admin'）、item 两条 [{"eNum":4,"eParam":1,"eType":3},
 *   {"eNum":2,"eParam":7,"eType":1}]、title "新手礼包"、vipItem 是 JSON 空
 *   串 "" 不是数组）；item 标签断言归 GiftItem.update（GiftItem.as:64-72，
 *   eType 3=TOOL→化肥 GetCropID.as:44-58、eType 1=SEED→crops[7] 番茄
 *   nc_data.php:6026——覆盖已在 GiftItemTest，本处只复核端到端贯通）
 *
 * eval 适配（RedUpWindowTest/GiftItemTest 先例）：init() 不上树不跑，
 * 替身子件直钉私有字段——directionTextField/vipTextField 用真 TextField、
 * confirmButton 用真 Button、panelTitle 用真 Label、giftList/vipGiftList
 * 用 FakeHBox（真 HBox 在 eval 构造即炸：ScrollBase.ctor:49 的
 * `_width - _scrollW` 撞上 Int/Float 未初始化即 null 的 eval 语义
 * （探针实测 Invalid operation: null - null，main 既有缺陷只报告，归属
 * issue #125 PR 说明），FakeHBox 走 Type.createEmptyInstance + 覆写
 * addElement/removeAllElements/宽高坐标存取器，探针实证 DisplayObject 的
 * x/y 存取器覆写经基类引用正常虚分派）。GiftItem 是真件（setter 内
 * `new GiftItem` 无法替换）——data 直赋走 MaterialProxy.setContent →
 * RSLManager.requestClass 的 getClass(null applicationDomain) 在 eval
 * 必炸，故 RSLManager.applicationDomain 钉 currentDomain（hasDefinition
 * 恒 false → 类未决且 url 空早退，链安全；探针实证），teardown 置回。
 * crops 注入按 GetCropIDTest/GiftItemTest 先例（番茄行 eParam 7 需
 * crops[7]），teardown 置回 null。
 *
 * height 捕获：ProbeGiftWindow 覆写 set_height 记录写入序列——ctor 的
 * height=330 与 adjustLayout big 支的 height=330 都会被随后的直调
 * setSize（:381 → :171/:175 重写 height）冲掉，终值读不出 330，所以钉
 * 「写入序列里出现过 330」而不是终值（ctor 记录清零后采集）。
 */
@:access(common.view.window.GiftWindow)
@:access(common.view.window.GiftItem)
@:access(com.qzone.qui.containers.Panel)
class GiftWindowTest {
	public function new() {}

	public function setup() {
		// 素材链探针实证：RSLManager.applicationDomain 为 null 时
		// MaterialProxy.setContent 的 requestClass 在 eval 空指针炸。
		// 钉 currentDomain 后 hasDefinition 恒 false、url 空串早退，链安全
		RSLManager.applicationDomain = ApplicationDomain.currentDomain;
		// 番茄行（eParam 7）名解析需要 crops 配置——GetCropIDTest/GiftItemTest
		// 同款注入；nc_data.php:6026 id 7 番茄
		GetCropID.theApp = new FarmApplication();
		AppData.gi().setData("crops", [{id: 7, name: "番茄"}]);
	}

	public function teardown() {
		RSLManager.applicationDomain = null;
		AppData.gi().setData("crops", null);
		GetCropID.theApp = null;
	}

	// init() 装配的替身子件直钉（类头注）；FakeHBox 先按 init 的字面值
	// 390×150 归位（:221/:243 new HBox(390,150)），便于 setSize 的几何读
	private function buildWindow():ProbeGiftWindow {
		var win = new ProbeGiftWindow(null);
		win.directionTextField = new TextField();
		win.vipTextField = new TextField();
		win.confirmButton = new Button();
		win.panelTitle = new Label();
		win.giftList = fakeHBox();
		win.vipGiftList = fakeHBox();
		// 哨兵元素：让「removeAllElements 清空」（:94/:312）可被观测——空起
		// 始时清空断言恒真、实现漏跑也能绿
		cast(win.giftList, FakeHBox).elements.push(new openfl.display.Sprite());
		cast(win.vipGiftList, FakeHBox).elements.push(new openfl.display.Sprite());
		win.heightsTaken = [];
		return win;
	}

	private function fakeHBox():FakeHBox {
		var hb:FakeHBox = cast Type.createEmptyInstance(FakeHBox);
		hb.elements = [];
		hb.ownW = 390;
		hb.ownH = 150;
		return hb;
	}

	// feast_getpackagelist.php:5-7 的 taskid==0 echo 逐字（uid=1 快照 uname
	// 'admin'）+ ShortcutBar.as:239-245 链路补写的两个键（big=false、
	// confirmHandler——客户端写入不在 PHP echo 里）
	private function newUserGiftData(confirmHandler:Dynamic = null):Dynamic {
		var data:Dynamic = haxe.Json.parse('{"direction":"<font color=\\"#0099ff\\">亲爱的用户admin：</font><br>  欢迎你加入《QQ农场》大家庭，我们为你准备了以下礼包：","item":[{"eNum":4,"eParam":1,"eType":3},{"eNum":2,"eParam":7,"eType":1}],"title":"新手礼包","vip":0,"vipItem":"","vipText":"VIP用户应用游戏特权，可享受牧场试用奖励<br>每天登录还可获赠一份惊喜 "}');
		Reflect.setField(data, "big", false);
		if (confirmHandler != null) {
			Reflect.setField(data, "confirmHandler", confirmHandler);
		}
		return data;
	}

	private function clickEvent():MouseEvent {
		return new MouseEvent(MouseEvent.CLICK);
	}

	// ctor :57-67：尺寸/模态/标题/窗名/两 null 字段
	public function test_ctor_constants() {
		var win = new GiftWindow(null);
		Assert.equals(440, win.width, "width=440（:60）");
		Assert.equals(330, win.height, "height=330（:61）");
		Assert.isTrue(win.mode, "mode=true（:62）");
		Assert.equals("礼包", win.title, 'title=Language.L["礼包"]（:63，Language.hx cn 表字面）');
		Assert.equals(Consts.WINDOW_NAME_GIFT, win.windowName, "windowName=Consts.WINDOW_NAME_GIFT（:64）");
		Assert.equals("GiftWindow", win.windowName, "Consts.as WINDOW_NAME_GIFT 字面");
		Assert.isNull(win._confirmHandler, "_confirmHandler=null（:65）");
		Assert.isNull(win._giftData, "_giftData=null（:66）");
	}

	// setData :412/:408-411/:425-432：direction 直赋进 htmlText、title 覆盖、
	// vipText 包 `<font size="12">`（vipText setter :69-75）
	public function test_setData_direction_title_vipText_mapping() {
		var win = buildWindow();
		var data = newUserGiftData();
		win.data = data;
		Assert.equals(Reflect.field(data, "direction"), win.directionTextField.htmlText,
			"direction 直赋进 directionTextField.htmlText（:412 + directionText setter :270-276——新手数据含「亲爱的用户admin」，feast_getpackagelist.php:6）");
		Assert.equals("新手礼包", win.title,
			'title 键覆盖窗标题（:408-411：非 undefined 且非 "" 才写——PHP echo 的 title="新手礼包"，feast_getpackagelist.php:6）');
		Assert.equals('<font size="12">' + Reflect.field(data, "vipText") + '</font>', win.vipTextField.htmlText,
			"vipText 包 font 壳写入（:427 → setter :73；PHP echo vipText 全句，feast_getpackagelist.php:6）");
	}

	// setData :397-407：big 门决定 directionTextField 字号——big=true→12、
	// 否则 14（big 支是登录礼包路径 FarmApplication.as:680 的数据形态）
	public function test_setData_direction_font_size_by_big() {
		var win = buildWindow();
		win.data = {big: true, direction: "x"};
		Assert.equals(12, win.directionTextField.defaultTextFormat.size, "big=true → size=12（:398-402）");

		var win2 = buildWindow();
		win2.data = {big: false, direction: "x"};
		Assert.equals(14, win2.directionTextField.defaultTextFormat.size, "big=false → size=14（:403-407）");
	}

	// setData :413-416：levelup==true 时确认钮文案「领取」（升级礼包路径
	// UIController.as:574 的数据形态）；无 levelup 键保持「确定」
	public function test_setData_levelup_confirm_button_copy() {
		var win = buildWindow();
		win.confirmButton.text = "确定"; // init() 的真身赋值（:260，Language.L["确定"]）
		win.data = {direction: "x", levelup: true};
		Assert.equals("领取", win.confirmButton.text, 'levelup==true → "领取"（:413-416——原版硬编码字面非 Language.L）');

		var win2 = buildWindow();
		win2.confirmButton.text = "确定";
		win2.data = {direction: "x"};
		Assert.equals("确定", win2.confirmButton.text, "无 levelup 键保持「确定」（:413 判 false，不写）");
	}

	// setData :417-424 + giftItemList setter :77-104：item is Array → 逐条
	// new GiftItem 进 giftList（顺序保持、data 存原引用、标签名×数量端到端）；
	// height 落 big=false 支 100（:95）；vipItem 非数组（PHP echo 是空串 ""）
	// → vipGiftItemList null 路（:433-440），vipGiftList 清空且 visible=false
	public function test_setData_newuser_items_flow_into_giftlist() {
		var win = buildWindow();
		var data = newUserGiftData();
		win.data = data;
		var list:FakeHBox = cast win.giftList;
		Assert.notNull(list.elements, "giftList 有元素簿记");
		if (list.elements == null) {
			return;
		}
		Assert.equals(2, list.elements.length, "两条 item 逐条进 giftList（:97-102 for each + addElement；feast_getpackagelist.php:6 item 数组长度 2）");
		if (list.elements.length != 2) {
			return;
		}
		var expectedLabels = ["化肥×4", "番茄×2"];
		var srcItems:Array<Dynamic> = cast Reflect.field(data, "item");
		var whys = [
			"eType 3=ITEM_TYPE_TOOL → 化肥（GetCropID.as:44-58 _toolNameMap），eNum 4（feast_getpackagelist.php:6 第一条）",
			"eType 1=ITEM_TYPE_SEED → crops[7] 番茄（nc_data.php:6026），eNum 2（feast_getpackagelist.php:6 第二条）"
		];
		for (i in 0...2) {
			var el:Dynamic = list.elements[i];
			Assert.isTrue(Std.isOfType(el, GiftItem), '元素 $i 是 GiftItem（:99 new GiftItem(_loc3_)）');
			if (!Std.isOfType(el, GiftItem)) {
				continue;
			}
			var item:GiftItem = cast el;
			Assert.same(srcItems[i], item.data, '元素 $i data 存原引用按序一一对应（:100，for each 保输入序）');
			Assert.equals(expectedLabels[i], item._label.text, '元素 $i 标签「${expectedLabels[i]}」——${whys[i]}');
		}
		Assert.equals(100, list.ownH, "giftList.height=100（big=false 支，:95 三元读 data.big——新手链 ShortcutBar.as:239-245 恒补 false）");
		// vipItem 是 ""（PHP echo 字面，feast_getpackagelist.php:6）——is Array
		// 判 false 走 :437-440 else：vipGiftList 清空 + visible=false（setter :310-314）
		var vipList:FakeHBox = cast win.vipGiftList;
		Assert.equals(0, vipList.elements.length, "vipItem 非数组 → vipGiftList 清空（:312 removeAllElements——前置哨兵元素已消失）");
		Assert.isFalse(vipList.visible, "vipItem 非数组 → vipGiftList.visible=false（:313；:433 的 is Array 门）");
	}

	// setData 的 else 系（:421-424/:429-432/:437-440/:445-448）与 directionText
	// setter 的 null 守（:270-276）——缺键语义逐字：vipText/vipItem/
	// confirmHandler/item 缺键走 reset/null 支；direction 缺键进 setter 得
	// undefined 不覆盖；title 缺键（undefined != undefined 为 false）不覆盖
	public function test_setData_missing_key_semantics() {
		var win = buildWindow();
		win.data = newUserGiftData(function() {});
		Assert.equals(2, cast(win.giftList, FakeHBox).elements.length, "前置：新手数据两条进列");

		// 第二轮数据全缺键
		win.data = {};
		Assert.equals('<font size="12"></font>', win.vipTextField.htmlText,
			"vipText 缺键 → 空串包壳（:429-432 else 支 vipText=\"\"——非「保留」）");
		Assert.isNull(win._confirmHandler, "confirmHandler 缺键 → null（:445-448 else 支）");
		Assert.isNull(win._vipGiftItemList, "vipItem 缺键 → vipGiftItemList null（:437-440 else 支）");
		Assert.isNull(win._giftItemList, "item 缺键（非数组）→ giftItemList null（:421-424 else 支）");
		Assert.equals(0, cast(win.giftList, FakeHBox).elements.length,
			"giftItemList=null 时 giftList 清空（setter :94 removeAllElements 无条件先行；AS3 for each undefined 不迭代）");
		Assert.equals("新手礼包", win.title,
			"title 缺键不覆盖（:408 双门——undefined != undefined 与 undefined != \"\" 之一直落 false）；仍留第一轮覆盖值");
		// direction 缺键：:412 直赋 undefined → setter :270-276 的
		// param1 != null 守不覆盖——htmlText 保持第一轮写入
		var firstHtml = '<font color="#0099ff">亲爱的用户admin：</font><br>  欢迎你加入《QQ农场》大家庭，我们为你准备了以下礼包：';
		Assert.equals(firstHtml, win.directionTextField.htmlText,
			"direction 缺键不覆盖（:412 赋 undefined → setter null 守 :272；htmlText 仍是第一轮值）");
	}

	// adjustLayout :363-379：big=true → width=440 + height=330 写入序列含 330
	//（:368——写入后被尾调 setSize :381 的 :171/:175 重算冲掉，见类头注），两文本框
	// 宽 390；big=false → width=385 + 两文本框宽 340
	public function test_adjustLayout_big_and_small_width_split() {
		var win = buildWindow();
		win.data = {big: true, direction: "x"};
		Assert.equals(440, win.width, "big=true → width=440（:367）");
		Assert.isTrue(win.heightsTaken.indexOf(330) >= 0,
			'big=true → height=330 出现在写入序列（:368——随后被 :381 尾调 setSize 的 :171/:175 重算覆盖，终值读不出，按写入钉），got ${win.heightsTaken}');
		Assert.equals(390, win.directionTextField.width, "big=true → directionTextField.width=390（:366）");
		Assert.equals(390, win.vipTextField.width, "big=true → vipTextField.width=390（:365）");

		var win2 = buildWindow();
		win2.data = {big: false, direction: "x"};
		Assert.equals(385, win2.width, "big=false → width=385（:378）");
		Assert.equals(340, win2.directionTextField.width, "big=false → directionTextField.width=340（:377）");
		Assert.equals(340, win2.vipTextField.width, "big=false → vipTextField.width=340（:376）");
	}

	// confirmButtonClick :317-325：关窗恰一次（close() :319 → Event.CLOSE）、
	// confirmHandler 恰调一次（:320-323）、用后清空（:324）；清空后再点只关窗
	public function test_confirmButtonClick_close_once_handler_once_then_cleared() {
		var win = buildWindow();
		var closeCount = 0;
		win.addEventListener(Event.CLOSE, function(e) closeCount++);
		var calls = 0;
		win._confirmHandler = function() calls++;
		win.confirmButtonClick(clickEvent());
		Assert.equals(1, closeCount, "close() 恰一次（:319）");
		Assert.equals(1, calls, "confirmHandler 恰调一次（:320-323 非空才调）");
		Assert.isNull(win._confirmHandler, "用后清空（:324）");

		win.confirmButtonClick(clickEvent());
		Assert.equals(2, closeCount, "再点仍关窗（close() 无条件，:319）");
		Assert.equals(1, calls, "已清空不再回调（:320 null 守）");
	}

	// confirmButtonClick :320-323：无 confirmHandler（null）时只关窗不炸——
	// 原版 null 守；confirmHandler 经数据键映射进来的整链复核（:441-448）
	public function test_confirmButtonClick_handler_via_data_key_and_null_safe() {
		// null handler 路
		var win = buildWindow();
		var closeCount = 0;
		win.addEventListener(Event.CLOSE, function(e) closeCount++);
		win._confirmHandler = null;
		win.confirmButtonClick(clickEvent());
		Assert.equals(1, closeCount, "null handler 也关窗（:319 无条件）");

		// 数据键映射进 _confirmHandler（:441-448 有键才写）→ 点击真实触发
		var win2 = buildWindow();
		var calls = 0;
		win2.data = {direction: "x", confirmHandler: function() calls++};
		Assert.notNull(win2._confirmHandler, "confirmHandler 键映射进私有槽（:443）");
		win2.confirmButtonClick(clickEvent());
		Assert.equals(1, calls, "映射进来的 handler 被点击触发（:320-323）");
		Assert.isNull(win2._confirmHandler, "用后清空（:324）");
	}
}

// HBox 替身：真身在 eval 构造即炸（类头注 ScrollBase.ctor:49 的 null
// 算术）。createEmptyInstance 跳过 ctor/字段初始化器：elements 由测试归位
// （FarmLiteTest 先例）、visible/存取器全覆写——DisplayObject 的 x/y 覆写
// 经基类引用虚分派（探针实证），setSize 的 giftList.x=AlignUtil.middle(…)
// 写入链（:159-161）安全。
private class FakeHBox extends HBox {
	public var elements:Array<Dynamic> = [];
	public var ownW:Float = 0;
	public var ownH:Float = 0;
	public var ownX:Float = 0;
	public var ownY:Float = 0;

	private override function get_width():Float {
		return ownW;
	}

	private override function set_width(v:Float):Float {
		ownW = v;
		return v;
	}

	private override function get_height():Float {
		return ownH;
	}

	private override function set_height(v:Float):Float {
		ownH = v;
		return v;
	}

	private override function get_x():Float {
		return ownX;
	}

	private override function set_x(v:Float):Float {
		ownX = v;
		return v;
	}

	private override function get_y():Float {
		return ownY;
	}

	private override function set_y(v:Float):Float {
		ownY = v;
		return v;
	}

	public override function addElement(param1:DisplayObject):DisplayObject {
		if (elements == null) {
			elements = [];
		}
		elements.push(param1);
		return param1;
	}

	public override function removeAllElements():Void {
		elements = [];
	}
}

// height 写入捕获探针（类头注：ctor/adjustLayout 的 height=330 会被尾调
// setSize 冲掉，终值不可钉——钉写入序列）。覆写经基类引用虚分派
//（FakeTabBar/RedUpWindowTest 先例同机制）。
private class ProbeGiftWindow extends GiftWindow {
	public var heightsTaken:Array<Float> = [];

	private override function set_height(v:Float):Float {
		if (heightsTaken == null) {
			heightsTaken = [];
		}
		heightsTaken.push(v);
		return super.set_height(v);
	}
}
