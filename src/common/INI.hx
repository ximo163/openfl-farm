package common;

import openfl.errors.Error;

/**
 * common.INI —— INI.as（mcloader_v_53/scripts，预加载器与 Master2 同应用
 * 域共享，Master2 反编译里无此文件）逐句对应。真身持 xml.php 下发配置的
 * E4X XML：issue #88 充身 ctor/getInstance/data get/set/getPostUrl，
 * issue #512 按原文补齐其余 7 个取值方法（getHost/getModuleUrl/
 * getCommonUrl/getMaterialUrl/getPort/loadingUrl/getMaterialTip）与
 * 谓词/属性读助手（Master2 侧 43 文件 import common.INI 的取值通道由此
 * 闭环）。
 *
 * PORT-NOTE(E4X)：原类是 AS3 E4X XML 查询（`this.data.postUrl.@url`、
 * `moduleList.module.(@name==X).@url`），Haxe 无 E4X——按 getPostUrl
 *（issue #88）确立的手译法：Document → firstElement 穿透（iniNormalize）、
 * 具名子元素首个命中（iniChildNamed）、谓词过滤首个命中（iniChildAttr，
 * 多命中拼接是 E4X 特有语义、生产配置单命中）、属性缺失/元素缺失 → ""
 *（空 XMLList 的 String 化，iniAttrOf）。data 注入面保持 Dynamic。
 */
@:keep
class INI {
	// INI.as:7
	private static var instance:INI;

	// INI.as:9（XML；stub 以 Dynamic 承接，恒 null）
	private var _data:Dynamic;

	// INI.as:10-18（ctor(param1:XML)，单例守卫）
	public function new(param1:Dynamic) {
		if (instance != null) {
			throw new Error("实例化单例类出错-INI");
		}
		this.data = param1;
	}

	// INI.as:20-28（getInstance(param1:Object = null)：经 XML() 转换后建）
	public static function getInstance(param1:Dynamic = null):INI {
		if (instance == null) {
			instance = new INI(param1);
		}
		return instance;
	}

	// INI.as:60（data）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}

	private function set_data(param1:Dynamic):Dynamic {
		this._data = param1;
		return param1;
	}

	// INI.as:65-80（getModuleUrl——moduleList.module.(@name==moduleName) 谓词
	// 查询的三属性装 Object 返回；issue #512 充真身）。E4X 手译（getPostUrl
	// 同款）：谓词过滤 → iniChildAttr 首个命中，属性读缺失 → ""（空 XMLList
	// 的 String 化）。
	// INI.as:75-79 的 `if(returnValue == "")` 恒假死分支：AS3 Object 与
	// String 的 == 恒 false（returnValue 是 new Object()，永不等于 ""），
	// "模块地址出错" 的 Error 永远抛不出——原文如此，不落可执行 throw
	//（Haxe 上 Dynamic=="" 的跨目标语义不等价，且测试钉死查无此名不掷错）
	public function getModuleUrl(param1:String):Dynamic {
		var moduleName:String = param1;
		var returnValue:Dynamic = {};
		if (this.data != null) {
			var moduleEl:Xml = iniChildAttr(iniChildNamed(iniNormalize(this.data), "moduleList"), "module", moduleName);
			Reflect.setField(returnValue, "url", iniAttrOf(moduleEl, "url"));
			Reflect.setField(returnValue, "statusText", iniAttrOf(moduleEl, "statusText"));
			Reflect.setField(returnValue, "size", iniAttrOf(moduleEl, "size"));
		}
		return returnValue;
	}

	// INI.as:96-124（getMaterialUrl——moduleList.module.(@name==moduleName)
	// 逐件 material[i] 直读，配置序即 XML 文档序；issue #512 充真身）。
	// 原文对每个属性都重跑一遍谓词查询（:112-114），单命中下与先取模块再
	// 逐件读等价；E4X 空 XMLList 的 String 化 → iniAttrOf 的 ""
	public function getMaterialUrl(param1:String):Array<Dynamic> {
		var _l:Int = 0;
		var i:Int = 0;
		var _n:String = null;
		var _t:String = null;
		var _s:String = null;
		var _o:Dynamic = null;
		var moduleName:String = param1;
		var _a:Array<Dynamic> = [];
		if (this.data != null) {
			var moduleEl:Xml = iniChildAttr(iniChildNamed(iniNormalize(this.data), "moduleList"), "module", moduleName);
			var materials:Array<Xml> = iniChildrenNamed(moduleEl, "material");
			_l = materials.length;
			i = 0;
			while (i < _l) {
				_n = iniAttrOf(materials[i], "url");
				_t = iniAttrOf(materials[i], "statusText");
				_s = iniAttrOf(materials[i], "size");
				_o = {};
				Reflect.setField(_o, "url", _n);
				Reflect.setField(_o, "statusText", _t);
				Reflect.setField(_o, "size", _s);
				_a.push(_o);
				i++;
			}
		}
		return _a;
	}

