package module.mainScene.farmLand;

import common.Consts;
import common.Settings;
import entities.FarmLand;
import entities.Player;
import common.Session;
import events.CommonEvent;
import utest.Assert;

/**
 * FarmLandsView.onHarvestData 的飘字 payload 构造（类型分派 + 落点坐标）纯
 * 逻辑（issue #111，write-tests 阶段：归因点钉测，本文件**预期失败**）。
 *
 * 出处：
 * - legacy/decompiled/main3_v_221/scripts/module/mainScene/farmLand/
 *   FarmLandsView.as:544-589（onHarvestData 全段）：类型分派 :564-576
 *   （isAnimation=="1" → HAC :565-567、plus 有定义 && cId>0 && bitmap>0
 *   → HAP :569-571、其余 HA :573-575），坐标 :577-579（
 *   Number(m_items[i].x)、m_items[i].y + ITEM_TIP_OFFSET、localToGlobal），
 *   payload 五键 :580-586（text/type:"1"/cId/x/y），openFloat :587；
 * - ITEM_TIP_OFFSET = 20 * SCALE = 15（FarmLandsView.as:37，SCALE 0.75 :31）；
 * - 事件数据四键 {text,index,cId,plus}：legacy/decompiled/main3_v_221/
 *   scripts/module/mainScene/farmLand/FarmLandModel.as:876-882（harvest()
 *   回包 harvest>0 时派发 EVENT_HARVEST_DATA）；收获数 16 的出处：
 *   farmlandstatus_harvest.php:36 $harvest = $status[$id]['m']，uid=1
 *   快照 land0 m=16（initialized.sql:5718）；
 * - 飘字类型串：legacy/decompiled/main3_v_221/scripts/common/Consts.as:96-100
 *   （FLOAT_TYPE_HA "HarvestAnimation"/HAC "HarvestAnimationCustom"/HAP
 *   "HarvestAnimationPlus"）；
 * - crops 配置：nc_data.php:6046（id 28 娃哈哈营养果粒 "isAnimation": 1
 *   数值形态——AS3 `== "1"` 松等，译文 As3.eqString 已对齐）、
 *   nc_data.php:6021（id 2 白萝卜无 isAnimation 键）。
 *
 * 归因（// issue #110 探针断点证据，drive-floatprobe 真机期输出）：
 * FLOATING_OPEN 落点序列 x=null y=null（JSON.stringify(NaN) 的形态）——
 * m_items 是 Array<Dynamic>（FarmLandsView.hx:66），:513/:514 裸读
 * `.x/.y` 在 js 上按类字段表查找不触发 openfl 的 get/set 访问器
 * （undefined → NaN；eval 上得 null，`_loc10_` 的 null+15 直接抛
 * Invalid operation），飘字落到 (0,0) 升起而非地块上方。AS3 的
 * `arr[i].x` 动态读**会**触发原型 getter（Flash 运行时属性查找），
 * 本测试按原版语义断言——翻译偏差只进 spec/deviations.json，该文件无
 * 对应条目，故修正（类型化读取通道）落地前本文件保持红
 *（FarmLandModelTest 类头的 isAllGoldLand 先例同款立场）。
 *
 * 环境说明：
 * - eval 无变换：视图未上舞台、自身无缩放位移，localToGlobal 是单位矩阵
 *   恒等变换（openfl DisplayObject.__getWorldTransform 的 parent==null
 *   分支，eval 实测原值返回），期望值直接取地块局部坐标；
 * - item0 坐标 275.5/281.75：createLandTiles 网格公式（FarmLandsViewTest
 *   已逐字钉死，方括号里是那一面的出处），y 落点加 15 → 296.75；
 * - openFloat 之后的 showPickIcon(true) 末尾经 module.app 派发
 *   MSG_REFRESH_FRIEND_STATUS（FarmLandsView.hx:474-482）——eval 无模块
 *   装配链（module.app 恒 null 抛 Null Access），与 payload 无关的这一段
 *   无资源链在 dispatchEvent 处 try/catch 吞掉（FarmLandsViewTest 吞
 *   "Can not get land res!" 无资源链的同款先例），断言只打在 openFloat
 *   记录上；修正前抛在 openFloat 之前（null+15），records 为空——红与
 *   绿的界线恰在 payload 本身；
 * - Settings/Session 是全局单例：crop 表注入后按 SettingsTest 先例逐用例
 *   复位；Session 按 FarmLandModelTest 先例直排 currentUser/host。
 */
