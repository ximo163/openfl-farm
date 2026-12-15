package module.cardsgame;

import openfl.display.Sprite;

/**
 * module.cardsgame.CardsGameWrapper —— CardsGameWrapper.as 逐句对应（issue
 * #245 功能 swf 翻译：签到翻牌）。原版全文即空 Sprite 子类 +
 * [SWF(width="500", height="375", backgroundColor="#869ca7", frameRate="24")]
 * 元数据——swf 壳尺寸声明由资产/构建侧消费（OpenFL 无对应元数据，画面尺寸
 * 由 swf 资产本体携带），类体无任何逻辑，1:1 对应即本空壳。
 * 规格 spec/modules/cards-game-ui.json（cards-game-ui 类条目）。
 * 无纯逻辑面，不设单测（CLAUDE.md 测试规则）。
 */
@:keep
class CardsGameWrapper extends Sprite {
	public function new() {
		super();
	}
}
