package mc.view.farm;

import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.FarmCommand;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.animals.Fly;
import mc.view.farm.land.FarmOperateFloating;
import mc.view.main.cursor.Cursor;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.InsectScene —— InsectScene.as 逐句对应（issue #92
 * implement 充真身）。蚊子场景：onAddFly 的 Cursor_Fly 闸 + 5px 拖
 * 拽判 + maxFly/leftFly/8 只满员提示 + 交替落点放蚊（x/y 补
 * rollCollection.scrollRect 偏移）；onClick 的 Cursor_Flapper 拍蚊计
 * 数（mynum 护证闸「证据不能毁灭」+ _post1Num/_post2Num 上界封 +
 * 满额即时 onTimer 冲刷）；onTimer 的 addFly/killFly 批量发帖与计数
 * 清零自收表（三项全零摘监听置空 timer）；setCount 的 flyNum1/2 帧
 * 显隐双 FlyContent。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/InsectScene.as。
 *
 * PORT-NOTE(Float 遮蔽)：mc.view.main.floating.Float 与根包 Float
 * 同名——不 import，调用点全限定（MPScene/BBScene 同款先例）。
 * PORT-NOTE(动态键访问)：`flyData["num"]`/`farmOperate["text"]`/
 * `insectExp["addExp"]` 等字符串键动态读走 Reflect.field；flyData.num
 * 的裸点取与 `["mynum"]` 的括号取原文混写（:322），Haxe 侧统一
 * Reflect.field 语义等价。数值字段入 Float 走 As3.floatOf。
 * PORT-NOTE(num.text 具名子件，:292)：HelpAdd 素材剪辑的时间轴具名
 * 文本子件 num——As3.childOf 取出后强转 TextField 写 text（具名子件
 * 分流，CLAUDE.md 翻译规则）。原文 `_loc2_.num.text = insectExp["addExp"]`
 * 依赖 AS3 TextField.text setter 的隐式 String() 强转（addExp 是裸
 * JSON 数值，cgi_help_pasture.php:68）——openfl 的 set_text 不做隐式
 * 转换，写入侧显式 Std.string 包裹（先例 ProfileHead.hx:191/
 * ResearchAnimalWin.hx:266）。
 * PORT-NOTE(me 布尔入时长参，:363)：farmOperate 的事件应答用
 * `new FarmOperateFloating(farmOperate["me"])`——me 是布尔（true/false）
 * 直进 AS3 Number 时长参（true→1ms、false→0 不赋值保持 1000 默认）。
 * 原文 quirks 照抄：As3.floatOf 同义布尔转数值。
 * PORT-NOTE(gotoAndStop 帧号，:242/:250)：flyNum 数值直传帧号——
 * openfl gotoAndStop 收 Dynamic，帧数字面 1-based 语义照抄。
 */
@:keep
class InsectScene extends Sprite {
	// InsectScene.as:27-65
	private var mainData:MainData;
	private var _flyArray:Array<Dynamic> = [];
	private var farmData:FarmData;
	private var _post1Num:Float = 0;
	private var _helpPos:Point;
	private var _flyContent1:MovieClip;
	private var _flyContent2:MovieClip;
	private var farmCommand:FarmCommand;
	private var _myNum:Float;
	private var _pos1:Point = new Point(550, 250);
	private var _pos2:Point = new Point(420, 250);
	private var _flyNum1:Float = 0;
	private var _flyNum2:Float = 0;
	private var mouseE:MouseEvent;
	private var _mx:Float = 0;
	private var _my:Float = 0;
	private var time:Timer;
	private var postCount:Float = 0;
	private var _post2Num:Float = 0;
	private var _currentCount:Float = 0;

