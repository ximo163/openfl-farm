package mc.view.farm.animals;

import common.INI;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.GetCropID;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipClassLib;
import mc.view.main.window.shop.ShopTinWindow;
import mc.view.main.windowControl.WControl;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.Rectangle;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.animals.Hunter —— Hunter.as 逐句对应（issue #91
 * implement 充真身）。猎人场景件 407 loc：工资工状态机 work/stopWork
 * + 台词 mp + 游走 changeState。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Hunter.as。
 *
 * PORT-NOTE(setTimeout 额外实参，:167)：原文 `setTimeout(this.mp,
 * 5200,"nowork")` 走 flash.utils.setTimeout 的 …args 透传（5200ms 后
 * mp("nowork")——"nowork" 台词键）；shim.As3.setTimeout 是
 * (Void->Void, ms) 双参签名不支持透传，落等价闭包
 * `As3.setTimeout(function() this.mp("nowork"), 5200)`——调用目标/
 * 延时/实参三语义逐字不变，仅承载语法改写。
 * PORT-NOTE(E4X→Xml)：`INI.getInstance().data.hunter.food.text()`
 * （openFn :92）原文是 XML 元素文本直下——手译为 iniChildNamed 链
 * 取 hunter→food 元素文本。
 */
@:keep
class Hunter extends Sprite {
	// Hunter.as:30（canWork——公共普通字段）
	public var canWork:Bool = true;

	// Hunter.as:24-58（backing——私有字段族原文声明照抄）
	private var _workPoint:MovieClip;
	private var mainData:MainData;
	private var _posArray:Array<Dynamic> = ["upleft", "upright", "downleft", "downright", "stop"];
	private var _data:Dynamic;
	private var _hunMove:Bool = false;
	private var canMove:Bool = true;
	private var _moveRectagle:Rectangle = new Rectangle(250, 370, 530, 280);
	private var _y:Float = 1.5;
	private var _mpTimer:Timer;
	private var _layerArray:Array<Dynamic> = [];
	private var _skin:MovieClip;
	private var _gameTimer:Timer;
	private var _x:Float = 1.5;
	private var actions:Int = 0;

	// Hunter.as:60-66（ctor——buttonMode/mouseChildren 关 + MData +
	// animalStop/animalMov 监听）
	public function new() {
		super();
		this.buttonMode = true;
		this.mouseChildren = false;
		this.mainData = MData.getInstance().mainData;
		ViewControl.getInstance().addEventListener("animalStop", this.hunterStop);
		ViewControl.getInstance().addEventListener("animalMov", this.hunterMov);
	}

	// Hunter.as:68-89（mp——台词冒泡：parent null 早退；
	// GetCropID.getHunterMP(data.id,param1) 真值 → mainData.mpData
	// 先 null 再写 {talkInfo,vx:x-20,vy:y+childBounds.y+30}、
	// _gameTimer stop、setTimeout(hideMP,4000)）
	public function mp(param1:String = "work"):Void {
		if (!As3.truthy(this.parent)) {
			return;
		}
		var _loc2_:String = GetCropID.getHunterMP(As3.intOf(Reflect.field(this.data, "id")), param1);
		if (As3.truthy(_loc2_)) {
			this.mainData.mpData = null;
			this.mainData.mpData = {
				"talkInfo": _loc2_,
				"vx": this.x - 20,
				"vy": this.y + this.childBounds.y + 30
			};
			if (As3.truthy(this._gameTimer)) {
				this._gameTimer.stop();
			}
			As3.setTimeout(this.hideMP, 4000);
		}
	}

	// Hunter.as:91-112（openFn——猎人食物店窗：INI hunter.food JSON
	// 解出 id/d/t/e/n/l/p/qd/y/o/lt/tips 十二键重排 → ShopTinWindow
	// data + WControl.open；E4X 手译见类头 PORT-NOTE）
	private function openFn():Void {
		var _loc1_:Dynamic = com.adobe.serialization.json.JSON.decode(this.iniHunterFoodText());
		var _loc2_:Dynamic = {};
		Reflect.setField(_loc2_, "id", Reflect.field(_loc1_, "id"));
		Reflect.setField(_loc2_, "d", Reflect.field(_loc1_, "description"));
		Reflect.setField(_loc2_, "t", Reflect.field(_loc1_, "type"));
		Reflect.setField(_loc2_, "e", Reflect.field(_loc1_, "effect"));
		Reflect.setField(_loc2_, "n", Reflect.field(_loc1_, "name"));
		Reflect.setField(_loc2_, "l", Reflect.field(_loc1_, "left"));
		Reflect.setField(_loc2_, "p", Reflect.field(_loc1_, "price"));
		Reflect.setField(_loc2_, "qd", Reflect.field(_loc1_, "qdprice"));
		Reflect.setField(_loc2_, "y", Reflect.field(_loc1_, "yqdprice"));
		Reflect.setField(_loc2_, "o", Reflect.field(_loc1_, "order"));
		Reflect.setField(_loc2_, "lt", Reflect.field(_loc1_, "limittips"));
		Reflect.setField(_loc2_, "tips", Reflect.field(_loc1_, "tips"));
		var _loc3_:ShopTinWindow = new ShopTinWindow();
		_loc3_.data = _loc2_;
		WControl.open(_loc3_);
	}

