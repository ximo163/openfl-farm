package module.quickshoot;

import com.qzone.qui.controls.Button;
import com.qzone.qui.controls.RadioButton;
import com.qzone.qui.makers.RadioGroup;
import com.qzone.utils.AlignUtil;
import com.qzone.utils.DateTimeUtils;
import common.Consts;
import common.Language;
import common.Session;
import common.misc.Utils;
import common.view.window.BaseWindow;
import entities.Player;
import events.CommonEvent;
import interfaces.IMsgCenter;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * module.quickshoot.QuickShootWindow —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/module/quickshoot/
 * QuickShootWindow.as（252 行；行号注释指该文件），规格
 * spec/modules/quickshoot-ui.json（quickshoot 族类条目）。「快照预览」窗口：
 * CameraShootWindow 素材剪辑 + 30 字标题/200 字描述计数 + 800×600/1000×768
 * 分辨率单选 + 确定/取消按钮，三态（UPLOADING/SUCCESS/ERROR）按钮与文案
 * 重排。
 *
 * PORT-NOTE：素材剪辑的时间轴具名子件 `_ui["tfName"/"tfDesc"/"tfNum1"/
 * "tfNum2"/"tfInfo"]` → As3.childOf 取出再 cast TextField 读写（CardsGameWindow
 * 先例——Dynamic 裸写禁则的第三通道）；`Utils.getMaterial(...) as MovieClip`
 * 的 as 强转 → Std.isOfType 门 + 单取直转（每调产新实例，不能两调——
 * QuickShootController 同注）；`param1.target.name/.text` 的事件源动态读
 * → cast TextField（事件源即该文本框）；Language.L 的中文键读 →
 * Reflect.field（既有先例）；`!this.textDefaultFormat` 的对象真值 →
 * null 判；DateTimeUtils 是 main3 宿主类（quickshoot_v_0.swf 无副本，
 * spec 15 类清单外——随宿主翻译件）。
 *
 * 原版怪癖照抄不修正：getTextDisabledFormat/getTextDefaultFormat 共用同一
 * textDefaultFormat 缓存槽（先跑者的颜色获胜——disabled 8947848 /
 * default 0，:154-161/:206-213）；方法名 setRaidoStyle 的 Raido 拼写
 * （:137）；SUCCESS 态把 confirmButton 文案改「查看」后 ERROR 态不回改
 * （:190-202）。
 */
@:keep
class QuickShootWindow extends BaseWindow {
	// QuickShootWindow.as:25
	public static final UPLOADING:Int = 1;

	// QuickShootWindow.as:27
	public static final SUCCESS:Int = 2;

	// QuickShootWindow.as:29
	public static final ERROR:Int = 3;

	// QuickShootWindow.as:31
	private var _rbSmallRes:RadioButton;

	// QuickShootWindow.as:33
	private var _preview:DisplayObject;

	// QuickShootWindow.as:35
	public var currentStatus:Int;

	// QuickShootWindow.as:37
	private var cancelButton:Button;

	// QuickShootWindow.as:39
	private var confirmButton:Button;

	// QuickShootWindow.as:41（AS3 Function → Dynamic）
	public var confirmFn:Dynamic;

	// QuickShootWindow.as:43
	private var textDefaultFormat:TextFormat;

	// QuickShootWindow.as:45
	private var _rbBigRes:RadioButton;

	// QuickShootWindow.as:47
	private var _rbGroup:RadioGroup;

	// QuickShootWindow.as:49
	private var _ui:MovieClip;

