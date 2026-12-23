package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// FertilizerVeryVeryFastP —— Fertilizer_v_7.swf 的 SymbolClass 导出符号（char#78，
// DefineSprite）：道具图。MaterialProxy ITEM_TYPE_TOOL 系按
// GetCropID._toolList 的素材名反射取图——setTool 里 Utils.getMaterial
// 拿不到类就回落 `new Sprite()` 空壳（MaterialProxy.as:397-404），shim
// 缺席即背包/商店图标静默空白（issue #322 现象）。requestClass 按需构造
//（MaterialProxy.hx setContent/setTool 链；Fertilizer/FishFood_1 同库
// 同款先例）。反编译类体为空 Embed stub、无帧脚本（#322 清查）。
@:keep
class FertilizerVeryVeryFastP extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Fertilizer_v_7", "FertilizerVeryVeryFastP");
	}
}
