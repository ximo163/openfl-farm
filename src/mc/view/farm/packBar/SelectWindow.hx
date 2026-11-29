package mc.view.farm.packBar;

import mc.view.common.BaseWindow;

/**
 * mc.view.farm.packBar.SelectWindow —— SelectWindow.as 的最小签名面 stub
 * （issue #91 后续模块依赖：原类 414 loc 是牧草数量选择窗——步进器/
 * 步数封顶/黄钻购买链，属主归「食物/背包条」片待译）。GrassCutter
 * 只消费 ctor + data setter + confirmFn setter + WControl.open 链，
 * 落签名面保持调用形态。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/SelectWindow.as。
 */
@:keep
class SelectWindow extends BaseWindow {
	// SelectWindow.as:47-53（backing——_confirmFn/_confirmEnable 私有字段）
	private var _confirmFn:Dynamic;
	private var _confirmEnable:Bool = true;

	// SelectWindow.as:56-63（ctor——宽 376 高 345 模态窗，stub 期直透
	// super 不进显示链）
	public function new() {
		super();
		throw new openfl.errors.Error("not implemented");
	}

	// SelectWindow.as:309-317（confirmFn 存取）
	public var confirmFn(get, set):Dynamic;

	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}
}
