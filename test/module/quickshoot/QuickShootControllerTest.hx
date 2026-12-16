package module.quickshoot;

import common.Consts;
import common.misc.Cookies;
import framework.base.BaseLayer;
import interfaces.IModule;
import module.FarmApplication;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.TimerEvent;
import openfl.net.URLLoader;
import openfl.net.URLRequestMethod;
import utest.Assert;

/**
 * QuickShootController 纯逻辑（issue #246 write-tests，对 stub 失败——ctor
 * 声明形状条除外）。出处：legacy/decompiled/quickshoot_v_0/scripts/module/
 * quickshoot/QuickShootController.as（行号按 FFDec 导出文件）+
 * QuickShootWindow.as 的状态常量。
 *
 * 窗口替身：eval 上匿名结构不能 impersonate 类实例（cast/untyped 双路
 * 死——write-tests 探针实证），用类内 FakeWin extends QuickShootWindow
 * 覆写 getter/setStatus/setTxtInfo 记录调用，Type.createEmptyInstance
 * 跳过 ctor（真身 ctor 装配显示件、stub ctor 直接 throw，皆不可用）。
 * 同款 FakeApp/FakeModule 供给 _counter>=5 报警链的 this.app。
 *
 * postScreen 的 JPEG 编码是真成本（800x600 探针实测约 4.6s、1000x768
 * 约 7.6s——熵编码逐 MCU DCT 无可省），分辨率两态各跑一次共 ~12s。
 * 请求参数经 _saveUld.__httpRequest（openfl URLLoader.hx __prepareRequest
 * 把 url/method/data/contentType 拷进 lime HTTPRequest）反射读回——eval
 * 的 load() 同步返回不出网，utest 的 Sys.exit 兜底进程悬挂（探针实证）。
 *
 * spec note 4/5 死链钉板：quick_shoot_url 部署包缺失（Settings 取 ""）+
 * QzoneJSAPI.getUpUrl 在 QQOutlets.available=false 下恒 null（
 * QzoneJSAPI.hx:115-121）而 :137 的严格不等 null !== 0 为 true——confirm
 * 后上传链独立部署下必落 ERROR，postScreen 只有经 onSetUrlByJS 的 JS
 * 回注才有非空 url（spec/modules/quickshoot-ui.json note 4/5）。
 *
 * unverified（不在单测，见收尾 JSON）：SUCCESS 分支的 winCtrl.close 显示
 * 链（:120-126——farmView 替身不可达，显示门面归 web-smoke）；initQuickShoot
 * 的监听装配（:143-152）；initialze 的 CameraShoot cookie 日期串跨日复位
 * （:251-279——读真实日期）；hookJS 的 Timer 回注（:236-244）；onZoom/
 * onQuickShootClick 的显示树接线（:76-102）；buildPreview 的位图合成
 * （:281-330——draw 在 eval 空转无观测面）；onSaveQuickShootErrorHandler
 * 在 _window 为空时仅置 _saveUld=null（:67-74 缺观测差异）；CameraShoot
 * cookie 的日期串精确格式（AS3 Date.toDateString 无 Haxe 直译，implement
 * 需在 shim 落等价物——只钉下划线分隔与计数尾）。
 */
@:access(module.quickshoot.QuickShootController)
@:access(framework.base.Controller)
class QuickShootControllerTest {
	public function new() {}

	public function setup() {
		Cookies.intialize("quickshoot_test");
		Cookies.clear();
	}

	public function teardown() {
		Cookies.clear();
	}

	// 窗口替身：覆写全部测试面成员，记录调用序列
	function fakeWin(status:Int, small:Bool, name:String, desc:String):FakeWin {
		var w = Type.createEmptyInstance(FakeWin);
		w.currentStatus = status;
		w.fSmall = small;
		w.fPicName = name;
		w.fPicDesc = desc;
		w.calls = [];
		return w;
	}

	// 供 postScreen 的 preview（DisplayObject 非空即可——draw 在 eval 空转）
	function fakeWinWithPreview(status:Int, small:Bool, name:String, desc:String):FakeWin {
		var w = fakeWin(status, small, name, desc);
		w.fPreview = new Sprite();
		return w;
	}

