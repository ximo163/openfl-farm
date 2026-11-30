package mc.view.farm;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.INI;
import common.MaterialLib;
import mc.view.common.BaseWindow;
import mc.view.main.windowControl.WControl;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Loader;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.farm.UpgradeWindow —— UpgradeWindow.as 逐句对应（issue #92
 * implement 充真身）。8 级以下窝棚扩建窗：confirmButtonClick 的
 * WControl.close + confirmFn() 无参直通、setData 的 text/error/pic
 * 填充（pic 恒 .jpg、up_jiantou 箭图于 x125 y195）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/UpgradeWindow.as。
 *
 * PORT-NOTE(WControl 包名)：原文 import 是 `mc.view.main.WindowControl.
 * WControl`（段首大写）——本仓该类落在 `mc.view.main.windowControl`
 * （小写段，仓库先例），import 指向仓内真实包路径。
 * PORT-NOTE(动态键访问)：`data["text"]`/`data["pic1"]` 等字符串键动态
 * 读写走 Reflect.field；`hasOwnProperty` → As3.hasProp。
 * PORT-NOTE(远程 jpg Loader，:200-221)：双 pic 是远程 jpg 位图非 swf
 * ——保留 `new Loader()` 不转 LocalSwfLoader（LocalSwfLoader 只映 swf
 * 库，PackItem 同款先例）。
 * PORT-NOTE(_loc1_ 死件，:160/:194)：`_loc1_ = INI.getInstance().data`
 * 赋后无消费——原文死变量照留（XML 型入 Dynamic）。
 * PORT-NOTE(箭图 Class 实例化，:210)：`new _loc4_(144,14)` 是对
 * getClass("up_jiantou") 位图类的构造——Type.createInstance(_, [144,14])
 * 等价；真库绑定类未到时 eval/无库环境类解 null，原文同支即崩，照译
 * 不防。
 */
@:keep
class UpgradeWindow extends BaseWindow {
	// UpgradeWindow.as:27-43
	private var _upPic1:Loader;
	private var _upPic3:Bitmap;
	private var _upPic2:Loader;
	private var confirmButton:LipiButton;
	private var errorText:TextField;
	private var _confirmFn:Dynamic;
	private var _confirmEnable:Bool = true;
	private var alertText:TextField;
	private var alertText2:TextField;

	// UpgradeWindow.as:45-52
	public function new() {
		super();
		width = 390;
		height = 310;
		titleIMG = MaterialLib.getInstance().getClass("AlertWindowTitle");
		windowName = "ConfirmWindow";
		mode = true;
	}

	// UpgradeWindow.as:54-61
	public var confirmEnable(get, set):Bool;

	private function set_confirmEnable(param1:Bool):Bool {
		if (this.confirmButton != null) {
			this.confirmButton.enable = param1;
		}
		this._confirmEnable = param1;
		return param1;
	}

