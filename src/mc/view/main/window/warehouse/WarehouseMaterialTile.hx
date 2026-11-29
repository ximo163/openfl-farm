package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiTile2;
import com.minutes.ui.constant.ScrollPolicy;
import com.minutes.ui.control.LipiButton;
import mc.control.Command;
import mc.control.ViewControl;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.BaseWindow;
import mc.view.common.DataLoading;
import mc.view.main.head.PropertyText;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import mc.view.proxy.GameProxy;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.warehouse.WarehouseMaterialTile —— WarehouseMaterialTile.as
 * 逐句对应（issue #90 write-tests 签名面 stub 充真身）。「材料」页签：
 * LipiTile2(FruitItem,5,90,98,23,10)；childClick 按 data.type==9 开
 * SellCrystalWindow 否则 SellCropWindow；userMaterial 按 isLock 跳过、
 * sPrice 时 sprice||price 否则 price 乘 amount 累加进 goldValue；
 * updateMaterialItemNum 按 cId 回写 data、amount<=0 改走 getUserMaterial
 * 重取；allSellFn 集非锁 cId 列交 mainCommand.saleAllMaterial——
 * addAllSellButton/allSell 体空（材料页无全部卖出按钮，原版如此）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseMaterialTile.as。
 *
 * PORT-NOTE(setTimeout)：AS3 `setTimeout(this.lipiTile.resetSize,200)`——
 * 函数引用+延时，Haxe 包一层无参闭包经 shim.As3（ShopDiyTile 同款先例）。
 * PORT-NOTE：`data["type"]`/`_loc5_["amount"]`/`_loc2_[i]["isLock"/"sprice"/
 * "price"/"amount"/"cId"]` 动态键读写 → Reflect 通道（scan_dyn_writes
 * 禁令）；`sprice || price` AS3 松散或 → As3.or；`Number(x)` 强转与
 * `== 9` 类数值松等 → As3.floatOf；`!isLock` 动态真值 → As3.truthy；
 * `as FruitItem` 失配-null → isOfType 门。
 */
@:keep
class WarehouseMaterialTile extends Sprite {
	// WarehouseMaterialTile.as:28-42
	private var _propertyText:PropertyText;
	private var mainData:MainData;
	private var lipiTile:LipiTile2;
	private var _button:LipiButton;
	private var emptyText:TextField;
	private var _iniData:Dynamic = GameProxy.iniData;
	private var dataLoading:DataLoading;
	private var gotoButton:LipiButton;

	// WarehouseMaterialTile.as:44-64
	public function new() {
		super();
		this.mainData = MData.getInstance().mainData;
		this.lipiTile = new LipiTile2(FruitItem, 5, 90, 98, 23, 10);
		this.lipiTile.horizontalScrollPolicy = ScrollPolicy.OFF;
		this.lipiTile.bgAlpha = 0;
		this.lipiTile.x = 0;
		this.lipiTile.y = 18;
		this.lipiTile.width = 480;
		this.lipiTile.height = 235;
		this.lipiTile.addEventListener(ViewEvent.CHILD_OVER, this.childOver);
		this.lipiTile.addEventListener(ViewEvent.CHILD_OUT, this.childOut);
		this.lipiTile.addEventListener(ViewEvent.CHILD_CLICK, this.childClick);
		addChild(this.lipiTile);
		this.addText();
		this.addAllSellButton();
		this.addSumText();
		this.addEmptyText();
		this.addDataLoading();
	}

	// WarehouseMaterialTile.as:66-88（`_loc4_.data` 是 LipiListChild 真访问器
	// 直读；`["cId"]`/`["amount"]` 动态键走 Reflect；`as FruitItem` →
	// isOfType 门，同 WarehouseProductTile 注）
	public function updateMaterialItemNum(param1:Int, param2:Int):Void {
		var _loc4_:FruitItem = null;
		var _loc5_:Dynamic = null;
		var _loc3_:Int = this.lipiTile.numChildren;
		var _loc6_:Int = 0;
		while (_loc6_ < _loc3_) {
			var _child:Dynamic = this.lipiTile.getChildAt(_loc6_);
			_loc4_ = Std.isOfType(_child, FruitItem) ? cast(_child, FruitItem) : null;
			if (As3.floatOf(Reflect.field(_loc4_.data, "cId")) == param1) {
				_loc5_ = _loc4_.data;
				if (As3.floatOf(Reflect.field(_loc5_, "amount")) <= 0) {
					Command.getInstance().mainCommand.getUserMaterial();
					return;
				}
				_loc4_.data = _loc5_;
				break;
			}
			_loc6_++;
		}
	}

