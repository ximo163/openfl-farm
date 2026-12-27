package wild.com.comm;

import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.URLRequest;
import openfl.system.LoaderContext;
import shim.As3;
import shim.LocalSwfLoader;

/**
 * wild.com.comm.CropLoader —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/comm/
 * CropLoader.as（132 行），规格 spec/modules/wild-shell-ui.json「素材批量
 * 加载器（url 队列逐个 Loader.load，material 模式收 ApplicationDomain）」。
 *
 * 本地化映射（CLAUDE.md：只写在加载器类里）——`new Loader()` 一处换成
 * `new shim.LocalSwfLoader()`（FarmApplication.hx:537-545 先例）：URL 能
 * 对上 module 库的走 Assets.loadLibrary；缺库（WildScene_v_25/ToolScene
 * _v_24 是牧场批资产、本范围外不入库）经 promise.onError 在
 * contentLoaderInfo 上派 IOErrorEvent.IO_ERROR——落到本类 onIOError 原文
 * 监听上，「记 error + 继续下一项」原文语义逐字闭环，不炸不吞。load 其余
 * 调用形态（`loader.load(req, lc)`）保持原文。
 * PORT-NOTE(非 material 键)：onComp 的 else 分支以 LoaderInfo **对象**为
 * 键写 Object——AS3 Object 键隐式 toString 成 "[object LoaderInfo]"，本
 * 消费面（ModuleLoader.compFn for-each 只遍历值）从不读键，落
 * Std.string 通道记 PORT-NOTE（本壳唯一调用方恒 material=true，该分支
 * 是原文死形态照录）。
 * PORT-NOTE(Object 键写)：url 键写经 Reflect 通道（Dynamic 字符串键下标
 * cpp 险点分流，CLAUDE.md）。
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

	// CropLoader.as:28-31（ctor 原文全文）
	public function new() {
		super();
	}

	// CropLoader.as:33-37（IO 错误记 "error" 进队列项 + 继续下一项，原文
	// 全文——本地化后缺库经 LocalSwfLoader 的 onError 派发到同一监听，类头）
	private function onIOError(param1:IOErrorEvent):Void {
		Reflect.setField(this._contents, this._loader.contentLoaderInfo.url, "error");
		this.loadNext();
	}

	// CropLoader.as:39-41（原文空体照录）
	private function onHttpStatus(param1:HTTPStatusEvent):Void {}

	// CropLoader.as:43-61
	public function load(param1:Array<Dynamic> = null, param2:Bool = false):Void {
		if (param1 == null) {
			throw new Error("需要设置urlArray或urls参数");
		}
		this._contents = {};
		this._urlArray = param1;
		this._material = param2;
		if (this._loader == null) {
			this._loader = new LocalSwfLoader();
			this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onComp);
			this._loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.onIOError);
			this._loader.contentLoaderInfo.addEventListener(HTTPStatusEvent.HTTP_STATUS, this.onHttpStatus);
			this._loader.contentLoaderInfo.addEventListener(ProgressEvent.PROGRESS, this.onProgress);
		}
		As3.setTimeout(this.loadNext, 50);
	}

	// CropLoader.as:63-78（先派 COMPLETE 再拆监听、close() try 吞、loader
	// 置 null——原文顺序逐字）
	private function comp():Void {
		dispatchEvent(new Event(Event.COMPLETE));
		this._loader.contentLoaderInfo.removeEventListener(Event.COMPLETE, this.onComp);
		this._loader.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, this.onIOError);
		this._loader.contentLoaderInfo.removeEventListener(HTTPStatusEvent.HTTP_STATUS, this.onHttpStatus);
		this._loader.contentLoaderInfo.removeEventListener(ProgressEvent.PROGRESS, this.onProgress);
		try {
			this._loader.close();
		} catch (e:Error) {}
		this._loader = null;
	}

	// CropLoader.as:81-88
	public var urlArray(get, set):Array<Dynamic>;

	private function get_urlArray():Array<Dynamic> {
		return this._urlArray;
	}

	private function set_urlArray(param1:Array<Dynamic>):Array<Dynamic> {
		this._urlArray = param1;
		return param1;
	}

	// CropLoader.as:90-102（material 两分支键型不对称原文 quirk 照录，
	// 类头 PORT-NOTE）
	private function onComp(param1:Event):Void {
		if (this._material) {
			Reflect.setField(this._contents, this._loader.contentLoaderInfo.url, param1.currentTarget.applicationDomain);
		} else {
			Reflect.setField(this._contents, Std.string(this._loader.contentLoaderInfo), this._loader.contentLoaderInfo.content);
		}
		dispatchEvent(new Event(CropLoader.ITEM_COMPLETE));
		this.loadNext();
	}

	// CropLoader.as:104-119（`_loc1_` shift 出的空串/null 跳过加载——
	// 原文 if(_loc1_) 真值门：空串 falsy 即跳，且**不递归** loadNext
	// （队列项被消费后无加载、无 comp——原文死态 quirk 照录）；urlArray
	// 空才 comp）
	private function loadNext():Void {
		var _loc1_:String = null;
		if (this._urlArray.length > 0) {
			_loc1_ = this._urlArray.shift();
			if (_loc1_ != null && _loc1_ != "") {
				this._loader.load(new URLRequest(_loc1_), this.lc);
			}
		} else {
			this.comp();
		}
	}

	// CropLoader.as:116-119
	public var contents(get, never):Dynamic;

	private function get_contents():Dynamic {
		return this._contents;
	}

	// CropLoader.as:126-128（原文空体照录）
	private function onProgress(param1:ProgressEvent):Void {}
}
