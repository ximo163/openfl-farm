package mc.view.farm.animals;

import mc.model.MData;
import mc.view.farm.animals.Animal;
import mc.view.farm.animals.AnimalManager;
import shim.As3;
import utest.Assert;

/**
 * mc.view.farm.animals.AnimalManager 纯逻辑（issue #91 write-tests，
 * 对 stub 失败）：时长格式化、animals setter 的生产时钟派发、
 * clearAll 清链、状态常量。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/AnimalManager.as
 * —— getTime :81-96（>=3600 → `Number(param1/3600).toFixed(1)+"小时"`
 *   ——toFixed 一位小数；>=60 → `toFixed(0)+"分钟"` 零位；<=60 →
 *   `param1+"秒钟"` 原值拼接；三档互斥——3600/60 边界各入上档，
 *   toFixed 的 .5 取舍走 shim.As3.toFixed 偶舍（As3.hx:524 实装））；
 * —— 常量 :28-38（ANIMAL_YOUZAI..SHOUHUO = 1..6 与 FarmData.ANIMAL_*
 *   同值同源——原文两处各自定义）；
 * —— animals setter :279-297（先起 _gameTimer，再为每个 status==4
 *   动物写 farmData.farmOperate {text:"",type:"clock",serial,
 *   t:growTimeNext}——**循环不 break**：多只生产动物时后写覆盖先写，
 *   末只生效是钉点；data null 或 status!=4 跳过）；
 * —— clearAll :118-122（_animals=null + _gameTimer.stop()——清空后
 *   animals getter 读 null）。
 *
 * 驱动说明：ctor 原文起 Timer(100) 心跳 + 挂 ViewControl 监听 +
 * 取 CandoMC 素材（:54-70）——eval 下 Timer 真走表但 100ms 窗口内
 * 不触发断言面（onTimer 空动物表自安全）；MaterialLib 空表
 * getMaterial 返 null 不炸。单例跨用例共享不复位——测试用
 * Type.createEmptyInstance 真空实例驱动（private _animals/_gameTimer/
 * farmData 经 @:access 注入观测）；animals setter 的 _gameTimer 依赖
 * 注入实例计时器避免共享单例心跳互踩，**farmData 私有位也必须注入**
 * （原文 :286 `this.farmData.farmOperate`——真空实例该位 null 会在
 * eval NPE，ctor 原文 :57 从 MData 单例取——注入同一单例对象即
 * ctor 行为等价，不属降级抉择）。getTime 是 private，经 @:access
 * 直调。
 */
@:access(mc.view.farm.animals.AnimalManager)
class AnimalManagerTest {
	public function new() {}

	function makeManager():AnimalManager {
		var m = cast(Type.createEmptyInstance(AnimalManager), AnimalManager);
		m._gameTimer = new openfl.utils.Timer(100);
		m._animals = [];
		// farmData 注入——见类头注（ctor 原文 :57 同源单例）
		m.farmData = MData.getInstance().farmData;
		return m;
	}

	// —— getTime 格式化组（:81-96）——

	// 小时档一位小数（:83-85——5400/3600=1.5 → "1.5小时"；toFixed 语义
	// 出处 shim.As3.toFixed As3.hx:524）
	public function test_getTime_hours_one_decimal() {
		var m = makeManager();
		Assert.equals("1.5小时", m.getTime(5400));
	}

	// 小时档边界 3600 入上档（>=3600——3600/3600=1.0 → "1.0小时" 小数
	// 位不丢）
	public function test_getTime_boundary_3600() {
		var m = makeManager();
		Assert.equals("1.0小时", m.getTime(3600));
	}

	// 分钟档零位取整（:86-88——540/60=9 → "9分钟"）
	public function test_getTime_minutes_no_decimal() {
		var m = makeManager();
		Assert.equals("9分钟", m.getTime(540));
	}

	// 分钟档边界 60 入分钟档（60/60=1 → "1分钟"）
	public function test_getTime_boundary_60() {
		var m = makeManager();
		Assert.equals("1分钟", m.getTime(60));
	}

	// 秒档原值拼接（:90-93——30 → "30秒钟"；**59 也入秒档**——`<=60`
	// 与分钟档 `>=60` 在 60 上重叠、分钟先判 60 入分钟，59 落秒档）
	public function test_getTime_seconds_raw() {
		var m = makeManager();
		Assert.equals("30秒钟", m.getTime(30));
		Assert.equals("59秒钟", m.getTime(59));
	}

