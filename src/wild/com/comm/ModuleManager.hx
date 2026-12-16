package wild.com.comm;

import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.LoaderContext;
import shim.LocalSwfLoader;
import wild.com.shell.command.CmdAPI;

/**
 * wild.com.comm.ModuleManager —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/comm/
 * ModuleManager.as（110 行），规格 spec/modules/wild-shell-ui.json「模块
 * 加载调度（wildmodule 节时间窗判定 + material 预载 + 主 swf 加载；文件内
 * 私有类 ModuleLoader）」。
 *
 * PORT-NOTE(new Date(str))：AS3 `new Date("2010-01-01")` 的串解析构造在
 * Haxe 无直接对应物（Date 只收 epoch 毫秒）——落 Date.fromString（ISO
 * 日期/时间串解析，`@start`/`@end` 实配即 "2010-01-01"/"2099-01-01" ISO
 * 形），解析失败按 AS3 invalid-Date 语义返 NaN（NaN 参与 `<` 恒 false，
 * 窗口判定自动不通过，与原文同效）。时区口径差异（AS3 date-only 串按
 * UTC、Haxe fromString 按本地时区）只有小时级——wildmodule 窗口实配
 * 89 年恒真，无可观察偏差。
 * PORT-NOTE(E4X)：`.@start`/`.@end`/`@url` 属性轴缺失落空串（E4X 空
 * XMLList String 化）；`param1.material` for-in 下标键循环 → 文档序逐个
 * material 子元素遍历（语义同效）。
 * 本地化映射（CLAUDE.md：只写在加载器类里）——ModuleLoader 的主 swf
 * `new Loader()` 一处换成 `new shim.LocalSwfLoader()`：原版「load 无监听、
 * 失败无声」——缺库（WildScene/ToolScene 牧场批资产本范围外不入库）经
 * onError 在 contentLoaderInfo 派 IOErrorEvent，无监听即无人收，等价静默。
 */
@:native("wild.com.comm.ModuleManager")
@:keep
class ModuleManager extends EventDispatcher {
	// ModuleManager.as:10-14（字段声明面照录）
	private static var _npcList:Dynamic;
	private static var _xml:Xml;
	private static var _API:IBeastAPI;

	// ModuleManager.as:16-19（ctor 原文全文）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// `new Date(str).time` 手译（类头 PORT-NOTE）：解析失败/空串 → NaN
	private static function dateTimeOf(str:String):Float {
		if (str == null || str == "") {
			return Math.NaN;
		}
		try {
			return Date.fromString(str).getTime();
		} catch (e:Dynamic) {
			return Math.NaN;
		}
	}

	// E4X `.@attr`：缺失落空串（Haxe private 是型级可见性——同文件
	// ModuleLoader 也消费，@:allow 开口不落 public API）
	@:allow(wild.com.comm.ModuleLoader)
	private static function attrStr(node:Xml, name:String):String {
		if (node == null || node.get(name) == null) {
			return "";
		}
		return node.get(name);
	}

	// ModuleManager.as:21-40（开放区间时间窗原文逐字：`start < serverTime
	// *1000 < end`；serverTime 秒→毫秒换算原文）
	public static function loadModule(param1:Xml):Void {
		var _loc8_:ModuleLoader = null;
		_API = CmdAPI.getInstance().api;
		var _loc2_:Xml = param1;
		if (_loc2_ == null) {
			return;
		}
		var _loc3_:String = attrStr(_loc2_, "start");
		var _loc4_:String = attrStr(_loc2_, "end");
		var _loc5_:Float = dateTimeOf(_loc3_);
		var _loc6_:Float = dateTimeOf(_loc4_);
		var _loc7_:Float = _API.serverTime * 1000;
		if (_loc5_ < _loc7_ && _loc7_ < _loc6_) {
			_loc8_ = new ModuleLoader();
			_loc8_.addModule(_loc2_);
		}
	}
}

// ModuleManager.as:44-110 文件内私有类 ModuleLoader（Haxe 同文件多类型——
// 原文件即两类型并置，非新结构）
class ModuleLoader {
	// ModuleLoader.as:55-59
	private var _mainURL:String;
	private var _API:IBeastAPI;
	private var _cropsLoader:CropLoader;

	// ModuleLoader.as:61-65（ctor 原文全文——api 快照装配）
	public function new() {
		this._API = CmdAPI.getInstance().api;
	}

	// ModuleLoader.as:67-81（for-each 值遍历 → Reflect 键集遍历取值；
	// `is ApplicationDomain` → Std.isOfType。主 swf load **无监听**原文
	// 逐字——失败无声语义经 LocalSwfLoader onError 无监听收，类头）
	private function compFn(param1:Event):Void {
		var _loc2_:Dynamic = this._cropsLoader.contents;
		for (key in Reflect.fields(_loc2_)) {
			var _loc3_:Dynamic = Reflect.field(_loc2_, key);
			if (Std.isOfType(_loc3_, ApplicationDomain)) {
				this._API.pushToMaterialLib(cast _loc3_);
			}
		}
		var _loc4_:openfl.display.Loader = new LocalSwfLoader();
		_loc4_.load(new URLRequest(this._mainURL));
	}

	// ModuleLoader.as:83-108（material 子元素逐个 @url 经 addPrefix 入队
	// ——E4X for-in 下标键语义即文档序遍历，类头；空队列不建 CropLoader
	// 原文门）
	public function addModule(param1:Xml):Void {
		var _loc2_:Array<Dynamic> = [];
		for (material in param1.elementsNamed("material")) {
			var _loc6_:String = ModuleManager.attrStr(material, "url");
			_loc6_ = this._API.addPrefix(_loc6_);
			_loc2_.push(_loc6_);
		}
		if (_loc2_.length > 0) {
			this._cropsLoader = new CropLoader();
			var _loc7_:LoaderContext = new LoaderContext();
			_loc7_.applicationDomain = this._API.appCurrentDomain;
			this._cropsLoader.lc = _loc7_;
			this._cropsLoader.addEventListener(Event.COMPLETE, this.compFn);
			this._cropsLoader.load(_loc2_, true);
		}
		var _loc5_:String = ModuleManager.attrStr(param1, "url");
		_loc5_ = this._API.addPrefix(_loc5_);
		this._mainURL = _loc5_;
	}
}
