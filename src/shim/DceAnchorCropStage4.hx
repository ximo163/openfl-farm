package shim;

// 生长档族 dce 锚块（// issue #215，机械生成：tools/gen_crop_stage_shims.py，
// 幂等只补差集）。为什么不在 SymbolClass.dceAnchor 单数组里：族并进后
// 单数组 3918 条类引用让 SymbolClass.cpp 成为巨型 TU，NDK clang-17（hxcpp
// 6.0.0-rc.2）编 ~60s 后确定性段错误、android CI 红（run 48199072919 首跑
// +重跑同形；1138 条时代 green）——族级锚一律分块，每块 ≤800（生成器
// CHUNK_CAP），当前块满另开新块。块内条目 = 非异常可达类名全集
// （nc_data.php crops 表 × asset_id 推导）+ 公共分支两个手写先行件，
// 按类名序切块；dump 实测异常条目不建 shim 也不锚（原版同样拿不到类，
// test/CropStageLibrariesTest.hx 的 ANOMALIES 钉死）。
// 锚机制与 SymbolClass.dceAnchor 同形：Haxe 只编译从 main 可达的类型，
// 符号 shim 只经反射字符串取用（requestClass → Type.resolveClass），
// 零引用的 @:keep 类不进 -dce full 产物——锚数组字面量必须放在被调用
// 的静态方法体内（entries() 的返回值被 SymbolClass.bindAny 的合并循环
// 消费，链：bindAny（启动链必达）→ 本类 entries() → 族内 shim 类），
// 裸静态数组零读取时可能连初始化一起被裁。eval 是「无资源」环境（单测
// 以素材缺失为前提断言），整类按 dceAnchor 同款条件编译排除，族锚不进
// eval 类型表。对账门：test/CropStageLibrariesTest.hx 不变式 9-12。
#if !eval
class DceAnchorCropStage4 {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				Crop_854_6, Crop_855_0, Crop_855_1, Crop_855_2, Crop_855_3, Crop_855_6,
				Crop_856_0, Crop_856_1, Crop_856_2, Crop_856_3, Crop_856_6, Crop_857_0,
				Crop_857_1, Crop_857_2, Crop_857_3, Crop_857_6, Crop_858_0, Crop_858_1,
				Crop_858_2, Crop_858_3, Crop_858_6, Crop_859_0, Crop_859_1, Crop_859_2,
				Crop_859_3, Crop_859_6, Crop_85_0, Crop_85_1, Crop_85_2, Crop_85_3,
				Crop_861_0, Crop_861_1, Crop_861_2, Crop_861_3, Crop_861_6, Crop_862_0,
				Crop_862_1, Crop_862_2, Crop_862_3, Crop_862_6, Crop_863_0, Crop_863_1,
				Crop_863_2, Crop_863_3, Crop_863_6, Crop_864_0, Crop_864_1, Crop_864_2,
				Crop_864_3, Crop_864_6, Crop_865_0, Crop_865_1, Crop_865_2, Crop_865_3,
				Crop_865_6, Crop_866_0, Crop_866_1, Crop_866_2, Crop_866_3, Crop_866_6,
				Crop_86_0, Crop_86_1, Crop_86_2, Crop_86_3, Crop_871_0, Crop_871_1,
				Crop_871_2, Crop_871_3, Crop_871_6, Crop_87_0, Crop_87_1, Crop_87_2,
				Crop_87_3, Crop_883_0, Crop_883_1, Crop_883_2, Crop_883_3, Crop_883_6,
				Crop_884_0, Crop_884_1, Crop_884_2, Crop_884_3, Crop_884_6, Crop_887_0,
				Crop_887_1, Crop_887_2, Crop_887_3, Crop_887_6, Crop_888_0, Crop_888_1,
				Crop_888_2, Crop_888_3, Crop_888_6, Crop_889_0, Crop_889_1, Crop_889_2,
				Crop_889_3, Crop_889_6, Crop_88_0, Crop_88_1, Crop_88_2, Crop_88_3,
				Crop_890_0, Crop_890_1, Crop_890_2, Crop_890_3, Crop_890_6, Crop_894_0,
				Crop_894_1, Crop_894_2, Crop_894_3, Crop_894_6, Crop_895_0, Crop_895_1,
				Crop_895_2, Crop_895_3, Crop_895_6, Crop_896_0, Crop_896_1, Crop_896_2,
				Crop_896_3, Crop_896_6, Crop_897_0, Crop_897_1, Crop_897_2, Crop_897_3,
				Crop_897_6, Crop_898_0, Crop_898_1, Crop_898_2, Crop_898_3, Crop_898_6,
				Crop_899_0, Crop_899_1, Crop_899_2, Crop_899_3, Crop_899_6, Crop_89_0,
				Crop_89_1, Crop_89_2, Crop_89_3, Crop_8_1, Crop_8_2, Crop_8_3,
				Crop_900_0, Crop_900_1, Crop_900_2, Crop_900_3, Crop_900_6, Crop_901_0,
				Crop_901_1, Crop_901_2, Crop_901_3, Crop_901_6, Crop_902_0, Crop_902_1,
				Crop_902_2, Crop_902_3, Crop_902_6, Crop_903_0, Crop_903_1, Crop_903_2,
				Crop_903_3, Crop_903_6, Crop_904_0, Crop_904_1, Crop_904_2, Crop_904_3,
				Crop_904_6, Crop_905_0, Crop_905_1, Crop_905_2, Crop_905_3, Crop_905_6,
				Crop_906_0, Crop_906_1, Crop_906_2, Crop_906_3, Crop_906_6, Crop_907_0,
				Crop_907_1, Crop_907_2, Crop_907_3, Crop_907_6, Crop_908_0, Crop_908_1,
				Crop_908_2, Crop_908_3, Crop_908_6, Crop_909_0, Crop_909_1, Crop_909_2,
				Crop_909_3, Crop_909_6, Crop_90_0, Crop_90_1, Crop_90_2, Crop_90_3,
				Crop_910_0, Crop_910_1, Crop_910_2, Crop_910_3, Crop_910_6, Crop_911_0,
				Crop_911_1, Crop_911_2, Crop_911_3, Crop_911_6, Crop_912_0, Crop_912_1,
				Crop_912_2, Crop_912_3, Crop_912_6, Crop_913_0, Crop_913_1, Crop_913_2,
				Crop_913_3, Crop_913_6, Crop_914_0, Crop_914_1, Crop_914_2, Crop_914_3,
				Crop_914_6, Crop_915_0, Crop_915_1, Crop_915_2, Crop_915_3, Crop_915_6,
				Crop_916_0, Crop_916_1, Crop_916_2, Crop_916_3, Crop_916_6, Crop_917_0,
				Crop_917_1, Crop_917_2, Crop_917_3, Crop_917_6, Crop_918_0, Crop_918_1,
				Crop_918_2, Crop_918_3, Crop_918_6, Crop_919_0, Crop_919_1, Crop_919_2,
				Crop_919_3, Crop_919_6, Crop_91_0, Crop_91_1, Crop_91_2, Crop_91_3,
				Crop_920_0, Crop_920_1, Crop_920_2, Crop_920_3, Crop_920_6, Crop_921_0,
				Crop_921_1, Crop_921_2, Crop_921_3, Crop_921_6, Crop_922_0, Crop_922_1,
				Crop_922_2, Crop_922_3, Crop_922_6, Crop_923_0, Crop_923_1, Crop_923_2,
				Crop_923_3, Crop_923_6, Crop_924_0, Crop_924_1, Crop_924_2, Crop_924_3,
				Crop_924_6, Crop_92_1, Crop_92_2, Crop_92_3, Crop_933_0, Crop_933_1,
				Crop_933_2, Crop_933_3, Crop_933_6, Crop_934_0, Crop_934_1, Crop_934_2,
				Crop_934_3, Crop_934_6, Crop_935_0, Crop_935_1, Crop_935_2, Crop_935_3,
				Crop_935_6, Crop_936_0, Crop_936_1, Crop_936_2, Crop_936_3, Crop_936_6,
				Crop_937_0, Crop_937_1, Crop_937_2, Crop_937_3, Crop_937_6, Crop_938_0,
				Crop_938_1, Crop_938_2, Crop_938_3, Crop_938_6, Crop_939_0, Crop_939_1,
				Crop_939_2, Crop_939_3, Crop_939_6, Crop_93_0, Crop_93_1, Crop_93_2,
				Crop_93_3, Crop_940_0, Crop_940_1, Crop_940_2, Crop_940_3, Crop_940_6,
				Crop_941_0, Crop_941_1, Crop_941_2, Crop_941_3, Crop_941_6, Crop_942_0,
				Crop_942_1, Crop_942_2, Crop_942_3, Crop_942_6, Crop_94_1, Crop_94_2,
				Crop_94_3, Crop_951_0, Crop_951_1, Crop_951_2, Crop_951_3, Crop_951_6,
				Crop_952_0, Crop_952_1, Crop_952_2, Crop_952_3, Crop_952_6, Crop_953_0,
				Crop_953_1, Crop_953_2, Crop_953_3, Crop_953_6, Crop_954_0, Crop_954_1,
				Crop_954_2, Crop_954_3, Crop_954_6, Crop_955_0, Crop_955_1, Crop_955_2,
				Crop_955_3, Crop_955_6, Crop_956_0, Crop_956_1, Crop_956_2, Crop_956_3,
				Crop_956_6, Crop_95_1, Crop_95_2, Crop_95_3, Crop_96_1, Crop_96_2,
				Crop_96_3, Crop_97_1, Crop_97_2, Crop_97_3, Crop_98_1, Crop_98_2,
				Crop_98_3, Crop_99_1, Crop_99_2, Crop_99_3, Crop_9_1, Crop_9_2,
				Crop_9_3,
			];
		}
		return anchor;
	}
}
#end
