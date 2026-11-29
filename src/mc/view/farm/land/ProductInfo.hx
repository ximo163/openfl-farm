package mc.view.farm.land;

import common.LocalData;
import common.MaterialLib;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ProductData;
import mc.view.farm.GetCropID;
import mc.view.farm.research.ResearchModel;
import mc.view.main.tip.Tip;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.farm.land.ProductInfo —— ProductInfo.as 逐句对应（issue
 * #91 implement 充真身）。产物/饲料/窝棚/蚊悬停提示 196 loc：name
 * 五分支流 html 拼装 + 生产中追加 + mY 上抬 50。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/ProductInfo.as。
 *
 * PORT-NOTE(动态子件)：`pInfo.info`（:87）是素材剪辑时间轴具名子件
 * ——As3.childOf 通道（eval 动态反射拿不到子件须 getChildByName
 * 补全，As3.hx:86）。
 * PORT-NOTE(_icon 多型)：`_icon:*`（:29）原文是 * 型——素材 Sprite
 * 与 Loader 混装；Haxe 用 Dynamic 字段承载（显示面只读 x/y/addChild，
 * DisplayObject 通路直转）。
 * PORT-NOTE(house substring)：`substring(lastIndexOf("_")+1,
 * lastIndexOf("."))`（:116）——AS3 substring 负值/越界钳位语义；
 * 当串无 "." 时 lastIndexOf 返 -1 → 起始>终止 AS3 **.swap 两端**
 * （substring 自动交换），此处按 Haxe substring 语义核对：Haxe
 * String.substring 同样交换两端（与 AS3 一致），照抄。
 * PORT-NOTE(图标素材缺失)：`FoodTips/ITips1/HTips1/HTips2`（:94/
 * :104/:113/:125）测试假域无假面——getMaterial 返 null 时 `_icon`
 * 为 null，尾段 `if(this._icon)` 闸自然跳过挂接（原文同闸），不另
 * 加防御。
 * PORT-NOTE(loaderInfo 闸)：默认产物分支 `new Loader().load(...)`
 * （:147-149）在 eval 无 loaderInfo 环境裸调用空引用崩（HunterInfo
 * 同款）——非空才载，真部署恒非空。
 */
@:keep
class ProductInfo extends Tip {
	// ProductInfo.as:24-36（backing——farmData/mainData/_dataLoadTotal/
	// _dataLoadNum/_icon/productData/pInfo 私有件原文声明照抄）
	private var farmData:FarmData;
	private var mainData:MainData;
	private var _dataLoadTotal:Int = 3;
	private var _dataLoadNum:Int;
	private var _icon:Dynamic;
	private var productData:ProductData;
	private var pInfo:MovieClip;

	// ProductInfo.as:38-44（ctor——取 MData 三单例）
	public function new() {
		super();
		this.productData = MData.getInstance().productData;
		this.farmData = MData.getInstance().farmData;
		this.mainData = MData.getInstance().mainData;
	}

	// ProductInfo.as:46-54（removeProductInfo——null 早退/在列摘除）
	private function removeProductInfo():Void {
		if (this.pInfo == null) {
			return;
		}
		if (contains(this.pInfo)) {
			removeChild(this.pInfo);
		}
	}

	// ProductInfo.as:56-64（addProductInfo——ProductInfo 素材 null 起
	// 建 cacheAsBitmap，addChild 恒行）
	private function addProductInfo():Void {
		if (this.pInfo == null) {
			this.pInfo = cast MaterialLib.getInstance().getMaterial("ProductInfo");
			this.pInfo.cacheAsBitmap = true;
		}
		addChild(this.pInfo);
	}

	// ProductInfo.as:66-69（onUncaughtError——preventDefault 吞错）
	private function onUncaughtError(param1:Dynamic):Void {
		param1.preventDefault();
	}

