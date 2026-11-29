package mc.view.main.window.shop;

import com.lipi.LipiUtil;
import com.minutes.ui.control.JerryTabNavigation;
import com.minutes.ui.core.UIEvent;
import common.CommonData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.CommonEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.model.OpenControl;
import mc.model.TinItemsData;
import mc.view.ViewEvent;
import mc.view.common.BaseWindow;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.TextEvent;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.window.shop.ShopWindow —— ShopWindow.as 逐句对应（issue #89
 * write-tests 签名面 stub）。牧场商店主窗（500x440，windowName "shop"）：
 * 四页签（幼仔/食物/道具/装饰），tabSelect 按页签派 getSeedInfo/
 * getToolsInfo/getTinsInfo/getDiyInfo，seedInfo 按 mainData.seedType 四路
 * 过滤 seedInfo 数组（vipAnimal/limitSales/normal/restaurant）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopWindow.as。
 *
 * write-tests stub：ctor/init/addTab 依赖 JerryTabNavigation 与四个 tile
 * 构造（eval 撞库底座缺陷）——seedInfo 过滤/tabSelect 派单/getStringWidth
 * 为忠实直译（纯逻辑，测试钉面）；init/addTab 装配面掷 stub。
 * PORT-NOTE(ExternalInterface)：linkHandler 的
 * `ExternalInterface.call("window.open",...)` 仅 html5 可用 → shim 封装
 * （CLAUDE.md API 映射节）。
 * PORT-NOTE：`data.tabSelected`/`_loc4_["cType"]` 等 AS3 松等 → As3 通道；
 * data 键经 Reflect（scan_dyn_writes 禁令）。
 */
@:keep
class ShopWindow extends BaseWindow {
	// ShopWindow.as:29-41
	private var mainData:MainData;
	private var tabNav:JerryTabNavigation;
	private var cropTile:ShopSeedTile;
	private var diyTile:ShopDiyTile;
	private var tinData:TinItemsData;
	private var toolTile:ShopToolTile;
	private var tinTile:ShopTinTile;

	// ShopWindow.as:43-51
	public function new() {
		super();
		width = 500;
		height = 440;
		titleIMG = MaterialLib.getInstance().getClass("ShopWindowTitle");
		windowName = "shop";
		mode = true;
	}

