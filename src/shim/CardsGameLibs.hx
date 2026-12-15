package shim;

import common.CommonData;
import common.Settings;
import openfl.Assets;

// PORT-NOTE: 签到翻牌窗口素材的「双库撞名」选择器（issue #245）。
// CardsGameWindow/TurnOverBg1/TurnOverBg2/BoxButton_1/BoxButton_2 五个符号名
// 在 CardsGameWindow_v_0.swf 与 CardsGameWindowActivity_v_0.swf 两库都导出
// （dump_swf.php 实查：#48/#50/#52/#8/#6 对 #73/#77/#75/#8/#6）。原版没有
// 撞名问题——Flash 的 ApplicationDomain 全域合并类表，同名类先到先得：
// CardsGameWindow.initalize 按 isCardGameActivity() 选 secondUrl
// （CardsGameWindow.as:250-257），第一个加载进域的 swf 的类定义全会话粘住，
// 后进的同名定义被丢弃。OpenFL 侧类表是编译期固定的 Haxe 类（同名 shim 只
// 有一个），素材必须按库按符号绑定，于是「选哪个库」这个原版由加载时序
// 隐含回答的问题需要在 shim 里显式回答：
//
// 1. 首绑决策复刻 initalize 的分流依据——同一组输入（Settings 的
//    cardActivityStart/cardActivityEnd 与 CommonData.serverTime）同一套
//    严格开区间判定（逻辑与 CardsGameController.isCardGameActivity 同形；
//    控制器里是实例方法，shim 无从借实例，故在这里静态复刻，改动须两边
//    同步）。首绑时机晚于 initalize 但在同一会话窗口内，活动态翻转的边
//    界差异由原版的「整窗按开窗时活动态渲染」语义吸收。
// 2. 一经决定全会话粘住（_chosen 静态记忆）：原版粘性是 ApplicationDomain
//    先到先得的自然结果，这里显式化；同一只窗口生命周期内 _window 与
//    BoxButton/TurnOverBg 的首绑几乎同刻，粘住保证不混库（活动窗的
//    Activity 子树只在活动库有，混库会让活动窗缺件）。
class CardsGameLibs {
	// 全会话粘住的库选择（null = 尚未首绑）
	private static var _chosen:String = null;

	/** 五撞名符号的绑定库 id。活动档素材（CardsGameActivityDH、
	 *  CardsGameWindowActivity_fla.Timeline_*）只在活动库导出，不走这里——
	 *  它们的 shim 直接绑 "CardsGameWindowActivity_v_0"。 */
	public static function pick():String {
		if (_chosen != null) {
			return _chosen;
		}
		// 已加载/加载中的库优先：先于此处发生的 bind（同库其他符号）已经把
		// 库拉起来了，选择跟随它（原版先到先得的同义表达）
		if (Assets.getLibrary("CardsGameWindow_v_0") != null) {
			_chosen = "CardsGameWindow_v_0";
			return _chosen;
		}
		if (Assets.getLibrary("CardsGameWindowActivity_v_0") != null) {
			_chosen = "CardsGameWindowActivity_v_0";
			return _chosen;
		}
		_chosen = isActivity() ? "CardsGameWindowActivity_v_0" : "CardsGameWindow_v_0";
		return _chosen;
	}

	// CardsGameController.isCardGameActivity 的同形静态复刻（判定逻辑出处
	// legacy/decompiled/cards_v_1/scripts/module/cardsgame/
	// CardsGameController.as:29-41）：配置美式串经 As3.dateOf 解析，失败/
	// 缺位得 null（AS3 Invalid Date 的 NaN——比较恒 false），serverTime×1000
	// 严格落在 start/end 开区间内才算活动期
	private static function isActivity():Bool {
		var startS:String = Settings.getInstance().getStringAttribute("cardActivityStart");
		var endS:String = Settings.getInstance().getStringAttribute("cardActivityEnd");
		var start:Float = Math.NaN;
		var end:Float = Math.NaN;
		var sd = As3.dateOf(startS);
		if (sd != null) {
			start = sd.getTime();
		}
		var ed = As3.dateOf(endS);
		if (ed != null) {
			end = ed.getTime();
		}
		// *1000.0 而非 *1000——eval 解释器对 Int 表示的 Float 值乘 Int 字面量
		// 会按 Int32 回绕（FarmLand.hx:201 同款先例），*1000.0 强制 double 乘
		var now:Float = CommonData.serverTime * 1000.0;
		return start < now && now < end;
	}
}
