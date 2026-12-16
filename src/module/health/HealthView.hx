package module.health;

import com.qzone.qui.controls.Button;
import com.qzone.qui.controls.ComboBox;
import com.qzone.utils.AlignUtil;
import com.qzone.utils.StringUtil;
import common.CommonData;
import common.Consts;
import common.Language;
import common.misc.Utils;
import common.view.window.BaseWindow;
import interfaces.IMsgCenter;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * module.health.HealthView —— issue #246 整类翻译。1:1 出自
 * legacy/decompiled/quickshoot_v_0/scripts/module/health/HealthView.as
 * （277 行；行号注释指该文件），规格 spec/modules/quickshoot-ui.json
 * （health 族类条目）。健康模式开启/关闭窗口：mode 0（已开启→关闭）
 * 只读文案 + 模式 1（未开启→开启）双 ComboBox（小时 23..00 逆序数组、
 * 分钟 00..59 补零）拾取，HM_* 语言串 @time/@endTime/@healModeTotalHour/
 * @totalDay 占位替换，确定钮走 HealthConfirmWindow 二次确认。
 *
 * PORT-NOTE：ctor 的 `param1.module.app as IMsgCenter` —— IModule.app
 * 静态型 FarmApplication 本就 implements IMsgCenter，as 强转恒过，直传
 * 等价（健康确认窗 :243/:262 两处同理）；`this._hourArray.reverse()`
 * 的赋值式链用 → 裸调用（AS3 reverse 返回自身引用、Haxe 返回 Void 但
 * 同为原地翻转，引用同一数组语义不变——DecorateModel 先例）；`int(
 * this._hourArray[i]) == _loc2_[0]` 的 int() 化 + 字符串松等 → 双端
 * As3.floatOf 数值比较（AS3 == 对 number-string 走数值胁迫，"00"→0
 * 两等价）；`_cbMinute.selectedIndex = _loc2_[1]` 的字符串入 int 槽隐式
 * 胁迫 → Std.int(As3.floatOf(...))；`new Date(2009,11,1,param1)` +
 * setHours(param1+8) → Haxe 构造器归一化直写（HealthModel.checkTimeCanPick
 * 同手段——溢出小时自动进位）；`Number(x)` → As3.floatOf（下拉值是补
 * 零数字串，前缀解析差异不可达）；`data["mode"]` 的键读 → Reflect.field
 * + int() 化 → Std.int(As3.floatOf(...))；`str.replace(regex, fn)` 的
 * 回调替换 → EReg.map（matches(1) 分组取键，原文 arguments[1] 同位）；
 * `key ? key : match` 的对象真值 → null/"" 非空判（语言表键值恒非空串
 * 时两等价——空串键值在 AS3 落回原文本、Haxe 侧亦落回，行为保真）。
 *
 * 原版怪癖照抄不修正：ctor 末尾 `_cbHour = null; _cbMinute = null;`
 * （:70-71——new 完从没赋值过，恒空操作）；onOK 末尾 super.close()
 * 无条件执行（:272——两个分支都开窗后立即自关，确认窗独立存活）；
 * `panelTitle.x` 居中在 setSize 里做但 setData 末尾 graphics.clear()
 * 清的是整张窗口画布（:155——panelTitle 不在 graphics 层不受影响）。
 */
// HealthModel 的 healthModeOpened/healthModeTime/healthModePeriod 原文
// internal（包级可见——本类与 HealthModel 同包 module.health，原版直读合法）
// → Haxe private 后跨类读走 @:access（HealthController 同款先例）
@:access(module.health.HealthModel)
@:keep
class HealthView extends BaseWindow {
	// HealthView.as:21
	private var _confirmWindow1:HealthConfirmWindow;

	// HealthView.as:23
	private var _cbHour:ComboBox;

	// HealthView.as:25
	private var _okButton:Button;

	// HealthView.as:27
	private var _hourArray:Array<Dynamic> = ["23","00","01","02","03","04","05","06","07","08","09","10","11","12","13","14","15","16","17","18","19","20","21","22"];

	// HealthView.as:29
	private var _minuteArray:Array<Dynamic> = [];

	// HealthView.as:31
	private var m_controller:HealthController;

	// HealthView.as:33
	private var _txt:TextField;

	// HealthView.as:35
	private var _cbMinute:ComboBox;

	// HealthView.as:37
	private var _confirmWindow0:HealthConfirmWindow;

