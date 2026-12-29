package module.shop.widgets;

import com.qzone.qui.controls.Label;
import com.qzone.qui.styles.Style;
import com.qzone.qui.utils.FrameTimer;
import com.qzone.utils.AlignUtil;
import com.qzone.utils.DisplayUtil;
import common.Consts;
import common.Session;
import common.Settings;
import entities.Seed;
import framework.base.BaseTileItem;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;
import shim.SymbolClass;

/**
 * module.shop.widgets.CropItem —— CropItem.as 逐句对应（issue #35 功能
 * swf 翻译：商店）。种子页普通瓦片子项：图标位按 _isFood/_isRestaurant/
 * _isActivity 选标记符号（无标则空位），有机另盖绿标；红/黑土地种子换
 * ItemBgRed/ItemBgBlack 底；等级色 233195（可种）/其余默认 9211020。
 * 素材延迟 1 秒挂（FrameTimer 防滚动连发）——种子符号已绑过时间轴时跳过
 * 等待当场出图（issue #450 所有者点名批准的偏离，见 set_data 的 PORT-NOTE）。
 *
 * PORT-NOTE（issue #325，所有者点名批准的偏离）：原版 set_data 重入时
 * 标记/绿标只加不删——TileList 滚出（写 null 清掉 1000ms 定时器）1 秒内
 * 滚回同 data 重写，早退门要 _loaded==true 不满足，装配段整段重跑：
 * addGreenIcon 每次新建 Sprite addChild 不摘旧标，绿标内未设宽的
 * TextField（默认宽 100）把瓦片撑宽，新标 x=this.width-36 落得更右，
 * 向右排成一串（owner 2026-12-23 真机反馈「有机标重影」）。偏离点：
 * 装配段开头先把上一轮的标记/绿标摘掉再重建（_markIcon 追踪标记——
 * addGreenIcon 会覆盖 _icon，只剩后一个引用，两个都要清），_noIcon
 * 同步复位。首次显示路径两引用皆 null，画面不变。
 * 滚出/滚回的触发面另含 #324 内容拖动（TouchListScroll 钳写
 * scrollPosition → 派 SCROLL → TileList.onScrollChange 重排，同一回收写序）。
 */
class CropItem extends BaseTileItem {
	// CropItem.as:9
	private var _timerID:Int;

	// CropItem.as:11
	private var _loaded:Bool;

	// CropItem.as:13
	private var _levelLabel:Label;

	// CropItem.as:15
	private var _priceText:TextField;

	// CropItem.as:17
	private var _icon:Sprite;

	// CropItem.as:19
	private var _noIcon:Bool = false;

	// issue #325 偏离新增：追踪标记符号（ShopFoodMarkIcon 等）。原版无此
	// 字段——标记直接覆写进 _icon，addGreenIcon 再覆盖一次后只剩绿标引用，
	// 重入时旧标记摘不掉
	private var _markIcon:Sprite;

	// CropItem.as:32-55
	public function new() {
		super();
		this._timerID = -1;
		this._loaded = false;
		this._priceText = new TextField();
		this._priceText.selectable = false;
		this._priceText.width = 70;
		this._priceText.height = 20;
		addChild(this._priceText);
		this._priceText.x = -5;
		this._priceText.y = 60 + 2;
		this._levelLabel = new Label("");
		this.addChild(this._levelLabel);
		this._levelLabel.textDefaultFormat = new TextFormat("Verdana", 12, 9211020);
		this._levelLabel.textField.filters = cast Style.getTextGlowFilter();
		this._levelLabel.y = AlignUtil.right(60, this._levelLabel.height) + 2;
		var _loc1_:Shape = new Shape();
		_loc1_.graphics.beginFill(16711680, 0);
		_loc1_.graphics.drawRect(0, 0, 10, 1);
		_loc1_.graphics.endFill();
		_loc1_.y = 100;
		addChild(_loc1_);
	}

