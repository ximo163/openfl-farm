// 注入自检红样本（issue #182 自检面的 reflectSet 半边，不进 src）：
// Reflect.setField 与 Reflect.field 同族——hxcpp 上经反射写 openfl 存取器
// 同样不走 setter。issue 点名红样本是 #177/#178 两枚，本件补 (b) 面
// setField 分支的端到端覆盖（发射 kind 三分支里唯一没有原形对应物的）。
// 期望：DYN-ACCESS 命中本文件第 10 行 fn=paint kind=reflectSet prop=width；
// 行号是契约——tools/tools/DynAccessScan.hx 的自检期望面同钉，改动同步。
class RedReflectSetField {
	public function paint() {
		var sprite:Dynamic = {};
		Reflect.setField(sprite, "width", 100);
	}
}
