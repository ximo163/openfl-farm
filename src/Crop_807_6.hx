package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 作物 807 号第 6 档生长素材（legacy/deploy/QFarmFlash/source/core/module/ui/allcrops/Crop_807_4.swf
// 的 SymbolClass 导出符号 Crop_807_6=>char#3，dump_swf.php 实测；纯资产 +
// IDE stub 级 ABC，Crop_2_1 同族先例）。消费点：Crop.setState 自家分支
// requestClass("Crop_807_6", onCropLoaded, getCropUrl(807, step))
// （Crop.hx:108 = Crop.as:74-124）——shim 缺席时 requestClass 的 getClass
// 恒 null、RSLLoader._urls 去重吞掉二次加载，onCropLoaded 永不回调：
// 地里看不见作物本体、「可摘」标记照常（issue #181 真机症状）。原版按需
// 网络加载后反射构造；移植版类编译期即注册（requestClass 走 getClass 短路），
// 素材库由 SymbolClass.bind 按需拉起。
// 库 id 与类名不同名：第 6 档类名配 getCropUrl 的 6→4 折叠库（GetCropID.
// hx:161-162，Crop_1_6 配 Crop_1_4 先例）。
// 机械生成：tools/gen_crop_stage_shims.py（issue #181）。
@:keep
class Crop_807_6 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Crop_807_4", "Crop_807_6");
	}
}
