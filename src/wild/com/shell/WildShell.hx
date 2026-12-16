package wild.com.shell;

import openfl.display.Sprite;
import openfl.events.Event;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import shim.As3;
import wild.com.comm.ModuleManager;
import wild.com.shell.business.analyzer.setup.ParserBeast;
import wild.com.shell.command.CmdAPI;
import wild.com.shell.command.CmdSetup;
import wild.com.shell.model.beast.BeastBase;
import wild.com.shell.model.beast.BeastInfo;

/**
 * wild.com.Shell.WildShell —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * WildShell.as（145 行），规格 spec/modules/wild-shell-ui.json「入口壳/
 * 文档类（initConfig 注入宿主 API、拉 wild_v_37.xml、挂事件）」。
 *
 * 反射目标：FarmApplication.hx:273 `Utils.getClass("wild.com.Shell.WildShell")`
 * ——拉起链撞名裁决（issue #247）由本农场壳持有原始名；@:native 钉原文
 * 反射串 + @:keep + SymbolClass.dceAnchor 锚（eval 锚禁用见 SymbolClass
 * 类头）。原文 [SWF(width="500",height="375",backgroundColor="#869ca7",
 * frameRate="24")] 元标签是独立 swf 的编译指令，本作模块内嵌后宿主工程
 * 的参数管（module 链不重定帧率/底色——spec/modules/wild-shell-ui.json
 * 加载链 note：本壳不再独立成 swf）。
 *
 * PORT-NOTE(uncaughtErrorEvents)：initConfig 的 loaderInfo duck-typing
 * 订阅（:95-98）——openfl 的 LoaderInfo 没有 uncaughtErrorEvents 属性
 * （Flash 10.1+ 全局错误通道），Reflect 通道探测在该平台上恒不中、订阅
 * 永不发生（事件流静默，与原语义「无此能力则不订阅」逐字等价）。真机
 * 未捕获异常因此不再被吞——登记型偏差候选（shim 头注点名、事实照抄）。
 * PORT-NOTE(info || new BeastInfo())：onDataChange 的 AS3 `||` 数组真值
 * ——非 null 数组恒 truthy（空数组也是），checkUpdate 正常路径 info 恒非
 * null，恒取左支；落 As3.or 保真值语义逐字。
 * PORT-NOTE(E4X)：loadWildScene/loadToolScene 的 `wildmodule.module.
 * (@name == "scene")[0]` 过滤轴手译（缺失链落空——原 E4X 空 XMLList 传
 * 给 ModuleManager 的 loadModule 即空 xml 路径）。
 */
@:native("wild.com.Shell.WildShell")
@:keep
class WildShell extends Sprite {
	// WildShell.as:18-24（字段声明面照录）
	private static var _cmdSetup:CmdSetup;
	private static var _parser:ParserBeast;
	private var _dataShell:DataShell;
	private var _cmdAPI:CmdAPI;

	// WildShell.as:26-29（ctor 原文全文）
	public function new() {
		super();
	}

	// WildShell.as:31-39（懒构造解析器 + checkUpdate 直通，原文全文）
	public static function analyzerData(param1:Dynamic, param2:Bool = true):BeastBase {
		if (_parser == null) {
			_parser = new ParserBeast();
		}
		var _loc3_:BeastBase = cast _parser.parse(param1);
		return CmdSetup.getInstance().checkUpdate(_loc3_, param2);
	}

	// `wildmodule.module.(@name == type)[0]` 手译：逐个 wildmodule 段下
	// 的 module 子元素按文档序比对 @name（E4X 过滤轴作用在拼接列表上），
	// 首中即返
	private static function wildmoduleByName(type:String):Xml {
		if (DataShell.InIData == null) {
			return null;
		}
		for (wildmodule in DataShell.InIData.elementsNamed("wildmodule")) {
			for (module in wildmodule.elementsNamed("module")) {
				if (module.get("name") == type) {
					return module;
				}
			}
		}
		return null;
	}

	// WildShell.as:41-46
	public static function loadWildScene():Void {
		var sceneCfg:Xml = null;
		sceneCfg = wildmoduleByName("scene");
		ModuleManager.loadModule(sceneCfg);
	}

