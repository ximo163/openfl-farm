package;

import com.adobe.serialization.json.JSON;
import com.qzone.qfa.commands.CmdHttpRequest;
import com.qzone.qfa.commands.CmdLoadFile;
import com.qzone.qfa.data.Resource;
import com.qzone.qfa.events.CommandEvent;
import com.qzone.qfa.events.QFAEvent;
import com.qzone.qfa.managers.CommandManager;
import com.qzone.qfa.managers.ResourceManager;
import common.CommonData;
import common.Settings;
import common.misc.Cookies;
import common.misc.QzoneJSAPI;
// PORT-NOTE(keep)：onMainLoaded 反射实例化 main3 文档类
// （ResourceManager.getClassInstance → Type.resolveClass("module.Main")）。
// 纯字符串引用不进编译图，@:keep 只保裁剪不保加载——这里 import 一次把
// module.Main 拉进编译，@:keep 再让它留在产物里（CLAUDE.md 的 getDefinitionByName
// 映射就是这对组合）
import module.Main;
import module.lite.FarmLiteModel;
import module.lite.FarmLiteView;
import openfl.Lib.getTimer;
import openfl.display.Sprite;
import openfl.display.StageAlign;
import openfl.display.StageScaleMode;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.Security;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import report.EventRecorder;
import shim.As3;
import shim.BootProgress;
import shim.BootRetry;
import shim.DiagLog;
import shim.QQOutlets;

// FarmLite.as 逐句对应（预加载器文档类）。原 [SWF(...)] 元数据由 Project.xml
// 的窗口设置承载（860x500 白底 24fps，等值）。
// PORT-NOTE(qq-outlet)：ExternalInterface.available/addCallback 与
// flash.net.sendToURL（openfl 没有）→ shim.QQOutlets no-op 出口，
// spec/deviations.json：no-qzone-jsapi / no-qq-telemetry。
// PORT-NOTE(E4X)：_mainXML 的 AS3 XML → haxe.Xml；startLiteUI 里的
// moduleList.module.(@name=="main") 属性过滤查法按等价遍历改写。
// PORT-NOTE(finally)：onFilesLoadCompleted 的 try/catch/finally——Haxe 无
// finally，两分支的 finally 体（非空才赋值）等价展开为一次赋值。
class FarmLite extends Sprite {
	// FarmLite.as:38
	private var _indexTime:Int;

	// FarmLite.as:40
	private var _settings:Settings;

	// FarmLite.as:42
	private var _text:TextField;

	// FarmLite.as:44
	private var _stepTime1:Int;

	// FarmLite.as:46
	private var _stepTime2:Int;

	// FarmLite.as:48
	private var _bootData:Dynamic;

	// FarmLite.as:50
	private var _liteModel:FarmLiteModel;

	// FarmLite.as:52
	private var _mainXML:Xml;

	// FarmLite.as:54
	private var _liteUI:FarmLiteView;

	// FarmLite.as:56
	private var _timeout:UInt;

	// FarmLite.as:58
	private var _timeoutStep1:UInt;

	// FarmLite.as:60
	private var _timeStamp:Float;

	// PORT-NOTE: issue #185 启动重试 shim 的代际号——原版无此物（原版没有重试、
	// 单 boot 生命周期）。bootRetryRelaunch 自增它使旧 boot 的在飞请求回调全部
	// 经 guardBootCallback 丢弃；不重试时恒等比较永真，对原版行为零改变
	private var _bootEpoch:Int = 0;

	// FarmLite.as:62-78
	public function new() {
		super();
		this._settings = Settings.getInstance();
		this._settings.loadFromFlashVars(this.stage.loaderInfo);
		Cookies.intialize("FarmWorld2");
		this._text = new TextField();
		this._text.defaultTextFormat = new TextFormat(null, 18, 0, false, false, false, null, null, TextFormatAlign.CENTER);
		this._text.width = 800;
		this._text.height = 100;
		this._text.multiline = true;
		this._text.x = 40;
		this._text.y = 200;
		addChild(this._text);
		BootRetry.install(this); // PORT-NOTE: issue #185 启动重试 shim 挂载（提示层+看门狗），不改原版行为
		BootProgress.install(this); // PORT-NOTE: issue #474 启动进度 shim 挂载（android-only 进度画面），不改原版行为
		this.setup();
		this.boot();
	}

