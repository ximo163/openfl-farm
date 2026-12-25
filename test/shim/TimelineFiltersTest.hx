package shim;

// 模块 import：把 TimelineFilters.hx 模块的子类型（enum TimelineFilter）
// 一并带进短名作用域（同包裸短名解析不到模块子类型，容器内实测）
import shim.TimelineFilters;

import utest.Assert;

/**
 * shim.TimelineFilters（issue #329 症状 1：时间轴自带滤镜的解码与普查
 * 登记）的契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：data.json 滤镜编码的解码表（decodeFilter——编码唯一来源
 * haxelib swf 3.4.0 AnimateLibrary.__parseFilters
 * src/swf/exporters/animate/AnimateLibrary.hx:580-610：0=Blur /
 * 1=ColorMatrix / 2=DropShadow / 3=Glow 四型，null/空/未知型不产出），
 * 与主界面常驻 UI 六库的时间轴滤镜普查登记表（census——issue 要做
 * 什么 #3「普查时间轴自带滤镜的其他元件，列出清单并确认一起修好」）。
 *
 * 出处策略：原版没有本逻辑（这是修引擎行为差的登记面），需求出处一律
 * 标 // issue #329；表内**值**（滤镜数组、符号 char id、实例名）= 转换
 * 产物 export/html5/obj/libraries/<lib>.zip 的 data.json 逐字实读
 * （2026-12-25 本容器对全部 4656 个转换 zip 扫描的登记面，符号 char id
 * 在 symbols[].id；FarmInfoPlus 三行的 filters 与 issue 正文素材事实
 * 「颜色 255,255,255、不透明、blur 3、强度 10」一致）。
 *
 * 期望值手工核对（不用被测公式反推）：16777215 = 0xFFFFFF 白；
 * 13260 = 0x33CC；fixed8 折算浮点（89.9993809572637、44.999253346525、
 * 19.8984375、3.296875、1.8984375、1.3984375、0.5、0.828125）是
 * data.json 序列化的原样值，不四舍五入。
 *
 * 归 implement 不进本测试的面（stub 类头「明确不进本契约的面」节同述）：
 * - 介入机制与钩子时机（树扫路 #328 CacheHiRes 先例或其他接缝）；
 * - 症状 1 的修正/等效画法公式（暗晕根因未闭案，implement 先按 issue
 *   要做什么 #1 用同一套素材跑 html5 复现再定形态）；
 * - issue 验收第 3 条的渲染测试（时间轴发光滤镜文本框、半透明底板 +
 *   阴影容器，修复前红）：eval 无渲染通道，归 tools/ 探针 + CI/真机；
 * - 全资产普查清单（196 库 11441 条，2026-12-25 实扫数）归 implement
 *   的 PR/handbook 页，census() 范围钉在主界面常驻六库。
 */
class TimelineFiltersTest {
	public function new() {}

	// 单条解码断言：Type.enumEq 比较枚举构造器与全部参数（Haxe 对带参
	// 枚举禁用 ==，容器内实测 Type.enumEq 可用）
	function expectFilter(entry:Array<Dynamic>, expected:TimelineFilter, why:String) {
		var actual = TimelineFilters.decodeFilter(entry);
		Assert.isTrue(Type.enumEq(expected, actual),
			why + "：decodeFilter(" + Std.string(entry) + ") = " + Std.string(actual));
	}

	// census 登记断言：六库登记表里存在 (库, 符号 id, 类名, 子件名, 滤镜)
	// 完全一致的一行（多行同键不同滤镜的按 filters 区分）
	function assertCensusRow(library:String, symbolId:Int, symbol:String, child:String, filters:Array<TimelineFilter>, why:String) {
		var rows = TimelineFilters.census();
		var found = false;
		for (row in rows) {
			if (row.library == library && row.symbolId == symbolId && row.symbol == symbol && row.child == child) {
				if (row.filters.length == filters.length) {
					var same = true;
					for (i in 0...filters.length) {
						if (!Type.enumEq(filters[i], row.filters[i])) {
							same = false;
							break;
						}
					}
					if (same) {
						found = true;
						break;
					}
				}
			}
		}
		Assert.isTrue(found, why + "：census 缺行 " + library + "#" + symbolId + " " + symbol + "/" + child + " " + Std.string(filters));
	}

