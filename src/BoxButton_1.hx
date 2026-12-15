package;

import openfl.display.MovieClip;
import shim.CardsGameLibs;
import shim.SymbolClass;

// 翻牌格按钮 up 态符号（issue #245）：CardsGameWindow_v_0.swf char#8 与
// CardsGameWindowActivity_v_0.swf char#8 两库同名导出（撞名分流见
// shim/CardsGameLibs 头注）。原版 CardsGameWindowItem.addButton 经
// Utils.getMaterial("BoxButton_1") as Sprite 反射构造
// （legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameWindowItem.as:163），
// 符号脚本类构造器空体、无帧脚本（scripts/BoxButton_1.as 可证），纯符号绑定；
// @:keep + dceAnchor 锚住防裁剪。
@:keep
class BoxButton_1 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, CardsGameLibs.pick(), "BoxButton_1");
	}
}