	// :55-65 ctor（原文全文随 stub 先行，本条对 stub 即绿——声明形状）：
	// bigmode cookie "1" → true、其他/缺失/null → false（Cookies.Get 在
	// Cookie 未初始化时返 null 经 != "1" 同归 false）
	public function test_ctor_bigmode_cookie_table() {
		var cases:Array<{v:String, big:Bool, why:String}> = [
			{v: "1", big: true, why: "bigmode=1 大屏"},
			{v: "0", big: false, why: "bigmode=0"},
			{v: null, big: false, why: "键缺失"}
		];
		for (c in cases) {
			Cookies.clear();
			if (c.v != null) {
				Cookies.Set("bigmode", c.v);
			}
			var ctrl = new QuickShootController();
			Assert.equals(c.big, ctrl._bigMode, c.why);
			Assert.equals(0, ctrl._counter); // :64
			Assert.equals("", ctrl._saveQuickShootUrl); // :58
		}
	}

	// :104-141 confirmQuickShoot(false)：UPLOADING 中取消 → _saveUld.close()
	// + 双 null（:110-114）、_window 与三显示件置 null（:116-117）；非
	// UPLOADING 取消只清场不 close（:108 状态门）
	public function test_confirmQuickShoot_false_cleanup_uploading_vs_idle() {
		// UPLOADING 行：_saveUld 被 close 并置 null
		var ctrl = new QuickShootController();
		ctrl._window = fakeWin(QuickShootWindow.UPLOADING, true, "", "");
		ctrl._saveUld = new URLLoader(); // 未 load 的 loader，close() 不抛（流未开）
		ctrl.confirmQuickShoot(false);
		Assert.equals(null, ctrl._saveUld); // :113
		Assert.equals(null, ctrl._window); // :116
		Assert.equals(null, ctrl._farm);
		Assert.equals(null, ctrl._headBar);
		Assert.equals(null, ctrl._leftInfo); // :117 三连 null
		// 非 UPLOADING 行：_saveUld 不进 close 段——但 :116 清场照走
		var ctrl2 = new QuickShootController();
		ctrl2._window = fakeWin(QuickShootWindow.ERROR, true, "", "");
		ctrl2._saveUld = new URLLoader();
		ctrl2.confirmQuickShoot(false);
		Assert.equals(null, ctrl2._window);
		// _saveUld 不置 null（:110-114 整段在 UPLOADING 门内）
		Assert.isTrue(ctrl2._saveUld != null);
	}

	// :127-134 计数门：_counter < 5 走上传发起（:135 setStatus(UPLOADING)
	// 后 getUpUrl 恒 null → null !== 0 严格不等 true → :139 error 链 →
	// setStatus(ERROR)，note 4/5 死链钉板）；_counter >= 5 走报警（:129-133
	// openWindowByName ALERT 携带固定文案与 type）且不碰窗口状态
	public function test_confirmQuickShoot_counter_gate_table() {
		var cases:Array<{counter:Int, alert:Bool, statuses:Array<Int>, why:String}> = [
			{counter: 0, alert: false, statuses: [QuickShootWindow.UPLOADING, QuickShootWindow.ERROR], why: "首次拍照：UPLOADING 后死链落 ERROR"},
			{counter: 4, alert: false, statuses: [QuickShootWindow.UPLOADING, QuickShootWindow.ERROR], why: "第 5 次仍放行（>= 5 才拦）"},
			{counter: 5, alert: true, statuses: [], why: "第 6 次拦截：报警且不碰状态"}
		];
		for (c in cases) {
			var ctrl = new QuickShootController();
			var app = Type.createEmptyInstance(FakeApp);
			app.alerts = [];
			var mod = new FakeModule();
			mod.fApp = app;
			ctrl.m_module = mod;
			var win = fakeWin(QuickShootWindow.ERROR, true, "", "");
			ctrl._window = win;
			ctrl._counter = c.counter;
			ctrl.confirmQuickShoot(true);
			if (c.alert) {
				Assert.equals(1, app.alerts.length, c.why);
				var alert:Dynamic = app.alerts[0];
				Assert.equals(Consts.WINDOW_NAME_ALERT, alert.name); // :129
				Assert.equals(Consts.ALERT_TYPE_TIP, Reflect.field(alert.args, "type")); // :130
				Assert.equals("每天最多拥有5次拍照留念机会。", Reflect.field(alert.args, "text")); // :131
				Assert.equals(QuickShootWindow.ERROR, win.currentStatus, "报警不动窗口状态");
				Assert.equals(0, win.calls.length, c.why);
			} else {
				Assert.equals(0, app.alerts.length, c.why);
				Assert.equals(c.statuses.length, win.calls.length, c.why);
				for (i in 0...c.statuses.length) {
					Assert.equals("setStatus:" + c.statuses[i], win.calls[i], c.why);
				}
				Assert.equals(null, ctrl._saveUld, "error 链尾置 null（onSaveQuickShootErrorHandler :73）");
			}
		}
	}

