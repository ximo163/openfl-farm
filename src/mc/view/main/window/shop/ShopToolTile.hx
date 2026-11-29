package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiTile2;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.Sprite;

/**
 * mc.view.main.window.shop.ShopToolTile —— ShopToolTile.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。「食物」页签瓦件容器：LipiTile2
 * 排 ToolItem（5 列 90x98），dataLoading 错误/加载态，子件点击注册并开
 * ShopToolWindow。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopToolTile.as。
 *
 * write-tests stub：ctor 依赖 LipiTile2（eval 自加 #2024 撞库底座缺陷），
 * dataList/errText/loadingVisible 为忠实直译（trivial 透传，测试钉面）。
 */
@:keep
class ShopToolTile extends Sprite {
	// ShopToolTile.as:14-15
	private var dataLoading:DataLoading;
	private var tile:LipiTile2;

	// ShopToolTile.as:17-37
	public function new() {
		super();
		this.tile = new LipiTile2(ToolItem, 5, 90, 98, 23, 10);
		this.tile.addEventListener(ViewEvent.CHILD_CLICK, this.tileChildClick);
		this.tile.y = 1;
		this.tile.width = 480;
		this.tile.height = 300 + 30;
		this.tile.bgAlpha = 0;
		addChild(this.tile);
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = this.tile.width / 2;
		this.dataLoading.y = this.tile.height / 2;
		addChild(this.dataLoading);
	}

	// ShopToolTile.as:39-43
	public var dataList(get, set):Array<Dynamic>;

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.tile.dataList = param1;
		this.tile.resetSize();
		return param1;
	}

	// ShopToolTile.as:45-48
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	private function get_dataList():Array<Dynamic> {
		return this.tile.dataList;
	}

	// ShopToolTile.as:55-62
	private function tileChildClick(param1:ViewEvent):Void {
		var _loc2_:Dynamic = param1.data;
		WindowClassLib.register("ShopToolWindow", ShopToolWindow);
		var _loc3_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc3_.windowName = "ShopToolWindow";
		_loc3_.windowArgument = param1.data;
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}

	// ShopToolTile.as:64-68
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.tile.visible = !param1;
		return param1;
	}

	// ShopToolTile.as:70-75
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}
}