	// E4X `INI.data.hunter.food.text()` 手译——Document 穿透后逐层
	// elementsNamed 取首、firstChild 文本
	private function iniHunterFoodText():String {
		if (INI.getInstance().data == null) {
			return "";
		}
		var root:Xml = cast INI.getInstance().data;
		if (root.nodeType == Xml.Document) {
			root = root.firstElement();
		}
		if (root == null) {
			return "";
		}
		for (h in root.elementsNamed("hunter")) {
			for (f in h.elementsNamed("food")) {
				return f.firstChild() == null ? "" : f.firstChild().nodeValue;
			}
		}
		return "";
	}

	// Hunter.as:114-119（hunterMov——canMove=true + skin 在 → work()）
	private function hunterMov(param1:Event):Void {
		this.canMove = true;
		if (As3.truthy(this._skin)) {
			this.work();
		}
	}

	// Hunter.as:121-136（setState——param1==4 → 5+param2 偏移档；剥尽
	// skin 子件后挂 _layerArray[param1] gotoAndPlay(1)）
	public function setState(param1:Int, param2:Int = 0):Void {
		if (param1 == 4) {
			param1 = 5 + param2;
		}
		while (this._skin.numChildren > 0) {
			this._skin.removeChildAt(0);
		}
		if (As3.truthy(this._layerArray[param1])) {
			this._skin.addChild(this._layerArray[param1]);
			cast(this._layerArray[param1], MovieClip).gotoAndPlay(1);
		}
	}

	// Hunter.as:138-141/:297-300（data 存取——原文直存直读）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}

	private function set_data(param1:Dynamic):Dynamic {
		this._data = param1;
		return param1;
	}

	// Hunter.as:143-168（stopWork——stop()+canWork=false+剥 skin 层件
	// 重挂 [4] gotoAndPlay(1)+WorkPoint 素材挂/摘（me 闸）、
	// setTimeout(mp,5200,"nowork") 闭包承载见类头 PORT-NOTE）
	public function stopWork():Void {
		this.stop();
		this.canWork = false;
		while (this._skin.numChildren > 0) {
			this._skin.removeChildAt(0);
		}
		if (As3.truthy(this._layerArray[4])) {
			this._skin.addChild(this._layerArray[4]);
			cast(this._layerArray[4], MovieClip).gotoAndPlay(1);
			if (!As3.truthy(this._workPoint) && this.mainData.me) {
				this._workPoint = cast MaterialLib.getInstance().getMaterial("WorkPoint");
				this._workPoint.x = 0;
				this._workPoint.y = this.childBounds.y + 20;
				addChild(this._workPoint);
			} else if (As3.truthy(this._workPoint) && contains(this._workPoint)) {
				this.remove(this._workPoint);
			}
		}
		As3.setTimeout(function():Void {
			this.mp("nowork");
		}, 5200);
	}

	// Hunter.as:170-183（work——canWork&&canMove → _hunMove=true +
	// Timer(100) 缺则建挂 onTimer+start+changeState()）
	public function work(param1:openfl.events.MouseEvent = null):Void {
		if (this.canWork && this.canMove) {
			this._hunMove = true;
			if (!As3.truthy(this._gameTimer)) {
				this._gameTimer = new Timer(100);
			}
			this._gameTimer.addEventListener(TimerEvent.TIMER, this.onTimer);
			this._gameTimer.start();
			this.changeState();
		}
	}

	// Hunter.as:185-222（changeState——随机方位 ±1.5，非 stop →
	// setState(_loc3_)；stop → setState(_loc3_, int(random*(actions-5)))
	// + mp()）
	public function changeState():Void {
		var _loc1_:Float = 1.5;
		var _loc2_:Float = 1.5;
		var _loc3_:Int = Math.floor(Math.random() * this._posArray.length);
		var _loc4_:String = this._posArray[_loc3_];
		switch (_loc4_) {
			case "upleft":
				this._x = -_loc2_;
				this._y = -_loc1_;
			case "upright":
				this._x = _loc2_;
				this._y = -_loc1_;
			case "downleft":
				this._x = -_loc2_;
				this._y = _loc1_;
			case "downright":
				this._x = _loc2_;
				this._y = _loc1_;
			case "stop":
				this._x = 0;
				this._y = 0;
		}
		if (_loc4_ != "stop") {
			this.setState(_loc3_);
		} else {
			this.setState(_loc3_, As3.intOf(Math.random() * (this.actions - 5)));
			this.mp();
		}
	}

	// Hunter.as:224-231（stop——摘 onTimer 监听 + stop）
	public function stop(param1:openfl.events.MouseEvent = null):Void {
		if (As3.truthy(this._gameTimer)) {
			this._gameTimer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this._gameTimer.stop();
		}
	}

