package mc.view.farm;

import com.minutes.ui.control.LipiButton;
import mc.view.common.BaseWindow;
import openfl.display.Bitmap;
import openfl.display.Loader;
import openfl.events.MouseEvent;
import openfl.text.TextField;

/**
 * mc.view.farm.UpgradeWindow —— UpgradeWindow.as 的签名面 stub（原类
 * 237 loc，牧场「场景」片充真身——spec/modules/pasture.json 场景子系
 * 统条目，issue #92 write-tests 立）。8 级以下窝棚扩建窗：
 * confirmButtonClick 的 WControl.close + confirmFn() 无参直通、
 * setData 的 text/error/pic 填充（pic 恒 .jpg、arrow up_jiantou 于
 * x125 y195）。成员签名逐字取自反编译原文，方法体随场景片充真身。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/UpgradeWindow.as。
 */
@:keep
class UpgradeWindow extends BaseWindow {
	// UpgradeWindow.as:27-43
	private var _upPic1:Loader;
	private var _upPic3:Bitmap;
	private var _upPic2:Loader;
	private var confirmButton:LipiButton;
	private var errorText:TextField;
	private var _confirmFn:Dynamic;
	private var _confirmEnable:Bool = true;
	private var alertText:TextField;
	private var alertText2:TextField;

	// UpgradeWindow.as:45-52
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:54-61
	public var confirmEnable(get, set):Bool;

	private function set_confirmEnable(param1:Bool):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:63-147
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:149-153
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:155-162（confirmButtonClick——WControl.close +
	// confirmFn() 无参）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:164-167
	public var confirmFn(get, set):Dynamic;

	private function set_confirmFn(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:169-172
	private function cancelButtonClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:174-178
	private function get_confirmEnable():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:180-183
	private function get_confirmFn():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:185-233（setData——text/error/pic 填充，pic 恒
	// .jpg）
	private function setData():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// UpgradeWindow.as:235-237
	override public function keyEnter():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
