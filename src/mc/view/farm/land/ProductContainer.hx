package mc.view.farm.land;

import common.CommonData;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.FarmCommand;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.model.ProductData;
import mc.view.farm.GetCropID;
import mc.view.main.cursor.Cursor;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import shim.As3;
import shim.ClipProps;

/**
 * mc.view.farm.land.ProductContainer —— ProductContainer.as 逐句对应
 * （issue #91 implement 充真身）。产物容器 395 loc：产物点挂/隐藏/可做
 * 事标 + 收获动画 shouHuo + 光标分派 onClick。文件尾的内联类
 * product（素材包装剪辑）同文件第二类照抄（命名落 Product——Haxe
 * 语法约束见下 PORT-NOTE）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/ProductContainer.as。
 *
 * PORT-NOTE(动态容器 _pList，:41)：原文 Object 键控（cId 字符串键）——
 * 读写经 Reflect.field/Reflect.setField，for-in 键遍历经 Reflect.fields
 * （MainCommand.hx:87 条规则）。
 * PORT-NOTE(具名子件 doTxt，:182/:186)：`_candoFlag.doTxt.text` 是素材
 * 剪辑时间轴具名子件——As3.childOf 取出后写 text（AnimalManager.hx:357
 * 同款先例）。
 * PORT-NOTE(全限定 Float)：mc.view.main.floating.Float 与 Haxe 内建
 * Float 类型撞名——静态调用全限定照抄（FarmOperateFloating 同款先例）。
 * PORT-NOTE(filters 类型收编)：rollOverFilter 数组 cast 收编同 Hunter
 * 条（GrassCutter 同注先例）。
 * PORT-NOTE(product 命名)：原文同文件次级类 `product`（:339-394）
 * 首字母小写——Haxe 类型名在一切类型位置（var 标注/cast/new）都必须
 * 大写字母开头（小写段被语法按模块路径解析，probe 实证 var/new/
 * typedef 三态全Unexpected），落 Product——仓内先例：AddButtonWindow.hx
 * 的 winButton→WinButton（:148 同注）。类体成员/行为逐字不变。
 * 其 num setter 的 `this.content.num`（:377）是素材剪辑动态属性——
 * shim.ClipProps 侧表通道（读写同通道；ProductInfo 读取侧同）。
 * PORT-NOTE(gotoAndPlay/gotoAndStop 覆写签名，:370/:380)：原文覆写
 * `param1:Object, param2:String = null`——openfl 的签名是
 * `(frame:Dynamic, scene:String = null)`，scene 原文收下不转用（丢弃
 * 形参照抄）。Haxe 覆写须签名兼容，Object → Dynamic 直配。
 * PORT-NOTE(scrollRect 空判，:313-314)：LocalData.rollCollection 是
 * Sprite 静态位（eval 无宿主注入恒 null）、scrollRect 同——农场运作
 * 浮动的食槽定位支在无宿主环境跳过（生产链 rollCollection 恒在，与
 * ClockOperateFloating 的同族读取一致），原文无判空照抄其形、空环境
 * 不堕入。
 */
@:keep
class ProductContainer extends Sprite {
	// ProductContainer.as:27（mouseE——点击事件静态暂存，farmOperate
	// 浮动定位用）
	public static var mouseE:MouseEvent;

	// ProductContainer.as:29（_foodClick——饲料可点闸，noReg 置 false）
	public static var _foodClick:Bool = true;

	// ProductContainer.as:31-47（backing——私有字段族原文声明照抄：
	// farmData/mainData/lib/timeoutId（Number→Float）/_candoFlag/_pList
	// （Object→Dynamic 键控）/_grassCutter/_npcContent（原文声明即
	// new）/productData）
	private var farmData:FarmData;
	private var mainData:MainData;
	private var lib:MaterialLib = MaterialLib.getInstance();
	private var timeoutId:Float;
	private var _candoFlag:MovieClip;
	private var _pList:Dynamic = {};
	private var _grassCutter:GrassCutter;
	private var _npcContent:NPContainer;
	private var productData:ProductData;

