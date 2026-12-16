package wild.com.comm;

import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.system.LoaderContext;

/**
 * wild.com.comm.CropLoader —— write-tests stub（issue #247）。
 * 真身 1:1 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/comm/
 * CropLoader.as（132 行），规格 spec/modules/wild-shell-ui.json「素材批量
 * 加载器（url 队列逐个 Loader.load，material 模式收 ApplicationDomain）」。
 * 网络耦合（Loader.load 远程 swf）——不进单测，签名面全员 throw-stub；
 * 本地化映射（原版「Loader.load 无监听、失败无声」对缺库等价静默失败）
 * 归 implement 按 CLAUDE.md 只写在本加载器类内。
 */
@:native("wild.com.comm.CropLoader")
@:keep
class CropLoader extends EventDispatcher {
	// CropLoader.as:16
	public static final ITEM_COMPLETE:String = "item_complete";

	// CropLoader.as:18-26（字段声明面照录）
	private var _contents:Dynamic;
	private var _loader:openfl.display.Loader;
	private var _material:Bool;
	private var _urlArray:Array<Dynamic>;

	public var lc:LoaderContext;

	// CropLoader.as:28-31（write-tests stub：真身随 implement）
	public function new() {
		super();
	}

	// CropLoader.as:33-128（签名面全员 throw-stub，真身随 implement）
	private function onIOError(param1:IOErrorEvent):Void {
		throw new Error("not implemented");
	}

	private function onHttpStatus(param1:HTTPStatusEvent):Void {
		throw new Error("not implemented");
	}

	// CropLoader.as:43-61
	public function load(param1:Array<Dynamic> = null, param2:Bool = false):Void {
		throw new Error("not implemented");
	}

	private function comp():Void {
		throw new Error("not implemented");
	}

	public var urlArray(get, set):Array<Dynamic>;

	private function get_urlArray():Array<Dynamic> {
		throw new Error("not implemented");
	}

	private function set_urlArray(param1:Array<Dynamic>):Array<Dynamic> {
		throw new Error("not implemented");
	}

	private function onComp(param1:Event):Void {
		throw new Error("not implemented");
	}

	private function loadNext():Void {
		throw new Error("not implemented");
	}

	public var contents(get, never):Dynamic;

	private function get_contents():Dynamic {
		throw new Error("not implemented");
	}

	private function onProgress(param1:ProgressEvent):Void {
		throw new Error("not implemented");
	}
}
