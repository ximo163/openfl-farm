package;

import com.adobe.serialization.json.JSON;
import com.qzone.corelib.js.JSProxy;
import com.qzone.corelib.net.RSLLoader;
import com.qzone.qfa.events.LoaderEvent;
import com.qzone.qfa.managers.LoadManager;
import com.qzone.qfa.managers.ResourceManager;
import common.CatchError;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import common.view.Loading;
import mc.control.Version;
import mc.fBridge.EventRecorder;
// PORT-NOTE(keep)：见 addMain——反射实例化 module.Master2。本单不接入口
//（无人 new FarmWorld，类是死码），拉它进编译图的是 SymbolClass.dceAnchor
// 的 module.Master2 锚（SymbolShimCoverageTest 主门）；import 照 CLAUDE.md
// getDefinitionByName 映射保留，切换单接线后即成直引通道（FarmLite.hx:20
// 对 module.Main 的同款先例）
import module.Master2;
import openfl.Lib.getTimer;
import openfl.display.Sprite;
import openfl.display.StageAlign;
import openfl.display.StageScaleMode;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.filters.GlowFilter;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.Security;
import openfl.system.SecurityDomain;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.utils.Dictionary;
import shim.As3;
import shim.McFlashVars;
import shim.QQOutlets;

/**
 * FarmWorld —— FarmWorld.as（mcloader_v_53 文档类）逐句对应（issue #513
 * implement，spec/modules/pasture-boot.json classes/FarmWorld）。牧场启动链：
 * 构造器读启动参数、changeParamters 按 mode 分流 qz/xy 键并去尾缀复制，
 * loadIniXML 拉 mc_main 配置，loadXMLComp 建加载条、按 INI 装配素材表
 * （动物配置 splice 到素材首位）、LoadManager 装载，completeHandler 把
 * 动物配置（tXML 项）并入 INI.data，addMain 收尾装载 Master2。
 * 本 issue 不接入口：无人 new FarmWorld（入口接线归后续 issue）。
 * legacy/decompiled/mcloader_v_53/scripts/FarmWorld.as（[SWF(width=860,
 * height=500, backgroundColor=#ffffff, frameRate=22)] 元数据由
 * Project.xml 承接，fps 的 22-24 之争见 spec open_decisions——
 * FarmLite.hx:40 同款注）。
 *
 * PORT-NOTE（逐条 issue #513 指定，行号 = FarmWorld.as 原文）：
 * - :77 `parameters = this.stage.loaderInfo.parameters` → 读
 *   shim.McFlashVars.create()（牧场宿主页 mc.htm 的 FLASH_VARS 同源渲染），
 *   **不得**读/改农场的参数对象（shim.FlashVars.inject 的产物——农牧两链
 *   同进程共存，create() 每次给全新对象，去尾缀复制只写它）。:352 的
 *   `loaderInfo.parameters.domian` 同源改读 LocalData.parameters
 *   （原文里那是同一个对象——:88 已把 parameters 存进去；openfl 里
 *   FarmWorld 不是文档类，this.loaderInfo.parameters 是应用入口的参数
 *   表而非牧场对象，直读会拿错数据源）。
 * - :105-110 swfurl/appImgPrefix 块、:345-346/:357 setup 的 stage 语句、
 *   :292-293 myLoaderIoError 的 stage 定位——openfl 里 `new FarmWorld()`
 *   时 stage 还没挂上（本类不是文档类），全部移一次性 ADDED_TO_STAGE
 *   （addedToStage；myLoaderIoError offstage 时挂一次性定位监听）。
 *   时序无损：addChild 同步派发 ADDED_TO_STAGE，早于任何异步回调
 *   （loadXMLComp 只能经 URLLoader 异步到达）。
 * - :100-103 ExternalInterface.addCallback → shim.QQOutlets（html5 目标
 *   也没有宿主页 JS，addCallback no-op；no-qzone-jsapi 偏差，#512 已译
 *   JSProxy 兜底，FarmLite.addCallback 同款）。
 * - :313 `LocalData.mode = Version.;` 的无名常量由 Version.XIAOYOU 补位
 *   （mcloader 反编译丢名，ABC 值 ""，spec 第 5 条——src/mc/control/
 *   Version.hx 的 PORT-NOTE(unnamed-const)）。
 * - :224 `param1.item.type == "tXML"`：mcloader 变体的 ResourceType 以
 *   TYPE_XML="tXML" 判 xml 项（spec 第 9 条变体差异）；src 持有的
 *   happyfarm3 变体 getType(".xml") 是 "tText"（变体归并在 spec
 *   open_decisions，不属本类裁决），判别字面量照抄原文。
 * - 三个出错路径（loadIOError :278 / showTimeoutError :209 /
 *   myLoaderIoError）保留原文字，并各派发一次 LOAD_ERROR（原版无派发，
 *   issue #513 为切换单接住而加的登记型偏差，spec/deviations.json 登记
 *   候选；断言面 test/FarmWorldTest.hx）。
 * - :229 `param1.item.bytesTotal`：原版 dynamic 类上从未写入的位（读
 *   undefined），Resource 上无此字段——Reflect.field 取（得 null），
 *   AS3 的 "url:undefined" 与 Haxe 的 "url:null" 字串差在原版也无人消费
 *   （loadedInfo 只进 LocalData.parameters 供 Master2 侧 trace）。
 * - setup :339-342 `CommonData.getKey = function getKey():String { return
 *   this.name; }`：AS3 函数表达式的 this 是**调用点接收者**
 *   （FRequest.request 以 CommonData 类对象接收，ABC OThis/OGetProp(name)
 *   ——spec 第 4 条）；Haxe 闭包捕获定义处 this（FarmWorld 实例），
 *   this.name 变读显示对象名（原版读类对象的 name 位，undefined）。后端
 *   从不校验 farmKey（部署包 rg 0 命中），取值差异不可观察。
 * - ctor :89-99 `key in LocalData`/`LocalData[key]`（类对象上的静态名
 *   判定与写入）→ localDataHas/localDataPut 显式 switch（Haxe 无类对象
 *   动态静态访问；名单 = LocalData 的 41 个 public static var +
 *   parameters 存取器 + useflag write-only setter，共 43 名）。
 * - 宿主页渲染：mc.htm 的 FLASH_VARS 由 shim.McFlashVars 落；
 *   xml.php?mod= 配置地址在 html5 走 SwfUrlBase 的 XHR.open 边界补基，
 *   动物配置是静态 xml（animal_v_145.xml，构建期经 libraries.xml `<assets>`
 *   入库到页面根相对路径——wild_v_37.xml 同款先例）。
 */
