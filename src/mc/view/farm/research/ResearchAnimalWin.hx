package mc.view.farm.research;

import mc.view.common.BaseWindow;

/**
 * mc.view.farm.Research.ResearchAnimalWin —— ResearchAnimalWin.as 的
 * 签名面 stub（issue #91 write-tests 立，implement 充真身——科研动物
 * 详情/买入窗 419 loc）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchAnimalWin.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 */
@:keep
class ResearchAnimalWin extends BaseWindow {
	// ResearchAnimalWin.as:28-48（backing——errorText/directionText/
	// buyTipText/cropPrice/confirmButton 私有件声明：createEmptyInstance
	// 真空注入须在类内存在；类型按原文件 import 面）
	private var errorText:mc.view.main.window.shop.ErrorText;
	private var directionText:openfl.text.TextField;
	private var buyTipText:openfl.text.TextField;
	private var cropPrice:openfl.text.TextField;
	private var confirmButton:com.minutes.ui.control.LipiButton;

	// ResearchAnimalWin.as:50-59（ctor——宽 510 高 420 模态窗；stub 期
	// 掷——ctor 进 init 显示链，测试经 Type.createEmptyInstance 跳过）
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchAnimalWin.as:305-417（initBuyNumber——可买数推算：等级闸
	// (expToGrade<cLevel "对不起，您的等级不足。")、price<=0 不可买、
	// floor(money/price) 金币限 × 窝/棚空位限双闸、可买数文案三分支
	// （金币限/槽位限/独只））
	private function initBuyNumber():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchAnimalWin.as:173-176（canNotBuy——cropPrice 归零示不可买）
	private function canNotBuy():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
