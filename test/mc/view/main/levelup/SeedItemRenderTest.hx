package mc.view.main.levelup;

import common.INI;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import mc.view.main.levelup.SeedItemRender;
import openfl.display.Sprite;
import openfl.text.TextField;
import utest.Assert;

/**
 * mc.view.main.levelup.SeedItemRender 纯逻辑（issue #90 write-tests，对
 * stub 失败）：新解锁种子条目的名字写位、图标代理装配与窝棚图标分流。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/SeedItemRender.as
 * —— GAP_ROW :12（行距常量 76——createSeedsView 经
 * AlignUtils.getPositionX_Line(i,GAP_ROW) 排位）。
 * —— setData :26-48（nameTxt.text=cName；new MaterialLoaderProxy()
 * mouseEnabled=false 后 setContent("1",cId)、x/y 取 holder 的 x/y、
 * addChildAt(_,0) 压 holder 位；GetCropID.getHouse(cId)=="窝" 取素材
 * HouseIcon1 否则 HouseIcon2——**else 是无条件缺省支**（非「棚」判等：
 * getHouse 空串/缺位也进 HouseIcon2）；图标 x=53/y=48、addChildAt(_,1)）。
 *
 * 驱动说明：ctor 直调 MaterialLib.getMaterial("Update.seedsRender") 无
 * 素材库返 null——测试经 Type.createEmptyInstance 跳过 ctor、注入
 * _data 与假 _ui（具名 TextField nameTxt + Sprite holder，holder 摆
 * x=10/y=20 锚 proxy 跟随位）。HouseIcon1/2 假面在 test root
 * （test/HouseIcon1.hx/HouseIcon2.hx——MaterialFakes 假域按名字面
 * resolveClass 取到，机制见其类头），经 anchor 静态引用拉进 eval
 * 编译表。MaterialLoaderProxy eval ctor 实证可直建（probe 容器内
 * ctor-ok）；setContent("1",cId) 的写位经 @:access 挖取
 * （FruitItemTest 同通道）。fixture 鸡 1001 house=窝 / 牛 1502 house=
 * 棚（mc-ini.xml——GetCropIDTest:178-179 同钉）；GetCropID._xml 静态
 * 缓存每次 setup 清 null（GetCropIDTest 同手法，防跨用例串扰）。
 */
@:access(mc.view.main.levelup.SeedItemRender)
@:access(mc.view.common.MaterialLoaderProxy)
@:access(mc.view.farm.GetCropID)
class SeedItemRenderTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	// HouseIcon 假面静态锚（MaterialFakes.anchor 同款两件——eval 按引用
	// 收模块，零静态引用不进编译表，resolveClass 得 null）
	static var anchor:Array<Class<Dynamic>> = [HouseIcon1, HouseIcon2];

	public function new() {}

	function setup() {
		INI.getInstance().data = Xml.parse(FIXTURE);
		GetCropID._xml = null;
		support.MaterialFakes.install();
	}

	function teardown() {
		support.MaterialFakes.reset();
	}

	function makeRender(data:Dynamic):SeedItemRender {
		var r:SeedItemRender = cast Type.createEmptyInstance(SeedItemRender);
		r._data = data;
		var ui = new Sprite();
		var nameTxt = new TextField();
		nameTxt.name = "nameTxt";
		ui.addChild(nameTxt);
		var holder = new Sprite();
		holder.name = "holder";
		holder.x = 10;
		holder.y = 20;
		ui.addChild(holder);
		r._ui = ui;
		return r;
	}

	function uiOf(r:SeedItemRender):Sprite {
		return cast Reflect.field(r, "_ui");
	}

	// nameTxt 写 cName（:28——种子名直写）
	public function test_name_txt_written() {
		var r = makeRender({cId: "1001", cName: "鸡", cLevel: 1});
		r.setData();
		Assert.equals("鸡", cast(shim.As3.childOf(uiOf(r), "nameTxt"), TextField).text);
	}

	// proxy 三件套（:29-34——setContent("1",cId) 类型串 + id 写位；
	// mouseEnabled=false；x/y 跟随 holder 的 10/20）
	public function test_proxy_content_type_one_and_position() {
		var r = makeRender({cId: "1001", cName: "鸡", cLevel: 1});
		r.setData();
		var ui = uiOf(r);
		var proxy:MaterialLoaderProxy = null;
		for (i in 0...ui.numChildren) {
			var c = ui.getChildAt(i);
			if (Std.isOfType(c, MaterialLoaderProxy)) proxy = cast c;
		}
		Assert.notNull(proxy);
		Assert.equals("1", proxy._type);
		Assert.equals(1001, proxy._id);
		Assert.isFalse(proxy.mouseEnabled);
		Assert.equals(10, proxy.x);
		Assert.equals(20, proxy.y);
	}

	// 窝图标分流（:36-40——getHouse(1001)=="窝" → HouseIcon1 假面入树，
	// x=53/y=48 写位（:43-44））
	// changed for #90 write-tests 修正（implement round 1 驳回点——eval
	// Dynamic 读 openfl 访问器恒 null 族）：icon 变量以 Dynamic 接子件时
	// `icon.x`/`icon.y` 经 Dynamic 通道读 openfl 访问器（x/y 是 get/set
	// 存取器非物理字段）恒 null——写位本身经类型化通道落位正确（probe
	// 实证：同一对象 cast(…, Sprite).x 读回 53）。断言改走类型化通道
	// 读回——循环变量 c 本就是 DisplayObject 类型，直读 c.x 即类型化
	// 通道（写读同一对象、引用保持 Dynamic 仅为类型分流）
	public function test_den_house_icon_one() {
		var r = makeRender({cId: "1001", cName: "鸡", cLevel: 1});
		r.setData();
		var ui = uiOf(r);
		var icon:openfl.display.DisplayObject = null;
		for (i in 0...ui.numChildren) {
			var c = ui.getChildAt(i);
			if (Std.isOfType(c, HouseIcon1)) icon = c;
		}
		Assert.notNull(icon);
		Assert.equals(53, icon.x);
		Assert.equals(48, icon.y);
	}

	// 棚图标分流（:40-42——getHouse(1502)=="棚" 进 else → HouseIcon2）
	public function test_shed_house_icon_two() {
		var r = makeRender({cId: "1502", cName: "牛", cLevel: 1});
		r.setData();
		var ui = uiOf(r);
		var icon:Dynamic = null;
		for (i in 0...ui.numChildren) {
			var c = ui.getChildAt(i);
			if (Std.isOfType(c, HouseIcon2)) icon = c;
		}
		Assert.notNull(icon);
	}

	// GAP_ROW 常量（:12——76 行距）
	public function test_gap_row_constant() {
		Assert.equals(76, SeedItemRender.GAP_ROW);
	}
}
