package mc.view.main.window.warehouse;

import com.lipi.LipiUtil;
import com.minutes.ui.control.JerryTabNavigation;
import com.minutes.ui.core.UIEvent;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.CommonEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.view.ViewEvent;
import mc.view.common.BaseWindow;
import openfl.events.Event;
import openfl.filters.GlowFilter;
import shim.As3;

/**
 * mc.view.main.window.warehouse.WarehouseWindow —— WarehouseWindow.as 逐句
 * 对应（issue #90 write-tests 签名面 stub 充真身）。牧场仓库主窗
 * （500x380，windowName "warehouse"）：三页签「动物产品/回收幼仔/材料」
 * JerryTabNavigation 容器；addedToLayer 首开只发 getUserCrop、_firstOpen
 * 翻转后才补 getUserMaterial；tabSelect 0/1/2 分派 getUserCrop/getUserCub/
 * getUserMaterial；sellCropSuccess/sellMaterialSuccess 应答回减 amount。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/WarehouseWindow.as。
 *
 * PORT-NOTE：`param1.data == 0` 等 AS3 数值松等 → As3.floatOf（ShopWindow
 * 同款先例）；`param1.data.post_data.cId` 动态键链与 `_loc4_[_loc6_]
 * ["amount"] -= x` 动态键读写 → Reflect 通道（scan_dyn_writes 禁令）；
 * `int(param1.data.post_data.cId)` 强转 → As3.intOf。
 */
@:keep
class WarehouseWindow extends BaseWindow {
	// WarehouseWindow.as:22-34
	private var mainData:MainData;
	private var farmData:FarmData;
	private var warehouseCubsTile:WarehouseCubsTile;
	private var tabNav:JerryTabNavigation;
	private var warehouseMaterialTile:WarehouseMaterialTile;
	private var _firstOpen:Bool = true;
	private var warehouseProductTile:WarehouseProductTile;

	// WarehouseWindow.as:36-44
	public function new() {
		super();
		width = 500;
		height = 380;
		titleIMG = MaterialLib.getInstance().getClass("WareHouseWindowTitle");
		windowName = "warehouse";
		mode = true;
	}

	// WarehouseWindow.as:46-59
	private function userCropLoading(param1:Event):Void {
		if (this.mainData.userCropLoading == true) {
			if (this.warehouseProductTile != null) {
				this.warehouseProductTile.loadingVisible = true;
			}
		} else if (this.warehouseProductTile != null) {
			this.warehouseProductTile.loadingVisible = false;
		}
	}

	// WarehouseWindow.as:61-64
	private function userMaterialErr(param1:Event):Void {
		this.warehouseMaterialTile.errText = MData.getInstance().mainData.userMaterialErr;
	}

	// WarehouseWindow.as:66-75
	override public function addedToLayer():Void {
		super.addedToLayer();
		Command.getInstance().mainCommand.getUserCrop();
		if (!this._firstOpen) {
			Command.getInstance().mainCommand.getUserMaterial();
		}
		this._firstOpen = false;
	}

