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

	// ShopDiyItem.as:36-61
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

	// ShopDiyItem.as:63-68
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// ShopDiyItem.as:70-106（updateHaveBuyIcon——true 且未建：建渐变圆角矩形
	// 遮罩 + 「已购买」文本 y8；未上树则上树 y60。false 且已上树：拆并置 null）
	public function updateHaveBuyIcon(param1:Bool):Void {
		var _loc2_:TextField = null;
		var _loc3_:TextFormat = null;
		if (param1) {
			if (this._haveBuyIcon == null) {
				this._haveBuyIcon = new Sprite();
				this._haveBuyIcon.mouseEnabled = false;
				this._haveBuyIcon.mouseChildren = false;
				this._haveBuyIcon.graphics.beginGradientFill(GradientType.LINEAR, [10797638, 10797638], [0.6, 0.6], [0, 255]);
				this._haveBuyIcon.graphics.drawRoundRect(5, 0, width - 12, 40, 10, 10);
				this._haveBuyIcon.graphics.endFill();
				_loc2_ = new TextField();
				_loc2_.width = width;
				_loc2_.height = 40;
				_loc3_ = new TextFormat("微软雅黑", 20, 16777215);
				_loc3_.align = "center";
				_loc3_.bold = true;
				_loc2_.defaultTextFormat = _loc3_;
				_loc2_.text = "已购买";
				this._haveBuyIcon.addChild(_loc2_);
				_loc2_.y = 8;
			}
			if (this._haveBuyIcon.parent == null) {
				addChild(this._haveBuyIcon);
				this._haveBuyIcon.y = 60;
			}
		} else if (this._haveBuyIcon != null && this._haveBuyIcon.parent != null) {
			removeChild(this._haveBuyIcon);
			this._haveBuyIcon = null;
		}
	}

	// ShopDiyItem.as:108-113
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopDiyItem.as:115-141（set data——空值守卫在 super.data 之前；
	// price>0 加金币行；FBPrice>0&&YFBPrice>0 加元宝行（price>0 时先 <br>），
	// 含 `(VIP价 "+YFBPrice+" )`。
	// PORT-NOTE(data 覆写)：Haxe 覆写经 set_data 带返回值（LipiListChild.data
	// 是访问器，PackItem 先例）；数据对象键经 Reflect 通道（scan_dyn_writes
	// 禁令）；`param1["price"] > 0` 等 AS3 松等比较 → As3.floatOf 数值化；
	// 原版 `<font/>` 笔误照译（:130）；
	// `_loc3_ as Sprite` 失配-null → isOfType 门 + 直取（lessons #7））
	override public function set_data(param1:Dynamic):Dynamic {
		if (!As3.truthy(param1)) {
			return param1;
		}
		super.set_data(param1);
		var _loc2_:Loader = new Loader();
		addChild(_loc2_);
		_loc2_.load(new URLRequest(GetCropID.getShopDiyUrl(Std.string(Reflect.field(data, "itemId")))));
		var _matLine:Dynamic = MaterialLib.getInstance().getMaterial("DiyLine");
		var _loc3_:Sprite = Std.isOfType(_matLine, Sprite) ? cast _matLine : null;
		addChild(_loc3_);
		var _loc4_:String = "";
		if (As3.floatOf(Reflect.field(param1, "price")) > 0) {
			_loc4_ += "<font color='#cc3300'>金币 <font/><font color='#f2693d'>" + Reflect.field(param1, "price") + "</font> ";
		}
		if (As3.floatOf(Reflect.field(param1, "FBPrice")) > 0 && As3.floatOf(Reflect.field(param1, "YFBPrice")) > 0) {
			if (As3.floatOf(Reflect.field(param1, "price")) > 0) {
				_loc4_ += "<br>";
			}
			_loc4_ += "<font color='#895313'>元宝 </font><font color='#f2693d'>" + Reflect.field(param1, "FBPrice") + "</font> <font color='#f39800'>(VIP价 " + Reflect.field(param1, "YFBPrice") + " )</font>";
		}
		this.priceText.htmlText = _loc4_;
		return param1;
	}

	// ShopDiyItem.as:143-149（:147 双重自赋值是反编译伪影，值不变——照译单赋值）
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = Reflect.field(data, "itemName") + "\n" + "可得经验：" + Reflect.field(data, "exp");
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}
}
