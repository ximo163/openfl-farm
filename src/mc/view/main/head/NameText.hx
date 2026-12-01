package mc.view.main.head;

import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.farm.GetCropID;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.filters.BitmapFilter;
import openfl.filters.GlowFilter;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.NavigateToURL;

/**
 * mc.view.main.head.NameText —— NameText.as 逐句对应（issue #93）。
 * 玩家昵称文本 + VIP 钻标：text setter 懒建文本框（GlowFilter 白描边/
 * Verdana 12 3355443），含 < 或 > 时过 GetCropID.formatString 后写
 * htmlText；vip setter 按素材类名取 VipL* 位图类建 16x13 钻标 Sprite
 * （名 "vip"，挂翻转提示与点击跳 vip 页），**素材类缺失时早退且
 * _vip 不写**（原文逐字 quirks）；清 vip 时只摘 bitmap 不摘
 * vipDiamond 壳（同 quirks）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/NameText.as。
 *
 * PORT-NOTE(navigateToURL)：tools.php?mod=vip 外链 → shim.NavigateToURL
 * （CLAUDE.md 平台差异胶水；ResearchAnimalWin:199 同款先例——原文无第二
 * 参，window 默认）。
 */
@:keep
class NameText extends Sprite {
	// NameText.as:188-196
	private var _text:String = "";
	private var _vipBitmap:Bitmap;
	private var _textField:TextField;
	private var vipDiamond:Sprite;
	private var _vip:String = "";

	// NameText.as:198-201
	public function new() {
		super();
	}

	// NameText.as:203-208
	private function hideVipTip():Void {
		var _loc1_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc1_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc1_);
	}

	// NameText.as:210-213
	private function _MOUSE_OUT(param1:MouseEvent):Void {
		this.hideVipTip();
	}

	// NameText.as:215-222
	private function setVipPosition():Void {
		if (this._vipBitmap != null && this._textField != null) {
			this._vipBitmap.x = this._textField.width + 5;
			this._vipBitmap.y = 3;
		}
	}

	// NameText.as:224-227
	public var text(get, set):String;

	private function get_text():String {
		return this._text;
	}

	// NameText.as:229-248（懒建文本框：GlowFilter(16777215,1,3,3,7)、
	// 不可选、autoSize LEFT、Verdana 12 3355443；<> 任一含 → formatString）
	private function set_text(param1:String):String {
		this._text = param1;
		if (this._textField == null) {
			this._textField = new TextField();
			this._textField.filters = cast([new GlowFilter(16777215, 1, 3, 3, 7)] : Array<BitmapFilter>);
			this._textField.selectable = false;
			this._textField.autoSize = TextFieldAutoSize.LEFT;
			this._textField.defaultTextFormat = new TextFormat("Verdana", 12, 3355443);
			addChild(this._textField);
		}
		var _loc2_:String = Std.string(param1);
		if (_loc2_.indexOf("<") != -1 || _loc2_.indexOf(">") != -1) {
			_loc2_ = GetCropID.formatString(_loc2_);
		}
		this._textField.htmlText = _loc2_;
		this.setVipPosition();
		return param1;
	}

	// NameText.as:250-257
	private function dispatchData(param1:MouseEvent):Void {
		if (param1.target.name == "vip") {
			NavigateToURL.navigateToURL(new URLRequest("tools.php?mod=vip"));
			return;
		}
	}

	// NameText.as:259-265
	private function _MOUSE_OVER(param1:MouseEvent):Void {
		if (param1.target.name == "vip") {
			this.showVipTip();
		}
	}

	// NameText.as:267-308/:318-321（vip setter 三支逐字——空串清 bitmap
	// 不摘壳；异名换标：摘旧、取类、**类缺失早退且 _vip 不写**（下文
	// 同名校验将反复重试），16x13 位图 + vip 壳挂三监听；同名只复位；
	// 三支走完统一写 _vip）
	public var vip(get, set):String;

	private function set_vip(param1:String):String {
		var _loc2_:Class<Dynamic> = null;
		var _loc3_:BitmapData = null;
		if (param1 == "" || param1 == null) {
			if (this._vipBitmap != null) {
				this.vipDiamond.removeChild(this._vipBitmap);
				this._vipBitmap = null;
			}
		} else if (param1 != this._vip) {
			if (this._vipBitmap != null) {
				this.vipDiamond.removeChild(this._vipBitmap);
				this._vipBitmap = null;
			}
			_loc2_ = cast MaterialLib.getInstance().getClass(param1);
			if (_loc2_ == null) {
				return param1;
			}
			_loc3_ = cast Type.createInstance(_loc2_, [16, 13]);
			this._vipBitmap = new Bitmap(_loc3_);
			this.vipDiamond = new Sprite();
			this.vipDiamond.name = "vip";
			this.vipDiamond.addChild(this._vipBitmap);
			this.vipDiamond.buttonMode = true;
			this.vipDiamond.addEventListener(MouseEvent.ROLL_OVER, this._MOUSE_OVER);
			this.vipDiamond.addEventListener(MouseEvent.ROLL_OUT, this._MOUSE_OUT);
			this.vipDiamond.addEventListener(MouseEvent.CLICK, this.dispatchData);
			addChild(this.vipDiamond);
			this.setVipPosition();
		} else if (this._vipBitmap != null) {
			this.setVipPosition();
		}
		this._vip = param1;
		return param1;
	}

	private function get_vip():String {
		return this._vip;
	}

	// NameText.as:310-316
	private function showVipTip():Void {
		var _loc1_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc1_.tipType = "MouseTip";
		_loc1_.tipArgument = "点击查看VIP特权详情";
		ViewControl.getInstance().dispatchEvent(_loc1_);
	}
}
