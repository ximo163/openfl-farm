package module.warehouse.house;

import com.qzone.qfa.events.CommandEvent;
import common.Settings;
import common.misc.Utils;
import entities.WarehouseCrop;
import events.CommonEvent;
import framework.net.CommandDefs;
import framework.net.vo.ServiceResultVO;
import openfl.events.Event;
import utest.Assert;

/**
 * WarehouseModel 仓库应答复用契约（issue #492 write-tests，对修复前实现
 * 失败）。issue 原文钉死的行为（期望值出处一律 // issue #492）：
 *
 * 「WarehouseModel.onCropsLoaded 每次应答都重建全新的 crops/flowers/cards
 * 数组……修复：onCropsLoaded 处理完新数组后（上锁/鲜花/VIP/排序/plugin
 * 2002 全做完），与现有 m_crops 逐项比较；长度、顺序、每项的全部字段都相
 * 同时，保留原数组与原对象（m_flowers、m_cards 同理）。复用原对象是硬
 * 需求——PlantsPage.refreshLock 用对象同一性找瓦片（_loc2_.data ==
 * param1），出售窗口也读瓦片 data。_ext 非空的条目一律视为不同（保守）。
 * EVENT_DATA_LOADING/EVENT_DATA_CHANGED 的派发次数、顺序、内容保持不
 * 变。」
 *
 * 测试形态纪律（同 WarehouseModelTest 环境口径）：应答侧直接喂构造好的
 * CommandEvent（body 用 Utils.buildRequest、result 装 ServiceResultVO，
 * 走 NetHelper.getVOData 的 m_extra 分支）；**每次应答用行规格重建全新
 * 实体**——真实链路上每次回包都由 WarehouseCropsParser 从 JSON 新建
 * WarehouseCrop，断言对象同一性才有意义（若两次应答共享同一批实体，
 * 字段逐项比较之外的偷懒实现也能假绿）。
 *
 * 比较时机推导（// issue #492「长度、顺序」语义裁决，写死在此防实现走
 * 偏）：排序在 onCropsLoaded 链路内恒执行（WarehouseModel.as:978），用户
 * 可见的顺序只有排序后顺序；裸应答行序不同但排序后逐项相同 ⇒ 内容未变，
 * 必须复用（test_raw_order_permutation_same_sorted_content_reuses 钉
 * 死）；「顺序变了要重建」因而只能体现为排序后位置不同——那必然伴随某
 * 项 lvl/id 字段差异，已被字段逐项比较覆盖。
 *
 * 分仓独立性（// issue #492「m_flowers、m_cards 同理」的直读）：三仓各
 * 自独立比较——蔬果变了只重建 crops 仓，flowers/cards 原数组原对象保留。
 *
 * 本文件每个用例都带「不变仓复用」或「同内容复用」断言——修复前实现
 * （seperateFlowers :1127-1165 恒 filter/concat 重建三仓）下这些断言恒
 * 假，用例恒红；修复后恒绿。
 */
@:access(module.warehouse.house.WarehouseModel)
class WarehouseCropReuseTest {
	public function new() {}

	var model:WarehouseModel;

	public function setup() {
		model = freshModel();
		Settings.getInstance().loadLocalSettings(null); // crops_sort 缺省 ""→不排序键
		Settings.getInstance().setConfigDataModel(null);
	}

	public function teardown() {
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().setConfigDataModel(null);
	}

	// 同 WarehouseModelTest：stub ctor 无零位，统一从这里起手
	static function freshModel():WarehouseModel {
		var m = new WarehouseModel(null);
		m.m_cropDirty = true; // AS3 ctor :88-92
		m.m_crystalDirty = true;
		m.m_seedDirty = true;
		m.m_flowerDirty = true;
		m.m_fishDirty = true;
		m.m_flowerPath = ""; // :101
		m.m_sendFlowerID = -1; // :102
		return m;
	}

