package module.warehouse.house.widgets;

import common.Consts;
import common.Settings;
import entities.WarehouseFish;
import openfl.system.ApplicationDomain;
import shim.SymbolClass;
import support.IconDelayHarness;
import utest.Assert;

/**
 * module.warehouse.house.widgets.FishRenderItem 图标延迟（issue #450
 * write-tests，所有者批准的偏离）：仓库成鱼瓦片排定 setIconDelay（部署包
 * 无此配置，恒 1000ms）定时器前先查 SymbolClass.isSymbolReady——鱼苗符号
 * Fish_<fid> 已绑过则当场调 onTimeout、不留定时器。
 *
 * 期望值出处 // issue #450（issue 验收 1-3）。原延迟的行为出处：
 * legacy/decompiled/warehouse_v_23/scripts/module/warehouse/house/
 * widgets/FishRenderItem.as——setIconDelay 缺省 1000ms（:91-107）、
 * onTimeout 里 setContent(ITEM_TYPE_FISH, _id)（:68-77）、
 * stopFrameTimer（:59-66）。符号名出处：Settings.as:603-605
 * getFishName = "Fish_<id>"（MaterialProxy.hx:170 的取用同名）。
 *
 * id 分配（本文件独占 8111-8114，鱼苗段）：8111 未就绪 / 8112 已就绪 /
 * 8113·8114 混排两侧；每用例独占。
 *
 * 锚说明（FishItemTest 先例）：ctor 读 `_bg.width/height`（ItemBg/
 * SellLockIcon 零编译期引用时 eval resolveClass 恒 null，`_bg` 缺位
 * 即 Null Access），静态 Class 引用锚进 eval 类型表。payload 键契约
 * entities/WarehouseFish.as:27-40（fid→_id、num→_amount、lock→_isLock）。
 */
class FishRenderItemIconDelayTest {
	static var anchorBg:Class<Dynamic> = ItemBg;
	static var anchorLock:Class<Dynamic> = SellLockIcon;

	var saved:{domain:ApplicationDomain, app:Dynamic};

	public function new() {}

	public function setup() {
		IconDelayHarness.ensureStage();
		saved = IconDelayHarness.wireStatics();
	}

	public function teardown() {
		IconDelayHarness.restoreStatics(cast saved);
	}

	private function makeFish(id:Int):WarehouseFish {
		return new WarehouseFish({fid: id, num: 3, type: 1, lock: 0});
	}

	// issue #450 验收 1（未就绪面，现状即绿护网）
	public function test_unready_fish_keeps_one_second_delay() {
		var item = new FishRenderItem();
		item.data = makeFish(8111);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8111),
			"未就绪：set_data 返回时不调 setContent");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8111),
			"未就绪：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8111),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8111),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 2（已就绪面，对修复前实现失败）
	public function test_ready_fish_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getFishName(8112));
		var item = new FishRenderItem();
		item.data = makeFish(8112);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8112),
			"已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8112),
			"已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 3（混排，对修复前实现失败）
	public function test_pending_timer_cancelled_when_replaced_by_ready_data() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getFishName(8114));
		var item = new FishRenderItem();
		item.data = makeFish(8113);
		IconDelayHarness.drive(10);
		item.data = makeFish(8114);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8114),
			"混排：已就绪的后者当场出图");
		IconDelayHarness.drive(60);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8113),
			"混排：旧定时器已取消——未就绪的前者永不调用 setContent");
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8114),
			"混排：后者之后不再重复调用（最终显示后者）");
		item.data = null;
	}
}
