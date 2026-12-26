package entities;

import common.misc.Utils;
import shim.As3;

// entities.Item —— Item.as 逐句对应（issue #322 补全：构造器/importObject/
// importFromCache 不再是 #7 留下的空壳——ItemsDataParser 反射构造的商店道具
// 数据曾被整体丢弃，商店「道具」页全「加载中」+ 价格全「免费」）。
// AS3 final 照写（AdItem 先例）。
//
// PORT-NOTE（松等数值化）：Item.as:78 的 `param1["saleOut"] == 1` 是 AS3
// 松等（true/1/"1" 皆真，false/缺位/0/NaN 皆假）→ As3.floatOf == 1
//（DecorateController 先例）；读 saleOut 不读 shortage（issue #322 点名）。
// :79 的 Boolean(param1["isQd"]) → As3.truthy。
// int 字段赋值走 Std.int（DecorateItem 先例；getIntAttribute 的解析失败 NaN
// 在 AS3 赋 int 时强转 0、Std.int(NaN) 目标相关不定——服务端行键齐备，
// 正常路径不触发）。
@:keep
@:final
class Item {
	// Item.as:48-56
	public function new(param1:Dynamic = null) {
		_saleOut = false;
		_isQDDog = false;
		_renew = false;
		_buy_1 = _buy_6 = _buy_12 = _Ybuy_1 = _Ybuy_6 = _Ybuy_12 = 0;
		importObject(param1);
	}

	// Item.as:58-107
	public function importObject(param1:Dynamic):Void {
		if (param1 == null) {
			return;
		}
		_id = Std.int(Utils.getIntAttribute(param1, "tId"));
		_name = Utils.getStrAttribute(param1, "tName");
		_type = Std.int(Utils.getIntAttribute(param1, "type"));
		_fb = Std.int(Utils.getIntAttribute(param1, "FBPrice"));
		_yfb = Std.int(Utils.getIntAttribute(param1, "YFBPrice"));
		_price = Std.int(Utils.getIntAttribute(param1, "price"));
		_desc = Utils.getStrAttribute(param1, "depict");
		_effect = Utils.getStrAttribute(param1, "effect");
		_timeLimit = Std.int(Utils.getIntAttribute(param1, "timeLimit"));
		_vip = Std.int(Utils.getIntAttribute(param1, "is_vip"));
		if (Reflect.field(param1, "saleOut") != null) {
			_saleOut = As3.truthy(Reflect.field(param1, "saleOut"));
		}
		_shortage = As3.floatOf(Reflect.field(param1, "saleOut")) == 1;
		if (Reflect.field(param1, "isQd") != null) {
			_isQDDog = As3.truthy(Reflect.field(param1, "isQd"));
		}
		if (Reflect.field(param1, "buy_1") != null) {
			_buy_1 = Std.int(Utils.getIntAttribute(param1, "buy_1"));
		}
		if (Reflect.field(param1, "buy_6") != null) {
			_buy_6 = Std.int(Utils.getIntAttribute(param1, "buy_6"));
		}
		if (Reflect.field(param1, "buy_12") != null) {
			_buy_12 = Std.int(Utils.getIntAttribute(param1, "buy_12"));
		}
		if (Reflect.field(param1, "Ybuy_1") != null) {
			_Ybuy_1 = Std.int(Utils.getIntAttribute(param1, "Ybuy_1"));
		}
		if (Reflect.field(param1, "Ybuy_6") != null) {
			_Ybuy_6 = Std.int(Utils.getIntAttribute(param1, "Ybuy_6"));
		}
		if (Reflect.field(param1, "Ybuy_12") != null) {
			_Ybuy_12 = Std.int(Utils.getIntAttribute(param1, "Ybuy_12"));
		}
	}

	// Item.as:109-127
	public function importFromCache(param1:Dynamic):Void {
		if (param1 == null) {
			return;
		}
		// 缓存写入方存的就是下划线键（AdItem 同款双通道）——cpp 的 null-Int
		// 红线规避走 As3.intOf（undefined/null → 0，与 AS3 int 强转同值）
		_id = As3.intOf(param1._id);
		_name = param1._name;
		_type = As3.intOf(param1._type);
		_fb = As3.intOf(param1._fb);
		_yfb = As3.intOf(param1._yfb);
		_price = As3.intOf(param1._price);
		_desc = param1._desc;
		_effect = param1._effect;
		_timeLimit = As3.intOf(param1._timeLimit);
		_saleOut = As3.truthy(param1._saleOut);
		_shortage = As3.truthy(param1._shortage);
		_vip = As3.intOf(param1._vip);
	}

	// ---- 字段声明照抄 Item.as（行号逐键对应）。AS3 int/Boolean 类型初始化
	// 0/false → 显式初始化（eval 上 Haxe Int/Bool 未初始化是 null；
	// DogFoodWindow.hx:60 与 UIController.hx:323 的 new Item(null) 依赖
	// 这套默认值——issue #322【要做什么】1「行为不变」）。String/* 未初始化
	// 恒 null，Haxe 同形，不写初始化器 ----
	// Item.as:8（构造器 :52 置 false）
	public var _isQDDog:Bool = false;
	// Item.as:10（构造器 :51 置 false）
	public var _saleOut:Bool = false;
	// Item.as:12
	public var _price:Int = 0;
	// Item.as:14/:54（构造器清零）
	public var _Ybuy_12:Int = 0;
	// Item.as:16（构造器 :53 置 false）
	public var _renew:Bool = false;
	// Item.as:18
	public var _type:Int = 0;
	// Item.as:20
	public var _vip:Int = 0;
	// Item.as:22（AS3 Boolean 类型默认 false）
	public var _shortage:Bool = false;
	// Item.as:24/:54
	public var _Ybuy_6:Int = 0;
	// Item.as:26/:54
	public var _buy_12:Int = 0;
	// Item.as:28
	public var _name:String;
	// Item.as:30/:54
	public var _Ybuy_1:Int = 0;
	// Item.as:32
	public var _timeLimit:Int = 0;
	// Item.as:34
	public var _desc:String;
	// Item.as:36
	public var _fb:Int = 0;
	// Item.as:38（AS3 `*` → Dynamic）
	public var _effect:Dynamic;
	// Item.as:40/:54
	public var _buy_1:Int = 0;
	// Item.as:42
	public var _id:Int = 0;
	// Item.as:44
	public var _yfb:Int = 0;
	// Item.as:46/:54
	public var _buy_6:Int = 0;
}