	// ProductContainer.as:49-66（ctor——MData 三模型 + _npcContent/
	// _grassCutter 挂身 + CandoMC 素材 + HARVEST_DATA/PRODUCT_CHANGES/
	// PRODUCT_INIT/PRODUCT_ADD/no_reg/check_do/FARM_OPERATE 监听链。
	// PORT-NOTE(声明即 new 的实例字段)：原文 `_npcContent = new
	// NPContainer()` 是字段初始化器——ctor 内序列等价，落 ctor 首行
	// 保持「super 后才构造显示件」的 Haxe 约束，行为无差（原文字段
	// 初始化器本就隐式进 ctor））
	public function new() {
		super();
		this._npcContent = new NPContainer();
		this.farmData = MData.getInstance().farmData;
		this.productData = MData.getInstance().productData;
		this.mainData = MData.getInstance().mainData;
		addChild(this._npcContent);
		this._grassCutter = GrassCutter.getInstance();
		this.addChild(this._grassCutter);
		this._candoFlag = cast MaterialLib.getInstance().getMaterial("CandoMC");
		this.farmData.addEventListener(FarmData.HARVEST_DATA, this.shouHuo, false, 0, true);
		this.productData.addEventListener(ProductData.PRODUCT_CHANGES, this.changeProduct);
		this.productData.addEventListener(ProductData.PRODUCT_INIT, this.addProducts);
		this.productData.addEventListener(ProductData.PRODUCT_ADD, this.addProduct);
		this.mainData.addEventListener("no_reg", this.noReg);
		ViewControl.getInstance().addEventListener("check_do", this.changeDo);
		this.farmData.addEventListener(FarmData.FARM_OPERATE, this.farmOperate, false, 0, true);
	}

	// ProductContainer.as:68-71（updateLayer——grassCutter 提顶）
	private function updateLayer():Void {
		if (this._grassCutter != null) {
			addChild(this._grassCutter);
		}
	}

	// ProductContainer.as:73-92（hideProduct——products 键遍历：
	// amount<=0 → 摘帽复位 gotoAndStop(1)，否则挂上）
	private function hideProduct():Void {
		if (this.productData == null || this.productData.products == null) {
			this.changeDo();
			return;
		}
		for (key in Reflect.fields(this.productData.products)) {
			var entry:Dynamic = Reflect.field(this.productData.products, key);
			var item:Dynamic = Reflect.field(this._pList, key);
			if (item == null) {
				continue;
			}
			if (Reflect.field(entry, "amount") <= 0) {
				if (this.contains(item)) {
					removeChild(item);
					cast(item, Product).gotoAndStop(1);
				}
			} else {
				addChild(item);
			}
		}
		this.changeDo();
	}

