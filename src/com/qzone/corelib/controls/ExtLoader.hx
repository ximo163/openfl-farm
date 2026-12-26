package com.qzone.corelib.controls;

import com.qzone.utils.ImageSizeUtil;
import openfl.display.Bitmap;
import openfl.display.Loader;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.LoaderContext;
import openfl.system.SecurityDomain;
import openfl.utils.ByteArray;
import shim.As3;
import shim.DiagLog;
import shim.IconCache;
import shim.IconCache.IconCachePlan;
import shim.IconCacheRuntime;

/**
 * com.qzone.corelib.controls.ExtLoader —— ExtLoader.as 逐句对应（issue #18
 * qui 收尾：corelib 控件片）。外链图加载控件：内嵌 Loader + 描边框，
 * ImageSizeUtil 按 _style 摆放，Bitmap smoothing/cacheAsBitmap；可选缓存
 * 上一张（load 时克隆 bitmapData 留底）；IO 失败按 _autoRetry 重试。
 * `addEventListener` 覆写把 COMPLETE/PROGRESS/部分 IO 错误转发到内层
 * contentLoaderInfo（调用方挂的是加载事件而非容器事件）。
 */
@:keep
class ExtLoader extends Sprite {
	// ExtLoader.as:19-49
	public static final ONLOAD_INIT:String = "onLoadInit";

	private var _autoRetry:Int;

	public var defaultWidth:Float;

	public var defaultHeight:Float;

	private var _border:Sprite;

	private var _lc:LoaderContext;

	private var _retryNum:Int = 0;

	private var _req:URLRequest;

	private var _cachePrevImage:Bool;

	private var _prevImage:Bitmap;

	private var _h:Float;

	private var _style:Int;

	private var _smoothing:Bool;

	public var contentUrl:String;

	private var _w:Float;

	private var _loader:Loader;

	// :51-68
	public function new(param1:Float = 150, param2:Float = 80, param3:Int = -1, param4:Bool = false, param5:Int = 0,
			param6:Bool = false, param7:Int = 1) {
		super();
		this._w = param1;
		this._h = param2;
		this._style = param3;
		this._autoRetry = param7;
		this._smoothing = param4;
		this._cachePrevImage = param6;
		this._lc = new LoaderContext(true, ApplicationDomain.currentDomain, SecurityDomain.currentDomain);
		this._loader = new Loader();
		addChild(this._loader);
		this._border = new Sprite();
		this._border.graphics.lineStyle(0, 0, param5 >= 1 ? 1 : 0);
		this._border.graphics.drawRect(0, 0, this._w, this._h);
		this._border.graphics.endFill();
		addChild(this._border);
	}

	// :70-73（`this._loader.height || 0`）
	public var contentHeight(get, never):Float;

	private function get_contentHeight():Float {
		return As3.or(this._loader.height, 0);
	}

	// :75-93
	private function __onLoaderCompleteHandler(param1:Event):Void {
		this._retryNum = 0;
		if (this._cachePrevImage) {
			this._loader.alpha = 0;
			setChildIndex(this._loader, numChildren - 1);
		}
		this.defaultWidth = As3.or(this._loader.content.width, 0);
		this.defaultHeight = As3.or(this._loader.content.height, 0);
		ImageSizeUtil.setSize2(this._loader, 0, 0, this._w, this._h, this._style);
		if (Std.isOfType(this._loader.content, Bitmap) && this._smoothing) {
			cast(this._loader.content, Bitmap).smoothing = true;
		}
		this._loader.content.cacheAsBitmap = true;
		this._loader.contentLoaderInfo.removeEventListener(Event.COMPLETE, this.__onLoaderCompleteHandler);
		dispatchEvent(new Event(ONLOAD_INIT));
	}

	// :95-98
	public var contentWidth(get, never):Float;

	private function get_contentWidth():Float {
		return As3.or(this._loader.width, 0);
	}

	// :100-103
	public var loader(get, never):Loader;

	private function get_loader():Loader {
		return this._loader;
	}

