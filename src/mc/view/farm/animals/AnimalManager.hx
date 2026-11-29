package mc.view.farm.animals;

import common.LocalData;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.CursorEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.farm.GetCropID;
import mc.view.farm.land.ClockOperateFloating;
import mc.view.farm.land.FarmOperateFloating;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.animals.AnimalManager —— AnimalManager.as 逐句对应
 * （issue #91 implement 充真身）。动物管理器 458 loc：游走心跳
 * onTimer + 可做事标 checkDo + 特殊食链 + 时钟浮动派发。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/AnimalManager.as。
 *
 * PORT-NOTE(const)：原文 static const ANIMAL_*（:28-38）落 static
 * final——CLAUDE.md 铁规。
 * PORT-NOTE(动态键)：动物 data 动态对象读写经 Reflect.field/
 * Reflect.setField（`_loc4_.data.serial` 点读等价同通道）；素材剪辑
 * 动态属性写 `_loc3_.flag.t = ...`（onCanFeed :417）落 shim.ClipProps
 * 侧表（lessons「素材剪辑动态属性」条——cpp 裸写 Invalid field）。
 * candoFlag 的 doTxt 是时间轴具名子件经 As3.childOf 取。
 */
@:keep
class AnimalManager extends EventDispatcher {
	// AnimalManager.as:26
	private static var instance:AnimalManager;

	// AnimalManager.as:28-38（状态常量——幼仔/生长/待产/生产/产后/收获
	// 1-6 与 FarmData.ANIMAL_* 同值同源（FarmData 为命令层面副本，原文
	// 两处各自定义））
	public static final ANIMAL_YOUZAI:Float = 1;
	public static final ANIMAL_SHENGZHANG:Float = 2;
	public static final ANIMAL_DAICHAN:Float = 3;
	public static final ANIMAL_SHENGCHAN:Float = 4;
	public static final ANIMAL_CHANHOU:Float = 5;
	public static final ANIMAL_SHOUHUO:Float = 6;

	// AnimalManager.as:40/42（backing——_gameTimer/_animals 私有字段
	// 声明：createEmptyInstance 真空注入须在类内存在）
	private var _gameTimer:openfl.utils.Timer;
	private var _animals:Array<Dynamic> = [];

	// AnimalManager.as:40/44（backing——farmData/mainData 私有字段声明：
	// ctor :57-58 从 MData 单群取）
	private var farmData:mc.model.FarmData;
	private var mainData:mc.model.MainData;

	// AnimalManager.as:42-48（backing——_moveRectagle/_state/_candoFlag
	// 私有字段）
	private var _moveRectagle:Rectangle;
	private var _state:String = "left";
	private var _candoFlag:MovieClip;

	// AnimalManager.as:54-70（ctor——Timer(100) 心跳挂 onTimer、MData
	// 双模型、FARM_OPERATE/BEAT_ANIMAL/CursorEvent.CURSOR/sFeed/
	// canFeed/checkdo/animalStop/animalMov 监听、CandoMC 素材预取）
	public function new() {
		super();
		this._gameTimer = new Timer(100);
		this._gameTimer.addEventListener(TimerEvent.TIMER, this.onTimer);
		this.farmData = MData.getInstance().farmData;
		this.mainData = MData.getInstance().mainData;
		this.farmData.addEventListener(FarmData.FARM_OPERATE, this.farmOperate, false, 0, true);
		ViewControl.getInstance().addEventListener(FarmData.BEAT_ANIMAL, this.beatAnimal);
		ViewControl.getInstance().addEventListener(CursorEvent.CURSOR, this.setCursorHandler, false, 0, true);
		ViewControl.getInstance().addEventListener("sFeed", this.onFeed);
		ViewControl.getInstance().addEventListener("canFeed", this.onCanFeed);
		ViewControl.getInstance().addEventListener("checkdo", this.checkDo);
		ViewControl.getInstance().addEventListener("animalStop", this.animalStop);
		ViewControl.getInstance().addEventListener("animalMov", this.animalMov);
		this._candoFlag = cast MaterialLib.getInstance().getMaterial("CandoMC");
	}

	// AnimalManager.as:72-79
	public static function getInstance():AnimalManager {
		if (instance == null) {
			instance = new AnimalManager();
		}
		return instance;
	}

