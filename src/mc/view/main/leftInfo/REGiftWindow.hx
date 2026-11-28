package mc.view.main.leftInfo;

import mc.view.common.BaseWindow;

/**
 * mc.view.main.leftInfo.REGiftWindow —— REGiftWindow.as 的签名面 stub
 * （左下信息区/回赠礼包片真身待译——非 issue #88 范围；与 common.view.window
 * .REGiftWindow 是两个类（main3 侧同名窗），本类是 Master2 牧场侧的
 * 活动卡收获回赠窗。#88 命令层 FarmCommand.onAllStealTimer 的 eNum 分支
 * `new REGiftWindow(); giftWindow.giftData = gift; WControl.open(giftWindow)`
 * 需要签名）。只保命令层触碰的成员。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/REGiftWindow.as
 * :14（extends BaseWindow）、:173-190（giftData 存取）。
 */
@:keep
class REGiftWindow extends BaseWindow {
	public function new() {
		super();
	}

	// REGiftWindow.as:173/:183（giftData 存取——getter/setter 直存直读）
	public var giftData(get, set):Dynamic;

	private var _giftData:Dynamic;

	private function get_giftData():Dynamic {
		return this._giftData;
	}

	private function set_giftData(param1:Dynamic):Dynamic {
		this._giftData = param1;
		return param1;
	}
}