	// ProductContainer.as:94-117（addProduct——单产物补挂：窝 x
	// 580+rand*60/棚 x 350+rand*100 y=330 + 三弱监听 + mouseChildren
	// 关 + _pList 键控）
	private function addProduct(param1:ModelEvent):Void {
		var _loc2_:String = cast param1.data;
		var _loc3_:Product = new Product(_loc2_);
		if (GetCropID.getHouse(_loc2_) == "窝") {
			_loc3_.x = 580 + Math.floor(Math.random() * 60);
			_loc3_.y = 330;
		} else {
			_loc3_.x = 350 + Math.floor(Math.random() * 100);
			_loc3_.y = 330;
		}
		_loc3_.name = _loc2_;
		_loc3_.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver, false, 0, true);
		_loc3_.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut, false, 0, true);
		_loc3_.addEventListener(MouseEvent.CLICK, this.onClick, false, 0, true);
		_loc3_.mouseChildren = false;
		Reflect.setField(this._pList, _loc2_, _loc3_);
		addChild(_loc3_);
		this.hideProduct();
		this.updateLayer();
	}

	// ProductContainer.as:119-122（noReg——_foodClick 静态闸置 false）
	private function noReg(param1:Event):Void {
		_foodClick = false;
	}

	// ProductContainer.as:124-130（onMouseOut——filters 清 + TIP_HIDE）
	private function onMouseOut(param1:MouseEvent):Void {
		var _loc2_:MovieClip = cast param1.currentTarget;
		if (_loc2_ != null) {
			_loc2_.filters = [];
		}
		var _loc3_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}

	// ProductContainer.as:132-142（shouHuo——收获动画：harvestData.cId
	// 取件改写 num=harvestnum + play()）
	private function shouHuo(param1:Event):Void {
		var _loc2_:Dynamic = this.farmData.harvestData;
		var _loc3_:Product = cast this.getChildByName(Reflect.field(_loc2_, "cId"));
		if (!As3.truthy(_loc3_)) {
			return;
		}
		_loc3_.num = As3.intOf(Reflect.field(_loc2_, "harvestnum"));
		_loc3_.play();
	}

	// ProductContainer.as:144-203（changeDo——产物可做事标：动物生产同
	// cId 扫描 break（命中 → 旗摘即 break），cando==3 且 amount>0 →
	// 旗标 doTxt me "可收获"/非 me "可收取" y=-30，否则旗引用清+摘除）
	private function changeDo(param1:Event = null):Void {
		var _loc2_:String = null;
		var _loc3_:Bool = false;
		var _loc4_:Product = null;
		var _loc5_:Array<Dynamic> = null;
		var _loc6_:Int = 0;
		this.mainData = MData.getInstance().mainData;
		if (this.productData == null || this.productData.products == null) {
			this.updateLayer();
			return;
		}
		for (_loc2_ in Reflect.fields(this.productData.products)) {
			_loc3_ = false;
			_loc4_ = cast Reflect.field(this._pList, _loc2_);
			if (_loc4_ == null) {
				continue;
			}
			_loc5_ = this.mainData.animalData;
			_loc6_ = 0;
			while (_loc5_ != null && _loc6_ < _loc5_.length) {
				if (As3.truthy(As3.arrAt(_loc5_, _loc6_))
					&& As3.truthy(Reflect.field(As3.arrAt(_loc5_, _loc6_), "status") == FarmData.ANIMAL_SHENGCHAN)
					&& Reflect.field(As3.arrAt(_loc5_, _loc6_), "cId") == _loc4_.name) {
					_loc3_ = true;
					break;
				}
				_loc6_++;
			}
			if (_loc3_) {
				if (this._candoFlag != null && _loc4_.contains(this._candoFlag)) {
					_loc4_.removeChild(this._candoFlag);
				}
				break;
			}
			var prodEntry:Dynamic = Reflect.field(this.productData.products, _loc2_);
			if (Reflect.field(prodEntry, "cando") == 3 && Reflect.field(prodEntry, "amount") > 0) {
				addChild(_loc4_);
				if (this._candoFlag != null) {
					_loc4_.addChild(this._candoFlag);
					_loc4_.flag = this._candoFlag;
					var doTxt:openfl.text.TextField = cast As3.childOf(this._candoFlag, "doTxt");
					if (doTxt != null) {
						if (this.mainData.me) {
							doTxt.text = "可收获";
						} else {
							doTxt.text = "可收取";
						}
					}
					this._candoFlag.y = -30;
				}
			} else {
				if (As3.truthy(_loc4_.flag)) {
					_loc4_.flag = null;
				}
				if (this._candoFlag != null && _loc4_.contains(this._candoFlag)) {
					_loc4_.removeChild(this._candoFlag);
				}
			}
		}
		this.updateLayer();
	}

	// ProductContainer.as:205-209（changeProduct——isShouhuo ? 800 : 0
	// 延迟 hideProduct）
	private function changeProduct(param1:Event):Void {
		var _loc2_:Float = Command.getInstance().farmCommand.isShouhuo ? 800 : 0;
		As3.setTimeout(this.hideProduct, As3.intOf(_loc2_));
	}

	// ProductContainer.as:211-248（addProducts——全量重建：旧件摘除 +
	// _pList 重置 + products 键遍历补挂（窝/棚随机面同 addProduct））
	private function addProducts(param1:Event):Void {
		var _loc2_:String = null;
		var _loc3_:ProductData = null;
		var _loc4_:Dynamic = null;
		var _loc5_:Product = null;
		for (_loc2_ in Reflect.fields(this._pList)) {
			var old:Dynamic = Reflect.field(this._pList, _loc2_);
			if (As3.truthy(old) && contains(old)) {
				removeChild(old);
			}
		}
		this._pList = {};
		_loc3_ = MData.getInstance().productData;
		_loc4_ = _loc3_.products;
		if (_loc4_ == null) {
			this.updateLayer();
			return;
		}
		for (_loc2_ in Reflect.fields(_loc4_)) {
			_loc5_ = new Product(_loc2_);
			if (GetCropID.getHouse(_loc2_) == "窝") {
				_loc5_.x = 580 + Math.floor(Math.random() * 60);
				_loc5_.y = 330;
			} else {
				_loc5_.x = 350 + Math.floor(Math.random() * 100);
				_loc5_.y = 330;
			}
			_loc5_.name = _loc2_;
			_loc5_.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver, false, 0, true);
			_loc5_.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut, false, 0, true);
			_loc5_.addEventListener(MouseEvent.CLICK, this.onClick, false, 0, true);
			_loc5_.mouseChildren = false;
			Reflect.setField(this._pList, _loc2_, _loc5_);
		}
		this.updateLayer();
	}

	// ProductContainer.as:250-295（onClick——光标分派：Cursor_ShengChan
	// →ShouHuo(单)、Cursor_Theft→stealFlag 闸 Theft/alertWindow、
	// Cursor_ShouHuoAll → 非 me Theft(all)/me ShouHuo(all)）
	private function onClick(param1:MouseEvent):Void {
		var _loc3_:FarmCommand = null;
		if (Cursor.name == "") {
			return;
		}
		mouseE = param1;
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
		_loc3_ = Command.getInstance().farmCommand;
		if (Cursor.name == "Cursor_ShengChan") {
			if (_loc3_.playShouHuoAnimation) {
				return;
			}
			_loc3_.ShouHuo(As3.intOf(param1.currentTarget.name), 1);
		}
		if (Cursor.name == "Cursor_Theft") {
			if (LocalData.stealFlag == false) {
				Command.getInstance().mainCommand.alertWindow("error", LocalData.stealTxt);
			} else {
				_loc3_.Theft(As3.intOf(param1.currentTarget.name));
			}
		}
		if (Cursor.name == "Cursor_ShouHuoAll") {
			if (!this.mainData.me) {
				_loc3_.Theft(As3.intOf(param1.currentTarget.name), true);
			} else {
				if (_loc3_.playShouHuoAnimation) {
					return;
				}
				_loc3_.ShouHuo(As3.intOf(param1.currentTarget.name), 1, true);
			}
		}
	}

	// ProductContainer.as:297-317（farmOperate——type "product" 按 mouseE
	// 落点开浮动 / "food" 按食槽位（scrollRect 偏移+60）开浮动）
	private function farmOperate(param1:Event = null):Void {
		var _loc4_:DisplayObject = null;
		var _loc2_:FarmOperateFloating = new FarmOperateFloating();
		_loc2_.text = Reflect.field(this.farmData.farmOperate, "text");
		var _loc3_:String = Reflect.field(this.farmData.farmOperate, "type");
		if (As3.truthy(mouseE) && _loc3_ == "product") {
			_loc2_.x = mouseE.stageX;
			_loc2_.y = mouseE.stageY;
			mc.view.main.floating.Float.open(_loc2_);
			mouseE = null;
		}
		if (_loc3_ == "food") {
			if (this._grassCutter == null || LocalData.rollCollection == null) {
				return;
			}
			_loc4_ = this._grassCutter.getChildByName("food");
			if (_loc4_ == null || LocalData.rollCollection.scrollRect == null) {
				return;
			}
			_loc2_.x = _loc4_.x - LocalData.rollCollection.scrollRect.x + 60;
			_loc2_.y = _loc4_.y - LocalData.rollCollection.scrollRect.y;
			mc.view.main.floating.Float.open(_loc2_);
		}
	}

	// ProductContainer.as:319-330（onMouseOver——光标三族 →
	// rollOverFilter；TIP_SHOW tipType "ProductInfo"）
	private function onMouseOver(param1:MouseEvent):Void {
		var _loc2_:MovieClip = cast param1.currentTarget;
		if (Cursor.name == "Cursor_ShengChan" || Cursor.name == "Cursor_ShouHuoAll" || Cursor.name == "Cursor_Theft") {
			if (_loc2_ != null) {
				// cast 收编同 GrassCutter 注（MainData.rollOverFilter 元素
				// 本真滤镜）
				_loc2_.filters = cast MainData.rollOverFilter;
			}
		}
		var _loc3_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc3_.tipType = "ProductInfo";
		_loc3_.tipArgument = _loc2_;
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}
}

