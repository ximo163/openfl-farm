package wild.com.shell.command;

import openfl.events.EventDispatcher;

/**
 * wild.com.Shell.command.CmdAPI —— CmdAPI.as 逐句对应，闭包 stub（issue
 * #247）。legacy/decompiled/main3_v_221/scripts/wild/com/Shell/command/
 * CmdAPI.as（38 loc）：宿主契约桥——IBeastAPI 存取 + EventDispatcher
 * 事件总线。原文全类即容器语义（getInstance/api 存取），无随片接入的
 * 行为体；按 issue「闭包 stub，行为随片接入」落地。
 * 归属 activities 切割保留批（spec/modules/activities.json 已登记，该
 * 模块移植时并轨）。壳内消费点：CmdSetup.as:30-32/190/207、WildShell.as:99、
 * 牧场侧反射串（Friend.hx:471/:477、mc/api/BeastAPI.hx:52——两条都在不可
 * 达的牧场好友野兽点击流后面，本单不碰）。
 *
 * PORT-NOTE(命名)：原包 `wild.com.Shell.command` 的 Shell 段首字母大写，
 * Haxe 包段不可大写开头（import 解析为类型名而非包段，monthend 先例），
 * 落 `wild.com.shell.command`；@:native 把反射名钉回原文串——
 * Type.resolveClass("wild.com.Shell.command.CmdAPI") 经 @:native 名命中
 * （eval 实测：resolveClass 走 @:native 注册名），牧场两处反射串保持原样
 * 即可解析到本类。
 */
@:native("wild.com.Shell.command.CmdAPI")
@:keep
class CmdAPI extends EventDispatcher {
	// CmdAPI.as:8
	private static var instance:CmdAPI;

	// CmdAPI.as:10
	private var _api:IBeastAPI;

	// CmdAPI.as:12-15
	public function new() {
		super();
	}

	// CmdAPI.as:17-23
	public static function getInstance():CmdAPI {
		if (instance == null) {
			instance = new CmdAPI();
		}
		return instance;
	}

	// CmdAPI.as:25-34
	public var api(get, set):IBeastAPI;

	private function get_api():IBeastAPI {
		return this._api;
	}

	private function set_api(param1:IBeastAPI):IBeastAPI {
		this._api = param1;
		return param1;
	}
}
