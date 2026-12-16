package com.qzone.qui.controls;

import com.qzone.qui.managers.EffectManager;
import com.qzone.qui.managers.PopUpManager;
import com.qzone.qui.skins.ComboBoxDefaultSkin;
import com.qzone.qui.styles.Style;
import com.qzone.qui.utils.EventUtil;
import com.qzone.utils.AlignUtil;
import com.qzone.utils.DisplayUtil;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import shim.As3;

/**
 * com.qzone.qui.controls.ComboBox —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/com/qzone/qui/controls/
 * ComboBox.as（333 行；行号注释指该文件），规格 spec/modules/quickshoot-
 * ui.json note 2（qui 本地副本——main3 宿主 qui 无 ComboBox/List，本
 * swf 自带副本随 swf 翻译）。下拉框控件：继承 Label，皮肤三态（默认/
 * 选中/箭头符号类表实例化）+ 弹出 List 走 PopUpManager 挂舞台，外部点
 * 击收拢。
 *
 * PORT-NOTE：`new this.defaultSkin()/selectedSkin()/arrowSkin()` 的 Class
 * 实例化 → Type.createInstance（ListItemRenderer 先例——字段持符号 shim
 * 类）；`param1.hasOwnProperty(labelField)`/`param1[labelField]` 的动态键
 * 访问 → As3.hasProp/Reflect.field（ListItemRenderer 先例）；`param1.
 * toString()` 的对象转串 → Std.string（String 条目主路径两等价；
 * [object Object] 形态差异见收尾 unverified）；`_added && setSize()` 短路
 * 调用 → 显式 if；`if(this._skin)/if(this._dropdwon)/if(this._data)` 对象
 * 真值 → null 判、`if(this._selectedIndex)`/`if(this._selectedItem)` →
 * As3.truthy（int/string 真假语义保持——0 与 "" 皆假）；`as
 * DisplayObjectContainer` → Std.isOfType 门；value setter 的
 * `param1 || ""` → As3.or。
 *
 * 原版怪癖照抄不修正：字段与方法名 _dropdwon/showDropdwon/hideDropdwon
 * 的 dropdwon 拼写（:19/:58/:182）；私有方法名 _CHANGE 大写开头
 * （:233）；onPress 给 MOUSE_UP 注册的是 onRollOver 而 onRelease 移除的
 * 是 onRelease（:133/:139——交叉错挂）；onStageMouseUp 摘监听用
 * MouseEvent.CLICK 而注册是 MOUSE_DOWN（:216/:227——摘除恒无效）；
 * setSize 不 super（:93-108——基类 Label 的尺寸逻辑被整段跳过）；
 * selectedItem/selectedIndex 的 getter 直读 _dropdwon 不判 null
 * （:242-245/:296-299——未展开过下拉时读必 NPE，原版崩溃语义保留）。
 */
@:keep
class ComboBox extends Label {
	// ComboBox.as:19（原版 dropdwon 拼写照抄）
	private var _dropdwon:List;

	// ComboBox.as:21
	private var _data:Array<Dynamic>;

	// ComboBox.as:23（AS3 Class → Class<Dynamic>）
	public var arrowSkin:Class<Dynamic>;

	// ComboBox.as:25（AS3 protected → Haxe private，子类可见）
	private var _arrowSkin:DisplayObject;

	// ComboBox.as:27（AS3 Object → Dynamic）
	private var _selectedItem:Dynamic;

	// ComboBox.as:29
	public var selectedSkin:Class<Dynamic>;

	// ComboBox.as:31
	private var _hasOpen:Bool;

	// ComboBox.as:33
	public var rowCount:Int = 8;

	// ComboBox.as:35（AS3 protected → Haxe private）
	private var _skin:DisplayObject;

	// ComboBox.as:37
	public var defaultSkin:Class<Dynamic>;

	// ComboBox.as:39
	public var labelField:String = "label";

	// ComboBox.as:41
	private var _selectedIndex:Int;

	// ComboBox.as:43
	private var _selected:Bool;

	// ComboBox.as:45-56
	public function new(param1:String = "请选择...") {
		super(param1);
		this.defaultSkin = ComboBoxDefaultSkin.skin;
		this.selectedSkin = ComboBoxDefaultSkin.selectedSkin;
		this.arrowSkin = ComboBoxDefaultSkin.arrowSkin;
		textDefaultFormat = Style.getComboBoxFormat();
		_height = 20;
		this.buttonMode = true;
		this.useHandCursor = false;
		this.mouseChildren = false;
	}

	// ComboBox.as:58-63
	private function hideDropdwon():Void {
		PopUpManager.removePopUp(this._dropdwon);
		this._hasOpen = false;
		this.onRollOut(null);
	}

