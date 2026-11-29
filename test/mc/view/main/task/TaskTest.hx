package mc.view.main.task;

import mc.view.main.task.Task;
import openfl.display.Sprite;
import openfl.events.Event;
import support.FakeStage;
import utest.Assert;

/**
 * mc.view.main.task.Task 纯逻辑（issue #90 write-tests，对 stub 失败）：
 * 牧场任务条基窗的双按钮排布数学、taskAddChild 缓存语义、居中公式与
 * operation 的 fun 调用。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/task/Task.as
 * —— 字段缺省 :14-54（双按钮各八件缺省：高 25、宽 60、字号 12、白字
 * 16777215、不加粗、空字体、bgAlpha 0；operation label "接受"/cancel
 * "取消"；_addOperationButton/_addCancelButton 缺省**皆 true**——双按钮
 * 是默认形态）。
 * —— init 双按钮排布 :125-130（x=(width-w1-w2-20)*0.5——370 宽、各 60
 * 宽 → (370-60-60-20)*0.5=115；y=height-h-18——260-25-18=217；cancel
 * x=operation.x+operation.width+20=195、y 同式 217——间距 20 逐字）。
 * —— init 单按钮居中 :131-139（只有 operation 时 x=(width-w)*0.5——
 * (370-60)*0.5=155；只有 cancel 同式）。
 * —— taskAddChild :173-177（**只 push addChildCache 并返 param1，不
 * 直接 addChild**——init 前调入缓存不入显示树；init 的 while 循环
 * :122-126 统一落）。
 * —— toCenterPositon :209-213（x=Math.floor(stage.stageWidth*0.5-width
 * *0.5)、y 同式——800x600 台、370x260 窗 → x=floor(400-185)=215、
 * y=floor(300-130)=170）。
 * —— operation :215-221（fun!=null 时调 fun()——null 静默）。
 *
 * 驱动说明（changed for #90 attempt 2，review 驳回点）：真 ctor
 * `new Task()` 驱动——Type.createEmptyInstance 跳过字段初始化器
 * （lesson #87 登记坑），缺省值断言永远读 null、init 的
 * addChildCache/_addOperationButton 位也全空，implement 填身后依旧红，
 * 属不可修死结；真 ctor 全链（BaseWindow→LipiPanel）eval 可建（本套件
 * LevelAndExperienceTest 同链先例，容器内 probe 复核）。stage 注入用
 * support.FakeStage.make() + 反射写 stageWidth/stageHeight：init 以
 * toCenterPositon 收尾需要 stage；且 width/height 写入走
 * LipiUIComponent.set_width 真身（#86）→ invalidateDisplayList →
 * stage.invalidate()——匿名对象过不了这条写路径（eval 对非实例调用掷
 * Unexpected value），FakeStage 是真 Stage，stage.invalidate() 只写
 * __invalidated/__renderDirty 两个物理字段（openfl 9.5.2 Stage.hx:1277
 * -1282），stageWidth/stageHeight 是 (default,null) 物理位反射写后直读
 * （Stage.hx:806/878，容器内 probe 写读复核）。
 */
@:access(mc.view.main.task.Task)
class TaskTest {
	public function new() {}

	function makeTask():Task {
		return new Task();
	}

	function injectStage(win:Task, w:Int, h:Int):Void {
		// FakeStage 是真 Stage（非匿名对象）：set_width → invalidateDisplayList
		// → stage.invalidate() 写路径终点安全；宽高反射写物理位供
		// toCenterPositon 读取
		var stage = FakeStage.make();
		Reflect.setField(stage, "stageWidth", w);
		Reflect.setField(stage, "stageHeight", h);
		Reflect.setField(win, "stage", stage);
	}

	// 缺省值八件（:14-54——高 25/宽 60/字号 12/白 16777215/不粗/空字体/
	// bgAlpha 0/双门 true——**字段初值本身是行为钉点**：setter 未调时
	// init 按这套值建钮）
	public function test_field_defaults_verbatim() {
		var t = makeTask();
		Assert.equals(25, t._operationButtonHeight);
		Assert.equals(60, t._operationButtonWidth);
		Assert.equals(12, t._operationButtonTextSize);
		Assert.equals(16777215, t._operationButtonTextColor);
		Assert.isFalse(t._operationButtonTextBold);
		Assert.equals("", t._operationButtonTextFont);
		Assert.equals(0, t._operationButtonbgAlpha);
		Assert.equals("接受", t._operationButtonLabel);
		Assert.equals("取消", t._cancelButtonLabel);
		Assert.isTrue(t._addOperationButton);
		Assert.isTrue(t._addCancelButton);
	}

	// setter 单行写位（:57-246——operationButtonLabel 写进 _operationButton
	// Label 存根，init 时才消费——写位即存是 setter 族的全部语义）
	public function test_setters_write_backing_fields() {
		var t = makeTask();
		t.operationButtonLabel = "确定";
		t.cancelButtonLabel = "放弃";
		t.operationButtonWidth = 80;
		t.addCancelButton = false;
		t.operationButtonTextSize = 14;
		Assert.equals("确定", t._operationButtonLabel);
		Assert.equals("放弃", t._cancelButtonLabel);
		Assert.equals(80, t._operationButtonWidth);
		Assert.isFalse(t._addCancelButton);
		Assert.equals(14, t._operationButtonTextSize);
	}