	// :196-234 postScreen 小分辨率（800x600，:208-209 默认）：url 先写回
	// /refer=[a-zA-Z]*/ig 替换（:221——EReg "ig" 全局大小写不敏感、字母类
	// 零宽也匹配）再拼参数序列（:223），method POST（:224）+ contentType
	// application/octet-stream（:225）+ JPEG 数据是 JPGEncoder(80) 产物
	// （:226-227）。picName/picDesc 经 AS3 encodeURIComponent：保留字符集
	// A-Za-z0-9-_.!~*'()（!~*'() 原样）、其余 UTF-8 百分号三联大写
	// （AS3 语言参考 encodeURIComponent 条——StringTools.urlEncode 会额外
	// 转义 ~!*'()，非等价物，implement 需 shim 落 AS3 语义）
	public function test_postScreen_url_assembly_small_resolution() {
		var ctrl = new QuickShootController();
		ctrl._window = fakeWinWithPreview(QuickShootWindow.UPLOADING, true, "我的农场20250615", "a!~*'() b");
		ctrl._saveQuickShootUrl = "http://up.qq.com/cgi-bin/upload?xrefer=abc&REFER=&refer=qzz";
		ctrl.postScreen(new TimerEvent(TimerEvent.TIMER));
		// :221 写回（writeback 在拼装前，永久改 _saveQuickShootUrl）
		Assert.equals("http://up.qq.com/cgi-bin/upload?x1=1&1=1&1=1", ctrl._saveQuickShootUrl);
		Assert.isTrue(ctrl._saveUld != null, ":228 loader 装配");
		var req:Dynamic = Reflect.field(ctrl._saveUld, "__httpRequest");
		Assert.isTrue(req != null, "load 已发起（__prepareRequest 拷贝完成）");
		// :223 参数序列逐字：?needcompress=0&charset=utf-8&output_charset=utf-8&albumid=&picname=<enc>.jpg&desc=<enc>
		var expectUrl = "http://up.qq.com/cgi-bin/upload?x1=1&1=1&1=1"
			+ "?needcompress=0&charset=utf-8&output_charset=utf-8&albumid="
			+ "&picname=%E6%88%91%E7%9A%84%E5%86%9C%E5%9C%BA20250615.jpg"
			+ "&desc=a!~*'()%20b";
		Assert.equals(expectUrl, req.uri);
		Assert.equals(URLRequestMethod.POST, req.method); // :224
		Assert.equals("application/octet-stream", req.contentType); // :225
		// :215/:227 JPEG 数据：SOI FFD8 + SOF0 段内 800x600 大端尺寸
		var bytes:haxe.io.Bytes = req.data;
		Assert.isTrue(bytes != null);
		Assert.equals(0xFF, bytes.get(0));
		Assert.equals(0xD8, bytes.get(1));
		Assert.equals("ffc0001108" + StringTools.hex(600, 4).toLowerCase() + StringTools.hex(800, 4).toLowerCase(),
			hexSlice(bytesToHex(bytes), 154, 163), "小分辨率 800x600（:208-209 默认行）");
	}

	// :210-214 大分辨率行：smallResolution == false → 1000x768（矩阵
	// scale/1000/768 的分子，:216）
	public function test_postScreen_url_assembly_big_resolution() {
		var ctrl = new QuickShootController();
		ctrl._window = fakeWinWithPreview(QuickShootWindow.UPLOADING, false, "p", "d");
		ctrl._saveQuickShootUrl = "http://up.qq.com/cgi-bin/upload?refer=qzz";
		ctrl.postScreen(new TimerEvent(TimerEvent.TIMER));
		Assert.equals("http://up.qq.com/cgi-bin/upload?1=1", ctrl._saveQuickShootUrl);
		var req:Dynamic = Reflect.field(ctrl._saveUld, "__httpRequest");
		var bytes:haxe.io.Bytes = req.data;
		Assert.equals("ffc0001108" + StringTools.hex(768, 4).toLowerCase() + StringTools.hex(1000, 4).toLowerCase(),
			hexSlice(bytesToHex(bytes), 154, 163), "大分辨率 1000x768（:211-213）");
		Assert.equals(StringTools.urlEncode("p") + ".jpg", binmid(req.uri, "&picname=", "&desc="), "占位断言——完整 URL 序列在小分辨率行已钉");
	}