	// ComboBox.as:65-77
	override private function setSkin():Void {
		if (this._selected) {
			this.setArrowSkin();
			this.setSelectedSkin();
		} else {
			this.setArrowSkin();
			this.setDefaultSkin();
		}
	}

	// ComboBox.as:79-85
	private function onRollOver(param1:Event):Void {
		this.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this._selected = true;
		this.setSkin();
		this.filters = cast Style.getRollOverFilter();
	}

	// ComboBox.as:87-91
	override private function init():Void {
		super.init();
		_textField.setTextFormat(textDefaultFormat);
	}

	// ComboBox.as:93-108（不 super——基类尺寸逻辑整段跳过，原版怪癖照抄）
	override private function setSize():Void {
		if (this._skin != null) {
			this._skin.width = _width;
			this._skin.height = _height;
		}
		if (this._arrowSkin != null) {
			this._arrowSkin.x = AlignUtil.right(_width, this._arrowSkin.width) - Style.comboBoxArrowPaddingH;
			this._arrowSkin.y = Math.round(AlignUtil.middle(_height, this._arrowSkin.height));
		}
		_textField.width = _width - Style.comboBoxArrowWidth;
		_textField.height = Math.max(18, _textField.textHeight);
		_textField.y = Math.round(_height - _textField.height) / 2;
	}

	// ComboBox.as:110-118
	public var selectedItem(get, set):Dynamic;

	private function set_selectedItem(param1:Dynamic):Dynamic {
		this._selectedItem = param1;
		if (this._dropdwon != null) {
			this._dropdwon.selectedItem = this._selectedItem;
		}
		this.updateValue(param1);
		return param1;
	}

	// ComboBox.as:120-129
	private function setDefaultSkin():Void {
		if (this._skin != null) {
			DisplayUtil.removeChild(this, this._skin);
		}
		this._skin = Type.createInstance(this.defaultSkin, []);
		this.addChildAt(this._skin, 0);
		if (this._added) {
			this.setSize();
		}
	}

	// ComboBox.as:131-135（交叉错挂原版怪癖：MOUSE_UP 注册的是 onRollOver）
	private function onPress(param1:Event):Void {
		this.addEventListener(MouseEvent.MOUSE_UP, this.onRollOver);
		this.filters = cast Style.getHitFilter();
	}

	// ComboBox.as:137-141（移除的是 onRelease——与 :133 的注册交叉错挂照抄）
	private function onRelease(param1:Event):Void {
		this.removeEventListener(MouseEvent.MOUSE_UP, this.onRelease);
		this.filters = cast Style.getRollOverFilter();
	}

	// ComboBox.as:143-153
	private function updateValue(param1:Dynamic):Void {
		if (As3.hasProp(param1, this.labelField)) {
			text = Reflect.field(param1, this.labelField);
		} else {
			text = Std.string(param1);
		}
	}

	// ComboBox.as:155-164
	private function onRollOut(param1:Event):Void {
		this.removeEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		if (!this._hasOpen) {
			this._selected = false;
			this.setSkin();
			this.filters = cast Style.getRollOutFilter();
		}
	}

	// ComboBox.as:166-175
	private function setSelectedSkin():Void {
		if (this._skin != null) {
			DisplayUtil.removeChild(this, this._skin);
		}
		this._skin = Type.createInstance(this.selectedSkin, []);
		this.addChildAt(this._skin, 0);
		if (this._added) {
			this.setSize();
		}
	}

	// ComboBox.as:177-180（get）
	private function get_dataProvider():Array<Dynamic> {
		return this._data;
	}

	// ComboBox.as:182-219。下拉弹出：rowCount 钳幅、selectedIndex truthy 门
	// （0/-1 的 AS3 真假差照抄——见类头）、舞台外击收拢注册
	private function showDropdwon():Void {
		var _loc1_:DisplayObjectContainer = null;
		var _loc3_:Int = 0;
		if (this._dropdwon == null) {
			this._dropdwon = new List();
			this._dropdwon.labelField = this.labelField;
			this._dropdwon.width = _width;
			_loc3_ = this.rowCount;
			if (this._data != null) {
				_loc3_ = Std.int(Math.min(this._data.length, this.rowCount));
			}
			this._dropdwon.height = this._dropdwon.rowHeight * _loc3_ + this._dropdwon.borderSizeV * 2 + this._dropdwon.paddingV * 2;
			this._dropdwon.dataProvider = this._data;
			if (As3.truthy(this._selectedIndex)) {
				this._dropdwon.selectedIndex = this._selectedIndex;
				this.updateValue(this._data[this._selectedIndex]);
			} else if (As3.truthy(this._selectedItem)) {
				this._dropdwon.selectedItem = this._selectedItem;
				this.updateValue(this._dropdwon.selectedItem);
			}
			this._dropdwon.effect = EffectManager.comboBaseEffect;
			this._dropdwon.addEventListener(Event.CHANGE, this._CHANGE);
			this._dropdwon.addEventListener(MouseEvent.MOUSE_DOWN, EventUtil.stopImmediatePropagation);
		}
		_loc1_ = Std.isOfType(this.stage, DisplayObjectContainer) ? cast(this.stage, DisplayObjectContainer) : null;
		var _loc2_:Point = this.parent.localToGlobal(new Point(this.x, this.y + this.height - 1));
		this._dropdwon.x = _loc2_.x;
		this._dropdwon.y = _loc2_.y;
		this.stage.addEventListener(MouseEvent.MOUSE_DOWN, this.onStageMouseUp);
		PopUpManager.addPopUp(this._dropdwon, false, false, _loc1_);
		this._hasOpen = true;
	}

