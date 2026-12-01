package mc.view.main.leftInfo;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.view.common.BaseWindow;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.leftInfo.REGiftWindow —— REGiftWindow.as 逐句对应
 * （issue #93）。活动卡收获回赠窗：380x300 mode 窗，directionText/
 * vipText 双 htmlText 懒写（字段在才写）、giftSprite 素材格 +
 * giftName 居中红字、确定钮（ButtonOrange 皮肤 bgAlpha 0），
 * setPostion 流式重排（拼写照抄——position 缺 i）+ height 依内容
 * 回涨。与 common.view.window.REGiftWindow 是两个类（main3 侧同名窗），
 * 本类是 Master2 牧场侧件。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/REGiftWindow.as。
 * PORT-NOTE（动态键读）：giftItem["eType"]/["eParam"]/param1["direction"]
 * 等 Object 键读 → Reflect.field 链（Dynamic 字符串键下标在 cpp 上是
 * 非法通道，CLAUDE.md 扫描分流）；`|| "活动卡片"` → As3.or（空串/null
 * 皆落默认）。
 */
@:keep
class REGiftWindow extends BaseWindow {
	// REGiftWindow.as:18-36
	private var _giftItem:Dynamic;
	private var _confirmHandler:Dynamic;
	private var _directionText:String;
	private var directionTextField:TextField;
	private var giftSprite:MaterialLoaderProxy;
	private var confirmButton:LipiButton;
	private var _giftData:Dynamic;
	private var _vipText:String = "";
	private var giftNameTextField:TextField;
	private var tipsTextField:TextField;

	// REGiftWindow.as:38-45
	public function new() {
		super();
		width = 380;
		height = 300;
		mode = true;
		this.init();
	}

	// REGiftWindow.as:47-50
	public var giftItem(get, set):Dynamic;

	private function set_giftItem(param1:Dynamic):Dynamic {
		this._giftItem = param1;
		return param1;
	}

	// REGiftWindow.as:52-55/:136-143
	public var directionText(get, set):String;

	private function get_directionText():String {
		return this._directionText;
	}

	private function set_directionText(param1:String):String {
		this._directionText = param1;
		if (this.directionTextField != null) {
			this.directionTextField.htmlText = param1;
		}
		return param1;
	}

