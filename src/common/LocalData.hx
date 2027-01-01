package common;

import openfl.display.Sprite;

/**
 * common.LocalData —— LocalData.as（mcloader_v_53/scripts，预加载器与
 * Master2 同应用域共享，Master2 反编译里无此文件）逐句对应：41 个 public
 * static var 全量 + 私有 _parameters(:15)/instance(:21)/_useflag(:35) +
 * ctor 单例守卫 + getInstance + parameters get/set + set useflag 位解码
 * + SharedObject 持久化五件（setObject/getObject/flush/hasObject/
 * clearObject，issue #87 按原文充真身，过期默认 Date(2038,12,31)）。
 * issue #88/#93 各批静态位签名面由 issue #512 收口补齐（YD_FONT_COLOR/
 * CSS_A_HOVER/CSS_A_HOVER_AD/module 行内初值 + set useflag + instance
 * 回 private），行号对应 mcloader 反编译。
 */
@:keep
class LocalData {
	// LocalData.as:15
	private static var _parameters:Dynamic;

	// LocalData.as:23/53（cardMaterialConfig/animalConfig——Master2.
	// loadCardXML/loadAnimalXML 的 XML 配置地址（issue #93 消费），
	// 赋值源在 mcloader 启动链，static var 原文如此）
	public static var cardMaterialConfig:String;
	public static var animalConfig:String;

	// LocalData.as:25（updateView——Pasture.init 把场景滤镜刷新闭包
	// 挂进来（Pasture.as:177），消费方按宿主窗勾连调起；Function →
	// Dynamic，static var 原文如此）
	public static var updateView:Dynamic;

	// LocalData.as:27/29/45/55（FRequest 的 lastRequest 四件，
	// FRequest.as:56-59/:139-142）
	public static var lastRequestHandle:Dynamic;
	public static var lastRequestUrl:String;
	public static var lastRequestFn:Dynamic;
	public static var lastRequestValue:Dynamic;

	// LocalData.as:57
	public static var isMe:Bool;

	// LocalData.as:67
	public static var rollCollection:Sprite;

	// LocalData.as:85
	public static var mode:String = "";

	// LocalData.as:95
	public static var xymode:String = "";

	// LocalData.as:31（shengShanAnimal:Sprite——生产动画的“上山动物”引用位，
	// issue #88 FarmCommand.shengchanFn 经 `LocalData.shengShanAnimal as
	// Animal` 转型后调 waitingShengChan/mov）
	public static var shengShanAnimal:Sprite;

	// LocalData.as:41（reclaimType:int——窝/棚升级类型位，issue #88
	// ResearchModel.isOpenFirstUpdateTip 读）
	public static var reclaimType:Int;

	// LocalData.as:47（houseLevel:int——窝/棚当前等级位，issue #92
	// DiyScene.reclaimClick/denshedUpdate/confirmUpDataDen/returnFn 读写）
	public static var houseLevel:Int;

	// LocalData.as:33（onJSsetUrl:Function——quickshoot 拍照的 JS 上传地址
	// 回调位，issue #88 ToolCommand._getUploadUrlFromJS 赋值/回调）
	public static var onJSsetUrl:Dynamic;

	// LocalData.as:79/81（YD_SHEET/AD_SHEET——元宝/广告文本的 StyleSheet
	// 空表位，issue #89 ShopTinWindow.contentText 挂 YD_SHEET；表体在
	// mcloader 装配面填充（非本类职责），此声明保持原文空表初值）
	public static var YD_SHEET:openfl.text.StyleSheet = new openfl.text.StyleSheet();
	public static var AD_SHEET:openfl.text.StyleSheet = new openfl.text.StyleSheet();

	// LocalData.as:71（plands:Sprite——牧场场景根引用位，issue #88
	// DonateAnimalCommand.onDonateSuccess 经 `LocalData.plands as
	// Pasturelands` 转型取场景）
	public static var plands:Sprite;

	// LocalData.as:97（saveQuickShootUrl 初值 "cgi_upload_post"——拍照
	// 上传地址，issue #88 ToolCommand._SaveQuick 读）
	public static var saveQuickShootUrl:String = "cgi_upload_post";

	// LocalData.as:43（loginTxt——登录态拦截文案位，issue #88
	// MainCommand.runFn 读）
	public static var loginTxt:String;

	// LocalData.as:49/51（useExpressUser/expressUser——农场→牧场串门
	// 直达位，issue #88 MainCommand.runFn 消费后置 false）
	public static var useExpressUser:Bool;
	public static var expressUser:Dynamic;

	// LocalData.as:63（loginFlag——useflag 位串第 5 位解码的登录态，
	// issue #88 MainCommand.runFn 第一闸）
	public static var loginFlag:Bool;

	// LocalData.as:83（app_key 初值 "happyfarm"——财付通 FB 通道体键，
	// issue #88 MainCommand.buyTool 读）
	public static var app_key:String = "happyfarm";

