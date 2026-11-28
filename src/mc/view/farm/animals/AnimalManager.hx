package mc.view.farm.animals;

import openfl.events.Event;
import openfl.events.EventDispatcher;

/**
 * mc.view.farm.animals.AnimalManager —— AnimalManager.as 的签名面 stub
 * （动物管理片真身待译——非 issue #88 范围；#88 命令层
 * FarmCommand.shengchanFn/shouhuoAllFn 在应答末尾调 checkDo 驱动场景刷新，
 * 需要单例骨架与签名）。只保命令层触碰的成员。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/AnimalManager.as
 * :23（extends EventDispatcher）、:64-79（instance/getInstance）、
 * :304（checkDo(param1:Event = null)）。
 */
@:keep
class AnimalManager extends EventDispatcher {
	// AnimalManager.as:64
	private static var instance:AnimalManager;

	public function new() {
		super();
	}

	// AnimalManager.as:72-79
	public static function getInstance():AnimalManager {
		if (instance == null) {
			instance = new AnimalManager();
		}
		return instance;
	}

	// AnimalManager.as:304（checkDo——场景侧“可做”重算，真身随动物片）
	public function checkDo(param1:Event = null):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