@:access(module.mainScene.farmLand.FarmLandsView)
@:access(module.mainScene.farmLand.FarmLandModel)
@:access(framework.base.Controller)
@:access(common.Settings)
class FarmLandsViewHarvestFloatTest {
	public function new() {}

	// nc_data.php:6021（id 2 白萝卜：无 isAnimation 键）/:6046（id 28
	// 娃哈哈营养果粒："isAnimation": 1 数值形态，AS3 松等命中 "1"）的
	// 裁剪形状
	static function pinCrops():Dynamic {
		var settings = Settings.getInstance();
		var saved = settings.m_configDataModel;
		settings.m_configDataModel = new FakeConfigModel({
			"crops": [
				{"id": 2, "name": "白萝卜"}, // nc_data.php:6021 形状（裁剪：无 isAnimation）
				{"id": 28, "name": "娃哈哈营养果粒", "isAnimation": 1} // nc_data.php:6046 形状（裁剪）
			]
		});
		return saved;
	}

	static function restoreCrops(saved:Dynamic):Void {
		Settings.getInstance().m_configDataModel = saved;
	}

	// pinSession 与 bareLand 同 FarmLandModelTest 先例：Session 直排自访，
	// FarmLand({}) 字段全缺省再按目标状态直排
	static function pinSession():Void {
		var me = new Player({});
		me._uId = 1;
		me._userName = "admin";
		var host = new Player({});
		host._uId = 1;
		host._userName = "admin";
		var s = Session.getInstance();
		s.currentUser = me;
		s.host = host;
	}

	// 装配：model（含 24 槽 land 数据，index 0 为目标地块）+ 录音控制器 +
	// 视图（createLandTiles 真布局 + 监听注册）。返回 (controller, land)
	static function makeWorld(cId:Int, bitmap:Int):RecordingFarmLandController {
		pinSession();
		var model = new FarmLandModel();
		var lands:Array<Dynamic> = [];
		for (i in 0...24) {
			lands.push(new FarmLand({}));
		}
		var target:FarmLand = lands[0];
		target._cId = cId;
		target._bitmap = bitmap;
		model.m_farmlandData = lands;

		var controller = new RecordingFarmLandController(null);
		controller.m_model = model;

		var view = new FarmLandsView(controller);
		view.createLandTiles(6, 3); // onAddedToStage 的真实参数（FarmLandsView.as:99）
		view.registerListeners();
		controller.viewHold = view; // 弱听者防 GC（见类尾注释）
		return controller;
	}

	// 派发收获事件并吞掉 showPickIcon 的无资源尾链（见类头）；返回录音
	static function driveHarvest(cId:Int, bitmap:Int, evtData:Dynamic):Array<{name:String, data:Dynamic}> {
		var saved = pinCrops();
		var controller = makeWorld(cId, bitmap);
		var model:FarmLandModel = cast controller.m_model;
		try {
			model.dispatchEvent(new CommonEvent(FarmLandModel.EVENT_HARVEST_DATA, evtData));
		} catch (e:Dynamic) {
			// eval 无模块装配链：showPickIcon(true) 的 module.app 派发段
			//（FarmLandsView.hx:474-482）Null Access——payload 构造在其
			// 之前的 :526 openFloat 已完成，断言只打在录音上
		}
		restoreCrops(saved);
		return controller.openFloatCalls;
	}

	static function payloadOf(calls:Array<{name:String, data:Dynamic}>):Dynamic {
		if (calls.length == 0) {
			return null;
		}
		return calls[0].data;
	}

	// --- 类型分派（FarmLandsView.as:564-576）+ 落点坐标（:577-579）---

