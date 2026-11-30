package mc.view.farm.toolsPack;

import com.minutes.ui.collections.SimpleCollection;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.model.MData;
import mc.model.MainData;
import mc.model.OpenControl;
import mc.model.ToolData;
import mc.view.farm.ToolBar;
import mc.view.farm.toolBar.ToolBase;
import mc.view.farm.toolBar.Tool_Camera;
import mc.view.farm.toolBar.Tool_Donate;
import mc.view.farm.toolBar.Tool_Whistle;
import mc.view.farm.toolBar.Tool_Whistle2;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import openfl.display.DisplayObject;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import shim.As3;

/**
 * mc.view.farm.toolsPack.ToolsPack —— ToolsPack.as 逐句对应（issue #92
 * implement 充真身）。哨子/相机/捐赠四合一道具条：toolClick 路由
 * （whistleClick/onquickshoot/setParade/Cursor_Donate）、changeBarVisible
 * 的 me 双面显隐与 paradeError 灰化、相机 quickshoot 开放闸、setPosition
 * 步进布位。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/toolsPack/ToolsPack.as。
 *
 * PORT-NOTE(setTimeout/uint)：`flash.utils.setTimeout/clearTimeout` →
 * shim.As3.setTimeout/clearTimeout（haxe.Timer 垫片，id 为 UInt——hideTimer
 * 初值 AS3 uint 为 0，clearTimeout(0) 查表不中即空操作，与原版首跑一致）。
 * PORT-NOTE(visible 覆写)：AS3 `override set visible` → Haxe 显式访问器
 * set_visible/get_visible 覆写（openfl DisplayObject 私有访问器通道，
 * DebuggerWindow.hx:37 同款先例）。
 * PORT-NOTE(host 动态读)：`_loc3_.host["yellowstatus"]/["yellowlevel"]` 是
 * 宿主数据对象的字符串键动态读——走 Reflect.field（LevelUpModel.hx 同款
 * 先例）；比较语义 AS3 抽象相等/数值比较照译直比。
 */
@:keep
class ToolsPack extends SimpleCollection {
	// ToolsPack.as:30-46
	private var rButton:SimpleButton;
	private var lib:MaterialLib = MaterialLib.getInstance();
	private var aTool_Whistle:Tool_Whistle;
	private var childBar:Sprite;
	private var hideTimer:UInt;
	private var aTool_Whistle2:Tool_Whistle2;
	private var aTool_Camera:Tool_Camera;
	private var aTool_Donate:Tool_Donate;
	private var lButton:SimpleButton;

