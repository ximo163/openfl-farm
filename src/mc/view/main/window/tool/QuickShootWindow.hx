package mc.view.main.window.tool;

import mc.view.common.BaseWindow;
import openfl.errors.Error;

/**
 * mc.view.main.window.tool.QuickShootWindow —— QuickShootWindow.as 的签名面
 * stub（拍照确认窗真身待译——非 issue #88 范围；#88 命令层
 * ToolCommand.quickShoot/_confirmQuickShoot/_SaveQuick 触碰其状态机与
 * 文案面）。只保命令层触碰的成员；签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/tool/
 * QuickShootWindow.as。
 */
@:keep
class QuickShootWindow extends BaseWindow {
	// QuickShootWindow.as:28-32（状态常量——真值非 stub）
	public static final UPLOADING:Int = 1;

	public static final SUCCESS:Int = 2;

	public static final ERROR:Int = 3;

	// QuickShootWindow.as:38
	public var currentStatus:Int = 0;

	// QuickShootWindow.as:48（confirmFn:Function——#88 quickShoot 赋
	// _confirmQuickShoot）
	public var confirmFn:Dynamic;

	public function new() {
		super();
	}

	// QuickShootWindow.as:218（setStatus(param1:int)）
	public function setStatus(param1:Int):Void {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:250/:265（picName/picDesc getter）
	public var picName(get, never):String;

	private function get_picName():String {
		throw new Error("not implemented");
	}

	public var picDesc(get, never):String;

	private function get_picDesc():String {
		throw new Error("not implemented");
	}

	// QuickShootWindow.as:270（setTxtInfo(param1:String)）
	public function setTxtInfo(param1:String):Void {
		throw new Error("not implemented");
	}
}
