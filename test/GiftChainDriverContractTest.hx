package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 新手礼包链 nodeboot 驱动三件套的数据契约门（issue #125 write-tests——
 * 三件套都不存在，本文件**预期失败**，HarvestAllScenarioContractTest 先例）：
 * ① tools/nodeboot/drive-giftchain.mjs 驱动脚本（drive-chain9.mjs 先例的
 * --drive 形态）；②③ 两个 Feast 应答 fixture（nodeboot.mjs --drive 时按
 * mod/act 精确应答的 fixtures/mync-<mod>-<act>.json 命名契约）。
 *
 * 链路出处（驱动断言面的全部依据）：
 * - 引导关闭：help0316_fla/page5_1.as:28 closeButtonClick 派发
 *   `new Event("closeEvent", true)`（bubbles=true，全引导唯一冒泡点，
 *   handbook/architecture/tasks.md）→ WelcomeView.as:66 onGuideFinished →
 *   `app.dispatchEvent(new Event(Consts.MSG_ACCEPT_NEW_GIFT))` :67 →
 *   UIController.as:343-346 onAcceptNewGift → model.loadEveryDayGift →
 *   UIToolsModel.as:379-392 NetHelper.sendRequest(CMD_GET_EVERYDAY_GIFT)
 *   ——cmd44 Feast/getPackageList（CommandDefs，issue #125 描述的 cmd44）
 *   → 应答进 ShortcutBar.as:237-247 onEverydayGiftLoaded：补 big=false +
 *   confirmHandler 后 openWindow(Consts.WINDOW_NAME_GIFT, data)；
 * - 窗内容：feast_getpackagelist.php:5-7 taskid==0 新手分支 echo 逐字——
 *   direction 含「亲爱的用户admin」（uname 取 uid=1 快照 'admin'，
 *   legacy/snapshot/initialized.sql；mync-user-run.json user.userName 同值）、
 *   title "新手礼包"、item 两条 [{"eNum":4,"eParam":1,"eType":3},
 *   {"eNum":2,"eParam":7,"eType":1}]（标签端到端「化肥×4」「番茄×2」：
 *   GetCropID.as:44-58 化肥 + nc_data.php:6026 crops[7] 番茄，
 *   GiftItemTest 钉过的装配）、vipItem 是 JSON 空串 ""（非数组——客户端
 *   GiftWindow.as:433 的 is Array 判 false，VIP 列不出）；
 * - 确认链：点击 confirmButton → GiftWindow.as:317-325 confirmButtonClick
 *   （close() + confirmHandler()）→ ShortcutBar.as:249-348 onClicked 系的
 *   giftWindowConfirmHandler → mod=Feast&act=getPackage 请求——应答按
 *   feast_getpackage.php:12-17 taskid==0 分支 die 逐字（注意 vipItem 在这
 *   份应答里是 JSON 数组 []，与 getpackagelist 的空串形状不同，照抄不改）。
 *
 * issue #125 的交互说明：#108 的引导关闭场景基线若先落地，真窗弹出改变
 * 关窗后的帧——按 #113 纪律走基线漂移复核（写进 PR 说明，非本门内容）。
 */
class GiftChainDriverContractTest {
	static final DRIVER_PATH:String = "tools/nodeboot/drive-giftchain.mjs";
	static final LIST_FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-Feast-getPackageList.json";
	static final PACKAGE_FIXTURE_PATH:String = "tools/nodeboot/fixtures/mync-Feast-getPackage.json";

	public function new() {}

	static function loadText(path:String, what:String):String {
		if (!FileSystem.exists(path)) {
			Assert.fail('${what}缺失：${path}（issue #125 交付物，由实现阶段生成）');
			return null;
		}
		return File.getContent(path);
	}

	static function loadJson(path:String, what:String):Dynamic {
		var text = loadText(path, what);
		if (text == null) {
			return null;
		}
		return Json.parse(text);
	}

	// ---------------------------------------------------------------- fixture 侧

