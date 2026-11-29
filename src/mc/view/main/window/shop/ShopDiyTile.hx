package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiTile2;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.main.windowControl.WControl;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.shop.ShopDiyTile —— ShopDiyTile.as 逐句对应（issue #89
 * write-tests 签名面 stub）。「装饰」页签瓦件容器：LipiTile2 排 ShopDiyItem
 * （2 列 222x210），updateShopDiyTile 按 itemId 匹配给已购买条目打标，
 * 「查看我的装饰」链开 diy 窗并关 shop。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopDiyTile.as。
 *
 * write-tests stub：ctor 依赖 LipiTile2（eval 撞库底座缺陷），
 * updateShopDiyTile/errText/loadingVisible/dataList 为忠实直译（纯逻辑，
 * 测试钉面）。
 * PORT-NOTE(setTimeout)：AS3 flash.utils.setTimeout → As3.setTimeout（无参
 * 闭包，Cursor 先例）——`setTimeout(this.tile.resetSize,200)` 与
 * `setTimeout(WControl.closeForName,0,"shop")` 均包一层转发。
 */
@:keep
class ShopDiyTile extends Sprite {
	// ShopDiyTile.as:18-24
	private var alertTxt2:TextField = new TextField();
	private var dataLoading:DataLoading;
	private var tile:LipiTile2;
	private var alertTxt3:TextField = new TextField();

	// ShopDiyTile.as:26-71
	public function new() {
		var _loc1_:TextFormat = null;
		super();
		this.tile = new LipiTile2(ShopDiyItem, 2, 222, 180 + 30, 20, 0);
		this.tile.y = 25;
		this.tile.width = 473;
		this.tile.height = 278 + 30;
		this.tile.bgAlpha = 0;
		this.tile.addEventListener(ViewEvent.CHILD_CLICK, this.tileChildClick);
		addChild(this.tile);
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = this.tile.width / 2;
		this.dataLoading.y = this.tile.height / 2;
		addChild(this.dataLoading);
		_loc1_ = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
		this.alertTxt2.backgroundColor = 16777176;
		this.alertTxt2.background = true;
		this.alertTxt2.width = 478;
		this.alertTxt2.height = 18;
		this.alertTxt2.selectable = false;
		addChild(this.alertTxt2);
		this.alertTxt2.defaultTextFormat = _loc1_;
		this.alertTxt2.htmlText = "购买牧场装饰，打造属于自己的个性化牧场。";
		_loc1_ = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "left");
		this.alertTxt3.width = 100;
		this.alertTxt3.height = 18;
		this.alertTxt3.y = 302 + 30;
		this.alertTxt3.x = 12;
		this.alertTxt3.selectable = false;
		addChild(this.alertTxt3);
		this.alertTxt3.defaultTextFormat = _loc1_;
		this.alertTxt3.htmlText = "<a href='event:a'><b>查看我的装饰</b</a>";
		this.alertTxt3.addEventListener(MouseEvent.CLICK, this.openMyDiyWindow);
	}

	// ShopDiyTile.as:73-76
	public var dataList(get, set):Array<Dynamic>;

	private function get_dataList():Array<Dynamic> {
		return this.tile.dataList;
	}

	// ShopDiyTile.as:78-106（updateShopDiyTile——嵌套循环：tile 每个
	// ShopDiyItem 的 data.itemId 与 param1 各条 itemId 相等即
	// updateHaveBuyIcon(true) 并 break。
	// PORT-NOTE：`int(_loc4_.data["itemId"])` 是 AS3 int 强转 → As3.intOf；
	// `param1[_loc7_]["itemId"] == _loc5_` AS3 松等 → As3.floatOf 数值化；
	// tile 子件按名/索引取出是 DisplayObject——`as ShopDiyItem` 判型后 data
	// 经 Reflect 通道（scan_dyn_writes 禁令））
	public function updateShopDiyTile(param1:Array<Dynamic>):Void {
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		var _loc4_:ShopDiyItem = null;
		var _loc5_:Int = 0;
		var _loc6_:Int = 0;
		var _loc7_:Int = 0;
		if (this.tile != null) {
			_loc2_ = this.tile.numChildren;
			_loc3_ = As3.intOf(param1.length);
			_loc6_ = 0;
			while (_loc6_ < _loc2_) {
				var _child:Dynamic = this.tile.getChildAt(_loc6_);
				_loc4_ = Std.isOfType(_child, ShopDiyItem) ? cast _child : null;
				_loc5_ = As3.intOf(Reflect.field(_loc4_.data, "itemId"));
				_loc7_ = 0;
				while (_loc7_ < _loc3_) {
					if (As3.floatOf(Reflect.field(param1[_loc7_], "itemId")) == _loc5_) {
						_loc4_.updateHaveBuyIcon(true);
						break;
					}
					_loc7_++;
				}
				_loc6_++;
			}
		}
	}

	// ShopDiyTile.as:108-111
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// ShopDiyTile.as:113-117
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.tile.visible = !param1;
		return param1;
	}

	// ShopDiyTile.as:119-124
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.tile.dataList = param1;
		// PORT-NOTE(setTimeout)：AS3 `setTimeout(this.tile.resetSize,200)`——
		// 函数引用+延时，Haxe 包一层无参闭包经 shim.As3（见类头 PORT-NOTE）
		As3.setTimeout(function():Void {
			this.tile.resetSize();
		}, 200);
		return param1;
	}

	// ShopDiyTile.as:133-139
	private function tileChildClick(param1:ViewEvent):Void {
		WindowClassLib.register("ShopDiyWindow", ShopDiyWindow);
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.windowName = "ShopDiyWindow";
		_loc2_.windowArgument = param1.data;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopDiyTile.as:141-147（openMyDiyWindow——开 diy 窗 tabSelected:0，
	// 0ms 后关 shop；非 me 时 setUser()）
	private function openMyDiyWindow(param1:MouseEvent):Void {
		WControl.openForName("diy", {"tabSelected": 0});
		// PORT-NOTE(setTimeout)：AS3 `setTimeout(WControl.closeForName,0,"shop")`
		// ——带参函数引用延时调用，Haxe 包一层转发（shim.As3 通道）
		As3.setTimeout(function():Void {
			WControl.closeForName("shop");
		}, 0);
		if (!MData.getInstance().mainData.me) {
			Command.getInstance().mainCommand.setUser();
		}
	}
}