	// ShopWindow.as:53-59
	private function toolLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getToolsInfo();
			this.toolTile.loadingVisible = true;
		}
	}

	// ShopWindow.as:61-64
	private function shopDiyErr(param1:Event):Void {
		this.diyTile.errText = this.mainData.shopDiyErr;
	}

	// ShopWindow.as:66-71
	private function onGotUserItem(param1:Event):Void {
		if (this.diyTile != null) {
			this.diyTile.updateShopDiyTile(MData.getInstance().mainData.userItems);
		}
	}

	// ShopWindow.as:73-76
	private function showWindow(param1:Event):Void {
		this.visible = true;
	}

	// ShopWindow.as:78-128（init——mainData/tinData 单例绑定 + 14 路事件
	// 订阅（weak reference 第五参 true 照译）+ addTab + 首发 getSeedInfo +
	// 链接文本（x255 y54，LINK→linkHandler）与 NewIcon（x180 y50，禁鼠标）
	// 装配 + setData。
	// PORT-NOTE：`getMaterial("NewIcon") as Sprite` 失配-null → isOfType 门）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		this.mainData = MData.getInstance().mainData;
		this.tinData = MData.getInstance().tinData;
		this.mainData.addEventListener(MainData.SEED_INFO, this.seedInfo, false, 0, true);
		this.mainData.addEventListener(MainData.TOOL_INFO, this.toolInfo, false, 0, true);
		this.mainData.addEventListener(MainData.DIY_INFO, this.diyInfo, false, 0, true);
		this.mainData.addEventListener(MainData.SHOP_SEED_LOADING, this.shopSeedLoading, false, 0, true);
		this.mainData.addEventListener(MainData.SHOP_TOOL_LOADING, this.shopToolLoading, false, 0, true);
		this.mainData.addEventListener(MainData.SHOP_DIY_LOADING, this.shopDiyLoading, false, 0, true);
		this.mainData.addEventListener(MainData.SHOP_SEED_ERR, this.shopSeedErr, false, 0, true);
		this.mainData.addEventListener(MainData.SHOP_TOOL_ERR, this.shopToolErr, false, 0, true);
		this.mainData.addEventListener(MainData.SHOP_DIY_ERR, this.shopDiyErr, false, 0, true);
		this.mainData.addEventListener(MainData.USER_ITEMS, this.onGotUserItem, false, 0, true);
		Command.getInstance().mainCommand.addEventListener("buyDiySuccess", this.onBuyDiySuccess, false, 0, true);
		this.tinData.addEventListener(TinItemsData.LOAD_TINS_SUCCESS, this.tinInfo, false, 0, true);
		this.tinData.addEventListener(TinItemsData.LOAD_TINS_ERROR, this.shopTinErr, false, 0, true);
		this.tinData.addEventListener(TinItemsData.LOAD_STATUS_CHANGED, this.shopTinLoading, false, 0, true);
		ViewControl.getInstance().addEventListener("hideWindow", this.hideWindow);
		ViewControl.getInstance().addEventListener("showWindow", this.showWindow);
		this.addTab();
		Command.getInstance().mainCommand.getSeedInfo();
		var _loc1_:TextFormat = new TextFormat("Verdana", 12, 8999699);
		var _loc2_:TextField = new TextField();
		_loc2_.htmlText = "";
		_loc2_.autoSize = TextFieldAutoSize.LEFT;
		_loc2_.selectable = false;
		addChild(_loc2_);
		_loc2_.x = 255;
		_loc2_.y = 54;
		_loc2_.addEventListener(TextEvent.LINK, this.linkHandler);
		_loc2_.setTextFormat(_loc1_);
		var _nm:Dynamic = MaterialLib.getInstance().getMaterial("NewIcon");
		var _loc3_:Sprite = Std.isOfType(_nm, Sprite) ? cast _nm : null;
		addChild(_loc3_);
		_loc3_.x = 180;
		_loc3_.y = 50;
		_loc3_.mouseChildren = false;
		_loc3_.mouseEnabled = false;
		this.setData();
	}

	// ShopWindow.as:130-133
	private function hideWindow(param1:Event):Void {
		this.visible = false;
	}

	// ShopWindow.as:135-139
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// ShopWindow.as:141-147
	private function onBuyDiySuccess(param1:CommonEvent):Void {
		var _loc2_:Int = As3.intOf(param1.data);
		if (this.diyTile != null) {
			this.diyTile.updateShopDiyTile([{"itemId": _loc2_}]);
		}
	}

	// ShopWindow.as:149-152
	private function shopToolErr(param1:Event):Void {
		this.toolTile.errText = this.mainData.shopToolErr;
	}

	// ShopWindow.as:154-163（getStringWidth——LipiUtil.getTextLangth +
	// param3*2，不足 param2(55)  floor 到 param2。纯逻辑钉面）
	private function getStringWidth(param1:String, param2:Int = 55, param3:Int = 10):Float {
		var _loc4_:Float = LipiUtil.getTextLangth(param1);
		_loc4_ = _loc4_ + param3 * 2;
		if (_loc4_ < param2) {
			_loc4_ = param2;
		}
		return _loc4_;
	}

	// ShopWindow.as:165-171
	private function tinLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().tinCommand.getTinsInfo();
			this.tinTile.loadingVisible = true;
		}
	}

	// ShopWindow.as:173-185
	private function shopDiyLoading(param1:Event):Void {
		if (this.mainData.shopDiyLoading == true) {
			if (this.diyTile != null) {
				this.diyTile.loadingVisible = true;
			}
		} else if (this.diyTile != null) {
			this.diyTile.loadingVisible = false;
		}
	}

	// ShopWindow.as:187-192
	private function tinInfo(param1:Event):Void {
		if (this.tinTile != null) {
			this.tinTile.dataList = this.tinData.allTinItems;
		}
	}

	// ShopWindow.as:194-198
	private function diyInfo(param1:Event):Void {
		this.diyTile.dataList = this.mainData.diyInfo;
		Command.getInstance().mainCommand.getUserItems();
	}

	// ShopWindow.as:200-209（setData——data.tabSelected 存在且 tabNav 就绪时
	// 置 selectedIndex 并手动构造 UIEvent 走 tabSelect。
	// PORT-NOTE：`Boolean(data.tabSelected)` AS3 真值 → As3.truthy；键经 Reflect）
	private function setData():Void {
		var _loc1_:UIEvent = null;
		if (As3.truthy(this.data) && As3.truthy(Reflect.field(this.data, "tabSelected")) && this.tabNav != null) {
			this.tabNav.selectedIndex = As3.intOf(Reflect.field(this.data, "tabSelected"));
			_loc1_ = new UIEvent("JerryTabNavigation.TAB_SELECT");
			_loc1_.data = Reflect.field(this.data, "tabSelected");
			this.tabSelect(_loc1_);
		}
	}

	// ShopWindow.as:211-214
	private function toolInfo(param1:Event):Void {
		this.toolTile.dataList = this.mainData.toolsInfo;
	}

	// ShopWindow.as:216-219（linkHandler——ExternalInterface.call window.open
	// → QQOutlets.call，qq-outlet 先例）
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}

	// ShopWindow.as:221-224
	private function shopTinErr(param1:Event):Void {
		this.tinTile.errText = this.tinData.shopTinInfoErr;
	}

	// ShopWindow.as:226-272（addTab——tabNav 皮肤/尺寸装配 + 四 tile 构造
	// 并 addItem（幼仔/食物/道具/装饰，宽度各经 getStringWidth，GlowFilter
	// (8541973,1,2,2,3,1) 共用一件照译）；tile 已挂非空缓存直接喂 dataList）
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
		this.cropTile = new ShopSeedTile();
		this.cropTile.addEventListener(ViewEvent.LINK_CLICK, this.cropLinkClick);
		if (this.mainData.seedInfo != null) {
			this.cropTile.dataList = this.mainData.seedInfo;
		}
		this.toolTile = new ShopToolTile();
		this.toolTile.addEventListener(ViewEvent.LINK_CLICK, this.toolLinkClick);
		if (this.mainData.toolsInfo != null) {
			this.toolTile.dataList = this.mainData.toolsInfo;
		}
		this.tinTile = new ShopTinTile();
		this.tinTile.addEventListener(ViewEvent.LINK_CLICK, this.tinLinkClick);
		this.diyTile = new ShopDiyTile();
		this.diyTile.addEventListener(ViewEvent.LINK_CLICK, this.diyLinkClick);
		if (this.mainData.diyInfo != null) {
			this.diyTile.dataList = this.mainData.diyInfo;
		}
		var _loc1_:GlowFilter = new GlowFilter(8541973, 1, 2, 2, 3, 1);
		this.tabNav.addItem("幼仔", this.cropTile, this.getStringWidth("幼仔"), 22, [_loc1_]);
		this.tabNav.addItem("食物", this.toolTile, this.getStringWidth("食物"), 22, [_loc1_]);
		this.tabNav.addItem("道具", this.tinTile, this.getStringWidth("道具"), 22, [_loc1_]);
		this.tabNav.addItem("装饰", this.diyTile, this.getStringWidth("装饰"), 22, [_loc1_]);
		addChild(this.tabNav);
	}

	// ShopWindow.as:274-286
	private function shopSeedLoading(param1:Event):Void {
		if (this.mainData.shopSeedLoading == true) {
			if (this.cropTile != null) {
				this.cropTile.loadingVisible = true;
			}
		} else if (this.cropTile != null) {
			this.cropTile.loadingVisible = false;
		}
	}

	// ShopWindow.as:288-291
	private function shopSeedErr(param1:Event):Void {
		this.cropTile.errText = this.mainData.shopSeedErr;
	}

	// ShopWindow.as:293-320（tabSelect——0:getSeedInfo；1:OpenControl.open("tool")
	// || true → getToolsInfo（||true 原版死代码照译）否则 getDiyInfo；
	// 2:tinTile 非空 getTinsInfo 否则 getDiyInfo；3:getDiyInfo。
	// PORT-NOTE：`param1.data == 0` 等 AS3 松等 → As3.floatOf）
	private function tabSelect(param1:UIEvent = null):Void {
		if (As3.floatOf(param1.data) == 0) {
			Command.getInstance().mainCommand.getSeedInfo();
		} else if (As3.floatOf(param1.data) == 1) {
			if (OpenControl.open("tool") || true) {
				Command.getInstance().mainCommand.getToolsInfo();
			} else {
				Command.getInstance().mainCommand.getDiyInfo();
			}
		} else if (As3.floatOf(param1.data) == 2) {
			if (this.tinTile != null) {
				Command.getInstance().tinCommand.getTinsInfo();
			} else {
				Command.getInstance().mainCommand.getDiyInfo();
			}
		} else if (As3.floatOf(param1.data) == 3) {
			Command.getInstance().mainCommand.getDiyInfo();
		}
	}

	// ShopWindow.as:322-334
	private function shopTinLoading(param1:Event):Void {
		if (this.tinData.loadingData == true) {
			if (this.tinTile != null) {
				this.tinTile.loadingVisible = true;
			}
		} else if (this.tinTile != null) {
			this.tinTile.loadingVisible = false;
		}
	}

	// ShopWindow.as:336-342
	private function diyLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getDiyInfo();
			this.diyTile.loadingVisible = true;
		}
	}

	// ShopWindow.as:344-356
	private function shopToolLoading(param1:Event):Void {
		if (this.mainData.shopToolLoading == true) {
			if (this.toolTile != null) {
				this.toolTile.loadingVisible = true;
			}
		} else if (this.toolTile != null) {
			this.toolTile.loadingVisible = false;
		}
	}

	// ShopWindow.as:358-364
	private function cropLinkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().mainCommand.getSeedInfo();
			this.cropTile.loadingVisible = true;
		}
	}

	// ShopWindow.as:366-415（seedInfo——按 mainData.seedType 四路过滤：
	// vipAnimal：hasOwnProperty("isvip") && isvip.toString()=="1"；
	// limitSales：hasOwnProperty("cType")&&cType==6 && hasOwnProperty("deadline")
	// &&deadline>0，末尾 sortOn("deadline", DESCENDING|NUMERIC)；
	// normal：(无 isvip 或 isvip!=1) && (无 cType 或 cType!=6) && cType!=4；
	// restaurant：同上前两条件 && cType==4。纯逻辑钉面。
	// PORT-NOTE：`isvip.toString() == "1"` 是字符串相等（严格），`cType == 6`
	// 是数值松等 → As3.floatOf；`deadline > 0`/`cType != 4` 同。
	// Haxe Array 无 sortOn——手写降序比较器等价 DESCENDING|NUMERIC）
	private function seedInfo(param1:Event):Void {
		var _loc4_:Dynamic = null;
		var _loc2_:Array<Dynamic> = [];
		var _loc3_:Float = As3.floatOf(CommonData.serverTime);
		for (_loc4_ in this.mainData.seedInfo) {
			if (this.mainData.seedType == "vipAnimal") {
				if (As3.hasProp(_loc4_, "isvip") && Std.string(Reflect.field(_loc4_, "isvip")) == "1") {
					_loc2_.push(_loc4_);
				}
			} else if (this.mainData.seedType == "limitSales") {
				if (As3.hasProp(_loc4_, "cType") && As3.floatOf(Reflect.field(_loc4_, "cType")) == 6) {
					if (As3.hasProp(_loc4_, "deadline") && As3.floatOf(Reflect.field(_loc4_, "deadline")) > 0) {
						_loc2_.push(_loc4_);
					}
				}
			} else if ((As3.hasProp(_loc4_, "isvip") && As3.floatOf(Reflect.field(_loc4_, "isvip")) != 1 || !As3.hasProp(_loc4_, "isvip")) && (As3.hasProp(_loc4_, "cType") && As3.floatOf(Reflect.field(_loc4_, "cType")) != 6 || !As3.hasProp(_loc4_, "cType"))) {
				if (this.mainData.seedType == "normal") {
					if (As3.floatOf(Reflect.field(_loc4_, "cType")) != 4) {
						_loc2_.push(_loc4_);
					}
				} else if (As3.floatOf(Reflect.field(_loc4_, "cType")) == 4) {
					_loc2_.push(_loc4_);
				}
			}
		}
		if (this.mainData.seedType == "limitSales") {
			As3.sortOnNumericDesc(_loc2_, "deadline");
		}
		this.cropTile.dataList = _loc2_;
	}
}
