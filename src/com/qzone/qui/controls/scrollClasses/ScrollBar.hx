package com.qzone.qui.controls.scrollClasses;

import com.qzone.qui.controls.UIComponent;
import com.qzone.qui.core.Direction;
import com.qzone.qui.events.ScrollEvent;
import com.qzone.qui.makers.ButtonMaker;
import com.qzone.qui.styles.Style;
import com.qzone.qui.utils.FrameTimer;
import openfl.display.InteractiveObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import shim.As3;

/**
 * com.qzone.qui.controls.scrollClasses.ScrollBar —— ScrollBar.as 逐句对应
 * （issue #93，原 #9 签名面 stub 充真身）。滚动条控件：方向参数化属性名
 * （lenProp/posProp/stagePosProp/selfLenProp 四键——竖条 height/y/stageY/
 * _height、横条 width/x/stageX/_width），轨道点击跳滑块（thumbClick 的
 * if/else 双支**同体赋值**原文 quirks 逐字）、箭头按住连发（FrameTimer
 * repeatDelay 首延时→arrowOnTimer 内改 delay=repeatInterval 连发节奏）、
 * thumb 拖拽走 startDrag(_bounds 轨道矩形) + 50ms 内 delayCall 渲染帧
 * 节流 scrollChange；scrollChange 的力写门（_force）与位置换算
 * floor(percent*(max-pageSize))、负值钳零 + ScrollEvent.SCROLL 派发。
 * legacy/decompiled/Master2_v_142/scripts/com/qzone/qui/controls/
 * scrollClasses/ScrollBar.as。
 *
 * PORT-NOTE（按名属性读写）：`thumb[this.posProp]`/`this[this.selfLenProp]`
 * 等运行时属性名索引 → Reflect.getProperty/setProperty（js 上裸 dyn 写
 * 只落影子字段、typed 读回 0——ScrollThumb:14 同款先例）。selfLenProp
 * 索引的是 UIComponent 私有存储位 `_width`/`_height`（物理字段，与
 * AS3 直读存储同语义——width/height getter 本就只读存储位）。
 * PORT-NOTE（Class 实例化）：`new this.trackSkin()` → Type.createInstance
 * （ScrollThumb.setSkin 同款先例）。
 * PORT-NOTE（int 窄化）：thumbPosition/scrollPosition 是 int 访问器——
 * Number 换算结果写 int 隐式截断 → As3.intOf（cpp 无隐式窄化）。
 */
@:keep
class ScrollBar extends UIComponent {
	// ScrollBar.as:20-80
	public static var updateAfterEvent:Bool;
	public var lineScrollSize:Int = 1;
	private var downArrow:Sprite;
	private var _position:Float = 1;
	public var thumbIconSkin:Class<Dynamic>;
	public var repeatInterval:Int = 40;
	public var scrollMode:String = "pixel";
	private var _maxScrollPosition:Float = 1;
	private var stepArrow:InteractiveObject;
	private var _pageSize:Float = 1;
	private var lenProp:String;
	private var _direction:String;
	public var downArrowSkin:Class<Dynamic>;
	public var repeatDelay:Int = 500;
	private var scrolled:Bool;
	private var upArrow:Sprite;
	private var changed:Bool;
	private var _scrollPercent:Float;
	private var _scrollPosition:Float = 0;
	private var selfLenProp:String;
	private var track:Sprite;
	public var upArrowSkin:Class<Dynamic>;
	private var _bounds:Rectangle = new Rectangle();
	private var thumb:ScrollThumb;
	private var stepTimer:FrameTimer;
	public var pageScrollSize:Float = 5;
	private var posProp:String;
	public var trackSkin:Class<Dynamic>;
	private var _force:Bool;
	public var thumbSkin:Class<Dynamic>;
	private var stagePosProp:String;

	// ScrollBar.as:82-85
	public function new() {
		super();
	}