	// QuickShootWindow.as:51-107。ctor 全文逐字：素材剪辑落位（宽高 +25/+75、
	// 标题「快照预览」、mode/windowName）、tfName/tfDesc 字数上限与计数、
	// ButtonOrange/Blue 双按钮 64×25 布局、分辨率单选组（小分辨率先
	// selected 后入组）
	public function new(param1:IMsgCenter) {
		super(param1);
		var _uim:Dynamic = Utils.getMaterial("CameraShootWindow");
		this._ui = Std.isOfType(_uim, MovieClip) ? cast(_uim, MovieClip) : null;
		width = this._ui.width + 25;
		height = this._ui.height + 75;
		title = "快照预览";
		mode = true;
		windowName = "CameraShootWindow";
		this._ui.y = 26;
		addChild(this._ui);
		this.confirmFn = null;
		this.currentStatus = 0;
		var _loc2_:Player = Session.getInstance().currentUser;
		var _loc3_:String = _loc2_.me ? "我" : _loc2_._userName;
		cast(As3.childOf(this._ui, "tfName"), TextField).text = _loc3_ + "的农场" + DateTimeUtils.getDate().substr(2).split("-").join("");
		cast(As3.childOf(this._ui, "tfName"), TextField).maxChars = 30;
		cast(As3.childOf(this._ui, "tfName"), TextField).borderColor = 3381759;
		cast(As3.childOf(this._ui, "tfName"), TextField).addEventListener(Event.CHANGE, this.onTextChanged, false, 0, true);
		cast(As3.childOf(this._ui, "tfDesc"), TextField).maxChars = 200;
		cast(As3.childOf(this._ui, "tfDesc"), TextField).borderColor = 3381759;
		cast(As3.childOf(this._ui, "tfDesc"), TextField).addEventListener(Event.CHANGE, this.onTextChanged, false, 0, true);
		cast(As3.childOf(this._ui, "tfNum1"), TextField).text = cast(As3.childOf(this._ui, "tfName"), TextField).text.length + "/30";
		this.confirmButton = new Button();
		this.confirmButton.defaultSkin = Utils.getClass("ButtonOrange");
		this.confirmButton.width = 64;
		this.confirmButton.height = 25;
		this.confirmButton.x = width / 2 - this.confirmButton.width - 10;
		this.confirmButton.y = height - 38;
		this.confirmButton.text = Reflect.field(Language.L, "确定");
		this.confirmButton.addEventListener(MouseEvent.CLICK, this.onOK);
		addChild(this.confirmButton);
		this.cancelButton = new Button();
		this.cancelButton.defaultSkin = Utils.getClass("ButtonBlue");
		this.cancelButton.width = 64;
		this.cancelButton.height = 25;
		this.cancelButton.x = width / 2 + 10;
		this.cancelButton.y = height - 38;
		this.cancelButton.text = Reflect.field(Language.L, "取消");
		this.cancelButton.addEventListener(MouseEvent.CLICK, this.onCancel);
		addChild(this.cancelButton);
		this._rbGroup = new RadioGroup();
		this._rbSmallRes = new RadioButton("分辨率：800*600");
		this.setRaidoStyle(this._rbSmallRes);
		this._rbSmallRes.x = 85;
		this._rbSmallRes.y = 442;
		addChild(this._rbSmallRes);
		this._rbBigRes = new RadioButton("分辨率：1000*768");
		this.setRaidoStyle(this._rbBigRes);
		this._rbBigRes.x = 230;
		this._rbBigRes.y = 442;
		this._rbGroup.addTarget(this._rbBigRes);
		addChild(this._rbBigRes);
		this._rbSmallRes.selected = true;
		this._rbGroup.addTarget(this._rbSmallRes);
		this._rbGroup.selectedTarget = this._rbSmallRes;
	}

	// QuickShootWindow.as:109-119
	private function onTextChanged(param1:Event):Void {
		if (cast(param1.target, TextField).name == "tfName") {
			cast(As3.childOf(this._ui, "tfNum1"), TextField).text = cast(param1.target, TextField).text.length + "/30";
		} else if (cast(param1.target, TextField).name == "tfDesc") {
			cast(As3.childOf(this._ui, "tfNum2"), TextField).text = cast(param1.target, TextField).text.length + "/200";
		}
	}

	// QuickShootWindow.as:121-124
	public var picDesc(get, never):String;

	private function get_picDesc():String {
		return cast(As3.childOf(this._ui, "tfDesc"), TextField).text;
	}

