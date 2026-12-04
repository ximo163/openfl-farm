package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 作物 1006 号种子小图素材（legacy/deploy/QFarmFlash/source/core/module/ui/allcrops/Crop_1006_Seed.swf
// 的 SymbolClass 导出符号 Crop_1006_Seed=>char#4，dump_swf.php 实测；纯资产 +
// IDE stub 级 ABC，Crop_2_Seed 同族先例）。消费点：背包种子瓦片/商店
// 种子瓦/播种光标的 MaterialProxy.setContent →
// requestClass(getSeedName(1006)="Crop_1006_Seed", setCrop)
// （MaterialProxy.hx:120）——shim 缺席时 requestClass 的 getClass 恒
// null、RSLLoader._urls 去重吞掉二次加载，setCrop 永不回调：种子瓦
// 「加载中」卡死、点击被 PackItem.onChildClick 守卫吞掉（issue #139）。
// 原版按需网络加载后反射构造；移植版类编译期即注册（requestClass 走
// getClass 短路），素材库由 SymbolClass.bind 按需拉起（库 id 同名）。
// 该 swf 另有额外导出（黄金竖琴=>char#2）——无人消费，MaterialProxy 只查本名
// 符号，按需加载以库名+符号名取用，不冲突（issue #139 首跑实测）。
// 本 swf 无 qzone.ui.Crop IDE stub 导出（dump_swf.php 实测，族内
// 少数；stub 无人翻也不需要——同形状 Crop_1_0 先例）。
// 机械生成：tools/gen_seed_shims.py（issue #139）。
@:keep
class Crop_1006_Seed extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "Crop_1006_Seed", "Crop_1006_Seed");
	}
}
