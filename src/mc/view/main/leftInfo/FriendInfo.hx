package mc.view.main.leftInfo;

import com.qzone.corelib.js.JSProxy;
import mc.control.Command;
import mc.control.Version;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.MoneyIcon;
import mc.view.farm.toolBar.ToolBase;
import mc.view.main.head.ExpBar;
import mc.view.main.head.Level;
import mc.view.main.head.NameText;
import mc.view.main.head.PropertyText;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import openfl.display.Loader;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.system.LoaderContext;
import shim.As3;

/**
 * mc.view.main.leftInfo.FriendInfo —— FriendInfo.as 逐句对应（issue #93）。
 * 好友信息区：经验条/等级牌/留言图标/金币元宝双 PropertyText/昵称的
 * 装配（ctor，与 PersonInfo 的排布/缩放不同逐字钉），exp setter 同一
 * 换算公式但**三件写顺序是 exp→nextExp→percent**（PersonInfo 是
 * percent→exp→nextExp，两源异序逐字钉）；userName setter 先写文本再
 * 调 getMarkListFromJs 备注名回填（该 MainCommand 方法是空实现——
 * 回填在生产为 no-op）；msgIcon 点击 openForName("profile",1)、头像
 * 点击 openForName("profile",0)。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/FriendInfo.as。
 *
 * PORT-NOTE（/30→/50 正则换）：`param1.replace(/\/30$/,"/50")` 是
 * 正则替换（非 replaceFirst 的字串语义）→ EReg 通道（ProfileHead:223
 * 同正则同款先例）。
 * PORT-NOTE（rpValue/_fbValue 错位）：原文 rpValue getter 读 _fbValue
 * （rp 元宝值）而字段名 fb——农场币/元宝混名是原文形态，逐字保留。
 */
@:keep
class FriendInfo extends Sprite {
	// FriendInfo.as:27-51
	private var rpPropertyText:PropertyText;
	private var _nextExp:Int = 0;
	private var level:Level;
	private var _color:String = "blue";
	private var loader:Loader;
	private var nameText:NameText;
	private var msgIcon:MsgIcon;
	private var _exp:Int = 0;
	private var propertyText:PropertyText;
	private var _fbValue:Float = 0;
	private var _goldValue:Float = 0;
	private var expBar:ExpBar;
	private var _url:String = "";

	// FriendInfo.as:53-94（ctor 六件装配逐字——expBar scaleX 0.9 scaleY
	// 1 x60 y27 percent50；level x170 y19 level9；nameText x60 y7；
	// msgIcon x200 y20 scale0.8；propertyText x60 y40；rpPropertyText
	// 只设 y40——x 由 goldValue setter 重排）
	public function new() {
		super();
		this.expBar = new ExpBar();
		this.expBar.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.expBar.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.expBar.scaleX = 0.9;
		this.expBar.scaleY = 1;
		this.expBar.x = 0 + 60;
		this.expBar.y = 25 + 45 - 43;
		this.expBar.percent = 50;
		addChild(this.expBar);
		this.level = new Level();
		this.level.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		this.level.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.level.scaleX = 0.9;
		this.level.scaleY = 0.9;
		this.level.x = 190 - 80 + 60;
		this.level.y = 15 + 47 - 43;
		this.level.level = 9;
		addChild(this.level);
		this.nameText = new NameText();
		this.nameText.x = 0 + 60;
		this.nameText.y = 5 + 45 - 43;
		addChild(this.nameText);
		this.msgIcon = new MsgIcon();
		this.msgIcon.tipText = "给TA留言";
		this.msgIcon.addEventListener(MouseEvent.CLICK, this.msgIconClick);
		this.msgIcon.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		this.msgIcon.addEventListener(MouseEvent.ROLL_OUT, this.onOut);
		this.msgIcon.x = 50 + 50 + 100;
		this.msgIcon.y = 20;
		this.msgIcon.scaleX = this.msgIcon.scaleY = 0.8;
		addChild(this.msgIcon);
		this.propertyText = new PropertyText();
		this.propertyText.x = 60;
		this.propertyText.y = 40;
		addChild(this.propertyText);
		this.rpPropertyText = new PropertyText(MoneyIcon.RP);
		addChild(this.rpPropertyText);
		this.rpPropertyText.y = 40;
	}

	// FriendInfo.as:96-106/:196-199（setter 三件写顺序 exp→nextExp→
	// percent 逐字——与 PersonInfo 异序，两源各自照抄；`int()` 强转
	// → As3.intOf）
	public var exp(get, set):Int;

	private function set_exp(param1:Int):Int {
		this._exp = param1;
		this.level.level = MData.getInstance().mainData.expToGrade(param1);
		var _loc2_:Int = As3.intOf(MData.getInstance().mainData.gradeToExp(this.level.level));
		var _loc3_:Int = As3.intOf(MData.getInstance().mainData.gradeToExp(this.level.level + 1));
		this._nextExp = param1 - _loc2_;
		this.expBar.exp = _loc3_ - _loc2_;
		this.expBar.nextExp = this._nextExp;
		// percent 是 int 字段（ExpBar.as:18）——AS3 Number 除法结果写 int
		// 隐式截断，intOf 复刻该截断（cpp 静态目标无隐式窄化）
		this.expBar.percent = As3.intOf((this._exp - _loc2_) / (_loc3_ - _loc2_) * 100);
		return param1;
	}

	private function get_exp():Int {
		return this._exp;
	}

	// FriendInfo.as:108-110（原文即空方法体）
	private function ioError(param1:IOErrorEvent):Void {}

	// FriendInfo.as:112-116
	private function loaderComp(param1:Event):Void {
		this.loader.width = 50;
		this.loader.height = 50;
	}

