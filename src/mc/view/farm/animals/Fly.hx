package mc.view.farm.animals;

import openfl.display.Sprite;
import openfl.events.TimerEvent;
import openfl.geom.Point;

/**
 * mc.view.farm.animals.Fly —— Fly.as 的签名面 stub（issue #91
 * write-tests 立，implement 充真身——蚊子件 80 loc：flyTo 的
 * (p-pos)/100 百步匀速 + 到点（<10）派 "updateFly" 自毁，显示片）。
 * 签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Fly.as。
 */
@:keep
class Fly extends Sprite {
	// Fly.as:30-34（ctor——取 FlyMC 素材挂身；stub 期不掷——ctor 仅
	// 素材链，测试经 Type.createEmptyInstance 跳过）
	public function new() {
		super();
	}

	// Fly.as:47-66（flyTo——_movx/_movy = (目标-现位)/100 匀速切百步、
	// x 方向翻转层件显隐、Timer(10) 起跳）
	public function flyTo(param1:Point):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Fly.as:36-45（onTimer——步进累加、|目标x-x|<10 → ViewControl 派
	// "updateFly" 裸事件 + distory 自毁）
	public function onTimer(param1:TimerEvent = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Fly.as:68-79（distory——visible=false + 出父 + 定时器清链）
	public function distory():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
