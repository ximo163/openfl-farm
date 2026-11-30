package mc.view.farm;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import com.qzone.qui.controls.RadioButton;
import com.qzone.qui.makers.RadioGroup;
import common.INI;
import common.MaterialLib;
import mc.fBridge.EventRecorder;
import mc.model.MData;
import mc.view.common.BaseWindow;
import mc.view.common.ConfirmWindow;
import mc.view.farm.research.ResearchModel;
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
 * mc.view.farm.UpdataDen —— UpdataDen.as 逐句对应（issue #92 implement
 * 充真身）。8 级以上窝棚升级窗：金币/元宝双单选通道（money 足够 →
 * rbtnGold 亮且选中；不足 → 灰化 + 「您的金币不足，可以用元宝支付。」
 * ——仅 error 为空时写入）、denshedType isIn 预选覆写、iscold==1 翻倍
 * 文案（「对不起，您的等级不足。」不被覆写）、pic 名 ≤8 走 .jpg 否则
 * .png、iscold==1 时先弹翻倍确认 ConfirmWindow 再走 buyDenOrShed 的
 * rbtnQd.selected 分派 QD_BUY/GOLD_BUY。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/UpdataDen.as。
 *
 * PORT-NOTE(WControl 包名)：原文 import 是 `mc.view.main.WindowControl.
 * WControl`（段首大写）——本仓该类落在 `mc.view.main.windowControl`
 * （小写段，仓库先例），import 指向仓内真实包路径。
 * PORT-NOTE(FBridge 包名)：原文 `mc.FBridge.EventRecorder` 落
 * `mc.fBridge`（小写段先例）。
 * PORT-NOTE(Research 包名)：原文 `mc.view.farm.Research.ResearchModel`
 * 落 `mc.view.farm.research`（小写段先例）。
 * PORT-NOTE(动态键访问，:234-315)：`data["iscold"]`/`data["gold"]`/
 * `data["pic1"]` 等字符串键动态读走 Reflect.field；`hasOwnProperty` →
 * As3.hasProp；`int(...)`/`Number(...)` 强转走 As3.intOf/As3.floatOf
 * ——eval 的 Dynamic null 直算抛 Invalid operation（原版 AVM2 得
 * NaN/0），数值化封装同语义兜 NaN。`host["money"] >= gold` 的松散数
 * 值比较走 As3.floatOf 显数值化（eval 上字符串数值 Dynamic 比较
 * 不可靠，AVM2 松散转数值）。
 * PORT-NOTE(共享底件单存 bug，:348-364)：getTextDisabledFormat 与
 * getTextDefaultFormat 共用同一个 `textDefaultFormat` 底件字段——
 * setRaidoStyle 先调 getTextDefaultFormat 先初始化（0 色），后调
 * getTextDisabledFormat 因字段已非空直接返回同一份，8947848 灰件
 * 格式永不生效。原文 bug 照抄，不拆两个字段。
 * PORT-NOTE(远程 jpg/png Loader，:317-340)：双 pic 是远程位图非 swf
 * ——保留 `new Loader()` 不转 LocalSwfLoader（PackItem/UpgradeWindow
 * 同款先例）。
 * PORT-NOTE(箭图 Class 实例化，:328)：`new _loc6_(144,14)` 是对
 * getClass("up_jiantou") 位图类的构造——Type.createInstance(_,
 * [144,14]) 等价；真库绑定类未到时 eval/无库环境类解 null，原文
 * 同支即崩，照译不防。
 * PORT-NOTE(trace 直留，:305)：原文 substr 调试 trace 照留。
 * PORT-NOTE(_loc2_ 死件，:303)：`_loc2_ = INI.getInstance().data`
 * 赋后无消费——原文死变量照留（XML 型入 Dynamic）。
 * PORT-NOTE(Math.floor 串接，:265)：原版 Number 串接整数无损；Haxe
 * Math.floor 出 Int，Int+String 隐串接在 eval 编译不过——显式
 * Std.string 等价（整数格式一致）。
 */
@:keep
class UpdataDen extends BaseWindow {
	// UpdataDen.as:27-29
	public static final GOLD_BUY:String = "gold_buy";
	public static final QD_BUY:String = "qd_buy";

	// UpdataDen.as:31-55
	private var _upPic1:Loader;
	private var _upPic3:Bitmap;
	private var radioGroup:RadioGroup;
	private var _upPic2:Loader;
	private var confirmButton:LipiButton;
	private var errorText:TextField;
	private var rbtnQd:RadioButton;
	private var alertText:TextField;
	private var _confirmEnable:Bool = true;
	private var alertText2:TextField;
	private var rbtnGold:RadioButton;
	private var textDefaultFormat:TextFormat;
	private var _confirmFn:Dynamic;

	// UpdataDen.as:57-65
	public function new() {
		super();
		width = 390;
		height = 330;
		titleIMG = MaterialLib.getInstance().getClass("UpdataDenTile");
		windowName = "ConfirmWindow";
		mode = true;
	}

