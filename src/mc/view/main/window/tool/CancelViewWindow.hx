package mc.view.main.window.tool;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.view.common.BaseWindow;
import mc.view.farm.WhistleManager;
import mc.view.main.windowControl.WControl;
import mc.view.main.cursor.Cursor;
import openfl.events.MouseEvent;
import shim.As3;

/**
 * mc.view.main.window.tool.CancelViewWindow —— CancelViewWindow.as
 * 逐句对应（issue #92 implement 充真身）。队形预览取消窗：确认键回开
 * WhistleToolWindow（data 取 toolData.viewWhistleData）、停队形、自闭、
 * 清 mpData。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/tool/CancelViewWindow.as。
 *
 * PORT-NOTE(WControl 包名)：原文 import 是 `mc.view.main.WindowControl.
 * WControl`（段首大写）——本仓该类落在 `mc.view.main.windowControl`
 * （小写段，仓库先例，FFDec 导出段大小写两见），import 指向仓内真实
 * 包路径。
 */
@:keep
class CancelViewWindow extends BaseWindow {
	// CancelViewWindow.as:22
	private var confirmButton:LipiButton;

	// CancelViewWindow.as:24-31
	public function new() {
		super();
		width = 160;
		height = 80;
		titleIMG = MaterialLib.getInstance().getClass("CancelViewTitle");
		windowName = "CancelViewWindow";
		mode = true;
	}

	// CancelViewWindow.as:33-49（init——确认钮装配 + setData）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width / 2;
		this.confirmButton.y = height - 20;
		this.confirmButton.label = "取消预览";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		this.setData();
	}

	// CancelViewWindow.as:51-54
	private function onRollOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
	}

	// CancelViewWindow.as:56-76（confirmButtonClick——回开设置窗/停队形/
	// 自闭/清 mpData）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:WhistleToolWindow = null;
		var _loc4_:WindowEvent = null;
		if (this.confirmButton.enable == true) {
			_loc2_ = MData.getInstance().toolData.viewWhistleData;
			_loc3_ = new WhistleToolWindow();
			_loc3_.data = _loc2_;
			WControl.open(_loc3_);
			WhistleManager.getInstance().stop();
			_loc4_ = new WindowEvent(WindowEvent.CLOSE);
			_loc4_.window = this;
			ViewControl.getInstance().dispatchEvent(_loc4_);
			if (As3.truthy(MData.getInstance().toolData.mpData)) {
				MData.getInstance().toolData.mpData = null;
			}
		}
	}

	// CancelViewWindow.as:78-81
	private function onRollOver(param1:MouseEvent):Void {
		Cursor.useSystem(true);
	}

	// CancelViewWindow.as:83-86
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// CancelViewWindow.as:88-92
	override public function set_data(param1:Dynamic):Dynamic {
		super.data = param1;
		this.setData();
		return param1;
	}

	// CancelViewWindow.as:94-99
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// CancelViewWindow.as:101-107（data 空早退——原文即空体）
	private function setData():Void {
		if (data == null) {
			return;
		}
	}
}