@:keep
class FarmWorld extends Sprite {
	// issue #513：三个出错路径各派发一次本事件（原版无派发，供切换单
	// 接住——登记型偏差，PR 说明登记；监听面断言见 test/FarmWorldTest.hx）
	public static final LOAD_ERROR:String = "farmWorldLoadError";

	// FarmWorld.as:41
	private var _resolveUrl:String;

	// FarmWorld.as:43
	private var currentUrl:String;

	// FarmWorld.as:45
	private var hasTimeOut:Int;

	// FarmWorld.as:47
	private var _loadStartTime:Float;

	// FarmWorld.as:49（AS3 Dictionary → openfl.utils.Dictionary，
	// CLAUDE.md 的 flash.utils 整体映射）
	private var _flashVars:Dictionary<String, Dynamic>;

	// FarmWorld.as:51
	private var _error:Bool = false;

	// FarmWorld.as:53
	private var loadedInfo:Array<Dynamic>;

	// FarmWorld.as:55
	private var _intURL:String;

	// FarmWorld.as:57
	private var materialIndex:Int = 0;

	// FarmWorld.as:59
	private var _loader:LoadManager;

	// FarmWorld.as:61
	private var swfVersion:String;

	// FarmWorld.as:63
	private var loadingBar:Loading;

	// FarmWorld.as:65
	private var mainMaterials:Array<Dynamic>;

	// FarmWorld.as:67（public 照写）
	public var loading:Dynamic;

