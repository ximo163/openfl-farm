package mc.api;

import openfl.errors.Error;
import openfl.events.EventDispatcher;

/**
 * mc.api.BeastAPI —— BeastAPI.as 的最小编译 stub（issue #87 范围外依赖
 * 占位：mc.view.common.AlertWindow.onLinkClicked 的 `gotoWild` 链接分支
 * 调 BeastAPI.getInstance().showWildStage()。本类属 activities 模块
 * 「wild 野兽」子系统——spec/modules/activities.json 登记在案，真身归
 * 该模块翻译，届时本 stub 整文件替换）。成员面只立当前消费通道：
 * getInstance/showWildStage，签名逐字取自反编译原文。
 * legacy/decompiled/Master2_v_142/scripts/mc/api/BeastAPI.as。
 *
 * PORT-NOTE（继承面简化）：原文 `extends McAPI implements IBeastAPI`
 * ——McAPI（spec 入口子系统）与 IBeastAPI（activities）本切片均未译，
 * stub 期落 EventDispatcher 兜底（真身补全继承链；AlertWindow 只经
 * getInstance 静态面取用，实例类型无观察差）。
 */
@:keep
class BeastAPI extends EventDispatcher {
	// BeastAPI.as:16
	private static var instance:BeastAPI;

	// BeastAPI.as:35-37
	public function new() {
		super();
	}

	// BeastAPI.as:45-52
	public static function getInstance():BeastAPI {
		if (instance == null) {
			instance = new BeastAPI();
		}
		return instance;
	}

	// BeastAPI.as:201-206
	public function showWildStage():Void {
		throw new Error("not implemented");
	}

	// BeastAPI.as:38-43（issue #93 消费面——Friend.dispatchData 尾行
	// `BeastAPI.cmdSetupClassObj.removeText()`。原文 getDefinitionByName
	// 反射取 wild.com.Shell.command.CmdSetup 单例 → Type.resolveClass +
	// Reflect.getInstance 等价链（CLAUDE.md 反射映射）。CmdSetup 属
	// activities 切割模块未译——resolveClass 恒 null、调用点 NPE 不可
	// 达（Friend.dispatchData 需真机点击流），真身归 activities 模块。
	public static var cmdSetupClassObj(get, never):Dynamic;

	private static function get_cmdSetupClassObj():Dynamic {
		var _loc1_:String = "wild.com.Shell.command.CmdSetup";
		var _loc2_:Class<Dynamic> = cast Type.resolveClass(_loc1_);
		return Reflect.callMethod(null, Reflect.field(_loc2_, "getInstance"), []);
	}

	// BeastAPI.as:266-270（showFarmStage——Friend.dispatchData 三分流与
	// HeadBar 的 "MC" 钮消费；ViewControl + 自身双派发）
	public function showFarmStage():Void {
		mc.control.ViewControl.getInstance().dispatchEvent(new openfl.events.Event(EvtAPI.SHOW_FARM_STAGE));
		dispatchEvent(new openfl.events.Event(EvtAPI.SHOW_FARM_STAGE));
	}

	// BeastAPI.as:126-131 区（showBeastPack——Pasture.onBeast/ToolBar
	// "beast" 事件消费；EvtAPI 事件实例派发）
	public function showBeastPack():Void {
		dispatchEvent(new EvtAPI(EvtAPI.SHOW_BEAST_PACK));
	}

	// BeastAPI.as:279-282（hideBeastPack——Pasture.openPack/hidepack 消费）
	public function hideBeastPack():Void {
		dispatchEvent(new EvtAPI(EvtAPI.HIDE_BEAST_PACK));
	}

	// BeastAPI.as:14-16 区（四容器存取——Pasture ctor 写入、Tool_Wild/
	// 野兽包消费；纯存取面，真身归 activities 模块时并轨）
	private var _animalContainer:openfl.display.DisplayObjectContainer;
	private var _wildStageContainer:openfl.display.DisplayObjectContainer;
	private var _wildToolBarContainer:openfl.display.DisplayObjectContainer;
	private var _beastPackContainer:openfl.display.DisplayObjectContainer;

	// BeastAPI.as:97-100/:115-118
	public var wildStageContainer(get, set):openfl.display.DisplayObjectContainer;

	private function get_wildStageContainer():openfl.display.DisplayObjectContainer {
		return this._wildStageContainer;
	}

	private function set_wildStageContainer(param1:openfl.display.DisplayObjectContainer):openfl.display.DisplayObjectContainer {
		this._wildStageContainer = param1;
		return param1;
	}

	// BeastAPI.as:179-182/:183-186
	public var animalContainer(get, set):openfl.display.DisplayObjectContainer;

	private function get_animalContainer():openfl.display.DisplayObjectContainer {
		return this._animalContainer;
	}

	private function set_animalContainer(param1:openfl.display.DisplayObjectContainer):openfl.display.DisplayObjectContainer {
		this._animalContainer = param1;
		return param1;
	}

	// BeastAPI.as:216-218/:273-276
	public var wildToolBarContainer(get, set):openfl.display.DisplayObjectContainer;

	private function get_wildToolBarContainer():openfl.display.DisplayObjectContainer {
		return this._wildToolBarContainer;
	}

	private function set_wildToolBarContainer(param1:openfl.display.DisplayObjectContainer):openfl.display.DisplayObjectContainer {
		this._wildToolBarContainer = param1;
		return param1;
	}

	// BeastAPI.as:178 区/:179 区（beastPackContainer 存取）
	public var beastPackContainer(get, set):openfl.display.DisplayObjectContainer;

	private function get_beastPackContainer():openfl.display.DisplayObjectContainer {
		return this._beastPackContainer;
	}

	private function set_beastPackContainer(param1:openfl.display.DisplayObjectContainer):openfl.display.DisplayObjectContainer {
		this._beastPackContainer = param1;
		return param1;
	}

	// BeastAPI.as:19/21（issue #88 MainCommand.setUserFarm 消费的两件——
	// _configUrl 是野兽配置 XML 地址、_beastBaseData 是进棚应答的 beast
	// 块；setter 语义按原文充真身）
	private var _configUrl:String;
	private var _beastBaseData:Dynamic;

	// BeastAPI.as:111-114
	public var beastConfigUrl(get, set):String;

	private function get_beastConfigUrl():String {
		return this._configUrl;
	}

	// BeastAPI.as:196-199
	private function set_beastConfigUrl(param1:String):String {
		this._configUrl = param1;
		return param1;
	}

	// BeastAPI.as:126-131（setter 派 BEAST_DATA_CHANGE 事件——EvtAPI 属
	// activities 模块未译，事件类型字符串逐字取自
	// legacy/decompiled/Master2_v_142/scripts/EvtAPI.as:12）
	public var beastBase(get, set):Dynamic;

	private function set_beastBase(param1:Dynamic):Dynamic {
		this._beastBaseData = param1;
		dispatchEvent(new openfl.events.Event("animals_Change"));
		return param1;
	}

	// BeastAPI.as:191-194
	private function get_beastBase():Dynamic {
		return this._beastBaseData;
	}
}
