package mc.api;

import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;

/**
 * mc.api.WildCommand —— WildCommand.as 的签名面 stub（原类 116 行，归
 * 「野兽/野生动物」子系统后续片充真身——spec/modules/pasture.json 未列
 * （wild-shell-ui.json 侧）、WildData.hx 同款先例；issue #90 水晶卖出窗
 * SellCrystalWindow.confirmButtonClick 只需要 saleCrystal/getInstance
 * 两个签名面）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/api/WildCommand.as。
 */
@:keep
class WildCommand extends EventDispatcher {
	// WildCommand.as:15
	private static var instance:WildCommand;

	public function new(param1:IEventDispatcher = null) {
		super(param1);
		throw new openfl.errors.Error("not implemented");
	}

	// WildCommand.as:43-50（getInstance——instance 空时 new 后返）
	public static function getInstance():WildCommand {
		throw new openfl.errors.Error("not implemented");
	}

	// WildCommand.as:64-70（saleCrystal——postRequest(INI.getPostUrl()+
	// "cgi_farm_sell_crystal",{id:param1,num:param2},saleCrystalFn)）
	public function saleCrystal(param1:Int, param2:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// WildCommand.as:87-99（getCrystals——水晶列表拉取，野兽片充真身）
	public function getCrystals():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