	// FarmWorld.as:69-115
	public function new() {
		var parameters:Dynamic = null;
		var key:String = null;
		this.loadedInfo = [];
		super();
		// PORT-NOTE(param-source)：原版 :77 读 this.stage.loaderInfo.parameters
		//（文档类——宿主页 mc.htm 的 FLASH_VARS）；本仓 openfl 里 FarmWorld
		// 不是文档类（入口接线归后续 issue），改读 shim.McFlashVars.create()
		//（mc.htm 同源渲染、每次全新对象——issue #513 硬约束：不读不写农场
		// 的参数对象）
		parameters = McFlashVars.create();
		LocalData.initTime = getTimer();
		LocalData.textGlowFilter = [new GlowFilter(16777215, 1, 3, 3, 7)];
		CommonData.rslLoader = new RSLLoader();
		CommonData.applicationDomain = ApplicationDomain.currentDomain;
		CommonData.rslLoader.applicationDomain = ApplicationDomain.currentDomain;
		CommonData.rslLoader.securityDomain = SecurityDomain.currentDomain;
		CommonData.APP_DOMAIN = CommonData.applicationDomain;
		this._flashVars = new Dictionary<String, Dynamic>();
		if (parameters != null) {
			LocalData.parameters = parameters;
			for (key in Reflect.fields(parameters)) {
				if (localDataHas(key)) {
					localDataPut(key, Reflect.field(parameters, key));
				} else {
					this._flashVars[key] = Reflect.field(parameters, key);
				}
			}
			// PORT-NOTE(qq-outlet)：ExternalInterface.addCallback →
			// QQOutlets.addCallback（no-qzone-jsapi 偏差，FarmLite.setup 的
			// addCallBackProxy 同款）；Function → Dynamic
			JSProxy.addCallBackProxy = function(param1:String, param2:Dynamic):Void {
				QQOutlets.addCallback(param1, param2);
			};
			this._resolveUrl = As3.or(Reflect.field(LocalData.parameters, "resolve_url"), "");
			// PORT-NOTE(stage-timing)：:105-110 的 swfurl/appImgPrefix 块
			//（读 this.stage.loaderInfo.url）移 addedToStage 一次性执行，
			// 见该方法注——changeParamters/setup/entry 不读 appImgPrefix，
			// 晚于构造不影响启动链
			this.changeParamters(parameters);
		}
		// PORT-NOTE(stage-timing)：一次性 ADDED_TO_STAGE，承接 :105-110 与
		// setup :345-346/:357 的 stage 语句（见类头注）
		addEventListener(Event.ADDED_TO_STAGE, this.addedToStage);
		this.setup();
		this.entry();
	}

