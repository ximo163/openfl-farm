package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiTile2;
import com.qzone.qui.containers.HBox;
import com.qzone.qui.controls.Button;
import com.qzone.qui.controls.scrollClasses.ScrollPolicy;
import com.qzone.qui.core.Align;
import com.qzone.qui.makers.RadioGroup;
import com.qzone.qui.utils.TextFormatUtil;
import common.CommonData;
import common.MaterialLib;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.main.windowControl.WindowClassLib;
import module.missionActivity.MissionActivityHelper;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import shim.As3;

/**
 * mc.view.main.window.shop.ShopTinTile —— ShopTinTile.as 逐句对应（issue #89
 * write-tests 签名面 stub）。「道具」页签瓦件容器：常规道具/武器双过滤，
 * groupSeeds 按 appid==353 分缓存，dataList setter 按 _filterType 路由进
 * LipiTile2（5 列 90x98）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopTinTile.as。
 *
 * write-tests stub：ctor 依赖 LipiTile2/HBox（eval 撞库底座缺陷），
 * groupSeeds/dataList 路由/errText/loadingVisible 为忠实直译（纯逻辑，
 * 测试钉面）。
 * PORT-NOTE（CommonData.shopTinPage/shopVScroll）：Master2 部署用 mcloader
 * 系 CommonData（mcloader CommonData.as:29/:31 声明 shopVScroll/shopTinPage），
 * 仓内 src/common/CommonData.hx 是 happyfarm 系、尚缺这两个静态位——本类
 * 引用之，implement 充真身时需在 CommonData 补声明（或经 Reflect 通道）。
 * PORT-NOTE(setTimeout)：AS3 flash.utils.setTimeout → As3.setTimeout（无参
 * 闭包，Cursor 先例）；原文传引用+延时，此处包一层。
 */
@:keep
class ShopTinTile extends Sprite {
	// ShopTinTile.as:25-39
	private var hBox:HBox;
	private var _weaponCache:Array<Dynamic>;
	private var _normalCache:Array<Dynamic>;
	private var weaponBtn:Button;
	private var radioG:RadioGroup;
	private var tile:LipiTile2;
	private var _filterType:String;
	private var dataLoading:DataLoading;
	private var normalBtn:Button;

	// ShopTinTile.as:41-65
	public function new() {
		super();
		this._filterType = "normal";
		this._normalCache = null;
		this._weaponCache = null;
		this.drawTabView();
		this.tile = new LipiTile2(TinItem, 5, 90, 98, 23, 10);
		this.tile.addEventListener(ViewEvent.CHILD_CLICK, this.tileChildClick);
		this.tile.y = this.hBox.height;
		this.tile.width = 480;
		this.tile.height = 300 + 20;
		this.tile.bgAlpha = 0;
		addChild(this.tile);
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = this.tile.width / 2;
		this.dataLoading.y = this.tile.height / 2;
		addChild(this.dataLoading);
	}