	// ---- 夹具 ----

	// 行规格：蔬果 cId1 草莓（cropstype.php:4 cLevel10）+ 鲜花 cId41 红玫瑰
	// （:43 cLevel7）+ 卡片 cId2001 圣诞老人卡（nc_data.php:6715 type 11）。
	// 行形状照 cgi_farm_getusercrop.php:15-36（ext "" 恒在）；isFlower 不走
	// 应答键——鲜花仓归属恒来自配置补丁（nc_data.php:6059 isFlower "1"），
	// 与 WarehouseModelTest 主链同源
	static function baseRows():Array<Dynamic> {
		return [
			{cId: 1, cName: "草莓", level: 10, price: 27, amount: 5, type: 1, isLock: 0, ext: ""},
			{cId: 41, cName: "红玫瑰", level: 7, price: 46, amount: 2, type: 1, isLock: 0, ext: ""},
			{cId: 2001, cName: "圣诞老人卡", level: 0, price: 0, amount: 3, type: 11, isLock: 0, ext: ""}
		];
	}

	// 深拷行规格（每项浅拷），供变异用例在副本上改字段
	static function copyRows(rows:Array<Dynamic>):Array<Dynamic> {
		var out:Array<Dynamic> = [];
		for (r in rows) {
			out.push(Reflect.copy(r));
		}
		return out;
	}

	// 鲜花归属配置（nc_data.php:6059 "1" 字符串形）
	static function injectFlowerConfig():Void {
		Settings.getInstance().setConfigDataModel(new support.FakeConfigModel({crops: [
			{id: 41, isFlower: "1"}
		]}));
	}

	// 一次应答：行规格 → 全新实体（模拟解析器逐包新建），flowerPath 恒
	// "module/ui/flower"（cgi_farm_getusercrop.php:38），allFlower 缺省 []
	function loadCrops(rows:Array<Dynamic>):Void {
		var entities:Array<Dynamic> = [];
		for (r in rows) {
			entities.push(new WarehouseCrop(r));
		}
		model.onCropsLoaded(voEvent(CommandDefs.CMD_GET_WAREHOUSE_CROPS, null, {
			flowerPath: "module/ui/flower",
			crops: entities,
			allFlower: []}));
	}

	// ---- 用例 ----

	// issue #492 核心契约：两次完全相同的应答 → 第二次后 crops/flowers/
	// cards 是**同一个数组对象**且**逐项同一批原对象**；事件派发次数/顺序/
	// 内容不变（LOADING {index:0,show:false} → DATA_CHANGED {index:0} 无
	// data 键，WarehouseModel.as:922-925/:981）。三连同型应答继续复用——
	// 复用不是一次性巧合。修复前：seperateFlowers 恒 filter/concat 重建
	// → 数组同一性断言恒红
	public function test_identical_response_reuses_arrays_and_objects_events_intact() {
		injectFlowerConfig();
		var log:Array<Dynamic> = [];
		listenModel(model, log);

		loadCrops(baseRows());
		var crops1 = model.crops;
		var flowers1 = model.flowers;
		var cards1 = model.cards;
		var cropObj1 = crops1[0];
		var flowerObj1 = flowers1[0];
		var cardObj1 = cards1[0];

		loadCrops(baseRows());
		Assert.isTrue(model.crops == crops1, "同内容第二次应答：crops 复用原数组对象");
		Assert.isTrue(model.flowers == flowers1, "同内容第二次应答：flowers 复用原数组对象");
		Assert.isTrue(model.cards == cards1, "同内容第二次应答：cards 复用原数组对象");
		Assert.isTrue(model.crops[0] == cropObj1, "crops 逐项复用原实体对象（refreshLock 的 data==param1 硬需求）");
		Assert.isTrue(model.flowers[0] == flowerObj1, "flowers 逐项复用原实体对象");
		Assert.isTrue(model.cards[0] == cardObj1, "cards 逐项复用原实体对象");

		// 事件不变（// issue #492）：每次应答仍是 LOADING → DATA_CHANGED 各一，
		// 载荷形状逐字
		Assert.equals(4, log.length);
		Assert.equals(WarehouseModel.EVENT_DATA_LOADING, Reflect.field(log[2], "type"));
		Assert.equals(0, Reflect.field(Reflect.field(log[2], "data"), "index"));
		Assert.isTrue(Reflect.field(Reflect.field(log[2], "data"), "show") == false);
		Assert.equals(WarehouseModel.EVENT_DATA_CHANGED, Reflect.field(log[3], "type"));
		Assert.equals(0, Reflect.field(Reflect.field(log[3], "data"), "index"));
		Assert.isNull(Reflect.field(Reflect.field(log[3], "data"), "data")); // :981 无 data 键

		// 第三次同型应答：继续复用（复用面不是一次性）
		loadCrops(baseRows());
		Assert.isTrue(model.crops == crops1, "第三次同型应答仍复用原数组");
		Assert.isTrue(model.crops[0] == cropObj1, "第三次同型应答仍复用原实体");
	}

