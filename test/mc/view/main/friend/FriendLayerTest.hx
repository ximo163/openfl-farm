package mc.view.main.friend;

import common.INI;
import common.LocalData;
import mc.control.Command;
import mc.control.MainCommand;
import mc.model.MData;
import mc.view.ViewEvent;
import openfl.events.Event;
import openfl.events.MouseEvent;
import support.McCommandEnv;
import utest.Assert;

/**
 * 翻页/串门委托的探针替身。FriendLayer 的 back/next/backEnd/nextEnd/
 * search/friend/sortByExp 是纯委托（方法名映射 + data 载荷转发）——
 * 委托目标是 mainCommand 的对应方法；MainCommand 单例真身会真的执行
 * 方法体（getCropStatus 出网/分页切片），探针覆写只录调用名与载荷。
 * createEmptyInstance 跳过 ctor（真 ctor 起 1s Timer——eval 下不 tick
 * 但零需求），字段初始化器不执行，calls 由工厂赋值。
 */
class ProbeMainCommand extends MainCommand {
	public var calls:Array<{name:String, arg:Dynamic}>;

	override public function friendBackPage(param1:String = ""):Void {
		calls.push({name: "friendBackPage", arg: param1});
	}

	override public function friendNextPage(param1:String = ""):Void {
		calls.push({name: "friendNextPage", arg: param1});
	}

	override public function friendBackEndPage(param1:String = ""):Void {
		calls.push({name: "friendBackEndPage", arg: param1});
	}

	override public function friendNextEndPage(param1:String = ""):Void {
		calls.push({name: "friendNextEndPage", arg: param1});
	}

	override public function searchFriend(param1:String = ""):Void {
		calls.push({name: "searchFriend", arg: param1});
	}

	override public function setUser(param1:Dynamic = null):Void {
		calls.push({name: "setUser", arg: param1});
	}

	override public function sortBy(param1:String):Void {
		calls.push({name: "sortBy", arg: param1});
	}
}

/**
 * 滚轮翻页的探针替身。FriendLayer.MOUSE_WHEEL_ 直调
 * paginationFriend.back(null)/next(null)（非事件转发）——只能经覆写
 * 计数观察，探针覆写 back/next 只录不发。
 */
class ProbePagination extends PaginationFriend {
	public var backCalls:Int = 0;
	public var nextCalls:Int = 0;

	override public function back(param1:Event):Void {
		backCalls++;
	}

	override public function next(param1:Event):Void {
		nextCalls++;
	}
}

