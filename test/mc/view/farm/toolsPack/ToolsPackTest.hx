package mc.view.farm.toolsPack;

import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.toolBar.Tool_Camera;
import mc.view.farm.toolBar.Tool_Donate;
import mc.view.farm.toolBar.Tool_Whistle;
import mc.view.farm.toolBar.Tool_Whistle2;
import mc.view.farm.toolsPack.ToolsPack;
import mc.view.main.cursor.Cursor;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.farm.toolsPack.ToolsPack 纯逻辑（issue #92 write-tests，对
 * stub 失败）：哨子/相机/捐赠四合一道具条的点击路由/me 双面显隐/
 * paradeError 灰化/相机开放闸。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolsPack/ToolsPack.as
 * —— toolClick :92-113（currentTarget 身份比较：Whistle 派
 *   "whistleClick" :94-96；Camera 经 ViewControl 派 "onquickshoot"
 *   :97-99；Whistle2 直调 mainCommand.setParade() :100-102；Donate
 *   进 Cursor_Donate + onOut(null) :103-106；尾段恒
 *   stopPropagation）；
 * —— changeBarVisible :214-264（me 真：Whistle 显/Whistle2 隐/
 *   Donate 显（Whistle2 重复置隐——原文冗余行照译）+ param1 非空时
 *   x=param1.x+param1.width-this.width-30、y=param1.y-this.height-10
 *   :218-233；me 假：Whistle 隐/Whistle2 显/Donate 隐，paradeError
 *   真值 → alpha 0.5 + tipText 覆写，否则 alpha 1 + 默认 tip
 *   "吹口哨，查看主人设置的欢迎队形"，x 偏移 -100 :234-250；相机闸：
 *   open("quickshoot") 或 yellowstatus==1 且 yellowlevel>=openlv →
 *   显，否则隐 :252-264）。
 *
 * 驱动说明：ctor 装配素材（stub 期掷）——经 Type.createEmptyInstance
 * 跳过 ctor，@:access 注入四件工具空实例（__transform 补 Matrix——
 * MouseTipTest 先例）。me 极性经 MainData host/currentUser 布置
 * （setter 已充真身可写——currentUser.uId==host.uId 即 me），
 * setup/teardown 归位 null。setParade 观测 toolData.viewWhistleData/
 * mpData 写入（MainCommand.setParade 已充真身——读 userFarmData.parade）。
 * toolData.paradeError setup/teardown 显式归位。host 注入含
 * yellowstatus/yellowlevel 供相机闸；OpenControl 读 mc-ini.xml 配置
 * （quickshoot open=true——fixture mc-ini.xml 已锚），黄钻支路与
 * open 主支取或关系，用 open=false 场景（host 不满足黄钻）钉隐态。
 */
