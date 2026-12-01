package mc.view.main;

import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.TaskData;
import mc.view.common.MaterialProxy;
import mc.view.main.task.Task;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.TaskLayer —— TaskLayer.as 逐句对应（issue #93）。
 * 新手任务条：taskAwokeButton/taskingButton 双素材钮按 currentTask.
 * taskFlag 换装（taskId>TASK_MAX 或 0 时全摘），任务完成弹窗排布（居中
 * 余量公式 (width-(50*n+50*(n-1)))*0.5——两项系数**皆 50** 逐字；奖励
 * 图标 setContent 的键是 type+"_"+type 双 type quirks；经验 type==7/
 * 金币 type==6 文案）、actionAccept 派 TASK_REQUEST 并跑
 * taskCommand.run()、allTaskCompleted 开祝贺 AlertWindow。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/TaskLayer.as。
 * PORT-NOTE（动态键读）：updata["task"]["taskId"]/item[i]["type"] 等
 * 双层键读 → Reflect.field/arrAt 链（Dynamic 字符串键下标在 cpp 上
 * 是非法通道，CLAUDE.md 扫描分流）；键写 → Reflect.setField。
 */
@:keep
class TaskLayer extends Sprite {
	// TaskLayer.as:23
	public static final TASK_REQUEST:String = "taskRequest";

	// TaskLayer.as:25-29
	private var _newTask:MovieClip = null;
	private var task:Task = null;
	private var _tasking:Sprite = null;

	// TaskLayer.as:31-38
	public function new() {
		super();
		this.buttonMode = true;
		this.addEventListener(Event.ADDED_TO_STAGE, this.initPosition);
		TaskData.getInstance().addEventListener(TaskData.TASKDATA_CHANGE, this.currentTaskDataChange);
		TaskData.getInstance().addEventListener(TaskData.COMPLETE, this.currentTaskDataComplete);
	}

