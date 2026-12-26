package mc.control;

import com.adobe.images.JPGEncoder;
import com.adobe.serialization.json.JSON;
import com.adobe.utils.StringUtil;
import com.qzone.corelib.js.JSProxy;
import common.CommonData;
import common.LocalData;
import common.MaterialLib;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.events.WindowEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.main.windowControl.WControl;
import mc.view.main.head.HeadBar;
import mc.view.main.window.tool.QuickShootWindow;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.events.SecurityErrorEvent;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.net.URLRequestMethod;
import shim.As3;

/**
 * mc.control.ToolCommand —— ToolCommand.as 逐句对应（issue #88 牧场命令层
 * 真身）：欢迎队形（setWhistle/getWhistle 应答）、拍照留念（quickShoot 的
 * 每日 5 次门位 + 截图上传链）与两条 checkErrorReturn 错误分派。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/ToolCommand.as。
 */
@:keep
class ToolCommand extends EventDispatcher {
	// ToolCommand.as:23
	private var mainData:MainData;

	// ToolCommand.as:25
	private var farmData:FarmData;

	// ToolCommand.as:27
	private var _serverPicUrl:String;

	// ToolCommand.as:29
	private var framBmpd:BitmapData;

	// ToolCommand.as:31
	private var _quickShootWindow:QuickShootWindow;

	// ToolCommand.as:33
	private var headBmpd:BitmapData;

	// ToolCommand.as:35（Number）
	private var _thisDayUploadNum:Float = 0;

	// ToolCommand.as:37
	private var _saveUld:URLLoader;

	// ToolCommand.as:39
	private var _leftInfo:DisplayObject;

	// ToolCommand.as:41
	private var fr:FRequest;

	// ToolCommand.as:43
	private var _fram:DisplayObject;

	// ToolCommand.as:45
	private var _headBar:HeadBar;

	// ToolCommand.as:47（Number 句柄）
	private var timeoutId:Float;

	// ToolCommand.as:49（字段初值 new Sprite()）
	private var temp:Sprite = new Sprite();

	// ToolCommand.as:51
	private var _loadedUploadUrl:Bool = false;

	// ToolCommand.as:53
	private var leftInfoBmpd:BitmapData;

	// ToolCommand.as:55
	private var bmpd:BitmapData;

	// ToolCommand.as:74-80
	public function new() {
		super();
		this.fr = FRequest.getInstance();
		this.mainData = MData.getInstance().mainData;
		this.farmData = MData.getInstance().farmData;
	}

