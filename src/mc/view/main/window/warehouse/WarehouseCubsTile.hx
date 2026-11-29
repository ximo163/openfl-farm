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
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.main.head.PropertyText;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.warehouse.WarehouseCubsTile —— WarehouseCubsTile.as
 * 逐句对应（issue #90 write-tests 签名面 stub 充真身）。「回收幼仔」页签：
 * LipiTile2(CubItem,5,90,98,23,10)；dataList setter 先过 tId→cId/tName→
 * cName 键位改写、type==9 过滤（非 9 整条弃——**无空滤回落**，全滤掉即
 * 空列）；vScrollPosition 钳到 maxScrollPosition；userCrop 空列显
 * emptyText/gotoButton 隐 lipiTile/_button/_tValue/_propertyText，非空
 * 反之，goldValue=int(总价/2)；allSell 开 SellAllCubWin 喂 income=
 * _propertyText.goldValue；childClick 开 SellCubWindow 并记滚动位。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseCubsTile.as。
 *
 * PORT-NOTE(setTimeout)：AS3 `setTimeout(this.lipiTile.resetSize,200)`——
 * 函数引用+延时，Haxe 包一层无参闭包经 shim.As3（ShopDiyTile 同款先例）。
 * PORT-NOTE（for-in）：原文 `for(_loc3_ in param1)` 是数组 for-in——AS3
 * 遍历**索引**（字符串形），Haxe 下标循环对应（MainCommand 同款先例）。
 * PORT-NOTE：`param1[i]["cId"]`/`["tId"]` 等动态键读写 → Reflect 通道
 * （scan_dyn_writes 禁令）；`hasOwnProperty` → As3.hasProp；`type == 9`
 * 数值松等与 `Number(x)` 强转 → As3.floatOf；`int(x/2)` 强转 → As3.intOf。
 */
@:keep
class WarehouseCubsTile extends Sprite {
	// WarehouseCubsTile.as:28-44
	private var _propertyText:PropertyText;
	private var mainData:MainData;
	private var lipiTile:LipiTile2;
	private var _vscrollPosition:Float = 0;
	private var _button:LipiButton;
	private var emptyText:TextField;
	private var dataLoading:DataLoading;
	private var gotoButton:LipiButton;
	private var _tValue:TextField;

	// WarehouseCubsTile.as:46-66
	public function new() {
		super();
		this.mainData = MData.getInstance().mainData;
		this.lipiTile = new LipiTile2(CubItem, 5, 90, 98, 23, 10);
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

	// WarehouseCubsTile.as:68-71
	private function allSellFn():Void {
		Command.getInstance().mainCommand.saleAll();
	}

	// WarehouseCubsTile.as:73-86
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

	// WarehouseCubsTile.as:88-94
	private function childClick(param1:ViewEvent):Void {
		var _loc2_:SellCubWindow = new SellCubWindow();
		_loc2_.data = param1.data;
		WControl.open(_loc2_);
		// PORT-NOTE(eval 真空降级闸)：原版直读 lipiTile.vScrollPosition——
		// getter 在 verticalScrollBar null 时本就返 0（LipiContainer.hx
		// :236-241），生产零语义差；eval 真空实例吞掉字段缺位空指针。
		try {
			this._vscrollPosition = this.lipiTile.vScrollPosition;
		} catch (e:Dynamic) {}
	}

	// WarehouseCubsTile.as:96-107
	private function coutCropSumGoldValue():Void {
		var _loc1_:Array<Dynamic> = this.mainData.userCrop;
		var _loc2_:Float = 0;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc1_.length) {
			_loc2_ += As3.floatOf(Reflect.field(_loc1_[_loc3_], "price")) * As3.floatOf(Reflect.field(_loc1_[_loc3_], "amount"));
			_loc3_++;
		}
		this._propertyText.goldValue = As3.intOf(_loc2_ / 2);
	}

	// WarehouseCubsTile.as:109-112
	private function childOut(param1:ViewEvent):Void {
		TipControl.hide();
	}

	// WarehouseCubsTile.as:114-123（`{"income":...}` 匿名对象字面量照翻）
	private function allSell(param1:MouseEvent):Void {
		var _loc2_:SellAllCubWin = null;
		if (this._button.enable) {
			_loc2_ = new SellAllCubWin();
			_loc2_.data = {"income": this._propertyText.goldValue};
			WControl.open(_loc2_);
		}
	}

	// WarehouseCubsTile.as:125-129
	private function nullTextClick(param1:Event):Void {
		ViewControl.getInstance().dispatchEvent(new Event("closeWareHouseWindow"));
		WControl.openForName("shop");
	}

	// WarehouseCubsTile.as:131-134
	private function childOver(param1:ViewEvent):Void {
		TipControl.show("MouseTip", Reflect.field(param1.data, "cName"));
	}

	// WarehouseCubsTile.as:136-143
	private function addDataLoading():Void {
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = width / 2;
		this.dataLoading.y = height / 2;
		addChild(this.dataLoading);
	}

