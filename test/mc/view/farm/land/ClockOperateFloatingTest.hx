package mc.view.farm.land;

import mc.control.ViewControl;
import mc.events.FloatingEvent;
import mc.view.farm.animals.Animal;
import mc.view.farm.land.ClockOperateFloating;
import utest.Assert;

/**
 * mc.view.farm.land.ClockOperateFloating 纯逻辑（issue #91 write-tests，
 * 对 stub 失败）：动物生产倒计时浮动钟的 start 起/闭双闸。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/ClockOperateFloating.as
 * —— start :48-60（`_timer == null && _t > 0` → 起 Timer(100) 挂
 *   onTimer；否则 `Float.close(this)` 派 FLOATING_CLOSE + `_animal =
 *   null`——**_t<=0 立即自闭不开表**是 stub 头注自标钉点、review
 *   round 1 点名的覆盖缺口；_timer 已在也非 null 时同走自闭——
 *   两分支互斥）。
 *
 * 驱动说明：ctor 建素材件进显示链 stub 期掷——测试经
 * Type.createEmptyInstance 真空实例 + @:access 注入 _t/_timer/
 * _animal 驱动私有面。Float.close 经 ViewControl 派 FLOATING_CLOSE
 * （Float.as:14-19——事件通道是现成真身），监听 ViewControl 捕获。
 * Timer 起表后立刻 stop 回收——100ms 窗口内 onTimer 不触发断言面。
 */
@:access(mc.view.farm.land.ClockOperateFloating)
class ClockOperateFloatingTest {
	public function new() {}

	var closeHits:Int = 0;

	function onClose(e:FloatingEvent):Void {
		closeHits++;
	}

	function setup() {
		closeHits = 0;
		ViewControl.getInstance().addEventListener(FloatingEvent.FLOATING_CLOSE, onClose);
	}

	function teardown() {
		ViewControl.getInstance().removeEventListener(FloatingEvent.FLOATING_CLOSE, onClose);
	}

	function makeClock(t:Float):ClockOperateFloating {
		var c = cast(Type.createEmptyInstance(ClockOperateFloating), ClockOperateFloating);
		c._t = t;
		c._timer = null;
		c._animal = cast(Type.createEmptyInstance(Animal), Animal);
		return c;
	}

	// _t>0 且 _timer null → 起表不自闭（:50-53——Timer(100) 挂 onTimer
	// 启动；观测面：_timer 非 null 且 running、无 FLOATING_CLOSE）
	public function test_start_positive_t_starts_timer() {
		var c = makeClock(15);
		c.start();
		Assert.notNull(c._timer);
		Assert.isTrue(c._timer.running);
		Assert.equals(0, closeHits);
		// 回收——心跳不泄到后续用例
		c._timer.stop();
		c._timer = null;
	}

	// _t<=0 → 即闭不开表（:55-58——Float.close 派 FLOATING_CLOSE +
	// _animal 置 null；0 边界入闭支是钉点）
	public function test_start_zero_t_closes_immediately() {
		var c = makeClock(0);
		c.start();
		Assert.equals(1, closeHits);
		Assert.isNull(c._timer);
		Assert.isNull(c._animal);
	}

	// _t 负值同入闭支（`> 0` 判严格——负数不开表）
	public function test_start_negative_t_closes() {
		var c = makeClock(-5);
		c.start();
		Assert.equals(1, closeHits);
		Assert.isNull(c._timer);
	}

	// _timer 已在（非 null）→ 即使 _t>0 也走自闭支（:48 双闸串联——
	// 重复 start 不叠表是钉点）
	public function test_start_existing_timer_closes() {
		var c = makeClock(15);
		c._timer = new openfl.utils.Timer(100);
		c.start();
		Assert.equals(1, closeHits);
		Assert.isNull(c._animal);
	}
}
