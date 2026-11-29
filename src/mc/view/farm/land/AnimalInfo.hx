package mc.view.farm.land;

import mc.view.main.tip.Tip;

/**
 * mc.view.farm.land.AnimalInfo —— AnimalInfo.as 的签名面 stub（issue #91
 * write-tests 扩面，implement 充真身——动物悬停提示 207 loc：成长阶段
 * 时间串 h/m/s 拼装 + 状态文案分支 + growBar 宽度推算 + mY 上抬 30）。
 * 签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/AnimalInfo.as。
 */
@:keep
class AnimalInfo extends Tip {
	public function new() {
		super();
	}

	// AnimalInfo.as:23-30（backing——mainData/animalInfo 私有件声明：
	// createEmptyInstance 真空注入须在类内存在）
	private var mainData:mc.model.MainData;
	private var animalInfo:openfl.display.MovieClip;

	// AnimalInfo.as:66-192（data 覆写——时间碎片 h 非空取 h+m、否则
	// m+s；status 3 "可以抓去生产"/5&&next 3 "后可以再次生产"/4 "生产中，
	// 后完成生产"/余 "后到达<numToNext>"；hungry 红字饥饿/优秀；me 且
	// SHOUHUO "可以收进仓库"；growBar 宽 138*(1-growTimeNext/档值)）
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// AnimalInfo.as:194-198（mX 覆写——x=param1）
	override public function set_mX(param1:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}

	// AnimalInfo.as:200-204（mY 覆写——y=param1-30）
	override public function set_mY(param1:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}
}