	// :198-201 url 空挡板：null/"" → error 链（setStatus(ERROR)）不发请求；
	// :203-206 preview null 静默返回（不 setStatus、不发请求）
	public function test_postScreen_empty_url_and_null_preview_guards() {
		// 空 url 行
		var ctrl = new QuickShootController();
		var win = fakeWinWithPreview(QuickShootWindow.UPLOADING, true, "p", "d");
		ctrl._window = win;
		ctrl._saveQuickShootUrl = "";
		ctrl.postScreen(new TimerEvent(TimerEvent.TIMER));
		Assert.equals("setStatus:" + QuickShootWindow.ERROR, win.calls[0], ":200 error 链");
		Assert.equals(null, ctrl._saveUld, ":73 error 链尾置 null——无请求");
		// preview null 行：静默
		var ctrl2 = new QuickShootController();
		var win2 = fakeWin(QuickShootWindow.UPLOADING, true, "p", "d");
		win2.fPreview = null;
		ctrl2._window = win2;
		ctrl2._saveQuickShootUrl = "http://up.qq.com/cgi-bin/upload?refer=qzz";
		ctrl2.postScreen(new TimerEvent(TimerEvent.TIMER));
		Assert.equals(0, win2.calls.length, ":204-206 静默返回不 setStatus");
		Assert.equals(null, ctrl2._saveUld);
		Assert.equals("http://up.qq.com/cgi-bin/upload?refer=qzz", ctrl2._saveQuickShootUrl, ":221 替换在 preview 门后不执行");
	}

	// :154-194 onSaveQuickShootCompleteHandler 应答表：errno 键存在即错误
	// （undefined 判式——errno 0 也走错误，原版缺陷照钉）；error 文案正则
	// /错误码.+/ 剥离（:171）；成功行 url 落 _serverPicUrl（:175）、_counter
	// 自增（:177）、Cookies CameraShoot 写 <日期>_<计数>（:178-179）；
	// JSON 字面 null → "未知错误"（:163-166——adobe decode 对非法 JSON 是
	// 抛错不是返 null，字面 null 是该分支唯一可达形）
	public function test_onSaveQuickShootCompleteHandler_response_table() {
		var cases:Array<{body:String, status:Int, txt:String, serverUrl:String, counter:Int, why:String}> = [
			{
				body: '{"url":"http://img.qq.com/pic/abc.jpg","ret":0}',
				status: QuickShootWindow.SUCCESS, txt: null, serverUrl: "http://img.qq.com/pic/abc.jpg", counter: 1,
				why: "成功行：无 errno 键"
			},
			{
				body: '{"errno":100002,"error":"上传失败，错误码100002"}',
				status: QuickShootWindow.ERROR, txt: "上传失败，", serverUrl: null, counter: 0,
				why: "errno 行：正则剥尾（:171）"
			},
			{
				body: '{"errno":0,"error":"ok错误码0"}',
				status: QuickShootWindow.ERROR, txt: "ok", serverUrl: null, counter: 0,
				why: "errno 0 也走错误（!= undefined 判式的原版缺陷，:168）"
			},
			{
				body: "null",
				status: QuickShootWindow.ERROR, txt: "未知错误", serverUrl: null, counter: 0,
				why: "decode 返 null（JSON 字面 null，:163-166）"
			}
		];
		for (c in cases) {
			// 应答事件：真 URLLoader 装 data 后 dispatchEvent——target 保留
			// （write-tests 探针实证），handler 读 param1.target.data（:162）
			var loader = new URLLoader();
			loader.data = c.body;
			var ev = new Event(Event.COMPLETE);
			loader.dispatchEvent(ev);
			var ctrl = new QuickShootController();
			var win = fakeWin(QuickShootWindow.UPLOADING, true, "", "");
			ctrl._window = win;
			ctrl._saveUld = loader;
			ctrl.onSaveQuickShootCompleteHandler(ev);
			Assert.equals(null, ctrl._saveUld, ":159 无条件置 null");
			Assert.equals("setStatus:" + c.status, win.calls[0], c.why);
			if (c.txt != null) {
				Assert.equals("setTxtInfo:" + c.txt, win.calls[1], c.why);
			} else {
				Assert.equals(1, win.calls.length, "成功行无 setTxtInfo");
			}
			Assert.equals(c.serverUrl, ctrl._serverPicUrl, c.why);
			Assert.equals(c.counter, ctrl._counter, c.why);
			if (c.counter == 1) {
				// :178-179 CameraShoot cookie：<toDateString>_<计数>——下划线
				// 分隔、计数尾钉死；日期格式为 implement 的 shim 语义（unverified）
				var cookie = Cookies.Get("CameraShoot");
				Assert.isTrue(cookie != null, ":179 写 cookie");
				var parts = cookie.split("_");
				Assert.equals(2, parts.length);
				Assert.equals("1", parts[1]);
				Assert.isTrue(parts[0].length > 0);
			}
		}
	}

