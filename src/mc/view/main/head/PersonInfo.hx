package mc.view.main.head;

import com.qzone.corelib.js.JSProxy;
import common.MaterialLib;
import mc.control.Version;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.MoneyIcon;
import mc.view.main.task.LevelAndExperience;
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
 * mc.view.main.head.PersonInfo —— PersonInfo.as 逐句对应（issue #93）。
 * 本人信息区：经验条/等级牌/金币元宝双 PropertyText/昵称的装配
 * （ctor），exp setter 的等级换算与进度百分公式（expToGrade/gradeToExp
 * 双算 + (exp-lo)/(hi-lo)*100——**三件写顺序 percent→exp→nextExp**，
 * FriendInfo 是 exp→nextExp→percent，两源异序逐字钉），头像 Loader
 * 懒建（DefaultHead 素材壳 + /30→/50 替换加载，加载中壳子件显隐翻转），
 * 点击开 LevelAndExperience 窗、头像点击 openForName("profile",-1)。
 * getAnimalNum 窝棚容量私推算（0→2/1→3/2/≥3→4+floor((x-1)/2)——原文
 * 无调用点的死代码，逐字保留）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/PersonInfo.as。
 *
 * PORT-NOTE（/30→/50 正则换）→ EReg 通道（ProfileHead:223 同款先例）。
 * PORT-NOTE（host["uin"] 动态键读）→ Reflect.field。
 * PORT-NOTE（rpValue/_fbValue 错位）同 FriendInfo——原文形态逐字保留。
 */
@:keep
class PersonInfo extends Sprite {
	// PersonInfo.as:23-49
	private var rpPropertyText:PropertyText;
	private var mainData:MainData;
	private var level:Level;
	private var loader:Loader;
	private var nameText:NameText;
	private var _exp:Int = 0;
	private var propertyText:PropertyText;
	private var _fbValue:Float = 0;
	private var _color:String = "blue";
	private var _nextExp:Int = 0;
	private var _url:String = "";
	private var _goldValue:Float = 0;
	private var expBar:ExpBar;
	private var loaderBg:Sprite;

	// PersonInfo.as:51-84（ctor 五件装配逐字——expBar x65 y25 percent50
	// 可点；level x190 y15 mouseChildren false 可点；propertyText x65
	// y43、rpPropertyText y43（x 由 goldValue setter 重排）、nameText
	// x65 y5）
	public function new() {
		super();
		this.expBar = new ExpBar();
		this.expBar.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.expBar.addEventListener(MouseEvent.CLICK, this.onClick);
		this.expBar.buttonMode = true;
		this.expBar.useHandCursor = true;
		this.expBar.x = 65;
		this.expBar.y = 25;
		this.expBar.percent = 50;
		addChild(this.expBar);
		this.level = new Level();
		this.level.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.level.addEventListener(MouseEvent.CLICK, this.onClick);
		this.level.buttonMode = true;
		this.level.useHandCursor = true;
		this.level.mouseChildren = false;
		this.level.x = 190;
		this.level.y = 15;
		addChild(this.level);
		this.propertyText = new PropertyText();
		addChild(this.propertyText);
		this.rpPropertyText = new PropertyText(MoneyIcon.RP);
		addChild(this.rpPropertyText);
		this.rpPropertyText.y = 43;
		this.propertyText.x = 65;
		this.propertyText.y = 43;
		this.nameText = new NameText();
		this.nameText.x = 65;
		this.nameText.y = 5;
		addChild(this.nameText);
		this.mainData = MData.getInstance().mainData;
	}

	// PersonInfo.as:86-96/:172-175（setter 三件写顺序 percent→exp→
	// nextExp 逐字——与 FriendInfo 异序两源各自照抄）
	public var exp(get, set):Int;

	private function set_exp(param1:Int):Int {
		this._exp = param1;
		this.level.level = MData.getInstance().mainData.expToGrade(param1);
		var _loc2_:Int = As3.intOf(MData.getInstance().mainData.gradeToExp(this.level.level));
		var _loc3_:Int = As3.intOf(MData.getInstance().mainData.gradeToExp(this.level.level + 1));
		this._nextExp = param1 - _loc2_;
		// percent 是 int 字段（ExpBar.as:18）——AS3 Number 除法结果写 int
		// 隐式截断，intOf 复刻该截断（cpp 静态目标无隐式窄化）
		this.expBar.percent = As3.intOf((this._exp - _loc2_) / (_loc3_ - _loc2_) * 100);
		this.expBar.exp = _loc3_ - _loc2_;
		this.expBar.nextExp = this._nextExp;
		return param1;
	}

