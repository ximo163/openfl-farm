package entities;

import utest.Assert;

/**
 * Item 实体映射纯逻辑（issue #322：entities.Item 构造器空壳——商店道具全部
 * 「加载中」与价格全部「免费」的根因之一）。
 *
 * 被修故障链（issue #322 现象节，main d73671d8 核实）：
 * src/entities/Item.hx:7 的构造器是 #7 留下的空壳（`new(param1) {}` 不读
 * param1），ItemsDataParser（src/framework/net/parsers/ItemsDataParser.hx
 * 反射构造）下发的道具数据全部被丢弃——_id/_type 保持 0，MaterialProxy
 * setContent 永远停在「加载中」；_price/_fb 保持 0，价格恒落「免费」分支。
 * 本测试按原版构造器逐字段钉死，修复落地前对空壳必红。
 *
 * 出处：
 * - legacy/decompiled/main3_v_221/scripts/entities/Item.as
 *   （构造器 :47-56、importObject :58-107、importFromCache :109-127，
 *   行号见各断言注释）
 * - legacy/deploy/QFarmFlash/source/core/config/nc/toolstype.php
 *   （商店道具服务端条目——issue #322 验收点名的真实行：:4 普通化肥
 *   tId=1/price=400、:5 高速化肥 tId=2/FBPrice=10/price=0、:18-19 狗粮
 *   9001/9002、:27 藏獒 40010 带 buy 六键与 isQd、:38 武器 100001 无化肥系键）
 * - legacy/decompiled/happyfarm3_v_149/scripts/common/misc/Utils.as
 *   （getStrAttribute :192-207 缺键回 ""/getIntAttribute :209-224 缺键回 0；
 *   Haxe 侧 src/common/misc/Utils.hx:173-208）
 *
 * effect 键的数值形状不钉：化肥系服务端条目的 effect 是数字（toolstype.php:4
 * effect=3600），`x as String` 对 Number 的 AS3 语义在两可之间且 Haxe 侧
 * getStrAttribute 原样返回字段（AdItemTest 同款论证，不造可断言等价物）；
 * 字符串形状（狗粮 effect=""，toolstype.php:18）与缺键形状（武器行无
 * effect 键，:38）可钉。
 */
@:final
class ItemTest {
	public function new() {}

	// toolstype.php:4（普通化肥 30001）的 JSON 下发形状：部署包 PHP 数组
	// 序列化后 saleOut 为 false 布尔、effect 为数字 3600——逐键照抄
	static function fertNormal():Dynamic {
		return {
			FBPrice: 0, YFBPrice: 0,
			depict: "每个阶段只能使用一次，减少该阶段成长时间1小时。",
			effect: 3600, is_vip: 0, price: 400, saleOut: false, shortage: 0,
			tId: 1, tName: "普通化肥", timeLimit: 0, type: 3
		};
	}

	// toolstype.php:5（高速化肥 30002）逐键照抄
	static function fertFast():Dynamic {
		return {
			FBPrice: 10, YFBPrice: 8,
			depict: "每个阶段只能使用一次，减少该阶段成长时间2.5小时。",
			effect: 9000, is_vip: 0, price: 0, saleOut: false, shortage: 0,
			tId: 2, tName: "高速化肥", timeLimit: 0, type: 3
		};
	}

	// toolstype.php:18（普通狗粮 9001，无 is_vip/shortage/timeLimit 之外的
	// 特殊键缺失对照：该行无 is_vip 键、无 shortage 键）逐键照抄
	static function dogFood():Dynamic {
		return {
			tId: 9001, tName: "普通狗粮", price: 0, FBPrice: 4, YFBPrice: 3,
			timeLimit: 0, type: 909090, effect: "",
			depict: "每购买1天普通狗粮，1天内狗会在一定几率下抓住摘取果实的好友",
			saleOut: false
		};
	}