/**
 * mc.view.main.friend.FriendLayer 纯逻辑（issue #93 write-tests，对
 * stub 失败）：好友栏容器的 refurbish 刷新节流闸（时间窗×计数闸与
 * 重置）、REFURBISH/REFURBISH2 分流、滚轮方向分支、shrinkage 展开首拉
 * 门闩、六路翻页/串门委托的方法名映射与载荷转发。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/FriendLayer.as
 * —— refurbish :85-107（外层时间窗
 *   `getFriendListTime + LocalData.getFriendListDelay(3000) < getTimer()`
 *   **严格小于** :87——窗关整段不进、点击不计数；窗开时内层计数闸
 *   `getFriendListClick < LocalData.limitedTimes(3)` :89：限额内按
 *   param1.type 分流——REFURBISH → mainCommand.getFriendList(true)
 *   :91-92、REFURBISH2 → mainCommand.getFriendStatus() :93-95——然后
 *   **无条件** `++getFriendListClick` :96（type 两不沾也计数、不发帖，
 *   原文 quirks）；超限额 else :97-102 重置 `getFriendListTime=
 *   getTimer(); getFriendListClick=0` 且本次不发帖——重置后新窗关闭
 *   3000ms，下次调用静默吞掉）；
 * —— MOUSE_WHEEL_ :220-230（`param1.delta > 0` →
 *   paginationFriend.back(null)，**否则**（含 delta==0）→ next(null)——
 *   严格大于是分支钉点）；
 * —— shrinkage :109-138（is403 空（fixture parameters 无
 *   pasture_friend_list 键）走主体：`e.data == true` :118 展开——
 *   **getFriend==false 门闩**内才 mainCommand.getFriendList(false,true)
 *   :120-122 并置 getFriend=true，第二次展开不再发；随后 effStart(-1)；
 *   data != true 收起 effStart(1)、零请求）；
 * —— back :152-155 / next :169-172 / backEnd :174-177 / nextEnd
 *   :164-167 / search :179-182（五路同构：
 *   mainCommand.friendXxxPage/searchFriend(**param1.data.toString()**)——
 *   data 任意值经 toString 转串转发）；
 * —— friend :140-143（mainCommand.setUser(param1.data)——**data 原样
 *   不转串**，与五路不同形）；
 * —— sortByExp :80-83（mainCommand.sortBy("exp") 字面量固定参）。
 *
 * 不进测试的面（素材/舞台链，CI 承接）：effHandler 伸缩缓动
 * （:61-78 读 stage.stageWidth——空实例无舞台恒 Null Access，无钉点）、
 * createPaginationFriend/onAddedToStage（PaginationFriend 真构造 +
 * stage.stageWidth 落位 + List_UI 素材装配链）、friendChange（转发
 * paginationFriend.show 的瓦件装配链，PaginationFriendTest 已排除同链）。
 *
 * 驱动说明：ctor 挂 ADDED_TO_STAGE + 取 MData（:39-44），测试经
 * createEmptyInstance 跳过 ctor（WhistleManagerTest/FriendTest 同款），
 * @:access 注入节流两位（getFriendListTime/getFriendListClick）——
 * 时间窗开：getFriendListTime = As3.getTimer() - 4000，窗判
 * getFriendListTime+3000 < getTimer 对单调钟差值恒真，不依赖具体钟值
 * （HttpOperationExTest 先例）；窗关：注入 As3.getTimer() 现值，+3000
 * 恒大于执行时刻的钟值。refurbish 的事件载荷只读 param1.type，手造
 * new Event("refurbish"/"refurbish2")（eval 派发不走事件链，直调私有
 * 方法——事件对象仅作 type 载体）。发帖观测面是 RecordingRequest 的
 * postCount/postedUrl/postedValue（MainCommand #88 已充真身：
 * getFriendList(true) 短直路发 getPostUrl()+"friend" 载荷 {user:true}
 * ——MainCommand.as:870-872；getFriendStatus 发 "cgi_get_Exp" 载荷
 * {uidlist,optflag:1,expflag:0}——MainCommand.as:1794-1815）。单例
 * 态污染控制：md.host 固定 uId 9001（make friendListMod 的 uin 灰度
 * 判定零命中——parameters 空表）、md.friendList=null 保缓存短路支
 * 不进、_friends 探针注入后 teardown 归位、limitedTimes/
 * getFriendListDelay/mode/xymode 复位。
 */
@:access(mc.view.main.friend.FriendLayer)
@:access(mc.control.MainCommand)
@:access(mc.control.Command)
@:access(common.INI)
class FriendLayerTest {
	static var FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-ini.xml");

