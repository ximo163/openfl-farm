package com.qzone.qui.controls;

import com.qzone.qui.controls.listClasses.ListBase;
import com.qzone.qui.controls.listClasses.ListItemRenderer;
import com.qzone.qui.controls.scrollClasses.ScrollPolicy;
import com.qzone.qui.skins.ListDefaultSkin;
import com.qzone.qui.styles.Style;
import com.qzone.utils.DisplayUtil;
import openfl.display.DisplayObject;

/**
 * com.qzone.qui.controls.List —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/com/qzone/qui/controls/List.as
 * （64 行；行号注释指该文件），规格 spec/modules/quickshoot-ui.json note 2
 * （qui 本地副本——main3 宿主 qui 无 ComboBox/List，本 swf 自带副本随
 * swf 翻译；基类 ListBase/ListItemRenderer/ListDefaultSkin 与 warehouse
 * 副本字节一致，沿用 #36 既有翻译不重复建文件）。纵向列表：ComboBox 的
 * 下拉件（new List() 弹出），ListBase 定竖排瓦片 + 默认皮肤，横向滚动
 * 策略锁死 OFF。
 *
 * PORT-NOTE：`new this.defaultSkin()` 的 Class 实例化 → Type.createInstance
 * （HList 先例——字段持符号 shim 类）；`_added && this.setSize()` 短路调用
 * → 显式 if；`if(this._skin)` 对象真值 → null 判。effect 字段原版是
 * Object 占位（EffectManager.comboBaseEffect 恒 null——休眠链路从未真
 * 弹过效果），照译 Dynamic 无消费。
 */
@:keep
class List extends ListBase {
	// List.as:14（AS3 Object → Dynamic；从未被读取的占位字段照译）
	public var effect:Dynamic;

	// List.as:16（AS3 protected → Haxe private，子类可见）
	private var _skin:DisplayObject;

	// List.as:18
	public var defaultSkin:Class<Dynamic>;

	// List.as:20-32
	public function new(param1:Float = 100, param2:Float = 100) {
		super();
		paddingV = Style.listPaddingV;
		paddingH = Style.listPaddingH;
		borderSizeV = Style.listBorderSizeV;
		borderSizeH = Style.listBorderSizeH;
		_width = param1;
		_height = param2;
		_hScrollPolicy = ScrollPolicy.OFF;
		this.defaultSkin = ListDefaultSkin.skin;
		itemRenderer = ListItemRenderer;
	}

	// List.as:34-37
	override private function init():Void {
		super.init();
	}

	// List.as:39-50
	override private function setSize():Void {
		if (_added) {
			super.setSize();
			if (this._skin != null) {
				this._skin.width = _width;
				this._skin.height = _height;
			}
		}
	}

	// List.as:52-61（无 defaultSkin null 门——原版恒直建照抄，与 HList
	// 译本的门卫差异来自源文件本身）
	override private function setSkin():Void {
		if (this._skin != null) {
			DisplayUtil.removeChild(this, this._skin);
		}
		this._skin = Type.createInstance(this.defaultSkin, []);
		this.addChildAt(this._skin, 0);
		if (_added) {
			this.setSize();
		}
	}
}
