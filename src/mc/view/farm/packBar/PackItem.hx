package mc.view.farm.packBar;

import com.qzone.qui.controls.listClasses.ListItemRenderer;
import common.MaterialLib;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.MaterialLoaderProxy;
import mc.view.common.MaterialProxy;
import mc.view.common.WildMaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.MouseEvent;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.GlowFilter;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.farm.packBar.PackItem —— PackItem.as 逐句对应（issue #92
 * implement 充真身）。背包瓦片：data setter 的 lock 滤镜/监听摘除与类型
 * 分派（9 窝棚图标/12 科研件/2|7_34 灰卡/typeP==1 道具图/10 野生武器）、
 * setAmount 右下数量角标、CHILD_CLICK/OVER/OUT 冒泡转派。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/PackItem.as。
 *
 * PORT-NOTE(动态键访问)：`_data["type"]`/`value["cId"]` 等数据对象字符
 * 串键读 → Reflect.field；`hasOwnProperty` → As3.hasProp；`int(x)`/
 * String(x) 强转 → As3.intOf/Std.string。
 * PORT-NOTE(appid 宽松等值)：`_data["type"]=="9"`/`value["appid"]=="353"`
 * 是 AS3 动态一侧的宽松 ==（数值 353 亦真）→ As3.eqString（FRequest
 * 同款先例）。
 * PORT-NOTE(远程图 Loader)：typeP==1 支的道具 jpg 是远程位图非 swf——
 * 保留 `new Loader()` 不转 LocalSwfLoader（LocalSwfLoader 只映 swf 库）。
 */
@:keep
class PackItem extends ListItemRenderer {
	// PackItem.as:27-37
	private var house:MovieClip;
	private var lib:MaterialLib = MaterialLib.getInstance();
	private var amountText:TextField;
	private var childObjcet:MaterialLoaderProxy;
	private var wp:WildMaterialLoaderProxy;
	private var childObjcet2:MaterialProxy;

	// PackItem.as:39-51（ctor——三代理件 + 鼠标面 + 三监听）
	public function new(param1:Int) {
		super(param1);
		buttonMode = true;
		useHandCursor = true;
		mouseChildren = false;
		addEventListener(MouseEvent.CLICK, this.childClick);
		addEventListener(MouseEvent.ROLL_OVER, this.childOver);
		addEventListener(MouseEvent.ROLL_OUT, this.childOut);
		this.childObjcet = new MaterialLoaderProxy();
		this.childObjcet2 = new MaterialProxy();
		this.wp = new WildMaterialLoaderProxy();
	}

