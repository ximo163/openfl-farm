package module.shop.widgets;

import common.Consts;
import common.Settings;
import entities.ShopFish;
import openfl.system.ApplicationDomain;
import shim.SymbolClass;
import support.IconDelayHarness;
import utest.Assert;

/**
 * module.shop.widgets.FishItem 图标延迟（issue #450 write-tests，所有者
 * 批准的偏离）：鱼苗瓦片排定 1000ms 定时器前先查
 * SymbolClass.isSymbolReady——鱼苗符号 Fish_<fid> 已绑过则当场调
 * delaySetCrop、不留定时器。
 *
 * 期望值出处 // issue #450（同 issue 验收 1-3）。原延迟的行为出处：
 * legacy/decompiled/shop_v_7/scripts/module/shop/widgets/FishItem.as
 * ——写死 1000ms（:62-63 挂表）、delaySetCrop 里
 * setContent(ITEM_TYPE_FISH, _id) + _loaded 置位（:38-45）。
 * 符号名出处：Settings.as:603-605 getFishName = "Fish_<id>"，与
 * MaterialProxy.setContent 的 ITEM_TYPE_FISH 支取用同名
 * （MaterialProxy.hx:170）——issue 特别强调「图库 id 与符号名不总是
 * 相同（鱼苗符号 Fish_1 在库 fish_seed_01），所以按符号名记录，
 * 不要拼库名」。
 *
 * id 分配（本文件独占 8101-8104，鱼苗段——真域 1-17，远超即不碰）：
 * 8101 未就绪 / 8102 已就绪 / 8103·8104 混排两侧；每用例独占。
 *
 * payload 键契约 entities/ShopFish.as:42-51（fid→_id、lock→_lock、
 * type→_type）；lock=1（可买档）不落锁角标（FishItem.as:74-77 只写
 * filters），构造与装配都不依赖 FishLocked/FishUnlock 解析——免锚。
 */
class FishItemIconDelayTest {
	var saved:{domain:ApplicationDomain, app:Dynamic};

	public function new() {}

	public function setup() {
		IconDelayHarness.ensureStage();
		saved = IconDelayHarness.wireStatics();
	}

	public function teardown() {
		IconDelayHarness.restoreStatics(cast saved);
	}

	private function makeFish(id:Int):ShopFish {
		return new ShopFish({fid: id, lock: 1, type: 1});
	}

	// issue #450 验收 1（未就绪面，现状即绿护网）
	public function test_unready_fish_keeps_one_second_delay() {
		var item = new FishItem();
		item.data = makeFish(8101);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8101),
			"未就绪：set_data 返回时不调 setContent");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8101),
			"未就绪：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8101),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8101),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 2（已就绪面，对修复前实现失败）
	public function test_ready_fish_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getFishName(8102));
		var item = new FishItem();
		item.data = makeFish(8102);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8102),
			"已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8102),
			"已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 3（混排，对修复前实现失败）
	public function test_pending_timer_cancelled_when_replaced_by_ready_data() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getFishName(8104));
		var item = new FishItem();
		item.data = makeFish(8103);
		IconDelayHarness.drive(10);
		item.data = makeFish(8104);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8104),
			"混排：已就绪的后者当场出图");
		IconDelayHarness.drive(60);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8103),
			"混排：旧定时器已取消——未就绪的前者永不调用 setContent");
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8104),
			"混排：后者之后不再重复调用（最终显示后者）");
		item.data = null;
	}
}