	// FarmWorld.as:117-176（INI 加载完成：建 Loading、按 INI 装配素材表
	// ——动物配置 splice 到素材首位 :125-128、主文件条 :161-164 后置
	// splice 到 [0]、LoadManager 装载、30s 超时臂 :175）
	private function loadXMLComp(param1:Event):Void {
		var _loc4_:Dynamic = null;
		var _loc5_:String = null;
		// PORT-NOTE(E4X)：原版 INI.getInstance(param1.target.data)——param1.target
		// 是 URLLoader（data:String），AS3 在 INI ctor 形参处做 String→XML 强转；
		// Event.target 在 openfl 是 Dynamic，经 Reflect 读 data、Xml.parse 落
		// Document 形（INI 全取值方法经 iniNormalize 穿透，INI.hx 同款约定）
		INI.getInstance(Xml.parse(Reflect.field(param1.target, "data")));
		this.loadingBar = new Loading();
		addChild(this.loadingBar);
		this.mainMaterials = INI.getInstance().getMaterialUrl("main");
		this.mainMaterials.insert(0, {
			"url": LocalData.animalConfig,
			"statusText": "动物配置"
		});
		var _loc2_:Dynamic = INI.getInstance().getModuleUrl("main");
		var _loc3_:String = Reflect.field(_loc2_, "url") + this.swfVersion;
		if (As3.truthy(Reflect.field(LocalData.parameters, "appImgPrefix")) && _loc3_.indexOf(".appimg") == -1) {
			_loc3_ = As3.replaceFirst(_loc3_, "appimg.", Reflect.field(LocalData.parameters, "appImgPrefix") + ".appimg.");
		}
		this._loader = new LoadManager();
		this._loader.maxThreadCount = 4;
		this._loader.add(_loc3_);
		for (_loc4_ in this.mainMaterials) {
			_loc5_ = Reflect.field(_loc4_, "url");
			if (As3.truthy(Reflect.field(LocalData.parameters, "appImgPrefix"))) {
				if (_loc5_.indexOf(Reflect.field(LocalData.parameters, "appImgPrefix")) == -1) {
					_loc5_ = As3.replaceFirst(_loc5_, "appimg.", Reflect.field(LocalData.parameters, "appImgPrefix") + ".appimg.");
				}
				if (_loc5_.indexOf("appimg1.qq.com") >= 0) {
					if (_loc5_.indexOf("swf?") == -1) {
						_loc5_ += "?domian=" + Reflect.field(LocalData.parameters, "appImgPrefix") + ".appimg";
					} else {
						_loc5_ += "&domian=" + Reflect.field(LocalData.parameters, "appImgPrefix") + ".appimg";
					}
				}
			}
			this._loader.add(_loc5_);
		}
		this.mainMaterials.insert(0, {
			"url": _loc3_,
			"statusText": Reflect.field(_loc2_, "statusText")
		});
		this._loader.addEventListener(LoaderEvent.COMPLETE, this.completeHandler);
		this._loader.addEventListener(LoaderEvent.QUEUE_COMPLETE, this.completeHandler);
		this._loader.addEventListener(LoaderEvent.PROGRESS, this.progressHandler);
		this._loader.addEventListener(LoaderEvent.ERROR, this.completeHandler);
		this._loader.start();
		this._loadStartTime = getTimer();
		EventRecorder.recordSueecssEvent(EventRecorder.LOAD_INIT_THINGS, 0, "load_start");
		this.loadingBar.showText = Reflect.field(this.mainMaterials[this.materialIndex], "statusText");
		this.loadingBar.materTotal = this.mainMaterials.length;
		this.loadingBar.materIndex = this.materialIndex + 1;
		this.hasTimeOut = As3.setTimeout(this.showTimeoutError, 1000 * 30);
	}

	// FarmWorld.as:178-191（ExternalInterface.getAppParams/flashInit）
	private function addCallback():Void {
		var _loc1_:String = null;
		// PORT-NOTE(qq-outlet)：ExternalInterface.available →
		// QQOutlets.available（恒 false，no-qzone-jsapi 偏差）；FarmLite
		// .addCallback 同款形态
		if (QQOutlets.available == true) {
			_loc1_ = JSProxy.getAppParams();
			if (As3.truthy(_loc1_)) {
				LocalData.useExpressUser = true;
				LocalData.expressUser = JSON.decode(_loc1_);
			}
			JSProxy.flashInit();
		}
	}

	// FarmWorld.as:193-205（队列装载完成：摘监听、装 Master2）
	private function addMain(param1:LoaderEvent):Void {
		CatchError.catchError(this.onUncaughtError, null, this.loaderInfo);
		MaterialLib.getInstance().push(param1.item.applicationDomain);
		LocalData.initTime = getTimer() - LocalData.initTime;
		As3.clearTimeout(this.hasTimeOut);
		Reflect.setField(LocalData.parameters, "loadedInfo", this.loadedInfo);
		// PORT-NOTE(keep)：addMain 反射实例化 Master2 文档类
		//（ResourceManager.getClassInstance → Type.resolveClass
		// ("module.Master2")）。纯字符串引用不进编译图，@:keep 只保裁剪
		// 不保加载——本单不接入口，本类的 import 拉不动编译图，进产物的
		// 保票是 SymbolClass.dceAnchor 的 module.Master2 锚（CLAUDE.md 的
		// getDefinitionByName 映射在此落成锚+@:keep 组合；切换单接线后
		// import 转直引，module.Main 走 FarmLite.hx:20 直引的同款形态）
		var _loc2_:Dynamic = ResourceManager.gi().getClassInstance("module.Master2");
		Reflect.callMethod(_loc2_, Reflect.field(_loc2_, "init"), []);
		addChild(_loc2_);
		removeChild(this.loadingBar);
		this.loadingBar = null;
	}

