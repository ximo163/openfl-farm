package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiListChild;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import mc.view.common.MaterialProxy;
import mc.view.common.MoneyIcon;
import openfl.display.Shape;
import openfl.events.MouseEvent;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.shop.ToolItem —— ToolItem.as 逐句对应（issue #89
 * write-tests 签名面 stub）。牧场「食物」买入窗条目瓦件：按 FBPrice 是否
 * 为 0 切金币/元宝图标与价格文本色，setContent 装素材。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ToolItem.as。
 *
 * write-tests stub：ctor/事件转发/set data 的价格图标分支为忠实直译
 * （纯逻辑，测试钉面）；data 覆写见 PORT-NOTE。
 */
@:keep
class ToolItem extends LipiListChild {
	// ToolItem.as:13-17
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// ToolItem.as:19-23
	private var _material:MaterialProxy;
	private var priceText:TextField;
	private var goldIcon:MoneyIcon;

	// ToolItem.as:25-52
	public function new() {
		super();
		this.buttonMode = true;
		this.useHandCursor = true;
		this.priceText = new TextField();
		this.priceText.defaultTextFormat = new TextFormat("Verdana", 11, 294176, true, null, null, null, null, TextFormatAlign.LEFT);
		this.priceText.selectable = false;
		this.priceText.width = 45;
		this.priceText.height = 23;
		addChild(this.priceText);
		this.priceText.x = 27;
		this.priceText.y = 65;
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

	// ToolItem.as:54-59
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// ToolItem.as:61-66
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ToolItem.as:68-73
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = Reflect.field(data, "tName");
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ToolItem.as:75-128（set data——FBPrice==0 金币+294176 文本 price，
	// 否则 FB+15886653 文本 FBPrice；goldIcon 缺型重建。
	// PORT-NOTE(data 覆写)：Haxe 覆写须带返回值、经 set_data 通道——
	// LipiListChild.data 是 (get,set) 访问器，PackItem.as 同款先例；
	// 数据对象键经 Reflect 通道读取（scan_dyn_writes 禁令——data 是
	// Dynamic 匿名对象）；`int(param1["FBPrice"])` 是 AS3 int 强转 → As3.intOf）
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		var _loc2_:TextField = new TextField();
		_loc2_.autoSize = TextFieldAutoSize.LEFT;
		_loc2_.htmlText = "<font color='#048020'>0级</font>";
		_loc2_.selectable = false;
		addChild(_loc2_);
		_loc2_.x = 1;
		_loc2_.y = 44;
		_loc2_.filters = [new GlowFilter(16777215, 1, 4, 4, 3, 1, false, false)];
		if (As3.intOf(Reflect.field(param1, "FBPrice")) == 0) {
			if (this.goldIcon == null) {
				this.goldIcon = new MoneyIcon();
				addChild(this.goldIcon);
			} else if (this.goldIcon.type != MoneyIcon.GOLD) {
				removeChild(this.goldIcon);
				this.goldIcon = null;
				this.goldIcon = new MoneyIcon();
				addChild(this.goldIcon);
			}
			this.priceText.defaultTextFormat = new TextFormat("Verdana", 11, 294176, true, null, null, null, null, TextFormatAlign.LEFT);
			// price/FBPrice 服务端 JSON 是数值（qf_jsonCode 无引号整数）——
			// AVM 的 TextField.text 赋值隐式 toString，Haxe 须显式
			// Std.string（数值直赋 setter 抛 Unexpected value）
			this.priceText.text = Std.string(Reflect.field(param1, "price"));
		} else {
			if (this.goldIcon == null) {
				this.goldIcon = new MoneyIcon(MoneyIcon.FB);
				addChild(this.goldIcon);
			} else if (this.goldIcon.type != MoneyIcon.FB) {
				removeChild(this.goldIcon);
				this.goldIcon = null;
				this.goldIcon = new MoneyIcon(MoneyIcon.FB);
				addChild(this.goldIcon);
			}
			this.priceText.defaultTextFormat = new TextFormat("Verdana", 11, 15886653, true, null, null, null, null, TextFormatAlign.LEFT);
			this.priceText.text = Std.string(Reflect.field(param1, "FBPrice"));
		}
		this.goldIcon.x = -5;
		this.goldIcon.y = 65;
		this._material.setContent(Reflect.field(param1, "type"), As3.intOf(Reflect.field(param1, "tId")));
		return param1;
	}
}
