package module.shop.widgets;

import common.Consts;
import common.Settings;
import entities.Seed;
import openfl.system.ApplicationDomain;
import shim.SymbolClass;
import support.IconDelayHarness;
import utest.Assert;

/**
 * module.shop.widgets.CropItemVip 图标延迟（issue #450 write-tests，所有者
 * 批准的偏离）：与 CropItem 同形——VIP 种子瓦片排定 1000ms 定时器前先查
 * SymbolClass.isSymbolReady，已就绪当场调 delaySetCrop、不留定时器。
 *
 * 期望值出处 // issue #450（同 issue 验收 1-3；「CropItem 走快路径后
 * _loaded」条 issue 只点名 CropItem，这里只钉共用的三面）。原延迟的
 * 行为出处：legacy/decompiled/shop_v_7/scripts/module/shop/widgets/
 * CropItemVip.as——写死 1000ms（:93-94 挂表）、delaySetCrop 里
 * setContent("1", _id) + _loaded 置位（:120-128；"1" 即
 * Consts.ITEM_TYPE_SEED 原字面量，类头注）。符号名出处：
 * Settings.as:80-83 getSeedName = "Crop_<id>_Seed"。
 *
 * id 分配（本文件独占 9511-9514）：9511 未就绪 / 9512 已就绪 /
 * 9513·9514 混排两侧；每用例独占，永不登记的只有 9511/9513。
 *
 * 锚说明（FishItemTest 先例）：eval 上零编译期引用的符号壳
 * Type.resolveClass 恒 null——CropItemVip 构造器 createBackground(
 * "ItemBgRed") + getMaterial("VipSeedIcon") 两处的素材缺位时 `_bg`/
 * `_vipIcon` 为 null，ctor 随后读 `_bg.height`/`_vipIcon.x` 即
 * Null Access（probe 实证：裸编译 ItemBgRed/VipSeedIcon 均 resolve
 * null，ctor 必炸）。静态 Class 引用把两壳锚进 eval 类型表，构造才有
 * 可驱形态。锚住后符号时间轴仍缺（eval 无库），但宽度写/读是
 * openfl 纯算术，不进断言面——断言只数 setContent。
 */
@:access(module.shop.widgets.CropItemVip)
class CropItemVipIconDelayTest {
	static var anchorBgRed:Class<Dynamic> = ItemBgRed;
	static var anchorVip:Class<Dynamic> = VipSeedIcon;

	var saved:{domain:ApplicationDomain, app:Dynamic};

	public function new() {}

	public function setup() {
		IconDelayHarness.ensureStage();
		saved = IconDelayHarness.wireStatics();
	}

	public function teardown() {
		IconDelayHarness.restoreStatics(cast saved);
	}

	private function makeSeed(id:Int):Seed {
		// 键契约 entities/Seed.as:84-145；vipDesc 键喂 _vipDesc（ctor 双行
		// 文字引用，htmlText 赋值防 null 串）
		return new Seed({cId: id, cLevel: 5, cName: "彩排VIP" + id, price: 100, vipDesc: "desc"});
	}

	// issue #450 验收 1（未就绪面，现状即绿护网）
	public function test_unready_seed_keeps_one_second_delay() {
		var item = new CropItemVip();
		item.data = makeSeed(9511);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9511),
			"未就绪：set_data 返回时不调 setContent");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9511),
			"未就绪：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9511),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9511),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 2（已就绪面，对修复前实现失败）
	public function test_ready_seed_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9512));
		var item = new CropItemVip();
		item.data = makeSeed(9512);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9512),
			"已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9512),
			"已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 3（混排，对修复前实现失败）
	public function test_pending_timer_cancelled_when_replaced_by_ready_data() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9514));
		var item = new CropItemVip();
		item.data = makeSeed(9513);
		IconDelayHarness.drive(10);
		item.data = makeSeed(9514);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9514),
			"混排：已就绪的后者当场出图");
		IconDelayHarness.drive(60);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9513),
			"混排：旧定时器已取消——未就绪的前者永不调用 setContent");
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9514),
			"混排：后者之后不再重复调用（最终显示后者）");
		item.data = null;
	}
}