	// FriendInfo.as:118-121/:212-220（rpValue 对——getter 读 _fbValue
	// 原文错位照抄；setter isNaN 闸）
	public var rpValue(get, set):Float;

	private function get_rpValue():Float {
		return this._fbValue;
	}

	private function set_rpValue(param1:Float):Float {
		if (!Math.isNaN(param1)) {
			this._fbValue = param1;
			this.rpPropertyText.goldValue = param1;
		}
		return param1;
	}

	// FriendInfo.as:123-128/:190-192
	public var color(get, set):String;

	private function set_color(param1:String):String {
		this._color = param1;
		this.expBar.color = param1;
		this.level.color = param1;
		return param1;
	}

	private function get_color():String {
		return this._color;
	}

	// FriendInfo.as:130-133
	private function msgIconClick(param1:MouseEvent):Void {
		WControl.openForName("profile", 1);
	}

	// FriendInfo.as:135-180/:281-283（url setter 逐字——Loader 懒建一
	// 次性（null 门内全装配：圆角遮罩 15658734 打底 + 同尺寸 buttonMode
	// 壳 mask 挂头像 loader，壳入 0 层）；qzone 走 JSProxy.getHead(uin,
	// 50)；非空串才 load——/30$ 尾换 /50、checkPolicyFile true）
	public var url(get, set):String;

	private function set_url(param1:String):String {
		var _loc2_:Sprite = null;
		var _loc3_:Sprite = null;
		var _loc4_:MainData = null;
		if (this.loader == null) {
			this.loader = new Loader();
			this.loader.mouseEnabled = false;
			this.loader.x = 0;
			this.loader.y = 0;
			this.loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.loaderComp);
			this.loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.ioError);
			_loc2_ = new Sprite();
			_loc2_.x = 1;
			_loc2_.y = 8;
			_loc2_.graphics.clear();
			_loc2_.graphics.beginFill(15658734);
			_loc2_.graphics.drawRoundRect(0, 0, 50, 50, 10, 10);
			_loc2_.graphics.endFill();
			addChild(_loc2_);
			_loc3_ = new Sprite();
			_loc3_.x = 1;
			_loc3_.y = 8;
			_loc3_.buttonMode = true;
			_loc3_.useHandCursor = true;
			_loc3_.graphics.clear();
			_loc3_.graphics.beginFill(15658734, 1);
			_loc3_.graphics.drawRect(0, 0, 50, 50);
			_loc3_.graphics.endFill();
			_loc3_.addEventListener(MouseEvent.CLICK, this.loaderClick);
			_loc3_.mask = _loc2_;
			_loc3_.addChild(this.loader);
			addChildAt(_loc3_, 0);
		}
		if (Version.value == "qzone") {
			_loc4_ = MData.getInstance().mainData;
			param1 = JSProxy.getHead(_loc4_.currentUserUin, 50);
		}
		if (param1 != null && param1 != "") {
			this.loader.load(new URLRequest(new EReg("/30$", "").replace(param1, "/50")), new LoaderContext(true));
		}
		return param1;
	}

	private function get_url():String {
		return this._url;
	}

	// FriendInfo.as:182-184/:266-268
	public var vip(get, set):String;

	private function get_vip():String {
		return this.nameText.vip;
	}

	private function set_vip(param1:String):String {
		this.nameText.vip = param1;
		return param1;
	}

	// FriendInfo.as:201-208/:232-234（goldValue setter 重排元宝位：
	// rpPropertyText.x = 金币宽 + 金币 x + 5）
	public var goldValue(get, set):Float;

	private function set_goldValue(param1:Float):Float {
		this._goldValue = param1;
		this.propertyText.goldValue = param1;
		this.rpPropertyText.x = this.propertyText.width + this.propertyText.x + 5;
		return param1;
	}

	private function get_goldValue():Float {
		return this._goldValue;
	}

	// FriendInfo.as:205-208（`as ToolBase` → isOfType 门 + cast——null 时
	// .tipText 空访问崩溃与 AS3 同形）
	private function onOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip",
			cast(Std.isOfType(param1.currentTarget, ToolBase) ? param1.currentTarget : null, ToolBase).tipText);
	}

	// FriendInfo.as:222-230（setMyHead——原文私有方法无调用点的死代码，
	// 逐字保留；url 真值门内 unload+load 全包 try）
	private function setMyHead(param1:String):Void {
		var url:String = param1;
		try {
			if (As3.truthy(url)) {
				this.loader.unload();
				this.loader.load(new URLRequest(url), new LoaderContext(true));
			}
		} catch (e:openfl.errors.Error) {}
	}

	// FriendInfo.as:236-239
	private function onOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// FriendInfo.as:241-243（原文即空方法体）
	private function onRollOver(param1:MouseEvent):Void {}

	// FriendInfo.as:249-251（原文即空方法体）
	private function onRollOut(param1:MouseEvent):Void {}

	// FriendInfo.as:253-256
	private function loaderClick(param1:MouseEvent):Void {
		WControl.openForName("profile", 0);
	}

	// FriendInfo.as:258-260/:270-278（userName setter 先写文本再备注名
	// 回填——getMarkListFromJs 是原文空实现，回调在生产不触）
	public var userName(get, set):String;

	private function get_userName():String {
		return this.nameText.text;
	}

	private function set_userName(param1:String):String {
		var value:String = param1;
		this.nameText.text = value;
		Command.getInstance().mainCommand.getMarkListFromJs(function(param1:String):Void {
			this.nameText.text = param1;
		}, MData.getInstance().mainData.currentUserUin);
		return param1;
	}
}
