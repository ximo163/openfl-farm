package mc.view.newicontip;

import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import mc.view.ViewEvent;

/**
 * mc.view.NewIconTip.NewIconTipModel —— NewIconTipModel.as 逐句对应
 * （issue #93）。新功能提示数据单例：Data setter 存值并向本单例派发
 * ViewEvent（"NewIconTip"，data 载荷原样）——NewIconTipLayer 监听同名
 * 单例驱动提示剪辑的落位与回收。注意原文单例静态位名是 intence
 * （instance 的拼写错误，逐字保留）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipModel.as。
 * PORT-NOTE(命名)：原包 `mc.view.NewIconTip` 含大写开头包段，Haxe 把大写开头
 * 的 dot-path 段解析成模块名——任一引用形态全编译红（lessons #9
 * 「大写开头的包段」条、windowControl 同例）。包段整段小写，类名/
 * 文件名不动。
 */
@:keep
class NewIconTipModel extends EventDispatcher {
	// NewIconTipModel.as:8（原文拼写 intence）
	public static var intence:NewIconTipModel;

	// NewIconTipModel.as:10
	private var _data:Dynamic;

	// NewIconTipModel.as:12-15
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// NewIconTipModel.as:17-24
	public static function gi():NewIconTipModel {
		if (intence == null) {
			intence = new NewIconTipModel();
		}
		return intence;
	}

	// NewIconTipModel.as:26-32/:34-37
	public var Data(get, set):Dynamic;

	private function set_Data(param1:Dynamic):Dynamic {
		this._data = param1;
		var _loc2_:ViewEvent = new ViewEvent("NewIconTip");
		_loc2_.data = param1;
		dispatchEvent(_loc2_);
		return param1;
	}

	private function get_Data():Dynamic {
		return this._data;
	}
}
