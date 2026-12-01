package module.monthBegin;

import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;

/**
 * module.monthBegin.MonthBeginModel —— MonthBeginModel.as 的签名面 stub
 * （原类归「月初献礼活动」子模块后续片充真身——非 issue #88 范围；#88
 * 命令层 MainCommand.onInGameBuySuccess 的 MonthBegin 分支经 gi() 派发
 * MonthBeginEvent）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/module/monthBegin/MonthBeginModel.as。
 */
@:keep
class MonthBeginModel extends EventDispatcher {
	// MonthBeginModel.as:15（原文拼写 intence，照抄——stub 初版误记
	// intance，按反编译原文订正）
	private static var intence:MonthBeginModel;

	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// MonthBeginModel.as:37-44
	public static function gi():MonthBeginModel {
		if (intence == null) {
			intence = new MonthBeginModel();
		}
		return intence;
	}

	// MonthBeginModel.as:64-88（isMonthBeginToday 充真身——issue #93
	// MyIconBar.monthBeginFn 消费，后续模块依赖；体本身纯逻辑不涉
	// 切割面，按原文逐字落）。SharedObject 无记录 → true；有记录则
	// 服务器当前日与记录同日（年月日全等）→ false，否则 true。
	// PORT-NOTE：`new Date(int(getObject)*1000)` 的 int*int 溢出语义在
	// AVM2 证据不足（调用点 monthBeginFn 在原文亦无私有调用链的死代码），
	// 按直译落地
	public function isMonthBeginToday(param1:UInt):Bool {
		var _loc2_:Bool = true;
		var _loc3_:common.LocalData = common.LocalData.getInstance();
		var _loc4_:UInt = param1;
		if (_loc3_.getObject("monthbegin_" + _loc4_) == null) {
			return _loc2_;
		}
		var _loc5_:Date = Date.fromTime(common.CommonData.serverTime * 1000);
		var _loc6_:Date = Date.fromTime(shim.As3.intOf(_loc3_.getObject("monthbegin_" + _loc4_)) * 1000);
		if (_loc5_.getFullYear() == _loc6_.getFullYear()) {
			if (_loc5_.getMonth() == _loc6_.getMonth()) {
				if (_loc5_.getDate() == _loc6_.getDate()) {
					_loc2_ = false;
				}
			}
		}
		return _loc2_;
	}
}
