package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 作物 2 号（白萝卜）种子小图素材（source/core/module/ui/allcrops/
// Crop_2_Seed.swf 的 SymbolClass 导出符号 Crop_2_Seed=>char#2；nc_data.php:6021
// cId=2 的 asset_id.s="2255" → 种子档 URL，探针期 "/lib/Crop_2_Seed.zip"）。
// 消费点：收获飘字 HarvestAnimation.setContent("1", cId) → MaterialProxy
// requestClass(getSeedName(cId)="Crop_2_Seed", setCrop)（MaterialProxy.as:119-120，
// #110 探针证据：库加载 done 后 getClass 恒 null、setCrop 永不回调——缺本类
// 即飘字「苗图」位空白）。原版按需网络加载后反射构造；移植版类编译期即注册
//（requestClass 走 getClass 短路），素材库由 SymbolClass.bind 按需拉起
//（库 id 同名，Crop_2_3 同款先例）。
@:keep
class Crop_2_Seed extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Crop_2_Seed", "Crop_2_Seed");
	}
}