	// ScrollBar.as:87-100（setSize——thumb 在零点时按上箭头顶格摆
	// （lenProp-1）；已入树（_added）才把轨道拉满全长、下箭头贴尾；
	// 尾 contentChange）
	private override function setSize():Void {
		if (As3.floatOf(Reflect.getProperty(this.thumb, this.posProp)) == 0) {
			Reflect.setProperty(this._bounds, this.posProp, As3.floatOf(Reflect.getProperty(this.upArrow, this.lenProp)) - 1);
			Reflect.setProperty(this.thumb, this.posProp, Reflect.getProperty(this._bounds, this.posProp));
		}
		if (this._added) {
			Reflect.setProperty(this.track, this.lenProp, Reflect.getProperty(this, this.selfLenProp));
			Reflect.setProperty(this.downArrow, this.posProp, As3.floatOf(Reflect.getProperty(this, this.selfLenProp)) - As3.floatOf(Reflect.getProperty(this.downArrow, this.lenProp)));
		}
		this.contentChange();
	}

	// ScrollBar.as:102-116（setSkin——四皮肤符号实例化入树：track 底、
	// 双箭头 ButtonMaker 包裹 useHandCursor false、thumb 压轴）
	private override function setSkin():Void {
		this.track = cast Type.createInstance(this.trackSkin, []);
		this.addChild(this.track);
		this.upArrow = cast Type.createInstance(this.upArrowSkin, []);
		ButtonMaker.addTarget(this.upArrow);
		this.upArrow.useHandCursor = false;
		this.addChild(this.upArrow);
		this.downArrow = cast Type.createInstance(this.downArrowSkin, []);
		ButtonMaker.addTarget(this.downArrow);
		this.downArrow.useHandCursor = false;
		this.addChild(this.downArrow);
		this.thumb = new ScrollThumb(this, this.thumbSkin, this.thumbIconSkin, this._direction);
		this.addChild(this.thumb);
	}

	// ScrollBar.as:118-129（contentChange——setThumbSize 后按
	// maxScrollPosition<=pageSize 反 enabled——内容不足一屏即禁用整控）
	private function contentChange():Void {
		this.setThumbSize();
		if (this._maxScrollPosition <= this._pageSize) {
			enabled = false;
		} else {
			enabled = true;
		}
	}

	// ScrollBar.as:131-139
	private function addEvent():Void {
		this.track.addEventListener(MouseEvent.CLICK, this.thumbClick);
		this.thumb.addEventListener(MouseEvent.MOUSE_DOWN, this.thumbMouseDown);
		this.upArrow.addEventListener(MouseEvent.MOUSE_DOWN, this.arrowMouseDown);
		this.upArrow.addEventListener(MouseEvent.CLICK, this.arrowClick);
		this.downArrow.addEventListener(MouseEvent.MOUSE_DOWN, this.arrowMouseDown);
		this.downArrow.addEventListener(MouseEvent.CLICK, this.arrowClick);
	}

