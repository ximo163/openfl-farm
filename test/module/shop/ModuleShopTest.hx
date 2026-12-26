package module.shop;

import common.Consts;
import common.misc.Utils;
import module.FarmApplication;
import utest.Assert;

/**
 * ModuleShop 模块壳纯逻辑（issue #29）：壳语义 + 反射接入点。
 *
 * 出处：
 * - legacy/decompiled/main3_v_221/scripts/module/shop/ModuleShop.as
 *   （:13 _shopCtrl、:15-19 ctor 置 _reportID="160591"、:21-30
 *   onNetRequestStopped、:32-34 空 load、:36-43 unload 不调 super、
 *   :45-54 onModuleLoadSuccess 反射 "module.shop.ShopController"、:56-58
 *   name "Shop Module"）
 * - name 与 nc_main.php:17-23 moduleList 的键一致（Shop Module→shop_v_7）。
 *
 * changed for #327: 旧用例断言「onModuleLoadSuccess 后 _shopCtrl 仍 null」
 * （#29 壳时代前提：外部 swf 的 AS3 在 openfl 不执行、SymbolClass.dceAnchor
 * 表 #if !eval 不进 eval，getClass 恒 null——lessons #35「模块控制器的
 * DCE 锚」条当时已注明该断言是「该改期望」的信号）。前提被本单验收测试
 * BuySeedWindowContentTest 杀死：它必须引用真身 BuySeedWindow，类经
 * BuySeedWindow._parent:ShopView → ShopView.m_controller:ShopController
 * 类型闭包进 eval 类型表，getClass 解析成功（0fa62ccb 实现未动一行、
 * verify 即红同一条＝前提死亡铁证）。按 write-tests 阶段规则收口
 * （重进指引三选一选 1「改钉反射成功分支」，ShopModelTest 先例同型
 * ——旧 ID 留在报告里并保持绿、摘掉死断言、新行为另立新测试）：
 * 旧 ID 剥掉反射空壳面只留壳语义；反射串 ↔ 真身类的成功分支钉到
 * 新用例 test_onModuleLoadSuccess_reflects_real_shop_controller。
 * 失败分支对 shop 已是死前提（html5 有 dceAnchor、eval 有类型闭包，
 * 类恒可解析），仍活的失败分支钉子在姊妹模块
 * ModuleWarehouseTest:39-40/ModuleDecorateTest:39（现绿）；null 控制器
 * 不崩面不受影响（另一方法 onNetRequestStopped 在末用例）。装配链
 * （createInstance → initialze → registerListeners → new ShopView）不留在
 * 单测里跑（new ShopView 是显示树构造，纯逻辑测试不碰，
 * BuySeedWindowContentTest 类头同款立场），html5 侧真拉起行为由
 * web-smoke 覆盖。
 * stub 阶段失败点：_reportID 未置（null ≠ "160591"）。
 */
@:access(framework.base.Module)
@:access(module.shop.ModuleShop)
class ModuleShopTest {
	public function new() {}

	// changed for #327: 原用例在 name/reportID 之外还调
	// onModuleLoadSuccess() 并断言 _shopCtrl 仍 null——该断言前提已被
	// BuySeedWindowContentTest 的类型闭包杀死（见文件头），按阶段规则
	// 摘除死断言（连同只为产出断言状态的调用）：本用例保留壳语义，
	// ID 不改（旧 ID 必须留在测试报告里、且在 base 上照样绿）；
	// 反射串解析的成功分支见下一用例
	public function test_shell_name_report_id_and_reflection_null_branch() {
		var app = new FarmApplication();
		var shop = new ModuleShop(app);
		// ModuleShop.as:56-58（= Consts.hx:54 "Shop Module"）
		Assert.equals(Consts.MODULE_SHOP, shop.name);
		// ModuleShop.as:17（ctor :15-19 落 "160591"）
		Assert.equals("160591", shop._reportID);
	}

	// issue #327（重进指引三选一选 1）：ModuleShop.as:47 的反射串一字不差
	// 解析到 #35 翻译的真身类。直接引用类型作编译锚：eval 上
	// SymbolClass.dceAnchor 表是 #if !eval 不进 eval，类靠本断言自身的
	// 类型引用进类型表——锚在测试里，本断言才不依赖其它测试文件的存在
	// （BuySeedWindowContentTest 不在时同样成立）
	public function test_onModuleLoadSuccess_reflects_real_shop_controller() {
		// ModuleShop.as:47 反射串 ↔ 真身类（#35 翻译的 shop_v_7）
		var expected:Class<Dynamic> = module.shop.ShopController;
		Assert.equals(expected, Utils.getClass("module.shop.ShopController"));
	}

	public function test_load_is_empty_override_and_unload_keeps_loaded() {
		var app = new FarmApplication();
		var shop = new ModuleShop(app);
		// ModuleShop.as:32-34 空 load 覆写：不落基类 Module.as:175-181 的
		// _loaded=true → load 后仍 false
		shop.load(null);
		Assert.isFalse(shop.loaded);
		// ModuleShop.as:36-43 unload 覆写不调 super：基类 Module.as:187-189
		// 的 _loaded=false 不执行 → 保持 true
		shop._loaded = true;
		shop.unload();
		Assert.isTrue(shop.loaded);
		// ModuleShop.as:21-30（null 控制器下的防护分支，不崩即可）
		shop.onNetRequestStopped();
	}
}
