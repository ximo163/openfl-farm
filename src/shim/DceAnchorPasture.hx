package shim;

// 牧场符号 shim 族 dce 锚块（issue #305，tools/gen_pasture_symbol_shims.py
// 整体重写——勿手改）：mc/wild 反射字面量普查产物 176 个素材 shim
//（门 noClass 115 独立符号 + 白名单登记逐号族 61）+ 2 笔既有类补锚
//（MaoPaoFlag/Navigate——src/ 既有 farmui_full_v_40 绑定类，此前缺锚，
// -dce full 下零编译期引用不进产物、反射恒 null）。锚机制与
// SymbolClass.dceAnchor / DceAnchorDogs 同形：本块 entries() 的返回值被
// bindAny 合并循环消费（启动链必达），锚数组字面量在「被调用的方法体」里
// 才进 -dce full 产物；族内 shim 各自 @:keep 保命。eval 是「无资源」环境，
// 整类按同款条件编译排除。不并进 SymbolClass.dceAnchor 单数组——#215
// 巨型 TU 防洪（种子/狗族锚独立分块先例）。
#if !eval
class DceAnchorPasture {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				// ==== farmui1_v_42（source/core/module/mc/main/farmui1_v_42.swf，54，mc_main.php moduleList） ====
				ActivityIcon, AddAnimation, mcSym.Animalnfo, BB,
				BBButton, ButtonDecorate2, ButtonMill, ButtonSeed,
				ButtonTheft, CandoMC, Cursor, mcSym.DataLoading,
				DefaultHead, mcSym.ErrorTips, FlapperButton, FlyButton,
				FlyContent, FlyDead, FlyMC, FoodTips,
				Gaojia, GoldBigIcon, mcSym.Grass, HTips1,
				HTips2, mcSym.HelpAdd, House, mcSym.HouseIcon1,
				mcSym.HouseIcon2, HouseTip, ITips1, LeftButton,
				MCLogo, Mucao, MucaoGoumai, NewIcon,
				mcSym.ProductInfo, RightButton, ScrollBarIcon, ScrollBarSkin,
				ScrollDownSkin, ScrollUpSkin, SeedNormalBtnSelectedSkin, ShengChanButton,
				StepperBg, Tool_4_40, WhistleButton, WhistleButton2,
				WhistleList, WindowLine, WorkPoint, CbSkin,
				CbSkin2, Up_jiantou,
				// ==== farmui2_v_44（source/core/module/mc/main/farmui2_v_44.swf，62，mc_main.php moduleList） ====
				Clock15, CursorDonate, CursorTool_4_18, CursorTool_4_3,
				CursorTool_4_72, CursorTool_7_1, CursorTool_7_2, CursorTool_7_3,
				CursorTool_7_30, CursorTool_7_31, CursorTool_7_32, CursorTool_7_33,
				CursorTool_7_4, DenUpDate, DiyLine, DiySubscript,
				DiyUsedIcon, DiyUsedIcon2, DonateButton, DragArea,
				FloatingWindowBg, FloatingWindowBg2, Food1, Food1Big,
				mcSym.GrassPointNew, MaterialLoadError, MaterialLoading, SoundIcon,
				SoundIcon2, SpecialFeedCanEnd, SpecialFeedEnd, SpecialFeedFlag,
				Tool_10_11, Tool_10_12, Tool_10_15, Tool_10_16,
				Tool_12_40, Tool_12_41, Tool_12_42, Tool_12_43,
				mcSym.Tool_2_34, Tool_4_18, Tool_4_3, Tool_4_72,
				Tool_5_101, Tool_5_102, Tool_7_1, Tool_7_2,
				Tool_7_3, Tool_7_30, Tool_7_31, Tool_7_32,
				Tool_7_33, Tool_7_34, Tool_7_35, Tool_7_4,
				ToolsButton, MonthBeginArrow, PengPaiZi, ResearchAnimationBack,
				ResearchAnimationFront, WoPaiZi,
				// ==== commonui_v_12（source/core/module/mc/main/commonui_v_12.swf，11，mc_main.php moduleList） ====
				CursorClearBB, CursorFlapper, CursorFly, CursorShouHuoAll,
				ResearchMsgForm, ShouHuoAllButton, Status_b, Status_g,
				Status_p, Status_t, WarehouseForm2,
				// ==== wild_ui_v_10（source/core/module/mc/farm/wild/wild_ui_v_10.swf，2，mc_main.php moduleList） ====
				Icon_No, SellCrystalForm,
				// ==== title_v_7（source/core/module/mc/main/title_v_7.swf，18，mc_main.php moduleList） ====
				AlertWindowTitle, BuyFoodTitle, BuyFoodWindowTitle, BuyTinItemTitle,
				CancelViewTitle, DiyWindowTitle, DiyWindowTitle2, DonateTitle,
				mcSym.LExpTitle, NoticeWindowTitle, ProfileWindowTitle, SellCropWindowTitle,
				SellCubWindowTitle, ShopSeedWindowTitle, ShopWindowTitle, UpdataDenTile,
				WareHouseWindowTitle, WhistleWindowTitle,
				// ==== task_v_1（source/core/module/mc/main/task_v_1.swf，1，mc_main.php moduleList2） ====
				TaskWindowTitle,
				// ==== upgrade_v_1（source/core/module/mc/main/upgrade_v_1.swf，2，mc_main.php moduleList2） ====
				Upgrade1, Upgrade2,
				// ==== intel_134（source/core/module/mc/farm/intel/intel_134.swf，1，mc_main.php moduleList2） ====
				Grass_134,
				// ==== updataDen_v_7（source/core/module/mc/main/updateDen/updataDen_v_7.swf，4，研究窗按需加载链（ResearchWin/UpdataDen）） ====
				UpdataDenMainBox, UpdataDenTool, ResearchItem, Researching,
				// ==== Fertilizer_v_7（source/core/module/ui/tools/Fertilizer_v_7.swf，8，farm 侧工具库（common CursorTool 消费链）） ====
				CursorTool21, CursorTool22, CursorTool23, CursorTool27,
				CursorTool30, CursorTool31, CursorTool32, CursorTool33,
				// ==== h_1（source/core/module/mc/farm/hunter/h_1.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_1,
				// ==== h_2（source/core/module/mc/farm/hunter/h_2.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_2,
				// ==== h_3（source/core/module/mc/farm/hunter/h_3.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_3,
				// ==== h_4（source/core/module/mc/farm/hunter/h_4.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_4,
				// ==== h_5（source/core/module/mc/farm/hunter/h_5.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_5,
				// ==== h_6（source/core/module/mc/farm/hunter/h_6.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_6,
				// ==== h_7（source/core/module/mc/farm/hunter/h_7.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_7,
				// ==== h_8（source/core/module/mc/farm/hunter/h_8.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_8,
				// ==== h_9（source/core/module/mc/farm/hunter/h_9.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_9,
				// ==== h_10（source/core/module/mc/farm/hunter/h_10.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_10,
				// ==== h_16（source/core/module/mc/farm/hunter/h_16.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_16,
				// ==== h_17（source/core/module/mc/farm/hunter/h_17.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_17,
				// ==== h_18（source/core/module/mc/farm/hunter/h_18.swf，1，mc_main.php moduleList2 hunter/） ====
				Hunter_18,
				// ==== 既有类补锚（src/MaoPaoFlag.hx、src/Navigate.hx——farmui_full_v_40 绑定，#58/#9 期产物；门 noAnchor 两笔收口。farmui1_v_42/commonui_v_12 亦导同名符号（probe 实测），@:native 注册键全局唯一一类不可两库——mc 侧拿到 farm 素材是既有撞名现状，同 task_v_1/task_v_2 撞名一族，裁决归续单） ====
				MaoPaoFlag, Navigate,
			];
		}
		return anchor;
	}
}
#end