	// —— decodeFilter：Glow 型（型号 3）——

	// 表值 = data.json 实读；编码位次 = __parseFilters :602-603 case 3
	public function test_decode_glow_table() {
		var cases:Array<{entry:Array<Dynamic>, expected:TimelineFilter, why:String}> = [
			{
				// issue #329 素材事实：farmui_full_v_40 char#184 FarmInfoPlus
				// 帧 0 healthText/growText/stepText 各带此滤镜
				entry: [3, 16777215, 1, 3, 3, 10, 1, false, false],
				expected: TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false),
				why: "土地详情三文本的白描边滤镜（白、不透明、blur 3、强度 10、q1）"
			},
			{
				// water_ui_v_0 char#27 FishUnlockBg fishName
				entry: [3, 16777215, 1, 5, 5, 10, 1, false, false],
				expected: TimelineFilter.GlowFilter(16777215, 1, 5, 5, 10, 1, false, false),
				why: "FishUnlockBg 白光 blur 5 同强度 10"
			},
			{
				// farmui_full_v_40 char#297 SortA_btn（commonui_v_12 char#66 同值）
				entry: [3, 13260, 1, 5, 5, 1, 1, false, false],
				expected: TimelineFilter.GlowFilter(13260, 1, 5, 5, 1, 1, false, false),
				why: "SortA_btn 按钮光晕（0x33CC）"
			},
			{
				// farmui_full_v_40 char#270 HarvestPlusA 子件 txt
				entry: [3, 16777113, 1, 2, 2, 10, 2, false, false],
				expected: TimelineFilter.GlowFilter(16777113, 1, 2, 2, 10, 2, false, false),
				why: "HarvestPlusA txt 光晕（quality 2 透传）"
			},
			{
				// farmui_full_v_40 char#151 PostWindowBG 第一行
				entry: [3, 1207695, 1, 2, 2, -1, 1, false, false],
				expected: TimelineFilter.GlowFilter(1207695, 1, 2, 2, -1, 1, false, false),
				why: "PostWindowBG 负强度 -1 原样（SWF 允许负 strength）"
			},
			{
				// water_ui_v_0 char#33
				entry: [3, 16707328, 1, 5, 5, 1.8984375, 1, false, false],
				expected: TimelineFilter.GlowFilter(16707328, 1, 5, 5, 1.8984375, 1, false, false),
				why: "water_ui 符号 33 光晕（fixed8 小数强度逐位不四舍五入）"
			},
			{
				// farmui1_v_42 char#115 BB 子件 nummc
				entry: [3, 16777215, 1, 0, 0, 1, 1, false, false],
				expected: TimelineFilter.GlowFilter(16777215, 1, 0, 0, 1, 1, false, false),
				why: "BB nummc 零半径白光（blur 0 合法）"
			}
		];
		for (c in cases) {
			expectFilter(c.entry, c.expected, c.why);
		}
	}

	// —— decodeFilter：DropShadow 型（型号 2）——

	// 编码位次 = __parseFilters :598-600 case 2（12 个载荷位）
	public function test_decode_drop_shadow_table() {
		var cases:Array<{entry:Array<Dynamic>, expected:TimelineFilter, why:String}> = [
			{
				// farmui_full_v_40 char#707/699（farmui2_v_58 char#183 同值）
				entry: [2, 1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false],
				expected: TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false),
				why: "白阴影 1px/近 90°（angle 原样）"
			},
			{
				// farmui_full_v_40 char#588 lock_mc_46（commonui_v_12 char#240 WarehouseForm 同值）
				entry: [2, 0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false],
				expected: TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false),
				why: "lock_mc_46 红阴影（距离 0、strength 3.296875、q2）"
			},
			{
				// water_ui_v_0 char#49 HarvestFishFlag 第二行
				entry: [2, 0, 44.999253346525, 0, 1, 3, 3, 0.5, 1, false, false, false],
				expected: TimelineFilter.DropShadowFilter(0, 44.999253346525, 0, 1, 3, 3, 0.5, 1, false, false, false),
				why: "HarvestFishFlag 黑阴影（strength 0.5）"
			},
			{
				// farmui_full_v_40 char#151 PostWindowBG 第二行的第二枚
				entry: [2, 2, 44.999253346525, 1207695, 1, 2, 2, 8, 1, false, false, false],
				expected: TimelineFilter.DropShadowFilter(2, 44.999253346525, 1207695, 1, 2, 2, 8, 1, false, false, false),
				why: "PostWindowBG 蓝阴影（strength 8）"
			},
			{
				// farmui2_v_58 char#146 BlackUpgradeShare 第三行
				entry: [2, 0, 44.999253346525, 4066573, 1, 5, 5, 10, 1, false, false, false],
				expected: TimelineFilter.DropShadowFilter(0, 44.999253346525, 4066573, 1, 5, 5, 10, 1, false, false, false),
				why: "BlackUpgradeShare 阴影（blur 5/5、strength 10）"
			}
		];
		for (c in cases) {
			expectFilter(c.entry, c.expected, c.why);
		}
	}

	// —— decodeFilter：其余型号与回退 ——

	// null/空/未知型 → null（__parseFilters :588 对 null 与空跳过、:605
	// default 支不产出）；Blur/ColorMatrix 编码位次 :592-593/:595-596
	public function test_decode_edge_table() {
		expectFilter([0, 4, 4, 2], TimelineFilter.BlurFilter(4, 4, 2),
			"型号 0 = Blur(blurX, blurY, quality)");
		// ColorMatrix 的枚举载荷是数组，Type.enumEq 对数组参数按引用比
		// （容器内实测：值相等的新数组判 false）——矩阵断言逐项比，不锁
		// 「透传同一引用」这种库级实现细节
		var matrix:Array<Float> = [
			1, 0, 0, 0, 0,
			0, 1, 0, 0, 0,
			0, 0, 1, 0, 0,
			0, 0, 0, 1, 0
		];
		var cmEntry:Array<Dynamic> = [1, matrix];
		var decodedMatrix = TimelineFilters.decodeFilter(cmEntry);
		var matrixOk = false;
		switch (decodedMatrix) {
			case TimelineFilter.ColorMatrixFilter(m):
				matrixOk = m.length == matrix.length;
				if (matrixOk) {
					for (i in 0...matrix.length) {
						if (m[i] != matrix[i]) {
							matrixOk = false;
							break;
						}
					}
				}
			default:
		}
		Assert.isTrue(matrixOk, "型号 1 = ColorMatrix（矩阵逐项透传，" + Std.string(decodedMatrix) + "）");
		Assert.isNull(TimelineFilters.decodeFilter([9, 1, 2]),
			"未知型号 9 → null（default 支不产出）");
		Assert.isNull(TimelineFilters.decodeFilter([]),
			"空数组 → null（长度 0 跳过）");
		Assert.isNull(TimelineFilters.decodeFilter(null),
			"null 条目 → null（null 跳过）");
	}

	// —— census：症状 1 的白光文字族（「一起修好」的族成员）——

	// 白光 (0xFFFFFF, alpha 1, blur 3/3, strength 10, q1) 挂在动态文本上
	// 的族 = 土地详情（FarmInfoPlus）+ 鱼塘详情（MCFishTip）+ farmui1 的
	// Animalnfo/ProductInfo 详情浮层——六库内恰 7 条，多一条即普查失实
	public function test_census_white_glow_text_family_complete() {
		var glow = TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false);
		var family:Array<{lib:String, id:Int, cls:String, child:String, why:String}> = [
			{lib: "farmui_full_v_40", id: 184, cls: "FarmInfoPlus", child: "healthText", why: "土地详情健康文本"},
			{lib: "farmui_full_v_40", id: 184, cls: "FarmInfoPlus", child: "growText", why: "土地详情生长文本"},
			{lib: "farmui_full_v_40", id: 184, cls: "FarmInfoPlus", child: "stepText", why: "土地详情发芽倒计时文本"},
			{lib: "water_ui_v_0", id: 75, cls: "MCFishTip", child: "growText", why: "鱼塘详情生长文本（同族异库）"},
			{lib: "water_ui_v_0", id: 75, cls: "MCFishTip", child: "stepText", why: "鱼塘详情倒计时文本（同族异库）"},
			{lib: "farmui1_v_42", id: 289, cls: "Animalnfo", child: "info", why: "动物详情 info 文本（同族异库）"},
			{lib: "farmui1_v_42", id: 283, cls: "ProductInfo", child: "info", why: "产品详情 info 文本（同族异库）"}
		];
		for (m in family) {
			assertCensusRow(m.lib, m.id, m.cls, m.child, [glow], m.why);
		}
		// 族完整性：六库登记表里白光 3/3/10 的行恰 7 条（上表逐一在场 +
		// 无未登记成员——多出的行说明普查登记面失实，少一条上面已红）
		var rows = TimelineFilters.census();
		var hit = 0;
		for (row in rows) {
			if (row.filters.length == 1 && Type.enumEq(glow, row.filters[0])) {
				hit++;
				var known = false;
				for (m in family) {
					if (m.lib == row.library && m.id == row.symbolId && m.child == row.child) {
						known = true;
						break;
					}
				}
				Assert.isTrue(known, "白光 3/3/10 族出现未登记成员：" + row.library + "#" + row.symbolId + "/" + row.child);
			}
		}
		Assert.equals(7, hit, "白光 3/3/10 文字族在六库内恰 7 条");
	}

	// —— census：farmui_full_v_40 的登记面 ——

	public function test_census_rows_farmui_full_v_40() {
		var g = function(color:Int, blur:Float, strength:Float, q:Int):TimelineFilter {
			return TimelineFilter.GlowFilter(color, 1, blur, blur, strength, q, false, false);
		};
		assertCensusRow("farmui_full_v_40", 297, "SortA_btn", "", [g(13260, 5, 1, 1)], "SortA_btn 按钮光晕");
		assertCensusRow("farmui_full_v_40", 294, "SortB_btn", "", [g(13260, 5, 1, 1)], "SortB_btn 按钮光晕");
		assertCensusRow("farmui_full_v_40", 270, "HarvestPlusA", "txt", [g(16777113, 2, 10, 2)], "HarvestPlusA txt 光晕");
		assertCensusRow("farmui_full_v_40", 270, "HarvestPlusA", "", [g(16777113, 2, 10, 2)], "HarvestPlusA 本体位光晕");
		assertCensusRow("farmui_full_v_40", 265, "HarvestPlusB", "txt", [g(16777113, 2, 10, 2)], "HarvestPlusB txt 光晕");
		assertCensusRow("farmui_full_v_40", 151, "PostWindowBG", "", [g(1207695, 2, -1, 1)], "PostWindowBG 负强度光晕");
		assertCensusRow("farmui_full_v_40", 151, "PostWindowBG", "",
			[
				TimelineFilter.GlowFilter(4238807, 1, 6, 6, 19.8984375, 1, false, false),
				TimelineFilter.DropShadowFilter(2, 44.999253346525, 1207695, 1, 2, 2, 8, 1, false, false, false)
			],
			"PostWindowBG 双滤镜行（光晕 + 阴影，保序）");
		assertCensusRow("farmui_full_v_40", 588, "farmui_full_1_fla.lock_mc_46", "",
			[TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)],
			"lock_mc_46 红阴影");
		assertCensusRow("farmui_full_v_40", 22, "dailyMissionButton", "timeLimitText", [g(16441494, 5, 10, 1)],
			"日常任务按钮限时文本光晕");
		assertCensusRow("farmui_full_v_40", 328, "", "", [g(16777215, 2, 1, 3)], "符号 328 白光（quality 3）");
		assertCensusRow("farmui_full_v_40", 328, "", "", [g(0, 3, 1, 3)], "符号 328 黑光（color 0）");
		assertCensusRow("farmui_full_v_40", 707, "", "",
			[TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)],
			"符号 707 白阴影");
		assertCensusRow("farmui_full_v_40", 699, "", "",
			[TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)],
			"符号 699 白阴影（与 707 同值异符号）");
	}

	// —— census：farmui1_v_42 / farmui2_v_58 的登记面 ——

	public function test_census_rows_farmui1_and_farmui2() {
		var g = function(color:Int, blur:Float, strength:Float, q:Int):TimelineFilter {
			return TimelineFilter.GlowFilter(color, 1, blur, blur, strength, q, false, false);
		};
		// farmui1_v_42（issue 验收「等级标签等现有描边不变差」的等级标签
		// 就是这里的时间轴光晕——LevelYellow/LevelBlue 的 level_txt）
		assertCensusRow("farmui1_v_42", 181, "LevelYellow", "level_txt", [g(13056, 5, 1, 1)], "等级标签（黄）文本光晕");
		assertCensusRow("farmui1_v_42", 179, "LevelBlue", "level_txt", [g(13056, 5, 1, 1)], "等级标签（蓝）文本光晕");
		assertCensusRow("farmui1_v_42", 357, "CandoMC", "doTxt", [g(3355443, 5, 1, 1)], "CandoMC 可做提示文本光晕");
		assertCensusRow("farmui1_v_42", 115, "BB", "nummc", [g(16777215, 0, 1, 1)], "BB 数字徽章白光（blur 0）");
		assertCensusRow("farmui1_v_42", 115, "BB", "", [g(16744576, 0, 0.5, 1)], "BB 渐变光晕中段（strength 0.5）");
		assertCensusRow("farmui1_v_42", 68, "NewIcon", "", [g(13369344, 2, 5, 1)], "NewIcon 新标光晕");
		assertCensusRow("farmui1_v_42", 145, "GrassPoint", "", [g(5315328, 5, 1, 1)], "GrassPoint 草点光晕");
		// farmui2_v_58
		assertCensusRow("farmui2_v_58", 146, "BlackUpgradeShare", "tfNum", [g(4066573, 5, 3, 1)], "黑土地分享数字文本光晕");
		assertCensusRow("farmui2_v_58", 146, "BlackUpgradeShare", "tfPlace", [g(4066573, 5, 5, 1)], "黑土地分享名次文本光晕");
		assertCensusRow("farmui2_v_58", 146, "BlackUpgradeShare", "",
			[TimelineFilter.DropShadowFilter(0, 44.999253346525, 4066573, 1, 5, 5, 10, 1, false, false, false)],
			"黑土地分享阴影");
		assertCensusRow("farmui2_v_58", 146, "BlackUpgradeShare", "", [g(16777062, 3, 1, 1)], "黑土地分享本体光晕");
		assertCensusRow("farmui2_v_58", 229, "Freegift", "bg", [g(3302795, 5, 5, 1)], "Freegift 底板光晕");
		assertCensusRow("farmui2_v_58", 229, "Freegift", "__id0_", [g(3302795, 3, 5, 1)], "Freegift 子件光晕");
		assertCensusRow("farmui2_v_58", 204, "MonthEndIcon", "", [g(6427415, 5, 4, 1)], "MonthEndIcon 光晕 1");
		assertCensusRow("farmui2_v_58", 204, "MonthEndIcon", "", [g(10576405, 4, 4, 1)], "MonthEndIcon 光晕 2（同符号第二行）");
		assertCensusRow("farmui2_v_58", 5, "FightFlag", "", [g(5315328, 5, 1, 1)], "FightFlag 光晕");
		assertCensusRow("farmui2_v_58", 87, "", "", [g(16763904, 5, 1, 1)], "符号 87 光晕（无名符号，多次摆放）");
	}

	// —— census：water_ui_v_0 / commonui_v_12 / lite_ui_v_0 的登记面 ——

	public function test_census_rows_water_commonui_lite() {
		var g = function(color:Int, blur:Float, strength:Float, q:Int):TimelineFilter {
			return TimelineFilter.GlowFilter(color, 1, blur, blur, strength, q, false, false);
		};
		assertCensusRow("water_ui_v_0", 27, "FishUnlockBg", "fishName", [g(16777215, 5, 10, 1)], "FishUnlockBg 鱼名白光");
		assertCensusRow("water_ui_v_0", 27, "FishUnlockBg", "goldText", [g(15198183, 2, 10, 1)], "FishUnlockBg 金币文本光晕");
		assertCensusRow("water_ui_v_0", 27, "FishUnlockBg", "crystalText", [g(15198183, 2, 10, 1)], "FishUnlockBg 水晶文本光晕");
		assertCensusRow("water_ui_v_0", 27, "FishUnlockBg", "lvlText", [g(15198183, 2, 10, 1)], "FishUnlockBg 等级文本光晕");
		assertCensusRow("water_ui_v_0", 27, "FishUnlockBg", "", [g(16777215, 5, 10, 1)], "FishUnlockBg 本体位白光");
		assertCensusRow("water_ui_v_0", 49, "HarvestFishFlag", "", [g(13158, 3, 3, 1)], "HarvestFishFlag 光晕");
		assertCensusRow("water_ui_v_0", 49, "HarvestFishFlag", "",
			[TimelineFilter.DropShadowFilter(0, 44.999253346525, 0, 1, 3, 3, 0.5, 1, false, false, false)],
			"HarvestFishFlag 黑阴影");
		assertCensusRow("water_ui_v_0", 33, "", "", [g(16707328, 5, 1.8984375, 1)], "符号 33 光晕（fixed8 强度）");
		assertCensusRow("water_ui_v_0", 33, "", "", [g(16763904, 9, 1.3984375, 1)], "符号 33 第二色光晕");
		// commonui_v_12（QUI 公共件）
		assertCensusRow("commonui_v_12", 76, "List_Close", "",
			[TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)],
			"List_Close 白阴影");
		assertCensusRow("commonui_v_12", 66, "SortA_btn", "", [g(13260, 5, 1, 1)], "commonui 的 SortA_btn 光晕");
		assertCensusRow("commonui_v_12", 240, "WarehouseForm", "",
			[TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)],
			"WarehouseForm 红阴影");
		// lite_ui_v_0（无名符号 36/34 多次摆放的同值光晕）
		assertCensusRow("lite_ui_v_0", 36, "", "", [g(16763904, 5, 1, 1)], "lite_ui 符号 36 光晕");
	}

	// —— census：范围与条目数（普查登记面的完整性闸）——

	// 条目数 = 2026-12-25 对转换产物 data.json 实扫（stub 类头
	// 「census」节同表）；范围外库（shop_v_7 等 0 条库、活动/作物库）
	// 出现即范围失实
	public function test_census_counts_and_scope() {
		var expected = [
			"farmui1_v_42" => 20,
			"farmui_full_v_40" => 20,
			"farmui2_v_58" => 42,
			"lite_ui_v_0" => 24,
			"commonui_v_12" => 8,
			"water_ui_v_0" => 15
		];
		var rows = TimelineFilters.census();
		Assert.equals(129, rows.length, "六库合计条目数");
		var seen = new Map<String, Int>();
		for (row in rows) {
			Assert.isTrue(expected.exists(row.library), "范围外库出现行：" + row.library + "#" + row.symbolId);
			seen.set(row.library, (seen.exists(row.library) ? seen.get(row.library) : 0) + 1);
		}
		for (lib in expected.keys()) {
			Assert.equals(expected.get(lib), seen.exists(lib) ? seen.get(lib) : 0, lib + " 条目数");
		}
	}

	// —— census 与代码路滤镜不相交（「现有描边不变差」的机器面）——

	// issue #329 差分证据：同一真机上代码路 Style.getTextGlowFilter() =
	// GlowFilter(16777215, 1, 3, 3, 7)（Style.as:223-230，
	// src/com/qzone/qui/styles/Style.hx :161-167 同文）的「金币」白描边
	// 正常。时间轴族没有 strength=7 的白光 3/3（六库实扫），因此按滤镜
	// 值签名匹配时间轴族的介入机制天然不碰代码路；该元组若出现在普查表
	// 即登记失实
	public function test_census_disjoint_from_code_set_glow() {
		var codeSetGlow = TimelineFilter.GlowFilter(16777215, 1, 3, 3, 7, 1, false, false);
		var rows = TimelineFilters.census();
		for (row in rows) {
			for (f in row.filters) {
				Assert.isFalse(Type.enumEq(codeSetGlow, f),
					"代码滤镜元组出现在普查表：" + row.library + "#" + row.symbolId + "/" + row.child);
			}
		}
	}
}
