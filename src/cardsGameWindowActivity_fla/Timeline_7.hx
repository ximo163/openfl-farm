package cardsGameWindowActivity_fla;

import openfl.display.MovieClip;
import shim.FrameScriptCompensation;

// CardsGameWindowActivity_v_0.swf 的嵌套时间轴符号 char#106（giftMc——实物
// 奖品三帧品图，导出名 CardsGameWindowActivity_fla.Timeline_7，只在活动库、
// 无撞名）。库实例化时经 SymbolUtils.formatClassName + Type.resolveClass
// 解析到本类（包名首字母小写后恰是 Haxe 注册名）。符号脚本类构造器只有
// addFrameScript(0, frame1)、frame1 = stop()（legacy/decompiled/
// CardsGameWindowActivity_v_0/scripts/CardsGameWindowActivity_fla/Timeline_7.as:11-16）：
// 嵌套符号不经 SymbolClass.bind（库直接实例化，时间轴在 super() 里已挂），
// 帧脚本补偿须在构造器里直挂——openfl 首帧评估发生在首个 ENTER_FRAME
// （Timeline.__lastFrameScriptEval 初值 -1），此时登记仍生效；帧 2/3 靠
// 这个 stop() 钉住播放头（3 帧符号，CardsGameWindow.ActivityDHWindow 的
// giftMc.gotoAndStop(dhID) 驱动）。@:keep + dceAnchor 锚住防裁剪。
@:keep
class Timeline_7 extends MovieClip {
	public function new() {
		super();
		FrameScriptCompensation.attach(this, "CardsGameWindowActivity_v_0", "CardsGameWindowActivity_fla.Timeline_7");
	}
}
