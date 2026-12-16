package module.health;

import com.qzone.utils.StringUtil;
import common.CommonData;
import common.Consts;
import common.Language;
import common.Session;
import common.misc.time.CountDown;
import common.view.window.BaseWindow;
import entities.Player;
import events.CommonEvent;
import framework.base.Controller;
import interfaces.IMsgCenter;
import openfl.events.TextEvent;
import shim.As3;

/**
 * module.health.HealthController —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/module/health/HealthController.as
 * （332 行；行号注释指该文件），规格 spec/modules/quickshoot-ui.json
 * （health 族类条目 + note 7）。健康模式控制器：MSG_SHOW_HEALTHMODE 开窗
 * （黄钻等级门/生效中提示/取消或开启两态 HealthView）、MSG_CHECK_HEALTHMODE
 * 封禁窗内采摘拦截提示（自己/好友两族文案）、超时链转发
 * MSG_HEALTHMODE_TIMEOUT + MSG_HEALTH_MODE_OPEN_CHANGED，onGameLoop 走
 * CountDown(HEALTH_MODE_COUNTDOWN) 节拍驱动 model.updateHealthMode。
 *
 * PORT-NOTE：base Controller 的 m_view/m_model 是 Dynamic——m_view.data
 * 的 Dynamic 裸写禁则走第一通道 cast HealthView 再写（HealthView extends
 * BaseWindow 有真 data 槽，运行时恒是该类，as 强转恒过）；m_model 的
 * addEventListener 动态调用照译（WarehouseController 先例——cpp 动态方法
 * 调用安全、裸写才禁）。HealthModel 的 EVENT_* 原文 internal → 本类
 * private 跨类读走 @:access（WarehouseController/FriendsController 先例）。
 * `as HealthModel/as Player/as IMsgCenter/as BaseWindow` 的 as 强转 →
 * Std.isOfType 门；`new Date()+setTime(毫秒)` → Date.fromTime；
 * `/^\s*|\s*$/g` 首尾去空白 → StringTools.trim（语义同一）；`@x` 全局替换
 * → EReg "g"（替换串无 $ 模式，直译）；data["sync"]/["success"] 的
 * `== true` 松等 → As3.truthy（WarehouseController 先例）、["mode"]==0/1
 * 数值松等 → As3.floatOf；int 槽的隐式截断（parseFloat 入 int、数组
 * length 入 int）→ As3.intOf/Std.int。
 *
 * 原版缺陷照抄不修正：:183 关闭失败警告窗键名 tile（title 笔误——窗口
 * 标题落默认）；`@healModeTotalHour` 键名 heal 拼写逐字。
 */
@:access(module.health.HealthModel)
@:keep
class HealthController extends Controller {
	// HealthController.as:19
	private var m_updateFreq:CountDown;

	// HealthController.as:21-24
	public function new() {
		super(null);
	}

	// HealthController.as:26-30
	private function onHealthModeTimeout(param1:CommonEvent):Void {
		module.app.dispatchEvent(new CommonEvent(Consts.MSG_HEALTHMODE_TIMEOUT, null));
		module.app.dispatchEvent(new CommonEvent(Consts.MSG_HEALTH_MODE_OPEN_CHANGED, {"open": this.model.healthModeOpened}));
	}

