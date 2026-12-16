package wild.com.shell.stage;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import wild.com.shell.command.CmdAPI;

/**
 * wild.com.Shell.stage.Weapon —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * stage/Weapon.as（31 行），规格 spec/modules/wild-shell-ui.json
 * 「武器掉落物部件（<类型>_Over_<id> 符号静态展示）」。
 */
@:native("wild.com.Shell.stage.Weapon")
@:keep
class Weapon extends Sprite {
	// Weapon.as:10
	private var _data:Dynamic;

	// Weapon.as:12
	public var attackInfo:Dynamic;

	// Weapon.as:14-22（ctor 原文全文——素材符号键 `param1 + "_Over_" + id`
	// 逐字拼装）
	public function new(param1:String, param2:Dynamic) {
		super();
		this._data = param2;
		var _loc3_:IBeastAPI = CmdAPI.getInstance().api;
		addChild(cast(_loc3_.getMaterial(param1 + "_Over_" + Reflect.field(this._data, "id")), MovieClip));
		this.cacheAsBitmap = true;
		this.mouseChildren = false;
	}

	// Weapon.as:24-27
	public var data(get, never):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}
}
