package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiTile2;
import com.qzone.qui.controls.Button;
import common.INI;
import mc.model.MData;
import mc.view.ViewEvent;
import mc.view.main.window.shop.ShopSeedWindow;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopSeedTile 纯逻辑（issue #89 write-tests，对
 * stub 失败）：「幼仔」页签瓦件容器的窝棚温馨提示、过滤模式排版参数与
 * 子件点击开窗派发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopSeedTile.as
 * —— checkAnimal :408-432（窝位 getAnimalNum(house1,"窝")-animal1、棚位
 * getAnimalNum(house2,"棚")-animal2，四位组合互斥写 alertTxt2.htmlText：
 * 双满 :416-418「温馨提示：<b>窝</b>已经住满了，<b>棚</b>已经住满了」；
 * 棚满窝有余 :420-422「温馨提示：您还可以领养<b>"+loc6+"</b>只住<b>窝</b>
 * 的动物，<b>棚</b>已经住满了」；窝满棚有余 :424-426；双有余 :428-430；
 * AS3 Number 拼字符串——整数位无小数点）。
 * 容量档位出处 MainData.as:859-885（窝 1→2、2→3、≥3→+2；棚非 0→+2、0→0）。
 * —— vipAnimalHandler :280-342（limitSales :314-327：_needsAotoPosition
 * false、tile.y=tileLoc、height=300、colAmount=3、itemWidth=154、
 * itemHeight=240、隐 _vipMc、mainCommand.getSeedInfo()；其余模式
 * :328-341：同复位但 colAmount=5、itemWidth=90、itemHeight=98、
 * _needsAotoPosition true；getSeedInfo 发帖出处 MainCommand.as:632-642
 * postRequest2 "cgi_get_animals"）。
 * —— filterTypeClick :270-278（target as Button → mainData.seedType=
 * name + vipAnimalHandler(name)）。
 * —— tileChildClick :344-351（register "ShopSeedWindow" + WindowEvent.
 * OPEN windowName/ windowArgument=param1.data 经 ViewControl 派发）。
 *
 * 驱动说明：ctor 依赖 LipiTile2/HBox（eval 撞 LipiContainer 自加 #2024
 * 底座缺陷，lesson #87）——Type.createEmptyInstance 跳过 ctor，字段按
 * 需 @:access 注入（alertTxt2 注 new TextField()；tile 注空实例
 * LipiTile2——colAmount/itemWidth/itemHeight 是裸字段写（LipiTile2.hx
 * :156-192）、height 是 LipiUIComponent.hx:74-79 裸写，probe 实证空实例
 * 安全；**y 是 openfl DisplayObject 变换写，空实例 __transform 未初始化
 * 必崩**（probe 实证）——而且崩点在被测方法体内：vipAnimalHandler 两支
 * 都在排版参数写入前先 tile.y=tileLoc（:317/:331），首写即 NPE，躲不
 * 掉。按 lesson #42 登记防法注入后补 Reflect.setField(tile,
 * "__transform", new Matrix())（DiyMouseTipTest 同款），y 可读写，
 * tileLoc=48 的定位写随之进钉面）。checkAnimal 直读 MData 单例 host，
 * 无需注入 mainData。
 * filterTypeClick 经真 Button dispatch 构建带 target 的 MouseEvent
 *（Event.target 只经 dispatch 置位；**同一事件实例不可复用**——再派发
 * 会改写 target，probe 实证，故每次现派现取）。getSeedInfo 有缓存闸
 *（seedInfo 非空且 cacheSeedsData 非空时不发帖），setup 清
 * mainData.seedInfo 保发帖路。vipAnimal 分支建 _vipMc/LoadManager 素材
 * 队列——write-tests 不钉（显示/素材装配面，implement 后同样不属纯逻辑
 * 单测）。
 *
 * changed for #89（attempt 3，review 驳回点）：vipAnimalHandler/
 * filterTypeClick 三用例的空实例 LipiTile2 原缺 __transform——首行
 * tile.y=tileLoc（:317/:331）即 "field access on null"（lesson #42
 * 登记坑，attempt-1 忠实实现实测崩于 ShopSeedTile.hx:215），按登记
 * 防法补 Matrix，并顺手 Assert.floatEquals(48, tile.y) 钉 tileLoc。
 */