	// HealthView.as:39-72
	public function new(param1:HealthController) {
		super(param1.module.app);
		this.m_controller = param1;
		mode = true;
		title = Reflect.field(Language.L, "HM_TITLE");
		this._hourArray.reverse();
		var _loc2_:Int = 0;
		while (_loc2_ < 60) {
			this._minuteArray.push(StringUtil.getZeroString(_loc2_));
			_loc2_++;
		}
		this._txt = new TextField();
		this._txt.selectable = false;
		this._txt.mouseWheelEnabled = false;
		var _loc3_:TextFormat = new TextFormat("Verdana", 12, 3355443);
		_loc3_.leading = 13;
		this._txt.defaultTextFormat = _loc3_;
		this._txt.wordWrap = false;
		this._txt.multiline = true;
		this._txt.autoSize = openfl.text.TextFieldAutoSize.LEFT;
		this._txt.x = 30;
		this._txt.y = 47;
		addChildAt(this._txt, 0);
		this._okButton = new Button();
		this._okButton.defaultSkin = Utils.getClass("ButtonOrange");
		this._okButton.height = 25;
		this._okButton.width = 135;
		this._okButton.addEventListener(MouseEvent.CLICK, this.onOK);
		addChild(this._okButton);
		this._cbHour = null;
		this._cbMinute = null;
	}

	// HealthView.as:74-78
	override private function setSize():Void {
		super.setSize();
		panelTitle.x = AlignUtil.middle(_width, panelTitle.width);
	}