	// ShopTinTile.as:67-99（set dataList——先 groupSeeds 分缓存；
	// CommonData.shopTinPage 为 true 时强制回 normal 并清位；再按
	// _filterType 路由对应缓存进 tile；最后 setTimeout(resetAll,200)。
	// PORT-NOTE：`CommonData.shopTinPage` 见类头 PORT-NOTE；原文直读静态位，
	// Haxe 经 Reflect 通道读（字段尚缺——implement 补声明后此通道语义不变））
	public var dataList(get, set):Array<Dynamic>;

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.groupSeeds(param1);
		if (As3.truthy(Reflect.field(CommonData, "shopTinPage"))) {
			this.normalBtn.selected = true;
			this.weaponBtn.selected = false;
			this._filterType = "normal";
			Reflect.setField(CommonData, "shopTinPage", false);
		}
		if (this._filterType == "normal") {
			this.tile.removeAll();
			this.tile.dataList = this._normalCache;
		} else if (this._filterType == "weapon") {
			this.tile.removeAll();
			this.tile.dataList = this._weaponCache;
			this.tile.verticalScrollBar.scrollPosition = 0;
		}
		As3.setTimeout(function():Void {
			this.resetAll();
		}, 200);
		return param1;
	}

	// ShopTinTile.as:101-104
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// ShopTinTile.as:106-111（resetAll——resetSize 后回滚 scrollPosition
	// 到 shopVScroll 并清零）
	private function resetAll():Void {
		this.tile.resetSize();
		this.tile.verticalScrollBar.scrollPosition = As3.floatOf(Reflect.field(CommonData, "shopVScroll"));
		Reflect.setField(CommonData, "shopVScroll", 0);
	}

	// ShopTinTile.as:113-135（filterTypeClick——按 target.name 切
	// _filterType 并重路由对应缓存）
	private function filterTypeClick(param1:MouseEvent):Void {
		if (param1 == null) {
			return;
		}
		var _loc2_:Button = Std.isOfType(param1.target, Button) ? cast(param1.target, Button) : null;
		if (_loc2_ != null && this._filterType != _loc2_.name) {
			this._filterType = _loc2_.name;
			if (this.tile == null) {
				return;
			}
			if (this._filterType == "normal") {
				this.tile.removeAll();
				this.tile.dataList = this._normalCache;
			} else if (this._filterType == "weapon") {
				this.tile.removeAll();
				this.tile.dataList = this._weaponCache;
			}
		}
	}

	// ShopTinTile.as:137-147（tileChildClick——tp==1 走活动物购买通道早退；
	// 否则注册并开 ShopTinWindow。
	// PORT-NOTE：`param1.data["tp"] == 1` AS3 松等 → As3.floatOf）
	private function tileChildClick(param1:ViewEvent):Void {
		if (As3.floatOf(Reflect.field(param1.data, "tp")) == 1) {
			MissionActivityHelper.gi().buyActivityItemHydra(358, 1, 1, 1);
			return;
		}
		WindowClassLib.register("ShopTinWindow", ShopTinWindow);
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.windowName = "ShopTinWindow";
		_loc2_.windowArgument = param1.data;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopTinTile.as:149-163（groupSeeds——appid!=undefined&&==353 入
	// _weaponCache，否则入 _normalCache。
	// PORT-NOTE：`param1` 元素是 Dynamic 匿名对象——`.` 访问改 Reflect；
	// `appid == 353` AS3 松等（353 数值/"353" 字符串双形态）→ As3.floatOf）
	private function groupSeeds(param1:Array<Dynamic>):Void {
		var _loc2_:Dynamic = null;
		this._normalCache = [];
		this._weaponCache = [];
		for (_loc2_ in param1) {
			if (Reflect.field(_loc2_, "appid") != null && As3.floatOf(Reflect.field(_loc2_, "appid")) == 353) {
				this._weaponCache.push(_loc2_);
			} else {
				this._normalCache.push(_loc2_);
			}
		}
	}

	private function get_dataList():Array<Dynamic> {
		return this.tile.dataList;
	}

	// ShopTinTile.as:170-175
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}

	// ShopTinTile.as:177-224
	private function drawTabView():Void {
		this.hBox = new HBox(482, 30);
		this.hBox.verticalScrollPolicy = ScrollPolicy.OFF;
		this.hBox.horizontalScrollPolicy = ScrollPolicy.OFF;
		this.hBox.alignH = Align.LEFT;
		this.hBox.alignV = Align.TOP;
		this.hBox.paddingH = 10;
		this.hBox.paddingV = 5;
		this.hBox.defaultSkin = null;
		this.hBox.backgroundColor = 15651977;
		this.hBox.backgroundAlpha = 1;
		this.radioG = new RadioGroup();
		this.normalBtn = new Button("常规道具");
		this.normalBtn.name = "normal";
		this.normalBtn.defaultSkin = Shape;
		this.normalBtn.selectedSkin = MaterialLib.getInstance().getClass("SeedNormalBtnSelectedSkin");
		this.normalBtn.useHandCursor = true;
		this.normalBtn.textSelectedFormat = TextFormatUtil.clone(this.normalBtn.textSelectedFormat);
		this.normalBtn.textSelectedFormat.color = 16777215;
		this.normalBtn.textDefaultFormat = TextFormatUtil.clone(this.normalBtn.textDefaultFormat);
		this.normalBtn.textDefaultFormat.color = 10773568;
		this.normalBtn.textOverFormat = TextFormatUtil.clone(this.normalBtn.textOverFormat);
		this.normalBtn.textOverFormat.color = null;
		this.normalBtn.toggle = true;
		this.normalBtn.selected = true;
		this.radioG.addTarget(this.normalBtn);
		this.hBox.addElement(this.normalBtn);
		this.weaponBtn = new Button("武器");
		this.weaponBtn.name = "weapon";
		this.weaponBtn.defaultSkin = this.normalBtn.defaultSkin;
		this.weaponBtn.selectedSkin = this.normalBtn.selectedSkin;
		this.weaponBtn.textDefaultFormat = this.normalBtn.textDefaultFormat;
		this.weaponBtn.textSelectedFormat = this.normalBtn.textSelectedFormat;
		this.weaponBtn.textOverFormat = this.normalBtn.textOverFormat;
		this.weaponBtn.toggle = true;
		this.radioG.addTarget(this.weaponBtn);
		this.hBox.addElement(this.weaponBtn);
		this.normalBtn.useHandCursor = true;
		this.weaponBtn.useHandCursor = true;
		this.hBox.addEventListener(MouseEvent.CLICK, this.filterTypeClick);
		this.addChild(this.hBox);
	}

	// ShopTinTile.as:226-230
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.tile.visible = !param1;
		return param1;
	}
}
