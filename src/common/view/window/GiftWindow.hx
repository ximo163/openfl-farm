package common.view.window;

import com.qzone.qui.containers.HBox;
import com.qzone.qui.controls.Button;
import com.qzone.qui.core.Align;
import com.qzone.utils.AlignUtil;
import com.qzone.utils.DisplayUtil;
import common.Consts;
import common.Language;
import common.Session;
import common.Settings;
import common.misc.QzoneJSAPI;
import common.misc.Utils;
import entities.Player;
import interfaces.IMsgCenter;
import module.FarmApplication;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;
import shim.QQOutlets;

/**
 * common.view.window.GiftWindow —— 新手/每日/登录礼包窗，GiftWindow.as（460 行）
 * 的 1:1 翻译（issue #125），替换 #7 时代的闭包 stub。窗体链消费点：ShortcutBar
 * 收到 mod=Feast&act=getPackageList 应答后 openWindow(Consts.WINDOW_NAME_GIFT,
 * data)（WindowLayer 经 Type.createInstance(cls,[m_msgCenter]) 构造、addPopUp
 * 触发 init、再 win.data=param2 驱动本类 setData）；GiftItem 条目瓦件是
 * issue #124 交付的真身。
 *
 * ctor 签名保持原版 `new(param1:IMsgCenter)` 无默认值（#8 教训：WindowLayer 恒
 * 传 msgCenter，测试显式传 null）。
 *
 * init() 不调 super.init()——AS3 原文如此（:197-263）：皮肤/尺寸链由
 * ADDED_TO_STAGE 的 BaseWindow.initalize → super.init() 非虚直落父链补齐
 * （BaseWindow.hx :49-57 注，两段式初始化）。
 *
 * 语言差异（PORT-NOTE 集中列，正文逐字照抄原文）：
 * - ExternalInterface.call("window.open", …) → QQOutlets.call（shim/QQOutlets.hx：
 *   独立部署不做 QQ 宿主调用，ShopView.onNavigateToURL/FriendsView 同款出口）。
 * - `super.data`/`super.title` 直译（AS3 编译语义与 this 同；Haxe 亦编译）。
 * - `hasOwnProperty`（匿名 JSON 数据）→ Reflect.hasField（BaseWindow.set_data
 *   先例）；`is Array` → Std.isOfType；`as Function` → isFunction 三元
 *   （ValidateCodeWindow 先例）；`as SimpleButton`/`as FarmApplication` →
 *   isOfType ? cast : null（AlertWindow 局部缩写先例）；`new cls(13,10)` →
 *   Type.createInstance（Button/RedUpWindow 先例）。
 * - AS3 `for each (x in null 数组)` 0 次迭代：Haxe 迭代 null 数组抛 Null Access
 *   （eval 探针实测），判空后再迭代；`for-in` 对原始值 0 次迭代（无配置时
 *   Settings.getCardsGameReward 返回 ""）：eval 的 Reflect.fields("") 会翻出
 *   String 的 length 字段（探针实测），滤原始值后再迭代。
 * - Dynamic 上的 `>`/`*`（cardsGameReward 的 growTime 比较与产量乘积）：AS3 按
 *   Number() 参与运算（undefined→NaN、NaN>x 判 false），eval 对 null 操作数抛
 *   Invalid operation（As3.intSub 同注），用 As3.floatOf 复刻。
 * - `!= undefined` → `!= null`（AS3 宽松等价，ContentWindow/Player 先例）。
 */
@:keep
class GiftWindow extends BaseWindow {
	// GiftWindow.as:29-55（私有字段声明逐字；_giftData/isVipYear 原文声明后除 ctor
	// 赋 null 外无引用，照抄保留）
	private var _giftItemList:Array<Dynamic>;

	private var _confirmHandler:Dynamic;

	private var directionTextField:TextField;

	private var _giftData:Dynamic;

	private var vipIconSprite:Sprite;

	private var renewalSprite:SimpleButton;

	private var _vipGiftItemList:Array<Dynamic>;

	private var confirmButton:Button;

	private var _tip:String;

	private var vipGiftList:HBox;

	private var giftList:HBox;

	private var vipTextField:TextField;

	private var isVipYear:Bool;

	private var txt:TextField;

	// GiftWindow.as:57-67
	public function new(param1:IMsgCenter) {
		super(param1);
		width = 440;
		height = 330;
		mode = true;
		title = Reflect.field(Language.L, "礼包");
		windowName = Consts.WINDOW_NAME_GIFT;
		this._confirmHandler = null;
		this._giftData = null;
	}

