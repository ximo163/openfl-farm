package cardsGameWindowActivity_fla;

import openfl.display.MovieClip;
import shim.FrameScriptCompensation;

// CardsGameWindowActivity_v_0.swf 的嵌套时间轴符号 char#67（giftBtn 的
// 三态帧组——1 可领/已领、2 天数不足，导出名 CardsGameWindowActivity_fla.
// Timeline_22，只在活动库、无撞名）。库实例化时经 SymbolUtils.
// formatClassName + Type.resolveClass 解析到本类。符号脚本类构造器只有
// addFrameScript(0, frame1)、frame1 = stop()（legacy/decompiled/
// CardsGameWindowActivity_v_0/scripts/CardsGameWindowActivity_fla/
// Timeline_22.as:11-16）：3 帧符号，CardsGameWindow.addWindow 活动段
// giftBtn1-3 的 gotoAndStop(1)/(2) 三态驱动，stop() 钉住播放头防自动
// 滚帧；嵌套符号不经 SymbolClass.bind，帧脚本补偿在构造器里直挂（首帧
// 评估在首个 ENTER_FRAME，登记仍生效）。@:keep + dceAnchor 锚住防裁剪。
@:keep
class Timeline_22 extends MovieClip {
	public function new() {
		super();
		FrameScriptCompensation.attach(this, "CardsGameWindowActivity_v_0", "CardsGameWindowActivity_fla.Timeline_22");
	}
}
