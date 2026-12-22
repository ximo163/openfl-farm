package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 狗 95 号素材（source/core/module/ui/dogs/FDog95_v_1.swf
// 的 SymbolClass 导出符号 FDog95=>char#20，dump_swf.php 实测；纯资产 +
// IDE stub 级 ABC，Crop_2_Seed 同族先例）。场景矢量档：NPC 位看门狗 DogRender.hx:62 的 RSLManager.getMaterial("FDog" + this._id) 反射构造。
// 库 id 是 swf 文件名去 .swf 逐字（FDog95_v_1）——与反射键未必同形
//（FDog18/FDog20 族文件名错位先例），符号名才按导出表绑定。
// shim 缺席时 Type.resolveClass 恒 null——看门狗/店铺预览静默
// 消失、不崩不留痕（issue #301 故障形态）。原版按需网络加载后
// 反射构造；移植版类编译期即注册（requestClass 走 getClass 短路），
// 素材库由 SymbolClass.bind 按需拉起。
// 该 swf 另有额外导出（Dog_3=>char#41、Dog_4=>char#36、Dog_5=>char#22、Dog_1=>char#19、Dog_2=>char#8）——无人消费：两条反射链只查本名
// 符号（issue #301 首跑实测）。
// 机械生成：tools/gen_dog_shims.py（issue #301）。
@:keep
class FDog95 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "FDog95_v_1", "FDog95");
	}
}
