package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 作物 584 号第 3 档生长素材（legacy/deploy/QFarmFlash/source/core/module/ui/allcrops/Crop_584_3.swf
// 的 SymbolClass 导出符号 Crop_584_3=>char#50，dump_swf.php 实测；纯资产 +
// IDE stub 级 ABC，Crop_2_1 同族先例）。消费点：Crop.setState 自家分支
// requestClass("Crop_584_3", onCropLoaded, getCropUrl(584, step))
// （Crop.hx:108 = Crop.as:74-124）——shim 缺席时 requestClass 的 getClass
// 恒 null、RSLLoader._urls 去重吞掉二次加载，onCropLoaded 永不回调：
// 地里看不见作物本体、「可摘」标记照常（issue #181 真机症状）。原版按需
// 网络加载后反射构造；移植版类编译期即注册（requestClass 走 getClass 短路），
// 素材库由 SymbolClass.bind 按需拉起。
// 该 swf 另有额外导出（Crop_193_Seed=>char#2）——无人消费，Crop.setState 只查本名符号
// （issue #181 首跑实测）。
// 机械生成：tools/gen_crop_stage_shims.py（issue #181）。
@:keep
class Crop_584_3 extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Crop_584_3", "Crop_584_3");
	}
}
