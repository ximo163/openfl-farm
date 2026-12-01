package mc.view.main.outswf;

import mc.control.Command;
import mc.view.farm.GetCropID;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.LoaderInfo;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.URLRequest;
import shim.LocalSwfLoader;

/**
 * mc.view.main.OutSwf.HelpWindow —— HelpWindow.as 逐句对应（issue #93）。
 * 新手帮助外嵌 swf 窗：ADDED_TO_STAGE 后 Loader 加载
 * getSwfUrl()+"main/outswf/help.swf"，底下铺 30% 白遮罩，加载完成
 * 居中并听 closeEvent——关闭时调 mainCommand.welcomeEnd() 并自摘除。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/OutSwf/HelpWindow.as。
 * PORT-NOTE(命名)：原包 `mc.view.main.OutSwf` 含大写开头包段，Haxe 把大写开头
 * 的 dot-path 段解析成模块名——任一引用形态全编译红（lessons #9
 * 「大写开头的包段」条、windowControl 同例）。包段整段小写，类名/
 * 文件名不动。
 * PORT-NOTE(load-swf)：`new Loader()` → shim.LocalSwfLoader（WelcomeView
 * 同款先例）：help.swf 的 URL 是 module/… 资产，映射进 Assets 库。
 * 注意牧场 help（module/mc/main/outswf/help.swf）与农场 help
 * （module/ui/main/outswf/help.swf）URL 尾段同名——按文件名映射同撞
 * 库 id "help"；牧场 help 自带交互 AS3（swf-code-baseline 登记「牧场
 * 批次」前置：进 main_swfs 反编译+专项立项），本 issue 只翻加载侧类，
 * 库入库与符号翻译归该专项，未入库前运行期装载不到内容（原版同步网络
 * 拉取链在部署上也不可达）——行为差异如实记录，不擅自裁决。
 * PORT-NOTE(weak-ref)：`addEventListener("closeEvent",...,false,0,true)`
 * 的弱引用参数 openfl 各目标照传；事件名是裸串非常量（农场 help 引导
 * 同款，tasks.md 已记），逐字保留。
 */
@:keep
class HelpWindow extends Sprite {
	// HelpWindow.as:15
	private var _helpLoader:Loader;

	// HelpWindow.as:17-21
	public function new() {
		super();
		addEventListener(Event.ADDED_TO_STAGE, this.onAdded);
	}

	// HelpWindow.as:23-40
	private function onAdded(param1:Event):Void {
		var _loc2_:Sprite = null;
		removeEventListener(Event.ADDED_TO_STAGE, this.onAdded);
		this._helpLoader = new LocalSwfLoader();
		this._helpLoader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.ioerror);
		this._helpLoader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onComplete);
		this._helpLoader.load(new URLRequest(GetCropID.getSwfUrl() + "main/outswf/help.swf"));
		addChild(this._helpLoader);
		if (stage != null) {
			_loc2_ = new Sprite();
			_loc2_.graphics.beginFill(16777215, 0.3);
			_loc2_.graphics.drawRect(0, 0, stage.stageWidth, stage.stageHeight);
			_loc2_.graphics.endFill();
			addChildAt(_loc2_, 0);
		}
	}

	// HelpWindow.as:42-45
	private function ioerror(param1:IOErrorEvent):Void {
		trace("加载新手帮助错误");
	}

	// HelpWindow.as:47-54（currentTarget 是 LoaderInfo——content 居中后挂
	// 裸串 "closeEvent" 监听，弱引用五参逐字）
	private function onComplete(param1:Event):Void {
		var _loc2_:DisplayObject = null;
		_loc2_ = cast(param1.currentTarget, LoaderInfo).content;
		_loc2_.x = Math.floor((stage.stageWidth - _loc2_.width) / 2);
		_loc2_.y = Math.floor((stage.stageHeight - _loc2_.height) / 2);
		_loc2_.addEventListener("closeEvent", this.helpCloseHandler, false, 0, true);
	}

	// HelpWindow.as:56-63
	private function helpCloseHandler(param1:Event):Void {
		if (parent != null) {
			Command.getInstance().mainCommand.welcomeEnd();
			parent.removeChild(this);
		}
	}
}
