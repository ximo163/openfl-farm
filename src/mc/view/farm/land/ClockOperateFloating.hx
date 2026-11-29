package mc.view.farm.land;

import common.LocalData;
import common.MaterialLib;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.animals.Animal;
import mc.view.main.floating.FloatingBase;
import openfl.events.Event;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.land.ClockOperateFloating —— ClockOperateFloating.as
 * 逐句对应（issue #91 implement 充真身）。动物生产倒计时浮动钟
 * 100 loc：start 的 _t>0 闸/超时 >15 或归零自闭 + updatePos 跟手
 * 定位。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/ClockOperateFloating.as。
 *
 * PORT-NOTE(全限定 Float)：mc.view.main.floating.Float 与 Haxe 内建
 * Float 类型撞名——静态调用全限定照抄（AnimalManager 同款先例）。
 * PORT-NOTE(动态子件)：`bg.sec.text`（:40/:74）是素材剪辑时间轴
 * 具名子件——As3.childOf 取出后写 text（eval 动态反射拿不到子件
 * 须 getChildByName 补全，As3.hx:86）。
 */
@:keep
class ClockOperateFloating extends FloatingBase {
	// ClockOperateFloating.as:19/24（animal/animalX——公共普通字段）
	public var animal:Animal;
	public var animalX:Int;

	// ClockOperateFloating.as:21/23/25/27（backing——bg/_timer/_t/_animal
	// 私有字段声明：createEmptyInstance 真空注入须在类内存在——start
	// 的 `_timer==null && _t>0` 双闸钉点须注入观测）
	private var bg:openfl.display.MovieClip;
	private var _timer:openfl.utils.Timer;
	private var _t:Float = 10;
	private var _animal:Animal;

	// ClockOperateFloating.as:32-46（ctor(param1:Number, param2:Animal)
	// ——Clock15 素材挂身 + CURRENT_USER_CHANGE 监听 + bg.sec.text
	// 初值 + _animal/_t 存）
	public function new(param1:Float, param2:Animal) {
		super();
		this.bg = cast MaterialLib.getInstance().getMaterial("Clock15");
		addChild(this.bg);
		MData.getInstance().mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.onChange);
		cast(As3.childOf(this.bg, "sec"), openfl.text.TextField).text = Std.string(param1);
		this._animal = param2;
		this._t = param1;
	}

	// ClockOperateFloating.as:48-60（start——_timer==null && _t>0 才
	// 起 Timer(100)，否则 Float.close(this) 自闭 + _animal=null）
	override public function start():Void {
		if (this._timer == null && this._t > 0) {
			this._timer = new Timer(100);
			this._timer.addEventListener(TimerEvent.TIMER, this.onTimer);
			this._timer.start();
		} else {
			mc.view.main.floating.Float.close(this);
			this._animal = null;
		}
	}

	// ClockOperateFloating.as:62-75（updatePos——animal 空早退；按
	// animal.x/childBounds.y/scrollRect.x 跟手定位 y+10）
	public function updatePos():Void {
		if (!As3.truthy(this.animal)) {
			return;
		}
		var _loc1_:Point = new Point(this.animal.x, this.animal.childBounds.y);
		var _loc2_:Point = this.animal.localToGlobal(_loc1_);
		var _loc3_:Dynamic = LocalData.rollCollection;
		var _loc4_:Float = this.animal.x - LocalData.rollCollection.scrollRect.x;
		var _loc5_:Float = _loc2_.y;
		this.x = _loc4_;
		this.y = _loc5_ + 10;
	}

	// ClockOperateFloating.as:77-89（onTimer——growTimeNext==0 或 >15
	// → 停表摘监听置 null+animal null+Float.close；否则 bg.sec.text
	// 刷新）
	private function onTimer(param1:TimerEvent):Void {
		if (As3.truthy(this._timer)
			&& (Reflect.field(this._animal.data, "growTimeNext") == 0 || Reflect.field(this._animal.data, "growTimeNext") > 15)) {
			this._timer.stop();
			this._timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this._timer = null;
			this._animal = null;
			mc.view.main.floating.Float.close(this);
			return;
		}
		cast(As3.childOf(this.bg, "sec"), openfl.text.TextField).text = Std.string(Reflect.field(this._animal.data, "growTimeNext"));
	}

	// ClockOperateFloating.as:91-100（onChange——Float.close + 停表清
	// 链 + animal null）
	private function onChange(param1:Event):Void {
		mc.view.main.floating.Float.close(this);
		if (As3.truthy(this._timer)) {
			this._timer.stop();
			this._timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this._timer = null;
		}
		this._animal = null;
	}
}