	// ComboBox.as:221-231（注册 MOUSE_DOWN 摘除 CLICK 的原版缺陷照抄——
	// 摘除恒无效，监听随舞台驻留）
	private function onStageMouseUp(param1:Event):Void {
		if (param1.target != this && param1.target != this._dropdwon) {
			if (this.stage != null) {
				this.stage.removeEventListener(MouseEvent.CLICK, this.onStageMouseUp);
			}
			this.hideDropdwon();
		}
	}

	// ComboBox.as:233-240（私有方法名 _CHANGE 大写开头照抄；currentTarget
	// 动态读 selectedItem/labelField → cast List 后真属性通道）
	private function _CHANGE(param1:Event):Void {
		var _loc2_:Dynamic = cast(param1.currentTarget, List).selectedItem;
		var _loc3_:String = cast(param1.currentTarget, List).labelField;
		this.value = As3.hasProp(_loc2_, _loc3_) ? Reflect.field(_loc2_, _loc3_) : Std.string(_loc2_);
		this.hideDropdwon();
		dispatchEvent(param1);
	}

	// ComboBox.as:242-245（get——未展开过下拉读必 NPE，原版崩溃语义照抄）
	private function get_selectedItem():Dynamic {
		return this._dropdwon.selectedItem;
	}

	// ComboBox.as:247-251（set）
	public var value(get, set):String;

	private function set_value(param1:String):String {
		_text = As3.or(param1, "");
		this._textField.text = _text;
		return param1;
	}

	// ComboBox.as:253-260
	private function setArrowSkin():Void {
		if (this._arrowSkin == null) {
			this._arrowSkin = Type.createInstance(this.arrowSkin, []);
			this.addChild(this._arrowSkin);
		}
	}

	// ComboBox.as:262-272
	private function onClick(param1:Event):Void {
		if (this._hasOpen) {
			this.hideDropdwon();
		} else {
			this.showDropdwon();
		}
	}

	// ComboBox.as:274-282（set）
	public var selectedIndex(get, set):Int;

	private function set_selectedIndex(param1:Int):Int {
		this._selectedIndex = param1;
		if (this._dropdwon != null) {
			this._dropdwon.selectedIndex = this._selectedIndex;
		}
		this.updateValue(this._data[this._selectedIndex]);
		return param1;
	}

	// ComboBox.as:284-287（get）
	private function get_value():String {
		return _text;
	}

	// ComboBox.as:289-294
	private function removeEvent():Void {
		this.removeEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.removeEventListener(MouseEvent.MOUSE_DOWN, this.onPress);
		this.removeEventListener(MouseEvent.CLICK, this.onClick);
	}

	// ComboBox.as:296-299（get——同 selectedItem 的 NPE 语义照抄）
	private function get_selectedIndex():Int {
		return this._dropdwon.selectedIndex;
	}

	// ComboBox.as:301-306
	private function addEvent():Void {
		this.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.addEventListener(MouseEvent.MOUSE_DOWN, this.onPress);
		this.addEventListener(MouseEvent.CLICK, this.onClick);
	}

	// ComboBox.as:308-311（set——与 :177-180 的 get 合成一对）
	public var dataProvider(get, set):Array<Dynamic>;

	private function set_dataProvider(param1:Array<Dynamic>):Array<Dynamic> {
		this._data = param1;
		return param1;
	}

	// ComboBox.as:313-329
	override private function setEnabled():Void {
		if (false == _enabled) {
			this.removeEvent();
			_textField.setTextFormat(Style.getDisabledFormat());
			this.filters = cast Style.getDisableFilter();
		} else {
			this.addEvent();
			_textField.setTextFormat(Style.getButtonFormat());
			this.filters = cast Style.getRollOutFilter();
		}
		this.mouseEnabled = _enabled;
		this.tabEnabled = _enabled;
	}
}
