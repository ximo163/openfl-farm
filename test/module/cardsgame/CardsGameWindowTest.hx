package module.cardsgame;

import com.qzone.corelib.net.RSLManager;
import common.CommonData;
import common.Settings;
import module.FarmApplication;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.system.ApplicationDomain;
import support.FakeConfigModel;
import utest.Assert;

/**
 * CardsGameWindow 纯逻辑（issue #245 write-tests，对 stub 失败）。出处：
 * legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameWindow.as
 * （行号按 FFDec 导出文件）。
 *
 * initalize 驱动法：直调 win.initalize(ev)——ev 从哑 Sprite 的
 * ADDED_TO_STAGE 派发里捕获（ev.target 非空供 BaseWindow.initalize:54 的
 * target.removeEventListener；走 openfl 派发链会撞 UIComponent 的
 * stage-null，write-tests 探针先例）。RSLManager.applicationDomain 钉
 * currentDomain：initalize 尾部 requestClass（:249-257）经 getClass 读它，
 * null 即空指针炸；钉后 hasDefinition 恒 false、getSecondUrl 无
 * secondList 表回 ""、miss 空串早退（GiftWindowTest 同款）。活动窗时间钉
 * 同 CardsGameControllerTest。
 *
 * unverified（不在单测，见收尾 JSON）：addWindow 的素材窗落位面
 * （:410-507——_window.x=-100、礼物图标 x 163→63、yellowText 两文案、
 * loginDays/giftText htmlText、9 个 addButton，全部依赖 getMaterial 真
 * 素材，eval 上素材恒 null）、onReward 的翻牌/锁牌流程（:341-393 依赖
 * _window）、addWindowTimer 的 setTimeout(10)（:307 真机延时）、
 * ActivityDHWindow/copyDHNum（:260-282/:509-516 素材 + 剪贴板）、
 * getRandomReward（:284-290 Math.random 不在单测规则内）、导航外链
 * handler、onCloseWindow（:182-204）。
 */
@:access(framework.base.Controller)
@:access(module.cardsgame.CardsGameWindow)
@:access(common.CommonData)
class CardsGameWindowTest {
	public function new() {}

	var savedDomain:ApplicationDomain;
	var savedServerTime:Float;
	var savedClientTime:Float;

	public function setup() {
		savedDomain = RSLManager.applicationDomain;
		RSLManager.applicationDomain = ApplicationDomain.currentDomain;
		savedServerTime = CommonData._serverTime;
		savedClientTime = CommonData._clientTime;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().setConfigDataModel(null);
	}

	public function teardown() {
		RSLManager.applicationDomain = savedDomain;
		CommonData._serverTime = savedServerTime;
		CommonData._clientTime = savedClientTime;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().setConfigDataModel(null);
	}

	function pinServerTime(epochSeconds:Float):Void {
		CommonData._serverTime = epochSeconds;
		CommonData._clientTime = Math.floor(Lib.getTimer() / 1000);
	}

	// 卡池配置：六普通奖位 + 三礼包位（nc_addon.php:207-222 的 id 集摘抄；
	// getCardsGameRewardIDs 只读 bid——Settings.hx:171-185，行内容从简）
	function rewardsConfig():FakeConfigModel {
		return new FakeConfigModel({
			cardsGameRewards: {
				"1": {bid: "1"},
				"2": {bid: "2"},
				"3": {bid: "3"},
				"9": {bid: "9"},
				"10": {bid: "10"},
				"12": {bid: "12"},
				"15": {bid: "15"},
				"16": {bid: "16"},
				"17": {bid: "17"}
			}
		});
	}

	function buildWindow():CardsGameWindow {
		var app = new FarmApplication();
		var ctrl = new CardsGameController();
		ctrl.m_module = new ModuleCardsGame(app);
		return new CardsGameWindow(ctrl);
	}

	// 从哑 Sprite 的 ADDED_TO_STAGE 派发捕获事件（target 非空）
	function capturedEvent():Event {
		var ev:Event = null;
		var dummy = new Sprite();
		dummy.addEventListener(Event.ADDED_TO_STAGE, function(e:Event) ev = e);
		dummy.dispatchEvent(new Event(Event.ADDED_TO_STAGE));
		return ev;
	}

