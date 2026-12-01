package mc.view.main.friend;

import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.events.Event;
import openfl.text.TextField;
import com.qzone.qui.makers.TipInputMaker;
import common.LocalData;
import mc.model.MData;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import support.McCommandEnv;
import shim.ClipProps;
import utest.Assert;

/**
 * 测试专用 visible 记录件。mc.view.common.DataLoading 真 ctor 取素材
 * （eval 素材域空 → Null Access），createEmptyInstance 跳过 ctor 则
 * _dataLoading null、set_visible 的 contains(null) 崩——子类 override
 * set_visible 只记不装，断言面是「被写几次、写什么」，不涉及加载动画。
 */
class RecordingLoading extends DataLoading {
	public var visibleWrites:Array<Bool>;

	override private function set_visible(param1:Bool):Bool {
		if (this.visibleWrites != null) {
			this.visibleWrites.push(param1);
		}
		return param1;
	}
}

/**
 * mc.view.main.friend.PaginationFriend 纯逻辑（issue #93 write-tests，
 * 对 stub 失败）：好友栏分页的 ctor 类闸/page·countPage setter 页码
 * 文本与翻页钮使能/next·back·nextEnd·backEnd 四路边界闸与事件载荷/
 * shrinkage 的 friendListFlag 拦窗支路与开合钮翻面/refurbish 的
 * showFriendPage 写回与 refresh 两键事件名分流。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/PaginationFriend.as
 * —— ctor :120-144（param1 null 落 Friend；== Friend 进 10 件缓存 +
 *   UIinit 装配；**否则 throw Error("参数错误，只能是 hf.view.main.Friend")
 *   ——掷错在 UIinit 之前**，非素材链可钉）；
 * —— set page :175-191（`_page=param1` + 页码文本 `page+" / "+countPage`
 *   ;page==1 → backButton.enabled=false+buttonMode=false+
 *   backEndButton.visible=false，否则三件全反）；
 * —— set countPage :291-305（同写页码文本；page==countPage →
 *   nextButton.enabled=false+buttonMode=false，否则双 true——
 *   **没有 backEndButton 侧**）；
 * —— next :545-555（page==countPage 早退——无派发无 loading 写；
 *   否则派 ViewEvent("next") data=searchInputer.text + loading.visible
 *   =getFriendListLoading）；
 * —— back :592-604（同构，闸 page==1，事件 "back"）；
 * —— nextEnd :528-538（同构，闸 page==countPage，事件 "nextEnd"）；
 * —— backEnd :274-284（同构，闸 page==1，事件 "backEnd"）；
 * —— shrinkage :240-262（friendListFlag==false → alertWindow("error",
 *   LocalData.friendTxt) 且 **return 不派发**；否则按 target 是
 *   open_btn/close_btn 翻面两钮 visible——open 触发：open 隐 close 显
 *   :251-254，反之 open 显 close 隐 :256-259——ViewEvent(SHRINKAGE
 *   ="shrinkage") data=close_btn.visible）；
 * —— show :557-590（**page/countPage 两 setter 先于 null 判** :559-560；
 *   param1 null → throw Error("show(参数) --> 参数错误!") :562-564）。
 *
 * 驱动说明：ctor 的 Friend 支装配素材链——测试经 createEmptyInstance
 * 跳过 ctor 注七件（probe 实证：MovieClip/SimpleButton/TextField/
 * TipInputMaker 全无头可构）。searchInputer 是 TipInputMaker 真身：
 * target 注 TextField 后写 tf.text="abc"，其 text getter 返输入值
 * （TipInputMaker.as:52-58——非 tipText 直返）。**backButton/nextButton
 * 的 enabled 是时间轴 expando**（SimpleButton 才有真 enabled——原文
   * 两钮类型 MovieClip 无此属性）：真身按 CLAUDE.md 走 ClipProps 侧表，
 * 断言同通道读（VersionUtilTest 先例）；buttonMode/visible 是 openfl
 * 真属性直读。loading 用 RecordingLoading（类头注释）。getFriendListLoading
 * 与 LocalData.friendListFlag/friendTxt setup/teardown 显式归位。
 * shrinkage 的 target 经 Reflect.setField 写 Event.target（probe 实证
 * eval 可写——openfl Event.target 是 (get,never) 但物理字段在）。
 */
