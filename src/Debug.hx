package;

/**
 * Debug —— 根包 Debug.as 的最小签名面 stub（issue #91 后续模块依赖：
 * 原类是 Arthropod 远程调试器 900+ loc，带 socket 连接/密码/过滤器
 * 全套，属主归「牧场场景」片待译）。Pasturelands 只消费静态 log
 * （cleanFarmland 两处 numChildren 打点），落最小面保持调用形态。
 * legacy/decompiled/Master2_v_142/scripts/Debug.as。
 */
@:keep
class Debug {
	// Debug.as（log——原版经 Arthropod 上报远程；独立部署无远程调试
	// 宿主，落 trace 同通道）
	public static function log(param1:Dynamic, param2:Dynamic = null):Dynamic {
		trace(param1);
		return null;
	}
}
