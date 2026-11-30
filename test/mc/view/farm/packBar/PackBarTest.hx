package mc.view.farm.packBar;

import mc.events.CommonEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.farm.packBar.PackBar;
import mc.view.main.cursor.Cursor;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.packBar.PackBar 纯逻辑（issue #92 write-tests，对 stub
 * 失败）：normal/tool 双页类型过滤、好友场三件锁、科研件锁、点击路由
 * （牧草窗/CursorTool）、nullTextClick 商店分流、selectMuCao 发帖、
 * onUseAnimalCub 数量递减清零摘除。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/PackBar.as
 * —— fillterType :268-287（fillter 拼写原版即如此；normal 保
 *   type=="4"/"9" 两件，tool 保 typeP==1 或 type=="12"/"7"/"10"/"2"
 *   五件；`while(param1[_loc4_])` 真值迭代——遇空洞/undefined 停步，
 *   不进长度循环）；
 * —— fillterData :245-266（好友场三件锁：type "7"→tDesc「只能在自
 *   己牧场使用」、"9"→「只能放入自己牧场」、"2"→「请在活动界面使用」，
 *   lock=true 原位写回）；
 * —— fillterDenShedData :230-243（type "12"→tDesc「点击9级以上的窝
 *   棚，在科研时使用。」+lock——注意句号在「使用」后）；
 * —— childClick :523-544（type "4" 且 tId=="40" → 开 SelectWindow
 *   + confirmFn=selectMuCao；"4"/"7"/"9" 其余 → Cursor.setCursor(
 *   "CursorTool", data)）；
 * —— selectMuCao :577-582（farmCommand.addFood(param1) 直通——
 *   addFood me 真发帖 {foodnum,type:0}→cgi_feed_food，FarmCommand.
 *   as:535-557）；
 * —— nullTextClick :300-309（normal → openForName("shop",
 *   {tabSelected:1})，否则 tabSelected:2）；
 * —— onUseAnimalCub :481-521（按 data["cId"] 匹配 dataProvider 项的
 *   ["tId"] 松等，`--amount`、==0 → splice 摘除 + dataProvider 重灌；
 *   第二段轮 hlist 内瓦片 `_loc7_.data = _loc7_.data` 触发重绘）。
 *
 * 驱动说明：ctor 装配素材（stub 期掷）——经 Type.createEmptyInstance
 * 跳过 ctor。@:access 直调私有过滤面（纯函数形态——参数进、原位改、
 * 数组返）。childClick 的 ViewEvent 带 data 载荷手工构造。WControl.
 * open 捕获走 McCommandEnv.captureViewControl 的 WindowEvent 链；
 * selectMuCao 发帖走 RecordingRequest。me 极性 host/currentUser 同
 * ToolsPackTest 手法。onUseAnimalCub 的 hlist 夹具不走真 HList 构造
 * （真 ctor 在 ScrollBase.new 即炸 null 算术）——空实例补丁 +
 * 消费字段注入，见 makeHList 注释。childClick 牧草窗支的被测代码
 * 内联 `new SelectWindow()` 真构造（PackBar.as:525——无法注入），
 * 其 dataLoading 字段初始化器经 MaterialLib.getMaterial("DataLoading")
 * 取素材（SelectWindow.as:51 → DataLoading.as:23-26），eval 素材库
 * 空载即 Null Access——MaterialFakes 假域 + test root 的 DataLoading
 * 假面垫住（SelectWindowTest 同款），install/reset 进出 setup/
 * teardown。
 */
