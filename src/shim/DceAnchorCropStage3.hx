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
class DceAnchorCropStage3 {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				Crop_610_3, Crop_611_1, Crop_611_2, Crop_611_3, Crop_612_0, Crop_612_1,
				Crop_612_2, Crop_612_3, Crop_612_6, Crop_613_0, Crop_613_1, Crop_613_2,
				Crop_613_3, Crop_613_6, Crop_614_0, Crop_614_1, Crop_614_2, Crop_614_3,
				Crop_614_6, Crop_615_0, Crop_615_1, Crop_615_2, Crop_615_3, Crop_615_6,
				Crop_616_0, Crop_616_1, Crop_616_2, Crop_616_3, Crop_616_6, Crop_617_0,
				Crop_617_1, Crop_617_2, Crop_617_3, Crop_617_6, Crop_618_0, Crop_618_1,
				Crop_618_2, Crop_618_3, Crop_618_6, Crop_619_1, Crop_619_2, Crop_619_3,
				Crop_61_1, Crop_61_2, Crop_61_3, Crop_620_1, Crop_620_2, Crop_620_3,
				Crop_620_6, Crop_621_0, Crop_621_1, Crop_621_2, Crop_621_3, Crop_621_6,
				Crop_622_0, Crop_622_1, Crop_622_2, Crop_622_3, Crop_622_6, Crop_623_0,
				Crop_623_1, Crop_623_2, Crop_623_3, Crop_623_6, Crop_624_0, Crop_624_1,
				Crop_624_2, Crop_624_3, Crop_624_6, Crop_625_0, Crop_625_1, Crop_625_2,
				Crop_625_3, Crop_625_6, Crop_626_0, Crop_626_1, Crop_626_2, Crop_626_3,
				Crop_626_6, Crop_627_0, Crop_627_1, Crop_627_2, Crop_627_3, Crop_627_6,
				Crop_62_1, Crop_62_2, Crop_62_3, Crop_63_1, Crop_63_2, Crop_63_3,
				Crop_64_1, Crop_64_2, Crop_64_3, Crop_65_0, Crop_65_1, Crop_65_2,
				Crop_65_3, Crop_66_0, Crop_66_1, Crop_66_2, Crop_66_3, Crop_67_1,
				Crop_67_2, Crop_67_3, Crop_68_1, Crop_68_2, Crop_68_3, Crop_69_1,
				Crop_69_2, Crop_69_3, Crop_6_1, Crop_6_2, Crop_6_3, Crop_700_1,
				Crop_700_2, Crop_700_3, Crop_702_0, Crop_702_1, Crop_702_2, Crop_702_3,
				Crop_702_6, Crop_703_0, Crop_703_1, Crop_703_2, Crop_703_3, Crop_703_6,
				Crop_704_0, Crop_704_1, Crop_704_2, Crop_704_3, Crop_704_6, Crop_706_0,
				Crop_706_1, Crop_706_2, Crop_706_3, Crop_706_6, Crop_707_0, Crop_707_1,
				Crop_707_2, Crop_707_3, Crop_707_6, Crop_708_0, Crop_708_1, Crop_708_2,
				Crop_708_3, Crop_708_6, Crop_709_0, Crop_709_1, Crop_709_2, Crop_709_3,
				Crop_709_6, Crop_70_1, Crop_70_2, Crop_70_3, Crop_710_0, Crop_710_1,
				Crop_710_2, Crop_710_3, Crop_710_6, Crop_711_0, Crop_711_1, Crop_711_2,
				Crop_711_3, Crop_711_6, Crop_712_0, Crop_712_1, Crop_712_2, Crop_712_3,
				Crop_712_6, Crop_713_0, Crop_713_1, Crop_713_2, Crop_713_3, Crop_713_6,
				Crop_714_0, Crop_714_1, Crop_714_2, Crop_714_3, Crop_714_6, Crop_715_0,
				Crop_715_1, Crop_715_2, Crop_715_3, Crop_715_6, Crop_716_0, Crop_716_1,
				Crop_716_2, Crop_716_3, Crop_716_6, Crop_717_0, Crop_717_1, Crop_717_2,
				Crop_717_3, Crop_717_6, Crop_718_0, Crop_718_1, Crop_718_2, Crop_718_3,
				Crop_718_6, Crop_719_0, Crop_719_1, Crop_719_2, Crop_719_3, Crop_719_6,
				Crop_71_1, Crop_71_2, Crop_71_3, Crop_720_0, Crop_720_1, Crop_720_2,
				Crop_720_3, Crop_720_6, Crop_721_0, Crop_721_1, Crop_721_2, Crop_721_3,
				Crop_721_6, Crop_722_0, Crop_722_1, Crop_722_2, Crop_722_3, Crop_722_6,
				Crop_723_0, Crop_723_1, Crop_723_2, Crop_723_3, Crop_723_6, Crop_724_0,
				Crop_724_1, Crop_724_2, Crop_724_3, Crop_724_6, Crop_725_0, Crop_725_1,
				Crop_725_2, Crop_725_3, Crop_725_6, Crop_726_0, Crop_726_1, Crop_726_2,
				Crop_726_3, Crop_726_6, Crop_727_0, Crop_727_1, Crop_727_2, Crop_727_3,
				Crop_727_6, Crop_728_0, Crop_728_1, Crop_728_2, Crop_728_3, Crop_728_6,
				Crop_729_0, Crop_729_1, Crop_729_2, Crop_729_3, Crop_729_6, Crop_72_0,
				Crop_72_1, Crop_72_2, Crop_72_3, Crop_730_0, Crop_730_1, Crop_730_2,
				Crop_730_3, Crop_730_6, Crop_731_0, Crop_731_1, Crop_731_2, Crop_731_3,
				Crop_731_6, Crop_732_0, Crop_732_1, Crop_732_2, Crop_732_3, Crop_732_6,
				Crop_733_0, Crop_733_1, Crop_733_2, Crop_733_3, Crop_733_6, Crop_734_0,
				Crop_734_1, Crop_734_2, Crop_734_3, Crop_734_6, Crop_735_0, Crop_735_1,
				Crop_735_2, Crop_735_3, Crop_735_6, Crop_736_0, Crop_736_1, Crop_736_2,
				Crop_736_3, Crop_736_6, Crop_737_0, Crop_737_1, Crop_737_2, Crop_737_3,
				Crop_737_6, Crop_738_0, Crop_738_1, Crop_738_2, Crop_738_3, Crop_738_6,
				Crop_739_0, Crop_739_1, Crop_739_2, Crop_739_3, Crop_739_6, Crop_73_0,
				Crop_73_1, Crop_73_2, Crop_73_3, Crop_73_6, Crop_740_0, Crop_740_1,
				Crop_740_2, Crop_740_3, Crop_740_6, Crop_741_0, Crop_741_1, Crop_741_2,
				Crop_741_3, Crop_741_6, Crop_742_0, Crop_742_1, Crop_742_2, Crop_742_3,
				Crop_742_6, Crop_743_0, Crop_743_1, Crop_743_2, Crop_743_3, Crop_743_6,
				Crop_744_0, Crop_744_1, Crop_744_2, Crop_744_3, Crop_744_6, Crop_745_0,
				Crop_745_1, Crop_745_2, Crop_745_3, Crop_745_6, Crop_746_0, Crop_746_1,
				Crop_746_2, Crop_746_3, Crop_746_6, Crop_747_0, Crop_747_1, Crop_747_2,
				Crop_747_3, Crop_747_6, Crop_749_1, Crop_749_2, Crop_749_3, Crop_74_0,
				Crop_74_1, Crop_74_2, Crop_74_3, Crop_750_0, Crop_750_1, Crop_750_2,
				Crop_750_3, Crop_750_6, Crop_751_0, Crop_751_1, Crop_751_2, Crop_751_3,
				Crop_751_6, Crop_752_0, Crop_752_1, Crop_752_2, Crop_752_3, Crop_752_6,
				Crop_753_0, Crop_753_1, Crop_753_2, Crop_753_3, Crop_753_6, Crop_754_1,
				Crop_754_2, Crop_754_3, Crop_757_0, Crop_757_1, Crop_757_2, Crop_757_3,
				Crop_757_6, Crop_758_0, Crop_758_1, Crop_758_2, Crop_758_3, Crop_758_6,
				Crop_759_0, Crop_759_1, Crop_759_2, Crop_759_3, Crop_759_6, Crop_75_1,
				Crop_75_2, Crop_75_3, Crop_760_0, Crop_760_1, Crop_760_2, Crop_760_3,
				Crop_760_6, Crop_761_0, Crop_761_1, Crop_761_2, Crop_761_3, Crop_761_6,
				Crop_762_0, Crop_762_1, Crop_762_2, Crop_762_3, Crop_762_6, Crop_763_0,
				Crop_763_1, Crop_763_2, Crop_763_3, Crop_763_6, Crop_764_0, Crop_764_1,
				Crop_764_2, Crop_764_3, Crop_764_6, Crop_765_0, Crop_765_1, Crop_765_2,
				Crop_765_3, Crop_765_6, Crop_766_0, Crop_766_1, Crop_766_2, Crop_766_3,
				Crop_766_6, Crop_767_0, Crop_767_1, Crop_767_2, Crop_767_3, Crop_767_6,
				Crop_768_0, Crop_768_1, Crop_768_2, Crop_768_3, Crop_768_6, Crop_769_0,
				Crop_769_1, Crop_769_2, Crop_769_3, Crop_769_6, Crop_76_0, Crop_76_1,
				Crop_76_2, Crop_76_3, Crop_770_0, Crop_770_1, Crop_770_2, Crop_770_3,
				Crop_770_6, Crop_771_0, Crop_771_1, Crop_771_2, Crop_771_3, Crop_771_6,
				Crop_772_0, Crop_772_1, Crop_772_2, Crop_772_3, Crop_772_6, Crop_773_0,
				Crop_773_1, Crop_773_2, Crop_773_3, Crop_773_6, Crop_774_0, Crop_774_1,
				Crop_774_2, Crop_774_3, Crop_774_6, Crop_775_0, Crop_775_1, Crop_775_2,
				Crop_775_3, Crop_775_6, Crop_776_0, Crop_776_1, Crop_776_2, Crop_776_3,
				Crop_776_6, Crop_778_0, Crop_778_1, Crop_778_2, Crop_778_3, Crop_778_6,
				Crop_779_0, Crop_779_1, Crop_779_2, Crop_779_3, Crop_779_6, Crop_77_0,
				Crop_77_1, Crop_77_2, Crop_77_3, Crop_780_0, Crop_780_1, Crop_780_2,
				Crop_780_3, Crop_780_6, Crop_781_0, Crop_781_1, Crop_781_2, Crop_781_3,
				Crop_781_6, Crop_783_0, Crop_783_1, Crop_783_2, Crop_783_3, Crop_783_6,
				Crop_78_0, Crop_78_1, Crop_78_2, Crop_78_3, Crop_790_0, Crop_790_1,
				Crop_790_2, Crop_790_3, Crop_790_6, Crop_791_0, Crop_791_1, Crop_791_2,
				Crop_791_3, Crop_791_6, Crop_792_0, Crop_792_1, Crop_792_2, Crop_792_3,
				Crop_792_6, Crop_793_0, Crop_793_1, Crop_793_2, Crop_793_3, Crop_793_6,
				Crop_794_0, Crop_794_1, Crop_794_2, Crop_794_3, Crop_794_6, Crop_795_0,
				Crop_795_1, Crop_795_2, Crop_795_3, Crop_795_6, Crop_796_0, Crop_796_1,
				Crop_796_2, Crop_796_3, Crop_796_6, Crop_797_0, Crop_797_1, Crop_797_2,
				Crop_797_3, Crop_797_6, Crop_798_0, Crop_798_1, Crop_798_2, Crop_798_3,
				Crop_798_6, Crop_799_0, Crop_799_1, Crop_799_2, Crop_799_3, Crop_799_6,
				Crop_79_0, Crop_79_1, Crop_79_2, Crop_79_3, Crop_7_1, Crop_7_2,
				Crop_7_3, Crop_800_0, Crop_800_1, Crop_800_2, Crop_800_3, Crop_800_6,
				Crop_801_0, Crop_801_1, Crop_801_2, Crop_801_3, Crop_801_6, Crop_802_0,
				Crop_802_1, Crop_802_2, Crop_802_3, Crop_802_6, Crop_803_0, Crop_803_1,
				Crop_803_2, Crop_803_3, Crop_803_6, Crop_804_0, Crop_804_1, Crop_804_2,
				Crop_804_3, Crop_804_6, Crop_805_0, Crop_805_1, Crop_805_2, Crop_805_3,
				Crop_805_6, Crop_806_0, Crop_806_1, Crop_806_2, Crop_806_3, Crop_806_6,
				Crop_807_0, Crop_807_1, Crop_807_2, Crop_807_3, Crop_807_6, Crop_808_0,
				Crop_808_1, Crop_808_2, Crop_808_3, Crop_808_6, Crop_809_0, Crop_809_1,
				Crop_809_2, Crop_809_3, Crop_809_6, Crop_80_0, Crop_80_1, Crop_80_2,
				Crop_80_3, Crop_813_0, Crop_813_1, Crop_813_2, Crop_813_3, Crop_814_0,
				Crop_814_1, Crop_814_2, Crop_814_3, Crop_814_6, Crop_815_0, Crop_815_1,
				Crop_815_2, Crop_815_3, Crop_815_6, Crop_816_0, Crop_816_1, Crop_816_2,
				Crop_816_3, Crop_816_6, Crop_817_0, Crop_817_1, Crop_817_2, Crop_817_3,
				Crop_817_6, Crop_818_0, Crop_818_1, Crop_818_2, Crop_818_3, Crop_818_6,
				Crop_819_0, Crop_819_1, Crop_819_2, Crop_819_3, Crop_819_6, Crop_81_0,
				Crop_81_1, Crop_81_2, Crop_81_3, Crop_820_0, Crop_820_1, Crop_820_2,
				Crop_820_3, Crop_820_6, Crop_821_0, Crop_821_1, Crop_821_2, Crop_821_3,
				Crop_821_6, Crop_822_0, Crop_822_1, Crop_822_2, Crop_822_3, Crop_822_6,
				Crop_823_0, Crop_823_1, Crop_823_2, Crop_823_3, Crop_823_6, Crop_824_0,
				Crop_824_1, Crop_824_2, Crop_824_3, Crop_824_6, Crop_825_0, Crop_825_1,
				Crop_825_2, Crop_825_3, Crop_825_6, Crop_826_0, Crop_826_1, Crop_826_2,
				Crop_826_3, Crop_826_6, Crop_827_0, Crop_827_1, Crop_827_2, Crop_827_3,
				Crop_827_6, Crop_828_0, Crop_828_1, Crop_828_2, Crop_828_3, Crop_828_6,
				Crop_829_0, Crop_829_1, Crop_829_2, Crop_829_3, Crop_829_6, Crop_82_1,
				Crop_82_2, Crop_82_3, Crop_830_0, Crop_830_1, Crop_830_2, Crop_830_3,
				Crop_830_6, Crop_831_0, Crop_831_1, Crop_831_2, Crop_831_3, Crop_831_6,
				Crop_832_0, Crop_832_1, Crop_832_2, Crop_832_3, Crop_832_6, Crop_833_0,
				Crop_833_1, Crop_833_2, Crop_833_3, Crop_833_6, Crop_834_0, Crop_834_1,
				Crop_834_2, Crop_834_3, Crop_834_6, Crop_835_0, Crop_835_1, Crop_835_2,
				Crop_835_3, Crop_835_6, Crop_83_0, Crop_83_1, Crop_83_2, Crop_83_3,
				Crop_848_0, Crop_848_1, Crop_848_2, Crop_848_3, Crop_848_6, Crop_849_0,
				Crop_849_1, Crop_849_2, Crop_849_3, Crop_849_6, Crop_84_0, Crop_84_1,
				Crop_84_2, Crop_84_3, Crop_850_0, Crop_850_1, Crop_850_2, Crop_850_3,
				Crop_850_6, Crop_851_0, Crop_851_1, Crop_851_2, Crop_851_3, Crop_851_6,
				Crop_852_0, Crop_852_1, Crop_852_2, Crop_852_3, Crop_852_6, Crop_853_0,
				Crop_853_1, Crop_853_2, Crop_853_3, Crop_853_6, Crop_854_0, Crop_854_1,
				Crop_854_2, Crop_854_3,
			];
		}
		return anchor;
	}
}
#end
