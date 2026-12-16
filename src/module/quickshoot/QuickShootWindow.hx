package module.quickshoot;

import common.view.window.BaseWindow;
import interfaces.IMsgCenter;
import openfl.display.DisplayObject;
import openfl.errors.Error;

/**
 * module.quickshoot.QuickShootWindow —— write-tests stub（issue #246）。
 * 真身 1:1 出自 legacy/decompiled/quickshoot_v_0/scripts/module/quickshoot/
 * QuickShootWindow.as（252 行），规格 spec/modules/quickshoot-ui.json
 * （quickshoot 族类条目）。
 *
 * 本阶段只补 QuickShootController 测试面引用的成员签名：构造器与函数体
 * 一律 throw（真身随 implement 整类交付；本类是显示层，自身不进单测——
 * 测试用子类替身喂控制器）。未随行的成员：_rb 族/_ui/confirmButton
 * 等私有显示件与 onTextChanged/setRaidoStyle/getText 族 Format/onCancel/
 * onOK/setSize/close/init 族（QuickShootWindow.as:107-249）——测试面不触。
 */
@:keep
class QuickShootWindow extends BaseWindow {
	// QuickShootWindow.as:28
	public static final UPLOADING:Int = 1;

	// QuickShootWindow.as:30
	public static final SUCCESS:Int = 2;

	// QuickShootWindow.as:32
	public static final ERROR:Int = 3;

	// QuickShootWindow.as:36
	public var currentStatus:Int;

	// QuickShootWindow.as:42（AS3 Function → Dynamic）
	public var confirmFn:Dynamic;

	// QuickShootWindow.as:48-103（write-tests stub：ctor 形状，throw）
	public function new(param1:IMsgCenter) {
		super(param1);
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:120-123（write-tests stub：真身随 implement）
	public var picDesc(get, never):String;

	private function get_picDesc():String {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:129-132（write-tests stub：真身随 implement）
	public var picName(get, never):String;

	private function get_picName():String {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:143-146（write-tests stub：真身随 implement）
	public var preview(get, never):DisplayObject;

	private function get_preview():DisplayObject {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:147-150（write-tests stub：真身随 implement）
	public var smallResolution(get, never):Bool;

	private function get_smallResolution():Bool {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:169-179（write-tests stub：真身随 implement）
	public function addBitmap(param1:DisplayObject):Void {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:181-209（write-tests stub：真身随 implement）
	public function setStatus(param1:Int):Void {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:247-250（write-tests stub：真身随 implement）
	public function setTxtInfo(param1:String):Void {
		throw new Error("not implemented");
	}
}
