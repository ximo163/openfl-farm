package;

import openfl.display.MovieClip;
import shim.CardsGameLibs;
import shim.SymbolClass;

// 翻牌中奖底板符号（issue #245）：CardsGameWindow_v_0.swf char#52 与
// CardsGameWindowActivity_v_0.swf char#75 两库同名导出（撞名分流见
// shim/CardsGameLibs 头注）。原版 CardsGameWindowItem.addTurnOverBg(2) 经
// Utils.getMaterial("TurnOverBg2") as Sprite 反射构造
// （legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameWindowItem.as:121），
// 符号脚本类构造器空体、无帧脚本（scripts/TurnOverBg2.as 可证），纯符号绑定；
// @:keep + dceAnchor 锚住防裁剪。
@:keep
class TurnOverBg2 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, CardsGameLibs.pick(), "TurnOverBg2");
	}
}