	// FarmWorld.as:207-210（超时错误文案 :209 原文）
	private function showTimeoutError():Void {
		this.loadingBar.errorText = "由于网络加载太慢或中断，<a href=\'" + this._resolveUrl + "\' target=\'_self\'><u><font color=\'#ff6600\'>点击此处</font></u></a>进入空间小诊所解决。";
		// issue #513：LOAD_ERROR 派发（原版无，登记型偏差）
		dispatchEvent(new Event(LOAD_ERROR));
	}

	// FarmWorld.as:212-260（COMPLETE：tXML 项并入 INI.data :224-229、
	// 索引推进与加载条推进；QUEUE_COMPLETE → addMain；ERROR →
	// loadIOError :257）
	@:access(common.INI)
	private function completeHandler(param1:LoaderEvent):Void {
		var _loc2_:String = null;
		var _loc3_:Xml = null;
		if (As3.truthy(param1) && As3.hasProp(param1, "item") && As3.hasProp(param1.item, "url")) {
			_loc2_ = param1.item.url;
		}
		CatchError.catchError(this.onUncaughtError, null, param1.item.loaderInfo);
		if (param1.type == LoaderEvent.COMPLETE) {
			EventRecorder.recordSueecssEvent(EventRecorder.LOAD_INIT_THINGS, getTimer() - this._loadStartTime, _loc2_);
			if (param1.item.type == "tXML") {
				// PORT-NOTE(E4X)：:226-227 `XML(item.data)` +
				// `INI.getInstance().data.appendChild(_loc3_.elements())`——
				// 把动物配置根下的顶层元素（<animals>/<warehouse>）并入 mc_main
				// 的 <data> 根。haxe Xml.parse 得 Document、firstElement 才是
				// <main>；INI.data 是 Document 形（loadXMLComp 的注入约定），
				// 经 iniNormalize 穿透后 addChild（Xml.addChild 自旧父摘除后
				// 追加，elements() 是快照迭代器——边移边并安全）。:228 的
				// elements("animals").length() 同经 normalize 读
				_loc3_ = Xml.parse(Std.string(param1.item.data)).firstElement();
				var ini:INI = INI.getInstance();
				var root:Xml = ini.iniNormalize(ini.data);
				for (e in _loc3_.elements()) {
					root.addChild(e);
				}
				var animalsCount:Int = 0;
				for (animalEl in root.elementsNamed("animals")) {
					animalsCount++;
				}
				trace("animals 合并后节点数：" + animalsCount);
				this.loadedInfo.push(param1.item.url + ":" + Reflect.field(param1.item, "bytesTotal"));
			} else {
				MaterialLib.getInstance().push(param1.item.applicationDomain);
				this.loadedInfo.push(param1.item.loaderInfo.url + ":" + param1.item.loaderInfo.bytesTotal);
			}
			if (this.materialIndex < this.mainMaterials.length - 1) {
				++this.materialIndex;
			}
			CatchError.catchError(this.onUncaughtError, null, this.loadingBar.loaderInfo);
			this.loadingBar.materIndex = this.materialIndex + 1;
			this.loadingBar.showText = Reflect.field(this.mainMaterials[this.materialIndex], "statusText");
		} else if (param1.type == LoaderEvent.QUEUE_COMPLETE) {
			EventRecorder.recordSueecssEvent(EventRecorder.LOAD_INIT_THINGS, getTimer() - this._loadStartTime, "allDone");
			this._loader.removeEventListener(LoaderEvent.COMPLETE, this.completeHandler);
			this._loader.removeEventListener(LoaderEvent.QUEUE_COMPLETE, this.completeHandler);
			this._loader.removeEventListener(LoaderEvent.PROGRESS, this.progressHandler);
			this._loader.removeEventListener(LoaderEvent.ERROR, this.completeHandler);
			As3.clearTimeout(this.hasTimeOut);
			this.addMain(param1);
		} else if (param1.type == LoaderEvent.ERROR) {
			EventRecorder.recordErrorEvent(EventRecorder.LOAD_INIT_THINGS, getTimer() - this._loadStartTime, EventRecorder.FAULT_ERROR, _loc2_);
			this.loadIOError();
			trace("msg:" + param1.msg);
		}
	}

