package mc.view.main.window.shop;

import common.MaterialLib;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * mc.view.main.window.shop.ErrorText —— ErrorText.as 逐句对应（issue #89
 * write-tests 签名面 stub）。店铺错误提示条：套 "ErrorTips" 素材，text
 * setter 空串隐藏/非空显示并按文本宽高撑 bg；ctor param1=false 隐去第 0
 * 个子件（背景）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ErrorText.as。
 *
 * write-tests stub：ctor 依赖素材（getMaterial("ErrorTips") 须有 errorTxt/bg
 * 子件）——eval 无素材即 NPE，故 ctor 忠实直译但测试经素材假域注入驱动；
 * text/showBackGround setter 忠实直译（纯逻辑，测试钉面）。
 * PORT-NOTE（动态子件访问）：`_error.errorTxt`/`_error.bg` 是素材剪辑的
 * 时间轴具名子件——经 shim.As3.childOf 取出再处理（scan_dyn_writes 禁令：
 * Dynamic 接收者字段裸写在 cpp 抛 Invalid field）。
 */
@:keep
class ErrorText extends Sprite {
	// ErrorText.as:9
	private var _error:MovieClip;

	// ErrorText.as:11-39
	public function new(param1:Bool = true) {
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		var _loc4_:DisplayObject = null;
		super();
		var _mat:Dynamic = MaterialLib.getInstance().getMaterial("ErrorTips");
		this._error = Std.isOfType(_mat, MovieClip) ? cast _mat : null;
		cast(shim.As3.childOf(this._error, "errorTxt"), TextField).selectable = false;
		cast(shim.As3.childOf(this._error, "errorTxt"), TextField).autoSize = TextFieldAutoSize.LEFT;
		cast(shim.As3.childOf(this._error, "errorTxt"), TextField).defaultTextFormat = new TextFormat("Verdana", 12, 13382400, null, null, null,
			null, null, TextFormatAlign.LEFT);
		cast(shim.As3.childOf(this._error, "errorTxt"), TextField).text = "";
		if (param1 == false) {
			_loc2_ = this._error.numChildren;
			_loc3_ = 0;
			while (_loc3_ < _loc2_) {
				_loc4_ = this._error.getChildAt(_loc3_);
				if (_loc3_ == 0) {
					_loc4_.visible = false;
				}
				_loc3_++;
			}
		}
		addChild(this._error);
	}

	// ErrorText.as:41-54（showBackGround setter——逐子件把第 0 个 visible
	// 置 param1）
	public var showBackGround(never, set):Bool;

	private function set_showBackGround(param1:Bool):Bool {
		var _loc4_:DisplayObject = null;
		var _loc2_:Int = this._error.numChildren;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_) {
			_loc4_ = this._error.getChildAt(_loc3_);
			if (_loc3_ == 0) {
				_loc4_.visible = param1;
			}
			_loc3_++;
		}
		return param1;
	}

	// ErrorText.as:56-75（text 存取——setter："" 隐否则显；errorTxt.htmlText
	// 写入；bg.width=errorTxt.width+30、bg.height=errorTxt.height+10）
	public var text(get, set):String;

	private function set_text(param1:String):String {
		if (param1 == "") {
			this.visible = false;
		} else {
			this.visible = true;
		}
		cast(shim.As3.childOf(this._error, "errorTxt"), TextField).htmlText = param1;
		cast(shim.As3.childOf(this._error, "bg"), DisplayObject).width = cast(shim.As3.childOf(this._error, "errorTxt"), TextField).width + 30;
		cast(shim.As3.childOf(this._error, "bg"), DisplayObject).height = cast(shim.As3.childOf(this._error, "errorTxt"), TextField).height + 10;
		return param1;
	}

	private function get_text():String {
		return cast(shim.As3.childOf(this._error, "errorTxt"), TextField).text;
	}
}
