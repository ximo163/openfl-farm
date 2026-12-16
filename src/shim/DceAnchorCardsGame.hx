package shim;

import module.cardsgame.CardsGameController;

// 签到翻牌族 dce 锚块（issue #245，手写——12 条，不走 gen_crop_stage_shims.py
// 的作物族生成器）。锚机制与 SymbolClass.dceAnchor / DceAnchorCropStage 同形：
// 本块 entries() 的返回值被 SymbolClass.bindAny 的合并循环消费（启动链必达），
// 锚数组字面量在「被调用的方法体」里才进 -dce full 产物。eval 是「无资源」
// 环境，整类按同款条件编译排除。
//
// 成员两类：
// 1. module.cardsgame.CardsGameController——翻译真身，但本 issue 是休眠交付
//    （不接线，ModuleCardsGame 壳不动）：全工程零引用，不锚即被裁，立项要求
//    点名锚住。
// 2. 素材符号 shim 11 个——只经反射字符串取用（Utils.getMaterial →
//    Type.resolveClass / 库嵌套实例化的 SymbolUtils.formatClassName 解析），
//    零编译期引用：撞名五件（CardsGameWindow/TurnOverBg1/TurnOverBg2/
//    BoxButton_1/BoxButton_2，库选择见 shim/CardsGameLibs）、活动档专有
//    CardsGameActivityDH、嵌套时间轴 CardsGameWindowActivity_fla.Timeline_7-
//    10/22（帧脚本 stop() 补偿见各 shim 头注与 FrameScriptCompensation 登记）。
#if !eval
class DceAnchorCardsGame {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				CardsGameController,
				CardsGameWindow,
				CardsGameActivityDH,
				TurnOverBg1,
				TurnOverBg2,
				BoxButton_1,
				BoxButton_2,
				cardsGameWindowActivity_fla.Timeline_7,
				cardsGameWindowActivity_fla.Timeline_8,
				cardsGameWindowActivity_fla.Timeline_9,
				cardsGameWindowActivity_fla.Timeline_10,
				cardsGameWindowActivity_fla.Timeline_22
			];
		}
		return anchor;
	}
}
#end
