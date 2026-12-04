package;

import openfl.display.BitmapData;
import shim.SymbolClass;

// VipIcon —— 黄钻徽标位图（farmui_full_v_40.swf SymbolClass 导出，char#3，
// DefineBitsLossless2）。原版类签名 ctor(param1:int = 13, param2:int = 10)
// 宽高缺省参（VipIcon.as:9——Embed 位图类，Flash 的 new 无视传入宽高、
// 以图像天然像素为准）；消费点 GiftWindow.as:204 的
// `Utils.getClass("VipIcon")` 反射后 `new cls(13,10)` 按两参形态构造。
// 底传 0 全透明、像素由 SymbolClass.bindBitmap 从库图 copyPixels
//（VipL1/RequestError 四图同款纯符号绑定，位图路径）。（#124）
@:keep
class VipIcon extends BitmapData {
	public function new(param1:Int = 13, param2:Int = 10) {
		super(param1, param2, true, 0);
		SymbolClass.bindBitmap(this, "farmui_full_v_40", "VipIcon");
	}
}