	// ToolsPack.as:48-81（ctor——四件工具 + tip 装配 + ROLL_OVER/OUT
	// 监听 + 首跑 changeBarVisible）
	public function new() {
		super();
		bg = cast this.lib.getMaterial("PackBarBg");
		width = 400;
		height = 50;
		this.aTool_Whistle = new Tool_Whistle();
		this.aTool_Whistle.tipText = "队形设置（须饲养5只及以上动物）";
		this.aTool_Whistle.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Whistle.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Whistle.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Whistle);
		this.aTool_Whistle2 = new Tool_Whistle2();
		this.aTool_Whistle2.tipText = "吹口哨，查看主人设置的欢迎队形";
		this.aTool_Whistle2.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Whistle2.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Whistle2.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Whistle2);
		this.aTool_Camera = new Tool_Camera();
		this.aTool_Camera.tipText = "牧场拍照留念";
		this.aTool_Camera.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Camera.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Camera.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Camera);
		this.aTool_Donate = new Tool_Donate();
		this.aTool_Donate.tipText = "捐赠未成熟动物";
		this.aTool_Donate.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Donate.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Donate.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Donate);
		addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		addEventListener(MouseEvent.ROLL_OUT, this.onOut);
		this.changeBarVisible();
	}

	// ToolsPack.as:83-86
	private function hideThis():Void {
		this.visible = false;
	}

	// ToolsPack.as:88-91（lButtonClick——原文空体照译）
	private function lButtonClick(param1:MouseEvent):Void {}

	// ToolsPack.as:92-112（toolClick——Whistle 派 whistleClick；Camera
	// 经 ViewControl 派 onquickshoot；Whistle2 调 setParade；Donate 进
	// Cursor_Donate + onOut(null)；尾段恒 stopPropagation）
	private function toolClick(param1:MouseEvent):Void {
		if (param1.currentTarget == this.aTool_Whistle) {
			dispatchEvent(new Event("whistleClick"));
		} else if (param1.currentTarget == this.aTool_Camera) {
			ViewControl.getInstance().dispatchEvent(new Event("onquickshoot"));
		} else if (param1.currentTarget == this.aTool_Whistle2) {
			Command.getInstance().mainCommand.setParade();
		} else if (param1.currentTarget == this.aTool_Donate) {
			Cursor.setCursor("Cursor_Donate");
			this.onOut(null);
		}
		param1.stopPropagation();
	}

	// ToolsPack.as:114-117（rButtonClick——原文空体照译）
	private function rButtonClick(param1:MouseEvent):Void {}

	// ToolsPack.as:118-122
	private function onOver(param1:MouseEvent):Void {
		Cursor.useSystem(true);
		As3.clearTimeout(this.hideTimer);
	}

	// ToolsPack.as:124-127
	private function toolRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// ToolsPack.as:129-136（visible setter——stage 非空挂 CLICK 监听）
	private override function set_visible(param1:Bool):Bool {
		if (stage != null) {
			stage.addEventListener(MouseEvent.CLICK, this.stageClick);
		}
		super.set_visible(param1);
		return param1;
	}

	// ToolsPack.as:138-141
	private function onClick(param1:MouseEvent):Void {
		param1.stopPropagation();
	}

	// ToolsPack.as:143-146
	private function onOut(param1:MouseEvent):Void {
		this.hideTimer = As3.setTimeout(this.hideThis, 100);
	}

	// ToolsPack.as:148-151
	private function toolRollOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip", cast(param1.currentTarget, ToolBase).tipText);
	}

	// ToolsPack.as:153-160
	private function stageClick(param1:MouseEvent):Void {
		this.visible = false;
		if (As3.truthy(stage)) {
			stage.removeEventListener(MouseEvent.CLICK, this.stageClick);
		}
	}

	// ToolsPack.as:162-182（setPosition——15 起 55 步进，可见才布位，宽
	// 终值 +12）
	private function setPosition():Void {
		var _loc6_:DisplayObject = null;
		var _loc1_:Int = 15;
		var _loc2_:Int = 55;
		var _loc3_:Int = 5;
		var _loc4_:Array<Dynamic> = [this.aTool_Camera, this.aTool_Whistle, this.aTool_Whistle2, this.aTool_Donate];
		var _loc5_:Int = 0;
		while (_loc5_ < _loc4_.length) {
			_loc6_ = cast _loc4_[_loc5_];
			if (_loc6_.visible) {
				_loc6_.x = Math.floor(_loc1_);
				_loc6_.y = Math.floor(_loc3_);
				_loc1_ += _loc2_;
			}
			_loc5_++;
		}
		width = _loc1_ + 12;
	}

	// ToolsPack.as:184-241（changeBarVisible——me 双面显隐（Whistle2
	// 重复置隐——原文冗余行照译）+ paradeError 灰化 + quickshoot 开放闸）
	public function changeBarVisible(param1:ToolBar = null):Void {
		var _loc2_:ToolData = MData.getInstance().toolData;
		var _loc3_:MainData = MData.getInstance().mainData;
		if (_loc3_.me) {
			this.aTool_Whistle.visible = true;
			this.aTool_Whistle2.visible = false;
			this.aTool_Donate.visible = true;
		} else {
			this.aTool_Whistle.visible = false;
			this.aTool_Whistle2.visible = true;
			this.aTool_Donate.visible = false;
		}
		if (_loc3_.me) {
			this.aTool_Whistle2.visible = false;
			if (param1 != null) {
				this.x = param1.x + param1.width - width - 30;
				this.y = param1.y - height - 10;
			}
		} else {
			this.aTool_Whistle2.visible = true;
			if (As3.truthy(_loc2_.paradeError)) {
				this.aTool_Whistle2.alpha = 0.5;
				this.aTool_Whistle2.tipText = _loc2_.paradeError;
			} else {
				this.aTool_Whistle2.tipText = "吹口哨，查看主人设置的欢迎队形";
				this.aTool_Whistle2.alpha = 1;
			}
			if (param1 != null) {
				this.x = param1.x + param1.width - width - 100;
				this.y = param1.y - height - 10;
			}
		}
		if (OpenControl.open("quickshoot")) {
			this.aTool_Camera.visible = true;
		} else if (Reflect.field(_loc3_.host, "yellowstatus") == 1 && Reflect.field(_loc3_.host, "yellowlevel") >= OpenControl.getOpenYellowLv("quickshoot")) {
			this.aTool_Camera.visible = true;
		} else {
			this.aTool_Camera.visible = false;
		}
		this.setPosition();
	}

	// ToolsPack.as:243-246（visible getter——原文覆写直通 super）
	private override function get_visible():Bool {
		return super.get_visible();
	}
}