/**
 * Product —— ProductContainer.as 文件尾同文件次级类 product（:339-394）
 * 逐字对应（命名落大写 Product——Haxe 类型名语法约束，见主类头
 * PORT-NOTE(product 命名)）。产物素材包装剪辑：RSLManager.requestClass
 * 回补 + play/stop/gotoAndPlay/gotoAndStop 覆写直通 content + num
 * setter 动态属性。
 */
@:keep
class Product extends MovieClip {
	// ProductContainer.as:342（content——原文声明即 new MovieClip()；
	// ctor 内序列等价见主类注）
	private var content:MovieClip;

	// ProductContainer.as:344
	private var _id:String;

	// ProductContainer.as:346（flag——可做事标引用公共普通字段）
	public var flag:MovieClip;

	// ProductContainer.as:348-354（ctor——Product_id 素材类回补请求）
	public function new(param1:String) {
		super();
		this.content = new MovieClip();
		this._id = param1;
		var _loc2_:String = GetCropID.getSwfUrl() + "farm/product/p" + this._id + ".swf";
		CommonData.rslManager.requestClass("Product" + this._id, this.getMaterial, _loc2_);
	}

	// ProductContainer.as:356-359（stop 覆写——content 直通）
	override public function stop():Void {
		this.content.stop();
	}