	// Hunter.as:233-259（skin 写访问器——剥旧换新：收割层件入
	// _layerArray 各 stop、canWork=true、actions=length、workPoint 摘、
	// ROLL_OVER/ROLL_OUT/CLICK 监听挂）
	public var skin(never, set):MovieClip;

	private function set_skin(param1:MovieClip):MovieClip {
		var _loc2_:MovieClip = null;
		if (As3.truthy(this._skin) && contains(this._skin)) {
			removeChild(this._skin);
		}
		this._skin = param1;
		addChild(this._skin);
		this._layerArray = [];
		while (this._skin.numChildren > 0) {
			_loc2_ = cast this._skin.getChildAt(0);
			this._layerArray.push(_loc2_);
			_loc2_.stop();
			this._skin.removeChildAt(0);
		}
		this.canWork = true;
		this.actions = this._layerArray.length;
		if (As3.truthy(this._workPoint) && contains(this._workPoint)) {
			this.remove(this._workPoint);
		}
		this.addEventListener(MouseEvent.ROLL_OVER, this.onMouseOver);
		this.addEventListener(MouseEvent.ROLL_OUT, this.onMouseOut);
		this.addEventListener(MouseEvent.CLICK, this.onClick);
		return param1;
	}

	// Hunter.as:261-265（clear——stop+remove 自递归）
	public function clear():Void {
		this.stop();
		this.remove(this);
	}

	// Hunter.as:267-272（hunterStop——canMove=false+stop()）
	private function hunterStop(param1:Event):Void {
		this.canMove = false;
		this.stop();
	}

	// Hunter.as:274-278（hideMP——work()+mpData 清 null）
	private function hideMP():Void {
		this.work();
		this.mainData.mpData = null;
	}

	// Hunter.as:280-295（onClick——me 闸：canWork → HunterFoodWindow
	// confirmFn=openFn WControl.open，否则直 openFn()）
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:HunterFoodWindow = null;
		if (MData.getInstance().mainData.me) {
			if (this.canWork) {
				_loc2_ = new HunterFoodWindow();
				_loc2_.confirmFn = this.openFn;
				WControl.open(_loc2_);
			} else {
				this.openFn();
			}
		}
	}

	// Hunter.as:302-316（onMouseOver——rollOverFilter 滤镜 +
	// TipClassLib.register("HunterInfo") + TIP_SHOW 派发 + stop() +
	// canWork → setState(4, random*(actions-5)) + Cursor.useSystem(true)）
	private function onMouseOver(param1:MouseEvent):Void {
		// PORT-NOTE(filters 类型收编)：rollOverFilter 原文类型 Array
		// （MainData.hx 译作 Array<Dynamic>），DisplayObject.filters 要
		// Array<BitmapFilter>——cpp typer 静态目标不收 Dynamic 数组
		// （GrassCutter 等族内同型）。元素本来就是 GlowFilter/
		// ColorMatrixFilter 真滤镜（MainData.as:353-362），cast 收编
		// 零行为差。
		this.filters = cast MainData.rollOverFilter;
		TipClassLib.register("HunterInfo", HunterInfo);
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "HunterInfo";
		_loc2_.tipArgument = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
		this.stop();
		if (this.canWork) {
			this.setState(4, As3.intOf(Math.random() * (this.actions - 5)));
		}
		Cursor.useSystem(true);
	}

	// Hunter.as:318-328（onMouseOut——滤镜清 + TIP_HIDE + canWork →
	// work() + Cursor.useSystem(false)）
	private function onMouseOut(param1:MouseEvent):Void {
		this.filters = null;
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
		if (this.canWork) {
			this.work();
		}
		Cursor.useSystem(false);
	}

	// Hunter.as:330-337（childBounds——skin 包围盒或 null）
	public var childBounds(get, never):Rectangle;

	private function get_childBounds():Rectangle {
		if (As3.truthy(this._skin) && contains(this._skin)) {
			return this._skin.getBounds(this);
		}
		return null;
	}

	// Hunter.as:339-371（remove——递归清子件链，与 Animal.remove 同文
	// 照抄）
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

	// Hunter.as:373-405（onTimer——游走心跳：_hunMove → x+=_x y+=_y、
	// `int(random*30)==0` → changeState()，越界压回矩形四边各随
	// changeState()——x/y 是坐标直写（openfl 真属性）非 _x/_y 步进）
	private function onTimer(param1:TimerEvent):Void {
		if (this._hunMove) {
			this.x += this._x;
			this.y += this._y;
			if (As3.intOf(Math.random() * 30) == 0) {
				this.changeState();
			}
			if (this.x < this._moveRectagle.x) {
				this.x = this._moveRectagle.x;
				this.changeState();
			}
			if (this.y < this._moveRectagle.y) {
				this.y = this._moveRectagle.y;
				this.changeState();
			}
			if (this.x > this._moveRectagle.x + this._moveRectagle.width) {
				this.x = this._moveRectagle.x + this._moveRectagle.width;
				this.changeState();
			}
			if (this.y > this._moveRectagle.y + this._moveRectagle.height) {
				this.y = this._moveRectagle.y + this._moveRectagle.height;
				this.changeState();
			}
		}
	}
}
