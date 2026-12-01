package shim;

/**
 * flash.net.LocalConnection 的目标相关等价物（CLAUDE.md：openfl 对
 * LocalConnection 支持不完整，等价物进 shim）。
 *
 * 为什么是空实现：调用点只有两类——
 * 1. module.Main.gc / module.Master2.gc（Main.as:160-171/Master2.as:502-515）：
 *    Flash Player 时代连两次 connect("MoonSpirit") 靠第二次抛错强制 GC 的
 *    hack；openfl/html5 没有这个 GC 通道，也没有跨 swf 的 LocalConnection
 *    语义，等价物就是无操作（调用点自带 try/catch，抛不抛对外行为一致）。
 * 2. Debug.send（Debug.as:88-126）：Arthropod 远程调试器的上报通道，
 *    allowInsecureDomain/allowDomain/addEventListener/send 四件全套。
 *    独立部署里没有 Arthropod 宿主（AIR 调试器）监听，上报无路可去，
 *    等价物同样是无操作——DebugTest 用记录型替身注入 Debug.lc 验证
 *    send 链的调用形态，本 shim 的真身不需要有行为。
 */
class LocalConnection {
	public function new() {}

	public function connect(param1:String):Void {}

	public function close():Void {}

	// Debug.as:95-98 的域许可：无对等语义，空操作
	public function allowInsecureDomain(param1:String):Void {}

	public function allowDomain(param1:String):Void {}

	// Debug.as:101-109 的 STATUS 监听：shim 永不派发事件，登记即丢弃
	public function addEventListener(param1:String, param2:Dynamic):Void {}

	// Debug.as:119 的上报：无 Arthropod 宿主，丢弃（不抛——原版对无宿主
	// 也是静默失败语义）
	public function send(param1:String, param2:String, param3:String, param4:Dynamic, param5:Dynamic):Void {}
}