	// AnimalManager.as:81-96（getTime——时长格式化：>=3600 → toFixed(1)
	// +"小时"、>=60 → toFixed(0)+"分钟"、<=60 → param1+"秒钟"、余下 "0"；
	// toFixed 是 AS3 Number 成员——shim.As3.toFixed 同语义承接
	// （As3.hx:524））
	private function getTime(param1:Float):String {
		if (param1 >= 3600) {
			return As3.toFixed(param1 / 3600, 1) + "小时";
		}
		if (param1 >= 60) {
			return As3.toFixed(param1 / 60, 0) + "分钟";
		}
		if (param1 <= 60) {
			return param1 + "秒钟";
		}
		return "0";
	}

	// AnimalManager.as:98-116（beatAnimal——鞭打动物：serial 命中后
	// mov 随机四向 + _x/_y 五倍化）
	private function beatAnimal(param1:ViewEvent):Void {
		var _loc3_:Animal = null;
		var _loc2_:Int = As3.intOf(param1.data);
		var _loc4_:Float = this.animals.length;
		var _loc5_:Int = 0;
		var _loc6a:Animal = null;
		while (_loc5_ < _loc4_) {
			_loc6a = cast this.animals[_loc5_];
			if (_loc6a != null && As3.truthy(_loc6a.data) && Reflect.field(_loc6a.data, "serial") == _loc2_) {
				_loc3_ = _loc6a;
				break;
			}
			_loc5_++;
		}
		_loc3_.mov(Math.floor(Math.random() * 4));
		_loc3_._x = 5 * _loc3_._x;
		_loc3_._y = 5 * _loc3_._y;
	}

	// AnimalManager.as:118-122（clearAll——_animals 置 null +
	// _gameTimer.stop()）
	public function clearAll():Void {
		this._animals = null;
		this._gameTimer.stop();
	}

