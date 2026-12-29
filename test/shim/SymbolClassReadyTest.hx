package shim;

import com.qzone.corelib.net.RSLManager;
import common.Settings;
import openfl.system.ApplicationDomain;
import support.IconDelayHarness;
import utest.Assert;

/**
 * SymbolClass 就绪登记的契约测试（issue #450 write-tests，所有者批准的偏离）。
 *
 * 期望值出处 // issue #450（issue 规格节验收 5-6 + 「不能用
 * RSLManager.getClass 判断就绪」的硬性禁令）：
 *
 * - **验收 5**：未登记的符号 isSymbolReady 恒 false——哪怕 RSLManager.
 *   getClass 已能解析出类。符号 shim 编译期即注册进类型图（SymbolClass
 *   .hx 的 dceAnchor 全族锚住、@:keep 保命），getClass/hasDefinition 恒
 *   命中**不代表**符号时间轴已绑上（deviations 候选
 *   symbolclass-pending-shell，issue 原文：「千万不要用它判断」）。本
 *   测试用真 shim 壳（Crop_301/302/303_Seed、Fish_13——issue #139/#37
 *   族真实文件）钉这条：getClass 非空成立的同时 isSymbolReady 必须
 *   false。若实现偷用 getClass 当登记簿，这条当场翻绿为红。
 * - **验收 6**：recordSymbolReady 后同符号 true、兄弟符号不受影响。
 *   utest 方法序不保证，三条契约用例各用独占符号（301 已登记 / 302 未
 *   登记 + getClass 对照 / 303 不泄漏对照、Fish_13 不泄漏对照），与
 *   六份瓦片测试的高号彩排 id（9501+、8101+）永不撞名。
 * - 名字约定钉（现状即绿护网）：瓦片测试按 Settings.getSeedName/
 *   getFishName 的名字登记与查询——实现若按原名直存直查即自然一致；
 *   本文件显式钉出处串（Settings.hx:87-89 getSeedName、:603-605
 *   getFishName）防名字公式漂移时静默错位。
 *
 * eval 备注：attach 整段不执行（无库），生产登记点永不触发——测试直接调
 * recordSymbolReady 走同一登记通道（issue 明确允许测试可写入口）。真 shim
 * 壳在 eval 的 Type.resolveClass 需要类进类型闭包：静态 Class 引用锚进
 * （FishItemTest 先例），与生产 dceAnchor 同义不同通道。
 */
class SymbolClassReadyTest {
	static var anchorCrop301:Class<Dynamic> = Crop_301_Seed;
	static var anchorCrop302:Class<Dynamic> = Crop_302_Seed;
	static var anchorCrop303:Class<Dynamic> = Crop_303_Seed;
	static var anchorFish13:Class<Dynamic> = Fish_13;

	var saved:{domain:ApplicationDomain, app:Dynamic};

	public function new() {}

	public function setup() {
		saved = IconDelayHarness.wireStatics();
	}

	public function teardown() {
		IconDelayHarness.restoreStatics(cast saved);
	}

	// issue #450 验收 5（对修复前实现失败）：Crop_302_Seed 是类型图里的真
	// shim——getClass 解析成功（这条先行断言同时钉住「解析非空」的对照前提，
	// 若 eval 类型闭包哪天不再含它，翻红的先是这条而非结论）——但从未绑过
	// 时间轴，isSymbolReady 必须 false。这条就是「getClass 判就绪」禁令的
	// 实体化：实现偷用 getClass 时此处返回 true，立刻失败。
	public function test_unrecorded_symbol_not_ready_even_when_getClass_resolves() {
		Assert.notNull(RSLManager.getClass("Crop_302_Seed"),
			"对照前提：shim 壳编译期注册，getClass 恒解析（symbolclass-pending-shell）");
		Assert.isFalse(SymbolClass.isSymbolReady("Crop_302_Seed"),
			"未登记过绑定的符号恒不就绪——getClass 命中不代表图已载入");
	}

	// issue #450 验收 6 正面（对修复前实现失败）：recordSymbolReady 登记
	// 后同符号查询为 true。
	public function test_recorded_symbol_is_ready() {
		SymbolClass.recordSymbolReady("Crop_301_Seed");
		Assert.isTrue(SymbolClass.isSymbolReady("Crop_301_Seed"),
			"登记过的符号查询为就绪");
	}

	// issue #450 验收 6 反面（对修复前实现失败）：登记只按符号名单独生效，
	// 不扩散到同族兄弟（种子族同库形状不同名）与异族符号（鱼苗符号——
	// issue 特别强调 Fish_1 在库 fish_seed_01，登记按符号名而非库 id，
	// 所以鱼苗名必须与种子名各有各的账）。
	public function test_record_does_not_leak_to_sibling_or_fish_symbols() {
		SymbolClass.recordSymbolReady("Crop_303_Seed");
		Assert.isFalse(SymbolClass.isSymbolReady("Crop_302_Seed"),
			"兄弟种子符号不受登记影响");
		Assert.isFalse(SymbolClass.isSymbolReady("Fish_13"),
			"鱼苗符号不受种子符号登记影响（按符号名记账，与库 id 无关）");
	}

	// 名字约定钉（现状即绿护网）：六份瓦片测试的登记名全部经
	// Settings.getSeedName/getFishName 求值——与 MaterialProxy.setContent
	// 的取用同名（MaterialProxy.hx:120/:170）。公式出处：
	// Settings.hx:87-89（getSeedName）、:603-605（getFishName）。
	public function test_symbol_name_formulas_match_settings() {
		Assert.equals("Crop_9501_Seed", Settings.getInstance().getSeedName(9501),
			"种子符号名公式 Crop_<id>_Seed（瓦片登记/查询与 MaterialProxy 取用的共同名）");
		Assert.equals("Fish_8101", Settings.getInstance().getFishName(8101),
			"鱼苗符号名公式 Fish_<id>（同上）");
	}
}
