package mc.view.farm.animals;

import common.MaterialLib;
import mc.model.FarmData;
import mc.view.farm.GetCropID;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.TimerEvent;
import openfl.geom.Rectangle;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.animals.Animal —— Animal.as 逐句对应（issue #91 implement
 * 充真身）。动物场景件 477 loc：游走红肉状态机 changeState/mov/stopMov/
 * setStatus + 产收延迟链 delayMov/delayDestory。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Animal.as。
 *
 * PORT-NOTE(动态属性)：素材剪辑的 Animal_x_y 层件与 cando/specialfeed
 * 具名子件读取经 As3.childOf（时间轴具名子件非实例字段——As3.hx:86）；
 * 原文动态面读 `_layerArray[param1]` 是 Array 下标无需改写。
 * PORT-NOTE(RSLManager 素材请求)：素材缺失走 RSLManager.requestClass
 * 回补——RSLManager 属「场景装载」片（main3 预加载器族），本类保持
 * 原调用形态指向 RSLManager 签名面。
 * PORT-NOTE(setTimeout 50ms 闭包)：原文 flash.utils.setTimeout 直落
 * As3.setTimeout（haxe.Timer 承载，As3.hx:415）；闭包内 childBounds
 * 读取为显示面，eval 单测 50ms 窗口不触发。
 */
@:keep
class Animal extends Sprite {
	// Animal.as:45/59/49/47/71/73（backing——_data/_noSkin/_delayTime/
	// _movx/_movy/_type 私有字段声明：createEmptyInstance 真空注入须在
	// 类内存在（@:access 只解锁可见性不解锁存在性）；原文初始值
	// _movx/_movy=1.6、_type="" 照抄）
	private var _data:Dynamic;
	private var _noSkin:Bool = false;
	private var _delayTime:openfl.utils.Timer;
	private var _movx:Float = 1.6;
	private var _movy:Float = 1.6;
	private var _type:String = "";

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

	// Animal.as:19（backing——farmData 私有字段，原文声明未赋值）
	private var farmData:FarmData;

	// Animal.as:25/29/31/33/35/37/41/51/55/61/63/67/69/75/77（backing——
	// 私有字段族原文声明照抄：_visibleMC/_state/dt/_layerArray/
	// dataLoading/_lib/_posArray/_moveRectagle/_animalMC/_t）
	private var _visibleMC:MovieClip;
	private var _state:String = "left";
	private var dt:Float = 600;
	private var _layerArray:Array<Dynamic> = [];
	private var dataLoading:MovieClip;
	private var _lib:MaterialLib = MaterialLib.getInstance();
	private var _posArray:Array<Dynamic> = ["upleft", "upright", "downleft", "downright", "stop"];
	private var _moveRectagle:Rectangle;
	private var _animalMC:Sprite;
	private var _t:Float = 120;

	// Animal.as:79-89（ctor——DataLoading 素材 null 闸 addChild +
	// _noSkin=true）
	public function new() {
		super();
		this.dataLoading = cast MaterialLib.getInstance().getMaterial("DataLoading");
		if (this.dataLoading != null) {
			addChild(this.dataLoading);
		}
		this._noSkin = true;
	}

	// Animal.as:91-94/:228-231（type 存取——动物类型 cId 串）
	public var type(get, set):String;

	private function get_type():String {
		return this._type;
	}

	private function set_type(param1:String):String {
		this._type = param1;
		return param1;
	}

	// Animal.as:96-119（remove——递归清子件链：容器孙件清图形/停帧
	// 递归，叶件 removeChildAt；末段从父摘除）
	private function remove(param1:DisplayObjectContainer):Void {
		var _loc2_:Dynamic = null;
		if (param1 == null) {
			return;
		}
		while (param1.numChildren > 0 && param1.getChildAt(0) != null) {
			_loc2_ = param1.getChildAt(0);
			if (_loc2_ != null) {
				if (Std.isOfType(_loc2_, DisplayObjectContainer)) {
					if (Std.isOfType(_loc2_, Sprite)) {
						cast(_loc2_, Sprite).graphics.clear();
					}
					if (Std.isOfType(_loc2_, MovieClip)) {
						cast(_loc2_, MovieClip).stop();
					}
					this.remove(cast _loc2_);
				} else {
					param1.removeChildAt(0);
				}
			}
		}
		if (param1.parent != null) {
			param1.parent.removeChild(param1);
		}
	}

