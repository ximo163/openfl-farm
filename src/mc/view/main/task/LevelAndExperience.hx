package mc.view.main.task;

import common.MaterialLib;
import openfl.display.Sprite;

/**
 * mc.view.main.task.LevelAndExperience —— LevelAndExperience.as 逐句对应
 * （issue #90 牧场仓库/装饰/升级/任务窗片）。等级经验说明窗（Task
 * 子类）：470x290（**覆写 Task 基窗的 370x260**）、titleIMG
 * "LExpTitle"、operationAction=closeWindow（基窗 fun 位在 ctor 即被
 * 钉子类方法引用）、operationButtonLabel "确定"（覆写缺省「接受」）、
 * addCancelButton=false——**只留单钮**；LevelAndExperienss 素材在时
 * y=55/x=30/mouseEnabled=false 经 taskAddChild 入缓存（**拼写
 * LevelAndExperienss 是原版素材名，逐字照抄**）；素材缺位（null）则
 * 不进 if——无任何件入缓存。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/task/LevelAndExperience.as。
 *
 * PORT-NOTE（`as Sprite` 失配语义，:19）：`getMaterial(...) as Sprite`
 * → isOfType 门 + 直取（lessons #7 先例）；`if(_loc1_ != null)` 原文
 * 判空照抄。
 */
@:keep
class LevelAndExperience extends Task {
	// LevelAndExperience.as:9-28（ctor 是全部行为面——基窗 setter 族在
	// ctor 即消费：width/height 覆写、operationAction/operationButtonLabel/
	// addCancelButton 三句预置、素材入缓存）
	public function new() {
		var _loc1_:Sprite = null;
		super();
		this.width = 470;
		this.height = 290;
		titleIMG = MaterialLib.getInstance().getClass("LExpTitle");
		operationAction = closeWindow;
		operationButtonLabel = "确定";
		addCancelButton = false;
		var _mat:Dynamic = MaterialLib.getInstance().getMaterial("LevelAndExperienss");
		_loc1_ = Std.isOfType(_mat, Sprite) ? cast(_mat, Sprite) : null;
		if (_loc1_ != null) {
			_loc1_.y = 55;
			_loc1_.x = 30;
			_loc1_.mouseEnabled = false;
			taskAddChild(_loc1_);
		}
	}
}
