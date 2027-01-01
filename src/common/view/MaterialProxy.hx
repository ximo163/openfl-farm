package common.view;

import ItemLoading;
import com.qzone.corelib.net.RSLManager;
import com.qzone.farm.api.interfaces.IPluginProxy;
import com.qzone.qui.styles.Style;
import com.qzone.utils.DisplayUtil;
import common.Consts;
import common.GetCropID;
import common.Settings;
import common.misc.Utils;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.net.URLRequest;
import framework.api.PluginManager;
import shim.As3;
import shim.DiagLog;
import shim.LocalSwfLoader;
import shim.SymbolClass;

/**
 * common.view.MaterialProxy —— MaterialProxy.as 逐句对应（issue #9）。
 * 万物素材位：setContent 按类型串路由（种子/水晶/武器/卡/工具/鱼食/装饰/
 * 狗/金币/经验/鱼/精灵），经 RSLManager.requestClass 确保库后落素材居中。
 * 字段名照抄（childObjcet 是原版拼写 :43）；AS3 protected → Haxe private。
 */
@:keep
class MaterialProxy extends Sprite {
	// MaterialProxy.as:21-25
	public static final BIG:String = "big";
	public static final SMALL:String = "small";
	public static final CARDSGAME:String = "CardsGame";

	// MaterialProxy.as:27-43
	private var currentType:String;
	private var _size:String;
	private var _enable:Bool;
	private var _loaded:Bool;
	private var itemLoading:Sprite;
	private var _h:Int;
	private var currentId:Int = 0;
	private var _w:Int;
	private var childObjcet:DisplayObject;

	// MaterialProxy.as:45-67（small→60、CardsGame→80、其余（big）120）
	public function new(param1:String = "small") {
		super();
		this.mouseChildren = false;
		this.cacheAsBitmap = true;
		this._enable = true;
		this._size = param1;
		if (this._size == SMALL) {
			this._w = this._h = 60;
		} else if (this._size == CARDSGAME) {
			this._w = this._h = 80;
		} else {
			this._w = this._h = 120;
		}
		this.currentType = "";
		this.itemLoading = null;
		this._loaded = false;
	}

	// MaterialProxy.as:69-99（Dog<id> 素材；small 半幅、big 原幅居中）
	private function setDog():Void {
		var _loc1_:Int = this.currentId;
		var _loc2_:String = "Dog" + Std.string(_loc1_);
		this.remove();
		if (_loc2_ == "") {
			return;
		}
		this.hideLoading();
		this.childObjcet = cast Utils.getMaterial(_loc2_);
		if (this.childObjcet == null) {
			return;
		}
		if (this._size == SMALL) {
			this.childObjcet.scaleX = 0.5;
			this.childObjcet.scaleY = 0.5;
		} else if (this._size == BIG) {
			this.childObjcet.scaleX = 1;
			this.childObjcet.scaleY = 1;
		}
		// PORT-NOTE(#180 同族核对)：同 setMaterialByName 的时序窗口，同法修
		// （见 centerChild）
		this.centerChild();
		this.enableChild(this._enable);
		addChild(this.childObjcet);
		this._loaded = true;
	}

	// MaterialProxy.as:101-104
	public var loaded(get, never):Bool;

	private function get_loaded():Bool {
		return this._loaded;
	}

