package wild.com.shell.stage;

import openfl.display.Sprite;
import openfl.errors.Error;

/**
 * wild.com.Shell.stage.Weapon —— write-tests stub（issue #247）。
 * 真身 1:1 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * stage/Weapon.as（31 行），规格 spec/modules/wild-shell-ui.json
 * 「武器掉落物部件（<类型>_Over_<id> 符号静态展示）」。
 * 显示耦合（ctor 经 CmdAPI.api.getMaterial 取符号挂子件）——不进单测，
 * 签名面全员 throw-stub。
 */
@:native("wild.com.Shell.stage.Weapon")
@:keep
class Weapon extends Sprite {
	// Weapon.as:10
	private var _data:Dynamic;

	// Weapon.as:12
	public var attackInfo:Dynamic;

	// Weapon.as:14-22（write-tests stub：真身随 implement——ctor 即宿主素材面）
	public function new(param1:String, param2:Dynamic) {
		super();
		throw new Error("not implemented");
	}

	// Weapon.as:24-27（write-tests stub：真身随 implement）
	public var data(get, never):Dynamic;

	private function get_data():Dynamic {
		throw new Error("not implemented");
	}
}