	// 分钟档非 .5 凑整样本（:86-88——159/60=2.65 → toFixed(0) 取整 3
	// → "3分钟"；十进 2.65 二进制浮点偏上、AVM 与 shim.As3.toFixed 同
	// 取 3 无分歧——.5 中值样本在两侧语义都可能分歧、不钉）
	public function test_getTime_minutes_rounding() {
		var m = makeManager();
		Assert.equals("3分钟", m.getTime(159));
	}

	// —— 常量组（:28-38）——

	// ANIMAL_* 1-6 逐字（与 FarmData.ANIMAL_* 同值——FarmData.hx:36-39）
	public function test_animal_constants_verbatim() {
		Assert.equals(1, AnimalManager.ANIMAL_YOUZAI);
		Assert.equals(2, AnimalManager.ANIMAL_SHENGZHANG);
		Assert.equals(3, AnimalManager.ANIMAL_DAICHAN);
		Assert.equals(4, AnimalManager.ANIMAL_SHENGCHAN);
		Assert.equals(5, AnimalManager.ANIMAL_CHANHOU);
		Assert.equals(6, AnimalManager.ANIMAL_SHOUHUO);
	}

	// —— animals setter 时钟派发组（:279-297）——

	// status==4 动物派 farmOperate 时钟体（:286-293——四键逐字：
	// text 空串、type "clock"、serial/t 取动物 data；farmOperate
	// setter 语义出处 FarmData 存取面）
	public function test_animals_setter_dispatches_clock_for_shengchan() {
		var m = makeManager();
		var fd = MData.getInstance().farmData;
		fd.farmOperate = null;
		var a = cast(Type.createEmptyInstance(Animal), Animal);
		@:privateAccess a._data = {serial: 3, cId: "1001", status: 4, growTimeNext: 120};
		m.animals = [a];
		var op = fd.farmOperate;
		fd.farmOperate = null;
		Assert.notNull(op);
		Assert.equals("", Reflect.field(op, "text"));
		Assert.equals("clock", Reflect.field(op, "type"));
		Assert.equals(3, Reflect.field(op, "serial"));
		Assert.equals(120, Reflect.field(op, "t"));
	}

	// 多只生产动物后写覆盖先写（:283-296——while 循环无 break，末只
	// 生效）
	public function test_animals_setter_last_write_wins() {
		var m = makeManager();
		var fd = MData.getInstance().farmData;
		fd.farmOperate = null;
		var a1 = cast(Type.createEmptyInstance(Animal), Animal);
		@:privateAccess a1._data = {serial: 1, cId: "1001", status: 4, growTimeNext: 100};
		var a2 = cast(Type.createEmptyInstance(Animal), Animal);
		@:privateAccess a2._data = {serial: 2, cId: "1001", status: 4, growTimeNext: 200};
		m.animals = [a1, a2];
		var op = fd.farmOperate;
		fd.farmOperate = null;
		Assert.equals(2, Reflect.field(op, "serial"));
		Assert.equals(200, Reflect.field(op, "t"));
	}

	// 非生产动物不派（status 3/6/null data 跳过——:286 双闸）
	public function test_animals_setter_skips_non_shengchan() {
		var m = makeManager();
		var fd = MData.getInstance().farmData;
		fd.farmOperate = null;
		var a = cast(Type.createEmptyInstance(Animal), Animal);
		@:privateAccess a._data = {serial: 1, cId: "1001", status: 3, growTimeNext: 100};
		var b = cast(Type.createEmptyInstance(Animal), Animal);
		@:privateAccess b._data = null;
		m.animals = [a, b];
		Assert.isNull(fd.farmOperate);
	}

	// —— clearAll 清链组（:118-122）——

	// clearAll 置 animals null + 停心跳（animals getter 读 null——
	// `_animals = null` 原文直置）
	public function test_clearAll_nulls_animals_stops_timer() {
		var m = makeManager();
		var a = cast(Type.createEmptyInstance(Animal), Animal);
		@:privateAccess a._data = {serial: 1, cId: "1001", status: 3};
		m.animals = [a];
		m.clearAll();
		Assert.isNull(m.animals);
		Assert.isFalse(m._gameTimer.running);
	}
}