	// HA 分支（:573-575）：plus 缺席（实际派发载荷 plus 键恒在但值 null，
	// FarmLandModel.as:876-882——`null != undefined` 在 AS3 松等下为 false，
	// 与「无 plus」同走 HA）；bitmap 0 普通地。cId=2 白萝卜无 isAnimation
	//（nc_data.php:6021）→ 走不到 HAC。落点 = 地块 0 局部坐标经
	// localToGlobal（eval 恒等变换）：x 275.5（:577 读 item.x）、
	// y 281.75+15=296.75（:578 读 item.y + ITEM_TIP_OFFSET=15，
	// ITEM_TIP_OFFSET=20*SCALE，FarmLandsView.as:37）。payload 五键
	// :580-586 逐字钉：text/cId 原样引用、type 恒 "1"
	public function test_harvest_float_plain_land_opens_ha_at_land_position() {
		var calls = driveHarvest(2, 0, {"text": 16, "index": 0, "cId": 2, "plus": null});
		Assert.equals(1, calls.length, "openFloat 恰好一次（FarmLandsView.as:587）");
		if (calls.length != 1) {
			return; // 主断言未过——空表下标会带出次生错误遮掉红因
		}
		Assert.equals(Consts.FLOAT_TYPE_HA, calls[0].name,
			'bitmap 0 无 plus → FLOAT_TYPE_HA（FarmLandsView.as:573-575）');
		var p = payloadOf(calls);
		Assert.equals(16, Reflect.field(p, "text"), "text 原样引用（:581）");
		Assert.equals("1", Reflect.field(p, "type"), "type 恒 \"1\"（:582）");
		Assert.equals(2, Reflect.field(p, "cId"), "cId 原样引用（:583）");
		Assert.equals(275.5, Reflect.field(p, "x"),
			"x = localToGlobal(item.x).x（:577-584）；item0.x=275.5（FarmLandsViewTest 钉死的网格公式），eval 恒等变换");
		Assert.equals(296.75, Reflect.field(p, "y"),
			"y = localToGlobal(item.y + ITEM_TIP_OFFSET).y（:578-585）；281.75+15=296.75，ITEM_TIP_OFFSET=20*SCALE=15（:37）");
	}

	// HAP 分支（:569-571）：plus 有定义（值 0——`0 != undefined` 恒真，
	// 钉「键有定义」而非「真值」语义）、cId>0、bitmap>0（红/黑土地）。
	// 坐标同源（分支与坐标构造无耦合，:577-586 共用尾段）
	public function test_harvest_float_plus_and_bitmap_opens_hap_at_land_position() {
		var calls = driveHarvest(2, 1, {"text": 16, "index": 0, "cId": 2, "plus": 0});
		Assert.equals(1, calls.length, "openFloat 恰好一次");
		if (calls.length != 1) {
			return; // 同上：主断言未过即止
		}
		Assert.equals(Consts.FLOAT_TYPE_HAP, calls[0].name,
			'plus 有定义 && cId>0 && bitmap>0 → FLOAT_TYPE_HAP（FarmLandsView.as:569-571）');
		var p = payloadOf(calls);
		Assert.equals(275.5, Reflect.field(p, "x"), "x 同 HA 分支的坐标构造（:577-584）");
		Assert.equals(296.75, Reflect.field(p, "y"), "y 同 HA 分支的坐标构造（:578-585）");
	}

	// HAC 分支（:565-567）：crop isAnimation=="1"（松等——nc_data.php:6046
	// 的真实配置是数值 1）优先于 plus/bitmap 判定。cId=28 娃哈哈营养果粒
	public function test_harvest_float_animation_crop_opens_hac_at_land_position() {
		var calls = driveHarvest(28, 1, {"text": 16, "index": 0, "cId": 28, "plus": 0});
		Assert.equals(1, calls.length, "openFloat 恰好一次");
		if (calls.length != 1) {
			return; // 同上：主断言未过即止
		}
		Assert.equals(Consts.FLOAT_TYPE_HAC, calls[0].name,
			'isAnimation=="1" → FLOAT_TYPE_HAC（FarmLandsView.as:565-567；nc_data.php:6046 数值 1 松等命中）');
		var p = payloadOf(calls);
		Assert.equals(275.5, Reflect.field(p, "x"), "x 同 HA 分支的坐标构造（:577-584）");
		Assert.equals(296.75, Reflect.field(p, "y"), "y 同 HA 分支的坐标构造（:578-585）");
	}

