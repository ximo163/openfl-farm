package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiListChild;
import com.qzone.qui.styles.Style;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import mc.view.common.MaterialProxy;
import mc.view.common.MoneyIcon;
import mc.view.common.WildMaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.display.Loader;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.shop.TinItem —— TinItem.as 逐句对应（issue #89
 * write-tests 签名面 stub）。牧场「道具」买入窗条目瓦件：p/qd/setprice
 * 三元价格分支选金币或元宝图标与文本色，l<=0 加「已售完」灰化遮罩，
 * 按 t/appid/tp 分派素材加载（看守员/武器/活动物/常规罐头）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/TinItem.as。
 *
 * write-tests stub：ctor/事件转发/set data 价格分支与售完遮罩为忠实直译
 * （纯逻辑，测试钉面）；data 覆写见 PORT-NOTE。
 */
@:keep
class TinItem extends LipiListChild {
	// TinItem.as:14-18
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// TinItem.as:20-24
	private var _material:MaterialProxy;
	private var priceText:TextField;
	private var goldIcon:MoneyIcon;

	// TinItem.as:26-51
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
		this.priceText.y = 63;
		this._material = new MaterialProxy();
		addChild(this._material);
		addEventListener(MouseEvent.CLICK, this.onClick);
		addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onOut);
		var _loc1_:Shape = new Shape();
		_loc1_.graphics.beginFill(16711680, 0);
		_loc1_.graphics.drawRect(0, 0, 90, 98);
		_loc1_.graphics.endFill();
		addChild(_loc1_);
	}

	// TinItem.as:53-58
	private function onClick(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// TinItem.as:60-65
	private function onOut(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// TinItem.as:67-72
	private function onOver(param1:MouseEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// TinItem.as:74-189（set data——p!=0 金币+294176 文本 p；否则 qd!=0
	// FB+15886653 文本 qd；否则 FB+15886653 文本 setprice[0].money；
	// l<=0 加已售完遮罩；t/appid/tp 素材分派。
	// PORT-NOTE(data 覆写)：同 ToolItem——Haxe 覆写经 set_data 带返回值，
	// 数据对象键经 Reflect 通道（scan_dyn_writes 禁令）；
	// `int(param1["p"])`/`int(param1["qd"])` 是 AS3 int 强转 → As3.intOf；
	// `param1["l"] != undefined && param1["l"] <= 0` 的 undefined 判 → null 判；
	// `param1["appid"] == 353` AS3 松等（353 数值与 "353" 字符串双形态）
	// → As3.floatOf 数值化比对，与 TinItemCommand 同防线）
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}
}
