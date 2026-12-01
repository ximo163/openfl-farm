package mc.view.main.head;

import common.MaterialLib;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * mc.view.main.head.Level —— Level.as 逐句对应（issue #93）。等级牌：
 * color setter 重建 "LevelBlue" 素材底并取具名子件 level_txt 挂
 * embedFontA 格式（无黄底分支——YELLOW 常量在但 addBg 只取 LevelBlue，
 * 原文形态逐字），level setter 空闸后写 level_txt.text。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/Level.as。
 */
@:keep
class Level extends Sprite {
	// Level.as:94-96
	public static final YELLOW:String = "yellow";
	public static final BLUE:String = "blue";

	// Level.as:98-106
	private var _bg:Sprite;
	private var lib:MaterialLib;
	private var levelTextField:TextField;
	private var _level:Int = 0;
	private var _color:String = "blue";

	// Level.as:108-116
	public function new(param1:String = "") {
		super();
		this.lib = MaterialLib.getInstance();
		if (param1 != "") {
			this.color = param1;
		}
	}

	// Level.as:118-121
	public var color(get, set):String;

	private function get_color():String {
		return this._color;
	}

	// Level.as:123-139（addBg 重建链逐字——旧底非空先摘除并置 null，
	// 再判 null 取新素材（双判是原文形态）；YELLOW 色不落对应素材是
	// 原文死分支，照抄）
	private function addBg():Void {
		if (this._bg != null) {
			removeChild(this._bg);
			this._bg = null;
		}
		if (this._bg == null) {
			this._bg = cast this.lib.getMaterial("LevelBlue");
		}
		addChildAt(this._bg, 0);
		this.levelTextField = cast this._bg.getChildByName("level_txt");
		this.levelTextField.defaultTextFormat = new TextFormat("embedFontA");
		this.levelTextField.embedFonts = true;
		this.levelTextField.text = Std.string(this._level);
	}

	// Level.as:141-144
	public var level(get, set):Int;

	private function get_level():Int {
		return this._level;
	}

	// Level.as:146-150
	private function set_color(param1:String):String {
		this._color = param1;
		this.addBg();
		return param1;
	}

	// Level.as:152-159（`if(this.levelTextField)` 空闸）
	private function set_level(param1:Int):Int {
		this._level = param1;
		if (this.levelTextField != null) {
			this.levelTextField.text = Std.string(param1);
		}
		return param1;
	}
}