	// Animal.as:121-132（delayMov——延迟游走：!_stopContinue 且
	// !_delayTime → 新建 Timer(param1,1) 挂 TIMER_COMPLETE doDelayMov，
	// start 恒行）
	public function delayMov(param1:Float = 3000):Void {
		if (!this._stopContinue) {
			if (!As3.truthy(this._delayTime)) {
				this._delayTime = new Timer(As3.intOf(param1), 1);
				this._delayTime.addEventListener(TimerEvent.TIMER_COMPLETE, this.doDelayMov);
			}
			this._delayTime.start();
		}
	}

	// Animal.as:134-147（childBounds——animalMC 优先、否则 dataLoading
	// 的包围盒；两失 null）
	public var childBounds(get, never):Rectangle;

	private function get_childBounds():Rectangle {
		var _loc1_:Rectangle = null;
		if (As3.truthy(this._animalMC) && contains(this._animalMC)) {
			return this._animalMC.getBounds(this);
		}
		if (As3.truthy(this.dataLoading) && contains(this.dataLoading)) {
			_loc1_ = this.dataLoading.getBounds(this);
			return this.dataLoading.getBounds(this);
		}
		return null;
	}

	// Animal.as:149-159（mov——游走入口：!_stopContinue → changeState
	// 换向 + !_noSkin → canMove=true）
	public function mov(param1:Int = -1):Void {
		if (!this._stopContinue) {
			this.changeState(param1);
			if (!this._noSkin) {
				this.canMove = true;
			}
		}
	}

	// Animal.as:161-170（delayDestory——延时销毁 dt 默认 600：
	// param1 真值覆盖 dt，Timer(dt,1) 单次 destory）
	public function delayDestory(param1:Float = 0):Void {
		if (As3.truthy(param1)) {
			this.dt = param1;
		}
		var _loc2_:Timer = new Timer(As3.intOf(this.dt), 1);
		_loc2_.addEventListener(TimerEvent.TIMER_COMPLETE, this.destory);
		_loc2_.start();
	}

	// Animal.as:172-187（destory——销毁清链：摘 Timer 监听、stopMov、
	// animalMC mov/stop 监听摘、stopMC+remove 自递归）
	public function destory(param1:openfl.events.TimerEvent = null):Void {
		if (param1 != null) {
			cast(param1.target, Timer).removeEventListener(TimerEvent.TIMER_COMPLETE, this.destory);
			cast(param1.target, Timer).stop();
		}
		this.stopMov();
		if (As3.truthy(this._animalMC)) {
			this._animalMC.removeEventListener("mov", this.beginMovEvent);
			this._animalMC.removeEventListener("stop", this.stopMovEvent);
		}
		this.stopMC(this);
		this.remove(this);
	}

	// Animal.as:189-192/:204-207（begin/stopMovEvent——canMove 开关）
	public function beginMovEvent(param1:openfl.events.Event = null):Void {
		this.canMove = true;
	}

	public function stopMovEvent(param1:openfl.events.Event = null):Void {
		this.canMove = false;
	}

	// Animal.as:194-197/:363-366/:384-387（movTimer/movy/movx 写访问器
	// ——步进量/帧间隔直存）
	public var movTimer(never, set):Float;

	private function set_movTimer(param1:Float):Float {
		this._t = param1;
		return param1;
	}

	public var movy(never, set):Float;

	private function set_movy(param1:Float):Float {
		this._movy = param1;
		return param1;
	}

	public var movx(never, set):Float;

	private function set_movx(param1:Float):Float {
		this._movx = param1;
		return param1;
	}

	// Animal.as:209-226（stopMC——递归停帧清链：子件是 MovieClip stop、
	// 容器递归，末段自身是 MovieClip 停）
	private function stopMC(param1:DisplayObjectContainer):Void {
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		var _loc4_:Dynamic = null;
		if (param1 == null) {
			return;
		}
		if (param1.numChildren > 0 && param1.getChildAt(0) != null) {
			param1.cacheAsBitmap = true;
			_loc2_ = param1.numChildren;
			_loc3_ = 0;
			while (_loc3_ < _loc2_) {
				_loc4_ = param1.getChildAt(_loc3_);
				if (Std.isOfType(_loc4_, DisplayObjectContainer)) {
					if (Std.isOfType(_loc4_, MovieClip)) {
						cast(_loc4_, MovieClip).stop();
					}
					this.stopMC(cast _loc4_);
				}
				_loc3_++;
			}
			if (Std.isOfType(param1, MovieClip)) {
				cast(param1, MovieClip).stop();
			}
		}
	}

