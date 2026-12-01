package mc.view.main.head;

import openfl.display.Sprite;
import openfl.text.TextField;

/**
 * mc.view.main.head.ExpBar —— ExpBar.as 的签名面 stub（issue #93
 * write-tests；真身归本 issue「牧场主界面与入口接线」片）。经验条：
 * percent setter 经 setPC 写条宽 112*(percent*0.01)，exp/nextExp setter
 * 各写一次 expText "nextExp / exp" 文本，color setter 走 addBar 重建
 * 蓝/黄底条——**addBar 首行 `if(true || this.color == BLUE)` 死分支
 * quirks：恒走蓝路，黄支永不进**（原文逐字钉点）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/ExpBar.as。
 */
@:keep
class ExpBar extends Sprite {
	// ExpBar.as:12-14
	public static final YELLOW:String = "yellow";
	public static final BLUE:String = "blue";

	// ExpBar.as:16-34
	private var lib:Dynamic;
	private var _percent:Int = 0;
	private var blueBar:Sprite;
	private var _exp:Int = 0;
	private var yellowBarBg:Sprite;
	private var _nextExp:Int;
	private var expText:TextField;
	private var _color:String = "blue";
	private var blueBarBg:Sprite;
	private var yellowBar:Sprite;

	// ExpBar.as:36-44（ctor——取 MaterialLib 单例 + param1 非空时走
	// color setter；stub 期 ctor 空）
	public function new(param1:String = "") {
		super();
	}

	// ExpBar.as:46-50/:80-83（AS3 get/set percent 对——setter 存值后
	// setPC 写条宽）
	public var percent(get, set):Int;

	private function set_percent(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function get_percent():Int {
		throw new openfl.errors.Error("not implemented");
	}

	// ExpBar.as:52-62
	private function setPC():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ExpBar.as:64-68/:92-95（AS3 get/set nextExp 对——setter 写
	// expText "nextExp / exp"）
	public var nextExp(get, set):Int;

	private function set_nextExp(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function get_nextExp():Int {
		throw new openfl.errors.Error("not implemented");
	}

	// ExpBar.as:70-73/:160-164（AS3 get/set exp 对——setter 同写
	// expText 文本）
	public var exp(get, set):Int;

	private function get_exp():Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_exp(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	// ExpBar.as:75-78/:85-90（AS3 get/set color 对——setter 存值后
	// addBar + setPC）
	public var color(get, set):String;

	private function get_color():String {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_color(param1:String):String {
		throw new openfl.errors.Error("not implemented");
	}

	// ExpBar.as:97-158
	private function addBar():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
