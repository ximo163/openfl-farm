package mc.view.farm;

import mc.model.MData;
import mc.model.MainData;
import mc.view.common.Tool_Wild;
import mc.view.farm.ToolBar;
import mc.view.farm.toolBar.Tool_Arrow;
import mc.view.farm.toolBar.Tool_ClearBB;
import mc.view.farm.toolBar.Tool_Flapper;
import mc.view.farm.toolBar.Tool_Fly;
import mc.view.farm.toolBar.Tool_Pack;
import mc.view.farm.toolBar.Tool_ShengChan;
import mc.view.farm.toolBar.Tool_ShouHuoAll;
import mc.view.farm.toolBar.Tool_Theft;
import mc.view.farm.toolBar.Tool_Tools;
import mc.view.main.cursor.Cursor;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;
import utest.Assert;

/**
 * mc.view.farm.ToolBar 纯逻辑（issue #92 write-tests，对 stub 失败）：
 * 主工具条的光标路由/双击开关语义/packClick·toolsClick·beast 派发/
 * 野兽闸早退/autoCursor 尾写/showMe 显隐/setPosition 步进布局。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/ToolBar.as
 * —— toolClick :83-161（currentTarget 逐件身份比较：Arrow 直进
 *   "CursorArrow" :86-89；ShengChan/Theft/Fly/Flapper 四件是往返开关
 *   ——Cursor.name 已等于自名则回 "CursorArrow" :91-131；Pack 进
 *   CursorArrow + 派 "packClick" :118-121；ClearBB 无开关直进
 *   "Cursor_ClearBB" :132-135；Tools 只派 "toolsClick" 不改光标
 *   :136-139；ShouHuoAll 直进 "Cursor_ShouHuoAll" :140-143；Wild 先过
 *   checkWildOpen——false 时**在尾段之前 return**：autoCursor 不写、
 *   stopPropagation 不执行 :144-153；尾段恒写 MainData.autoCursor =
 *   false + stopPropagation :159-160）；
 * —— checkWildOpen :168-185（wildOpen 位真 → 直返 true 不过闸）；
 * —— showMe setter :197-204（Fly.visible=!p、ShengChan.visible=p、
 *   Theft.visible=!p + setPosition）；
 * —— setPosition :206-230（[Arrow,Pack,Fly,Flapper,ClearBB,Tools,
 *   Wild,ShengChan,Theft,ShouHuoAll] 十件固定序、visible 件 x 从 15
 *   起步进 52、y=5、width=_loc1_+12）。
 *
 * 驱动说明：ctor 装配素材/监听（stub 期掷）——测试经
 * Type.createEmptyInstance 跳过 ctor，@:access 注入十件工具的空实例
 * （工具件自身 ctor 亦 stub 掷——同法空实例 + __transform 补 Matrix
 * （MouseTipTest 先例）使坐标可读写）。MouseEvent 经 Reflect 写
 * currentTarget（SellCropWindowTest 同款手法）。Cursor.name/
 * MainData.autoCursor 静态位 setup/teardown 显式归位。
 */
@:access(mc.view.farm.ToolBar)
class ToolBarTest {
	public function new() {}

	function setup() {
		Cursor.name = "";
		Cursor.preName = "";
		Cursor.cursorArgument = null;
		MainData.autoCursor = true;
	}

	function teardown() {
		Cursor.name = "";
		Cursor.preName = "";
		Cursor.cursorArgument = null;
		MainData.autoCursor = true;
	}

	function emptyTool(cls:Class<Dynamic>):Dynamic {
		var t:Dynamic = Type.createEmptyInstance(cls);
		Reflect.setField(t, "__transform", new Matrix());
		return t;
	}

	// 装配工具条空实例：十件注入 + 监听无涉（toolClick 直调不走监听链）
	function makeBar():ToolBar {
		var bar:ToolBar = cast Type.createEmptyInstance(ToolBar);
		Reflect.setField(bar, "__transform", new Matrix());
		bar.aTool_Arrow = cast emptyTool(Tool_Arrow);
		bar.aTool_Pack = cast emptyTool(Tool_Pack);
		bar.aTool_Fly = cast emptyTool(Tool_Fly);
		bar.aTool_Flapper = cast emptyTool(Tool_Flapper);
		bar.aTool_ClearBB = cast emptyTool(Tool_ClearBB);
		bar.aTool_Tools = cast emptyTool(Tool_Tools);
		bar.aTool_Wild = cast emptyTool(Tool_Wild);
		bar.aTool_ShengChan = cast emptyTool(Tool_ShengChan);
		bar.aTool_Theft = cast emptyTool(Tool_Theft);
		bar.aTool_ShouHuoAll = cast emptyTool(Tool_ShouHuoAll);
		return bar;
	}