	// UpdataDen.as:67-74
	public var confirmEnable(get, set):Bool;

	private function set_confirmEnable(param1:Bool):Bool {
		if (this.confirmButton != null) {
			this.confirmButton.enable = param1;
		}
		this._confirmEnable = param1;
		return param1;
	}

	// UpdataDen.as:76-81（setRaidoStyle——typo 原文；三格式同一共享
	// 底件来源，见类头 PORT-NOTE）
	private function setRaidoStyle(param1:RadioButton):Void {
		param1.textDefaultFormat = this.getTextDefaultFormat();
		param1.textDisabledFormat = this.getTextDisabledFormat();
		param1.textSelectedFormat = this.getTextDefaultFormat();
	}

	// UpdataDen.as:83-175（init——alert/alert2/error 三文本 + 确定/取消
	// 双键 + 帮助链接文本 + 单选组装配 + setData 首跑）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		var _loc1_:TextFormat = null;
		this.alertText = new TextField();
		this.alertText.selectable = false;
		_loc1_ = new TextFormat("Verdana", 14, 6505509, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc1_.leading = 2;
		this.alertText.defaultTextFormat = _loc1_;
		this.alertText.width = width;
		this.alertText.height = 80;
		this.alertText.x = (width - this.alertText.width) / 2;
		this.alertText.y = 220;
		this.alertText.wordWrap = true;
		this.alertText.multiline = true;
		this.alertText.htmlText = "";
		addChild(this.alertText);
		this.alertText2 = new TextField();
		this.alertText2.selectable = false;
		_loc1_ = new TextFormat("Verdana", 12, 6505509, null, null, null, null, null, TextFormatAlign.LEFT);
		_loc1_.leading = 2;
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
		var _loc2_:TextFormat = new TextFormat("Verdana", 12, 15214632, null, null, null, null, null, TextFormatAlign.CENTER);
		_loc2_.leading = 8;
		this.errorText.defaultTextFormat = _loc2_;
		this.errorText.height = 80;
		this.errorText.x = (width - this.errorText.width) / 2;
		this.errorText.y = 260;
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
		var _loc4_:TextField = new TextField();
		_loc4_.selectable = false;
		_loc1_ = new TextFormat("Verdana", 12, 9791031, null, null, true, null, null, TextFormatAlign.LEFT);
		_loc1_.leading = 8;
		_loc4_.defaultTextFormat = _loc1_;
		_loc4_.width = 100;
		_loc4_.height = 80;
		_loc4_.x = 300;
		_loc4_.y = 285;
		_loc4_.autoSize = TextFieldAutoSize.LEFT;
		_loc4_.wordWrap = true;
		_loc4_.multiline = true;
		_loc4_.htmlText = "<a href='http://user.qzone.qq.com/1006666001/blog/1323777819' target='_blank'>查看升级帮助</a>";
		addChild(_loc4_);
		this.radioGroup = new RadioGroup();
		this.rbtnGold = new RadioButton();
		this.setRaidoStyle(this.rbtnGold);
		this.rbtnGold.x = 100;
		this.rbtnGold.y = this.alertText.y + 20;
		addChild(this.rbtnGold);
		this.rbtnQd = new RadioButton();
		this.setRaidoStyle(this.rbtnQd);
		this.rbtnQd.x = 210;
		this.rbtnQd.y = this.alertText.y + 20;
		addChild(this.rbtnQd);
		this.rbtnGold.selected = false;
		this.rbtnQd.selected = true;
		this.radioGroup.addTarget(this.rbtnGold);
		this.radioGroup.addTarget(this.rbtnQd);
		this.setData();
	}

