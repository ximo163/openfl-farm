package mc.control;

import com.adobe.serialization.json.JSON;
import com.adobe.utils.StringUtil;
import com.greensock.TweenLite;
import com.lipi.LipiUtil;
import com.qzone.corelib.js.JSProxy;
import com.qzone.qui.managers.PopUpManager;
import com.qzone.utils.CookieUtil;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.events.CommonEvent;
import mc.events.GameEvent;
import mc.events.WindowEvent;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.fBridge.FeartureManager;
import mc.fBridge.RequestManager;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.model.OpenControl;
import mc.model.ProductData;
import mc.model.TaskData;
import mc.model.ToolData;
import mc.view.common.BaseWindow;
import mc.view.common.HtmlTextWindow;
import mc.view.common.InfoWindow;
import mc.view.common.Language;
import mc.view.farm.GetCropID;
import mc.view.farm.MPScene;
import mc.view.farm.land.GrassCutter;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import mc.view.main.cursor.Cursor;
import mc.view.main.friend.Friend;
import mc.view.main.game.ValidateCodeWindow;
import mc.view.main.leftInfo.februaryGift.FebruaryGiftEvent;
import mc.view.main.leftInfo.februaryGift.FebruaryGiftModel;
import mc.view.main.windowControl.WControl;
import mc.view.main.windowControl.WindowClassLib;
import mc.view.proxy.GameProxy;
import module.monthBegin.MonthBeginEvent;
import module.monthBegin.MonthBeginModel;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IOErrorEvent;
import openfl.events.TimerEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.utils.Timer;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.control.MainCommand —— MainCommand.as 逐句对应（issue #88 牧场命令层
 * 真身，原类 4461 loc，全项目最大单类）：牧场主命令——进入/换主的场景数据
 * 落位、任务推进、商店买卖、好友列表分页排序、聊天/留言/日志、DIY 装饰与
 * CFT/Q 点支付的请求拼装与应答分派；floatWindow/alertWindow 提示出口与
 * checkStatus 游标态重算。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/MainCommand.as。
 *
 * PORT-NOTE（Flash→Haxe 通译件）：
 * - flash.utils.setTimeout/clearTimeout → As3.setTimeout/As3.clearTimeout；
 *   flash.utils.getTimer → As3.getTimer（恒非负基线，见 shim 文档）。
 * - 应答参数 `param1["k"]` 读 → Reflect.field 通道；`hasOwnProperty` →
 *   As3.hasProp；动态键写 `obj["k"] = v` → Reflect.setField（cpp 禁裸写
 *   规则）。`x == "字面量"` 动态一侧宽松等值 → As3.eqString。
 * - E4X（`INI.getInstance().data.postUrl.@verifyRequest` 等）手译——类尾
 *   私有助手 xmlNormalize/childNamed/attrStr（GetCropID/INI 同款元件）。
 * - flash.external.ExternalInterface / flash.net.sendToURL → shim.QQOutlets
 *   出口（独立部署无宿主恒 null/不发送——各调用方落宿主不可用分支，与
 *   原版在非 QZone 页面的兜底一致；no-qzone-jsapi 偏差族）。
 * - flash.net.LocalConnection：openfl 支持不完整，原版 changeLC 字段仅
 *   声明无任何读写调用点（反编译核实），字段类型落 Dynamic。
 * - `delete obj["k"]`：Haxe 无 delete——Reflect.deleteField（匿名对象
 *   删键语义一致）。
 * - AS3 `for(k in obj)` 动态对象键遍历 → Reflect.fields；数组 for-in
 *   索引语义 → 下标循环。
 */
@:keep
class MainCommand extends EventDispatcher {
	// MainCommand.as:76
	public static var requestUID:String;

	// MainCommand.as:78
	private static var getVipReturnGift:Bool = true;

	// MainCommand.as:80
	private var testT:Float;

	// MainCommand.as:82
	private var useshengchanCursor:Bool = false;

	// MainCommand.as:84
	private var isLogLoading:Bool = false;

	// MainCommand.as:86
	private var lastTip:Sprite;

	// MainCommand.as:88
	private var _taskData:Dynamic;

	// MainCommand.as:90
	private var _neddUpdateHead:Bool = false;

	// MainCommand.as:92
	private var isFirstLoadSysMsg:Bool = false;

	// MainCommand.as:94
	private var _friends:Array<Dynamic>;

	// MainCommand.as:96
	private var _both:Bool = false;

	// MainCommand.as:98
	private var isMaster:Bool = false;

	// MainCommand.as:100
	private var oldData:Array<Dynamic> = null;

	// MainCommand.as:102
	private var buyTime:Int = 0;

	// MainCommand.as:104
	private var canUseAllCursor:Bool = false;

	// MainCommand.as:106
	private var requestStartTime:Float = Math.NaN;

	// MainCommand.as:108
	private var setUserData:Dynamic;

	// MainCommand.as:110
	private var farmlandTimer:Timer;

	// MainCommand.as:112
	private var expServerTime:Float = Math.NaN;

	// MainCommand.as:114
	private var _itemId:String;

	// MainCommand.as:116
	private var fr:FRequest;

	// MainCommand.as:118
	private var version:String;

	// MainCommand.as:120
	private var cftRequest:String;

	// MainCommand.as:122
	private var preBuyToolType:Int = 0;

	// MainCommand.as:124
	private var buyDiyData:Dynamic = {};

	// MainCommand.as:126
	private var _tempMaterial:Array<Dynamic>;

	// MainCommand.as:128（private var _tasking:Boolean = false）——任务推进
	// 出网闸：updateTask 置位、updateTaskFn ecode==0 应答复位。测试经
	// @:access 复位闸位（单例跨用例共享）
	private var _tasking:Bool = false;

	// MainCommand.as:130
	private var mainData:MainData;

	// MainCommand.as:132
	private var farmData:FarmData;

	// MainCommand.as:134
	private var _wildShell:Dynamic;

	// MainCommand.as:136
	private var _tempCrystal:Array<Dynamic>;

	// MainCommand.as:138
	private var _expAlertTip:Bool = false;

	// MainCommand.as:140（flash.net.LocalConnection——openfl 支持不完整；
	// 原文全类零读写调用点（仅声明），类型落 Dynamic。PORT-NOTE：归
	// LocalConnection shim 族，若有调用点再接线）
	private var changeLC:Dynamic;

	// MainCommand.as:142
	private var _loader:Loader;

	// MainCommand.as:144
	private var _postValue:Dynamic = {};

	// MainCommand.as:146
	private var cftPostValue:Dynamic;

	// MainCommand.as:148
	private var cacheSeedsData:Dynamic;

	// MainCommand.as:150
	private var profile:Dynamic = {};

	// MainCommand.as:152
	private var preBuyThingType:Int = 0;

	// MainCommand.as:154
	private var localData:LocalData;

	// MainCommand.as:156
	private var _beastapi:mc.api.BeastAPI;

	// MainCommand.as:158
	private var firstRun:Bool = true;

	// MainCommand.as:160
	private var historyCallBackFn:Dynamic;

	// MainCommand.as:162-173（taskList 十件任务表逐字）
	private var taskList:Dynamic = {
		"0": {"name": "help"},
		"1": {"name": "shourou"},
		"2": {"name": "goumai"},
		"3": {"name": "mucao1"},
		"4": {"name": "shengchan1"},
		"5": {"name": "shouhuo"},
		"6": {"name": "maichu"},
		"7": {"name": "mucao2"},
		"8": {"name": "shengchan2"},
		"9": {"name": "touqie"}
	};

	// MainCommand.as:175
	private var cropsLoader:mc.view.CropLoader;

	// MainCommand.as:177
	private var expError:Bool = false;

	// MainCommand.as:179-209
	public function new() {
		super();
		this.fr = FRequest.getInstance();
		this.mainData = MData.getInstance().mainData;
		this.farmData = MData.getInstance().farmData;
		this.farmlandTimer = new Timer(1000);
		this.farmlandTimer.addEventListener(TimerEvent.TIMER, this.timerHandler);
		this.farmlandTimer.start();
		RequestManager.getInstance().registerAction();
		this.localData = LocalData.getInstance();
		this._expAlertTip = false;
		GameProxy.iniData = INI.getInstance().data;
		GameProxy.parameters = LocalData.parameters;
		GameProxy.getInstance().addEventListener(GameEvent.ADD_MONEY, this.addGameMoney);
		if (Version.value == "qzone") {
			this.version = "qzone.qq";
		} else if (Version.value == "") {
			if (LocalData.xymode == "qq.com") {
				this.version = "";
			} else {
				this.version = "";
			}
		}
	}

	// MainCommand.as:211-229（**静态**——E4X moduleList2.module.(@name==x).@url
	// 手译：无 moduleList2/无匹配 module 时 url  undefined→null，trim 判空
	// 直返 returnValue（原文 `if(returnValue == "")` 恒假——对象不等于
	// 字符串——throw 不可达，照抄为恒假分支保留）
	public static function getModule2Url(param1:String):Dynamic {
		var moduleName:String = param1;
		var returnValue:Dynamic = {};
		var iniData:Dynamic = INI.getInstance().data;
		if (iniData != null) {
			var root:Xml = xmlNormalize(iniData);
			var moduleList2:Xml = childNamed(root, "moduleList2");
			if (moduleList2 != null) {
				for (m in moduleList2.elementsNamed("module")) {
					if (m.get("name") == moduleName) {
						Reflect.setField(returnValue, "url", m.get("url"));
						break;
					}
				}
			}
		}
		if (As3.truthy(Reflect.field(returnValue, "url"))) {
			Reflect.setField(returnValue, "url", GetCropID.addPrefix(Reflect.field(returnValue, "url")));
		}
		if (returnValue == "") {
			throw new openfl.errors.Error("模块地址出错" + moduleName);
		}
		return returnValue;
	}

	// MainCommand.as:231-249
	public function updateWildStatus(param1:Float):Void {
		var _loc4_:Dynamic = null;
		var _loc2_:Float = As3.floatOf(Reflect.field(this.mainData.currentUser, "uId"));
		var _loc3_:Dynamic = this.mainData.friendStatus;
		if (As3.truthy(_loc3_) && As3.truthy(Reflect.field(_loc3_, Std.string(As3.intOf(_loc2_))))) {
			_loc4_ = Reflect.field(_loc3_, Std.string(As3.intOf(_loc2_)));
		}
		if (As3.truthy(_loc4_)) {
			Reflect.setField(_loc4_, "udo", 0);
			if (param1 != 0) {
				Reflect.setField(_loc4_, "u", param1);
			}
			this.upDateStatus(_loc2_);
		}
	}

