package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 狗 98 号素材（source/core/module/ui/dogs/FDog98b.swf
// 的 SymbolClass 导出符号 Dog98=>char#11，dump_swf.php 实测；纯资产 +
// IDE stub 级 ABC，Crop_2_Seed 同族先例）。小店立绘档：MaterialProxy.hx:157 ITEM_TYPE_DOG 支 requestClass("Dog" + id, setDog) 反射构造（URL 键 "FDog"+id 经 GetCropID.idToDogUrl 查 asset_id.s）。
// 库 id 是 swf 文件名去 .swf 逐字（FDog98b）——与反射键未必同形
//（FDog18/FDog20 族文件名错位先例），符号名才按导出表绑定。
// shim 缺席时 Type.resolveClass 恒 null——看门狗/店铺预览静默
// 消失、不崩不留痕（issue #301 故障形态）。原版按需网络加载后
// 反射构造；移植版类编译期即注册（requestClass 走 getClass 短路），
// 素材库由 SymbolClass.bind 按需拉起。
// 该 swf 另有额外导出（Dog98b=>char#10）——无人消费：两条反射链只查本名
// 符号（issue #301 首跑实测）。
// 机械生成：tools/gen_dog_shims.py（issue #301）。
@:keep
class Dog98 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "FDog98b", "Dog98");
	}
}
