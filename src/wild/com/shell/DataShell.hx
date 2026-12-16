package wild.com.shell;

import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.GlowFilter;
import shim.As3;
import wild.com.shell.business.analyzer.setup.ParserBeast;
import wild.com.shell.command.CmdSetup;
import wild.com.shell.model.beast.BeastBase;
import wild.com.shell.model.beast.BeastInfo;

/**
 * wild.com.Shell.DataShell —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * DataShell.as（209 行），规格 spec/modules/wild-shell-ui.json「壳数据单例
 * （动物/昵称/配置查询 + rollOverFilter 滤镜常量）」。
 *
 * E4X 手译口径（McAPI 先例，helper 同款元件）：
 * - `InIData.beast.info.(@id == type)[0]` → beast 段下逐个 info 子元素比
 *   对 @id，首中即返、未中返 null（E4X 空 XMLList [0] 落 undefined）；
 * - `.@name` → 属性缺失空串（E4X 空 XMLList String 化 ""）；
 * - InIData 原类型 XML → haxe.Xml，装根元素（WildShell.initConfig 处
 *   Xml.parse(str).firstElement() 口径）。
 * 昵称字典键写/删走 Reflect 通道（Dynamic 键下标 cpp 险点，CLAUDE.md
 * 分流）；`fid == param2` 是 AS3 松等（数字 fid 对字符串 param2 命中），
 * 落 As3.eqString（`x == "串"` 字面量一侧的原文松等矩阵）。
 */
@:native("wild.com.Shell.DataShell")
@:keep
class DataShell extends EventDispatcher {
	// DataShell.as:16（XML → Xml，E4X 消费手译，类头）
	public static var InIData:Xml;

	// DataShell.as:18
	private static var _instance:DataShell;

	// DataShell.as:20
	private static var _parser:ParserBeast;

	// DataShell.as:22-28
	public static final ANIMAL_CHANGE:String = "animal_change";
	public static final ANIMAL_UPDATE:String = "animal_update";
	public static final NICK_CHANGE:String = "nick_change";
	public static final REWARD_CHANGE:String = "reward_change";

	// DataShell.as:30-32
	public static var sceneLoaded:Int = 0;
	public static var toolLoaded:Int = 0;

	// DataShell.as:34
	public static final STATUS:Array<Dynamic> = ["无动物", "可放养", "放养中", "已返回", "休息中", "可捐赠", "昏迷"];

	// DataShell.as:36
	private var _nickList:Dynamic = {};

	// DataShell.as:38
	private var _data:BeastBase;

	// DataShell.as:40
	private var _updateAnimals:BeastInfo;

	// DataShell.as:42-45（ctor 原文全文）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// DataShell.as:47-55（rollOverFilter——GlowFilter+ColorMatrixFilter
	// 两行滤镜字面参数逐字；concat 四段原文形态保留）
	public static var rollOverFilter(get, never):Array<Dynamic>;

	private static function get_rollOverFilter():Array<Dynamic> {
		var _loc1_:Array<Dynamic> = [];
		_loc1_ = _loc1_.concat([1.1, 0, 0, 0, 0]);
		_loc1_ = _loc1_.concat([0, 1.1, 0, 0, 0]);
		_loc1_ = _loc1_.concat([0, 0, 1.1, 0, 0]);
		_loc1_ = _loc1_.concat([0, 0, 0, 1, 0]);
		return [new GlowFilter(13434624, 1, 10, 10), new ColorMatrixFilter(cast _loc1_)];
	}

	// DataShell.as:57-64（getInstance 单例通道，原文全文）
	public static function getInstance():DataShell {
		if (_instance == null) {
			_instance = new DataShell();
		}
		return _instance;
	}

	// —— E4X 手译助手（McAPI 同款元件，静态复刻——静态查询无处挂实例 helper）——