@:access(mc.view.main.friend.PaginationFriend)
class PaginationFriendTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.captureViewControl([]);
		MData.getInstance().mainData.getFriendListLoading = false;
		LocalData.friendListFlag = true;
		LocalData.friendTxt = "好友列表功能暂不可用";
	}

	function teardown() {
		env.releaseViewControl();
		MData.getInstance().mainData.getFriendListLoading = false;
		MData.getInstance().mainData.showFriendPage = 1;
		LocalData.friendListFlag = true;
	}

	/** 空实例 + 七件注入；返回 pag。 */
	function makePag():PaginationFriend {
		var p:PaginationFriend = cast Type.createEmptyInstance(PaginationFriend);
		p.backButton = new MovieClip();
		p.nextButton = new MovieClip();
		p.backEndButton = new SimpleButton();
		p.pageTextShow = new TextField();
		p.open_btn = new MovieClip();
		p.close_btn = new MovieClip();
		var loading:RecordingLoading = cast Type.createEmptyInstance(RecordingLoading);
		loading.visibleWrites = [];
		p.loading = loading;
		var inputer = new TipInputMaker();
		var tf = new TextField();
		inputer.target = tf;
		tf.text = "abc";
		p.searchInputer = inputer;
		p._page = 1;
		p._countPage = 1;
		return p;
	}

	function eventsOf(p:PaginationFriend):Array<ViewEvent> {
		var seen:Array<ViewEvent> = [];
		for (name in ["next", "back", "nextEnd", "backEnd", "shrinkage"]) {
			p.addEventListener(name, function(e:ViewEvent) seen.push(e));
		}
		return seen;
	}

	// ctor 类闸（:127-143——非 Friend 类掷错，文案逐字；掷错在 UIinit
	// 素材链之前，无注入直钉）
	public function test_ctor_non_friend_class_throws_verbatim() {
		var err:Dynamic = null;
		try {
			new PaginationFriend(cast TextField);
		} catch (e:Dynamic) {
			err = e;
		}
		Assert.notNull(err);
		var msg:String = err.message != null ? err.message : Std.string(err);
		Assert.equals("参数错误，只能是 hf.view.main.Friend", msg);
	}

	// set page 首页闸（:179-190——page=1：backButton enabled/buttonMode
	// 双 false、backEndButton 隐；页码文本 "1 / 3"）
	public function test_set_page_first_disables_back_controls() {
		var p = makePag();
		p._countPage = 3;
		p.page = 1;
		Assert.equals("1 / 3", p.pageTextShow.text);
		Assert.isFalse(ClipProps.get(p.backButton, "enabled"));
		Assert.isFalse(p.backButton.buttonMode);
		Assert.isFalse(p.backEndButton.visible);
	}

	// set page 非首页（:183-189——三件全反：enabled/buttonMode true、
	// backEndButton 显）
	public function test_set_page_beyond_first_enables_back_controls() {
		var p = makePag();
		p._countPage = 3;
		p.page = 2;
		Assert.equals("2 / 3", p.pageTextShow.text);
		Assert.isTrue(ClipProps.get(p.backButton, "enabled"));
		Assert.isTrue(p.backButton.buttonMode);
		Assert.isTrue(p.backEndButton.visible);
	}

	// set countPage 末页闸（:291-305——page==countPage：nextButton 双
	// false；文本同写）
	public function test_set_countPage_last_disables_next() {
		var p = makePag();
		p._page = 2;
		p.countPage = 2;
		Assert.equals("2 / 2", p.pageTextShow.text);
		Assert.isFalse(ClipProps.get(p.nextButton, "enabled"));
		Assert.isFalse(p.nextButton.buttonMode);
	}

	// set countPage 非末页（:301-304——nextButton 双 true）
	public function test_set_countPage_not_last_enables_next() {
		var p = makePag();
		p._page = 2;
		p.countPage = 5;
		Assert.isTrue(ClipProps.get(p.nextButton, "enabled"));
		Assert.isTrue(p.nextButton.buttonMode);
	}

	// next 边界早退（:546-549——page==countPage：无派发、loading 零写）
	public function test_next_at_last_page_early_returns() {
		var p = makePag();
		var seen = eventsOf(p);
		p._page = 2;
		p._countPage = 2;
		p.next(null);
		Assert.equals(0, seen.length);
		var loading:RecordingLoading = cast p.loading;
		Assert.equals(0, loading.visibleWrites.length);
	}

	// next 通行（:550-554——派 "next"、data=searchInputer 输入值 "abc"、
	// loading.visible 写 getFriendListLoading 值）
	public function test_next_dispatches_with_search_text_and_loading() {
		var p = makePag();
		var seen = eventsOf(p);
		MData.getInstance().mainData.getFriendListLoading = true;
		p._page = 1;
		p._countPage = 3;
		p.next(null);
		Assert.equals(1, seen.length);
		Assert.equals("next", seen[0].type);
		Assert.equals("abc", seen[0].data);
		var loading:RecordingLoading = cast p.loading;
		Assert.equals(1, loading.visibleWrites.length);
		Assert.isTrue(loading.visibleWrites[0]);
	}

	// back 边界与通行（:592-604——page==1 早退；page 2 派 "back" 同载荷）
	public function test_back_guard_and_dispatch() {
		var p = makePag();
		var seen = eventsOf(p);
		p._page = 1;
		p._countPage = 3;
		p.back(null);
		Assert.equals(0, seen.length);

		p._page = 2;
		p.back(null);
		Assert.equals(1, seen.length);
		Assert.equals("back", seen[0].type);
		Assert.equals("abc", seen[0].data);
	}

	// nextEnd/backEnd 同构四闸（:274-284/:528-538——事件名 "backEnd"/
	// "nextEnd" 逐字、同 searchInputer.text 载荷、同边界早退）
	public function test_end_page_guards_and_dispatch() {
		var p = makePag();
		var seen = eventsOf(p);
		// nextEnd 末页早退
		p._page = 2;
		p._countPage = 2;
		p.nextEnd(null);
		Assert.equals(0, seen.length);
		// nextEnd 通行
		p._countPage = 3;
		p.nextEnd(null);
		Assert.equals(1, seen.length);
		Assert.equals("nextEnd", seen[0].type);
		Assert.equals("abc", seen[0].data);
		// backEnd 首页早退
		p._page = 1;
		p.backEnd(null);
		Assert.equals(1, seen.length);
		// backEnd 通行
		p._page = 2;
		p.backEnd(null);
		Assert.equals(2, seen.length);
		Assert.equals("backEnd", seen[1].type);
		Assert.equals("abc", seen[1].data);
	}

	// shrinkage 拦窗支路（:242-247——friendListFlag false：alertWindow(
	// "error", friendTxt) 进 ViewControl OPEN 流 + return 不派发、两钮
	// visible 不动）
	public function test_shrinkage_flag_false_alerts_and_returns() {
		var p = makePag();
		var seen = eventsOf(p);
		LocalData.friendListFlag = false;
		p.open_btn.visible = true;
		p.close_btn.visible = false;
		p.shrinkage(new Event("click"));
		Assert.equals(0, seen.length);
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("AlertWindow", env.windowEvents[0].name);
		Assert.equals("error", env.windowEvents[0].arg.type);
		Assert.equals("好友列表功能暂不可用", env.windowEvents[0].arg.text);
		// 两钮未翻面
		Assert.isTrue(p.open_btn.visible);
		Assert.isFalse(p.close_btn.visible);
	}

	// shrinkage 开合翻面（:249-261——target==open_btn：open 隐 close 显、
	// 派 SHRINKAGE data=true；target==close_btn：open 显 close 隐、
	// data=false）
	public function test_shrinkage_toggles_buttons_and_dispatches_close_visible() {
		var p = makePag();
		var seen = eventsOf(p);
		p.open_btn.visible = true;
		p.close_btn.visible = false;
		var openEvent = new Event("click");
		Reflect.setField(openEvent, "target", p.open_btn);
		p.shrinkage(openEvent);
		Assert.isFalse(p.open_btn.visible);
		Assert.isTrue(p.close_btn.visible);
		Assert.equals(1, seen.length);
		Assert.equals("shrinkage", seen[0].type);
		Assert.isTrue(seen[0].data);

		var closeEvent = new Event("click");
		Reflect.setField(closeEvent, "target", p.close_btn);
		p.shrinkage(closeEvent);
		Assert.isTrue(p.open_btn.visible);
		Assert.isFalse(p.close_btn.visible);
		Assert.equals(2, seen.length);
		Assert.isFalse(seen[1].data);
	}

	// show null 掷错（:557-564——page/countPage 两 setter 已先跑：页码
	// 文本写入后 throw，文案逐字）
	public function test_show_null_throws_after_page_setters() {
		var p = makePag();
		var err:Dynamic = null;
		try {
			p.show(null, 2, 3);
		} catch (e:Dynamic) {
			err = e;
		}
		Assert.notNull(err);
		var msg:String = err.message != null ? err.message : Std.string(err);
		Assert.equals("show(参数) --> 参数错误!", msg);
		// 两 setter 先行（:559-560 在 null 判 :562 之前）
		Assert.equals("2 / 3", p.pageTextShow.text);
	}

	/** refurbish 事件捕获助手——eventsOf 不含 refurbish 两名，单独挂。 */
	function refurbishEventsOf(p:PaginationFriend):Array<ViewEvent> {
		var seen:Array<ViewEvent> = [];
		p.addEventListener("refurbish", function(e:ViewEvent) seen.push(e));
		p.addEventListener("refurbish2", function(e:ViewEvent) seen.push(e));
		return seen;
	}

	// refurbish 的 refresh_btn 分流（PaginationFriend.as:222-235——首行
	// 恒写 mainData.showFriendPage=1 :224；target.name=="refresh_btn"
	// 派 ViewEvent(REFURBISH="refurbish") :226-228；loading.visible 写
	// getFriendListLoading 值 :232。target 经 Reflect.setField 写
	// Event.target + 具名 MovieClip——shrinkage 用例同手法）
	public function test_refurbish_refresh_btn_dispatches_refurbish() {
		var p = makePag();
		var seen = refurbishEventsOf(p);
		MData.getInstance().mainData.getFriendListLoading = true;
		MData.getInstance().mainData.showFriendPage = 3;
		var refreshBtn = new MovieClip();
		refreshBtn.name = "refresh_btn";
		var ev = new Event("mouseDown");
		Reflect.setField(ev, "target", refreshBtn);
		p.refurbish(ev);
		// showFriendPage 恒写回 1（:224——无条件先行于分流）
		Assert.equals(1, MData.getInstance().mainData.showFriendPage);
		Assert.equals(1, seen.length);
		Assert.equals("refurbish", seen[0].type);
		var loading:RecordingLoading = cast p.loading;
		Assert.equals(1, loading.visibleWrites.length);
		Assert.isTrue(loading.visibleWrites[0]);
	}

	// refresh2_btn 分流（:229-231——target.name=="refresh2_btn" 派
	// ViewEvent(REFURBISH2="refurbish2")；showFriendPage 写回同为先行）
	public function test_refurbish_refresh2_btn_dispatches_refurbish2() {
		var p = makePag();
		var seen = refurbishEventsOf(p);
		MData.getInstance().mainData.showFriendPage = 2;
		var refresh2Btn = new MovieClip();
		refresh2Btn.name = "refresh2_btn";
		var ev = new Event("mouseDown");
		Reflect.setField(ev, "target", refresh2Btn);
		p.refurbish(ev);
		Assert.equals(1, MData.getInstance().mainData.showFriendPage);
		Assert.equals(1, seen.length);
		Assert.equals("refurbish2", seen[0].type);
		// loading.visible 写 getFriendListLoading（setup 置 false——写入
		// 值随主数据位走，:232 直通赋值）
		var loading:RecordingLoading = cast p.loading;
		Assert.equals(1, loading.visibleWrites.length);
		Assert.isFalse(loading.visibleWrites[0]);
	}
}