	// ToolCommand.as:82-120（checkErrorReturn2——farmOperate 错误形态：
	// IOError 系「请求超时，稍后再试。」带句号、system 原样 errorContent、
	// 其余非 session 且 errorContent 非空带 serial；errorType 在即恒 true）
	private function checkErrorReturn2(param1:Dynamic, param2:String, param3:Float = -1):Bool {
		var _loc4_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc4_ = Reflect.field(param1, "errorType");
			if (_loc4_ == "validateCode") {
				return true;
			}
			if (_loc4_ == "IOError" || _loc4_ == "httpStatus" || _loc4_ == "timeOut") {
				this.farmData.farmOperate = {"text": "请求超时，稍后再试。", "type": param2};
				return true;
			}
			if (_loc4_ == "system") {
				this.farmData.farmOperate = {"text": Reflect.field(param1, "errorContent"), "type": param2};
				return true;
			}
			if (_loc4_ != "session" && As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.farmData.farmOperate = {
					"text": Reflect.field(param1, "errorContent"),
					"type": param2,
					"serial": param3
				};
				return true;
			}
			return true;
		}
		return false;
	}

	// ToolCommand.as:122-125
	public function setWhistle(param1:Dynamic):Void {
		this.fr.postRequest("cgi_set_parade", param1, this.onSetWhistle);
	}

	// ToolCommand.as:127-143（setUpUrl——宿主 JS 回传的上传地址，补 ? / &
	// 后存 LocalData.saveQuickShootUrl）
	public function setUpUrl(param1:String):Void {
		var _loc2_:Int = param1.lastIndexOf("?");
		if (_loc2_ > 0) {
			param1 += "&";
		} else {
			param1 += "?";
		}
		LocalData.saveQuickShootUrl = param1;
		if (As3.truthy(LocalData.onJSsetUrl())) {
			LocalData.onJSsetUrl();
		}
	}

	// ToolCommand.as:145-180（_confirmQuickShoot——确认/取消两路：确认走
	// 上传（有地址直发、无地址先向 JS 取），取消清截图现场）
	private function _confirmQuickShoot(param1:Bool):Void {
		if (param1) {
			if (this._quickShootWindow.currentStatus == QuickShootWindow.SUCCESS) {
				WControl.close(this._quickShootWindow);
				JSProxy.openWindow(this._serverPicUrl);
				this._quickShootWindow = null;
				return;
			}
			if (this._loadedUploadUrl) {
				this._quickShootWindow.setStatus(QuickShootWindow.UPLOADING);
				this._StartSaveQuick();
			} else {
				this._quickShootWindow.setStatus(QuickShootWindow.UPLOADING);
				this._getUploadUrlFromJS();
			}
		} else {
			this.framBmpd.dispose();
			this.headBmpd.dispose();
			if (this.leftInfoBmpd != null) {
				this.leftInfoBmpd.dispose();
			}
			this.temp = null;
			this._leftInfo = this._fram = null;
			this._headBar = null;
			this._quickShootWindow = null;
		}
	}

	// ToolCommand.as:182-185
	public function getWhistle():Void {
		this.fr.postRequest("cgi_get_parade", null, this.onGetWhistle);
	}

	// ToolCommand.as:187-194（addMoney——与 MainCommand.addMoney 同式私有副本）
	private function addMoney(param1:Dynamic):Void {
		if (As3.hasProp(param1, "money") && Reflect.field(param1, "money") != 0) {
			Reflect.setField(this.mainData.host, "money", As3.floatOf(Reflect.field(this.mainData.host, "money")) + As3.intOf(Reflect.field(param1, "money")));
			this.mainData.addMoney = Reflect.field(param1, "money");
		}
	}

	// ToolCommand.as:196-230（drawPic——场景/顶栏/左下信息/水印四层合成截图）
	public function drawPic():Sprite {
		var _loc5_:Bitmap = null;
		var _loc1_:Rectangle = this._fram.scrollRect;
		this._fram.scrollRect = new Rectangle(0, 0, 1024, 768);
		this.framBmpd = new BitmapData(1024, 768);
		this.framBmpd.draw(this._fram, null, null, null, null, true);
		this._fram.scrollRect = _loc1_;
		this._headBar.headToolBar.visible = false;
		// BitmapData 宽高是 int 形参——AS3 Number 隐式截断，intOf 对应
		this.headBmpd = new BitmapData(325, As3.intOf(this._headBar.height), true, 0);
		this.headBmpd.draw(this._headBar, null, null, null, null, true);
		this._headBar.headToolBar.visible = true;
		this.temp = new Sprite();
		// Bitmap 构造第 2 参是 AS3 的 PixelSnapping 字面量 "auto"
		this.temp.addChild(new Bitmap(this.framBmpd, cast "auto", true));
		var _loc2_:Bitmap = new Bitmap(this.headBmpd, cast "auto", true);
		_loc2_.x = _loc2_.y = 30;
		this.temp.addChild(_loc2_);
		var _loc3_:MovieClip = cast(MaterialLib.getInstance().getMaterial("MCLogo"), MovieClip);
		_loc3_.x = this.framBmpd.width - _loc3_.width - 20;
		_loc3_.y = this.framBmpd.height - _loc3_.height - 20;
		this.temp.addChild(_loc3_);
		if (this._leftInfo != null) {
			this.leftInfoBmpd = new BitmapData(As3.intOf(this._leftInfo.width), As3.intOf(this._leftInfo.height), true, 0);
			this.leftInfoBmpd.draw(this._leftInfo, null, null, null, null, true);
			_loc5_ = new Bitmap(this.leftInfoBmpd, cast "auto", true);
			_loc5_.x = 30;
			_loc5_.y = 100;
			this.temp.addChild(_loc5_);
		}
		var _loc4_:Float = 1;
		this.bmpd = new BitmapData(Math.floor(_loc4_ * this.temp.width), Math.floor(_loc4_ * this.temp.height));
		this.bmpd.draw(this.temp, new Matrix(_loc4_, 0, 0, _loc4_), null, null, null, true);
		return this.temp;
	}

	// ToolCommand.as:243-250（checkSameDay——年/月/日三同，**月在前**原文如此）
	public function checkSameDay(param1:Date, param2:Date):Bool {
		if (param1.getFullYear() == param2.getFullYear() && param1.getDate() == param2.getDate() && param1.getMonth() == param2.getMonth()) {
			return true;
		}
		return false;
	}

	// ToolCommand.as:232-241（_getUploadUrlFromJS——向宿主 JS 取相册上传地址；
	// 失败（回值 !== 0）直接落错误态。PORT-NOTE(qq-outlet)：JSProxy.getUpUrl
	// 无宿主回 null，!== 0 判真 → 恒走取址失败路径，与原版在非 QZone 页面的
	// 兜底一致（拍照上传依赖宿主页））
	private function _getUploadUrlFromJS():Void {
		LocalData.onJSsetUrl = this._StartSaveQuick;
		var _loc1_:Dynamic = JSProxy.getUpUrl(this.setUpUrl);
		if (_loc1_ != 0) {
			this.__onSaveQuickShootErrorHandler(null);
			return;
		}
	}

	// ToolCommand.as:252-275（checkErrorReturn——AlertWindow 错误形态：
	// IOError 系无句号文案；errorType 在即恒 true）
	private function checkErrorReturn(param1:Dynamic):Bool {
		var _loc2_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc2_ = Reflect.field(param1, "errorType");
			if (_loc2_ == "validateCode") {
				return true;
			}
			if (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
				return true;
			}
			if (_loc2_ != "session" && As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.alertWindow("error", Reflect.field(param1, "errorContent"));
				return true;
			}
			return true;
		}
		return false;
	}

	// ToolCommand.as:277-310（quickShoot——每日 5 次门位 + 截图现场布置；
	// PORT-NOTE(eval)：`new Date(CommonData.serverTime * 1000)` 的乘数
	// 字面量拉齐 1000.0——eval 上整值 Float × Int 会环绕 Int32（ModuleManager
	// 同坑同解，handbook lessons eval 数值通道条）；Haxe Date 无 ms 构造器，
	// fromTime 即 AS3 new Date(ms)）
	public function quickShoot(param1:DisplayObject, param2:HeadBar, param3:DisplayObject):Void {
		if (this._quickShootWindow != null) {
			return;
		}
		var _loc4_:Dynamic = LocalData.getInstance().getObject("quickShootData" + Reflect.field(this.mainData.host, "uId"));
		if (As3.truthy(_loc4_)) {
			if (this.checkSameDay(Date.fromTime(CommonData.serverTime * 1000.0), Reflect.field(_loc4_, "date"))) {
				if (Reflect.field(_loc4_, "num") >= 5) {
					this.alertWindow("error", "每天最多拥有5次拍照留念机会。");
					return;
				}
				this._thisDayUploadNum = As3.floatOf(Reflect.field(_loc4_, "num"));
			}
			if (!this.checkSameDay(Date.fromTime(CommonData.serverTime * 1000.0), Reflect.field(_loc4_, "date"))) {
				this._thisDayUploadNum = 0;
			}
		} else {
			this._thisDayUploadNum = 0;
		}
		this._fram = param1;
		this._headBar = param2;
		this._leftInfo = param3;
		this._quickShootWindow = new QuickShootWindow();
		this._quickShootWindow.confirmFn = this._confirmQuickShoot;
		WControl.open(this._quickShootWindow);
	}

	// ToolCommand.as:312-333（__onSaveQuickShootCompleteHandler——上传应答；
	// errno 真值擦「错误码…」尾巴、成功记当日次数）
	private function __onSaveQuickShootCompleteHandler(param1:Event):Void {
		var _loc2_:Dynamic = null;
		if (this._quickShootWindow != null) {
			_loc2_ = JSON.decode(Reflect.field(Reflect.field(param1, "target"), "data"));
			this._serverPicUrl = Reflect.field(_loc2_, "url");
			if (As3.truthy(Reflect.field(_loc2_, "errno"))) {
				this._quickShootWindow.setStatus(QuickShootWindow.ERROR);
				// `/错误码.+/` 是正则字面量（非 /g——首处匹配替换），
				// EReg.replace 对应；As3.replaceFirst 是字符串字面量替换，别混
				this._quickShootWindow.setTxtInfo(new EReg("错误码.+", "").replace(Reflect.field(_loc2_, "error"), ""));
				return;
			}
			this._quickShootWindow.setStatus(QuickShootWindow.SUCCESS);
			++this._thisDayUploadNum;
			LocalData.getInstance().setObject("quickShootData" + Reflect.field(this.mainData.host, "uId"), {
				"num": this._thisDayUploadNum,
				"date": Date.fromTime(CommonData.serverTime * 1000.0)
			}, 0, false);
		}
		this.disposeSaveUld();
	}

	// ToolCommand.as:346-367（_SaveQuick——JPG 编码后 POST 到宿主相册
	// 上传地址）
	private function _SaveQuick():Void {
		As3.clearTimeout(As3.int32(this.timeoutId));
		if (LocalData.saveQuickShootUrl == null || LocalData.saveQuickShootUrl == "") {
			this.__onSaveQuickShootErrorHandler(null);
			return;
		}
		this._loadedUploadUrl = true;
		this._saveUld = new URLLoader();
		this._saveUld.addEventListener(Event.COMPLETE, this.__onSaveQuickShootCompleteHandler);
		this._saveUld.addEventListener(IOErrorEvent.IO_ERROR, this.__onSaveQuickShootErrorHandler);
		this._saveUld.addEventListener(SecurityErrorEvent.SECURITY_ERROR, this.__onSaveQuickShootErrorHandler);
		// AS3 encodeURIComponent → As3.encodeURIComponent（保留字符集
		// `-_.!~*'()` 原样、百分号三联大写——StringTools.urlEncode 非等价
		// 物，差异表见 As3.hx:717-718 头注；农场侧分享链 FarmLandsView/
		// UpgradeBlackWindow 同款）
		var _loc1_:String = As3.encodeURIComponent(this._quickShootWindow.picName);
		var _loc2_:String = As3.encodeURIComponent(this._quickShootWindow.picDesc);
		var _loc3_:URLRequest = new URLRequest(LocalData.saveQuickShootUrl
			+ "needcompress=0&feeds=1&charset=utf-8&output_charset=utf-8&albumid=&refer=qqpasturesnap&picname="
			+ _loc1_ + ".jpg&desc=" + _loc2_);
		_loc3_.method = URLRequestMethod.POST;
		_loc3_.contentType = "application/octet-stream";
		var _loc4_:JPGEncoder = new JPGEncoder(80);
		_loc3_.data = _loc4_.encode(this.bmpd);
		this._saveUld.load(_loc3_);
	}

	// ToolCommand.as:369-381（disposeSaveUld——原文摘的是 PROGRESS（挂的是
	// IO_ERROR），不对称照抄）
	private function disposeSaveUld():Void {
		if (this._saveUld != null) {
			if (this._saveUld.hasEventListener(Event.COMPLETE)) {
				this._saveUld.removeEventListener(Event.COMPLETE, this.__onSaveQuickShootCompleteHandler);
				this._saveUld.removeEventListener(ProgressEvent.PROGRESS, this.__onSaveQuickShootErrorHandler);
				this._saveUld.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, this.__onSaveQuickShootErrorHandler);
			}
			this._saveUld = null;
		}
	}

	// ToolCommand.as:383-396（alertWindow——空文案不弹）
	private function alertWindow(param1:String, param2:String):Void {
		var _loc3_:WindowEvent = null;
		if (StringUtil.trim(param2) != "") {
			_loc3_ = new WindowEvent(WindowEvent.OPEN);
			_loc3_.windowName = "AlertWindow";
			_loc3_.windowArgument = {"type": param1, "text": param2};
			ViewControl.getInstance().dispatchEvent(_loc3_);
		}
	}

	// ToolCommand.as:356（_StartSaveQuick——100ms 延迟取截图）
	private function _StartSaveQuick():Void {
		this.timeoutId = As3.setTimeout(this._SaveQuick, 100);
	}

	// ToolCommand.as:403-410（__onSaveQuickShootErrorHandler——param1:* 原文如此）
	private function __onSaveQuickShootErrorHandler(param1:Dynamic):Void {
		if (this._quickShootWindow != null) {
			this._quickShootWindow.setStatus(QuickShootWindow.ERROR);
		}
		this.disposeSaveUld();
	}

	// ToolCommand.as:335-344（onSetWhistle）
	private function onSetWhistle(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160948", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160948", 0);
		this.alertWindow("success", "设置成功！");
	}

	// ToolCommand.as:412-421（onGetWhistle——应答原样写 toolData.whistleData；
	// getter 名 whistleDate 是原版拼错，见 ToolData）
	private function onGetWhistle(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160947", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160947", 0);
		MData.getInstance().toolData.whistleData = param1;
	}
}
