package mc.view.farm.animals;

import common.CatchError;
import common.LocalData;
import common.MaterialLib;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.GetCropID;
import mc.view.main.tip.Tip;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.farm.animals.HunterInfo —— HunterInfo.as 逐句对应
 * （issue #91 implement 充真身）。猎人悬停提示 126 loc：工资倒计时
 * 天/小时分段 html 拼装 + 工作/罢工态 + mY 上抬 70。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/HunterInfo.as。
 *
 * PORT-NOTE(动态子件)：`this.pInfo.info`（:79）是素材剪辑时间轴具名
 * 子件——As3.childOf 取出（eval 动态反射拿不到子件须
 * getChildByName 补全，As3.hx:86）。
 * PORT-NOTE(super.data 写入子对象，:70)：`super.data = param1.data`
 * ——Tip data 收的是 param1 的 **data 子对象**非本体（读取侧
 * `data["name"]` 取的是 SET 后的子对象，:87）——原文如此照抄。
 */
@:keep
class HunterInfo extends Tip {
	// HunterInfo.as:21-31（backing——私有字段族原文声明照抄）
	private var farmData:FarmData;
	private var mainData:MainData;
	private var _iconLoader:Loader;
	private var _dataLoadTotal:Int = 3;
	private var _dataLoadNum:Int;
	private var _icon:Sprite;

	// HunterInfo.as:40-46（backing——pInfo 提示素材件私有声明：
	// createEmptyInstance 真空注入须在类内存在）
	private var pInfo:openfl.display.MovieClip;

	// HunterInfo.as:33-38（ctor——取 MData 农场/主数据）
	public function new() {
		super();
		this.farmData = MData.getInstance().farmData;
		this.mainData = MData.getInstance().mainData;
	}

	// HunterInfo.as:48-51（onUncaughtError——preventDefault 吞错）
	private function onUncaughtError(param1:Dynamic):Void {
		param1.preventDefault();
	}

	// HunterInfo.as:53-60（addProductInfo——pInfo null → ProductInfo
	// 素材 cacheAsBitmap width 170，addChild 恒行）
	private function addProductInfo():Void {
		if (this.pInfo == null) {
			this.pInfo = cast MaterialLib.getInstance().getMaterial("ProductInfo");
			this.pInfo.cacheAsBitmap = true;
			this.pInfo.width = 170;
		}
		addChild(this.pInfo);
	}

	// HunterInfo.as:62-66（removeProductInfo——null 早退/在列摘除）
	private function removeProductInfo():Void {
		if (this.pInfo == null) {
			return;
		}
		if (contains(this.pInfo)) {
			removeChild(this.pInfo);
		}
	}

	// HunterInfo.as:68-110（data 覆写——super.data=param1.data 子对象；
	// x/y 减 scrollRect；剩余工资 t/3600>=1 → 天/小时双 font 分段、
	// 否则 "小于<font...>1</b></font>小时"；t>0 "工作" 否则罢工 font；
	// 全串 name+"<br>剩余工资可维持时间：<br>"+段+"<br>状态："+态；
	// leading 4 setTextFormat；iconLoader 卸载重建 x-70 y-35 载
	// Icon_<id> 图 + CatchError 挂链）
	override public function set_data(param1:Dynamic):Dynamic {
		var _loc4_:String = null;
		var _loc5_:String = null;
		super.set_data(Reflect.field(param1, "data"));
		this.x = As3.floatOf(Reflect.field(param1, "x")) - LocalData.rollCollection.scrollRect.x;
		this.y = As3.floatOf(Reflect.field(param1, "y")) - LocalData.rollCollection.scrollRect.y;
		this.addProductInfo();
		var _loc2_:TextField = cast As3.childOf(this.pInfo, "info");
		var _loc3_:Float = As3.floatOf(Reflect.field(this.mainData.hunter, "t")) / 3600;
		if (_loc3_ >= 1) {
			_loc4_ = "<font color='#FF6600'><b>" + As3.intOf(_loc3_ / 24) + "</b></font> 天 <font color='#FF6600'><b>" + As3.intOf(_loc3_ % 24)
				+ "</b></font> 小时";
		} else {
			_loc4_ = "小于<font color='#FF6600'><b>1</b></font>小时";
		}
		if (_loc3_ > 0) {
			_loc5_ = "工作";
		} else {
			_loc5_ = "<font color='#FF6600'>罢工</font>";
		}
		var _loc6_:String = Reflect.field(this.data, "name") + "<br>剩余工资可维持时间：<br>" + _loc4_ + "<br>状态：" + _loc5_;
		_loc2_.htmlText = _loc6_;
		var _loc7_:TextFormat = new TextFormat();
		_loc7_.leading = 4;
		_loc2_.setTextFormat(_loc7_);
		if (As3.truthy(this._iconLoader)) {
			this._iconLoader.unload();
			this._iconLoader = null;
		}
		this._iconLoader = new Loader();
		this._iconLoader.x = -70;
		this._iconLoader.y = -35;
		addChild(this._iconLoader);
		if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
			// PORT-NOTE(loaderInfo 闸)：openfl Loader.load 首行读
			// `Lib.current.loaderInfo.url`（openfl 9.5.2 Loader.hx:411）——
			// eval 下 Lib.current 是裸 MovieClip、loaderInfo 为 null，裸
			// load 空引用崩（RecordingLoader 替身条同款根因）。原版 Flash
			// 恒有 loaderInfo，非空即原行为直通；空环境跳过实际网络装载
			// （图标不出，提示文案不受影响——真部署 html5/android 进棚后
			// loaderInfo 恒非空）。
			this._iconLoader.load(new URLRequest(GetCropID.getHunterPicUrl("Icon_" + Reflect.field(this.data, "id"), true)));
		}
		CatchError.catchError(this.onUncaughtError, null, this.loaderInfo);
		return param1;
	}

	// HunterInfo.as:112-116（mX 覆写——super 写入后 x=param1）
	override public function set_mX(param1:Float):Float {
		super.set_mX(param1);
		x = param1;
		return param1;
	}

	// HunterInfo.as:118-122（mY 覆写——super 写入后 y=param1-70）
	override public function set_mY(param1:Float):Float {
		super.set_mY(param1);
		y = param1 - 70;
		return param1;
	}
}
