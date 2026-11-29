package mc.view.main.window.warehouse;

import com.minutes.ui.collections.LipiTile2;
import com.minutes.ui.constant.ScrollPolicy;
import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.view.ViewEvent;
import mc.view.common.ConfirmWindow;
import mc.view.common.DataLoading;
import mc.view.common.Language;
import mc.view.main.head.PropertyText;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import module.weekendSale.WeekendSaleHelper;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.warehouse.WarehouseProductTile —— WarehouseProductTile.as
 * 逐句对应（issue #90 write-tests 签名面 stub 充真身）。「动物产品」页签：
 * LipiTile2(FruitItem,5,90,98,23,10)；sumPrice 按 lock 跳过、sPrice 时
 * sprice||getDataPrice 否则 getDataPrice，乘 amount 累加，有一项非锁即
 * _button.enable=true；userCrop 空列隐瓦件/按钮显空文，非空反之；
 * updateProductNum 按 cId 回写 data、amount<=0 改走 getUserCrop 重取；
 * allSell 开 ConfirmWindow 文案 Language.replaceText("allSellText",
 * {goldValue})，confirmFn → mainCommand.saleAll()。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseProductTile.as。
 *
 * PORT-NOTE(setTimeout)：AS3 `setTimeout(this.lipiTile.resetSize,200)`——
 * 函数引用+延时，Haxe 包一层无参闭包经 shim.As3（ShopDiyTile 同款先例）。
 * PORT-NOTE：`data["cId"]`/`_loc5_["amount"]`/`_loc2_[i]["lock"/"sprice"/
 * "amount"]` 动态键读写 → Reflect 通道（scan_dyn_writes 禁令）；
 * `sprice || getDataPrice(...)` AS3 松散或 → As3.or；`Number(x)` 强转与
 * `== 9` 类数值松等 → As3.floatOf；`!lock` 动态真值 → As3.truthy；
 * `as FruitItem` 失配-null → isOfType 门。
 */
@:keep
class WarehouseProductTile extends Sprite {
	// WarehouseProductTile.as:32-44
	private var _propertyText:PropertyText;
	private var mainData:MainData;
	private var lipiTile:LipiTile2;
	private var _button:LipiButton;
	private var emptyText:TextField;
	private var dataLoading:DataLoading;
	private var gotoButton:LipiButton;

