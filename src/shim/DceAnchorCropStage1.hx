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
class DceAnchorCropStage1 {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				Crop_1000_1, Crop_1000_2, Crop_1000_3, Crop_1001_1, Crop_1001_2, Crop_1001_3,
				Crop_1002_1, Crop_1002_2, Crop_1002_3, Crop_1003_1, Crop_1003_2, Crop_1003_3,
				Crop_1004_1, Crop_1004_2, Crop_1004_3, Crop_1005_1, Crop_1005_2, Crop_1005_3,
				Crop_1006_1, Crop_1006_2, Crop_1006_3, Crop_1007_1, Crop_1007_2, Crop_1007_3,
				Crop_1008_1, Crop_1008_2, Crop_1008_3, Crop_1009_1, Crop_1009_2, Crop_1009_3,
				Crop_100_0, Crop_100_1, Crop_100_2, Crop_100_3, Crop_1010_1, Crop_1010_2,
				Crop_1010_3, Crop_1011_1, Crop_1011_2, Crop_1011_3, Crop_1012_1, Crop_1012_2,
				Crop_1012_3, Crop_1013_1, Crop_1013_2, Crop_1013_3, Crop_1014_1, Crop_1014_2,
				Crop_1014_3, Crop_1015_1, Crop_1015_2, Crop_1015_3, Crop_1016_1, Crop_1016_2,
				Crop_1016_3, Crop_1017_0, Crop_1017_1, Crop_1017_2, Crop_1017_3, Crop_1018_1,
				Crop_1018_2, Crop_1018_3, Crop_1019_1, Crop_1019_2, Crop_1019_3, Crop_101_1,
				Crop_101_2, Crop_101_3, Crop_1020_1, Crop_1020_2, Crop_1020_3, Crop_1021_1,
				Crop_1021_2, Crop_1021_3, Crop_1022_1, Crop_1022_2, Crop_1022_3, Crop_1023_1,
				Crop_1023_2, Crop_1023_3, Crop_1024_0, Crop_1024_1, Crop_1024_2, Crop_1024_3,
				Crop_1025_1, Crop_1025_2, Crop_1025_3, Crop_1026_1, Crop_1026_2, Crop_1026_3,
				Crop_1027_1, Crop_1027_2, Crop_1027_3, Crop_1028_0, Crop_1028_1, Crop_1028_2,
				Crop_1028_3, Crop_1029_0, Crop_1029_1, Crop_1029_2, Crop_1029_3, Crop_102_1,
				Crop_102_2, Crop_102_3, Crop_1030_0, Crop_1030_1, Crop_1030_2, Crop_1030_3,
				Crop_1031_0, Crop_1031_1, Crop_1031_2, Crop_1031_3, Crop_1032_0, Crop_1032_1,
				Crop_1032_2, Crop_1032_3, Crop_1033_0, Crop_1033_1, Crop_1033_2, Crop_1033_3,
				Crop_1034_0, Crop_1034_1, Crop_1034_2, Crop_1034_3, Crop_1035_0, Crop_1035_1,
				Crop_1035_2, Crop_1035_3, Crop_1036_0, Crop_1036_1, Crop_1036_2, Crop_1036_3,
				Crop_1037_0, Crop_1037_1, Crop_1037_2, Crop_1037_3, Crop_1038_1, Crop_1038_2,
				Crop_1038_3, Crop_1039_1, Crop_1039_2, Crop_1039_3, Crop_103_1, Crop_103_2,
				Crop_103_3, Crop_1040_1, Crop_1040_2, Crop_1040_3, Crop_1041_1, Crop_1041_2,
				Crop_1041_3, Crop_1042_1, Crop_1042_2, Crop_1042_3, Crop_1043_1, Crop_1043_2,
				Crop_1043_3, Crop_1044_1, Crop_1044_2, Crop_1044_3, Crop_1045_1, Crop_1045_2,
				Crop_1045_3, Crop_1046_1, Crop_1046_2, Crop_1046_3, Crop_1047_1, Crop_1047_2,
				Crop_1047_3, Crop_1048_0, Crop_1048_1, Crop_1048_2, Crop_1048_3, Crop_104_1,
				Crop_104_2, Crop_104_3, Crop_105_1, Crop_105_2, Crop_105_3, Crop_106_1,
				Crop_106_2, Crop_106_3, Crop_107_1, Crop_107_2, Crop_107_3, Crop_108_1,
				Crop_108_2, Crop_108_3, Crop_109_1, Crop_109_2, Crop_109_3, Crop_10_1,
				Crop_10_2, Crop_10_3, Crop_110_1, Crop_110_2, Crop_110_3, Crop_111_1,
				Crop_111_2, Crop_111_3, Crop_112_1, Crop_112_2, Crop_112_3, Crop_113_1,
				Crop_113_2, Crop_113_3, Crop_114_1, Crop_114_2, Crop_114_3, Crop_115_0,
				Crop_115_1, Crop_115_2, Crop_115_3, Crop_115_6, Crop_116_1, Crop_116_2,
				Crop_116_3, Crop_117_1, Crop_117_2, Crop_117_3, Crop_118_0, Crop_118_1,
				Crop_118_2, Crop_118_3, Crop_119_1, Crop_119_2, Crop_119_3, Crop_11_1,
				Crop_11_2, Crop_11_3, Crop_121_1, Crop_121_2, Crop_121_3, Crop_122_1,
				Crop_122_2, Crop_122_3, Crop_123_1, Crop_123_2, Crop_123_3, Crop_124_1,
				Crop_124_2, Crop_124_3, Crop_125_1, Crop_125_2, Crop_125_3, Crop_126_1,
				Crop_126_2, Crop_126_3, Crop_128_0, Crop_128_1, Crop_128_2, Crop_128_3,
				Crop_129_1, Crop_129_2, Crop_129_3, Crop_130_1, Crop_130_2, Crop_130_3,
				Crop_131_1, Crop_131_2, Crop_131_3, Crop_132_0, Crop_132_1, Crop_132_2,
				Crop_132_3, Crop_132_6, Crop_133_1, Crop_133_2, Crop_133_3, Crop_134_1,
				Crop_134_2, Crop_134_3, Crop_135_1, Crop_135_2, Crop_135_3, Crop_136_1,
				Crop_136_2, Crop_136_3, Crop_137_1, Crop_137_2, Crop_137_3, Crop_138_1,
				Crop_138_2, Crop_138_3, Crop_139_0, Crop_139_1, Crop_139_2, Crop_139_3,
				Crop_13_0, Crop_13_1, Crop_13_2, Crop_13_3, Crop_140_0, Crop_140_1,
				Crop_140_2, Crop_140_3, Crop_141_1, Crop_141_2, Crop_141_3, Crop_142_1,
				Crop_142_2, Crop_142_3, Crop_143_1, Crop_143_2, Crop_143_3, Crop_144_1,
				Crop_144_2, Crop_144_3, Crop_145_1, Crop_145_2, Crop_145_3, Crop_146_1,
				Crop_146_2, Crop_146_3, Crop_147_1, Crop_147_2, Crop_147_3, Crop_148_1,
				Crop_148_2, Crop_148_3, Crop_14_1, Crop_14_2, Crop_14_3, Crop_150_1,
				Crop_150_2, Crop_150_3, Crop_151_1, Crop_151_2, Crop_151_3, Crop_152_1,
				Crop_152_2, Crop_152_3, Crop_153_1, Crop_153_2, Crop_153_3, Crop_154_0,
				Crop_154_1, Crop_154_2, Crop_154_3, Crop_158_1, Crop_158_2, Crop_158_3,
				Crop_159_1, Crop_159_2, Crop_159_3, Crop_15_0, Crop_15_1, Crop_15_2,
				Crop_15_3, Crop_160_1, Crop_160_2, Crop_160_3, Crop_161_1, Crop_161_2,
				Crop_161_3, Crop_162_1, Crop_162_2, Crop_162_3, Crop_163_0, Crop_163_1,
				Crop_163_2, Crop_163_3, Crop_163_6, Crop_164_1, Crop_164_2, Crop_164_3,
				Crop_165_1, Crop_165_2, Crop_165_3, Crop_166_1, Crop_166_2, Crop_166_3,
				Crop_167_1, Crop_167_2, Crop_167_3, Crop_168_1, Crop_168_2, Crop_168_3,
				Crop_169_1, Crop_169_2, Crop_169_3, Crop_16_0, Crop_16_1, Crop_16_2,
				Crop_16_3, Crop_170_1, Crop_170_2, Crop_170_3, Crop_171_1, Crop_171_2,
				Crop_171_3, Crop_172_1, Crop_172_2, Crop_172_3, Crop_173_1, Crop_173_2,
				Crop_173_3, Crop_174_1, Crop_174_2, Crop_174_3, Crop_175_1, Crop_175_2,
				Crop_175_3, Crop_176_1, Crop_176_2, Crop_176_3, Crop_177_1, Crop_177_2,
				Crop_177_3, Crop_178_1, Crop_178_2, Crop_178_3, Crop_179_0, Crop_179_1,
				Crop_179_2, Crop_179_3, Crop_17_1, Crop_17_2, Crop_17_3, Crop_180_1,
				Crop_180_2, Crop_180_3, Crop_181_1, Crop_181_2, Crop_181_3, Crop_182_1,
				Crop_182_2, Crop_182_3, Crop_183_1, Crop_183_2, Crop_183_3, Crop_184_0,
				Crop_184_1, Crop_184_2, Crop_184_3, Crop_184_6, Crop_185_1, Crop_185_2,
				Crop_185_3, Crop_186_1, Crop_186_2, Crop_186_3, Crop_187_1, Crop_187_2,
				Crop_187_3, Crop_188_1, Crop_188_2, Crop_188_3, Crop_189_1, Crop_189_2,
				Crop_189_3, Crop_18_1, Crop_18_2, Crop_18_3, Crop_190_1, Crop_190_2,
				Crop_190_3, Crop_191_1, Crop_191_2, Crop_191_3, Crop_192_1, Crop_192_2,
				Crop_192_3, Crop_193_0, Crop_193_1, Crop_193_2, Crop_193_3, Crop_193_6,
				Crop_194_1, Crop_194_2, Crop_194_3, Crop_195_1, Crop_195_2, Crop_195_3,
				Crop_197_1, Crop_197_2, Crop_197_3, Crop_198_1, Crop_198_2, Crop_198_3,
				Crop_19_1, Crop_19_2, Crop_19_3, Crop_1_0, Crop_1_1, Crop_1_2,
				Crop_1_3, Crop_1_6, Crop_200_0, Crop_200_1, Crop_200_2, Crop_200_3,
				Crop_200_6, Crop_201_0, Crop_201_1, Crop_201_2, Crop_201_3, Crop_202_0,
				Crop_202_1, Crop_202_2, Crop_202_3, Crop_202_6, Crop_203_1, Crop_203_2,
				Crop_203_3, Crop_204_1, Crop_204_2, Crop_204_3, Crop_205_1, Crop_205_2,
				Crop_205_3, Crop_206_1, Crop_206_2, Crop_206_3, Crop_207_1, Crop_207_2,
				Crop_207_3, Crop_208_1, Crop_208_2, Crop_208_3, Crop_209_1, Crop_209_2,
				Crop_209_3, Crop_20_0, Crop_20_1, Crop_20_2, Crop_20_3, Crop_210_1,
				Crop_210_2, Crop_210_3, Crop_211_1, Crop_211_2, Crop_211_3, Crop_212_1,
				Crop_212_2, Crop_212_3, Crop_218_0, Crop_218_1, Crop_218_2, Crop_218_3,
				Crop_219_1, Crop_219_2, Crop_219_3, Crop_21_1, Crop_21_2, Crop_21_3,
				Crop_220_0, Crop_220_1, Crop_220_2, Crop_220_3, Crop_221_1, Crop_221_2,
				Crop_221_3, Crop_222_0, Crop_222_1, Crop_222_2, Crop_222_3, Crop_223_1,
				Crop_223_2, Crop_223_3, Crop_224_1, Crop_224_2, Crop_224_3, Crop_225_1,
				Crop_225_2, Crop_225_3, Crop_226_1, Crop_226_2, Crop_226_3, Crop_227_1,
				Crop_227_2, Crop_227_3, Crop_228_0, Crop_228_1, Crop_228_2, Crop_228_3,
				Crop_229_1, Crop_229_2, Crop_229_3, Crop_22_0, Crop_22_1, Crop_22_2,
				Crop_22_3, Crop_230_1, Crop_230_2, Crop_230_3, Crop_231_0, Crop_231_1,
				Crop_231_2, Crop_231_3, Crop_232_0, Crop_232_1, Crop_232_2, Crop_232_3,
				Crop_233_0, Crop_233_1, Crop_233_2, Crop_233_3, Crop_234_1, Crop_234_2,
				Crop_234_3, Crop_235_1, Crop_235_2, Crop_235_3, Crop_236_1, Crop_236_2,
				Crop_236_3, Crop_237_1, Crop_237_2, Crop_237_3, Crop_238_1, Crop_238_2,
				Crop_238_3, Crop_239_1, Crop_239_2, Crop_239_3, Crop_23_1, Crop_23_2,
				Crop_23_3, Crop_240_1, Crop_240_2, Crop_240_3, Crop_241_1, Crop_241_2,
				Crop_241_3, Crop_242_1, Crop_242_2, Crop_242_3, Crop_243_1, Crop_243_2,
				Crop_243_3, Crop_244_1, Crop_244_2, Crop_244_3, Crop_245_1, Crop_245_2,
				Crop_245_3, Crop_246_1, Crop_246_2, Crop_246_3, Crop_247_1, Crop_247_2,
				Crop_247_3, Crop_249_1, Crop_249_2, Crop_249_3, Crop_24_1, Crop_24_2,
				Crop_24_3, Crop_250_1, Crop_250_2, Crop_250_3, Crop_251_1, Crop_251_2,
				Crop_251_3, Crop_253_1, Crop_253_2, Crop_253_3, Crop_256_0, Crop_256_1,
				Crop_256_2, Crop_256_3, Crop_256_6, Crop_257_1, Crop_257_2, Crop_257_3,
				Crop_258_0, Crop_258_1, Crop_258_2, Crop_258_3, Crop_258_6, Crop_259_0,
				Crop_259_1, Crop_259_2, Crop_259_3, Crop_259_6, Crop_25_1, Crop_25_2,
				Crop_25_3, Crop_260_1, Crop_260_2, Crop_260_3, Crop_262_1, Crop_262_2,
				Crop_263_0, Crop_263_1, Crop_263_2, Crop_263_3, Crop_263_6, Crop_264_0,
				Crop_264_1, Crop_264_2, Crop_264_3, Crop_264_6, Crop_265_1, Crop_265_2,
				Crop_265_3, Crop_266_1, Crop_266_2, Crop_266_3, Crop_267_0, Crop_267_1,
				Crop_267_2, Crop_267_3, Crop_267_6, Crop_268_1, Crop_268_2, Crop_268_3,
				Crop_269_0, Crop_269_1, Crop_269_2, Crop_269_3, Crop_269_6, Crop_26_0,
				Crop_26_1, Crop_26_2, Crop_26_3, Crop_27_0, Crop_27_1, Crop_27_2,
				Crop_27_3, Crop_28_1, Crop_28_2, Crop_28_3, Crop_29_1, Crop_29_2,
				Crop_29_3, Crop_2_1, Crop_2_2, Crop_2_3, Crop_301_1, Crop_301_2,
				Crop_301_3, Crop_302_0, Crop_302_1, Crop_302_2, Crop_302_3, Crop_303_1,
				Crop_303_2, Crop_303_3, Crop_304_1, Crop_304_2, Crop_304_3, Crop_305_1,
				Crop_305_2, Crop_305_3, Crop_306_1, Crop_306_2, Crop_306_3, Crop_308_1,
				Crop_308_2, Crop_308_3, Crop_309_1, Crop_309_2, Crop_309_3, Crop_30_1,
				Crop_30_2, Crop_30_3, Crop_310_0, Crop_310_1, Crop_310_2, Crop_310_3,
				Crop_310_6, Crop_311_1, Crop_311_2, Crop_311_3, Crop_312_1, Crop_312_2,
				Crop_312_3, Crop_313_1, Crop_313_2, Crop_313_3, Crop_314_1, Crop_314_2,
				Crop_314_3, Crop_315_1, Crop_315_2, Crop_315_3, Crop_316_1, Crop_316_2,
				Crop_316_3, Crop_317_1, Crop_317_2, Crop_317_3, Crop_318_1, Crop_318_2,
				Crop_318_3, Crop_319_1, Crop_319_2, Crop_319_3, Crop_31_1, Crop_31_2,
				Crop_31_3, Crop_320_1, Crop_320_2, Crop_320_3, Crop_321_1, Crop_321_2,
				Crop_321_3, Crop_322_1,
			];
		}
		return anchor;
	}
}
#end