	// MaterialProxy.as:106-219（同 (type,id,enable) 早退；type 路由各素材；
	// 尾部统一记 currentId）
	public function setContent(param1:String, param2:Int, param3:Bool = true):Void {
		var _loc6_:String = null;
		var _loc7_:String = null;
		var _loc8_:String = null;
		var _loc9_:String = null;
		var _loc10_:String = null;
		var _loc11_:String = null;
		var _loc12_:String = null;
		var _loc13_:String = null;
		var _loc14_:IPluginProxy = null;
		var _loc15_:Class<Dynamic> = null;
		DiagLog.debug(DiagLog.CAT_ASSET, "setContent type=" + param1 + " id=" + param2); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——仓库果实链收口点（issue 验收样例 1：set_data → FrameTimer.setTimeout → onTimeout → setContent → requestClass），链路停在哪一环从此可从日志读出；只打农场副本，牧场 mc 副本未打（登记见 PR）
		if (this.currentType == param1 && this.currentId == param2 && param3 == this._enable) {
			return;
		}
		this._enable = param3;
		this.currentType = param1;
		var _loc4_:RSLManager = RSLManager.getInstance();
		var _loc5_:Settings = Settings.getInstance();
		if (param1 == Consts.ITEM_TYPE_SEED) {
			this.currentId = param2;
			_loc6_ = GetCropID.getSeedUrl(this.currentId);
			_loc4_.requestClass(_loc5_.getSeedName(this.currentId), this.setCrop, _loc6_);
		} else if (param1 == Consts.ITEM_TYPE_CRYSTAL) {
			this.currentId = param2;
			_loc7_ = _loc5_.getStringAttribute("NcDrop9");
			_loc4_.requestClass(_loc5_.getCrystalName(param1, this.currentId), this.setCrystal, _loc7_);
		} else if (param1 == Consts.ITEM_TYPE_WEAPON) {
			this.currentId = param2;
			_loc8_ = _loc5_.getStringAttribute("wildaweapon") + "weapon" + this.currentId + ".swf";
			_loc4_.requestClass(_loc5_.getWeaponName("Small", this.currentId), this.setWeapon, _loc8_, {"id": param2});
		} else if (param1 == Consts.ITEM_TYPE_CARD) {
			this.currentId = param2;
			_loc9_ = GetCropID.getSeedUrl(this.currentId, Consts.ITEM_TYPE_CARD);
			_loc4_.requestClass(_loc5_.getCardName(this.currentId), this.setCard, _loc9_);
		} else if (param1 == Consts.ITEM_TYPE_TOOL || param1 == Consts.ITEM_TYPE_STICK || param1 == Consts.ITEM_TYPE_PESTICIDE
			|| param1 == Consts.ITEM_TYPE_DOGFOOD) {
			this.currentId = param2;
			_loc10_ = GetCropID.idToToolName(Std.string(param2));
			_loc11_ = "";
			if (_loc10_ == "FertilizerMagic") {
				_loc11_ = _loc5_.getSecondUrl("tvShowIcon");
			} else {
				_loc11_ = _loc5_.getSecondUrl("Fertilizer");
			}
			_loc4_.requestClass(_loc10_, this.setTool, _loc11_);
		} else if (param1 == Consts.ITEM_TYPE_FISHFEED) {
			this.currentId = param2;
			_loc4_.requestClass("FishFood_" + param2, this.setFishFood, _loc5_.getSecondUrl("Fertilizer"));
		} else if (param1 == Consts.ITEM_TYPE_DECORATE) {
			this.setDiy(param2);
		} else if (param1 == Consts.ITEM_TYPE_DOG) {
			this.currentId = param2;
			_loc12_ = "FDog" + Std.string(this.currentId);
			_loc10_ = "Dog" + Std.string(param2);
			_loc11_ = GetCropID.idToDogUrl(_loc12_, true);
			_loc4_.requestClass(_loc10_, this.setDog, _loc11_);
		} else if (param1 != "5") {
			if (param1 == "6") {
				this.setGold(param2);
			} else if (param1 == "7") {
				this.setExp(param2);
			} else if (param1 == Std.string(Consts.DECOR_BILLBOARD)) {
				this.enableChild(this._enable);
			} else if (param1 == Consts.ITEM_TYPE_FISH) {
				this.currentId = param2;
				_loc13_ = GetCropID.getFishUrl(this.currentId);
				_loc4_.requestClass(_loc5_.getFishName(this.currentId), this.setFish, _loc13_);
			} else if (param1 == Consts.ITEM_TYPE_FAIRY) {
				_loc14_ = cast PluginManager.getInstance().getPluginByID(2);
				if (_loc14_ != null) {
					_loc15_ = cast _loc14_.executeCommand(2102, null);
					if (_loc15_ != null) {
						this.setChildObject(Type.createInstance(_loc15_, []));
						this.childObjcet.scaleX = this.childObjcet.scaleY = 1.5;
						// 原版 x 用 width*scaleX、y 不乘 scaleY（:211-212，照抄）
						this.childObjcet.x = (this._w - this.childObjcet.width * this.childObjcet.scaleX) / 2;
						this.childObjcet.y = (this._h - this.childObjcet.height) / 2;
					}
				}
			}
		}
		this.currentId = param2;
	}

	// MaterialProxy.as:221-232（摘子并断 loaded）
	private function remove():Void {
		if (this.childObjcet != null) {
			if (this.childObjcet.parent != null) {
				this.childObjcet.parent.removeChild(this.childObjcet);
			}
			this.childObjcet = null;
		}
		this._loaded = false;
	}

	// MaterialProxy.as:234-238
	private function setGold(param1:Int):Void {
		this.setChildObjectByMaterialName("GoldCardsGame");
		this._loaded = true;
	}