	function clickOn(target:Dynamic):MouseEvent {
		var e = new MouseEvent(MouseEvent.CLICK);
		Reflect.setField(e, "currentTarget", target);
		return e;
	}

	// Arrow 直进 CursorArrow + 尾段 autoCursor=false（:86-89/:159-160）
	public function test_toolClick_arrow_cursor_and_autoCursor() {
		var bar = makeBar();
		var hits = 0;
		bar.addEventListener("packClick", function(e:Event) hits++);
		bar.toolClick(clickOn(bar.aTool_Arrow));
		Assert.equals("CursorArrow", Cursor.name);
		Assert.isFalse(MainData.autoCursor);
		Assert.equals(0, hits);
	}

	// ShengChan 往返开关（:91-98）：首击进 Cursor_ShengChan，再击回
	// CursorArrow
	public function test_toolClick_shengchan_toggle() {
		var bar = makeBar();
		bar.toolClick(clickOn(bar.aTool_ShengChan));
		Assert.equals("Cursor_ShengChan", Cursor.name);
		bar.toolClick(clickOn(bar.aTool_ShengChan));
		Assert.equals("CursorArrow", Cursor.name);
	}

	// Theft 往返开关（:99-106）
	public function test_toolClick_theft_toggle() {
		var bar = makeBar();
		bar.toolClick(clickOn(bar.aTool_Theft));
		Assert.equals("Cursor_Theft", Cursor.name);
		bar.toolClick(clickOn(bar.aTool_Theft));
		Assert.equals("CursorArrow", Cursor.name);
	}

	// Pack 进 CursorArrow 并派 packClick（:118-121）
	public function test_toolClick_pack_dispatches_packClick() {
		var bar = makeBar();
		var hits = 0;
		bar.addEventListener("packClick", function(e:Event) hits++);
		bar.toolClick(clickOn(bar.aTool_Pack));
		Assert.equals("CursorArrow", Cursor.name);
		Assert.equals(1, hits);
	}

	// Fly/Flapper 往返开关（:123-131）
	public function test_toolClick_fly_flapper_toggle() {
		var bar = makeBar();
		bar.toolClick(clickOn(bar.aTool_Fly));
		Assert.equals("Cursor_Fly", Cursor.name);
		bar.toolClick(clickOn(bar.aTool_Flapper));
		Assert.equals("Cursor_Flapper", Cursor.name);
		bar.toolClick(clickOn(bar.aTool_Flapper));
		Assert.equals("CursorArrow", Cursor.name);
	}

	// ClearBB 无开关：连击两次恒 Cursor_ClearBB（:132-135——原文无
	// toggle 分支）
	public function test_toolClick_clearbb_no_toggle() {
		var bar = makeBar();
		bar.toolClick(clickOn(bar.aTool_ClearBB));
		Assert.equals("Cursor_ClearBB", Cursor.name);
		bar.toolClick(clickOn(bar.aTool_ClearBB));
		Assert.equals("Cursor_ClearBB", Cursor.name);
	}

	// Tools 只派 toolsClick 不改光标（:136-139）
	public function test_toolClick_tools_only_dispatches() {
		var bar = makeBar();
		var hits = 0;
		bar.addEventListener("toolsClick", function(e:Event) hits++);
		bar.toolClick(clickOn(bar.aTool_Tools));
		Assert.equals(1, hits);
		Assert.equals("", Cursor.name);
	}

	// ShouHuoAll 直进 Cursor_ShouHuoAll（:140-143）
	public function test_toolClick_shouhuoall_cursor() {
		var bar = makeBar();
		bar.toolClick(clickOn(bar.aTool_ShouHuoAll));
		Assert.equals("Cursor_ShouHuoAll", Cursor.name);
	}

