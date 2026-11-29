package mc.view.main.window.diy;

import com.lipi.LipiUtil;
import com.minutes.ui.collections.LipiCanvas;
import com.minutes.ui.control.JerryTabNavigation;
import com.minutes.ui.core.UIEvent;
import common.MaterialLib;
import mc.control.Command;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.BaseWindow;
import mc.view.common.DataLoading;
import mc.view.main.cursor.Cursor;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.filters.GlowFilter;
import shim.As3;

/**
 * mc.view.main.window.diy.DiyWindow —— DiyWindow.as 逐句对应（issue #90
 * implement 充真身）。牧场装饰主窗（500x410，DiyWindowTitle2 标题素材，
 * mode=true——**原版 ctor 不写 windowName**）：两页签「装饰/看守员」
 * JerryTabNavigation；tabSelect 0/1 分派 getUserItems/getUserHunters；
 * setData 带 tabSelected 时手动补发 UIEvent("JerryTabNavigation
 * .TAB_SELECT") 驱动 tabSelect（JerryTabNavigation 的 selectedIndex
 * setter 不自发事件——ShopWindow 同型先例）；addedToLayer 恒发
 * getUserItems；onMouseMove 经 Cursor.useSystem(true) 复位系统光标。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/DiyWindow.as。
 *
 * PORT-NOTE：`Boolean(data)`/`Boolean(data.tabSelected)` AS3 真值 →
 * As3.truthy；`param1.data == 0`/`== 1` AS3 松等 → As3.floatOf 数值化；
 * data.tabSelected 键经 Reflect（scan_dyn_writes 禁令）。
 */
@:keep
class DiyWindow extends BaseWindow {
	// DiyWindow.as:21-31
	private var mainData:MainData;
	private var hunterTile:HunterTile;
	private var tabNav:JerryTabNavigation;
	private var diyTile:DiyTile;
	private var divaCache:LipiCanvas = null;
	private var loading:DataLoading;

	// DiyWindow.as:33-40（500x410 + DiyWindowTitle2 标题 + mode=true——
	// 原版无 windowName 赋值，照抄）
	public function new() {
		super();
		width = 500;
		height = 410;
		titleIMG = MaterialLib.getInstance().getClass("DiyWindowTitle2");
		this.mode = true;
	}

	// DiyWindow.as:42-45
	private function userItemErr(param1:Event):Void {
		this.loading.errorText = this.mainData.userItemErr;
	}

	// DiyWindow.as:47-50
	private function dataLoaded(param1:Event):Void {
		this.diyTile.dataList = this.mainData.userItems;
	}