	// UpdataDen.as:177-198（confirmButtonClick——iscold==1 先弹翻倍
	// 确认窗，否则直走 buyDenOrShed）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		var _loc2_:ConfirmWindow = null;
		if (this.confirmButton.enable == true) {
			if (Reflect.field(data, "iscold") == 1) {
				EventRecorder.pgvSendClick(EventRecorder.PGVID_DOUBLE_IN_PRICE);
				EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_DOUBLEINPRICE, 0);
				_loc2_ = new ConfirmWindow();
				_loc2_.title = "";
				_loc2_.width = 360;
				_loc2_.data = {"text": "您现在若连续升级，价格将翻倍（24小时后价格恢复）！是否确定？"};
				_loc2_.confirmFn = this.buyDenOrShed;
				WControl.open(_loc2_);
			} else {
				this.buyDenOrShed();
			}
		}
	}

	// UpdataDen.as:200-203
	public var confirmFn(get, set):Dynamic;

	private function set_confirmFn(param1:Dynamic):Dynamic {
		this._confirmFn = param1;
		return param1;
	}

	// UpdataDen.as:205-209
	override public function set_data(param1:Dynamic):Dynamic {
		super.data = param1;
		this.setData();
		return param1;
	}

	// UpdataDen.as:211-214
	private function cancelButtonClick(param1:MouseEvent):Void {
		WControl.close(this);
	}

	// UpdataDen.as:216-219
	private function get_confirmEnable():Bool {
		return this._confirmEnable;
	}

	// UpdataDen.as:221-224
	private function get_confirmFn():Dynamic {
		return this._confirmFn;
	}

	// UpdataDen.as:226-346（setData——text/error 文案填充 + 金币/元宝
	// 单选通道 + denshedType 预选覆写 + iscold 翻倍文案 + pic 名后缀
	// 分派与装卸）
	private function setData():Void {
		var _loc1_:Int = 0;
		var _loc2_:Dynamic = null;
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc5_:String = null;
		var _loc6_:Class<Dynamic> = null;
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
			_loc1_ = As3.intOf(Reflect.field(data, "gold"));
			this.rbtnGold.text = Std.string(Math.floor(As3.floatOf(Reflect.field(data, "gold")) / 10000)) + "万金币";
			this.rbtnQd.text = Reflect.field(data, "qd") + "元宝";
			if (As3.floatOf(Reflect.field(MData.getInstance().mainData.host, "money")) >= _loc1_) {
				this.rbtnGold.enabled = true;
				this.rbtnGold.selected = true;
				this.rbtnQd.selected = false;
			} else {
				this.rbtnGold.enabled = false;
				if (this.errorText.text == "") {
					this.errorText.text = "您的金币不足，可以用元宝支付。";
					this.errorText.x = (width - this.errorText.width) / 2;
				}
			}
			if (As3.truthy(Reflect.field(ResearchModel.gi().denshedType, "isIn"))) {
				if (As3.truthy(Reflect.field(ResearchModel.gi().denshedType, "useGold"))) {
					this.rbtnGold.selected = true;
					this.rbtnQd.selected = false;
				} else {
					this.rbtnGold.selected = false;
					this.rbtnQd.selected = true;
				}
			}
			if (Reflect.field(data, "iscold") == 1) {
				if (this.errorText.text != "对不起，您的等级不足。") {
					this.errorText.text = "现在若连续升级，价格翻倍（24小时后价格恢复）";
					this.errorText.x = (width - this.errorText.width) / 2;
				}
			}
			_loc2_ = INI.getInstance().data;
			_loc3_ = Reflect.field(data, "pic1");
			trace(_loc3_.substr(_loc3_.indexOf("_") + 2, _loc3_.length));
			if (As3.floatOf(_loc3_.substr(_loc3_.indexOf("_") + 2, _loc3_.length)) <= 8) {
				_loc4_ = GetCropID.getSwfUrl() + "farm/diy/" + Reflect.field(data, "pic1") + ".jpg";
			} else {
				_loc4_ = GetCropID.getSwfUrl() + "farm/diy/" + Reflect.field(data, "pic1") + ".png";
			}
			_loc5_ = GetCropID.getSwfUrl() + "farm/diy/" + Reflect.field(data, "pic2") + ".png";
			if (Reflect.field(data, "pic1") != null) {
				_loc6_ = cast MaterialLib.getInstance().getClass("up_jiantou");
				this._upPic1 = new Loader();
				this._upPic1.load(new URLRequest(_loc4_));
				addChild(this._upPic1);
				this._upPic1.x = 40;
				this._upPic1.y = 40;
				this._upPic2 = new Loader();
				this._upPic2.load(new URLRequest(_loc5_));
				addChild(this._upPic2);
				this._upPic2.x = 230;
				this._upPic2.y = 40;
				this._upPic3 = new Bitmap(cast(Type.createInstance(_loc6_, [144, 14]), BitmapData));
				addChild(this._upPic3);
				this._upPic3.x = 125;
				this._upPic3.y = 150;
			} else {
				this._upPic2 = new Loader();
				this._upPic2.load(new URLRequest(_loc5_));
				addChild(this._upPic2);
				this._upPic2.x = 125;
				this._upPic2.y = 40;
			}
		}
		if (this.confirmButton != null) {
			this.confirmButton.enable = this.confirmEnable;
		}
	}

	// UpdataDen.as:348-355（共享底件单存——见类头 PORT-NOTE，原文
	// bug 照抄不拆字段）
	private function getTextDisabledFormat():TextFormat {
		if (!As3.truthy(this.textDefaultFormat)) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 8947848, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// UpdataDen.as:357-364
	private function getTextDefaultFormat():TextFormat {
		if (!As3.truthy(this.textDefaultFormat)) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 0, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// UpdataDen.as:366-369
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// UpdataDen.as:371-384（buyDenOrShed——rbtnQd.selected 分派
	// QD_BUY/GOLD_BUY 后关窗）
	private function buyDenOrShed():Void {
		EventRecorder.pgvSendClick(EventRecorder.PGVID_DOUBLE_IN_PRICE_SURE);
		EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_DOUBLEINPRICE_SURE, 0);
		if (this.rbtnQd.selected) {
			this.confirmFn(UpdataDen.QD_BUY);
		} else {
			this.confirmFn(UpdataDen.GOLD_BUY);
		}
		WControl.close(this);
	}
}