	// Wild 闸通过：进 CursorArrow 并派 beast（:144-153，wildOpen 位真
	// 直返 true——checkWildOpen :168-171）
	public function test_toolClick_wild_open_dispatches_beast() {
		var bar = makeBar();
		bar.wildOpen = true;
		var hits = 0;
		bar.addEventListener("beast", function(e:Event) hits++);
		bar.toolClick(clickOn(bar.aTool_Wild));
		Assert.equals("CursorArrow", Cursor.name);
		Assert.equals(1, hits);
		Assert.isFalse(MainData.autoCursor);
	}

	// Wild 闸拒绝早退（:146-150——checkWildOpen==false 时 return 在尾段
	// 之前：autoCursor 保持 true、光标不写）。wildOpen=false 且宿主不
	// 满足开放条件（host 缺省 null 数据面 → 各开放表达式假）时走
	// alertWindow 支路——此用例只钉早退语义，闸内分流由后续用例负责
	public function test_toolClick_wild_closed_returns_before_tail() {
		var bar = makeBar();
		bar.wildOpen = false;
		// host 注入全不开放的宿主面：wild 未开、expLv!=9999 → 走等级
		// 拦截文案支路（:176-180）——MainData.host setter 已充真身可写
		// （host 闸断言的精确文案进出 MainCommand.alertWindow 窗链，
		// 不属本条——本条只钉「早退」）
		MData.getInstance().mainData.host = {uId: "900", expLv: 1, yellowstatus: 0, yellowlevel: 0, flv: 0};
		Cursor.name = "Cursor_ShengChan";
		bar.toolClick(clickOn(bar.aTool_Wild));
		Assert.equals("Cursor_ShengChan", Cursor.name);
		Assert.isTrue(MainData.autoCursor);
		MData.getInstance().mainData.host = null;
	}

	// showMe=true（自家庄园视角）：ShengChan 显、Fly/Theft 隐
	// （:197-204）
	public function test_showMe_true_visibility() {
		var bar = makeBar();
		bar.showMe = true;
		Assert.isTrue(bar.aTool_ShengChan.visible);
		Assert.isFalse(bar.aTool_Fly.visible);
		Assert.isFalse(bar.aTool_Theft.visible);
	}

	// showMe=false（好友庄园视角）：Fly/Theft 显、ShengChan 隐
	// （:197-204）
	public function test_showMe_false_visibility() {
		var bar = makeBar();
		bar.showMe = false;
		Assert.isFalse(bar.aTool_ShengChan.visible);
		Assert.isTrue(bar.aTool_Fly.visible);
		Assert.isTrue(bar.aTool_Theft.visible);
	}

	// setPosition 步进布局（:206-230——十件固定序、visible 件 x 从 15
	// 起步进 52、y=5、width=_loc1_+12）。工具条宽 = 末件 x + 52 再 +12：
	// 例：全显 10 件 → 末件 x=15+9*52=483、width=483+52+12=547
	public function test_setPosition_step_layout() {
		var bar = makeBar();
		for (t in [
			bar.aTool_Arrow, bar.aTool_Pack, bar.aTool_Fly, bar.aTool_Flapper,
			bar.aTool_ClearBB, bar.aTool_Tools, bar.aTool_Wild,
			bar.aTool_ShengChan, bar.aTool_Theft, bar.aTool_ShouHuoAll
		]) {
			cast(t, openfl.display.Sprite).visible = true;
		}
		bar.setPosition();
		Assert.floatEquals(15, bar.aTool_Arrow.x);
		Assert.floatEquals(67, bar.aTool_Pack.x);
		Assert.floatEquals(5, bar.aTool_Pack.y);
		Assert.floatEquals(15 + 9 * 52, bar.aTool_ShouHuoAll.x);
		Assert.floatEquals(15 + 9 * 52 + 52 + 12, bar.width);
	}

	// setPosition 隐件不占步进（:206-230——visible 假件跳过不加 52）
	public function test_setPosition_hidden_skips_step() {
		var bar = makeBar();
		for (t in [
			bar.aTool_Arrow, bar.aTool_Pack, bar.aTool_Fly, bar.aTool_Flapper,
			bar.aTool_ClearBB, bar.aTool_Tools, bar.aTool_Wild,
			bar.aTool_ShengChan, bar.aTool_Theft, bar.aTool_ShouHuoAll
		]) {
			cast(t, openfl.display.Sprite).visible = true;
		}
		cast(bar.aTool_Pack, openfl.display.Sprite).visible = false;
		bar.setPosition();
		// Pack 隐 → Fly 占第二位 x=67
		Assert.floatEquals(67, bar.aTool_Fly.x);
	}
}
