package mc.view.main.levelup;

import mc.view.main.levelup.LevelUpModule;
import mc.view.main.levelup.LevelUpWindow;
import openfl.events.Event;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.levelup.LevelUpModule 纯逻辑（issue #90 write-tests，对
 * stub 失败）：升级弹窗模块壳的逐级开窗 while 循环。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpModule.as
 * —— __onLevelUp :19-31（preLevel/nowLevel int 化后
 * **while(nowLevel>preLevel) new LevelUpWindow(nowLevel--,model)**——
 * 连升多级时每级各弹一窗、自减在循环体内（先建后减，等级从高往低
 * 逐窗）。LevelUpWindow ctor 即 initData（发帖 cgi_get_animals——
 * MainCommand.as:632-641）+ initUI——**建窗行为以发帖数为观测通道**：
 * 每窗一帖，preLevel 2 → nowLevel 5 跨 3 级应见 3 帖）。
 *
 * 驱动说明：ctor 建 LevelUpModel + 挂 USER_LEVEL_UP 监听——stub 期
 * ctor 掷，测试经 Type.createEmptyInstance 跳过 ctor 直调私有
 * __onLevelUp（ModelEvent 真身构造 data={preLevel,nowLevel} 驱动）。
 * **本组测试的失败形态注定是 stub 掷**——write-tests 钉的是行为契约：
 * 实现充真身后 while 循环每转建一窗、窗 ctor 发帖，RecordingRequest
 * postCount 即开窗数的代理计数。
 */
@:access(mc.view.main.levelup.LevelUpModule)
class LevelUpModuleTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
	}

	function teardown() {
		env.restoreRecorder();
	}

	function makeModule():LevelUpModule {
		return cast Type.createEmptyInstance(LevelUpModule);
	}

	function levelEvent(pre:Int, now:Int):mc.model.ModelEvent {
		var e = new mc.model.ModelEvent("x");
		e.data = {preLevel: pre, nowLevel: now};
		return e;
	}

	// 跨级开窗计数（:24-29——preLevel 2 → nowLevel 5 跨 3 级：while 三转
	// 建 3 窗，窗 ctor initData 发帖 cgi_get_animals——postCount==3 即
	// 「每级各弹一窗」的代理观测）
	public function test_multi_level_opens_one_window_per_level() {
		var m = makeModule();
		m.__onLevelUp(levelEvent(2, 5));
		Assert.equals(3, env.rec.postCount);
	}

	// 单级一窗（:24-29——preLevel 4 → nowLevel 5：while 一转 1 帖）
	public function test_single_level_one_window() {
		var m = makeModule();
		m.__onLevelUp(levelEvent(4, 5));
		Assert.equals(1, env.rec.postCount);
	}

	// 零跨度不开窗（:24 while 判式——preLevel==nowLevel 时 `>` 假不进
	// 循环：0 帖）
	public function test_equal_levels_no_window() {
		var m = makeModule();
		m.__onLevelUp(levelEvent(5, 5));
		Assert.equals(0, env.rec.postCount);
	}

	// 逆序不开窗（:24——nowLevel<preLevel 同样 `>` 假：0 帖——数据面
	// 异常输入的直通语义）
	public function test_reverse_levels_no_window() {
		var m = makeModule();
		m.__onLevelUp(levelEvent(6, 5));
		Assert.equals(0, env.rec.postCount);
	}
}
