// 注入自检红样本（issue #182，不进 src——门扫描面外的树）：
// #178 修复前原形 src/com/qzone/qui/containers/Container.hx drawBackGround
// 的 `Reflect.field(this.content, "graphics")`（hxcpp 上 Reflect.field 不调
// getter 恒 null，下一行空引用；html5 因 openfljs 存取器掩盖）。
// 期望：DYN-ACCESS 命中本文件第 11 行 fn=drawBackGround kind=reflectGet
// prop=graphics；行号是契约——tools/tools/DynAccessScan.hx 的自检期望面
// 同钉，改动同步。
class RedReflectField {
	public function drawBackGround() {
		var sprite:Dynamic = {};
		Reflect.field(sprite, "graphics");
	}
}
