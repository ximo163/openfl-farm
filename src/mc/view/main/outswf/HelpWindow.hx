package mc.view.main.outswf;

import openfl.display.Loader;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;

/**
 * mc.view.main.OutSwf.HelpWindow —— HelpWindow.as 的签名面 stub
 * （issue #93 write-tests；真身归本 issue「牧场主界面与入口接线」片）。
 * 新手帮助外嵌 swf 窗：ADDED_TO_STAGE 后 Loader 加载
 * getSwfUrl()+"main/outswf/help.swf"，底下铺 30% 白遮罩，加载完成
 * 居中并听 closeEvent——关闭时调 mainCommand.welcomeEnd() 并自摘除。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/OutSwf/HelpWindow.as。
 * PORT-NOTE(命名)：原包 `mc.view.main.OutSwf` 含大写开头包段，Haxe 把大写开头
 * 的 dot-path 段解析成模块名——任一引用形态全编译红（lessons #9
 * 「大写开头的包段」条、windowControl 同例）。包段整段小写，类名/
 * 文件名不动。
 */
@:keep
class HelpWindow extends Sprite {
	// HelpWindow.as:15
	private var _helpLoader:Loader;

	// HelpWindow.as:17-21（ctor——只挂 ADDED_TO_STAGE 监听）
	public function new() {
		super();
		addEventListener(Event.ADDED_TO_STAGE, this.onAdded);
	}

	// HelpWindow.as:23-40
	private function onAdded(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// HelpWindow.as:42-45
	private function ioerror(param1:IOErrorEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// HelpWindow.as:47-54
	private function onComplete(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// HelpWindow.as:56-63
	private function helpCloseHandler(param1:Event):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