	// WildShell.as:48-55
	private function showStage(param1:Event = null):Void {
		if (DataShell.sceneLoaded == 0) {
			DataShell.sceneLoaded = 1;
			loadWildScene();
		}
	}

	// WildShell.as:57-63
	private function onShowBeastPack(param1:EvtAPI):Void {
		if (DataShell.toolLoaded == 0) {
			DataShell.toolLoaded = 1;
			this.loadToolScene();
		}
	}

	// WildShell.as:65-70
	private function loadToolScene():Void {
		var toolCfg:Xml = null;
		toolCfg = wildmoduleByName("tool");
		ModuleManager.loadModule(toolCfg);
	}

	// WildShell.as:72-76
	private function updateAnimals(param1:Event):Void {
		this._dataShell.animals = this._dataShell.updateAnimal;
	}

	// WildShell.as:78-88
	public function init():Void {
		this._cmdAPI.api.addEventListener(EvtAPI.SHOW_BEAST_PACK, this.onShowBeastPack);
		this._cmdAPI.api.addEventListener(EvtAPI.BEAST_DATA_CHANGE, this.onDataChange);
		this._cmdAPI.api.addEventListener(EvtAPI.SHOW_WILD_STAGE, this.showStage);
		this._cmdAPI.api.addEventListener(EvtAPI.SHOW_FARM_STAGE, this.hideStage);
		this._dataShell = DataShell.getInstance();
		this._dataShell.addEventListener(DataShell.ANIMAL_UPDATE, this.updateAnimals);
		_cmdSetup = CmdSetup.getInstance();
		this.setup(this._cmdAPI.api);
	}

	// WildShell.as:90-104（duck-typing 订阅经 Reflect 通道——openfl 无
	// uncaughtErrorEvents，探测恒不中即不订阅，类头 PORT-NOTE）
	public function initConfig(param1:IBeastAPI):Void {
		if (loaderInfo != null) {
			if (As3.hasProp(loaderInfo, "uncaughtErrorEvents")) {
				var uee:Dynamic = Reflect.field(loaderInfo, "uncaughtErrorEvents");
				if (uee != null) {
					uee.addEventListener("uncaughtError", this.onUncaughtError);
				}
			}
		}
		this._cmdAPI = CmdAPI.getInstance();
		this._cmdAPI.api = param1;
		var _loc2_:URLLoader = new URLLoader();
		_loc2_.addEventListener(Event.COMPLETE, this.onComplete);
		_loc2_.load(new URLRequest(this._cmdAPI.api.addPrefix(param1.beastConfigUrl)));
	}

	// WildShell.as:106-108（param1:* 通配 → Dynamic）
	private function onUncaughtError(param1:Dynamic):Void {
		param1.preventDefault();
	}

	// WildShell.as:110-112（原文空体照录）
	private function onHideBeastPack(param1:EvtAPI):Void {}

	// WildShell.as:114-119（`XML(data)` E4X 根元素语义——firstElement 穿透，
	// DataShell 测试类头同口径；target 是 URLLoader，cast 到真类型取 data）
	private function onComplete(param1:Event):Void {
		var _loc2_:Xml = Xml.parse(cast(param1.target, URLLoader).data).firstElement();
		this._cmdAPI.api.iniData = _loc2_;
		this.init();
	}

	// WildShell.as:121-125（`info || new BeastInfo()` 数组真值语义，类头
	// PORT-NOTE——As3.or 逐字保真）
	private function onDataChange(param1:Event):Void {
		var _loc2_:BeastBase = cast analyzerData(this._cmdAPI.api.beastBase);
		this._dataShell.animals = cast As3.or(_loc2_.info, new BeastInfo());
	}

	// WildShell.as:127-129（原文空体照录）
	private function hideStage(param1:Event = null):Void {}

	// WildShell.as:131-140（`this._cmdAPI` 对象真值即非 null）
	private function setup(param1:IBeastAPI):Void {
		var _loc2_:Bool = false;
		DataShell.InIData = param1.iniData;
		if (this._cmdAPI != null) {
			_loc2_ = this._cmdAPI.api.ISFARM == 0;
		}
		_cmdSetup.setup(analyzerData(param1.beastBase), _loc2_);
	}
}
