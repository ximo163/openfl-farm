package wild.com.shell;

import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.Event;
import wild.com.shell.business.analyzer.setup.ParserBeast;
import wild.com.shell.command.CmdAPI;
import wild.com.shell.command.CmdSetup;
import wild.com.shell.model.beast.BeastBase;
import wild.com.shell.model.beast.BeastInfo;

/**
 * wild.com.Shell.WildShell —— write-tests stub（issue #247）。
 * 真身 1:1 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * WildShell.as（145 行），规格 spec/modules/wild-shell-ui.json「入口壳/
 * 文档类（initConfig 注入宿主 API、拉 wild_v_37.xml、挂事件）」。
 *
 * 反射目标：FarmApplication.hx:273 `Utils.getClass("wild.com.Shell.WildShell")`
 * ——拉起链撞名裁决（issue #247）由本农场壳持有原始名；@:native 钉原文
 * 反射串 + @:keep，implement 阶段再入 SymbolClass.dceAnchor 锚（每块 ≤800，
 * #215 教训；eval 锚禁用见 SymbolClass 类头）。
 * 网络/显示耦合（initConfig 拉 URLLoader、SWF 元标签、uncaughtError 容错
 * duck-typing——spec note 6，shim 归 implement）——不进单测，签名面全员
 * throw-stub。ctor 原文全文（:26-29 super() 空构造）。
 */
@:native("wild.com.Shell.WildShell")
@:keep
class WildShell extends Sprite {
	// WildShell.as:18-24（字段声明面照录）
	private static var _cmdSetup:CmdSetup;
	private static var _parser:ParserBeast;
	private var _dataShell:DataShell;
	private var _cmdAPI:CmdAPI;

	// WildShell.as:26-29（ctor 原文全文）
	public function new() {
		super();
	}

	// WildShell.as:31-140（签名面全员 throw-stub，真身随 implement）
	public static function analyzerData(param1:Dynamic, param2:Bool = true):BeastBase {
		throw new Error("not implemented");
	}

	// WildShell.as:41-46
	public static function loadWildScene():Void {
		throw new Error("not implemented");
	}

	private function showStage(param1:Event = null):Void {
		throw new Error("not implemented");
	}

	private function onShowBeastPack(param1:EvtAPI):Void {
		throw new Error("not implemented");
	}

	private function loadToolScene():Void {
		throw new Error("not implemented");
	}

	private function updateAnimals(param1:Event):Void {
		throw new Error("not implemented");
	}

	// WildShell.as:78-88
	public function init():Void {
		throw new Error("not implemented");
	}

	// WildShell.as:90-104
	public function initConfig(param1:IBeastAPI):Void {
		throw new Error("not implemented");
	}

	private function onUncaughtError(param1:Dynamic):Void {
		throw new Error("not implemented");
	}

	private function onHideBeastPack(param1:EvtAPI):Void {
		throw new Error("not implemented");
	}

	private function onComplete(param1:Event):Void {
		throw new Error("not implemented");
	}

	private function onDataChange(param1:Event):Void {
		throw new Error("not implemented");
	}

	private function hideStage(param1:Event = null):Void {
		throw new Error("not implemented");
	}

	private function setup(param1:IBeastAPI):Void {
		throw new Error("not implemented");
	}
}
