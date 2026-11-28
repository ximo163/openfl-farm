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
	// MonthBeginModel.as:30（原文拼写 intance，照抄）
	private static var intance:MonthBeginModel;

	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// MonthBeginModel.as:37-44
	public static function gi():MonthBeginModel {
		if (intance == null) {
			intance = new MonthBeginModel();
		}
		return intance;
	}
}
