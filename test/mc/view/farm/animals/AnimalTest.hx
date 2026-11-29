package mc.view.farm.animals;

import mc.model.FarmData;
import mc.view.farm.animals.Animal;
import utest.Assert;

/**
 * mc.view.farm.animals.Animal 纯逻辑（issue #91 write-tests，对 stub
 * 失败）：动物游走状态机的速度算术与方位映射、停止语义、data setter
 * 的步进重置。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Animal.as
 * —— changeState :265-318（`_movx/_movy` 先重置 1.6 再
 *   `+= (status-5)/6`：status 1 → 1.6-4/6≈0.933…、status 3 →
 *   1.6-2/6≈1.266…、status 5 → 1.6 恒、status 6 → 1.6+1/6≈1.766…；
 *   方位表 _posArray=["upleft","upright","downleft","downright","stop"]
 *   :51 按下标映 ±x/±y：0 upleft（-x,-y）、1 upright（+x,-y）、
 *   2 downleft（-x,+y）、3 downright（+x,+y）、4 stop（0,0）；param1
 *   !=-1 指名下标、_data 缺失或 status==ANIMAL_SHENGCHAN(4) 早退不
 *   动步进 :268-275）；
 * —— mov :149-159（!_stopContinue → changeState(param1) 传递、
 *   !_noSkin → canMove=true；_stopContinue 置位什么都不做）；
 * —— stopMov :320-331（canMove=false、_delayTime 在则 stop+摘监听+
 *   置 null+waitingShengChan=false、恒 setState(4)）；data setter
 *   :368-377（_data 写入 + movx/movy 重置 1.6 恒、非 null 起
 *   setStatus(status)）；
 * —— setStatus :389-473（_type=="" 空类型早退 :395-398——不发素材
 *   请求不动步进；status==ANIMAL_SHENGCHAN → delayTime 清链+
 *   waitingShengChan=false 早退 :458-468，否则 mov()）；
 * —— begin/stopMovEvent :204-207/:189-192（canMove 直写开关）。

 * 驱动说明：ctor 原文取 DataLoading 素材可空（:72-77——MaterialLib
 * 空表 getMaterial 返 null、addChild 跳过），但真身依赖素材链，测试
 * 经 Type.createEmptyInstance 真空实例驱动；private 位 _data/_movx/
 * _movy/_noSkin/_delayTime/_type 经 @:access 注入观测。changeState
 * 的随机分支（:286-293 `Math.random()>0.4`）不测——指名下标
 * param1 是确定性通路（CLAUDE.md 禁随机依赖）。status 值注入用
 * FarmData.ANIMAL_*（1-6，Animal.as:272 消费同一常量面）。
 */
@:access(mc.view.farm.animals.Animal)
class AnimalTest {
	public function new() {}

	function makeAnimal(status:Int):Animal {
		var a = cast(Type.createEmptyInstance(Animal), Animal);
		a._data = {serial: 0, cId: "1001", status: status};
		a._stopContinue = false;
		a._noSkin = false;
		a._delayTime = null;
		a.canMove = false;
		a.waitingShengChan = false;
		a.feeding = false;
		return a;
	}

	// —— changeState 速度算术组（:276-279）——

	// status 1 幼仔步进（1.6+(1-5)/6 = 1.6-0.666…=0.9333…——upright
	// 指名 +x 向：_x=+步进、_y=-步进）
	public function test_changeState_speed_status1() {
		var a = makeAnimal(1);
		a.changeState(1);
		var expect = 1.6 + (1 - 5) / 6;
		Assert.equals(expect, a._x);
		Assert.equals(-expect, a._y);
	}

	// status 5 产后步进恒 1.6（(5-5)/6=0 不偏）
	public function test_changeState_speed_status5_neutral() {
		var a = makeAnimal(5);
		a.changeState(1);
		Assert.equals(1.6, a._x);
		Assert.equals(-1.6, a._y);
	}

	// status 6 收获步进 1.6+1/6（最快档）
	public function test_changeState_speed_status6() {
		var a = makeAnimal(6);
		a.changeState(1);
		var expect = 1.6 + (6 - 5) / 6;
		Assert.equals(expect, a._x);
		Assert.equals(-expect, a._y);
	}

	// —— changeState 方位映射组（:294-316——五档逐字）——

	// 0 upleft：双负
	public function test_changeState_direction_upleft() {
		var a = makeAnimal(5);
		a.changeState(0);
		Assert.equals(-1.6, a._x);
		Assert.equals(-1.6, a._y);
	}

	// 2 downleft：x 负 y 正
	public function test_changeState_direction_downleft() {
		var a = makeAnimal(5);
		a.changeState(2);
		Assert.equals(-1.6, a._x);
		Assert.equals(1.6, a._y);
	}

	// 3 downright：双正
	public function test_changeState_direction_downright() {
		var a = makeAnimal(5);
		a.changeState(3);
		Assert.equals(1.6, a._x);
		Assert.equals(1.6, a._y);
	}

	// 4 stop：双零（:313-315——步进算完仍被方位覆盖归零，顺/逆序钉点）
	public function test_changeState_direction_stop_zeroes() {
		var a = makeAnimal(6);
		a.changeState(4);
		Assert.equals(0, a._x);
		Assert.equals(0, a._y);
	}