	private function get_exp():Int {
		return this._exp;
	}

	// PersonInfo.as:98-101（ioError——加载失败壳子件显回（遮罩下默认
	// 头露出来））
	private function ioError(param1:IOErrorEvent):Void {
		this.loaderBg.getChildAt(0).visible = true;
	}

	// PersonInfo.as:103-108
	private function loaderComp(param1:Event):Void {
		this.loader.width = 50;
		this.loader.height = 50;
		this.loaderBg.getChildAt(0).visible = false;
	}

	// PersonInfo.as:110-115/:166-169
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

	// PersonInfo.as:117-163/:188-190（url setter 逐字——Loader 懒建一次
	// 性（圆角遮罩 15658734 + DefaultHead 素材壳 mask 挂头像 loader，
	// 壳入 0 层）；qzone 走 JSProxy.getHead(host.uin, 50)；非空串才
	// unload+load——/30$ 尾换 /50、checkPolicyFile true，加载中壳子件
	// 显回待 COMPLETE 翻转）
	public var url(get, set):String;

	private function set_url(param1:String):String {
		var _loc2_:Sprite = null;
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
			this.loaderBg = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("DefaultHead"), Sprite) ? MaterialLib.getInstance().getMaterial("DefaultHead") : null, Sprite);
			this.loaderBg.x = 1;
			this.loaderBg.y = 8;
			this.loaderBg.buttonMode = true;
			this.loaderBg.useHandCursor = true;
			this.loaderBg.addEventListener(MouseEvent.CLICK, this.loaderClick);
			this.loaderBg.mask = _loc2_;
			this.loaderBg.addChild(this.loader);
			addChildAt(this.loaderBg, 0);
		}
		if (Version.value == "qzone") {
			param1 = JSProxy.getHead(Reflect.field(this.mainData.host, "uin"), 50);
		}
		if (param1 != "" && param1 != null) {
			this.loader.unload();
			this.loader.load(new URLRequest(new EReg("/30$", "").replace(param1, "/50")), new LoaderContext(true));
			this.loaderBg.getChildAt(0).visible = true;
		}
		return param1;
	}

	// PersonInfo.as:165-170/:176-180（rpValue 对——getter 读 _fbValue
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

	// PersonInfo.as:182-186
	private function onClick(param1:MouseEvent):Void {
		var _loc2_:LevelAndExperience = new LevelAndExperience();
		WControl.open(_loc2_);
	}

	// PersonInfo.as:192-194
	public var vip(get, set):String;

	private function get_vip():String {
		return this.nameText.vip;
	}

	// PersonInfo.as:197-203/:228-230（goldValue setter 重排元宝位逐字）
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

	// PersonInfo.as:205-208
	private function onRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// PersonInfo.as:210-224（getAnimalNum——窝棚容量私推算，原文死代码
	// 逐字保留）
	private function getAnimalNum(param1:Float):Float {
		if (param1 == 0) {
			return 2;
		}
		if (param1 == 1) {
			return 3;
		}
		if (param1 == 2) {
			return 4;
		}
		if (param1 >= 3) {
			return 4 + Math.floor((param1 - 1) / 2);
		}
		return 0;
	}

	// PersonInfo.as:226-232
	private function loaderClick(param1:MouseEvent):Void {
		WControl.openForName("profile", -1);
	}

	// PersonInfo.as:234-236
	public var userName(get, set):String;

	private function get_userName():String {
		return this.nameText.text;
	}

	// PersonInfo.as:238-241/:279-281（`param1 || "牧场玩家"`——空串/null
	// 皆落默认，AS3 或语义）
	private function set_userName(param1:String):String {
		this.nameText.text = shim.As3.or(param1, "牧场玩家");
		return param1;
	}

	private function set_vip(param1:String):String {
		this.nameText.vip = param1;
		return param1;
	}

	// PersonInfo.as:188-190 区（url getter）
	private function get_url():String {
		return this._url;
	}
}
