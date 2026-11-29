package mc.view.main.window.diy;

import com.minutes.ui.collections.LipiTile2;
import mc.control.Command;
import mc.view.ViewEvent;
import mc.view.common.ConfirmWindow;
import mc.view.common.DataLoading;
import mc.view.main.windowControl.WControl;
import openfl.display.Sprite;
import openfl.text.TextField;
import shim.As3;

/**
 * mc.view.main.window.diy.HunterTile —— HunterTile.as 逐句对应（issue #90
 * implement 充真身）。「看守员」页签：LipiTile2(HunterItem,5,90,85,23,10)
 * + DataLoading 居中；tileChildClick 三分支——status!=1 走 mainCommand
 * .activeHunter(itemId)；status==1 且 itemValidTime>0 开 ConfirmWindow
 * 文案确认（confirmFn 闭包转发 setHide——**点击时不发隐藏帖**，确认后才
 * 发）；否则直 setHide；setHide 走 mainCommand.hideHunter(itemId)。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/HunterTile.as。
 *
 * PORT-NOTE(setTimeout)：`setTimeout(this.tile.resetSize,200)`——函数
 * 引用+延时，Haxe 包一层无参闭包经 shim.As3（ShopDiyTile 同型先例）。
 * PORT-NOTE：`e.data["status"] != 1`/`itemValidTime > 0` AS3 松等 →
 * As3.floatOf 数值化；data 键经 Reflect（scan_dyn_writes 禁令）。
 * PORT-NOTE（confirmFn 闭包）：AS3 匿名函数闭包捕获 e（事件形参）——
 * Haxe 局部函数/闭包同等捕获，语义逐字。
 */
@:keep
class HunterTile extends Sprite {
	// HunterTile.as:16-22
	private var alertTxt2:TextField = new TextField();
	private var tile:LipiTile2;
	private var dataLoading:DataLoading;
	private var alertTxt3:TextField = new TextField();

	// HunterTile.as:24-39（LipiTile2(HunterItem,5,90,85,23,10) y10 宽 473
	// 高 278 bgAlpha 0 + CHILD_CLICK 监听；DataLoading 居中 tile 宽高半、
	// LINK_CLICK 转发）
	public function new() {
		super();
		this.tile = new LipiTile2(HunterItem, 5, 90, 85, 23, 10);
		this.tile.y = 10;
		this.tile.width = 473;
		this.tile.height = 278;
		this.tile.bgAlpha = 0;
		this.tile.addEventListener(ViewEvent.CHILD_CLICK, this.tileChildClick);
		addChild(this.tile);
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = this.tile.width / 2;
		this.dataLoading.y = this.tile.height / 2;
		addChild(this.dataLoading);
	}

	// HunterTile.as:41-44
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// HunterTile.as:46-49
	public var dataList(get, set):Array<Dynamic>;

	private function get_dataList():Array<Dynamic> {
		return this.tile.dataList;
	}

	// HunterTile.as:51-54（setHide——mainCommand.hideHunter(param1["itemId"])）
	private function setHide(param1:Dynamic):Void {
		Command.getInstance().mainCommand.hideHunter(As3.intOf(Reflect.field(param1, "itemId")));
	}

	// HunterTile.as:56-60（loadingVisible setter——dataLoading.visible=
	// param1、tile.visible=!param1）
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.tile.visible = !param1;
		return param1;
	}

	// HunterTile.as:62-66（dataList setter——tile.dataList 写位 +
	// setTimeout(tile.resetSize,200)）
	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.tile.dataList = param1;
		// PORT-NOTE(setTimeout)：见类头
		As3.setTimeout(function():Void {
			this.tile.resetSize();
		}, 200);
		return param1;
	}

	// HunterTile.as:68-73（linkClick——透传转发 ViewEvent.LINK_CLICK
	// data 本体）
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}

	// HunterTile.as:75-97（tileChildClick 三分支——status!=1 →
	// activeHunter；status==1&&itemValidTime>0 → ConfirmWindow 确认链
	// （文案逐字，confirmFn 闭包 setHide(e.data)）；否则直 setHide）
	private function tileChildClick(param1:ViewEvent):Void {
		var cw:ConfirmWindow = null;
		var e:ViewEvent = param1;
		if (As3.floatOf(Reflect.field(e.data, "status")) != 1) {
			Command.getInstance().mainCommand.activeHunter(As3.intOf(Reflect.field(e.data, "itemId")));
		} else if (As3.floatOf(Reflect.field(e.data, "itemValidTime")) > 0) {
			cw = new ConfirmWindow();
			cw.data = {"text": "您的看守员当前还有剩余工资，隐藏看守员后，看守员将不再帮您看守牧场。是否现在隐藏？<br> <br>特别说明：隐藏看守员后依旧会正常消耗工资。"};
			cw.confirmFn = function():Void {
				setHide(e.data);
			};
			WControl.open(cw);
		} else {
			this.setHide(e.data);
		}
	}
}
