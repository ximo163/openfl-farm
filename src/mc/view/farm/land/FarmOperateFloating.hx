package mc.view.farm.land;

import common.MaterialLib;
import mc.view.main.floating.FloatingBase;
import openfl.display.Sprite;
import openfl.events.TimerEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.land.FarmOperateFloating —— FarmOperateFloating.as 逐句
 * 对应（issue #91 implement 充真身）。操作反馈浮动条 80 loc：
 * `_t = param1 || 1000` 时长闸 + text/htmlText 存取 + 超时自闭。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/FarmOperateFloating.as。
 *
 * PORT-NOTE(同名异类)：common.view.floating.FarmOperateFloating 是
 * main3 农场侧的同名件（已译），本类是 Master2 牧场侧原件——两文件
 * 各自 1:1，不合并。
 * PORT-NOTE(if 真值闸，:43-45)：原文 `if(param1) this._t = param1`
 * ——0/NaN 不进赋值保持默认 1000（与 `||` 回退同义），照抄真值判。
 * PORT-NOTE(getTimer)：`flash.utils.getTimer` → As3.getTimer（自启动
 * 毫秒恒非负，As3.hx:445）。
 */
@:keep
class FarmOperateFloating extends FloatingBase {
	// FarmOperateFloating.as:18-24（backing——_sTime/_timer/textField/
	// _t 私有字段）
	private var _sTime:Int;
	private var _timer:Timer;
	private var textField:TextField;
	private var _t:Float = 1000;

	// FarmOperateFloating.as:29-47（ctor——TalkBoxMy1 素材挂身、
	// x100 y100、textField wordWrap Verdana 12 8999699 宽 94 高 50
	// x-64 y-58、`if(param1) _t=param1` 真值闸）
	public function new(param1:Float = 0) {
		var _loc2_:Sprite = null;
		super();
		_loc2_ = cast MaterialLib.getInstance().getMaterial("TalkBoxMy1");
		addChild(_loc2_);
		x = 100;
		y = 100;
		this.textField = new TextField();
		this.textField.wordWrap = true;
		this.textField.defaultTextFormat = new TextFormat("Verdana", 12, 8999699);
		this.textField.width = 94;
		this.textField.height = 50;
		this.textField.x = -64;
		this.textField.y = -58;
		addChild(this.textField);
		if (As3.truthy(param1)) {
			this._t = param1;
		}
	}

	// FarmOperateFloating.as:52-63（text 存取——textField.text/htmlText
	// 直通）
	public var text(get, set):String;

	private function get_text():String {
		return this.textField.text;
	}

	private function set_text(param1:String):String {
		this.textField.htmlText = param1;
		return param1;
	}

	// FarmOperateFloating.as:53-61（start 覆写——timer null → Timer(100)
	// 挂 onTimer+start+_sTime=getTimer()）
	override public function start():Void {
		if (this._timer == null) {
			this._timer = new Timer(100);
			this._timer.addEventListener(TimerEvent.TIMER, this.onTimer);
			this._timer.start();
			this._sTime = As3.getTimer();
		}
	}

	// FarmOperateFloating.as:70-78（onTimer——getTimer()-_sTime>_t →
	// 停表摘监听置 null+Float.close）
	private function onTimer(param1:TimerEvent):Void {
		if (As3.getTimer() - this._sTime > this._t) {
			this._timer.stop();
			this._timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this._timer = null;
			mc.view.main.floating.Float.close(this);
		}
	}
}
