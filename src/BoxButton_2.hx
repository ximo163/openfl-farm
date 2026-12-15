package;

import openfl.display.MovieClip;
import shim.CardsGameLibs;
import shim.SymbolClass;

// 翻牌格按钮 over/down/hitTest 态符号（issue #245）：CardsGameWindow_v_0.swf
// char#6 与 CardsGameWindowActivity_v_0.swf char#6 两库同名导出（撞名分流
// 见 shim/CardsGameLibs 头注）。原版 CardsGameWindowItem.addButton 经
// Utils.getMaterial("BoxButton_2") as Sprite 反射构造
// （legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameWindowItem.as:164），
// 符号脚本类构造器空体、无帧脚本（scripts/BoxButton_2.as 可证），纯符号绑定；
// @:keep + dceAnchor 锚住防裁剪。
@:keep
class BoxButton_2 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, CardsGameLibs.pick(), "BoxButton_2");
	}
}