	// ProductInfo.as:71-181（data 覆写——x/y 减 scrollRect；name 分支：
	// food "饲料 剩余:"+n（<=10 追加饥饿警示、==MAX_FOOD 追加丰足、
	// 余无追加）；flyContent1/2 "蚊子<br>数量："+flyNum1/2；house1/2
	// HouseStatus den/shed 串 substring 取 "_后.前" 段——ok/ing/余三
	// 尾段分支，主体 "窝/棚<br>您当前的窝/棚为"+级+"级<br>最多能住"+
	// getAnimalNum+"只动物"；默认产物 getProduct.cName+"<br>产量："+
	// amount + Loader 载 p<name> 图标；尾扫动物表 status==SHENGCHAN
	// 且 cId==name → htmlText += "动物生产中，请稍后收获！"（无 <br>
	// 直拼）+ break；icon 非空挂 pInfo x-70 y-37；leading 4
	// setTextFormat）
	override public function set_data(param1:Dynamic):Dynamic {
		var _loc4_:Dynamic = null;
		var _loc5_:Float = Math.NaN;
		var _loc6_:String = null;
		var _loc7_:Int = 0;
		var _loc8_:String = null;
		var _loc11_:String = null;
		super.set_data(param1);
		this.x = As3.floatOf(Reflect.field(param1, "x")) - LocalData.rollCollection.scrollRect.x;
		this.y = As3.floatOf(Reflect.field(param1, "y")) - LocalData.rollCollection.scrollRect.y;
		this.addProductInfo();
		if (As3.truthy(this._icon) && this.pInfo.contains(cast(this._icon, openfl.display.DisplayObject))) {
			this.pInfo.removeChild(cast(this._icon, openfl.display.DisplayObject));
			this._icon = null;
		}
		var _loc2_:TextField = cast As3.childOf(this.pInfo, "info");
		var _loc3_:TextFormat = new TextFormat();
		_loc3_.leading = 4;
		var name:String = Reflect.field(param1, "name");
		if (name == "food") {
			_loc4_ = MData.getInstance().farmData.animalFood;
			_loc11_ = "饲料 剩余:" + _loc4_;
			this._icon = cast MaterialLib.getInstance().getMaterial("FoodTips");
			if (_loc4_ <= 10) {
				_loc11_ += "<br>动物饥饿会停止生长，请及时补充饲料。";
			} else if (_loc4_ == MainData.MAX_FOOD) {
				_loc11_ += "<br>饲料丰足，无需添加。";
			}
			_loc2_.htmlText = _loc11_;
		} else if (name == "flyContent1") {
			_loc2_.htmlText = "蚊子" + "<br>数量：" + Reflect.field(this.farmData.flyData, "flyNum1");
			this._icon = cast MaterialLib.getInstance().getMaterial("ITips1");
		} else if (name == "flyContent2") {
			_loc2_.htmlText = "蚊子" + "<br>数量：" + Reflect.field(this.farmData.flyData, "flyNum2");
			this._icon = cast MaterialLib.getInstance().getMaterial("ITips1");
		} else if (name == "house1") {
			this._icon = cast MaterialLib.getInstance().getMaterial("HTips1");
			_loc8_ = Reflect.field(ResearchModel.gi().HouseStatus, "den");
			_loc6_ = _loc8_.substring(_loc8_.lastIndexOf("_") + 1, _loc8_.lastIndexOf("."));
			_loc7_ = As3.intOf(Reflect.field(this.mainData.host, "house1"));
			_loc5_ = this.mainData.getAnimalNum(_loc7_, "窝");
			if (_loc6_ == "ok") {
				_loc2_.htmlText = "窝<br>您当前的窝为" + _loc7_ + "级<br>最多能住" + _loc5_ + "只动物<br>点击收获动物。";
			} else if (_loc6_ == "ing") {
				_loc2_.htmlText = "窝<br>您当前的窝为" + _loc7_ + "级<br>最多能住" + _loc5_ + "只动物<br>点击查看结束时间";
			} else {
				_loc2_.htmlText = "窝<br>您当前的窝为" + _loc7_ + "级<br>最多能住" + _loc5_ + "只动物";
			}
		} else if (name == "house2") {
			this._icon = cast MaterialLib.getInstance().getMaterial("HTips2");
			_loc8_ = Reflect.field(ResearchModel.gi().HouseStatus, "shed");
			_loc6_ = _loc8_.substring(_loc8_.lastIndexOf("_") + 1, _loc8_.lastIndexOf("."));
			_loc7_ = As3.intOf(Reflect.field(this.mainData.host, "house2"));
			_loc5_ = this.mainData.getAnimalNum(_loc7_, "棚");
			if (_loc6_ == "ok") {
				_loc2_.htmlText = "棚<br>您当前的棚为" + _loc7_ + "级<br>最多能住" + _loc5_ + "只动物<br>点击收获动物。";
			} else if (_loc6_ == "ing") {
				_loc2_.htmlText = "棚<br>您当前的棚为" + _loc7_ + "级<br>最多能住" + _loc5_ + "只动物<br>点击查看结束时间";
			} else {
				_loc2_.htmlText = "棚<br>您当前的棚为" + _loc7_ + "级<br>最多能住" + _loc5_ + "只动物";
			}
		} else {
			_loc4_ = this.productData.getProduct(name);
			_loc2_.htmlText = Reflect.field(_loc4_, "cName") + "<br>产量：" + Reflect.field(_loc4_, "amount");
			this._icon = new Loader();
			if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
				cast(this._icon, Loader).load(new URLRequest(GetCropID.getAnimalInfoIconUrl(As3.floatOf(name), "p")));
			}
		}
		var _loc9_:Array<Dynamic> = this.mainData.animalData;
		var _loc10_:Int = 0;
		while (_loc10_ < _loc9_.length) {
			if (As3.truthy(_loc9_[_loc10_]) && As3.truthy(Reflect.field(_loc9_[_loc10_], "status") == FarmData.ANIMAL_SHENGCHAN) && Reflect.field(_loc9_[_loc10_], "cId") == name) {
				_loc2_.htmlText += "动物生产中，请稍后收获！";
				break;
			}
			_loc10_++;
		}
		if (As3.truthy(this._icon)) {
			this.pInfo.addChild(cast(this._icon, openfl.display.DisplayObject));
			cast(this._icon, openfl.display.DisplayObject).x = -70;
			cast(this._icon, openfl.display.DisplayObject).y = -37;
		}
		_loc2_.setTextFormat(_loc3_);
		return param1;
	}

	// ProductInfo.as:183-187（mX 覆写——super 写入后 x=param1）
	override public function set_mX(param1:Float):Float {
		super.set_mX(param1);
		x = param1;
		return param1;
	}

	// ProductInfo.as:189-193（mY 覆写——super 写入后 y=param1-50）
	override public function set_mY(param1:Float):Float {
		super.set_mY(param1);
		y = param1 - 50;
		return param1;
	}
}
