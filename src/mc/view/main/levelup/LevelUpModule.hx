package mc.view.main.levelup;

import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import shim.As3;

/**
 * mc.view.main.levelup.LevelUpModule —— LevelUpModule.as 逐句对应（issue
 * #90 牧场仓库/装饰/升级/任务窗片）。升级弹窗模块壳：ctor 建
 * LevelUpModel + 挂 MainData.USER_LEVEL_UP 监听；__onLevelUp 按
 * param1.data 的 preLevel/nowLevel 跨度 while 循环逐级 new
 * LevelUpWindow(nowLevel,this._model)——**连升多级时每级各弹一窗**，
 * 循环条件 `_loc4_ > _loc3_` 先判后建再自减（等级从高往低逐窗）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpModule.as。
 *
 * PORT-NOTE(int())：`int(_loc2_.preLevel)`/`int(_loc2_.nowLevel)` 是 AS3
 * int 强转（Number 截断、数字字符串解析、undefined→0）→ As3.intOf；
 * data 是 Dynamic 匿名对象，键经 Reflect.field（scan_dyn_writes 禁令）。
 */
@:keep
class LevelUpModule {
	// LevelUpModule.as:10
	private var _model:LevelUpModel;

	// LevelUpModule.as:12-17（ctor——建 model、挂 USER_LEVEL_UP 监听）
	public function new() {
		this._model = new LevelUpModel();
		MData.getInstance().mainData.addEventListener(MainData.USER_LEVEL_UP, this.__onLevelUp);
	}

	// LevelUpModule.as:19-31（__onLevelUp——preLevel/nowLevel int 化后
	// while(nowLevel>preLevel) 逐级 new LevelUpWindow(nowLevel--,model)；
	// `_loc5_` 原版建有引用未消费——弹窗自注册，照抄）
	private function __onLevelUp(param1:ModelEvent):Void {
		var _loc5_:LevelUpWindow = null;
		var _loc2_:Dynamic = param1.data;
		var _loc3_:Int = As3.intOf(Reflect.field(_loc2_, "preLevel"));
		var _loc4_:Int = As3.intOf(Reflect.field(_loc2_, "nowLevel"));
		while (_loc4_ > _loc3_) {
			_loc5_ = new LevelUpWindow(_loc4_, this._model);
			_loc4_--;
		}
	}
}
