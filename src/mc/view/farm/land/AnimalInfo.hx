package mc.view.farm.land;

import common.CatchError;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.GetCropID;
import mc.view.main.tip.Tip;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.farm.land.AnimalInfo —— AnimalInfo.as 逐句对应（issue #91
 * implement 充真身）。动物悬停提示 207 loc：成长阶段时间串 h/m/s
 * 拼装（h 非空吞秒）+ 状态文案分支 + growBar 宽度推算 + mY 上抬 30。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/AnimalInfo.as。
 *
 * PORT-NOTE(素材名缺 I)：`getMaterial("Animalnfo")`（:43）——原文
 * 素材名即缺 I 的 "Animalnfo" 照抄（假面同名，test/Animalnfo.hx）。
 * PORT-NOTE(动态子件)：`animalInfo.info/.growBar/.bg`（:158-167）
 * 是素材剪辑时间轴具名子件——As3.childOf 通道读写（eval 动态反射
 * 拿不到子件须 getChildByName 补全，As3.hx:86）。
 * PORT-NOTE(E4X 属性过滤)：`_xml.animals.animal.(@id == animalData
 * .cId).nextTime.@value`（:169-171）——cId 是动态串、E4X 松等；
 * 手翻为 childAttr 链（attrEq 分流 String 直比，GetCropID.hx 同款）。
 * PORT-NOTE(try 全裹，:93-189)：原文整个 data 主体包在
 * `try{}catch(e:Error){}` 空 catch 里——任何一步异常静默吞掉
 * （缺素材/缺 xml/缺子件都不炸）；Haxe 照抄 try-catch 空体。
 * PORT-NOTE(loaderInfo 闸)：Loader.load 在 eval 无 loaderInfo 环境
 * 裸调用空引用崩（HunterInfo 同款）——非空才载，真部署恒非空。
 */
@:keep
class AnimalInfo extends Tip {
	// AnimalInfo.as:17（backing——_xml 静态缓存位）
	private static var _xml:Xml;

	// AnimalInfo.as:19-31（backing——mainData/animalInfo/_dataLoadTotal/
	// _dataLoadNum/_icon 私有件原文声明照抄）
	private var mainData:MainData;
	private var animalInfo:MovieClip;
	private var _dataLoadTotal:Int = 3;
	private var _dataLoadNum:Int;
	private var _icon:Loader;

	// AnimalInfo.as:33-39（ctor——取 MData 主数据单例）
	public function new() {
		super();
		this.mainData = MData.getInstance().mainData;
	}

	// AnimalInfo.as:41-49（addFarmInfo——Animalnfo 素材 null 起建
	// cacheAsBitmap，addChild 恒行）
	private function addFarmInfo():Void {
		if (this.animalInfo == null) {
			this.animalInfo = cast MaterialLib.getInstance().getMaterial("Animalnfo");
			this.animalInfo.cacheAsBitmap = true;
		}
		addChild(this.animalInfo);
	}

	// AnimalInfo.as:51-59（removeFarmInfo——null 早退/在列摘除）
	private function removeFarmInfo():Void {
		if (this.animalInfo == null) {
			return;
		}
		if (contains(this.animalInfo)) {
			removeChild(this.animalInfo);
		}
	}

	// AnimalInfo.as:61-64（onUncaughtError——preventDefault 吞错）
	private function onUncaughtError(param1:Dynamic):Void {
		param1.preventDefault();
	}

