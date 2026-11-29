package mc.view.farm.animals;

import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.geom.Rectangle;

/**
 * mc.view.farm.animals.Animal —— Animal.as 的签名面 stub（issue #91
 * write-tests 扩面，implement 充真身——动物场景件 477 loc：游走红肉
 * 状态机 changeState/mov/stopMov/setStatus + 产收延迟链 delayMov/
 * delayDestory）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Animal.as。
 */
@:keep
class Animal extends Sprite {
	public function new() {
		super();
	}

	// Animal.as:27（waitingShengChan:Boolean = false——公共普通字段，
	// FarmCommand.shengchanFn 读（:1123），场景片自写）
	public var waitingShengChan:Bool = false;

	// Animal.as:23/43（feeding/canMove——公共普通字段）
	public var feeding:Bool = false;
	public var canMove:Bool = false;

	// Animal.as:39/53/57/21/65（_stopContinue/index/flag/_x/_y——原文
	// public 直存字段；_x/_y 是游走步进量非坐标——AnimalManager.onTimer
	// `x += _x` 累加面（AnimalManager.as:248-249））
	public var _stopContinue:Bool = false;
	public var index:Float;
	public var flag:openfl.display.MovieClip;
	public var _x:Float;
	public var _y:Float;

	// Animal.as:45/59/49/47/71/73（backing——_data/_noSkin/_delayTime/
	// _movx/_movy/_type 私有字段声明：createEmptyInstance 真空注入须在
	// 类内存在（@:access 只解锁可见性不解锁存在性））
	private var _data:Dynamic;
	private var _noSkin:Bool = false;
	private var _delayTime:openfl.utils.Timer;
	private var _movx:Float = 0;
	private var _movy:Float = 0;
	private var _type:String;

	// Animal.as:149-159（mov——游走入口：!_stopContinue → changeState
	// 换向 + !_noSkin → canMove=true）
	public function mov(param1:Int = -1):Void {
		throw new Error("not implemented");
	}

	// Animal.as:265-318（changeState——状态速算 `_movx/_movy = 1.6 +
	// (status-5)/6` 后按方位名映 ±x/±y 五档（upleft/upright/downleft/
	// downright/stop），param1!=-1 指名方位下标否则随机——随机面不可测，
	// 指名面是钉点）
	public function changeState(param1:Int = -1):Void {
		throw new Error("not implemented");
	}

	// Animal.as:320-331（stopMov——canMove=false + 清 delayTime/
	// waitingShengChan + setState(4)）
	public function stopMov():Void {
		throw new Error("not implemented");
	}

	// Animal.as:333-361（setState——层件换装播放，显示面）
	public function setState(param1:Float):Void {
		throw new Error("not implemented");
	}

	// Animal.as:389-473（setStatus——状态换装：SHENGCHAN 清 delay 单帧
	// 静置，否则 mov()+mov/stop 监听；素材缺失走 RSLManager 请求回补）
	public function setStatus(param1:Float):Void {
		throw new Error("not implemented");
	}

	// Animal.as:121-132（delayMov——延迟游走 Timer(param1,1) 单次）
	public function delayMov(param1:Float = 3000):Void {
		throw new Error("not implemented");
	}

	// Animal.as:161-170（delayDestory——延时销毁 dt 默认 600）
	public function delayDestory(param1:Float = 0):Void {
		throw new Error("not implemented");
	}

	// Animal.as:172-187（destory——销毁清链，显示面）
	public function destory(param1:openfl.events.TimerEvent = null):Void {
		throw new Error("not implemented");
	}

	// Animal.as:189-192/:204-207（begin/stopMovEvent——canMove 开关）
	public function beginMovEvent(param1:openfl.events.Event = null):Void {
		throw new Error("not implemented");
	}

	public function stopMovEvent(param1:openfl.events.Event = null):Void {
		throw new Error("not implemented");
	}

	// Animal.as:194-197/:363-366/:384-387（movTimer/movy/movx 写访问器
	// ——步进量/帧间隔直存）
	public var movTimer(never, set):Float;

	private function set_movTimer(param1:Float):Float {
		throw new Error("not implemented");
	}

	public var movy(never, set):Float;

	private function set_movy(param1:Float):Float {
		throw new Error("not implemented");
	}

	public var movx(never, set):Float;

	private function set_movx(param1:Float):Float {
		throw new Error("not implemented");
	}

	// Animal.as:80-83/:243-246（type 存取——动物类型 cId 串）
	public var type(get, set):String;

	private function get_type():String {
		throw new Error("not implemented");
	}

	private function set_type(param1:String):String {
		throw new Error("not implemented");
	}

	// Animal.as:199-202/:368-377（data 存取——setter 重置 movx/movy
	// 1.6 后按 status 起 setStatus）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		throw new Error("not implemented");
	}

	private function set_data(param1:Dynamic):Dynamic {
		throw new Error("not implemented");
	}

	// Animal.as:379-382（setMoveRect——游走范围矩形直存）
	public function setMoveRect(param1:Rectangle):Void {
		throw new Error("not implemented");
	}

	// Animal.as:134-147（childBounds——animalMC/dataLoading 包围盒）
	public var childBounds(get, never):Rectangle;

	private function get_childBounds():Rectangle {
		throw new Error("not implemented");
	}
}
