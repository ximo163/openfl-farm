package module.warehouse;

import common.Consts;
import common.misc.Utils;
import module.FarmApplication;
import utest.Assert;

/**
 * ModuleWarehouse 模块壳纯逻辑（issue #29）：壳语义 + 反射接入点。
 *
 * 出处：
 * - legacy/decompiled/main3_v_221/scripts/module/warehouse/ModuleWarehouse.as
 *   （:13 _myBagCtrl、:15 _warehouseCtrl、ctor 置 _reportID="160592"、
 *   空 load 覆写、unload 不调 super、onModuleLoadSuccess 反射
 *   "module.warehouse.bag.MyBagController" 与
 *   "module.warehouse.house.WarehouseController" 双类、name "Warehouse Module"）
 * - name 与 nc_main.php:17-23 moduleList 的键一致
 *   （Warehouse Module→warehouse_v_23）。
 *
 * changed for #492: 原第一测断言「onModuleLoadSuccess 后 _myBagCtrl/
 * _warehouseCtrl 仍 null」，前提是 #29 时外部 swf 的 AS3 在 openfl 不执
 * 行、getClass 恒 null。#492 write-tests 引入 WarehousePageReuseTest 后
 * 仓库页签类（PlantsPage 等）把 WarehouseController 拖进 eval 编译闭包
 * （get_controller 返回类型注解是硬引用），getClass 解析成功——与 #327
 * 类型闭包翻掉 ModuleShopTest、#37 真身化翻掉 ModuleWaterTest 同一机制
 * （SymbolClass.hx 锚表注释有案）。此时真调 onModuleLoadSuccess 会走
 * createInstance → initialze 装配链——WarehouseController.as:385-402 的
 * initialze 要 m_module.app.farmView.winCtrl，eval 无 farmView 运行环境
 * 必炸（Null Access）；legacy 真行为是装配成功（onModuleLoadSuccess 以
 * RSL 加载成功为前提），由 web-smoke 覆盖。这里改为钉反射串一字不差地
 * 解析到真身类（ModuleWaterTest #37 同款先例）。
 */
@:access(framework.base.Module)
@:access(module.warehouse.ModuleWarehouse)
class ModuleWarehouseTest {
	public function new() {}

	// changed for #492: 原名 …_reflection_null_branch，断言 onModuleLoadSuccess
	// 后双控制器仍 null（前提已死，见文件头）。现钉反射接入点：
	// ModuleWarehouse.as:45/:51 的两条反射串一字不差地解析到真身类。直接
	// 引用类型作编译锚：eval 上 dceAnchor 是 #if !eval，锚在测试里本断言
	// 才不依赖其它测试文件的存在（ModuleWaterTest 同款手法）
	public function test_shell_name_report_id_and_reflection_resolves_controllers() {
		var app = new FarmApplication();
		var warehouse = new ModuleWarehouse(app);
		// ModuleWarehouse.as name override（= Consts.hx:56 "Warehouse Module"）
		Assert.equals(Consts.MODULE_WAREHOUSE, warehouse.name);
		// ModuleWarehouse.as ctor 落 "160592"
		Assert.equals("160592", warehouse._reportID);
		// ModuleWarehouse.as:45/:51 反射串 ↔ 真身类（#36 翻译的 warehouse_v_23）
		var expectedBag:Class<Dynamic> = module.warehouse.bag.MyBagController;
		var expectedHouse:Class<Dynamic> = module.warehouse.house.WarehouseController;
		Assert.equals(expectedBag, Utils.getClass("module.warehouse.bag.MyBagController"));
		Assert.equals(expectedHouse, Utils.getClass("module.warehouse.house.WarehouseController"));
	}

	public function test_load_is_empty_override_and_unload_keeps_loaded() {
		var app = new FarmApplication();
		var warehouse = new ModuleWarehouse(app);
		// 空 load 覆写：不落基类 Module.as:175-181 的 _loaded=true
		warehouse.load(null);
		Assert.isFalse(warehouse.loaded);
		// unload 覆写不调 super：基类 Module.as:187-189 的复位不执行
		warehouse._loaded = true;
		warehouse.unload();
		Assert.isTrue(warehouse.loaded);
		// onNetRequestStopped（null 控制器下的防护分支，不崩即可）
		warehouse.onNetRequestStopped();
	}
}
