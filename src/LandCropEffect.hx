package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// LandCropEffect —— plane_v_0.swf 的 SymbolClass 导出符号（char#6，75 帧
// DefineSprite，飞机撒肥的地块全熟特效）。FarmLandsView.hx:697 playLandEffect
// 经 Utils.getMaterial("LandCropEffect") 反射构造后 addChild + play()——
// 编译期零引用，@:keep + dceAnchor 锚住（缺锚与缺类同形：反射恒 null、特效
// 静默不播，issue #302）。
//
// 原类构造器 addFrameScript(74, this.frame75)（legacy/decompiled/plane_v_0/
// scripts/LandCropEffect.as:12），frame75 = if (parent != null)
// parent.removeChild(this)（:15-21）——75 帧特效的末帧自摘，本地化管线丢帧
// 脚本（#58 机制），登记 shim/FrameScriptCompensation 按原 0 基实参回挂，
// 符号侧零额外代码（接线在 SymbolClass.attach）。缺登记的失效形态 = 特效
// 播完不自摘、地块上永久叠一层残影（FishWave frame15 同族）。
@:keep
class LandCropEffect extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "plane_v_0", "LandCropEffect");
	}
}