	// issue #492「数量、等级、锁定、价格、顺序、品种任一变化……都要重建并
	// 显示新内容」逐字段表：amount/level/isLock/price/high_price/cName 任
	// 一变化 → crops 仓重建为新数组、新实体带新值；**不变的 flowers/cards
	// 仓复用原数组原对象**（分仓独立）。修复前：flowers 复用断言恒红（恒
	// 重建）
	public function test_field_mutation_rebuilds_crops_but_reuses_unchanged_bins() {
		injectFlowerConfig();
		// [row 键, 变异值, 实体校验字段, 期望值]
		var table:Array<Dynamic> = [
			["amount", 9, "_amount", 9], // issue #492 数量
			["level", 11, "_lvl", 11], // issue #492 等级
			["isLock", 1, "_isLock", 1], // issue #492 锁定
			["price", 99, "_price", 99], // issue #492 价格
			["high_price", 88, "_high_price", 88], // 高价字段同列「全部字段」
			["cName", "变异草莓", "_name", "变异草莓"] // 品种名（全部字段之一）
		];
		for (row in table) {
			var key:String = row[0];
			var value:Dynamic = row[1];
			var checkField:String = row[2];
			var expected:Dynamic = row[3];
			model = freshModel(); // 每行独立模型
			loadCrops(baseRows());
			var crops1 = model.crops;
			var flowers1 = model.flowers;
			var cards1 = model.cards;
			var cropObj1 = crops1[0];
			var rows = copyRows(baseRows());
			Reflect.setField(rows[0], key, value);
			loadCrops(rows);

			Assert.isFalse(model.crops == crops1, key + " 变化：crops 仓必须重建新数组");
			Assert.isFalse(model.crops[0] == cropObj1, key + " 变化：新数组里是新建实体");
			Assert.equals(expected, Reflect.field(model.crops[0], checkField), key + " 变化：新实体带新值");
			Assert.isTrue(model.flowers == flowers1, key + " 变化：不变的 flowers 仓复用原数组");
			Assert.isTrue(model.cards == cards1, key + " 变化：不变的 cards 仓复用原数组");
		}
	}

