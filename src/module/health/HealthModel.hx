package module.health;

import com.qzone.qfa.events.CommandEvent;
import common.CommonData;
import common.Consts;
import common.Session;
import common.Settings;
import entities.HealthMode;
import events.CommonEvent;
import framework.net.CommandDefs;
import framework.net.NetHelper;
import framework.net.vo.ServiceResultVO;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import shim.As3;

/**
 * module.health.HealthModel —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/module/health/HealthModel.as
 * （278 行；行号注释指该文件），规格 spec/modules/quickshoot-ui.json
 * （health 族类条目 + note 7 状态机说明）。
 *
 * AS3 的 `internal` 成员按 CLAUDE.md 映射 private——HealthController 是
 * 同模块唯一读取方（走 @:access 同源私读，见该类头注）。
 *
 * PORT-NOTE(松等数值化)：:134 的 `_loc1_.hours == _loc2_[0]` 是 Int 与
 * String 的 AS3 松等数值强转（部署 time 小时位带前导零，user_init.php:34
 * 默认 '08|00'——8 == "08" 为 true）；Haxe 无松等，比较两侧统一走
 * As3.floatOf 数值化等价，字符串严等会让 canCancel 翻转链整段坏死
 * （HealthModelTest leading-zero 行钉此）。m_extra/body 的 Dynamic 键读
 * `x["k"]` 按既有先例落 Reflect.field + floatOf（cpp 裸 [] 走不到）。
 *
 * PORT-NOTE(setHours 等价)：:159 `_loc4_.setHours(_loc2_ + 8)` 只读回
 * getHours() 分量，溢出归 (h+8)%24 等效——Haxe Date 不可变、构造器归一
 * 越界分量（eval 实证 new Date(2009,11,1,30,30,0).getHours()==6），直接
 * 以 hour=_loc2_+8 构造同一对象，无 shim 需求。
 *
 * PORT-NOTE(纪元毫秒构造)：`new Date(serverTime * 1000)` → Date.fromTime，
 * 与 CommonData 既有先例同（serverTime 是 Float，*1000 无 Int32 回绕面）。
 */
@:keep
class HealthModel extends EventDispatcher {
	// HealthModel.as:19（AS3 internal → private；测试经 @:access 引用）
	private static final EVENT_RESULT:String = "OpenCloseResult";

	// HealthModel.as:21
	private static final EVENT_HEALTH_MODE_TIMEOUT:String = "HealthModeTimeout";

	// HealthModel.as:23
	private var m_session:Session;

	// HealthModel.as:25
	private var healthModePeriod:String;

	// HealthModel.as:27
	private var healthModeTime:String;

	// HealthModel.as:29
	private var m_toBeSet:String;

	// HealthModel.as:31
	private var m_needLvl:Int;

	// HealthModel.as:33
	private var currentFarmhealthModeTime:String;

	// HealthModel.as:35
	private var healthModeOpened:Bool;

	// HealthModel.as:37
	private var canCancelHealthMode:Bool;

	// HealthModel.as:39
	private var currentFarmHealthModePeriod:String;

	// HealthModel.as:41（Number → Float）
	private var healthModeEndTime:Float;

	// HealthModel.as:43-57。原版 `parseInt(_loc1_)` 是 AS3 全局 parseInt
	// （前缀解析，"12x"→12）→ As3.parseInt 返 Float，写 int 槽按 AS3 VM
	// 的 NaN/小数强转语义 Std.int 截断（缺键被 :48 null 门挡住，正常部署
	// nc.htm:19 恒有 hmv2level="0"）
	public function new() {
		super();
		this.m_needLvl = 0;
		var _loc1_:String = Settings.getInstance().getStringAttribute("hmv2level");
		if (_loc1_ != null) {
			this.m_needLvl = Std.int(As3.parseInt(_loc1_));
		}
		this.m_toBeSet = "";
		this.healthModeEndTime = 0;
		this.canCancelHealthMode = false;
		this.healthModeOpened = false;
		this.m_session = Session.getInstance();
	}

	// HealthModel.as:59-67
	public function openHealthMode(param1:String, param2:String):Void {
		if (param1 == "" || param2 == "") {
			return;
		}
		this.m_toBeSet = param1 + "|" + param2;
		NetHelper.sendRequest(CommandDefs.CMD_OPEN_HEALTH, {"time": this.m_toBeSet}, this.onOpened, this.onError);
	}

