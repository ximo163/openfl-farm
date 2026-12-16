package module.quickshoot;

import com.adobe.images.JPGEncoder;
import com.adobe.serialization.json.JSON;
import common.CommonData;
import common.Consts;
import common.Session;
import common.Settings;
import common.misc.Cookies;
import common.misc.QzoneJSAPI;
import common.misc.Utils;
import events.CommonEvent;
import framework.base.Controller;
import interfaces.IMsgCenter;
import module.FarmApplication;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.events.TimerEvent;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.net.URLRequestMethod;
import openfl.net.URLVariables;
import openfl.utils.Timer;
import report.EventRecorder;
import shim.As3;
import shim.QQOutlets;

/**
 * module.quickshoot.QuickShootController —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/module/quickshoot/
 * QuickShootController.as（342 行；行号注释指该文件），规格
 * spec/modules/quickshoot-ui.json（quickshoot 族类条目 + note 4/5/6 出口
 * 说明）。休眠交付：ModuleQuickShoot stub 不实例化本类（spec note 0——
 * main3 宿主模块反射 QuickShootController 与 HealthController 双控制器）。
 *
 * PORT-NOTE(出口，spec note 5/deviations no-qzone-jsapi 族)：
 * - :123 `ExternalInterface.call("window.open", url)` → QQOutlets.call
 *   （available=false 恒 no-op，宿主页不存在）；
 * - :136 QzoneJSAPI.getUpUrl 恒返 null、:241 CommonData.addCallBackProxy
 *   是 Dynamic 函数槽（预加载器接线，休眠期 null——真接线时调用形态不变）；
 * - :218-219 AS3 全局 encodeURIComponent → As3.encodeURIComponent（保留
 *   !~*'() 字符集，StringTools.urlEncode 非等价物）；
 * - :179/:269 AS3 Date.toDateString → As3.dateToDateString（写读同源）。
 *
 * PORT-NOTE(类型通道)：errno!=undefined 判式（:168——errno 键存在即错误、
 * 0 也走错误，原版缺陷）照译 Reflect.field != null；_loc2_.error/.url 的
 * Dynamic 键读落 Reflect.field；URLVariables 动态下标写落 Reflect.setField
 * （EventRecorder.hx 先例）；`as Boolean`/`as IMsgCenter`/`as DisplayObject`
 * 的 as 转型失败回 null 语义走 Std.isOfType 门；:137 的严格不等 `_loc2_ !== 0`
 * 在 AS3 是类型敏感比较——Haxe Dynamic != 同为非强转语义（false!="0" 等皆不
 * 等 0），直译保持。
 */
@:keep
class QuickShootController extends Controller {
	// QuickShootController.as:37
	private var _bigMode:Bool;

	// QuickShootController.as:39
	private var _serverPicUrl:String;

	// QuickShootController.as:41
	private var _window:QuickShootWindow;

	// QuickShootController.as:43
	private var _headBar:DisplayObject;

	// QuickShootController.as:45
	private var _farm:DisplayObject;

	// QuickShootController.as:47
	private var _saveQuickShootUrl:String;

	// QuickShootController.as:49
	private var _saveUld:URLLoader;

	// QuickShootController.as:51
	private var _leftInfo:DisplayObject;

	// QuickShootController.as:53
	private var _counter:Int;

	// QuickShootController.as:55-65
	public function new() {
		super(null);
		this._saveQuickShootUrl = "";
		this._bigMode = false;
		if (Cookies.Get("bigmode") == "1") {
			this._bigMode = true;
		}
		this._counter = 0;
	}

	// QuickShootController.as:67-74
	private function onSaveQuickShootErrorHandler(param1:Dynamic):Void {
		if (this._window != null) {
			this._window.setStatus(QuickShootWindow.ERROR);
		}
		this._saveUld = null;
	}

	// QuickShootController.as:76-79。`param1.data as Boolean`：as 只放行真
	// Boolean，其余类型回 null→赋值 bool 槽为 false（FriendItemRender 先例）
	private function onZoom(param1:CommonEvent):Void {
		this._bigMode = Std.isOfType(param1.data, Bool) ? param1.data : false;
	}

