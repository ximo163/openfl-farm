package mc.view.main.levelup;

import common.INI;
import mc.model.MData;
import mc.view.farm.GetCropID;
import shim.As3;

/**
 * mc.view.main.levelup.LevelUpModel —— LevelUpModel.as 逐句对应（issue #90
 * 牧场仓库/装饰/升级/任务窗片）。升级弹窗数据模型：DEN/SHED_UPDATE_INFO
 * 窝棚升级等级表 + DEN/SHED_UPDATE_INFO_NUM 加养数表（**两表长度 13 vs
 * 8**——窝棚表 13 级、加养表只到第 8 级，>8 级科研线 DenShedItemRender
 * 按 level-8 拼 "X级科研"不读本表）；getPanelURL 读 config.@url 经
 * GetCropID.addPrefix；isYellow 读 host.yellowstatus>=1。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpModel.as。
 *
 * PORT-NOTE(E4X)：ctor 的 `INI.getInstance().data.levelup` 与 getPanelURL
 * 的 `this.config.@url` 是 E4X 取值——Haxe Xml 无 E4X，按 GetCropID.hx
 * 手译模式（xmlNormalize/childNamed/attrStr 类内助手，见文件尾）。
 * `if(_loc1_)` 是 XMLList 真值判（空 XMLList 为假——无 levelup 元素时
 * config 不赋值）；`_loc1_[0]` 取首元素。
 * PORT-NOTE(host 取值)：`_loc1_["yellowstatus"] != undefined && >= 1`——
 * host 是 Dynamic 匿名对象，键经 Reflect（scan_dyn_writes 禁令）；键缺位
 * Reflect.field 得 null，!= null 判式等价 undefined 判。
 */
@:keep
class LevelUpModel {
	// LevelUpModel.as:10-16（四表逐字——DEN 窝 13 级 0,1,4,8,12,16,20,24,
	// 30,36,43,51,59；SHED 棚错开 2,6,10,14,18,22,26,28,33,39,47,55,64；
	// NUM 表各只 8 位——窝 2,1,2,1,1,1,1,1 / 棚 3,1,1,1,1,1,1,1）
	public static final DEN_UPDATE_INFO:Array<Dynamic> = [0, 1, 4, 8, 12, 16, 20, 24, 30, 36, 43, 51, 59];
	public static final SHED_UPDATE_INFO:Array<Dynamic> = [2, 6, 10, 14, 18, 22, 26, 28, 33, 39, 47, 55, 64];
	public static final DEN_UPDATE_INFO_NUM:Array<Dynamic> = [2, 1, 2, 1, 1, 1, 1, 1];
	public static final SHED_UPDATE_INFO_NUM:Array<Dynamic> = [3, 1, 1, 1, 1, 1, 1, 1];

	// LevelUpModel.as:18（config 持 levelup 首元素——Xml 承接 XML）
	private var config:Xml;

	// LevelUpModel.as:20-28（ctor——`INI.getInstance().data.levelup` E4X
	// 手译：data 归一后取 levelup 首元素；`if(_loc1_)` XMLList 非空真值——
	// 元素存在才赋 config）
	public function new() {
		var root:Xml = xmlNormalize(INI.getInstance().data);
		var _loc1_:Xml = childNamed(root, "levelup");
		if (_loc1_ != null) {
			this.config = _loc1_;
		}
	}

	// LevelUpModel.as:30-33（getPanelURL——GetCropID.addPrefix(config.@url)。
	// 属性缺失 attrStr 落 ""——E4X 空 XMLList String 化空串同态）
	public function getPanelURL():String {
		return GetCropID.addPrefix(attrStr(this.config.get("url")));
	}

	// LevelUpModel.as:35-38（getYellowURL——恒 "tools.php?mod=vip"）
	public function getYellowURL():String {
		return "tools.php?mod=vip";
	}

	// LevelUpModel.as:40-44（isYellow——host.yellowstatus!=undefined&&>=1。
	// `_loc1_:Object` 收 mainData.host——下游是匿名对象动态键读（无 getter
	// 通道问题），Reflect.field 直读；缺位 null 判等价 undefined 判）
	public function isYellow():Bool {
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		return Reflect.field(_loc1_, "yellowstatus") != null && Reflect.field(_loc1_, "yellowstatus") >= 1;
	}

	// LevelUpModel.as:46-49（getLevelUpPicURL——恒 "module/mc/icon/levelUp.jpg"）
	public function getLevelUpPicURL():String {
		return "module/mc/icon/levelUp.jpg";
	}

	// ---- E4X 手译助手（GetCropID.hx 同款模式：Document → firstElement
	// 穿透；childNamed 取首个 name 子元素；attrStr 属性缺失落 ""）----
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

	private static function attrStr(s:String):String {
		return s == null ? "" : s;
	}
}
