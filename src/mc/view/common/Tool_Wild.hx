package mc.view.common;

import mc.view.farm.toolBar.ToolBase;

/**
 * mc.view.common.Tool_Wild —— Tool_Wild.as 的签名面 stub（跨切依赖：不在
 * spec/modules/pasture.json 清单——清单未收，但 ToolBar.as:52/:331 的
 * 野生动物工具槽直接引用，属编译必需的依赖面，issue #92 write-tests
 * 立）。ctor 取 "Wild_Animal_Icon" 素材挂身；actived setter 是野兽活动
 * 图标换装链（野生片待译）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/common/Tool_Wild.as。
 */
@:keep
class Tool_Wild extends ToolBase {
	// Tool_Wild.as:16
	public static var _canReleaseNum:Int;

	// Tool_Wild.as:18
	private var _t:Dynamic;

	// Tool_Wild.as:20-25（ctor——素材链属野生片）
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// Tool_Wild.as:27-87（actived——换装链，野生片待译）
	public var actived(never, set):String;

	private function set_actived(param1:String):String {
		throw new openfl.errors.Error("not implemented");
	}
}