	// toolstype.php:27（藏獒 40010——唯一带 buy_*/Ybuy_*/isQd 键的真实行）
	// 逐键照抄；该行无 saleOut 键
	static function zangao():Dynamic {
		return {
			FBPrice: 100, YFBPrice: 80, Ybuy_1: 80, Ybuy_12: 800, Ybuy_6: 440,
			buy_1: 100, buy_12: 1000, buy_6: 550,
			depict: "赚取金币数翻倍！秒杀野生动物！赠送同等有效期狗粮！有效期结束，藏獒消失。",
			effect: "", "isQd": 1, price: 0, tId: 10, tName: "藏獒",
			timeLimit: 0, type: 4
		};
	}

	// toolstype.php:38（青铜箭矢 100001，type=10 武器——无 effect/timeLimit/
	// saleOut/is_vip 键的缺键对照行）逐键照抄
	static function weaponArrow():Dynamic {
		return {
			FBPrice: 10, YFBPrice: 8, attacksucc: 100, blood: 12,
			depict: "可减少野生动物体力12点。对同一野生动物，只能使用1次武器。",
			price: 0, tId: 1, tName: "青铜箭矢", type: 10
		};
	}

	// 构造器 → importObject（Item.as:55）：必填十键按行逐字映射
	//（:64 tId→_id、:65 tName→_name、:66 type→_type、:67 FBPrice→_fb、
	// :68 YFBPrice→_yfb、:69 price→_price、:70 depict→_desc、
	// :72 timeLimit→_timeLimit、:73 is_vip→_vip）
	public function test_ctor_imports_toolstype_row_fields() {
		// toolstype.php:4 普通化肥——issue #322 验收点名（price=400）
		var n = new Item(fertNormal());
		Assert.equals(1, n._id); // Item.as:64
		Assert.equals("普通化肥", n._name); // :65
		Assert.equals(3, n._type); // :66
		Assert.equals(0, n._fb); // :67 FBPrice=0
		Assert.equals(0, n._yfb); // :68
		Assert.equals(400, n._price); // :69——issue 验收「金币 400」
		Assert.equals("每个阶段只能使用一次，减少该阶段成长时间1小时。", n._desc); // :70 depict→_desc
		Assert.equals(0, n._timeLimit); // :72
		Assert.equals(0, n._vip); // :73 is_vip=0

		// toolstype.php:5 高速化肥——issue #322 验收点名（FBPrice=10、price=0）
		var f = new Item(fertFast());
		Assert.equals(2, f._id);
		Assert.equals("高速化肥", f._name);
		Assert.equals(10, f._fb); // :67——issue 验收「元宝 10」
		Assert.equals(8, f._yfb);
		Assert.equals(0, f._price); // :69 price=0 是真值不是缺省
		Assert.equals(3, f._type);
	}

	// effect 键字符串形状（狗粮行 effect=""，toolstype.php:18）与
	// 狗粮行真实值全表：type=909090 的巨大 type 值原样透传
	public function test_ctor_imports_dog_food_row() {
		var d = new Item(dogFood());
		Assert.equals(9001, d._id);
		Assert.equals("普通狗粮", d._name);
		Assert.equals(909090, d._type); // toolstype.php:18 type=909090
		Assert.equals(4, d._fb);
		Assert.equals(3, d._yfb);
		Assert.equals(0, d._price);
		Assert.equals("", d._effect); // Item.as:71 effect→_effect（该行 effect=""）
		Assert.equals("每购买1天普通狗粮，1天内狗会在一定几率下抓住摘取果实的好友", d._desc);
		Assert.isFalse(d._saleOut); // :74-76 该行 saleOut=false
		Assert.isFalse(d._shortage); // :78 false == 1 不成立
	}