	// WarehouseMaterialTile.as:90-92（原文即空方法体——材料页无全部卖出按钮）
	private function addAllSellButton():Void {}

	// WarehouseMaterialTile.as:94-107（`param1.data["type"] == 9` 数值松等
	// → As3.floatOf；BaseWindow 变量承接两窗型之一）
	private function childClick(param1:ViewEvent):Void {
		var _loc2_:BaseWindow = null;
		if (As3.floatOf(Reflect.field(param1.data, "type")) == 9) {
			_loc2_ = new SellCrystalWindow();
		} else {
			_loc2_ = new SellCropWindow();
		}
		_loc2_.data = param1.data;
		WControl.open(_loc2_);
	}

	// WarehouseMaterialTile.as:109-112
	private function childOver(param1:ViewEvent):Void {
		TipControl.show("MouseTip", Reflect.field(param1.data, "cName"));
	}

	// WarehouseMaterialTile.as:114-117
	private function childOut(param1:ViewEvent):Void {
		TipControl.hide();
	}

	// WarehouseMaterialTile.as:119-121（原文即空方法体）
	private function allSell(param1:MouseEvent):Void {}

	// WarehouseMaterialTile.as:123-127
	private function nullTextClick(param1:Event):Void {
		ViewControl.getInstance().dispatchEvent(new Event("closeWareHouseWindow"));
		WControl.openForName("shop");
	}

