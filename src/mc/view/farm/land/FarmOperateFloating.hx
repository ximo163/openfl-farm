package mc.view.farm.land;

import mc.view.main.floating.FloatingBase;

/**
 * mc.view.farm.land.FarmOperateFloating —— FarmOperateFloating.as 的
 * 签名面 stub（issue #91 write-tests 立，implement 充真身——操作反馈
 * 浮动条 80 loc：`_t = param1 || 1000` 时长闸 + text/htmlText 存取 +
 * 超时自闭）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/FarmOperateFloating.as。
 *
 * PORT-NOTE(同名异类)：common.view.floating.FarmOperateFloating 是
 * main3 农场侧的同名件（已译），本类是 Master2 牧场侧原件——两文件
 * 各自 1:1，不合并。
 */
@:keep
class FarmOperateFloating extends FloatingBase {
	// FarmOperateFloating.as:29-47（ctor(param1:Number = 0)——
	// `_t = param1 || 1000`：0/NaN 回退 1000 是钉点；stub 期掷——ctor
	// 建文本件进显示链，测试经 Type.createEmptyInstance 跳过）
	public function new(param1:Float = 0) {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// FarmOperateFloating.as:52-63（text 存取——textField.text/htmlText
	// 直通）
	public var text(get, set):String;

	private function get_text():String {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_text(param1:String):String {
		throw new openfl.errors.Error("not implemented");
	}
}
