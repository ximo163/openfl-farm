package mc.view.main.head;

import common.MaterialLib;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * mc.view.main.head.ExpBar —— ExpBar.as 逐句对应（issue #93）。经验条：
 * percent setter 经 setPC 写条宽 112*(percent*0.01)，exp/nextExp setter
 * 各写一次 expText "nextExp / exp" 文本，color setter 走 addBar 重建
 * 蓝/黄底条——**addBar 首行 `if(true || this.color == BLUE)` 死分支
 * quirks：恒走蓝路，黄支永不进**（原文逐字保留，黄支代码照样译出）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/ExpBar.as。
 */
@:keep
class ExpBar extends Sprite {
	// ExpBar.as:12-14
	public static final YELLOW:String = "yellow";
	public static final BLUE:String = "blue";

	// ExpBar.as:16-34（AS3 的 int 字段隐式初值 0——_nextExp 无显式
	// 初始化也是 0；eval/js 的 Int 缺省是 null，显式补 0 对齐）
	private var lib:MaterialLib;
	private var _percent:Int = 0;
	private var blueBar:Sprite;
	private var _exp:Int = 0;
	private var yellowBarBg:Sprite;
	private var _nextExp:Int = 0;
	private var expText:TextField;
	private var _color:String = "blue";
	private var blueBarBg:Sprite;
	private var yellowBar:Sprite;

	// ExpBar.as:36-44
	public function new(param1:String = "") {
		super();
		this.lib = MaterialLib.getInstance();
		if (param1 != "") {
			this.color = param1;
		}
	}

	// ExpBar.as:46-50/:80-83
	public var percent(get, set):Int;

	private function set_percent(param1:Int):Int {
		this._percent = param1;
		this.setPC();
		return param1;
	}

	private function get_percent():Int {
		return this._percent;
	}

	// ExpBar.as:52-62
	private function setPC():Void {
		if (this.yellowBar != null) {
			this.yellowBar.width = 112 * (this.percent * 0.01);
		} else if (this.blueBar != null) {
			this.blueBar.width = 112 * (this.percent * 0.01);
		}
	}

	// ExpBar.as:64-68/:92-95
	public var nextExp(get, set):Int;

	private function set_nextExp(param1:Int):Int {
		this._nextExp = param1;
		this.expText.text = this.nextExp + " / " + this.exp;
		return param1;
	}

	private function get_nextExp():Int {
		return this._nextExp;
	}

	// ExpBar.as:70-73/:160-164
	public var exp(get, set):Int;

	private function get_exp():Int {
		return this._exp;
	}

	private function set_exp(param1:Int):Int {
		this._exp = param1;
		this.expText.text = this.nextExp + " / " + this.exp;
		return param1;
	}

	// ExpBar.as:75-78/:85-90
	public var color(get, set):String;

	private function get_color():String {
		return this._color;
	}

	private function set_color(param1:String):String {
		this._color = param1;
		this.addBar();
		this.setPC();
		return param1;
	}

	// ExpBar.as:97-158（首行 `true ||` 死分支是原文 quirks：黄支永不进，
	// 逐字保留）
	private function addBar():Void {
		if (true || this.color == BLUE) {
			if (this.yellowBarBg != null) {
				removeChild(this.yellowBarBg);
				this.yellowBarBg = null;
			}
			if (this.yellowBar != null) {
				removeChild(this.yellowBar);
				this.yellowBar = null;
			}
			if (this.blueBarBg == null) {
				this.blueBarBg = cast this.lib.getMaterial("ExpBlueBg");
			}
			addChild(this.blueBarBg);
			if (this.blueBar == null) {
				this.blueBar = cast this.lib.getMaterial("ExpBlue");
			}
			this.blueBar.x = 2;
			this.blueBar.y = 2;
			addChild(this.blueBar);
		} else {
			if (this.blueBarBg != null) {
				removeChild(this.blueBarBg);
				this.blueBarBg = null;
			}
			if (this.blueBar != null) {
				removeChild(this.blueBar);
				this.blueBar = null;
			}
			if (this.yellowBarBg == null) {
				this.yellowBarBg = cast this.lib.getMaterial("ExpYellowBg");
			}
			addChild(this.yellowBarBg);
			if (this.yellowBar == null) {
				this.yellowBar = cast this.lib.getMaterial("ExpYellow");
			}
			this.yellowBar.x = 2;
			this.yellowBar.y = 2;
			addChild(this.yellowBar);
		}
		this.expText = new TextField();
		this.expText.selectable = false;
		this.expText.mouseEnabled = false;
		this.expText.defaultTextFormat = new TextFormat("Verdana", 10, null, null, null, null, null, null, TextFormatAlign.CENTER);
		this.expText.y = -3;
		this.expText.width = 120;
		this.expText.height = 18;
		this.expText.text = this.nextExp + " / " + this.exp;
		addChild(this.expText);
	}
}