	// AnimalInfo.as:66-192（data 覆写——serial 槽动物数据读出 + x/y
	// 减 scrollRect；时间碎片 h 非空取 h+m **吞秒**、否则 m+s；status
	// 3 "可以抓去生产"/5&&next3 "后可以再次生产"/4 "生产中，后完成生产
	// "/余 "后到达<numToNext 两参>"；hungry 红字/优秀拼 "状态：" 尾段；
	// SHOUHUO 且 me "可以收进仓库"（互斥无状态行）；info autoSize/
	// wordWrap/htmlText/leading 4 + bg 宽高随文（height 下限 75）；
	// icon Loader 卸载重建 x-70 y-67 载 a<cId> 图标；growBar 宽档值
	// 1/2/5 取 nextTime 逗号串 [0]/[1]/[4] 余 0——档值 0 恒 138、
	// 否则 138*(1-growTimeNext/档值)；主体全裹 try 空 catch）
	override public function set_data(param1:Dynamic):Dynamic {
		var animalData:Dynamic = null;
		var place:Int = 0;
		var animallist:Array<Dynamic> = null;
		var str:String = null;
		var f:TextFormat = null;
		var timeStr:String = null;
		var timeList:Array<String> = null;
		var growTimeNext:Int = 0;
		var h:String = null;
		var m:String = null;
		var t:String = null;
		var hungry:String = null;
		var s:String = null;
		var value:Dynamic = param1;
		super.set_data(value);
		if (!As3.truthy(Reflect.field(value, "data"))) {
			return value;
		}
		place = As3.intOf(Reflect.field(Reflect.field(value, "data"), "serial"));
		animallist = this.mainData.animalData;
		animalData = this.mainData.animalData[place];
		this.x = As3.floatOf(Reflect.field(value, "x")) - LocalData.rollCollection.scrollRect.x;
		this.y = As3.floatOf(Reflect.field(value, "y")) - LocalData.rollCollection.scrollRect.y;
		if (animalData == null) {
			this.removeFarmInfo();
		} else {
			this.addFarmInfo();
		}
		try {
			if (As3.truthy(this._icon) && this.animalInfo.contains(this._icon)) {
				this.animalInfo.removeChild(this._icon);
				this._icon.unload();
			}
			this._icon = new Loader();
			if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
				this._icon.load(new URLRequest(GetCropID.getAnimalInfoIconUrl(As3.floatOf(Reflect.field(animalData, "cId")), "a")));
			}
			this.animalInfo.addChild(this._icon);
			str = GetCropID.idToName(Reflect.field(animalData, "cId")) + " (" + GetCropID.numToNext(As3.floatOf(Reflect.field(animalData, "cId")), As3.floatOf(Reflect.field(animalData, "status")), As3.floatOf(Reflect.field(animalData, "statusNext"))) + ")";
			f = new TextFormat();
			f.leading = 4;
			var infoField:TextField = cast As3.childOf(this.animalInfo, "info");
			var bgMc:MovieClip = cast As3.childOf(this.animalInfo, "bg");
			var growBarMc:MovieClip = cast As3.childOf(this.animalInfo, "growBar");
			if (Reflect.field(animalData, "status") != FarmData.ANIMAL_SHOUHUO) {
				var gtn:Float = As3.floatOf(Reflect.field(animalData, "growTimeNext"));
				h = Math.floor(gtn / 3600) > 0 ? Math.floor(gtn / 3600) + "小时" : "";
				m = Math.floor(gtn % 3600 / 60) > 0 ? Math.floor(gtn % 3600 / 60) + "分" : "";
				if (h != "") {
					t = h + m;
				} else {
					s = Math.floor(gtn % 3600 % 60) + "秒";
					t = m + s;
				}
				if (Reflect.field(animalData, "status") == 3) {
					str += "<br>可以抓去生产";
				} else if (Reflect.field(animalData, "status") == 5 && Reflect.field(animalData, "statusNext") == 3) {
					str += "<br>" + t + "后可以再次生产";
				} else if (Reflect.field(animalData, "status") == 4) {
					str += "<br>生产中，" + t + "后完成生产";
				} else {
					str += "<br>" + t + "后到达" + GetCropID.numToNext(As3.floatOf(Reflect.field(animalData, "cId")), As3.floatOf(Reflect.field(animalData, "statusNext")));
				}
				hungry = As3.truthy(Reflect.field(animalData, "hungry")) ? "<font color='#ff0000'>饥饿</font>" : "优秀";
				str += "<br><br>" + "状态：" + hungry;
			} else if (this.mainData.me) {
				str += "<br>可以收进仓库";
			}
			infoField.autoSize = TextFieldAutoSize.LEFT;
			infoField.wordWrap = true;
			infoField.htmlText = str;
			infoField.setTextFormat(f);
			bgMc.width = infoField.width + 10;
			bgMc.height = infoField.height + 10 > 75 ? infoField.height + 10 : 75;
			this._icon.x = -70;
			this._icon.y = -67;
			if (_xml == null) {
				_xml = xmlNormalize(INI.getInstance().data);
			}
			var animal:Xml = childAttr(childNamed(_xml, "animals"), "animal", "id", Reflect.field(animalData, "cId"));
			var nextTime:Xml = animal == null ? null : childNamed(animal, "nextTime");
			timeStr = nextTime == null ? "" : attrStr(nextTime.get("value"));
			timeList = timeStr.split(",");
			if (Reflect.field(animalData, "status") == 1) {
				growTimeNext = As3.intOf(timeList[0]);
			} else if (Reflect.field(animalData, "status") == 2) {
				growTimeNext = As3.intOf(timeList[1]);
			} else if (Reflect.field(animalData, "status") == 5) {
				growTimeNext = As3.intOf(timeList[4]);
			} else {
				growTimeNext = 0;
			}
			if (growTimeNext == 0) {
				growBarMc.width = 138;
			} else {
				growBarMc.width = 138 * (1 - As3.floatOf(Reflect.field(animalData, "growTimeNext")) / growTimeNext);
			}
			CatchError.catchError(this.onUncaughtError, null, this.loaderInfo);
		} catch (e:Dynamic) {}
		return param1;
	}

	// AnimalInfo.as:194-198（mX 覆写——super 写入后 x=param1）
	override public function set_mX(param1:Float):Float {
		super.set_mX(param1);
		x = param1;
		return param1;
	}

	// AnimalInfo.as:200-204（mY 覆写——super 写入后 y=param1-30）
	override public function set_mY(param1:Float):Float {
		super.set_mY(param1);
		y = param1 - 30;
		return param1;
	}

	// —— E4X 手翻辅助（GetCropID.hx 同款链：Document→根穿透、
	// elementsNamed 首命中、attrEq 松等）——文件内私有静态复用

	private static function xmlNormalize(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	private static function childNamed(parent:Xml, name:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	private static function childAttr(parent:Xml, name:String, attr:String, value:Dynamic):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			if (attrEq(e.get(attr), value)) {
				return e;
			}
		}
		return null;
	}

	private static function attrEq(attr:String, val:Dynamic):Bool {
		if (attr == null) {
			return false;
		}
		if (Std.isOfType(val, String)) {
			return attr == val;
		}
		return As3.floatOf(attr) == As3.floatOf(val);
	}

	private static function attrStr(s:String):String {
		return s == null ? "" : s;
	}
}