	// HealthModel.as:69-97。`param1.result as ServiceResultVO` 的 as 转型
	// 失败回 null → Std.isOfType 门；code==1 松等 → floatOf 数值化（见类头）
	private function onOpened(param1:CommandEvent):Void {
		var _loc4_:String = null;
		if (param1 == null || param1.result == null) {
			return;
		}
		var _loc2_:ServiceResultVO = Std.isOfType(param1.result, ServiceResultVO) ? cast(param1.result, ServiceResultVO) : null;
		if (_loc2_ == null) {
			return;
		}
		var _loc3_:Dynamic = _loc2_.m_extra;
		if (As3.floatOf(Reflect.field(_loc3_, "code")) == 1) {
			_loc4_ = Std.string(Reflect.field(_loc3_, "date")).split("|")[0];
			this.healthModePeriod = _loc4_.substr(0, 4) + "年" + _loc4_.substr(5, 2) + "月" + _loc4_.substr(8, 2) + "日";
			_loc4_ = Std.string(Reflect.field(_loc3_, "date")).split("|")[1];
			this.healthModePeriod += "-" + _loc4_.substr(0, 4) + "年" + _loc4_.substr(5, 2) + "月" + _loc4_.substr(8, 2) + "日";
			this.canCancelHealthMode = true;
			this.healthModeOpened = true;
			this.healthModeTime = this.m_toBeSet;
			dispatchEvent(new CommonEvent(EVENT_RESULT, {
				"mode": 1,
				"success": true
			}));
			this.m_toBeSet = "";
		}
	}

	// HealthModel.as:99-102
	public var needLevel(get, never):Int;

	private function get_needLevel():Int {
		return this.m_needLvl;
	}

	// HealthModel.as:104-139。:134 的 hours/minutes 对 String 槽的松等
	// 数值强转两侧统一 floatOf（部署 '08|30' 前导零形态——字符串比较会把
	// "8">"08" 误判翻转，见类头）；:132/:161 new Date(秒*1000) →
	// Date.fromTime
	public function updateHealthMode():Void {
		var _loc1_:Date = null;
		var _loc2_:Array<Dynamic> = null;
		if (this.checkTimeCanPick() == true) {
			if (this.m_session.healthModeValid == true || this.m_session.currentFarmHealthModeValid == true) {
				if (this.m_session.me == true) {
					if (CommonData.serverTime >= this.healthModeEndTime) {
						this.healthModeOpened = false;
						this.canCancelHealthMode = true;
					}
					this.m_session.healthModeValid = false;
					this.m_session.healthModeTimeOut = true;
				} else {
					this.m_session.currentFarmHealthModeValid = false;
					this.m_session.healthModeTimeOut = true;
				}
				dispatchEvent(new Event(EVENT_HEALTH_MODE_TIMEOUT));
			}
		}
		if (this.healthModeOpened == true && this.canCancelHealthMode == true && this.healthModeTime != "") {
			_loc1_ = Date.fromTime(CommonData.serverTime * 1000);
			_loc2_ = this.healthModeTime.split("|");
			if ((_loc1_.getHours() == As3.floatOf(_loc2_[0]) && _loc1_.getMinutes() >= As3.floatOf(_loc2_[1]))
				|| _loc1_.getHours() > As3.floatOf(_loc2_[0])) {
				this.canCancelHealthMode = false;
			}
		}
	}

	// HealthModel.as:141-182。AS3 parseFloat(x) → As3.floatOf（同前缀解析
	// 语义）；:158-160 的 setHours 溢出归一以构造器归一等价（见类头
	// PORT-NOTE），循环与分钟边界逐字
	private function checkTimeCanPick():Bool {
		var _loc1_:Array<Dynamic> = null;
		if (this.m_session.healthModeValid == true && this.healthModeTime != "") {
			_loc1_ = this.healthModeTime.split("|");
		} else if (this.m_session.currentFarmHealthModeValid == true && this.currentFarmhealthModeTime != "") {
			_loc1_ = this.currentFarmhealthModeTime.split("|");
		}
		if (_loc1_ == null) {
			return true;
		}
		var _loc2_:Float = As3.floatOf(_loc1_[0]);
		var _loc3_:Float = As3.floatOf(_loc1_[1]);
		var _loc4_:Date = new Date(2009, 11, 1, Std.int(_loc2_ + Consts.HEALTH_MODE_TOTAL_HOURS), Std.int(_loc3_), 0);
		var _loc5_:Float = _loc4_.getHours();
		var _loc6_:Date = Date.fromTime(CommonData.serverTime * 1000);
		var _loc7_:Int = _loc6_.getHours();
		var _loc8_:Bool = true;
		var _loc9_:Float = _loc2_;
		var _loc10_:Float = _loc2_ + Consts.HEALTH_MODE_TOTAL_HOURS;
		while (_loc9_ < _loc10_) {
			if (_loc9_ % 24 == _loc7_) {
				_loc8_ = false;
			}
			_loc9_++;
		}
		if (_loc7_ == _loc5_) {
			if (_loc6_.getMinutes() < _loc3_) {
				_loc8_ = false;
			}
		}
		return _loc8_;
	}

