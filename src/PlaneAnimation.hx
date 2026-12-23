package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// PlaneAnimation —— plane_v_0.swf 的 SymbolClass 导出符号（char#308，30 帧
// DefineSprite，飞机飞过农田的整屏动画）。FarmLandsView.hx:211
// onPlayPlaneAnimation 经 Utils.getMaterial("PlaneAnimation") 反射构造后
// addChild + TweenLite.from 驱动飞入（EVENT_PLAY_PLANE 由 FarmLandModel.hx:353
// 撒肥 CGI 应答派发）——编译期零引用，@:keep + dceAnchor 锚住（issue #302）。
// 原类构造器空、零 addFrameScript（legacy/decompiled/plane_v_0/scripts/
// PlaneAnimation.as:9），无帧脚本登记义务。
@:keep
class PlaneAnimation extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "plane_v_0", "PlaneAnimation");
	}
}
