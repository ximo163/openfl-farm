package mc.view.farm.land;

import common.MaterialLib;
import openfl.display.MovieClip;
import openfl.events.MouseEvent;

/**
 * mc.view.farm.land.House —— House.as 逐句对应（issue #91 implement
 * 充真身）。窝棚外壳件 34 loc：ctor 挂 MOUSE_UP 空监听 + House 素材
 * addChild；onMouseUp/addAnimal 原文函数体即空。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/House.as。
 *
 * PORT-NOTE(param1 未用)：ctor 形参 param1:String 原文收下但函数体内
 * 从不引用（"small" 调用点 Pasturelands.as:94 照传），逐字保留签名。
 */
@:keep
class House extends MovieClip {
	// House.as:10（backing——lib 私有字段原文声明即初始化）
	private var lib:MaterialLib = MaterialLib.getInstance();

	// House.as:12（space:Number = 3——栏位空间公共普通字段，原文初值 3）
	public var space:Float = 3;

	// House.as:14（backing——_houseMc 私有字段）
	private var _houseMc:MovieClip;

	// House.as:16-22（ctor——MOUSE_UP 监听 + House 素材挂身）
	public function new(param1:String) {
		super();
		addEventListener(MouseEvent.MOUSE_UP, this.onMouseUp);
		this._houseMc = cast this.lib.getMaterial("House");
		addChild(this._houseMc);
	}

	// House.as:24-27（onMouseUp——原文函数体即空，照抄）
	private function onMouseUp(param1:MouseEvent):Void {}

	// House.as:28-31（addAnimal——原文函数体即空，照抄）
	public function addAnimal():Void {}
}
