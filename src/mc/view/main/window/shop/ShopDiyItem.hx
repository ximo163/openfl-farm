package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiListChild;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import mc.view.common.MaterialProxy;
import mc.view.common.MoneyIcon;
import mc.view.farm.GetCropID;
import openfl.display.GradientType;
import openfl.display.Loader;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.shop.ShopDiyItem —— ShopDiyItem.as 逐句对应（issue #89
 * write-tests 签名面 stub）。牧场「装饰」买入窗条目瓦件：价格文本按
 * price/FBPrice/YFBPrice 组金币/元宝双行，updateHaveBuyIcon 建/拆「已购买」
 * 渐变遮罩。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopDiyItem.as。
 *
 * write-tests stub：ctor/事件转发/updateHaveBuyIcon/set data 价格文本为忠实
 * 直译（纯逻辑，测试钉面）；data 覆写见 PORT-NOTE。
 */
@:keep
class ShopDiyItem extends LipiListChild {
	// ShopDiyItem.as:15-19
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// ShopDiyItem.as:21-27
	private var _material:MaterialProxy;
	private var priceText:TextField;
	private var _haveBuyIcon:Sprite;
	private var goldIcon:MoneyIcon;

	// ShopDiyItem.as:29-54
	public function new() {
		super();
		this.buttonMode = true;
		this.useHandCursor = true;
		this.priceText = new TextField();
		this.priceText.defaultTextFormat = new TextFormat("Verdana", 12, null, true, null, null, null, null, TextFormatAlign.LEFT, null, null, null, 5);
		this.priceText.selectable = false;
		this.priceText.width = 200;
		this.priceText.autoSize = TextFieldAutoSize.LEFT;
		this.priceText.multiline = true;
		addChild(this.priceText);
		this.priceText.x = 0;
		this.priceText.y = 157;
		this._material = new MaterialProxy();
		addChild(this._material);
		addEventListener(MouseEvent.CLICK, this.onClick);
		addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onOut);
		var _loc1_:Shape = new Shape();
		_loc1_.graphics.beginFill(16711680, 0);
		_loc1_.graphics.drawRect(0, 0, 10, 1);
		_loc1_.graphics.endFill();
		_loc1_.y = 100;
		addChild(_loc1_);
	}

	// ShopDiyItem.as:56-61
	private function onClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyItem.as:63-92（updateHaveBuyIcon——true 且未建：建渐变圆角矩形
	// 遮罩 + 「已购买」文本 y8；未上树则上树 y60。false 且已上树：拆并置 null）
	public function updateHaveBuyIcon(param1:Bool):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyItem.as:94-99
	private function onOut(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyItem.as:101-133（set data——price>0 加金币行；FBPrice>0&&YFBPrice>0
	// 加元宝行（price>0 时先 <br>），含 `(VIP价 "+YFBPrice+" )`。
	// PORT-NOTE(data 覆写)：Haxe 覆写经 set_data 带返回值（LipiListChild.data
	// 是访问器，PackItem 先例）；数据对象键经 Reflect 通道（scan_dyn_writes
	// 禁令）；`param1["price"] > 0` 等 AS3 松等比较 → As3.floatOf 数值化）
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyItem.as:135-140
	private function onOver(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