	// AnimalManager.as:124-160（onFeed——特殊食喂食：serial 命中 →
	// stopMov+status3→setState(6)/否则 setState(5)+delayMov(2000)+
	// feeding=true+摘旧旗+SpecialFeedEnd 旗挂 childBounds.y 随即置
	// null——末尾 `flag = null` 原文行为照抄）
	private function onFeed(param1:Event):Void {
		var _loc3_:Animal = null;
		var _loc2_:Float = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[As3.intOf(_loc2_)];
			if (As3.truthy(_loc3_.data) && Reflect.field(_loc3_.data, "serial") == FarmData.feedAnimalSerial) {
				_loc3_.stopMov();
				if (Reflect.field(_loc3_.data, "status") == 3) {
					_loc3_.setState(6);
				} else {
					_loc3_.setState(5);
				}
				_loc3_.delayMov(2000);
				_loc3_.feeding = true;
				if (As3.truthy(_loc3_.flag) && _loc3_.contains(_loc3_.flag)) {
					_loc3_.removeChild(_loc3_.flag);
					_loc3_.flag = null;
				}
				_loc3_.flag = cast MaterialLib.getInstance().getMaterial("SpecialFeedEnd");
				_loc3_.flag.y = _loc3_.childBounds.y;
				_loc3_.addChild(_loc3_.flag);
				_loc3_.flag = null;
				break;
			}
			_loc2_++;
		}
	}

	// AnimalManager.as:162-172（animalStop——全体 _stopContinue=true +
	// stopMov）
	private function animalStop(param1:Event):Void {
		var _loc3_:Animal = null;
		var _loc2_:Float = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[As3.intOf(_loc2_)];
			_loc3_._stopContinue = true;
			_loc3_.stopMov();
			_loc2_++;
		}
	}

	// AnimalManager.as:174-184（setCursorHandler——CursorTool →
	// checkFeedAnimal(tId,type)；Cursor_Theft/Cursor_ShengChan → checkDo）
	private function setCursorHandler(param1:CursorEvent):Void {
		if (param1.cursorName == "") {
			return;
		}
		if (param1.cursorName == "CursorTool") {
			this.checkFeedAnimal(As3.floatOf(Reflect.field(param1.cursorArgument, "tId")), Reflect.field(param1.cursorArgument, "type"));
		} else if (param1.cursorName == "Cursor_Theft" || param1.cursorName == "Cursor_ShengChan") {
			this.checkDo();
		}
	}

	// AnimalManager.as:186-230（checkFeedAnimal——特殊食旗标：命中动物
	// （status!=4/6 且 cId==toolToAnimal(tId).@id 且 type=="4"）→
	// SpecialFeedFlag gotoAndStop("f"+tId) 挂/换帧，余者摘旗——
	// `_loc5_.@id` 是 XML 属性读，toolToAnimal 返回 Xml（GetCropID
	// 手译面））
	private function checkFeedAnimal(param1:Float, param2:String):Void {
		var _loc4_:Animal = null;
		var _loc5_:Xml = null;
		var _loc6_:MovieClip = null;
		var _loc3_:Float = 0;
		while (_loc3_ < this._animals.length) {
			_loc4_ = cast this._animals[As3.intOf(_loc3_)];
			_loc5_ = GetCropID.toolToAnimal(Std.string(param1));
			var _loc5id:String = _loc5_ == null ? null : _loc5_.get("id");
			if (As3.truthy(_loc4_.data) && As3.truthy(_loc5_) && param2 == "4") {
				if (As3.truthy(_loc4_.data) && Reflect.field(_loc4_.data, "status") != 4 && Reflect.field(_loc4_.data, "status") != 6
					&& Reflect.field(_loc4_.data, "cId") == _loc5id) {
					if (_loc4_.flag == null) {
						if (_loc4_.contains(this._candoFlag)) {
							_loc4_.removeChild(this._candoFlag);
						}
						_loc6_ = cast MaterialLib.getInstance().getMaterial("SpecialFeedFlag");
						_loc6_.gotoAndStop("f" + param1);
						_loc6_.y = _loc4_.childBounds.y - 20;
						_loc4_.addChild(_loc6_);
						_loc4_.flag = _loc6_;
					} else {
						_loc4_.flag.gotoAndStop("f" + param1);
					}
				} else if (As3.truthy(_loc4_.flag)) {
					if (_loc4_.contains(_loc4_.flag)) {
						_loc4_.removeChild(_loc4_.flag);
						_loc4_.flag = null;
					}
				}
			} else if (As3.truthy(_loc4_.flag)) {
				if (_loc4_.contains(_loc4_.flag)) {
					_loc4_.removeChild(_loc4_.flag);
					_loc4_.flag = null;
				}
			}
			_loc3_++;
		}
	}

	// AnimalManager.as:232-277（onTimer——游走心跳：canMove → x+=_x
	// y+=_y，`int(random*30)==0` → changeState()，越界压回矩形四边
	// 各随 changeState()）
	private function onTimer(param1:TimerEvent):Void {
		// PORT-NOTE(类型化槽位)：原文 `this._animals[i].canMove` 等裸动态
		// 链——eval 下 Array<Dynamic> 元素经 Dynamic 读 data/canMove 时
		// 属性存取器（data 的 get/set）被抹平成字段查找返 null（容器内
		// 实测 animals setter 门全灭），cpp 上裸动态写本就违禁。逐元素
		// 先 cast Animal 入类型化槽位再读写——AS3 里这本来就是 Animal
		// 类型数组，零行为差。
		var _loc4_:Animal = null;
		var _loc2_:Float = this._animals.length;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_) {
			_loc4_ = cast this._animals[_loc3_];
			if (_loc4_ != null && _loc4_.canMove) {
				_loc4_.x = _loc4_.x + _loc4_._x;
				_loc4_.y = _loc4_.y + _loc4_._y;
				if (As3.intOf(Math.random() * 30) == 0) {
					_loc4_.changeState();
				}
				if (_loc4_.x < this._moveRectagle.x) {
					_loc4_.x = this._moveRectagle.x;
					_loc4_.changeState();
				}
				if (_loc4_.y < this._moveRectagle.y) {
					_loc4_.y = this._moveRectagle.y;
					_loc4_.changeState();
				}
				if (_loc4_.x > this._moveRectagle.x + this._moveRectagle.width) {
					_loc4_.x = this._moveRectagle.x + this._moveRectagle.width;
					_loc4_.changeState();
				}
				if (_loc4_.y > this._moveRectagle.y + this._moveRectagle.height) {
					_loc4_.y = this._moveRectagle.y + this._moveRectagle.height;
					_loc4_.changeState();
				}
			}
			_loc3_++;
		}
	}

	// AnimalManager.as:279-297/:438-441（animals 存取——setter 起
	// _gameTimer 并为每个 status==4 动物写 farmData.farmOperate
	// {text:"",type:"clock",serial,t:growTimeNext}——**循环不 break**
	// 后写覆盖先写）
	public var animals(get, set):Array<Dynamic>;

	private function get_animals():Array<Dynamic> {
		return this._animals;
	}

	private function set_animals(param1:Array<Dynamic>):Array<Dynamic> {
		this._animals = param1;
		this._gameTimer.start();
		// PORT-NOTE(类型化槽位)：同 onTimer——data 存取器经 Dynamic 元素
		// 读在 eval 被抹平，先 cast Animal 再读。
		var _loc3_:Animal = null;
		var _loc2_:Int = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[_loc2_];
			if (_loc3_ != null && As3.truthy(_loc3_.data) && Reflect.field(_loc3_.data, "status") == 4) {
				this.farmData.farmOperate = {
					"text": "",
					"type": "clock",
					"serial": Reflect.field(_loc3_.data, "serial"),
					"t": Reflect.field(_loc3_.data, "growTimeNext")
				};
			}
			_loc2_++;
		}
		return param1;
	}

	// AnimalManager.as:299-302（moveRectagle——原文拼写照抄，游走范围
	// 矩形写存）
	public var moveRectagle(never, set):Rectangle;

	private function set_moveRectagle(param1:Rectangle):Rectangle {
		this._moveRectagle = param1;
		return param1;
	}

	// AnimalManager.as:304-342（checkDo——可做事标重算：首个 status==3
	// →"可生产"、否则 status==6 且 me →"可收获"；candoFlag 换新
	// CandoMC 素材、doTxt.text 经具名子件写入、x=0 y=childBounds.y-10
	// 名 "cando"）
	public function checkDo(param1:Event = null):Void {
		var _loc2_:Animal = null;
		var _loc3_:String = null;
		var _loc5_:Animal = null;
		this.hideflag();
		if (As3.truthy(this._candoFlag) && As3.truthy(this._candoFlag.parent)) {
			this._candoFlag.parent.removeChild(this._candoFlag);
			this._candoFlag = null;
		}
		this._candoFlag = cast MaterialLib.getInstance().getMaterial("CandoMC");
		var _loc4_:Int = 0;
		while (_loc4_ < this._animals.length) {
			_loc5_ = cast this._animals[_loc4_];
			if (As3.truthy(_loc5_.data) && Reflect.field(_loc5_.data, "status") == 3) {
				_loc2_ = _loc5_;
				_loc3_ = "可生产";
				break;
			}
			if (As3.truthy(_loc5_.data) && As3.truthy(Reflect.field(_loc5_.data, "status") == 6) && this.mainData.me) {
				_loc2_ = _loc5_;
				_loc3_ = "可收获";
				break;
			}
			_loc4_++;
		}
		if (As3.truthy(_loc2_) && As3.truthy(_loc2_.childBounds)) {
			cast(As3.childOf(this._candoFlag, "doTxt"), openfl.text.TextField).text = _loc3_;
			this._candoFlag.x = 0;
			this._candoFlag.y = _loc2_.childBounds.y - 10;
			this._candoFlag.name = "cando";
			_loc2_.addChild(this._candoFlag);
		}
	}

	// AnimalManager.as:344-357（hideflag——全体摘 flag）
	private function hideflag(param1:Event = null):Void {
		var _loc3_:Animal = null;
		var _loc2_:Float = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[As3.intOf(_loc2_)];
			if (As3.truthy(_loc3_.flag) && _loc3_.contains(_loc3_.flag)) {
				_loc3_.removeChild(_loc3_.flag);
				_loc3_.flag = null;
			}
			_loc2_++;
		}
	}

	// AnimalManager.as:359-392（onCanFeed——可喂食回报旗：serial 命中
	// → stopMov+delayMov(3000)+feeding+SpecialFeedCanEnd 旗名
	// "specialfeed"、动态属性 t 文案落 ClipProps 侧表（见类头
	// PORT-NOTE）+gotoAndPlay(2) 随即 flag=null）
	private function onCanFeed(param1:Event):Void {
		var _loc3_:Animal = null;
		var _loc4_:Dynamic = null;
		var _loc2_:Float = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[As3.intOf(_loc2_)];
			_loc4_ = FarmData.feedAnimalReturn;
			if (As3.truthy(_loc3_.data) && Reflect.field(_loc3_.data, "serial") == Reflect.field(Reflect.field(_loc4_, "animal"), "serial")) {
				_loc3_.stopMov();
				_loc3_.delayMov(3000);
				_loc3_.feeding = true;
				if (As3.truthy(_loc3_.flag) && _loc3_.contains(_loc3_.flag)) {
					_loc3_.removeChild(_loc3_.flag);
					_loc3_.flag = null;
				}
				_loc3_.flag = cast MaterialLib.getInstance().getMaterial("SpecialFeedCanEnd");
				_loc3_.flag.name = "specialfeed";
				_loc3_.flag.y = _loc3_.childBounds.y;
				shim.ClipProps.set(_loc3_.flag, "t", "减少" + this.getTime(As3.floatOf(Reflect.field(_loc4_, "increase"))));
				_loc3_.flag.gotoAndPlay(2);
				_loc3_.addChild(_loc3_.flag);
				_loc3_.flag = null;
				break;
			}
			_loc2_++;
		}
	}

	// AnimalManager.as:394-434（farmOperate——动物/时钟浮动派发：
	// type "animal" → FarmOperateFloating(t)+.text=；"clock" →
	// ClockOperateFloating(t,animal)+.animal=；localToGlobal/
	// scrollRect 定位后 Float.open）
	private function farmOperate(param1:Event):Void {
		var _loc3_:Animal = null;
		var _loc6_:Dynamic = null;
		var _loc7_:Point = null;
		var _loc8_:Point = null;
		var _loc9_:Float = Math.NaN;
		var _loc10_:Float = Math.NaN;
		var _loc2_:Dynamic = this.farmData.farmOperate;
		if (Reflect.field(_loc2_, "type") != "animal" && Reflect.field(_loc2_, "type") != "clock") {
			return;
		}
		var _loc4_:Float = this.animals.length;
		var _loc5_:Int = 0;
		var _loc7a:Animal = null;
		while (_loc5_ < _loc4_) {
			_loc7a = cast this.animals[_loc5_];
			if (_loc7a != null && As3.truthy(_loc7a.data)
				&& Reflect.field(_loc7a.data, "serial") == Reflect.field(this.farmData.farmOperate, "serial")) {
				_loc3_ = _loc7a;
				break;
			}
			_loc5_++;
		}
		if (As3.truthy(_loc3_)) {
			// PORT-NOTE(类型化分支件)：原文 `_loc6_:*` 两分支各装一种浮
			// 动件再公用 x/y/open——`*` 在 Haxe 是 Dynamic，裸写 .text/
			// .animal/.x/.y 三重违禁（cpp Invalid field + scan 命中 +
			// eval 存取器抹平）。两分支各用真类型局部件写完参数后统一
			// 装入 FloatingBase 槽位走公共定位面——text/animal 各自在
			// 真类型件上写（FarmOperateFloating.text 是真存取器、
			// ClockOperateFloating.animal 是真公开字段），x/y/Float.open
			// 经基类槽位行——与原文执行序逐句等价。
			var _loc6b:mc.view.main.floating.FloatingBase = null;
			if (Reflect.field(_loc2_, "type") == "animal") {
				var _loc6f:FarmOperateFloating = new FarmOperateFloating(As3.floatOf(Reflect.field(this.farmData.farmOperate, "t")));
				_loc6f.text = Reflect.field(this.farmData.farmOperate, "text");
				_loc6b = _loc6f;
			} else if (Reflect.field(_loc2_, "type") == "clock") {
				var _loc6c:ClockOperateFloating = new ClockOperateFloating(As3.floatOf(Reflect.field(this.farmData.farmOperate, "t")), _loc3_);
				_loc6c.animal = _loc3_;
				_loc6b = _loc6c;
			}
			_loc7_ = new Point(_loc3_.x, _loc3_.childBounds.y);
			_loc8_ = _loc3_.localToGlobal(_loc7_);
			_loc9_ = _loc3_.x - LocalData.rollCollection.scrollRect.x;
			_loc10_ = _loc8_.y;
			_loc6b.x = _loc9_;
			_loc6b.y = _loc10_ + 10;
			// PORT-NOTE(全限定)：mc.view.main.floating.Float 与 Haxe 内建
			// Float 类型撞名——import 会遮蔽数值类型全文件编译红（#90
			// ClockOperateFloating 同款先例），静态调用全限定照抄
			mc.view.main.floating.Float.open(_loc6b);
		}
	}

	// AnimalManager.as:443-456（animalMov——全体 _stopContinue=false +
	// delayMov()）
	private function animalMov(param1:Event):Void {
		var _loc3_:Animal = null;
		var _loc2_:Float = 0;
		while (_loc2_ < this._animals.length) {
			_loc3_ = cast this._animals[As3.intOf(_loc2_)];
			_loc3_._stopContinue = false;
			_loc3_.delayMov();
			_loc2_++;
		}
	}
}