	// :160 双门：param1 null 或 _window null → 仅 _saveUld 置 null，不触窗
	public function test_onSaveQuickShootCompleteHandler_guards() {
		var ctrl = new QuickShootController();
		ctrl._saveUld = new URLLoader();
		ctrl.onSaveQuickShootCompleteHandler(null); // :160 门
		Assert.equals(null, ctrl._saveUld); // :159 在门前行——无条件置 null
		var ctrl2 = new QuickShootController();
		ctrl2._window = null;
		ctrl2.onSaveQuickShootCompleteHandler(new Event(Event.COMPLETE));
		Assert.isTrue(true); // 不抛即过（_window null 整段跳过）
	}

	// :332-338 onSetUrlByJS：url 直写 _saveQuickShootUrl（:334——JS 回注是
	// 独立部署下唯一的非空 url 来源，spec note 4/5）；Timer(100) 触发
	// postScreen 的计时链不进单测（真机延时）
	public function test_onSetUrlByJS_writes_url_immediately() {
		var ctrl = new QuickShootController();
		ctrl.onSetUrlByJS("http://up.qq.com/cgi-bin/upload?refer=qzz");
		Assert.equals("http://up.qq.com/cgi-bin/upload?refer=qzz", ctrl._saveQuickShootUrl);
		// 防御：Timer 若真的点火，空 url 已不在（有值）但 _window null 会
		// 崩 :203——清回空串让 :198 门兜底
		ctrl._saveQuickShootUrl = "";
	}

	static function bytesToHex(bytes:haxe.io.Bytes):String {
		var buf = new StringBuf();
		for (i in 0...bytes.length) {
			buf.add(StringTools.hex(bytes.get(i), 2).toLowerCase());
		}
		return buf.toString();
	}

	static function hexSlice(hex:String, from:Int, to:Int):String {
		return hex.substr(from * 2, (to - from) * 2);
	}

	// 占位断言辅助：uri 中段切片（大分辨率行只钉尺寸，完整序列小分辨率行已钉）
	static function binmid(s:String, from:String, to:String):String {
		var i = s.indexOf(from);
		if (i == -1) {
			return "";
		}
		var j = s.indexOf(to, i);
		if (j == -1) {
			return s.substr(i + from.length);
		}
		return s.substring(i + from.length, j);
	}
}

// eval 匿名结构不能 impersonate 类实例——替身必须真子类（Type.createEmptyInstance
// 跳过 ctor，成员全覆写，显示装配不参与）
@:access(module.quickshoot.QuickShootWindow)
class FakeWin extends QuickShootWindow {
	public var calls:Array<String>;
	public var fSmall:Bool;
	public var fPicName:String;
	public var fPicDesc:String;
	public var fPreview:DisplayObject;

	public function new() {
		super(null);
	}

	override private function get_picName():String {
		return fPicName;
	}

	override private function get_picDesc():String {
		return fPicDesc;
	}

	override private function get_preview():DisplayObject {
		return fPreview;
	}

	override private function get_smallResolution():Bool {
		return fSmall;
	}

	override public function setStatus(param1:Int):Void {
		this.currentStatus = param1;
		calls.push("setStatus:" + param1);
	}

	override public function setTxtInfo(param1:String):Void {
		calls.push("setTxtInfo:" + param1);
	}

	override public function addBitmap(param1:DisplayObject):Void {
		calls.push("addBitmap");
	}
}

// openWindowByName 记录型 FarmApplication 替身（createEmptyInstance 跳过
// ctor——真 ctor 装配显示层）
class FakeApp extends FarmApplication {
	public var alerts:Array<{name:String, args:Dynamic}>;

	public function new() {
		super();
	}

	override public function openWindowByName(param1:String, param2:Dynamic):Void {
		alerts.push({name: param1, args: param2});
	}
}

// IModule 最小实现（接口四属性六方法全补——不用的成员 throw 不到即安全，
// 容器/装载面本测试不触）
class FakeModule implements IModule {
	public var container(get, never):BaseLayer;
	public var loaded(get, never):Bool;
	public var app(get, never):FarmApplication;
	public var name(get, never):String;

	public var fApp:FarmApplication;

	public function new() {}

	private function get_container():BaseLayer {
		return null;
	}

	private function get_loaded():Bool {
		return true;
	}

	private function get_app():FarmApplication {
		return fApp;
	}

	private function get_name():String {
		return "quickshoot";
	}

	public function onGameLoop(param1:Float):Void {}

	public function loadLater(param1:Array<Dynamic>, param2:BaseLayer):Void {}

	public function onNetRequestStopped():Void {}

	public function load(param1:BaseLayer):Void {}

	public function unload():Void {}
}