	// GiftWindow.as:69-75
	public var vipText(never, set):String;

	private function set_vipText(param1:String):String {
		if (this.vipTextField != null) {
			this.vipTextField.htmlText = "<font size=\"12\">" + param1 + "</font>";
		}
		return param1;
	}

	// GiftWindow.as:77-104（big 支探 super.data；removeAllElements 无条件先行）
	public var giftItemList(never, set):Array<Dynamic>;

	private function set_giftItemList(param1:Array<Dynamic>):Array<Dynamic> {
		var _loc4_:GiftItem = null;
		var _loc5_:Dynamic = null;
		var _loc2_:Dynamic = super.data;
		if (_loc2_ == null) {
			return param1;
		}
		var _loc3_:Bool = false;
		if (Reflect.hasField(_loc2_, "big") == true && Reflect.field(_loc2_, "big") == true) {
			_loc3_ = true;
		}
		this._giftItemList = param1;
		if (this.giftList != null) {
			this.giftList.removeAllElements();
			this.giftList.height = _loc3_ ? 150 : 100;
			_loc4_ = null;
			// PORT-NOTE: AS3 `for each (x in null)` 0 次迭代（缺 item 键时
			// setData 送 null 进来），Haxe 迭代 null 数组抛 Null Access，判空后再迭代
			if (param1 != null) {
				for (_loc5_ in param1) {
					_loc4_ = new GiftItem(_loc3_);
					_loc4_.data = _loc5_;
					this.giftList.addElement(_loc4_);
				}
			}
		}
		return param1;
	}

	// GiftWindow.as:106-110
	public override function onEffectEnd():Void {
		_recenter = true;
		super.onEffectEnd();
	}

	// GiftWindow.as:112-127
	private function setYellowInfo(param1:String):Void {
		DisplayUtil.removeChild(this, this.renewalSprite);
		DisplayUtil.removeChild(this, this.vipIconSprite);
		if (As3.parseInt(param1) > 0 && As3.parseInt(param1) <= 7) {
			addChild(this.renewalSprite);
			addChild(this.vipIconSprite);
		} else {
			DisplayUtil.removeChild(this, this.renewalSprite);
			DisplayUtil.removeChild(this, this.vipIconSprite);
		}
		this.setSize();
	}

	// GiftWindow.as:129-156（cardsGameGift 的作物悬停 tip；模板字面逐字照抄）
	private function addMouseEventTip(param1:String):Void {
		var _loc3_:String = null;
		if (this.txt != null) {
			DisplayUtil.removeChild(this, this.txt);
			this.txt.removeEventListener(MouseEvent.ROLL_OVER, this.tipTxtRollOver);
			this.txt.removeEventListener(MouseEvent.ROLL_OUT, this.tipTxtRollOut);
		}
		this.txt = new TextField();
		this.txt.selectable = false;
		this.txt.width = 100;
		this.txt.height = 100;
		this.txt.addEventListener(MouseEvent.ROLL_OVER, this.tipTxtRollOver);
		this.txt.addEventListener(MouseEvent.ROLL_OUT, this.tipTxtRollOut);
		addChild(this.txt);
		this._tip = "作物类型：@harvestTimes季作物<br/>成熟时间：<font color='#339933'> <b>@growTime</b> </font>小时<br/>预计产量：<font color='#339933'> <b>@output</b> </font>个<br/>果实售价：金币<font color='#FF6600'> <b>@sale</b> </font><br/>预计收入：金币<font color='#FF6600'> <b>@outputMoney</b> </font><br/>收获经验：<font color='#FF6600'> <b>@exp</b> </font>/季<br/>种植等级：<font color='#339933'> <b>@level</b> </font> 级";
		var _loc2_:Dynamic = Settings.getInstance().getCardsGameReward(param1);
		// `_loc2_["growTime"] > 1000`：键缺位 undefined→NaN 判 false（floatOf 复刻，
		// 见类头注）
		if (As3.floatOf(Reflect.field(_loc2_, "growTime")) > 1000) {
			Reflect.setField(_loc2_, "growTime", Std.string(As3.parseInt(Reflect.field(_loc2_, "growTime")) / 3600));
		}
		// PORT-NOTE: AS3 for-in 对原始值/null 0 次迭代；eval 的 Reflect.fields("")
		// 翻出 String 的 length 字段，先滤原始值再迭代（isForInTarget）
		if (isForInTarget(_loc2_)) {
			for (_loc3_ in Reflect.fields(_loc2_)) {
				// AS3 String.replace(搜索串, 替换值)：只换第一处、替换值按 String() 字串化
				this._tip = As3.replaceFirst(this._tip, "@" + _loc3_, Std.string(Reflect.field(_loc2_, _loc3_)));
			}
		}
		this._tip = As3.replaceFirst(this._tip, "@outputMoney",
			Std.string(As3.floatOf(Reflect.field(_loc2_, "harvestTimes")) * As3.floatOf(Reflect.field(_loc2_, "output")) * As3.floatOf(Reflect.field(_loc2_, "sale"))));
	}