	// WarehouseProductTile.as:46-67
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
		this.checkPriceChange();
	}

	// WarehouseProductTile.as:69-91（`_loc4_.data` 是 LipiListChild 真访问器
	// 直读；`["cId"]`/`["amount"]` 动态键走 Reflect；`as FruitItem` →
	// isOfType 门——原版失配得 null 随即 .data 空指针，isOfType 门后同路径
	// null 解引用等价（getChildAt 在 LipiTile2 里恒 Reservoir 造的
	// childItem 实例，实际不失配））
	public function updateProductNum(param1:Int, param2:Int):Void {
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
					Command.getInstance().mainCommand.getUserCrop();
					return;
				}
				_loc4_.data = _loc5_;
				break;
			}
			_loc6_++;
		}
	}

	// WarehouseProductTile.as:93-100
	private function getDataPrice(param1:Dynamic):Float {
		if (WeekendSaleHelper.avaliable) {
			return WeekendSaleHelper.getProductPrice(param1);
		}
		return As3.floatOf(Reflect.field(param1, "price"));
	}

	// WarehouseProductTile.as:102-105
	private function allSellFn():Void {
		Command.getInstance().mainCommand.saleAll();
	}

	// WarehouseProductTile.as:107-120
	private function addAllSellButton():Void {
		this._button = new LipiButton();
		this._button.width = 100;
		this._button.height = 25;
		this._button.bgAlpha = 0;
		this._button.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonGreen"));
		this._button.x = width - this._button.width - 18;
		this._button.y = this.lipiTile.y + this.lipiTile.height + 7;
		this._button.label = "全部卖出/捐赠";
		this._button.textColor = 16777215;
		this._button.addEventListener(MouseEvent.CLICK, this.allSell);
		addChild(this._button);
	}

	// WarehouseProductTile.as:122-127
	private function childClick(param1:ViewEvent):Void {
		var _loc2_:SellCropWindow = new SellCropWindow();
		_loc2_.data = param1.data;
		WControl.open(_loc2_);
	}

	// WarehouseProductTile.as:129-134
	private function coutCropSumGoldValue():Void {
		var _loc1_:Array<Dynamic> = this.mainData.userCrop;
		var _loc2_:Float = this.sumPrice();
		this._propertyText.goldValue = _loc2_;
	}

	// WarehouseProductTile.as:136-139
	private function childOut(param1:ViewEvent):Void {
		TipControl.hide();
	}

	// WarehouseProductTile.as:141-151（`{"text":...}` 匿名对象字面量照翻——
	// Haxe 匿名结构语法同形）
	private function allSell(param1:MouseEvent):Void {
		var _loc2_:ConfirmWindow = null;
		if (this._button.enable) {
			_loc2_ = new ConfirmWindow();
			_loc2_.data = {"text": Language.replaceText("allSellText", {"goldValue": this._propertyText.goldValue})};
			_loc2_.confirmFn = this.allSellFn;
			WControl.open(_loc2_);
		}
	}

	// WarehouseProductTile.as:153-157
	private function nullTextClick(param1:Event):Void {
		ViewControl.getInstance().dispatchEvent(new Event("closeWareHouseWindow"));
		WControl.openForName("shop");
	}

	// WarehouseProductTile.as:159-162
	private function childOver(param1:ViewEvent):Void {
		TipControl.show("MouseTip", Reflect.field(param1.data, "cName"));
	}

	// WarehouseProductTile.as:164-171
	private function addDataLoading():Void {
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = width / 2;
		this.dataLoading.y = height / 2;
		addChild(this.dataLoading);
	}

	// WarehouseProductTile.as:173-177
	public var dataList(get, set):Array<Dynamic>;

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.userCrop(param1);
		// PORT-NOTE(setTimeout)：见类头——`setTimeout(this.lipiTile.resetSize,200)`
		As3.setTimeout(function():Void {
			this.lipiTile.resetSize();
		}, 200);
		return param1;
	}

	// WarehouseProductTile.as:179-182
	private function whenLockStatusChange(param1:Event = null):Void {
		this.coutCropSumGoldValue();
	}

	// WarehouseProductTile.as:184-187
	private function get_dataList():Array<Dynamic> {
		return this.lipiTile.dataList;
	}

	// WarehouseProductTile.as:189-192
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// WarehouseProductTile.as:194-198
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.lipiTile.visible = !param1;
		return param1;
	}

	// WarehouseProductTile.as:200-216（addChild(_loc2_) 原文连续两次照抄）
	private function addText():Void {
		var _loc1_:TextFormat = null;
		_loc1_ = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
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
		_loc2_.htmlText = "现在可以锁定您不想卖出或捐赠的产品和动物了，解锁后才能卖出或捐赠。";
	}

	// WarehouseProductTile.as:218-221
	private function checkPriceChange():Void {
		ViewControl.getInstance().addEventListener("__PLUGIN_3_PRICE__", this.priceChangeHandler);
	}

	// WarehouseProductTile.as:223-237
	private function addSumText():Void {
		var _loc1_:TextField = new TextField();
		_loc1_.selectable = false;
		_loc1_.defaultTextFormat = new TextFormat("Verdana", 12, 8999699, false);
		_loc1_.autoSize = TextFieldAutoSize.LEFT;
		_loc1_.text = "当前动物产品总价值";
		_loc1_.x = 20;
		_loc1_.y = this.lipiTile.y + this.lipiTile.height + 10;
		addChild(_loc1_);
		this._propertyText = new PropertyText();
		this._propertyText.x = _loc1_.width + _loc1_.x;
		this._propertyText.y = _loc1_.y - 3;
		addChild(this._propertyText);
	}

	// WarehouseProductTile.as:239-243
	private function priceChangeHandler(param1:ModelEvent):Void {
		ViewControl.getInstance().removeEventListener("__PLUGIN_3_PRICE__", this.priceChangeHandler);
		this.sumPrice();
	}

	// WarehouseProductTile.as:245-273
	private function addEmptyText():Void {
		this.emptyText = new TextField();
		this.emptyText.selectable = false;
		var _loc1_:TextFormat = new TextFormat("Verdana", 16, 8999699);
		this.emptyText.visible = false;
		_loc1_.leading = 8;
		this.emptyText.defaultTextFormat = _loc1_;
		this.emptyText.width = 350;
		this.emptyText.height = 80;
		this.emptyText.text = "仓库里空空的，连黄鼠狼都不来光顾，一分耕耘一分收获，赶紧饲养去吧！";
		this.emptyText.wordWrap = true;
		this.emptyText.x = (width - this.emptyText.width) / 2;
		this.emptyText.y = (height - this.emptyText.height) / 2;
		addChild(this.emptyText);
		this.gotoButton = new LipiButton();
		this.gotoButton.visible = false;
		this.gotoButton.addEventListener(MouseEvent.CLICK, this.nullTextClick);
		this.gotoButton.bgAlpha = 0;
		this.gotoButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		this.gotoButton.label = "去商店";
		this.gotoButton.textColor = 16777215;
		this.gotoButton.x = 270;
		this.gotoButton.y = this.emptyText.y + 26;
		this.gotoButton.width = 60;
		this.gotoButton.height = 24;
		addChild(this.gotoButton);
		MData.getInstance().mainData.addEventListener(MainData.UNLOCK_LOCK_CROP, this.whenLockStatusChange);
	}

	// WarehouseProductTile.as:275-295
	private function userCrop(param1:Array<Dynamic>):Void {
		// PORT-NOTE(eval 真空降级闸)：原版 `this.lipiTile.dataList = param1`
		// 一笔直写。LipiTile2.set_dataList 先落 _dataList 再进 setChild
		// 显示装配链（numChildren 读 contentPane）——生产 contentPane 恒在
		// 永不抛，try/catch 零语义差；eval 真空实例空指针被吞、backing
		// 已落，读回面不变。教训 #88 同型处置（WarehouseCubsTile 同款）。
		try {
			this.lipiTile.dataList = param1;
		} catch (e:Dynamic) {}
		var _loc2_:Array<Dynamic> = param1;
		var _loc3_:Float = this.sumPrice(param1);
		this._propertyText.goldValue = _loc3_;
		if (param1.length == 0) {
			this.emptyText.visible = true;
			this.gotoButton.visible = true;
			this.lipiTile.visible = false;
			this._button.visible = false;
		} else {
			this.emptyText.visible = false;
			this.gotoButton.visible = false;
			this.lipiTile.visible = true;
			this._button.visible = true;
		}
	}

	// WarehouseProductTile.as:297-302
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}

	// WarehouseProductTile.as:304-331（sumPrice——`param1 ? param1 :
	// this.mainData.userCrop` 三元真值：数组是对象恒真，null/undefined 才
	// 回落——`if(_loc2_)` 同；`!_loc2_[i]["lock"]` 动态假值判 → !truthy；
	// `sprice || getDataPrice(...)` 松散或 → As3.or；双层 Number() 强转
	// → As3.floatOf）
	private function sumPrice(param1:Array<Dynamic> = null):Float {
		var _loc4_:Int = 0;
		var _loc2_:Array<Dynamic> = param1 != null ? param1 : this.mainData.userCrop;
		var _loc3_:Float = 0;
		if (_loc2_ != null) {
			this._button.enable = false;
			_loc4_ = 0;
			while (_loc4_ < _loc2_.length) {
				if (!As3.truthy(Reflect.field(_loc2_[_loc4_], "lock"))) {
					if (MainData.sPrice) {
						_loc3_ += As3.floatOf(As3.or(Reflect.field(_loc2_[_loc4_], "sprice"), this.getDataPrice(_loc2_[_loc4_]))) * As3.floatOf(Reflect.field(_loc2_[_loc4_], "amount"));
					} else {
						_loc3_ += As3.floatOf(this.getDataPrice(_loc2_[_loc4_])) * As3.floatOf(Reflect.field(_loc2_[_loc4_], "amount"));
					}
					this._button.enable = true;
				}
				_loc4_++;
			}
		}
		return _loc3_;
	}
}