	// —— changeState 早退组（:268-275）——

	// _data 缺失早退（_x/_y 保持入前状态——入前注入 9/9 探针）
	public function test_changeState_no_data_early_return() {
		var a = makeAnimal(5);
		a._data = null;
		a._x = 9;
		a._y = 9;
		a.changeState(1);
		Assert.equals(9, a._x);
		Assert.equals(9, a._y);
	}

	// status==SHENGCHAN(4) 早退（:272-275——生产中的动物不换向不
	// 动步进；FarmData.ANIMAL_SHENGCHAN=4 出处 FarmData.hx:37）
	public function test_changeState_shengchan_early_return() {
		var a = makeAnimal(FarmData.ANIMAL_SHENGCHAN);
		a._x = 9;
		a._y = 9;
		a.changeState(1);
		Assert.equals(9, a._x);
		Assert.equals(9, a._y);
	}

	// —— mov/stopMov 语义组（:149-159/:320-331）——

	// mov 传递 changeState 且置 canMove（!_noSkin：步进按 status 换、
	// canMove=true）
	public function test_mov_invokes_changeState_sets_canMove() {
		var a = makeAnimal(5);
		a.mov(3);
		Assert.equals(1.6, a._x);
		Assert.equals(1.6, a._y);
		Assert.isTrue(a.canMove);
	}

	// mov 在 _stopContinue 下全不动作（:151——既不动步进也不置
	// canMove）
	public function test_mov_stopContinue_noop() {
		var a = makeAnimal(5);
		a._stopContinue = true;
		a._x = 7;
		a.mov(3);
		Assert.equals(7, a._x);
		Assert.isFalse(a.canMove);
	}

	// mov 在 _noSkin 下换向但不置 canMove（:154-157——无皮肤不可动）
	public function test_mov_noSkin_moves_direction_not_canMove() {
		var a = makeAnimal(5);
		a._noSkin = true;
		a.mov(3);
		Assert.equals(1.6, a._x);
		Assert.isFalse(a.canMove);
	}

	// stopMov 清 canMove + 清 delayTime 链 + 置位 waitingShengChan
	// false（:322-329——_delayTime 在时 stop+置 null；timer 不在时
	// waitingShengChan 不清——原文内嵌在 if(this._delayTime) 块里）
	public function test_stopMov_clears_canMove_and_delay_chain() {
		var a = makeAnimal(5);
		a.canMove = true;
		a._delayTime = new openfl.utils.Timer(3000, 1);
		a.waitingShengChan = true;
		a.stopMov();
		Assert.isFalse(a.canMove);
		Assert.isNull(a._delayTime);
		Assert.isFalse(a.waitingShengChan);
	}

	// stopMov 无 delayTime 时 waitingShengChan 保持（:323-329 清零
	// 在 if 块内——true 不被清是顺序钉点）
	public function test_stopMov_no_timer_keeps_waitingShengChan() {
		var a = makeAnimal(5);
		a.waitingShengChan = true;
		a._delayTime = null;
		a.stopMov();
		Assert.isTrue(a.waitingShengChan);
	}

	// —— data setter 步进重置组（:368-377）——

	// data setter 恒重置 movx/movy 1.6（入前污染 9/9 探针——写 null
	// 也重置：if(param1!=null) 只闸 setStatus 不闸重置 :370-376）
	public function test_data_setter_resets_step_even_null() {
		var a = makeAnimal(5);
		a._movx = 9;
		a._movy = 9;
		a._type = "";
		a.data = null;
		Assert.equals(1.6, a._movx);
		Assert.equals(1.6, a._movy);
		Assert.isNull(a.data);
	}

	// data setter 非 null 起 setStatus——_type 空时 setStatus 早退但
	// 步进仍重置（:373-376/:395-398 两闸串联）
	public function test_data_setter_resets_step_with_value() {
		var a = makeAnimal(5);
		a._movx = 9;
		a._movy = 9;
		a._type = "";
		a.data = {serial: 1, cId: "1001", status: 5};
		Assert.equals(1.6, a._movx);
		Assert.equals(1.6, a._movy);
		Assert.equals(1, Reflect.field(a.data, "serial"));
	}

	// —— setStatus 早退组（:395-398/:458-468）——

	// setStatus 空类型早退——步进与 canMove 不动（_type 默认 ""）
	public function test_setStatus_empty_type_early_return() {
		var a = makeAnimal(5);
		a._type = "";
		a._movx = 9;
		a.canMove = false;
		a.setStatus(5);
		Assert.equals(9, a._movx);
		Assert.isFalse(a.canMove);
	}

	// —— begin/stopMovEvent 开关组（:189-207）——

	// beginMovEvent 置 canMove=true、stopMovEvent 置 false——事件驱动
	// 直写
	public function test_mov_events_toggle_canMove() {
		var a = makeAnimal(5);
		a.canMove = false;
		a.beginMovEvent();
		Assert.isTrue(a.canMove);
		a.stopMovEvent();
		Assert.isFalse(a.canMove);
	}
}
