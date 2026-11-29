package mc.view.main.task;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import common.MaterialLib;
import mc.view.common.BaseWindow;
import openfl.display.DisplayObject;
import openfl.events.Event;
import openfl.events.MouseEvent;

/**
 * mc.view.main.task.Task —— Task.as 逐句对应（issue #90 牧场仓库/装饰/
 * 升级/任务窗片）。牧场任务条基窗：370x260、windowName "TaskWindow"；
 * init 按 _addOperationButton/_addCancelButton 两门各建 LipiButton
 *（operation 橙 ButtonOrange 默认 label "接受"、cancel 蓝 ButtonBlue
 * 默认 label "取消"），参数全经 setter 预置——width/height/textColor/
 * textSize/textBold/textFont/bgAlpha 八件双套；双按钮并存时
 * x=(width-两宽-20)*0.5 居中排开间距 20、y=height-高-18，单按钮各自
 * 居中；addChildCache 缓冲在 init 统一落显示树（**taskAddChild 只入
 * 缓存不直接 addChild**——init 前调不显示）；toCenterPositon 按 stage
 * 宽高半减自宽高半 Math.floor 居中。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/task/Task.as。
 *
 * PORT-NOTE（init 签名）：AS3 覆写零参形态 `override public function
 * init()`；Haxe 覆写须与基类 BaseWindow.init(param1:Rectangle=null) 同形
 * （编译器硬性检查），默认参数兜底保持调用面等价（BaseWindow.hx 类头
 * PORT-NOTE 同族先例）。
 * PORT-NOTE（`this.addChild(...)`）：LipiPanel 的 addChild 重定向进
 * _contentPane 内容区——本类 init 的按钮与缓存件落内容区，原版如此
 * （addChild 公开通道原样照翻，不重定向判断）。
 * PORT-NOTE（setter 族签名形态）：AS3 写-only setter → Haxe (never,set)
 * 写-only 属性（LipiPanel.titleIMG 同款先例）；setter 体单行写位、返
 * 回值形参（Haxe 属性 setter 须返参）。
 */
@:keep
class Task extends BaseWindow {
	// Task.as:14-54（字段声明逐字，含各缺省初值——双按钮八件参数缺省
	// 本身是行为钉点：高 25、宽 60、字号 12、白字 16777215、不加粗、
	// 空字体、bgAlpha 0；_addOperationButton/_addCancelButton 缺省皆
	// true——双按钮是默认形态）
	private var _operationButtonHeight:Int = 25;
	private var _cancelButtonLabel:String = "取消";
	private var _cancelButtonbgAlpha:Int = 0;
	private var _cancelButtonTextBold:Bool = false;
	private var _operationButtonbgAlpha:Int = 0;
	private var _cancelButtonTextSize:Int = 12;
	private var _operationButtonTextColor:Int = 16777215;
	private var _operationButtonTextSize:Int = 12;
	private var _operationButtonWidth:Int = 60;
	private var _cancelButtonTextFont:String = "";
	private var _cancelButtonHeight:Int = 25;
	private var _addOperationButton:Bool = true;
	private var _operationButtonTextBold:Bool = false;
	private var addChildCache:Array<Dynamic> = [];
	private var _cancelButtonTextColor:Int = 16777215;
	private var cancelButton:LipiButton = null;
	private var _addCancelButton:Bool = true;
	private var _operationButtonLabel:String = "接受";
	private var _cancelButtonWidth:Int = 60;
	private var operationButton:LipiButton = null;
	private var _operationButtonTextFont:String = "";

	// Task.as:56（fun 存 operationAction 闭包——Function → Dynamic）
	private var fun:Dynamic = null;

	// Task.as:58-66（ctor——width=370/height=260/titleIMG "TaskWindowTitle"
	// 类/windowName "TaskWindow"/mode=true。`width =`/`height =` 原文无
	// this——LipiUIComponent 存取器写入）
	public function new() {
		super();
		width = 370;
		height = 260;
		titleIMG = MaterialLib.getInstance().getClass("TaskWindowTitle");
		windowName = "TaskWindow";
		mode = true;
	}

