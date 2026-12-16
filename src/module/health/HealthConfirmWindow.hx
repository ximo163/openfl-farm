package module.health;

import com.qzone.qui.controls.Button;
import common.Language;
import common.misc.Utils;
import common.view.window.ConfirmWindow;
import interfaces.IMsgCenter;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * module.health.HealthConfirmWindow —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/module/health/HealthConfirmWindow.as
 * （104 行；行号注释指该文件），规格 spec/modules/quickshoot-ui.json
 * （health 族类条目）。健康模式二次确认窗：继承 ConfirmWindow 只改装配——
 * init 双按钮重摆（y 用 height-45、文本固定「确定」/「取消」不查语言表），
 * setData 自建居中正文（Verdana 14 色 3355443 leading 10，两遍 TextFormat
 * 逐字重复）按 text/confirmFn 数据键填充。
 *
 * PORT-NOTE：`data["text"] != undefined` 的键存在判 → As3.hasProp
 * （WarehouseController 先例）；`data["text"] || ""` → As3.or；
 * `data["confirmFn"] as Function` 的 as 强转（Function 是顶层函数型——
 * Haxe 无对应类型，目标槽 _confirmFn 本就是 Dynamic，直取 Reflect.field
 * 语义同）；`!_alertText.parent` 的对象真值 → parent == null 判。
 */
@:keep
class HealthConfirmWindow extends ConfirmWindow {
	// HealthConfirmWindow.as:17-26
	public function new(param1:IMsgCenter) {
		super(param1);
		title = Reflect.field(Language.L, "HM_TITLE");
		windowName = "__INNER_WINDOW_HEALTH_CONFIRM__";
		mode = true;
		_hideIcon = true;
		_confirmEnable = true;
		_confirmFn = null;
	}

	// HealthConfirmWindow.as:28-48（override init：只摆双按钮，不建正文——
	// 正文在 setData 按需建；基类私有成员子类可见照译）
	override private function init():Void {
		_confirmButton = new Button();
		_confirmButton.defaultSkin = Utils.getClass("ButtonOrange");
		_confirmButton.width = 64;
		_confirmButton.height = 25;
		_confirmButton.x = width / 2 - _confirmButton.width - 10;
		_confirmButton.y = height - 45;
		_confirmButton.text = "确定";
		_confirmButton.addEventListener(MouseEvent.CLICK, confirmButtonClick);
		addChild(_confirmButton);
		_cancelButton = new Button();
		_cancelButton.defaultSkin = Utils.getClass("ButtonBlue");
		_cancelButton.width = 64;
		_cancelButton.height = 25;
		_cancelButton.x = width / 2 + 10;
		_cancelButton.y = height - 45;
		_cancelButton.text = "取消";
		_cancelButton.addEventListener(MouseEvent.CLICK, cancelButtonClick);
		addChild(_cancelButton);
	}

	// HealthConfirmWindow.as:50-100。两遍 TextFormat 构造逐字重复（原文
	// _loc1_/_loc2_ 同参——leading 10 与基类的 8 不同）；data 键读走
	// hasProp/Reflect.field 通道（见类头）
	override private function setData():Void {
		var _loc1_:TextFormat = null;
		var _loc2_:TextFormat = null;
		if (data != null) {
			if (_alertText == null) {
				_alertText = new TextField();
				_alertText.selectable = false;
				_loc1_ = new TextFormat("Verdana", 14, 3355443, null, null, null, null, null, TextFormatAlign.CENTER);
				_loc1_.leading = 10;
				_alertText.defaultTextFormat = _loc1_;
				_alertText.width = width - 18;
				_alertText.height = 80;
				_alertText.wordWrap = true;
				_alertText.multiline = true;
				addChild(_alertText);
			}
			if (_alertText.parent == null) {
				_alertText.autoSize = TextFieldAutoSize.LEFT;
				_alertText.selectable = false;
				_loc2_ = new TextFormat("Verdana", 14, 3355443, null, null, null, null, null, TextFormatAlign.CENTER);
				_loc2_.leading = 10;
				_alertText.defaultTextFormat = _loc2_;
				_alertText.width = width - 18;
				_alertText.wordWrap = true;
				_alertText.multiline = true;
				addChild(_alertText);
			}
			if (As3.hasProp(data, "text")) {
				_alertText.htmlText = As3.or(Reflect.field(data, "text"), "");
				_alertText.height = _alertText.textHeight + 10;
				_alertText.x = (width - _alertText.width) / 2;
			}
			if (As3.hasProp(data, "confirmFn")) {
				_confirmFn = Reflect.field(data, "confirmFn");
			} else {
				_confirmFn = null;
			}
		}
		if (_confirmButton != null) {
			_confirmButton.enabled = confirmEnable;
		}
	}
}
