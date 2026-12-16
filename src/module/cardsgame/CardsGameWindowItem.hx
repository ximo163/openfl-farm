package module.cardsgame;

import com.qzone.utils.DisplayUtil;
import common.Settings;
import common.misc.Utils;
import common.view.MaterialProxy;
import events.ViewEvent;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * module.cardsgame.CardsGameWindowItem —— CardsGameWindowItem.as 逐句对应
 * （issue #245 功能 swf 翻译：签到翻牌）。翻牌格部件：卡背按钮（BoxButton_1/2
 * 四态 SimpleButton）、翻面底板（TurnOverBg1/2 素材）、奖励图标
 * （MaterialProxy CARDSGAME 槽位）与 ×num 角标文本；鼠标三事件转发成
 * CHILD_* 的 ViewEvent 冒泡给窗口。
 *
 * PORT-NOTE：`Utils.getMaterial("TurnOverBg1") as Sprite` 的 AS3 `as` 强转
 * → Std.isOfType 门 + 直取（失配 null，ShopModel 先例）；`parseInt(cId)` 的
 * Number 值赋进 int 形参 → As3.intOf(As3.parseInt(...))（AS3 隐式 Number→int
 * 强转显式化，MyBagController.hx:102 先例）；配置行键读全 Reflect，赋进
 * String 字段的值经 Std.string 显式化（键缺位时 AS3 得 null，判空先拦）。
 */
@:keep
class CardsGameWindowItem extends Sprite {
	// CardsGameWindowItem.as:19-23
	public static final CHILD_CLICK:String = "childClick";

	public static final CHILD_OUT:String = "childOut";

	public static final CHILD_OVER:String = "childOver";

	// :25
	private var _giftName:String = "";

	// :27（AS3 protected → Haxe private）
	private var _material:MaterialProxy;

	// :29
	private var _num:String = "";

	// :31
	private var _mask:Sprite;

	// :33
	private var _storeName:String = "";

	// :35
	private var _btn:SimpleButton;

	// :37
	private var _per:String = "";

	// :39
	private var _numTxt:TextField;

	// :41
	private var _bg:Sprite;

	// :43（AS3 protected Object → Haxe private Dynamic）
	private var _item:Dynamic;

	// :45-60
	public function new() {
		super();
		buttonMode = true;
		useHandCursor = true;
		mouseChildren = true;
		this._material = new MaterialProxy(MaterialProxy.CARDSGAME);
		this._material.x = 5;
		this._material.y = 1;
		addChild(this._material);
		this._bg = null;
		this._mask = null;
		this._item = null;
		this._btn = null;
		this.registerListeners();
	}

	// :62-74
	public function returnTips(param1:Bool):String {
		var _loc2_:String = "";
		if (param1) {
			_loc2_ = this._num + this._per + this._giftName + "，已放入您的" + this._storeName;
		} else {
			_loc2_ = this._num + this._per + this._giftName + "，继续努力，明天再来试试吧！";
		}
		return _loc2_;
	}

	// :76-101
	public function setMatetialContent(param1:String):Void {
		addChild(this._material);
		var _loc2_:Dynamic = Settings.getInstance().getCardsGameReward(param1);
		var _loc3_:String = stringSlot(Reflect.field(_loc2_, "type"));
		var _loc4_:Int = As3.intOf(As3.parseInt(Reflect.field(_loc2_, "cId")));
		this._material.setContent(_loc3_, _loc4_);
		this._giftName = stringSlot(Reflect.field(_loc2_, "name"));
		this._storeName = stringSlot(Reflect.field(_loc2_, "store"));
		this._num = stringSlot(Reflect.field(_loc2_, "num"));
		this._per = stringSlot(Reflect.field(_loc2_, "per"));
		var _loc5_:TextFormat = new TextFormat();
		_loc5_.align = TextFormatAlign.CENTER;
		_loc5_.size = 16;
		_loc5_.bold = true;
		_loc5_.font = "方正粗圆简体";
		this._numTxt = new TextField();
		this._numTxt.textColor = 4358144;
		this._numTxt.defaultTextFormat = _loc5_;
		this._numTxt.x = 14;
		this._numTxt.y = 53;
		this._numTxt.selectable = false;
		this._numTxt.filters = [new GlowFilter(16447723, 1, 3, 3, 5, 1)];
		addChild(this._numTxt);
		this._numTxt.htmlText = "×" + this._num;
	}

	// AS3 把回包/配置键值赋进 String 字段的隐式强转：数字得字符串形、
	// 键缺位或显式 null 得 null（不经 Std.string(null)="null" 串）
	private static inline function stringSlot(v:Dynamic):String {
		return v == null ? null : Std.string(v);
	}

	// :103-108
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(CHILD_OVER, true);
		_loc2_.data = this._item;
		dispatchEvent(_loc2_);
	}

	// :110-126（`Utils.getMaterial(...) as Sprite`：取一次素材再 isOfType 门
	// + 直取——别在条件和取值里各调一次 getMaterial，符号壳会构造两份，
	// LandRender.hx:35 先例）
	public function addTurnOverBg(param1:Int):Void {
		if (this._bg != null) {
			return;
		}
		if (param1 == 1) {
			var _loc1bg:Dynamic = Utils.getMaterial("TurnOverBg1");
			this._bg = Std.isOfType(_loc1bg, Sprite) ? cast(_loc1bg, Sprite) : null;
		} else {
			var _loc2bg:Dynamic = Utils.getMaterial("TurnOverBg2");
			this._bg = Std.isOfType(_loc2bg, Sprite) ? cast(_loc2bg, Sprite) : null;
		}
		DisplayUtil.removeChild(this, this._btn);
		addChild(this._bg);
	}

	// :128-133
	private function registerListeners():Void {
		addEventListener(MouseEvent.CLICK, this.onClick, false, 0, true);
		addEventListener(MouseEvent.MOUSE_OVER, this.onOver, false, 0, true);
		addEventListener(MouseEvent.ROLL_OUT, this.onOut, false, 0, true);
	}

	// :135-138
	public var data(get, never):Dynamic;

	private function get_data():Dynamic {
		return this._item;
	}

	// :140-145
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(CHILD_OUT, true);
		_loc2_.data = this._item;
		dispatchEvent(_loc2_);
	}

	// :147-152
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(CHILD_CLICK, true);
		_loc2_.data = this._item;
		dispatchEvent(_loc2_);
	}

	// :154-168
	public function addButton():Void {
		if (this._btn != null) {
			return;
		}
		this._btn = new SimpleButton();
		var _loc1m:Dynamic = Utils.getMaterial("BoxButton_1");
		var _loc1_:Sprite = Std.isOfType(_loc1m, Sprite) ? cast(_loc1m, Sprite) : null;
		var _loc2m:Dynamic = Utils.getMaterial("BoxButton_2");
		var _loc2_:Sprite = Std.isOfType(_loc2m, Sprite) ? cast(_loc2m, Sprite) : null;
		this._btn.upState = _loc1_;
		this._btn.overState = _loc2_;
		this._btn.downState = _loc2_;
		this._btn.hitTestState = _loc2_;
		addChild(this._btn);
	}
}
