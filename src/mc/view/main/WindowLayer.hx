package mc.view.main;

import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.ModelEvent;
import mc.view.common.BaseWindow;
import mc.view.main.cursor.Cursor;
import mc.view.main.window.diy.DiyWindow;
import mc.view.main.window.profile.ProfileWindow;
import mc.view.main.window.shop.ShopWindow;
import mc.view.main.window.warehouse.WarehouseWindow;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.main.WindowLayer —— WindowLayer.as 逐句对应（issue #93）。牧场
 * 窗口层：WindowEvent.OPEN/CLOSE 总线分发（windowName 五专名
 * warehouse/shop/profile/diy/flopGift/sellCub + window 直挂 +
 * openWindowForName 注册表反射建窗），开/关窗动画走 50ms Timer 的
 * animationArray/animationArrayClose 双队列——入场 alpha/scale 从 0 涨
 * 到 1（步长 0.34/帧）、到位后 isInit 门分 init()/addAll() 首末次初始化
 * + addedToLayer；出场反向缩没后 removedFromLayer 摘出。mode 窗配
 * windowMode 全屏透明遮罩（16777215 alpha0）；回车键 stageKeyUp 逆序找
 * 顶层 BaseWindow 派 keyEnter；ROLL_OVER/OUT 切系统光标。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/WindowLayer.as。
 *
 * 切割说明（spec/deviations.json module-activities-cut）：FlopCardsGift
 * （翻牌礼窗）属 activities 切割模块，src 无该类——openflopGiftWindow
 * 走反射链：Type.resolveClass 缺位 → _flopWindow 恒 null、开窗行为整支
 * 跳过（切割语义）。模块归建时反射链自然解析到真类。
 * PORT-NOTE（动画参数对象）：aWindow/aValue/x/y/w/h 六键匿名对象走
 * Reflect.field/setField（Dynamic 字符串键下标在 cpp 上是非法通道）；
 * `_loc4_.scaleX = _loc4_.scaleY = v` 连锁赋值在 openfl get/set 上编不
 * 过 → 拆两行（lessons #8 先例）。
 * PORT-NOTE（crash 语义照抄）：closeWindow 窗未找到时 `_loc3_.x` 对
 * null 读字段——原文 AVM2 TypeError 1009 同形崩溃，不补空闸（ProfileLog
 * 先例）。
 */
@:keep
class WindowLayer extends Sprite {
	// WindowLayer.as:26-46
	private var animationArrayClose:Array<Dynamic> = [];
	private var _shopWindow:BaseWindow;
	private var _profileWindow:BaseWindow;
	private var _warehouseWindow:WarehouseWindow;
	private var _flopWindow:Dynamic;
	private var animationTimer:Timer;
	private var _diyWindow:BaseWindow;
	private var modeLayer:Sprite;
	private var animationArray:Array<Dynamic> = [];
	private var viewControl:ViewControl;
	private var windowList:Dynamic = {};

	// WindowLayer.as:48-52
	public function new() {
		super();
		addEventListener(Event.ADDED_TO_STAGE, this.addedToStage);
	}

	// WindowLayer.as:54-57
	private function onMouseOver(param1:MouseEvent):Void {
		Cursor.useSystem(true);
	}

	// WindowLayer.as:59-99（closeWindow 逐字——param1 优先，否则按
	// windowName 逆子件找；`_loc3_.x` 在 null 闸**之前**读取（未找到即
	// 崩，crash 语义照抄）；windowMode 遮罩在树则摘；动画参数对象入
	// close 队列后 removeAll）
	private function closeWindow(param1:BaseWindow, param2:String):Void {
		var _loc3_:BaseWindow = null;
		var _loc5_:Int = 0;
		if (param1 != null) {
			_loc3_ = param1;
		} else if (param2 != "") {
			_loc5_ = 0;
			while (_loc5_ < numChildren) {
				if (Std.isOfType(getChildAt(_loc5_), BaseWindow)) {
					if (cast(getChildAt(_loc5_), BaseWindow).windowName == param2) {
						_loc3_ = cast(getChildAt(_loc5_), BaseWindow);
						break;
					}
				}
				_loc5_++;
			}
		}
		var _loc4_:Dynamic = {};
		Reflect.setField(_loc4_, "aWindow", _loc3_);
		Reflect.setField(_loc4_, "aValue", 1);
		Reflect.setField(_loc4_, "x", _loc3_.x);
		Reflect.setField(_loc4_, "y", _loc3_.y);
		Reflect.setField(_loc4_, "w", _loc3_.width);
		Reflect.setField(_loc4_, "h", _loc3_.height);
		if (As3.truthy(_loc3_) && _loc3_.windowMode != null) {
			if (contains(_loc3_.windowMode)) {
				removeChild(_loc3_.windowMode);
			}
		}
		this.animationArrayClose.push(_loc4_);
		_loc3_.removeAll();
	}