	// MainCommand.as:251-290
	private function getExpFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc5_:String = null;
		var _loc6_:Float = Math.NaN;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent(EventRecorder.MC_GET_EXP, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
			this.expError = true;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_GET_EXP, As3.getTimer() - this.requestStartTime);
		this.mainData.getFriendListLoading = false;
		this._both = false;
		this.expServerTime = Reflect.field(param1, "serverTime");
		if (this.expError) {
			_loc2_ = cast As3.or(this.localData.getObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), 1), this._friends);
		} else {
			_loc2_ = cast As3.or(this._friends, this.localData.getObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), 1));
		}
		var _loc3_:Dynamic = Reflect.field(param1, "userExp");
		if (As3.truthy(_loc3_)) {
			// 原文 `for(_loc5_ in _loc2_)` 是数组 for-in——AS3 遍历**索引**
			// （字符串形），Haxe 下标循环对应
			var _loc5i:Int = 0;
			while (_loc5i < _loc2_.length) {
				_loc5_ = Std.string(_loc5i);
				var entry:Dynamic = _loc2_[As3.intOf(_loc5_)];
				var key:Dynamic = As3.or(Reflect.field(entry, "userId"), Reflect.field(entry, "uId"));
				Reflect.setField(entry, "exp", Reflect.field(_loc3_, Std.string(key)));
				_loc5i++;
			}
			_loc6_ = CommonData.serverTime + 86400 * 3;
			this.localData.setObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), _loc2_, _loc6_, true);
		}
		var _loc4_:Dynamic = Reflect.field(param1, "userFlag");
		this.mainData.friendStatus = _loc4_;
		if (As3.truthy(_loc4_)) {
			this.cacheStatus(_loc4_);
		}
		this.doFriendListFn(_loc2_);
	}

	// MainCommand.as:292-314
	private function setHostUser(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		this.mainData.host = param1;
		Reflect.setField(this.mainData.host, "me", true);
		Reflect.setField(this.mainData.host, "sort", 1);
		this.mainData.currentUser = LipiUtil.clone(param1);
		Reflect.setField(this.mainData.currentUser, "me", true);
		if (LocalData.mode == "qzone") {
			_loc2_ = this.localData.getObject("userName");
			if (As3.truthy(_loc2_)) {
				Reflect.setField(this.mainData.host, "userName", _loc2_);
			} else {
				Reflect.setField(this.mainData.host, "userName", JSProxy.getNickname());
			}
		}
		GameProxy.getInstance().host = this.mainData.host;
		GameProxy.getInstance().currentUser = this.mainData.host;
	}

	// MainCommand.as:316-324
	public function buySeed(param1:Int, param2:Int, param3:Bool):Void {
		var _loc4_:Dynamic = {
			"cId": param1,
			"number": param2,
			"isFull": param3
		};
		this.fr.postRequest("cgi_buy_animal", _loc4_, this.buySeedFn);
	}

	// MainCommand.as:326-357
	private function returnFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.eqString(Reflect.field(param1, "open"), "1")) {
			_loc2_ = {};
			var postValue:Dynamic = Reflect.field(param1, "postValue");
			if (As3.intOf(Reflect.field(postValue, "appid")) != 353) {
				Reflect.setField(_loc2_, "payitem",
					As3.intOf(Reflect.field(postValue, "type")) * 10000 + As3.intOf(Reflect.field(postValue, "tId")) + "-" + Reflect.field(postValue, "number")
					+ "-" + Reflect.field(postValue, "thingName"));
				Reflect.setField(_loc2_, "payType", 2);
				this.fr.postRequest("cgi_pasture_shop_pay", _loc2_, this.onInGamePreCheckSuccess);
			} else {
				Reflect.setField(_loc2_, "shopType", 10);
				Reflect.setField(_loc2_, "itemType", Reflect.field(postValue, "type"));
				Reflect.setField(_loc2_, "itemId", Reflect.field(postValue, "itemID"));
				Reflect.setField(_loc2_, "itemNum", Reflect.field(postValue, "number"));
				Reflect.setField(_loc2_, "payType", 2);
				this.fr.postRequest("cgi_farm_shop_pay", _loc2_, this.onInGamePreCheckSuccess);
			}
			return;
		}
		if (Reflect.field(param1, "code") == 1) {
			var pv:Dynamic = Reflect.field(param1, "postValue");
			this.buyThingByCFT(Reflect.field(pv, "tId"), Reflect.field(pv, "thingName"), Reflect.field(pv, "type"), Reflect.field(pv, "number"));
		} else if (As3.eqString(Reflect.field(param1, "errorType"), "logic") || As3.eqString(Reflect.field(param1, "errorType"), "system")) {
			this.alertWindow("error", Reflect.field(param1, "direction"));
		}
	}

	// MainCommand.as:359-364
	public function friendNextEndPage(param1:String = ""):Void {
		this.mainData.searchFriendValue = param1;
		this.mainData.showFriendPage = this.mainData.showFriendSum;
		this.pageHandler();
	}

	// MainCommand.as:366-491（cacheStatus——好友状态本地缓存差分合并。
	// PORT-NOTE(数组 for-in)：两处 `for(_loc4_ in _loc2_)` 索引语义同
	// getExpFn 条；`_loc3_[_loc5_]` 动态键读 Reflect.field）
	public function cacheStatus(param1:Dynamic):Void {
		var _loc4_:String = null;
		var _loc5_:String = null;
		var _loc6_:Dynamic = null;
		var _loc7_:Int = 0;
		var _loc8_:Int = 0;
		var _loc9_:Int = 0;
		var _loc10_:Int = 0;
		var _loc2_:Array<Dynamic> = cast As3.or(this._friends,
			this.localData.getObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), CommonData.serverTime));
		var _loc3_:Dynamic = this.localData.getObject("mc_status_" + Version.value + Reflect.field(this.mainData.host, "uId"));
		if (!As3.truthy(_loc3_)) {
			if (_loc2_ != null) {
				var i:Int = 0;
				while (i < _loc2_.length) {
					_loc4_ = Std.string(i);
					var e:Dynamic = _loc2_[i];
					_loc5_ = Std.string(As3.or(Reflect.field(e, "userId"), Reflect.field(e, "uId")));
					_loc6_ = Reflect.field(param1, _loc5_);
					if (_loc6_ != null) {
						if (Reflect.field(_loc6_, "t") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "t"))) {
							Reflect.setField(_loc6_, "tdo", 1);
						}
						if (Reflect.field(_loc6_, "u") != 0 && this.expServerTime < As3.floatOf(Reflect.field(_loc6_, "u"))) {
							Reflect.setField(_loc6_, "udo", 1);
						}
						if (Reflect.field(_loc6_, "g") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "g"))) {
							Reflect.setField(_loc6_, "gdo", 1);
						}
						if (Reflect.field(_loc6_, "p") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "p"))) {
							Reflect.setField(_loc6_, "pdo", 1);
						}
						if (Reflect.field(_loc6_, "b") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "b"))) {
							Reflect.setField(_loc6_, "bdo", 1);
						}
					}
					i++;
				}
			}
			this.mainData.friendStatus = param1;
			this.localData.setObject("mc_status_" + Version.value + Reflect.field(this.mainData.host, "uId"), param1, 0, true);
		} else {
			if (_loc2_ != null) {
				var i2:Int = 0;
				while (i2 < _loc2_.length) {
					_loc4_ = Std.string(i2);
					var e2:Dynamic = _loc2_[i2];
					_loc5_ = Std.string(As3.or(Reflect.field(e2, "userId"), Reflect.field(e2, "uId")));
					_loc6_ = Reflect.field(param1, _loc5_);
					if (_loc6_ != null) {
						_loc7_ = As3.intOf(Reflect.field(Reflect.field(param1, _loc5_), "t"));
						_loc8_ = As3.intOf(Reflect.field(Reflect.field(param1, _loc5_), "u"));
						var cached:Dynamic = Reflect.field(_loc3_, _loc5_);
						if (As3.truthy(cached)) {
							_loc9_ = As3.intOf(Reflect.field(cached, "t"));
							_loc10_ = As3.intOf(Reflect.field(cached, "u"));
							if (_loc7_ != 0) {
								if (_loc7_ > _loc9_ && this.expServerTime >= _loc7_) {
									Reflect.setField(_loc6_, "tdo", 1);
								} else if (_loc7_ >= _loc9_ && this.expServerTime < _loc7_) {
									Reflect.setField(_loc6_, "tdo", 2);
								} else if (_loc7_ == _loc9_ && Reflect.field(cached, "tdo") != 0 && this.expServerTime >= _loc7_) {
									Reflect.setField(_loc6_, "tdo", 1);
								} else {
									Reflect.setField(_loc6_, "tdo", 0);
								}
							}
							if (_loc8_ != 0) {
								if (_loc8_ > _loc10_ && this.expServerTime <= _loc8_) {
									Reflect.setField(_loc6_, "udo", 1);
								} else if (_loc8_ == _loc10_ && Reflect.field(cached, "udo") != 0 && this.expServerTime <= _loc8_) {
									Reflect.setField(_loc6_, "udo", 1);
								} else {
									Reflect.setField(_loc6_, "udo", 0);
								}
							}
						}
						if (!As3.truthy(cached)) {
							if (_loc7_ != 0 && this.expServerTime > _loc7_) {
								Reflect.setField(_loc6_, "tdo", 1);
							} else {
								Reflect.setField(_loc6_, "tdo", 0);
							}
							if (_loc8_ != 0 && this.expServerTime < _loc8_) {
								Reflect.setField(_loc6_, "udo", 1);
							}
						}
						if (Reflect.field(_loc6_, "g") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "g"))) {
							Reflect.setField(_loc6_, "gdo", 1);
						}
						if (Reflect.field(_loc6_, "p") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "p"))) {
							Reflect.setField(_loc6_, "pdo", 1);
						}
						if (Reflect.field(_loc6_, "b") != 0 && this.expServerTime > As3.floatOf(Reflect.field(_loc6_, "b"))) {
							Reflect.setField(_loc6_, "bdo", 1);
						}
					}
					i2++;
				}
			}
			this.mainData.friendStatus = param1;
			this.localData.setObject("mc_status_" + Version.value + Reflect.field(this.mainData.host, "uId"), param1, 0, true);
		}
	}

	// MainCommand.as:493-532（getFloatTip——浮动提示气泡构建；素材/
	// 文本层视觉参数逐字照抄。
	// PORT-NOTE（素材缺位容忍）：`_loc4_` 底板素材取不到时原文
	// `addChild(_loc4_)` 在 AS3 抛 ArgumentError、气泡整建失败——
	// 生产牧场模块自重符号库、素材恒在。翻译侧为无头/无窗环境
	// （eval 单测无 MaterialLib 注册域）加 null 闸：素材缺位时跳过
	// 底板挂载与其高度回写、气泡本体（文本层）照常构建返回。生产
	// 路径素材恒在非 null，闸不触发、视觉逐字不变）
	private function getFloatTip(param1:String, param2:String = "FloatingWindowBg"):Sprite {
		var _loc3_:Sprite = null;
		var _loc4_:MovieClip = null;
		var _loc5_:Bool = false;
		var _loc6_:TextField = null;
		var _loc7_:TextFormat = null;
		if (!As3.truthy(this.lastTip)) {
			_loc3_ = new Sprite();
			_loc3_.mouseChildren = false;
			_loc3_.mouseEnabled = false;
			_loc4_ = cast MaterialLib.getInstance().getMaterial(param2);
			if (_loc4_ != null) {
				_loc3_.addChild(_loc4_);
			}
			_loc5_ = false;
			if (param1.indexOf("<br") != -1) {
				_loc5_ = true;
			}
			_loc7_ = new TextFormat(null, 14, 8999699, null, null, null, null, null, TextFormatAlign.LEFT);
			_loc7_.leading = _loc5_ ? 3 : 8;
			_loc6_ = new TextField();
			_loc6_.selectable = false;
			_loc6_.defaultTextFormat = _loc7_;
			_loc6_.width = 230;
			_loc6_.x = 45;
			_loc6_.y = _loc5_ ? 3 : 13;
			_loc6_.wordWrap = true;
			_loc6_.multiline = true;
			_loc6_.htmlText = param1;
			if (_loc6_.numLines == 3) {
				_loc6_.y = 13;
			}
			_loc6_.autoSize = TextFieldAutoSize.LEFT;
			_loc3_.addChild(_loc6_);
			if (_loc4_ != null) {
				_loc4_.height = _loc6_.height + 30;
			}
		}
		return _loc3_;
	}

	// MainCommand.as:534-543
	public function debugLock():Void {
		var _loc1_:Array<Dynamic> = this.mainData.userCrop;
		var _loc2_:Int = 0;
		while (_loc2_ < _loc1_.length) {
			trace("id:" + Reflect.field(_loc1_[_loc2_], "cId") + " lock:" + Reflect.field(_loc1_[_loc2_], "lock") + "");
			_loc2_++;
		}
	}

	// MainCommand.as:545-548
	public function welcomeEnd():Void {
		this.taskComp("help");
	}

	// MainCommand.as:550-570
	public function unLockCrop(param1:String, param2:String):Void {
		var _loc3_:String = null;
		trace("解锁操作" + param1);
		if (param2 == "11") {
			_loc3_ = param1 + ":2";
			this.fr.postRequest2("" + this.version + "cgi_farm_set_lock", {
				"crop": _loc3_,
				"type": param2,
				"cId": param1
			}, this.unLockCropFn);
		} else {
			this.fr.postRequest2("cgi_get_repertory", {
				"target": "unlock",
				"cId": param1
			}, this.unLockCropFn);
		}
	}

	// MainCommand.as:572-579
	public function activeHunter(param1:Int):Void {
		var _loc2_:Dynamic = {
			"itemId": param1,
			"action": "active"
		};
		this.fr.postRequest("cgi_active_guard", _loc2_, this.activeHunterFn);
	}

	// MainCommand.as:581-593
	public function validateCode(param1:String):Void {
		var _loc2_:Dynamic = LocalData.lastRequestValue;
		if (As3.truthy(_loc2_)) {
			Reflect.setField(_loc2_, "validatemsg", param1);
		} else {
			_loc2_ = {"validatemsg": param1};
		}
		// 原文调 LocalData.lastRequestFn（静态函数字段）直发——函数字段
		// 调用形态 Haxe 保留（Dynamic 函数值经 Reflect 调用）
		var fn:Dynamic = LocalData.lastRequestFn;
		Reflect.callMethod(null, fn, [LocalData.lastRequestUrl, LocalData.lastRequestValue, LocalData.lastRequestHandle]);
	}

	// MainCommand.as:595-599
	public function getHistoryInfo(param1:Dynamic, param2:String):Void {
		this.historyCallBackFn = param1;
		this.fr.postRequest2("cgi_get_rep_history", {"uId": param2}, this.getHistoryFn);
	}

	// MainCommand.as:601-613
	public function getUserCub():Void {
		if (this.farmData.reloadUserSeed) {
			this.requestStartTime = As3.getTimer();
			this.mainData.userCropLoading = true;
			this.fr.postRequest2("cgi_get_package", null, this.getUserCubFn);
		} else {
			this.getUserCubFn(this.farmData.userSeed);
		}
	}

	// MainCommand.as:615-630
	public function taskComp(param1:String):Bool {
		var _loc2_:Int = 0;
		var ct:Dynamic = TaskData.getInstance().currentTask;
		if (Reflect.field(ct, "taskFlag") == 1 || Reflect.field(ct, "taskId") == 0) {
			_loc2_ = As3.intOf(Reflect.field(ct, "taskId"));
			var _loc3_:Dynamic = Reflect.field(this.taskList, Std.string(_loc2_));
			if (As3.truthy(_loc3_) && Reflect.field(_loc3_, "name") == param1) {
				this.updateTask();
				return true;
			}
			return false;
		}
		return false;
	}

	// MainCommand.as:632-642
	public function getSeedInfo():Void {
		if (this.mainData.seedInfo != null && this.cacheSeedsData != null) {
			this.mainData.seedInfo = cast this.cacheSeedsData;
			return;
		}
		this.mainData.shopSeedLoading = true;
		this.requestStartTime = As3.getTimer();
		this.fr.postRequest2("cgi_get_animals", null, this.getSeedInfoFn);
	}

	// MainCommand.as:644-670（verifyCFTRequest——E4X postUrl.@verifyRequest
	// 手译；`_postValue` 先置 null 再建对象照抄）
	public function verifyCFTRequest(param1:Int, param2:String, param3:Int, param4:Int, param5:Int = 358):Void {
		var _loc6_:String = "";
		_loc6_ = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "postUrl"), "verifyRequest");
		this._postValue = null;
		this._postValue = {
			"tId": param1,
			"thingName": param2,
			"type": param3,
			"number": param4,
			"appid": param5
		};
		var _loc7_:Dynamic = {};
		if (param5 != 353) {
			Reflect.setField(_loc7_, "payitem", param3 * 10000 + param1 + "-" + param4 + "-" + param2);
			this.fr.postRequest(_loc6_, _loc7_, this.diyBuyVerifyFn);
		} else {
			Reflect.setField(_loc7_, "shopType", 10);
			Reflect.setField(_loc7_, "itemType", param3);
			Reflect.setField(_loc7_, "itemId", param1);
			Reflect.setField(_loc7_, "itemNum", param4);
			this.fr.postRequest("cgi_farm_shop_verify", _loc7_, this.diyBuyVerifyFn);
		}
	}

	// MainCommand.as:672-678
	private function updateCache(param1:Dynamic):Void {
		if (As3.truthy(param1)) {
			this.localData.setObject("mc_status_" + Version.value + Reflect.field(this.mainData.host, "uId"), param1, 0, false);
		}
	}

	// MainCommand.as:680-686
	private function upDateStatus(param1:Float):Void {
		var relate:Dynamic = this.mainData.friendStatusRelate;
		if (As3.truthy(Reflect.field(relate, Std.string(As3.intOf(param1))))) {
			cast(Reflect.field(relate, Std.string(As3.intOf(param1))), Friend).setStatus();
		}
	}

	// MainCommand.as:688-692（buyCFTConfirm——E4X postUrl.@cftRequest 手译）
	private function buyCFTConfirm():Void {
		this.cftRequest = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "postUrl"), "cftRequest");
		this.fr.postRequest(this.cftRequest, this.cftPostValue, this.cftBuyDiyFn);
	}

	// MainCommand.as:694-716
	public function buyDiy(param1:Int, param2:String, param3:String, param4:Bool = false, param5:Int = 0, param6:String = "", param7:Int = 0,
			param8:Bool = false):Void {
		var _loc9_:Dynamic = {
			"itemId": param1,
			"skinBool": param2,
			"msgBool": param3,
			"yellow": 0
		};
		if (param4) {
			Reflect.setField(_loc9_, "useFB", true);
		}
		if (param8) {
			Reflect.setField(_loc9_, "yellow", 1);
			this.fr.postRequest("cgi_buy_item", _loc9_, this.buyDiyFn);
			return;
		}
		if (!param4) {
			this.fr.postRequest("cgi_buy_item", _loc9_, this.buyDiyFn);
		}
	}

	// MainCommand.as:718-729
	private function infoWindow(param1:String):Void {
		var _loc2_:WindowEvent = null;
		if (StringUtil.trim(param1) != "") {
			WindowClassLib.register("InfoWindow", InfoWindow);
			_loc2_ = new WindowEvent(WindowEvent.OPEN);
			_loc2_.windowName = "InfoWindow";
			_loc2_.windowArgument = {"text": param1};
			ViewControl.getInstance().dispatchEvent(_loc2_);
		}
	}

	// MainCommand.as:731-737（loadWildShell——E4X wild[0].@loader 手译；
	// 原版 Loader.load 远程 swf——按 CLAUDE.md 资产规则远程模块已本地化，
	// 此通道为野兽壳 swf 加载，调用形态保留）
	private function loadWildShell():Void {
		var _loc1_:Loader = new Loader();
		_loc1_.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onWildComplete);
		var root:Xml = xmlNormalize(INI.getInstance().data);
		var wildUrl:String = "";
		if (root != null) {
			for (w in root.elementsNamed("wild")) {
				wildUrl = w.get("loader") == null ? "" : w.get("loader");
				break;
			}
		}
		var _loc2_:String = GetCropID.addPrefix(wildUrl);
		_loc1_.load(new URLRequest(_loc2_));
	}

	// MainCommand.as:739-764
	private function saleAllFn(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160922", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160922", 0);
		this.mainData.reloadUserCrop = true;
		this.addMoney(param1);
		this.getUserCrop();
		var _loc2_:Bool = Command.getInstance().mainCommand.taskComp("maichu");
		if (_loc2_) {
			return;
		}
		if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
			this.floatWindow(Reflect.field(param1, "direction"));
		} else {
			this.floatWindow("操作成功！");
		}
	}

	// MainCommand.as:766-802（getFloatTipActivity——活动浮动提示气泡，
	// 视觉参数逐字照抄。素材缺位容忍同 getFloatTip 条 PORT-NOTE）
	private function getFloatTipActivity(param1:String):Sprite {
		var _loc2_:Sprite = null;
		var _loc3_:MovieClip = null;
		var _loc4_:Bool = false;
		var _loc5_:TextField = null;
		var _loc6_:TextFormat = null;
		if (!As3.truthy(this.lastTip)) {
			_loc2_ = new Sprite();
			_loc2_.mouseChildren = false;
			_loc2_.mouseEnabled = false;
			_loc3_ = cast MaterialLib.getInstance().getMaterial("FloatingWindowBg");
			if (_loc3_ != null) {
				_loc2_.addChild(_loc3_);
			}
			_loc4_ = false;
			if (param1.indexOf("<br") != -1) {
				_loc4_ = true;
			}
			_loc6_ = new TextFormat(null, 14, 8999699, null, null, null, null, null, TextFormatAlign.LEFT);
			_loc6_.leading = _loc4_ ? 3 : 8;
			_loc5_ = new TextField();
			_loc5_.selectable = false;
			_loc5_.defaultTextFormat = _loc6_;
			_loc5_.width = 220;
			_loc5_.x = 60;
			_loc5_.y = _loc4_ ? 3 : 13;
			_loc5_.wordWrap = true;
			_loc5_.multiline = true;
			_loc5_.htmlText = param1;
			_loc5_.autoSize = TextFieldAutoSize.LEFT;
			_loc2_.addChild(_loc5_);
			if (_loc3_ != null) {
				_loc3_.height = _loc5_.height + 15;
				_loc3_.width = _loc5_.width + 20;
			}
		}
		return _loc2_;
	}

	// MainCommand.as:804-840（timerHandler——每秒动物生长步进。
	// PORT-NOTE（动态读写）：`_loc4_.growTimeNext/growTime/status/...`
	// 的读写在原版是动态对象属性直访——animalData 条目是匿名对象，经
	// Reflect 通道读写（cpp 禁裸写规则）；`--_loc4_.growTimeNext` 与
	// `++_loc4_.growTime` 是读-改-写）
	private function timerHandler(param1:TimerEvent):Void {
		var _loc4_:Dynamic = null;
		var _loc5_:Float = Math.NaN;
		var _loc2_:Array<Dynamic> = this.mainData.animalData;
		if (_loc2_ == null) {
			return;
		}
		if (this.farmlandTimer.currentCount % 35 == 0 && MData.getInstance().toolData.mpData == null) {
			ViewControl.getInstance().dispatchEvent(new Event(MPScene.MAO_PAO));
		}
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_.length) {
			_loc4_ = _loc2_[_loc3_];
			if (_loc4_ != null && !As3.truthy(Reflect.field(_loc4_, "hungry")) && Reflect.field(_loc4_, "status") != FarmData.ANIMAL_SHOUHUO) {
				Reflect.setField(_loc4_, "growTimeNext", As3.intOf(Reflect.field(_loc4_, "growTimeNext")) - 1);
				Reflect.setField(_loc4_, "growTime", As3.intOf(Reflect.field(_loc4_, "growTime")) + 1);
				if (Reflect.field(_loc4_, "growTimeNext") <= 0) {
					if (Reflect.field(_loc4_, "status") == FarmData.ANIMAL_SHENGCHAN) {
						_loc5_ = GetCropID.getChidNum(Reflect.field(_loc4_, "cId"));
						MData.getInstance().productData.addProduct(Reflect.field(_loc4_, "cId"), _loc5_, false, true);
					}
					Reflect.setField(_loc4_, "status", Reflect.field(_loc4_, "statusNext"));
					GetCropID.setNext(_loc4_);
					this.mainData.nextStatusAnimal = _loc4_;
					return;
				}
			}
			_loc3_++;
		}
	}

	// MainCommand.as:842-856
	public function sale(param1:Int, param2:Int, param3:Dynamic = null):Void {
		var _loc4_:Dynamic = {
			"cId": param1,
			"num": param2
		};
		if (param3 != null) {
			this.fr.postRequest("cgi_sale_product", _loc4_, param3);
		} else {
			this.fr.postRequest("cgi_sale_product", _loc4_, this.saleFn);
		}
	}

	// MainCommand.as:858-865
	private function addGameMoney(param1:GameEvent):Void {
		var _loc2_:Dynamic = {};
		Reflect.setField(_loc2_, "money", param1.addMoney);
		this.addMoney(_loc2_);
		this.mainData.reloadUserCrop = true;
		this.farmData.reloadUserSeed = true;
	}

	// MainCommand.as:867-895
	public function getFriendList(param1:Bool = false, param2:Bool = false):Void {
		this.mainData.getFriendListLoading = true;
		if (param1) {
			this.fr.postRequest(INI.getInstance().getPostUrl() + "friend", {"user": param1}, this.getFriendListAndSeverFn);
			return;
		}
		if (this.mainData.friendList != null) {
			this.doFriendListFn(this.mainData.friendList);
			if (param2) {
				this.getFriendStatus();
			}
			return;
		}
		var _loc3_:Array<Dynamic> = cast this.localData.getObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), CommonData.serverTime);
		if (_loc3_ != null && _loc3_.length > 0) {
			this.doFriendListFn(_loc3_);
			if (param2) {
				this.getFriendStatus();
			}
			return;
		}
		this.fr.postRequest(INI.getInstance().getPostUrl() + "friend", {"user": param1}, this.getFriendListAndSeverFn);
	}

	// MainCommand.as:897-907（sendStory——ExternalInterface 出口归
	// QQOutlets（独立部署无宿主不发送，见类头 PORT-NOTE）；fusion2.dialog
	// .sendStory 的对象载荷在 QQOutlets.call 多参通道直传）
	public function sendStory(param1:String, param2:String, param3:String, param4:String = "", param5:String = "进入应用", param6:String = ""):Void {
		QQOutlets.call("fusion2.dialog.sendStory", {
			"title": param1,
			"summary": param2,
			"img": param3,
			"msg": param4,
			"button": param5,
			"source": param6
		});
	}

	// MainCommand.as:909-913
	public function diyRenew(param1:Int):Void {
		var _loc2_:Dynamic = {"id": param1};
		this.fr.postRequest("mod=item&act=renew", _loc2_, this.diyRenewFn);
	}

	// MainCommand.as:915-935
	public function lockCrop(param1:String, param2:String):Void {
		var _loc3_:String = null;
		trace("加操作" + param1);
		if (param2 == "11") {
			_loc3_ = param1 + ":1";
			this.fr.postRequest2("" + this.version + "cgi_farm_set_lock", {
				"crop": _loc3_,
				"type": param2,
				"cId": param1
			}, this.lockCropFn);
		} else {
			this.fr.postRequest2("cgi_get_repertory", {
				"target": "lock",
				"cId": param1
			}, this.lockCropFn);
		}
	}

	// MainCommand.as:937-1031（addPackAnimalFn——放养幼仔应答。PORT-NOTE
	// （动态读写）：`param1.animal[i]["cId"]` 读、`mainData.host["animal1"]
	// +=` 累加、`--_loc11_["amount"]` 减一全经 Reflect 通道；
	// `param1["addExp"] != undefined` 的 AS3 undefined 判位 → hasProp
	// 键存在性 + 非 null 两层（Haxe 无 undefined——缺键与 null 合一））
	private function addPackAnimalFn(param1:Dynamic):Void {
		var _loc2_:Float = Math.NaN;
		var _loc3_:Float = Math.NaN;
		var _loc4_:Int = 0;
		var _loc5_:Dynamic = null;
		var _loc6_:Float = Math.NaN;
		var _loc7_:Float = Math.NaN;
		var _loc8_:Float = Math.NaN;
		var _loc9_:Float = Math.NaN;
		var _loc10_:String = null;
		var _loc11_:Dynamic = null;
		var _loc12_:CommonEvent = null;
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160906", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160906", 0);
		if (Reflect.field(param1, "ecode") == 0) {
			_loc2_ = 0;
			_loc3_ = 0;
			_loc4_ = 0;
			var animals:Array<Dynamic> = cast Reflect.field(param1, "animal");
			while (_loc4_ < animals.length) {
				_loc12_ = new CommonEvent(FarmData.USE_ANIMAL_CUB);
				_loc12_.data = {"cId": Reflect.field(animals[_loc4_], "cId")};
				dispatchEvent(_loc12_);
				if (GetCropID.getHouse(Reflect.field(animals[_loc4_], "cId")) == "窝") {
					_loc2_++;
				} else {
					_loc3_++;
				}
				_loc4_++;
			}
			var host:Dynamic = this.mainData.host;
			Reflect.setField(host, "animal1", As3.floatOf(Reflect.field(host, "animal1")) + _loc2_);
			Reflect.setField(host, "animal2", As3.floatOf(Reflect.field(host, "animal2")) + _loc3_);
			ViewControl.getInstance().dispatchEvent(new Event("animal_change"));
			this.addExp(param1);
			MainData.addPackAnimal = true;
			this.mainData.animalAddArray = Reflect.field(param1, "animal");
			_loc5_ = this.mainData.host;
			_loc6_ = this.mainData.getAnimalNum(As3.floatOf(Reflect.field(_loc5_, "house1")), "窝");
			_loc7_ = this.mainData.getAnimalNum(As3.floatOf(Reflect.field(_loc5_, "house2")), "棚");
			_loc8_ = _loc6_ - As3.floatOf(Reflect.field(_loc5_, "animal1"));
			_loc9_ = _loc7_ - As3.floatOf(Reflect.field(_loc5_, "animal2"));
			_loc10_ = "添加成功。";
			var postData:Dynamic = Reflect.field(param1, "post_data");
			if (GetCropID.getHouse(Reflect.field(postData, "type")) == "窝") {
				if (_loc8_ <= 0) {
					_loc10_ += "<b>窝</b>已经住满了";
				} else if (_loc8_ > 0) {
					_loc10_ += "您还可以放养<b><font color='#ff0000'>" + _loc8_ + "</font></b>只住<b>窝</b>的动物";
				}
			} else if (_loc9_ <= 0) {
				_loc10_ += "<b>棚</b>已经住满了";
			} else if (_loc9_ > 0) {
				_loc10_ += "您还可以放养<b><font color='#ff0000'>" + _loc9_ + "</font></b>只住<b>棚</b>的动物";
			}
			if (this._expAlertTip == false) {
				if (Reflect.field(param1, "addExp") != null && Reflect.field(param1, "addExp") == 0) {
					if (Reflect.field(param1, "direction") != null && Reflect.field(param1, "direction") != "") {
						_loc10_ += "<br>(" + Reflect.field(param1, "direction") + ")";
						this._expAlertTip = true;
					}
				}
			}
			this.floatWindow(_loc10_);
			_loc11_ = this.getSeed(As3.floatOf(Reflect.field(postData, "type")), "9");
			Reflect.setField(_loc11_, "amount", As3.intOf(Reflect.field(_loc11_, "amount")) - 1);
			if (Reflect.field(_loc11_, "amount") <= 0) {
				Cursor.setCursor("CursorArrow");
				this.farmData.reloadUserSeed = true;
			}
		} else {
			this.floatWindow(Reflect.field(param1, "direction"));
		}
	}

	// MainCommand.as:1033-1130（getAllInfoFn——profile/msg/sysmsg 三合一
	// 应答。PORT-NOTE：`for(_loc2_ in param1)` 是动态对象 for-in——键遍历
	// → Reflect.fields；`"profile" in param1["post_data"]` 的 in 运算 →
	// hasProp 键存在性）
	private function getAllInfoFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		var _loc4_:Dynamic = null;
		var _loc5_:Dynamic = null;
		var _loc6_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160919", 0, 14);
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.profileErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
		}
		EventRecorder.recordSueecssEvent("160919", 0);
		if (Reflect.field(param1, "code") == 0 || As3.truthy(Reflect.field(param1, "code")) && As3.truthy(Reflect.field(param1, "code") != 1)) {
			EventRecorder.recordErrorEvent("160919", 0, 14);
			this.mainData.profileErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
			return;
		}
		if (As3.truthy(Reflect.field(param1, "ret")) && Reflect.field(param1, "ret") != 0) {
			ViewControl.getInstance().dispatchEvent(new Event("SystemMsgLoadFailed"));
			this.mainData.profileLoading = false;
			return;
		}
		this.mainData.profileLoading = false;
		var postData:Dynamic = Reflect.field(param1, "post_data");
		if (Reflect.field(postData, "profile") == 1) {
			MainData.loadedProfile = true;
		}
		if (Reflect.field(postData, "msg") == 1) {
			MainData.loadedMsg = true;
		}
		if (As3.truthy(As3.hasProp(postData, "appid")) && As3.eqString(Reflect.field(postData, "appid"), "358")) {
			MainData.loadedSystemMsg = true;
		}
		for (_loc2_ in Reflect.fields(param1)) {
			if (As3.hasProp(postData, "profile")) {
				if (Reflect.field(postData, "profile") == 1 && _loc2_ != "log") {
					Reflect.setField(this.profile, _loc2_, Reflect.field(param1, _loc2_));
				}
			} else {
				Reflect.setField(this.profile, _loc2_, Reflect.field(param1, _loc2_));
			}
		}
		this.mainData.profile = this.profile;
		if (this.isFirstLoadSysMsg) {
			this.isFirstLoadSysMsg = false;
			_loc4_ = {};
			this.mainData.profileLoading = true;
			Reflect.setField(_loc4_, "uin", Reflect.field(MData.getInstance().mainData.host, "uin"));
			Reflect.setField(_loc4_, "opuin", Reflect.field(MData.getInstance().mainData.host, "uin"));
			Reflect.setField(_loc4_, "appid", "358");
			Reflect.setField(_loc4_, "msgnum", "300");
			this.fr.postRequest2("" + Version.value + "sysmsg_select", _loc4_, this.getAllInfoFn);
		}
		if (MainData.loadedProfile && Reflect.field(postData, "profile") == 1) {
			this.clearLogFn({"ecode": 0});
			_loc5_ = {};
			Reflect.setField(_loc5_, "appid", 358);
			Reflect.setField(_loc5_, "feedsnum", 500);
			Reflect.setField(_loc5_, "isfeeds", 1);
			Reflect.setField(_loc5_, "log", 1);
			if (this.isMaster) {
				Reflect.setField(_loc5_, "uin", Reflect.field(MData.getInstance().mainData.host, "uin"));
				Reflect.setField(_loc5_, "opuin", Reflect.field(MData.getInstance().mainData.host, "uin"));
			} else {
				Reflect.setField(_loc5_, "uin", MData.getInstance().mainData.currentUserUin);
				Reflect.setField(_loc5_, "opuin", MData.getInstance().mainData.currentUserUin);
			}
			_loc6_ = "" + Version.value + "hydra_feeds_select";
			if (Version.value == "") {
				_loc6_ = "hydra_feeds_select";
				Reflect.setField(_loc5_, "uin", Reflect.field(Reflect.field(param1, "user"), "xystr"));
				Reflect.setField(_loc5_, "opuin", Reflect.field(Reflect.field(param1, "user"), "xystr"));
			}
			this.fr.postRequest2(_loc6_, _loc5_, this.logFn);
			this.isLogLoading = true;
		}
	}

	// MainCommand.as:1132-1146
	public function searchFriend(param1:String = ""):Void {
		if (param1 != "") {
			this.mainData.searchFriendValue = param1;
			if (this.mainData.showFriendPage > this.mainData.showFriendSum) {
				this.mainData.showFriendPage = 1;
				this.pageHandler();
				return;
			}
		}
		this.mainData.searchFriendValue = param1;
		this.pageHandler();
	}

	// MainCommand.as:1148-1156
	private function levelUpFn(param1:Dynamic):Void {
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160912", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160912", 0);
		this.addLevelReward({"levelUp": param1});
	}

	// MainCommand.as:1158-1172
	public function alertWindow(param1:String, param2:String, param3:Bool = false):Void {
		var _loc4_:WindowEvent = null;
		if (StringUtil.trim(param2) != "") {
			_loc4_ = new WindowEvent(WindowEvent.OPEN);
			_loc4_.windowName = "AlertWindow";
			_loc4_.windowArgument = {
				"type": param1,
				"text": param2,
				"textLinkHandle": param3
			};
			ViewControl.getInstance().dispatchEvent(_loc4_);
		}
	}

	// MainCommand.as:1174-1195
	private function qqBuyToolFn(param1:Dynamic):Void {
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160909", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160909", 0);
		var _loc2_:Dynamic = {};
		if (Reflect.field(param1, "code") == 0) {
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "direction", "购买成功");
			Reflect.setField(_loc2_, "type", this.preBuyToolType);
			MData.getInstance().farmData.reloadUserSeed = true;
		} else {
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "msg"));
		}
		this.buyToolFn(_loc2_);
	}

	// MainCommand.as:1197-1237（doFriendListFn——好友排序落表。PORT-NOTE：
	// `_loc2_.sort(this.friendSort)` 是比较器排序——Haxe Array.sort 收
	// (a,b)->Int，friendSort 返 Float（原文 Number）——比较器返回非 Int
	// 时 Haxe 按符号用，桥接 lambda 转 Int；`delete _loc2_[i]["userId"]`
	// → Reflect.deleteField）
	private function doFriendListFn(param1:Dynamic):Void {
		var _loc3_:Int = 0;
		var _loc4_:Float = Math.NaN;
		if (param1 == null) {
			return;
		}
		this.mainData.getFriendListLoading = false;
		var _loc2_:Array<Dynamic> = cast param1;
		_loc3_ = 0;
		while (_loc3_ < _loc2_.length) {
			_loc4_ = As3.floatOf(Reflect.field(_loc2_[_loc3_], "uId"));
			if (_loc4_ == As3.floatOf(Reflect.field(this.mainData.host, "uId"))) {
				Reflect.setField(_loc2_[_loc3_], "me", true);
				Reflect.setField(_loc2_[_loc3_], "exp", Reflect.field(this.mainData.host, "exp"));
				Reflect.setField(_loc2_[_loc3_], "money", Reflect.field(this.mainData.host, "money"));
			} else {
				Reflect.setField(_loc2_[_loc3_], "me", false);
			}
			_loc3_++;
		}
		var self:MainCommand = this;
		_loc2_.sort(function(a:Dynamic, b:Dynamic):Int {
			var r:Float = self.friendSort(a, b);
			return r < 0 ? -1 : (r > 0 ? 1 : 0);
		});
		_loc3_ = 0;
		while (_loc3_ < _loc2_.length) {
			Reflect.setField(_loc2_[_loc3_], "sort", _loc3_ + 1);
			if (As3.hasProp(_loc2_[_loc3_], "userId")) {
				Reflect.setField(_loc2_[_loc3_], "uId", Reflect.field(_loc2_[_loc3_], "userId"));
				Reflect.deleteField(_loc2_[_loc3_], "userId");
			}
			_loc3_++;
		}
		this.mainData.friendList = _loc2_;
		this.pageHandler();
	}

	// MainCommand.as:1239-1250
	public function addLevelReward(param1:Dynamic):Void {
		if (As3.hasProp(param1, "levelUp") && Reflect.field(param1, "levelUp") != null && Reflect.field(param1, "levelUp") != false) {
			this.mainData.levelReward = Reflect.field(param1, "levelUp");
			var levelUp:Dynamic = Reflect.field(param1, "levelUp");
			this.addReward(cast Reflect.field(levelUp, "item"));
			if (As3.truthy(As3.hasProp(levelUp, "vipItem")) && Reflect.field(levelUp, "vipItem") != false) {
				this.addReward(cast Reflect.field(levelUp, "vipItem"));
			}
		}
	}

	// MainCommand.as:1252-1260
	public function getToolsInfo():Void {
		if (this.mainData.toolsInfo != null) {
			return;
		}
		this.mainData.shopToolLoading = true;
		this.fr.postRequest2("cgi_get_food", null, this.getToolsInfoFn);
	}

	// MainCommand.as:1262-1316（getCropsMaterial——缺素材动物 swf 按需
	// 加载。PORT-NOTE(for-each)：两处 `for each` 值遍历——数组 for each
	// 按下标循环、对象 for each 按 Reflect.fields 值遍历）
	public function getCropsMaterial(param1:Dynamic, param2:Dynamic, param3:Dynamic):Void {
		var _loc7_:Dynamic = null;
		var _loc8_:String = null;
		var _loc9_:String = null;
		var _loc10_:String = null;
		var _loc11_:String = null;
		var _loc12_:String = null;
		var _loc4_:Array<Dynamic> = cast Reflect.field(param1, "animal");
		var _loc5_:Array<Dynamic> = [];
		var _loc6_:Dynamic = {};
		if (_loc4_ != null) {
			for (_loc7_ in _loc4_) {
				if (As3.hasProp(_loc7_, "cId")) {
					_loc9_ = Reflect.field(_loc7_, "cId");
					if (As3.truthy(_loc9_)) {
						_loc10_ = "Animal_" + _loc9_ + "_1";
						if (MaterialLib.getInstance().getClass(_loc10_) == null) {
							_loc11_ = GetCropID.getSwfUrl() + "main/animal/";
							_loc12_ = GetCropID.getAnimalV(_loc9_);
							if (_loc12_ != "") {
								Reflect.setField(_loc6_, _loc9_, _loc11_ + "a" + _loc9_ + ".swf" + "?v=" + _loc12_);
							} else {
								Reflect.setField(_loc6_, _loc9_, _loc11_ + "a" + _loc9_ + ".swf");
							}
						}
					}
				}
			}
		}
		for (key in Reflect.fields(_loc6_)) {
			_loc8_ = Reflect.field(_loc6_, key);
			_loc5_.push(_loc8_);
		}
		if (_loc5_.length > 0) {
			if (this.cropsLoader != null) {
				this.cropsLoader.removeEventListener(mc.view.CropLoader.ITEM_COMPLETE, param3);
				this.cropsLoader = null;
			}
			this.cropsLoader = new mc.view.CropLoader();
			this.cropsLoader.addEventListener(mc.view.CropLoader.ITEM_COMPLETE, param3);
			this.cropsLoader.load(_loc5_, true);
		} else {
			var fn:Dynamic = param2;
			Reflect.callMethod(null, fn, []);
		}
	}

	// MainCommand.as:1318-1342（onFloatWindowComplete——浮动提示收尾淡出。
	// PORT-NOTE(TweenLite)：onComplete 闭包原文逐字——TweenLite 是
	// greensock 移植件（issue #87 已译），构造直传）
	private function onFloatWindowComplete(param1:Sprite, param2:Int, param3:TweenLite):Void {
		var tip:Sprite = param1;
		var timeId:Int = param2;
		var eff:TweenLite = param3;
		if (As3.truthy(tip)) {
			// 弹层宿主缺位容忍同 floatWindow 条 PORT-NOTE（shim.PopupHost）
			if (shim.PopupHost.available) {
				PopUpManager.removePopUp(tip);
			}
		}
		this.lastTip = null;
		eff = null;
		if (As3.truthy(timeId)) {
			As3.clearTimeout(timeId);
		}
		var endff:TweenLite = null;
		endff = new TweenLite(tip, 0.3, {
			"alpha": 0,
			"y": tip.y - 100,
			"onComplete": function():Void {
				endff = null;
			}
		});
	}

	// MainCommand.as:1344-1357
	private function getVipReturnPackageFn(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160927", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160927", 0);
		if (!(As3.hasProp(param1, "code") && Reflect.field(param1, "code") == 1)) {
			return;
		}
		MainData.vipReturnGift = true;
		this.mainData.VipReturnPackage = param1;
	}

	// MainCommand.as:1359-1371
	public function getUserCrop():Void {
		if (this.mainData.reloadUserCrop) {
			this.requestStartTime = As3.getTimer();
			this.mainData.userCropLoading = true;
			this.fr.postRequest2("cgi_get_repertory?target=animal", null, this.getUserCropFn);
		} else {
			this.getUserCropFn(this.mainData.userCrop);
		}
	}

	// MainCommand.as:1373-1375（getMarkListFromJs——原文空方法照抄）
	public function getMarkListFromJs(param1:Dynamic, param2:String = "0"):Void {}

	// MainCommand.as:1377-1397
	private function setHunter(param1:Dynamic):Void {
		if (As3.truthy(param1)) {
			this.mainData.hunter = {
				"id": Reflect.field(param1, "id"),
				"name": Reflect.field(param1, "name"),
				"t": Reflect.field(param1, "striketime"),
				"used": 1
			};
		} else {
			this.mainData.hunter = {
				"id": 1,
				"name": "",
				"t": 0,
				"used": 0
			};
		}
	}

	// MainCommand.as:1399-1458
	private function lockCropFn(param1:Dynamic):Void {
		var _loc2_:Bool = false;
		var _loc3_:Array<Dynamic> = null;
		var _loc4_:Int = 0;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160901", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160901", 0);
		trace("lock");
		this.debugLock();
		if (this.checkErrorReturn(param1)) {
			return;
		}
		if (As3.truthy(Reflect.field(param1, "code"))) {
			var postData:Dynamic = Reflect.field(param1, "post_data");
			if (As3.truthy(As3.hasProp(postData, "type")) && As3.eqString(Reflect.field(postData, "type"), "11")) {
				_loc2_ = true;
			} else {
				_loc2_ = false;
			}
			_loc3_ = _loc2_ ? this.mainData.userMaterial : this.mainData.userCrop;
			_loc4_ = 0;
			while (_loc4_ < _loc3_.length) {
				if (As3.eqString(Reflect.field(_loc3_[_loc4_], "cId"), Std.string(Reflect.field(postData, "cId")))
					|| Reflect.field(_loc3_[_loc4_], "cId") == Reflect.field(postData, "cId")) {
					if (_loc2_) {
						Reflect.setField(_loc3_[_loc4_], "isLock", 1);
					} else {
						Reflect.setField(_loc3_[_loc4_], "lock", 1);
					}
					if (_loc2_) {
						this.mainData.userMaterial = _loc3_;
					} else {
						this.mainData.userCrop = _loc3_;
					}
					break;
				}
				_loc4_++;
			}
			this.mainData.lockCropData = {
				"lock": 1,
				"cId": Reflect.field(postData, "cId"),
				"type": Reflect.field(param1, "type")
			};
		}
		this.debugLock();
	}

	// MainCommand.as:1460-1488（setItems——装饰落位与窝棚等级回写。
	// PORT-NOTE：`param1["1"]["id"]` 链读全经 Reflect；`_loc2_["1"]` 缺键
	// 时原版 TypeError，生产必有 "1" 键背景件）
	public function setItems(param1:Dynamic):Void {
		this.mainData.items = param1;
		if (this.mainData.me) {
			Reflect.setField(this.mainData.host, "house1", 0);
			Reflect.setField(this.mainData.host, "house2", 0);
			if (As3.hasProp(param1, "2")) {
				Reflect.setField(this.mainData.host, "house1", Std.string(Reflect.field(Reflect.field(param1, "2"), "lv")));
			}
			if (As3.hasProp(param1, "3")) {
				Reflect.setField(this.mainData.host, "house2", Std.string(Reflect.field(Reflect.field(param1, "3"), "lv")));
			}
		}
		ViewControl.getInstance().dispatchEvent(new Event("animal_change"));
		this.mainData.userMCBg = Reflect.field(Reflect.field(param1, "1"), "id");
		this.mainData.grassSkin = Reflect.field(Reflect.field(param1, "1"), "skin");
		this.mainData.grassMp = Reflect.field(Reflect.field(param1, "1"), "msg");
		this.updateGrassCutter();
		if (this.mainData.grassMp == "1") {
			if (GetCropID.mpXmlIsNull() && GetCropID._loading == false) {
				GetCropID.getMPXMl();
			}
		}
	}

	// MainCommand.as:1490-1497
	private function enforceMillFn(param1:Dynamic):Void {
		if (param1 != null && Reflect.field(param1, "ret") != null) {
			this.mainData.millOpened = As3.parseInt(Reflect.field(param1, "ret")) == 100 ? true : false;
		}
		this.mainData.dispatchEvent(new Event("refreshMillIcon"));
	}

	// MainCommand.as:1499-1515
	public function getUserMaterial():Void {
		if (this.mainData.reloadUserMaterial) {
			this.requestStartTime = As3.getTimer();
			this.mainData.userMaterialLoading = true;
			this.fr.postRequest2("" + this.version + "cgi_farm_getusercrop", null, this.getUserMaterialFn);
		} else if (mc.api.WildData.reloadCrystal) {
			this.fr.postRequest2(GetCropID.getCommonUrlNc() + "cgi_farm_get_usercrystal", {"type": 9}, this.crystalFn);
		} else {
			this.getUserMaterialFn(this._tempMaterial);
		}
	}

	// MainCommand.as:1517-1534
	public function run():Void {
		var _loc1_:Array<Dynamic> = null;
		this.requestStartTime = As3.getTimer();
		if (As3.truthy(LocalData.parameters)) {
			_loc1_ = Reflect.field(LocalData.parameters, "loadedInfo");
			Reflect.setField(_loc1_, "newitem", 2);
		}
		if (LocalData.mode == "qzone") {
			this.fr.postRequest2("cgi_enter", _loc1_, this.runFn);
		} else {
			this.fr.postRequest2("cgi_enter", _loc1_, this.runFn);
		}
	}

	// MainCommand.as:1536-1542
	public function getVipReturnGifts():Void {
		var _loc1_:Dynamic = {};
		Reflect.setField(_loc1_, "opt", 0);
		Reflect.setField(_loc1_, "isfarm", 0);
		this.fr.postRequest("cgi_return_gift", _loc1_, this.getVipReturnPackageFn);
	}

	// MainCommand.as:1544-1564（updateHeadList——JSProxy.getHeadList 出口
	// 走 shim 签名；qzone 门控照抄）
	private function updateHeadList():Void {
		var _loc1_:Array<Dynamic> = null;
		var _loc2_:Int = 0;
		var _loc3_:Array<Dynamic> = null;
		var _loc4_:Int = 0;
		if (Version.value == "qzone") {
			_loc1_ = this.mainData.showFriendList;
			_loc2_ = As3.intOf(this.mainData.showFriendList.length);
			_loc3_ = [];
			_loc4_ = 0;
			while (_loc4_ < _loc2_) {
				_loc3_.push(Reflect.field(_loc1_[_loc4_], "uin"));
				_loc4_++;
			}
			JSProxy.getHeadList(_loc3_, 25, this.setHeadList);
			this.getMarkListFromJs(this.setMarkList);
		}
	}

	// MainCommand.as:1566-1638（getCropStatusAllFn——进棚应答全景落位。
	// PORT-NOTE：`param1["research"]["den"]` 等链读全经 Reflect；
	// userFarmData 整体赋值照抄——animalData setter 的 serial 键位语义
	// 在 MainData 侧已按字节码核实充身）
	private function getCropStatusAllFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		var _loc4_:Dynamic = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
			}
			if (_loc3_ == "system") {
				this.alertWindow("error", Reflect.field(param1, "errorContent"));
			}
			this.mainData.userChanging = false;
			EventRecorder.recordErrorEvent(EventRecorder.MC_ENTER, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
			RequestManager.getInstance().addUin(Reflect.field(Reflect.field(param1, "post_data"), "uId"));
			return;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_ENTER, As3.getTimer() - this.requestStartTime);
		LocalData.playingAnimation = false;
		this.mainData.userChanging = false;
		var _loc2_:ResearchModel = ResearchModel.gi();
		_loc2_.UpdataW = Reflect.field(Reflect.field(param1, "research"), "den");
		_loc2_.UpdataP = Reflect.field(Reflect.field(param1, "research"), "shed");
		_loc2_.UpdataW2 = cast Reflect.field(Reflect.field(param1, "researchext"), "den");
		_loc2_.UpdataP2 = cast Reflect.field(Reflect.field(param1, "researchext"), "shed");
		_loc2_.DenShedLevel = {
			"den": Reflect.field(Reflect.field(Reflect.field(param1, "items"), "2"), "lv"),
			"shed": Reflect.field(Reflect.field(Reflect.field(param1, "items"), "3"), "lv")
		};
		_loc2_.bgLv = Reflect.field(Reflect.field(param1, "items"), "1");
		this.setServerTime(Reflect.field(param1, "serverTime"));
		this.checkParade(param1);
		RequestManager.getInstance().resetUin(Reflect.field(Reflect.field(param1, "post_data"), "uId"));
		if (this.setUserData != null) {
			_loc4_ = this.mainData.currentUser;
			Reflect.setField(_loc4_, "exp", Reflect.field(Reflect.field(param1, "user"), "exp"));
			Reflect.setField(_loc4_, "headPic", Reflect.field(this.setUserData, "headPic"));
			Reflect.setField(_loc4_, "uId", Reflect.field(this.setUserData, "uId"));
			Reflect.setField(_loc4_, "uin", Reflect.field(this.setUserData, "uin"));
			Reflect.setField(_loc4_, "userName", Reflect.field(this.setUserData, "userName"));
			Reflect.setField(_loc4_, "yellowlevel", Reflect.field(this.setUserData, "yellowlevel"));
			Reflect.setField(_loc4_, "yellowstatus", Reflect.field(this.setUserData, "yellowstatus"));
			Reflect.setField(_loc4_, "money", Reflect.field(this.setUserData, "money"));
			Reflect.setField(_loc4_, "moralexp", Reflect.field(Reflect.field(param1, "user"), "moralexp"));
			if (Reflect.field(_loc4_, "uId") == Reflect.field(this.mainData.host, "uId")) {
				Reflect.setField(_loc4_, "me", true);
				if (As3.truthy(Reflect.field(Reflect.field(param1, "user"), "money"))) {
					Reflect.setField(this.mainData.host, "money", Reflect.field(Reflect.field(param1, "user"), "money"));
				}
				if (As3.truthy(Reflect.field(Reflect.field(param1, "user"), "exp"))) {
					Reflect.setField(this.mainData.host, "exp", Reflect.field(Reflect.field(param1, "user"), "exp"));
				}
				this.mainData.host = LipiUtil.clone(this.mainData.host);
			} else {
				Reflect.setField(_loc4_, "me", false);
			}
			this.mainData.currentUser = _loc4_;
			GameProxy.getInstance().currentUser = _loc4_;
		}
		this.mainData.userFarmData = param1;
		this.unread(Reflect.field(param1, "a"), Reflect.field(param1, "b"), Reflect.field(param1, "c"), Reflect.field(param1, "d"));
		this.setUserFarm(param1);
		this.checkAndReportSteal(Reflect.field(param1, "stealflag"));
	}

	// MainCommand.as:1640-1661
	private function diyBuyVerifyFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = {};
		if (As3.hasProp(param1, "code")) {
			EventRecorder.recordSueecssEvent("160931", 0);
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "postValue", this._postValue);
			if (As3.hasProp(param1, "open") && As3.eqString(Reflect.field(param1, "open"), "1")) {
				Reflect.setField(_loc2_, "open", Reflect.field(param1, "open"));
			}
		} else if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160931", 0, 14);
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "errorType", Reflect.field(param1, "errorType"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "errorContent"));
		}
		this.returnFn(_loc2_);
	}

	// MainCommand.as:1663-1667
	public function sortBy(param1:String):Void {
		this.mainData.sortField = param1;
		this.doFriendListFn(this.mainData.friendList);
	}

	// MainCommand.as:1669-1705（getCropStatus——"cgi_enter?" 的 mod 串
	// **带问号照抄**（原版如此）；setTimeout(this.alertWindow,120,"tip",
	// is403) 带参定时——As3.setTimeout 只收零参函数，闭包捕获等价）
	public function getCropStatus(param1:String = "0", param2:Bool = true):Void {
		var is403:String = null;
		var ownerId:String = param1;
		var useloading:Bool = param2;
		if (ownerId != "0" && ownerId != Reflect.field(this.mainData.host, "uId")) {
			try {
				is403 = FeartureManager.enterMod();
				if (As3.truthy(is403)) {
					var captured:String = is403;
					var self:MainCommand = this;
					As3.setTimeout(function():Void {
						self.alertWindow("tip", captured);
					}, 120);
					return;
				}
			} catch (e:Dynamic) {}
		}
		if (MainCommand.requestUID != ownerId) {
			RequestManager.getInstance().resetAction(RequestManager.ENTER);
			MainCommand.requestUID = ownerId;
		}
		this.requestStartTime = As3.getTimer();
		if (useloading) {
			this.mainData.userChanging = true;
		}
		this.fr.postRequest2("cgi_enter?", {
			"uId": ownerId,
			"flag": 1,
			"newitem": 2
		}, this.getCropStatusAllFn, RequestManager.ENTER);
		Command.getInstance().farmCommand.isShouhuo = false;
	}

	// MainCommand.as:1707-1724
	private function getToolsInfoFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160903", 0, 14);
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.shopToolErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
		}
		EventRecorder.recordSueecssEvent("160903", 0);
		this.mainData.shopToolLoading = false;
		var _loc2_:Array<Dynamic> = [];
		this.mainData.toolsInfo = _loc2_.concat(cast param1);
	}

	// MainCommand.as:1726-1733
	public function saleMaterial(param1:Int, param2:Int):Void {
		var _loc3_:Dynamic = {
			"cId": param1,
			"number": param2
		};
		this.fr.postRequest("" + this.version + "repertory&act=sale", _loc3_, this.saleFn);
	}

	// MainCommand.as:1735-1758
	private function crystalFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160899", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160899", 0);
		if (Reflect.field(param1, "ecode") == 0) {
			this.mainData.reloadUserMaterial = false;
			this.mainData.userMaterialLoading = false;
			mc.api.WildData.reloadCrystal = false;
			this._tempCrystal = cast Reflect.field(param1, "info");
			this.mainData.UserCrystal = Reflect.field(param1, "info");
			_loc2_ = [];
			_loc2_ = this._tempMaterial.concat(this._tempCrystal);
			this.mainData.userMaterial = _loc2_;
		} else {
			this.mainData.userMaterialErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
		}
	}

	// MainCommand.as:1760-1767
	public function addMoney(param1:Dynamic):Void {
		if (As3.hasProp(param1, "money") && Reflect.field(param1, "money") != 0) {
			Reflect.setField(this.mainData.host, "money", As3.floatOf(Reflect.field(this.mainData.host, "money")) + As3.intOf(Reflect.field(param1, "money")));
			this.mainData.addMoney = Reflect.field(param1, "money");
		}
	}

	// MainCommand.as:1769-1772
	public function getCdKey(param1:Dynamic):Void {
		this.fr.postRequest("mod=market&act=change", param1, this.getCdKeyFn);
	}

	// MainCommand.as:1774-1780（onWildComplete——野兽壳 swf 加载完成；
	// MaterialLib.push + getClass 实例化通道照抄。PORT-NOTE：`_wildShell`
	// 是野兽模块外部类实例，initConfig 调用走 Reflect——类型不在编译闭包）
	private function onWildComplete(param1:Event):Void {
		MaterialLib.getInstance().push(cast(param1.target, openfl.display.LoaderInfo).applicationDomain);
		var _loc2_:Class<Dynamic> = MaterialLib.getInstance().getClass("wild.com.Shell.WildShell");
		this._wildShell = Type.createInstance(_loc2_, []);
		Reflect.callMethod(this._wildShell, Reflect.field(this._wildShell, "initConfig"), [this._beastapi]);
	}

	// MainCommand.as:1782-1792
	public function register():Void {
		if (LocalData.mode == "qzone") {
			this.fr.postRequest("cgi_register", null, this.openVipToMcFn);
		} else {
			this.fr.postRequest("cgi_register", null, this.openVipToMcFn);
		}
	}

	// MainCommand.as:1794-1815
	public function getFriendStatus():Void {
		var _loc3_:String = null;
		this.mainData.getFriendListLoading = true;
		var _loc1_:String = "";
		var _loc2_:Dynamic = As3.or(this._friends,
			this.localData.getObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), CommonData.serverTime));
		if (!As3.truthy(_loc2_)) {
			this.mainData.getFriendListLoading = false;
			return;
		}
		var arr:Array<Dynamic> = cast _loc2_;
		// 原文 `for(_loc3_ in _loc2_)` 数组 for-in 索引语义
		var i:Int = 0;
		while (i < arr.length) {
			_loc3_ = Std.string(i);
			_loc1_ += Std.string(As3.or(Reflect.field(arr[i], "userId"), Reflect.field(arr[i], "uId"))) + "|";
			i++;
		}
		this.requestStartTime = As3.getTimer();
		this.fr.postRequest2("cgi_get_Exp", {
			"uidlist": _loc1_,
			"optflag": 1,
			"expflag": 0
		}, this.getExpFn);
	}

	// MainCommand.as:1817-1829
	private function onMoneyBack(param1:Dynamic):Void {
		ViewControl.getInstance().dispatchEvent(new Event("get_money_ok"));
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160916", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160916", 0);
		this.alertWindow("success", Reflect.field(param1, "direction"));
		this.farmData.reloadUserSeed = true;
		this.addMoney(param1);
	}

	// MainCommand.as:1831-1834
	public function getPackageEnd():Void {
		this.fr.postRequest("cgi_accept_gift", null, this.getPackageEndFn);
	}

	// MainCommand.as:1836-1842
	private function setServerTime(param1:Dynamic):Void {
		if (As3.truthy(param1) && As3.truthy(Reflect.field(param1, "time"))) {
			CommonData.serverTime = Reflect.field(param1, "time");
		}
	}

	// MainCommand.as:1844-1924（runFn——进场应答。PORT-NOTE(sendToURL/
	// Security.loadPolicyFile)：测速上报与跨域策略加载归 QQOutlets 出口
	// 族（独立部署无宿主不发送；Security.loadPolicyFile("") 原版空串调用
	// 在 openfl 无意义，出口 no-op 等价）。E4X version.@loginurl 手译）
	private function runFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		var _loc3_:ResearchModel = null;
		var _loc4_:URLRequest = null;
		if (LocalData.loginFlag == false) {
			this.mainData.runError = LocalData.loginTxt;
			return;
		}
		if (As3.hasProp(param1, "errorType")) {
			if (As3.eqString(Reflect.field(param1, "errorCode"), "-10001")) {
				this.mainData.runError = "尊敬的用户：您还没有注册QQ牧场，<a href='event:noreg'><u><font color='#ff6600'>点这里注册。</font></u></a>";
				return;
			}
			if (As3.eqString(Reflect.field(param1, "errorType"), "session")) {
				_loc2_ = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "version"), "loginurl");
				this.mainData.runError = "登录超时，请重新登录。";
				EventRecorder.recordErrorEvent(EventRecorder.MC_ENTER, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_SESSION);
			} else {
				EventRecorder.recordErrorEvent(EventRecorder.MC_ENTER, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
				this.mainData.runError = "尊敬的用户：由于您当前网络不稳定，导致QQ牧场无法进入，请稍后重试。";
			}
		} else {
			var speedInfo:Array<Dynamic> = cast Reflect.field(LocalData.parameters, "speedInfo");
			speedInfo[2] = As3.getTimer();
			trace("server return time :" + As3.getTimer());
			if (As3.intOf(Math.random() * 30) == 0) {
				_loc4_ = new URLRequest("nmc.php?");
				_loc4_.data = Reflect.field(LocalData.parameters, "speedInfo");
				QQOutlets.sendToURL(_loc4_);
			}
			trace("render over time2:" + As3.getTimer());
			// flash.system.Security.loadPolicyFile("") ×2 原文照抄——openfl
			// 无跨域策略文件语义，出口 no-op（独立部署无宿主域）
			EventRecorder.recordSueecssEvent(EventRecorder.MC_ENTER, As3.getTimer() - this.requestStartTime);
			_loc3_ = ResearchModel.gi();
			_loc3_.UpdataW = Reflect.field(Reflect.field(param1, "research"), "den");
			_loc3_.UpdataP = Reflect.field(Reflect.field(param1, "research"), "shed");
			_loc3_.UpdataW2 = cast Reflect.field(Reflect.field(param1, "researchext"), "den");
			_loc3_.UpdataP2 = cast Reflect.field(Reflect.field(param1, "researchext"), "shed");
			_loc3_.DenShedLevel = {
				"den": Reflect.field(Reflect.field(Reflect.field(param1, "items"), "2"), "lv"),
				"shed": Reflect.field(Reflect.field(Reflect.field(param1, "items"), "3"), "lv")
			};
			_loc3_.bgLv = Reflect.field(Reflect.field(param1, "items"), "1");
			this.setServerTime(Reflect.field(param1, "serverTime"));
			this.mainData.runComp = true;
			Reflect.setField(Reflect.field(param1, "user"), "pf", 1);
			this.setHostUser(Reflect.field(param1, "user"));
			this.setTask(Reflect.field(param1, "task"));
			this.mainData.houseChangeData = Reflect.field(param1, "wp");
			if (As3.truthy(Reflect.field(param1, "wp")) && As3.truthy(Reflect.field(Reflect.field(param1, "wp"), "content"))) {
				this.infoWindow(Reflect.field(Reflect.field(param1, "wp"), "content"));
			}
			MainData.gift = Reflect.field(param1, "d");
			MainData.isNewUser = Reflect.field(param1, "d");
			if (LocalData.useExpressUser) {
				this.setUser(LocalData.expressUser);
				LocalData.useExpressUser = false;
				this.mainData.runComp = true;
			} else {
				this.mainData.userFarmData = param1;
				this.mainData.runComp = true;
				this.setUserFarm(param1);
			}
			_loc3_.openFirstBox();
			ModuleManager.checkSubModule();
		}
	}

	// MainCommand.as:1926-1957（buyToolFn——`param1.money = -param1.money`
	// 动态键取负照抄：money 线形是正成本，客户端取负后入账即扣减）
	public function buyToolFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		if (Reflect.field(param1, "code") == 0) {
			EventRecorder.recordSueecssEvent("160908", 0);
			MData.getInstance().farmData.reloadUserSeed = true;
			Reflect.setField(param1, "money", -As3.floatOf(Reflect.field(param1, "money")));
			this.addMoney(param1);
			if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
				this.alertWindow("error", Reflect.field(param1, "direction"));
			} else {
				this.alertWindow("success", "购买成功");
			}
		} else if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
			this.alertWindow("error", Reflect.field(param1, "direction"));
		}
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160908", 0, 14);
			_loc2_ = Reflect.field(param1, "errorType");
			if (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
			}
		}
	}

	// MainCommand.as:1959-2089（onInGameBuySuccess——Q 点购物成功回环。
	// PORT-NOTE：`MainData.inGameBuyType == "DIY"` 等字符串直比——静态
	// 字段是 String 槽，原样；inGameBuyObject 键读全 Reflect）
	private function onInGameBuySuccess(param1:Dynamic):Void {
		var _loc3_:Dynamic = null;
		var _loc4_:Dynamic = null;
		var _loc5_:ResearchEvent = null;
		this.mainData.reloadUserItems = true;
		this.farmData.reloadUserSeed = true;
		var _loc2_:ResearchModel = ResearchModel.gi();
		if (MainData.inGameBuyType == "DIY") {
			this.addExp({"addExp": Reflect.field(MainData.inGameBuyObject, "exp")});
			_loc3_ = this.mainData.items;
			Reflect.setField(Reflect.field(_loc3_, "1"), "id", Reflect.field(MainData.inGameBuyObject, "itemID"));
			this.mainData.items = _loc3_;
			this.mainData.reloadUserItems = true;
			EventRecorder.recordSueecssEvent(EventRecorder.SUCCESS_BUYZS, As3.getTimer() - this.buyTime, null, 10);
		} else if (MainData.inGameBuyType == "Item") {
			MData.getInstance().farmData.reloadUserSeed = true;
			if (Reflect.field(MainData.inGameBuyObject, "itemType") == 5) {
				Command.getInstance().mainCommand.getCropStatus("0", false);
			}
			EventRecorder.recordSueecssEvent(EventRecorder.SUCCESS_BUYDJ, As3.getTimer() - this.buyTime, null, 10);
		} else if (MainData.inGameBuyType == "UpdateDenAndShed") {
			if (As3.hasProp(_loc2_.DenShedLevel, "shed") && Reflect.field(_loc2_.DenShedLevel, "shed") != 0) {
				if (LocalData.reclaimType == 3) {
					Reflect.setField(_loc2_.DenShedLevel, "den", As3.floatOf(Reflect.field(_loc2_.DenShedLevel, "den")) + 1);
				} else if (LocalData.reclaimType == 4) {
					Reflect.setField(_loc2_.DenShedLevel, "shed", As3.floatOf(Reflect.field(_loc2_.DenShedLevel, "shed")) + 1);
				}
				_loc4_ = {
					"1": {
						"id": this.mainData.userMCBg,
						"lv": Reflect.field(_loc2_.bgLv, "lv")
					},
					"2": {
						"id": 102,
						"lv": Reflect.field(_loc2_.DenShedLevel, "den")
					},
					"3": {
						"id": 103,
						"lv": Reflect.field(_loc2_.DenShedLevel, "shed")
					},
					"money": _loc2_.needMoney,
					"qd": true,
					"code": 1,
					"ecode": 0
				};
			} else {
				if (LocalData.reclaimType == 3) {
					Reflect.setField(_loc2_.DenShedLevel, "den", As3.floatOf(Reflect.field(_loc2_.DenShedLevel, "den")) + 1);
				}
				_loc4_ = {
					"1": {
						"id": this.mainData.userMCBg,
						"lv": Reflect.field(_loc2_.bgLv, "lv")
					},
					"2": {
						"id": 102,
						"lv": Reflect.field(_loc2_.DenShedLevel, "den")
					},
					"money": _loc2_.needMoney,
					"qd": true,
					"code": 1,
					"ecode": 0
				};
			}
			ResearchModel.gi().dispatchEvent(new ResearchEvent(ResearchEvent.MUCH_CATCH_CGI));
			_loc5_ = new ResearchEvent(ResearchEvent.UPDATEDENSHED_SUCESS);
			_loc5_.data = _loc4_;
			ResearchModel.gi().dispatchEvent(_loc5_);
			EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_SUCCESS_BUYBYQD, 0, null, 10);
		} else if (MainData.inGameBuyType == "MonthBegin") {
			MData.getInstance().farmData.reloadUserSeed = true;
			if (Reflect.field(MainData.inGameBuyObject, "itemType") == 5) {
				Command.getInstance().mainCommand.getCropStatus("0", false);
			}
			EventRecorder.recordSueecssEvent(EventRecorder.SUCCESS_BUYDJ, As3.getTimer() - this.buyTime, null, 10);
			MonthBeginModel.gi().dispatchEvent(new MonthBeginEvent(MonthBeginEvent.EVENT_BUY_GIFT_SUCCESS));
		} else if (MainData.inGameBuyType == "UpdateHireSlot") {
			if (_loc2_.isDen) {
				ResearchModel.gi().UpdataW2 = cast Reflect.field(Reflect.field(ResearchModel.gi().tempUpdate, "researchext"), "den");
				ResearchModel.gi().dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_DEN));
				EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_SUCCESS_HIREDEN, 0, null, 10);
			} else {
				ResearchModel.gi().UpdataP2 = cast Reflect.field(Reflect.field(ResearchModel.gi().tempUpdate, "researchext"), "shed");
				ResearchModel.gi().dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
				EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_SUCCESS_HIRESHED, 0, null, 10);
			}
		} else if (MainData.inGameBuyType == "buyFebruaryGift") {
			if (FebruaryGiftModel.gi().isBuy9) {
				FebruaryGiftModel.gi().dispatchEvent(new FebruaryGiftEvent(FebruaryGiftEvent.OPEN_FEBRUARYGIFT1));
				EventRecorder.recordSueecssEvent(EventRecorder.FEBRUARY_GIFT1_BUY, 0, null, 10);
			} else {
				FebruaryGiftModel.gi().dispatchEvent(new FebruaryGiftEvent(FebruaryGiftEvent.OPEN_FEBRUARYGIFT2));
				EventRecorder.recordSueecssEvent(EventRecorder.FEBRUARY_GIFT2_BUY, 0, null, 10);
			}
		} else if (MainData.inGameBuyType != "alliance") {
			if (MainData.inGameBuyType == "LimitSales") {
				MData.getInstance().farmData.reloadUserSeed = true;
				Command.getInstance().mainCommand.floatWindow("珍惜动物已放入您的物品包，注意查收哦~");
			}
		}
	}

	// MainCommand.as:2091-2134（buyReturnFn——财付通回环分派。
	// PORT-NOTE：`param1["code"] == 100` 原文 Number 比——应答 code 是
	// 数值通道照直比；JSProxy.showDNA 走 shim 签名；CookieUtil.getCookie
	// 宿主 cookie 出口——独立部署返回 null，拼串落 "null" 位（原版非
	// QZone 页面同），alertLinkWindow 链接窗行为不变）
	private function buyReturnFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:String = null;
		var _loc4_:Dynamic = null;
		var _loc5_:String = null;
		if (As3.hasProp(param1, "direction")) {
			if (StringUtil.trim(Reflect.field(param1, "direction")) != "") {
				if (Reflect.field(param1, "code") == 100) {
					JSProxy.showDNA(Reflect.field(param1, "dnaurl"), this.forDNA);
				} else if (Reflect.field(param1, "code") == 50 && Reflect.field(param1, "subchannel") == 7001) {
					_loc2_ = CookieUtil.getCookie("skey");
					_loc3_ = "https://www.tenpay.com/cgi-bin/v1.0/communitylogin.cgi?" + "p_uin=" + Reflect.field(this.mainData.currentUser, "uin")
						+ "&skey=" + _loc2_ + "&u1=https://www.tenpay.com/v2.0/main/game_account.shtml";
					_loc4_ = {
						"type": "error",
						"text": Reflect.field(param1, "direction"),
						"gotourl": _loc3_
					};
					this.alertLinkWindow(_loc4_);
				} else if (Reflect.field(param1, "code") == 1) {
					MData.getInstance().mainData.sessionTimeout = Reflect.field(param1, "direction");
				} else {
					this.alertWindow("error", Reflect.field(param1, "direction"));
				}
			}
		}
		if (As3.hasProp(param1, "errorType")) {
			_loc5_ = Reflect.field(param1, "errorType");
			if (_loc5_ == "IOError" || _loc5_ == "httpStatus" || _loc5_ == "timeOut" || _loc5_ == "PHPError") {
				this.alertWindow("error", "请求超时，稍后再试");
			}
		}
	}

	// MainCommand.as:2136-2160（shareWithCallBack——JS 回调注册三通道 +
	// fusion2.dialog.share 串拼。PORT-NOTE：JSProxy.addCallBackProxy 原版
	// 是宿主注入的绑定通道函数字段——独立部署无注入（null），注册支按
	// null 判断跳过（宿主回调通道本就不存在）；ExternalInterface.call
	// 整串 JS 出口归 QQOutlets 不发送）
	public function shareWithCallBack(param1:String, param2:String, param3:String, param4:String, param5:String = null, param6:Dynamic = null,
			param7:Dynamic = null, param8:Dynamic = null):Void {
		var _loc9_:String = null;
		if (param6 != null && JSProxy.addCallBackProxy != null) {
			var cb:Dynamic = JSProxy.addCallBackProxy;
			Reflect.callMethod(null, cb, ["onSuccess", param6]);
		}
		if (param7 != null && JSProxy.addCallBackProxy != null) {
			var cb2:Dynamic = JSProxy.addCallBackProxy;
			Reflect.callMethod(null, cb2, ["onCancel", param7]);
		}
		if (param8 != null && JSProxy.addCallBackProxy != null) {
			var cb3:Dynamic = JSProxy.addCallBackProxy;
			Reflect.callMethod(null, cb3, ["onClose", param8]);
		}
		if (QQOutlets.available) {
			_loc9_ = "fusion2.dialog.share(" + "{title:'" + param1 + "',summary:'" + param2 + "',pics:'" + param3 + "',desc:'" + param4
				+ "',onSuccess:function (opt){swfAppObject.onSuccess(opt);}" + ",onCancel:function (opt){swfAppObject.onCancel(opt);}"
				+ ",onClose:function (opt){swfAppObject.onClose(opt);}})";
			if (param5 != null) {
				_loc9_ = "fusion2.dialog.share(" + "{title:'" + param1 + "',summary:'" + param2 + "',pics:'" + param3 + "',desc:'" + param4
					+ "',url:'" + param5 + "',onSuccess:function (opt){swfAppObject.onSuccess(opt);}"
					+ ",onCancel:function (opt){swfAppObject.onCancel(opt);}" + ",onClose:function (opt){swfAppObject.onClose(opt);}})";
			}
			QQOutlets.call(_loc9_);
		}
	}

	// MainCommand.as:2162-2177
	private function checkWildDataStatus(param1:Dynamic):Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc2_:Array<Dynamic> = cast Reflect.field(param1, "info");
		var _loc3_:Int = 0;
		if (_loc2_ == null) {
			// 原文 `_loc2_.length` 空读——info 缺位时 AS3 TypeError；生产恒有
			// info 键。Haxe 侧防御性早退不构成行为差（不可达）
			this.updateWildStatus(0);
			return;
		}
		while (_loc3_ < _loc2_.length) {
			_loc4_ = cast Reflect.field(_loc2_[_loc3_], "attack");
			if (this.animalAttack(_loc4_) == false && Reflect.field(_loc2_[_loc3_], "fid") != this.mainData.hostFid
				&& Reflect.field(_loc2_[_loc3_], "status") != 6) {
				return;
			}
			_loc3_++;
		}
		this.updateWildStatus(0);
	}

	// MainCommand.as:2179-2193
	public function getPackageEndFn(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160929", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160929", 0);
		MainData.gift = false;
		this.farmData.reloadUserSeed = true;
		if (As3.hasProp(param1, "guard")) {
			this.setHunter(Reflect.field(param1, "guard"));
		}
	}

	// MainCommand.as:2195-2244（getFriendListAndSeverFn——PORT-NOTE
	// (for-each)：`for each(_loc3_ in param1)` 数组值遍历；param1.push——
	// 应答本体当数组用（动态追加 host），cast 照抄）
	private function getFriendListAndSeverFn(param1:Dynamic):Void {
		var _loc4_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc4_ = Reflect.field(param1, "errorType");
			if (_loc4_ == "IOError" || _loc4_ == "httpStatus" || _loc4_ == "timeOut" || _loc4_ == "PHPError") {
				if (As3.truthy(this.localData.getObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), 1))
					|| As3.truthy(this._friends)) {
					this.mainData.getFriendListLoading = false;
					return;
				}
				this.mainData.getFriendListErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
			return;
		}
		this._neddUpdateHead = true;
		if (this.hasMe(param1) == false) {
			cast(param1, Array<Dynamic>).push(this.mainData.host);
		}
		this._friends = [];
		var _loc2_:String = "";
		var arr:Array<Dynamic> = cast param1;
		for (_loc3_ in arr) {
			if (Reflect.field(_loc3_, "pastrueExp") != null) {
				Reflect.setField(_loc3_, "exp", Reflect.field(_loc3_, "pastrueExp"));
			}
			if (As3.truthy(Reflect.field(_loc3_, "uId"))) {
				this._friends.push(_loc3_);
				_loc2_ += Reflect.field(_loc3_, "uId") + "|";
			} else if (As3.truthy(Reflect.field(_loc3_, "userId"))) {
				this._friends.push(_loc3_);
				_loc2_ += Reflect.field(_loc3_, "userId") + "|";
			}
		}
		this.requestStartTime = As3.getTimer();
		this.fr.postRequest2("cgi_get_Exp", {
			"uidlist": _loc2_,
			"optflag": 1,
			"expflag": 0
		}, this.getExpFn);
	}

	// MainCommand.as:2246-2264
	public function friendBackPage(param1:String = ""):Void {
		if (param1 != "") {
			this.mainData.searchFriendValue = param1;
			if (this.mainData.showFriendPage - 1 > this.mainData.showFriendSum) {
				this.mainData.showFriendPage = 1;
				this.pageHandler();
				return;
			}
		}
		if (this.mainData.showFriendPage - 1 > 0) {
			this.mainData.searchFriendValue = param1;
			this.mainData.showFriendPage = this.mainData.showFriendPage - 1;
			this.pageHandler();
		}
	}

	// MainCommand.as:2266-2283
	private function clearLogFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160921", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160921", 0);
		if (Reflect.field(param1, "ecode") == 0) {
			_loc2_ = this.mainData.profile;
			if (_loc2_ != null) {
				Reflect.setField(_loc2_, "log", []);
			}
			this.mainData.profile = _loc2_;
		}
	}

	// MainCommand.as:2285-2297
	public function friendNextPage(param1:String = ""):Void {
		this.mainData.searchFriendValue = param1;
		if (this.mainData.showFriendPage + 1 <= this.mainData.showFriendSum) {
			this.mainData.showFriendPage = this.mainData.showFriendPage + 1;
		} else {
			this.mainData.showFriendPage = 1;
		}
		this.pageHandler();
	}

	// MainCommand.as:2299-2311（getSeed——private；FarmCommand 同款查找
	// 逻辑——userSeed 数组扫 tId/type 双键命中）
	private function getSeed(param1:Float, param2:String):Dynamic {
		var _loc3_:Int = 0;
		while (_loc3_ < this.farmData.userSeed.length) {
			var entry:Dynamic = this.farmData.userSeed[_loc3_];
			if (Reflect.field(entry, "tId") == param1 && Reflect.field(entry, "type") == param2) {
				return entry;
			}
			_loc3_++;
		}
		return {};
	}

	// MainCommand.as:2313-2341（addRewardTool——**原版 bug 照抄**：
	// `_loc2_.userSeed["tId"]` 在数组上按字符串键读——恒 undefined，
	// 循环逐位比对实际永不命中（_loc3_ 恒 false），结果恒走 push 新条目。
	// 反编译核实原文如此，照译）
	private function addRewardTool(param1:Dynamic):Void {
		var _loc3_:Bool = false;
		var _loc4_:Int = 0;
		var _loc2_:FarmData = MData.getInstance().farmData;
		if (_loc2_.userSeed != null) {
			_loc3_ = false;
			_loc4_ = 0;
			while (_loc4_ < _loc2_.userSeed.length) {
				if (Reflect.field(_loc2_.userSeed, "tId") == Reflect.field(param1, "eParam")) {
					Reflect.setField(_loc2_.userSeed[_loc4_], "amount",
						As3.floatOf(Reflect.field(_loc2_.userSeed[_loc4_], "amount")) + As3.floatOf(Reflect.field(param1, "eNum")));
					_loc3_ = true;
				}
				_loc4_++;
			}
			if (!_loc3_) {
				_loc2_.userSeed.push({
					"amount": Reflect.field(param1, "eNum"),
					"tId": Reflect.field(param1, "eParam"),
					"tName": "",
					"type": 2
				});
			}
		}
	}

	// MainCommand.as:2343-2360（clearChatFn——**原版 bug 照抄**：
	// `param1.hasOwnProperty("160925")` 键名错（应为 errorType）——恒 false，
	// 错误也走 recordSueecssEvent。原文如此，照译）
	private function clearChatFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.hasProp(param1, "160925")) {
			EventRecorder.recordErrorEvent("160925", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160925", 0);
		if (Reflect.field(param1, "code") == 1) {
			_loc2_ = this.mainData.profile;
			if (_loc2_ != null) {
				Reflect.setField(_loc2_, "chat", []);
			}
			this.mainData.profile = _loc2_;
		}
	}

	// MainCommand.as:2362-2386
	public function getFriendByFid(param1:Float):Dynamic {
		var _loc3_:Int = 0;
		var _loc2_:Array<Dynamic> = this.mainData.friendList;
		if (As3.truthy(_loc2_)) {
			_loc3_ = 0;
			while (_loc3_ < _loc2_.length) {
				if (Version.value == "") {
					if (Reflect.field(_loc2_[_loc3_], "uId") == param1) {
						return _loc2_[_loc3_];
					}
				} else if (Reflect.field(_loc2_[_loc3_], "uin") == param1) {
					return _loc2_[_loc3_];
				}
				_loc3_++;
			}
		}
		return null;
	}

	// MainCommand.as:2388-2395
	public function addPackAnimal(param1:Int, param2:Int):Void {
		var _loc3_:Dynamic = {
			"type": param1,
			"number": param2
		};
		this.fr.postRequest("cgi_raise_cub", _loc3_, this.addPackAnimalFn);
	}

	// MainCommand.as:2397-2406
	private function getPackageFn(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160926", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160926", 0);
		this.mainData.giftPackage = param1;
	}

	// MainCommand.as:2408-2437
	private function diyRenewFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160917", 0, 14);
			_loc2_ = Reflect.field(param1, "errorType");
			if (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
				return;
			}
		}
		if (Reflect.field(param1, "code") == 1) {
			this.mainData.reloadUserItems = true;
			this.getUserItems();
			this.alertWindow("success", Reflect.field(param1, "direction"));
			this.addMoney(param1);
			this.addFB(param1);
			this.addExp(param1);
			this.addLevelReward(param1);
			EventRecorder.recordSueecssEvent("160917", 0);
		} else {
			EventRecorder.recordErrorEvent("160917", 0, 14);
			this.alertWindow("error", "" + Reflect.field(param1, "direction"));
		}
	}

	// MainCommand.as:2439-2449
	public function alertLinkWindow(param1:Dynamic):Void {
		var _loc2_:WindowEvent = null;
		if (StringUtil.trim(Reflect.field(param1, "text")) != "") {
			_loc2_ = new WindowEvent(WindowEvent.OPEN);
			_loc2_.windowName = "AlertWindow";
			_loc2_.windowArgument = param1;
			ViewControl.getInstance().dispatchEvent(_loc2_);
		}
	}

	// MainCommand.as:2451-2454
	public function getMoney():Void {
		this.fr.postRequest2("cgi_compen", null, this.onMoneyBack);
	}

	// MainCommand.as:2456-2462
	public function getVipReturnPackageEnd():Void {
		var _loc1_:Dynamic = {};
		Reflect.setField(_loc1_, "opt", 1);
		Reflect.setField(_loc1_, "isfarm", 0);
		this.fr.postRequest("cgi_return_gift", _loc1_, this.getPackageEndFn);
	}

	// MainCommand.as:2464-2480（setTask——任务 swf 按需加载。PORT-NOTE：
	// 原版 Loader.load 远程模块 swf——按 CLAUDE.md 资产规则远程模块已
	// 本地化，加载通道归资产/shim 层统一接线（生产经 taskList 驱动，
	// eval 单测不触）；调用形态保留）
	private function setTask(param1:Dynamic):Void {
		var _loc2_:String = null;
		if (!As3.truthy(param1)) {
			return;
		}
		if (Reflect.field(param1, "taskId") < TaskData.TASK_MAX) {
			this._loader = new Loader();
			this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onComp);
			this._loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.onIOError);
			_loc2_ = Reflect.field(getModule2Url("task"), "url");
			this._loader.load(new URLRequest(_loc2_));
		}
		this._taskData = param1;
	}

	// MainCommand.as:2482-2494
	public function sendChat(param1:String, param2:String, param3:Int, param4:String, param5:String = ""):Void {
		var _loc6_:String = Reflect.field(this.mainData.host, "userName");
		var _loc7_:Dynamic = {
			"toId": param1,
			"msg": param4,
			"showId": param2,
			"isReply": param3,
			"tName": param5,
			"fName": _loc6_
		};
		this.fr.postRequest(INI.getInstance().getPostUrl() + "chat&act=sendChat", _loc7_, this.sendChatFn);
	}

	// MainCommand.as:2496-2527
	private function getUserCropFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.userCropErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				EventRecorder.recordErrorEvent(EventRecorder.MC_REPERTORY_ANIMAl, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
				return;
			}
			if (As3.hasProp(param1, "direction")) {
				this.mainData.userCropErr = Reflect.field(param1, "direction");
			} else {
				this.mainData.userCropErr = "系统繁忙，请稍候重试。";
			}
			EventRecorder.recordErrorEvent(EventRecorder.MC_REPERTORY_ANIMAl, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
			return;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_REPERTORY_ANIMAl, As3.getTimer() - this.requestStartTime);
		this.mainData.reloadUserCrop = false;
		this.mainData.userCropLoading = false;
		var _loc2_:Array<Dynamic> = [];
		_loc2_ = _loc2_.concat(cast param1);
		var self:MainCommand = this;
		_loc2_.sort(function(a:Dynamic, b:Dynamic):Int {
			return self.cropSortBylv(a, b);
		});
		this.mainData.userCrop = _loc2_;
		dispatchEvent(new Event("userCropLoadOK"));
	}

	// MainCommand.as:2529-2668（checkStatus——场景游标态重算。PORT-NOTE
	// （动态读写）：friendStatus 条目 tdo/gdo/pdo/bdo 的写删全经 Reflect；
	// `_loc6_[i].status` 等 animalData 链读同通道；`delete` →
	// Reflect.deleteField）
	public function checkStatus():Void {
		var _loc3_:Dynamic = null;
		var _loc1_:Float = As3.floatOf(Reflect.field(this.mainData.currentUser, "uId"));
		var _loc2_:Dynamic = this.mainData.friendStatus;
		var key1:String = Std.string(As3.intOf(_loc1_));
		if (As3.truthy(_loc2_) && As3.truthy(Reflect.field(_loc2_, key1))) {
			_loc3_ = Reflect.field(_loc2_, key1);
		}
		var _loc4_:ProductData = MData.getInstance().productData;
		var products:Dynamic = _loc4_.products;
		for (_loc5_ in Reflect.fields(products)) {
			var prod:Dynamic = Reflect.field(products, _loc5_);
			if (Reflect.field(prod, "cando") == 3 && Reflect.field(prod, "amount") > 0) {
				if (As3.truthy(_loc3_)) {
					Reflect.setField(_loc3_, "tdo", 1);
					this.upDateStatus(_loc1_);
				}
				if (!MainData.autoCursor || this.useshengchanCursor == true) {
					return;
				}
				if (this.mainData.me) {
					if (this.canUseAllCursor) {
						Cursor.delaySetCursor("Cursor_ShouHuoAll");
					} else {
						Cursor.delaySetCursor("Cursor_ShengChan");
					}
				} else if (this.canUseAllCursor) {
					Cursor.delaySetCursor("Cursor_ShouHuoAll");
				} else {
					Cursor.delaySetCursor("Cursor_Theft");
				}
				return;
			}
		}
		if (As3.truthy(_loc3_)) {
			Reflect.setField(_loc3_, "tdo", 0);
			this.upDateStatus(_loc1_);
		}
		this.mainData = MData.getInstance().mainData;
		var _loc6_:Array<Dynamic> = this.mainData.animalData;
		var _loc7_:Int = 0;
		while (_loc7_ < _loc6_.length) {
			var animal:Dynamic = _loc6_[_loc7_];
			if (As3.truthy(animal) && As3.truthy(Reflect.field(animal, "status") == FarmData.ANIMAL_DAICHAN)
				&& Reflect.field(animal, "hungry") == 0) {
				if (As3.truthy(_loc3_)) {
					Reflect.setField(_loc3_, "gdo", 1);
					this.upDateStatus(_loc1_);
				}
				if (!MainData.autoCursor) {
					return;
				}
				if (this.mainData.me) {
					Cursor.delaySetCursor("Cursor_ShengChan");
				} else {
					Cursor.delaySetCursor("Cursor_Theft");
				}
				this.useshengchanCursor = true;
				return;
			}
			this.useshengchanCursor = false;
			if (As3.truthy(animal) && As3.truthy(Reflect.field(animal, "status") == FarmData.ANIMAL_SHOUHUO) && this.mainData.me) {
				if (As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) >= 1
					&& As3.floatOf(Reflect.field(this.mainData.host, "yellowlevel")) >= OpenControl.getOpenYellowLv("harvestall")) {
					Cursor.delaySetCursor("Cursor_ShouHuoAll");
				} else {
					Cursor.delaySetCursor("Cursor_ShengChan");
				}
				return;
			}
			_loc7_++;
		}
		if (As3.truthy(_loc3_)) {
			Reflect.deleteField(_loc3_, "gdo");
			this.upDateStatus(_loc1_);
		}
		var _loc8_:Dynamic = MData.getInstance().farmData.flyData;
		if (Reflect.field(_loc8_, "num") > 0) {
			if (As3.truthy(_loc3_)) {
				Reflect.setField(_loc3_, "pdo", 1);
				this.upDateStatus(_loc1_);
			}
			if (!MainData.autoCursor) {
				return;
			}
			Cursor.delaySetCursor("Cursor_Flapper");
			return;
		}
		if (As3.truthy(_loc3_) && Reflect.field(_loc3_, "pdo") == 1) {
			Reflect.deleteField(_loc3_, "pdo");
			this.upDateStatus(_loc1_);
		}
		var _loc9_:Dynamic = MData.getInstance().farmData.bbData;
		if (Reflect.field(_loc9_, "num") > 0) {
			if (As3.truthy(_loc3_)) {
				Reflect.setField(_loc3_, "bdo", 1);
				this.upDateStatus(_loc1_);
			}
			if (!MainData.autoCursor) {
				return;
			}
			Cursor.delaySetCursor("Cursor_ClearBB");
			return;
		}
		if (As3.truthy(_loc3_) && Reflect.field(_loc3_, "bdo") == 1) {
			Reflect.deleteField(_loc3_, "bdo");
			this.upDateStatus(_loc1_);
		}
		Cursor.delaySetCursor("CursorArrow");
	}

	// MainCommand.as:2670-2687
	private function getDiyInfoFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160904", 0, 14);
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.shopDiyErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
		}
		EventRecorder.recordSueecssEvent("160904", 0);
		this.mainData.shopDiyLoading = false;
		var _loc2_:Array<Dynamic> = [];
		this.mainData.diyInfo = _loc2_.concat(cast param1);
	}

	// MainCommand.as:2689-2693
	public function enforceMill():Void {
		this.mainData.millOpened = true;
		this.mainData.dispatchEvent(new Event("refreshMillIcon"));
	}

	// MainCommand.as:2695-2700
	private function showMillInfo(param1:Int):Void {
		var _loc2_:String = "<br/><p align='center'>加工坊开通资格正在逐步开放中，敬请期待！</p><br/>";
		// 原文 `replace(/@level/,param1)` 正则替——@level 只出现零次（模板
		// 无此占位），replaceFirst 等价
		var _loc3_:HtmlTextWindow = new HtmlTextWindow(As3.replaceFirst(_loc2_, "@level", Std.string(param1)));
		WControl.open(_loc3_);
	}

	// MainCommand.as:2702-2718
	private function setHeadList(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = this.mainData.friendList;
		var _loc3_:Int = As3.intOf(this.mainData.friendList.length);
		var _loc4_:Int = 0;
		while (_loc4_ < _loc3_) {
			if (As3.truthy(Reflect.field(param1, Std.string(Reflect.field(_loc2_[_loc4_], "uin"))))) {
				var arr:Array<Dynamic> = cast Reflect.field(param1, Std.string(Reflect.field(_loc2_[_loc4_], "uin")));
				Reflect.setField(_loc2_[_loc4_], "headPic", arr[0]);
			}
			_loc4_++;
		}
		this.mainData.updateHead = param1;
		var _loc5_:Float = CommonData.serverTime + 86400 * 3;
		this.localData.setObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), _loc2_, _loc5_, true);
	}

	// MainCommand.as:2720-2724
	public function saleAllMaterial(param1:Array<Dynamic>):Void {
		var _loc2_:Dynamic = {"cIds": param1.join(",")};
		this.fr.postRequest("" + this.version + "repertory&act=saleAll", _loc2_, this.saleAllMaterialFn);
	}

	// MainCommand.as:2726-2788（setUserFarm——进棚场景数据落位。
	// PORT-NOTE(for-in)：`for(_loc3_ in param1["stealflag"])` 动态对象
	// 键遍历 → Reflect.fields）
	private function setUserFarm(param1:Dynamic):Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		if (this.mainData.me) {
			this.unread(Reflect.field(param1, "a"), 1, Reflect.field(param1, "c"), Reflect.field(param1, "d"));
			if (getVipReturnGift) {
				this.vipReturnCheck();
				getVipReturnGift = false;
			}
		}
		this.setFarmlandData(cast Reflect.field(param1, "animal"));
		if (As3.truthy(Reflect.field(this.mainData.currentUser, "me"))) {
			Reflect.setField(this.mainData.host, "animalFood", Reflect.field(param1, "animalFood"));
		}
		this.setBadInfo(Reflect.field(param1, "badinfo"));
		MData.getInstance().productData.init(param1);
		var _loc2_:ProductData = MData.getInstance().productData;
		var stealflag:Dynamic = Reflect.field(param1, "stealflag");
		if (stealflag != null) {
			for (_loc3_ in Reflect.fields(stealflag)) {
				_loc2_.addCando(_loc3_, As3.floatOf(Reflect.field(stealflag, _loc3_)));
			}
		}
		_loc4_ = cast Reflect.field(param1, "animal");
		_loc5_ = 0;
		while (_loc5_ < _loc4_.length) {
			MData.getInstance().productData.addProduct(Reflect.field(_loc4_[_loc5_], "cId"), As3.floatOf(Reflect.field(_loc4_[_loc5_], "totalCome")));
			_loc5_++;
		}
		MainData.autoCursor = true;
		this.useshengchanCursor = false;
		FarmData.sFeedTotalError = null;
		this.setItems(Reflect.field(param1, "items"));
		this.farmData.animalFood = As3.intOf(Reflect.field(param1, "animalFood"));
		if (this.firstRun) {
			this.firstRun = false;
			ViewControl.getInstance().dispatchEvent(new Event("maopao"));
			this.canUseAllCursor = OpenControl.checkTime("harvestall") && As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) >= 1
				&& As3.floatOf(Reflect.field(this.mainData.host, "yellowlevel")) >= OpenControl.getOpenYellowLv("harvestall");
			this.localData.clearObject("mc_status" + Version.value + Reflect.field(this.mainData.host, "uId"));
		}
		this.setParade();
		if (MainData.Stage == "farm") {
			this.checkStatus();
		}
		this.setHunter(Reflect.field(param1, "guard"));
		if (!As3.truthy(this._beastapi)) {
			this._beastapi = mc.api.BeastAPI.getInstance();
			this._beastapi.beastConfigUrl = beastXmlAttr(INI.getInstance().data, "url");
		}
		this._beastapi.beastBase = Reflect.field(param1, "beast");
		this.checkWildDataStatus(Reflect.field(param1, "beast"));
		if (!As3.truthy(this._wildShell)) {
			this.loadWildShell();
		}
	}

	// MainCommand.as:2790-2797
	public function addFB(param1:Dynamic):Void {
		if (As3.hasProp(param1, "FB") && Reflect.field(param1, "FB") != 0) {
			Reflect.setField(this.mainData.host, "FB", As3.intOf(Reflect.field(this.mainData.host, "FB")) + As3.intOf(Reflect.field(param1, "FB")));
			this.mainData.addFB = Reflect.field(param1, "FB");
		}
	}

	// MainCommand.as:2799-2807
	public function getDiyInfo():Void {
		if (this.mainData.diyInfo != null) {
			return;
		}
		this.mainData.shopDiyLoading = true;
		this.fr.postRequest2("cgi_get_items", null, this.getDiyInfoFn);
	}

	// MainCommand.as:2809-2832（checkErrorReturn——顺序逐字：validateCode
	// 第一闸 → errorContent trim 非空弹窗 → IOError/httpStatus/timeOut
	// 超时文案（**无句号**）→ errorType 在恒 true）
	public function checkErrorReturn(param1:Dynamic):Bool {
		var _loc2_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc2_ = Reflect.field(param1, "errorType");
			if (_loc2_ == "validateCode") {
				return true;
			}
			if (As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.alertWindow("error", Reflect.field(param1, "errorContent"));
				return true;
			}
			if (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
				return true;
			}
			return true;
		}
		return false;
	}

	// MainCommand.as:2834-2882（logFn——日志行重映射五键 {time,domain,qq,
	// msg,type}；`param1.ecode` 原文点访问——应答是匿名对象，Reflect 通道）
	private function logFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Array<Dynamic> = null;
		var _loc4_:Dynamic = null;
		var _loc5_:Dynamic = null;
		var _loc6_:Int = 0;
		this.isLogLoading = false;
		if (Reflect.field(param1, "ecode") == 0) {
			_loc2_ = cast Reflect.field(param1, "data");
			_loc3_ = [];
			if (As3.truthy(_loc2_) && _loc2_.length > 0) {
				_loc6_ = 0;
				while (_loc6_ < _loc2_.length) {
					_loc4_ = _loc2_[_loc6_];
					_loc5_ = {};
					Reflect.setField(_loc5_, "time", Reflect.field(_loc4_, "t"));
					Reflect.setField(_loc5_, "domain", Reflect.field(_loc4_, "domain"));
					Reflect.setField(_loc5_, "qq", Reflect.field(_loc4_, "opuin"));
					Reflect.setField(_loc5_, "msg", Reflect.field(_loc4_, "cn"));
					Reflect.setField(_loc5_, "type", Reflect.field(_loc4_, "type"));
					_loc3_.push(_loc5_);
					_loc6_++;
				}
			}
			if (Reflect.field(Reflect.field(param1, "post_data"), "log") == 1) {
				MainData.loadedLog = true;
			}
			Reflect.setField(this.profile, "log", _loc3_);
			this.mainData.profileLoading = false;
			this.mainData.profile = this.profile;
			EventRecorder.recordSueecssEvent("160920", 0);
		} else {
			if (As3.hasProp(param1, "errmsg")) {
				this.mainData.profileErr = Reflect.field(param1, "errmsg");
			}
			if (As3.hasProp(param1, "errorType")) {
				EventRecorder.recordErrorEvent("160920", 0, 14);
			}
		}
	}

	// MainCommand.as:2884-2909
	private function getUserItemsFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.userItemErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				EventRecorder.recordErrorEvent("160896", 0, 14);
				return;
			}
			if (_loc3_ == "session") {
				EventRecorder.recordErrorEvent("160896", 0, 14);
				this.alertWindow("error", Reflect.field(param1, "errorContent"));
				return;
			}
		}
		EventRecorder.recordSueecssEvent("160896", 0);
		this.mainData.reloadUserItems = false;
		this.mainData.userItemLoading = false;
		var _loc2_:Array<Dynamic> = [];
		_loc2_ = _loc2_.concat(cast param1);
		this.mainData.userItems = _loc2_;
	}

	// MainCommand.as:2911-2942（addReward——eType 7 的 {exp:eNum} 键名
	// **原版 bug 照抄**：addExp 读 hasOwnProperty("addExp")，"exp" 键不
	// 命中 → 经验不变）
	public function addReward(param1:Array<Dynamic>):Void {
		var _loc2_:FarmData = MData.getInstance().farmData;
		if (!As3.truthy(param1)) {
			return;
		}
		var _loc3_:Int = 0;
		while (_loc3_ < param1.length) {
			switch (As3.intOf(Reflect.field(param1[_loc3_], "eType"))) {
				case 7:
					this.addExp({"exp": Reflect.field(param1[_loc3_], "eNum")});
				case 6:
					this.addMoney({"money": Reflect.field(param1[_loc3_], "eNum")});
				case 5:
				case 4:
				case 3:
				case 2:
					this.mainData.reloadUserItems = true;
				case 1:
			}
			_loc3_++;
		}
	}

	// MainCommand.as:2944-2990（buyTool——id==1 食物双通道（param7 转发
	// farmCommand.addFood / cgi_buy_food）、非 1 cgi_buy_tool、param4
	// userFB 通道 E4X postUrl.@fbRequest 手译九键 fb 体）
	public function buyTool(param1:Int, param2:Int, param3:Int, param4:Bool = false, param5:String = "", param6:Int = 0, param7:Bool = false):Void {
		var _loc8_:Dynamic = null;
		var _loc9_:String = null;
		var _loc10_:Dynamic = null;
		if (!param4) {
			if (param1 == 1) {
				if (param7) {
					Command.getInstance().farmCommand.addFood(param2, 1);
				} else {
					_loc8_ = {
						"tId": param1,
						"foodnum": param2
					};
					this.fr.postRequest("cgi_buy_food", _loc8_, this.buyFoodFn);
				}
				return;
			}
			_loc8_ = {
				"tId": param1,
				"number": param2
			};
			this.fr.postRequest("cgi_buy_tool", _loc8_, this.buyToolFn);
		} else {
			this.preBuyToolType = param3;
			_loc9_ = "";
			_loc9_ = attrStr(childNamed(xmlNormalize(INI.getInstance().data), "postUrl"), "fbRequest");
			_loc10_ = {};
			Reflect.setField(_loc10_, "app_key", LocalData.app_key);
			Reflect.setField(_loc10_, "payitem", param3 * 10000 + param1 + "-" + param2 + "-" + param5);
			Reflect.setField(_loc10_, "payvalue", 10 * param6 * param2);
			Reflect.setField(_loc10_, "paytype", 0);
			Reflect.setField(_loc10_, "accttype", 4);
			Reflect.setField(_loc10_, "dnatime", 0);
			Reflect.setField(_loc10_, "payinfo", param5);
			Reflect.setField(_loc10_, "dnakey", 0);
			Reflect.setField(_loc10_, "format", "JSON");
			this.fr.postRequest(_loc9_, _loc10_, this.qqBuyToolFn);
		}
	}

	// MainCommand.as:2992-3078（buySeedFn——购买动物应答。PORT-NOTE（money
	// 线形）：`param1.money = -param1.money` 取负——后端 echo 正成本
	// （cgi_buy_animal.php:87 无负号），客户端取负后入账即扣减）
	private function buySeedFn(param1:Dynamic):Void {
		var _loc3_:Bool = false;
		var _loc4_:Float = Math.NaN;
		var _loc5_:Float = Math.NaN;
		var _loc6_:Int = 0;
		var _loc7_:String = null;
		var _loc8_:Dynamic = null;
		var _loc9_:String = null;
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160905", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160905", 0);
		var _loc2_:Bool = As3.truthy(Reflect.field(Reflect.field(param1, "post_data"), "isFull"));
		if (Reflect.field(param1, "ecode") == 0) {
			Reflect.setField(param1, "money", -As3.floatOf(Reflect.field(param1, "money")));
			if (_loc2_) {
				this.farmData.reloadUserSeed = true;
			} else {
				_loc4_ = 0;
				_loc5_ = 0;
				_loc6_ = 0;
				var animals:Array<Dynamic> = cast Reflect.field(param1, "animal");
				while (_loc6_ < animals.length) {
					if (GetCropID.getHouse(Reflect.field(animals[_loc6_], "cId")) == "窝") {
						_loc4_++;
					} else {
						_loc5_++;
					}
					_loc6_++;
				}
				var host:Dynamic = this.mainData.host;
				Reflect.setField(host, "animal1", As3.floatOf(Reflect.field(host, "animal1")) + _loc4_);
				Reflect.setField(host, "animal2", As3.floatOf(Reflect.field(host, "animal2")) + _loc5_);
				ViewControl.getInstance().dispatchEvent(new Event("animal_change"));
			}
			this.addMoney(param1);
			this.addExp(param1);
			if (this.mainData.me && !_loc2_) {
				this.addAnimal(param1);
			}
			_loc3_ = Command.getInstance().mainCommand.taskComp("goumai");
			if (!_loc3_) {
				_loc7_ = GetCropID.idToName(Reflect.field(Reflect.field(param1, "animal")[0], "cId"));
				_loc8_ = {
					"money": Math.abs(As3.floatOf(Reflect.field(param1, "money"))),
					"num": Reflect.field(param1, "num"),
					"cName": _loc7_
				};
				_loc9_ = "";
				if (_loc2_) {
					_loc9_ = Language.replaceText("buySeedFnTextNew", _loc8_);
				} else {
					_loc9_ = Language.replaceText("buySeedFnText", _loc8_);
				}
				if (this._expAlertTip == false) {
					if (Reflect.field(param1, "addExp") != null && Reflect.field(param1, "addExp") == 0) {
						if (Reflect.field(param1, "direction") != null && Reflect.field(param1, "direction") != "") {
							_loc9_ += "<br>(" + Reflect.field(param1, "direction") + ")";
							this._expAlertTip = true;
						}
					}
				}
				this.floatWindow(_loc9_);
			}
		} else {
			this.floatWindow(Reflect.field(param1, "direction"), "Exclamation");
		}
	}

	// MainCommand.as:3080-3084
	public function activeItem(param1:Int):Void {
		var _loc2_:Dynamic = {"itemId": param1};
		this.fr.postRequest("cgi_active_item", _loc2_, this.activeItemFn);
	}

	// MainCommand.as:3086-3089
	private function enterMill():Void {
		JSProxy.toApp(376, "");
	}

	// MainCommand.as:3091-3097
	public function userReload():Void {
		if (this.setUserData != null) {
			this.setUser(this.setUserData);
		}
	}

	// MainCommand.as:3099-3102
	public function clearChat():Void {
		this.fr.postRequest("" + Version.value + "chat&act=clearChat", null, this.clearChatFn);
	}

	// MainCommand.as:3104-3113（levelUp——升级判定公式逐字：
	// Math.sqrt((exp+25)/100)-0.5 截 int）
	private function levelUp(param1:Int):Void {
		var _loc2_:Int = As3.intOf(Reflect.field(this.mainData.host, "exp"));
		var _loc3_:Int = As3.intOf(Math.sqrt((_loc2_ + 25) / 100) - 0.5);
		var _loc4_:Int = As3.intOf(Math.sqrt((_loc2_ + param1 + 25) / 100) - 0.5);
		if (_loc4_ > _loc3_) {
			this.fr.postRequest("cgi_levelup", {"level": _loc4_}, this.levelUpFn);
		}
	}

	// MainCommand.as:3115-3161（cftBuyDiyFn——财付通 DIY 应答；`_loc3_ =
	// Number(...)` 原文 Number 强转落 int 槽位，As3.intOf 对应）
	private function cftBuyDiyFn(param1:Dynamic):Void {
		var _loc3_:Int = 0;
		var _loc4_:Dynamic = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160895", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160895", 0);
		this.cftPostValue = null;
		var _loc2_:Dynamic = {};
		if (Reflect.field(param1, "code") == 0) {
			this.alertWindow("success", "购买成功");
			_loc3_ = As3.intOf(Reflect.field(Reflect.field(param1, "post_data"), "preType"));
			if (_loc3_ == 6) {
				if (this.mainData.me) {
					_loc4_ = this.mainData.items;
					Reflect.setField(Reflect.field(_loc4_, "1"), "id", Reflect.field(Reflect.field(param1, "post_data"), "itemId"));
					this.mainData.items = _loc4_;
					this.mainData.reloadUserItems = true;
				}
			} else {
				this.farmData.reloadUserSeed = true;
				this.mainData.reloadUserMaterial = true;
				if (_loc3_ == 5) {
					this.getCropStatus("0", false);
				}
			}
		} else {
			Reflect.setField(_loc2_, "code", Reflect.field(param1, "code"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "msg"));
			Reflect.setField(_loc2_, "channel", Reflect.field(param1, "channel"));
			Reflect.setField(_loc2_, "subchannel", Reflect.field(param1, "subchannel"));
			Reflect.setField(_loc2_, "dnaurl", Reflect.field(param1, "dnaurl"));
			Reflect.setField(_loc2_, "pyaccount", Reflect.field(param1, "pyaccount"));
			Reflect.setField(_loc2_, "bankurl", Reflect.field(param1, "bankurl"));
		}
		this.buyReturnFn(_loc2_);
	}

	// MainCommand.as:3163-3200（checkAndReportSteal——偷取态一致性核查；
	// me/friendStatus null 双早退；`for(_loc5_ in param1)` 动态对象键遍历）
	private function checkAndReportSteal(param1:Dynamic):Void {
		if (this.mainData.me == true) {
			return;
		}
		if (this.mainData.friendStatus == null) {
			return;
		}
		var _loc2_:Bool = false;
		var _loc3_:Dynamic = Reflect.field(this.mainData.friendStatus, Std.string(this.mainData.currentUserId));
		if (_loc3_ != null && Reflect.field(_loc3_, "tdo") == 1) {
			_loc2_ = true;
		}
		var _loc4_:Bool = false;
		if (param1 != null) {
			for (_loc5_ in Reflect.fields(param1)) {
				if (Reflect.field(param1, _loc5_) == 3) {
					_loc4_ = true;
					break;
				}
			}
		}
		if (_loc2_ != _loc4_) {
			EventRecorder.recordErrorEvent(EventRecorder.MC_STEALFLAG, 0, EventRecorder.FAULT_FLAG_STEAL);
		} else {
			EventRecorder.recordSueecssEvent(EventRecorder.MC_STEALFLAG, 0);
		}
	}

	// MainCommand.as:3202-3218
	public function setUser(param1:Dynamic = null):Void {
		var _loc2_:Dynamic = null;
		if (param1 == null || Reflect.field(param1, "me") == true) {
			_loc2_ = this.mainData.host;
			this.setUserData = _loc2_;
			Reflect.setField(this.setUserData, "me", true);
			this.getCropStatus();
		} else {
			this.setUserData = param1;
			this.getCropStatus(Reflect.field(param1, "uId"));
			this.updateCache(this.mainData.friendStatus);
		}
	}

	// MainCommand.as:3220-3263（updateTaskFn——任务推进应答：ecode==0
	// 复位闸 + checkErrorReturn/!task 双路封顶 TASK_MAX+1、否则
	// updata/currentTask 换位）
	private function updateTaskFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160930", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160930", 0);
		if (Reflect.field(param1, "ecode") == 0) {
			this._tasking = false;
			if (this.checkErrorReturn(param1)) {
				TaskData.getInstance().currentTask = {
					"taskId": TaskData.TASK_MAX + 1,
					"taskFlag": 0
				};
				return;
			}
			if (!As3.truthy(Reflect.field(param1, "task"))) {
				TaskData.getInstance().currentTask = {
					"taskId": TaskData.TASK_MAX + 1,
					"taskFlag": 0
				};
				return;
			}
			_loc2_ = Reflect.field(param1, "task");
			TaskData.getInstance().updata = param1;
			TaskData.getInstance().currentTask = _loc2_;
		} else if (As3.hasProp(param1, "direction")) {
			this.floatWindow(Reflect.field(param1, "direction"));
		} else if (As3.hasProp(param1, "errorContent")) {
			this.floatWindow(Reflect.field(param1, "errorContent"));
		} else {
			this.floatWindow("系统繁忙，请稍候重试。");
		}
	}

	// MainCommand.as:3265-3306（getUserCubFn——物品包过滤 amount>0；
	// tId "40" && type==4 → animalPackFood。PORT-NOTE：`param1[_loc3_]
	// ["tId"] == "40"` 字符串宽松等值 → eqString；type==4 数值直比）
	private function getUserCubFn(param1:Dynamic):Void {
		var _loc4_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160898", 0, 14);
			_loc4_ = Reflect.field(param1, "errorType");
			if (_loc4_ == "IOError" || _loc4_ == "httpStatus" || _loc4_ == "timeOut") {
				this.mainData.userCubErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
			if (As3.hasProp(param1, "direction")) {
				this.mainData.userCubErr = Reflect.field(param1, "direction");
			} else {
				this.mainData.userCubErr = "系统繁忙，请稍候重试。";
			}
			return;
		}
		EventRecorder.recordSueecssEvent("160898", 0);
		this.farmData.reloadUserSeed = false;
		this.mainData.userCubLoading = false;
		var _loc2_:Array<Dynamic> = [];
		var arr:Array<Dynamic> = cast param1;
		var _loc3_:Int = 0;
		while (_loc3_ < arr.length) {
			if (Reflect.field(arr[_loc3_], "amount") > 0) {
				_loc2_.push(arr[_loc3_]);
			}
			if (As3.eqString(Reflect.field(arr[_loc3_], "tId"), "40") && Reflect.field(arr[_loc3_], "type") == 4) {
				this.farmData.animalPackFood = arr[_loc3_];
			}
			_loc3_++;
		}
		this.farmData.userSeed = _loc2_;
		this.mainData.userCub = _loc2_;
	}

	// MainCommand.as:3308-3316
	private function vipReturnCheck():Void {
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		if (Reflect.field(_loc1_, "yellowstatus") == 0 && Reflect.field(_loc1_, "yellowlevel") != 0) {
			this.getVipReturnGifts();
			return;
		}
	}

	// MainCommand.as:3318-3334（friendSort——private 比较器：pf desc 先、
	// sortField desc 后、全平 0——**非三分支**照抄；返回 Number 原文）
	private function friendSort(param1:Dynamic, param2:Dynamic):Float {
		var _loc3_:String = this.mainData.sortField;
		if (As3.intOf(Reflect.field(param1, "pf")) > As3.intOf(Reflect.field(param2, "pf"))) {
			return -1;
		}
		if (As3.intOf(Reflect.field(param1, "pf")) == As3.intOf(Reflect.field(param2, "pf"))
			&& As3.intOf(Reflect.field(param1, _loc3_)) > As3.intOf(Reflect.field(param2, _loc3_))) {
			return -1;
		}
		if (As3.intOf(Reflect.field(param1, "pf")) == As3.intOf(Reflect.field(param2, "pf"))
			&& As3.intOf(Reflect.field(param1, _loc3_)) == As3.intOf(Reflect.field(param2, _loc3_))) {
			return 0;
		}
		return 1;
	}

	// MainCommand.as:3336-3342
	private function welcome(param1:Dynamic):Void {
		if (param1 != null) {
			this.mainData.welcome = As3.truthy(param1);
		}
	}

	// MainCommand.as:3344-3357
	public function setParade():Void {
		var _loc1_:Dynamic = this.mainData.userFarmData;
		var _loc2_:ToolData = MData.getInstance().toolData;
		if (this.checkParade(_loc1_)) {
			_loc2_.viewWhistleData = Reflect.field(_loc1_, "parade");
			_loc2_.mpData = {"info": Reflect.field(Reflect.field(_loc1_, "parade"), "i")};
		} else {
			_loc2_.viewWhistleData = null;
		}
	}

	// MainCommand.as:3359-3371
	private function animalAttack(param1:Array<Dynamic>):Bool {
		var _loc2_:Int = 0;
		while (_loc2_ < param1.length) {
			if (Reflect.field(param1[_loc2_], "fid") == this.mainData.hostFid) {
				return true;
			}
			_loc2_++;
		}
		return false;
	}

	// MainCommand.as:3373-3380
	public function hideHunter(param1:Int):Void {
		var _loc2_:Dynamic = {
			"itemId": param1,
			"action": "hide"
		};
		this.fr.postRequest("cgi_hide_guard", _loc2_, this.activeHunterFn);
	}

	// MainCommand.as:3382-3405
	private function openVipToMcFn(param1:Dynamic):Void {
		if (Reflect.field(param1, "code") == 1) {
			EventRecorder.recordSueecssEvent("160932", 0);
			JSProxy.toApp(358, "");
		} else if (As3.hasProp(param1, "errorType")) {
			if (As3.truthy(Reflect.field(param1, "direction"))) {
				this.mainData.runError = Reflect.field(param1, "direction");
			}
			if (As3.truthy(Reflect.field(param1, "errorContent"))) {
				this.mainData.runError = Reflect.field(param1, "errorContent");
			}
			EventRecorder.recordErrorEvent("160932", 0, 14);
		} else {
			this.mainData.runError = "尊敬的用户：您还没有注册QQ牧场，<a href='event:noreg'><u><font color='#ff6600'>点这里注册。</font></u></a>";
		}
	}

	// MainCommand.as:3407-3451（saleFn——出售应答：cId 2000<x<3000 材料
	// 通道否则作物通道；taskComp maichu 截停）
	private function saleFn(param1:Dynamic):Void {
		var _loc2_:CommonEvent = null;
		var _loc4_:String = null;
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160911", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160911", 0);
		this.addMoney(param1);
		if (Reflect.field(param1, "cId") > 2000 && Reflect.field(param1, "cId") < 3000) {
			this.mainData.reloadUserMaterial = true;
			this.getUserMaterial();
			_loc2_ = new CommonEvent("sellMaterialSuccess");
			_loc2_.data = param1;
		} else {
			_loc2_ = new CommonEvent("sellCropSuccess");
			_loc2_.data = param1;
			this.mainData.reloadUserCrop = true;
			this.getUserCrop();
		}
		dispatchEvent(_loc2_);
		var _loc3_:Bool = Command.getInstance().mainCommand.taskComp("maichu");
		if (_loc3_) {
			return;
		}
		if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
			_loc4_ = Reflect.field(param1, "direction");
		} else {
			_loc4_ = "操作成功！";
		}
		ViewControl.getInstance().dispatchEvent(new Event("get_money_ok"));
		var _loc5_:ModelEvent = new ModelEvent("updateWeekendSaleMainWin");
		_loc5_.data = param1;
		ViewControl.getInstance().dispatchEvent(_loc5_);
		this.floatWindow(_loc4_);
	}

	// MainCommand.as:3453-3488
	private function getUserMaterialFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		var _loc4_:Array<Dynamic> = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.userMaterialErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				EventRecorder.recordErrorEvent(EventRecorder.MC_REPERTORY_ANIMAl, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
				return;
			}
			if (_loc3_ == "session") {
				EventRecorder.recordErrorEvent(EventRecorder.MC_REPERTORY_ANIMAl, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_SESSION);
				return;
			}
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_REPERTORY_ANIMAl, As3.getTimer() - this.requestStartTime);
		var _loc2_:Array<Dynamic> = [];
		_loc2_ = _loc2_.concat(cast param1);
		var self:MainCommand = this;
		_loc2_.sort(function(a:Dynamic, b:Dynamic):Int {
			return self.cropSortBycId(a, b);
		});
		this._tempMaterial = _loc2_;
		if (mc.api.WildData.reloadCrystal || this._tempCrystal == null) {
			this.fr.postRequest2(GetCropID.getCommonUrlNc() + "cgi_farm_get_usercrystal", {"type": 9}, this.crystalFn);
		} else {
			this.mainData.userMaterialLoading = false;
			_loc4_ = [];
			_loc4_ = this._tempMaterial.concat(this._tempCrystal);
			this.mainData.userMaterial = _loc4_;
		}
	}

	// MainCommand.as:3490-3494
	public function getUserHunters():Void {
		this.mainData.userItemLoading = true;
		this.fr.postRequest2("cgi_get_userguard", null, this.getUserHuntersFn);
	}

	// MainCommand.as:3496-3532（floatWindow——浮动提示主出口：hunter/
	// activity/Exclamation/默认四路气泡 + TweenLite 淡入 + 2 秒收尾定时。
	// PORT-NOTE：`setTimeout(this.onFloatWindowComplete,2000,_loc3_,_loc5_,
	// _loc4_)` 带参定时——As3.setTimeout 只收零参函数，闭包捕获等价；
	// `_loc5_` 在原文先声明后赋值（int(setTimeout(...))——定时返回的句柄
	// 又喂回自身第二参，原版即为 0 值位，照抄语义）
	public function floatWindow(param1:String, param2:String = "info"):Void {
		var _loc3_:Sprite = null;
		var _loc4_:TweenLite = null;
		var _loc5_:Int = 0;
		if (As3.truthy(this.lastTip)) {
			this.lastTip = null;
		}
		if (param2 == "hunter") {
			_loc3_ = this.getFloatTipHunter(param1, As3.intOf(Reflect.field(this.mainData.hunter, "id")));
		} else if (param2 == "activity") {
			_loc3_ = this.getFloatTipActivity(param1);
		} else if (param2 == "Exclamation") {
			_loc3_ = this.getFloatTip(param1, "ErrorFloatWindow");
		} else {
			_loc3_ = this.getFloatTip(param1);
		}
		if (As3.truthy(_loc3_)) {
			this.lastTip = _loc3_;
			// PORT-NOTE（弹层宿主缺位容忍）：PopUpManager 弹出是纯显示
			// 壳——生产进棚后 FarmStage.init 已注入 _stage、逐字可见；
			// 无头 eval（单测无窗口）_stage 缺位、addPopUp 在 stage 链
			// 上抛 "field access on null"。原版 Flash 恒有 stage 不判。
			// shim.PopupHost 探测宿主可弹出性（Lib.current.stage 非空），
			// 不可弹出时跳过显示壳（气泡已建、lastTip 已记），不动逻辑态
			if (shim.PopupHost.available) {
				PopUpManager.addPopUp(_loc3_);
			}
			_loc3_.alpha = 0;
			_loc4_ = new TweenLite(_loc3_, 0.3, {
				"alpha": 1,
				"y": _loc3_.y - 50
			});
			var tip:Sprite = _loc3_;
			var eff:TweenLite = _loc4_;
			var self:MainCommand = this;
			_loc5_ = As3.intOf(As3.setTimeout(function():Void {
				self.onFloatWindowComplete(tip, _loc5_, eff);
			}, 2000));
		}
	}

	// MainCommand.as:3534-3554
	private function getCdKeyFn(param1:Dynamic):Void {
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160928", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160928", 0);
		if (As3.hasProp(param1, "code")) {
			this.alertWindow(Reflect.field(param1, "title"), Reflect.field(param1, "direction"));
		} else {
			this.mainData.giftPackage = param1;
			this.addReward(cast Reflect.field(param1, "item"));
			if (As3.hasProp(param1, "vipItem") && Reflect.field(param1, "vipItem") != false) {
				this.addReward(cast Reflect.field(param1, "vipItem"));
			}
		}
	}

	// MainCommand.as:3556-3563（cropSortBycId——private 比较器：<= → -1
	// else 1，**非三分支**照抄）
	private function cropSortBycId(param1:Dynamic, param2:Dynamic):Int {
		if (As3.intOf(Reflect.field(param1, "cId")) <= As3.intOf(Reflect.field(param2, "cId"))) {
			return -1;
		}
		return 1;
	}

	// MainCommand.as:3565-3568
	private function updateGrassCutter():Void {
		GrassCutter.getInstance().addFood(null);
	}

	// MainCommand.as:3570-3583（buyThingByCFT——九键财付通体：
	// app_key "QQMCZZ"、payitem type*10000+itemId+"-"+number+"-"+thingName、
	// paytype 0、payinfo、channel "tenpay"、subchannel 7001、format "JSON"、
	// preType、itemId）
	public function buyThingByCFT(param1:Int, param2:String, param3:Int, param4:Int = 1):Void {
		this.cftPostValue = {};
		Reflect.setField(this.cftPostValue, "app_key", "QQMCZZ");
		Reflect.setField(this.cftPostValue, "payitem", param3 * 10000 + param1 + "-" + param4 + "-" + param2);
		Reflect.setField(this.cftPostValue, "paytype", 0);
		Reflect.setField(this.cftPostValue, "payinfo", param2);
		Reflect.setField(this.cftPostValue, "channel", "tenpay");
		Reflect.setField(this.cftPostValue, "subchannel", 7001);
		Reflect.setField(this.cftPostValue, "format", "JSON");
		Reflect.setField(this.cftPostValue, "preType", param3);
		Reflect.setField(this.cftPostValue, "itemId", param1);
		this.buyCFTConfirm();
	}

	// MainCommand.as:3585-3647（checkParade——队形校验：parade.p==0 →
	// false 直返；status 4 在 → "动物生产中，请稍后。"；buyTime!=0 计数——
	// p1/p2 ≥5、p3∈{6,10,15}、p4∈{9,16}、p5∈{8,12,16}；否则 "主人没有
	// 设置欢迎队形。"。PORT-NOTE（undefined!=0 语义同 MainData setter 条）：
	// `_loc2_[_loc6_].buyTime != 0` 的 AS3 抽象等值——buyTime 键缺失是
	// undefined、undefined!=0 为真计入；Haxe null!=0 为假方向相反，用
	// hasField 判缺位 OR 数值非零）
	public function checkParade(param1:Dynamic):Bool {
		var _loc4_:Float = Math.NaN;
		var _loc5_:Bool = false;
		var _loc6_:Int = 0;
		var _loc2_:Array<Dynamic> = cast Reflect.field(param1, "animal");
		var _loc3_:ToolData = MData.getInstance().toolData;
		var parade:Dynamic = Reflect.field(param1, "parade");
		if (As3.truthy(parade) && Reflect.field(parade, "p") != 0) {
			_loc4_ = 0;
			_loc5_ = false;
			_loc6_ = 0;
			while (_loc6_ < _loc2_.length) {
				if (Reflect.field(_loc2_[_loc6_], "status") == 4) {
					_loc5_ = true;
					break;
				}
				// 原文 `_loc2_[_loc6_].buyTime != 0`：AS3 抽象等值下
				// undefined（键缺位）!= 0 为真——键缺位也计入；显式 0 滤除
				if (!Reflect.hasField(_loc2_[_loc6_], "buyTime") || As3.floatOf(Reflect.field(_loc2_[_loc6_], "buyTime")) != 0) {
					_loc4_++;
				}
				_loc6_++;
			}
			var p:Dynamic = Reflect.field(parade, "p");
			if (!_loc5_ && p == 1 && _loc4_ >= 5) {
				_loc3_.paradeError = null;
				return true;
			}
			if (!_loc5_ && p == 2 && _loc4_ >= 5) {
				_loc3_.paradeError = null;
				return true;
			}
			if (!_loc5_ && p == 3 && (_loc4_ == 6 || _loc4_ == 10 || _loc4_ == 15)) {
				_loc3_.paradeError = null;
				return true;
			}
			if (!_loc5_ && p == 4 && (_loc4_ == 9 || _loc4_ == 16)) {
				_loc3_.paradeError = null;
				return true;
			}
			if (!_loc5_ && p == 5 && (_loc4_ == 8 || _loc4_ == 12 || _loc4_ == 16)) {
				_loc3_.paradeError = null;
				return true;
			}
			if (_loc5_) {
				_loc3_.paradeError = "动物生产中，请稍后。";
			} else {
				_loc3_.paradeError = "主人没有设置欢迎队形。";
			}
			return false;
		}
		_loc3_.paradeError = "主人没有设置欢迎队形。";
		return false;
	}

	// MainCommand.as:3649-3665
	private function setMarkList(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = this.mainData.friendList;
		var _loc3_:Int = As3.intOf(this.mainData.friendList.length);
		var _loc4_:Int = 0;
		while (_loc4_ < _loc3_) {
			if (As3.truthy(Reflect.field(param1, Std.string(Reflect.field(_loc2_[_loc4_], "uin"))))) {
				Reflect.setField(_loc2_[_loc4_], "userName", Reflect.field(param1, Std.string(Reflect.field(_loc2_[_loc4_], "uin"))));
			}
			_loc4_++;
		}
		this.mainData.updateMark = param1;
		var _loc5_:Float = CommonData.serverTime + 86400 * 3;
		this.localData.setObject("mc" + Version.value + Reflect.field(this.mainData.host, "uId"), _loc2_, _loc5_, true);
	}

	// MainCommand.as:3667-3678
	private function onComp(param1:Event):Void {
		MaterialLib.getInstance().push(cast(param1.currentTarget, openfl.display.LoaderInfo).applicationDomain);
		if (Reflect.field(this._taskData, "taskId") == 0) {
			this.welcome(true);
		}
		TaskData.getInstance().currentTask = {
			"taskId": Reflect.field(this._taskData, "taskId"),
			"taskFlag": Reflect.field(this._taskData, "taskFlag")
		};
	}

	// MainCommand.as:3680-3687（cropSortBylv——private 比较器：<= → -1
	// else 1，**非三分支**照抄）
	private function cropSortBylv(param1:Dynamic, param2:Dynamic):Int {
		if (As3.intOf(Reflect.field(param1, "lv")) <= As3.intOf(Reflect.field(param2, "lv"))) {
			return -1;
		}
		return 1;
	}

	// MainCommand.as:3689-3723（setBadInfo——坏信息（蚊子/便便）落位；
	// flyNum1/2 对半拆 floor(num/2) 照抄）
	private function setBadInfo(param1:Dynamic):Void {
		var _loc2_:Float = Math.NaN;
		var _loc3_:Float = Math.NaN;
		var arr:Array<Dynamic> = param1 == null ? null : cast param1;
		var first:Dynamic = arr == null ? null : As3.arrAt(arr, 0);
		if (!As3.truthy(param1) || !As3.truthy(first)) {
			this.farmData.flyData = {
				"num": 0,
				"type": 1,
				"flyNum1": 0,
				"flyNum2": 0,
				"mynum": 0
			};
		} else {
			_loc2_ = Math.floor(As3.floatOf(Reflect.field(first, "num")) / 2);
			_loc3_ = As3.floatOf(Reflect.field(first, "num")) - _loc2_;
			Reflect.setField(first, "flyNum1", _loc2_);
			Reflect.setField(first, "flyNum2", _loc3_);
			this.farmData.flyData = first;
		}
		var second:Dynamic = arr == null ? null : As3.arrAt(arr, 1);
		if (!As3.truthy(param1) || !As3.truthy(second)) {
			this.farmData.bbData = {
				"num": 0,
				"type": 2,
				"mynum": 0
			};
		} else {
			this.farmData.bbData = second;
		}
	}

	// MainCommand.as:3725-3728
	public function getGifts():Void {
		this.fr.postRequest("cgi_get_gifts", null, this.getPackageFn);
	}

	// MainCommand.as:3730-3768（activeHunterFn——守卫激活/隐藏应答；
	// `_loc2_` 三元 action 比 "active" → 1/0 照抄）
	private function activeHunterFn(param1:Dynamic):Void {
		var _loc2_:Int = 0;
		var _loc3_:String = null;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160914", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160914", 0);
		if (Reflect.field(param1, "code") == 1) {
			var postData:Dynamic = Reflect.field(param1, "post_data");
			_loc2_ = As3.eqString(Reflect.field(postData, "action"), "active") ? 1 : 0;
			_loc3_ = Reflect.field(postData, "itemId");
			this.mainData.hunter = {
				"id": _loc3_,
				"t": Reflect.field(param1, "itemValidTime"),
				"name": Reflect.field(param1, "itemName"),
				"used": _loc2_
			};
			_loc4_ = this.mainData.userHunters;
			_loc5_ = 0;
			while (_loc5_ < _loc4_.length) {
				if (Reflect.field(_loc4_[_loc5_], "itemId") == _loc3_) {
					Reflect.setField(_loc4_[_loc5_], "status", _loc2_);
				} else {
					Reflect.setField(_loc4_[_loc5_], "status", 0);
				}
				_loc5_++;
			}
			this.mainData.userHunters = _loc4_;
		}
	}

	// MainCommand.as:3770-3800（buyDiyFn——DIY 购买应答：code==1 →
	// buyDiySuccess 事件 data=post_data.itemId + me items 三键写回）
	private function buyDiyFn(param1:Dynamic):Void {
		var _loc2_:CommonEvent = null;
		var _loc3_:Dynamic = null;
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160913", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160913", 0);
		if (Reflect.field(param1, "code") == 1) {
			_loc2_ = new CommonEvent("buyDiySuccess");
			_loc2_.data = Reflect.field(Reflect.field(param1, "post_data"), "itemId");
			dispatchEvent(_loc2_);
			this.mainData.reloadUserItems = true;
			this.floatWindow("购买装饰成功");
			this.addMoney(param1);
			this.addFB(param1);
			this.addExp(param1);
			this.addLevelReward(param1);
			if (this.mainData.me) {
				_loc3_ = this.mainData.items;
				Reflect.setField(Reflect.field(_loc3_, "1"), "id", Reflect.field(Reflect.field(param1, "post_data"), "itemId"));
				Reflect.setField(Reflect.field(_loc3_, "1"), "skin", Reflect.field(Reflect.field(param1, "post_data"), "skinBool"));
				Reflect.setField(Reflect.field(_loc3_, "1"), "msg", Reflect.field(Reflect.field(param1, "post_data"), "msgBool"));
				this.setItems(_loc3_);
			}
		}
	}

	// MainCommand.as:3802-3812
	public function setExpressUser(param1:Dynamic, param2:Bool = false):Void {
		if (param2 || Reflect.field(param1, "uId") == Reflect.field(MData.getInstance().mainData.host, "uId")) {
			JSProxy.toApp(353, "");
		} else {
			JSProxy.toApp(353, JSON.encode(param1));
		}
	}

	// MainCommand.as:3814-3830（forDNA——DNA 支付回环：lastRequestValue
	// 写 dnakey/dnatime 后重发末次请求；`LocalData.lastRequestFn` 函数
	// 字段调用同 validateCode 条）
	public function forDNA(param1:String, param2:String):Void {
		var _loc3_:Dynamic = LocalData.lastRequestValue;
		if (As3.truthy(_loc3_)) {
			Reflect.setField(LocalData.lastRequestValue, "dnakey", param1);
			Reflect.setField(LocalData.lastRequestValue, "dnatime", param2);
		} else {
			LocalData.lastRequestValue = {
				"dnakey": param1,
				"dnatime": param2
			};
		}
		var fn:Dynamic = LocalData.lastRequestFn;
		Reflect.callMethod(null, fn, [LocalData.lastRequestUrl, LocalData.lastRequestValue, LocalData.lastRequestHandle]);
	}

	// MainCommand.as:3832-3840（showWin——param1=="validateCode" 建
	// ValidateCodeWindow；**原版缺陷照抄**：其余值 _loc2_ 恒 null，
	// WControl.open(null)）
	public function showWin(param1:String = "cdkey"):Void {
		var _loc2_:BaseWindow = null;
		if (param1 == "validateCode") {
			_loc2_ = new ValidateCodeWindow();
		}
		WControl.open(_loc2_);
	}

	// MainCommand.as:3842-3847
	public function getCostInfo(param1:Dynamic, param2:Dynamic):Void {
		var _loc3_:Dynamic = {"uin": this.mainData.currentUserUin};
		this.fr.postRequest2("" + this.version + "cgi_farm_exchange", null, param1);
		this.fr.postRequest2("fcg_ws_get_costfeeds", _loc3_, param2);
	}

	// MainCommand.as:3849-3853
	public function friendBackEndPage(param1:String = ""):Void {
		this.mainData.showFriendPage = 1;
		this.pageHandler();
	}

	// MainCommand.as:3855-3863（unread——`MainData.gift || param4` 动态
	// 短路取值 → As3.or）
	private function unread(param1:Int, param2:Int, param3:Int, param4:Int):Void {
		var _loc5_:Dynamic = {};
		Reflect.setField(_loc5_, "a", param1);
		Reflect.setField(_loc5_, "b", param2);
		Reflect.setField(_loc5_, "c", param3);
		Reflect.setField(_loc5_, "d", As3.or(MainData.gift, param4));
		this.mainData.unreadData = _loc5_;
	}

	// MainCommand.as:3865-3877
	public function clearLog():Void {
		var _loc1_:Dynamic = {};
		Reflect.setField(_loc1_, "appid", 358);
		Reflect.setField(_loc1_, "isfeeds", 1);
		Reflect.setField(_loc1_, "uin", MData.getInstance().mainData.currentUserUin);
		var _loc2_:String = "" + Version.value + "hydra_feeds_delete";
		if (Version.value == "") {
			_loc2_ = "hydra_feeds_delete";
		}
		this.fr.postRequest2(_loc2_, _loc1_, this.clearLogFn);
	}

	// MainCommand.as:3879-3948（getAllInfo——profile/msg/sysmsg 三通道
	// 按需请求拼装）
	public function getAllInfo(param1:Bool, param2:Int):Void {
		var _loc3_:Dynamic = null;
		var _loc5_:String = null;
		var _loc4_:Bool = true;
		if (Reflect.field(this.profile, "user") == null) {
			_loc4_ = false;
		}
		LocalData.isMe = param1;
		if (!param1) {
			_loc3_ = {"uId": MData.getInstance().mainData.currentUserId};
			this.isMaster = false;
		} else {
			_loc3_ = {"uId": Reflect.field(MData.getInstance().mainData.host, "uId")};
			this.isMaster = true;
		}
		this.profile = {};
		if (param2 == 0) {
			if (!MainData.loadedProfile) {
				this.mainData.profileLoading = true;
				Reflect.setField(_loc3_, "profile", 1);
				this.fr.postRequest2("cgi_get_user_info", _loc3_, this.getAllInfoFn);
			}
		} else if (param2 == 1) {
			if (!MainData.loadedProfile) {
				this.mainData.profileLoading = true;
				Reflect.setField(_loc3_, "profile", 1);
				this.fr.postRequest2("cgi_get_user_info", _loc3_, this.getAllInfoFn);
			}
			if (!MainData.loadedMsg) {
				this.mainData.profileLoading = true;
				Reflect.setField(_loc3_, "msg", 1);
				_loc5_ = INI.getInstance().getPostUrl() + "chat&act=getAllInfo";
				if (Version.value == "") {
					_loc5_ = INI.getInstance().getPostUrl() + "chat&act=getAllInfo";
				}
				this.fr.postRequest2(_loc5_, _loc3_, this.getAllInfoFn);
			}
		} else if (!MainData.loadedSystemMsg) {
			if (!_loc4_) {
				this.mainData.profileLoading = true;
				Reflect.setField(_loc3_, "profile", 1);
				this.fr.postRequest2("cgi_get_user_info", _loc3_, this.getAllInfoFn);
				this.isFirstLoadSysMsg = true;
			} else {
				this.mainData.profileLoading = true;
				Reflect.setField(_loc3_, "uin", Reflect.field(MData.getInstance().mainData.host, "uin"));
				Reflect.setField(_loc3_, "opuin", Reflect.field(MData.getInstance().mainData.host, "uin"));
				Reflect.setField(_loc3_, "appid", "358");
				Reflect.setField(_loc3_, "msgnum", "300");
				this.fr.postRequest2("" + Version.value + "sysmsg_select", _loc3_, this.getAllInfoFn);
			}
		}
	}

	// MainCommand.as:3950-3957（addExp——`!= 0` 闸滤零，**无 <=0 闸**——
	// 负值照加（与 FarmCommand.addExp 不同，原文如此））
	public function addExp(param1:Dynamic):Void {
		if (As3.hasProp(param1, "addExp") && Reflect.field(param1, "addExp") != 0) {
			Reflect.setField(this.mainData.host, "exp", As3.intOf(Reflect.field(this.mainData.host, "exp")) + As3.intOf(Reflect.field(param1, "addExp")));
			this.mainData.addExp = Reflect.field(param1, "addExp");
		}
	}

	// MainCommand.as:3959-4003（pageHandler——好友分页切片。qzone 头像
	// 补拉走 JSProxy shim 签名）
	private function pageHandler():Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		var _loc6_:Array<Dynamic> = null;
		var _loc7_:Int = 0;
		var _loc1_:Int = this.mainData.friendPageNum;
		var _loc2_:Int = (this.mainData.showFriendPage - 1) * _loc1_;
		var _loc3_:Int = this.mainData.showFriendPage * _loc1_;
		if (_loc3_ > this.mainData.friendList.length) {
			_loc3_ = As3.intOf(this.mainData.friendList.length);
		}
		if (this.mainData.searchFriendValue != "") {
			this.mainData.showFriendList = this.mainData.filterFriendList.slice(_loc2_, _loc3_);
		} else {
			this.mainData.showFriendList = this.mainData.friendList.slice(_loc2_, _loc3_);
		}
		if (this._neddUpdateHead) {
			this.updateHeadList();
		} else if (Version.value == Version.QZONE) {
			_loc4_ = this.mainData.showFriendList;
			_loc5_ = As3.intOf(this.mainData.showFriendList.length);
			_loc6_ = [];
			_loc7_ = 0;
			while (_loc7_ < _loc5_) {
				if (!As3.truthy(Reflect.field(_loc4_[_loc7_], "headPic"))) {
					_loc6_.push(Reflect.field(_loc4_[_loc7_], "uin"));
				}
				_loc7_++;
			}
			if (_loc6_.length > 0) {
				JSProxy.getHeadList(_loc6_, 25, this.setHeadList);
			}
		}
	}

	// MainCommand.as:4005-4011
	private function onIOError(param1:IOErrorEvent):Void {
		TaskData.getInstance().currentTask = {
			"taskId": TaskData.TASK_MAX + 1,
			"taskFlag": 0
		};
	}

	// MainCommand.as:4013-4025
	private function getHistoryFn(param1:Dynamic):Void {
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160918", 0, 14);
			var fn:Dynamic = this.historyCallBackFn;
			Reflect.callMethod(null, fn, [null]);
		} else {
			EventRecorder.recordSueecssEvent("160918", 0);
			var fn2:Dynamic = this.historyCallBackFn;
			Reflect.callMethod(null, fn2, [param1]);
		}
	}

	// MainCommand.as:4027-4043
	public function preview(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (param1 != null) {
			_loc2_ = this.mainData.items;
			this._itemId = Reflect.field(Reflect.field(_loc2_, "1"), "id");
			Reflect.setField(Reflect.field(_loc2_, "1"), "id", Reflect.field(param1, "itemId"));
			this.mainData.items = _loc2_;
		} else {
			_loc2_ = this.mainData.items;
			Reflect.setField(Reflect.field(_loc2_, "1"), "id", this._itemId);
			this.mainData.items = _loc2_;
		}
	}

	// MainCommand.as:4045-4071
	private function saleAllMaterialFn(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160923", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160923", 0);
		this.mainData.reloadUserMaterial = true;
		mc.api.WildData.reloadCrystal = true;
		this.addMoney(param1);
		this.getUserMaterial();
		var _loc2_:Bool = Command.getInstance().mainCommand.taskComp("maichu");
		if (_loc2_) {
			return;
		}
		if (As3.hasProp(param1, "direction") && StringUtil.trim(Reflect.field(param1, "direction")) != "") {
			this.floatWindow(Reflect.field(param1, "direction"));
		} else {
			this.floatWindow(Language.replaceText("saleAllMaterialFnText", {"money": Reflect.field(param1, "money")}));
		}
	}

	// MainCommand.as:4073-4085
	public function getNotice(param1:Dynamic):Void {
		var _loc2_:Int = 0;
		if (Version.value == "qzone") {
			_loc2_ = 1;
		} else {
			_loc2_ = 2;
		}
		this.fr.getRequest("" + Version.value + "cgi_farm_get_common_notice&serviceId=" + _loc2_ + "&appId=358",
			{"uin": Reflect.field(this.mainData.host, "uin")}, param1);
	}

	// MainCommand.as:4087-4110（onInGamePreCheckSuccess——验价成功拉起
	// 宿主支付浮层。PORT-NOTE：`param1["code"] == "1"` 字符串宽松等值 →
	// eqString；ExternalInterface.call("SwfAppLib.pay.showBuy",…) 出口归
	// QQOutlets——独立部署不发送、宿主支付浮层不拉起（购买链在生产不可
	// 达，no-qzone-jsapi 偏差族）；E4X data.sanbox 手译）
	public function onInGamePreCheckSuccess(param1:Dynamic):Void {
		var _loc2_:Int = 0;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160894", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160894", 0);
		if (As3.eqString(Reflect.field(param1, "code"), "1")) {
			this.buyTime = As3.getTimer();
			if (JSProxy.addCallBackProxy != null) {
				var cb:Dynamic = JSProxy.addCallBackProxy;
				Reflect.callMethod(null, cb, ["setBoughtRes", this.onInGameBuySuccess]);
			}
			var root:Xml = xmlNormalize(INI.getInstance().data);
			_loc2_ = As3.intOf(root == null ? null : attrStr(root, "sanbox"));
			QQOutlets.call("SwfAppLib.pay.showBuy", Reflect.field(param1, "url_params"), _loc2_ == 1 ? true : false);
			if (As3.hasProp(param1, "researchext")) {
				ResearchModel.gi().tempUpdate = {"researchext": Reflect.field(param1, "researchext")};
			}
		} else {
			this.alertWindow("error", Reflect.field(param1, "direction"));
		}
	}

	// MainCommand.as:4112-4128（hasMe——`for each` 数组值遍历）
	private function hasMe(param1:Dynamic):Bool {
		var _loc2_:Float = As3.floatOf(Reflect.field(this.mainData.host, "uId"));
		if (!As3.truthy(param1)) {
			return false;
		}
		var arr:Array<Dynamic> = cast param1;
		for (_loc3_ in arr) {
			if (Reflect.field(_loc3_, "userId") == _loc2_ || Reflect.field(_loc3_, "uId") == _loc2_) {
				return true;
			}
		}
		return false;
	}

	// MainCommand.as:4130-4148
	private function getUserHuntersFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160897", 0, 14);
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				this.mainData.userItemErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				return;
			}
		}
		EventRecorder.recordSueecssEvent("160897", 0);
		this.mainData.userItemLoading = false;
		var _loc2_:Array<Dynamic> = [];
		_loc2_ = _loc2_.concat(cast param1);
		this.mainData.userHunters = _loc2_;
	}

	// MainCommand.as:4150-4162
	public function resetUnread(param1:String):Void {
		var _loc2_:Dynamic = this.mainData.unreadData;
		if (param1 == "true") {
			Reflect.setField(_loc2_, "a", 1);
		} else {
			Reflect.setField(_loc2_, "a", 0);
		}
		this.mainData.unreadData = _loc2_;
	}

	// MainCommand.as:4164-4172（share——ExternalInterface 出口归
	// QQOutlets，同 sendStory 条）
	public function share(param1:String, param2:String, param3:String, param4:String = ""):Void {
		QQOutlets.call("fusion2.dialog.share", {
			"title": param1,
			"summary": param2,
			"pics": param3,
			"desc": param4
		});
	}

	// MainCommand.as:4174-4208
	private function activeItemFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:Array<Dynamic> = null;
		var _loc4_:Int = 0;
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160915", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160915", 0);
		if (Reflect.field(param1, "code") == 1) {
			_loc2_ = this.mainData.items;
			Reflect.setField(Reflect.field(_loc2_, "1"), "id", Reflect.field(param1, "id"));
			Reflect.setField(Reflect.field(_loc2_, "1"), "skin", Reflect.field(param1, "skin"));
			Reflect.setField(Reflect.field(_loc2_, "1"), "msg", Reflect.field(param1, "msg"));
			this.setItems(_loc2_);
			_loc3_ = this.mainData.userItems;
			_loc4_ = 0;
			while (_loc4_ < _loc3_.length) {
				if (Reflect.field(_loc3_[_loc4_], "itemId") == Reflect.field(param1, "id")
					&& Reflect.field(_loc3_[_loc4_], "yellowtype") == 0) {
					Reflect.setField(_loc3_[_loc4_], "status", 1);
				} else {
					Reflect.setField(_loc3_[_loc4_], "status", 0);
				}
				_loc4_++;
			}
			this.mainData.userItems = _loc3_;
		}
	}

	// MainCommand.as:4210-4232
	private function getSeedInfoFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		var _loc3_:Array<Dynamic> = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc2_ = Reflect.field(param1, "errorType");
			if (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut") {
				this.mainData.shopSeedErr = "请求超时，" + "<a href='event:reload'><u><font color='#ff6600'>点击重试</font></u></a>";
				EventRecorder.recordErrorEvent(EventRecorder.MC_ANIMAL, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
				return;
			}
		} else {
			EventRecorder.recordSueecssEvent(EventRecorder.MC_ANIMAL, As3.getTimer() - this.requestStartTime);
			this.mainData.shopSeedLoading = false;
			_loc3_ = [];
			this.mainData.seedInfo = _loc3_.concat(cast param1);
			this.cacheSeedsData = this.mainData.seedInfo;
		}
	}

	// MainCommand.as:4234-4253（qqBuyDiyFn——FB 通道 DIY 应答；
	// buyDiyData 键读 Reflect）
	private function qqBuyDiyFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = {};
		if (Reflect.field(param1, "code") == 0) {
			if (As3.hasProp(this.buyDiyData, "exp") && Reflect.field(this.buyDiyData, "exp") != 0) {
				this.levelUp(As3.intOf(Reflect.field(this.buyDiyData, "exp")));
				this.addExp(this.buyDiyData);
				this.mainData.reloadUserItems = true;
				this.alertWindow("success", "购买装饰成功");
			}
		} else {
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "msg"));
		}
		this.buyDiyFn(_loc2_);
	}

	// MainCommand.as:4255-4272（sendChatFn——code 真 → profile.chat 换位
	// 重设 profile——**不走 checkErrorReturn/alertWindow**）
	private function sendChatFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160924", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160924", 0);
		if (As3.truthy(Reflect.field(param1, "code"))) {
			_loc2_ = this.mainData.profile;
			if (_loc2_ != null) {
				Reflect.setField(_loc2_, "chat", Reflect.field(param1, "chat"));
			}
			this.mainData.profile = _loc2_;
		}
	}

	// MainCommand.as:4274-4278
	public function saleAll():Void {
		var _loc1_:Dynamic = {"saleAll": 1};
		this.fr.postRequest("cgi_sale_product", _loc1_, this.saleAllFn);
	}

	// MainCommand.as:4280-4301（buyFoodFn——`data.money = -data.money`
	// 取负入账（正成本线形同 buySeedFn 条：cgi_buy_food.php:49 无负号）；
	// setTimeout 2000 闭包写 farmOperate——As3.setTimeout 零参闭包捕获）
	public function buyFoodFn(param1:Dynamic):Void {
		var data:Dynamic = param1;
		if (this.checkErrorReturn(data)) {
			EventRecorder.recordErrorEvent("160907", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160907", 0);
		MData.getInstance().farmData.reloadUserSeed = true;
		Reflect.setField(data, "money", -As3.floatOf(Reflect.field(data, "money")));
		this.addMoney(data);
		this.floatWindow(Reflect.field(data, "alert"));
		var fd:FarmData = this.farmData;
		As3.setTimeout(function():Void {
			fd.farmOperate = {
				"text": "已放入物品包",
				"type": "toolBar",
				"toolName": "package"
			};
		}, 2000);
	}

	// MainCommand.as:4303-4306
	private function setFarmlandData(param1:Array<Dynamic>):Void {
		this.mainData.animalData = param1;
	}

	// MainCommand.as:4308-4316
	public function updateTask():Void {
		if (this._tasking) {
			return;
		}
		this._tasking = true;
		this.fr.postRequest("cgi_up_task", {"act": 2}, this.updateTaskFn);
	}

	// MainCommand.as:4318-4344（gotoPlayMill——加工坊进入门控；等级
	// 分支逐字）
	public function gotoPlayMill():Void {
		var _loc1_:Float = this.mainData.millLimitYDLevel;
		if (this.mainData.millOpened) {
			this.enterMill();
		} else if (As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) >= 1 || _loc1_ == 0) {
			if (_loc1_ == 1 && (Reflect.field(this.mainData.host, "yellowlevel") == 0 || Reflect.field(this.mainData.host, "yellowlevel") == 1)) {
				this.enterMill();
			} else if (As3.floatOf(Reflect.field(this.mainData.host, "yellowlevel")) >= _loc1_) {
				this.enterMill();
			} else {
				this.showMillInfo(As3.intOf(_loc1_));
			}
		} else {
			this.showMillInfo(As3.intOf(_loc1_));
		}
	}

	// MainCommand.as:4346-4378（getFloatTipHunter——猎人浮动提示气泡；
	// 视觉参数逐字照抄。PORT-NOTE：`_loc5_.load` 猎人图远程加载——按
	// 资产规则远程图归 shim 出口（QQOutlets.loadImage：独立部署无宿主
	// 不发送，留空位与原版非 QZone 部署 IOError 兜底一致））
	private function getFloatTipHunter(param1:String, param2:Int):Sprite {
		var _loc3_:Sprite = null;
		var _loc4_:MovieClip = null;
		var _loc5_:Loader = null;
		var _loc6_:TextField = null;
		var _loc7_:TextFormat = null;
		if (!As3.truthy(this.lastTip)) {
			_loc3_ = new Sprite();
			_loc3_.mouseChildren = false;
			_loc3_.mouseEnabled = false;
			_loc4_ = cast MaterialLib.getInstance().getMaterial("FloatingWindowBg2");
			_loc5_ = new Loader();
			if (_loc4_ != null) {
				_loc4_.addChild(_loc5_);
			}
			QQOutlets.loadImage(_loc5_, new URLRequest(GetCropID.getHunterPicUrl("CatchImg_" + param2, true)));
			_loc5_.x = 13;
			_loc5_.y = 13;
			if (_loc4_ != null) {
				_loc3_.addChild(_loc4_);
			}
			_loc7_ = new TextFormat("Verdana", 14, 8999699, null, null, null, null, null, TextFormatAlign.LEFT);
			_loc7_.leading = 5;
			_loc6_ = new TextField();
			_loc6_.selectable = false;
			_loc6_.defaultTextFormat = _loc7_;
			_loc6_.width = 220;
			_loc6_.x = 102;
			_loc6_.y = 45;
			_loc6_.wordWrap = true;
			_loc6_.multiline = true;
			_loc6_.htmlText = param1;
			_loc3_.addChild(_loc6_);
		}
		return _loc3_;
	}

	// MainCommand.as:4380-4440
	private function unLockCropFn(param1:Dynamic):Void {
		var _loc2_:Bool = false;
		var _loc3_:Array<Dynamic> = null;
		var _loc4_:Int = 0;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160902", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160902", 0);
		trace("unlock " + Reflect.field(Reflect.field(param1, "post_data"), "cId"));
		this.debugLock();
		if (this.checkErrorReturn(param1)) {
			return;
		}
		if (As3.truthy(Reflect.field(param1, "code"))) {
			var postData:Dynamic = Reflect.field(param1, "post_data");
			if (As3.truthy(As3.hasProp(postData, "type")) && As3.eqString(Reflect.field(postData, "type"), "11")) {
				_loc2_ = true;
				_loc3_ = this.mainData.userMaterial;
			} else {
				_loc2_ = false;
				_loc3_ = this.mainData.userCrop;
			}
			_loc4_ = 0;
			while (_loc4_ < _loc3_.length) {
				if (Reflect.field(_loc3_[_loc4_], "cId") == Reflect.field(postData, "cId")) {
					if (_loc2_) {
						Reflect.setField(_loc3_[_loc4_], "isLock", 0);
					} else {
						Reflect.setField(_loc3_[_loc4_], "lock", 0);
					}
					if (_loc2_) {
						this.mainData.userMaterial = _loc3_;
					} else {
						this.mainData.userCrop = _loc3_;
					}
					break;
				}
				_loc4_++;
			}
			this.mainData.lockCropData = {
				"lock": 0,
				"cId": Reflect.field(postData, "cId"),
				"type": Reflect.field(param1, "type")
			};
		}
		this.debugLock();
	}

	// MainCommand.as:4442-4445
	private function addAnimal(param1:Dynamic):Void {
		this.mainData.animalAddArray = Reflect.field(param1, "animal");
	}

	// MainCommand.as:4447-4458
	public function getUserItems():Void {
		if (this.mainData.reloadUserItems) {
			this.mainData.userItemLoading = true;
			this.fr.postRequest2("cgi_get_useritem", null, this.getUserItemsFn);
		} else {
			this.getUserItemsFn(this.mainData.userItems);
		}
	}

	// —— E4X 手译助手（GetCropID/INI 同款私有助手模式）——

	// Document → firstElement 穿透归一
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

	// E4X `.@attr` 取值：属性缺失 → 空串（E4X 空 XMLList 的 String 化）
	private static function attrStr(e:Xml, name:String):String {
		if (e == null) {
			return "";
		}
		var v:String = e.get(name);
		return v == null ? "" : v;
	}

	// E4X `data.wild[0].@url`（wild 子元素第一件的属性）——setUserFarm
	// beastConfigUrl 一处专用
	private static function beastXmlAttr(data:Dynamic, attr:String):String {
		var root:Xml = xmlNormalize(data);
		if (root == null) {
			return "";
		}
		for (w in root.elementsNamed("wild")) {
			return attrStr(w, attr);
		}
		return "";
	}
}