	// HealthModel.as:184-204
	private function onClosed(param1:CommandEvent):Void {
		if (param1 == null || param1.result == null) {
			return;
		}
		var _loc2_:ServiceResultVO = Std.isOfType(param1.result, ServiceResultVO) ? cast(param1.result, ServiceResultVO) : null;
		if (_loc2_ == null) {
			return;
		}
		if (As3.floatOf(Reflect.field(_loc2_.m_extra, "code")) == 1) {
			this.canCancelHealthMode = false;
			this.healthModeOpened = false;
			dispatchEvent(new CommonEvent(EVENT_RESULT, {
				"mode": 0,
				"success": true
			}));
		}
	}

	// HealthModel.as:206-209
	public function closeHealthMode():Void {
		NetHelper.sendRequest(CommandDefs.CMD_OPEN_HEALTH, {"close": 1}, this.onClosed, this.onError);
	}

	// HealthModel.as:211-232。cmdID==CMD_OPEN_HEALTH 松等 → floatOf 数值化；
	// 开与关同走 cmd 110，关闭失败也进 mode:1 分支（原版缺陷照译，测试钉）
	private function onError(param1:CommandEvent):Void {
		if (param1 == null || param1.body == null) {
			return;
		}
		if (As3.floatOf(Reflect.field(param1.body, "cmdID")) == CommandDefs.CMD_OPEN_HEALTH) {
			dispatchEvent(new CommonEvent(EVENT_RESULT, {
				"mode": 1,
				"success": false
			}));
			this.m_toBeSet = "";
		} else {
			dispatchEvent(new CommonEvent(EVENT_RESULT, {
				"mode": 0,
				"success": false
			}));
		}
	}

	// HealthModel.as:234-274。set-only 访问器 → (never, set)；Haxe setter
	// 须返参（原 void 无返回值语义不受影响）；me 分叉与恒写四行逐字
	public var healthMode(never, set):HealthMode;

	private function set_healthMode(param1:HealthMode):HealthMode {
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:String = null;
		var _loc6_:String = null;
		var _loc2_:Bool = param1._valid == 1;
		var _loc3_:String = "";
		if (param1._date != "") {
			_loc4_ = param1._date.split("|");
			if (_loc4_ == null || _loc4_.length < 2) {
				return param1;
			}
			_loc5_ = _loc4_[0];
			_loc3_ = _loc5_.substr(0, 4) + "年" + _loc5_.substr(5, 2) + "月" + _loc5_.substr(8, 2) + "日";
			_loc6_ = _loc4_[1];
			_loc3_ += "-";
			_loc3_ += _loc6_.substr(0, 4) + "年" + _loc6_.substr(5, 2) + "月" + _loc6_.substr(8, 2) + "日";
		}
		if (this.m_session.me == true) {
			this.m_session.healthModeValid = _loc2_;
			this.healthModeTime = param1._time;
			this.healthModePeriod = _loc3_;
			this.healthModeOpened = param1._set == 1 || _loc2_;
			this.healthModeEndTime = param1._endTime;
			if (param1._set == 1 && param1._canClose == 1) {
				this.canCancelHealthMode = true;
			} else {
				this.canCancelHealthMode = false;
			}
		}
		this.currentFarmhealthModeTime = param1._time;
		this.currentFarmHealthModePeriod = _loc3_;
		this.m_session.currentFarmHealthModeValid = _loc2_;
		this.m_session.healthModeTimeOut = false;
		return param1;
	}
}