	// FarmWorld.as:262-268（拉 mc_main 配置 xml）
	private function loadIniXML():Void {
		var _loc1_:URLLoader = new URLLoader();
		_loc1_.addEventListener(IOErrorEvent.IO_ERROR, this.myLoaderIoError);
		_loc1_.addEventListener(Event.COMPLETE, this.loadXMLComp);
		_loc1_.load(new URLRequest(this._intURL));
	}

	// FarmWorld.as:270-273（param1:* → Dynamic；preventDefault 是
	// UncaughtErrorEvent 的动态面方法调用，经 Reflect 通道）
	private function onUncaughtError(param1:Dynamic):Void {
		Reflect.callMethod(param1, Reflect.field(param1, "preventDefault"), []);
	}

	// FarmWorld.as:275-279（加载错误文案 :278 原文；param1 默认 null——
	// :257 的无参调用原文如此）
	private function loadIOError(param1:IOErrorEvent = null):Void {
		this._error = true;
		this.loadingBar.errorText = "文件加载出错，<a href=\'" + this._resolveUrl + "\' target=\'_self\'><u><font color=\'#ff6600\'>点击此处</font></u></a>进入空间小诊所解决。";
		// issue #513：LOAD_ERROR 派发（原版无，登记型偏差）
		dispatchEvent(new Event(LOAD_ERROR));
	}

	// FarmWorld.as:281-284
	private function progressHandler(param1:LoaderEvent):Void {
		this.loadingBar.percent = As3.intOf(param1.percentQueue);
	}

	// FarmWorld.as:286-295（ini.xml 加载失败：TextField "Load \"ini.xml\"
	// ERROR" :291 原文、Verdana 30 :290；:292-293 的 stage 定位居
	// ADDED_TO_STAGE——见类头 PORT-NOTE）
	private function myLoaderIoError(param1:IOErrorEvent):Void {
		var _loc2_:TextField = new TextField();
		_loc2_.autoSize = TextFieldAutoSize.LEFT;
		_loc2_.defaultTextFormat = new TextFormat("Verdana", 30);
		_loc2_.text = "Load \"ini.xml\" ERROR";
		// PORT-NOTE(stage-timing)：onstage 直算（入口接线后 addChild 先于
		// 任何异步到达，与原版时序等价）；offstage 挂一次性监听补定位
		//（issue #513 指定的迁移；测试不上树不断言 x/y）
		if (stage != null) {
			_loc2_.x = (stage.stageWidth - _loc2_.width) / 2;
			_loc2_.y = (stage.stageHeight - _loc2_.height) / 2;
		} else {
			var tf:TextField = _loc2_;
			var positioner:Event->Void = null;
			positioner = function(positionEvent:Event):Void {
				removeEventListener(Event.ADDED_TO_STAGE, positioner);
				tf.x = (stage.stageWidth - tf.width) / 2;
				tf.y = (stage.stageHeight - tf.height) / 2;
			};
			addEventListener(Event.ADDED_TO_STAGE, positioner);
		}
		addChild(_loc2_);
		// issue #513：LOAD_ERROR 派发（原版无，登记型偏差）
		dispatchEvent(new Event(LOAD_ERROR));
	}

	// FarmWorld.as:297-328（mode=="1" → Version.QZONE + _qz 键，否则
	// Version.XIAOYOU（无名常量 ""）+ _xy 键；去尾缀键复制只写 param1
	// :319-327——Reflect.fields 是快照，循环里写入的新键不进本轮枚举）
	private function changeParamters(param1:Dynamic):Void {
		var _loc2_:String = null;
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc5_:String = null;
		if (LocalData.mode == "1") {
			LocalData.mode = Version.QZONE;
			LocalData.animalConfig = this._flashVars["animalConfig_url_qz"];
			LocalData.cardMaterialConfig = this._flashVars["cardConfig_url_qz"];
			this._intURL = this._flashVars["config_url_qz"];
			_loc2_ = "_qz";
		} else {
			// :313 Version.;（无名常量，XIAOYOU 补位，见类头注）
			LocalData.mode = Version.XIAOYOU;
			LocalData.animalConfig = this._flashVars["animalConfig_url_xy"];
			LocalData.cardMaterialConfig = this._flashVars["cardConfig_url_xy"];
			this._intURL = this._flashVars["config_url_xy"];
			_loc2_ = "_xy";
		}
		for (_loc3_ in Reflect.fields(param1)) {
			_loc4_ = _loc3_.substr(_loc3_.length - 3, 3);
			if (_loc4_ == _loc2_) {
				_loc5_ = _loc3_.substr(0, _loc3_.length - 3);
				Reflect.setField(param1, _loc5_, Reflect.field(param1, _loc3_));
			}
		}
	}