	// CropItem.as:57-142
	override private function set_data(param1:Dynamic):Dynamic {
		if (param1 == null || param1 == this._item && this._loaded == true) {
			this.clearTimer();
			return param1;
		}
		super.set_data(param1);
		var _loc2_:Seed = Std.isOfType(this._item, Seed) ? cast(this._item, Seed) : null;
		if (_loc2_ == null) {
			this.clearTimer();
			return param1;
		}
		this.clearTimer();
		// PORT-NOTE（issue #450，所有者点名批准的偏离——偏差候选「图标已就绪时
		// 跳过 1 秒延迟」）：原版无条件挂 1000ms 定时器（Flash 联网取图、防快速
		// 滚动连发请求）；移植版种子图打包在安装包里、图库载入后常驻内存，已
		// 绑过的符号再等没有意义。符号名与 delaySetCrop → MaterialProxy.
		// setContent 的取用同名（Settings.getSeedName）。未就绪走原版延迟；
		// 直接调用在 super.set_data 之后（delaySetCrop 读 this._item）。不能用
		// RSLManager.getClass 判就绪——符号壳编译期即注册、恒命中不代表图已
		// 载入（deviations symbolclass-pending-shell）
		if (SymbolClass.isSymbolReady(Settings.getInstance().getSeedName(As3.intOf(Reflect.field(this._item, "_id"))))) {
			this.delaySetCrop();
		} else {
			this._timerID = FrameTimer.setTimeout(this.delaySetCrop, 1000);
		}
		// issue #325 偏离：重入装配前先摘上一轮标记/绿标并复位 _noIcon
		// （首次写入两引用皆 null，DisplayUtil.removeChild 空摘不动作，
		// 首显画面不变）。绿标摘掉后 this.width 回到未撑宽的值，
		// addGreenIcon 的 x=this.width-36 落回首写位。_noIcon 的复位
		// 不是卫生动作：原版标记分支不写它（CropItem.as:73-95，仅
		// else 支置 true、isGreen 支置 false），上一轮无标种子滚出滚回
		// 后残留的 true 会让下方 if(this._noIcon) 当场摘掉本轮新加的
		// 标记——同一缺陷的镜像面（重入后标记凭空消失），复位后关死。
		DisplayUtil.removeChild(this, this._markIcon);
		this._markIcon = null;
		DisplayUtil.removeChild(this, this._icon);
		this._icon = null;
		this._noIcon = false;
		if (_loc2_._isFood > 0) {
			this._icon = new ShopFoodMarkIcon();
			this._markIcon = this._icon;
			addChild(this._icon);
		} else if (_loc2_._isRestaurant == 1) {
			this._icon = new RestaurantMarkIcon();
			this._markIcon = this._icon;
			addChild(this._icon);
		} else if (_loc2_._isRestaurant == 2) {
			this._icon = new ShopSuperMarketIcon();
			this._markIcon = this._icon;
			addChild(this._icon);
		} else if (_loc2_._isActivity > 0) {
			this._icon = new ActivityMarkIcon();
			this._markIcon = this._icon;
			addChild(this._icon);
		} else {
			this._noIcon = true;
		}
		if (_loc2_._isGreen == true) {
			this.addGreenIcon();
			this._noIcon = false;
		}
		if (this._noIcon) {
			DisplayUtil.removeChild(this, this._icon);
		}
		if (_loc2_._isMill > 0) {
			DisplayUtil.removeChild(this, this._priceText);
		} else {
			this._priceText.htmlText = "<p align=\"center\"><font color=\"#CC3300\">金币<font/> <font color=\"#FF6600\" face=\"Verdana\" size=\"11\"><b>"
				+ Std.string(_loc2_._price) + "</b><font/></p>";
		}
		var _loc3_:TextFormat = this._levelLabel.textDefaultFormat;
		var _loc4_:Int = 0;
		var _loc5_:Session = Session.getInstance();
		if (_loc5_ != null && _loc5_.host != null) {
			_loc4_ = _loc5_.host.level;
		}
		if (_loc2_._lvl <= _loc4_) {
			_loc3_.color = 233195;
		}
		if (_loc2_._isRed == true) {
			_loc3_.color = 16737792;
			createBackground("ItemBgRed");
		} else if (_loc2_._isBlack == true) {
			_loc3_.color = 0;
			createBackground("ItemBgBlack");
		} else {
			createBackground("ItemBg");
		}
		this._levelLabel.textDefaultFormat = _loc3_;
		this._levelLabel.text = Std.string(_loc2_._lvl) + "级";
		registerListeners();
		return param1;
	}

	// CropItem.as:144-152
	private function delaySetCrop():Void {
		if (this._item == null) {
			return;
		}
		this._material.setContent(Consts.ITEM_TYPE_SEED, As3.intOf(Reflect.field(this._item, "_id")));
		this._loaded = true;
	}

	// CropItem.as:154-170（有机绿标：27x16 色块 + 白字「有机」）
	private function addGreenIcon():Void {
		var _loc1_:Sprite = new Sprite();
		_loc1_.graphics.beginFill(52224, 1);
		_loc1_.graphics.drawRect(0, 0, 27, 16);
		_loc1_.graphics.endFill();
		_loc1_.x = this.width - 36;
		_loc1_.y = 0;
		addChild(_loc1_);
		var _loc2_:TextField = new TextField();
		_loc2_.defaultTextFormat = new TextFormat("Verdana", 12, 16777215);
		_loc2_.text = "有机";
		_loc2_.selectable = false;
		_loc1_.addChild(_loc2_);
		this._icon = _loc1_;
		this._icon.mouseEnabled = false;
	}

	// CropItem.as:172-179
	private function clearTimer():Void {
		if (this._timerID > 0) {
			FrameTimer.clearTimeout(this._timerID);
		}
		this._timerID = -1;
	}
}
