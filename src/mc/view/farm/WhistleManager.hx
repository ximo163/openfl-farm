package mc.view.farm;

import mc.control.ViewControl;
import mc.model.FarmData;
import mc.model.MData;
import mc.view.farm.animals.Animal;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import openfl.events.TimerEvent;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.WhistleManager —— WhistleManager.as 逐句对应（issue #92
 * implement 充真身）。牧笛唤兽动画编排：start 按队形 p（1-5）与只数选槽位
 * 阵列、排animals、写 mpData、initPos 落位、派 MAO_PAO、5000ms 自闭表。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/WhistleManager.as。
 *
 * PORT-NOTE(类型化读)：动物元素的 `data` 是 (get,set) 存取器——经
 * Dynamic 元素裸读在 eval/js 被抹平成 null（lessons #8「Dynamic 反射」
 * 条），先 cast Animal 再读（AnimalManager 同款先例）；sortFunction 的
 * 两参是 Object（测试注入匿名对象），物理字段读之外补 Animal 回落——
 * 生产 `_animals.sort` 传的就是 Animal 件，两通道拼出 AS3 动态读经
 * trait 的同语义。
 * PORT-NOTE(switch)：`switch(this._whistleData["p"])` 落
 * `As3.intOf(Reflect.field(...))`——p 在 cgi_set_parade.php:6 是
 * `(int)` 落库、回包是 JSON 数值，intOf 是恒等通道（MainCommand.addReward
 * 的 eType 同款先例）。
 * PORT-NOTE(case 4 落穿)：原 case 4 尾无 break——计数非 9/16 时落穿
 * case 5 继续配阵列。Haxe 的 switch 不落穿，case 4 的两 if 都不中时
 * 把 case 5 的三 if 逐字重抄一遍接在 else 里（分支体原样、无合并）。
 * PORT-NOTE(initPos 空阵列崩溃照译，:494-497）：原文槽位耗尽闸是
 * `_loc2_ == param1.length`（`==` 非 `>=`）——队列为空（p4 落穿、
 * p 未配）时 `1 == 0` 不中，`param1[0]` 读 undefined、`.startX` 在
 * AVM2 抛 #1010 TypeError 把 initPos 与 start() 后续整体中断（位置
 * 写表达式求值期崩——x 写未发生、MAO_PAO 不派 :483 在 initPos 之后、
 * closeTimer 不起）。照译崩溃语义（先例 ProfileLog.hx:26/181-186）：
 * Haxe 的 Reflect.field(null, ...) 各目标只落 null 不抛，头件缺位时
 * 显式 throw openfl.errors.TypeError（构造器只收 message、1010 并进
 * 消息文本）复现同一中断面。崩溃点保持原文时序：stopMov() 在崩溃
 * 之前已跑（原文 :498 先于 :499 的位置写）。非空阵型头件恒在、闸
 * 永不触发，正常路径零差。空阵型路径生产可达：好友设阵时
 * checkParade 按当时只数过闸，其后只数漂移（卖出/死亡）——访客侧
 * onViewWhistle（Pasturelands.as:286-300）不带校验直调 start，只数
 * 与队形档位错配（如 p4 余 5 只）即落空阵列。
 * PORT-NOTE(buyTime 闸)：`_loc4_.data.buyTime != 0` 的 AS3 抽象等值
 * ——键缺位是 undefined、undefined != 0 为真（计入落位）；Haxe
 * null != 0 为假方向相反，照 MainCommand.checkParade 同式处理
 * （hasField 判缺位 OR 数值非零）。
 */
@:keep
class WhistleManager extends EventDispatcher {
	// WhistleManager.as:15
	private static var _instance:WhistleManager;

	// WhistleManager.as:17-25（backing——_animals/_whistleData 直存字段；
	// hspace/vspace 阵列间距、closeTimer 自闭表）
	private var hspace:Float = 80;
	private var closeTimer:openfl.utils.Timer;
	private var vspace:Float = 60;
	private var _animals:Array<Dynamic>;
	private var _whistleData:Dynamic;

	// WhistleManager.as:27-31
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// WhistleManager.as:33-40
	public static function getInstance():WhistleManager {
		if (_instance == null) {
			_instance = new WhistleManager();
		}
		return _instance;
	}

	// WhistleManager.as:42-45
	public function setWhistleData(param1:Dynamic):Void {
		this._whistleData = param1;
	}

	// WhistleManager.as:47-484（start——计数只数真值项、五队形槽位阵列、
	// 排序、mpData 写入、initPos 落位、MAO_PAO 派发、5000ms 自闭表）
	public function start():Void {
		var _loc3_:Array<Dynamic> = null;
		if (this._animals == null || this._whistleData == null) {
			return;
		}
		var _loc1_:Float = 0;
		var _loc2_:Int = 0;
		while (_loc2_ < this._animals.length) {
			if (As3.truthy(cast(this._animals[_loc2_], Animal).data)) {
				_loc1_++;
			}
			_loc2_++;
		}
		_loc3_ = [];
		switch (As3.intOf(Reflect.field(this._whistleData, "p"))) {
			case 1:
				_loc3_ = [
					{"startX": 340, "startY": 410},
					{"x": 0, "y": 0},
					{"x": 1, "y": 0},
					{"x": 2, "y": 0},
					{"x": 3, "y": 0},
					{"x": 4, "y": 0},
					{"x": 0, "y": 1},
					{"x": 1, "y": 1},
					{"x": 2, "y": 1},
					{"x": 3, "y": 1},
					{"x": 4, "y": 1},
					{"x": 0, "y": 2},
					{"x": 1, "y": 2},
					{"x": 2, "y": 2},
					{"x": 3, "y": 2},
					{"x": 4, "y": 2},
					{"x": 0, "y": 3},
					{"x": 1, "y": 3},
					{"x": 2, "y": 3},
					{"x": 3, "y": 3},
					{"x": 4, "y": 3}
				];
			case 2:
				_loc3_ = [
					{"startX": 370, "startY": 410},
					{"x": 0, "y": 0},
					{"x": 0, "y": 1},
					{"x": 0, "y": 2},
					{"x": 0, "y": 3},
					{"x": 0, "y": 4},
					{"x": 1, "y": 0},
					{"x": 1, "y": 1},
					{"x": 1, "y": 2},
					{"x": 1, "y": 3},
					{"x": 1, "y": 4},
					{"x": 2, "y": 0},
					{"x": 2, "y": 1},
					{"x": 2, "y": 2},
					{"x": 2, "y": 3},
					{"x": 2, "y": 4},
					{"x": 3, "y": 0},
					{"x": 3, "y": 1},
					{"x": 3, "y": 2},
					{"x": 3, "y": 3},
					{"x": 3, "y": 4}
				];
			case 3:
				_loc3_ = [
					{"startX": 500, "startY": 390},
					{"x": 0, "y": 0},
					{"x": -0.5, "y": 1},
					{"x": 0.5, "y": 1},
					{"x": -1, "y": 2},
					{"x": 0, "y": 2},
					{"x": 1, "y": 2},
					{"x": -1.5, "y": 3},
					{"x": -0.5, "y": 3},
					{"x": 0.5, "y": 3},
					{"x": 1.5, "y": 3},
					{"x": -2, "y": 4},
					{"x": -1, "y": 4},
					{"x": 0, "y": 4},
					{"x": 1, "y": 4},
					{"x": 2, "y": 4}
				];
			case 4:
				if (_loc1_ == 9) {
					_loc3_ = [
						{"startX": 420, "startY": 410},
						{"x": 0, "y": 0},
						{"x": 1, "y": 0},
						{"x": 2, "y": 0},
						{"x": 0, "y": 1},
						{"x": 1, "y": 1},
						{"x": 2, "y": 1},
						{"x": 0, "y": 2},
						{"x": 1, "y": 2},
						{"x": 2, "y": 2}
					];
				} else if (_loc1_ == 16) {
					_loc3_ = [
						{"startX": 370, "startY": 410},
						{"x": 0, "y": 0},
						{"x": 1, "y": 0},
						{"x": 2, "y": 0},
						{"x": 3, "y": 0},
						{"x": 0, "y": 1},
						{"x": 1, "y": 1},
						{"x": 2, "y": 1},
						{"x": 3, "y": 1},
						{"x": 0, "y": 2},
						{"x": 1, "y": 2},
						{"x": 2, "y": 2},
						{"x": 3, "y": 2},
						{"x": 0, "y": 3},
						{"x": 1, "y": 3},
						{"x": 2, "y": 3},
						{"x": 3, "y": 3}
					];
				} else {
					// 原文 case 4 尾无 break：计数非 9/16 落穿 case 5
					// 的三 if（见类头 PORT-NOTE）
					if (_loc1_ == 8) {
						_loc3_ = [
							{"startX": 430, "startY": 410},
							{"x": 0, "y": 0},
							{"x": 1, "y": 0},
							{"x": 2, "y": 0},
							{"x": 0, "y": 1},
							{"x": 2, "y": 1},
							{"x": 0, "y": 2},
							{"x": 1, "y": 2},
							{"x": 2, "y": 2}
						];
					} else if (_loc1_ == 12) {
						_loc3_ = [
							{"startX": 400, "startY": 410},
							{"x": 0, "y": 0},
							{"x": 1, "y": 0},
							{"x": 2, "y": 0},
							{"x": 3, "y": 0},
							{"x": 0, "y": 1},
							{"x": 3, "y": 1},
							{"x": 0, "y": 2},
							{"x": 3, "y": 2},
							{"x": 0, "y": 3},
							{"x": 1, "y": 3},
							{"x": 2, "y": 3},
							{"x": 3, "y": 3}
						];
					} else if (_loc1_ == 16) {
						_loc3_ = [
							{"startX": 360, "startY": 390},
							{"x": 0, "y": 0},
							{"x": 1, "y": 0},
							{"x": 2, "y": 0},
							{"x": 3, "y": 0},
							{"x": 4, "y": 0},
							{"x": 0, "y": 1},
							{"x": 4, "y": 1},
							{"x": 0, "y": 2},
							{"x": 4, "y": 2},
							{"x": 0, "y": 3},
							{"x": 4, "y": 3},
							{"x": 0, "y": 4},
							{"x": 1, "y": 4},
							{"x": 2, "y": 4},
							{"x": 3, "y": 4},
							{"x": 4, "y": 4}
						];
					}
				}
			case 5:
				if (_loc1_ == 8) {
					_loc3_ = [
						{"startX": 430, "startY": 410},
						{"x": 0, "y": 0},
						{"x": 1, "y": 0},
						{"x": 2, "y": 0},
						{"x": 0, "y": 1},
						{"x": 2, "y": 1},
						{"x": 0, "y": 2},
						{"x": 1, "y": 2},
						{"x": 2, "y": 2}
					];
				} else if (_loc1_ == 12) {
					_loc3_ = [
						{"startX": 400, "startY": 410},
						{"x": 0, "y": 0},
						{"x": 1, "y": 0},
						{"x": 2, "y": 0},
						{"x": 3, "y": 0},
						{"x": 0, "y": 1},
						{"x": 3, "y": 1},
						{"x": 0, "y": 2},
						{"x": 3, "y": 2},
						{"x": 0, "y": 3},
						{"x": 1, "y": 3},
						{"x": 2, "y": 3},
						{"x": 3, "y": 3}
					];
				} else if (_loc1_ == 16) {
					_loc3_ = [
						{"startX": 360, "startY": 390},
						{"x": 0, "y": 0},
						{"x": 1, "y": 0},
						{"x": 2, "y": 0},
						{"x": 3, "y": 0},
						{"x": 4, "y": 0},
						{"x": 0, "y": 1},
						{"x": 4, "y": 1},
						{"x": 0, "y": 2},
						{"x": 4, "y": 2},
						{"x": 0, "y": 3},
						{"x": 4, "y": 3},
						{"x": 0, "y": 4},
						{"x": 1, "y": 4},
						{"x": 2, "y": 4},
						{"x": 3, "y": 4},
						{"x": 4, "y": 4}
					];
				}
		}
		var self:WhistleManager = this;
		// PORT-NOTE(sort 桥)：`_animals.sort(this.sortFunction)`——Haxe
		// Array.sort 收 (a,b)->Int，sortFunction 返 Float（原文 Number）
		// ——桥接 lambda 按符号转 Int（MainCommand.doFriendListFn 同款）
		this._animals.sort(function(a:Dynamic, b:Dynamic):Int {
			var r:Float = self.sortFunction(a, b);
			return r < 0 ? -1 : (r > 0 ? 1 : 0);
		});
		MData.getInstance().toolData.mpData = {"info": Reflect.field(MData.getInstance().toolData.viewWhistleData, "i")};
		this.initPos(_loc3_);
		ViewControl.getInstance().dispatchEvent(new Event(MPScene.MAO_PAO));
		if (this.closeTimer == null) {
			this.closeTimer = new Timer(5000, 1);
			this.closeTimer.addEventListener(TimerEvent.TIMER_COMPLETE, this.onClose);
		}
		this.closeTimer.start();
	}

	// WhistleManager.as:486-507（initPos——跳过链：无 data / 生产中 /
	// buyTime==0；落位 x=startX+80*slot.x、y=startY+60*slot.y）
	private function initPos(param1:Array<Dynamic>):Void {
		var _loc4_:Animal = null;
		var _loc2_:Float = 1;
		var _loc3_:Float = 0;
		while (_loc3_ < this._animals.length) {
			_loc4_ = cast this._animals[As3.intOf(_loc3_)];
			if (As3.truthy(_loc4_.data)
				&& As3.truthy(Reflect.field(_loc4_.data, "status") != FarmData.ANIMAL_SHENGCHAN)
				&& (!Reflect.hasField(_loc4_.data, "buyTime")
					|| As3.floatOf(Reflect.field(_loc4_.data, "buyTime")) != 0)) {
				if (_loc2_ == param1.length) {
					break;
				}
				_loc4_.stopMov();
				// 照译崩溃语义（见类头 PORT-NOTE）：空阵型时原文
				// `param1[0].startX` 对 undefined 读属性抛 #1010——
				// Reflect.field(null, ...) 在 Haxe 各目标不抛只落 null，
				// 显式抛 openfl.errors.TypeError 复现中断面（位置写表达式
				// 求值期崩——x 写不发生、initPos 与 start() 后续整体中断）
				if (As3.arrAt(param1, 0) == null) {
					throw new TypeError("Error #1010: A term is undefined and has no properties.");
				}
				_loc4_.x = Reflect.field(As3.arrAt(param1, 0), "startX") + this.hspace * Reflect.field(As3.arrAt(param1, As3.intOf(_loc2_)), "x");
				_loc4_.y = Reflect.field(As3.arrAt(param1, 0), "startY") + this.vspace * Reflect.field(As3.arrAt(param1, As3.intOf(_loc2_)), "y");
				_loc2_++;
			}
			_loc3_++;
		}
	}

	// WhistleManager.as:509-517（clear——收自闭表）
	public function clear():Void {
		if (this.closeTimer != null) {
			this.closeTimer.removeEventListener(TimerEvent.TIMER_COMPLETE, this.onClose);
			this.closeTimer.stop();
			this.closeTimer = null;
		}
	}

	// WhistleManager.as:519-538（stop——非生产动物 mov 复走 + 双位清空）
	public function stop(param1:TimerEvent = null):Void {
		var _loc3_:Animal = null;
		if (this._animals == null || this._whistleData == null) {
			return;
		}
		var _loc2_:Float = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[As3.intOf(_loc2_)];
			if (As3.truthy(_loc3_.data) && Reflect.field(_loc3_.data, "status") != FarmData.ANIMAL_SHENGCHAN) {
				_loc3_.mov();
			}
			_loc2_++;
		}
		this._animals = null;
		this._whistleData = null;
	}

	// WhistleManager.as:540-563（sortFunction——status 升序、cId 升序、
	// 同 cId 恒返 1 不返 0（原文无相等出口））
	private function sortFunction(param1:Dynamic, param2:Dynamic):Float {
		var _loc1_:Dynamic = this.readData(param1);
		var _loc2_:Dynamic = this.readData(param2);
		if (!As3.truthy(_loc1_) || !As3.truthy(_loc2_)) {
			return 0;
		}
		if (As3.floatOf(Reflect.field(_loc1_, "status")) > As3.floatOf(Reflect.field(_loc2_, "status"))) {
			return 1;
		}
		if (As3.floatOf(Reflect.field(_loc1_, "status")) < As3.floatOf(Reflect.field(_loc2_, "status"))) {
			return -1;
		}
		if (As3.floatOf(Reflect.field(_loc1_, "status")) == As3.floatOf(Reflect.field(_loc2_, "status"))) {
			if (As3.floatOf(Reflect.field(_loc1_, "cId")) < As3.floatOf(Reflect.field(_loc2_, "cId"))) {
				return -1;
			}
			return 1;
		}
		return 0;
	}

	// `param1.data` 的 AS3 动态读等价：匿名对象走物理字段、Animal 件经
	// data 存取器（trait）——见类头 PORT-NOTE(类型化读)
	private function readData(param1:Dynamic):Dynamic {
		var _loc1_:Dynamic = Reflect.field(param1, "data");
		if (_loc1_ == null && Std.isOfType(param1, Animal)) {
			return cast(param1, Animal).data;
		}
		return _loc1_;
	}

	// WhistleManager.as:565-571（onClose——收表后 stop）
	private function onClose(param1:TimerEvent = null):Void {
		this.closeTimer.removeEventListener(TimerEvent.TIMER_COMPLETE, this.onClose);
		this.closeTimer.stop();
		this.closeTimer = null;
		this.stop();
	}

	// WhistleManager.as:573-576（setAnimal——阵列直存）
	public function setAnimal(param1:Array<Dynamic>):Void {
		this._animals = param1;
	}
}