	// UpgradeWindow.as:63-147（init——alert/alert2/error 三文本 + 确定/
	// 取消双键装配 + setData 首跑）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc1_:TextFormat = null;
		this.alertText = new TextField();
		this.alertText.selectable = false;
		_loc1_ = new TextFormat("Verdana", 14, 8999699, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc1_.leading = 8;
		this.alertText.defaultTextFormat = _loc1_;
		this.alertText.width = width - 60;
		this.alertText.height = 80;
		this.alertText.x = (width - this.alertText.width) / 2;
		this.alertText.y = 220;
		this.alertText.wordWrap = true;
		this.alertText.multiline = true;
		this.alertText.htmlText = "";
		addChild(this.alertText);
		this.alertText2 = new TextField();
		this.alertText2.selectable = false;
		_loc1_ = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc1_.leading = 8;
		this.alertText2.defaultTextFormat = _loc1_;
		this.alertText2.width = width;
		this.alertText2.height = 80;
		this.alertText2.x = (width - this.alertText2.width) / 2;
		this.alertText2.y = 165;
		this.alertText2.wordWrap = true;
		this.alertText2.multiline = true;
		this.alertText2.htmlText = "";
		addChild(this.alertText2);
		this.errorText = new TextField();
		this.errorText.autoSize = TextFieldAutoSize.LEFT;
		this.errorText.selectable = false;
		var _loc2_:TextFormat = new TextFormat("Verdana", 12, 10027008, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc2_.leading = 8;
		this.errorText.defaultTextFormat = _loc2_;
		this.errorText.height = 80;
		this.errorText.x = (width - this.errorText.width) / 2;
		this.errorText.y = 240;
		this.errorText.htmlText = "";
		addChild(this.errorText);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 45;
		this.confirmButton.label = "确定";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		var _loc3_:LipiButton = new LipiButton();
		_loc3_.bgAlpha = 0;
		_loc3_.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		_loc3_.width = 64;
		_loc3_.height = 25;
		_loc3_.x = width / 2 + 10;
		_loc3_.y = height - 45;
		_loc3_.label = "取消";
		_loc3_.textColor = 16777215;
		_loc3_.addEventListener(MouseEvent.CLICK, this.cancelButtonClick);
		addChild(_loc3_);
		this.setData();
	}

	// UpgradeWindow.as:149-153
	override public function set_data(param1:Dynamic):Dynamic {
		super.data = param1;
		this.setData();
		return param1;
	}

	// UpgradeWindow.as:155-162（confirmButtonClick——WControl.close +
	// confirmFn() 无参）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		if (this.confirmButton.enable == true) {
			WControl.close(this);
			this.confirmFn();
		}
	}

	// UpgradeWindow.as:164-167
	public var confirmFn(get, set):Dynamic;

	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}

	// UpgradeWindow.as:169-172
	private function cancelButtonClick(param1:MouseEvent):Void {
		WControl.close(this);
	}

	// UpgradeWindow.as:174-178
	private function get_confirmEnable():Bool {
		return this._confirmEnable;
	}

	// UpgradeWindow.as:180-183
	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	// UpgradeWindow.as:185-233（setData——text/error 文案填充 + pic 装卸：
	// pic1 非空双 jpg + 箭图三点式，pic1 null 单 pic2 居中）
	private function setData():Void {
		var _loc1_:Dynamic = null;
		var _loc2_:String = null;
		var _loc3_:String = null;
		var _loc4_:Class<Dynamic> = null;
		if (this.alertText != null && data != null) {
			if (As3.hasProp(data, "text")) {
				this.alertText.htmlText = Reflect.field(data, "text");
				this.alertText2.htmlText = Reflect.field(data, "text2");
			}
			if (As3.hasProp(data, "error")) {
				this.errorText.text = Reflect.field(data, "error");
				this.errorText.x = (width - this.errorText.width) / 2;
				this.alertText2.htmlText = Reflect.field(data, "text2");
			}
			if (As3.truthy(this._upPic1) && contains(this._upPic1)) {
				removeChild(this._upPic1);
				this._upPic1.unload();
				this._upPic1 = null;
			}
			if (As3.truthy(this._upPic2) && contains(this._upPic2)) {
				removeChild(this._upPic2);
				this._upPic2.unload();
				this._upPic2 = null;
			}
			if (As3.truthy(this._upPic3) && contains(this._upPic3)) {
				removeChild(this._upPic3);
				this._upPic3 = null;
			}
			_loc1_ = INI.getInstance().data;
			_loc2_ = GetCropID.getSwfUrl() + "farm/diy/" + Reflect.field(data, "pic1") + ".jpg";
			_loc3_ = GetCropID.getSwfUrl() + "farm/diy/" + Reflect.field(data, "pic2") + ".jpg";
			if (Reflect.field(data, "pic1") != null) {
				_loc4_ = cast MaterialLib.getInstance().getClass("up_jiantou");
				this._upPic1 = new Loader();
				this._upPic1.load(new URLRequest(_loc2_));
				addChild(this._upPic1);
				this._upPic1.x = 40;
				this._upPic1.y = 40;
				this._upPic2 = new Loader();
				this._upPic2.load(new URLRequest(_loc3_));
				addChild(this._upPic2);
				this._upPic2.x = 230;
				this._upPic2.y = 40;
				this._upPic3 = new Bitmap(cast(Type.createInstance(_loc4_, [144, 14]), BitmapData));
				addChild(this._upPic3);
				this._upPic3.x = 125;
				this._upPic3.y = 195;
			} else {
				this._upPic2 = new Loader();
				this._upPic2.load(new URLRequest(_loc3_));
				addChild(this._upPic2);
				this._upPic2.x = 125;
				this._upPic2.y = 40;
			}
		}
		if (this.confirmButton != null) {
			this.confirmButton.enable = this.confirmEnable;
		}
	}

	// UpgradeWindow.as:235-237
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}
}