	// :105-115（原版 Function 形参 → Dynamic；泛型签名靠 Dynamic 统一）
	override public function addEventListener(param1:String, param2:Dynamic, param3:Bool = false, param4:Int = 0,
			param5:Bool = false):Void {
		// PORT-NOTE: IOErrorEvent.DISK_ERROR/NETWORK_ERROR/VERIFY_ERROR 在
		// openfl 里被注释掉不可引用（openfl/events/IOErrorEvent.hx:20,76,77），
		// 用 Flash Player 原值字面量（"diskError"/"networkError"/"verifyError"）。
		if (param1 == Event.COMPLETE || param1 == ProgressEvent.PROGRESS || param1 == "diskError"
			|| param1 == "networkError" || param1 == "verifyError") {
			this._loader.contentLoaderInfo.addEventListener(param1, param2, param3, param4, param5);
		} else {
			super.addEventListener(param1, param2, param3, param4, param5);
		}
	}

	// :117-127
	private function __onLoaderIOErrorHandler(param1:IOErrorEvent):Void {
		if (this._retryNum < this._autoRetry && As3.truthy(this._autoRetry)) {
			this._loader.load(this._req, this._lc);
			++this._retryNum;
			return;
		}
		this._retryNum = 0;
		dispatchEvent(param1);
	}

	// :129-137
	public function unloadPrevImage():Void {
		if (this._prevImage != null) {
			removeChild(this._prevImage);
			this._prevImage.bitmapData.dispose();
			this._prevImage = null;
		}
	}