	// TaskLayer.as:40-43
	private function rollOver2(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "查看当前任务");
	}

	// TaskLayer.as:45-48（cose——原文拼写（close 缺 l）照抄）
	private function coseTaskWindow():Void {
		this.task.closeWindow(null);
	}

	// TaskLayer.as:50-57
	private function allTaskCompleted():Void {
		this.coseTaskWindow();
		WControl.openForName("AlertWindow", {
			type: "success",
			text: "恭喜您，您已经完成了全部的新手任务！"
		});
	}

	// TaskLayer.as:59-69
	private function currentTaskDataChange(param1:Event):Void {
		if (As3.floatOf(Reflect.field(TaskData.getInstance().currentTask, "taskId")) > TaskData.TASK_MAX
			|| As3.floatOf(Reflect.field(TaskData.getInstance().currentTask, "taskId")) == 0) {
			this.hidTaskButton();
		} else {
			this.initControlButton(As3.intOf(Reflect.field(TaskData.getInstance().currentTask, "taskFlag")));
		}
	}

	// TaskLayer.as:71-74
	private function rollOut2(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// TaskLayer.as:76-103（activeTask——"(进行中)" 标签（Verdana 14
	// 13369344 bold、宽 150 高 25、selectable/mouseEnabled 双 false）、
	// task{id} 素材 y50 x20 入窗，标签贴素材首子件右缘 x=child.x+
	// child.width、y=-4；`_loc2_ != null` 用 ==null 判（`as` 落空门））
	public function activeTask():Void {
		this.task = new Task();
		this.task.operationAction = this.coseTaskWindow;
		this.task.operationButtonLabel = "确定";
		this.task.addCancelButton = false;
		var _loc1_:TextField = new TextField();
		_loc1_.text = "(进行中)";
		_loc1_.selectable = false;
		_loc1_.mouseEnabled = false;
		_loc1_.width = 150;
		_loc1_.height = 25;
		_loc1_.setTextFormat(new TextFormat("Verdana", 14, 13369344, true));
		var _loc2_:Sprite = null;
		_loc2_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("task" + Std.string(Reflect.field(TaskData.getInstance().currentTask, "taskId"))), Sprite) ? MaterialLib.getInstance().getMaterial("task" + Std.string(Reflect.field(TaskData.getInstance().currentTask, "taskId"))) : null, Sprite);
		if (_loc2_ != null) {
			_loc2_.y = 50;
			_loc2_.x = 20;
			this.task.taskAddChild(_loc2_);
			_loc2_.addChild(_loc1_);
			_loc1_.x = _loc2_.getChildAt(0).x + _loc2_.getChildAt(0).width;
			_loc1_.y = -4;
		}
		var _loc3_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc3_.window = this.task;
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}

	// TaskLayer.as:105-119（showWindow——taskFlag 0 接受/1 激活；尾部
	// else if 重复 taskFlag==0 空支是原文死支逐字）
	private function showWindow(param1:Event = null):Void {
		var _loc2_:TaskData = TaskData.getInstance();
		if (As3.floatOf(Reflect.field(_loc2_.currentTask, "taskFlag")) == 0) {
			this.acceptNewTask();
		} else if (As3.floatOf(Reflect.field(_loc2_.currentTask, "taskFlag")) == 1) {
			this.activeTask();
		} else if (As3.floatOf(Reflect.field(TaskData.getInstance().currentTask, "taskFlag")) == 0) {}
	}

	// TaskLayer.as:121-206（currentTaskDataComplete 逐字——taskId 1 文案
	// 覆写与 "开始做任务！"（超界则 "确定"+allTaskCompleted），按钮宽
	// 120；描述文本 (Verdana 12 8999699 bold) 315x40 折行；奖励格
	// MaterialProxy setContent(type+"_"+type,num) 居中排布（50 格宽 +
	// 50 间距双系数逐字），type7 经验/type6 金币标签（autoSize CENTER
	// 在 text 写入**之前**——行序照抄）；尾段 addExp+addMoney 命令层
	// 双发后开窗）
	private function currentTaskDataComplete(param1:Event):Void {
		var _loc6_:Int = 0;
		var _loc7_:Int = 0;
		var _loc8_:Int = 0;
		var _loc9_:Int = 0;
		var _loc10_:MaterialProxy = null;
		var _loc11_:TextFormat = null;
		var _loc12_:TextField = null;
		this.initControlButton(0);
		this.task = new Task();
		var _loc2_:Dynamic = TaskData.getInstance().updata;
		if (As3.floatOf(Reflect.field(Reflect.field(TaskData.getInstance().updata, "task"), "taskId")) <= TaskData.TASK_MAX) {
			if (As3.floatOf(Reflect.field(Reflect.field(_loc2_, "task"), "taskId")) == 1) {
				this.task.operationButtonLabel = "开始做任务！";
				Reflect.setField(Reflect.field(_loc2_, "task"), "taskDesc", "完成新手帮助，赠送50经验和3000金币，可以开始做任务了！");
			} else {
				this.task.operationButtonLabel = "进行下一个任务";
			}
			this.task.operationButtonWidth = 120;
			this.task.operationAction = this.nextTask;
		} else {
			this.task.operationButtonLabel = "确定";
			this.task.operationAction = this.allTaskCompleted;
		}
		var _loc3_:TextField = new TextField();
		_loc3_.selectable = false;
		_loc3_.text = As3.or(Reflect.field(Reflect.field(_loc2_, "task"), "taskDesc"), "");
		_loc3_.x = 22;
		_loc3_.y = 50;
		_loc3_.width = 315;
		_loc3_.height = 40;
		_loc3_.wordWrap = true;
		_loc3_.setTextFormat(new TextFormat("Verdana", 12, 8999699, true));
		this.task.taskAddChild(_loc3_);
		var items:Array<Dynamic> = cast Reflect.field(_loc2_, "item");
		var _loc4_:Int = As3.intOf(items.length);
		if (_loc4_ > 0) {
			_loc6_ = 50;
			_loc7_ = 50;
			_loc8_ = As3.intOf((this.task.width - (_loc6_ * _loc4_ + _loc7_ * (_loc4_ - 1))) * 0.5);
			_loc9_ = 0;
			while (_loc9_ < _loc4_) {
				var item:Dynamic = As3.arrAt(items, _loc9_);
				_loc10_ = new MaterialProxy();
				_loc10_.setContent(Std.string(Reflect.field(item, "type")) + "_" + Std.string(Reflect.field(item, "type")), As3.intOf(Reflect.field(item, "num")));
				_loc10_.x = _loc8_;
				_loc10_.y = 100;
				_loc10_.scaleX = _loc6_ / _loc10_.width;
				_loc10_.scaleY = _loc6_ / _loc10_.width;
				this.task.taskAddChild(_loc10_);
				_loc11_ = new TextFormat();
				_loc12_ = new TextField();
				_loc12_.selectable = false;
				_loc12_.x = _loc8_ - _loc7_ * 0.5 + 5;
				_loc12_.y = _loc10_.y + 60;
				_loc12_.width = _loc6_ + _loc7_;
				_loc12_.height = 20;
				_loc12_.autoSize = TextFieldAutoSize.CENTER;
				_loc12_.textColor = 8999699;
				if (As3.floatOf(Reflect.field(item, "type")) == 7) {
					_loc12_.text = "经验+" + Std.string(Reflect.field(item, "num"));
				}
				if (As3.floatOf(Reflect.field(item, "type")) == 6) {
					_loc12_.text = "金币+" + Std.string(Reflect.field(item, "num"));
				}
				_loc12_.setTextFormat(new TextFormat("Verdana", 14, 8999699, true));
				this.task.taskAddChild(_loc12_);
				_loc8_ = _loc8_ + _loc6_ + _loc7_;
				_loc9_++;
			}
		}
		Command.getInstance().mainCommand.addExp(_loc2_);
		Command.getInstance().mainCommand.addMoney(_loc2_);
		var _loc5_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc5_.window = this.task;
		ViewControl.getInstance().dispatchEvent(_loc5_);
	}

	// TaskLayer.as:208-211
	private function rollOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "查看当前任务");
	}

	// TaskLayer.as:213-218
	private function actionAccept():Void {
		this.coseTaskWindow();
		ViewControl.getInstance().dispatchEvent(new Event(TaskLayer.TASK_REQUEST));
		Command.getInstance().taskCommand.run();
	}

	// TaskLayer.as:220-223
	private function rollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// TaskLayer.as:225-233
	private function initPosition(param1:Event):Void {
		this.x = stage.stageWidth - 80;
		this.y = stage.stageHeight - 70;
		if (TaskData.getInstance().currentTask != null
			&& As3.floatOf(Reflect.field(TaskData.getInstance().currentTask, "taskFlag")) != 0
			&& As3.floatOf(Reflect.field(TaskData.getInstance().currentTask, "taskId")) != 0) {
			this.initControlButton(As3.intOf(Reflect.field(TaskData.getInstance().currentTask, "taskFlag")));
		}
	}

	// TaskLayer.as:235-247（hid——原文拼写（hide 缺 e）照抄）
	private function hidTaskButton():Void {
		if (this._newTask != null) {
			removeChild(this._newTask);
			this._newTask = null;
		}
		if (this._tasking != null) {
			removeChild(this._tasking);
			this._tasking = null;
		}
	}

	// TaskLayer.as:249-253
	private function nextTask():Void {
		this.coseTaskWindow();
		this.showWindow(null);
	}

	// TaskLayer.as:255-270
	public function acceptNewTask():Void {
		this.task = new Task();
		this.task.operationAction = this.actionAccept;
		var _loc1_:Sprite = null;
		_loc1_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("task" + Std.string(Reflect.field(TaskData.getInstance().currentTask, "taskId"))), Sprite) ? MaterialLib.getInstance().getMaterial("task" + Std.string(Reflect.field(TaskData.getInstance().currentTask, "taskId"))) : null, Sprite);
		if (_loc1_ != null) {
			_loc1_.y = 50;
			_loc1_.x = 25;
			this.task.taskAddChild(_loc1_);
		}
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.window = this.task;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// TaskLayer.as:272-293（initControlButton——先全摘再按 flag 分挂；
	// 两个独立 if（非 else if）逐字；param1==0 挂 taskAwokeButton
	// （newTask/rollOver 对），==1 挂 taskingButton（Tasking/rollOver2
	// 对））
	public function initControlButton(param1:Int):Void {
		this.hidTaskButton();
		if (param1 == 0) {
			this._newTask = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("taskAwokeButton"), MovieClip) ? MaterialLib.getInstance().getMaterial("taskAwokeButton") : null, MovieClip);
			this._newTask.name = "newTask";
			this._newTask.addEventListener(MouseEvent.CLICK, this.showWindow);
			this._newTask.addEventListener(MouseEvent.ROLL_OVER, this.rollOver);
			this._newTask.addEventListener(MouseEvent.ROLL_OUT, this.rollOut);
			addChild(this._newTask);
		}
		if (param1 == 1) {
			this._tasking = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("taskingButton"), Sprite) ? MaterialLib.getInstance().getMaterial("taskingButton") : null, Sprite);
			this._tasking.name = "Tasking";
			this._tasking.addEventListener(MouseEvent.CLICK, this.showWindow);
			this._tasking.addEventListener(MouseEvent.ROLL_OVER, this.rollOver2);
			this._tasking.addEventListener(MouseEvent.ROLL_OUT, this.rollOut2);
			addChild(this._tasking);
		}
	}
}