	// GiftWindow.as:158-186
	private override function setSize():Void {
		super.setSize();
		this.directionTextField.y = 30;
		this.confirmButton.x = (width - this.confirmButton.width) / 2;
		this.confirmButton.y = height - 40;
		this.giftList.x = AlignUtil.middle(width, this.giftList.width);
		this.giftList.y = this.directionTextField.y + this.directionTextField.textHeight;
		this.vipTextField.y = this.giftList.y + this.giftList.height;
		if (this.vipGiftList.visible == true) {
			this.vipGiftList.x = AlignUtil.middle(width, this.vipGiftList.width);
			this.vipGiftList.y = this.vipTextField.y + this.vipTextField.textHeight;
			height = this.vipGiftList.y + this.vipGiftList.height + 50;
		} else {
			height = this.vipTextField.y + this.vipTextField.textHeight + 50;
		}
		this.confirmButton.y = height - 40;
		if (titleAlign == Align.CENTER) {
			panelTitle.x = AlignUtil.middle(_width, panelTitle.width);
		} else {
			panelTitle.x = 4;
		}
	}

	// GiftWindow.as:188-195
	private function tipTxtRollOut(param1:MouseEvent):Void {
		var _loc2_:FarmApplication = asFarmApplication(this.m_msgCenter);
		if (_loc2_ != null) {
			_loc2_.hideTip();
		}
	}