	// INI.as:50-58（getHost——security.@host；issue #512 充真身）
	public function getHost():String {
		var _loc1_:String = "";
		if (this.data != null) {
			_loc1_ = iniAttrOf(iniChildNamed(iniNormalize(this.data), "security"), "host");
		}
		return _loc1_;
	}

	// INI.as:82-94（getCommonUrl——postUrl.@common，空串时 trace（活分支，
	// 原文如此）；issue #512 充真身）
	public function getCommonUrl():String {
		var _loc1_:String = "";
		if (this.data != null) {
			_loc1_ = iniAttrOf(iniChildNamed(iniNormalize(this.data), "postUrl"), "common");
		}
		if (_loc1_ == "") {
			trace("请求地址出错");
		}
		return _loc1_;
	}

	// INI.as:131-139（getPort——security.@port，data==null 时 9999 直通；
	// 属性缺失的 E4X 空串经 int("") 归 0（不是回退 9999）——As3.intOf 的
	// toNumber("")=NaN→0 同语义；issue #512 充真身）
	public function getPort():Int {
		var _loc1_:Int = 9999;
		if (this.data != null) {
			_loc1_ = shim.As3.intOf(iniAttrOf(iniChildNamed(iniNormalize(this.data), "security"), "port"));
		}
		return _loc1_;
	}

	// INI.as:141-153（loadingUrl——loading.@url，空串时 trace；issue #512
	// 充真身）
	public function loadingUrl():String {
		var _loc1_:String = "";
		if (this.data != null) {
			_loc1_ = iniAttrOf(iniChildNamed(iniNormalize(this.data), "loading"), "url");
		}
		if (_loc1_ == "") {
			trace("请求地址出错");
		}
		return _loc1_;
	}

	// INI.as:155-170（getMaterialTip——submodule.module.(@name==moduleName).@tip，
	// 空串时 trace；issue #512 充真身）
	public function getMaterialTip(param1:String):String {
		var moduleName:String = param1;
		var resultStr:String = "";
		if (this.data != null) {
			resultStr = iniAttrOf(iniChildAttr(iniChildNamed(iniNormalize(this.data), "submodule"), "module", moduleName), "tip");
		}
		if (resultStr == "") {
			trace("请求地址出错");
		}
		return resultStr;
	}

	// INI.as:30-48（getPostUrl——issue #88 命令层（MainCommand.sendChat/
	// TinItemCommand.buyTool 武器通道）与测试驱动需要真行为，按 mcloader
	// 原文充身：mode=="qzone" 或 xymode=="" → postUrl.@url 否则 @url_pengyou。
	// E4X 手译：XML 上 postUrl.@url 直取（Document 穿透 → xmlNormalize；
	// 属性缺失 → 空串——E4X 空 XMLList 的 String 化）。`if(_loc1_ == ""){}`
	// 原文空分支照抄）
	public function getPostUrl():String {
		var _loc1_:String = "";
		if (this.data != null) {
			var root:Xml = iniNormalize(this.data);
			var postUrl:Xml = iniChildNamed(root, "postUrl");
			if (LocalData.mode == "qzone" || LocalData.xymode == "") {
				_loc1_ = postUrl == null || postUrl.get("url") == null ? "" : postUrl.get("url");
			} else {
				_loc1_ = postUrl == null || postUrl.get("url_pengyou") == null ? "" : postUrl.get("url_pengyou");
			}
		}
		if (_loc1_ == "") {}
		return _loc1_;
	}

	// E4X 手译助手（GetCropID 同款模式）：Document → firstElement 穿透
	private function iniNormalize(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	private function iniChildNamed(parent:Xml, name:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// E4X `.@attr` 的空 XMLList String 化：元素或属性缺失 → ""
	//（getPostUrl 里 :92-94 的内联三元是同一语义，这里抽成谓词查询族共用件）
	private function iniAttrOf(el:Xml, attr:String):String {
		if (el == null || el.get(attr) == null) {
			return "";
		}
		return el.get(attr);
	}

	// E4X `parent.name.(@name == value)` 的首个命中（GetCropID childAttr
	// 同款近似：生产配置单命中；多命中时 E4X 会拼接 XMLList，此处取首）
	private function iniChildAttr(parent:Xml, name:String, value:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			if (e.get("name") == value) {
				return e;
			}
		}
		return null;
	}

	// E4X `parent.name` 的全部元素子件（material 逐件循环用）
	private function iniChildrenNamed(parent:Xml, name:String):Array<Xml> {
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
