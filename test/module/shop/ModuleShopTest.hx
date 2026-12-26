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
 * changed for #327: 原断言「onModuleLoadSuccess 后 _shopCtrl 仍 null」
 * （#29 壳时代前提：外部 swf 的 AS3 在 openfl 不执行、SymbolClass.
 * dceAnchor 表 #if !eval 不进 eval，getClass 恒 null——lessons #35
 * 「模块控制器的 DCE 锚」条当时已注明该断言是「该改期望」的信号）。
 * #35 把 shop_v_7 真身化、本单验收测试 BuySeedWindowContentTest 引真身
 * BuySeedWindow 后，类经 BuySeedWindow._parent:ShopView → ShopView.
 * m_controller:ShopController 类型闭包进 eval 类型表，getClass 解析
 * 成功——实测 onModuleLoadSuccess 全链（createInstance → initialze →
 * registerListeners → new ShopView）在 eval 跑通不崩（错误 0，仅 isNull
 * 断言红），失败分支前提已死。照 #37 ModuleWaterTest 同款收口（water.md
 * 「测试前提冲突」节同形故障）：钉「反射串一字不差解析到真身类」，
 * 直接引用类型作编译锚（不依赖 BuySeedWindowContentTest 的存在）；
 * 装配链不留在单测里跑（new ShopView 是显示树构造，纯逻辑测试不碰），
 * html5 侧真行为由 web-smoke 覆盖。
 * stub 阶段失败点：_reportID 未置（null ≠ "160591"）。
 */
@:access(framework.base.Module)
@:access(module.shop.ModuleShop)
class ModuleShopTest {
	public function new() {}

	// changed for #327: 原名 …_reflection_null_branch，断言 onModuleLoadSuccess
	// 后 _shopCtrl 仍 null（前提已死，见文件头）。现钉 #35 接入点：
	// ModuleShop.as:47 的反射串一字不差地解析到真身类。直接引用类型作
	// 编译锚：eval 上 dceAnchor 是 #if !eval，类经 BuySeedWindowContentTest
	// →BuySeedWindow→ShopView 链才进类型表，锚在测试里本断言才不依赖
	// 其它测试文件的存在
	public function test_shell_name_report_id_and_reflection_resolves_controller() {
		var app = new FarmApplication();
		var shop = new ModuleShop(app);
		// ModuleShop.as:56-58（= Consts.hx:54 "Shop Module"）
		Assert.equals(Consts.MODULE_SHOP, shop.name);
		// ModuleShop.as:17（ctor :15-19 落 "160591"）
		Assert.equals("160591", shop._reportID);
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