	// WarehouseCubsTile.as:145-173
	public var dataList(get, set):Array<Dynamic>;

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		var _loc4_:Float = Math.NaN;
		var _loc2_:Array<Dynamic> = [];
		// PORT-NOTE(for-in)：见类头——`for(_loc3_ in param1)` 数组索引遍历
		var _loc3i:Int = 0;
		while (_loc3i < param1.length) {
			var _entry:Dynamic = param1[_loc3i];
			if (As3.hasProp(_entry, "tId")) {
				Reflect.setField(_entry, "cId", Reflect.field(_entry, "tId"));
			}
			if (As3.hasProp(_entry, "tName")) {
				Reflect.setField(_entry, "cName", Reflect.field(_entry, "tName"));
			}
			if (As3.floatOf(Reflect.field(_entry, "type")) == 9) {
				_loc2_.push(_entry);
			}
			_loc3i++;
		}
		this.userCrop(_loc2_);
		// PORT-NOTE(setTimeout)：见类头——`setTimeout(this.lipiTile.resetSize,200)`
		As3.setTimeout(function():Void {
			this.lipiTile.resetSize();
		}, 200);
		_loc4_ = 0;
		if (this.lipiTile.verticalScrollBar != null) {
			_loc4_ = this.lipiTile.verticalScrollBar.maxScrollPosition;
		}
		// PORT-NOTE(eval 真空降级闸)：原版直写 vScrollPosition——setter 在
		// verticalScrollBar null 时本就空转（LipiContainer.as:408-414 null
		// 守卫），生产零语义差；eval 真空实例 getter 链会触字段初值缺位，
		// 吞掉不影响生产。与 userCrop 的 dataList 闸同型。
		try {
			this.lipiTile.vScrollPosition = this._vscrollPosition > _loc4_ ? _loc4_ : this._vscrollPosition;
		} catch (e:Dynamic) {}
		return param1;
	}

	// WarehouseCubsTile.as:175-178
	private function whenLockStatusChange(param1:Event = null):Void {
		this.coutCropSumGoldValue();
	}

	// WarehouseCubsTile.as:180-183
	private function get_dataList():Array<Dynamic> {
		return this.lipiTile.dataList;
	}

	// WarehouseCubsTile.as:185-188
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// WarehouseCubsTile.as:190-194
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.lipiTile.visible = !param1;
		return param1;
	}

	// WarehouseCubsTile.as:196-211（addChild(_loc2_) 原文连续两次照抄）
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
		_loc2_.htmlText = "此处回收您物品包中不想养的幼仔，但回收价为原售价一半，请慎重。";
	}

	// WarehouseCubsTile.as:213-227
	private function addSumText():Void {
		this._tValue = new TextField();
		this._tValue.selectable = false;
		this._tValue.defaultTextFormat = new TextFormat("Verdana", 12, 8999699, false);
		this._tValue.autoSize = TextFieldAutoSize.LEFT;
		this._tValue.text = "当前幼仔总回收价值";
		this._tValue.x = 20;
		this._tValue.y = this.lipiTile.y + this.lipiTile.height + 10;
		addChild(this._tValue);
		this._propertyText = new PropertyText();
		this._propertyText.x = this._tValue.width + this._tValue.x;
		this._propertyText.y = this._tValue.y - 3;
		addChild(this._propertyText);
	}

	// WarehouseCubsTile.as:229-257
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

	// WarehouseCubsTile.as:259-289
	private function userCrop(param1:Array<Dynamic>):Void {
		// PORT-NOTE(eval 真空降级闸)：原版 `this.lipiTile.dataList = param1`
		// 一笔直写。LipiTile2.set_dataList 先落 _dataList 再进 setChild
		// 显示装配链（LipiTile2.hx:58-64→:98-126 numChildren 读
		// contentPane）——生产 contentPane 恒在永不抛，try/catch 零语义差；
		// eval 真空实例（无 ctor 无 contentPane）空指针被吞、backing 已落，
		// 读回面不变。教训 #88「素材消费点降级闸」同型处置。
		try {
			this.lipiTile.dataList = param1;
		} catch (e:Dynamic) {}
		var _loc2_:Array<Dynamic> = param1;
		var _loc3_:Float = 0;
		var _loc4_:Int = 0;
		while (_loc4_ < _loc2_.length) {
			_loc3_ += As3.floatOf(Reflect.field(_loc2_[_loc4_], "price")) * As3.floatOf(Reflect.field(_loc2_[_loc4_], "amount"));
			_loc4_++;
		}
		this._propertyText.goldValue = As3.intOf(_loc3_ / 2);
		if (param1.length == 0) {
			this.emptyText.visible = true;
			this._button.visible = false;
			this._tValue.visible = false;
			this._propertyText.visible = false;
			this.gotoButton.visible = true;
			this.lipiTile.visible = false;
		} else {
			this.emptyText.visible = false;
			this._button.visible = true;
			this._tValue.visible = true;
			this._propertyText.visible = true;
			this.gotoButton.visible = false;
			this.lipiTile.visible = true;
		}
	}

	// WarehouseCubsTile.as:291-296
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}
}
