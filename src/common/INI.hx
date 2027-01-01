package common;

import openfl.errors.Error;

/**
 * common.INI —— INI.as（mcloader_v_53/scripts，预加载器与 Master2 同应用
 * 域共享，Master2 反编译里无此文件）的签名面 stub（原类 171 loc，mcloader
 * 片真身待译——后续模块；issue #19 只保 Version/ProfileLog 读配置用的
 * getInstance/data）。真身持 xml.php 下发配置的 E4X XML，getPostUrl/getHost
 * 等取值方法随真身补。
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

	// INI.as:65-80（getModuleUrl——issue #512 write-tests 签名面 stub；
	// 返回 AS3 Object → Dynamic，键 url/statusText/size）
	public function getModuleUrl(param1:String):Dynamic {
		throw new Error("not implemented");
	}

	// INI.as:96-124（getMaterialUrl——issue #512 write-tests 签名面 stub；
	// 返回 AS3 Array（元素 Object 键 url/statusText/size）→ Array<Dynamic>）
	public function getMaterialUrl(param1:String):Array<Dynamic> {
		throw new Error("not implemented");
	}

	// INI.as:50-58（getHost——issue #512 write-tests 签名面 stub）
	public function getHost():String {
		throw new Error("not implemented");
	}

	// INI.as:82-94（getCommonUrl——issue #512 write-tests 签名面 stub）
	public function getCommonUrl():String {
		throw new Error("not implemented");
	}

	// INI.as:141-153（loadingUrl——issue #512 write-tests 签名面 stub）
	public function loadingUrl():String {
		throw new Error("not implemented");
	}

	// INI.as:155-170（getMaterialTip——issue #512 write-tests 签名面 stub）
	public function getMaterialTip(param1:String):String {
		throw new Error("not implemented");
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
}