	// `InIData.<seg>`：根元素下首个具名子元素
	private static function segRoot(name:String):Xml {
		if (InIData == null) {
			return null;
		}
		for (e in InIData.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// `seg.info.(@attr == type)[0]`：段下逐个 info 子元素比对属性，首中即返
	private static function filterInfo(seg:Xml, attr:String, type:String):Xml {
		if (seg == null) {
			return null;
		}
		for (info in seg.elementsNamed("info")) {
			if (info.get(attr) == type) {
				return info;
			}
		}
		return null;
	}

	// DataShell.as:66-70（过滤轴 @name——与 getWeaponInfo 的 @id 不对称，
	// 原文如此）
	public static function getShowYellow(param1:String):Xml {
		var type:String = param1;
		return filterInfo(segRoot("weapon"), "name", type);
	}

	// DataShell.as:72-76
	public static function getAnimalInfo(param1:String):Xml {
		var type:String = param1;
		return filterInfo(segRoot("beast"), "id", type);
	}

	// DataShell.as:78-85（weapon[0] 存在判空原文——E4X 空 XMLList == null）
	public static function getYellowTip():Xml {
		var weapon:Xml = segRoot("weapon");
		if (weapon == null) {
			return null;
		}
		return weapon;
	}

	// DataShell.as:87-91（未命中时空 XMLList 的 @name 取值——E4X 空串语义）
	public static function getAnimalName(param1:String):String {
		var type:String = param1;
		var info:Xml = filterInfo(segRoot("beast"), "id", type);
		if (info == null || info.get("name") == null) {
			return "";
		}
		return info.get("name");
	}

	// DataShell.as:93-97
	public static function getWeaponInfo(param1:String):Xml {
		var type:String = param1;
		return filterInfo(segRoot("weapon"), "id", type);
	}

	// DataShell.as:99-114（替换门序原文：& 先行、再 < 再 >——已转义片段
	// 在含裸尖角时被再转义，顺序敏感逐字）
	public static function formatString(param1:String):String {
		if (param1.indexOf("<") != -1 || param1.indexOf(">") != -1) {
			param1 = StringTools.replace(param1, "&", "&amp;");
			param1 = StringTools.replace(param1, "<", "&lt;");
			param1 = StringTools.replace(param1, ">", "&gt;");
		}
		return param1;
	}

	// DataShell.as:116-124（懒构造解析器 + checkUpdate 直通，原文全文）
	public static function analyzerData(param1:Dynamic, param2:Bool = true):BeastBase {
		if (_parser == null) {
			_parser = new ParserBeast();
		}
		var _loc3_:BeastBase = cast _parser.parse(param1);
		return CmdSetup.getInstance().checkUpdate(_loc3_, param2);
	}

	// DataShell.as:126-130
	public static function getDropInfo(param1:String):Xml {
		var type:String = param1;
		return filterInfo(segRoot("crystal"), "id", type);
	}

	// DataShell.as:132-136（Object 键写经 Reflect 通道——Dynamic 字符串
	// 键下标 cpp 险点分流，类头。Std.string 补 AS3 的 String 型参边界隐式
	// 窄化：getNick 传的是 currentUser["uId"] 数字（CmdSetup.as:150），
	// AS3 在 String 型参入口窄化成 "42"，Haxe 不窄化——不补则 eval 目标
	// Reflect 键通道拿到数字键，字符串读取键 "42" 落空）
	public function addNickList(param1:String, param2:Dynamic):Void {
		Reflect.setField(this._nickList, Std.string(param1), param2);
		dispatchEvent(new Event(DataShell.NICK_CHANGE));
	}

	// DataShell.as:138-155（`fid == param2` 是 AS3 松等——fid 数字对字符
	// 串 param2 数值化命中、fid 字符串直比，落 As3.eqString（`x == "串"`
	// 字面量一侧的原文松等矩阵，As3.hx:115-129）
	public function getNickData(param1:String, param2:String):Dynamic {
		var _loc3_:Array<Dynamic> = Reflect.field(this._nickList, Std.string(param1));
		if (_loc3_ == null) {
			return null;
		}
		var _loc4_:Int = 0;
		while (_loc4_ < _loc3_.length) {
			if (As3.eqString(Reflect.field(_loc3_[_loc4_], "fid"), param2)) {
				return _loc3_[_loc4_];
			}
			_loc4_++;
		}
		return null;
	}

	// DataShell.as:157-160（纯存取——原文 getter 全文）
	public var updateAnimal(get, set):BeastInfo;

	private function get_updateAnimal():BeastInfo {
		return this._updateAnimals;
	}

	// DataShell.as:162-165（纯存取——原文 getter 全文）
	public var data(get, set):BeastBase;

	private function get_data():BeastBase {
		return this._data;
	}

	// DataShell.as:167-173（delete 守卫原文：键存在才删；键窄化同
	// addNickList）
	public function deleteNick(param1:String):Void {
		if (Reflect.field(this._nickList, Std.string(param1)) != null) {
			Reflect.deleteField(this._nickList, Std.string(param1));
		}
	}

	// DataShell.as:175-179（set + 派发原文全文）
	private function set_updateAnimal(param1:BeastInfo):BeastInfo {
		this._updateAnimals = param1;
		dispatchEvent(new Event(DataShell.ANIMAL_UPDATE));
		return param1;
	}

	// DataShell.as:181-184（纯存取——原文 setter 全文）
	private function set_data(param1:BeastBase):BeastBase {
		this._data = param1;
		return param1;
	}

	// DataShell.as:186-190（写 info 段 + 派发原文全文）
	public var animals(get, set):BeastInfo;

	private function set_animals(param1:BeastInfo):BeastInfo {
		this._data.info = param1;
		dispatchEvent(new Event(DataShell.ANIMAL_CHANGE));
		return param1;
	}

	// DataShell.as:192-195（animalReturan——原文拼写照录）
	public var animalReturan(get, never):Array<Dynamic>;

	private function get_animalReturan():Array<Dynamic> {
		return this._data.bReturn;
	}

	// DataShell.as:197-200
	private function get_animals():BeastInfo {
		return this._data.info;
	}

	// DataShell.as:202-205
	public var crystals(get, never):Array<Dynamic>;

	private function get_crystals():Array<Dynamic> {
		return this._data.drop;
	}
}