	// operationAction 存 fun（:142-145——闭包写进 fun 位，operation 时调）
	public function test_operation_action_stores_fun() {
		var t = makeTask();
		var called = false;
		t.operationAction = function() called = true;
		Assert.notNull(t.fun);
	}

	// 双按钮排布（:125-130——370x260 窗、60x25 双钮：operation x=115/
	// y=217；cancel x=195/y=217——间距 20 逐字）
	public function test_init_dual_button_layout_math() {
		var t = makeTask();
		injectStage(t, 800, 600);
		// width/height 是 BaseWindow 显示件位——裸写模拟 ctor 的 370/260
		t.width = 370;
		t.height = 260;
		t.init();
		Assert.equals(115, t.operationButton.x);
		Assert.equals(217, t.operationButton.y);
		Assert.equals(195, t.cancelButton.x);
		Assert.equals(217, t.cancelButton.y);
	}

	// 单 operation 钮居中（:131-135——addCancelButton=false 时
	// x=(370-60)*0.5=155、y=217）
	public function test_init_single_operation_centered() {
		var t = makeTask();
		injectStage(t, 800, 600);
		t.width = 370;
		t.height = 260;
		t.addCancelButton = false;
		t.init();
		Assert.equals(155, t.operationButton.x);
		Assert.equals(217, t.operationButton.y);
		Assert.isNull(t.cancelButton);
	}

	// 单 cancel 钮居中（:136-139——addOperationButton=false 时 cancel
	// x=155、y=217）
	public function test_init_single_cancel_centered() {
		var t = makeTask();
		injectStage(t, 800, 600);
		t.width = 370;
		t.height = 260;
		t.addOperationButton = false;
		t.init();
		Assert.isNull(t.operationButton);
		Assert.equals(155, t.cancelButton.x);
		Assert.equals(217, t.cancelButton.y);
	}

	// taskAddChild 只缓存（:174-176——init 前调：件入 addChildCache 但
	// **不在显示树**——numChildren 不涨；返值为 param1 本体）
	public function test_taskAddChild_caches_only_before_init() {
		var t = makeTask();
		var s = new Sprite();
		var before = t.numChildren;
		var ret = t.taskAddChild(s);
		Assert.equals(before, t.numChildren);
		Assert.isTrue(t.addChildCache.indexOf(s) != -1);
		Assert.isTrue(ret == s);
	}

	// init 落缓存（:122-126——缓存件在 init 统一 addChild：init 后件进
	// 显示树）
	// changed for #90 write-tests 修正（implement round 1 驳回点——与原版
	// 行为结构性矛盾）：原断言 `s.parent == t` 在原版也不成立——Task.init
	// 的 `this.addChild(缓存件)` 走 LipiPanel.addChild 覆写重定向进
	// _contentPane 内容区（LipiPanel.as:366-374 原文即如此，ports
	// LipiPanel.hx:75-81 同款逐字），s.parent 在原版同样是 contentPane
	// 而非窗本体。修正：改钉「缓存件经窗的显示列表接口可达」——
	// numChildren/getChildAt 是同族覆写重定向通道（LipiPanel.hx:239-242/
	// 251-255），内容与原版观测面一致且不断 parent 居间性
	public function test_init_flushes_cache_to_display_list() {
		var t = makeTask();
		injectStage(t, 800, 600);
		t.width = 370;
		t.height = 260;
		var s = new Sprite();
		t.taskAddChild(s);
		t.init();
		var found = false;
		for (i in 0...t.numChildren) {
			if (t.getChildAt(i) == s) found = true;
		}
		Assert.isTrue(found);
	}

	// toCenterPositon 居中公式（:210-212——800x600 台、370x260 窗：
	// x=floor(400-185)=215、y=floor(300-130)=170——Math.floor 是钉点：
	// 奇数差 half 下取整）
	public function test_to_center_position_floor_math() {
		var t = makeTask();
		injectStage(t, 800, 600);
		t.width = 370;
		t.height = 260;
		t.toCenterPositon();
		Assert.equals(215, t.x);
		Assert.equals(170, t.y);
	}

	// toCenterPositon 奇差截断（:210-212——801 宽台、370 宽窗：half 差
	// 215.5 → floor 215——floor 不是 round 的逐字钉点）
	public function test_to_center_position_truncates_half() {
		var t = makeTask();
		injectStage(t, 801, 600);
		t.width = 370;
		t.height = 260;
		t.toCenterPositon();
		Assert.equals(215, t.x);
	}

	// operation 调 fun（:216-220——fun 非 null 时调用：点击语义的核心）
	public function test_operation_invokes_fun() {
		var t = makeTask();
		var called = 0;
		t.operationAction = function() called++;
		t.operation(new Event("x"));
		Assert.equals(1, called);
	}

	// operation null 静默（:217 `!=null` 判——未 set operationAction 时
	// 点击不炸不调）
	public function test_operation_null_fun_silent() {
		var t = makeTask();
		t.operation(new Event("x"));
		Assert.isNull(t.fun);
	}
}