	// ScrollBar.as:141-162（changeNumber——LINE 模式步长 =
	// lineScrollSize * ceil(轨道长/(max-pageSize))，pixel 模式恒
	// pageScrollSize；上减下加）
	private function changeNumber(param1:InteractiveObject):Void {
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		if (this.scrollMode == ScrollBarMode.LINE) {
			_loc3_ = Math.ceil(As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp)) / (this.maxScrollPosition - this.pageSize));
			_loc2_ = this.lineScrollSize * _loc3_;
		} else {
			_loc2_ = As3.intOf(this.pageScrollSize);
		}
		if (param1 == this.upArrow) {
			this.thumbPosition = this.thumbPosition - _loc2_;
		} else if (param1 == this.downArrow) {
			this.thumbPosition = this.thumbPosition + _loc2_;
		}
	}

	// ScrollBar.as:164-167
	public var maxScrollPosition(get, set):Float;

	private function get_maxScrollPosition():Float {
		return this._maxScrollPosition;
	}

	// ScrollBar.as:169-185（setEnabled——禁用摘监听 + 双 mouse 关 +
	// 灰滤镜；启用反之——滤镜两档都是 Style 通道）
	private override function setEnabled():Void {
		if (false == this._enabled) {
			this.removeEvent();
			this.mouseEnabled = false;
			this.mouseChildren = false;
			// filters 是 Array<BitmapFilter>，Style 滤镜表是 Array<Dynamic>——
			// 赋值点 cast 免验通道（#92 BBScene 同款先例，数组声明类型不改）
			this.filters = cast Style.getDisableFilter();
		} else {
			this.addEvent();
			this.mouseEnabled = true;
			this.mouseChildren = true;
			this.filters = cast Style.getRollOutFilter();
		}
	}

	// ScrollBar.as:187-190/:246-261（thumbPosition——int 存取：读按名取
	// thumb 坐标（截断窄化 intOf）；写三段钳界（界内原值、越界钳到
	// bounds 对应端）后 delayCall(scrollChange) 渲染帧再结算）
	public var thumbPosition(get, set):Int;

	private function get_thumbPosition():Int {
		return As3.intOf(Reflect.getProperty(this.thumb, this.posProp));
	}

	private function set_thumbPosition(param1:Int):Int {
		if (param1 > As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp)) + As3.floatOf(Reflect.getProperty(this._bounds, this.posProp))) {
			Reflect.setProperty(this.thumb, this.posProp, As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp)) + As3.floatOf(Reflect.getProperty(this._bounds, this.posProp)));
		} else if (param1 < As3.floatOf(Reflect.getProperty(this._bounds, this.posProp))) {
			Reflect.setProperty(this.thumb, this.posProp, Reflect.getProperty(this._bounds, this.posProp));
		} else {
			Reflect.setProperty(this.thumb, this.posProp, param1);
		}
		delayCall(this.scrollChange);
		return param1;
	}

	// ScrollBar.as:192-204（arrowMouseUp——target 上自摘双监听，停连发
	// 表清引用）
	private function arrowMouseUp(param1:Event):Void {
		var _loc2_:InteractiveObject = cast(param1.target, InteractiveObject);
		_loc2_.removeEventListener(MouseEvent.MOUSE_UP, this.arrowMouseUp);
		_loc2_.removeEventListener(MouseEvent.ROLL_OUT, this.arrowMouseUp);
		if (this.stepTimer != null) {
			this.stepTimer.stop();
			this.stepTimer.removeEventListener(TimerEvent.TIMER, this.arrowOnTimer);
			this.stepTimer = null;
			this.stepArrow = null;
		}
	}

	// ScrollBar.as:206-214（thumbMouseDown——stage 级双监听 +
	// startDrag(false,_bounds) 矩形约束拖拽）
	private function thumbMouseDown(param1:Event):Void {
		if (this.stage != null) {
			this.stage.addEventListener(MouseEvent.MOUSE_UP, this.thumbMouseUp);
			this.stage.addEventListener(MouseEvent.MOUSE_MOVE, this.thumbMouseMove);
			this.thumb.startDrag(false, this._bounds);
		}
	}

	// ScrollBar.as:216-219
	public var pageSize(get, set):Float;

	private function get_pageSize():Float {
		return this._pageSize;
	}

	// ScrollBar.as:221-225
	private function arrowClick(param1:Event):Void {
		var _loc2_:InteractiveObject = cast(param1.target, InteractiveObject);
		this.changeNumber(_loc2_);
	}

	// ScrollBar.as:227-244（init——方向键名四件套（注意横条分支的赋值
	// 顺序 selfLenProp 先于 stagePosProp，与竖条相反——原文逐字）后
	// super.init 触发 setSkin/setSize/setEnabled 链）
	private override function init():Void {
		if (this.direction == Direction.VERTICAL) {
			this.lenProp = "height";
			this.posProp = "y";
			this.stagePosProp = "stageY";
			this.selfLenProp = "_height";
		} else if (this.direction == Direction.HORIZONTAL) {
			this.lenProp = "width";
			this.posProp = "x";
			this.selfLenProp = "_width";
			this.stagePosProp = "stageX";
		}
		super.init();
	}

	// ScrollBar.as:263-267
	private function set_maxScrollPosition(param1:Float):Float {
		this._maxScrollPosition = param1;
		delayCall(this.contentChange);
		return param1;
	}

	// ScrollBar.as:269-301（setThumbSize——页占比 ≥1 或 NaN 藏滑块
	// （**_loc4_ 仍是 0**——thumb.setThumbSize(0) 落尾不变，原文死量
	// 语义逐字）；否则轨道可用长 = 全长-双箭头长，滑块长 =
	// max(floor(占比*可用长),ScrollBarMinSize)、bounds 长 = 可用长-滑块长+2；
	// 滑块位按 scrollPosition 占比回推 ceil 后钳上界）
	private function setThumbSize():Void {
		var _loc3_:Int = 0;
		var _loc4_:Int = 0;
		var _loc1_:Float = this._pageSize / this._maxScrollPosition;
		if (_loc1_ >= 1 || Math.isNaN(_loc1_)) {
			if (this.thumb != null) {
				this.thumb.visible = false;
			}
		} else {
			_loc3_ = As3.intOf(As3.floatOf(Reflect.getProperty(this, this.selfLenProp)) - As3.floatOf(Reflect.getProperty(this.upArrow, this.lenProp)) - As3.floatOf(Reflect.getProperty(this.downArrow, this.lenProp)));
			_loc4_ = As3.intOf(Math.max(Math.floor(_loc3_ * _loc1_), Style.ScrollBarMinSize));
			Reflect.setProperty(this._bounds, this.lenProp, _loc3_ - _loc4_ + 2);
			if (this.thumb != null) {
				this.thumb.visible = true;
			}
		}
		var _loc2_:Float = Math.ceil(this._scrollPosition / (this._maxScrollPosition - this._pageSize) * As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp))) + As3.floatOf(Reflect.getProperty(this._bounds, this.posProp));
		if (_loc2_ > As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp)) + As3.floatOf(Reflect.getProperty(this._bounds, this.posProp))) {
			_loc2_ = As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp)) + As3.floatOf(Reflect.getProperty(this._bounds, this.posProp));
		}
		if (this.thumb != null) {
			Reflect.setProperty(this.thumb, this.posProp, _loc2_);
		}
		this.thumb.setThumbSize(_loc4_);
	}

	// ScrollBar.as:303-309/:311-314（scrollPosition——int 存取（AS3
	// int 字段隐式窄化 → intOf）；写路径**同步直连** contentChange/
	// scrollChange（不走 delayCall）+ 置 _force）
	public var scrollPosition(get, set):Int;

	private function set_scrollPosition(param1:Int):Int {
		this._scrollPosition = param1;
		this._force = true;
		this.contentChange();
		this.scrollChange();
		return param1;
	}

	private function get_scrollPosition():Int {
		return As3.intOf(this._scrollPosition);
	}

	// ScrollBar.as:316-320
	private function set_pageSize(param1:Float):Float {
		this._pageSize = param1;
		delayCall(this.contentChange);
		return param1;
	}

	// ScrollBar.as:322-334（thumbClick——全局坐标换算回条内位置减半个
	// 滑块长；**if/else 双支同体**（_loc3_ 无论比 thumbPosition 大小都
	// 赋给它——原文死分支 quirks 逐字），效果即跳指点击位）
	private function thumbClick(param1:MouseEvent):Void {
		var _loc2_:Point = this.localToGlobal(new Point(this.x, this.y));
		var _loc3_:Int = As3.intOf(As3.floatOf(Reflect.getProperty(param1, this.stagePosProp)) - As3.floatOf(Reflect.getProperty(_loc2_, this.posProp)) - As3.floatOf(Reflect.getProperty(this.thumb, this.lenProp)) / 2);
		if (_loc3_ < this.thumbPosition) {
			this.thumbPosition = _loc3_;
		} else {
			this.thumbPosition = _loc3_;
		}
	}

	// ScrollBar.as:336-343（setScrollProperties——三参直写存储 +
	// _force + 同步 contentChange——注意**不派 scrollChange**（与
	// scrollPosition setter 不同，原文如此））
	public function setScrollProperties(param1:Float, param2:Float, param3:Float):Void {
		this._maxScrollPosition = param3;
		this._pageSize = param1;
		this._scrollPosition = param2;
		this._force = true;
		this.contentChange();
	}

	// ScrollBar.as:345-365（scrollChange——滑块占比反推滚动位：
	// (thumb.pos-bounds.pos)/bounds.len → floor(percent*(max-pageSize))；
	// NaN 占比整支跳过；力写或占比变了才结算——位置变了才钳负/写
	// _position/派 SCROLL/回写 _scrollPosition；尾 _force 复位在
	// 外层内（占比没变力写也清——原文门序逐字））
	private function scrollChange():Void {
		var _loc2_:Float = Math.NaN;
		var _loc1_:Float = (As3.floatOf(Reflect.getProperty(this.thumb, this.posProp)) - As3.floatOf(Reflect.getProperty(this._bounds, this.posProp))) / As3.floatOf(Reflect.getProperty(this._bounds, this.lenProp));
		if (Math.isNaN(_loc1_) == false && (this._force || _loc1_ != this._scrollPercent)) {
			this._scrollPercent = _loc1_;
			_loc2_ = Math.floor(this._scrollPercent * (this._maxScrollPosition - this._pageSize));
			if (this._force || this._position != _loc2_) {
				if (_loc2_ < 0) {
					_loc2_ = 0;
				}
				this._position = _loc2_;
				this.dispatchEvent(new ScrollEvent(ScrollEvent.SCROLL, null, _loc2_, this._direction));
				this._scrollPosition = this._position;
			}
			this._force = false;
		}
	}

	// ScrollBar.as:367-381（arrowMouseDown——target 挂 MOUSE_UP/ROLL_OUT
	// 双自摘监听；stepTimer 懒建（FrameTimer.init(this) 一次性引导 +
	// repeatDelay 首延时）；stop 后 start 重置节奏）
	private function arrowMouseDown(param1:Event):Void {
		var _loc2_:InteractiveObject = cast(param1.target, InteractiveObject);
		_loc2_.addEventListener(MouseEvent.MOUSE_UP, this.arrowMouseUp);
		_loc2_.addEventListener(MouseEvent.ROLL_OUT, this.arrowMouseUp);
		if (this.stepTimer == null) {
			FrameTimer.init(this);
			this.stepTimer = new FrameTimer(this.repeatDelay);
			this.stepTimer.addEventListener(TimerEvent.TIMER, this.arrowOnTimer);
		}
		this.stepArrow = _loc2_;
		this.stepTimer.stop();
		this.stepTimer.start();
	}

	// ScrollBar.as:383-390（thumbMouseMove——每移动帧 delayCall 节流
	// scrollChange；updateAfterEvent 静态开关开则催帧）
	private function thumbMouseMove(param1:MouseEvent):Void {
		delayCall(this.scrollChange);
		if (updateAfterEvent) {
			param1.updateAfterEvent();
		}
	}

	// ScrollBar.as:392-400
	private function thumbMouseUp(param1:Event):Void {
		if (this.stage != null) {
			this.stage.removeEventListener(MouseEvent.MOUSE_UP, this.thumbMouseUp);
			this.stage.removeEventListener(MouseEvent.MOUSE_MOVE, this.thumbMouseMove);
			this.thumb.stopDrag();
		}
	}

	// ScrollBar.as:402-406（arrowOnTimer——连发 tick：changeNumber 步进 +
	// **target.delay 改写为 repeatInterval**（首延时后切连发节奏；
	// target 是 FrameTimer——delay 真属性，cast 直写））
	private function arrowOnTimer(param1:Event):Void {
		this.changeNumber(this.stepArrow);
		cast(param1.target, FrameTimer).delay = this.repeatInterval;
	}

	// ScrollBar.as:408-416
	private function removeEvent():Void {
		this.track.removeEventListener(MouseEvent.CLICK, this.thumbClick);
		this.thumb.removeEventListener(MouseEvent.MOUSE_DOWN, this.thumbMouseDown);
		this.upArrow.removeEventListener(MouseEvent.MOUSE_DOWN, this.arrowMouseDown);
		this.upArrow.removeEventListener(MouseEvent.CLICK, this.arrowClick);
		this.downArrow.removeEventListener(MouseEvent.MOUSE_DOWN, this.arrowMouseDown);
		this.downArrow.removeEventListener(MouseEvent.CLICK, this.arrowClick);
	}

	// ScrollBar.as:418-421
	public var direction(get, never):String;

	private function get_direction():String {
		return this._direction;
	}
}
