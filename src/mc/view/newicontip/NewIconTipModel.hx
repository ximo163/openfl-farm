package mc.view.newicontip;

import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;

/**
 * mc.view.NewIconTip.NewIconTipModel —— NewIconTipModel.as 的签名面 stub
 * （issue #93 write-tests；真身归本 issue「牧场主界面与入口接线」片）。
 * 新功能提示数据单例：Data setter 存值并向本单例派发 ViewEvent
 * （"NewIconTip"，data 载荷原样）——NewIconTipLayer 监听同名单例驱动
 * 提示剪辑的落位与回收。注意原文单例静态位名是 intence（instance 的
 * 拼写错误，逐字保留）。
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

	// NewIconTipModel.as:12-15（ctor 签名带 IEventDispatcher 默认参）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// NewIconTipModel.as:17-24
	public static function gi():NewIconTipModel {
		throw new openfl.errors.Error("not implemented");
	}

	// NewIconTipModel.as:26-32/:34-37（AS3 set/get Data 对——setter 存值
	// 后派 ViewEvent("NewIconTip")，data 载荷原样）
	public var Data(get, set):Dynamic;

	private function set_Data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	private function get_Data():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}
}
