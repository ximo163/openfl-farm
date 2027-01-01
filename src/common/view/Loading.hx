package common.view;

import common.LocalData;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * common.view.Loading —— Loading.as（mcloader_v_53/scripts）逐句对应
 * （issue #512）：牧场预加载器的加载条 UI。mcloader 域内自用（FarmWorld
 * loadXMLComp 建并 addChild、addMain removeChild），Master2 侧 import
 * 计数 0——唯一显示资产是 module/loading2_v_3.swf 的 100 帧进度时间轴
 * （gotoAndStop(_percent)，帧率 24 随 swf 库保留）。
 *
 * PORT-NOTE(load-swf)：原版 `new Loader().load(new URLRequest(_url))` 跨
 * 网络拉 loading2_v_3.swf（flashvar loadingUrl=module/loading2_v_3.swf，
 * mc.htm:42 下发）；本部署该 swf 已入库（libraries.xml id="loading2_v_3"，
 * assets/legacy-assets.txt 同 commit 登记）。CLAUDE.md 规定该映射只写在
 * 加载器对应的类里——这里是 Loading.loadBar，`new Loader()` 换成
 * shim.LocalSwfLoader，load 调用形态不变。
 *
 * PORT-NOTE(动态属性)：`_loadContent.progressText/sText/pText/errorText`
 * 是 loading2_v_3 根时间轴的具名 DefineEditText 子件（swf.xml 实证 5 件
 * 全部 PlaceObject2 挂在第 1 帧、100 帧全程在显示列表），AS3 经 MovieClip
 * 动态属性面下标——openfl 里经 As3.childOf（先查真实字段、再
 * getChildByName 补全时间轴具名子件，#8 Crop step1 先例）取出后 cast
 * TextField 真类型读写。
 *
 * PORT-NOTE(String.replace)：ctor 的 `this._url.replace("appimg.",…)` 是
 * AS3 字符串模式 replace——只替换第一处，走 As3.replaceFirst
 * （StringTools.replace 是全局替换，不能直用）。
 */
class Loading extends Sprite {
	// Loading.as:18
	private var _percent:Int;

	// Loading.as:20
	private var _indexTxt:Int;

	// Loading.as:22
	private var _errorText:String = "";

	// Loading.as:24
	private var _showText:String = "";

	// Loading.as:26
	private var _totalTxt:Int;

	// Loading.as:28
	private var _url:String;

	// Loading.as:30（Loader 字段类型保持原文；装载走 shim.LocalSwfLoader，
	// 见类头 PORT-NOTE(load-swf)）
	private var _loader:Loader;

	// Loading.as:32
	private var _loadContent:MovieClip;

	// Loading.as:34
	private var _isLoadComp:Bool = false;

	// Loading.as:59/73/85/117/135/94-99/99-102（AS3 存取器对；Haxe 属性
	// 字段 + private get_/set_，FriendItemRender 同款形态）
	public var materIndex(never, set):Int;
	public var percent(never, set):Int;
	public var showText(get, set):String;
	public var errorText(get, set):String;
	public var materTotal(never, set):Int;

	// Loading.as:36-46
	public function new() {
		super();
		addEventListener(Event.ADDED_TO_STAGE, this.addedToStage);
		this._url = Reflect.field(LocalData.parameters, "loadingUrl");
		if (As3.truthy(Reflect.field(LocalData.parameters, "appImgPrefix")) && this._url.indexOf(".appimg") == -1) {
			this._url = As3.replaceFirst(this._url, "appimg.", Reflect.field(LocalData.parameters, "appImgPrefix") + ".appimg.");
			this._url = As3.replaceFirst(this._url, "appimg1.", Reflect.field(LocalData.parameters, "appImgPrefix") + ".appimg1.");
		}
	}

	// Loading.as:48-57
	private function ioError(param1:IOErrorEvent = null):Void {
		var _loc2_:TextField = new TextField();
		_loc2_.autoSize = TextFieldAutoSize.LEFT;
		_loc2_.defaultTextFormat = new TextFormat("Verdana", 30);
		_loc2_.text = "加载失败 \n ERROR";
		_loc2_.x = (stage.stageWidth - _loc2_.width) / 2;
		_loc2_.y = (stage.stageHeight - _loc2_.height) / 2;
		addChild(_loc2_);
	}

