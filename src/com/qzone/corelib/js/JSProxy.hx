package com.qzone.corelib.js;

import common.misc.QzoneJSAPI;
import openfl.errors.Error;

/**
 * com.qzone.corelib.js.JSProxy —— JSProxy.as（mcloader_v_53/scripts，
 * 预加载器与 Master2 同应用域共享，Master2 反编译里无此文件）逐句对应：
 * ExternalInterface 门面，全静态。issue #88/#93 为 mc 编译链补入 10 方法
 * 与 addCallBackProxy 字段（各带 PORT-NOTE(qq-outlet)），issue #512 按原文
 * 补齐其余 21 方法、通道名常量块、TIME_OFFSET/_serverTime/
 * DEFAULT_DEBUG_QQ(=NaN) 静态位与 addCallBack/getUserPortraitOnCampus 两个
 * 私有助手（Master2 侧 22 文件 import 的取值通道由此闭环）。
 *
 * PORT-NOTE(qq-outlet)：宿主集成出口统一走 shim.QQOutlets（available 恒
 * false——独立部署无宿主，spec/deviations.json no-qzone-jsapi，QzoneJSAPI
 * 同族决策），各方法的「宿主不可用分支」即终态行为，与原版在非 QZone 页面
 * 的兜底一致。
 *
 * PORT-NOTE(class-shape)：原文 `extends EventDispatcher` 是纯静态类的
 * 遗留父级（无实例事件面、全类无 this），照 CommonData 同款处理不落
 * extends（本仓对静态门面类的先例）。
 */
@:keep
class JSProxy {
	public function new() {}

	// JSProxy.as:269-276（getHead：ExternalInterface.call(GET_HEAD,uin,size)
	// 回 String，available=false 回 ""）。
	// PORT-NOTE(qq-outlet)：ExternalInterface 仅 html5 可用，main3 侧同款
	// JS 门面已落在 common.misc.QzoneJSAPI（含 available 判空路径），复用。
	public static function getHead(param1:String, param2:Int):String {
		return QzoneJSAPI.getHead(param1, param2);
	}

	// JSProxy.as:361-364（addGToken：ExternalInterface.call(
	// "SwfAppLib.method.attachDefParam",url) as String——宿主 JS 给 URL 加
	// g_tk 鉴权参）。issue #86 为 com.minutes.net.HTTPRequest 编译链补签名。
	// PORT-NOTE(qq-outlet)：宿主集成出口按统一决策落 shim.QQOutlets.call——
	// 独立部署无宿主返 null，HTTPRequest 的 `tk != null && tk != ""` 判空
	// 支原样落空、URL 不加参（与原版在非 QZone 页面的兜底一致）。
	public static function addGToken(param1:String):String {
		var _loc1_:Dynamic = shim.QQOutlets.call("SwfAppLib.method.attachDefParam", param1);
		return Std.isOfType(_loc1_, String) ? cast(_loc1_, String) : null;
	}

