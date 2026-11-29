package mc.view.main.window.diy;

import com.minutes.ui.collections.LipiListChild;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.DiyData;
import mc.view.ViewEvent;
import mc.view.farm.GetCropID;
import openfl.display.Loader;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import shim.As3;

/**
 * mc.view.main.window.diy.DiyItem —— DiyItem.as 逐句对应（issue #90
 * implement 充真身）。装饰条目瓦件：set data 重建 picLoader 载 GetCropID
 * .getShopDiyUrl(itemId) + 挂 DiyLine 分隔 + used 写 data["status"]；
 * used setter 在 DiyData.currentDiy 真时**直返**（当前装扮段不显已用
 * 图标——MyDiy 段才显），_used 记位后 true 挂 DiyUsedIcon、false 且
 * contains 时 removeChild；onOver tip 拼 itemName+"\n到期时间："+
 * (itemValidTime==0?"无限期":dateFormat)。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/DiyItem.as。
 *
 * PORT-NOTE（素材消费 eval 降级）：getMaterial("DiyLine"/"DiyUsedIcon")
 * 在 eval 无库返 null——`addChild(null)` 撞 Error #2007 属 eval 独有
 * （生产素材恒在）。素材消费点加 null 闸（lessons #88「素材+stage 假定
 * 链」条：生产路径逐字不变），`line` 实例字段的空初值同因——eval 为
 * null，addChild(this.line) 调用点进闸。
 * PORT-NOTE（Loader.load eval 降级）：openfl 9.5.2 load() 首行读
 * Lib.current.loaderInfo.url，eval 无应用实例裸崩 "field access on
 * null"（RecordingLoader 类头实证条）。eval 探测经 shim.PopupHost
 * 同款——`openfl.Lib.current` 无 stage/loaderInfo 时跳过 load 调用
 * （生产路径逐字）；图片加载是纯视觉面，归 CI 画面比对。
 * PORT-NOTE：`data["itemId"]` 等 AS3 键访问 → Reflect.field（scan_dyn_
 * writes 禁令）；`data["status"]` 是 Dynamic 进 Bool setter ——As3.truthy
 * 数值化（status 1/0 → true/false，AS3 Boolean() 语义）。
 * PORT-NOTE（`new Date(param1 * 1000)`，:77）：AS3 Date 构造器收毫秒
 * 浮点——Haxe `param1 * 1000` Int 乘溢 Int32（1300000000*1000≈1.3e12），
 * 乘数写 1000.0 强制 Float 等价 AS3 Number 语义。
 */
@:keep
class DiyItem extends LipiListChild {
	// DiyItem.as:17-21
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// DiyItem.as:23-29（`line` 实例字段初始化即取素材——eval 无库 null，
	// 消费点闸见类头 PORT-NOTE）
	private var picLoader:Loader;
	private var diyUsedIcon:Sprite;
	private var line:Sprite = {
		var _lm:Dynamic = MaterialLib.getInstance().getMaterial("DiyLine");
		Std.isOfType(_lm, Sprite) ? cast _lm : null;
	};
	private var _used:Bool = false;

	// DiyItem.as:31-45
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

	// DiyItem.as:47-54
	private function doubleString(param1:Int):String {
		if (param1 < 10) {
			return "0" + param1;
		}
		return Std.string(param1);
	}

	// DiyItem.as:56-73（set data——param1 null 直返；picLoader 在时 unload
	// 置 null 重建；load(GetCropID.getShopDiyUrl(data["itemId"]))；挂 line；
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
		// PORT-NOTE（eval 降级，见类头）：eval 无 Lib.current 应用实例时
		// load 必崩——探测跳过，生产/html5 路径逐字
		if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
			this.picLoader.load(new URLRequest(GetCropID.getShopDiyUrl(Std.string(Reflect.field(data, "itemId")))));
		}
		// PORT-NOTE（素材闸，见类头）：eval 无库 line 为 null
		if (this.line != null) {
			addChild(this.line);
		}
		this.used = As3.truthy(Reflect.field(data, "status"));
		return param1;
	}

	// DiyItem.as:75-79（年也过 doubleString（四位不受影响）、尾部空格逐字）
	private function dateFormat(param1:Int):String {
		var _loc2_:Date = Date.fromTime(param1 * 1000.0);
		return this.doubleString(_loc2_.getFullYear()) + "-" + this.doubleString(_loc2_.getMonth() + 1) + "-" + this.doubleString(_loc2_.getDate()) + " ";
	}

	// DiyItem.as:81-86
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// DiyItem.as:88-93
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// DiyItem.as:95-102（`tipArgument = tipArgument =` 双重赋值笔误照抄无
	// 行为差；itemValidTime==0 → "无限期"）
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		var _loc3_:String = As3.floatOf(Reflect.field(data, "itemValidTime")) == 0 ? "无限期" : this.dateFormat(As3.intOf(Reflect.field(data, "itemValidTime")));
		_loc2_.tipArgument = _loc2_.tipArgument = Reflect.field(data, "itemName") + "\n" + "到期时间：" + _loc3_;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// DiyItem.as:104-123（used setter——DiyData.getInstance().currentDiy 真
	// 时直返（当前装扮段不显图标）；_used 记位；true 时 diyUsedIcon 缺则
	// 取 DiyUsedIcon 素材后 addChild，false 且 contains 时 removeChild）
	public var used(get, set):Bool;

	private function set_used(param1:Bool):Bool {
		if (DiyData.getInstance().currentDiy) {
			return param1;
		}
		this._used = param1;
		if (this._used) {
			if (!As3.truthy(this.diyUsedIcon)) {
				var _um:Dynamic = MaterialLib.getInstance().getMaterial("DiyUsedIcon");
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

	private function get_used():Bool {
		return this._used;
	}
}
