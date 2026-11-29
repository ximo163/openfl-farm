package mc.view.farm.animals;

import mc.view.main.tip.Tip;

/**
 * mc.view.farm.animals.HunterInfo —— HunterInfo.as 的签名面 stub
 * （issue #91 write-tests 扩面，implement 充真身——猎人悬停提示 126
 * loc：工资倒计时天/小时分段 html 拼装 + 工作/罢工态 + mY 上抬 70）。
 * 签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/HunterInfo.as。
 */
@:keep
class HunterInfo extends Tip {
	// HunterInfo.as:33-38（ctor——取 MData 农场/主数据）
	public function new() {
		super();
	}

	// HunterInfo.as:40-46（backing——pInfo 提示素材件私有声明：
	// createEmptyInstance 真空注入须在类内存在）
	private var pInfo:openfl.display.MovieClip;

	// HunterInfo.as:68-110（data 覆写——剩余工资 t/3600>=1 →
	// "<font...>int(t/24)</b></font> 天 <font...>int(t%24)</b></font>
	// 小时"、否则 "小于<font...><b>1</b></font>小时"；t>0 "工作" 否则
	// "<font color='#FF6600'>罢工</font>"——拼装 pInfo.info.htmlText）
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// HunterInfo.as:112-116（mX 覆写——x=param1）
	override public function set_mX(param1:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}

	// HunterInfo.as:118-122（mY 覆写——y=param1-70）
	override public function set_mY(param1:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}
}