	// InsectScene.as:67-82
	public function new() {
		super();
		this.farmData = MData.getInstance().farmData;
		this.mainData = MData.getInstance().mainData;
		this.farmData.addEventListener(FarmData.FLY_DATA_CHANGE, this.setCount, false, 0, true);
		this.farmData.addEventListener(FarmData.INSECT_KILL, this.killInsect);
		this.mainData.addEventListener(MainData.ANIMAL_CHANGE, this.refresh, false, 0, true);
		this.addFly();
		this.addEventListener(Event.ADDED_TO_STAGE, this.onAddStage);
		this.farmCommand = Command.getInstance().farmCommand;
		this.farmData.addEventListener(FarmData.FARM_OPERATE, this.farmOperate, false, 0, true);
		ViewControl.getInstance().addEventListener("killInsectError", this.onKillError);
		ViewControl.getInstance().addEventListener("killFlyError", this.onKillFlyError);
		cacheAsBitmap = true;
	}

	// InsectScene.as:84-96（onMouseOver——Cursor_Donate 摘手返回 +
	// rollOverFilter + ProductInfo TipEvent）
	private function onMouseOver(param1:MouseEvent):Void {
		if (Cursor.name == "Cursor_Donate") {
			return;
		}
		var _loc2_:MovieClip = cast(param1.currentTarget, MovieClip);
		_loc2_.filters = cast MainData.rollOverFilter;
		var _loc3_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc3_.tipType = "ProductInfo";
		_loc3_.tipArgument = param1.currentTarget;
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}