	// ProductContainer.as:361-368（play 覆写——content.play + flag 在
	// 身摘除）
	override public function play():Void {
		this.content.play();
		if (As3.truthy(this.flag) && As3.truthy(contains(this.flag))) {
			removeChild(this.flag);
		}
	}

	// ProductContainer.as:370-373（gotoAndPlay 覆写——content 直通；
	// param2 收下不转用照抄）
	override public function gotoAndPlay(param1:Dynamic, param2:String = null):Void {
		this.content.gotoAndPlay(param1);
	}

	// ProductContainer.as:375-378（num setter——content.num 动态属性：
	// ClipProps 侧表通道（素材剪辑动态属性铁律——lessons #10 条）；
	// 读取侧（ProductInfo 等）同通道配对）
	public var num(never, set):Int;

	private function set_num(param1:Int):Int {
		ClipProps.set(this.content, "num", param1);
		return param1;
	}

	// ProductContainer.as:380-383（gotoAndStop 覆写——content 直通）
	override public function gotoAndStop(param1:Dynamic, param2:String = null):Void {
		this.content.gotoAndStop(param1);
	}

	// ProductContainer.as:385-393（getMaterial——素材回补落地：换
	// content 挂身 + flag 在身重挂）
	private function getMaterial():Void {
		this.content = cast MaterialLib.getInstance().getMaterial("Product" + this._id);
		if (this.content == null) {
			return;
		}
		addChild(this.content);
		if (As3.truthy(this.flag) && As3.truthy(contains(this.flag))) {
			addChild(this.flag);
		}
	}
}
