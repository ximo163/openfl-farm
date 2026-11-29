package mc.view.main.levelup;

/**
 * mc.view.main.levelup.LevelUpModule —— LevelUpModule.as 的签名面 stub
 * （issue #90 write-tests 立，implement 充真身）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpModule.as
 * （34 行——升级弹窗模块壳：ctor 挂 MainData.USER_LEVEL_UP 监听；
 * __onLevelUp 按 param1.data 的 preLevel/nowLevel 跨度 while 循环逐
 * 级 new LevelUpWindow(nowLevel,this._model)——**连升多级时每级各弹一
 * 窗**，循环条件 `_loc4_ > _loc3_` 先判后建再自减）。
 */
@:keep
class LevelUpModule {
	public function new() {
		throw new openfl.errors.Error("not implemented");
	}

	// LevelUpModule.as:19-31（__onLevelUp——preLevel/nowLevel int 化后
	// while(nowLevel>preLevel) 逐级 new LevelUpWindow(nowLevel--,model)）
	private function __onLevelUp(param1:mc.model.ModelEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