	// issue #492「品种」结构性变化：type 1 → 11 把条目从蔬果仓挪进材料仓
	// → crops 与 cards 两仓都重建（crops 少一项、cards 多一项且实体在新
	// 仓），flowers 仓不变复用。修复前：flowers 复用断言恒红
	public function test_type_bin_move_rebuilds_crops_and_cards_reuses_flowers() {
		injectFlowerConfig();
		loadCrops(baseRows());
		var crops1 = model.crops;
		var cards1 = model.cards;
		var flowers1 = model.flowers;
		Assert.equals(1, crops1.length);
		Assert.equals(1, cards1.length);

		var rows = copyRows(baseRows());
		rows[0].type = 11; // 草莓挪品种：type 1 → 11（nc_data.php:6715 的卡片区型）
		loadCrops(rows);

		Assert.isFalse(model.crops == crops1, "type 挪仓：crops 重建");
		Assert.isFalse(model.cards == cards1, "type 挪仓：cards 重建");
		Assert.equals(0, model.crops.length, "草莓挪走后 crops 仓空");
		Assert.equals(2, model.cards.length, "草莓落进 cards 仓");
		// cards 仓内序 = 拆仓前整表的 (lvl,id) 排序残留：card2001 (lvl0,id2001)
		// 在草莓 (lvl10,id1) 前——挪仓实体落尾
		Assert.equals(2001, model.cards[0]._id, "原卡保持前位（排序残留）");
		Assert.equals(1, model.cards[1]._id, "挪仓实体落 cards 尾");
		Assert.isTrue(model.flowers == flowers1, "type 挪仓：不变的 flowers 仓复用原数组");
	}

	// issue #492「……新增/删除条目……都要重建」：条目数变化 → crops 重建；
	// 不变的仓复用。修复前：flowers 复用断言恒红
	public function test_item_added_or_removed_rebuilds() {
		injectFlowerConfig();
		// 基线两件蔬果（白萝卜 cId2 cropstype.php:5），先删后加各验一轮
		var twoCrops:Array<Dynamic> = copyRows(baseRows());
		twoCrops.insert(1, {cId: 2, cName: "白萝卜", level: 0, price: 17, amount: 10, type: 1, isLock: 0, ext: ""});
		loadCrops(twoCrops);
		var crops1 = model.crops;
		var flowers1 = model.flowers;
		Assert.equals(2, crops1.length);

		// 删除一件
		loadCrops(copyRows(baseRows()));
		Assert.isFalse(model.crops == crops1, "删除条目：crops 重建");
		Assert.equals(1, model.crops.length, "删除后剩一件");
		Assert.isTrue(model.flowers == flowers1, "删除条目：flowers 复用原数组");

		// 再加回两件（新增方向）
		var crops2 = model.crops;
		loadCrops(copyRows(twoCrops));
		Assert.isFalse(model.crops == crops2, "新增条目：crops 重建");
		Assert.equals(2, model.crops.length, "新增后回两件");
	}

	// issue #492「长度、顺序」裁决用例：裸应答行序不同、排序后逐项相同
	// ⇒ 内容未变 ⇒ 复用（排序是 onCropsLoaded 链路内恒跑的一步，用户可见
	// 顺序只有排序后顺序）。行序颠倒进，排序后落同序。修复前：复用断言
	// 恒红；实现若错在排序前比较，本用例也红——两个方向都锁住
	public function test_raw_order_permutation_same_sorted_content_reuses() {
		injectFlowerConfig();
		loadCrops(baseRows());
		var crops1 = model.crops;
		var flowers1 = model.flowers;
		var cards1 = model.cards;

		var rows = copyRows(baseRows());
		rows.reverse(); // 裸行序颠倒；排序键 (lvl,id) 不受影响
		loadCrops(rows);

		Assert.isTrue(model.crops == crops1, "裸行序不同但排序后相同：crops 复用原数组");
		Assert.isTrue(model.flowers == flowers1, "裸行序不同但排序后相同：flowers 复用原数组");
		Assert.isTrue(model.cards == cards1, "裸行序不同但排序后相同：cards 复用原数组");
	}

