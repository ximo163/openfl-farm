package module.messages.widgets;

import common.Consts;
import common.Settings;
import openfl.system.ApplicationDomain;
import shim.SymbolClass;
import support.IconDelayHarness;
import utest.Assert;

/**
 * module.messages.widgets.HistoryItem 图标延迟（issue #450 write-tests，
 * 所有者批准的偏离）：成果/成鱼瓦片排定 _setIconDelay（部署包无此配置，
 * 恒落默认 1000ms）定时器前先查 SymbolClass.isSymbolReady——已就绪当场调
 * onDelayShowPic、不留定时器。
 *
 * 期望值出处 // issue #450（issue 验收 1-3；「HistoryItem 的回调读
 * super.data，同理」——直接调用时机在 super.set_data 之后）。原延迟的
 * 行为出处：legacy/decompiled/main3_v_221/scripts/module/messages/
 * widgets/HistoryItem.as——构造器读 setIconDelay 缺省 1000ms（:21-36）、
 * set_data 里 clearTimeout+setTimeout（:90-92）、onDelayShowPic 按
 * harvestNumber 键有无分流：`harvestNumber` 缺位（成鱼行）走
 * ITEM_TYPE_FISH 读 **cid**（小写键，:53-57），有（作物行）走
 * ITEM_TYPE_SEED 读 **cId**（:58-60）。就绪查询必须与回调同一分支逻辑
 * （issue：符号名与 MaterialProxy.setContent 取的名字一致）——所以本
 * 文件的已就绪用例分两路：作物行钉 Crop_<cId>_Seed、成鱼行钉 Fish_<cid>。
 * 符号名出处：Settings.as:80-83 getSeedName、:603-605 getFishName。
 *
 * id 分配（本文件独占 9531-9534 作物段 + 8121-8122 鱼苗段）：
 * 9531 作物未就绪 / 9532 作物已就绪 / 9533·9534 混排两侧 /
 * 8121 成鱼未就绪 / 8122 成鱼已就绪；每用例独占。
 *
 * payload 形状（原版回包键，onDelayShowPic/:73-97 直读）：作物行
 * {cId, harvestNumber, scroungeNumber}、成鱼行 {cid, hn, sn}——HistoryItem
 * 数据不走实体类，是 PHP 下发的匿名对象照传。驱动/观测/接线见
 * support/IconDelayHarness 类头。
 */
class HistoryItemIconDelayTest {
	var saved:{domain:ApplicationDomain, app:Dynamic};

	public function new() {}

	public function setup() {
		IconDelayHarness.ensureStage();
		saved = IconDelayHarness.wireStatics();
	}

	public function teardown() {
		IconDelayHarness.restoreStatics(cast saved);
	}

	// issue #450 验收 1（作物行·未就绪面，现状即绿护网）
	public function test_unready_crop_history_keeps_one_second_delay() {
		var item = new HistoryItem();
		item.data = {cId: 9531, harvestNumber: 3, scroungeNumber: 1};
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9531),
			"未就绪：set_data 返回时不调 setContent");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9531),
			"未就绪：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9531),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9531),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 2（作物行·已就绪面，对修复前实现失败）：
	// harvestNumber 在 → 种子支（HistoryItem.as:58-60），符号名
	// Crop_9532_Seed 登记后重写 data 当场出图。
	public function test_ready_crop_history_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9532));
		var item = new HistoryItem();
		item.data = {cId: 9532, harvestNumber: 3, scroungeNumber: 1};
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9532),
			"作物行已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9532),
			"作物行已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 2 镜像（成鱼行·已就绪面，对修复前实现失败）：
	// harvestNumber 缺位 → 鱼支读 cid（HistoryItem.as:53-57），符号名
	// Fish_8122 登记后重写 data 当场出图。这条用例钉住「就绪查询与回调
	// 同一分支逻辑」——若实现只对种子支做了快路径，这里立即计数为 0。
	public function test_ready_fish_history_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getFishName(8122));
		var item = new HistoryItem();
		item.data = {cid: 8122, hn: 4, sn: 1};
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8122),
			"成鱼行已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8122),
			"成鱼行已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 1 镜像（成鱼行·未就绪面，现状即绿护网）
	public function test_unready_fish_history_keeps_one_second_delay() {
		var item = new HistoryItem();
		item.data = {cid: 8121, hn: 4, sn: 1};
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8121),
			"未就绪：set_data 返回时不调 setContent");
		IconDelayHarness.drive(30);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8121),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_FISH, 8121),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 3（混排，对修复前实现失败）：未就绪的 9533 挂表后
	// 未等满即换已就绪的 9534——旧定时器取消、后者当场出图且不再重调。
	public function test_pending_timer_cancelled_when_replaced_by_ready_data() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9534));
		var item = new HistoryItem();
		item.data = {cId: 9533, harvestNumber: 2, scroungeNumber: 0};
		IconDelayHarness.drive(10);
		item.data = {cId: 9534, harvestNumber: 5, scroungeNumber: 1};
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9534),
			"混排：已就绪的后者当场出图");
		IconDelayHarness.drive(60);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9533),
			"混排：旧定时器已取消——未就绪的前者永不调用 setContent");
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9534),
			"混排：后者之后不再重复调用（最终显示后者）");
		item.data = null;
	}
}