	// FarmWorld.as:330-335
	private function entry():Void {
		this.mainMaterials = [];
		this.swfVersion = "";
		this.loadIniXML();
	}

	// FarmWorld.as:337-359（YD/AD 样式表、allowDomain、setTimeout
	// (addCallback,100)；:345-346/:357 的 stage 语句居 addedToStage）
	private function setup():Void {
		// PORT-NOTE(getkey-this)：见类头注——Haxe 闭包捕获 FarmWorld 实例
		//（AS3 函数表达式 this 在调用点解析，spec 第 4 条；后端不校验
		// farmKey，差异不可观察）
		CommonData.getKey = function():String {
			return this.name;
		};
		LocalData.YD_SHEET.parseCSS(LocalData.CSS_A_HOVER);
		LocalData.AD_SHEET.parseCSS(LocalData.CSS_A_HOVER_AD);
		// stage.scaleMode/stage.align（:345-346）→ addedToStage
		Security.allowDomain("*");
		Security.allowDomain("happyfarm.qzone.qq.com");
		Security.allowDomain("happyfarm.xiaoyou.qq.com");
		Security.allowDomain("appimg1.qq.com");
		Security.allowDomain("appimg.qq.com");
		// :352 原文读 loaderInfo.parameters.domian——与 :77 同一对象（openfl
		// 里的同源替换见类头注）；mc.htm 无 domian 键，AS3 是
		// "undefined.qq.com"，stringField 复刻缺位读的 String 强转语义
		Security.allowDomain(As3.stringField(LocalData.parameters, "domian") + ".qq.com");
		Security.allowDomain("hydra.qzone.qq.com");
		Security.allowDomain("hydra.t.qq.com");
		Security.allowDomain("hydra.qplus.qq.com");
		Security.allowDomain("hydra.pengyou.qq.com");
		// stage.showDefaultContextMenu（:357）→ addedToStage
		As3.setTimeout(this.addCallback, 100);
	}

	// —— 以下是 stage 时序迁移与 LocalData 静态名分发的翻译机械件，
	// 原版无对应物（issue #513 指定的迁移；见类头 PORT-NOTE）——