	// HA 回退的 bitmap 闸（:569 的 _loc6_==true 不成立）：plus 有定义但
	// bitmap==0 普通地 → 仍 HA。plus=0 把「plus 门真」孤立出来，bitmap 门
	// 是唯一回退因
	public function test_harvest_float_plus_without_bitmap_falls_back_to_ha() {
		var calls = driveHarvest(2, 0, {"text": 16, "index": 0, "cId": 2, "plus": 0});
		Assert.equals(1, calls.length, "openFloat 恰好一次");
		if (calls.length != 1) {
			return; // 同上：主断言未过即止
		}
		Assert.equals(Consts.FLOAT_TYPE_HA, calls[0].name,
			'bitmap==0 时 plus 有定义也回退 FLOAT_TYPE_HA（FarmLandsView.as:569/573-575）');
	}

	// --- 越界/缺数据的早退门（:546-560，坐标修复无关的守卫钉）---

	// index 越界（:552-554）与 land 数据 null（:557-559）：静默返回，
	// openFloat 零次——修正坐标读不能顺手动到这两条守卫的语义
	public function test_harvest_float_out_of_range_index_and_null_land_open_nothing() {
		var saved = pinCrops();
		var controller = makeWorld(2, 0);
		var model:FarmLandModel = cast controller.m_model;
		model.dispatchEvent(new CommonEvent(FarmLandModel.EVENT_HARVEST_DATA, {"text": 16, "index": 24, "cId": 2, "plus": null}));
		Assert.equals(0, controller.openFloatCalls.length, "index 24 越界（m_items 长 24）→ 早退（FarmLandsView.as:552-554）");
		model.m_farmlandData[0] = null;
		model.dispatchEvent(new CommonEvent(FarmLandModel.EVENT_HARVEST_DATA, {"text": 16, "index": 0, "cId": 2, "plus": null}));
		Assert.equals(0, controller.openFloatCalls.length, "getLandData null → 早退（FarmLandsView.as:557-559）");
		restoreCrops(saved);
	}
}

// 录音控制器：openFloat 不写总线、只记 (name, data)——payload 构造是验收面，
// 真实的 FloatControl 链（open 经 msgCenter 派 FLOATING_OPEN）由
// FloatControlTest/FloatingLayerTest 各自钉死，这里不重复。
// view 强引用字段：监听注册带 useWeakReference=true（registerListeners
// :233，照抄原版），视图本身挂链不到控制器上，不为弱听者在 eval 的 GC 不
// 确定性留口子（持有视图与断言无涉——用例逻辑与 registerListeners 的
// 真实事件通道无关时都成立）
private class RecordingFarmLandController extends FarmLandController {
	public var openFloatCalls:Array<{name:String, data:Dynamic}> = [];
	public var viewHold:Dynamic = null;

	override public function openFloat(param1:String, param2:Dynamic):Void {
		openFloatCalls.push({name: param1, data: param2});
	}
}

// SettingsTest 先例（MyBagModelTest.hx:367 形状）：IModel 的假配置表，
// getData 按表名直取
private class FakeConfigModel implements com.qzone.qfa.interfaces.IModel {
	var tables:Dynamic;

	public function new(tables:Dynamic) {
		this.tables = tables;
	}

	public function getData(param1:String):Dynamic {
		return Reflect.field(this.tables, param1);
	}

	public function flush():Void {}

	public function setData(param1:String, param2:Dynamic):Bool {
		return true;
	}

	public function notify(param1:String):Void {}

	public function removeNotifier(param1:String, param2:Dynamic):Void {}

	public function addNotifier(param1:String, param2:Dynamic):Void {}
}
