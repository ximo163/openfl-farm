// 注入自检绿样本（issue #182，不进 src——门扫描面外的树）：
// `cast(addValue, TextField).width = 100` 是强类型 FInstance 写（typed AST
// 上接收者不是 Dynamic），必须零命中——它若红＝门误伤，自检失败。
// issue 注入自检节原文：「再加一个绿样本 cast(addValue, TextField).width =
// 100，必须不命中」。
class GreenCastWrite {
	public function new() {
		var addValue:Dynamic = {};
		cast(addValue, openfl.text.TextField).width = 100;
	}
}