	// LocalData.as:93（playingAnimation 初值 false——进场动画播放位，
	// issue #88 MainCommand.getCropStatusAllFn 复位）
	public static var playingAnimation:Bool = false;

	// LocalData.as:37/61（stealTxt/stealFlag——偷取开关与拦截文案位，
	// stealFlag 由 useflag 位串第 6 位解码（LocalData.as:137，装配面在
	// mcloader 片）；issue #91 ProductContainer.onClick 的 Cursor_Theft
	// 分支读）
	public static var stealTxt:String;
	public static var stealFlag:Bool;

	// LocalData.as:13/59/87/89（friendTxt/friendListFlag/limitedTimes/
	// getFriendListDelay——好友列表开关文案位与拉取节流两件，
	// friendListFlag 由 useflag 位串第 7/6 位解码（LocalData.as:131/135，
	// 装配面在 mcloader 片）；issue #93 FriendLayer.refurbish 节流闸与
	// PaginationFriend.shrinkage 拦窗文案读。limitedTimes 初值 3、
	// getFriendListDelay 初值 3000 是原文行内初值逐字）
	public static var friendTxt:String;
	public static var friendListFlag:Bool;
	public static var limitedTimes:Int = 3;
	public static var getFriendListDelay:Int = 3000;

	// —— issue #512 补齐的 10 个静态位（行号对应 mcloader 反编译
	// LocalData.as）。有行内初值的四个（YD_FONT_COLOR/CSS_A_HOVER/
	// CSS_A_HOVER_AD/module）按原文逐字落初值，其余无行内初值（原文如此）。

	// LocalData.as:11（textGlowFilter:Array——FarmWorld ctor :79 写
	// [new GlowFilter(16777215,1,3,3,7)]；Array → Array<Dynamic>）
	public static var textGlowFilter:Array<Dynamic>;

	// LocalData.as:17
	public static var showCdkeyEntry:Bool;

	// LocalData.as:19
	public static var commonUrl:String;

	// LocalData.as:39
	public static var ownerHeadUrl:String;

	// LocalData.as:65（farmlands:Sprite）
	public static var farmlands:Sprite;

	// LocalData.as:69（initTime:int——FarmWorld :78 写 getTimer()、:197 消耗）
	public static var initTime:Int;

	// LocalData.as:73（行内初值 3355443 = 0x333333，原文逐字）
	public static var YD_FONT_COLOR:Int = 3355443;

	// LocalData.as:75/77（两个 CSS 串行内初值，原文逐字——含串内转义
	// 引号与空格）
	public static var CSS_A_HOVER:String = "a:link {color: #333333;font-family:\"Arial Black\";} a:hover{text-decoration:underline; color:#FF6600;}";
	public static var CSS_A_HOVER_AD:String = "a:link {color:#FF0000;font-family:\"Arial Black\";} a:hover{text-decoration:underline;color:#FF0000;}";

	// LocalData.as:91（行内初值 ""，原文逐字）
	public static var module:String = "";

	// LocalData.as:35（useflag 的私有备份位）
	private static var _useflag:String;

	// LocalData.as:126-139（set useflag——AS3 write-only setter，Haxe
	// write-only 静态属性等价（never 读 + set 写，src/mc/control/Version.hx
	// 的 (get, never) 镜像先例）；flashvar 拷贝循环经同名键写进这里——
	// mode=="qzone" 或 xymode=="" 时 friendListFlag 解码第 7 位（0 基）、
	// 否则第 6 位；stealFlag 恒第 5 位、loginFlag 恒第 4 位。issue #512 按
	// 原文充真身；substr 越界回 "" 与 AS3 同（越界位判 false 由它保证））
	public static var useflag(never, set):String;

	private static function set_useflag(param1:String):String {
		_useflag = param1;
		if (mode == "qzone" || xymode == "") {
			friendListFlag = _useflag.substr(7, 1) == "1" ? true : false;
		} else {
			friendListFlag = _useflag.substr(6, 1) == "1" ? true : false;
		}
		stealFlag = _useflag.substr(5, 1) == "1" ? true : false;
		loginFlag = _useflag.substr(4, 1) == "1" ? true : false;
		return param1;
	}

	// LocalData.as:121-124/141-143（parameters 读写——直通存取，
	// _parameters 私有备份位 :15；加工不在本属性——:129 的位解码在
	// set useflag）
	public static var parameters(get, set):Dynamic;

	private static function get_parameters():Dynamic {
		return _parameters;
	}

	private static function set_parameters(param1:Dynamic):Dynamic {
		_parameters = param1;
		return param1;
	}

	// LocalData.as:100-110（ctor：instance 未建时记 localDataName——原文
	// 签名带 param1，stub 期零参；issue #87 为 setObject 充真身需要
	// localDataName，恢复原文双件。PORT-NOTE：单例守卫在「instance 已建」
	// 时抛——原文 `if(instance == null) { … return; } throw` 形态照抄）
	private var localDataName:String;

	public function new(param1:String = "FarmWorld") {
		if (LocalData.instance == null) {
			this.localDataName = param1;
			return;
		}
		throw new openfl.errors.Error("实例化单例类出错-LocalData");
	}