	// HealthView.as:80-105
	private function updateComboBox():Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Int = 0;
		var _loc4_:Int = 0;
		var _loc1_:HealthModel = this.m_controller.model;
		if (_loc1_.healthModeOpened == true) {
			if (_loc1_.healthModeTime != "") {
				_loc2_ = _loc1_.healthModeTime.split("|");
				_loc3_ = 0;
				_loc4_ = this._hourArray.length;
				while (_loc3_ < _loc4_) {
					if (As3.floatOf(this._hourArray[_loc3_]) == As3.floatOf(_loc2_[0])) {
						this._cbHour.selectedIndex = _loc3_;
						break;
					}
					_loc3_++;
				}
				this._cbMinute.selectedIndex = Std.int(As3.floatOf(_loc2_[1]));
			}
		}
	}

	// HealthView.as:107-156
	override private function setData():Void {
		var _loc2_:String = null;
		var _loc3_:HealthModel = null;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:String = null;
		var _loc1_:Int = Std.int(As3.floatOf(Reflect.field(super.data, "mode")));
		if (_loc1_ == 0) {
			_loc2_ = "";
			_loc3_ = this.m_controller.model;
			_loc4_ = _loc3_.healthModeTime.split("|");
			_loc5_ = _loc4_[0] + ":" + _loc4_[1] + "-" + StringUtil.getZeroString(this.getEndHour(As3.floatOf(_loc4_[0]))) + ":" + _loc4_[1];
			_loc2_ = Reflect.field(Language.L, "HM_TO_CLOSE");
			_loc2_ = new EReg("@healModeTotalHour", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_HOURS));
			_loc2_ = new EReg("@totalDay", "g").replace(_loc2_, Std.string(Consts.HEALTH_MODE_TOTAL_DAYS));
			_loc2_ = new EReg("@time", "g").replace(_loc2_, _loc5_);
			_loc2_ = new EReg("@period", "g").replace(_loc2_, _loc3_.healthModePeriod);
			if (this._txt != null) {
				this._txt.htmlText = _loc2_;
			}
			this._okButton.text = Reflect.field(Language.L, "取消健康模式");
			if (this._cbHour != null) {
				this._cbHour.visible = false;
			}
			if (this._cbMinute != null) {
				this._cbMinute.visible = false;
			}
		} else if (_loc1_ == 1) {
			this._okButton.text = Reflect.field(Language.L, "马上开启健康模式");
			if (this._cbHour == null || this._cbMinute == null) {
				this.createComboBoxes();
			}
			this._cbHour.visible = true;
			this._cbMinute.visible = true;
			this.updateComboBox();
			this.onComboBoxChanged();
		}
		width = 518;
		height = 290;
		this._okButton.x = (width - this._okButton.width) * 0.5;
		this._okButton.y = height - 45;
		this.graphics.clear();
	}

	// HealthView.as:158-161
	private function onConfirmToClose():Void {
		this.m_controller.model.closeHealthMode();
	}

	// HealthView.as:163-194
	private function createComboBoxes():Void {
		var _loc1_:Date = Date.fromTime(CommonData.serverTime * 1000);
		this._cbHour = new ComboBox();
		this._cbHour.dataProvider = this._hourArray;
		this._cbHour.x = 108;
		this._cbHour.y = 190;
		this._cbHour.width = 46;
		this._cbMinute = new ComboBox();
		this._cbMinute.dataProvider = this._minuteArray;
		this._cbMinute.x = 165;
		this._cbMinute.y = 190;
		this._cbMinute.width = 46;
		var _loc2_:Float = _loc1_.getHours();
		var _loc3_:Int = 0;
		var _loc4_:Int = this._hourArray.length;
		while (_loc3_ < _loc4_) {
			if (As3.floatOf(this._hourArray[_loc3_]) == _loc2_) {
				this._cbHour.selectedIndex = _loc3_;
				break;
			}
			_loc3_++;
		}
		this._cbMinute.selectedIndex = _loc1_.getMinutes();
		this._cbHour.addEventListener(Event.CHANGE, this.onComboBoxChanged);
		this._cbMinute.addEventListener(Event.CHANGE, this.onComboBoxChanged);
		addChild(this._cbHour);
		addChild(this._cbMinute);
	}

	// HealthView.as:196-201（构造器归一化直写——HealthModel.checkTimeCanPick
	// 同手段；param1+8 溢出 24 自动进位到次日）
	private function getEndHour(param1:Float):Float {
		var _loc2_:Date = new Date(2009, 11, 1, Std.int(param1 + Consts.HEALTH_MODE_TOTAL_HOURS), 0, 0);
		return _loc2_.getHours();
	}

	// HealthView.as:203-206
	private function onConfirmToOpen():Void {
		this.m_controller.model.openHealthMode(this._cbHour.value, this._cbMinute.value);
	}

	// HealthView.as:208-226（EReg.map 回调替换：键查 keywords 动态对象，
	// 落空回原文本——原文 `_loc2_ ? _loc2_ : arguments[0]` 的空串回退
	// 语义用非空判保持）
	private function onComboBoxChanged(param1:Event = null):Void {
		var startHourString:String = this._cbHour.value;
		var endHourString:String = StringUtil.getZeroString(this.getEndHour(As3.floatOf(startHourString)));
		var keywords:Dynamic = {
			"@endTime": endHourString + ":" + this._cbMinute.value,
			"@healModeTotalHour": Std.string(Consts.HEALTH_MODE_TOTAL_HOURS),
			"@totalDay": Std.string(Consts.HEALTH_MODE_TOTAL_DAYS)
		};
		var str:String = Reflect.field(Language.L, "HM_TO_OPEN");
		str = new EReg("(@endTime|@healModeTotalHour|@totalDay)", "g").map(str, function(e:EReg):String {
			var _loc2_:Dynamic = Reflect.field(keywords, e.matched(1));
			return _loc2_ != null && _loc2_ != "" ? _loc2_ : e.matched(0);
		});
		this._txt.htmlText = str;
	}

	// HealthView.as:228-231
	private function onCancel(param1:MouseEvent):Void {
		super.close();
	}

	// HealthView.as:233-273（末尾 super.close() 无条件执行照抄——两个
	// 分支都是开了确认窗立即自关）
	private function onOK(param1:MouseEvent):Void {
		var _loc3_:Array<Dynamic> = null;
		var _loc4_:String = null;
		var _loc5_:String = null;
		var _loc2_:Int = Std.int(As3.floatOf(Reflect.field(super.data, "mode")));
		if (_loc2_ == 0) {
			if (this._confirmWindow0 == null) {
				this._confirmWindow0 = new HealthConfirmWindow(this.m_controller.module.app);
				this._confirmWindow0.width = 260;
				this._confirmWindow0.height = 150;
			}
			this._confirmWindow0.data = {
				"text": Reflect.field(Language.L, "HM_CLOSE_CONFIRM"),
				"confirmFn": this.onConfirmToClose
			};
			this.m_controller.module.app.openWindow(this._confirmWindow0);
		} else if (_loc2_ == 1) {
			_loc3_ = [this._cbHour.value, this._cbMinute.value];
			_loc4_ = _loc3_[0] + ":" + _loc3_[1] + "-" + StringUtil.getZeroString(this.getEndHour(As3.floatOf(_loc3_[0]))) + ":" + _loc3_[1];
			_loc5_ = Reflect.field(Language.L, "HM_OPEN_CONFIRM");
			_loc5_ = new EReg("@time", "g").replace(_loc5_, _loc4_);
			_loc5_ = new EReg("@totalDay", "g").replace(_loc5_, Std.string(Consts.HEALTH_MODE_TOTAL_DAYS));
			if (this._confirmWindow1 == null) {
				this._confirmWindow1 = new HealthConfirmWindow(this.m_controller.module.app);
				this._confirmWindow1.width = 400;
				this._confirmWindow1.height = 200;
			}
			this._confirmWindow1.data = {
				"text": _loc5_,
				"confirmFn": this.onConfirmToOpen
			};
			this.m_controller.module.app.openWindow(this._confirmWindow1);
		}
		super.close();
	}
}