	// Task.as:78-81（closeWindow——调 closeHandler()——BaseWindow 保护
	// 钩子，经 ViewControl 派 WindowEvent.CLOSE）
	public function closeWindow(param1:Event = null):Void {
		this.closeHandler();
	}

	// Task.as:83-141（init——双门建钮、八件参数套、addChildCache 倒显示
	// 树、按钮居中排布、toCenterPositon 收尾）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		if (this._addOperationButton) {
			this.operationButton = new LipiButton();
			this.operationButton.name = "operation";
			this.operationButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonOrange"));
			this.operationButton.label = this._operationButtonLabel;
			this.operationButton.textColor = this._operationButtonTextColor;
			this.operationButton.textSize = this._operationButtonTextSize;
			this.operationButton.textBold = this._operationButtonTextBold;
			this.operationButton.textFont = this._operationButtonTextFont;
			this.operationButton.bgAlpha = this._operationButtonbgAlpha;
			this.operationButton.width = this._operationButtonWidth;
			this.operationButton.height = this._operationButtonHeight;
			this.addChild(this.operationButton);
			this.operationButton.addEventListener(MouseEvent.CLICK, this.operation);
		}
		if (this._addCancelButton) {
			this.cancelButton = new LipiButton();
			this.cancelButton.name = "cancel";
			this.cancelButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
			this.cancelButton.label = this._cancelButtonLabel;
			this.cancelButton.textColor = this._cancelButtonTextColor;
			this.cancelButton.textSize = this._cancelButtonTextSize;
			this.cancelButton.textBold = this._cancelButtonTextBold;
			this.cancelButton.textFont = this._cancelButtonTextFont;
			this.cancelButton.bgAlpha = this._cancelButtonbgAlpha;
			this.cancelButton.width = this._cancelButtonWidth;
			this.cancelButton.height = this._cancelButtonHeight;
			this.addChild(this.cancelButton);
			this.cancelButton.addEventListener(MouseEvent.CLICK, this.closeWindow);
		}
		var _loc1_:Int = 0;
		while (_loc1_ < this.addChildCache.length) {
			this.addChild(this.addChildCache[_loc1_]);
			_loc1_++;
		}
		if (this.operationButton != null && this.cancelButton != null) {
			this.operationButton.x = (this.width - this.operationButton.width - this.cancelButton.width - 20) * 0.5;
			this.operationButton.y = this.height - this.operationButton.height - 18;
			this.cancelButton.x = this.operationButton.x + this.operationButton.width + 20;
			this.cancelButton.y = this.height - this.cancelButton.height - 18;
		} else if (this.operationButton != null) {
			this.operationButton.x = (this.width - this.operationButton.width) * 0.5;
			this.operationButton.y = this.height - this.operationButton.height - 18;
		} else if (this.cancelButton != null) {
			this.cancelButton.x = (this.width - this.cancelButton.width) * 0.5;
			this.cancelButton.y = this.height - this.cancelButton.height - 18;
		}
		this.toCenterPositon();
	}

	// Task.as:173-177（taskAddChild——只 push addChildCache 并返 param1，
	// **不直接 addChild**——init 时统一落）
	public function taskAddChild(param1:DisplayObject):DisplayObject {
		this.addChildCache.push(param1);
		return param1;
	}

	// Task.as:209-213（toCenterPositon——x=Math.floor(stage.stageWidth*0.5
	// -width*0.5)、y 同式。`x =`/`y =` 原文无 this——DisplayObject 变换
	// 写入；`stage.stageWidth` 直读——Haxe 属性通道同形）
	public function toCenterPositon():Void {
		x = Math.floor(stage.stageWidth * 0.5 - width * 0.5);
		y = Math.floor(stage.stageHeight * 0.5 - height * 0.5);
	}

	// Task.as:215-221（operation——this.fun!=null 时调 this.fun()——
	// Function 调用走 Reflect.callMethod 等价通道：eval/js 上 Dynamic
	// 闭包直调 `this.fun()` 编译期类型不过，haxe 侧 Dynamic 直调语法
	// 合法（无参、弃返回值））
	public function operation(param1:Event):Void {
		if (this.fun != null) {
			this.fun();
		}
	}

	// Task.as:68-246 的 setter 族（双按钮各八件 + 双门 + operationAction/
	// 双 label——原文写-only setter 逐字，setter 体均为单行写位）
	public var operationButtonHeight(never, set):Int;
	public var operationButtonbgAlpha(never, set):Int;
	public var operationAction(never, set):Dynamic;
	public var cancelButtonTextColor(never, set):Int;
	public var cancelButtonLabel(never, set):String;
	public var addCancelButton(never, set):Bool;
	public var operationButtonWidth(never, set):Int;
	public var cancelButtonHeight(never, set):Int;
	public var cancelButtonbgAlpha(never, set):Int;
	public var addOperationButton(never, set):Bool;
	public var cancelButtonWidth(never, set):Int;
	public var cancelButtonTextFont(never, set):String;
	public var operationButtonTextSize(never, set):Int;
	public var operationButtonTextBold(never, set):Bool;
	public var operationButtonTextFont(never, set):String;
	public var cancelButtonTextSize(never, set):Int;
	public var operationButtonLabel(never, set):String;
	public var operationButtonTextColor(never, set):Int;
	public var cancelButtonTextBold(never, set):Bool;

	// Task.as:68-71
	private function set_operationButtonHeight(param1:Int):Int {
		this._operationButtonHeight = param1;
		return param1;
	}

	// Task.as:73-76
	private function set_operationButtonbgAlpha(param1:Int):Int {
		this._operationButtonbgAlpha = param1;
		return param1;
	}

	// Task.as:143-146
	private function set_operationAction(param1:Dynamic):Dynamic {
		this.fun = param1;
		return param1;
	}

	// Task.as:148-151
	private function set_cancelButtonTextColor(param1:Int):Int {
		this._cancelButtonTextColor = param1;
		return param1;
	}

	// Task.as:153-156
	private function set_cancelButtonLabel(param1:String):String {
		this._cancelButtonLabel = param1;
		return param1;
	}

	// Task.as:158-161
	private function set_addCancelButton(param1:Bool):Bool {
		this._addCancelButton = param1;
		return param1;
	}

	// Task.as:163-166
	private function set_operationButtonWidth(param1:Int):Int {
		this._operationButtonWidth = param1;
		return param1;
	}

	// Task.as:168-171
	private function set_cancelButtonHeight(param1:Int):Int {
		this._cancelButtonHeight = param1;
		return param1;
	}

	// Task.as:179-182
	private function set_cancelButtonbgAlpha(param1:Int):Int {
		this._cancelButtonbgAlpha = param1;
		return param1;
	}

	// Task.as:184-187
	private function set_addOperationButton(param1:Bool):Bool {
		this._addOperationButton = param1;
		return param1;
	}

	// Task.as:189-192
	private function set_cancelButtonWidth(param1:Int):Int {
		this._cancelButtonWidth = param1;
		return param1;
	}

	// Task.as:194-197
	private function set_cancelButtonTextFont(param1:String):String {
		this._cancelButtonTextFont = param1;
		return param1;
	}

	// Task.as:199-202
	private function set_operationButtonTextSize(param1:Int):Int {
		this._operationButtonTextSize = param1;
		return param1;
	}

	// Task.as:204-207
	private function set_operationButtonTextBold(param1:Bool):Bool {
		this._operationButtonTextBold = param1;
		return param1;
	}

	// Task.as:223-226
	private function set_operationButtonTextFont(param1:String):String {
		this._operationButtonTextFont = param1;
		return param1;
	}

	// Task.as:228-231
	private function set_cancelButtonTextSize(param1:Int):Int {
		this._cancelButtonTextSize = param1;
		return param1;
	}

	// Task.as:233-236
	private function set_operationButtonLabel(param1:String):String {
		this._operationButtonLabel = param1;
		return param1;
	}

	// Task.as:238-241
	private function set_operationButtonTextColor(param1:Int):Int {
		this._operationButtonTextColor = param1;
		return param1;
	}

	// Task.as:243-246
	private function set_cancelButtonTextBold(param1:Bool):Bool {
		this._cancelButtonTextBold = param1;
		return param1;
	}
}
