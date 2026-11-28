package mc.control;

import com.adobe.serialization.json.JSON;
import com.adobe.utils.StringUtil;
import common.CommonData;
import common.INI;
import module.weekendSale.WeekendSaleHelper;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import shim.As3;

/**
 * mc.control.ModuleManager —— ModuleManager.as 逐句对应（issue #88 牧场
 * 命令层真身）：子模块（周末特卖等活动）的时间窗判定与加载。文件内第二
 * 个类 MoudeLoader 是 AS3 package 外 module 级私有类的对应（Haxe 同文件
 * 非 public 类即 module 局部）。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/ModuleManager.as。
 */
@:keep
class ModuleManager extends EventDispatcher {
	// ModuleManager.as:13
	private static var _npcList:Dynamic;

	// ModuleManager.as:15（_xml 是 INI data 的一次性静态缓存，测试经
	// @:access 复位）
	private static var _xml:Dynamic;

	// ModuleManager.as:19-23
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// ModuleManager.as:25-69（checkSubModule——**静态**；E4X 全手译，
	// GetCropID 同款私有助手模式）
	public static function checkSubModule():Void {
		var _loc1_:Xml = null;
		var _loc3_:Int = 0;
		var _loc4_:Xml = null;
		var _loc5_:String = null;
		var _loc6_:String = null;
		var _loc7_:Float = Math.NaN;
		var _loc8_:Float = Math.NaN;
		var _loc9_:Float = Math.NaN;
		var _loc10_:MoudeLoader = null;
		if (_xml == null) {
			_xml = INI.getInstance().data;
		}
		_loc1_ = xmlNormalize(_xml);
		_loc1_ = childNamed(_loc1_, "submodule");
		if (_loc1_ == null) {
			return;
		}
		var _loc2_:Array<Xml> = childrenNamed(_loc1_, "module");
		if (As3.truthy(_loc2_) && _loc2_.length > 0) {
			_loc3_ = 0;
			while (_loc3_ < _loc2_.length) {
				_loc4_ = _loc2_[_loc3_];
				_loc5_ = _loc4_.get("start");
				_loc6_ = _loc4_.get("end");
				// PORT-NOTE(日期)：原文 `new Date(_loc5_).time`——AS3
				// Date(字符串) 吃斜杠美式与 ISO 连字两形态，dateOf 同侧
				// 补全；无效串原版是 time=NaN 的 Invalid Date，比较恒
				// false 即不激活，dateOf null 同走 NaN
				var startDate:Date = As3.dateOf(_loc5_);
				var endDate:Date = As3.dateOf(_loc6_);
				_loc7_ = startDate == null ? Math.NaN : startDate.getTime();
				_loc8_ = endDate == null ? Math.NaN : endDate.getTime();
				// PORT-NOTE(eval)：原文 `CommonData.serverTime * 1000`——
				// AS3 Number*int 永不环绕；eval 目标上「整值 Float × Int
				// 字面量」落 Int32 环绕（OpenControl.checkTime 同款坑，
				// handbook lessons eval 数值通道条），这里测试锁的是真实
				// 毫秒窗语义，乘数字面量拉齐 1000.0 恢复 AS3 Number 语义
				_loc9_ = CommonData.serverTime * 1000.0;
				if (_loc7_ < _loc9_ && _loc9_ < _loc8_) {
					if (_loc4_.get("name") == WeekendSaleHelper.activityName) {
						WeekendSaleHelper.ids = JSON.decode(StringUtil.trim(textOf(childNamed(_loc4_, "ids"))));
					}
					_loc10_ = new MoudeLoader();
					_loc10_.addModule(_loc4_);
				}
				_loc3_++;
			}
		}
	}

	// E4X 手译助手（GetCropID 同款：Document → firstElement）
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

	private static function childrenNamed(parent:Xml, name:String):Array<Xml> {
		var out:Array<Xml> = [];
		if (parent == null) {
			return out;
		}
		for (e in parent.elementsNamed(name)) {
			out.push(e);
		}
		return out;
	}