	// InsectScene.as:98-114（addFly——双 FlyContent 素材落位命名挂
	// over/out 监听，不入显示树（setCount 管显隐））
	public function addFly():Void {
		this._flyContent1 = cast(MaterialLib.getInstance().getMaterial("FlyContent"), MovieClip);
		this._flyContent1.x = this._pos1.x;
		this._flyContent1.y = this._pos1.y;
		this._flyContent1.name = "flyContent1";
		this._flyContent1.mouseChildren = false;
		this._flyContent1.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver);
		this._flyContent1.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut);
		this._flyContent2 = cast(MaterialLib.getInstance().getMaterial("FlyContent"), MovieClip);
		this._flyContent2.x = this._pos2.x;
		this._flyContent2.y = this._pos2.y;
		this._flyContent2.name = "flyContent2";
		this._flyContent2.mouseChildren = false;
		this._flyContent2.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver);
		this._flyContent2.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut);
	}

	// InsectScene.as:116-120
	private function FlyCanNotdo():Void {
		this._flyContent1.removeEventListener(MouseEvent.CLICK, this.onClick);
		this._flyContent2.removeEventListener(MouseEvent.CLICK, this.onClick);
	}

	// InsectScene.as:122-145（onTimer——postCount/post1/post2 批量发帖
	// 与清零；三项全零摘监听置空 timer；末摘点击）
	private function onTimer(param1:TimerEvent = null):Void {
		if (this.postCount > 0) {
			Command.getInstance().farmCommand.addFly(this.postCount);
			this.postCount = 0;
		}
		if (this._post1Num > 0) {
			Command.getInstance().farmCommand.killFly(1, this._post1Num);
			this._post1Num = 0;
		}
		if (this._post2Num > 0) {
			Command.getInstance().farmCommand.killFly(2, this._post2Num);
			this._post2Num = 0;
		}
		if (this._post1Num == 0 && this._post2Num == 0 && this.postCount == 0) {
			this.time.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.time = null;
		}
		this.FlyCanNotdo();
	}

	// InsectScene.as:147-150
	private function onKillError(param1:Event):Void {
		this.FlyCando();
	}

	// InsectScene.as:152-156
	private function onMouseDown(param1:MouseEvent):Void {
		this._mx = param1.stageX;
		this._my = param1.stageY;
	}

	// InsectScene.as:158-221（onAddFly——Cursor_Fly 闸 + 5px 拖拽判 +
	// maxFly/leftFly 上限提示 + 8 只满员两面文案 + 交替落点放蚊）
	private function onAddFly(param1:MouseEvent):Void {
		var _loc2_:Fly = null;
		if (Cursor.name == "Cursor_Fly" && !Cursor.system) {
			if (Math.abs(param1.stageX - this._mx) >= 5 || Math.abs(param1.stageY - this._my) >= 5) {
				return;
			}
			this.mouseE = param1;
			if (!As3.truthy(this.time)) {
				this.time = new Timer(1000);
				this.time.addEventListener(TimerEvent.TIMER, this.onTimer);
				this.time.start();
				this.postCount = 0;
			}
			if (FarmData.maxFly || FarmData.leftFly == 0) {
				this.farmData.farmOperate = {
					"text": FarmData.maxErrInfo,
					"type": "fly",
					"me": this.mainData.me
				};
				Cursor.setCursor("CursorArrow");
				return;
			}
			if (Reflect.field(this.farmData.flyData, "num") >= 8) {
				this.farmData.farmOperate = {
					"text": "主人牧场最多放8只蚊子，现已满",
					"type": "fly",
					"me": this.mainData.me
				};
				return;
			}
			if (this._currentCount < 8) {
				_loc2_ = new Fly();
				_loc2_.x = param1.stageX + LocalData.rollCollection.scrollRect.x;
				_loc2_.y = param1.stageY + LocalData.rollCollection.scrollRect.y;
				if (this._currentCount % 2 != 0) {
					_loc2_.flyTo(this._pos1);
				} else {
					_loc2_.flyTo(this._pos2);
				}
				addChild(_loc2_);
				this._flyArray.push(_loc2_);
				++this.postCount;
				++this._currentCount;
			} else {
				this.farmData.farmOperate = {
					"text": "主人牧场最多放8只蚊子，现已满",
					"type": "fly",
					"me": this.mainData.me
				};
			}
		}
	}

	// InsectScene.as:223-231（onKillFlyError——摘 timer 回复点击）
	private function onKillFlyError(param1:Event):Void {
		if (As3.truthy(this.time)) {
			this.time.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.time = null;
		}
		this.FlyCando();
	}

	// InsectScene.as:233-257（setCount——计数同步 + 双 FlyContent 按
	// flyNum 帧显隐（0 摘出显示树）+ 回复点击）
	public function setCount(param1:Event = null):Void {
		this._currentCount = As3.floatOf(Reflect.field(this.farmData.flyData, "num"));
		this._flyNum1 = As3.floatOf(Reflect.field(this.farmData.flyData, "flyNum1"));
		this._flyNum2 = As3.floatOf(Reflect.field(this.farmData.flyData, "flyNum2"));
		addChild(this._flyContent1);
		addChild(this._flyContent2);
		if (this._flyNum1 > 0) {
			this._flyContent1.gotoAndStop(this._flyNum1);
		} else {
			removeChild(this._flyContent1);
		}
		if (this._flyNum2 > 0) {
			this._flyContent2.gotoAndStop(this._flyNum2);
		} else {
			removeChild(this._flyContent2);
		}
		this.FlyCando();
	}

	// InsectScene.as:259-263
	private function FlyCando():Void {
		this._flyContent1.addEventListener(MouseEvent.CLICK, this.onClick);
		this._flyContent2.addEventListener(MouseEvent.CLICK, this.onClick);
	}

	// InsectScene.as:265-280（refresh——摘 timer + 全蚊 distory 清数组）
	private function refresh(param1:Event):Void {
		if (As3.truthy(this.time)) {
			this.time.stop();
			this.time.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.time = null;
		}
		var _loc2_:Int = 0;
		while (_loc2_ < this._flyArray.length) {
			(cast(this._flyArray[_loc2_], Fly)).distory();
			_loc2_++;
		}
		this._flyArray = [];
	}

	// InsectScene.as:282-286（onAddStage——stage 级 up/down 挂听）
	private function onAddStage(param1:Event):Void {
		stage.addEventListener(MouseEvent.MOUSE_UP, this.onAddFly);
		stage.addEventListener(MouseEvent.MOUSE_DOWN, this.onMouseDown);
	}

	// InsectScene.as:288-295（killInsect——HelpAdd 素材落位 addExp 文本）
	private function killInsect(param1:Event):Void {
		var _loc2_:MovieClip = cast(MaterialLib.getInstance().getMaterial("HelpAdd"), MovieClip);
		addChild(_loc2_);
		cast(As3.childOf(_loc2_, "num"), TextField).text = Std.string(Reflect.field(this.farmData.insectExp, "addExp"));
		_loc2_.x = this._helpPos.x;
		_loc2_.y = this._helpPos.y;
	}

	// InsectScene.as:297-307（onMouseOut——Cursor_Donate 摘手返回 +
	// 滤镜清空 + TIP_HIDE）
	private function onMouseOut(param1:MouseEvent):Void {
		if (Cursor.name == "Cursor_Donate") {
			return;
		}
		var _loc2_:MovieClip = cast(param1.currentTarget, MovieClip);
		_loc2_.filters = [];
		var _loc3_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}

	// InsectScene.as:309-359（onClick——Cursor 空名返回 + Cursor_Flapper
	// 拍蚊计数：mynum 护证闸 + 分窝计数上界封 + 满额即时冲刷 +
	// FlyDead 素材落位记 _helpPos）
	private function onClick(param1:MouseEvent):Void {
		var _loc3_:MovieClip = null;
		var _loc4_:FarmOperateFloating = null;
		if (Cursor.name == "") {
			return;
		}
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
		if (Cursor.name == "Cursor_Flapper") {
			this.mouseE = param1;
			if (this.farmData.flyData.num <= Reflect.field(this.farmData.flyData, "mynum")
				&& Reflect.field(this.farmData.flyData, "mynum") != 0) {
				_loc4_ = new FarmOperateFloating();
				_loc4_.text = "证据不能毁灭";
				_loc4_.x = param1.stageX;
				_loc4_.y = param1.stageY;
				mc.view.main.floating.Float.open(_loc4_);
				return;
			}
			if (!As3.truthy(this.time)) {
				this.time = new Timer(1000);
				this.time.addEventListener(TimerEvent.TIMER, this.onTimer);
				this.time.start();
			}
			if (param1.currentTarget.name == "flyContent1"
				&& this._post1Num < As3.floatOf(Reflect.field(this.farmData.flyData, "flyNum1"))) {
				++this._post1Num;
				if (this._post1Num == this._flyNum1) {
					this.onTimer();
				}
			}
			if (param1.currentTarget.name == "flyContent2"
				&& this._post2Num < As3.floatOf(Reflect.field(this.farmData.flyData, "flyNum2"))) {
				++this._post2Num;
				if (this._post2Num == this._flyNum2) {
					this.onTimer();
				}
			}
			_loc3_ = cast(MaterialLib.getInstance().getMaterial("FlyDead"), MovieClip);
			addChild(_loc3_);
			_loc3_.x = param1.stageX + LocalData.rollCollection.scrollRect.x;
			_loc3_.y = param1.stageY + LocalData.rollCollection.scrollRect.y;
			this._helpPos = new Point(_loc3_.x, _loc3_.y);
		}
	}

	// InsectScene.as:361-373（farmOperate——mouseE 在且 type 为 fly 时
	// 点击位开浮出窗；时长参直传 me 布尔（见类头 PORT-NOTE）；mouseE
	// 清空）
	private function farmOperate(param1:Event):Void {
		var _loc2_:FarmOperateFloating = new FarmOperateFloating(As3.floatOf(Reflect.field(this.farmData.farmOperate, "me")));
		_loc2_.text = Reflect.field(this.farmData.farmOperate, "text");
		var _loc3_:String = Reflect.field(this.farmData.farmOperate, "type");
		if (As3.truthy(this.mouseE) && _loc3_ == "fly") {
			_loc2_.x = this._mx;
			_loc2_.y = this._my;
			mc.view.main.floating.Float.open(_loc2_);
			this.mouseE = null;
		}
	}
}
