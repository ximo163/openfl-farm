package common.view.window;

import common.Consts;
import common.GetCropID;
import common.view.MaterialProxy;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * common.view.window.GiftItem —— 新手礼包/免费礼物的条目瓦件 1:1 移植（issue
 * #124）。出处：legacy/decompiled/main3_v_221/scripts/common/view/window/
 * GiftItem.as（95 行，ctor :21-46、get/set data :48-57、update :59-91）。
 * 消费点：GiftWindow 窗体真身（后续 issue）经 WindowLabelMaker 逐条
 * `new GiftItem(...)` 铺条目；在本仓库之前无引用，@:keep 保类不被 -dce
 * full 裁剪（MaterialProxy.hx 先例）。
 *
 * 语言差异：JSON 数字面的 eType/eParam/eNum 落 Int，原版靠 AS3 隐式强转
 * 进 String/Int 形参、靠 `==` 数字↔串互比判 ITEM_TYPE_* 常量——Haxe 显式
 * 等价：setContent/getNameByIDType 的 String 形参用 Std.string、Int 形参
 * 用 As3.intOf、`==` 字面量比较用 As3.eqString（MyBagModel/ShopModel 先例）。
 * 标签拼接 `"×" + data["eNum"]` 依赖 Haxe 的 Dynamic 拼接强转，与 AS3
 * String + Number 同义。
 */
@:keep
class GiftItem extends Sprite {
	// GiftItem.as:15
	private var _label:TextField;

	// GiftItem.as:17
	private var _materialProxy:MaterialProxy;

	// GiftItem.as:19
	private var _data:Dynamic;

	// GiftItem.as:21-46（ctor(param1:Boolean)；视觉参数逐字照抄）
	public function new(param1:Bool) {
		super();
		this._label = new TextField();
		this._label.defaultTextFormat = new TextFormat("SimSun", 20, 16737792, true, null, null, null, null, TextFormatAlign.CENTER);
		this._label.embedFonts = false;
		this._label.selectable = false;
		if (param1 == true) {
			this._label.x = 0;
			this._label.y = 115;
			this._label.width = 120;
			this._label.height = 30;
		} else {
			this._label.x = -15;
			this._label.y = 65;
			this._label.autoSize = TextFieldAutoSize.CENTER;
			this._label.height = 30;
		}
		addChild(this._label);
		this._materialProxy = new MaterialProxy(param1 ? MaterialProxy.BIG : MaterialProxy.SMALL);
		addChild(this._materialProxy);
		this._materialProxy.y = -3;
	}

	// GiftItem.as:48-57（get/set data() : Object）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}

	private function set_data(param1:Dynamic):Dynamic {
		this._data = param1;
		this.update();
		return this._data;
	}

	// GiftItem.as:59-91（update()：eType 支 / type·id·num 支同形标签装配；
	// WEAPON 缩放门只读 data["eType"]——type 支缺 eType 键时原版
	// undefined == "10" 为假，eqString(null,…) 同义）
	private function update():Void {
		var _loc1_:String = "";
		if (As3.hasProp(this.data, "eType")) {
			if (this._materialProxy != null) {
				this._materialProxy.setContent(Std.string(Reflect.field(this.data, "eType")), As3.intOf(Reflect.field(this.data, "eParam")));
			}
			_loc1_ = GetCropID.getNameByIDType(Std.string(Reflect.field(this.data, "eType")), Std.string(Reflect.field(this.data, "eParam")));
			if (this._label != null) {
				this._label.text = _loc1_ + "×" + (As3.eqString(Reflect.field(this.data, "eType"), Consts.ITEM_TYPE_DECORATE) ? "1" : Reflect.field(this.data, "eNum"));
			}
		} else {
			if (this._materialProxy != null) {
				this._materialProxy.setContent(Std.string(Reflect.field(this.data, "type")), As3.intOf(Reflect.field(this.data, "id")));
			}
			_loc1_ = GetCropID.getNameByIDType(Std.string(Reflect.field(this.data, "type")), Std.string(Reflect.field(this.data, "id")));
			if (this._label != null) {
				this._label.text = _loc1_ + "×" + (As3.eqString(Reflect.field(this.data, "type"), Consts.ITEM_TYPE_DECORATE) ? "1" : Reflect.field(this.data, "num"));
			}
		}
		if (this._materialProxy != null && As3.eqString(Reflect.field(this.data, "eType"), Consts.ITEM_TYPE_WEAPON)) {
			this._materialProxy.scaleX = 0.85;
			this._materialProxy.scaleY = 0.85;
		}
	}
}
