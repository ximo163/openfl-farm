package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.view.ViewEvent;
import mc.view.common.AddButtonWindow;
import openfl.events.MouseEvent;

/**
 * mc.view.main.window.shop.PreviewBackWindow —— PreviewBackWindow.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。装饰预览期的「取消预览」浮动小窗：
 * 160x80 非模态，closeHandler 额外派 "showWindow" 并 preview(null)。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/PreviewBackWindow.as。
 *
 * write-tests stub：ctor/closeHandler/confirmButtonClick/backShop 忠实直译
 * （closeHandler 的派单链是纯逻辑钉面：super 关窗 + ViewEvent("showWindow")
 * + mainCommand.preview(null)）。
 */
@:keep
class PreviewBackWindow extends AddButtonWindow {
	// PreviewBackWindow.as:13-37
	public function new() {
		var _loc1_:LipiButton = null;
		super();
		this.width = 160;
		this.height = 80;
		this.mode = false;
		titleIMG = MaterialLib.getInstance().getClass("CancelViewTitle");
		_loc1_ = new LipiButton();
		_loc1_.bgAlpha = 0;
		_loc1_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		_loc1_.width = 64;
		_loc1_.height = 25;
		_loc1_.x = width / 2 - _loc1_.width / 2;
		_loc1_.y = height - 20;
		_loc1_.label = "取消预览";
		_loc1_.textColor = 16777215;
		_loc1_.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(_loc1_);
	}

	// PreviewBackWindow.as:39-44（closeHandler——super 关窗后派 "showWindow"
	// 事件并 mainCommand.preview(null)；派单链是纯逻辑钉面）
	override private function closeHandler():Void {
		super.closeHandler();
		ViewControl.getInstance().dispatchEvent(new ViewEvent("showWindow"));
		Command.getInstance().mainCommand.preview(null);
	}

	// PreviewBackWindow.as:46-49
	private function backShop():Void {
		this.closeHandler();
	}

	// PreviewBackWindow.as:51-54
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		this.closeHandler();
	}
}
