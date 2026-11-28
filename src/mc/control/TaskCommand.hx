package mc.control;

import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.model.TaskData;
import openfl.events.EventDispatcher;
import shim.As3;

/**
 * mc.control.MainCommand 的任务推进命令——TaskCommand.as 逐句对应
 * （issue #88 牧场命令层真身）。run 出网 cgi_up_task 接任务，应答
 * taskAccept 四分支写 TaskData.currentTask / 浮字。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/TaskCommand.as。
 */
@:keep
class TaskCommand extends EventDispatcher {
	// TaskCommand.as:8
	private var fr:FRequest;

	// TaskCommand.as:10
	private var taskData:TaskData;

	public function new() {
		super();
		this.fr = FRequest.getInstance();
		this.taskData = TaskData.getInstance();
	}

	// TaskCommand.as:22-25
	public function run():Void {
		this.fr.postRequest("cgi_up_task", {"act": 1}, this.taskAccept);
	}

	// TaskCommand.as:27-58
	private function taskAccept(param1:Dynamic):Void {
		if (Reflect.field(param1, "ecode") == 0) {
			// 原文 `!param1.task`——Dynamic 上的 AS3 真值语义，走 truthy
			// 通道（As3.hx 头注释：Boolean(x) 规则；直接 `!` 在 eval/js
			// 恰好同构、cpp 不保证，统一经 As3.truthy）
			if (!As3.truthy(param1.task)) {
				EventRecorder.recordErrorEvent("160942", 0, 14);
			}
			this.taskData.currentTask = {
				"taskId": Reflect.field(param1.task, "taskId"),
				"taskFlag": 1
			};
			EventRecorder.recordSueecssEvent("160942", 0);
		} else if (As3.hasProp(param1, "direction")) {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
			EventRecorder.recordSueecssEvent("160942", 0);
		} else if (As3.hasProp(param1, "errorContent")) {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "errorContent"));
			EventRecorder.recordErrorEvent("160942", 0, 14);
		} else {
			Command.getInstance().mainCommand.floatWindow("系统繁忙，请稍候重试。");
			EventRecorder.recordErrorEvent("160942", 0, 14);
		}
	}
}
