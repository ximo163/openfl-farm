package mc.view.main.window.diy;

import mc.view.ViewEvent;
import mc.view.common.ConfirmWindow;
import mc.view.main.window.diy.HunterTile;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.diy.HunterTile 纯逻辑（issue #90 write-tests，对
 * stub 失败）：「看守员」页签的点击三分支——激活/确认隐藏/直接隐藏。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/HunterTile.as
 * —— tileChildClick :75-97 三分支：
 *   status!=1 → mainCommand.activeHunter(itemId)（:80-82——发帖
 *   {itemId,action:"active"}→"cgi_active_guard"，MainCommand.as:572-578）；
 *   status==1 && itemValidTime>0 → 开 ConfirmWindow 确认链（:83-90——
 *   data.text="您的看守员当前还有剩余工资，隐藏看守员后，看守员将不再
 *   帮您看守牧场。是否现在隐藏？<br> <br>特别说明：隐藏看守员后依旧会
 *   正常消耗工资。"逐字；confirmFn 闭包内 setHide(e.data)——**点击时
 *   不发隐藏帖**，确认后才发）；
 *   否则（status==1 && itemValidTime<=0）→ 直 setHide（:92-94——发帖
 *   {itemId,action:"hide"}→"cgi_hide_guard"，MainCommand.as:3373-3379）。
 *
 * 驱动说明：ctor 是显示装配面（stub 期掷），测试经
 * Type.createEmptyInstance 跳过 ctor 直调 tileChildClick。发帖观测
 * RecordingRequest；ConfirmWindow 开窗观测 captureViewControl 的
 * WindowEvent.OPEN（win 载荷 ConfirmWindow 真身——data.text/confirmFn
 * 可断言；confirmFn 驱动后应发 cgi_hide_guard——确认链的 deferred
 * 行为也是本测试钉点）。
 */
@:access(mc.view.main.window.diy.HunterTile)
class HunterTileTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeTile():HunterTile {
		return cast Type.createEmptyInstance(HunterTile);
	}

	function clickEvent(data:Dynamic):ViewEvent {
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = data;
		return e;
	}

	function openedWin():Dynamic {
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.OPEN && e.win != null) return e.win;
		}
		return null;
	}

	// 分支一 status!=1 激活（:80-82）：status 0 → cgi_active_guard
	// {itemId:7,action:"active"}——两键齐备
	public function test_click_inactive_posts_active_hunter() {
		var t = makeTile();
		t.tileChildClick(clickEvent({itemId: 7, status: 0}));
		Assert.equals("cgi_active_guard", env.rec.postedUrl);
		Assert.equals(7, Reflect.field(env.rec.postedValue, "itemId"));
		Assert.equals("active", Reflect.field(env.rec.postedValue, "action"));
	}

	// 分支二 status==1&&itemValidTime>0 开确认窗（:83-90）：点击时
	// **不发帖**——ConfirmWindow 开出、文本逐字
	// changed for #90 write-tests 修正（implement round 1 驳回点——eval
	// Dynamic 读 openfl 访问器恒 null 族）：`Reflect.field(win,"data")`
	// 在 eval 恒 null——data 是 BaseWindow 的 (get,set) 访问器非物理
	// 字段（support/McCommandEnv.hx:88-96 头注同款判据）。断言改走类型
	// 化通道：cast 回 ConfirmWindow 后读公开访问器 data——getter 直返
	// _data backing（BaseWindow.hx:136-138），text 键在匿名对象上
	// Reflect 读回不受影响
	public function test_click_active_with_salary_opens_confirm() {
		var t = makeTile();
		t.tileChildClick(clickEvent({itemId: 7, status: 1, itemValidTime: 99999}));
		Assert.equals(0, env.rec.postCount);
		var win = openedWin();
		Assert.notNull(win);
		Assert.equals("ConfirmWindow", Type.getClassName(Type.getClass(win)).split(".").pop());
		var data:Dynamic = cast(win, ConfirmWindow).data;
		Assert.equals("您的看守员当前还有剩余工资，隐藏看守员后，看守员将不再帮您看守牧场。是否现在隐藏？<br> <br>特别说明：隐藏看守员后依旧会正常消耗工资。", Reflect.field(data, "text"));
	}

	// 分支二确认链 deferred 发帖（:87-89——confirmFn 闭包 setHide）：
	// 驱动 confirmFn → cgi_hide_guard {itemId,action:"hide"}
	// （MainCommand.as:3373-3379）
	// changed for #90 write-tests 修正（implement round 1 驳回点，同上
	// eval Dynamic 读访问器恒 null 族）：confirmFn 是 ConfirmWindow 的
	// (get,set) 访问器（ConfirmWindow.hx:158-163），Reflect.field 读回
	// 恒 null。改走类型化通道读回——getter 直返 _confirmFn backing
	public function test_confirm_fn_posts_hide_hunter() {
		var t = makeTile();
		t.tileChildClick(clickEvent({itemId: 7, status: 1, itemValidTime: 99999}));
		var win = openedWin();
		var fn:Dynamic = cast(win, ConfirmWindow).confirmFn;
		Assert.notNull(fn);
		fn();
		Assert.equals("cgi_hide_guard", env.rec.postedUrl);
		Assert.equals(7, Reflect.field(env.rec.postedValue, "itemId"));
		Assert.equals("hide", Reflect.field(env.rec.postedValue, "action"));
	}

	// 分支三 status==1&&itemValidTime<=0 直隐藏（:92-94）：itemValidTime
	// 0 → 不开确认窗直发 cgi_hide_guard
	public function test_click_active_expired_hides_directly() {
		var t = makeTile();
		t.tileChildClick(clickEvent({itemId: 7, status: 1, itemValidTime: 0}));
		Assert.equals("cgi_hide_guard", env.rec.postedUrl);
		Assert.equals(7, Reflect.field(env.rec.postedValue, "itemId"));
		Assert.equals("hide", Reflect.field(env.rec.postedValue, "action"));
		Assert.isNull(openedWin());
	}

	// 分支三负值同直隐藏（:84 `>` 判式——0 与负都不进确认支）
	public function test_click_active_negative_validtime_hides_directly() {
		var t = makeTile();
		t.tileChildClick(clickEvent({itemId: 7, status: 1, itemValidTime: -5}));
		Assert.equals("cgi_hide_guard", env.rec.postedUrl);
		Assert.isNull(openedWin());
	}
}