	// WindowLayer.as:101-115（openDiyWindow——懒建缓存复用，初建居中）
	private function openDiyWindow():Void {
		if (this._diyWindow != null) {
			this.openWindow(this._diyWindow);
		} else {
			this._diyWindow = new DiyWindow();
			this._diyWindow.windowName = "diy";
			this._diyWindow.x = Math.floor((stage.stageWidth - this._diyWindow.width) / 2);
			this._diyWindow.y = Math.floor((stage.stageHeight - this._diyWindow.height) / 2);
			this.openWindow(this._diyWindow);
		}
	}

	// WindowLayer.as:117-128（init——50ms 动画表恒跑；OPEN/CLOSE 弱监听；
	// 键盘监听挂 stage；ROLL_OVER/OUT 挂自身）
	private function init():Void {
		this.animationTimer = new Timer(50);
		this.animationTimer.addEventListener(TimerEvent.TIMER, this.onTimer);
		this.animationTimer.start();
		this.viewControl = ViewControl.getInstance();
		this.viewControl.addEventListener(WindowEvent.OPEN, this.windowOpen, false, 0, true);
		this.viewControl.addEventListener(WindowEvent.CLOSE, this.windowClose, false, 0, true);
		stage.addEventListener(KeyboardEvent.KEY_UP, this.stageKeyUp);
		addEventListener(MouseEvent.ROLL_OVER, this.onMouseOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onMouseOut);
	}

	// WindowLayer.as:130-145（openflopGiftWindow——切割反射链：类缺位
	// （activities 切割）整支跳过；Dynamic 实例的 windowName/dataList/
	// x/y 写全走 Reflect.setField）
	private function openflopGiftWindow(param1:Dynamic):Void {
		if (this._flopWindow != null) {
			this.openWindow(cast(this._flopWindow, BaseWindow));
		} else {
			var flopClass:Class<Dynamic> = cast Type.resolveClass("mc.view.main.leftInfo.FlopGift.FlopCardsGift");
			if (flopClass == null) {
				return;
			}
			this._flopWindow = Type.createInstance(flopClass, []);
			Reflect.setField(this._flopWindow, "windowName", "flopGiftW");
			Reflect.setField(this._flopWindow, "dataList", param1);
			var fw:BaseWindow = cast(this._flopWindow, BaseWindow);
			fw.x = Math.floor((stage.stageWidth - fw.width) / 2);
			fw.y = Math.floor((stage.stageHeight - fw.height) / 2);
			this.openWindow(fw);
		}
	}

