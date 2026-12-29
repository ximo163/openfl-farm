package module.shop.widgets;

import common.Consts;
import common.Settings;
import entities.Seed;
import openfl.system.ApplicationDomain;
import shim.SymbolClass;
import support.IconDelayHarness;
import utest.Assert;

/**
 * module.shop.widgets.CropItem 图标延迟（issue #450 write-tests，所有者
 * 批准的偏离——「图已载入过时直接出图」）：瓦片排定 1000ms 定时器之前
 * 先查 SymbolClass.isSymbolReady——已就绪当场调原回调（素材立即挂上、
 * 不留定时器），未就绪保持原版的延迟与占位。
 *
 * 期望值出处 // issue #450（原版没有的偏离行为，issue 即规格）：
 * - 未就绪：set_data 后不调用 setContent；满 1 秒对应的帧数后调用一次。
 * - 已就绪：set_data 返回时 setContent 已调用过，且没有遗留定时器
 *   （之后推进时间不会再调用一次）。
 * - 同一格子先后放入未就绪和已就绪的数据：旧定时器被取消，最终显示后者。
 * - 走快路径后 _loaded 为 true，重复写入同一份数据会早退。
 *
 * 原延迟的行为出处（被偏离保留的部分）：
 * legacy/decompiled/shop_v_7/scripts/module/shop/widgets/CropItem.as
 * ——写死 1000ms 的 FrameTimer.setTimeout（:71-72 挂表）、delaySetCrop
 * 里 setContent + _loaded 置位（:144-152）、早退门
 * `param1 == null || param1 == _item && this._loaded == true`（:58-62）、
 * null 写/重写的 clearTimer（:58-62/:69-70/:172-179）。
 * 符号名出处：Settings.as:80-83 getSeedName = "Crop_<id>_Seed"，
 * 与 MaterialProxy.setContent 的 ITEM_TYPE_SEED 支取用同名
 * （MaterialProxy.hx:125 的 requestClass 键——issue 明确「与
 * MaterialProxy.setContent 取的名字一致」）。
 *
 * id 分配（本文件独占 9501-9505，作物 9500+ 段不碰 1-1208 真 shim 域）：
 * 9501 未就绪 / 9502 已就绪 / 9503·9504 混排两侧 / 9505 _loaded 用例。
 * 计数按 id 累计（DiagLogCapture 槽只进不出），**每个用例独占 id**——
 * 9501/9503 永不登记、9502/9504/9505 各记各的，用例间零串扰不需要
 * 清除入口。
 *
 * 驱动与观测面（support.IconDelayHarness 类头有全量机制说明）：帧推进按
 * FrameTimer 赢家舞台手动派发（30fps 下 1000ms=30 帧）；setContent 调用
 * 经 DiagLogCapture 计数（MaterialProxy.hx:114 的首行打点，与素材解析
 * 成败无关）；eval 不抛环境（theApp/applicationDomain）setup/teardown
 * 接线复原。
 */
@:access(module.shop.widgets.CropItem)
class CropItemIconDelayTest {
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
		// 键契约 entities/Seed.as:84-145（cId→_id、cLevel→_lvl、cName/price）
		return new Seed({cId: id, cLevel: 4, cName: "彩排作物" + id, price: 10});
	}

	// issue #450 验收 1（未就绪面）：set_data 只挂定时器——返回时 setContent
	// 零调用；第 29 帧仍零；第 30 帧（30fps 下 1000ms）命中一次；再推 60 帧
	// 仍是一次（setTimeout 单发即摘，FrameTimer.as:117-120）。现状即绿护网：
	// 偏离不得动未就绪路径。
	public function test_unready_seed_keeps_one_second_delay() {
		var item = new CropItem();
		item.data = makeSeed(9501);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9501),
			"未就绪：set_data 返回时不调 setContent（延迟保持原版）");
		IconDelayHarness.drive(29);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9501),
			"未就绪：第 29 帧仍不调用");
		IconDelayHarness.drive(1);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9501),
			"未就绪：第 30 帧（1000ms@30fps）调用一次");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9501),
			"未就绪：之后不再重复调用");
		item.data = null;
	}

	// issue #450 验收 2（已就绪面）：登记 Crop_9502_Seed 后重写 data——
	// set_data 返回时 setContent 已恰好调用一次（当场出图，不显示「加载中」
	// 一秒）；再推 60 帧仍一次——没有遗留定时器。对修复前实现失败：
	// 修复前记录入口抛 not implemented，且即便记入也无快路径、立即计数为 0。
	public function test_ready_seed_sets_content_immediately_without_timer() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9502));
		var item = new CropItem();
		item.data = makeSeed(9502);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9502),
			"已就绪：set_data 返回时 setContent 已调用（当场出图）");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9502),
			"已就绪：推进 60 帧不再调用——快路径不留定时器");
		item.data = null;
	}

	// issue #450 验收 3（混排）：先写未就绪的 9503（挂定时器），未等满即换
	// 已就绪的 9504——旧定时器必须被取消（9503 最终零调用），9504 当场出图
	// 且之后不再重调（最终显示后者）。
	public function test_pending_timer_cancelled_when_replaced_by_ready_data() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9504));
		var item = new CropItem();
		item.data = makeSeed(9503);
		IconDelayHarness.drive(10); // 未等满 30 帧就换数据（TileList 重建/重绑同形）
		item.data = makeSeed(9504);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9504),
			"混排：已就绪的后者当场出图");
		IconDelayHarness.drive(60);
		Assert.equals(0, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9503),
			"混排：旧定时器已取消——未就绪的前者永不调用 setContent");
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9504),
			"混排：后者之后不再重复调用（最终显示后者）");
		item.data = null;
	}

	// issue #450 验收 4：快路径置 _loaded——重复写入同一份数据走早退门
	//（CropItem.as:58-62），setContent 不再调用、装配段不重跑。_loaded
	// 白盒读数（@:access）：它是早退门的构成条件，偏离要求「走快路径后
	// _loaded 为 true」。
	public function test_ready_path_sets_loaded_and_rewrite_same_data_early_exits() {
		SymbolClass.recordSymbolReady(Settings.getInstance().getSeedName(9505));
		var item = new CropItem();
		var seed = makeSeed(9505);
		item.data = seed;
		Assert.isTrue(item._loaded, "已就绪快路径：_loaded 当场置真");
		item.data = seed; // 同一份数据重写
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9505),
			"重复写入同数据：早退门生效，setContent 不重调");
		IconDelayHarness.drive(60);
		Assert.equals(1, IconDelayHarness.countSetContent(Consts.ITEM_TYPE_SEED, 9505),
			"重复写入同数据：也无遗留定时器补调");
		item.data = null;
	}
}
