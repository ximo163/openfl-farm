package module.warehouse.house.widgets;

import common.Consts;
import common.Settings;
import entities.WarehouseCrop;
import openfl.system.ApplicationDomain;
import shim.SymbolClass;
import support.IconDelayHarness;
import utest.Assert;

/**
 * module.warehouse.house.widgets.PlantRenderItem 图标延迟（issue #450
 * write-tests，所有者批准的偏离）：蔬果/鲜花瓦片排定 setIconDelay（部署包
 * 无此配置，恒落到默认 1000ms）定时器前先查 SymbolClass.isSymbolReady——
 * 种子符号已绑过则当场调 onTimeout、不留定时器。**卡片/水晶类型不走快
 * 路径**（issue 明确点名），保持原版的延迟与占位。
 *
 * 期望值出处 // issue #450（issue 验收 1-3 + 「PlantRenderItem 的卡片、
 * 水晶类型不走快路径，保持原样」）。原延迟的行为出处：
 * legacy/decompiled/warehouse_v_23/scripts/module/warehouse/house/
 * widgets/PlantRenderItem.as——setIconDelay 缺省 1000ms（:135-149；
 * 配置键部署包搜不到，issue 根因节已述）、onTimeout 按 _type 分流
 * CARD(11)/CRYSTAL(9)/其余 SEED（:77-105）、stopFrameTimer 取消语义
 * （:179-186）。符号名出处：Settings.as:80-83 getSeedName、:237-239
 * getCardName = "Card_<id>"、:242-244 getCrystalName =
 * "Nc_Drop_<type>_<id>"。
 *
 * id 分配（本文件独占 9521-9526）：9521 未就绪 / 9522 已就绪 /
 * 9523·9524 混排两侧 / 9525 卡片快路径排除 / 9526 水晶快路径排除；
 * 每用例独占。
 *
 * 锚说明（FishItemTest 先例）：ctor 读 `_bg.width/height`、`_vipIcon`
 * 的 x/y/scale——ItemBg/SellLockIcon/VipSeedIcon 三壳零编译期引用时
 * eval resolveClass 恒 null（probe 实证裸编译三壳均 null、`_bg`/
 * `_vipIcon` 缺位即 Null Access），静态 Class 引用锚进 eval 类型表。
 * payload 键契约 entities/WarehouseCrop.as:47-80（cId/level/amount/
 * type/isLock）；type 用服务器语义值 1（普通）/11（卡）/9（水晶）——
 * WarehouseCrop._type 是 Int，onTimeout 的 `Std.string(_type) ==
 * ITEM_TYPE_CARD` 串比正是照原文 `as` 语义的译法。
 */
class PlantRenderItemIconDelayTest {
	static var anchorBg:Class<Dynamic> = ItemBg;
	static var anchorLock:Class<Dynamic> = SellLockIcon;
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

	private function makeCrop(id:Int, type:Int = 1):WarehouseCrop {
		// type 1 = 普通蔬果（type 键缺省时 _type=-1，也落 SEED 支，但显式
		// 更接近服务器行——cgi_farm_getusercrop 的 crop 行 type:1，
		// tools/nodeboot/fixtures/mync-cgi_farm_getusercrop-7crops.json）
		return new WarehouseCrop({cId: id, cName: "彩排果" + id, level: 3, amount: 5, type: type, isLock: 0});
	}

	// issue #450 验收 1（未就绪面，现状即绿护网）
	public function test_unready_crop_keeps_one_second_delay() {
		var item = new PlantRenderItem();
		item.data = makeCrop(9521);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9521),
			"未就绪：set_data 返回时不调 setContent");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9521),
			"未就绪：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9521),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9521),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 2（已就绪面，对修复前实现失败）
	public function test_ready_crop_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9522));
		var item = new PlantRenderItem();
		item.data = makeCrop(9522);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9522),
			"已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9522),
			"已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 3（混排，对修复前实现失败）
	public function test_pending_timer_cancelled_when_replaced_by_ready_data() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9524));
		var item = new PlantRenderItem();
		item.data = makeCrop(9523);
		IconDelayHarness.drive(10);
		item.data = makeCrop(9524);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9524),
			"混排：已就绪的后者当场出图");
		IconDelayHarness.drive(60);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9523),
			"混排：旧定时器已取消——未就绪的前者永不调用 setContent");
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9524),
			"混排：后者之后不再重复调用（最终显示后者）");
		item.data = null;
	}

	// issue #450 边界（卡片不走快路径）：种子名与卡片名**都**登记就绪，
	// 卡片瓦片仍须满 1 秒才出图——无论实现按哪个名字查，快路径都必须对
	// ITEM_TYPE_CARD 关闭。对修复前实现失败（修复前不是「走慢路径」而是
	// 记录入口抛 not implemented；本用例钉的是修复后不许放开的那一侧，
	// 修复前实现巧合全绿的部分是未就绪面已有的语义）。
	public function test_card_type_never_takes_ready_fast_path() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9525));
		SymbolClass.recordSymbolReady(Settings.getInstance().getCardName(9525));
		var item = new PlantRenderItem();
		item.data = makeCrop(9525, 11); // type 11 = ITEM_TYPE_CARD
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_CARD, 9525),
			"卡片：符号已就绪也不当场出图——卡片不走快路径");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_CARD, 9525),
			"卡片：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_CARD, 9525),
			"卡片：第 30 帧按原版延迟调用一次");
		item.data = null;
	}

	// issue #450 边界（水晶不走快路径）：同卡片——种子名与水晶名都登记
	// 就绪，水晶瓦片仍满 1 秒才出图。水晶名出处 Settings.as:242-244
	// getCrystalName("9", id) = "Nc_Drop_9_<id>"（MaterialProxy.hx:129
	// 的取用同款）。
	public function test_crystal_type_never_takes_ready_fast_path() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9526));
		SymbolClass.recordSymbolReady(Settings.getInstance().getCrystalName(Consts.ITEM_TYPE_CRYSTAL, 9526));
		var item = new PlantRenderItem();
		item.data = makeCrop(9526, 9); // type 9 = ITEM_TYPE_CRYSTAL
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_CRYSTAL, 9526),
			"水晶：符号已就绪也不当场出图——水晶不走快路径");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_CRYSTAL, 9526),
			"水晶：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_CRYSTAL, 9526),
			"水晶：第 30 帧按原版延迟调用一次");
		item.data = null;
	}
}