	// FarmLite.as:80-109
	private function onIndexPageSuccess(param1:QFAEvent):Void {
		var _loc2_:String = Std.isOfType(param1.data, String) ? cast(param1.data, String) : null;
		if (_loc2_ == null || _loc2_ == "") {
			this._text.text = "加载农场游戏数据失败(-1)";
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onIndexPageSuccess fail -1 empty data"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			BootRetry.notifyBootError("-1"); // PORT-NOTE: issue #185 启动重试 shim 钩子，原版文案与流程照写不改
			this.setSnowslide();
			return;
		}
		this._bootData = JSON.decode(_loc2_);
		if (this._bootData == null) {
			this._text.text = "加载农场游戏数据失败(-2)";
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onIndexPageSuccess fail -2 decode null"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			BootRetry.notifyBootError("-2"); // PORT-NOTE: issue #185 启动重试 shim 钩子，原版文案与流程照写不改
			this.setSnowslide();
			return;
		}
		if (Reflect.hasField(this._bootData, "ecode")) {
			this._text.text = "加载农场游戏数据失败: " + Reflect.field(this._bootData, "direction");
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onIndexPageSuccess fail ecode " + Reflect.field(this._bootData, "direction")); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			BootRetry.notifyBootError("ecode"); // PORT-NOTE: issue #185 启动重试 shim 钩子，原版文案与流程照写不改
			this.setSnowslide();
			return;
		}
		Cookies.setObject("snowslide", {
			"counter": 0,
			"time": 0
		}, 0, true);
		this._indexTime = Std.int(getTimer() - (this._timeStamp + 200));
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "onIndexPageSuccess ok ms=" + this._indexTime); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		EventRecorder.recordSueecssEvent(EventRecorder.HF_CGI_ENTER, this._indexTime, "mync.php?mod=user&act=run");
		BootProgress.notifyPlayerDataComplete(); // PORT-NOTE: issue #474 启动进度 shim 钩子（mync CGI 成功路径，guardBootCallback 内代际安全），不改原版行为
		this.checkStart();
	}

	// FarmLite.as:111-116
	private function onFilesLoadFailed(param1:CommandEvent):Void {
		this._text.text = "加载农场游戏数据失败(-6)，请稍后再刷新！";
		this._stepTime1 = Std.int(getTimer() - this._timeStamp);
		DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onFilesLoadFailed -6 ms=" + this._stepTime1); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		BootRetry.notifyBootError("-6"); // PORT-NOTE: issue #185 启动重试 shim 钩子，原版文案与流程照写不改
		EventRecorder.recordErrorEvent(EventRecorder.HF_SWFLOAD, this._stepTime1, -1, "第1步素材加载失败");
	}

	// FarmLite.as:118-125
	private function onIndexPageError(param1:QFAEvent):Void {
		this._text.text = "加载农场游戏数据失败(-3)";
		this._indexTime = Std.int(getTimer() - this._timeStamp);
		DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onIndexPageError -3 ms=" + this._indexTime); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		BootRetry.notifyBootError("-3"); // PORT-NOTE: issue #185 启动重试 shim 钩子，原版文案与流程照写不改
		var _loc2_:Int = As3.intOf(param1.data);
		EventRecorder.recordErrorEvent(EventRecorder.HF_CGI_ENTER, this._indexTime, _loc2_, "mync.php?mod=user&act=run");
		this.setSnowslide();
	}

	// FarmLite.as:127-152
	private function startLiteUI():Void {
		var loader:CmdLoadFile;
		var timeout:Int = 0;
		// PORT-NOTE: issue #185 代际闸——回调注册时捕获 boot 代际号，重试后旧 boot
		// 的迟到回调整支丢弃（原版无重试、单 boot 内 epoch 恒等，闸不改变原版行为）
		var epoch:Int = this._bootEpoch;
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "startLiteUI"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		// E4X：moduleList 下 module[@name=="main"] 的 material[i].@url / @url
		var materialUrl = function(idx:Int):String {
			for (moduleList in this._mainXML.elements()) {
				if (moduleList.nodeName != "moduleList") {
					continue;
				}
				for (module in moduleList.elements()) {
					if (module.nodeName == "module" && module.get("name") == "main") {
						var materials:Array<Xml> = [for (n in module.elements()) if (n.nodeName == "material") n];
						return materials[idx].get("url");
					}
				}
			}
			return null;
		};
		var mainUrl = function():String {
			for (moduleList in this._mainXML.elements()) {
				if (moduleList.nodeName != "moduleList") {
					continue;
				}
				for (module in moduleList.elements()) {
					if (module.nodeName == "module" && module.get("name") == "main") {
						return module.get("url");
					}
				}
			}
			return null;
		};
		As3.clearTimeout(this._timeoutStep1);
		this._timeoutStep1 = 0;
		removeChild(this._text);
		this._text = null;
		this._liteModel = new FarmLiteModel(this._bootData);
		this._liteUI = new FarmLiteView(this._liteModel);
		addChild(this._liteUI);
		BootProgress.notifyStage2Start(); // PORT-NOTE: issue #474 启动进度 shim 钩子（阶段二起跑；addChild 之后同帧内把进度画面顶回最上层），不改原版行为
		loader = new CmdLoadFile();
		CommandManager.getInstance().run(loader, {
			"addon": this._settings.addonConfigUrl,
			"res1": this._settings.replaceAppImg(materialUrl(0)),
			"res2": this._settings.replaceAppImg(materialUrl(1)),
			"water": this._settings.replaceAppImg(materialUrl(2)),
			"main": this._settings.replaceAppImg(mainUrl()),
			// PORT-NOTE: issue #474 启动进度 shim 的逐文件完成观察口——原版机制
			//（CmdLoadFile.as:74-76 存 params.dispatcher、:29-31 转发每个 LoaderEvent），
			// 非 String 值不被当文件加载，android 之外的目返 null 走原版分支，零改变
			"dispatcher": BootProgress.fileEventDispatcher()
		}, guardBootCallback(epoch, this.onMainLoaded), guardBootCallback(epoch, this.onMainFailed));
		this._timeStamp = getTimer();
		timeout = 10 * 1000;
		this._timeout = As3.setTimeout(function():Void {
			EventRecorder.recordErrorEvent("160738", timeout, -1, "第二步加载超时");
		}, timeout);
	}

	// FarmLite.as:154-188
	private function onFilesLoadCompleted(param1:CommandEvent):Void {
		var res:Resource;
		var url:String;
		var xml:Xml = null;
		var e:CommandEvent = param1;
		this._stepTime1 = Std.int(getTimer() - this._timeStamp);
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "onFilesLoadCompleted ms=" + this._stepTime1); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		url = this._settings.getStringAttribute("config_url");
		res = ResourceManager.gi().getResource(url);
		if (res != null && res.loaded == true) {
			try {
				// E4X 的 new XML(data) 得到根元素 <data>；haxe Xml.parse 得到
				// Document 节点（唯一元素子节点才是 <data>）。startLiteUI 的
				// moduleList 查找按「_mainXML 就是 <data>」遍历，取 firstElement 对齐
				xml = Xml.parse(res.data).firstElement();
			} catch (te:Dynamic) {
				trace("ERROR: invalid XML file:" + te.message);
			}
			if (xml != null) {
				this._mainXML = xml;
			}
		}
		if (this._mainXML == null) {
			this._text.text = "加载农场主配置文件错误(-5)";
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onFilesLoadCompleted fail -5 config missing"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			BootRetry.notifyBootError("-5"); // PORT-NOTE: issue #185 启动重试 shim 钩子，原版文案与流程照写不改
			QzoneJSAPI.reportError("加载农场主配置文件错误！", 3);
			return;
		}
		this.checkStart();
	}

	// FarmLite.as:190-195
	private function onMainFailed(param1:CommandEvent):Void {
		QzoneJSAPI.reportError("加载游戏主模块出错(-8)", 1);
		var _loc2_:Float = getTimer() - this._timeStamp;
		DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onMainFailed -8 ms=" + Std.int(_loc2_)); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		EventRecorder.recordErrorEvent(EventRecorder.HF_SWFLOAD, _loc2_, -2, "第2步素材加载失败");
	}

	// FarmLite.as:197-200
	private function uncaughtErrorHandler(param1:Dynamic):Void {
		QzoneJSAPI.reportError(Reflect.field(param1, "error"), 1);
	}

	// FarmLite.as:202-226
	private function onMainLoaded(param1:CommandEvent):Void {
		var _loc4_:Float = Math.NaN;
		As3.clearTimeout(this._timeout);
		this._timeout = 0;
		var _loc2_:Float = getTimer();
		this._stepTime2 = Std.int(_loc2_ - this._timeStamp);
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "onMainLoaded ms=" + this._stepTime2); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		if (this._stepTime2 < 10 * 1000) {
			EventRecorder.recordSueecssEvent("160738", this._stepTime2, null);
		}
		var _loc3_:Sprite = Std.isOfType(ResourceManager.gi().getClassInstance("module.Main"), Sprite)
			? cast(ResourceManager.gi().getClassInstance("module.Main"), Sprite)
			: null;
		if (_loc3_ == null) {
			QzoneJSAPI.reportError("游戏主模块启动失败(-7)", 1);
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "onMainLoaded fail -7 module.Main null"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			EventRecorder.recordErrorEvent(EventRecorder.HF_SWFLOAD, this._stepTime2, -3, "主模块启动失败");
		} else {
			EventRecorder.recordSueecssEvent(EventRecorder.HF_SWFLOAD, this._stepTime2, "全部加载成功");
			this.startMain(_loc3_);
			_loc4_ = getTimer() - _loc2_;
			this.reportSpeedIndex(_loc4_);
		}
	}

	// FarmLite.as:228-241
	private function addCallback():Void {
		var _loc1_:String = null;
		if (QQOutlets.available == true) {
			_loc1_ = QzoneJSAPI.getAppParams();
			if (_loc1_ != null && _loc1_ != "") {
				CommonData.useExpressUser = true;
				CommonData.expressUser = JSON.decode(_loc1_);
			}
			QzoneJSAPI.flashInit();
		}
	}

	// FarmLite.as:243-260
	private function setSnowslide():Void {
		var _loc1_:Date = Date.now();
		var _loc2_:Dynamic = Cookies.getObject("snowslide");
		if (_loc2_ != null) {
			Reflect.setField(_loc2_, "count", As3.floatOf(Reflect.field(_loc2_, "count")) + 1);
			Reflect.setField(_loc2_, "time", _loc1_.getTime());
		} else {
			_loc2_ = {
				"count": 1,
				"time": _loc1_.getTime()
			};
		}
		Cookies.setObject("snowslide", _loc2_, 0, true);
	}

	// FarmLite.as:262-283
	private function reportSpeedIndex(param1:Float):Void {
		var _loc2_:String = null;
		var _loc3_:URLRequest = null;
		EventRecorder.initStartupSpeed();
		Reflect.setField(EventRecorder.STARTUP_SPEED_INFO, "1", this._stepTime1);
		Reflect.setField(EventRecorder.STARTUP_SPEED_INFO, "2", this._indexTime);
		Reflect.setField(EventRecorder.STARTUP_SPEED_INFO, "4", param1);
		Reflect.setField(EventRecorder.STARTUP_SPEED_INFO, "11", this._stepTime1 + this._stepTime2);
		Reflect.setField(EventRecorder.STARTUP_SPEED_INFO, "12", this._stepTime2);
		if (Std.int(Math.random() * 60) == 0) {
			_loc2_ = Settings.getInstance().getUrlConfigByName("speedReport");
			if (_loc2_ == "") {
				return;
			}
			_loc3_ = new URLRequest(_loc2_);
			_loc3_.data = EventRecorder.STARTUP_SPEED_INFO;
			QQOutlets.sendToURL(_loc3_);
		}
	}

	// FarmLite.as:285-314
	private var startCGIUrl(get, never):String;

	private function get_startCGIUrl():String {
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc1_:Settings = Settings.getInstance();
		var _loc2_:String = "";
		if (_loc1_.getStringAttribute("agent") == "weibo") {
			_loc2_ = "mync.php?mod=user&act=run";
		} else {
			_loc3_ = _loc1_.mode;
			if (_loc3_ == "qplus") {
				_loc3_ = "qzone";
			}
			_loc4_ = _loc3_;
			if (_loc4_ == "qzone") {
				_loc4_ = "qzone.qq";
			} else if (_loc4_ == "") {
				_loc4_ = _loc1_.xymode;
			}
			_loc2_ = "" + _loc4_ + "mync.php?mod=user&act=run";
		}
		return QzoneJSAPI.addGToken(_loc2_);
	}

	// FarmLite.as:316-329
	private function snowSlide():Bool {
		var _loc1_:Dynamic = Cookies.getObject("snowslide");
		if (_loc1_ == null) {
			return true;
		}
		var _loc2_:Date = Date.now();
		if (Reflect.field(_loc1_, "count") < 7 || _loc2_.getTime() - Reflect.field(_loc1_, "time") > 10 * 1000) {
			return true;
		}
		return false;
	}

	// FarmLite.as:331-378
	private function boot():Void {
		var mainXMLUrl:String;
		var uiResUrl:String;
		var load_files:CmdLoadFile;
		var timeout:Int = 0;
		// PORT-NOTE: issue #185 代际闸——回调注册时捕获 boot 代际号（同 startLiteUI 注）
		var epoch:Int = this._bootEpoch;
		if (this.openByFlashVar()) {
			this._text.text = this._settings.getStringAttribute("index_tips");
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "boot stop: openByFlashVar"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			return;
		}
		if (this.snowSlide() == false) {
			this._text.text = "尊敬的用户：由于当前网络请求失败次数过多，建议您过一段时间后再试。";
			EventRecorder.recordErrorEvent("160514", 0, 3);
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "boot stop: snowslide"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			return;
		}
		BootRetry.notifyBootStart(); // PORT-NOTE: issue #185 启动重试 shim 钩子（两道早退闸之后才武装看门狗），不改原版行为
		BootProgress.notifyBootStart(); // PORT-NOTE: issue #474 启动进度 shim 钩子（两道早退闸之后——早退是原版正常出口不盖进度画面），不改原版行为
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "boot"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		As3.setTimeout(function():Void {
			if (epoch != this._bootEpoch) {
				return; // PORT-NOTE: issue #185 代际闸——重试后旧 boot 的待触发 CGI 不再发
			}
			var _loc1_:CmdHttpRequest = new CmdHttpRequest();
			CommandManager.getInstance().run(_loc1_, {
				"url": this.startCGIUrl,
				"method": "post",
				"params": {
					"farmTime": 0,
					"farmKey": "db03aaa4c6ae8e56943f5dda8791e48b",
					"uIdx": "",
					"uinY": ""
				},
				"complete": guardBootCallback(epoch, this.onIndexPageSuccess),
				"error": guardBootCallback(epoch, this.onIndexPageError)
			});
		}, 200);
		load_files = new CmdLoadFile();
		mainXMLUrl = this._settings.replaceAppImg(this._settings.getStringAttribute("config_url"));
		uiResUrl = this._settings.replaceAppImg("module/ui/lite_ui_v_0.swf");
		CommandManager.getInstance().run(load_files, {
			"load_main": mainXMLUrl,
			"lite_ui": uiResUrl,
			"config_data": this._settings.dataConfigUrl,
			// PORT-NOTE: issue #474 启动进度 shim 的逐文件完成观察口——原版机制
			//（CmdLoadFile.as:74-76 存 params.dispatcher、:29-31 转发每个 LoaderEvent），
			// 非 String 值不被当文件加载，android 之外的目返 null 走原版分支，零改变
			"dispatcher": BootProgress.fileEventDispatcher()
		}, guardBootCallback(epoch, this.onFilesLoadCompleted), guardBootCallback(epoch, this.onFilesLoadFailed));
		this._timeStamp = getTimer();
		timeout = 7 * 1000;
		this._timeoutStep1 = As3.setTimeout(function():Void {
			EventRecorder.recordErrorEvent("160738", timeout, -2, "第一步加载超时");
		}, timeout);
	}

	// FarmLite.as:380-387
	private function checkStart():Void {
		// 两个就绪条件的状态直接进日志——重开黑屏场景要能读出哪个条件永远没满足
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE,
			"checkStart bootData=" + (this._bootData != null ? "ready" : "missing")
			+ " mainXML=" + (this._mainXML != null ? "ready" : "missing")); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		if (this._bootData != null && this._mainXML != null) {
			this.startLiteUI();
			return;
		}
	}

	// FarmLite.as:389-402
	private function startMain(param1:Sprite):Void {
		var main:Sprite = param1;
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "startMain"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		this._liteUI.destroy();
		this._liteModel.finalize();
		this._liteModel = null;
		addChild(main);
		Reflect.callMethod(main, Reflect.field(main, "startGame"), [this._bootData]);
		BootProgress.notifyMainStarted(); // PORT-NOTE: issue #474 启动进度 shim 钩子（主程序起跑+场景装配完成；addChild 之后同帧内把进度画面顶回最上层），不改原版行为
		BootRetry.notifySceneReady(); // PORT-NOTE: issue #185 启动重试 shim 钩子（场景装配完成解除看门狗），不改原版行为
		As3.setTimeout(function():Void {
			removeChild(this._liteUI);
			this._liteUI = null;
		}, 5000);
	}

	// FarmLite.as:404-446
	private function setup():Void {
		stage.scaleMode = StageScaleMode.NO_SCALE;
		stage.align = StageAlign.TOP_LEFT;
		stage.showDefaultContextMenu = false;
		Security.allowDomain("appbase.qzone.qq.com");
		Security.allowDomain("appbase.xiaoyou.qq.com");
		Security.allowDomain("appbase.xiaoyou.pengyou.com");
		Security.allowDomain("appimg3.qq.com");
		Security.allowDomain("appimg1.qq.com");
		Security.allowDomain("appimg.qq.com");
		Security.allowDomain(this._settings.getStringAttribute("domian_qz") + ".qq.com");
		Security.allowDomain(this._settings.getStringAttribute("domian_xy") + ".qq.com");
		Security.allowDomain(this._settings.getStringAttribute("domian_xy") + ".pengyou.com");
		Security.allowDomain("hydra.qzone.qq.com");
		Security.allowDomain("hydra.t.qq.com");
		Security.allowDomain("hydra.qplus.qq.com");
		Security.allowDomain("hydra.pengyou.com");
		CommonData._root = this;
		CommonData.swfUrl = stage.loaderInfo.url;
		CommonData.applicationDomain = ApplicationDomain.currentDomain;
		CommonData.APP_DOMAIN = CommonData.applicationDomain;
		CommonData.addCallBackProxy = function(param1:String, param2:Dynamic):Void {
			if (param1 == null || param1.length == 0) {
				return;
			}
			if (param2 == null) {
				return;
			}
			if (QQOutlets.available == true) {
				QQOutlets.addCallback(param1, param2);
			}
		};
		As3.setTimeout(this.addCallback, 100);
		// openfl 的 LoaderInfo 没有 uncaughtErrorEvents 字段，恒走不注册分支
		if (Reflect.hasField(loaderInfo, "uncaughtErrorEvents")) {
			Reflect.field(loaderInfo, "uncaughtErrorEvents").addEventListener("uncaughtError", this.uncaughtErrorHandler, false, 0, true);
		}
	}

	// FarmLite.as:448-453。PORT-NOTE: Haxe 的 % 优先级高于 /（AS3 里同级
	// 左结合），`x/1000%10` 会被解析成 x/(1000%10)，必须显式括号
	private function openByFlashVar():Bool {
		var _loc1_:String = Settings.getInstance().getStringAttribute("useflag");
		var _loc2_:Int = As3.intOf((As3.floatOf(_loc1_) / 1000) % 10);
		return !As3.truthy(_loc2_);
	}

	// —— 以下两件是 issue #185 启动重试 shim 的机器件，原版没有对应物 ——

	// PORT-NOTE: issue #185 代际闸——包装 boot 链的完成/错误回调：回调所属的
	// boot 代际与当前代际不一致（期间发生过重试）时整支丢弃。lime/curl 的在飞
	// 请求没有取消 API、CommandManager 单例也没有收回命令的出口，「清理挂着的
	// 请求」的进程内等价物就是丢弃它们的迟到回调——原版「刷新页面」靠销毁整个
	// 播放器实例丢弃在飞请求，同源语义。不丢弃的正确性后果（不只是洁癖）：
	// 旧 boot CGI 的迟到成功会让 checkStart 再进 startLiteUI 一支
	// （removeChild(null)/双 liteUI/双 bootData），迟到失败会在新 boot 健康
	// 推进时误亮提示层。原版无重试、单 boot 生命周期内 epoch 恒等，闸对原版
	// 行为零改变。
	private function guardBootCallback(epoch:Int, f:Dynamic):Dynamic {
		return function(param1:Dynamic):Void {
			if (epoch != this._bootEpoch) {
				DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootRetry drop stale callback epoch=" + epoch); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
				return;
			}
			f(param1);
		};
	}

	// PORT-NOTE: issue #185 进程内重走 boot 起点（shim.BootRetry 的重试动作，
	// 选进程内重来而非重启 Activity 的理由见该文件头）。清理半截状态（issue
	// 点名三件）：挂着的请求——代际号自增使旧 boot 回调全部经闸丢弃（在飞
	// socket 无取消 API，见 guardBootCallback 注）；看门狗计时器——boot() 的
	// notifyBootStart 重新武装（shim 侧周期对时器进程寿命常驻，无清理对象）；
	// 已加的子显示对象——拆半截 liteUI/liteModel、补建 _text。两道超时遥测
	// 计时器一并清掉（原版它们只记事件，但重试叠 boot 后旧计时器会顶着错的
	// _timeStamp 误记）。双条件门数据复位：重试语义是「boot 重来」，持 stale
	// 的 _bootData/_mainXML 会让 checkStart 拿旧数据抢跑。之后重走 boot()——
	// 原版的 snowSlide() 闸在 boot() 内照跑（与原版刷新同源的双保险）。
	private function bootRetryRelaunch():Void {
		this._bootEpoch += 1;
		As3.clearTimeout(this._timeoutStep1);
		this._timeoutStep1 = 0;
		As3.clearTimeout(this._timeout);
		this._timeout = 0;
		if (this._liteUI != null) {
			this._liteUI.destroy();
			if (this._liteUI.parent == this) {
				removeChild(this._liteUI);
			}
			this._liteUI = null;
		}
		if (this._liteModel != null) {
			this._liteModel.finalize();
			this._liteModel = null;
		}
		this._bootData = null;
		this._mainXML = null;
		if (this._text == null) {
			// startLiteUI 已 removeChild+null 的回补：按构造器原样重建
			this._text = new TextField();
			this._text.defaultTextFormat = new TextFormat(null, 18, 0, false, false, false, null, null, TextFormatAlign.CENTER);
			this._text.width = 800;
			this._text.height = 100;
			this._text.multiline = true;
			this._text.x = 40;
			this._text.y = 200;
		}
		if (this._text.parent == null) {
			addChild(this._text);
		}
		this.boot();
	}
}