	// QuickShootController.as:81-102。getLayerByName 返 BaseLayer（Sprite 子类
	// 直转型）；winCtrl.open 收 BaseWindow——QuickShootWindow 是其子类
	private function onQuickShootClick(param1:CommonEvent):Void {
		var _loc2_:Sprite = null;
		if (param1.data == true) {
			this._farm = this.app.farmView.getLayerByName(Consts.LAYER_SCENE_CONTENT);
			_loc2_ = cast this.app.farmView.getLayerByName(Consts.LAYER_TOOLS);
			this._headBar = _loc2_.getChildByName("__playerbar__");
			if (Session.getInstance().me == true) {
				this._leftInfo = null;
			} else {
				this._leftInfo = _loc2_.getChildByName("__friendbar__");
			}
			this._window = new QuickShootWindow(this.app);
			this._window.confirmFn = this.confirmQuickShoot;
			this.app.farmView.winCtrl.open(this._window);
			this._window.addBitmap(this.buildPreview());
		}
	}

	// QuickShootController.as:104-141。window.open 出口见类头 PORT-NOTE；
	// 每天 5 次计数门与死链（getUpUrl 恒 null !== 0 → error 链）逐字
	private function confirmQuickShoot(param1:Bool):Void {
		if (param1 == false) {
			if (this._window != null && this._window.currentStatus == QuickShootWindow.UPLOADING) {
				if (this._saveUld != null) {
					this._saveUld.close();
					this._saveUld = null;
				}
			}
			this._window = null;
			this._leftInfo = this._headBar = this._farm = null;
			return;
		}
		if (this._window.currentStatus == QuickShootWindow.SUCCESS) {
			this.app.farmView.winCtrl.close(this._window);
			QQOutlets.call("window.open", this._serverPicUrl);
			this._window = null;
			return;
		}
		if (this._counter >= 5) {
			this.app.openWindowByName(Consts.WINDOW_NAME_ALERT, {
				"type": Consts.ALERT_TYPE_TIP,
				"text": "每天最多拥有5次拍照留念机会。"
			});
			return;
		}
		this._window.setStatus(QuickShootWindow.UPLOADING);
		var _loc2_:Dynamic = QzoneJSAPI.getUpUrl(null);
		if (_loc2_ != 0) {
			this.onSaveQuickShootErrorHandler(null);
		}
	}

	// QuickShootController.as:143-152
	private function initQuickShoot():Void {
		this._saveQuickShootUrl = Settings.getInstance().getStringAttribute("quick_shoot_url");
		var _loc1_:IMsgCenter = Std.isOfType(this.app, IMsgCenter) ? cast this.app : null;
		if (_loc1_ != null) {
			_loc1_.addEventListener(Consts.MSG_CAMERA, this.onQuickShootClick, false, 0, true);
			_loc1_.addEventListener(Consts.MSG_ZOOM, this.onZoom, false, 0, true);
		}
	}