	// GiftWindow.as:197-263（不调 super.init()——原文如此，见类头注；视觉参数逐字）
	private override function init():Void {
		this.renewalSprite = asSimpleButton(Utils.getMaterial("Renewal"));
		this.renewalSprite.x = 299;
		this.renewalSprite.y = 27;
		this.renewalSprite.addEventListener(MouseEvent.CLICK, this.onNavigateToURL);
		this.vipIconSprite = new Sprite();
		var _loc1_:Class<Dynamic> = Utils.getClass("VipIcon");
		var _loc2_:BitmapData = Type.createInstance(_loc1_, [13, 10]);
		this.vipIconSprite.addChild(new Bitmap(_loc2_));
		this.vipIconSprite.x = 14;
		this.vipIconSprite.y = 31;
		this.directionTextField = new TextField();
		this.directionTextField.selectable = false;
		var _loc3_:TextFormat = new TextFormat("Verdana", 14, 3355443);
		_loc3_.leading = 8;
		this.directionTextField.defaultTextFormat = _loc3_;
		this.directionTextField.width = 390;
		this.directionTextField.height = 90;
		this.directionTextField.wordWrap = true;
		this.directionTextField.multiline = true;
		this.directionTextField.x = AlignUtil.middle(width, this.directionTextField.width);
		this.directionTextField.y = 30;
		addChild(this.directionTextField);
		this.giftList = new HBox(390, 150);
		this.giftList.alignH = Align.CENTER;
		this.giftList.alignV = Align.TOP;
		this.giftList.gapH = 35;
		this.giftList.mouseChildren = false;
		this.giftList.mouseEnabled = false;
		this.giftList.horizontalScrollPolicy = "off";
		this.giftList.verticalScrollPolicy = "off";
		this.giftList.defaultSkin = null;
		addChild(this.giftList);
		this.vipTextField = new TextField();
		this.vipTextField.selectable = false;
		this.vipTextField.y = 215;
		this.vipTextField.width = 390;
		this.vipTextField.height = 53;
		this.vipTextField.x = 20;
		var _loc4_:TextFormat = new TextFormat("Verdana", 12, 10027008);
		_loc4_.leading = 5;
		this.vipTextField.defaultTextFormat = _loc4_;
		this.vipTextField.wordWrap = true;
		this.vipTextField.multiline = true;
		addChild(this.vipTextField);
		this.vipGiftList = new HBox(390, 150);
		this.vipGiftList.alignH = Align.CENTER;
		this.vipGiftList.alignV = Align.TOP;
		this.vipGiftList.gapH = 35;
		this.vipGiftList.mouseChildren = false;
		this.vipGiftList.mouseEnabled = false;
		this.vipGiftList.horizontalScrollPolicy = "off";
		this.vipGiftList.verticalScrollPolicy = "off";
		this.vipGiftList.defaultSkin = null;
		this.vipGiftList.visible = false;
		addChild(this.vipGiftList);
		this.confirmButton = new Button();
		this.confirmButton.defaultSkin = Utils.getClass("ButtonOrange");
		this.confirmButton.width = 65;
		this.confirmButton.height = 25;
		this.confirmButton.x = (width - this.confirmButton.width) / 2;
		this.confirmButton.y = height - 40;
		this.confirmButton.text = Reflect.field(Language.L, "确定");
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.confirmButtonClick);
		addChild(this.confirmButton);
	}

	// GiftWindow.as:265-268
	public var confirmHandler(never, set):Dynamic;

	private function set_confirmHandler(param1:Dynamic):Dynamic {
		this._confirmHandler = param1;
		return param1;
	}

	// GiftWindow.as:270-276
	public var directionText(never, set):String;

	private function set_directionText(param1:String):String {
		if (this.directionTextField != null && param1 != null) {
			this.directionTextField.htmlText = param1;
		}
		return param1;
	}

	// GiftWindow.as:278-315（非空铺列 + visible=true；空/null 清列 + visible=false）
	public var vipGiftItemList(never, set):Array<Dynamic>;

	private function set_vipGiftItemList(param1:Array<Dynamic>):Array<Dynamic> {
		var _loc4_:GiftItem = null;
		var _loc5_:Dynamic = null;
		this._vipGiftItemList = param1;
		if (this.vipGiftList == null) {
			return param1;
		}
		var _loc2_:Dynamic = super.data;
		if (_loc2_ == null) {
			return param1;
		}
		var _loc3_:Bool = false;
		if (Reflect.hasField(_loc2_, "big") == true && Reflect.field(_loc2_, "big") == true) {
			_loc3_ = true;
		}
		if (param1 != null && param1.length > 0) {
			this.vipGiftList.removeAllElements();
			this.vipGiftList.height = _loc3_ ? 150 : 100;
			_loc4_ = null;
			for (_loc5_ in param1) {
				_loc4_ = new GiftItem(_loc3_);
				_loc4_.data = _loc5_;
				this.vipGiftList.addElement(_loc4_);
			}
			this.vipGiftList.visible = true;
		} else {
			this.vipGiftList.removeAllElements();
			this.vipGiftList.visible = false;
		}
		return param1;
	}

	// GiftWindow.as:317-325（close() 无条件；handler 用后清空）
	private function confirmButtonClick(param1:MouseEvent):Void {
		close();
		if (this._confirmHandler != null) {
			this._confirmHandler();
		}
		this._confirmHandler = null;
	}

	// GiftWindow.as:327-334
	private function tipTxtRollOver(param1:MouseEvent):Void {
		var _loc2_:FarmApplication = asFarmApplication(this.m_msgCenter);
		if (_loc2_ != null) {
			_loc2_.showTip(Consts.TIP_NAME_CROPINFO_MOUSE, this._tip);
		}
	}

	// GiftWindow.as:336-382（尾调 setSize；everyDayGift 黄钻分支走 QzoneJSAPI 回调）
	private function adjustLayout():Void {
		var _loc2_:Player = null;
		var _loc1_:Dynamic = super.data;
		if (_loc1_ != null) {
			if (!(Reflect.hasField(_loc1_, "everyDayGift") && Reflect.field(_loc1_, "everyDayGift") == true)) {
				DisplayUtil.removeChild(this, this.renewalSprite);
				DisplayUtil.removeChild(this, this.vipIconSprite);
			} else {
				_loc2_ = Session.getInstance().host;
				if (_loc2_._yellowstatus != 0) {
					QzoneJSAPI.getVipInfo(true, _loc2_._yellowlevel, false, this.setYellowInfo);
				}
			}
			if (Reflect.hasField(_loc1_, "cardsGameGift") && As3.truthy(Reflect.field(_loc1_, "cardsGameGift"))) {
				this.addMouseEventTip(Reflect.field(_loc1_, "giftID"));
			} else {
				DisplayUtil.removeChild(this, this.txt);
			}
			if (Reflect.hasField(_loc1_, "big") == true && Reflect.field(_loc1_, "big") == true) {
				this.vipTextField.width = 390;
				this.directionTextField.width = 390;
				width = 440;
				height = 330;
				if (this.directionTextField.numLines <= 2) {
					this.directionTextField.y += 20;
				}
			} else {
				this.vipTextField.width = 340;
				this.directionTextField.width = 340;
				width = 385;
			}
		}
		this.setSize();
	}

	// GiftWindow.as:384-450（逐键映射；缺键语义见各分支）
	private override function setData():Void {
		this.graphics.clear();
		var _loc1_:Dynamic = super.data;
		if (_loc1_ == null) {
			this.directionText = "";
			this.vipText = "";
			this.giftItemList = null;
			this.vipGiftItemList = null;
			this.confirmHandler = null;
			return;
		}
		var _loc2_:TextFormat = this.directionTextField.defaultTextFormat;
		if (Reflect.hasField(_loc1_, "big") == true && Reflect.field(_loc1_, "big") == true) {
			_loc2_.size = 12;
			this.directionTextField.defaultTextFormat = _loc2_;
		} else {
			_loc2_.size = 14;
			this.directionTextField.defaultTextFormat = _loc2_;
		}
		if (Reflect.field(_loc1_, "title") != null && Reflect.field(_loc1_, "title") != "") {
			super.title = Reflect.field(_loc1_, "title");
		}
		this.directionText = Reflect.field(_loc1_, "direction");
		if (Reflect.field(_loc1_, "levelup") == true) {
			this.confirmButton.text = "领取";
		}
		if (Std.isOfType(Reflect.field(_loc1_, "item"), Array)) {
			this.giftItemList = Reflect.field(_loc1_, "item");
		} else {
			this.giftItemList = null;
		}
		if (Reflect.hasField(_loc1_, "vipText")) {
			this.vipText = Reflect.field(_loc1_, "vipText");
		} else {
			this.vipText = "";
		}
		if (Reflect.hasField(_loc1_, "vipItem") && Reflect.field(_loc1_, "vipItem") != null
			&& Std.isOfType(Reflect.field(_loc1_, "vipItem"), Array)) {
			this.vipGiftItemList = Reflect.field(_loc1_, "vipItem");
		} else {
			this.vipGiftItemList = null;
		}
		if (Reflect.hasField(_loc1_, "confirmHandler")) {
			this.confirmHandler = Reflect.isFunction(Reflect.field(_loc1_, "confirmHandler")) ? Reflect.field(_loc1_,
				"confirmHandler") : null;
		} else {
			this.confirmHandler = null;
		}
		this.adjustLayout();
	}

	// GiftWindow.as:452-456。PORT-NOTE: ExternalInterface.call("window.open", …)
	// → QQOutlets.call（shim/QQOutlets.hx：独立部署不做 QQ 宿主调用，
	// ShopView.onNavigateToURL 同款出口）
	private function onNavigateToURL(param1:MouseEvent):Void {
		var _loc2_:String = Settings.getInstance().getStringAttribute("vipRenewal");
		QQOutlets.call("window.open", _loc2_);
	}

	// ---------------------------------------------------------------- 局部缩写

	// `x as SimpleButton`（AlertWindow.hx:221 的 isOfType ? cast : null 缩写同款，
	// 仅本文件用）。getMaterial 每调一次 newInstance（ResourceManager.getClassInstance），
	// 不能为 as 判型调两次
	private static function asSimpleButton(param1:Dynamic):SimpleButton {
		return Std.isOfType(param1, SimpleButton) ? cast(param1, SimpleButton) : null;
	}

	// `x as FarmApplication`（同上缩写；tipTxtRollOver/Out 两处用）
	private static function asFarmApplication(param1:Dynamic):FarmApplication {
		return Std.isOfType(param1, FarmApplication) ? cast(param1, FarmApplication) : null;
	}

	// AS3 for-in 的可迭代面：动态对象/实例（原始值与 null 原语义 0 次迭代），
	// addMouseEventTip 的 `for (_loc3_ in _loc2_)` 专用（eval 的 Reflect.fields("")
	// 翻出 String 的 length 字段，见类头注）
	private static function isForInTarget(param1:Dynamic):Bool {
		if (param1 == null) {
			return false;
		}
		if (Std.isOfType(param1, String) || Std.isOfType(param1, Bool)) {
			return false;
		}
		if (Std.isOfType(param1, Int) || Std.isOfType(param1, Float)) {
			return false;
		}
		return true;
	}
}