	// E4X simple-content 元素 toString（<ids>…</ids> 文本）
	private static function textOf(e:Xml):String {
		if (e == null) {
			return "";
		}
		var buf:StringBuf = new StringBuf();
		for (n in e) {
			if (n.nodeType != Xml.Element) {
				buf.add(n.nodeValue);
			}
		}
		return buf.toString();
	}
}

// ModuleManager.as:75 起 package 外 module 级私有类（Haxe 同文件第二个
// 类即 module 局部——AS3 同文件外不可见的对应关系）
@:keep
class MoudeLoader {
	// MoudeLoader:79
	private var cropsLoader:mc.view.CropLoader;

	// MoudeLoader:81
	private var mainURL:String;

	public function new() {}

	// MoudeLoader:94-113（onMainLoaded——原文无形参、经 arguments[0] 取值，
	// 且全文件零调用点（反编译核实）。PORT-NOTE：Haxe 方法无 arguments
	// 通道，该防御体不可达；签名保留，体落成不可达等价（原文取
	// ResourceManager.gi().getClassInstance(arguments[0]) as Sprite 后
	// null 早退，无副作用）
	private function onMainLoaded():Void {}

	// MoudeLoader:115-131
	private function compFn(param1:Event):Void {
		var _loc3_:Dynamic = null;
		var _loc4_:openfl.display.Loader = null;
		var _loc2_:Dynamic = this.cropsLoader.contents;
		// for-each：AS3 遍历动态容器值——Haxe 用 Reflect.fields 值遍历
		// 等价（contents 键集上逐值）
		if (As3.truthy(_loc2_)) {
			for (key in Reflect.fields(_loc2_)) {
				_loc3_ = Reflect.field(_loc2_, key);
				if (Std.isOfType(_loc3_, openfl.system.ApplicationDomain)) {
					common.MaterialLib.getInstance().push(_loc3_);
				}
			}
		}
		_loc4_ = new openfl.display.Loader();
		// PORT-NOTE：原版 Loader.load 远程 swf——按 CLAUDE.md 资产规则，
		// 远程模块已本地化，此处的加载通道归资产/shim 层统一接线（本类
		// 在生产经 submodule 配置驱动，eval 单测不触）；保留调用形态
		_loc4_.load(new openfl.net.URLRequest(this.mainURL));
	}

	// MoudeLoader:133-158
	public function addModule(param1:Xml):Void {
		var _loc4_:String = null;
		var _loc5_:String = null;
		var _loc2_:Array<Dynamic> = [];
		var _loc3_:Array<Xml> = childrenNamedOf(param1, "material");
		// 原文 `for(_loc5_ in _loc3_)` 是 for-in over XMLList——AS3 遍历的
		// 是索引（0,1,2…），Haxe Array 的 for-in 是值遍历，索引语义用
		// 下标循环对应
		var _loc6_:Int = 0;
		while (_loc6_ < _loc3_.length) {
			_loc5_ = Std.string(_loc6_);
			_loc4_ = _loc3_[As3.intOf(_loc5_)].get("url");
			_loc4_ = mc.view.farm.GetCropID.addPrefix(_loc4_);
			_loc2_.push(_loc4_);
			_loc6_++;
		}
		if (_loc2_.length > 0) {
			this.cropsLoader = new mc.view.CropLoader();
			this.cropsLoader.addEventListener(Event.COMPLETE, this.compFn);
			this.cropsLoader.load(_loc2_, true);
		}
		_loc4_ = param1.get("url");
		_loc4_ = mc.view.farm.GetCropID.addPrefix(_loc4_);
		this.mainURL = _loc4_;
		if (param1.get("className") != null) {
			CommonData.rslManager.requestClass(param1.get("className"), null, this.mainURL);
		}
	}

	// MoudeLoader:160-162（原文空方法——命名错拼 ModuleLoader/ModuleManager
	// 混写，照抄）
	public function ModuleLoader():Void {}

	private static function childrenNamedOf(parent:Xml, name:String):Array<Xml> {
		var out:Array<Xml> = [];
		if (parent == null) {
			return out;
		}
		for (e in parent.elementsNamed(name)) {
			out.push(e);
		}
		return out;
	}
}