	// DiyWindow.as:52-67（init——mainData 单例绑定 + 四路事件订阅 +
	// addTab + DataLoading 居中装配（LINK_CLICK→linkClick、显隐随
	// userItemLoading）+ MOUSE_MOVE 监听）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.mainData = MData.getInstance().mainData;
		this.mainData.addEventListener(MainData.USER_ITEM_LOADING, this.isLoading);
		this.mainData.addEventListener(MainData.USER_ITEMS, this.dataLoaded);
		this.mainData.addEventListener(MainData.USER_HUNTERS, this.dataLoaded_hunter);
		this.mainData.addEventListener(MainData.USER_ITEM_ERR, this.userItemErr);
		this.addTab();
		this.loading = new DataLoading();
		this.loading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.loading.x = (this.width - this.loading.width) * 0.5;
		this.loading.y = (this.height - this.loading.height) * 0.5;
		this.loading.visible = this.mainData.userItemLoading;
		addChild(this.loading);
		addEventListener(MouseEvent.MOUSE_MOVE, this.onMouseMove);
	}

	// DiyWindow.as:69-73
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// DiyWindow.as:75-84（getStringWidth——LipiUtil.getTextLangth+param3*2，
	// 下限 param2——与 ShopWindow/WarehouseWindow 同型公式）
	private function getStringWidth(param1:String, param2:Int = 55, param3:Int = 10):Float {
		var _loc4_:Float = LipiUtil.getTextLangth(param1);
		_loc4_ = _loc4_ + param3 * 2;
		if (_loc4_ < param2) {
			_loc4_ = param2;
		}
		return _loc4_;
	}

	// DiyWindow.as:86-96（setData——三件齐时 tabNav.selectedIndex 写位 +
	// 手动构建 UIEvent("JerryTabNavigation.TAB_SELECT") data=tabSelected
	// 直调 tabSelect——selectedIndex setter 不自发事件的手动补发是核心）
	private function setData():Void {
		var _loc1_:UIEvent = null;
		if (As3.truthy(data) && As3.truthy(Reflect.field(data, "tabSelected")) && As3.truthy(this.tabNav)) {
			this.tabNav.selectedIndex = As3.intOf(Reflect.field(data, "tabSelected"));
			_loc1_ = new UIEvent("JerryTabNavigation.TAB_SELECT");
			_loc1_.data = Reflect.field(data, "tabSelected");
			this.tabSelect(_loc1_);
		}
	}

	// DiyWindow.as:98-108（linkClick——"reload" → getUserItems；
	// "reload2" → getUserHunters）
	private function linkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getUserItems();
		}
		if (param1.data == "reload2") {
			Command.getInstance().mainCommand.getUserHunters();
		}
	}

	// DiyWindow.as:110-113
	private function dataLoaded_hunter(param1:Event):Void {
		this.hunterTile.dataList = this.mainData.userHunters;
	}

	// DiyWindow.as:115-125（tabSelect——param1.data==0 走 getUserItems、
	// ==1 走 getUserHunters——二分互斥无 default）
	private function tabSelect(param1:UIEvent = null):Void {
		if (As3.floatOf(param1.data) == 0) {
			Command.getInstance().mainCommand.getUserItems();
		} else if (As3.floatOf(param1.data) == 1) {
			Command.getInstance().mainCommand.getUserHunters();
		}
	}

	// DiyWindow.as:127-157（addTab——tabNav 皮肤/尺寸装配（与 ShopWindow
	// 同参数族：menuLeftDistance 16/menuSpaceDistance 3/钮 55x22/menuHeight
	// 27/topHeight 2/x9 y50/width 491）+ DiyTile/HunterTile 构造（各挂
	// LINK_CLICK 转发 diyLinkClick/diyLinkClick2；diyInfo 缓存非空直喂）
	// + 两页签「装饰/看守员」共用 GlowFilter(8541973,1,2,2,3,1)）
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
		this.diyTile = new DiyTile();
		this.diyTile.addEventListener(ViewEvent.LINK_CLICK, this.diyLinkClick);
		if (this.mainData.diyInfo != null) {
			this.diyTile.dataList = this.mainData.diyInfo;
		}
		this.hunterTile = new HunterTile();
		this.hunterTile.addEventListener(ViewEvent.LINK_CLICK, this.diyLinkClick2);
		var _loc1_:GlowFilter = new GlowFilter(8541973, 1, 2, 2, 3, 1);
		this.tabNav.addItem("装饰", this.diyTile, this.getStringWidth("装饰"), 22, [_loc1_]);
		this.tabNav.addItem("看守员", this.hunterTile, this.getStringWidth("看守员"), 22, [_loc1_]);
		addChild(this.tabNav);
	}

	// DiyWindow.as:159-163（addedToLayer——super 后恒发 getUserItems——
	// 不分页签）
	override public function addedToLayer():Void {
		super.addedToLayer();
		Command.getInstance().mainCommand.getUserItems();
	}

	// DiyWindow.as:165-168
	private function onMouseMove(param1:MouseEvent):Void {
		Cursor.useSystem(true);
	}

	// DiyWindow.as:170-173
	private function isLoading(param1:Event):Void {
		this.loading.visible = this.mainData.userItemLoading;
	}

	// DiyWindow.as:175-181
	private function diyLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getUserItems();
		}
	}

	// DiyWindow.as:183-189
	private function diyLinkClick2(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getUserHunters();
		}
	}
}
