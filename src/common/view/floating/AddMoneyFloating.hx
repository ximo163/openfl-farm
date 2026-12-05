package common.view.floating;

import common.Consts;
import common.misc.Utils;
import interfaces.IMsgCenter;
import openfl.Lib.getTimer;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.text.TextField;
import shim.As3;

/**
 * common.view.floating.AddMoneyFloating —— AddMoneyFloating.as 逐句对应
 * （issue #9）。加钱飘字：AddAnimationEx 素材 + 加值文本，5000ms 自关。
 * 素材内层链 addValueBox.addValue 经 Reflect 取（swf 符号子件，动态名）。
 * AS3 protected（_addAddAnimation）→ Haxe private（子类可见）。
 */
@:keep
class AddMoneyFloating extends FloatingBase {
	// AddMoneyFloating.as:13
	private var _preTime:Int = 0;

	// AddMoneyFloating.as:15
	private var _addAddAnimation:MovieClip;

	// AddMoneyFloating.as:17-29
	public function new(param1:IMsgCenter) {
		super(param1);
		this.floatName = Consts.FLOAT_TYPE_MONEY;
		this._addAddAnimation = cast Utils.getMaterial("AddAnimationEx");
		if (this._addAddAnimation != null) {
			// 原版 `this._addAddAnimation.addValueBox.addValue.width = 100;`
			// 时间轴具名子实例链，经 As3.childOf（#8 Crop step1 先例）。addValue
			// 是素材 AddAnimationEx 时间轴上的 DefineEditText 具名子件＝openfl
			// TextField。PORT-NOTE(#177，同 #62 WaterController m_view.x 族)：
			// Dynamic 裸写 openfl 存取器属性在 hxcpp 按 paccNever 绕过 setter、
			// 类里又无 width 物理字段，直接抛 Invalid field:width 真机闪退；
			// html5 同样不派发：openfl 只在 openfljs 装 JS 存取器、本构建无，
			// js 上裸 Dynamic 写＝影子字段，飘字一直显示素材占位文本，而占位
			// 文本被烤进了基线——场景恒绿掩盖了这层（plant.json desc 的像素级
			// 定位：水步指纹翻帧 7659557c→5c72db08 即占位 3 字符→真实 "+2"）。
			// 检查型 cast 收强类型后读写（子件非
			// TextField 当场抛错＝顺带验证类型判断），width=100 逐字不变
			var _loc2_:Dynamic = As3.childOf(this._addAddAnimation, "addValueBox");
			var addValue:TextField = cast(As3.childOf(_loc2_, "addValue"), TextField);
			addValue.width = 100;
			addChild(this._addAddAnimation);
		}
		this._preTime = 0;
		this.addEventListener(Event.REMOVED_FROM_STAGE, this.onRemoved, false, 0, true);
	}

	// AddMoneyFloating.as:31-39（超 5000ms 摘帧听 + close）
	private function onEnterFrame(param1:Event):Void {
		if (getTimer() - this._preTime > 5000) {
			this.removeEventListener(Event.ENTER_FRAME, this.onEnterFrame);
			this._preTime = 0;
			super.close();
		}
	}

	// AddMoneyFloating.as:41-45
	private function onRemoved(param1:Event):Void {
		this.removeEventListener(Event.ENTER_FRAME, this.onEnterFrame);
		this._preTime = 0;
	}

	// AddMoneyFloating.as:47-65（正数带 + 前缀；首启计时，素材第 2 帧起播）
	override public function start(param1:Dynamic):Void {
		super.start(param1);
		// 原版 `var _loc2_:int = super._data["value"] as Number;`（as Number 后
		// 隐式截断回 int）。素材缺位时这里与原版同样在子件访问处抛错，不加
		// 原版没有的判空
		var _loc2_:Int = As3.intOf(Reflect.field(this._data, "value"));
		var _loc3_:Dynamic = As3.childOf(this._addAddAnimation, "addValueBox");
		// PORT-NOTE(#177)：同构造器，addValue 检查型收 TextField 后写 text
		//（Dynamic 裸写 text 在 hxcpp 抛 Invalid field）；"+"/负数直出逐字不变
		var addValue:TextField = cast(As3.childOf(_loc3_, "addValue"), TextField);
		if (_loc2_ >= 0) {
			addValue.text = "+" + _loc2_;
		} else {
			addValue.text = Std.string(_loc2_);
		}
		if (this._preTime == 0) {
			this._preTime = getTimer();
			this.addEventListener(Event.ENTER_FRAME, this.onEnterFrame, false, 0, true);
		}
		this._addAddAnimation.gotoAndPlay(2);
	}
}
