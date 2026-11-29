package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiListChild;
import com.qzone.qfa.events.LoaderEvent;
import com.qzone.qfa.managers.LoadManager;
import com.qzone.qui.controls.Label;
import com.qzone.qui.styles.Style;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.display.Bitmap;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.main.window.warehouse.FruitItem —— FruitItem.as 逐句对应（issue
 * #90 write-tests 签名面 stub 充真身）。仓库动物产品/材料页签的条目瓦件：
 * set data 按 type 分流 materialProxy——"11" 卡片、"9" wild_drop 水晶、
 * 其余 "2" 动物产品；type"11" 时 isLock 规范化（"2"→0、"1"→1、首设走
 * GetCropID.idToCardLockStatus、否则 0）+ isFirstSetLock 翻转；lock||
 * isLock 切 LockIcon lock/unlock 帧；lv 在时喂 _levelLabel "X级"；cId>
 * 10000 减万后查 GetCropID.getActivity 否则同查带 true——true 挂
 * ActivityIcon(35,0)；isvip=="1" 且 vipIcon 缺位走 LoadManager 补载否则
 * 直挂 Bitmap scale 0.7。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/FruitItem.as。
 *
 * PORT-NOTE（import 差异）：原版 `com.qzone.qfa.managers.events.LoaderEvent`
 * ——mcloader 系布局；本仓 LoaderEvent 真身在 com.qzone.qfa.events
 * （happyfarm3 系，qfa 树归并结果），import 按本仓实际包名。
 * PORT-NOTE（data 键访问）：data 是服务端 JSON 匿名对象——AS3 `param1
 * ["amount"]`/`data["isLock"]` 键读写走 Reflect 通道（scan_dyn_writes
 * 禁令），与 CropItem(#89) 同款。isLock 规范化的四处 `data["isLock"]=`
 * 回写（:167/:171/:175/:179）即测试 Reflect.field(payload,"isLock") 的
 * 读取面。
 * PORT-NOTE（`param1["type"] == "11"` 系）：AS3 松等——服务端 type 是
 * 字符串，但 cId/amount 等键在生产 JSON 有数值形态；`== "11"` 对数值 11
 * 在 AS3 为真。As3.eqString 复刻（数值化比较通道）。
 * PORT-NOTE（`param1["isLock"] == "2"`/"1" 同理）：字符串 "2"/"1" 与数值
 * 2/1 松等同为真——规范化正是把字符串键归成数值。
 * PORT-NOTE（`amountText.text = param1["amount"]`）：AVM 的 TextField.text
 * 赋值隐式 toString，eval openfl 文本引擎对非 String Dynamic 抛
 * "Unexpected value"——显式 Std.string（ToolItem.hx 同款先例）。
 * PORT-NOTE（`data.hasOwnProperty("isvip")`）：AS3 hasOwnProperty 判匿名
 * 对象自有键——Reflect.hasField 等价（As3.hasProp 是密封类通道，此处
 * data 是裸匿名结构，无原型链混入）。
 * PORT-NOTE（`param1["lv"] != undefined`）：缺位键 → Reflect.field 得
 * null，判 `!= null` 等价。
 * PORT-NOTE（`getMaterial(...) as MovieClip`）：as 失配-null 语义走
 * isOfType 门 + 直取（lessons #7，MaterialLoaderProxy/CropItem 同款）；
 * eval 空注册表得 null——`addChild(null)`/`null.gotoAndStop` 在原版是
 * Error #2007/NPE，照原文无守卫逐字（ctor :76-82 的 SellLockIcon 同——
 * 生产上 farmui 库必带该符号，eval 单测驱动路径对此分支的行为由测试
 * 钉面界定）。
 * PORT-NOTE（`parseInt(param1["cId"])`/`_loc2_.toString()`）：AS3 parseInt
 * → As3.parseInt（得 Float——原文 `_loc2_:int` 接收即 ToInt32 截断，
 * 经 As3.intOf 归位）；int.toString() → Std.string。
 */
@:keep
class FruitItem extends LipiListChild {
	// FruitItem.as:28-32
	public static var CHILD_OVER:String = "childOver";
	public static var CHILD_OUT:String = "childOut";
	public static var CHILD_MOVE:String = "childMove";

	// FruitItem.as:34-42
	private var lockIcon:MovieClip;
	private var amountText:TextField;
	public var _material:MaterialLoaderProxy;
	private var isFirstSetLock:Bool = true;
	private var _levelLabel:Label;

	// FruitItem.as:44-83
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
		var _matLock:Dynamic = MaterialLib.getInstance().getMaterial("SellLockIcon");
		var _loc2_:MovieClip = Std.isOfType(_matLock, MovieClip) ? cast _matLock : null;
		_loc2_.name = "LockIcon";
		addChild(_loc2_);
		var _loc3_:MainData = MData.getInstance().mainData;
		_loc3_.addEventListener(MainData.UNLOCK_LOCK_CROP, this.whenLockStatusChange);
		_loc3_.addEventListener(MainData.USER_MATERIAL_RELOAD, this.onUserMaterialReload);
		_loc2_ = Std.isOfType(getChildByName("LockIcon"), MovieClip) ? cast(getChildByName("LockIcon"), MovieClip) : null;
	}

	// FruitItem.as:85-87（原文即空体）
	private function onLoadCompete(param1:Event):Void {}

	// FruitItem.as:89-95（`if(this.lockIcon)` 对象真值——非 null 即真；
	// `Boolean(data["lock"]) || Boolean(data["isLock"])` → As3.truthy）
	private function whenLockStatusChange(param1:Event = null):Void {
		if (this.lockIcon != null) {
			this.lockIcon.gotoAndStop(As3.truthy(Reflect.field(data, "lock")) || As3.truthy(Reflect.field(data, "isLock")) ? "lock" : "unlock");
		}
	}

	// FruitItem.as:97-102
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK, true);
		_loc2_.data = data;
		dispatchEvent(_loc2_);
	}

	// FruitItem.as:104-109
	private function onOut(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc2_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// FruitItem.as:111-114
	private function onUserMaterialReload(param1:Event):Void {
		this.isFirstSetLock = true;
	}

	// FruitItem.as:116-205
	// PORT-NOTE(eval 退化·setContent)：setContent 的 _type/_id/_addOn 写位
	// 先行（MaterialLoaderProxy.as:200-205），其后的素材装载链在 eval 无头
	// 环境必崩——生产上 MaterialLib 注册域带牧场素材库、`Loader.load` 有
	// 应用实例，两环境同为「素材在则不抛」；eval 无注册域（showBg 空引用）
	// 且 Lib.current 无 stage（Loader.load 空引用），属平台差异不是行为
	// 差异。#if eval 包 try/catch 退化——非 eval 目标逐字直调行为不变，
	// eval 吞掉装载链崩溃让写位之后的纯逻辑段（vip/levelLabel/isLock
	// 规范化/帧判）照常到达（SymbolClass.hx eval 留痕不抛同款平台胶水；
	// CubItem 同款先例）。注意预规范化 zip 不包：ctor 把 SellLockIcon 推
	// 到顶后再加 lockIcon 即原版缩进序列，openfl addChild(null) 抛 #2007
	// 与 AVM 一致——两环境同崩属行为一致，不属平台差异。
	override public function set_data(param1:Dynamic):Dynamic {
		var _loc4_:MainData = null;
		var _loc5_:LoadManager = null;
		var _loc6_:Bitmap = null;
		var _loc7_:MovieClip = null;
		super.set_data(param1);
		this.amountText.text = Std.string(Reflect.field(param1, "amount"));
		#if eval
		try {
			if (As3.eqString(Reflect.field(param1, "type"), "11")) {
				this._material.setContent("11", As3.intOf(Reflect.field(param1, "cId")));
			} else if (As3.eqString(Reflect.field(param1, "type"), "9")) {
				this._material.setContent("wild_drop", As3.intOf(Reflect.field(param1, "cId")), param1);
			} else {
				this._material.setContent("2", As3.intOf(Reflect.field(param1, "cId")));
			}
		} catch (e:Dynamic) {}
		#else
		if (As3.eqString(Reflect.field(param1, "type"), "11")) {
			this._material.setContent("11", As3.intOf(Reflect.field(param1, "cId")));
		} else if (As3.eqString(Reflect.field(param1, "type"), "9")) {
			this._material.setContent("wild_drop", As3.intOf(Reflect.field(param1, "cId")), param1);
		} else {
			this._material.setContent("2", As3.intOf(Reflect.field(param1, "cId")));
		}
		#end
		if (Reflect.hasField(data, "isvip")) {
			if (Std.string(Reflect.field(data, "isvip")) == "1") {
				_loc4_ = MData.getInstance().mainData;
				if (_loc4_.vipIcon == null) {
					_loc5_ = new LoadManager();
					_loc5_.add(GetCropID.getVipAnimalURL("VipIcon.png"));
					_loc5_.addEventListener(LoaderEvent.COMPLETE, this.completeHandler);
					_loc5_.start();
				} else {
					_loc6_ = new Bitmap(_loc4_.vipIcon.bitmapData);
					_loc6_.scaleX = _loc6_.scaleY = 0.7;
					addChild(_loc6_);
				}
			}
		}
		if (this._levelLabel != null && Reflect.field(param1, "lv") != null) {
			this._levelLabel.text = Reflect.field(param1, "lv") + "级";
			addChild(this._levelLabel);
		}
		this.lockIcon = Std.isOfType(getChildByName("LockIcon"), MovieClip) ? cast(getChildByName("LockIcon"), MovieClip) : null;
		addChild(this.lockIcon);
		if (As3.eqString(Reflect.field(param1, "type"), "11")) {
			if (As3.eqString(Reflect.field(param1, "isLock"), "2")) {
				Reflect.setField(data, "isLock", 0);
			} else if (As3.eqString(Reflect.field(param1, "isLock"), "1")) {
				Reflect.setField(data, "isLock", 1);
			} else if (this.isFirstSetLock) {
				Reflect.setField(data, "isLock", GetCropID.idToCardLockStatus(Std.string(Reflect.field(param1, "cId"))));
			} else {
				Reflect.setField(data, "isLock", 0);
			}
			this.isFirstSetLock = false;
		}
		if (this.lockIcon != null) {
			this.lockIcon.gotoAndStop(As3.truthy(Reflect.field(param1, "lock")) || As3.truthy(Reflect.field(param1, "isLock")) ? "lock" : "unlock");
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
			_loc7_ = Std.isOfType(_matAct, MovieClip) ? cast _matAct : null;
			addChild(_loc7_);
			_loc7_.x = 35;
			_loc7_.y = 0;
		}
		return param1;
	}

	// FruitItem.as:207-219（`param1.type == LoaderEvent.COMPLETE`——Event.type
	// 是 String 直比；`param1.item.data as Bitmap` as 失配-null → isOfType
	// 门）
	private function completeHandler(param1:LoaderEvent):Void {
		var _loc2_:MainData = null;
		var _loc3_:Bitmap = null;
		if (param1.type == LoaderEvent.COMPLETE) {
			_loc2_ = MData.getInstance().mainData;
			_loc2_.vipIcon = Std.isOfType(param1.item.data, Bitmap) ? cast(param1.item.data, Bitmap) : null;
			_loc3_ = new Bitmap(_loc2_.vipIcon.bitmapData);
			_loc3_.scaleX = _loc3_.scaleY = 0.7;
			addChild(_loc3_);
		}
	}

	// FruitItem.as:221-227
	private function onOver(param1:MouseEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = As3.truthy(Reflect.field(data, "lock")) || As3.truthy(Reflect.field(data, "isLock"))
			? Reflect.field(data, "cName") + " 已锁定不能卖出" : Reflect.field(data, "cName");
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}
}
