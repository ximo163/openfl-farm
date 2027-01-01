package module.warehouse;

import common.Consts;
import module.FarmApplication;
import utest.Assert;

/**
 * ModuleWarehouse 模块壳纯逻辑（issue #29）：壳语义（name/reportID、空 load
 * 覆写、unload 不调 super）。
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
 * changed for #492: 原 test_shell_name_report_id_and_reflection_null_branch
 * 的「onModuleLoadSuccess 后 _myBagCtrl/_warehouseCtrl 仍 null」断言已移除
 * （测试方法名保留不动——测试 ID 连续性）。移除原因：该断言的前提是 eval
 * 编译闭包里没有任何类以类型注解硬引用两控制器（#29 时 getClass 恒 null，
 * eval 探针实证：零仓库类型引用的 --interp 编译 resolve 双 null）。#492
 * write-tests 引入的 WarehousePageReuseTest 必须类型引用仓库页签类才能
 * 构造 rig（页签层的「同数组跳过瓦片重建」契约只能在页签类上钉），而
 * PlantsPage/CardsPage/RecvFlowersPage/WarehouseSeedsPage 的
 * get_controller 返回类型注解 WarehouseController 是硬引用（
 * eval 探针实证：仅类型引用 PlantsPage 即 resolve 成功）——null 前提随
 * 编译闭包死亡，不是 #492 改变了壳行为。此时真调 onModuleLoadSuccess 会走
 * Type.createInstance → initialze 装配链——WarehouseController.as:385-402
 * 的 initialze 要 m_module.app.farmView.winCtrl，eval 无 farmView 运行
 * 环境必炸（Null Access），连「装配上但没环境」都断不出来。legacy 真行为
 * 是装配成功（onModuleLoadSuccess 以 RSL 加载成功为前提），生产目标上由
 * web-smoke 的场景链覆盖；eval 上这两条反射串解析与否取决于测试套件的
 * 编译闭包组成（参考性事实，不属于壳本身的可钉行为），故不留钉。
 */
@:access(framework.base.Module)
@:access(module.warehouse.ModuleWarehouse)
class ModuleWarehouseTest {
	public function new() {}

	public function test_shell_name_report_id_and_reflection_null_branch() {
		var app = new FarmApplication();
		var warehouse = new ModuleWarehouse(app);
		// ModuleWarehouse.as name override（= Consts.hx:56 "Warehouse Module"）
		Assert.equals(Consts.MODULE_WAREHOUSE, warehouse.name);
		// ModuleWarehouse.as ctor 落 "160592"
		Assert.equals("160592", warehouse._reportID);
		// changed for #492: 此处原有「onModuleLoadSuccess() 后 _myBagCtrl/
		// _warehouseCtrl 均 null」两条断言——eval 编译闭包前提已死（见文件头），
		// 按「移除旧行为断言、测试 ID 保留」处理，不改写为新断言（装配成功链
		// 在 eval 上无 farmView 环境不可调用，生产装配归 web-smoke）。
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
