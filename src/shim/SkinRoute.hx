package shim;

// 同名素材分流（issue #515）：农场（main3 加载链）和牧场（mcloader →
// Master2 加载链）是两套独立 swf，各自带一份同名符号（78 个名字两边都有
// 导出）。移植后一个 Haxe 类只能在一处 bind 一个库，现状全部绑了农场的
// 库——牧场侧就取到农场的皮肤（例：WindowBg 现绑 farmui_full_v_40，牧场
// 原版取的是 farmui1_v_42 里的另一份）。
//
// 原版不存在这层——原版两边是两个独立 swf 进程，Loader 装载谁就注册谁的
// 符号类；移植版符号类是编译期单份，所以需要按「我现在哪一侧」把 bind
// 漏斗（SymbolClass.bind/bindButton/bindBitmap → bindAny）里的 libraryId
// 换成该侧自己的那份。表内容 = issue #515 普查的「农场份 ≠ 牧场份」名字
// → 各自的牧场持有库（mcloader moduleList first-wins，
// mc_main.php:21-25）；内容相同的名字（SAME 12）两边都不动（农场零变化），
// 表外名字恒等。
//
// 门禁双闸：test/shim/SkinRouteTest.hx 钉行为四不变式（默认农场零变化 /
// 牧场侧 DIFF 全翻 + 切回恢复 / SAME 不动 / setDefaultSkin 九名字覆盖），
// tools/pasture_skin_census.py 从原始 swf + 渲染基线活体重推普查并对本表
// 逐条核——多出、缺少、错库都红（ROUTE 行格式 ["名字", "库"] 是它的解析
// 面，勿改成别的写法）。切换单元（issue #516/#517 范围）setSide；本类不自
// 行切换，进程默认 SIDE_FARM。
class SkinRoute {
	public static inline var SIDE_FARM:String = "farm";
	public static inline var SIDE_PASTURE:String = "pasture";

	/** 当前侧（进程默认农场，无显式切换不改变）。 */
	private static var side:String = SIDE_FARM;

	// 分流表：普查 DIFF 66 名 → 牧场持有库（同库分组、组内字母序）。
	// SAME 12（ButtonRestaurant/GiftIcon/GoldCardsGame/GoldIcon/ItemBorder/
	// MaoPaoFlag/PackClose/Renewal/ShopDiyForm/TipBg/ValidateCodeContent/
	// VipIcon）两侧图形逐字节相同，不进表——进表就是牧场侧的多出项。
	static final ROUTE:Array<Array<String>> = [
		// farmui1_v_42（37）：窗口/按钮/图标/经验条等
		["ButtonBlue", "farmui1_v_42"],
		["ButtonFarm", "farmui1_v_42"],
		["ButtonGreen", "farmui1_v_42"],
		["ButtonMC", "farmui1_v_42"],
		["ButtonOrange", "farmui1_v_42"],
		["ButtonShop", "farmui1_v_42"],
		["ButtonWarehouse", "farmui1_v_42"],
		["CameraButton", "farmui1_v_42"],
		["CloseButton", "farmui1_v_42"],
		["ConfirmIcon", "farmui1_v_42"],
		["ErrorIcon", "farmui1_v_42"],
		["ExpBlue", "farmui1_v_42"],
		["ExpBlueBg", "farmui1_v_42"],
		["ExpIcon", "farmui1_v_42"],
		["ExpYellow", "farmui1_v_42"],
		["ExpYellowBg", "farmui1_v_42"],
		["HeadBg", "farmui1_v_42"],
		["InformationIcon", "farmui1_v_42"],
		["ItemBg", "farmui1_v_42"],
		["LevelAndExperienss", "farmui1_v_42"],
		["LevelBlue", "farmui1_v_42"],
		["LevelYellow", "farmui1_v_42"],
		["MsgIcon", "farmui1_v_42"],
		["PackBarBg", "farmui1_v_42"],
		["PostIcon", "farmui1_v_42"],
		["QB", "farmui1_v_42"],
		["RPIcon", "farmui1_v_42"],
		["Reclaim", "farmui1_v_42"],
		["SellLockIcon", "farmui1_v_42"],
		["SuccessIcon", "farmui1_v_42"],
		["TabBg", "farmui1_v_42"],
		["TabDefault", "farmui1_v_42"],
		["TabSelected", "farmui1_v_42"],
		["TalkBoxHe1", "farmui1_v_42"],
		["TalkBoxMy1", "farmui1_v_42"],
		["ToolBarBg", "farmui1_v_42"],
		["WindowBg", "farmui1_v_42"],
		// farmui2_v_44（3）
		["Arrow", "farmui2_v_44"],
		["ButtonDecorate", "farmui2_v_44"],
		["PackageTab", "farmui2_v_44"],
		// commonui_v_12（26）：排序位图/光标/Vip 徽标/表单
		["CursorArrow", "commonui_v_12"],
		["CursorHand", "commonui_v_12"],
		["CursorHoe", "commonui_v_12"],
		["CursorHook", "commonui_v_12"],
		["CursorPesticide", "commonui_v_12"],
		["List_Item", "commonui_v_12"],
		["List_Refresh_btn", "commonui_v_12"],
		["List_UI", "commonui_v_12"],
		["Navigate", "commonui_v_12"],
		["ShopSeedForm", "commonui_v_12"],
		["ShopToolForm", "commonui_v_12"],
		["Sort0", "commonui_v_12"],
		["Sort1", "commonui_v_12"],
		["Sort2", "commonui_v_12"],
		["Sort3", "commonui_v_12"],
		["SortMe", "commonui_v_12"],
		["Status_u", "commonui_v_12"],
		["Status_z", "commonui_v_12"],
		["VipL1", "commonui_v_12"],
		["VipL2", "commonui_v_12"],
		["VipL3", "commonui_v_12"],
		["VipL4", "commonui_v_12"],
		["VipL5", "commonui_v_12"],
		["VipL6", "commonui_v_12"],
		["VipL7", "commonui_v_12"],
		["WarehouseForm", "commonui_v_12"],
	];

	private static var table:Map<String, String> = null;

	/**
	 * 当前侧的皮肤库分流：返回 libraryId 实际应取用的库 id。
	 * 农场侧（默认）与所有未入分流表的名字恒等返回 libraryId；
	 * 牧场侧对表内名字返回其牧场持有库。
	 */
	public static function route(libraryId:String, symbolName:String):String {
		if (side == SIDE_PASTURE) {
			if (table == null) {
				table = new Map<String, String>();
				for (pair in ROUTE) {
					table.set(pair[0], pair[1]);
				}
			}
			var holder:String = table.get(symbolName);
			if (holder != null) {
				return holder;
			}
		}
		return libraryId;
	}

	/**
	 * 切换当前侧（SIDE_FARM / SIDE_PASTURE）。由牧场入口的切换单元调用
	 * （issue #516/#517 范围），本类不自行切换。
	 */
	public static function setSide(newSide:String):Void {
		side = newSide;
	}

	/** 当前侧（进程默认 = SIDE_FARM，无显式切换不改变）。 */
	public static function getSide():String {
		return side;
	}
}