	// :78 _shortage 读 saleOut 不读 shortage（issue #322【要做什么】1 点名）：
	// 化肥行 shortage=0 与 saleOut=false 同假时不可分辨，用合成行分流——
	// shortage=1 而 saleOut 缺/false 时 _shortage 必须仍为 false（若误读
	// shortage 键则 true）；saleOut=true 而无 shortage 键时必须 true
	public function test_shortage_reads_saleOut_not_shortage_key() {
		// 合成行：shortage=1（部署包真实键名）+ saleOut=false——误读 shortage
		// 键的实现会得 true
		var decoy = new Item({tId: 1, type: 3, saleOut: false, shortage: 1});
		Assert.isFalse(decoy._shortage); // Item.as:78 saleOut==1 不成立
		// 合成行：saleOut=true、无 shortage 键——正确实现得 true
		var soldOut = new Item({tId: 1, type: 3, saleOut: true});
		Assert.isTrue(soldOut._shortage); // :78 true == 1 成立（AS3 松散相等）
		// saleOut 键缺失（藏獒行形状）——:78 undefined == 1 不成立
		Assert.isFalse(new Item(zangao())._shortage);
	}

	// :74-77 saleOut 键存在才写 _saleOut：布尔 false 真值透传（化肥/狗粮行
	// 形状），键缺失保持构造默认 false（藏獒行无该键——写不写不可分辨，
	// 但 :76 的写入语义经「键存在 false → false」与下一条 saleOut=true 钉）
	public function test_saleOut_bool_value_passes_through() {
		var soldOut = new Item({tId: 1, type: 3, saleOut: true});
		Assert.isTrue(soldOut._saleOut); // Item.as:76 `as Boolean` 真值透传
		Assert.isFalse(new Item(fertNormal())._saleOut); // toolstype.php:4 saleOut=false
	}

	// :83-106 buy_*/Ybuy_* 六键与 :79-81 isQd——藏獒行（toolstype.php:27）
	// 是部署包唯一带全六键的真实行；isQd=1 经 Boolean() 转换得 true
	public function test_zangao_row_imports_buy_keys_and_isQd() {
		var z = new Item(zangao());
		Assert.equals(100, z._buy_1); // Item.as:85
		Assert.equals(550, z._buy_6); // :89
		Assert.equals(1000, z._buy_12); // :93
		Assert.equals(80, z._Ybuy_1); // :97
		Assert.equals(440, z._Ybuy_6); // :101
		Assert.equals(800, z._Ybuy_12); // :105
		Assert.isTrue(z._isQDDog); // :79-81 isQd=1 → Boolean(1)=true
		Assert.equals(10, z._id);
		Assert.equals(4, z._type);
		// 对照：无六键的行（高速化肥）构造默认 0 不被覆写之外也无从写起——
		// :83/:87/:91/:95/:99/:103 的 != undefined 门全不进入
		var f = new Item(fertFast());
		Assert.equals(0, f._buy_1); // 构造器 :54 链式清零
		Assert.equals(0, f._buy_6);
		Assert.equals(0, f._buy_12);
		Assert.equals(0, f._Ybuy_1);
		Assert.equals(0, f._Ybuy_6);
		Assert.equals(0, f._Ybuy_12);
		Assert.isFalse(f._isQDDog); // 构造器 :52 置 false，:79 门不入
	}

	// 构造默认值（Item.as:51-54 + AS3 类型初始化）：new Item(null) 是
	// DogFoodWindow.hx:60 与 UIController.hx:323 的手动赋值形态（先构造空
	// Item 再逐字段写），importObject(null) 早退（:60-63）后——
	// Bool 三键 false（:51-53 + _shortage 类型默认 false）、buy 六键 0（:54）、
	// int 键 0（AS3 int 未初始化恒 0）、String 键 null（AS3 未初始化恒 null）。
	// eval 目标 Haxe Int/Bool 未初始化是 null（write-tests 实测），忠实翻译
	// 须显式初始化——两处调用点行为不变的语义钉（issue #322【要做什么】1）
	public function test_ctor_null_keeps_as3_type_defaults() {
		var item = new Item(null);
		Assert.equals(0, item._id); // AS3 int 类型初始化 0（Item.as:42 声明）
		Assert.equals(0, item._type);
		Assert.equals(0, item._price);
		Assert.equals(0, item._fb);
		Assert.equals(0, item._yfb);
		Assert.equals(0, item._timeLimit);
		Assert.equals(0, item._vip);
		Assert.equals(0, item._buy_1); // Item.as:54 链式清零
		Assert.equals(0, item._buy_12);
		Assert.isFalse(item._saleOut); // :51
		Assert.isFalse(item._isQDDog); // :52
		Assert.isFalse(item._renew); // :53
		Assert.isFalse(item._shortage); // AS3 Boolean 类型默认 false
		Assert.isNull(item._name); // AS3 未初始化 String = null
		Assert.isNull(item._desc);
	}