	// :105-118 ctor 常量：windowName "CardsGameWindow"（Consts.as:212
	// WINDOW_NAME_CARDSGAME_WINDOW——常量本体随 implement 进 Consts.hx，
	// 字面钉值，PostWindowTest 先例）、title=""、mode=true、
	// showCloseButton=false
	public function test_ctor_window_constants() {
		var win = buildWindow();
		Assert.equals("CardsGameWindow", win.windowName);
		Assert.equals("", win.title);
		Assert.isTrue(win.mode);
		Assert.isFalse(win.showCloseButton);
	}

	// :62-89 常规 itemPos（声明位逐字）+ :518-526 drawItems 落位 +
	// :309-315 resetTempArray 挖礼包位：非活动期 initalize 不覆写网格
	public function test_initalize_regular_grid_items_and_temp_pool() {
		Settings.getInstance().loadLocalSettings({
			cardActivityStart: "3/13/2012 00:00:00",
			cardActivityEnd: "4/16/2012 00:00:00"
		});
		pinServerTime(Date.UTC(2012, 4, 1, 0, 0, 0) / 1000); // 活动结束后 → 常规
		Settings.getInstance().setConfigDataModel(rewardsConfig());
		var win = buildWindow();
		win.initalize(capturedEvent());
		var xs:Array<Int> = [-213, -119, -25];
		var ys:Array<Int> = [-46, 42, 128];
		var i = 0;
		while (i < 9) {
			var p:Dynamic = win.itemPos[i];
			Assert.equals(xs[i % 3], p.x, '常规 itemPos[$i].x');
			Assert.equals(ys[Std.int(i / 3)], p.y, '常规 itemPos[$i].y');
			var item:CardsGameWindowItem = win.itemArray[i];
			Assert.isTrue(Std.isOfType(item, CardsGameWindowItem), 'itemArray[$i] 类型');
			Assert.equals(Std.string(i), item.name, 'itemArray[$i].name（:521）');
			Assert.equals(xs[i % 3], item.x, 'itemArray[$i].x（:522）');
			Assert.equals(ys[Std.int(i / 3)], item.y, 'itemArray[$i].y（:523）');
			i++;
		}
		Assert.equals(9, win.itemArray.length);
		// resetTempArray（:309-315）：卡池挖掉 15/16/17（Consts.as:548-552）——
		// eval 的 Reflect.fields 非插入序（write-tests 探针 [1,16,17,15]），
		// 按成员断言不按序
		Assert.equals(6, win._tempArr.length);
		for (kept in [1, 2, 3, 9, 10, 12]) {
			Assert.isTrue(win._tempArr.indexOf(kept) != -1, 'tempArr 应含 ${kept}');
		}
		for (gift in [15, 16, 17]) {
			Assert.isTrue(win._tempArr.indexOf(gift) == -1, 'tempArr 不应含 ${gift}');
		}
	}

	// :209-238 活动路径：活动期内 itemPos 覆写为左移 100 的网格
	// （x∈{-313,-219,-125}，y 不变，spec note 5），瓦落位跟随新网格
	public function test_initalize_activity_grid_shifted_left_100() {
		Settings.getInstance().loadLocalSettings({
			cardActivityStart: "3/13/2012 00:00:00",
			cardActivityEnd: "4/16/2012 00:00:00"
		});
		pinServerTime(Date.UTC(2012, 2, 25, 12, 0, 0) / 1000); // 窗口中段 → 活动
		Settings.getInstance().setConfigDataModel(rewardsConfig());
		var win = buildWindow();
		win.initalize(capturedEvent());
		var xs:Array<Int> = [-313, -219, -125];
		var ys:Array<Int> = [-46, 42, 128];
		var i = 0;
		while (i < 9) {
			var p:Dynamic = win.itemPos[i];
			Assert.equals(xs[i % 3], p.x, '活动 itemPos[$i].x');
			Assert.equals(ys[Std.int(i / 3)], p.y, '活动 itemPos[$i].y');
			var item:CardsGameWindowItem = win.itemArray[i];
			Assert.equals(xs[i % 3], item.x, '活动 itemArray[$i].x');
			Assert.equals(ys[Std.int(i / 3)], item.y, '活动 itemArray[$i].y');
			i++;
		}
	}
}
