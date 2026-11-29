package mc.view.farm.land;

import openfl.display.DisplayObject;
import openfl.display.Sprite;

/**
 * mc.view.farm.land.NPContainer —— NPContainer.as 的签名面 stub
 * （issue #91 write-tests 立，implement 充真身——NPC/广告容器 152
 * loc：INI.data.a361 活动窗期闸（serverTime*1000 夹两 Date().time）
 * + addNPC 单 holder 叠加，显示片为主）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/NPContainer.as。
 */
@:keep
class NPContainer extends Sprite {
	// NPContainer.as:30-51（ctor——a361 期闸分流加载；stub 期不掷——
	// ctor 仅期闸与加载链）
	public function new() {
		super();
	}

	// NPContainer.as:53-63（addNPC——holder 单例叠加挂位偏移）
	public function addNPC(param1:DisplayObject, param2:Float = 0, param3:Float = 0):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
