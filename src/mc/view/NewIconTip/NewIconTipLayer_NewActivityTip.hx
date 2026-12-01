package mc.view.NewIconTip;

import openfl.display.DisplayObject;
import openfl.display.MovieClip;

/**
 * mc.view.NewIconTip.NewIconTipLayer_NewActivityTip ——
 * NewIconTipLayer_NewActivityTip.as 逐句对应（issue #93 write-tests）。
 * 原版是 [Embed(source="/_assets/assets.swf", symbol="symbol9")] 的
 * flex 嵌入素材类（mx.core.MovieClipAsset），tipMc/bg/tip 三个
 * DisplayObject 公开位由 flex 框架按时间轴具名子件绑定。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipLayer_NewActivityTip.as。
 *
 * PORT-NOTE: openfl 无 mx.core.MovieClipAsset——落 MovieClip 子类
 * （SymbolClass 绑定族同型的编译形态）；assets.swf 的 symbol9 素材接入
 * 待真身片按素材库裁决。三公开位保持字段声明——原文由框架绑定，
 * 翻译面按位初值 null 直译。
 * 素材类——无逻辑可掷，ctor 即真身。
 */
@:keep
class NewIconTipLayer_NewActivityTip extends MovieClip {
	// NewIconTipLayer_NewActivityTip.as:9-13
	public var tipMc:DisplayObject;
	public var bg:DisplayObject;
	public var tip:DisplayObject;

	public function new() {
		super();
	}
}
