package mc.view.farm.land;

import mc.view.farm.animals.Animal;
import openfl.display.Sprite;

/**
 * mc.view.farm.land.Pasturelands —— Pasturelands.as 的签名面 stub
 * （牧场场景片真身待译——非 issue #88 范围；#88 命令层
 * DonateAnimalCommand.onDonateSuccess 经 `LocalData.plands as
 * Pasturelands` 转型后调 removeAnimal 需要签名）。只保命令层触碰的
 * 成员。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/Pasturelands.as
 * :38（extends Sprite）、:401（removeAnimal(param1:Animal)）。
 */
@:keep
class Pasturelands extends Sprite {
	public function new() {
		super();
	}

	// Pasturelands.as:401
	public function removeAnimal(param1:Animal):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
