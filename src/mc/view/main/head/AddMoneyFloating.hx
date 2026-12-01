package mc.view.main.head;

import openfl.display.MovieClip;
import openfl.events.Event;
import mc.view.main.floating.FloatingBase;

/**
 * mc.view.main.head.AddMoneyFloating —— AddMoneyFloating.as 的签名面 stub
 * （issue #93 write-tests；真身归本 issue「牧场主界面与入口接线」片）。
 * 加钱飘字：ctor 取 "AddAnimation" 素材并把具名子件链 addValueBox.addValue
 * 的宽撑到 100；data setter 非负前缀 "+"（"300"→"+300"、"0"→"+0"、
 * 负数原样）；start 幂等挂 ENTER_FRAME（preTime 门）并 gotoAndPlay(2)；
 * 5 秒超时摘监听复位 preTime 并经 Float.close 派关闭事件。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/AddMoneyFloating.as。
 */
@:keep
class AddMoneyFloating extends FloatingBase {
	// AddMoneyFloating.as:175-177
	private var preTime:Int = 0;
	private var addAddAnimation:MovieClip;

	// AddMoneyFloating.as:179-185（ctor——取素材+具名子件链写宽+挂树，
	// stub 期 ctor 空，素材链随 implement 充真身）
	public function new() {
		super();
	}

	// AddMoneyFloating.as:187-195
	override public function start():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AddMoneyFloating.as:197-200/:202-212（AS3 get/set data 对——
	// getter 读具名子件链文本；setter int(param1)>=0 前缀 "+"）
	public var data(get, set):String;

	private function get_data():String {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_data(param1:String):String {
		throw new openfl.errors.Error("not implemented");
	}

	// AddMoneyFloating.as:214-222
	private function onEnterFrame(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
