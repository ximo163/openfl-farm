package mc.view.farm;

import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.land.FarmOperateFloating;
import mc.view.main.cursor.Cursor;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.GlowFilter;
import shim.As3;
import shim.ClipProps;

/**
 * mc.view.farm.BBScene —— BBScene.as 逐句对应（issue #92 implement
 * 充真身）。便便场景：clearbb 的 Cursor_ClearBB 闸 + clearBB(index)
 * 发帖 + mouseEnabled 摘取与 stageX/stageY 暂存；clearBBPos 的
 * clearBBPos 命中件播动画摘监听（totalBB 时 num 清零）；onError 的
 * 全件 mouseEnabled 回置；farmOperate 的 bb 型浮出窗（点击位）；
 * setCount 的随机散点铺便便（x 300+random*420、y 380+random*200）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/BBScene.as。
 *
 * PORT-NOTE(Float 遮蔽)：mc.view.main.floating.Float 与根包 Float
 * 同名——不 import，调用点全限定（MPScene 同款先例）。
 * PORT-NOTE(index/num 动态属性)：原版在 BB 素材剪辑上随手挂
 * index/num 动态属性——侧表 shim.ClipProps 读写同通道（素材剪辑
 * 动态属性条，CLAUDE.md 翻译规则）。
 * PORT-NOTE(动态键访问，:131-132)：`farmOperate["text"]`/
 * `farmOperate["type"]`/`bbData["num"]` 字符串键动态读走
 * Reflect.field；`Number(...)` 强转走 As3.floatOf（eval 的 Dynamic
 * null 直算抛 Invalid operation，原版 AVM2 得 NaN）。
 */
@:keep
class BBScene extends Sprite {
	// BBScene.as:22-32
	private var farmData:FarmData;
	private var mainData:MainData;
	private var rollOverFilter:Array<Dynamic>;
	private var _mx:Float = 0;
	private var _my:Float = 0;
	private var mouseE:MouseEvent;

	// BBScene.as:34-45
	public function new() {
		super();
		this.farmData = MData.getInstance().farmData;
		this.mainData = MData.getInstance().mainData;
		this.farmData.addEventListener(FarmData.BB_DATA_CHANGE, this.setCount, false, 0, true);
		this.farmData.addEventListener(FarmData.FARM_OPERATE, this.farmOperate, false, 0, true);
		this.farmData.addEventListener(FarmData.CLEAR_BB, this.clearBBPos);
		ViewControl.getInstance().addEventListener("clearBBError", this.onError);
		ViewControl.getInstance().addEventListener("clearAllBB", this.clear);
		this.creatRollOverFilter();
	}

	// BBScene.as:47-55（onMouseOut——Cursor_Donate 摘手直接返回）
	private function onMouseOut(param1:MouseEvent):Void {
		if (Cursor.name == "Cursor_Donate") {
			return;
		}
		var _loc2_:MovieClip = cast(param1.currentTarget, MovieClip);
		_loc2_.filters = [];
	}

	// BBScene.as:57-69（clearbb——Cursor_ClearBB 闸 + clearBB 发帖 +
	// stageX/stageY 暂存）
	private function clearbb(param1:MouseEvent):Void {
		var _loc2_:MovieClip = null;
		if (Cursor.name == "Cursor_ClearBB") {
			_loc2_ = cast(param1.currentTarget, MovieClip);
			_loc2_.mouseEnabled = false;
			Command.getInstance().farmCommand.clearBB(ClipProps.get(_loc2_, "index"));
			this.mouseE = param1;
			this._mx = param1.stageX;
			this._my = param1.stageY;
		}
	}

	// BBScene.as:71-93（clearBBPos——index 命中件播动画摘监听；
	// totalBB 时 num 清零）
	private function clearBBPos(param1:Event):Void {
		var _loc3_:MovieClip = null;
		var _loc2_:Int = 0;
		while (_loc2_ < this.numChildren) {
			_loc3_ = cast(this.getChildAt(_loc2_), MovieClip);
			if (ClipProps.get(_loc3_, "index") == this.farmData.clearBBPos) {
				if (FarmData.totalBB) {
					ClipProps.set(_loc3_, "num", 0);
				}
				_loc3_.play();
				_loc3_.filters = cast this.rollOverFilter;
				_loc3_.removeEventListener(MouseEvent.ROLL_OVER, this.onMouseOver);
				_loc3_.removeEventListener(MouseEvent.ROLL_OUT, this.onMouseOut);
				_loc3_.removeEventListener(MouseEvent.CLICK, this.clearbb);
				return;
			}
			_loc2_++;
		}
	}

