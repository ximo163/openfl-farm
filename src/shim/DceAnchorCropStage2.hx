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
class DceAnchorCropStage2 {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				Crop_322_2, Crop_322_3, Crop_323_1, Crop_323_2, Crop_323_3, Crop_324_1,
				Crop_324_2, Crop_324_3, Crop_325_1, Crop_325_2, Crop_325_3, Crop_326_1,
				Crop_326_2, Crop_326_3, Crop_327_1, Crop_327_2, Crop_327_3, Crop_328_1,
				Crop_328_2, Crop_328_3, Crop_329_1, Crop_329_2, Crop_329_3, Crop_32_1,
				Crop_32_2, Crop_32_3, Crop_330_1, Crop_330_2, Crop_330_3, Crop_332_1,
				Crop_332_2, Crop_332_3, Crop_333_1, Crop_333_2, Crop_333_3, Crop_334_0,
				Crop_334_1, Crop_334_2, Crop_334_3, Crop_335_1, Crop_335_2, Crop_335_3,
				Crop_336_1, Crop_336_2, Crop_336_3, Crop_337_1, Crop_337_2, Crop_337_3,
				Crop_338_1, Crop_338_2, Crop_338_3, Crop_339_1, Crop_339_2, Crop_339_3,
				Crop_33_0, Crop_33_1, Crop_33_2, Crop_33_3, Crop_340_1, Crop_340_2,
				Crop_340_3, Crop_341_1, Crop_341_2, Crop_341_3, Crop_342_1, Crop_342_2,
				Crop_342_3, Crop_343_1, Crop_343_2, Crop_343_3, Crop_344_1, Crop_344_2,
				Crop_344_3, Crop_345_1, Crop_345_2, Crop_345_3, Crop_346_1, Crop_346_2,
				Crop_346_3, Crop_347_1, Crop_347_2, Crop_347_3, Crop_348_1, Crop_348_2,
				Crop_348_3, Crop_349_1, Crop_349_2, Crop_349_3, Crop_34_1, Crop_34_2,
				Crop_34_3, Crop_350_1, Crop_350_2, Crop_350_3, Crop_351_1, Crop_351_2,
				Crop_351_3, Crop_352_1, Crop_352_2, Crop_352_3, Crop_353_1, Crop_353_2,
				Crop_353_3, Crop_354_1, Crop_354_2, Crop_354_3, Crop_355_1, Crop_355_2,
				Crop_355_3, Crop_356_1, Crop_356_2, Crop_356_3, Crop_357_1, Crop_357_2,
				Crop_357_3, Crop_358_1, Crop_358_2, Crop_358_3, Crop_359_1, Crop_359_2,
				Crop_359_3, Crop_35_1, Crop_35_2, Crop_35_3, Crop_360_1, Crop_360_2,
				Crop_360_3, Crop_361_1, Crop_361_2, Crop_361_3, Crop_362_1, Crop_362_2,
				Crop_362_3, Crop_363_1, Crop_363_2, Crop_363_3, Crop_364_1, Crop_364_2,
				Crop_364_3, Crop_365_1, Crop_365_2, Crop_365_3, Crop_366_1, Crop_366_2,
				Crop_366_3, Crop_367_1, Crop_367_2, Crop_367_3, Crop_36_0, Crop_36_1,
				Crop_36_2, Crop_36_3, Crop_370_0, Crop_370_1, Crop_370_2, Crop_370_3,
				Crop_370_6, Crop_371_0, Crop_371_1, Crop_371_2, Crop_371_3, Crop_371_6,
				Crop_375_0, Crop_375_1, Crop_375_2, Crop_375_3, Crop_375_6, Crop_376_0,
				Crop_376_1, Crop_376_2, Crop_376_3, Crop_376_6, Crop_377_0, Crop_377_1,
				Crop_377_2, Crop_377_3, Crop_377_6, Crop_378_1, Crop_378_2, Crop_378_3,
				Crop_379_0, Crop_379_1, Crop_379_2, Crop_379_3, Crop_379_6, Crop_37_0,
				Crop_37_1, Crop_37_2, Crop_37_3, Crop_380_1, Crop_380_2, Crop_380_3,
				Crop_381_0, Crop_381_1, Crop_381_2, Crop_381_3, Crop_381_6, Crop_382_1,
				Crop_382_2, Crop_382_3, Crop_383_1, Crop_383_2, Crop_383_3, Crop_384_1,
				Crop_384_2, Crop_384_3, Crop_385_1, Crop_385_2, Crop_385_3, Crop_386_1,
				Crop_386_2, Crop_386_3, Crop_387_1, Crop_387_2, Crop_387_3, Crop_388_1,
				Crop_388_2, Crop_388_3, Crop_389_1, Crop_389_2, Crop_389_3, Crop_38_1,
				Crop_38_2, Crop_38_3, Crop_390_1, Crop_390_2, Crop_390_3, Crop_391_1,
				Crop_391_2, Crop_391_3, Crop_392_1, Crop_392_2, Crop_392_3, Crop_393_1,
				Crop_393_2, Crop_393_3, Crop_395_0, Crop_395_1, Crop_395_2, Crop_395_3,
				Crop_395_6, Crop_396_1, Crop_396_2, Crop_396_3, Crop_397_1, Crop_397_2,
				Crop_397_3, Crop_398_1, Crop_398_2, Crop_398_3, Crop_399_1, Crop_399_2,
				Crop_399_3, Crop_39_1, Crop_39_2, Crop_39_3, Crop_3_1, Crop_3_2,
				Crop_3_3, Crop_400_1, Crop_400_2, Crop_400_3, Crop_401_1, Crop_401_2,
				Crop_401_3, Crop_402_1, Crop_402_2, Crop_402_3, Crop_403_1, Crop_403_2,
				Crop_403_3, Crop_404_1, Crop_404_2, Crop_404_3, Crop_405_1, Crop_405_2,
				Crop_405_3, Crop_406_1, Crop_406_2, Crop_406_3, Crop_407_0, Crop_407_1,
				Crop_407_2, Crop_407_3, Crop_407_6, Crop_408_0, Crop_408_1, Crop_408_2,
				Crop_408_3, Crop_408_6, Crop_409_0, Crop_409_1, Crop_409_2, Crop_409_3,
				Crop_409_6, Crop_40_1, Crop_40_2, Crop_40_3, Crop_410_0, Crop_410_1,
				Crop_410_2, Crop_410_3, Crop_410_6, Crop_411_0, Crop_411_1, Crop_411_2,
				Crop_411_3, Crop_411_6, Crop_412_1, Crop_412_2, Crop_412_3, Crop_413_1,
				Crop_413_2, Crop_413_3, Crop_415_1, Crop_415_2, Crop_415_3, Crop_416_1,
				Crop_416_2, Crop_416_3, Crop_417_1, Crop_417_2, Crop_417_3, Crop_418_1,
				Crop_418_2, Crop_418_3, Crop_419_1, Crop_419_2, Crop_419_3, Crop_41_1,
				Crop_41_2, Crop_41_3, Crop_423_1, Crop_423_2, Crop_423_3, Crop_424_1,
				Crop_424_2, Crop_424_3, Crop_425_1, Crop_425_2, Crop_425_3, Crop_426_1,
				Crop_426_2, Crop_426_3, Crop_427_1, Crop_427_2, Crop_427_3, Crop_428_0,
				Crop_428_1, Crop_428_2, Crop_428_3, Crop_428_6, Crop_429_1, Crop_429_2,
				Crop_429_3, Crop_42_1, Crop_42_2, Crop_42_3, Crop_430_1, Crop_430_2,
				Crop_430_3, Crop_431_1, Crop_431_2, Crop_431_3, Crop_433_1, Crop_433_2,
				Crop_433_3, Crop_434_1, Crop_434_2, Crop_434_3, Crop_435_0, Crop_435_1,
				Crop_435_2, Crop_435_3, Crop_435_6, Crop_436_1, Crop_436_2, Crop_436_3,
				Crop_436_6, Crop_437_1, Crop_437_2, Crop_437_3, Crop_437_6, Crop_438_1,
				Crop_438_2, Crop_438_3, Crop_439_1, Crop_439_2, Crop_439_3, Crop_43_1,
				Crop_43_2, Crop_43_3, Crop_440_1, Crop_440_2, Crop_440_3, Crop_441_1,
				Crop_441_2, Crop_441_3, Crop_442_1, Crop_442_2, Crop_442_3, Crop_443_1,
				Crop_443_2, Crop_443_3, Crop_444_1, Crop_444_2, Crop_444_3, Crop_445_1,
				Crop_445_2, Crop_445_3, Crop_446_1, Crop_446_2, Crop_446_3, Crop_447_1,
				Crop_447_2, Crop_447_3, Crop_448_1, Crop_448_2, Crop_448_3, Crop_449_1,
				Crop_449_2, Crop_449_3, Crop_44_0, Crop_44_1, Crop_44_2, Crop_44_3,
				Crop_450_1, Crop_450_2, Crop_450_3, Crop_451_1, Crop_451_2, Crop_451_3,
				Crop_452_1, Crop_452_2, Crop_452_3, Crop_453_1, Crop_453_2, Crop_453_3,
				Crop_454_1, Crop_454_2, Crop_454_3, Crop_455_1, Crop_455_2, Crop_455_3,
				Crop_456_1, Crop_456_2, Crop_456_3, Crop_457_1, Crop_457_2, Crop_457_3,
				Crop_458_1, Crop_458_2, Crop_458_3, Crop_459_0, Crop_459_1, Crop_459_2,
				Crop_459_3, Crop_459_6, Crop_45_0, Crop_45_1, Crop_45_2, Crop_45_3,
				Crop_460_1, Crop_460_2, Crop_460_3, Crop_461_1, Crop_461_2, Crop_461_3,
				Crop_463_1, Crop_463_2, Crop_463_3, Crop_465_1, Crop_465_2, Crop_465_3,
				Crop_468_1, Crop_468_2, Crop_468_3, Crop_469_1, Crop_469_2, Crop_469_3,
				Crop_46_1, Crop_46_2, Crop_46_3, Crop_470_1, Crop_470_2, Crop_470_3,
				Crop_471_1, Crop_471_2, Crop_471_3, Crop_472_1, Crop_472_2, Crop_472_3,
				Crop_47_0, Crop_47_1, Crop_47_2, Crop_47_3, Crop_48_1, Crop_48_2,
				Crop_48_3, Crop_490_1, Crop_490_2, Crop_490_3, Crop_491_1, Crop_491_2,
				Crop_491_3, Crop_49_1, Crop_49_2, Crop_49_3, Crop_4_1, Crop_4_2,
				Crop_4_3, Crop_501_1, Crop_501_2, Crop_501_3, Crop_502_1, Crop_502_2,
				Crop_502_3, Crop_503_1, Crop_503_2, Crop_503_3, Crop_504_1, Crop_504_2,
				Crop_504_3, Crop_505_1, Crop_505_2, Crop_505_3, Crop_507_1, Crop_507_2,
				Crop_507_3, Crop_508_1, Crop_508_2, Crop_508_3, Crop_509_1, Crop_509_2,
				Crop_509_3, Crop_50_0, Crop_50_1, Crop_50_2, Crop_50_3, Crop_50_6,
				Crop_510_1, Crop_510_2, Crop_510_3, Crop_511_1, Crop_511_2, Crop_511_3,
				Crop_512_1, Crop_512_2, Crop_512_3, Crop_513_1, Crop_513_2, Crop_513_3,
				Crop_514_1, Crop_514_2, Crop_514_3, Crop_515_1, Crop_515_2, Crop_515_3,
				Crop_516_1, Crop_516_2, Crop_516_3, Crop_517_1, Crop_517_2, Crop_517_3,
				Crop_518_1, Crop_518_2, Crop_518_3, Crop_519_1, Crop_519_2, Crop_519_3,
				Crop_51_1, Crop_51_2, Crop_51_3, Crop_520_1, Crop_520_2, Crop_520_3,
				Crop_521_1, Crop_521_2, Crop_521_3, Crop_522_1, Crop_522_2, Crop_522_3,
				Crop_523_1, Crop_523_2, Crop_523_3, Crop_524_1, Crop_524_2, Crop_524_3,
				Crop_525_1, Crop_525_2, Crop_525_3, Crop_526_1, Crop_526_2, Crop_526_3,
				Crop_527_1, Crop_527_2, Crop_527_3, Crop_528_1, Crop_528_2, Crop_528_3,
				Crop_529_1, Crop_529_2, Crop_529_3, Crop_52_0, Crop_52_1, Crop_52_2,
				Crop_52_3, Crop_52_6, Crop_530_1, Crop_530_2, Crop_530_3, Crop_533_1,
				Crop_533_2, Crop_533_3, Crop_534_1, Crop_534_2, Crop_534_3, Crop_535_1,
				Crop_535_2, Crop_535_3, Crop_536_0, Crop_536_1, Crop_536_2, Crop_536_3,
				Crop_536_6, Crop_538_0, Crop_538_1, Crop_538_2, Crop_538_3, Crop_538_6,
				Crop_539_0, Crop_539_1, Crop_539_2, Crop_539_3, Crop_539_6, Crop_53_0,
				Crop_53_1, Crop_53_2, Crop_53_3, Crop_542_0, Crop_542_1, Crop_542_2,
				Crop_542_3, Crop_542_6, Crop_543_0, Crop_543_1, Crop_543_2, Crop_543_3,
				Crop_543_6, Crop_545_0, Crop_545_1, Crop_545_2, Crop_545_3, Crop_545_6,
				Crop_54_0, Crop_54_1, Crop_54_2, Crop_54_3, Crop_557_1, Crop_557_2,
				Crop_557_3, Crop_558_1, Crop_558_2, Crop_558_3, Crop_559_1, Crop_559_2,
				Crop_559_3, Crop_55_1, Crop_55_2, Crop_55_3, Crop_560_1, Crop_560_2,
				Crop_560_3, Crop_561_1, Crop_561_2, Crop_561_3, Crop_562_1, Crop_562_2,
				Crop_562_3, Crop_562_6, Crop_563_1, Crop_563_2, Crop_563_3, Crop_564_1,
				Crop_564_2, Crop_564_3, Crop_565_1, Crop_565_2, Crop_565_3, Crop_566_1,
				Crop_566_2, Crop_567_1, Crop_567_2, Crop_568_1, Crop_568_2, Crop_568_3,
				Crop_569_1, Crop_569_2, Crop_569_3, Crop_56_1, Crop_56_2, Crop_56_3,
				Crop_570_1, Crop_570_2, Crop_571_1, Crop_571_2, Crop_571_3, Crop_572_1,
				Crop_572_2, Crop_573_1, Crop_573_2, Crop_573_3, Crop_574_1, Crop_574_2,
				Crop_574_3, Crop_575_1, Crop_575_2, Crop_575_3, Crop_576_1, Crop_576_2,
				Crop_576_3, Crop_577_1, Crop_577_2, Crop_578_1, Crop_578_2, Crop_578_3,
				Crop_579_1, Crop_579_2, Crop_579_3, Crop_57_0, Crop_57_1, Crop_57_2,
				Crop_57_3, Crop_580_1, Crop_580_2, Crop_580_3, Crop_581_1, Crop_581_2,
				Crop_581_3, Crop_582_0, Crop_582_1, Crop_582_2, Crop_582_3, Crop_582_6,
				Crop_583_1, Crop_583_2, Crop_583_3, Crop_584_1, Crop_584_2, Crop_584_3,
				Crop_585_1, Crop_585_2, Crop_585_3, Crop_586_1, Crop_586_2, Crop_586_3,
				Crop_58_1, Crop_58_2, Crop_58_3, Crop_59_1, Crop_59_2, Crop_59_3,
				Crop_5_1, Crop_5_2, Crop_5_3, Crop_600_1, Crop_600_2, Crop_600_3,
				Crop_601_1, Crop_601_2, Crop_601_3, Crop_602_1, Crop_602_2, Crop_602_3,
				Crop_603_1, Crop_603_2, Crop_603_3, Crop_604_1, Crop_604_2, Crop_604_3,
				Crop_605_1, Crop_605_2, Crop_605_3, Crop_606_1, Crop_606_2, Crop_606_3,
				Crop_607_1, Crop_607_2, Crop_607_3, Crop_608_1, Crop_608_2, Crop_608_3,
				Crop_609_1, Crop_609_2, Crop_609_3, Crop_60_1, Crop_60_2, Crop_60_3,
				Crop_610_1, Crop_610_2,
			];
		}
		return anchor;
	}
}
#end