	// WindowLayer.as:147-190（openWindow 逐字——mode 窗配懒建全屏透明
	// 遮罩（beginFill(16777215,0) 舞台尺寸矩形）先入树；事件带
	// startX/startY 双非零（startX!=0 包 Boolean、startY 裸比——原文
	// 不对称逐字）则用其定位，否则舞台居中；**已在树也 addChild**
	// （原地提到顶层，无动画）；新入树 alpha 0 + 动画参数对象入 open
	// 队列；尾派 TIP_HIDE）
	private function openWindow(param1:BaseWindow, param2:Bool = false, param3:WindowEvent = null):Void {
		var _loc5_:Dynamic = null;
		if (param1.mode) {
			if (param1.windowMode == null) {
				param1.windowMode = new Sprite();
				param1.windowMode.graphics.beginFill(16777215, 0);
				param1.windowMode.graphics.drawRect(0, 0, stage.stageWidth, stage.stageHeight);
				param1.windowMode.graphics.endFill();
			}
			addChild(param1.windowMode);
		}
		if (As3.truthy(param3) && As3.truthy(param3.startX != 0) && param3.startY != 0) {
			param1.x = param3.startX;
			param1.y = param3.startY;
		} else {
			param1.x = Math.floor((stage.stageWidth - param1.width) / 2);
			param1.y = Math.floor((stage.stageHeight - param1.height) / 2);
		}
		if (contains(param1)) {
			addChild(param1);
		} else {
			param1.alpha = 0;
			addChild(param1);
			_loc5_ = {};
			Reflect.setField(_loc5_, "aWindow", param1);
			Reflect.setField(_loc5_, "aValue", 0);
			Reflect.setField(_loc5_, "x", param1.x);
			Reflect.setField(_loc5_, "y", param1.y);
			Reflect.setField(_loc5_, "w", param1.width);
			Reflect.setField(_loc5_, "h", param1.height);
			this.animationArray.push(_loc5_);
		}
		var _loc4_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc4_);
	}

	// WindowLayer.as:192-221（openWarehouse——param1 真且窗已存在时直调
	// OkForWareHouse(1)；初建支 stage null 兜底 (150,100)；param1 真且
	// 初建则挂 "OkForWareHouse" 模型事件弱监听等数据到达后再调）
	private function openWarehouse(param1:Bool = false):Void {
		if (this._warehouseWindow != null) {
			this.openWindow(this._warehouseWindow);
			if (param1) {
				this._warehouseWindow.OkForWareHouse(1);
			}
		} else {
			this._warehouseWindow = new WarehouseWindow();
			if (stage != null) {
				this._warehouseWindow.x = Math.floor((stage.stageWidth - this._warehouseWindow.width) / 2);
				this._warehouseWindow.y = Math.floor((stage.stageHeight - this._warehouseWindow.height) / 2);
			} else {
				this._warehouseWindow.x = 150;
				this._warehouseWindow.y = 100;
			}
			this.openWindow(this._warehouseWindow);
			if (param1) {
				MData.getInstance().mainData.addEventListener("OkForWareHouse", this.OkForWareHouse, false, 0, true);
			}
		}
	}

	// WindowLayer.as:223-251（openShop——data 灌入在 openWindow 之前
	// （复用支也先灌后开）；windowName "shop" 只在初建支写）
	private function openShop(param1:WindowEvent = null):Void {
		if (this._shopWindow != null) {
			if (param1 != null) {
				this._shopWindow.data = param1.windowArgument;
			}
			this.openWindow(this._shopWindow);
			return;
		}
		this._shopWindow = new ShopWindow();
		if (param1 != null) {
			this._shopWindow.data = param1.windowArgument;
		}
		if (stage != null) {
			this._shopWindow.x = Math.floor((stage.stageWidth - this._shopWindow.width) / 2);
			this._shopWindow.y = Math.floor((stage.stageHeight - this._shopWindow.height) / 2);
		} else {
			this._shopWindow.x = 150;
			this._shopWindow.y = 100;
		}
		this._shopWindow.windowName = "shop";
		this.openWindow(this._shopWindow);
	}

	// WindowLayer.as:253-257
	private function addedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.addedToStage);
		this.init();
	}

	// WindowLayer.as:259-268（getWindow——param1=="" 早返 null；
	// `_loc2_`/`_loc3_` 声明未用是原文死量逐字；`new (Class)()` →
	// Type.createInstance 反射实例化——注册表缺键时 getClass 回 null，
	// createInstance 抛错与原文 `new null()` 的 1007 同族（不补闸））
	private function getWindow(param1:String):BaseWindow {
		var _loc2_:BaseWindow = null;
		var _loc3_:WindowClassLib = null;
		if (param1 == "") {
			return null;
		}
		return cast(Type.createInstance(WindowClassLib.getClass(param1), []), BaseWindow);
	}

	// WindowLayer.as:270-273
	private function onMouseOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
	}

	// WindowLayer.as:275-309（windowOpen 分派链逐字——五专名 +
	// sellCub→openWarehouse(true) 在前，window 直挂其次，落尾
	// openWindowForName）
	private function windowOpen(param1:WindowEvent):Void {
		if (param1.windowName == "warehouse") {
			this.openWarehouse();
		} else if (param1.windowName == "shop") {
			this.openShop(param1);
		} else if (param1.windowName == "profile") {
			this.openProfile(As3.intOf(param1.windowArgument));
		} else if (param1.windowName == "diy") {
			this.openDiyWindow();
		} else if (param1.windowName == "flopGift") {
			this.openflopGiftWindow(param1.windowArgument);
		} else if (param1.windowName == "sellCub") {
			this.openWarehouse(true);
		} else if (param1.window != null) {
			this.openWindow(param1.window, false, param1);
		} else {
			this.openWindowForName(param1.windowName, param1.windowArgument);
		}
	}

	// WindowLayer.as:311-345（closeAnimation 逐字——aValue 步减 0.34/帧，
	// alpha/scale 联动、中心点缩放（x = 原 x + (w - w*aValue)/2 取整）；
	// ≤0 帧 removedFromLayer + 在树摘除、**不入留队**——队列重建保活者）
	private function closeAnimation():Void {
		var _loc3_:Dynamic = null;
		var _loc4_:BaseWindow = null;
		if (this.animationArrayClose.length == 0) {
			return;
		}
		var _loc1_:Array<Dynamic> = [];
		var _loc2_:Int = 0;
		while (_loc2_ < this.animationArrayClose.length) {
			_loc3_ = this.animationArrayClose[_loc2_];
			_loc4_ = cast(Reflect.field(_loc3_, "aWindow"), BaseWindow);
			if (As3.floatOf(Reflect.field(_loc3_, "aValue")) <= 0) {
				_loc4_.removedFromLayer();
				if (contains(_loc4_)) {
					removeChild(_loc4_);
				}
			} else {
				Reflect.setField(_loc3_, "aValue", As3.floatOf(Reflect.field(_loc3_, "aValue")) - 0.34);
				_loc4_.alpha = As3.floatOf(Reflect.field(_loc3_, "aValue"));
				_loc4_.scaleX = As3.floatOf(Reflect.field(_loc3_, "aValue"));
				_loc4_.scaleY = As3.floatOf(Reflect.field(_loc3_, "aValue"));
				_loc4_.x = Math.floor(As3.floatOf(Reflect.field(_loc3_, "x")) + (As3.floatOf(Reflect.field(_loc3_, "w")) - As3.floatOf(Reflect.field(_loc3_, "w")) * As3.floatOf(Reflect.field(_loc3_, "aValue"))) / 2);
				_loc4_.y = Math.floor(As3.floatOf(Reflect.field(_loc3_, "y")) + (As3.floatOf(Reflect.field(_loc3_, "h")) - As3.floatOf(Reflect.field(_loc3_, "h")) * As3.floatOf(Reflect.field(_loc3_, "aValue"))) / 2);
				_loc1_.push(_loc3_);
			}
			_loc2_++;
		}
		this.animationArrayClose = _loc1_;
	}

	// WindowLayer.as:347-351
	private function onTimer(param1:Event):Void {
		this.openAnimation();
		this.closeAnimation();
	}

	// WindowLayer.as:353-356
	private function windowClose(param1:WindowEvent):Void {
		this.closeWindow(param1.window, param1.windowName);
	}

	// WindowLayer.as:358-373
	private function hasWindow(param1:String):BaseWindow {
		var _loc2_:Int = 0;
		while (_loc2_ < numChildren) {
			if (Std.isOfType(getChildAt(_loc2_), BaseWindow)) {
				if (cast(getChildAt(_loc2_), BaseWindow).windowName == param1) {
					return cast(getChildAt(_loc2_), BaseWindow);
				}
			}
			_loc2_++;
		}
		return null;
	}

	// WindowLayer.as:375-418（openAnimation 逐字——aValue≥1 到位帧：
	// alpha/scale 归 1、坐标回原（不取整——原文直接赋值）、isInit 门
	// 分 init() 首次 / addAll() 复开，addedToLayer 尾；未到位步涨
	// 0.34 同 close 的中心缩放公式）
	private function openAnimation():Void {
		var _loc3_:Dynamic = null;
		var _loc4_:BaseWindow = null;
		if (this.animationArray.length == 0) {
			return;
		}
		var _loc1_:Array<Dynamic> = [];
		var _loc2_:Int = 0;
		while (_loc2_ < this.animationArray.length) {
			_loc3_ = this.animationArray[_loc2_];
			_loc4_ = cast(Reflect.field(_loc3_, "aWindow"), BaseWindow);
			if (As3.floatOf(Reflect.field(_loc3_, "aValue")) >= 1) {
				_loc4_.alpha = 1;
				_loc4_.scaleX = 1;
				_loc4_.scaleY = 1;
				_loc4_.x = As3.floatOf(Reflect.field(_loc3_, "x"));
				_loc4_.y = As3.floatOf(Reflect.field(_loc3_, "y"));
				if (_loc4_.isInit == false) {
					_loc4_.isInit = true;
					_loc4_.init();
				} else {
					_loc4_.addAll();
				}
				_loc4_.addedToLayer();
			} else {
				Reflect.setField(_loc3_, "aValue", As3.floatOf(Reflect.field(_loc3_, "aValue")) + 0.34);
				_loc4_.alpha = As3.floatOf(Reflect.field(_loc3_, "aValue"));
				_loc4_.scaleX = As3.floatOf(Reflect.field(_loc3_, "aValue"));
				_loc4_.scaleY = As3.floatOf(Reflect.field(_loc3_, "aValue"));
				_loc4_.x = Math.floor(As3.floatOf(Reflect.field(_loc3_, "x")) + (As3.floatOf(Reflect.field(_loc3_, "w")) - As3.floatOf(Reflect.field(_loc3_, "w")) * As3.floatOf(Reflect.field(_loc3_, "aValue"))) / 2);
				_loc4_.y = Math.floor(As3.floatOf(Reflect.field(_loc3_, "y")) + (As3.floatOf(Reflect.field(_loc3_, "h")) - As3.floatOf(Reflect.field(_loc3_, "h")) * As3.floatOf(Reflect.field(_loc3_, "aValue"))) / 2);
				_loc1_.push(_loc3_);
			}
			_loc2_++;
		}
		this.animationArray = _loc1_;
	}

	// WindowLayer.as:420-423
	private function OkForWareHouse(param1:ModelEvent):Void {
		this._warehouseWindow.OkForWareHouse(1);
	}

	// WindowLayer.as:425-439（openWindowForName——hasWindow 命中复用并
	// openWindow(_,true) 直挂（无动画——contains 支）；未命中反射建窗
	// + data 灌入再开；**getWindow null 时 `_loc3_.data` 崩溃语义照抄**）
	private function openWindowForName(param1:String, param2:Dynamic):Void {
		var _loc3_:BaseWindow = this.hasWindow(param1);
		if (_loc3_ == null) {
			_loc3_ = this.getWindow(param1);
			_loc3_.data = param2;
			this.openWindow(_loc3_);
		} else {
			_loc3_.data = param2;
			this.openWindow(_loc3_, true);
		}
	}

	// WindowLayer.as:441-457（stageKeyUp——回车逆序扫子件找首个
	// BaseWindow 派 keyEnter）
	private function stageKeyUp(param1:KeyboardEvent):Void {
		var _loc2_:Int = 0;
		if (param1.keyCode == 13) {
			_loc2_ = numChildren - 1;
			while (_loc2_ >= 0) {
				if (Std.isOfType(getChildAt(_loc2_), BaseWindow)) {
					cast(getChildAt(_loc2_), BaseWindow).keyEnter();
					break;
				}
				_loc2_--;
			}
		}
	}

	// WindowLayer.as:459-474（openProfile——selected 设在 openWindow 之前
	// （两支皆然）；类型窄转 ProfileWindow 取 selected 访问器）
	private function openProfile(param1:Int):Void {
		if (this._profileWindow != null) {
			cast(this._profileWindow, ProfileWindow).selected = param1;
			this.openWindow(this._profileWindow);
		} else {
			this._profileWindow = new ProfileWindow();
			this._profileWindow.x = Math.floor((stage.stageWidth - this._profileWindow.width) / 2);
			this._profileWindow.y = Math.floor((stage.stageHeight - this._profileWindow.height) / 2);
			cast(this._profileWindow, ProfileWindow).selected = param1;
			this.openWindow(this._profileWindow);
		}
	}
}