	// LocalData.as:21（instance——原文 private static；issue #87 落成时
	// 误置 public，issue #512 对齐回原文（全仓零外部消费，rg 复核））
	private static var instance:LocalData;

	// LocalData.as:112-119
	public static function getInstance(param1:String = "FarmWorld"):LocalData {
		if (instance == null) {
			instance = new LocalData(param1);
		}
		return instance;
	}

	// LocalData.as:146-168（issue #87 充真身——RequestManager 的熔断持久化
	// 通道：测试的多调用闭包序列要求 setObject 不掷错才能完整执行，空掷
	// stub 会让首个 setObject 的异常吞掉同闭包后续调用。PORT-NOTE：
	// `new Date(2038,12,31)` 月份 12 溢出进位 2039 年 1 月——AS3/Haxe
	// Date ctor 同规格化语义，照抄；`.time` → getTime() 毫秒。
	// `so.data[param1]` 动态键读写 → Reflect 通道；param4 false 时
	// `return param4` 即返 false——原文如此（写入已生效、仅 flush 门控））
	public function setObject(param1:String, param2:Dynamic, param3:Float = 0, param4:Bool = false):Bool {
		var _loc6_:Bool = false;
		var _loc5_:openfl.net.SharedObject = openfl.net.SharedObject.getLocal(this.localDataName);
		if (param3 == 0) {
			param3 = new Date(2038, 12, 31, 0, 0, 0).getTime();
		}
		Reflect.setField(_loc5_.data, param1, {
			"value": param2,
			"time": param3
		});
		if (param4) {
			_loc6_ = this.flush(_loc5_);
			if (_loc6_ == false) {
				Reflect.deleteField(_loc5_.data, param1);
			}
			return _loc6_;
		}
		return param4;
	}

	// LocalData.as:170-192（flush：try 内返 true、catch 落穿返 false——
	// PENDING/FLUSHED 两分支只 trace，原文如此）
	private function flush(param1:openfl.net.SharedObject):Bool {
		var flushResult:String = null;
		var so:openfl.net.SharedObject = param1;
		try {
			flushResult = so.flush();
			if (flushResult == openfl.net.SharedObjectFlushStatus.PENDING) {
				trace("PENDING -- 数据超出限制");
			} else if (flushResult == openfl.net.SharedObjectFlushStatus.FLUSHED) {
				trace("FlUSHED -- 成功写入");
			}
			return true;
		} catch (e:Dynamic) {
			trace("ERROR -- 写入失败");
		}
		return false;
	}

	// LocalData.as:194-229（time==0 → 当前毫秒；存储 time 是过期界——
	// dif = 存储 time - time >= 0 未过期才取值；无 time 键的老数据直通。
	// 整个方法体在 try/catch 内——原文如此）
	public function getObject(param1:String, param2:Float = 0):Dynamic {
		var returnValue:Dynamic = null;
		var so:openfl.net.SharedObject = null;
		var dif:Float = Math.NaN;
		var name:String = param1;
		var time:Float = param2;
		try {
			so = openfl.net.SharedObject.getLocal(this.localDataName);
			if (time == 0) {
				time = Date.now().getTime();
			}
			var _entry:Dynamic = Reflect.field(so.data, name);
			if (shim.As3.truthy(_entry)) {
				if (shim.As3.hasProp(_entry, "time")) {
					dif = shim.As3.floatOf(Reflect.field(_entry, "time")) - time;
					if (dif >= 0) {
						returnValue = Reflect.field(_entry, "value");
					}
				} else {
					returnValue = _entry;
				}
			}
		} catch (e:Dynamic) {
			trace(e);
		}
		return returnValue;
	}

	// LocalData.as:231-246（hasObject——过期界判定同 getObject：
	// 存储 time - 当前毫秒 > 0 才算在效。issue #88 编译面需要——
	// mcloader 原文逐句充真身。`new Date().time` → Date.now().getTime()）
	public function hasObject(param1:String):Bool {
		var _loc3_:Bool = false;
		var _loc5_:Int = 0;
		var _loc2_:openfl.net.SharedObject = openfl.net.SharedObject.getLocal(this.localDataName);
		var _loc4_:Float = Date.now().getTime();
		if (shim.As3.hasProp(_loc2_.data, param1)) {
			_loc5_ = shim.As3.intOf(shim.As3.floatOf(Reflect.field(Reflect.field(_loc2_.data, param1), "time")) - _loc4_);
			if (_loc5_ > 0) {
				_loc3_ = true;
			}
		}
		return _loc3_;
	}

	// LocalData.as:248-252（clearObject——`delete so.data[param1]` →
	// Reflect.deleteField。issue #88 MainCommand.setUserFarm 首进清缓存）
	public function clearObject(param1:String):Void {
		var _loc2_:openfl.net.SharedObject = openfl.net.SharedObject.getLocal(this.localDataName);
		Reflect.deleteField(_loc2_.data, param1);
	}
}
