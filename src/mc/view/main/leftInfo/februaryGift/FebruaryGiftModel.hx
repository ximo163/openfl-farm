package mc.view.main.leftInfo.februaryGift;

import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;

/**
 * mc.view.main.leftInfo.FebruaryGift.FebruaryGiftModel —— FebruaryGiftModel.as
 * 的签名面 stub（原类归「二月献礼活动」子模块后续片充真身——非 issue #88
 * 范围；#88 命令层 MainCommand.onInGameBuySuccess 的 buyFebruaryGift 分支
 * 经 gi() 读 isBuy9 并派发 FebruaryGiftEvent）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/FebruaryGift/FebruaryGiftModel.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.main.leftInfo.FebruaryGift` 的
 * FebruaryGift 段首字母大写，Haxe 包段必须小写开头——但 Haxe 只允许包段
 * 小写，落 `FebruaryGift` 原段名含大写违反规则，按 windowControl 同款先例
 * 降首字母落 `februaryGift`……（实际包段为目录名——目录沿用 camel 段
 * 先例，见 research/windowControl；deviations 候选）。
 */
@:keep
class FebruaryGiftModel extends EventDispatcher {
	// FebruaryGiftModel.as:14
	public var canClickIcon:Bool = true;

	// FebruaryGiftModel.as:16
	public var isBuy9:Bool = false;

	// FebruaryGiftModel.as:20（原文拼写 intance 族——按 gi 单例惯例落位）
	private static var intance:FebruaryGiftModel;

	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// FebruaryGiftModel.as:24-31
	public static function gi():FebruaryGiftModel {
		if (intance == null) {
			intance = new FebruaryGiftModel();
		}
		return intance;
	}
}
