package common.view.window;

import common.view.MaterialProxy;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.text.TextField;

/**
 * common.view.window.GiftItem —— 新手礼包条目瓦件签名面 stub（issue #124
 * write-tests）。真身待译：legacy/decompiled/main3_v_221/scripts/common/
 * view/window/GiftItem.as（95 行，extends Sprite，ctor param1:Boolean、
 * get/set data(Object)、私有成员 _label/_materialProxy/_data）。
 * GiftItemTest 对本 stub 全红，implement 原地填充。
 * @:keep：窗体真身（GiftWindow，后续 issue）接入前 GiftItem 暂无引用，
 * -dce full 下保持类不裁剪（MaterialProxy.hx 先例）。
 */
@:keep
class GiftItem extends Sprite {
	// GiftItem.as:15
	private var _label:TextField;

	// GiftItem.as:17
	private var _materialProxy:MaterialProxy;

	// GiftItem.as:19
	private var _data:Dynamic;

	// GiftItem.as:21-46（ctor(param1:Boolean)）
	public function new(param1:Bool) {
		super();
		throw new Error("not implemented");
	}

	// GiftItem.as:48-57（get/set data() : Object）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		throw new Error("not implemented");
	}

	private function set_data(param1:Dynamic):Dynamic {
		throw new Error("not implemented");
	}
}
