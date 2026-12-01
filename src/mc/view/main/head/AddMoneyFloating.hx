package mc.view.main.head;

import common.MaterialLib;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.text.TextField;
import mc.view.main.floating.FloatingBase;
import shim.As3;

/**
 * mc.view.main.head.AddMoneyFloating —— AddMoneyFloating.as 逐句对应
 * （issue #93）。加钱飘字：ctor 取 "AddAnimation" 素材并把具名子件链
 * addValueBox.addValue 的宽撑到 100；data setter 非负前缀 "+"（"300"→
 * "+300"、"0"→"+0"、负数原样——符号判定看 int() 截断后的值，"-0.5"
 * 截断得 0 仍走 "+" 支落 "+-0.5"，原文 quirks）；start 幂等挂
 * ENTER_FRAME（preTime 门）并 gotoAndPlay(2)；5 秒超时摘监听复位
 * preTime 并经 Float.close 派关闭事件。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/AddMoneyFloating.as。
 *
 * 具名子件链 addValueBox.addValue 是时间轴具名子实例：读写经
 * shim.As3.childOf 取出再 cast 强类型（CLAUDE.md 禁裸写三选一之
 * 「时间轴具名子件」——eval 裸写落影子字段、强类型读不见）。
 * 注意 mc.view.main.floating.Float 遮蔽 Haxe Float 类型——本文件
 * 引用全限定名、不 import（lessons 同名遮蔽条）。
 */
@:keep
class AddMoneyFloating extends FloatingBase {
	// AddMoneyFloating.as:13-15
	private var preTime:Int = 0;
	private var addAddAnimation:MovieClip;

	// AddMoneyFloating.as:17-23
	public function new() {
		super();
		this.addAddAnimation = cast MaterialLib.getInstance().getMaterial("AddAnimation");
		cast(As3.childOf(As3.childOf(this.addAddAnimation, "addValueBox"), "addValue"), TextField).width = 100;
		addChild(this.addAddAnimation);
	}

	// AddMoneyFloating.as:25-33
	override public function start():Void {
		if (this.preTime == 0) {
			this.preTime = As3.getTimer();
			addEventListener(Event.ENTER_FRAME, this.onEnterFrame);
		}
		this.addAddAnimation.gotoAndPlay(2);
	}

	// AddMoneyFloating.as:35-38/:40-50
	public var data(get, set):String;

	private function get_data():String {
		return cast(As3.childOf(As3.childOf(this.addAddAnimation, "addValueBox"), "addValue"), TextField).text;
	}

	private function set_data(param1:String):String {
		var addValue:TextField = cast As3.childOf(As3.childOf(this.addAddAnimation, "addValueBox"), "addValue");
		if (As3.intOf(param1) >= 0) {
			addValue.text = "+" + param1;
		} else {
			addValue.text = param1;
		}
		return param1;
	}

	// AddMoneyFloating.as:52-60
	private function onEnterFrame(param1:Event):Void {
		if (As3.getTimer() - this.preTime > 5000) {
			removeEventListener(Event.ENTER_FRAME, this.onEnterFrame);
			this.preTime = 0;
			mc.view.main.floating.Float.close(this);
		}
	}
}
