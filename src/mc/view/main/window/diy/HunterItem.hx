package mc.view.main.window.diy;

import com.minutes.ui.collections.LipiListChild;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import mc.view.farm.GetCropID;
import openfl.display.Loader;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import shim.As3;

/**
 * mc.view.main.window.diy.HunterItem —— HunterItem.as 逐句对应（issue #90
 * implement 充真身）。看守员条目瓦件：set data 重建 picLoader 载 GetCropID
 * .getHunterPicUrl(itemId) + used 写 data["status"]；used setter **无
 * DiyData.currentDiy 闸**（与 DiyItem 差异——看守员单段直显）——true 挂
 * DiyUsedIcon2（图标名与 DiyItem 的 DiyUsedIcon 不同）、false 且 contains
 * 时 removeChild；onOver tip 拼 itemName+expireTime()；expireTime 读
 * data.expireTime 在时 "\n到期时间：X年X月X日"（**月日无 doubleString
 * 补零**）否则空串。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/HunterItem.as。
 *
 * PORT-NOTE（素材消费 eval 降级）：getMaterial("DiyUsedIcon2") 在 eval
 * 无库返 null——`addChild(null)` 撞 Error #2007 属 eval 独有（生产素材
 * 恒在）。素材消费点加 null 闸（lessons #88「素材+stage 假定链」条：
 * 生产路径逐字不变）。
 * PORT-NOTE（Loader.load eval 降级）：openfl 9.5.2 load() 首行读
 * Lib.current.loaderInfo.url，eval 无应用实例裸崩——无 stage/loaderInfo
 * 时跳过 load 调用（生产路径逐字）；图片加载是纯视觉面，归 CI 画面比对。
 * PORT-NOTE（`new Date(data["expireTime"] * 1000)`，:72）：AS3 毫秒浮点
 * ——乘数写 1000.0 强制 Float 等价 AS3 Number 语义（Int32 溢位防护，
 * DiyItem 同条）。
 */
@:keep
class HunterItem extends LipiListChild {
	// HunterItem.as:16-20
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// HunterItem.as:22-26
	private var picLoader:Loader;
	private var diyUsedIcon:Sprite;
	private var _used:Bool = false;

	// HunterItem.as:28-42
	public function new() {
		super();
		this.buttonMode = true;
		this.useHandCursor = true;
		addEventListener(MouseEvent.CLICK, this.onClick);
		addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onOut);
		var _loc1_:Shape = new Shape();
		_loc1_.graphics.beginFill(16711680, 0);
		_loc1_.graphics.drawRect(0, 0, 10, 1);
		_loc1_.graphics.endFill();
		_loc1_.y = 100;
		addChild(_loc1_);
	}

	// HunterItem.as:44-51（本类独有 doubleString——原文有但 expireTime
	// 不用它（无补零差异钉），死代码照译）
	private function doubleString(param1:Int):String {
		if (param1 < 10) {
			return "0" + param1;
		}
		return Std.string(param1);
	}

	// HunterItem.as:53-58（本类独有 dateFormat——同 doubleString 死代码
	// 照译，expireTime 走的是无补零拼串）
	private function dateFormat(param1:Int):String {
		var _loc2_:Date = Date.fromTime(param1 * 1000.0);
		return this.doubleString(_loc2_.getFullYear()) + "-" + this.doubleString(_loc2_.getMonth() + 1) + "-" + this.doubleString(_loc2_.getDate()) + " ";
	}

	// HunterItem.as:60-64
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// HunterItem.as:66-76（expireTime——hasProp 门内拼 "\n到期时间：" +
	// fullYear+"年"+(month+1)+"月"+date+"日"——月日**无补零**；键缺位 ""）
	private function expireTime():String {
		var _loc1_:Date = null;
		if (As3.hasProp(data, "expireTime")) {
			_loc1_ = Date.fromTime(As3.floatOf(Reflect.field(data, "expireTime")) * 1000.0);
			return "\n到期时间：" + _loc1_.getFullYear() + "年" + (_loc1_.getMonth() + 1) + "月" + _loc1_.getDate() + "日";
		}
		return "";
	}

	// HunterItem.as:78-83
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// HunterItem.as:85-91
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = Reflect.field(data, "itemName") + this.expireTime();
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// HunterItem.as:93-108（used setter——**无 currentDiy 闸**，与 DiyItem
	// 差异逐字；图标是 "DiyUsedIcon2" 非 DiyUsedIcon）
	public var used(get, set):Bool;

	private function set_used(param1:Bool):Bool {
		this._used = param1;
		if (this._used) {
			if (!As3.truthy(this.diyUsedIcon)) {
				var _um:Dynamic = MaterialLib.getInstance().getMaterial("DiyUsedIcon2");
				this.diyUsedIcon = Std.isOfType(_um, Sprite) ? cast _um : null;
			}
			// PORT-NOTE（素材闸，见类头）：eval 无库 diyUsedIcon 为 null——
			// 生产素材恒在，逐字路径不变；图标面归 CI 画面比对
			if (this.diyUsedIcon != null) {
				addChild(this.diyUsedIcon);
			}
		} else if (As3.truthy(this.diyUsedIcon) && contains(this.diyUsedIcon)) {
			removeChild(this.diyUsedIcon);
		}
		return param1;
	}

	// HunterItem.as:110-126（set data——param1 null 直返；picLoader 在时
	// unload 置 null 重建；load(GetCropID.getHunterPicUrl(data["itemId"]))；
	// this.used=data["status"]）
	override public function set_data(param1:Dynamic):Dynamic {
		if (!As3.truthy(param1)) {
			return param1;
		}
		super.set_data(param1);
		if (this.picLoader != null) {
			this.picLoader.unload();
			this.picLoader = null;
		}
		this.picLoader = new Loader();
		addChild(this.picLoader);
		// PORT-NOTE（eval 降级，见类头）
		if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
			this.picLoader.load(new URLRequest(GetCropID.getHunterPicUrl(Std.string(Reflect.field(data, "itemId")))));
		}
		this.used = As3.truthy(Reflect.field(data, "status"));
		return param1;
	}

	private function get_used():Bool {
		return this._used;
	}
}
