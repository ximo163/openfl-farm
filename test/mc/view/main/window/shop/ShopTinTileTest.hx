package mc.view.main.window.shop;

import com.qzone.qui.controls.Button;
import common.INI;
import mc.view.ViewEvent;
import mc.view.main.window.shop.ShopTinWindow;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopTinTile 纯逻辑（issue #89 write-tests，对
 * stub 失败）：「道具」页签瓦件容器的 appid 分缓存、过滤切换与子件点击
 * 开窗派发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopTinTile.as
 * —— groupSeeds :142-158（先重置双缓存；appid!=undefined && appid==353
 * 入 _weaponCache 否则 _normalCache——**AS3 松等**：数值 353 与字符串
 * "353" 都进武器缓存；保输入序）。
 * —— filterTypeClick :101-126（param1 null 早退；target as Button 且
 * _filterType != name 才写 _filterType；**tile null 早退在赋值之后**——
 * 空实例 tile 为 null 时 _filterType 迁移仍可观察）。
 * —— tileChildClick :128-140（tp==1 走 MissionActivityHelper 活动物通道
 * 早退——**永久 stub 不写用例**（见下）；否则 register "ShopTinWindow" +
 * WindowEvent.OPEN windowArgument=param1.data）。
 *
 * 不写用例说明：tp==1 分支调 MissionActivityHelper.buyActivityItemHydra
 * ——activities 模块永久 stub（src/module/missionActivity/MissionActivityHelper.hx
 * :30-32），write-tests 与 implement 同掷「not implemented」无法区分
 * （ShopSeedWindowTest/ShopTinWindowTest 类头同先例）。dataList setter 的
 * CommonData.shopTinPage 强制 normal 支（:68-74）依赖 mcloader 系
 * CommonData 字段（仓内 src/common/CommonData.hx 尚缺，本类 PORT-NOTE
 * 备录）——write-tests 编译面不可达，不钉。
 *
 * 驱动说明：ctor 依赖 LipiTile2/HBox（eval 撞 #2024，lesson #87）——
 * Type.createEmptyInstance 跳过；ctor 里 `_filterType = "normal"` 的初始
 * 化随之不跑，测试按 ShopTinTile.as:43 的 ctor 原值手动复位注入。
 * groupSeeds/filterTypeClick/tileChildClick 全程不触 tile（filterTypeClick
 * 的 tile null 早退恰好把路由段挡在断言面外——钉的是早退前的状态迁移）。
 */
@:access(mc.view.main.window.shop.ShopTinTile)
class ShopTinTileTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.getInstance().data = Xml.parse(FIXTURE);
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
	}

	function makeTile():ShopTinTile {
		var t:ShopTinTile = cast Type.createEmptyInstance(ShopTinTile);
		// ShopTinTile.as:43 ctor 初值——空实例 ctor 不跑，按原值复位
		t._filterType = "normal";
		return t;
	}

	function clickFromButton(name:String):MouseEvent {
		var btn = new Button();
		btn.name = name;
		var evt = new MouseEvent(MouseEvent.CLICK);
		btn.dispatchEvent(evt);
		return evt;
	}

	// groupSeeds 数值 appid（:148-153）：353 进武器缓存、其余（含缺位）
	// 进常规缓存，双缓存先重置再保序填充
	public function test_groupSeeds_partitions_numeric_appid() {
		var t = makeTile();
		var w1 = {id: 1, appid: 353};
		var n1 = {id: 2, appid: 100};
		var n2 = {id: 3};
		t.groupSeeds([w1, n1, n2]);
		Assert.equals(1, t._weaponCache.length);
		Assert.same(w1, t._weaponCache[0]);
		Assert.equals(2, t._normalCache.length);
		Assert.same(n1, t._normalCache[0]);
		Assert.same(n2, t._normalCache[1]);
	}

	// groupSeeds 字符串 appid（:148 `==` AS3 松等）："353" 与数值 353
	// 相等同进武器缓存——误翻成严格等会漏此项
	public function test_groupSeeds_string_appid_loose_equal() {
		var t = makeTile();
		t.groupSeeds([{id: 1, appid: "353"}]);
		Assert.equals(1, t._weaponCache.length);
		Assert.equals(0, t._normalCache.length);
	}

	// groupSeeds 重置语义（:144-145）：连续两次调用，第二次先清空——
	// 旧缓存不残留
	public function test_groupSeeds_resets_caches_each_call() {
		var t = makeTile();
		t.groupSeeds([{id: 1, appid: 353}, {id: 2}]);
		t.groupSeeds([{id: 3}]);
		Assert.equals(0, t._weaponCache.length);
		Assert.equals(1, t._normalCache.length);
		Assert.equals(3, Reflect.field(t._normalCache[0], "id"));
	}

	// filterTypeClick 迁移（:108-114）：normal→weapon——_filterType 先
	// 写再 tile null 早退，空实例恰可钉赋值本身
	public function test_filterTypeClick_transitions_filterType() {
		var t = makeTile();
		t.filterTypeClick(clickFromButton("weapon"));
		Assert.equals("weapon", t._filterType);
	}

	// filterTypeClick 同名闸（:108 `_filterType != _loc2_.name`）：name
	// 与现值相同整段不进——态不变
	public function test_filterTypeClick_same_name_noop() {
		var t = makeTile();
		t.filterTypeClick(clickFromButton("normal"));
		Assert.equals("normal", t._filterType);
	}

	// filterTypeClick 回切（:108-114）：weapon→normal 同样迁移（双向
	// 闸对称）
	public function test_filterTypeClick_switch_back() {
		var t = makeTile();
		t.filterTypeClick(clickFromButton("weapon"));
		t.filterTypeClick(clickFromButton("normal"));
		Assert.equals("normal", t._filterType);
	}

	// filterTypeClick null 参数（:103-106）：早退不抛、态不变
	public function test_filterTypeClick_null_event_noop() {
		var t = makeTile();
		t.filterTypeClick(null);
		Assert.equals("normal", t._filterType);
	}

	// filterTypeClick 非 Button target（:107 as 判空）：Sprite 派发
	// target as Button 得 null——态不变
	public function test_filterTypeClick_non_button_target_noop() {
		var t = makeTile();
		var sp = new Sprite();
		var evt = new MouseEvent(MouseEvent.CLICK);
		sp.dispatchEvent(evt);
		t.filterTypeClick(evt);
		Assert.equals("normal", t._filterType);
	}

	// tileChildClick（:135-139）：tp 非 1 → 注册 ShopTinWindow + OPEN
	// 派发，windowArgument 即 param1.data 本体
	public function test_tileChildClick_registers_and_opens_tin_window() {
		var t = makeTile();
		var payload = {id: 60, tp: 2, n: "罐头"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = payload;
		t.tileChildClick(e);
		Assert.equals(ShopTinWindow, WindowClassLib.getClass("ShopTinWindow"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.equals("ShopTinWindow", env.windowEvents[0].name);
		Assert.same(payload, env.windowEvents[0].arg);
	}

	// tileChildClick 缺 tp（:130 松等）：tp 缺位 != 1，同走开窗支
	public function test_tileChildClick_missing_tp_opens_window() {
		var t = makeTile();
		var payload = {id: 60, n: "罐头"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = payload;
		t.tileChildClick(e);
		Assert.equals("ShopTinWindow", env.windowEvents[0].name);
		Assert.same(payload, env.windowEvents[0].arg);
	}
}