	// Animal.as:233-240（doDelayMov——延迟游走回调：data 非 null 且
	// status!=SHENGCHAN → feeding 清 false + mov()）
	private function doDelayMov(param1:TimerEvent):Void {
		if (As3.truthy(this.data) && Reflect.field(this.data, "status") != FarmData.ANIMAL_SHENGCHAN) {
			if (this.feeding) {
				this.feeding = false;
			}
			this.mov();
		}
	}

	// Animal.as:258-263（onDelayComplete——mov() 直通）
	private function onDelayComplete(param1:TimerEvent):Void {
		this.mov();
	}

	// Animal.as:265-318（changeState——状态速算 `_movx/_movy` 先重置
	// 1.6 再 `+= (status-5)/6`，param1!=-1 指名方位下标、否则
	// random>0.4 → 4(stop)、否则 floor(random*len)——五档方位映
	// ±x/±y 后 setState(_loc2_)）
	public function changeState(param1:Int = -1):Void {
		var _loc2_:Float = Math.NaN;
		if (!As3.truthy(this._data)) {
			return;
		}
		if (As3.truthy(this._data) && Reflect.field(this._data, "status") == FarmData.ANIMAL_SHENGCHAN) {
			return;
		}
		this._movy = 1.6;
		this._movx = 1.6;
		this._movx += (Reflect.field(this._data, "status") - 5) / 6;
		this._movy += (Reflect.field(this._data, "status") - 5) / 6;
		this._x = 0;
		this._y = 0;
		if (this._posArray == null) {
			// PORT-NOTE(初值回填)：字段初始化器在 createEmptyInstance 真空
			// 实例上跳过（ctor 也跳过）——原文 ctor 路径必走过初始化，
			// eval 真空驱动在此懒回填等价物，不写测试特判（ResearchModel
			// fr 同款先例）。
			this._posArray = ["upleft", "upright", "downleft", "downright", "stop"];
		}
		if (param1 != -1) {
			_loc2_ = param1;
		} else if (Math.random() > 0.4) {
			_loc2_ = 4;
		} else {
			_loc2_ = Math.floor(Math.random() * this._posArray.length);
		}
		this._state = this._posArray[As3.intOf(_loc2_)];
		switch (this._state) {
			case "upleft":
				this._x = -this._movx;
				this._y = -this._movy;
			case "upright":
				this._x = this._movx;
				this._y = -this._movy;
			case "downleft":
				this._x = -this._movx;
				this._y = this._movy;
			case "downright":
				this._x = this._movx;
				this._y = this._movy;
			case "stop":
				this._x = 0;
				this._y = 0;
		}
		this.setState(_loc2_);
	}

	// Animal.as:320-331（stopMov——canMove=false + `if(_delayTime)` 块内
	// stop+摘监听+置 null+waitingShengChan=false **全在 if 内**、
	// setState(4) 恒行）
	public function stopMov():Void {
		this.canMove = false;
		if (As3.truthy(this._delayTime)) {
			this._delayTime.stop();
			this._delayTime.removeEventListener(TimerEvent.TIMER_COMPLETE, this.doDelayMov);
			this._delayTime = null;
			this.waitingShengChan = false;
		}
		this.setState(4);
	}

	// Animal.as:333-361（setState——层件换装播放：animalMC null 早退；
	// 剥尽子件 stop 后取 _layerArray[param1]（缺失回落 [0]）
	// cacheAsBitmap addChild gotoAndPlay(1)）
	public function setState(param1:Float):Void {
		var _loc2_:MovieClip = null;
		if (this._animalMC == null) {
			return;
		}
		while (this._animalMC.numChildren > 0) {
			_loc2_ = cast this._animalMC.getChildAt(0);
			if (_loc2_ != null) {
				_loc2_.stop();
				this._animalMC.removeChild(_loc2_);
				_loc2_ = null;
			}
		}
		this._visibleMC = this._layerArray[As3.intOf(param1)];
		if (this._visibleMC == null) {
			this._visibleMC = this._layerArray[0];
		}
		if (As3.truthy(this._visibleMC)) {
			this._visibleMC.cacheAsBitmap = true;
			this._animalMC.addChild(this._visibleMC);
			this._visibleMC.gotoAndPlay(1);
		}
	}