	// PackItem.as:53-58
	private function childOut(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OUT, true);
		_loc2_.data = _data;
		dispatchEvent(_loc2_);
	}

	// PackItem.as:60-63
	override public function get_data():Dynamic {
		return _data;
	}

	// PackItem.as:65-70
	private function childClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = _data;
		dispatchEvent(_loc2_);
	}

	// PackItem.as:72-90（onMaterialLoadOk——type "9" 窝棚图标挂右下）
	private function onMaterialLoadOk(param1:Event):Void {
		if (As3.eqString(Reflect.field(_data, "type"), "9")) {
			this.mouseChildren = true;
			this.mouseEnabled = true;
			if (GetCropID.getHouse(Std.string(Reflect.field(_data, "tId"))) == "窝") {
				this.house = cast MaterialLib.getInstance().getMaterial("HouseIcon1");
			} else {
				this.house = cast MaterialLib.getInstance().getMaterial("HouseIcon2");
			}
			addChild(this.house);
			this.house.x = 1;
			this.house.y = 46;
		}
	}

	// PackItem.as:92-95（init——只摘监听不 super——原文如此）
	override private function init():Void {
		this.removeEvent();
	}

	// PackItem.as:97-179（data setter——id 取位 cId 优先 tId 兜底；lock
	// 摘监听 + lockFilter；类型分派：9 动物代理/12 科研件/2|7_34 灰卡/
	// typeP==1 道具图/默认 childObjcet2；10&&appid 353 武器件；amount 角标）
	override public function set_data(param1:Dynamic):Dynamic {
		var type:Int = 0;
		var id:Int = 0;
		var _mc:MovieClip = null;
		var cardMc:MovieClip = null;
		var loader:Loader = null;
		var value:Dynamic = param1;
		_data = value;
		type = 0;
		id = 0;
		if (As3.hasProp(value, "type")) {
			type = As3.intOf(Reflect.field(value, "type"));
		}
		if (As3.hasProp(value, "cId")) {
			id = As3.intOf(Reflect.field(value, "cId"));
		} else if (As3.hasProp(value, "tId")) {
			id = As3.intOf(Reflect.field(value, "tId"));
		}
		if (As3.truthy(this.house) && contains(this.house)) {
			removeChild(this.house);
		}
		if (As3.hasProp(value, "lock")) {
			removeEventListener(MouseEvent.CLICK, this.childClick);
			this.filters = cast MainData.lockFilter;
		} else {
			this.filters = null;
			addEventListener(MouseEvent.CLICK, this.childClick);
		}
		if (Std.string(type) == "9") {
			this.childObjcet.addEventListener(Event.COMPLETE, this.onMaterialLoadOk);
			this.childObjcet.addEventListener("animal_error", this.onMaterialLoadError);
			this.childObjcet.setContent(Std.string(type), id);
			addChild(this.childObjcet);
		} else if (Std.string(type) == "12") {
			_mc = cast MaterialLib.getInstance().getMaterial("Tool_12_" + id);
			addChild(_mc);
		} else if (Std.string(type) == "2" || Std.string(type) == "7" && id == 34) {
			cardMc = cast MaterialLib.getInstance().getMaterial("Tool_2_" + id);
			addChild(cardMc);
			cardMc.filters = [new ColorMatrixFilter([
				0.3, 0.6, 0.082, 0, 0, 0.3, 0.6, 0.082, 0, 0, 0.3, 0.6, 0.082, 0, 0, 0, 0, 0, 1, 0
			])];
		} else if (Reflect.field(value, "typeP") == 1) {
			loader = new Loader();
			loader.load(new URLRequest(GetCropID.getSwfUrl() + "farm/tools/prop_" + Reflect.field(value, "cId") + ".jpg"));
			addChild(loader);
		} else {
			// PORT-NOTE(闭包未用参数)：原文匿名 function():void 无参——Haxe
			// 事件监听签名须收参数，补 param1（FarmLandController.hx:542 同款先例）。
			this.childObjcet2.addEventListener(IOErrorEvent.IO_ERROR, function(param1:Event):Void {
				this.mouseEnabled = false;
				this.mouseChildren = true;
			});
			this.childObjcet2.setContent(Std.string(type), id);
			addChild(this.childObjcet2);
		}
		if (Std.string(type) == "10" && As3.eqString(Reflect.field(value, "appid"), "353")) {
			this.wp.setContent("weapon", As3.intOf(Reflect.field(value, "tId")), {"type": "Small"});
			this.wp.hideBg();
			addChild(this.wp);
			this.filters = cast MainData.lockFilter;
		}
		if (As3.hasProp(value, "amount")) {
			this.setAmount(As3.intOf(Reflect.field(value, "amount")));
		}
		return param1;
	}

	// PackItem.as:181-200（setAmount——右下数量角标：embedFontA/12/
	// 8999699/RIGHT、宽 30 高 16、x=61-textWidth-5、y=61-height、白 Glow）
	public function setAmount(param1:Int):Void {
		if (this.amountText == null) {
			this.amountText = new TextField();
			this.amountText.defaultTextFormat = new TextFormat("embedFontA", 12, 8999699, null, null, null, null, null, TextFormatAlign.RIGHT);
			this.amountText.embedFonts = true;
			this.amountText.width = 30;
			this.amountText.height = 16;
			this.amountText.autoSize = TextFieldAutoSize.LEFT;
			this.amountText.text = Std.string(param1);
			this.amountText.selectable = false;
			this.amountText.mouseEnabled = false;
		}
		this.amountText.text = Std.string(param1);
		this.amountText.x = 61 - this.amountText.textWidth - 5;
		this.amountText.y = 61 - this.amountText.height;
		addChild(this.amountText);
		this.amountText.filters = [new GlowFilter(16777215, 1, 2, 2, 10, 2)];
	}

	// PackItem.as:202-206
	private function onMaterialLoadError(param1:Event):Void {
		this.mouseChildren = false;
		this.mouseEnabled = false;
	}

	// PackItem.as:208-213
	private function childOver(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_OVER, true);
		_loc2_.data = _data;
		dispatchEvent(_loc2_);
	}
}
