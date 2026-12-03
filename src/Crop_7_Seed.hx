package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 作物 7 号（番茄，nc_data.php:6026 id 7 "name":"番茄"）种子小图素材
//（source/core/module/ui/allcrops/Crop_7_Seed.swf 的 SymbolClass 导出符号
// Crop_7_Seed=>char#2，DefineSprite；与 Crop_2_Seed.swf 同族——纯资产 +
// qzone.ui.Crop IDE stub）。消费点：新手礼包条目 GiftItem 的
// MaterialProxy.setContent("1", 7) → requestClass(getSeedName("7")=
// "Crop_7_Seed", setCrop)（MaterialProxy.as:119-120，收获飘字/礼包瓦件的
// 「苗图」位；Crop_2_Seed 同款先例，#110 探针证据：shim 缺席时 requestClass
// 的 getClass 恒 null、苗图位空白）。原版按需网络加载后反射构造；移植版
// 类编译期即注册，素材库由 SymbolClass.bind 按需拉起（库 id 同名）。（#124）
@:keep
class Crop_7_Seed extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Crop_7_Seed", "Crop_7_Seed");
	}
}