	// :139-163
	public function load(param1:String):Void {
		if (this._cachePrevImage) {
			if (Std.isOfType(this._loader.content, Bitmap)) {
				this.unloadPrevImage();
				this._prevImage = new Bitmap(cast(this._loader.content, Bitmap).bitmapData.clone(), "auto", true);
				this._prevImage.x = this._loader.x;
				this._prevImage.y = this._loader.y;
				this._prevImage.width = this._loader.width;
				this._prevImage.height = this._loader.height;
				addChild(this._prevImage);
			}
		}
		this.unload();
		this._req = new URLRequest(param1);
		this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.__onLoaderCompleteHandler);
		if (this._autoRetry > 0) {
			this._loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.__onLoaderIOErrorHandler);
		}
		this.contentUrl = param1;
		// PORT-NOTE(icon-cache)：静态图标永续缓存接线点（// issue #384）——
		// LocalSwfLoader 同款「指定加载器类写映射」批准模式：映射只在指定的
		// 加载器类一处收口，翻译类其余不动。命中族时本调用被缓存面消化
		// （hit 直接 loadBytes / fetch 走 URLLoader 取字节后 completeFetch +
		// loadBytes / join 等结算），未命中族（广告/活动图）或缓存单例不可
		// 用即落回下行原版网络路径，逐字不变。sys-only 门：eval 上 #if sys
		// 为真（DiagLog.hx 同坑）必须排除 eval；html5/eval 编译出的就是
		// 原版最后一行（浏览器 HTTP 缓存已覆盖重复取回——issue 边界原文）
		#if (sys && !eval)
		if (this.__iconCacheLoad(param1)) {
			return;
		}
		#end
		this._loader.load(this._req, this._lc);
	}

	// —— issue #384 缓存接线（sys-only；html5/eval 零改动——见 load 的
	// PORT-NOTE(icon-cache)）。设计裁决全记录在 shim.IconCache 类头
	//「implement 补记」节与 shim.IconCacheRuntime 类头；此处只留接线形态。——

	#if (sys && !eval)
	/** 展示代际：每次 load 递增——取回结算时比对，防同实例复 load 竞态下旧图覆盖新图（类内唯一竞态面，见 __onIconFetchDone）。 */
	private var __iconCacheGen:Int = 0;

	/**
	 * 三态消化判定：返回 true＝本次 load 已被缓存面接管（hit/fetch/join），
	 * false＝落回原版网络路径（bypass/单例不可用）。
	 */
	private function __iconCacheLoad(url:String):Bool {
		var cache:IconCache = IconCacheRuntime.shared();
		if (cache == null) {
			return false;
		}
		this.__iconCacheGen++;
		var gen:Int = this.__iconCacheGen;
		// Join 回调闭包捕获本代代际——在途结算晚到时比对，复 load 后旧图不覆盖
		// 新图（与 fetch 路径的 gen 守卫同一竞态面）；回调签名是核契约
		//（bytes 单参），代际经闭包带进，不改契约
		var self:ExtLoader = this;
		var onJoin:Null<ByteArray>->Void = function(bytes:Null<ByteArray>):Void {
			self.__onIconJoinResolved(bytes, gen);
		};
		var plan:IconCachePlan = cache.beginLoad(url, onJoin);
		switch (plan) {
			case IconCacheHit(bytes):
				// PORT-NOTE: 诊断打点，不改行为（// issue #384 验收 4：二开
				// 无取图行的对照留痕——命中走 CAT_ASSET，不走 CAT_NET）
				DiagLog.debug(DiagLog.CAT_ASSET, "IconCache hit " + url);
				this.__iconLoadBytes(bytes);
				return true;
			case IconCacheFetch:
				this.__iconCacheFetch(url, cache, gen);
				return true;
			case IconCacheJoin:
				// 不发网络：等 onJoin 结算（completeFetch 交拷贝 / failFetch 交 null）
				return true;
			case IconCacheBypass:
				return false;
		}
		return false;
	}

	/**
	 * 缓存面字节展示的唯一收口（hit/fetch 成功/join 成功同路）：交付件进
	 * loadBytes 前拷一份位置归零的副本——核契约只保证「每次交付是独立拷贝」，
	 * 但 position 归零是 copyOf 的实现细节非契约面；loader 消费从 position
	 * 读，防御性归零只花一次 KB 级拷贝（图标量级）。
	 */
	private function __iconLoadBytes(bytes:ByteArray):Void {
		var copy:ByteArray = new ByteArray();
		copy.writeBytes(bytes, 0, bytes.length);
		copy.position = 0;
		this._loader.loadBytes(copy, this._lc);
	}

	/**
	 * 首发取回：URLLoader(BINARY) 取字节（openfl 9.5.2 从不写 LoaderInfo.bytes
	 * ——shim.IconCache 类头「implement 补记」节的选型论证），成功后
	 * completeFetch 落缓存再 loadBytes 展示；失败按 _autoRetry 语义重试
	 * （与 __onLoaderIOErrorHandler 同形），耗尽后 failFetch + 派发
	 * IOErrorEvent（原事件面的等价物）。
	 */
	private function __iconCacheFetch(url:String, cache:IconCache, gen:Int):Void {
		var fetchUrl:String = IconCacheRuntime.resolveForFetch(url);
		var urlLoader:URLLoader = new URLLoader();
		urlLoader.dataFormat = URLLoaderDataFormat.BINARY;
		// PORT-NOTE: 诊断打点，不改行为（// issue #384 验收 4：首开有取图行——
		// CAT_NET 汇聚键是 loader 实例，每次重试各起一条）
		DiagLog.netBegin(urlLoader, fetchUrl);
		var self:ExtLoader = this;
		urlLoader.addEventListener(Event.COMPLETE, function(param1:Event):Void {
			// lime Future 派发链无 catch（// issue #275 同族缝——URLLoader
			// 完成回调正是 #274 真机闪退链的形态）：guardNative 落 CAT_CRASH
			// 后原样重抛
			DiagLog.guardNative(function() {
				self.__onIconFetchDone(url, cache, gen, urlLoader, null);
			});
		});
		urlLoader.addEventListener(IOErrorEvent.IO_ERROR, function(param1:IOErrorEvent):Void {
			DiagLog.guardNative(function() {
				self.__onIconFetchDone(url, cache, gen, urlLoader, param1);
			});
		});
		urlLoader.load(new URLRequest(fetchUrl));
	}

	/**
	 * 取回结算（成功 err==null / 失败 err!=null 双收口）：
	 *  - 成功：completeFetch（落盘+并入者交付——**先于自身展示**，在途票
	 *    必结，与本实例是否还关心无关）；gen 仍对得上才 loadBytes 展示。
	 *  - 失败：重试预算内重发（__onLoaderIOErrorHandler 同形）；耗尽后
	 *    failFetch（在途票结清，并入者各收 null）+ 派发 IOErrorEvent。
	 * 事件面不模拟 PROGRESS（裁决登记 #3：四个构造点无人监听 PROGRESS/OPEN，
	 * 静态排查核实）；COMPLETE 链与原版同源——loadBytes → contentLoaderInfo
	 * COMPLETE → __onLoaderCompleteHandler，零分叉。
	 */
	private function __onIconFetchDone(url:String, cache:IconCache, gen:Int, urlLoader:URLLoader, err:IOErrorEvent):Void {
		if (err == null) {
			DiagLog.netEnd(urlLoader);
			// PORT-NOTE: openfl 的 ByteArray 是 abstract（ByteArrayData）——不能
			// 当值进 Std.isOfType（cpp typer "Cannot use abstract as value"）；
			// 判底层类 ByteArrayData（com/minutes/net/HTTPRequest.hx:108 /
			// framework/net/protocol/Protocol.hx:82 同先例），cast 目标保持
			// abstract 写字面（abstract 的 to-转换直通）
			if (Std.isOfType(urlLoader.data, openfl.utils.ByteArrayData)) {
				var bytes:ByteArray = cast(urlLoader.data, ByteArray);
				cache.completeFetch(url, bytes);
				this._retryNum = 0;
				if (gen == this.__iconCacheGen) {
					this.__iconLoadBytes(bytes);
				}
				return;
			}
			// data 非 ByteArray 属 openfl 契约外形态——按失败结账（防御，实不达）
			cache.failFetch(url);
			return;
		}
		if (this._retryNum < this._autoRetry && As3.truthy(this._autoRetry)) {
			++this._retryNum;
			DiagLog.netEnd(urlLoader, "ioError");
			this.__iconCacheFetch(url, cache, gen);
			return;
		}
		this._retryNum = 0;
		DiagLog.netEnd(urlLoader, "ioError");
		cache.failFetch(url);
		if (gen == this.__iconCacheGen) {
			dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, err.text));
		}
	}

	/**
	 * 并入结算（__iconCacheLoad 注入的 onJoin 闭包——completeFetch 交拷贝 /
	 * failFetch 交 null）。gen 守卫同 fetch 路径：本实例已复 load 就不再
	 * 展示。null 的回退裁决（implement 登记，PR 说明同步）：**不**按契约
	 * 示例重走 beginLoad——网络持续失败时「并入者各自重走→首个再取→再败
	 * →再重走」构成无界重试环（原版语义是 _autoRetry 耗尽即终态），且
	 * 取回侧本身已带 _autoRetry 次重试，再来一轮的收敛收益边际；故交
	 * null 即按重试耗尽终态派发 IOErrorEvent，与原版失败语义逐字对齐
	 * （失效方向安全：商店重开即重新 beginLoad，瞬时故障自然愈合）。
	 */
	private function __onIconJoinResolved(bytes:Null<ByteArray>, gen:Int):Void {
		if (bytes == null) {
			this._retryNum = 0;
			if (gen == this.__iconCacheGen) {
				dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "icon cache join fetch failed"));
			}
			return;
		}
		this._retryNum = 0;
		if (gen == this.__iconCacheGen) {
			this.__iconLoadBytes(bytes);
		}
	}
	#end

	// :165-172（AS3 纯 setter style）
	public var style(never, set):Int;

	private function set_style(param1:Int):Int {
		if (this._loader != null) {
			this._style = param1;
			ImageSizeUtil.setSize2(this._loader, 0, 0, this._w, this._h, this._style);
		}
		return param1;
	}

	// :174-178
	public function loadBytes(param1:ByteArray, param2:LoaderContext = null):Void {
		this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.__onLoaderCompleteHandler);
		this._loader.loadBytes(param1, param2);
	}

	// :180-190（AS3 catch(err:Error) 吞异常：内容非位图/已卸载时的强转失败）
	public function unload():Void {
		try {
			cast(this._loader.content, Bitmap).bitmapData.dispose();
			this._loader.unload();
		} catch (err:Dynamic) {}
	}
}