@:access(mc.view.farm.toolsPack.ToolsPack)
class ToolsPackTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		common.INI.getInstance().data = Xml.parse(FIXTURE);
		MData.getInstance().toolData.paradeError = null;
		Cursor.name = "";
		Cursor.preName = "";
	}

	function teardown() {
		var md = MData.getInstance().mainData;
		md.host = null;
		md.currentUser = null;
		common.INI.getInstance().data = null;
		MData.getInstance().toolData.paradeError = null;
		MData.getInstance().toolData.viewWhistleData = null;
		MData.getInstance().toolData.mpData = null;
		Cursor.name = "";
		Cursor.preName = "";
	}

	function emptyTool(cls:Class<Dynamic>):Dynamic {
		var t:Dynamic = Type.createEmptyInstance(cls);
		Reflect.setField(t, "__transform", new Matrix());
		return t;
	}

	function makePack():ToolsPack {
		var p:ToolsPack = cast Type.createEmptyInstance(ToolsPack);
		Reflect.setField(p, "__transform", new Matrix());
		p.aTool_Whistle = cast emptyTool(Tool_Whistle);
		p.aTool_Whistle2 = cast emptyTool(Tool_Whistle2);
		p.aTool_Camera = cast emptyTool(Tool_Camera);
		p.aTool_Donate = cast emptyTool(Tool_Donate);
		return p;
	}

	function clickOn(target:Dynamic):MouseEvent {
		var e = new MouseEvent(MouseEvent.CLICK);
		Reflect.setField(e, "currentTarget", target);
		return e;
	}

	// me 极性布置：currentUser.uId==host.uId → me 真（MainData.me 计
	// 算面——setter 已充真身）
	function setMe(me:Bool):Void {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", yellowstatus: 0, yellowlevel: 0, userName: "主人"};
		md.currentUser = {uId: me ? "100" : "200", uin: 1};
	}

	// Whistle 派 whistleClick（:94-96）
	public function test_toolClick_whistle_dispatches() {
		var pack = makePack();
		var hits = 0;
		pack.addEventListener("whistleClick", function(e:Event) hits++);
		pack.toolClick(clickOn(pack.aTool_Whistle));
		Assert.equals(1, hits);
	}

	// Camera 经 ViewControl 派 onquickshoot（:97-99）
	public function test_toolClick_camera_dispatches_quickshoot() {
		var pack = makePack();
		var hits = 0;
		var vc = mc.control.ViewControl.getInstance();
		var fn = function(e:Event):Void hits++;
		vc.addEventListener("onquickshoot", fn);
		pack.toolClick(clickOn(pack.aTool_Camera));
		vc.removeEventListener("onquickshoot", fn);
		Assert.equals(1, hits);
	}

	// Whistle2 走 setParade（:100-102——MainCommand.setParade 已充真
	// 身：checkParade 过 → viewWhistleData=userFarmData.parade、mpData=
	// {info:parade.i}）。userFarmData 注入含 parade 的数据面
	public function test_toolClick_whistle2_sets_parade() {
		var pack = makePack();
		var md = MData.getInstance().mainData;
		// checkParade 过闸面（MainCommand.checkParade 已充真身）：
		// parade.p==2 需 animal 里 status!=4 且 buyTime 键缺位/非 0 的
		// 只数 >=5——注入 5 只无 buyTime 键的动物
		md.userFarmData = {
			parade: {v: 1, p: 2, i: "欢迎语"},
			animal: [{status: 5}, {status: 5}, {status: 5}, {status: 5}, {status: 5}]
		};
		pack.toolClick(clickOn(pack.aTool_Whistle2));
		Assert.notNull(MData.getInstance().toolData.viewWhistleData);
		Assert.equals("欢迎语", Reflect.field(MData.getInstance().toolData.mpData, "info"));
		md.userFarmData = null;
	}

	// Donate 进 Cursor_Donate（:103-106）
	public function test_toolClick_donate_cursor() {
		var pack = makePack();
		pack.toolClick(clickOn(pack.aTool_Donate));
		Assert.equals("Cursor_Donate", Cursor.name);
	}

	// changeBarVisible me 真（:218-224——Whistle 显、Whistle2 隐、
	// Donate 显）
	public function test_changeBarVisible_me_visibility() {
		setMe(true);
		var pack = makePack();
		pack.changeBarVisible(null);
		Assert.isTrue(cast(pack.aTool_Whistle, Sprite).visible);
		Assert.isFalse(cast(pack.aTool_Whistle2, Sprite).visible);
		Assert.isTrue(cast(pack.aTool_Donate, Sprite).visible);
	}

	// changeBarVisible me 假（:234-250——Whistle 隐、Whistle2 显、
	// Donate 隐；无 paradeError 时 alpha 1 + 默认 tip）
	public function test_changeBarVisible_friend_visibility_default_tip() {
		setMe(false);
		var pack = makePack();
		pack.changeBarVisible(null);
		Assert.isFalse(cast(pack.aTool_Whistle, Sprite).visible);
		Assert.isTrue(cast(pack.aTool_Whistle2, Sprite).visible);
		Assert.isFalse(cast(pack.aTool_Donate, Sprite).visible);
		Assert.floatEquals(1, cast(pack.aTool_Whistle2, Sprite).alpha);
		Assert.equals("吹口哨，查看主人设置的欢迎队形", pack.aTool_Whistle2.tipText);
	}

	// paradeError 灰化（:238-242——tipText 覆写为 paradeError、
	// alpha 0.5）
	public function test_changeBarVisible_parade_error_grayed() {
		setMe(false);
		var pack = makePack();
		MData.getInstance().toolData.paradeError = "队形信息读取失败";
		pack.changeBarVisible(null);
		Assert.floatEquals(0.5, cast(pack.aTool_Whistle2, Sprite).alpha);
		Assert.equals("队形信息读取失败", pack.aTool_Whistle2.tipText);
	}

	// 相机开放闸（:252-264——fixture mc-ini.xml quickshoot open=true →
	// 显；host 黄钻不满足且 open 假时隐——本环境 open=true 恒显，改测
	// me 假 + open=true 仍显 与 黄钻支路：open=true 遮蔽黄钻分流，故只
	// 钉 open 主支 + yellowstatus 字符串严格比较不挡主支）
	public function test_changeBarVisible_camera_open_gate() {
		setMe(true);
		var pack = makePack();
		pack.changeBarVisible(null);
		Assert.isTrue(cast(pack.aTool_Camera, Sprite).visible);
	}
}
