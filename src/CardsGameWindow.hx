package;

import openfl.display.MovieClip;
import shim.CardsGameLibs;
import shim.SymbolClass;

// 签到翻牌窗口素材符号（issue #245）：CardsGameWindow_v_0.swf char#48 与
// CardsGameWindowActivity_v_0.swf char#73 两库同名导出（撞名分流见
// shim/CardsGameLibs 头注）。原版 CardsGameWindow.addWindow 经
// Utils.getMaterial("CardsGameWindow") as MovieClip 反射构造
// （legacy/decompiled/cards_v_1/scripts/module/cardsgame/CardsGameWindow.as:420），
// 符号自带脚本类（scripts/CardsGameWindow.as）只有帧脚本——frame1 给
// closeBtn/yellowBtn/yellowBtn_vip 挂 CLICK 转发 "closeCardsGameWindow"/
// "openVipLink"（两库同文），无其他构造逻辑，故这里只绑符号，帧脚本由
// FrameScriptCompensation 登记回挂；@:keep + dceAnchor 锚住防裁剪。
@:keep
class CardsGameWindow extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, CardsGameLibs.pick(), "CardsGameWindow");
	}
}