	// issue #492「_ext 非空的条目一律视为不同（保守）」：两次应答同一条目
	// ext 同为非空且内容一致 → 仍重建（不进入逐字段相等复用）；ext 空串 ↔
	// 非空的转移自然也是不同。不变的 flowers 仓两种情形下都复用。修复前：
	// flowers 复用断言恒红
	public function test_nonempty_ext_always_counts_as_different() {
		injectFlowerConfig();
		// 情形一：两次应答 ext 同为 "abc"
		var extRows = function():Array<Dynamic> {
			var rows = copyRows(baseRows());
			rows[0].ext = "abc";
			return rows;
		};
		loadCrops(extRows());
		var crops1 = model.crops;
		var flowers1 = model.flowers;
		loadCrops(extRows());
		Assert.isFalse(model.crops == crops1, "ext 非空：即使内容一致也重建（保守）");
		Assert.equals(1, model.crops[0]._id);
		Assert.isTrue(model.flowers == flowers1, "ext 非空重建不影响 flowers 仓复用");

		// 情形二：ext "" → "abc" 转移
		loadCrops(baseRows());
		var crops2 = model.crops;
		loadCrops(extRows());
		Assert.isFalse(model.crops == crops2, "ext 空转非空：重建");
		Assert.equals("abc", model.crops[0]._ext, "新实体带新 ext");
	}

	// issue #492 锁定覆盖矩阵之「本地改锁后，应答与本地一致」：作物上锁
	// 成功后 m_crops 里的实体被本地改写 _isLock（WarehouseModel.as:105-167
	// onLockSuccess 回写三仓——用 onLockSuccess 真链路驱动）；下一次应答的
	// isLock 与本地一致 → 逐项相同 ⇒ **复用原对象**（refreshLock 靠
	// data==param1 对象同一性找瓦片，换新对象瓦片全瞎）。修复前：复用断言
	// 恒红
	public function test_local_lock_mutation_matching_server_reuses_same_objects() {
		injectFlowerConfig();
		loadCrops(baseRows());
		var crops1 = model.crops;
		var cropObj1 = crops1[0];

		// 本地锁上 cId1：cgi_farm_set_lock.php:32 应答形状（code 1 +
		// crop [{cId,isLock:回显 type}]），isLock 1 → 1（:105-167）
		model.onLockSuccess(voEvent(CommandDefs.CMD_UPDATE_LOCK, {crop: "1:1"},
			{code: 1, crop: [{cId: 1, isLock: 1}]}));
		Assert.equals(1, cropObj1._isLock, "onLockSuccess 本地回写已生效");

		// 服务器下一包应答带 isLock 1（与本地一致）
		var rows = copyRows(baseRows());
		rows[0].isLock = 1;
		loadCrops(rows);

		Assert.isTrue(model.crops == crops1, "应答与本地锁态一致：crops 复用原数组");
		Assert.isTrue(model.crops[0] == cropObj1, "复用原实体对象——refreshLock 的 data==param1 依然命中");
		Assert.equals(1, model.crops[0]._isLock);
	}

	// issue #492 锁定覆盖矩阵之「本地改锁后，应答与本地不一致」：本地锁
	// cId1=1，服务器应答仍是 isLock 0 → 逐项比较发现差异 ⇒ 重建，且新实体
	// 以服务器值为准（UI 与数据一致）；不变的 flowers/cards 仓复用原数组。
	// 修复前：flowers 复用断言恒红（恒重建）
	public function test_local_lock_mutation_diverged_from_server_rebuilds() {
		injectFlowerConfig();
		loadCrops(baseRows());
		var crops1 = model.crops;
		var flowers1 = model.flowers;
		var cards1 = model.cards;
		var cropObj1 = crops1[0];
		model.onLockSuccess(voEvent(CommandDefs.CMD_UPDATE_LOCK, {crop: "1:1"},
			{code: 1, crop: [{cId: 1, isLock: 1}]}));
		Assert.equals(1, cropObj1._isLock);

		loadCrops(baseRows()); // 服务器仍 isLock 0
		Assert.isFalse(model.crops == crops1, "应答锁态与本地不同：crops 重建");
		Assert.isFalse(model.crops[0] == cropObj1, "重建后是新实体");
		Assert.equals(0, model.crops[0]._isLock, "新实体以服务器应答值为准");
		Assert.isTrue(model.flowers == flowers1, "锁分歧只重建 crops：flowers 仓复用原数组");
		Assert.isTrue(model.cards == cards1, "锁分歧只重建 crops：cards 仓复用原数组");
	}