	// Loading.as:59-62
	private function set_materIndex(param1:Int):Int {
		this._indexTxt = param1;
		return param1;
	}

	// Loading.as:64-71（new Loader() → shim.LocalSwfLoader，见类头
	// PORT-NOTE(load-swf)；监听挂 contentLoaderInfo 原文如此）
	public function loadBar():Void {
		this._loader = new shim.LocalSwfLoader();
		this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onComplete);
		this._loader.contentLoaderInfo.addEventListener(ProgressEvent.PROGRESS, this.onProgress);
		this._loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.ioError);
		this._loader.load(new URLRequest(this._url));
	}

	// Loading.as:73-83（gotoAndStop(_percent) 的目标帧序/文本格式原文
	// 逐字；数字 + "%" 的串接是 AS3 隐式 toString，Haxe 同形）
	private function set_percent(param1:Int):Int {
		this._percent = param1;
		if (this._loadContent != null) {
			this._loadContent.gotoAndStop(this._percent);
			cast(As3.childOf(this._loadContent, "progressText"), TextField).text = this._percent + "%";
			cast(As3.childOf(this._loadContent, "sText"), TextField).text = this._showText;
			cast(As3.childOf(this._loadContent, "pText"), TextField).text = this._indexTxt + "/" + this._totalTxt;
		}
		return param1;
	}

	// Loading.as:85-92
	private function set_showText(param1:String):String {
		this._showText = param1;
		if (this._loadContent != null) {
			cast(As3.childOf(this._loadContent, "sText"), TextField).text = this._showText;
		}
		return param1;
	}

	// Loading.as:94-97
	private function get_errorText():String {
		return this._errorText;
	}

	// Loading.as:99-102
	private function get_showText():String {
		return this._showText;
	}

	// Loading.as:104-115
	private function addedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.addedToStage);
		if (this._isLoadComp) {
			this.addBar();
		} else {
			this.loadBar();
		}
	}

	// Loading.as:117-124（errorText.htmlText——错误文案走 HTML 文本通道）
	private function set_errorText(param1:String):String {
		this._errorText = param1;
		if (this._loadContent != null) {
			cast(As3.childOf(this._loadContent, "errorText"), TextField).htmlText = param1;
		}
		return param1;
	}

	// Loading.as:126-133（`as MovieClip` → isOfType 三元，Master2 同款）
	private function onProgress(param1:ProgressEvent):Void {
		if (this._loader.content != null) {
			this._loadContent = cast(Std.isOfType(this._loader.content, MovieClip) ? this._loader.content : null, MovieClip);
			this._loader.contentLoaderInfo.removeEventListener(ProgressEvent.PROGRESS, this.onProgress);
		}
	}

	// Loading.as:135-138
	private function set_materTotal(param1:Int):Int {
		this._totalTxt = param1;
		return param1;
	}

	// Loading.as:140-151（加载完成早于上树（stage==null）时只记位，上树时
	// addedToStage 补挂；三存取器重放原文如此）
	private function onComplete(param1:Event):Void {
		this._isLoadComp = true;
		if (stage == null) {
			return;
		}
		this.addBar();
		this.percent = this._percent;
		this.showText = this._showText;
		this.errorText = this._errorText;
	}

	// Loading.as:153-162（首挂时取 contentLoaderInfo.content 居中；
	// width/height 是 openfl LoaderInfo 的 (default,null) 物理字段，
	// LocalSwfLoader 完成路径装 content 时已补值）
	private function addBar():Void {
		if (this._loadContent == null) {
			this._loadContent = cast(Std.isOfType(this._loader.contentLoaderInfo.content, MovieClip) ? this._loader.contentLoaderInfo.content : null, MovieClip);
			this._loader.x = (stage.stageWidth - this._loader.contentLoaderInfo.width) / 2;
			this._loader.y = (stage.stageHeight - this._loader.contentLoaderInfo.height) / 2;
		}
		addChild(this._loader);
	}
}