	// MaterialProxy.as:240-243
	public var size(get, never):String;

	private function get_size():String {
		return this._size;
	}

	// MaterialProxy.as:245-255
	private function setCard():Void {
		var _loc1_:String = "";
		var _loc2_:Int = this.currentId;
		if (_loc2_ > 0) {
			_loc1_ = Settings.getInstance().getCardName(this.currentId);
		}
		this.remove();
		this.setMaterialByName(_loc1_);
	}

	// MaterialProxy.as:257-279（Loader 直挂（94×94 居中）；完成回调用
	// arguments[0]/callee 的自摘监听 → Haxe 命名闭包自引）
	// PORT-NOTE(load-swf)：`new Loader()` → shim.LocalSwfLoader（// issue #509，
	// CLAUDE.md「Loader.load 远程 swf 统一走本地库」的漏网点——告示牌页格子
	// 因此全空白；URL 经 libraryIdForUrl 的 diy/board/ 特判映射 board_N 取
	// 本地库，94×94 居中、_loaded、hideLoading 的顺序逐句照原文）。
	// 完成回调只碰自己捕获的 ld、不再读 this.childObjcet：原版闭包读字段
	// 的形态靠网络时序掩护——COMPLETE 与格子复用相撞是小概率竞态（撞上也
	// 多为同值无害：新旧 loader 都要拉到同一 94×94）；换 LocalSwfLoader 后
	// COMPLETE 在下一帧才派发（#470），「load() 与完成之间隔一整帧」是语义
	// 保证，格子被 TileList 滚动复用（换牌）或清格子落进这窗是常态路径，
	// 读字段会改到别的牌子 / null deref，issue #509 注意事项明文要求回调
	// 不落到别的牌子上（// issue #509）。
	public function loadBillBoard(param1:String):Void {
		var url:String = param1;
		this.remove();
		this._w = this._h = 100;
		var ld:Loader = new LocalSwfLoader();
		ld.mouseChildren = false;
		ld.mouseEnabled = false;
		var onComplete:Event->Void = null;
		onComplete = function(e:Event):Void {
			ld.width = ld.height = 94;
			ld.x = (this._w - ld.width) / 2;
			ld.y = (this._h - ld.height) / 2;
			e.target.removeEventListener(Event.COMPLETE, onComplete);
			this._loaded = true;
			this.hideLoading();
		};
		ld.contentLoaderInfo.addEventListener(Event.COMPLETE, onComplete);
		ld.load(new URLRequest(url));
		this.childObjcet = ld;
		this.enableChild(this._enable);
		addChild(this.childObjcet);
	}

	// MaterialProxy.as:281-289
	public function hideLoading():Void {
		if (this.itemLoading == null) {
			return;
		}
		DisplayUtil.removeChild(this, this.itemLoading);
		this.itemLoading = null;
	}

	// MaterialProxy.as:291-295
	private function setExp(param1:Int):Void {
		this.setChildObjectByMaterialName("ExpIcon");
		this._loaded = true;
	}

	// MaterialProxy.as:297-307
	private function setWeapon(param1:Dynamic):Void {
		var _loc2_:String = "";
		var _loc3_:Int = As3.intOf(Reflect.field(param1, "id"));
		if (_loc3_ > 0) {
			_loc2_ = Settings.getInstance().getWeaponName("Small", _loc3_);
		}
		this.remove();
		this.setMaterialByName(_loc2_);
	}

	// MaterialProxy.as:309-335
	private function setFishFood():Void {
		var _loc1_:Int = this.currentId;
		this.remove();
		var _loc2_:String = "FishFood_" + _loc1_;
		this.childObjcet = cast Utils.getMaterial(_loc2_);
		if (this.childObjcet == null) {
			this.childObjcet = new Sprite();
		}
		this.hideLoading();
		if (this._size == SMALL) {
			this.childObjcet.scaleX = 1;
			this.childObjcet.scaleY = 1;
		} else if (this._size == BIG) {
			this.childObjcet.scaleX = 2;
			this.childObjcet.scaleY = 2;
		}
		// PORT-NOTE(#180 同族核对)：同 setMaterialByName 的时序窗口，同法修
		//（getMaterial 缺素材时兜底的裸 Sprite 走 centerChild 的非 MovieClip
		// 直定位支，行为同前）
		this.centerChild();
		this.enableChild(this._enable);
		addChild(this.childObjcet);
		this._loaded = true;
	}

