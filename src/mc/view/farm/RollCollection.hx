package mc.view.farm;

import mc.control.Command;
import mc.model.MData;
import mc.view.farm.land.FarmOperateFloating;
import mc.view.main.cursor.Cursor;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Rectangle;
import shim.As3;

/**
 * mc.view.farm.RollCollection —— RollCollection.as 逐句对应（issue #92
 * implement 充真身）。滚动容器：width/height 覆写为私有存储（初值
 * 100/100、maxWidth/maxHeight 10000）、onMouseMove 的拖拽钳制
 * （buttonDown && !useDrag 闸 + 内容实尺 ≤ max 分量的 left/top 边界
 * 钳 + reRoll 回写 scrollRect）、onMouseDown 的 CursorTool type==9
 * 放养链（窝棚满员文案）与 addPackAnimal 发帖。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/RollCollection.as。
 *
 * PORT-NOTE(Float 遮蔽)：mc.view.main.floating.Float 与根包 Float
 * 同名——不 import，调用点全限定（MPScene/BBScene 同款先例）。
 * PORT-NOTE(动态键访问，:76-106)：`cursorArgument["type"]`/
 * `cursorArgument["tId"]`/`host["house1"]`/`host["animal1"]` 等字符串
 * 键动态读走 Reflect.field；`Number(...)` 强转走 As3.floatOf、int 直
 * 接量比较按原文不化（eval 的 Dynamic null 直算抛 Invalid
 * operation，原版 AVM2 得 NaN/0）。`animal1 + 1` 的松散数值加走
 * As3.floatOf 显数值化。
 * PORT-NOTE(width/height 覆写，:58-61/:135-148)：原版覆写 width/
 * height 为私有存储——覆写后滚动窗口不再随子件尺寸自动涨（原版
 * 语义照抄，scrollRect 尺寸由外部 set 驱动）。
 * PORT-NOTE(quirks：棚满员文案 stray 引号，:94)：原文案是
 * 「您的棚已经住满哦！”」——感叹号后多一个全角右引号（与上一条
 * 窝文案不对称），原版 quirks 逐字照抄不洗。
 */
@:keep
class RollCollection extends Sprite {
	// RollCollection.as:16-36
	private var farmData:Dynamic;
	private var downLeft:Float = 0;
	private var _height:Float = 100;
	private var downTop:Float = 0;
	private var _top:Float = 0;
	private var _maxWidth:Float = 10000;
	private var _width:Float = 100;
	private var _maxHeight:Float = 10000;
	private var _left:Float = 0;
	private var downX:Float = 0;
	private var downY:Float = 0;

	// RollCollection.as:38-45
	public function new() {
		super();
		this.reRoll();
		addEventListener(MouseEvent.MOUSE_DOWN, this.onMouseDown);
		addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
	}

	// RollCollection.as:47-51（onMouseUp——摘 move/up 监听）
	private function onMouseUp(param1:MouseEvent):Void {
		removeEventListener(MouseEvent.MOUSE_MOVE, this.onMouseMove);
		stage.removeEventListener(MouseEvent.MOUSE_UP, this.onMouseUp);
	}

	// RollCollection.as:53-56
	public var maxWidth(get, set):Float;

	private function set_maxWidth(param1:Float):Float {
		this._maxWidth = param1;
		return param1;
	}

	// RollCollection.as:58-61（width getter——覆写读私有存储）
	private override function get_width():Float {
		return this._width;
	}