	// issue #492「仓库空 → 有 → 又变空」模型面：首载空仓建空数组；再次空
	// 应答**复用同一个空数组对象**；非空后回空，空数组又是新建（内容长度
	// 变了）。修复前：空复用断言恒红（arr.length==0 分支 :1132-1136 每次
	// 新建三个空数组）
	public function test_empty_warehouse_transitions_reuse_identical_empty_arrays() {
		loadCrops([]);
		var cropsEmpty1 = model.crops;
		var flowersEmpty1 = model.flowers;
		var cardsEmpty1 = model.cards;
		Assert.equals(0, cropsEmpty1.length);

		loadCrops([]);
		Assert.isTrue(model.crops == cropsEmpty1, "两次空应答：复用同一个空数组对象");
		Assert.isTrue(model.flowers == flowersEmpty1, "两次空应答：flowers 同");
		Assert.isTrue(model.cards == cardsEmpty1, "两次空应答：cards 同");

		injectFlowerConfig();
		loadCrops(baseRows());
		Assert.isFalse(model.crops == cropsEmpty1, "空转非空：重建");
		loadCrops([]);
		Assert.equals(0, model.crops.length, "非空回空：crops 归空");
	}

	// issue #492 与水晶拼接的交互：水晶先装载（onCrystalsLoaded 拼进
	// cards :372-376），随后两次相同的作物应答 → cards（含水晶尾段）整体
	// 复用原数组；水晶实体本身不被作物应答触碰。修复前：cards 复用断言
	// 恒红（seperateFlowers :1145 每次 concat 出新数组）
	public function test_crystals_loaded_then_identical_crops_reuse_cards() {
		injectFlowerConfig();
		// cgi_farm_get_usercrystal.php:15 行 + crystalinf.php:4 蓝水晶
		model.onCrystalsLoaded(voEvent(CommandDefs.CMD_GET_WAREHOUSE_CRYSTAL, {type: 9},
			{info: [{amount: 5, cId: 1, cName: "蓝水晶", price: 10, type: 9}]}));
		loadCrops(baseRows());
		var cards1 = model.cards;
		Assert.equals(2, cards1.length, "卡 + 水晶同仓（:1159-1164）");

		loadCrops(baseRows());
		Assert.isTrue(model.cards == cards1, "同内容第二次应答：含水晶的 cards 复用原数组");
		Assert.equals(2, model.cards.length);
		Assert.equals(1, model.cards[1]._id, "水晶实体保持在尾段");
		Assert.equals(9, model.cards[1]._type);
	}

	// ---- 事件/应答夹具（同 WarehouseModelTest）----

	static function listenModel(m:WarehouseModel, log:Array<Dynamic>):Void {
		var names:Array<String> = [
			WarehouseModel.EVENT_DATA_CHANGED, WarehouseModel.EVENT_DATA_LOADING,
			WarehouseModel.EVENT_DATA_FAILED, WarehouseModel.EVENT_NET_TRANSACTION_ERROR,
			WarehouseModel.EVENT_UPDATELOCK_SUCCESS, EvtAPI.REFRESH_CRYSTAL
		];
		for (n in names) {
			m.addEventListener(n, function(e:Event) {
				log.push({
					type: e.type,
					data: Std.isOfType(e, CommonEvent) ? cast(e, CommonEvent).data : null
				});
			});
		}
	}

	static function voEvent(cmd:Int, reqParams:Dynamic, payload:Dynamic):CommandEvent {
		var vo = new ServiceResultVO();
		vo.m_extra = payload;
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		ev.body = Utils.buildRequest(cmd, reqParams);
		ev.result = vo;
		return ev;
	}
}