	// MaterialProxy.as:337-368（素材名 → 素材；small 1x / big 2x / 卡 1.3x）
	private function setMaterialByName(param1:String):Void {
		if (param1 == "") {
			return;
		}
		this.childObjcet = cast Utils.getMaterial(param1);
		if (this.childObjcet != null) {
			this.hideLoading();
			this._loaded = true;
			if (this._size == SMALL) {
				this.childObjcet.scaleX = 1;
				this.childObjcet.scaleY = 1;
			} else if (this._size == BIG) {
				this.childObjcet.scaleX = 2;
				this.childObjcet.scaleY = 2;
			} else if (this._size == CARDSGAME) {
				this.childObjcet.scaleX = 1.3;
				this.childObjcet.scaleY = 1.3;
			}
			// PORT-NOTE(#180)：原版在这里直接量 width/height 居中——Flash 的
			// requestClass 回调发生在 swf 装载完成之后，类可用即内容就绪；
			// 移植版符号 shim 类编译期即注册，requestClass 同步短路回调，而
			// 素材库首次拉起是异步窗口（shim/SymbolClass 头注），此刻量的是
			// 0 → 种子偏在格子右下（真机背包实测）。经 afterAttach 在时间轴
			// 挂上后读真实尺寸定位，先例 Crop.hx:213-226 / RefreshButton:84-89
			this.centerChild();
			this.enableChild(this._enable);
			addChild(this.childObjcet);
		}
	}

	// MaterialProxy.as:370-380
	private function setCrop():Void {
		var _loc1_:String = "";
		var _loc2_:Int = this.currentId;
		if (_loc2_ > 0) {
			_loc1_ = Settings.getInstance().getSeedName(this.currentId);
		}
		this.remove();
		this.setMaterialByName(_loc1_);
	}

	// MaterialProxy.as:382-394（enable：滤镜清空；disable：置灰滤镜且本件
	// 禁鼠标）
	private function enableChild(param1:Bool):Void {
		if (param1 == true) {
			this.childObjcet.filters = null;
			this.mouseEnabled = true;
		} else {
			this.childObjcet.filters = cast Style.getDisableFilter();
			this.mouseEnabled = false;
		}
	}

	// MaterialProxy.as:396-406
	private function setFish():Void {
		var _loc1_:String = "";
		var _loc2_:Int = this.currentId;
		if (_loc2_ > 0) {
			_loc1_ = Settings.getInstance().getFishName(this.currentId);
		}
		this.remove();
		this.setMaterialByName(_loc1_);
	}

	// MaterialProxy.as:408-439（diy：URL 直挂 Loader；enable 走滤镜）
	private function setDiy(param1:Int):Void {
		var _loc2_:String = GetCropID.idToDiyUrl(Std.string(param1), this._size == SMALL);
		if (_loc2_ == "") {
			_loc2_ = Settings.getInstance().getSecondUrl(Std.string(param1) + (this._size == SMALL ? "" : "b"));
		}
		if (_loc2_ == "") {
			return;
		}
		if (param1 != this.currentId) {
			this.remove();
			this.childObjcet = new Loader();
			(cast this.childObjcet : Loader).load(new URLRequest(_loc2_));
			addChild(this.childObjcet);
		}
		if (this.childObjcet == null) {
			return;
		}
		this._loaded = true;
		if (this._enable) {
			this.childObjcet.filters = [];
		} else {
			this.childObjcet.filters = cast Style.getDisableFilter();
		}
	}

	// MaterialProxy.as:441-468（直挂子件：small 1x / big 1.5x / 卡 1.1x）
	private function setChildObject(param1:DisplayObject):Void {
		this.remove();
		this.childObjcet = param1;
		if (this.childObjcet == null) {
			return;
		}
		if (this._size == SMALL) {
			this.childObjcet.scaleX = 1;
			this.childObjcet.scaleY = 1;
		} else if (this._size == BIG) {
			this.childObjcet.scaleX = 1.5;
			this.childObjcet.scaleY = 1.5;
		} else if (this._size == CARDSGAME) {
			this.childObjcet.scaleX = 1.1;
			this.childObjcet.scaleY = 1.1;
		}
		// PORT-NOTE(#180)：同 setMaterialByName——childObjcet 经 getMaterial
		// 喂进来时（setChildObjectByMaterialName）库首次拉起是异步窗口，
		// 居中须在 attach 后读真实尺寸（见 centerChild）
		this.centerChild();
		this.enableChild(this._enable);
		addChild(this.childObjcet);
	}