	// QuickShootWindow.as:126-130
	override private function setSize():Void {
		super.setSize();
		panelTitle.x = AlignUtil.middle(_width, panelTitle.width);
	}

	// QuickShootWindow.as:132-135
	public var picName(get, never):String;

	private function get_picName():String {
		return cast(As3.childOf(this._ui, "tfName"), TextField).text;
	}

	// QuickShootWindow.as:137-142（原版方法名 Raido 拼写照抄）
	private function setRaidoStyle(param1:RadioButton):Void {
		param1.textDefaultFormat = this.getTextDefaultFormat();
		param1.textDisabledFormat = this.getTextDisabledFormat();
		param1.textSelectedFormat = this.getTextDefaultFormat();
	}

	// QuickShootWindow.as:144-147
	public var preview(get, never):DisplayObject;

	private function get_preview():DisplayObject {
		return this._preview;
	}

	// QuickShootWindow.as:149-152
	public var smallResolution(get, never):Bool;

	private function get_smallResolution():Bool {
		return this._rbGroup.selectedTarget == this._rbSmallRes ? true : false;
	}

	// QuickShootWindow.as:154-161（与 getTextDefaultFormat 共用缓存槽的原版
	// 怪癖照抄——先跑者的颜色获胜）
	private function getTextDisabledFormat():TextFormat {
		if (this.textDefaultFormat == null) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 8947848, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// QuickShootWindow.as:163-176
	public function addBitmap(param1:DisplayObject):Void {
		this.graphics.clear();
		if (param1 == null) {
			return;
		}
		this._preview = param1;
		this._preview.width = 400;
		this._preview.height = 300;
		this._preview.x = 14;
		this._preview.y = 10;
		this._ui.addChild(this._preview);
	}

	// QuickShootWindow.as:178-204（三态按钮显隐/使能/文案与提示逐字；
	// cancelButton.x 重排走 AlignUtil.middle）
	public function setStatus(param1:Int):Void {
		this.currentStatus = param1;
		switch (param1) {
			case UPLOADING:
				this.confirmButton.visible = this.cancelButton.visible = true;
				this.confirmButton.enabled = false;
				this.graphics.clear();
				this.setTxtInfo("正在保存图片，请耐心等等...");
			case SUCCESS:
				this.confirmButton.visible = this.cancelButton.visible = true;
				this.confirmButton.enabled = true;
				this.confirmButton.text = "查看";
				this.graphics.clear();
				this.setTxtInfo("保存图片成功了！");
			case ERROR:
				this.confirmButton.visible = false;
				this.cancelButton.visible = true;
				this.cancelButton.text = Reflect.field(Language.L, "确定");
				this.cancelButton.x = AlignUtil.middle(width, this.cancelButton.width);
				this.graphics.clear();
				this.setTxtInfo("保存图片失败了，请检查您的网络连接...");
		}
	}

	// QuickShootWindow.as:206-213
	private function getTextDefaultFormat():TextFormat {
		if (this.textDefaultFormat == null) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 0, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// QuickShootWindow.as:215-230（关闭链：confirmFn(false) 回调 + 按钮使能
	// 复位 + MSG_CAMERA false 派发逐字）
	override private function close():Void {
		super.close();
		if (this.confirmFn != null) {
			this.confirmFn(false);
		}
		if (this.confirmButton != null) {
			this.confirmButton.enabled = true;
		}
		if (m_msgCenter != null) {
			m_msgCenter.dispatchEvent(new CommonEvent(Consts.MSG_CAMERA, false));
		}
	}

	// QuickShootWindow.as:232-235
	private function onCancel(param1:MouseEvent):Void {
		this.close();
	}

	// QuickShootWindow.as:237-243
	private function onOK(param1:MouseEvent):Void {
		if (this.confirmFn != null) {
			this.confirmFn(true);
		}
	}

	// QuickShootWindow.as:245-248
	public function setTxtInfo(param1:String):Void {
		cast(As3.childOf(this._ui, "tfInfo"), TextField).text = param1;
	}
}