	// HealthController.as:32-114。me/已开启/好友三族文案的 @time/@endDate/
	// @now 替换与开窗宽度差（440/440/410）逐字；sync==true 时回填 valid
	private function onCheckHealthMode(param1:CommonEvent):Void {
		var _loc12_:String = null;
		var _loc2_:Date = Date.fromTime(CommonData.serverTime * 1000);
		var _loc3_:String = StringUtil.getZeroString(_loc2_.getHours()) + ":" + StringUtil.getZeroString(_loc2_.getMinutes());
		var _loc4_:Array<Dynamic> = this.model.healthModeTime.split("|");
		var _loc5_:Int = Std.int((As3.floatOf(_loc4_[0]) + Consts.HEALTH_MODE_TOTAL_HOURS) % 24);
		var _loc6_:String = _loc4_[0] + ":" + _loc4_[1] + "-" + StringUtil.getZeroString(_loc5_) + ":" + _loc4_[1];
		var _loc7_:String = "";
		var _loc8_:String = this.model.healthModePeriod;
		if (_loc8_ != "") {
			_loc7_ = _loc8_.split("-")[1];
			_loc12_ = _loc6_.split("-")[1];
			_loc12_ = StringTools.trim(_loc12_);
			_loc7_ = _loc7_ + "&nbsp;" + _loc12_;
		}
		var _loc9_:Bool = false;
		if (param1 != null && param1.data != null && As3.truthy(Reflect.field(param1.data, "sync")) == true) {
			_loc9_ = true;
		}
		var _loc10_:Session = Session.getInstance();
		var _loc11_:String = "";
		if (_loc10_.me == true) {
			_loc11_ = Reflect.field(Language.L, "HM_SELF_PICK");
			_loc11_ = new EReg("@time", "g").replace(_loc11_, _loc6_);
			if (_loc7_ != "") {
				_loc11_ = new EReg("@endDate", "g").replace(_loc11_, _loc7_);
			}
			_loc11_ = new EReg("@now", "g").replace(_loc11_, _loc3_);
			openWindow(Consts.WINDOW_NAME_ALERT, {
				"text": _loc11_,
				"type": Consts.ALERT_TYPE_TEXT,
				"width": 440,
				"title": Reflect.field(Language.L, "HM_TITLE")
			});
			if (_loc9_ == true) {
				_loc10_.healthModeValid = true;
			}
		} else if (this.model.healthModeOpened == true) {
			_loc11_ = Reflect.field(Language.L, "HM_TO_PICK_FRIEND");
			_loc11_ = new EReg("@time", "g").replace(_loc11_, _loc6_);
			if (_loc7_ != "") {
				_loc11_ = new EReg("@endDate", "g").replace(_loc11_, _loc7_);
			}
			_loc11_ = new EReg("@now", "g").replace(_loc11_, _loc3_);
			openWindow(Consts.WINDOW_NAME_ALERT, {
				"text": _loc11_,
				"type": Consts.ALERT_TYPE_TEXT,
				"width": 440,
				"title": Reflect.field(Language.L, "HM_TITLE")
			});
		} else {
			_loc4_ = this.model.currentFarmhealthModeTime.split("|");
			_loc8_ = this.model.currentFarmHealthModePeriod;
			_loc5_ = Std.int((As3.floatOf(_loc4_[0]) + Consts.HEALTH_MODE_TOTAL_HOURS) % 24);
			_loc6_ = _loc4_[0] + ":" + _loc4_[1] + "-" + StringUtil.getZeroString(_loc5_) + ":" + _loc4_[1];
			_loc11_ = Reflect.field(Language.L, "HM_FRIEND_PICK");
			_loc11_ = new EReg("@time", "g").replace(_loc11_, _loc6_);
			_loc11_ = new EReg("@now", "g").replace(_loc11_, _loc3_);
			openWindow(Consts.WINDOW_NAME_ALERT, {
				"text": _loc11_,
				"type": Consts.ALERT_TYPE_TEXT,
				"width": 410,
				"textLinkHandle": this.onWhatsHealthMode,
				"title": Reflect.field(Language.L, "HM_TITLE")
			});
			if (_loc9_ == true) {
				_loc10_.currentFarmHealthModeValid = true;
			}
		}
	}

	// HealthController.as:116-119（`m_model as HealthModel` 的 as 强转 →
	// Std.isOfType 门）
	public var model(get, never):HealthModel;

	private function get_model():HealthModel {
		return Std.isOfType(m_model, HealthModel) ? cast(m_model, HealthModel) : null;
	}