	// importObject(null) 早退（:60-63）：已装载实例上原值不动
	public function test_importObject_null_is_noop() {
		var item = new Item(fertFast());
		item.importObject(null);
		Assert.equals(2, item._id);
		Assert.equals("高速化肥", item._name);
		Assert.equals(10, item._fb);
	}

	// 缺键行的 Utils 缺省语义：武器行（toolstype.php:38）无 effect/timeLimit/
	// is_vip/saleOut/shortage 键——getStrAttribute 缺键回 ""（Utils.as:202-204）、
	// getIntAttribute 缺键回 0（Utils.as:216-218）、:78 undefined==1 不成立
	public function test_weapon_row_missing_keys_fall_to_utils_defaults() {
		var w = new Item(weaponArrow());
		Assert.equals(1, w._id);
		Assert.equals("青铜箭矢", w._name);
		Assert.equals(10, w._type);
		Assert.equals(10, w._fb);
		Assert.equals(8, w._yfb);
		Assert.equals(0, w._price);
		Assert.equals("可减少野生动物体力12点。对同一野生动物，只能使用1次武器。", w._desc);
		Assert.equals("", w._effect); // 缺键 → getStrAttribute ""（对照狗粮行的真值 ""）
		Assert.equals(0, w._timeLimit); // 缺键 → getIntAttribute 0
		Assert.equals(0, w._vip); // 缺键 → 0
		Assert.isFalse(w._saleOut); // :74 门不入，构造默认 false
		Assert.isFalse(w._shortage); // :78 缺键 undefined == 1 不成立
	}

	// importFromCache（Item.as:109-127）：下划线键裸拷贝 12 键——与
	// importObject 的服务端键形（无下划线）不互通，缓存写入方存的就是下划线
	// 形（AdItem 同款双通道）。值合成，键序与 :115-126 逐行对应
	public function test_importFromCache_copies_underscored_keys() {
		var item = new Item(null);
		item.importFromCache({
			_id: 9002, _name: "狗粮5送2礼包", _type: 909090, _fb: 20, _yfb: 15,
			_price: 0, _desc: "desc", _effect: "eff", _timeLimit: 7,
			_saleOut: true, _shortage: true, _vip: 1
		});
		Assert.equals(9002, item._id); // Item.as:115
		Assert.equals("狗粮5送2礼包", item._name); // :116
		Assert.equals(909090, item._type); // :117
		Assert.equals(20, item._fb); // :118
		Assert.equals(15, item._yfb); // :119
		Assert.equals(0, item._price); // :120
		Assert.equals("desc", item._desc); // :121
		Assert.equals("eff", item._effect); // :122 裸拷贝（不经 getStrAttribute）
		Assert.equals(7, item._timeLimit); // :123
		Assert.isTrue(item._saleOut); // :124 裸拷贝（不经 `as Boolean`）
		Assert.isTrue(item._shortage); // :125——缓存语义，不重算 saleOut==1
		Assert.equals(1, item._vip); // :126
	}

	// importFromCache 不认服务端键形（对照 importObject 不认下划线键）；
	// null 早退（:111-113）原值不动
	public function test_importFromCache_ignores_server_key_shape_and_null() {
		var item = new Item(null);
		item.importFromCache({tId: 2, tName: "高速化肥", FBPrice: 10});
		// 服务端键形三个键无一命中：String 键保持 null（AS3 undefined 赋
		// String → null 同理——裸拷贝 Reflect.field 缺键为 null，同形）
		Assert.isNull(item._name);
		// importFromCache(null) 早退：已装载实例原值不动（:111-113）
		item.importObject(fertFast());
		item.importFromCache(null);
		Assert.equals(2, item._id);
		Assert.equals("高速化肥", item._name);
	}
}
