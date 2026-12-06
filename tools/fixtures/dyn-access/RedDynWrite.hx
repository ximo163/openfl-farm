// 注入自检红样本（issue #182，不进 src——门扫描面外的树）：
// #177 修复前原形 src/common/view/floating/AddMoneyFloating.hx ctor 的
// `addValue.width = 100`（接收者 Dynamic，hxcpp 上 Dynamic 字段写不走
// setter 抛 Invalid field:width 真机闪退；html5 因 openfljs 存取器掩盖）。
// 期望：DYN-ACCESS 命中本文件第 10 行 fn=new kind=dynWrite prop=width；
// 行号是契约——tools/tools/DynAccessScan.hx 的自检期望面同钉，改动同步。
class RedDynWrite {
	public function new() {
		var addValue:Dynamic = {};
		addValue.width = 100;
	}
}