	// JSProxy.as:93-99（openWindow：available 时 ExternalInterface.call(
	// "window.open",url)——无返回值通道）。issue #87 为 mc.view.common.
	// AlertWindow.onLinkClicked 的 wildInfo 链接分支编译链补签名。
	// PORT-NOTE(qq-outlet)：同 addGToken 决策族——QQOutlets.available
	// 恒 false（独立部署无宿主），调用原样落空，与原版在非 QZone
	// 页面的兜底一致。
	public static function openWindow(param1:String):Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call("window.open", param1);
		}
	}

	// JSProxy.as:127-136 + :42（getUpUrl：available 时 addCallBack(
	// "setUploadUrl",param1) 注册回传、再 ExternalInterface.call(
	// "SwfAppLib.method.getUploadUrl") 取相册上传地址；不可用回 undefined）。
	// issue #88 为 mc.control.ToolCommand._getUploadUrlFromJS 编译链补签名。
	// PORT-NOTE(qq-outlet)：同族——available 恒 false，回 null（= undefined），
	// 调用方 `!== 0` 判真走快速拍照的取址失败路径，与原版在非 QZone 页面
	// 的兜底一致（拍照上传本就依赖宿主页）。
	public static function getUpUrl(param1:Dynamic):Dynamic {
		var _loc2_:Dynamic = null;
		if (shim.QQOutlets.available) {
			shim.QQOutlets.addCallback("setUploadUrl", param1);
			_loc2_ = shim.QQOutlets.call("SwfAppLib.method.getUploadUrl");
		}
		return _loc2_;
	}

	// JSProxy.as:71-78 + :16（showLoginWindow：available 时
	// ExternalInterface.call(SHOW_LOGIN_WINDOW="SwfAppLib.method.
	// showLoginBox") 唤起宿主登录框，不可用回 false）。issue #93 为
	// module.Master2.sessionTimeout 编译链补签名（后续模块依赖）。
	// PORT-NOTE(qq-outlet)：同族——QQOutlets.available 恒 false（独立部署
	// 无宿主），恒回 false，sessionTimeout 恒走 AlertWindow 支，与原版在
	// 非 QZone 页面的兜底一致。
	public static function showLoginWindow():Bool {
		if (shim.QQOutlets.available) {
			return shim.QQOutlets.call("SwfAppLib.method.showLoginBox") == true;
		}
		return false;
	}

	// JSProxy.as:326-333 + :40（showDNA：available 时先 addCallBack(
	// "forDNA",param2) 注册 DNA 浮层的 JS 回调，再 ExternalInterface.call(
	// "SwfAppLib.pay.showDna",url) 拉起 Q 币/Q 点支付二次确认浮层）。issue
	// #88 为 mc.control.DiyItemCommand.buyDiyFn code==100 分支编译链补签名。
	// PORT-NOTE(qq-outlet)：同 openWindow 决策族——QQOutlets.available
	// 恒 false（独立部署无宿主），注册与拉起均原样落空，code==100 早返、
	// forDNA 无回环（与原版在非 QZone 页面的兜底一致）。
	public static function showDNA(param1:String, param2:Dynamic):Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.addCallback("forDNA", param2);
			shim.QQOutlets.call("SwfAppLib.pay.showDna", param1);
		}
	}

	// JSProxy.as:195-201（toApp：available 时 ExternalInterface.call(
	// TO_APP="SwfAppLib.method.toApp",appid,param)——宿主内应用跳转）。issue
	// #88 为 mc.control.MainCommand.enterMill/openVipToMcFn/setExpressUser
	// 编译链补签名。PORT-NOTE(qq-outlet)：同 openWindow 决策族——
	// QQOutlets.available 恒 false（独立部署无宿主），调用原样落空，与
	// 原版在非 QZone 页面的兜底一致。
	public static function toApp(param1:Int, param2:String = ""):Void {
		// PORT-NOTE: issue #516——353（农场）分流进同进程回程切换（原版是 QQ
		// 空间页面跳转，available 恒 false 下原版通道必死；358 在牧场内是
		// openVipToMcFn 的重复进牧场，模型按已在牧场忽略、不分流；其余编号
		// 照旧走原通道）。分流必须在 available 闸之前——闸恒 false
		if (param1 == shim.PastureSwitch.APP_ID_FARM) {
			shim.PastureSwitch.returnToFarm(param2);
			return;
		}
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call("SwfAppLib.method.toApp", param1, param2);
		}
	}

	// JSProxy.as:335-342（getNickname：available 时 ExternalInterface.call(
	// GET_NICKNAME) 回宿主昵称，不可用回 ""）。issue #88 为 mc.control.
	// MainCommand.setHostUser 的 qzone 昵称回退支编译链补签名。
	// PORT-NOTE(qq-outlet)：同族——available 恒 false 回 ""，宿主昵称为空，
	// 与原版在非 QZone 页面的兜底一致。
	public static function getNickname():String {
		if (shim.QQOutlets.available) {
			var _loc1_:Dynamic = shim.QQOutlets.call("fusion2.util.getNickname");
			return Std.isOfType(_loc1_, String) ? cast(_loc1_, String) : null;
		}
		return "";
	}

	// JSProxy.as:8-9/:139-146（addCallBackProxy 是宿主注入的**绑定通道字段**
	// （原版声明 static var Function，宿主在 loaderInfo 阶段注入），
	// addCallBack(param1,param2) 内判 `addCallBackProxy is Function` 转发之；
	// 未注入时 addCallBack 抛 "请先绑定addCallBackProxy方法。"。issue #88 为
	// mc.control.MainCommand 的 JSProxy.addCallBackProxy("onSuccess",…) 系
	// 调用点编译链补字段。PORT-NOTE(qq-outlet)：独立部署无宿主注入，字段恒
	// null——MainCommand 侧判空跳过注册（宿主回调通道本就不存在），调用点
	// 行为与原版未注入时一致（原版未注入照走赋值但宿主侧空转））
	public static var addCallBackProxy:Dynamic;

	// JSProxy.as:110-117（getHeadList：available 时 addCallBack(
	// "setHeadList",param3) 注册、ExternalInterface.call(GET_HEADLIST,
	// param1,param2) 批量取头像）。issue #88 为 mc.control.MainCommand.
	// updateHeadList/pageHandler 编译链补签名。PORT-NOTE(qq-outlet)：同
	// toApp 决策族——available 恒 false，注册与调用原样落空，好友头像
	// 列表为空回退（与原版在非 QZone 页面的兜底一致）。
	public static function getHeadList(param1:Array<Dynamic>, param2:Int, param3:Dynamic):Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.addCallback("setHeadList", param3);
			shim.QQOutlets.call("fusion2.util.getHeadList", param1, param2);
		}
	}

	// JSProxy.as:80-91 + :48（isAppInstall：available 时 addCallBack(
	// "setAppInstalled",param2) 注册、ExternalInterface.call(IS_APP_INSTALL
	// ="SwfAppLib.method.isAppInstalled",param1) 查宿主内应用安装态；
	// **不可用分支同步回调 param2(param1,false)**——原文 else 支逐字）。
	// issue #93 为 mc.view.main.head.HeadToolBar.callJS 编译链补签名
	// （后续模块依赖）。PORT-NOTE(qq-outlet)：同族——QQOutlets.available
	// 恒 false（独立部署无宿主），恒走 else 支同步回调 (appid,false)，
	// refreshRestaurantIcon 的已安装支因此恒不生效，与原版在非 QZone
	// 页面的兜底一致。param2 是 AS3 Function → Dynamic 通道。
	public static function isAppInstall(param1:Int, param2:Dynamic):Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.addCallback("setAppInstalled", param2);
			shim.QQOutlets.call("SwfAppLib.method.isAppInstalled", param1);
		} else {
			var fn:Dynamic = param2;
			fn(param1, false);
		}
	}

	// —— JSProxy.as:14-60（通道名常量块 + SIZE_*/APP_ID——原私有
	// static const 字面量 → static final；GET_SERVER_TIME/
	// SHOW_YELLOW_PACKAGE 本类无引用点（原文如此，照译保面））。issue #512
	// 补齐，新方法按原文引用常量名（在位 10 方法的内联字面量形态不动）
	private static final GET_NICKNAME:String = "SwfAppLib.method.getNickName";
	private static final SHOW_LOGIN_WINDOW:String = "SwfAppLib.method.showLoginBox";
	private static final GET_COOKIES_METHOD:String = "SwfAppLib.method.getCookie";
	private static final SET_COOKIES_METHOD:String = "SwfAppLib.method.setCookie";
	private static final CHECKLOGIN_METHOD:String = "SwfAppLib.method.getLoginUin";
	private static final GET_SERVER_TIME:String = "SwfAppLib.method.getServerTime";
	private static final APP_INVITE:String = "SwfAppLib.method.inviteFriend";
	private static final GET_SEX:String = "SwfAppLib.method.getSex";
	private static final GET_PARAMETER:String = "getParameter";
	private static final GET_HASH:String = "SwfAppLib.method.getHash";
	private static final SWITCH_TO_FARM:String = "switchToFarm";
	private static final GET_HEAD:String = "SwfAppLib.method.getHead";
	private static final GET_HEADLIST:String = "SwfAppLib.method.getHeadList";
	private static final SHOW_DNA:String = "SwfAppLib.pay.showDna";
	private static final GET_UPURL:String = "SwfAppLib.method.getUploadUrl";
	private static final TO_APP:String = "C.util.toApp";
	private static final GET_APP_PARAMS:String = "C.util.getAppParams";
	private static final IS_APP_INSTALL:String = "SwfAppLib.method.isAppInstalled";
	private static final SELECT_FRIENDS:String = "SwfAppLib.method.selectFriend";
	private static final SHOW_YELLOW_PACKAGE:String = "C.canvas.showYellowPackage";
	private static final SIZE_30:Int = 30;
	private static final SIZE_50:Int = 50;
	private static final SIZE_100:Int = 100;
	private static final APP_ID:Int = 372;

	// JSProxy.as:62/64（TIME_OFFSET/_serverTime 静态位）
	private static var TIME_OFFSET:Float = 0;
	private static var _serverTime:Float = 0;

	// JSProxy.as:10（DEFAULT_DEBUG_QQ:Number 声明未初始化——AS3 Number
	// 未初始化是 NaN；Haxe Float 静态缺省 0.0，显式 Math.NaN 保 ToNumber
	// 语义：checkLogin 的 `int(0)||int(NaN)` 兜底两路同归 0，但 NaN 是
	// 原文的真值形态）
	private static var DEFAULT_DEBUG_QQ:Float = Math.NaN;

	// —— issue #512 按 mcloader 原文补齐的缺方法（行号锚注见各方法；
	// 出口统一决策沿用已在位 10 方法的 QQOutlets 族——宿主不可用分支行为
	// 即终态行为）。

	// JSProxy.as:101-108（get isQzone——宿主 eval "SwfAppLib.platform.
	// isQzone"，`as Boolean` → 非 boolean 落 false）
	public static var isQzone(get, never):Bool;

	private static function get_isQzone():Bool {
		if (shim.QQOutlets.available) {
			return shim.QQOutlets.call("eval", "SwfAppLib.platform.isQzone") == true;
		}
		return false;
	}

	// JSProxy.as:119-125（inviteFriend——APP_INVITE 通道、APP_ID=372、
	// 520×520 窗、"邀请好友开通QQ餐厅"）
	public static function inviteFriend():Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call(APP_INVITE, APP_ID, 520, 520, "邀请好友开通QQ餐厅");
		}
	}

	// JSProxy.as:138-146（addCallBack 私有助手——addCallBackProxy is
	// Function 转发、未绑掷 "请先绑定addCallBackProxy方法。"；`is Function`
	// → Reflect.isFunction（AddButtonWindow 同款）。selectFriend 消费；
	// 在位 4 方法走 QQOutlets.addCallback 等价通道（#88/#93 决策族））
	private static function addCallBack(param1:String, param2:Dynamic):Void {
		if (Reflect.isFunction(addCallBackProxy)) {
			var fn:Dynamic = addCallBackProxy;
			fn(param1, param2);
			return;
		}
		throw new Error("请先绑定addCallBackProxy方法。");
	}

	// JSProxy.as:148-154（flashInit——通道名原文无常量，内联字面量）
	public static function flashInit():Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call("SwfAppLib.method.flashInit");
		}
	}

	// JSProxy.as:156-159（getSevTime——墙钟秒 + TIME_OFFSET；测试面
	// 排除（JSProxyTest 类头），原文照译）
	public static function getSevTime():Float {
		return Math.floor(Date.now().getTime() / 1000 + TIME_OFFSET);
	}

	// JSProxy.as:161-167
	public static function switchToFarm():Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call(SWITCH_TO_FARM);
		}
	}

	// JSProxy.as:169-184（getSex——宿主不可用直返 1；`as int` → 非 int
	// 归 0。PORT-NOTE: ExternalInterface.marshallExceptions（JS 异常
	// 透传开关）是 Flash Player 特性，QQOutlets 无宿主通道无对应物——
	// 丢弃，且本段在 available=false 下不可达）
	public static function getSex():Int {
		if (!shim.QQOutlets.available) {
			return 1;
		}
		try {
			var _loc1_:Dynamic = shim.QQOutlets.call(GET_SEX);
			return Std.isOfType(_loc1_, Int) ? cast(_loc1_, Int) : 0;
		} catch (e:openfl.errors.Error) {
			return 0;
		}
	}

	// JSProxy.as:186-193（setSevTime——`!TIME_OFFSET` 的 AS3 真值：
	// 0/NaN 皆假经 truthy；`param1 - getTime()/1000` 的除法先于减法，
	// 运算优先级原文如此）
	public static function setSevTime(param1:Float):Void {
		_serverTime = param1;
		if (!shim.As3.truthy(TIME_OFFSET)) {
			TIME_OFFSET = Math.floor(param1 - Date.now().getTime() / 1000);
		}
	}

	// JSProxy.as:203-206（getLoginUin——checkLogin().toString()）
	public static function getLoginUin():String {
		return Std.string(checkLogin());
	}

	// JSProxy.as:208-220（checkLogin——available=false 时 _loc1_ 保持
	// 初值 0：`return int(_loc1_) || int(DEFAULT_DEBUG_QQ)`，0||NaN 的
	// AS3 || 取右操作数 → int(NaN)==0 → 0）
	public static function checkLogin():Int {
		var _loc1_:Dynamic = 0;
		if (shim.QQOutlets.available) {
			_loc1_ = shim.As3.intOf(shim.QQOutlets.call(CHECKLOGIN_METHOD));
			if (shim.As3.truthy(_loc1_)) {
				return _loc1_;
			}
		}
		return shim.As3.intOf(shim.As3.or(_loc1_, DEFAULT_DEBUG_QQ));
	}

	// JSProxy.as:222-229（getCookie——available=false 回 ""；宿主回值
	// 非串归 null（AS3 `*` → String 的返回强制））
	public static function getCookie(param1:String):String {
		if (shim.QQOutlets.available) {
			var _loc1_:Dynamic = shim.QQOutlets.call(GET_COOKIES_METHOD, param1);
			return Std.isOfType(_loc1_, String) ? cast(_loc1_, String) : null;
		}
		return "";
	}

	// JSProxy.as:231-238（getAppParams——同 getCookie 决策族）
	public static function getAppParams():String {
		if (shim.QQOutlets.available) {
			var _loc1_:Dynamic = shim.QQOutlets.call(GET_APP_PARAMS);
			return Std.isOfType(_loc1_, String) ? cast(_loc1_, String) : null;
		}
		return "";
	}

	// JSProxy.as:240-247（selectFriend——注册经 addCallBack 助手（原文
	// 形态）+ SELECT_FRIENDS 通道）
	public static function selectFriend(param1:Dynamic):Void {
		if (shim.QQOutlets.available) {
			addCallBack("friendSelected", param1);
			shim.QQOutlets.call(SELECT_FRIENDS);
		}
	}

	// JSProxy.as:249-267（getUserPortraitUrl——数字 uin 分片支 + campus 支
	// 纯拼接。`!isNaN(Number(param1))` → As3.isNaN 的 Number 强转语义
	//（Number("")==0 非 NaN，空串走首支是原文行为）；`parseInt(param1,10)`
	// → As3.parseInt（radix 未定型：唯一分歧面是 "0x.." 形串按 16 进制
	// 而非 AS3 显式 radix 10 的 0——数字 uin 串（部署唯一形态）两者同值）。
	// 返回串无协议头是原文死代码形态（ABC 复核，见 JSProxyTest 类头））
	public static function getUserPortraitUrl(param1:String, param2:Int = 30):String {
		var _loc3_:Int = 0;
		var _loc4_:String = null;
		if (!shim.As3.isNaN(param1) && param1 != getLoginUin() || param1 == getLoginUin() && isQzone) {
			_loc3_ = shim.As3.intOf(shim.As3.parseInt(param1) % 4 + 1);
			return "" + _loc3_ + ".store.qq.com/qzone/" + param1 + "/" + param1 + "/" + param2;
		}
		if (param1 == getLoginUin()) {
			if (shim.QQOutlets.available) {
				return getUserPortraitOnCampus(shim.QQOutlets.call(GET_HASH), param2);
			}
			return "";
		}
		return getUserPortraitOnCampus(param1, param2);
	}

	// JSProxy.as:278-282（isFull——无 available 守卫原文直调两遍（trace 一
	// 遍、Boolean 一遍）；Boolean(null)==false）
	public static function isFull():Bool {
		trace(shim.QQOutlets.call("C.isFull"));
		return shim.As3.truthy(shim.QQOutlets.call("C.isFull"));
	}

	// JSProxy.as:284-310（getUserPortraitOnCampus 私有助手——`if(param1)`
	// 空串/假值回 ""；switch 档位 30/50→2、100/default→0（_loc3_ 的
	// charCodeAt%10 计算后不用是原文死代码，照译）；`""+param1+_loc4_`）
	private static function getUserPortraitOnCampus(param1:String, param2:Int = 30):String {
		var _loc3_:Int = 0;
		var _loc4_:Int = 0;
		var _loc5_:String = null;
		if (shim.As3.truthy(param1)) {
			_loc3_ = shim.As3.intOf(param1.charCodeAt(0) % 10);
			_loc4_ = 0;
			switch (param2) {
				case SIZE_30:
					_loc4_ = 2;
				case SIZE_50:
					_loc4_ = 2;
				case SIZE_100:
					_loc4_ = 0;
				default:
					_loc4_ = 0;
			}
			return "" + param1 + _loc4_;
		}
		return "";
	}

	// JSProxy.as:312-315（getSKey——getCookie("skey") 转发）
	public static function getSKey():String {
		return getCookie("skey");
	}

	// JSProxy.as:317-324（getOnLineTime——宿主回值经 int 强制：null 归 0
	//（AS3 ToInt32(null)==0）经 As3.intOf 同语义）
	public static function getOnLineTime():Int {
		if (shim.QQOutlets.available) {
			return shim.As3.intOf(shim.QQOutlets.call("SwfAppLib.method.getAppDuration"));
		}
		return 0;
	}

	// JSProxy.as:344-350（setCookie——param3/4/5 声明不消费，原文如此）
	public static function setCookie(param1:String, param2:String, param3:String, param4:String, param5:Int):Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call(SET_COOKIES_METHOD, param1, param2);
		}
	}

	// JSProxy.as:352-359（getParameter——同 getCookie 决策族）
	public static function getParameter(param1:String):String {
		if (shim.QQOutlets.available) {
			var _loc1_:Dynamic = shim.QQOutlets.call(GET_PARAMETER, param1);
			return Std.isOfType(_loc1_, String) ? cast(_loc1_, String) : null;
		}
		return "";
	}

	// JSProxy.as:366-372（goBack——通道名原文无常量，内联字面量）
	public static function goBack():Void {
		if (shim.QQOutlets.available) {
			shim.QQOutlets.call("C.util.goBack");
		}
	}

	// JSProxy.as:374-381（getParams——available=false 落穿返 **null**：与
	// 其他取值型的 "" 不对称，原文如此；通道名此处内联字面量（原文非
	// GET_APP_PARAMS 常量引用））
	public static function getParams():String {
		if (shim.QQOutlets.available) {
			var _loc1_:Dynamic = shim.QQOutlets.call("C.util.getAppParams");
			return Std.isOfType(_loc1_, String) ? cast(_loc1_, String) : null;
		}
		return null;
	}
}
