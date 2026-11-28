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