	// Animal.as:368-377（data 存取——setter：_data 写入 + movx/movy
	// 恒重置 1.6（if 只闸 setStatus 不闸重置）+ 非 null 起
	// setStatus(status)）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}

	private function set_data(param1:Dynamic):Dynamic {
		this._data = param1;
		this._movy = 1.6;
		this._movx = 1.6;
		if (param1 != null) {
			this.setStatus(As3.floatOf(Reflect.field(param1, "status")));
		}
		return param1;
	}

	// Animal.as:379-382（setMoveRect——游走范围矩形直存）
	public function setMoveRect(param1:Rectangle):Void {
		this._moveRectagle = param1;
	}

	// Animal.as:389-473（setStatus——状态换装：_type=="" 早退；剥旧
	// animalMC+监听；取 Animal_type_d 素材，缺失 → addChild(
	// dataLoading)+RSLManager.requestClass 回补 return；cando/
	// specialfeed 具名子件 50ms 闭包定位（As3.setTimeout 承载见类头
	// PORT-NOTE）；剥层入 _layerArray stop 后 setState(4)+canMove=
	// false；SHENGCHAN → 重挂 [0]+清 delay 链 early return，否则
	// mov()+mov/stop 监听）
	public function setStatus(param1:Float):Void {
		var flagMC:MovieClip = null;
		var sfMC:MovieClip = null;
		var u:String = null;
		var a:MovieClip = null;
		var d:Float = param1;
		if (this._type == "") {
			return;
		}
		if (As3.truthy(this._animalMC)) {
			removeChild(this._animalMC);
			this._animalMC.removeEventListener("mov", this.beginMovEvent);
			this._animalMC.removeEventListener("stop", this.stopMovEvent);
		}
		this._animalMC = cast this._lib.getMaterial("Animal_" + this._type + "_" + d);
		if (!As3.truthy(this._animalMC)) {
			addChild(this.dataLoading);
			u = GetCropID.getAnimalURL(this._type, As3.intOf(d));
			com.qzone.corelib.net.RSLManager.getInstance().requestClass("Animal_" + this._type + "_" + d, this.setStatus, u, d);
			return;
		}
		if (As3.truthy(this.dataLoading) && contains(this.dataLoading)) {
			this.removeChild(this.dataLoading);
		}
		this._noSkin = false;
		this._animalMC.cacheAsBitmap = true;
		this._animalMC.mouseChildren = false;
		this._movx += (d - 5) / 6;
		this._movy += (d - 5) / 6;
		this._layerArray = [];
		addChild(this._animalMC);
		flagMC = cast this.getChildByName("cando");
		if (flagMC != null) {
			As3.setTimeout(function():Void {
				if (d == FarmData.ANIMAL_DAICHAN || d == FarmData.ANIMAL_SHOUHUO) {
					flagMC.y = this.childBounds.y - 10;
					addChild(flagMC);
				}
			}, 50);
		}
		sfMC = cast this.getChildByName("specialfeed");
		if (sfMC != null) {
			As3.setTimeout(function():Void {
				sfMC.y = this.childBounds.y;
				addChild(sfMC);
			}, 50);
		}
		while (this._animalMC.numChildren > 0) {
			a = cast this._animalMC.getChildAt(0);
			if (a != null) {
				this._layerArray.push(a);
				a.stop();
				this._animalMC.removeChild(a);
			}
		}
		this.setState(4);
		this.canMove = false;
		if (d == FarmData.ANIMAL_SHENGCHAN) {
			this._animalMC.addChild(this._layerArray[0]);
			if (As3.truthy(this._delayTime)) {
				this._delayTime.stop();
				this._delayTime.removeEventListener(TimerEvent.TIMER_COMPLETE, this.doDelayMov);
				this._delayTime = null;
				this.waitingShengChan = false;
			}
			return;
		}
		this.mov();
		this._animalMC.addEventListener("mov", this.beginMovEvent);
		this._animalMC.addEventListener("stop", this.stopMovEvent);
	}
}