	// WarehouseWindow.as:77-100（`param1.data.post_data.cId`——CommonEvent
	// .data 是真访问器直读，post_data/cId 两级动态键走 Reflect；`_loc4_
	// [_loc6_]["amount"] -= _loc3_` 动态键读改写 Reflect——AS3 的 -= 在
	// undefined 键上是 NaN，此处键恒在（同一对象 amount 键来自服务端），
	// floatOf 数值化后减，等价原文语义面）
	private function onSellMaterialSuc(param1:CommonEvent):Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		var _loc6_:Int = 0;
		var _loc2_:Int = As3.intOf(Reflect.field(Reflect.field(param1.data, "post_data"), "cId"));
		var _loc3_:Int = As3.intOf(Reflect.field(Reflect.field(param1.data, "post_data"), "num"));
		if (this.warehouseMaterialTile != null) {
			_loc4_ = this.warehouseMaterialTile.dataList;
			_loc5_ = As3.intOf(_loc4_.length);
			_loc6_ = 0;
			while (_loc6_ < _loc5_) {
				if (As3.floatOf(Reflect.field(_loc4_[_loc6_], "cId")) == _loc2_) {
					Reflect.setField(_loc4_[_loc6_], "amount", As3.floatOf(Reflect.field(_loc4_[_loc6_], "amount")) - _loc3_);
					break;
				}
				_loc6_++;
			}
			this.warehouseMaterialTile.updateMaterialItemNum(_loc2_, _loc3_);
		}
	}

	// WarehouseWindow.as:102-115
	private function userMaterialLoading(param1:Event):Void {
		if (this.mainData.userMaterialLoading == true) {
			if (this.warehouseMaterialTile != null) {
				this.warehouseMaterialTile.loadingVisible = true;
			}
		} else if (this.warehouseMaterialTile != null) {
			this.warehouseMaterialTile.loadingVisible = false;
		}
	}

	// WarehouseWindow.as:117-140
	private function onSellCropSuc(param1:CommonEvent):Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		var _loc6_:Int = 0;
		var _loc2_:Int = As3.intOf(Reflect.field(Reflect.field(param1.data, "post_data"), "cId"));
		var _loc3_:Int = As3.intOf(Reflect.field(Reflect.field(param1.data, "post_data"), "num"));
		if (this.warehouseProductTile != null) {
			_loc4_ = this.warehouseProductTile.dataList;
			_loc5_ = As3.intOf(_loc4_.length);
			_loc6_ = 0;
			while (_loc6_ < _loc5_) {
				if (As3.floatOf(Reflect.field(_loc4_[_loc6_], "cId")) == _loc2_) {
					Reflect.setField(_loc4_[_loc6_], "amount", As3.floatOf(Reflect.field(_loc4_[_loc6_], "amount")) - _loc3_);
					break;
				}
				_loc6_++;
			}
			this.warehouseProductTile.updateProductNum(_loc2_, _loc3_);
		}
	}

	// WarehouseWindow.as:142-160
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.mainData = MData.getInstance().mainData;
		this.farmData = MData.getInstance().farmData;
		this.mainData.addEventListener(MainData.USER_CROP_LOADING, this.userCropLoading, false, 0, true);
		this.mainData.addEventListener(MainData.USER_CROP, this.userCrop, false, 0, true);
		this.mainData.addEventListener(MainData.USER_CROP_ERR, this.userCropErr, false, 0, true);
		this.mainData.addEventListener(MainData.USER_CUB_LOADING, this.userCubLoading, false, 0, true);
		this.mainData.addEventListener(MainData.USER_CUB, this.userCub, false, 0, true);
		this.mainData.addEventListener(MainData.USER_CUB_ERR, this.userCubErr, false, 0, true);
		this.mainData.addEventListener(MainData.USER_MATERIAL_LOADING, this.userMaterialLoading, false, 0, true);
		this.mainData.addEventListener(MainData.USER_MATERIAL, this.userMaterial, false, 0, true);
		this.mainData.addEventListener(MainData.USER_MATERIAL_ERR, this.userMaterialErr, false, 0, true);
		Command.getInstance().mainCommand.addEventListener("sellMaterialSuccess", this.onSellMaterialSuc);
		Command.getInstance().mainCommand.addEventListener("sellCropSuccess", this.onSellCropSuc);
		ViewControl.getInstance().addEventListener("closeWareHouseWindow", this._closeHandler);
		ViewControl.getInstance().addEventListener("animal_change", this.reLoadUserSeed);
		this.addTab();
	}

	// WarehouseWindow.as:162-165
	private function _closeHandler(param1:Event):Void {
		this.closeHandler();
	}

	// WarehouseWindow.as:167-170
	private function userMaterial(param1:Event):Void {
		this.warehouseMaterialTile.dataList = MData.getInstance().mainData.userMaterial;
	}

	// WarehouseWindow.as:172-185
	private function userCubLoading(param1:Event):Void {
		if (this.mainData.userCubLoading == true) {
			if (this.warehouseCubsTile != null) {
				this.warehouseCubsTile.loadingVisible = true;
			}
		} else if (this.warehouseCubsTile != null) {
			this.warehouseCubsTile.loadingVisible = false;
		}
	}

	// WarehouseWindow.as:187-194
	private function materialLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getUserMaterial();
			this.warehouseMaterialTile.loadingVisible = true;
		}
	}

	// WarehouseWindow.as:196-205
	private function getStringWidth(param1:String, param2:Int = 55, param3:Int = 10):Float {
		var _loc4_:Float = LipiUtil.getTextLangth(param1);
		_loc4_ = _loc4_ + param3 * 2;
		if (_loc4_ < param2) {
			_loc4_ = param2;
		}
		return _loc4_;
	}

	// WarehouseWindow.as:207-210
	private function userCubErr(param1:Event):Void {
		this.warehouseCubsTile.errText = MData.getInstance().mainData.userCubErr;
	}

	// WarehouseWindow.as:212-215
	private function userCub(param1:Event):Void {
		this.warehouseCubsTile.dataList = MData.getInstance().mainData.userCub;
	}

	// WarehouseWindow.as:217-220
	private function userCropErr(param1:Event):Void {
		this.warehouseProductTile.errText = this.mainData.userCropErr;
	}

	// WarehouseWindow.as:222-236（`param1.data == 0` 数值松等 → As3.floatOf，
	// 见类头 PORT-NOTE；三命互斥无 default 支照译）
	public function tabSelect(param1:UIEvent = null):Void {
		if (As3.floatOf(param1.data) == 0) {
			Command.getInstance().mainCommand.getUserCrop();
		} else if (As3.floatOf(param1.data) == 1) {
			Command.getInstance().mainCommand.getUserCub();
		} else if (As3.floatOf(param1.data) == 2) {
			Command.getInstance().mainCommand.getUserMaterial();
		}
	}

	// WarehouseWindow.as:238-245
	private function childLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getUserCub();
			this.warehouseCubsTile.loadingVisible = true;
		}
	}

	// WarehouseWindow.as:247-281
	private function addTab():Void {
		this.tabNav = new JerryTabNavigation();
		this.tabNav.selectedFontStyle(12, 16777215, "", false);
		this.tabNav.defaultFontStyle(12, 16777215);
		this.tabNav.menuLeftDistance = 16;
		this.tabNav.menuSpaceDistance = 3;
		this.tabNav.menuDefaultButtonWidth = 55;
		this.tabNav.menuDefaultButtonHeight = 22;
		this.tabNav.menuHeight = 27;
		this.tabNav.topHeight = 2;
		this.tabNav.x = 9;
		this.tabNav.y = 50;
		this.tabNav.menuBgClass = MaterialLib.getInstance().getClass("TabBg");
		this.tabNav.width = 491;
		this.tabNav.menuDefaultSkin = MaterialLib.getInstance().getClass("TabDefault");
		this.tabNav.menuSelectedSkin = MaterialLib.getInstance().getClass("TabSelected");
		this.tabNav.addEventListener(JerryTabNavigation.TAB_SELECT, this.tabSelect);
		this.warehouseProductTile = new WarehouseProductTile();
		this.warehouseProductTile.addEventListener(ViewEvent.LINK_CLICK, this.productLinkClick);
		if (this.mainData.userCrop != null) {
			this.warehouseProductTile.dataList = this.mainData.userCrop;
		}
		this.warehouseMaterialTile = new WarehouseMaterialTile();
		this.warehouseMaterialTile.addEventListener(ViewEvent.LINK_CLICK, this.materialLinkClick);
		this.warehouseCubsTile = new WarehouseCubsTile();
		this.warehouseCubsTile.addEventListener(ViewEvent.LINK_CLICK, this.childLinkClick);
		var _loc1_:GlowFilter = new GlowFilter(8541973, 1, 2, 2, 3, 1);
		this.tabNav.addItem("动物产品", this.warehouseProductTile, this.getStringWidth("动物产品"), 22, [_loc1_]);
		this.tabNav.addItem("回收幼仔", this.warehouseCubsTile, this.getStringWidth("回收幼仔"), 22, [_loc1_]);
		this.tabNav.addItem("材料", this.warehouseMaterialTile, this.getStringWidth("材料"), 22, [_loc1_]);
		addChild(this.tabNav);
		this.mainData.dispatchEvent(new ModelEvent("OkForWareHouse"));
	}

	// WarehouseWindow.as:283-287
	private function reLoadUserSeed(param1:Event):Void {
		this.farmData.reloadUserSeed = true;
		Command.getInstance().mainCommand.getUserCub();
	}

	// WarehouseWindow.as:289-293
	public function OkForWareHouse(param1:Int):Void {
		this.tabNav.selectedIndex = param1;
		Command.getInstance().mainCommand.getUserCub();
	}

	// WarehouseWindow.as:295-298
	private function userCrop(param1:Event):Void {
		this.warehouseProductTile.dataList = this.mainData.userCrop;
	}

	// WarehouseWindow.as:300-307
	private function productLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getUserCrop();
			this.warehouseProductTile.loadingVisible = true;
		}
	}
}