	// REGiftWindow.as:57-120（init 逐字——三文本框格式（Verdana 12：
	// 8999699 行距 8 折行 340 宽 / 16711680 行距 5 居中 / 10027008 行距
	// 5 折行 340 宽）、素材格水平居中、确定钮 ButtonOrange 皮肤 bgAlpha 0
	// 65x25 置底；尾段三门：directionText+giftItem 齐才写 htmlText
	// （**giftItem 空时 directionText 不进文本框**——原文门序 quirks
	// 逐字）、vipText 非 null 写（空串初值也写——原文如此）、giftItem
	// 支建素材格与卡片名）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.directionTextField = new TextField();
		this.directionTextField.selectable = false;
		var _loc1_:TextFormat = new TextFormat("Verdana", 12, 8999699);
		_loc1_.leading = 8;
		this.directionTextField.defaultTextFormat = _loc1_;
		this.directionTextField.width = 340;
		this.directionTextField.wordWrap = true;
		this.directionTextField.multiline = true;
		this.directionTextField.x = 25;
		this.directionTextField.y = 40;
		this.directionTextField.autoSize = TextFieldAutoSize.LEFT;
		addChild(this.directionTextField);
		this.giftSprite = new MaterialLoaderProxy();
		this.giftSprite.x = Math.floor((width - this.giftSprite.width) / 2);
		addChild(this.giftSprite);
		this.giftNameTextField = new TextField();
		this.giftNameTextField.selectable = false;
		this.giftNameTextField.wordWrap = true;
		this.giftNameTextField.multiline = false;
		var _loc2_:TextFormat = new TextFormat("Verdana", 12, 16711680);
		_loc2_.leading = 5;
		_loc2_.align = TextFormatAlign.CENTER;
		this.giftNameTextField.defaultTextFormat = _loc2_;
		this.giftNameTextField.autoSize = TextFieldAutoSize.LEFT;
		addChild(this.giftNameTextField);
		this.tipsTextField = new TextField();
		this.tipsTextField.selectable = false;
		this.tipsTextField.width = 340;
		this.tipsTextField.x = 25;
		var _loc3_:TextFormat = new TextFormat("Verdana", 12, 10027008);
		_loc3_.leading = 5;
		this.tipsTextField.defaultTextFormat = _loc3_;
		this.tipsTextField.wordWrap = true;
		this.tipsTextField.multiline = true;
		this.tipsTextField.autoSize = TextFieldAutoSize.LEFT;
		addChild(this.tipsTextField);
		this.confirmButton = new LipiButton();
		this.confirmButton.bgAlpha = 0;
		this.confirmButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
		this.confirmButton.width = 65;
		this.confirmButton.height = 25;
		this.confirmButton.x = (width - this.confirmButton.width) / 2;
		this.confirmButton.y = height - 40;
		this.confirmButton.label = "确定";
		this.confirmButton.textColor = 16777215;
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
		if (this.directionText != null && As3.truthy(this.giftItem)) {
			this.directionTextField.htmlText = this.directionText;
		}
		if (this.vipText != null) {
			this.tipsTextField.htmlText = this.vipText;
		}
		if (As3.truthy(this.giftItem)) {
			this.giftSprite.setContent(Reflect.field(this.giftItem, "eType"), As3.intOf(Reflect.field(this.giftItem, "eParam")));
			this.giftNameTextField.text = As3.or(GetCropID.idToCardName(Reflect.field(this.giftItem, "eParam")), "活动卡片");
		}
		this.setPostion();
	}

	// REGiftWindow.as:122-125
	public var confirmHandler(never, set):Dynamic;

	private function set_confirmHandler(param1:Dynamic):Dynamic {
		this._confirmHandler = param1;
		return param1;
	}

	// REGiftWindow.as:127-134
	private function confirmButtonClick(param1:MouseEvent):Void {
		closeHandler();
		if (this._confirmHandler != null) {
			var fn:Dynamic = this._confirmHandler;
			fn();
		}
	}

	// REGiftWindow.as:145-152/:178-181
	public var vipText(get, set):String;

	private function set_vipText(param1:String):String {
		this._vipText = param1;
		if (this.tipsTextField != null) {
			this.tipsTextField.htmlText = param1;
		}
		return param1;
	}

	private function get_vipText():String {
		return this._vipText;
	}

	// REGiftWindow.as:154-157
	private function get_giftItem():Dynamic {
		return this._giftItem;
	}

	// REGiftWindow.as:159-171（setPostion——原文拼写（position 缺 i）
	// 照抄；_giftItem 空早退；流式重排：素材格贴描述文本下 +10、名
	// 居中贴格下 +5、tips 贴格下 +25、height 回涨后确定钮贴底）
	private function setPostion():Void {
		if (!As3.truthy(this._giftItem)) {
			return;
		}
		this.giftSprite.y = this.directionTextField.y + this.directionTextField.height + 10;
		this.giftNameTextField.x = Math.floor((width - this.giftNameTextField.width) / 2);
		this.giftNameTextField.y = this.giftSprite.y + this.giftSprite.height + 5;
		this.tipsTextField.y = this.giftSprite.y + this.giftSprite.height + 25;
		height = this.tipsTextField.y + this.tipsTextField.height + 50;
		this.confirmButton.y = height - 40;
	}

	// REGiftWindow.as:173-176/:183-193（giftData setter——direction/item
	// 双键灌入 + tipsText hasOwnProperty 门，setter 链二次触发
	// setPostion）
	public var giftData(get, set):Dynamic;

	private function get_giftData():Dynamic {
		return this._giftData;
	}

	private function set_giftData(param1:Dynamic):Dynamic {
		this._giftData = param1;
		this.directionText = Reflect.field(param1, "direction");
		this.giftItem = Reflect.field(param1, "item");
		if (As3.hasProp(param1, "tipsText")) {
			this.vipText = Reflect.field(param1, "tipsText");
		}
		this.setPostion();
		return param1;
	}
}
