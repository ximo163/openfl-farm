package;

import openfl.display.MovieClip;
import shim.CardsGameLibs;
import shim.SymbolClass;

// 翻牌背面底板符号（issue #245）：CardsGameWindow_v_0.swf char#50 与
// CardsGameWindowActivity_v_0.swf char#77 两库同名导出（撞名分流见
// shim/CardsGameLibs 头注）。原版 CardsGameWindowItem.addTurnOverBg(1) 经
// Utils.getMaterial("TurnOverBg1") as Sprite 反射构造
// （legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameWindowItem.as:119），
// 符号脚本类构造器空体、无帧脚本（scripts/TurnOverBg1.as 可证），纯符号绑定；
// @:keep + dceAnchor 锚住防裁剪。
@:keep
class TurnOverBg1 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, CardsGameLibs.pick(), "TurnOverBg1");
	}
}