	// getPackageList fixture 逐字钉（feast_getpackagelist.php:5-7 taskid==0
	// echo；uid=1 快照 taskid=0 已核实走新手分支，legacy/snapshot/
	// initialized.sql——uname 'admin' 嵌进 direction）
	public function test_getpackagelist_fixture_matches_php_echo_verbatim() {
		var fixture:Dynamic = loadJson(LIST_FIXTURE_PATH, "getPackageList 应答 fixture");
		if (fixture == null) {
			return;
		}
		Assert.equals('<font color="#0099ff">亲爱的用户admin：</font><br>  欢迎你加入《QQ农场》大家庭，我们为你准备了以下礼包：',
			Reflect.field(fixture, "direction"),
			"direction 逐字（feast_getpackagelist.php:6 echo 模板 + uid=1 uname 'admin'，initialized.sql；\"<br>  欢迎\" 里 br 后两个空格是 echo 原文）");
		Assert.equals("新手礼包", Reflect.field(fixture, "title"),
			"title=新手礼包（feast_getpackagelist.php:6 echo 字面）");
		Assert.equals(0, Reflect.field(fixture, "vip"), "vip=0（echo 字面）");
		var item:Array<Dynamic> = cast Reflect.field(fixture, "item");
		Assert.notNull(item, "item 是数组");
		if (item == null) {
			return;
		}
		Assert.equals(2, item.length, "item 恰两条（echo 字面数组）");
		if (item.length != 2) {
			return;
		}
		var expected:Array<Dynamic> = [{eNum: 4, eParam: 1, eType: 3}, {eNum: 2, eParam: 7, eType: 1}];
		for (i in 0...2) {
			Assert.equals(expected[i].eNum, Reflect.field(item[i], "eNum"), 'item[$i].eNum（echo 第一条化肥×4/第二条番茄×2，Int 面）');
			Assert.equals(expected[i].eParam, Reflect.field(item[i], "eParam"), 'item[$i].eParam（eType 3=TOOL eParam 1 化肥/eType 1=SEED eParam 7 番茄）');
			Assert.equals(expected[i].eType, Reflect.field(item[i], "eType"), 'item[$i].eType（3=ITEM_TYPE_TOOL/1=ITEM_TYPE_SEED，Consts.as）');
		}
		Assert.equals("", Reflect.field(fixture, "vipItem"),
			'vipItem 是 JSON 空串 "" 不是数组（echo 字面 "vipItem":""——客户端 GiftWindow.as:433 is Array 判 false，VIP 列不出；形状差异不许「顺手修」成数组）');
		Assert.isTrue(Std.isOfType(Reflect.field(fixture, "vipItem"), String), "vipItem 类型必须是 String（不是 []）");
		Assert.equals("VIP用户应用游戏特权，可享受牧场试用奖励<br>每天登录还可获赠一份惊喜 ",
			Reflect.field(fixture, "vipText"),
			"vipText 逐字（echo 字面，句尾带空格）");
	}

	// getPackage fixture 逐字钉（feast_getpackage.php:12-17 taskid==0 分支
	// die——注意这份 echo 的 vipItem 是 JSON 数组 []，与 getpackagelist 的
	// "" 形状不同，逐字照抄）
	public function test_getpackage_fixture_matches_php_die_verbatim() {
		var fixture:Dynamic = loadJson(PACKAGE_FIXTURE_PATH, "getPackage 应答 fixture");
		if (fixture == null) {
			return;
		}
		Assert.equals("", Reflect.field(fixture, "direction"), "direction=\"\"（feast_getpackage.php:16 die 字面）");
		Assert.equals("", Reflect.field(fixture, "title"), "title=\"\"（die 字面）");
		Assert.equals(0, Reflect.field(fixture, "vip"), "vip=0（die 字面）");
		Assert.equals("", Reflect.field(fixture, "vipText"), "vipText=\"\"（die 字面）");
		var vipItem:Dynamic = Reflect.field(fixture, "vipItem");
		Assert.isTrue(Std.isOfType(vipItem, Array),
			"vipItem 是 JSON 数组 []（die 字面 \"vipItem\":[]——与 getpackagelist 的空串形状不同，逐字照抄不改）");
		if (Std.isOfType(vipItem, Array)) {
			Assert.equals(0, (vipItem : Array<Dynamic>).length, "vipItem 空数组");
		}
		var item:Array<Dynamic> = cast Reflect.field(fixture, "item");
		Assert.notNull(item, "item 是数组");
		if (item == null) {
			return;
		}
		Assert.equals(2, item.length, "item 恰两条（die 字面——PHP 落库 tools[1]+=4/package[7]+=2 的同形状回显）");
		if (item.length != 2) {
			return;
		}
		Assert.equals(4, Reflect.field(item[0], "eNum"), "第一条 eNum=4（die 字面）");
		Assert.equals(1, Reflect.field(item[0], "eParam"), "第一条 eParam=1");
		Assert.equals(3, Reflect.field(item[0], "eType"), "第一条 eType=3");
		Assert.equals(2, Reflect.field(item[1], "eNum"), "第二条 eNum=2");
		Assert.equals(7, Reflect.field(item[1], "eParam"), "第二条 eParam=7");
		Assert.equals(1, Reflect.field(item[1], "eType"), "第二条 eType=1");
	}

