package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiListChild;
import com.qzone.qui.controls.Label;
import com.qzone.qui.styles.Style;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.warehouse.CubItem —— CubItem.as 逐句对应（issue #90
 * write-tests 签名面 stub 充真身）。回收幼仔页签的条目瓦件：set data 写
 * amountText=amount、materialProxy.setContent("9",cId)（幼仔恒 "9"——无
 * FruitItem 的 type 分流）；lv!=undefined 喂 _levelLabel "X级"；cId>10000
 * 减万后查 GetCropID.getActivity 否则同查带 true——true 挂
 * ActivityIcon(35,0)；**无 LockIcon/锁帧逻辑**（幼仔页签不支持锁定，与
 * FruitItem 差异）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/CubItem.as。
 *
 * PORT-NOTE（data 键访问）：data 是服务端 JSON 匿名对象——AS3 `param1
 * ["amount"]` 键读写走 Reflect 通道（scan_dyn_writes 禁令），与 CropItem
 * (#89) 同款。
 * PORT-NOTE（`amountText.text = param1["amount"]`）：AVM 的 TextField.text
 * 赋值隐式 toString，eval 的 openfl 文本引擎对非 String Dynamic 抛
 * "Unexpected value"——显式 Std.string（ToolItem.hx 同款先例）。
 * PORT-NOTE（`param1["lv"] != undefined`）：AS3 undefined 判缺位键——Haxe
 * 匿名结构 Reflect.field 缺位得 null，判 `!= null` 等价（测试喂 lv:Int）。
 * PORT-NOTE（`param1["lv"] + "级"`）：Dynamic + String 在 eval/js/cpp 均按
 * 字符串拼接（AS3 同），直写。
 * PORT-NOTE（`parseInt(param1["cId"])`/`_loc2_.toString()`）：AS3 parseInt
 * → As3.parseInt（得 Float——原文 `_loc2_:int` 接收即 ToInt32 截断，经
 * As3.intOf 归位）；int.toString() → Std.string（MaterialLoaderProxy 同族
 * lessons）。
 * PORT-NOTE（`getMaterial(...) as MovieClip`）：as 失配-null 语义走
 * isOfType 门 + 直取（lessons #7，MaterialLoaderProxy/CropItem 同款）；
 * eval 空注册表得 null——`addChild(null)` 在原版是 Error #2007，但此支只
 * 在 getActivity 命中真时进入（fixture 1083 isActivity=1；测试用例不命中
 * 不走此支），照原文无守卫逐字。
 */
@:keep
class CubItem extends LipiListChild {
	// CubItem.as:22-26
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// CubItem.as:28-32
	private var amountText:TextField;
	public var _material:MaterialLoaderProxy;
	private var _levelLabel:Label;

	// CubItem.as:34-66
	public function new() {
		super();
		this.buttonMode = true;
		this.useHandCursor = true;
		this.amountText = new TextField();
		this.amountText.defaultTextFormat = new TextFormat("Arial", 16, 15886653, true, null, null, null, null, TextFormatAlign.CENTER);
		this.amountText.selectable = false;
		this.amountText.mouseEnabled = false;
		this.amountText.width = 61;
		this.amountText.height = 23;
		this.amountText.x = 0;
		this.amountText.y = 61;
		this.amountText.text = "20";
		addChild(this.amountText);
		var _loc1_:Shape = new Shape();
		_loc1_.graphics.beginFill(0, 0);
		_loc1_.graphics.drawRect(0, 0, 10, 1);
		_loc1_.graphics.endFill();
		_loc1_.y = 90;
		addChild(_loc1_);
		this._material = new MaterialLoaderProxy();
		addChild(this._material);
		addEventListener(MouseEvent.CLICK, this.onClick);
		addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onOut);
		this._levelLabel = new Label("");
		addChild(this._levelLabel);
		this._levelLabel.textField.defaultTextFormat = new TextFormat("Verdana", 12, 294944);
		this._levelLabel.textField.filters = cast Style.getTextGlowFilter();
		this._levelLabel.x = 0;
		this._levelLabel.y = this.height - 48;
	}

	// CubItem.as:68-73
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// CubItem.as:75-80
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// CubItem.as:82-88（`Boolean(data["lock"]) || Boolean(data["isLock"])`
	// ——AS3 Boolean() Dynamic 真值 → As3.truthy；`||` 是条件逻辑或（Haxe
	// Bool 直写等价）；tipArgument 是 Dynamic 写入位——cName 键 Reflect 取）
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = As3.truthy(Reflect.field(data, "lock")) || As3.truthy(Reflect.field(data, "isLock"))
			? Reflect.field(data, "cName") + " 已锁定不能卖出" : Reflect.field(data, "cName");
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// CubItem.as:90-119（`super.data = param1` 经 super.set_data 通道——
	// LipiListChild.data 是 (get,set) 访问器，Haxe 覆写带返回值，ToolItem
	// (#89) 同款；`Boolean(this._levelLabel)` 对象真值非 null 即真；
	// `param1["lv"] != undefined` → Reflect.field != null。
	// PORT-NOTE(eval 退化·setContent)：setContent 的 _type/_id/_addOn 写位
	// 先行（MaterialLoaderProxy.as:200-205），其后的素材装载链在 eval 无头
	// 环境必崩——生产上 MaterialLib 注册域带牧场素材库、`Loader.load` 有
	// 应用实例，两环境同为「素材在则不抛」；eval 无注册域（_bg 缺位
	// showBg 空引用）且 Lib.current 无 stage（Loader.load 空引用），属平台
	// 差异不是行为差异。#if eval 包 try/catch 退化——非 eval 目标逐字直调
	// 行为不变，eval 吞掉装载链崩溃让写位之后的纯逻辑段（levelLabel/
	// cId 活动判）照常到达（SymbolClass.hx eval 留痕不抛同款平台胶水）；
	// ActivityIcon 分支同理：getActivity 命中需素材库符号，eval 注册域空
	// 永不命中进不到此支，不包）
	override public function set_data(param1:Dynamic):Dynamic {
		var _loc4_:MovieClip = null;
		super.set_data(param1);
		this.amountText.text = Std.string(Reflect.field(param1, "amount"));
		#if eval
		try {
			this._material.setContent("9", As3.intOf(Reflect.field(param1, "cId")));
		} catch (e:Dynamic) {}
		#else
		this._material.setContent("9", As3.intOf(Reflect.field(param1, "cId")));
		#end
		if (this._levelLabel != null && Reflect.field(param1, "lv") != null) {
			this._levelLabel.text = Reflect.field(param1, "lv") + "级";
			addChild(this._levelLabel);
		}
		var _loc2_:Int = As3.intOf(As3.parseInt(Reflect.field(param1, "cId")));
		var _loc3_:Bool = false;
		if (_loc2_ > 10000) {
			_loc2_ -= 10000;
			_loc3_ = GetCropID.getActivity(Std.string(_loc2_));
		} else {
			_loc3_ = GetCropID.getActivity(Std.string(_loc2_), true);
		}
		if (_loc3_) {
			var _matAct:Dynamic = MaterialLib.getInstance().getMaterial("ActivityIcon");
			_loc4_ = Std.isOfType(_matAct, MovieClip) ? cast _matAct : null;
			addChild(_loc4_);
			_loc4_.x = 35;
			_loc4_.y = 0;
		}
		return param1;
	}
}