	// PORT-NOTE(stage-timing)：一次性处理器（Loading.addedToStage 同款：
	// 首行摘自再干活）。承接 ctor :105-110 的 swfurl/appImgPrefix 块（原文
	// `swfurl.match("//(.+).appimg")`，模式串逐字——点号不转义与 AS3 同形）
	// 与 setup :345-346/:357 的 stage 三句。openfl 里 onstage 的
	// this.stage.loaderInfo.url 是应用入口地址（Browser.document.URL），
	// 非 appimg 部署下 match 落空、appImgPrefix 不写——与原版同部署等价
	private function addedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.addedToStage);
		var swfurl:String = this.stage.loaderInfo.url;
		var result:EReg = new EReg("//(.+).appimg", "");
		if (result.match(swfurl)) {
			Reflect.setField(LocalData.parameters, "appImgPrefix", As3.or(result.matched(1), ""));
		}
		this.stage.scaleMode = StageScaleMode.NO_SCALE;
		this.stage.align = StageAlign.TOP_LEFT;
		this.stage.showDefaultContextMenu = false;
	}

	// ctor :91 `key in LocalData`：AS3 在类对象上判静态 trait 名（含
	// useflag/parameters 两个存取器）；Haxe 无对应物，显式 switch 分发。
	// 名单 = LocalData.hx 的 41 个 public static var + useflag(never,set) +
	// parameters(get,set)，43 名
	private function localDataHas(param1:String):Bool {
		switch (param1) {
			case "cardMaterialConfig", "animalConfig", "updateView", "lastRequestHandle", "lastRequestUrl", "lastRequestFn", "lastRequestValue",
				"isMe", "rollCollection", "mode", "xymode", "shengShanAnimal", "reclaimType", "houseLevel", "onJSsetUrl", "YD_SHEET",
				"AD_SHEET", "plands", "saveQuickShootUrl", "loginTxt", "useExpressUser", "expressUser", "loginFlag", "app_key",
				"playingAnimation", "stealTxt", "stealFlag", "friendTxt", "friendListFlag", "limitedTimes", "getFriendListDelay",
				"textGlowFilter", "showCdkeyEntry", "commonUrl", "ownerHeadUrl", "farmlands", "initTime", "YD_FONT_COLOR", "CSS_A_HOVER",
				"CSS_A_HOVER_AD", "module", "useflag", "parameters":
				return true;
		}
		return false;
	}

	// ctor :93 `LocalData[key] = parameters[key]`：与 localDataHas 同名单的
	// 写入半边（useflag 命中走 write-only setter 位解码、parameters 走
	// set_parameters——mc.htm 键面里只有 mode/useflag 两键命中，其余 37 键
	// 落 _flashVars）
	private function localDataPut(param1:String, param2:Dynamic):Void {
		switch (param1) {
			case "cardMaterialConfig":
				LocalData.cardMaterialConfig = param2;
			case "animalConfig":
				LocalData.animalConfig = param2;
			case "updateView":
				LocalData.updateView = param2;
			case "lastRequestHandle":
				LocalData.lastRequestHandle = param2;
			case "lastRequestUrl":
				LocalData.lastRequestUrl = param2;
			case "lastRequestFn":
				LocalData.lastRequestFn = param2;
			case "lastRequestValue":
				LocalData.lastRequestValue = param2;
			case "isMe":
				LocalData.isMe = param2;
			case "rollCollection":
				LocalData.rollCollection = param2;
			case "mode":
				LocalData.mode = param2;
			case "xymode":
				LocalData.xymode = param2;
			case "shengShanAnimal":
				LocalData.shengShanAnimal = param2;
			case "reclaimType":
				LocalData.reclaimType = param2;
			case "houseLevel":
				LocalData.houseLevel = param2;
			case "onJSsetUrl":
				LocalData.onJSsetUrl = param2;
			case "YD_SHEET":
				LocalData.YD_SHEET = param2;
			case "AD_SHEET":
				LocalData.AD_SHEET = param2;
			case "plands":
				LocalData.plands = param2;
			case "saveQuickShootUrl":
				LocalData.saveQuickShootUrl = param2;
			case "loginTxt":
				LocalData.loginTxt = param2;
			case "useExpressUser":
				LocalData.useExpressUser = param2;
			case "expressUser":
				LocalData.expressUser = param2;
			case "loginFlag":
				LocalData.loginFlag = param2;
			case "app_key":
				LocalData.app_key = param2;
			case "playingAnimation":
				LocalData.playingAnimation = param2;
			case "stealTxt":
				LocalData.stealTxt = param2;
			case "stealFlag":
				LocalData.stealFlag = param2;
			case "friendTxt":
				LocalData.friendTxt = param2;
			case "friendListFlag":
				LocalData.friendListFlag = param2;
			case "limitedTimes":
				LocalData.limitedTimes = param2;
			case "getFriendListDelay":
				LocalData.getFriendListDelay = param2;
			case "textGlowFilter":
				LocalData.textGlowFilter = param2;
			case "showCdkeyEntry":
				LocalData.showCdkeyEntry = param2;
			case "commonUrl":
				LocalData.commonUrl = param2;
			case "ownerHeadUrl":
				LocalData.ownerHeadUrl = param2;
			case "farmlands":
				LocalData.farmlands = param2;
			case "initTime":
				LocalData.initTime = param2;
			case "YD_FONT_COLOR":
				LocalData.YD_FONT_COLOR = param2;
			case "CSS_A_HOVER":
				LocalData.CSS_A_HOVER = param2;
			case "CSS_A_HOVER_AD":
				LocalData.CSS_A_HOVER_AD = param2;
			case "module":
				LocalData.module = param2;
			case "useflag":
				LocalData.useflag = param2;
			case "parameters":
				LocalData.parameters = param2;
		}
	}
}