	// MaterialProxy.as:470-474
	private function setChildObjectByMaterialName(param1:String):Void {
		var _loc2_:DisplayObject = cast Utils.getMaterial(param1);
		this.setChildObject(_loc2_);
	}

	// MaterialProxy.as:476-486
	private function setCrystal():Void {
		var _loc1_:String = "";
		var _loc2_:Int = this.currentId;
		if (_loc2_ > 0) {
			_loc1_ = Settings.getInstance().getCrystalName(this.currentType, this.currentId);
		}
		this.remove();
		this.setMaterialByName(_loc1_);
	}

	// MaterialProxy.as:488-518
	private function setTool():Void {
		var _loc1_:Int = this.currentId;
		var _loc2_:String = GetCropID.idToToolName(Std.string(_loc1_));
		this.remove();
		if (_loc2_ == "") {
			return;
		}
		this.childObjcet = cast Utils.getMaterial(_loc2_);
		if (this.childObjcet == null) {
			this.childObjcet = new Sprite();
		}
		this.hideLoading();
		if (this._size == SMALL) {
			this.childObjcet.scaleX = 1;
			this.childObjcet.scaleY = 1;
		} else if (this._size == BIG) {
			this.childObjcet.scaleX = 2;
			this.childObjcet.scaleY = 2;
		}
		// PORT-NOTE(#180 同族核对)：同 setMaterialByName 的时序窗口，同法修
		//（getMaterial 缺素材时兜底的裸 Sprite 走 centerChild 的非 MovieClip
		// 直定位支，行为同前）
		this.centerChild();
		this.enableChild(this._enable);
		addChild(this.childObjcet);
		this._loaded = true;
	}

	// MaterialProxy.as:520-532（装载动画 >60 尺寸时居中）
	public function showLoading():Void {
		if (this.itemLoading == null) {
			this.itemLoading = new ItemLoading();
			this.addChild(this.itemLoading);
		}
		if (this._w > 60) {
			this.itemLoading.x = (this._w - this.itemLoading.width) * 0.5;
			this.itemLoading.y = (this._h - this.itemLoading.height) * 0.5;
		}
	}

	// PORT-NOTE(#180)：childObjcet 的居中算式（(格子-内容)/2，各 set* 的
	// :83-84/:286-287/:312-313/:396-397/:439-440 原是内联两行）改经本助手。
	// 为什么：素材经 getMaterial 反射构造，其符号库首次拉起是异步窗口
	//（shim/SymbolClass 头注的 pending/ensureLibraryLoaded）——构造器返回时
	// 时间轴还没挂上，此刻量 width/height 得 0，居中落 x=_w/2、y=_h/2，内容
	// 挂上后左上角停在格子中心（真机背包种子偏右下的根因，issue #180）。
	// 原版没有这个窗口：Flash 的 requestClass 回调发生在 swf 装载完成之后，
	// 类可用即内容就绪，量的就是真尺寸。修法照 RefreshButton:84-89 /
	// Crop.hx:213-226 先例经 SymbolClass.afterAttach：目标在待绑队列 → 登记、
	// attach 后重放；时间轴已挂上（库已在 Assets、同库第二只起）→ 立即执行，
	// 与原版同步居中等价，不需要分支。与 Crop 先例的差别：那里显隐值在登记时
	// 定型，这里**尺寸必须在 fn 里、attach 之后才读**（就绪时刻才是量测时刻）；
	// 缩放仍在登记前设好（openfl 的 width 含 scaleX/__transform，与 Flash 同
	// 语义），顺序保持原版「先缩放后居中」；格子尺寸 _w/_h 是构造期常量，按
	// afterAttach 约定（fn 捕获值登记时定型）就地捕获。非 MovieClip（Loader
	// 路径不走本助手；getMaterial 缺素材兜底的裸 Sprite）没有待绑窗口，直接
	// 执行原算式。各调用点均已过 null 门，childObjcet 非空。
	private function centerChild():Void {
		if (Std.isOfType(this.childObjcet, MovieClip)) {
			var w:Int = this._w;
			var h:Int = this._h;
			SymbolClass.afterAttach(cast(this.childObjcet, MovieClip), function(mc:MovieClip):Void {
				mc.x = (w - mc.width) / 2;
				mc.y = (h - mc.height) / 2;
			});
		} else {
			this.childObjcet.x = (this._w - this.childObjcet.width) / 2;
			this.childObjcet.y = (this._h - this.childObjcet.height) / 2;
		}
	}
}
