package mc.view.farm.land;

import openfl.display.Sprite;
import openfl.events.Event;

/**
 * mc.view.farm.land.GrassCutter —— GrassCutter.as 的签名面 stub（原类为
 * 牧场场景片显示对象，真身随牧场场景片翻译——非 issue #88 范围；#88
 * 命令层 MainCommand.updateGrassCutter 经单例调 addFood）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/GrassCutter.as。
 */
@:keep
class GrassCutter extends Sprite {
	// GrassCutter.as:31
	private static var _instance:GrassCutter;

	// GrassCutter.as:53-62（ctor——原文 super() 后初始化场景成员，stub 略）
	public function new() {
		super();
	}

	// GrassCutter.as:64-71
	public static function getInstance():GrassCutter {
		if (_instance == null) {
			_instance = new GrassCutter();
		}
		return _instance;
	}

	// GrassCutter.as:159（addFood(param1:Event = null)——场景加食表现，体随
	// 牧场场景片充真身）
	public function addFood(param1:Event = null):Void {}
}