	// QuickShootController.as:154-194。errno 判式缺陷、错误文案正则剥尾
	// （/错误码.+/ 非全局 → EReg 无 g 同为首处替换）、CameraShoot cookie
	// 写链与 EventRecorder 采样逐字；target.data 的 Dynamic 读落
	// Reflect.field，URLVariables 键写落 Reflect.setField（见类头）
	private function onSaveQuickShootCompleteHandler(param1:Event):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:Date = null;
		var _loc4_:URLVariables = null;
		this._saveUld = null;
		if (param1 != null && this._window != null) {
			_loc2_ = JSON.decode(Std.string(Reflect.field(param1.target, "data")));
			if (_loc2_ == null) {
				this._window.setStatus(QuickShootWindow.ERROR);
				this._window.setTxtInfo("未知错误");
			} else if (Reflect.field(_loc2_, "errno") != null) {
				this._window.setStatus(QuickShootWindow.ERROR);
				this._window.setTxtInfo(new EReg("错误码.+", "").replace(Std.string(Reflect.field(_loc2_, "error")), ""));
			} else {
				this._serverPicUrl = Reflect.field(_loc2_, "url");
				this._window.setStatus(QuickShootWindow.SUCCESS);
				++this._counter;
				_loc3_ = Date.now();
				Cookies.Set("CameraShoot", As3.dateToDateString(_loc3_) + "_" + this._counter);
				if (Std.int(Math.random() * EventRecorder.successRecordProbability) == 0) {
					_loc4_ = new URLVariables();
					Reflect.setField(_loc4_, "flag1", EventRecorder.HF_PHOTO_BIG);
					if (this._window.smallResolution == true) {
						Reflect.setField(_loc4_, "flag1", EventRecorder.HF_PHOTO_SMALL);
					}
					Reflect.setField(_loc4_, "flag2", EventRecorder.SUEECSS);
					Reflect.setField(_loc4_, "1", EventRecorder.successRecordProbability);
					EventRecorder.record(_loc4_);
				}
			}
		}
	}

	// QuickShootController.as:196-234。/refer=[a-zA-Z]*/ig 全局大小写不敏感
	// → EReg "ig"（字母类零宽匹配、xrefer 中嵌的 refer 段照替换——写回在
	// 拼装前，永久改 _saveQuickShootUrl）；encodeURIComponent 走 shim（类头）
	private function postScreen(param1:TimerEvent):Void {
		if (this._saveQuickShootUrl == null || this._saveQuickShootUrl == "") {
			this.onSaveQuickShootErrorHandler(null);
			return;
		}
		var _loc2_:DisplayObject = this._window.preview;
		if (_loc2_ == null) {
			return;
		}
		var _loc3_:Float = 800;
		var _loc4_:Float = 600;
		if (this._window != null && this._window.smallResolution == false) {
			_loc3_ = 1000;
			_loc4_ = 768;
		}
		var _loc5_:BitmapData = new BitmapData(Std.int(_loc3_), Std.int(_loc4_));
		var _loc6_:Matrix = new Matrix(_loc3_ / 1000, 0, 0, _loc4_ / 768, 0, 0);
		_loc5_.draw(_loc2_, _loc6_, null, null, null, true);
		var _loc7_:String = As3.encodeURIComponent(this._window.picName);
		var _loc8_:String = As3.encodeURIComponent(this._window.picDesc);
		trace(this._saveQuickShootUrl);
		this._saveQuickShootUrl = new EReg("refer=[a-zA-Z]*", "ig").replace(this._saveQuickShootUrl, "1=1");
		trace(this._saveQuickShootUrl);
		var _loc9_:URLRequest = new URLRequest(this._saveQuickShootUrl
			+ "?needcompress=0&charset=utf-8&output_charset=utf-8&albumid=&picname=" + _loc7_ + ".jpg&desc=" + _loc8_);
		_loc9_.method = URLRequestMethod.POST;
		_loc9_.contentType = "application/octet-stream";
		var _loc10_:JPGEncoder = new JPGEncoder(80);
		_loc9_.data = _loc10_.encode(_loc5_);
		this._saveUld = new URLLoader();
		this._saveUld.addEventListener(Event.COMPLETE, this.onSaveQuickShootCompleteHandler, false, 0, true);
		this._saveUld.addEventListener(IOErrorEvent.IO_ERROR, this.onSaveQuickShootErrorHandler, false, 0, true);
		this._saveUld.addEventListener(SecurityErrorEvent.SECURITY_ERROR, this.onSaveQuickShootErrorHandler, false, 0, true);
		this._saveUld.load(_loc9_);
		_loc5_.dispose();
	}

	// QuickShootController.as:236-244。hookJS 在 Timer(200) 后注册 JS 回注
	// 回调——addCallBackProxy 是 Dynamic 函数槽（预加载器接线；休眠期 null，
	// 真接线时调用形态不变，见类头）
	private function hookJS():Void {
		var timer:Timer = new Timer(200, 1);
		// 原版闭包无参（AS3 忽略入参）——openfl 的泛型监听器槽要收
		// TimerEvent，补形参占位（FarmLandsView 先例），体不变
		timer.addEventListener(TimerEvent.TIMER, function(param1:TimerEvent):Void {
			CommonData.addCallBackProxy("setUploadUrl", onSetUrlByJS);
		});
		timer.start();
	}

	// QuickShootController.as:246-249
	private var app(get, never):FarmApplication;

	private function get_app():FarmApplication {
		return m_module.app;
	}

	// QuickShootController.as:251-279。CameraShoot cookie 的 <toDateString>_
	// <计数> 跨日复位：当日串匹配才装回计数（toDateString 走 shim 同源——
	// 写读两端一致即语义等价）；parseInt 前缀解析后 int 截断
	override public function initialze():Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Date = null;
		this.initQuickShoot();
		this.hookJS();
		this._counter = 0;
		var _loc1_:String = Cookies.Get("CameraShoot");
		if (_loc1_ == null || _loc1_ == "") {
			this._counter = 0;
		} else {
			_loc2_ = _loc1_.split("_");
			if (_loc2_ != null && _loc2_.length == 2) {
				_loc3_ = Date.now();
				if (As3.dateToDateString(_loc3_) == _loc2_[0]) {
					this._counter = Std.int(As3.parseInt(_loc2_[1]));
				} else {
					this._counter = 0;
				}
			}
		}
	}

	// QuickShootController.as:281-330。buildPreview 截屏合成：bigMode 缩放
	// 1.3、scrollRect 换窗、三块位图叠加与 CameraShootLogo 右下角定位逐字；
	// BitmapData 构造收 Int——width/height 的 Float 分量 Std.int 截断（AS3
	// 隐式 int 强转同义）
	private function buildPreview():Sprite {
		var _loc1_:Sprite = null;
		var _loc3_:Float = Math.NaN;
		var _loc4_:Matrix = null;
		var _loc5_:Rectangle = null;
		var _loc6_:BitmapData = null;
		var _loc7_:BitmapData = null;
		var _loc8_:Bitmap = null;
		var _loc9_:BitmapData = null;
		var _loc10_:Bitmap = null;
		_loc1_ = new Sprite();
		if (this._farm != null) {
			_loc3_ = this._bigMode ? 1.3 : 1;
			_loc4_ = new Matrix(1 / _loc3_, 0, 0, 1 / _loc3_);
			_loc5_ = this._farm.scrollRect;
			this._farm.scrollRect = new Rectangle(0, 0, 1000 * _loc3_, 768 * _loc3_);
			_loc6_ = new BitmapData(1000, 768);
			_loc6_.draw(this._farm, _loc4_, null, null, null, true);
			this._farm.scrollRect = _loc5_;
			_loc1_.addChild(new Bitmap(_loc6_, "auto", true));
		}
		if (this._headBar != null) {
			_loc7_ = new BitmapData(325, Std.int(this._headBar.height), true, 0);
			_loc7_.draw(this._headBar, null, null, null, null, true);
			_loc8_ = new Bitmap(_loc7_, "auto", true);
			_loc8_.x = _loc8_.y = 30;
			_loc1_.addChild(_loc8_);
		}
		if (this._leftInfo != null) {
			_loc9_ = null;
			_loc9_ = new BitmapData(Std.int(this._leftInfo.width), Std.int(this._leftInfo.height), true, 0);
			_loc9_.draw(this._leftInfo, null, null, null, null, true);
			_loc10_ = new Bitmap(_loc9_, "auto", true);
			_loc10_.x = 30;
			_loc10_.y = 100;
			_loc1_.addChild(_loc10_);
		}
		// getMaterial 每次调用产新实例（getClassInstance）——as 转型门须
		// 吃同一对象，先落 Dynamic 再判，不能两调
		var _loc2m:Dynamic = Utils.getMaterial("CameraShootLogo");
		var _loc2_:DisplayObject = Std.isOfType(_loc2m, DisplayObject) ? cast(_loc2m, DisplayObject) : null;
		if (_loc2_ != null) {
			_loc2_.x = _loc1_.width - _loc2_.width - 10;
			_loc2_.y = _loc1_.height - _loc2_.height - 10;
			_loc1_.addChild(_loc2_);
		}
		return _loc1_;
	}

	// QuickShootController.as:332-338
	public function onSetUrlByJS(param1:String):Void {
		this._saveQuickShootUrl = param1;
		var _loc2_:Timer = new Timer(100, 1);
		_loc2_.addEventListener(TimerEvent.TIMER, this.postScreen);
		_loc2_.start();
	}
}