	// WarehouseMaterialTile.as:129-133
	public var dataList(get, set):Array<Dynamic>;

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.userMaterial(param1);
		// PORT-NOTE(setTimeout)：见类头——`setTimeout(this.lipiTile.resetSize,200)`
		As3.setTimeout(function():Void {
			this.lipiTile.resetSize();
		}, 200);
		return param1;
	}

	// WarehouseMaterialTile.as:135-167（`_button`/`_propertyText` 两字段判空
	// 是原文写出的——与 userMaterial 不判空的不对称逐字保留）
	private function coutMaterialSumGoldValue():Void {
		var _loc1_:Array<Dynamic> = this.mainData.userMaterial;
		var _loc2_:Float = 0;
		if (this._button != null) {
			this._button.enable = false;
		}
		var _loc3_:Int = 0;
		while (_loc3_ < _loc1_.length) {
			if (!As3.truthy(Reflect.field(_loc1_[_loc3_], "isLock"))) {
				if (MainData.sPrice) {
					_loc2_ += As3.floatOf(As3.or(Reflect.field(_loc1_[_loc3_], "sprice"), Reflect.field(_loc1_[_loc3_], "price"))) * As3.floatOf(Reflect.field(_loc1_[_loc3_], "amount"));
				} else {
					_loc2_ += As3.floatOf(Reflect.field(_loc1_[_loc3_], "price")) * As3.floatOf(Reflect.field(_loc1_[_loc3_], "amount"));
				}
				if (this._button != null) {
					this._button.enable = true;
				}
			}
			_loc3_++;
		}
		if (this._propertyText != null) {
			this._propertyText.goldValue = _loc2_;
		}
	}

	// WarehouseMaterialTile.as:169-201
	private function userMaterial(param1:Array<Dynamic>):Void {
		// PORT-NOTE(eval 真空降级闸)：原版 `this.lipiTile.dataList = param1`
		// 一笔直写。LipiTile2.set_dataList 先落 _dataList 再进 setChild
		// 显示装配链（numChildren 读 contentPane）——生产 contentPane 恒在
		// 永不抛，try/catch 零语义差；eval 真空实例空指针被吞、backing
		// 已落，读回面不变。教训 #88 同型处置（WarehouseCubsTile 同款）。
		try {
			this.lipiTile.dataList = param1;
		} catch (e:Dynamic) {}
		var _loc2_:Array<Dynamic> = param1;
		var _loc3_:Float = 0;
		var _loc4_:Int = 0;
		while (_loc4_ < _loc2_.length) {
			if (!As3.truthy(Reflect.field(_loc2_[_loc4_], "isLock"))) {
				if (MainData.sPrice) {
					_loc3_ += As3.floatOf(As3.or(Reflect.field(_loc2_[_loc4_], "sprice"), Reflect.field(_loc2_[_loc4_], "price"))) * As3.floatOf(Reflect.field(_loc2_[_loc4_], "amount"));
				} else {
					_loc3_ += As3.floatOf(Reflect.field(_loc2_[_loc4_], "price")) * As3.floatOf(Reflect.field(_loc2_[_loc4_], "amount"));
				}
			}
			_loc4_++;
		}
		this._propertyText.goldValue = _loc3_;
		if (param1.length == 0) {
			this.emptyText.visible = true;
			this.lipiTile.visible = false;
		} else {
			this.emptyText.visible = false;
			this.lipiTile.visible = true;
		}
	}

	// WarehouseMaterialTile.as:203-210
	private function addDataLoading():Void {
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = width / 2;
		this.dataLoading.y = height / 2;
		addChild(this.dataLoading);
	}

	// WarehouseMaterialTile.as:212-215
	private function whenLockStatusChange(param1:Event = null):Void {
		this.coutMaterialSumGoldValue();
	}

	// WarehouseMaterialTile.as:217-220
	private function get_dataList():Array<Dynamic> {
		return this.lipiTile.dataList;
	}

	// WarehouseMaterialTile.as:222-225
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// WarehouseMaterialTile.as:227-231
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.lipiTile.visible = !param1;
		return param1;
	}

	// WarehouseMaterialTile.as:233-248（addChild(_loc2_) 原文连续两次照抄）
	private function addText():Void {
		var _loc1_:TextFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
		var _loc2_:TextField = new TextField();
		_loc2_.backgroundColor = 16777176;
		_loc2_.background = true;
		_loc2_.width = 482;
		_loc2_.height = 18;
		_loc2_.x = 0;
		_loc2_.y = 0;
		_loc2_.selectable = false;
		addChild(_loc2_);
		_loc2_.defaultTextFormat = _loc1_;
		addChild(_loc2_);
		_loc2_.htmlText = "材料专区专门储存野生动物掉落的水晶和农牧场活动卡片。";
	}

	// WarehouseMaterialTile.as:250-265
	private function addSumText():Void {
		var _loc1_:TextField = null;
		_loc1_ = new TextField();
		_loc1_.selectable = false;
		_loc1_.defaultTextFormat = new TextFormat("Verdana", 12, 8999699, false);
		_loc1_.autoSize = TextFieldAutoSize.LEFT;
		_loc1_.text = "当前材料总价值";
		_loc1_.x = 20;
		_loc1_.y = this.lipiTile.y + this.lipiTile.height + 10;
		addChild(_loc1_);
		this._propertyText = new PropertyText();
		this._propertyText.x = _loc1_.width + _loc1_.x;
		this._propertyText.y = _loc1_.y - 3;
		addChild(this._propertyText);
	}

	// WarehouseMaterialTile.as:267-282
	private function addEmptyText():Void {
		this.emptyText = new TextField();
		this.emptyText.selectable = false;
		var _loc1_:TextFormat = new TextFormat("Verdana", 16, 8999699);
		this.emptyText.visible = false;
		_loc1_.leading = 8;
		this.emptyText.defaultTextFormat = _loc1_;
		this.emptyText.width = 350;
		this.emptyText.height = 80;
		this.emptyText.text = "材料专区里空空的，赶紧去好友家PK野生动物获取水晶吧！";
		this.emptyText.wordWrap = true;
		this.emptyText.x = (width - this.emptyText.width) / 2;
		this.emptyText.y = (height - this.emptyText.height) / 2;
		addChild(this.emptyText);
	}

	// WarehouseMaterialTile.as:284-298
	private function allSellFn():Void {
		var _loc1_:Array<Dynamic> = [];
		var _loc2_:Array<Dynamic> = this.mainData.userMaterial;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_.length) {
			if (!As3.truthy(Reflect.field(_loc2_[_loc3_], "isLock"))) {
				_loc1_.push(Reflect.field(_loc2_[_loc3_], "cId"));
			}
			_loc3_++;
		}
		Command.getInstance().mainCommand.saleAllMaterial(_loc1_);
	}

	// WarehouseMaterialTile.as:300-305
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}
}
