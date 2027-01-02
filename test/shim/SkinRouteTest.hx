package shim;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 同名素材分流行为门（issue #515 write-tests 阶段：被测 SkinRoute 是本单
 * 加的 stub，getSide/setSide/route 全是 `throw new Error("not
 * implemented")`——default_side / pasture_side / setDefaultSkin 三个行为
 * 用例实现前红；census_anchors 是纯普查锚（推导不碰被测代码），实现前绿
 * 是它的正常形态。
 *
 * 【为什么需要分流】农场与牧场是两套独立 swf（main3 加载链 vs mcloader→
 * Master2 加载链），各自带一份同名符号。78 个名字两边都有导出，移植后
 * 一个 Haxe 类只能 bind 一个库、现状全绑农场的库——牧场侧会拿到农场皮肤
 * （例：WindowBg 现绑 farmui_full_v_40，牧场原版取 farmui1_v_42 的另一份）。
 * 分流点在 SymbolClass 的 bind/bindButton/bindBitmap 漏斗，按「我现在
 * 哪一侧」换 libraryId；本测试钉的是 SkinRoute 的行为四条（issue #515
 * 测试要求原文）：
 * 1. 分流表与普查结果一致（多出或缺少都红）——
 *    test_pasture_side_routes_census_diff_and_restore_on_switch_back +
 *    test_census_anchors（普查判决的活体重推）；
 * 2. 默认状态下每个名字取到的库与现在完全相同（农场零变化）——
 *    test_default_side_is_farm_and_zero_change_for_all_78；
 * 3. 切到牧场后 78 个里内容不同的都取牧场库，切回后恢复——
 *    test_pasture_side_routes_census_diff_and_restore_on_switch_back；
 * 4. Master2.setDefaultSkin 用的 9 个名字全部覆盖——
 *    test_setDefaultSkin_nine_names_all_covered。
 *
 * 【普查判决 = 本文件的活体重推】（PastureAssetReconcileTest #514 同款
 * 形状：不 import 实现阶段将交付的 tools 普查脚本，独立 Haxe 镜像逐句
 * 重推——两份推导必须得出同一结论）。通道按序取第一个两侧都有产物的：
 * - T2：tools/render-baseline.json 的逐帧渲染哈希（key
 *   "<swf路径>|<符号名>|<f帧号>"；s 实例拍点不比——那是符号被谁实例化
 *   的痕迹，不是符号自身内容，CloseButton farm 侧 21 个 s 拍点的教训）。
 *   61 名字两侧都有 f 拍点：9 同（帧序列哈希逐个相等）/ 52 异。
 * - BTN：FFDec 反编译的按钮四态 PNG 逐字节（legacy/decompiled/<库>/
 *   button/DefineButton2_<id>_<名字>/{1_up,2_over,3_down,4_hittest}.png）。
 *   按钮是渲染基线的叶子、不进 T2 记录目标。CameraButton 异
 *   （farm 43×42 vs 牧场 46×40）/ Renewal 同（四态 890B 全等）。
 * - PNG：FFDec images/<id>_<名字>.png 逐字节（位图符号同样不进 T2）。
 *   Sort0-3/SortMe/VipL1-7 异（同尺寸 24×24/16×13，牧场份字节约两倍——
 *   像素内容不同）/ VipIcon 同（325B 全等）。
 * - KIND：定义类型不同即内容不同。ButtonDecorate farmui_full_v_40 是
 *   DefineSprite（T2 有逐帧记录）、牧场 farmui2_v_44 是 DefineButton2
 *   （#4，FFDec button/ 有状态导出）——异。
 * - PINNED：PackClose——farm 侧库 farmui2_v_58 不在 FFDec 反编译批次里
 *   （57 目录之外）、按钮又不进 T2，两侧无共同产物可对拍，钉案 SAME：
 *   原始 swf 结构对拍（#515 普查实证）DefineButton2 farmui2_v_58#179 与
 *   farmui2_v_44#213 四条按钮记录 states/depth/matrix 全同，引用的
 *   sprite(#178/#212) 去自身 char id 后字节全同，sprite 内 PlaceObject2
 *   引用的 shape(#177/#211) 除位图填充的 char id 引用(#176/#210) 外
 *   字节全同，位图 DefineBitsLossless2 payload 935 字节逐字节全同——
 *   整条链只有 char id 重编号，画面相同。
 *
 * 【牧场持有库 = moduleList first-wins】取加载序里第一个导出该名字的库：
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/mc_main.php:21-25
 * <material> 序 farmui1_v_42 → farmui2_v_44 → commonui_v_12 →
 * wild_ui_v_10 → title_v_7（牧场的 78 个名字全部落在前三个：44/7/27，
 * wild_ui/title 零——见下方钉表）。
 *
 * 【eval 正则教训（#514）】render-baseline.json 在 12.7MB 处起有中文符号
 * 名（diy z2_102 系），EReg.matchSub 的 pos 坐标必然错层；本文件一律用
 * 切片版 each() 迭代（余串切片成新 String 再整体 match），块切片 ≤210KB
 * 切片成本毫秒级。
 */
class SkinRouteTest {
	static inline var BASELINE:String = "tools/render-baseline.json";
	static inline var DECOMPILED:String = "legacy/decompiled/";

	// ------------------------------------------------------------------
	// 名字域（issue #515 名单：牧场 5 个启动 swf 的 273 个导出与 src 绑定
	// 对账出的 78 个「绑在别的库」的名字，按 issue 分组抄录）
	static final NAMES78:Array<String> = [
		// 窗口 13
		"WindowBg", "CloseButton", "TabBg", "TabDefault", "TabSelected", "TipBg", "HeadBg",
		"ToolBarBg", "PackBarBg", "PackClose", "PackageTab", "ItemBg", "ItemBorder",
		// 按钮 16
		"ButtonBlue", "ButtonDecorate", "ButtonFarm", "ButtonGreen", "ButtonMC", "ButtonOrange",
		"ButtonRestaurant", "ButtonShop", "ButtonWarehouse", "CameraButton", "Renewal",
		"Sort0", "Sort1", "Sort2", "Sort3", "SortMe",
		// 光标 6
		"CursorArrow", "CursorHand", "CursorHoe", "CursorHook", "CursorPesticide", "Arrow",
		// 图标 21
		"ConfirmIcon", "ErrorIcon", "SuccessIcon", "InformationIcon", "GiftIcon", "GoldIcon",
		"GoldCardsGame", "MsgIcon", "PostIcon", "RPIcon", "SellLockIcon", "ExpIcon", "QB",
		"VipIcon", "VipL1", "VipL2", "VipL3", "VipL4", "VipL5", "VipL6", "VipL7",
		// 其他 22
		"ExpBlue", "ExpBlueBg", "ExpYellow", "ExpYellowBg", "LevelAndExperienss", "LevelBlue",
		"LevelYellow", "List_Item", "List_Refresh_btn", "List_UI", "MaoPaoFlag", "Navigate",
		"Reclaim", "ShopDiyForm", "ShopSeedForm", "ShopToolForm", "WarehouseForm", "Status_u",
		"Status_z", "TalkBoxHe1", "TalkBoxMy1", "ValidateCodeContent",
	];

	// 牧场持有库钉表（moduleList first-wins，mc_main.php:21-25）。各名字
	// ∈ 对应库的 SymbolClass 导出表（swf 结构 walk 实证，#515 普查；可复
	// 核：tools/probe_symbol_types.py walk 各启动 swf 的 exports）。
	// farmui1_v_42（44）
	static final HOLDER_FARMUI1:Array<String> = [
		"WindowBg", "CloseButton", "TabBg", "TabDefault", "TabSelected", "TipBg", "HeadBg",
		"ToolBarBg", "PackBarBg", "ItemBg", "ItemBorder", "ButtonBlue", "ButtonFarm",
		"ButtonGreen", "ButtonMC", "ButtonOrange", "ButtonRestaurant", "ButtonShop",
		"ButtonWarehouse", "CameraButton", "ConfirmIcon", "ErrorIcon", "SuccessIcon",
		"InformationIcon", "GiftIcon", "GoldIcon", "GoldCardsGame", "MsgIcon", "PostIcon",
		"RPIcon", "SellLockIcon", "ExpIcon", "QB", "ExpBlue", "ExpBlueBg", "ExpYellow",
		"ExpYellowBg", "LevelAndExperienss", "LevelBlue", "LevelYellow", "MaoPaoFlag",
		"Reclaim", "TalkBoxHe1", "TalkBoxMy1",
	];
	// farmui2_v_44（7）
	static final HOLDER_FARMUI2_44:Array<String> = [
		"PackClose", "PackageTab", "ButtonDecorate", "Renewal", "Arrow", "VipIcon", "ShopDiyForm",
	];
	// commonui_v_12（27）
	static final HOLDER_COMMONUI:Array<String> = [
		"Sort0", "Sort1", "Sort2", "Sort3", "SortMe", "CursorArrow", "CursorHand", "CursorHoe",
		"CursorHook", "CursorPesticide", "VipL1", "VipL2", "VipL3", "VipL4", "VipL5", "VipL6",
		"VipL7", "List_Item", "List_Refresh_btn", "List_UI", "Navigate", "ShopSeedForm",
		"ShopToolForm", "WarehouseForm", "Status_u", "Status_z", "ValidateCodeContent",
	];

	// moduleList 序（first-wins 的比较序），mc_main.php:21-25
	static final PASTURE_ORDER:Array<String> = [
		"farmui1_v_42", "farmui2_v_44", "commonui_v_12", "wild_ui_v_10", "title_v_7",
	];

	// 普查 SAME 名单（12，字母序）。分流表里出现任何一个 = 多出（内容相同
	// 的不动）；名单缺一个 = 牧场拿错皮肤。分组见类头【普查判决】。
	static final SAME12:String = "ButtonRestaurant,GiftIcon,GoldCardsGame,GoldIcon,ItemBorder,"
		+ "MaoPaoFlag,PackClose,Renewal,ShopDiyForm,TipBg,ValidateCodeContent,VipIcon";

	// setDefaultSkin 九名字（src/module/Master2.hx:194-204 =
	// legacy/decompiled/Master2_v_142/scripts/module/Master2.as:161-172）。
	// 全部九个牧场持有库都是 farmui1_v_42：WindowBg#223、CloseButton#255、
	// ScrollBarIcon#205、ScrollBarSkin#264、ScrollUpSkin#267、
	// ScrollDownSkin#270、StepperBg#149、RightButton#154、LeftButton#158
	// （各自 src/<名字>.hx 头注里的 farmui1_v_42 导出 char id，#305 生成）。
	static final DEFAULT_SKIN9:Array<String> = [
		"WindowBg", "CloseButton", "ScrollBarIcon", "ScrollBarSkin", "ScrollUpSkin",
		"ScrollDownSkin", "StepperBg", "RightButton", "LeftButton",
	];

	static final BTN_STATES:Array<String> = ["1_up", "2_over", "3_down", "4_hittest"];

	public function new() {}

	// ------------------------------------------------------------------
	// 不变式 2（issue 测试要求「默认状态下，每个名字取到的库与现在完全相
	// 同（农场零变化）」）。必须保持全类第一个执行（utest 按声明序跑）：它
	// 断言的是「进程从未切换」的默认侧——后续用例都会显式 setSide，不依赖
	// 顺序；本用例之前有任何 setSide 就会误红。
	public function test_default_side_is_farm_and_zero_change_for_all_78() {
		Assert.equals(SkinRoute.SIDE_FARM, SkinRoute.getSide(),
			"进程未切换时默认侧必须是农场（issue #515：shim 状态默认农场，切换单元 #516/#517 才动它）");
		var gaps:Array<String> = [];
		for (v in verdicts()) {
			var got:String = SkinRoute.route(v.srcLib, v.name);
			if (got != v.srcLib) {
				gaps.push(v.name + "：" + v.srcLib + " → " + got + "（默认侧必须恒等现行绑定）");
			}
		}
		Assert.equals(0, gaps.length, report("默认侧零变化", gaps));
	}

	// ------------------------------------------------------------------
	// 不变式 1 的普查锚（issue 测试要求「分流表与普查结果一致」的证据半
	// 边）：判决通道计数、SAME 名单、哈希锚、first-wins 活体校验、src 绑
	// 定域。纯对 frozen 产物的推导，无被测代码参与——实现前绿是本用例的
	// 正常形态（红 = 普查推导或基线漂移，与 SkinRoute 无关）。
	public function test_census_anchors_channels_holders_first_wins() {
		// 名字域与钉表自洽：78 名单、三组持有库 44/7/27、并集互斥全覆盖
		Assert.equals(78, NAMES78.length, "分流名字域必须是 78（issue #515 名单）");
		Assert.equals(44, HOLDER_FARMUI1.length, "farmui1_v_42 持有 44 名");
		Assert.equals(7, HOLDER_FARMUI2_44.length, "farmui2_v_44 持有 7 名");
		Assert.equals(27, HOLDER_COMMONUI.length, "commonui_v_12 持有 27 名");
		var holderCount:Map<String, Int> = new Map();
		for (g in [HOLDER_FARMUI1, HOLDER_FARMUI2_44, HOLDER_COMMONUI]) {
			for (n in g) {
				holderCount.set(n, (holderCount.get(n) == null ? 0 : holderCount.get(n)) + 1);
			}
		}
		var dupOrMissing:Array<String> = [];
		for (n in NAMES78) {
			var c:Int = holderCount.get(n) == null ? 0 : holderCount.get(n);
			if (c != 1) dupOrMissing.push(n + "×" + c);
		}
		Assert.equals(0, dupOrMissing.length,
			report("持有库钉表必须恰好覆盖 78 名单一次（多/缺/重都是裁决点）", dupOrMissing));

		// 判决通道计数钉死（verdicts() 有通道缺口会直接 throw）
		var tally:Map<String, Int> = new Map();
		var vs = verdicts();
		for (v in vs) {
			var k:String = v.channel + ":" + (v.same ? "SAME" : "DIFF");
			tally.set(k, (tally.get(k) == null ? 0 : tally.get(k)) + 1);
		}
		Assert.equals(9, tallyCount(tally, "T2:SAME"),
			"T2 通道 SAME 9：TipBg/ItemBorder/ButtonRestaurant/GiftIcon/GoldIcon/GoldCardsGame/MaoPaoFlag/ShopDiyForm/ValidateCodeContent");
		Assert.equals(52, tallyCount(tally, "T2:DIFF"), "T2 通道 DIFF 52（61 覆盖 = 9+52）");
		Assert.equals(1, tallyCount(tally, "BTN:SAME"), "按钮四态通道 SAME 1：Renewal（890B 四态全等）");
		Assert.equals(1, tallyCount(tally, "BTN:DIFF"), "按钮四态通道 DIFF 1：CameraButton（43×42 vs 46×40）");
		Assert.equals(1, tallyCount(tally, "PNG:SAME"), "位图通道 SAME 1：VipIcon（325B 全等）");
		Assert.equals(12, tallyCount(tally, "PNG:DIFF"),
			"位图通道 DIFF 12：Sort0-3/SortMe（24×24）+ VipL1-7（16×13）");
		Assert.equals(1, tallyCount(tally, "KIND:DIFF"),
			"定义类型通道 DIFF 1：ButtonDecorate（farm DefineSprite vs 牧场 DefineButton2#4）");
		Assert.equals(1, tallyCount(tally, "PINNED:SAME"), "钉案通道 SAME 1：PackClose（类头【PINNED】链）");
		Assert.equals(12, [for (v in vs) if (v.same) v.name].length, "SAME 合计 12");
		Assert.equals(66, [for (v in vs) if (!v.same) v.name].length, "DIFF 合计 66");

		// SAME 名单钉死（防判决静默翻转：某名字换通道/换结论都必须显式改这行）
		var sameSorted:Array<String> = [for (v in vs) if (v.same) v.name];
		sameSorted.sort(Reflect.compare);
		Assert.equals(SAME12, sameSorted.join(","),
			"普查 SAME 名单（12，字母序）——多出或缺少都是分流表的裁决点");

		// 哈希锚：抽取的字节必须是基线里的已知值（防基线重生成后静默漂移）
		Assert.equals("f9827632ef153c039d22ba90979be665",
			fshots(blocks.get("farmui_full_v_40"), "TipBg").get("f1"),
			"TipBg farm f1 哈希锚（tools/render-baseline.json）");
		Assert.equals("f9827632ef153c039d22ba90979be665",
			fshots(blocks.get("farmui1_v_42"), "TipBg").get("f1"),
			"TipBg 牧场 f1 哈希锚——SAME 的实证样本");
		Assert.equals("b661eb692da641ca01229292aca869a9",
			fshots(blocks.get("farmui_full_v_40"), "WindowBg").get("f1"),
			"WindowBg farm f1 哈希锚（504×313）");
		Assert.equals("b5e30c36529ff615af5ac6e93d6da3be",
			fshots(blocks.get("farmui1_v_42"), "WindowBg").get("f1"),
			"WindowBg 牧场 f1 哈希锚（200×128）——DIFF 的实证样本");

		// first-wins 活体校验（T2 覆盖的 61 个）：持有库块里有记录、moduleList
		// 更早的库里没有。非 T2 的 17 个（位图/按钮）没有渲染基线记录，持有库
		// 钉表靠 SymbolClass 导出表出处（见钉表注释）。
		for (v in vs) {
			if (v.channel != "T2") continue;
			Assert.isTrue(Lambda.count(fshots(blocks.get(v.holder), v.name)) > 0,
				v.name + " 持有库 " + v.holder + " 的 T2 块必须有记录");
			var seenHolder:Bool = false;
			for (lib in PASTURE_ORDER) {
				if (lib == v.holder) {
					seenHolder = true;
					break;
				}
				Assert.equals(0, Lambda.count(fshots(blocks.get(lib), v.name)),
					v.name + " 在更早的 " + lib + " 不得有记录（first-wins 钉表错位）");
			}
			Assert.isTrue(seenHolder, v.name + " 持有库 " + v.holder + " 必须在 moduleList 序内");
		}

		// src 绑定域：78 个现状全落农场库（76 farmui_full_v_40 +
		// PackClose/Arrow farmui2_v_58）——「现在取到的库」零变化的输入侧
		var byFarmLib:Map<String, Int> = new Map();
		for (v in vs) {
			byFarmLib.set(v.srcLib, (byFarmLib.get(v.srcLib) == null ? 0 : byFarmLib.get(v.srcLib)) + 1);
			if (v.srcLib != "farmui_full_v_40" && v.srcLib != "farmui2_v_58") {
				Assert.fail(v.name + " 现行绑定落 " + v.srcLib + "——不在农场两库，先裁决名字域");
			}
		}
		Assert.equals(76, byFarmLib.get("farmui_full_v_40"), "farmui_full_v_40 绑定 76 名");
		Assert.equals(2, byFarmLib.get("farmui2_v_58"), "farmui2_v_58 绑定 2 名（PackClose/Arrow）");
	}

	// ------------------------------------------------------------------
	// 不变式 1+3（issue 测试要求「切到牧场后，78 个里内容不同的都取牧场
	// 库；切回后恢复」+「多出或缺少都红」）：普查 DIFF 名逐个必须翻到持有
	// 库、SAME 名逐个必须不动（多出的表项在这里现形），表外名字恒等，切回
	// 全部复原。
	public function test_pasture_side_routes_census_diff_and_restore_on_switch_back() {
		SkinRoute.setSide(SkinRoute.SIDE_PASTURE);
		var gapsFlips:Array<String> = [];
		for (v in verdicts()) {
			var got:String = SkinRoute.route(v.srcLib, v.name);
			var expect:String = v.same ? v.srcLib : v.holder;
			if (got != expect) {
				gapsFlips.push(v.name + "：" + v.srcLib + " → " + got + "，期望 " + expect
					+ (v.same ? "（内容相同不动）" : "（" + v.channel + " 判 DIFF，取牧场份）"));
			}
		}
		// 表外名字（牧场 273 导出普查里没有同名的）分流必须恒等——多出方向
		// 的另一半：分流表键域只能是普查 DIFF 集。三件现行绑定 farmui_full_v_40
		// 的农场专有符号（工具光标 + 可摘取角标）实证不在牧场启动库导出表里。
		for (n in ["CursorWater", "CursorWeed", "canPickIcon"]) {
			var lib:String = srcBinding(n);
			Assert.equals(lib, SkinRoute.route(lib, n),
				n + " 表外名字牧场侧必须恒等 " + lib + "（不在 78 域 = 牧场启动库无此导出，分流表不得越界）");
		}
		// 切回恢复
		SkinRoute.setSide(SkinRoute.SIDE_FARM);
		var gapsRestore:Array<String> = [];
		for (v in verdicts()) {
			var got:String = SkinRoute.route(v.srcLib, v.name);
			if (got != v.srcLib) {
				gapsRestore.push(v.name + "：" + v.srcLib + " → " + got + "（切回农场必须复原）");
			}
		}
		Assert.equals(0, gapsFlips.length, report("牧场侧分流与普查不一致", gapsFlips));
		Assert.equals(0, gapsRestore.length, report("切回农场未复原", gapsRestore));
	}

	// ------------------------------------------------------------------
	// 不变式 4（issue 测试要求「Master2.setDefaultSkin 用的 9 个名字全部
	// 覆盖」）：九名字活体提取自 src/module/Master2.hx，逐一钉「牧场侧全
	// 落 farmui1_v_42」+「农场侧零变化」。两个翻的（WindowBg/CloseButton，
	// 普查 DIFF）走分流表；七个 LipiUI 滚动条/步进器皮肤（#305 时就绑
	// farmui1_v_42——牧场自己的库）分流表恒等放行。MaterialLib.getClass
	// → Type.resolveClass 编译期类表（#289 形态），所以九个名字的 shim 类
	// 缺一个 = setDefaultSkin 槽位空白，srcBinding 对缺类直接红。
	public function test_setDefaultSkin_nine_names_all_covered() {
		var txt:String = File.getContent("src/module/Master2.hx");
		var fnAt:Int = txt.indexOf("function setDefaultSkin");
		if (fnAt < 0) {
			throw "src/module/Master2.hx 缺 setDefaultSkin——提取域变了，先改本测试（显式裁决）";
		}
		var bodyEnd:Int = txt.indexOf("\n\t}", fnAt);
		if (bodyEnd < 0) {
			throw "src/module/Master2.hx setDefaultSkin 函数体收尾形态变了，先改本测试";
		}
		var names:Array<String> = [];
		each(~/MaterialLib\.getInstance\(\)\.getClass\("([^"]+)"\)/, txt.substring(fnAt, bodyEnd),
			function(r) names.push(r.matched(1)));
		Assert.equals(DEFAULT_SKIN9.join(","), names.join(","),
			"setDefaultSkin 的 getClass 九名字（含顺序，Master2.hx:194-204 = Master2.as:161-172）");

		// 牧场侧：九个槽位全部取到牧场自己的 farmui1_v_42 份
		SkinRoute.setSide(SkinRoute.SIDE_PASTURE);
		var gaps:Array<String> = [];
		for (n in names) {
			var lib:String = srcBinding(n);
			var got:String = SkinRoute.route(lib, n);
			if (got != "farmui1_v_42") {
				gaps.push(n + "：" + lib + " → " + got + "（牧场侧必须落 farmui1_v_42，char id 见 DEFAULT_SKIN9 注）");
			}
		}
		Assert.equals(0, gaps.length, report("setDefaultSkin 九名字牧场侧未全覆盖", gaps));

		// 农场侧零变化（七皮肤保持 #305 的 farmui1_v_42、两翻的保持农场库）
		SkinRoute.setSide(SkinRoute.SIDE_FARM);
		var gapsFarm:Array<String> = [];
		for (n in names) {
			var lib:String = srcBinding(n);
			if (SkinRoute.route(lib, n) != lib) {
				gapsFarm.push(n + "：" + lib + " → " + SkinRoute.route(lib, n) + "（农场侧零变化）");
			}
		}
		Assert.equals(0, gapsFarm.length, report("setDefaultSkin 九名字农场侧被误动", gapsFarm));
	}

	// ==================================================================
	// 普查判决（类头【普查判决】的活体推导；进程内缓存，legacy 只读）

	static var verdictsCache:Array<Verdict> = null;

	static function verdicts():Array<Verdict> {
		if (verdictsCache != null) {
			return verdictsCache;
		}
		ensureBaseline();
		var out:Array<Verdict> = [];
		for (name in NAMES78) {
			var srcLib:String = srcBinding(name);
			var holder:String = holderOf(name);
			var fs:Map<String, String> = fshots(blocks.get(srcLib), name);
			var ps:Map<String, String> = fshots(blocks.get(holder), name);
			var channel:String = null;
			var same:Bool = false;
			if (Lambda.count(fs) > 0 && Lambda.count(ps) > 0) {
				channel = "T2";
				same = mapEq(fs, ps);
			} else {
				var fbtn:String = buttonDir(srcLib, name);
				var pbtn:String = buttonDir(holder, name);
				if (fbtn != null && pbtn != null) {
					channel = "BTN";
					same = buttonStatesEq(fbtn, pbtn);
				} else {
					var fimg:Array<String> = imagePngs(srcLib, name);
					var pimg:Array<String> = imagePngs(holder, name);
					if (fimg.length > 0 && pimg.length > 0) {
						channel = "PNG";
						same = pngsEq(fimg, pimg);
					} else if (pbtn != null && Lambda.count(fs) > 0) {
						// 牧场侧是 DefineButton2（FFDec button/ 状态导出在）、
						//农场侧有 T2 逐帧记录（按钮是叶子不进 T2）——定义类型不同
						channel = "KIND";
						same = false;
					} else if (name == "PackClose") {
						// 类头【PINNED】：原始 swf 结构对拍 SAME（farmui2_v_58
						// 不在反编译批次、按钮不进 T2，无两侧共同产物）
						channel = "PINNED";
						same = true;
					} else {
						throw "普查通道缺口：" + name + "（T2 无记录、FFDec 两侧无对拍产物、无钉案）"
							+ "——基线/反编译重生成过？先复核产物再改本测试";
					}
				}
			}
			out.push({name: name, srcLib: srcLib, holder: holder, channel: channel, same: same});
		}
		verdictsCache = out;
		return out;
	}

	// src/<名字>.hx 现行绑定（生成器产物：bind 形态唯一）。「现在取到的库」
	// 从盘上活取，src 改绑本测试自动跟随；钉死的是名字域、判决与持有库。
	// 文件名按 @:native 约定解析（src/CanPickIcon.hx:10-14,25）：小写开头符
	// 号名 Haxe 跨模块引用不了，类名取首字母大写变体、@:native 键改回原符
	// 号名——文件名跟类名走（canPickIcon 的类文件是 src/CanPickIcon.hx），
	// 而 bind 调用里始终是原符号名，故两份用同一条正则取绑定库。
	static function srcBinding(name:String):String {
		var path:String = "src/" + name + ".hx";
		if (!FileSystem.exists(path)) {
			path = "src/" + name.substr(0, 1).toUpperCase() + name.substr(1) + ".hx";
			if (!FileSystem.exists(path)) {
				throw name + " 无符号类（src/" + name + ".hx 与其大写变体均缺）——#289/#305 同族：shim 缺席即 getClass 恒 null 素材空白";
			}
		}
		var libs:Array<String> = [];
		each(new EReg("SymbolClass\\.(bind|bindButton|bindBitmap)\\(this, \"([^\"]+)\", \"" + name + "\"\\)", ""),
			File.getContent(path), function(r) libs.push(r.matched(2)));
		if (libs.length != 1) {
			throw name + "（" + path + "）的 bind 调用数 " + libs.length + " ≠ 1——形态漂移，先改本测试";
		}
		return libs[0];
	}

	static function holderOf(name:String):String {
		if (HOLDER_FARMUI1.indexOf(name) >= 0) return "farmui1_v_42";
		if (HOLDER_FARMUI2_44.indexOf(name) >= 0) return "farmui2_v_44";
		if (HOLDER_COMMONUI.indexOf(name) >= 0) return "commonui_v_12";
		throw name + " 不在牧场持有库钉表——78 名单与钉表必须同步改（显式裁决）";
	}

	// 库 id → 基线/部署里的 swf 路径（legacy/manifest.json 的部署树结构）
	static function swfPathOf(libId:String):String {
		return switch (libId) {
			case "farmui_full_v_40": "source/core/module/ui/main/farmui_full_v_40.swf";
			case "farmui2_v_58": "source/core/module/ui/main/farmui2_v_58.swf";
			case "farmui1_v_42": "source/core/module/mc/main/farmui1_v_42.swf";
			case "farmui2_v_44": "source/core/module/mc/main/farmui2_v_44.swf";
			case "commonui_v_12": "source/core/module/mc/main/commonui_v_12.swf";
			case "wild_ui_v_10": "source/core/module/mc/farm/wild/wild_ui_v_10.swf";
			case "title_v_7": "source/core/module/mc/main/title_v_7.swf";
			default: throw "未知库 id " + libId;
		};
	}

	// ---- render-baseline.json（21MB 单行 JSON，2027-01-02 实测块序：牧
	// 场系 wild_ui→commonui→farmui1→farmui2_44→title→…5.4MB 其他 module
	// swf→farmui2_v_58→farmui_full）。游标序定位省一遍全量扫描，块序漂移
	// 回退全量 indexOf，再缺当场红。块尾必须逐 key 探到第一条「别的库」
	// 的 key 为止——相邻两库之间可能夹着其他 module swf 的块（task_v_1 里
	// 就有同名 ButtonOrange/ExpIcon 的记录，吃进块里就是假拍点）。 ----
	static final BLOCK_ORDER:Array<String> = [
		"wild_ui_v_10", "commonui_v_12", "farmui1_v_42", "farmui2_v_44",
		"title_v_7", "farmui2_v_58", "farmui_full_v_40",
	];

	static var baselineText:String = null;
	static var blocks:Map<String, String> = null;

	static function ensureBaseline():Void {
		if (blocks != null) return;
		baselineText = File.getContent(BASELINE);
		blocks = new Map<String, String>();
		var cursor:Int = 0;
		for (lib in BLOCK_ORDER) {
			var needle:String = "\"" + swfPathOf(lib) + "|";
			var a:Int = baselineText.indexOf(needle, cursor);
			if (a < 0) a = baselineText.indexOf(needle);
			if (a < 0) {
				throw "render-baseline.json 缺 " + lib + " 块——基线重生成后丢了启动素材库，先复核基线";
			}
			var probe:Int = a;
			var end:Int = baselineText.length;
			while (true) {
				var next:Int = baselineText.indexOf("\"source/core/module/", probe + 1);
				if (next < 0) break;
				if (!StringTools.startsWith(baselineText.substr(next, needle.length), needle)) {
					end = next;
					break;
				}
				probe = next;
			}
			blocks.set(lib, baselineText.substr(a, end - a));
			cursor = a + 1;
		}
	}

	/** block 内 <名字> 的 f 帧拍点表（f帧号 → 哈希；s 实例拍点不取）。 */
	static function fshots(block:String, name:String):Map<String, String> {
		var out:Map<String, String> = new Map();
		each(new EReg("\\|" + name + "\\|(f[0-9]+)\":\\{\"hash\":\"([0-9a-f]+)\"", ""), block,
			function(r) out.set(r.matched(1), r.matched(2)));
		return out;
	}

	// eval 的 EReg.matchSub 把 pos 当 UTF-8 字节位、matchedPos() 回字符位
	// （#514 教训；本基线 12.7MB 起有中文符号名，坐标必然错层）——安全迭代 =
	// 每轮把余串切片成新 String 再整体 match()。块 ≤210KB、命中 ≤ 数十，
	// 切片成本毫秒级（PastureAssetReconcileTest.each 同款）。
	static function each(re:EReg, s:String, fn:EReg->Void):Void {
		var rest:String = s;
		while (re.match(rest)) {
			var m:{pos:Int, len:Int} = re.matchedPos();
			if (m.len <= 0) break;
			fn(re);
			rest = rest.substr(m.pos + m.len);
		}
	}

	// ---- FFDec 反编译产物通道 ----

	static function imagePngs(libId:String, name:String):Array<String> {
		var dir:String = DECOMPILED + libId + "/images";
		if (!FileSystem.exists(dir)) return [];
		var out:Array<String> = [];
		var re:EReg = new EReg("^[0-9]+_" + name + "\\.png$", "");
		for (f in FileSystem.readDirectory(dir)) {
			if (re.match(f)) out.push(dir + "/" + f);
		}
		out.sort(Reflect.compare);
		return out;
	}

	static function buttonDir(libId:String, name:String):String {
		var dir:String = DECOMPILED + libId + "/button";
		if (!FileSystem.exists(dir)) return null;
		var re:EReg = new EReg("^DefineButton2_[0-9]+_" + name + "$", "");
		for (d in FileSystem.readDirectory(dir)) {
			if (re.match(d)) return dir + "/" + d;
		}
		return null;
	}

	static function pngsEq(a:Array<String>, b:Array<String>):Bool {
		if (a.length != b.length) return false;
		for (i in 0...a.length) {
			if (File.getBytes(a[i]).compare(File.getBytes(b[i])) != 0) return false;
		}
		return true;
	}

	static function buttonStatesEq(fbtn:String, pbtn:String):Bool {
		for (st in BTN_STATES) {
			if (File.getBytes(fbtn + "/" + st + ".png").compare(File.getBytes(pbtn + "/" + st + ".png")) != 0) {
				return false;
			}
		}
		return true;
	}

	// ---- 杂件 ----

	static function mapEq(a:Map<String, String>, b:Map<String, String>):Bool {
		if (Lambda.count(a) != Lambda.count(b)) return false;
		for (k => v in a) {
			if (b.get(k) != v) return false;
		}
		return true;
	}

	static function tallyCount(tally:Map<String, Int>, key:String):Int {
		return tally.get(key) == null ? 0 : tally.get(key);
	}

	static function report(what:String, gaps:Array<String>):String {
		var msg:String = what + " " + gaps.length + " 处：\n" + gaps.slice(0, 8).join("\n");
		if (gaps.length > 8) msg += "\n…（余 " + (gaps.length - 8) + " 处略）";
		return msg;
	}
}

typedef Verdict = {
	name:String,
	srcLib:String,
	holder:String,
	channel:String,
	same:Bool,
};
