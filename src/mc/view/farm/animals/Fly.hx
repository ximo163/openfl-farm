package mc.view.farm.animals;

import common.MaterialLib;
import mc.control.ViewControl;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.animals.Fly —— Fly.as 逐句对应（issue #91 implement
 * 充真身）。蚊子件 80 loc：flyTo 的 (p-pos)/100 百步匀速 + 到点（<10）
 * 派 "updateFly" 自毁。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Fly.as。
 */
@:keep
class Fly extends Sprite {
	// Fly.as:20-28（backing——私有字段族原文声明照抄）
	private var _movx:Float;
	private var _movy:Float;
	private var _flyMC:MovieClip;
	private var _flyTimer:Timer = new Timer(10);
	private var _movPoint:Point;

	// Fly.as:30-34（ctor——取 FlyMC 素材挂身）
	public function new() {
		super();
		this._flyMC = cast MaterialLib.getInstance().getMaterial("FlyMC");
		addChild(this._flyMC);
	}

	// Fly.as:36-45（onTimer——步进累加、|目标x-x|<10 → ViewControl 派
	// "updateFly" 裸事件 + distory 自毁）
	public function onTimer(param1:TimerEvent = null):Void {
		this.x += this._movx;
		this.y += this._movy;
		if (Math.abs(this._movPoint.x - this.x) < 10) {
			ViewControl.getInstance().dispatchEvent(new Event("updateFly"));
			this.distory();
		}
	}

	// Fly.as:47-66（flyTo——_movx/_movy = (目标-现位)/100 匀速切百步、
	// x 方向翻转层件显隐（目标在右 → child0 隐 child1 显，反之）、
	// Timer reset 挂监听 start）
	public function flyTo(param1:Point):Void {
		this._movPoint = param1;
		this._movx = (this._movPoint.x - this.x) / 100;
		this._movy = (this._movPoint.y - this.y) / 100;
		if (this._movPoint.x > this.x) {
			this._flyMC.getChildAt(0).visible = false;
			this._flyMC.getChildAt(1).visible = true;
		} else {
			this._flyMC.getChildAt(1).visible = false;
			this._flyMC.getChildAt(0).visible = true;
		}
		this._flyTimer.reset();
		this._flyTimer.addEventListener(TimerEvent.TIMER, this.onTimer);
		this._flyTimer.start();
	}

	// Fly.as:68-79（distory——visible=false + 出父 + 定时器清链；
	// 原文拼写 distory 照抄）
	public function distory():Void {
		this.visible = false;
		if (parent != null) {
			parent.removeChild(this);
		}
		if (As3.truthy(this._flyTimer)) {
			this._flyTimer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this._flyTimer.stop();
			this._flyTimer = null;
		}
	}
}
