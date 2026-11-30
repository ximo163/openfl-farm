package mc.view.farm;

import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;

/**
 * mc.view.farm.AniScene —— AniScene.as 的签名面 stub（原类 107 loc，牧
 * 场「场景」片充真身——spec/modules/pasture.json 场景子系统条目，
 * issue #92 write-tests 立）。升级动画场景：startUpgrage 的
 * reclaimType 映射（1|3→"Upgrade1" scaleX=-1 x665 y380、2|4→
 * "Upgrade2" x310 y350）+ upgrade_start/upgrade_end 事件对。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/AniScene.as。
 */
@:keep
class AniScene extends Sprite {
	// AniScene.as:17-19
	private var _loader:Loader;
	private var _ani:MovieClip;

	// AniScene.as:21-24
	public function new() {
		super();
	}

	// AniScene.as:26-29
	private function onIOError(param1:IOErrorEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AniScene.as:31-40
	private function onAniComplete(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AniScene.as:42-68（startUpgrage——reclaimType→素材/坐标/翻转映射）
	private function startUpgrage():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AniScene.as:70-77
	public function playAni():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AniScene.as:79-92
	public function addAni():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AniScene.as:94-98
	private function onComp(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// AniScene.as:100-105
	public function removeAni():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