	// ---------------------------------------------------------------- 驱动脚本侧

	// 驱动是 --drive 形态（nodeboot.mjs 头注：动态 import + await default(ctx)），
	// 经 __openflFarmDrive 句柄驱动（shim/Harness.hx——构建产物把 Haxe 类关进
	// IIFE 闭包，node 侧只有这里拿得到 stage 与 MouseEvent，drive-chain9.mjs
	// 头注同述）
	public function test_driver_is_nodeboot_drive_shape() {
		var text = loadText(DRIVER_PATH, "新手礼包链驱动脚本");
		if (text == null) {
			return;
		}
		Assert.isTrue(text.indexOf("export default") >= 0,
			"default 导出（nodeboot --drive 的 import 契约，drive-chain9.mjs 同款）");
		Assert.isTrue(text.indexOf("__openflFarmDrive") >= 0,
			"经 window.__openflFarmDrive 句柄驱动（shim/Harness.hx；// issue #125 点名）");
	}

	// 驱动走真实关闭链点击引导第 5 页 closeButton2（page5_1.as:28 的
	// bubbles=true 冒泡是全链唯一入口——直派 closeEvent 不算真实链，
	// // issue #125 点名「真实点击……走真关闭链」），并断言两条 mync 请求
	public function test_driver_clicks_closebutton2_and_asserts_feast_requests() {
		var text = loadText(DRIVER_PATH, "新手礼包链驱动脚本");
		if (text == null) {
			return;
		}
		Assert.isTrue(text.indexOf("closeButton2") >= 0,
			"点击引导第 5 页 closeButton2（help0316_fla/page5_1.as:28 closeButtonClick 的按钮真名；// issue #125 点名）");
		Assert.isTrue(text.indexOf("getPackageList") >= 0,
			"断言 mod=Feast&act=getPackageList 请求出现（UIToolsModel.as:379-392 loadEveryDayGift → CMD_GET_EVERYDAY_GIFT；// issue #125 点名）");
		Assert.isTrue(text.indexOf("getPackage") >= 0,
			"断言 mod=Feast&act=getPackage 请求发出（confirmButtonClick → giftWindowConfirmHandler 链；// issue #125 点名）");
		Assert.isTrue(text.indexOf("myncLog") >= 0,
			"请求断言基于 myncLog（nodeboot --drive 的 ctx 契约，nodeboot.mjs 头注）");
	}

	// 驱动的窗内容四断言字面在脚本里出现（判定面与 fixture/PHP echo 同源——
	// 钉字面即钉判定口径，实现侧改文案即红）
	public function test_driver_asserts_window_content_literals() {
		var text = loadText(DRIVER_PATH, "新手礼包链驱动脚本");
		if (text == null) {
			return;
		}
		Assert.isTrue(text.indexOf("新手礼包") >= 0,
			"断言窗标题「新手礼包」（feast_getpackagelist.php:6 echo title；// issue #125 点名）");
		Assert.isTrue(text.indexOf("亲爱的用户admin") >= 0,
			"断言 direction 含「亲爱的用户admin」（echo 模板 + uid=1 uname；// issue #125 点名）");
		Assert.isTrue(text.indexOf("化肥×4") >= 0,
			"断言第一条目标签「化肥×4」（eType 3 TOOL 化肥 GetCropID.as:44-58 + eNum 4；// issue #125 点名）");
		Assert.isTrue(text.indexOf("番茄×2") >= 0,
			"断言第二条目标签「番茄×2」（eType 1 SEED crops[7] 番茄 nc_data.php:6026 + eNum 2；// issue #125 点名）");
		Assert.isTrue(text.indexOf("confirmButton") >= 0,
			"点击 confirmButton 走确认链（GiftWindow.as:317-325 confirmButtonClick；// issue #125 点名）");
	}
}
