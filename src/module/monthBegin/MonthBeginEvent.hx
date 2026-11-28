package module.monthBegin;

import openfl.events.Event;

/**
 * module.monthBegin.MonthBeginEvent —— MonthBeginEvent.as 的签名面 stub
 * （原类归「月初献礼活动」子模块后续片充真身——非 issue #88 范围；#88
 * 命令层 MainCommand.onInGameBuySuccess 只触碰 EVENT_BUY_GIFT_SUCCESS
 * 常量与构造形态）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/module/monthBegin/MonthBeginEvent.as。
 */
@:keep
class MonthBeginEvent extends Event {
	// MonthBeginEvent.as:8-18
	public static final MONTHBEGIN_LIST:String = "monthbegin_list";
	public static final MONTHBEGIN_GETGIFT:String = "monthbegin_getgift";
	public static final MONTHBEGIN_PRICE:String = "monthbegin_price";
	public static final MONTHBEGIN_LASTBUYTIME:String = "monthbegin_lastbuytime";
	public static final EVENT_BUY_GIFT_SUCCESS:String = "eventbuygiftsuccess";
	public static final EVENT_BUY_MONTHBEGIN_FAIL:String = "eventbuygiftfail";

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false) {
		super(type, bubbles, cancelable);
	}
}
