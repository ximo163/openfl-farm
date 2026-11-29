package mc.view.farm.land;

import openfl.display.MovieClip;

/**
 * mc.view.farm.land.House —— House.as 的签名面 stub（issue #91
 * write-tests 立，implement 充真身——窝棚外壳件 34 loc，显示片）。
 * 签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/House.as。
 */
@:keep
class House extends MovieClip {
	// House.as:12（space:Number = 3——栏位空间公共普通字段，原文初值 3）
	public var space:Float = 3;

	// House.as:16-22（ctor(param1:String)——挂 MOUSE_UP 监听；stub 期
	// 不掷——ctor 仅监听链）
	public function new(param1:String) {
		super();
	}

	// House.as:28-31（addAnimal——空体即原文（:29-30 函数体空）——充
	// 真身时同样无事可做，占位存档）
	public function addAnimal():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