@:access(mc.view.main.window.shop.ShopSeedTile)
class ShopSeedTileTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.getInstance().data = Xml.parse(FIXTURE);
		var md = MData.getInstance().mainData;
		md.host = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		md.seedInfo = null;
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
	}

	function hostWith(extra:Dynamic):Void {
		var base:Dynamic = {
			"uId": "100", "money": "5000", "exp": 200, "userName": "me",
			"yellowstatus": 0, "yellowlevel": 0,
			"house1": 1, "house2": 1, "animal1": 0, "animal2": 0, "animalFood": 0
		};
		for (k in Reflect.fields(extra)) {
			Reflect.setField(base, k, Reflect.field(extra, k));
		}
		MData.getInstance().mainData.host = base;
	}

	function makeTile():ShopSeedTile {
		var t:ShopSeedTile = cast Type.createEmptyInstance(ShopSeedTile);
		t.alertTxt2 = new TextField();
		return t;
	}

	// 经真 Button 构建带 target 的 MouseEvent——filterTypeClick 读
	// param1.target as Button，eval 的 target 只经 dispatch 置位
	function clickFromButton(name:String):MouseEvent {
		var btn = new Button();
		btn.name = name;
		var evt = new MouseEvent(MouseEvent.CLICK);
		btn.dispatchEvent(evt);
		return evt;
	}

	// 非 Button 的 target：Sprite 派发
	function clickFromSprite():MouseEvent {
		var sp = new Sprite();
		var evt = new MouseEvent(MouseEvent.CLICK);
		sp.dispatchEvent(evt);
		return evt;
	}

	// checkAnimal 双满（:416-418）：窝 1 级容量 2、animal1=2 → loc6=0；
	// 棚 1 级容量 3、animal2=3 → loc7=0——双 0 走首支
	public function test_checkAnimal_both_full() {
		hostWith({"animal1": 2, "animal2": 3});
		var t = makeTile();
		t.checkAnimal();
		Assert.equals("温馨提示：<b>窝</b>已经住满了，<b>棚</b>已经住满了", t.alertTxt2.htmlText);
	}

	// checkAnimal 棚满窝有余（:420-422）：窝 1 级容量 2、animal1=0 → loc6=2；
	// 棚满 loc7=0——loc6 以 AS3 Number 拼串（整数 2 无小数点）
	public function test_checkAnimal_house_free_peng_full() {
		hostWith({"animal1": 0, "animal2": 3});
		var t = makeTile();
		t.checkAnimal();
		Assert.equals("温馨提示：您还可以领养<b>2</b>只住<b>窝</b>的动物，<b>棚</b>已经住满了", t.alertTxt2.htmlText);
	}

	// checkAnimal 窝满棚有余（:424-426）：窝满 loc6=0；棚 1 级容量 3、
	// animal2=1 → loc7=2
	public function test_checkAnimal_wo_full_peng_free() {
		hostWith({"animal1": 2, "animal2": 1});
		var t = makeTile();
		t.checkAnimal();
		Assert.equals("温馨提示：您还可以领养<b>2</b>只住<b>棚</b>的动物，<b>窝</b>已经住满了", t.alertTxt2.htmlText);
	}

	// checkAnimal 双有余（:428-430）：窝 2 级容量 3、animal1=1 → loc6=2；
	// 棚 1 级容量 3、animal2=2 → loc7=1
	public function test_checkAnimal_both_free() {
		hostWith({"house1": 2, "animal1": 1, "animal2": 2});
		var t = makeTile();
		t.checkAnimal();
		Assert.equals("温馨提示：您还可以领养<b>2</b>只住<b>窝</b>的动物，<b>1</b>只住<b>棚</b>的动物", t.alertTxt2.htmlText);
	}

	// checkAnimal 棚未建（MainData.as:881-883）：house2=0 → 棚容量 0、
	// loc7=0-0=0 按「棚满」并入分支（窝有余时落棚满支文案）
	public function test_checkAnimal_peng_not_built_counts_full() {
		hostWith({"house2": 0, "animal2": 0, "animal1": 0});
		var t = makeTile();
		t.checkAnimal();
		Assert.equals("温馨提示：您还可以领养<b>2</b>只住<b>窝</b>的动物，<b>棚</b>已经住满了", t.alertTxt2.htmlText);
	}

	// vipAnimalHandler limitSales 排版（:314-327）：colAmount=3、
	// itemWidth=154、itemHeight=240、height=300、_needsAotoPosition=
	// false、tile.y=tileLoc=48（:317），并发 getSeedInfo → cgi_get_animals
	public function test_vipAnimalHandler_limitSales_layout_and_post() {
		var t = makeTile();
		var tile:LipiTile2 = cast Type.createEmptyInstance(LipiTile2);
		// lesson #42：空实例 __transform 未初始化，被测方法首行
		// tile.y=tileLoc 即 NPE——补 Matrix（登记防法）
		Reflect.setField(tile, "__transform", new Matrix());
		t.tile = tile;
		t.tileLoc = 48;
		t._needsAotoPosition = true;
		t.vipAnimalHandler("limitSales");
		Assert.isFalse(t._needsAotoPosition);
		Assert.floatEquals(48, tile.y);
		Assert.floatEquals(300, tile.height);
		Assert.equals(3, tile.colAmount);
		Assert.floatEquals(154, tile.itemWidth);
		Assert.floatEquals(240, tile.itemHeight);
		Assert.equals("cgi_get_animals", env.rec.postedUrl);
	}

	// vipAnimalHandler normal 排版（:328-341 else 支）：colAmount=5、
	// itemWidth=90、itemHeight=98、_needsAotoPosition=true、tile.y=
	// tileLoc=48（:331）——normal 与 restaurant 同走 else，取 normal 钉
	public function test_vipAnimalHandler_normal_layout_and_post() {
		var t = makeTile();
		var tile:LipiTile2 = cast Type.createEmptyInstance(LipiTile2);
		// lesson #42：同上——else 支首行也是 tile.y=tileLoc
		Reflect.setField(tile, "__transform", new Matrix());
		t.tile = tile;
		t.tileLoc = 48;
		t._needsAotoPosition = false;
		t.vipAnimalHandler("normal");
		Assert.isTrue(t._needsAotoPosition);
		Assert.floatEquals(48, tile.y);
		Assert.floatEquals(300, tile.height);
		Assert.equals(5, tile.colAmount);
		Assert.floatEquals(90, tile.itemWidth);
		Assert.floatEquals(98, tile.itemHeight);
		Assert.equals("cgi_get_animals", env.rec.postedUrl);
	}

	// filterTypeClick（:270-278）：Button target → seedType 写 name 且
	// 按 name 走 vipAnimalHandler——limitSales 支落 3 列排版 + 发帖
	public function test_filterTypeClick_sets_seedType_and_routes() {
		var t = makeTile();
		t.mainData = MData.getInstance().mainData;
		var tile:LipiTile2 = cast Type.createEmptyInstance(LipiTile2);
		// lesson #42：路由进 limitSales 支后同样先写 tile.y=tileLoc
		Reflect.setField(tile, "__transform", new Matrix());
		t.tile = tile;
		t.tileLoc = 48;
		t.filterTypeClick(clickFromButton("limitSales"));
		Assert.equals("limitSales", MData.getInstance().mainData.seedType);
		Assert.equals(3, tile.colAmount);
		Assert.equals("cgi_get_animals", env.rec.postedUrl);
	}

	// filterTypeClick 非 Button target（:272 `_loc2_` 判空）：Sprite 派发
	// 的点击 as Button 得 null——seedType 不动、零发帖
	public function test_filterTypeClick_non_button_target_noop() {
		var t = makeTile();
		t.mainData = MData.getInstance().mainData;
		MData.getInstance().mainData.seedType = "normal";
		t.filterTypeClick(clickFromSprite());
		Assert.equals("normal", MData.getInstance().mainData.seedType);
		Assert.equals(0, env.rec.postCount);
	}

	// tileChildClick（:344-351）：注册 ShopSeedWindow + OPEN 派发，
	// windowArgument 即 param1.data 本体
	public function test_tileChildClick_registers_and_opens_seed_window() {
		var t = makeTile();
		var payload = {cId: "1001", cName: "小鸡"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = payload;
		t.tileChildClick(e);
		Assert.equals(ShopSeedWindow, WindowClassLib.getClass("ShopSeedWindow"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.equals("ShopSeedWindow", env.windowEvents[0].name);
		Assert.same(payload, env.windowEvents[0].arg);
	}
}
