package mc.view.farm.animals;

import mc.view.common.BaseWindow;

/**
 * mc.view.farm.animals.HunterFoodWindow —— HunterFoodWindow.as 的签名
 * 面 stub（issue #91 write-tests 立，implement 充真身——猎人工资卡
 * 购买窗 126 loc，显示片为主；可测面在工资维持时间的 天/小时 html
 * 拼装（setData:44-55 与 HunterInfo 同式不同体））。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/HunterFoodWindow.as。
 */
@:keep
class HunterFoodWindow extends BaseWindow {
	// HunterFoodWindow.as:25（confirmFn——购买确认回调，公共普通字段）
	public var confirmFn:Dynamic;

	// HunterFoodWindow.as:32-41（ctor——宽 380 高 280 windowName
	// "ShopTinWindow" 模态；stub 期掷——ctor 进显示链，测试经
	// Type.createEmptyInstance 跳过）
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// HunterFoodWindow.as:43-58（setData——剩余工资 t/3600 天/小时分段
	// html + "记得及时给<name>发工资，<br>不然他会消极怠工的哦！" 文案
	// 逐字）
	private function setData():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