	// BBScene.as:95-103（onError——全件 mouseEnabled 回置）
	private function onError(param1:Event):Void {
		var _loc2_:Int = 0;
		while (_loc2_ < this.numChildren) {
			(cast(this.getChildAt(_loc2_), MovieClip)).mouseEnabled = true;
			_loc2_++;
		}
	}

	// BBScene.as:105-113（creatRollOverFilter——1.1 亮度矩阵 +
	// GlowFilter(13434624,1,10,10)）
	private function creatRollOverFilter():Void {
		var _loc1_:Array<Dynamic> = new Array<Dynamic>();
		_loc1_ = _loc1_.concat([1.1, 0, 0, 0, 0]);
		_loc1_ = _loc1_.concat([0, 1.1, 0, 0, 0]);
		_loc1_ = _loc1_.concat([0, 0, 1.1, 0, 0]);
		_loc1_ = _loc1_.concat([0, 0, 0, 1, 0]);
		this.rollOverFilter = [new GlowFilter(13434624, 1, 10, 10), new ColorMatrixFilter(cast _loc1_)];
	}

	// BBScene.as:115-126（clear——全件摘监听移除）
	private function clear(param1:Event = null):Void {
		var _loc2_:MovieClip = null;
		while (this.numChildren > 0) {
			_loc2_ = cast(this.getChildAt(0), MovieClip);
			_loc2_.removeEventListener(MouseEvent.ROLL_OVER, this.onMouseOver);
			_loc2_.removeEventListener(MouseEvent.ROLL_OUT, this.onMouseOut);
			_loc2_.removeEventListener(MouseEvent.CLICK, this.clearbb);
			removeChild(_loc2_);
		}
	}

	// BBScene.as:128-140（farmOperate——mouseE 在且 type 为 bb 时点击
	// 位开浮出窗；mouseE 清空）
	private function farmOperate(param1:Event):Void {
		var _loc2_:FarmOperateFloating = new FarmOperateFloating();
		_loc2_.text = Reflect.field(this.farmData.farmOperate, "text");
		var _loc3_:String = Reflect.field(this.farmData.farmOperate, "type");
		if (As3.truthy(this.mouseE) && _loc3_ == "bb") {
			_loc2_.x = this._mx;
			_loc2_.y = this._my;
			mc.view.main.floating.Float.open(_loc2_);
			this.mouseE = null;
		}
	}

	// BBScene.as:142-150（onMouseOver——Cursor_Donate 摘手直接返回）
	private function onMouseOver(param1:MouseEvent):Void {
		if (Cursor.name == "Cursor_Donate") {
			return;
		}
		var _loc2_:MovieClip = cast(param1.currentTarget, MovieClip);
		_loc2_.filters = cast this.rollOverFilter;
	}

	// BBScene.as:152-176（setCount——清空重铺：BB 素材剪辑随机散点，
	// index 挂动态属性（ClipProps），mouseChildren false）
	private function setCount(param1:Event):Void {
		var _loc4_:Float = Math.NaN;
		var _loc5_:Float = Math.NaN;
		var _loc6_:MovieClip = null;
		this.clear();
		var _loc2_:Float = As3.floatOf(Reflect.field(this.farmData.bbData, "num"));
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_) {
			_loc4_ = 300 + Math.random() * 420;
			_loc5_ = 380 + Math.random() * 200;
			_loc6_ = cast(MaterialLib.getInstance().getMaterial("BB"), MovieClip);
			ClipProps.set(_loc6_, "index", _loc3_);
			_loc6_.x = _loc4_;
			_loc6_.y = _loc5_;
			addChild(_loc6_);
			_loc6_.mouseEnabled = true;
			_loc6_.addEventListener(MouseEvent.CLICK, this.clearbb);
			_loc6_.addEventListener(MouseEvent.ROLL_OVER, this.onMouseOver);
			_loc6_.addEventListener(MouseEvent.ROLL_OUT, this.onMouseOut);
			_loc6_.mouseChildren = false;
			_loc3_++;
		}
	}
}