	// HealthController.as:121-187。开关应答的四分支文案逐字；:183 的
	// tile 笔误（title 落默认）照抄
	private function onHealthModelResult(param1:CommonEvent):Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		var _loc6_:String = null;
		if (param1 == null || param1.data == null) {
			return;
		}
		var _loc2_:String = "";
		var _loc3_:Dynamic = param1.data;
		if (As3.floatOf(Reflect.field(_loc3_, "mode")) == 0) {
			if (As3.truthy(Reflect.field(_loc3_, "success")) == true) {
				_loc2_ = Reflect.field(Language.L, "HM_CLOSE_SUCCESS");
				openWindow(Consts.WINDOW_NAME_ALERT, {
					"text": _loc2_,
					"type": Consts.ALERT_TYPE_TEXT,
					"width": 400,
					"title": Reflect.field(Language.L, "HM_TITLE")
				});
				module.app.dispatchEvent(new CommonEvent(Consts.MSG_HEALTH_MODE_OPEN_CHANGED, {"open": this.model.healthModeOpened}));
			} else {
				_loc2_ = Reflect.field(Language.L, "HM_SET_FAILED");
				openWindow(Consts.WINDOW_NAME_ALERT, {
					"text": _loc2_,
					"type": Consts.ALERT_TYPE_ERROR,
					"title": Reflect.field(Language.L, "HM_TITLE")
				});
			}
		} else if (As3.floatOf(Reflect.field(_loc3_, "mode")) == 1) {
			if (As3.truthy(Reflect.field(_loc3_, "success")) == true) {
				_loc2_ = Reflect.field(Language.L, "HM_OPEN_SUCCESS");
				_loc4_ = this.model.healthModeTime.split("|");
				if (_loc4_.length != 2) {
					return;
				}
				_loc5_ = Std.int((As3.floatOf(_loc4_[0]) + Consts.HEALTH_MODE_TOTAL_HOURS) % 24);
				_loc6_ = _loc4_[0] + ":" + _loc4_[1] + "-" + StringUtil.getZeroString(_loc5_) + ":" + _loc4_[1];
				_loc2_ = new EReg("@period", "g").replace(_loc2_, this.model.healthModePeriod);
				_loc2_ = new EReg("@time", "g").replace(_loc2_, _loc6_);
				openWindow(Consts.WINDOW_NAME_ALERT, {
					"text": _loc2_,
					"type": Consts.ALERT_TYPE_TEXT,
					"width": 400,
					"title": Reflect.field(Language.L, "HM_TITLE")
				});
				module.app.dispatchEvent(new CommonEvent(Consts.MSG_HEALTH_MODE_OPEN_CHANGED, {"open": this.model.healthModeOpened}));
			} else {
				_loc2_ = Reflect.field(Language.L, "HM_SET_FAILED");
				openWindow(Consts.WINDOW_NAME_ALERT, {
					"text": _loc2_,
					"type": Consts.ALERT_TYPE_ERROR,
					"tile": Reflect.field(Language.L, "HM_TITLE")
				});
			}
		}
	}

	// HealthController.as:189-192
	private function onWhatsHealthMode(param1:TextEvent):Void {
		this.onOpenWindow(null);
	}

	// HealthController.as:194-202
	public function onGameLoop(param1:Float):Void {
		if (this.m_updateFreq.isReady() == false) {
			return;
		}
		this.m_updateFreq.reset(Consts.HEALTH_MODE_COUNTDOWN);
		this.model.updateHealthMode();
	}

	// HealthController.as:204-216
	private function onCurrentUserChanged(param1:CommonEvent):Void {
		if (param1 == null || param1.data == null) {
			return;
		}
		var _loc2_:Player = Std.isOfType(param1.data, Player) ? cast(param1.data, Player) : null;
		if (_loc2_ == null) {
			return;
		}
		this.model.healthMode = _loc2_._healthMode;
	}

	// HealthController.as:218-289。needLevel 黄钻门（yellowlevel 不足或
	// yellowstatus==0 → HM_UPDATING 提示）、生效中提示、取消（mode:0）与
	// 开启（mode:1）两态 HealthView 开窗逐字；m_view.data 的 Dynamic 裸写
	// 禁则 → cast HealthView 通道（见类头）
	private function onOpenWindow(param1:CommonEvent):Void {
		var _loc7_:Player = null;
		var _loc2_:String = "";
		if (this.model.needLevel > 0) {
			_loc7_ = Session.getInstance().host;
			if (_loc7_._yellowlevel < this.model.needLevel || _loc7_._yellowstatus == 0) {
				_loc2_ = Reflect.field(Language.L, "HM_UPDATING");
				_loc2_ = new EReg("@healModeTotalHour", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_HOURS));
				_loc2_ = new EReg("@hmv2Level", "g").replace(_loc2_, Std.string(this.model.needLevel));
				openWindow(Consts.WINDOW_NAME_ALERT, {
					"type": Consts.ALERT_TYPE_TEXT,
					"text": _loc2_,
					"title": Reflect.field(Language.L, "HM_TITLE"),
					"width": 500
				});
				return;
			}
		}
		var _loc3_:Array<Dynamic> = this.model.healthModeTime.split("|");
		var _loc4_:String = this.model.healthModePeriod;
		var _loc5_:Int = Std.int((As3.floatOf(_loc3_[0]) + Consts.HEALTH_MODE_TOTAL_HOURS) % 24);
		var _loc6_:String = _loc3_[0] + ":" + _loc3_[1] + "-" + StringUtil.getZeroString(_loc5_) + ":" + _loc3_[1];
		if (Session.getInstance().healthModeValid == true) {
			_loc2_ = Reflect.field(Language.L, "HM_VALID");
			_loc2_ = new EReg("@healModeTotalHour", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_HOURS));
			_loc2_ = new EReg("@totalDay", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_DAYS));
			_loc2_ = new EReg("@time", "g").replace(_loc2_, _loc6_);
			_loc2_ = new EReg("@period", "g").replace(_loc2_, this.model.healthModePeriod);
			openWindow(Consts.WINDOW_NAME_ALERT, {
				"type": Consts.ALERT_TYPE_TEXT,
				"text": _loc2_,
				"title": Reflect.field(Language.L, "HM_TITLE"),
				"width": 535
			});
			return;
		}
		if (this.model.healthModeOpened == true) {
			if (this.model.canCancelHealthMode == true) {
				if (m_view == null) {
					m_view = new HealthView(this);
				}
				cast(m_view, HealthView).data = {"mode": 0};
				module.app.farmView.winCtrl.open(Std.isOfType(m_view, BaseWindow) ? cast(m_view, BaseWindow) : null);
				return;
			}
			_loc2_ = Reflect.field(Language.L, "HM_VALID");
			_loc2_ = new EReg("@healModeTotalHour", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_HOURS));
			_loc2_ = new EReg("@totalDay", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_DAYS));
			_loc2_ = new EReg("@time", "g").replace(_loc2_, _loc6_);
			_loc2_ = new EReg("@period", "g").replace(_loc2_, this.model.healthModePeriod);
			openWindow(Consts.WINDOW_NAME_ALERT, {
				"type": Consts.ALERT_TYPE_TEXT,
				"text": _loc2_,
				"title": Reflect.field(Language.L, "HM_TITLE"),
				"width": 535
			});
			return;
		}
		if (m_view == null) {
			m_view = new HealthView(this);
		}
		cast(m_view, HealthView).data = {"mode": 1};
		module.app.farmView.winCtrl.open(Std.isOfType(m_view, BaseWindow) ? cast(m_view, BaseWindow) : null);
	}

	// HealthController.as:291-303
	private function onHostStatusChanged(param1:CommonEvent):Void {
		if (param1 == null || param1.data == null) {
			return;
		}
		var _loc2_:Player = Std.isOfType(param1.data, Player) ? cast(param1.data, Player) : null;
		if (_loc2_ == null) {
			return;
		}
		this.model.healthMode = _loc2_._healthMode;
	}

	// HealthController.as:305-328
	override public function initialze():Void {
		var _loc2_:Player = null;
		if (m_model == null) {
			m_model = new HealthModel();
			_loc2_ = Session.getInstance().currentUser;
			if (_loc2_ != null) {
				this.model.healthMode = _loc2_._healthMode;
			}
			m_model.addEventListener(HealthModel.EVENT_HEALTH_MODE_TIMEOUT, this.onHealthModeTimeout, false, 0, true);
			m_model.addEventListener(HealthModel.EVENT_RESULT, this.onHealthModelResult, false, 0, true);
		}
		var _loc1_:IMsgCenter = Std.isOfType(m_module.app, IMsgCenter) ? cast(m_module.app, IMsgCenter) : null;
		if (_loc1_ != null) {
			_loc1_.addEventListener(Consts.MSG_HOST_CHANGED, this.onHostStatusChanged, false, 0, true);
			_loc1_.addEventListener(Consts.MSG_CURRENT_USER_CHANGED, this.onCurrentUserChanged, false, 0, true);
			_loc1_.addEventListener(Consts.MSG_SHOW_HEALTHMODE, this.onOpenWindow, false, 0, true);
			_loc1_.addEventListener(Consts.MSG_CHECK_HEALTHMODE, this.onCheckHealthMode, false, 0, true);
		}
		this.m_updateFreq = new CountDown(Consts.HEALTH_MODE_COUNTDOWN);
	}
}