	var env:McCommandEnv;
	var savedMainCommand:MainCommand;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
		INI.instance = null;
		INI.getInstance().data = Xml.parse(FIXTURE);
		LocalData.parameters = {};
		LocalData.limitedTimes = 3;
		LocalData.getFriendListDelay = 3000;
		LocalData.mode = "";
		LocalData.xymode = "";
		var md = MData.getInstance().mainData;
		md.host = {"uId": "9001", "uin": "9001", "money": 0, "exp": 0, "userName": "主人", "FB": 0};
		md.friendList = null;
		savedMainCommand = null;
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		INI.instance = null;
		// 探针先还原（顺换入的逆序）——_friends 归位必须落在真身上：
		// getFriendStatus 的 uidlist 来源是命令单例私有字段
		// （MainCommand.as:1799），单例跨用例共享不还原会污染其他命令
		// 测试的 uidlist 拼装
		if (savedMainCommand != null) {
			Command.getInstance()._mainCommand = savedMainCommand;
			savedMainCommand = null;
		}
		Command.getInstance().mainCommand._friends = null;
		LocalData.limitedTimes = 3;
		LocalData.getFriendListDelay = 3000;
	}

	/** 空实例 + 节流两位注入。windowOpen=true 时间窗开（锚点回拨越过
	 * 3000ms 窗），false 窗关（锚定现值）。 */
	function makeLayer(windowOpen:Bool):FriendLayer {
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		fl.getFriendListTime = windowOpen ? shim.As3.getTimer() - 4000 : shim.As3.getTimer();
		fl.getFriendListClick = 0;
		return fl;
	}

	// —— refurbish 节流闸组（:85-107）——

	// REFURBISH 窗开发帖（:87-96——时间窗开 + 限额内：分流
	// mainCommand.getFriendList(true)——MainCommand.as:870-872 短直路
	// 发 getPostUrl()+"friend" 载荷 user:true；点击计数 +1）
	public function test_refurbish_window_open_posts_friend_list() {
		var fl = makeLayer(true);
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(1, env.rec.postCount);
		Assert.equals("http://appimg.qq.com/mc/mymc.php?mod=friend", env.rec.postedUrl);
		Assert.isTrue(Reflect.field(env.rec.postedValue, "user"));
		Assert.equals(1, fl.getFriendListClick);
	}

	// 窗关静默吞掉（:87——严格小于：getFriendListTime+3000 < getTimer
	// 为假时整段不进——无分流、无发帖、**点击不计数**）
	public function test_refurbish_window_closed_no_post_no_click() {
		var fl = makeLayer(false);
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(0, env.rec.postCount);
		Assert.equals(0, fl.getFriendListClick);
	}

	// REFURBISH2 分流（:93-95——mainCommand.getFriendStatus() 发
	// "cgi_get_Exp"：uidlist 由 _friends 逐件 userId/uId 拼 "|" 尾、
	// optflag 1、expflag 0——MainCommand.as:1794-1815）
	public function test_refurbish2_posts_friend_status() {
		var mc = Command.getInstance().mainCommand;
		mc._friends = [{uId: "9001"}];
		var fl = makeLayer(true);
		fl.refurbish(new Event(PaginationFriend.REFURBISH2));
		Assert.equals(1, env.rec.postCount);
		Assert.equals("cgi_get_Exp", env.rec.postedUrl);
		Assert.equals("9001|", Reflect.field(env.rec.postedValue, "uidlist"));
		Assert.equals(1, Reflect.field(env.rec.postedValue, "optflag"));
		Assert.equals(0, Reflect.field(env.rec.postedValue, "expflag"));
		Assert.equals(1, fl.getFriendListClick);
	}

	// 三次计数闸与重置（:89-102——限额 3：前三次限额内发帖、计数 1→2→3；
	// 第四次 `3 < 3` 否走 else——不发帖、getFriendListTime 重置到现值
	// （大于原注入锚点）、计数归零；重置后新窗关闭 3000ms——第五次紧跟
	// 调用落窗外静默）
	public function test_refurbish_click_budget_and_reset() {
		var fl = makeLayer(true);
		var anchor = fl.getFriendListTime;
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(1, env.rec.postCount);
		Assert.equals(1, fl.getFriendListClick);
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(2, env.rec.postCount);
		Assert.equals(2, fl.getFriendListClick);
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(3, env.rec.postCount);
		Assert.equals(3, fl.getFriendListClick);
		// 第四次：超限额 else 支——不发帖、双位重置（:100-101）
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(3, env.rec.postCount);
		Assert.equals(0, fl.getFriendListClick);
		Assert.isTrue(fl.getFriendListTime > anchor);
		// 第五次：新窗未开（3000ms 内）——整段不进
		fl.refurbish(new Event(PaginationFriend.REFURBISH));
		Assert.equals(3, env.rec.postCount);
		Assert.equals(0, fl.getFriendListClick);
	}

	// type 两不沾计数 quirks（:96——`++getFriendListClick` 在 if/else if
	// 链外：type 非 REFURBISH/REFURBISH2 时分流零命中、零发帖，点击仍
	// 计数——原文行序逐字钉）
	public function test_refurbish_unrelated_type_counts_click_without_post() {
		var fl = makeLayer(true);
		fl.refurbish(new Event("unrelated"));
		Assert.equals(0, env.rec.postCount);
		Assert.equals(1, fl.getFriendListClick);
	}

	// —— 滚轮方向分支组（:220-230）——

	// delta>0 回卷（:222-224——delta 正：paginationFriend.back(null)，
	// next 不触）
	public function test_mouse_wheel_positive_delta_scrolls_back() {
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		var probe:ProbePagination = cast Type.createEmptyInstance(ProbePagination);
		probe.backCalls = 0;
		probe.nextCalls = 0;
		fl.paginationFriend = probe;
		var ev = new MouseEvent(MouseEvent.MOUSE_WHEEL);
		ev.delta = 3;
		fl.MOUSE_WHEEL_(ev);
		Assert.equals(1, probe.backCalls);
		Assert.equals(0, probe.nextCalls);
	}

	// delta 非正前进（:225-228——else 支无下界：delta 负与 **delta==0**
	// 同落 next(null)——严格大于判定的边界钉点）
	public function test_mouse_wheel_non_positive_delta_scrolls_next() {
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		var probe:ProbePagination = cast Type.createEmptyInstance(ProbePagination);
		probe.backCalls = 0;
		probe.nextCalls = 0;
		fl.paginationFriend = probe;
		var ev = new MouseEvent(MouseEvent.MOUSE_WHEEL);
		ev.delta = -2;
		fl.MOUSE_WHEEL_(ev);
		Assert.equals(0, probe.backCalls);
		Assert.equals(1, probe.nextCalls);
		var ev0 = new MouseEvent(MouseEvent.MOUSE_WHEEL);
		ev0.delta = 0;
		fl.MOUSE_WHEEL_(ev0);
		Assert.equals(0, probe.backCalls);
		Assert.equals(2, probe.nextCalls);
	}

	// —— shrinkage 门闩组（:109-138）——

	// 展开首拉门闩（:118-125——data==true 且 getFriend==false：
	// getFriendList(false,true) 发帖（载荷 user:false——friendList null
	// 且本地无缓存落末路 :880-894）并置闩；二次展开闩挡不再发）
	public function test_shrinkage_expand_first_pull_posts_once() {
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		fl.getFriend = false;
		var ev = new ViewEvent(PaginationFriend.SHRINKAGE);
		ev.data = true;
		fl.shrinkage(ev);
		Assert.equals(1, env.rec.postCount);
		Assert.equals("http://appimg.qq.com/mc/mymc.php?mod=friend", env.rec.postedUrl);
		Assert.isFalse(Reflect.field(env.rec.postedValue, "user"));
		Assert.isTrue(fl.getFriend);
		// 二次展开：门闩已立——不再发帖（:119-123 整段跳过）
		var ev2 = new ViewEvent(PaginationFriend.SHRINKAGE);
		ev2.data = true;
		fl.shrinkage(ev2);
		Assert.equals(1, env.rec.postCount);
	}

	// 收起零请求（:126-128——data != true：effStart(1) 收起，不进首拉
	// 段、零发帖）
	public function test_shrinkage_collapse_no_post() {
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		fl.getFriend = false;
		var ev = new ViewEvent(PaginationFriend.SHRINKAGE);
		ev.data = false;
		fl.shrinkage(ev);
		Assert.equals(0, env.rec.postCount);
	}

	// —— 翻页/串门委托组（:140-182）——

	/** 换入探针 mainCommand（保存真身位，teardown 还原）。注意先经
	 * getter 物化真身再存位——_mainCommand 惰性建（Command.as:54-61），
	 * 若此刻尚未建例而直存 null，teardown 的还原会把探针留在原位。 */
	function swapInProbe():ProbeMainCommand {
		var cmd = Command.getInstance();
		savedMainCommand = cmd.mainCommand;
		var probe:ProbeMainCommand = cast Type.createEmptyInstance(ProbeMainCommand);
		probe.calls = [];
		cmd._mainCommand = probe;
		return probe;
	}

	// 五路翻页/搜索委托（:152-155/:164-167/:169-172/:174-177/:179-182——
	// 方法名映射逐字 + **param1.data.toString()** 转串转发：数值 data
	// 2 → "2" 串）
	public function test_page_forwards_delegate_with_tostring_payload() {
		var probe = swapInProbe();
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		var ev = new ViewEvent("x");
		ev.data = 2;
		fl.back(ev);
		fl.next(ev);
		fl.backEnd(ev);
		fl.nextEnd(ev);
		fl.search(ev);
		Assert.equals(5, probe.calls.length);
		Assert.equals("friendBackPage", probe.calls[0].name);
		Assert.equals("friendNextPage", probe.calls[1].name);
		Assert.equals("friendBackEndPage", probe.calls[2].name);
		Assert.equals("friendNextEndPage", probe.calls[3].name);
		Assert.equals("searchFriend", probe.calls[4].name);
		// data.toString() 转串（:153/:166/:171/:176/:180——入参是 Int 2，
		// 转发后是 String "2"）
		for (c in probe.calls) {
			Assert.equals("2", c.arg);
			Assert.isTrue(Std.isOfType(c.arg, String));
		}
	}

	// 串门与排序委托（:140-143/:80-83——friend 的 data **原样不转串**
	// （对象直通 setUser）；sortByExp 固定字面量 "exp"）
	public function test_friend_and_sort_delegates() {
		var probe = swapInProbe();
		var fl:FriendLayer = cast Type.createEmptyInstance(FriendLayer);
		var data:Dynamic = {uId: "9001"};
		var ev = new ViewEvent("x");
		ev.data = data;
		fl.friend(ev);
		Assert.equals(1, probe.calls.length);
		Assert.equals("setUser", probe.calls[0].name);
		// data 原样转发——同一对象引用（:142 `param1.data` 无 toString）
		Assert.isTrue(probe.calls[0].arg == data);
		fl.sortByExp(new Event("x"));
		Assert.equals(2, probe.calls.length);
		Assert.equals("sortBy", probe.calls[1].name);
		Assert.equals("exp", probe.calls[1].arg);
	}
}
