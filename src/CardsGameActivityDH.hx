package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 实物卡兑换码窗符号（issue #245）：只在 CardsGameWindowActivity_v_0.swf
// 导出（char#118，常规库无此符号——无撞名分流，直绑）。原版
// CardsGameWindow.ActivityDHWindow 经 Utils.getMaterial("CardsGameActivityDH")
// as MovieClip 反射构造（legacy/decompiled/cards_v_1/scripts/module/
// cardsgame/CardsGameWindow.as:262），符号脚本类构造器空体、无帧脚本
// （scripts/CardsGameActivityDH.as 可证），纯符号绑定；@:keep + dceAnchor
// 锚住防裁剪。
@:keep
class CardsGameActivityDH extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "CardsGameWindowActivity_v_0", "CardsGameActivityDH");
	}
}