@:access(mc.view.farm.packBar.PackBar)
class PackBarTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		MaterialFakes.install();
		env.swapInRecorder();
		env.captureViewControl([]);
		Cursor.name = "";
		Cursor.preName = "";
		Cursor.cursorArgument = null;
	}

	function teardown() {
		var md = MData.getInstance().mainData;
		md.host = null;
		md.currentUser = null;
		Cursor.name = "";
		Cursor.preName = "";
		Cursor.cursorArgument = null;
		MaterialFakes.reset();
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeBar():PackBar {
		return cast Type.createEmptyInstance(PackBar);
	}

	// hlist 夹具：真身 ctor 在 ScrollBase.new 就炸（`_width/_scrollW/
	// borderSizeH` 是 Int 型字段、ctor 外的初值化顺序让 _scrollRect 拼
	// Rectangle 时 null 算术——review-tests round 1 实证 `new HList()`
	// 抛 Invalid operation: null - null），不走真构造：空实例 +
	// __children/__transform 补丁（PackItemTest/ToolsPackTest 先例）+
	// onUseAnimalCub 实际消费的字段注入——`_data`（dataProvider getter
	// 直返）、`_content`/`_dataMap`/direction/行列尺寸件（清零摘除支的
	// dataProvider 重灌 setter 链要穿 deSelectAll/updateScrollProperties/
	// rebuild：rowCount 0 + _width 0 → _pageSizeH 0 → rebuild 渲染循环
	// 零次、不碰 itemRenderer 构造；容器内 ProbeHList 实测全链穿过）。
	// holder 是 hlist 的第 0 子件——原文 `(this.hlist.getChildAt(0) as
	// Sprite)` 遍历的就是它；内挂一枚 cId 不命中的 PackItem 瓦片（注入
	// ListItemRenderer._data 直存位）让瓦片刷新循环真实迭代但不触发
	// 命中支的 data 重灌（重灌走素材链，非本用例断言面）
	function makeHList(dp:Array<Dynamic>):com.qzone.qui.controls.HList {
		var hlist:com.qzone.qui.controls.HList = cast Type.createEmptyInstance(com.qzone.qui.controls.HList);
		Reflect.setField(hlist, "__children", []);
		Reflect.setField(hlist, "__transform", new openfl.geom.Matrix());
		Reflect.setField(hlist, "_data", dp);
		Reflect.setField(hlist, "_dataMap", []);
		Reflect.setField(hlist, "direction", "horizontal");
		Reflect.setField(hlist, "rowCount", 0);
		Reflect.setField(hlist, "rowHeight", 22);
		Reflect.setField(hlist, "_width", 0.0);
		Reflect.setField(hlist, "_height", 0.0);
		Reflect.setField(hlist, "borderSizeH", 0);
		Reflect.setField(hlist, "borderSizeV", 0);
		Reflect.setField(hlist, "paddingH", 0);
		Reflect.setField(hlist, "paddingV", 0);
		Reflect.setField(hlist, "_scrollW", 0);
		Reflect.setField(hlist, "_scrollH", 0);
		Reflect.setField(hlist, "_content", new openfl.display.Sprite());
		var holder = new openfl.display.Sprite();
		var tile:PackItem = cast Type.createEmptyInstance(PackItem);
		Reflect.setField(tile, "__children", []);
		Reflect.setField(tile, "__transform", new openfl.geom.Matrix());
		Reflect.setField(tile, "_data", {tId: "9999"});
		holder.addChild(tile);
		hlist.addChild(holder);
		return hlist;
	}

	// me 极性布置：host 是**操作者**（登录自己，MainCommand.as:294-298
	// setHostUser），currentUser 是**当前所看牧场的牧场主**（MainData.me
	// 按两者 uId 同异判，MainData.as:1141-1153）——勿望文生义：fixture
	// 串值 "主人" 只是 host.userName 的占位字面，nick 断言读它直通；
	// 发帖 uId 是 currentUser 的（目标牧场），见 selectMuCao 用例注释
	function setMe(me:Bool):Void {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", userName: "主人"};
		md.currentUser = {uId: me ? "100" : "200", uin: 1};
	}

	// fillterType normal 保 "4"/"9"（:271-274）
	public function test_fillterType_normal_keeps_4_and_9() {
		var bar = makeBar();
		var input:Array<Dynamic> = [
			{type: "4", tId: "1"},
			{type: "9", tId: "2"},
			{type: "7", tId: "3"},
			{type: "2", tId: "4"},
			{type: "12", tId: "5"}
		];
		var out = bar.fillterType(input, "normal");
		Assert.equals(2, out.length);
		Assert.equals("1", out[0].tId);
		Assert.equals("2", out[1].tId);
	}

	// fillterType tool 保 typeP==1 或 type "12"/"7"/"10"/"2"
	// （:275-278）；typeP==1 优先——type 不在五件内也保
	public function test_fillterType_tool_keeps_five_types_and_typeP() {
		var bar = makeBar();
		var input:Array<Dynamic> = [
			{type: "4", tId: "a"},
			{type: "7", tId: "b"},
			{type: "10", tId: "c"},
			{type: "2", tId: "d"},
			{type: "12", tId: "e"},
			{type: "5", tId: "f", typeP: 1},
			{type: "9", tId: "g"}
		];
		var out = bar.fillterType(input, "tool");
		Assert.equals(5, out.length);
		Assert.equals("b", out[0].tId);
		Assert.equals("c", out[1].tId);
		Assert.equals("d", out[2].tId);
		Assert.equals("e", out[3].tId);
		Assert.equals("f", out[4].tId);
	}

	// fillterType 真值迭代停步（:271——`while(param1[_loc4_])`：null 洞
	// 后项不进结果）
	public function test_fillterType_stops_at_null_hole() {
		var bar = makeBar();
		var input:Array<Dynamic> = [
			{type: "4", tId: "1"},
			null,
			{type: "4", tId: "3"}
		];
		var out = bar.fillterType(input, "normal");
		Assert.equals(1, out.length);
		Assert.equals("1", out[0].tId);
	}

	// fillterData 三件锁文案原位写回（:247-262）
	public function test_fillterData_locks_three_types() {
		var bar = makeBar();
		var input:Array<Dynamic> = [
			{type: "7", tId: "1"},
			{type: "9", tId: "2"},
			{type: "2", tId: "3"},
			{type: "4", tId: "4"}
		];
		bar.fillterData(input);
		Assert.equals("只能在自己牧场使用", input[0].tDesc);
		Assert.isTrue(input[0].lock);
		Assert.equals("只能放入自己牧场", input[1].tDesc);
		Assert.isTrue(input[1].lock);
		Assert.equals("请在活动界面使用", input[2].tDesc);
		Assert.isTrue(input[2].lock);
		Assert.isFalse(Reflect.hasField(input[3], "lock"));
	}

	// fillterDenShedData 科研件锁（:234-239——句号在「使用」后）
	public function test_fillterDenShedData_locks_type12() {
		var bar = makeBar();
		var input:Array<Dynamic> = [{type: "12", tId: "1"}, {type: "7", tId: "2"}];
		bar.fillterDenShedData(input);
		Assert.equals("点击9级以上的窝棚，在科研时使用。", input[0].tDesc);
		Assert.isTrue(input[0].lock);
		Assert.isFalse(Reflect.hasField(input[1], "lock"));
	}

	// childClick 牧草窗（:525-531——type "4" 且 tId "40" → 开
	// SelectWindow 实例窗）
	public function test_childClick_mucao_opens_selectwindow() {
		var bar = makeBar();
		var e = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		e.data = {type: "4", tId: "40"};
		bar.childClick(e);
		Assert.equals(1, env.windowEvents.length);
		Assert.equals(mc.events.WindowEvent.OPEN, env.windowEvents[0].kind);
		Assert.isTrue(Std.isOfType(env.windowEvents[0].win, SelectWindow));
	}

	// childClick 其余 "4" 件进 CursorTool（:532-535——tId 非 "40"）
	public function test_childClick_normal_type4_sets_cursortool() {
		var bar = makeBar();
		var data = {type: "4", tId: "41"};
		var e = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		e.data = data;
		bar.childClick(e);
		Assert.equals("CursorTool", Cursor.name);
		Assert.equals(data, Cursor.cursorArgument);
	}

	// childClick "7"/"9" 件进 CursorTool（:536-542）
	public function test_childClick_type7_and_9_set_cursortool() {
		var bar = makeBar();
		var e = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		e.data = {type: "7", tId: "1"};
		bar.childClick(e);
		Assert.equals("CursorTool", Cursor.name);
		Cursor.name = "";
		var e2 = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		e2.data = {type: "9", tId: "2"};
		bar.childClick(e2);
		Assert.equals("CursorTool", Cursor.name);
	}

	// childClick 无 type 键静默（:524——hasOwnProperty("type") 闸）
	public function test_childClick_missing_type_silent() {
		var bar = makeBar();
		var e = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		e.data = {tId: "40"};
		bar.childClick(e);
		Assert.equals("", Cursor.name);
		Assert.equals(0, env.windowEvents.length);
	}

	// nullTextClick normal 页 → tabSelected 1（:302-305）
	public function test_nullTextClick_normal_tab1() {
		var bar = makeBar();
		bar._selectType = "normal";
		bar.nullTextClick(new openfl.events.Event("click"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("shop", env.windowEvents[0].name);
		Assert.equals(1, env.windowEvents[0].arg.tabSelected);
	}

	// nullTextClick tool 页 → tabSelected 2（:306-308）
	public function test_nullTextClick_tool_tab2() {
		var bar = makeBar();
		bar._selectType = "tool";
		bar.nullTextClick(new openfl.events.Event("click"));
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("shop", env.windowEvents[0].name);
		Assert.equals(2, env.windowEvents[0].arg.tabSelected);
	}

	// selectMuCao → addFood 发帖（:577-582——me 真：{foodnum,type} 无
	// uId/nick；type 缺省 0——addFood(param1) 单参直调）
	public function test_selectMuCao_posts_feed_food() {
		setMe(true);
		var bar = makeBar();
		bar.selectMuCao(10);
		Assert.equals("cgi_feed_food", env.rec.postedUrl);
		Assert.equals(10, env.rec.postedValue.foodnum);
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "uId"));
	}

	// selectMuCao 好友场带 uId/nick（FarmCommand.as:538-554——uId 逐字
	// 是 mainData.currentUserId（:538 `_loc3_ = this.mainData.currentUserId`
	// → :551 `"uId":_loc3_`），即**目标牧场主** currentUser 的 uId，
	// 非操作者 host：MainData.me（MainData.as:1141-1153）按
	// currentUser.uId != host.uId 判好友场，currentUser 是看谁牧场就是谁
	// （MainCommand.as:294-298 登录时 clone host、:1604-1632 进好友场换
	// 好友数据；SelectWindow.as:295 窗文案「赠送给【currentUser.userName】」
	// 同证）；PHP 权威 cgi_feed_food.php 同极——`$_REQUEST['uId'] !=
	// $_QFG['uid']` 时 $toFriend=true、饲料与日志都写 uId 的牧场行，经验
	// 归操作者。nick 是 host.userName（操作者名，:539/:552）——fixture
	// host.userName "主人" 直通。changed for #92 implement round 1：
	// 原断言 uId=="100"（host.uId）与两端 legacy 同时矛盾，忠实实现不可
	// 能通过，按 FarmCommand.as:538 逐字修正为 currentUser.uId "200"）
	public function test_selectMuCao_friend_carries_uid_nick() {
		setMe(false);
		var bar = makeBar();
		bar.selectMuCao(5);
		Assert.equals("cgi_feed_food", env.rec.postedUrl);
		Assert.equals("200", Std.string(env.rec.postedValue.uId));
		Assert.equals("主人", env.rec.postedValue.nick);
	}

	// onUseAnimalCub 数量递减不清零（:486-496——amount 2→1，原位留）
	public function test_onUseAnimalCub_decrements_amount() {
		var bar = makeBar();
		var dp:Array<Dynamic> = [{tId: "1001", amount: 2, type: "4"}];
		bar.hlist = makeHList(dp);
		var e = new CommonEvent(FarmData.USE_ANIMAL_CUB);
		e.data = {cId: "1001"};
		bar.onUseAnimalCub(e);
		Assert.equals(1, dp[0].amount);
		Assert.equals(1, dp.length);
	}

	// onUseAnimalCub 清零摘除（:492-499——amount 1→0 splice + 重灌）
	public function test_onUseAnimalCub_splice_at_zero() {
		var bar = makeBar();
		var dp:Array<Dynamic> = [{tId: "1001", amount: 1, type: "4"}, {tId: "1002", amount: 3, type: "4"}];
		bar.hlist = makeHList(dp);
		var e = new CommonEvent(FarmData.USE_ANIMAL_CUB);
		e.data = {cId: "1001"};
		bar.onUseAnimalCub(e);
		Assert.equals(1, dp.length);
		Assert.equals("1002", dp[0].tId);
	}
}
