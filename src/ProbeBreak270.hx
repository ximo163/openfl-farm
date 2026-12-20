// 探针件（#270 android 红自动开工单实弹验证用）：故意类型错——必被编译。
// 挂进入口 Main（探针分支专用），语法层无效是因为未引用类根本不进编译
// 清单（首轮探针实证：ProbeBreak270 全日志零命中、构建照绿）；改成入口
// 直接引用 + 静态初始化类型错，编译必红。永不进 main。
package;

class ProbeBreak270 {
	// Int 加 String 的类型错——haxe 编译期必拒
	public static var TRIGGER:Int = "not an int";
}