	// RollCollection.as:63-108（onMouseDown——拖拽起记 + CursorTool
	// type==9 放养满员文案链 + addPackAnimal 发帖）
	private function onMouseDown(param1:MouseEvent):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:String = null;
		var _loc4_:Dynamic = null;
		var _loc5_:Dynamic = null;
		var _loc6_:Float = Math.NaN;
		addEventListener(MouseEvent.MOUSE_MOVE, this.onMouseMove);
		stage.addEventListener(MouseEvent.MOUSE_UP, this.onMouseUp, false, 0, true);
		this.downX = param1.stageX;
		this.downY = param1.stageY;
		this.downLeft = this.left;
		this.downTop = this.top;
		if (Cursor.name == "CursorTool" && Reflect.field(Cursor.cursorArgument, "type") == 9) {
			_loc2_ = Cursor.cursorArgument;
			_loc4_ = MData.getInstance().mainData;
			_loc5_ = _loc4_.host;
			if (GetCropID.getHouse(Reflect.field(_loc2_, "tId")) == "窝") {
				_loc6_ = As3.floatOf(_loc4_.getAnimalNum(As3.floatOf(Reflect.field(_loc5_, "house1")), "窝"));
				if (As3.floatOf(Reflect.field(_loc5_, "animal1")) + 1 > _loc6_) {
					_loc3_ = "您的窝已经住满哦！";
				}
			} else {
				_loc6_ = As3.floatOf(_loc4_.getAnimalNum(As3.floatOf(Reflect.field(_loc5_, "house2")), "棚"));
				if (As3.floatOf(Reflect.field(_loc5_, "animal2")) + 1 > _loc6_) {
					_loc3_ = "您的棚已经住满哦！”";
				}
				if (Reflect.field(_loc5_, "house2") == 0) {
					_loc3_ = "对不起，您需要先盖棚。";
				}
			}
			if (As3.truthy(_loc3_)) {
				this.farmOperate(_loc3_);
				return;
			}
			Command.getInstance().mainCommand.addPackAnimal(As3.intOf(Reflect.field(Cursor.cursorArgument, "tId")), 1);
		}
	}

	// RollCollection.as:110-113（reRoll——scrollRect 回写）
	public function reRoll():Void {
		this.scrollRect = new Rectangle(this.left, this.top, this.width, this.height);
	}

	// RollCollection.as:115-118
	private function get_maxWidth():Float {
		return this._maxWidth;
	}

	// RollCollection.as:120-123
	public var left(get, set):Float;

	private function set_left(param1:Float):Float {
		this._left = param1;
		return param1;
	}

	// RollCollection.as:125-128
	public var top(get, set):Float;

	private function get_top():Float {
		return this._top;
	}

	// RollCollection.as:130-133
	public var maxHeight(get, set):Float;

	private function set_maxHeight(param1:Float):Float {
		this._maxHeight = param1;
		return param1;
	}

	// RollCollection.as:135-138（width setter——覆写写私有存储）
	private override function set_width(param1:Float):Float {
		this._width = param1;
		return param1;
	}

	// RollCollection.as:140-143
	private function get_left():Float {
		return this._left;
	}

	// RollCollection.as:145-148（height getter——覆写读私有存储）
	private override function get_height():Float {
		return this._height;
	}

	// RollCollection.as:150-153
	private function set_top(param1:Float):Float {
		this._top = param1;
		return param1;
	}

	// RollCollection.as:155-158
	private function get_maxHeight():Float {
		return this._maxHeight;
	}

	// RollCollection.as:160-163
	private function onRollOver(param1:MouseEvent):Void {
		Cursor.useSystem(false);
	}

	// RollCollection.as:165-168（height setter——覆写写私有存储）
	private override function set_height(param1:Float):Float {
		this._height = param1;
		return param1;
	}

	// RollCollection.as:170-173
	private function onRollOut(param1:MouseEvent):Void {
		Cursor.useSystem(true);
	}

	// RollCollection.as:175-185（farmOperate——2000ms 浮出窗于滚动
	// 内坐标）
	private function farmOperate(param1:String):Void {
		var _loc2_:FarmOperateFloating = null;
		_loc2_ = new FarmOperateFloating(2000);
		_loc2_.text = param1;
		var _loc3_:Float = this.mouseX - scrollRect.x;
		var _loc4_:Float = this.mouseY - scrollRect.y;
		_loc2_.x = _loc3_;
		_loc2_.y = _loc4_;
		mc.view.main.floating.Float.open(_loc2_);
	}

	// RollCollection.as:187-209（getRealitySize——子件 x+width/y+height
	// 极大值扫描）
	private function getRealitySize():Array<Dynamic> {
		var _loc4_:Float = Math.NaN;
		var _loc5_:Float = Math.NaN;
		var _loc1_:Float = 0;
		var _loc2_:Float = 0;
		var _loc3_:Int = 0;
		while (_loc3_ < numChildren) {
			_loc4_ = getChildAt(_loc3_).width + getChildAt(_loc3_).x;
			if (_loc4_ > _loc1_) {
				_loc1_ = _loc4_;
			}
			_loc5_ = getChildAt(_loc3_).height + getChildAt(_loc3_).y;
			if (_loc5_ > _loc2_) {
				_loc2_ = _loc5_;
			}
			_loc3_++;
		}
		return [_loc1_, _loc2_];
	}

	// RollCollection.as:211-242（onMouseMove——buttonDown && !useDrag
	// 闸的拖拽钳制主链；松键/拖拽态摘监听）
	private function onMouseMove(param1:MouseEvent):Void {
		var _loc2_:Float = Math.NaN;
		var _loc3_:Float = Math.NaN;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Float = Math.NaN;
		var _loc6_:Float = Math.NaN;
		if (param1.buttonDown == true && !Cursor.useDrag) {
			_loc2_ = param1.stageX - this.downX;
			_loc3_ = param1.stageY - this.downY;
			_loc4_ = this.getRealitySize();
			_loc5_ = _loc4_[0] > this._maxWidth ? this._maxWidth : As3.floatOf(_loc4_[0]);
			_loc6_ = _loc4_[1] > this._maxHeight ? this._maxHeight : As3.floatOf(_loc4_[1]);
			if (this.downLeft - _loc2_ >= 0 && this.downLeft - _loc2_ + this.width <= _loc5_) {
				this.left = this.downLeft - _loc2_;
			}
			if (this.downTop - _loc3_ >= 0 && this.downTop - _loc3_ + this.height <= _loc6_) {
				this.top = this.downTop - _loc3_;
			}
			this.reRoll();
		} else {
			removeEventListener(MouseEvent.MOUSE_MOVE, this.onMouseMove);
			stage.removeEventListener(MouseEvent.MOUSE_UP, this.onMouseUp);
		}
	}
}
