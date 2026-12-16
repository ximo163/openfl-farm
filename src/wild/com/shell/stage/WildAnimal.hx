package wild.com.shell.stage;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import shim.As3;
import shim.ClipProps;
import wild.com.scene.DataScene;
import wild.com.shell.DataShell;
import wild.com.shell.command.CmdAPI;
import wild.com.shell.command.CmdSetup;

/**
 * wild.com.Shell.stage.WildAnimal —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * stage/WildAnimal.as（430 行），规格 spec/modules/wild-shell-ui.json
 * 「野生动物部件（加载动画/状态机/悬停交互/武器与血条挂接）」。
 *
 * PORT-NOTE(素材子件通道)：`animalMC.animal`/`powerBar.powerTxt` 是素材
 * 符号时间轴具名子件——As3.childOf 取出（CLAUDE.md 三分流之具名子件）；
 * `enabled` 是素材符号的原版动态属性（本端口素材库不进库即无人读的
 * 死写面）——ClipProps 侧表读写同通道。`attackInfo` 是 Weapon 编译类
 * 真字段（武器掉落物是本子系统编译符号），直写。
 * PORT-NOTE(键读/比较)：JSON 载荷键走 Reflect.field；`flag == 8`/`issucc
 * == true`/`status != 6`/`fid == hostFid` 等跨类型比较走 As3.floatOf/
 * truthy 数值化矩阵（AS3 比较运算符语义）；`attack != ""` 走 As3.neString
 * （数组 toPrimitive join(",") 补全，As3.hx 头注）。
 * PORT-NOTE(E4X 数值轴)：`.p.@bx` 等属性字符串赋进 Number 坐标是 AS3
 * 隐式窄化（实配数字串直转），落 As3.floatOf。
 */
@:native("wild.com.Shell.stage.WildAnimal")
@:keep
class WildAnimal extends Sprite {
	// WildAnimal.as:18-56（字段声明面照录）
	private var _dataScene:DataScene;
	private var _changeCursor:Bool = false;
	private var _data:Dynamic;
	private var _nickInfo:Dynamic;
	private var _showWeapon:Bool = false;
	private var _state:String = "Stand";
	private var _weapons:Array<Dynamic> = [];
	private var _isEntrance:Bool = false;
	private var _dataShell:DataShell;
	private var _powerBar:MovieClip;
	private var _API:IBeastAPI;
	private var _id:Int;
	private var _rect:Rectangle;
	private var _getNickTimer:UInt;
	private var _loadEnd:Bool = false;
	private var _isHappyAnimals:Bool = false;
	private var _flag:MovieClip;
	private var isWeapon:Bool = false;
	private var _animalMC:MovieClip = new MovieClip();

	// WildAnimal.as:46
	public var index:Int;

	// WildAnimal.as:58-73（ctor 原文全文——requestClass 三参调用逐字，
	// cacheAsBitmap 两行重复照录原文）
	public function new(param1:Int, param2:Bool, param3:Bool = false, param4:Bool = false) {
		super();
		this._isHappyAnimals = param4;
		this._isEntrance = param3;
		this._id = param1;
		this._API = CmdAPI.getInstance().api;
		var _loc5_:String = this._API.getURL("wildanimal", {id: this._id});
		this._API.requestClass("Wild_Animal_" + this._id, this.init, _loc5_);
		cacheAsBitmap = true;
		this._showWeapon = param2;
		this._dataShell = DataShell.getInstance();
		this._dataScene = DataScene.getInstance();
		this._dataShell.addEventListener(DataShell.NICK_CHANGE, this.showNick);
		this.cacheAsBitmap = true;
	}

	// WildAnimal.as:75-97（nickInfo 链空态早退原文；`attack != ""` 松不等
	// 走 As3.neString，类头；attack[fid] 键读 Reflect）
	private function showNick(param1:Event):Void {
		if (this._data == null) {
			return;
		}
		this._nickInfo = this._dataShell.getNickData(Reflect.field(this._API.currentUser, "uId"), Reflect.field(this._data, "fid"));
		if (this._nickInfo == null) {
			return;
		}
		if (As3.neString(Reflect.field(this._nickInfo, "attack"), "")) {
			var _loc2_:Int = 0;
			while (_loc2_ < this._weapons.length) {
				var _loc3_:Weapon = this._weapons[_loc2_];
				_loc3_.attackInfo = Reflect.field(Reflect.field(this._nickInfo, "attack"), Std.string(Reflect.field(_loc3_.data, "fid")));
				_loc2_++;
			}
		}
		this.showName(Reflect.field(this._nickInfo, "nick"));
	}

	// WildAnimal.as:99-102
	private function addPowerBar():Void {
		if (this._powerBar != null) {
			addChild(this._powerBar);
		}
	}

	// WildAnimal.as:104-123（useCapture/优先级/弱引用四参原文逐字）
	private function init():Void {
		this._loadEnd = true;
		this._animalMC = cast(this._API.getMaterial("Wild_Animal_" + this._id), MovieClip);
		addChild(this._animalMC);
		this._animalMC.gotoAndStop("Stand");
		this.zoomTheAnimal();
		this.mouseEnabled = false;
		this.addEventListener(MouseEvent.MOUSE_OVER, this.onRollOver, true, 0, true);
		this.addEventListener(MouseEvent.MOUSE_DOWN, this.clearNick, false, 0, true);
		this.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut, false, 0, true);
		this._animalMC.addEventListener("end", this.onEnd);
		this.setState(this._state);
		if (this._powerBar != null) {
			addChild(this._powerBar);
		}
	}

	// WildAnimal.as:125-131（_weapons 元素恒 Weapon——cast 到真类型写
	// visible，Dynamic 裸写三分流，CLAUDE.md）
	private function showWeapons():Void {
		var _loc1_:Int = 0;
		while (_loc1_ < this._weapons.length) {
			cast(this._weapons[_loc1_], Weapon).visible = true;
			_loc1_++;
		}
	}

	// WildAnimal.as:133-136
	public var id(get, never):Int;

	private function get_id():Int {
		return this._id;
	}

	// WildAnimal.as:138-178（`attack || []` 数组真值——非 null 数组恒
	// truthy，落 As3.or；`_loc3_.id = 1` 是 JSON 载荷动态键写，Reflect 通道）
	private function addWeapon():Void {
		this._nickInfo = this._dataShell.getNickData(Reflect.field(this._API.currentUser, "uId"), Reflect.field(this._data, "fid"));
		var _loc1_:Array<Dynamic> = cast As3.or(Reflect.field(this.data, "attack"), []);
		var _loc2_:Int = 0;
		while (_loc2_ < _loc1_.length) {
			var _loc3_:Dynamic = _loc1_[_loc2_];
			if (As3.floatOf(Reflect.field(_loc3_, "flag")) == 8 && Reflect.field(_loc3_, "issucc") == true) {
				var _loc4_:String = this._API.getURL("wildaweapon", {id: Reflect.field(_loc3_, "id")});
				this._API.requestClass("Weapon_Over_" + Reflect.field(_loc3_, "id"), this.addWeaponOnMaterial, _loc4_, _loc3_);
			}
			if (As3.floatOf(Reflect.field(_loc3_, "flag")) == 1 && Reflect.field(_loc3_, "issucc") == true) {
				Reflect.setField(_loc3_, "id", 1);
				var _loc5_:Weapon = new Weapon("Fight", _loc3_);
				_loc5_.x = this._rect.x + Math.random() * this._rect.width;
				_loc5_.y = this._rect.y + Math.random() * this._rect.height;
				addChild(_loc5_);
				_loc5_.addEventListener(MouseEvent.ROLL_OVER, this.onWeaponRollOver, false, 0, true);
				_loc5_.addEventListener(MouseEvent.ROLL_OUT, this.onWeaponRollOut, false, 0, true);
				this._weapons.push(_loc5_);
				if (this._nickInfo != null && As3.truthy(Reflect.field(this._nickInfo, "attack"))) {
					_loc5_.attackInfo = Reflect.field(Reflect.field(this._nickInfo, "attack"), Std.string(Reflect.field(_loc5_.data, "fid")));
				}
			}
			_loc2_++;
		}
		this.addPowerBar();
	}

	// WildAnimal.as:180-196（`.@name` E4X 属性轴——缺失落空串，DataShell
	// getAnimalName 同口径；DisplayObject.name 是 openfl 真属性直写）
	private function addWeaponOnMaterial(param1:Dynamic):Void {
		var _loc2_:Weapon = new Weapon("Weapon", param1);
		var weaponInfo:Xml = DataShell.getWeaponInfo(Std.string(Reflect.field(param1, "id")));
		_loc2_.name = (weaponInfo == null || weaponInfo.get("name") == null) ? "" : weaponInfo.get("name");
		_loc2_.x = this._rect.x + Math.random() * this._rect.width;
		_loc2_.y = this._rect.y + Math.random() * this._rect.height;
		addChild(_loc2_);
		if (this._nickInfo != null && As3.truthy(Reflect.field(this._nickInfo, "attack"))) {
			_loc2_.attackInfo = Reflect.field(Reflect.field(this._nickInfo, "attack"), Std.string(Reflect.field(param1, "fid")));
		}
		_loc2_.addEventListener(MouseEvent.ROLL_OVER, this.onWeaponRollOver, false, 0, true);
		_loc2_.addEventListener(MouseEvent.ROLL_OUT, this.onWeaponRollOut, false, 0, true);
		this._weapons.push(_loc2_);
		this.addPowerBar();
	}

	// WildAnimal.as:198-216（`fid == hostFid` 松等数值化；`status != 6`
	// 数值化取反——文本三态原文逐字）
	private function showName(param1:String):Void {
		if (As3.floatOf(Reflect.field(this.data, "fid")) == As3.floatOf(this._API.hostFid)) {
			if (As3.floatOf(Reflect.field(this._data, "status")) != 6) {
				this._API.showTip("MouseTip", "自己的动物不能驱赶");
			} else {
				this._API.showTip("MouseTip", "动物已经昏迷。");
			}
		} else if (As3.floatOf(Reflect.field(this._data, "status")) != 6) {
			this._API.showTip("MouseTip", param1 + "投放的" + DataShell.getAnimalName(Std.string(Reflect.field(this.data, "type"))) + "，赶紧驱赶吧。");
		} else {
			this._API.showTip("MouseTip", "动物已经昏迷。");
		}
	}

	// WildAnimal.as:218-220
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}

	// WildAnimal.as:224-239（animal 时间轴具名子件——childOf 取出判空调
	// 用，原文 `!= null` 门逐字）
	private function onRollOut(param1:MouseEvent):Void {
		var animal:Dynamic = As3.childOf(this._animalMC, "animal");
		if (animal != null) {
			animal.gotoAndStop(1);
		}
		this._API.hideTip();
		if (this._changeCursor) {
			this._changeCursor = false;
			this._API.setCursor("CursorArrow", null, "CursorArrow");
			if (this._flag != null && contains(this._flag)) {
				removeChild(this._flag);
			}
		}
		this.filters = [];
		param1.stopPropagation();
	}

	// WildAnimal.as:241-247（cast 同 showWeapons）
	private function hideWeapons():Void {
		var _loc1_:Int = 0;
		while (_loc1_ < this._weapons.length) {
			cast(this._weapons[_loc1_], Weapon).visible = false;
			_loc1_++;
		}
	}

	// WildAnimal.as:249-252
	private function onWeaponRollOut(param1:MouseEvent):Void {
		this.isWeapon = false;
		this.clearNick(null);
	}

	// WildAnimal.as:254-256
	private function getnick():Void {
		CmdSetup.getInstance().getNick();
	}

	// WildAnimal.as:258-270（缩放档位逐字：id==4 → 0.65，其余 0.85）
	private function zoomTheAnimal():Void {
		if (this._isEntrance && !this._isHappyAnimals) {
			if (this._id == 4) {
				this._animalMC.scaleX = 0.65;
				this._animalMC.scaleY = 0.65;
			} else {
				this._animalMC.scaleX = 0.85;
				this._animalMC.scaleY = 0.85;
			}
		}
	}

	// WildAnimal.as:272-275
	public function clear():Void {
		this._dataShell.removeEventListener(DataShell.NICK_CHANGE, this.showNick);
	}

	// WildAnimal.as:277-307（hasOwnProperty(state) → As3.hasProp 原型链
	// 语义——素材符号帧脚本态方法/动态属性探测原文；else 分支重取素材按
	// 原位插回，getChildIndex 原文）
	public function setState(param1:String):Void {
		var _loc2_:Int = 0;
		this._state = param1;
		if (As3.hasProp(this._animalMC, param1)) {
			this._animalMC.gotoAndStop(this._state);
		} else if (this._loadEnd) {
			_loc2_ = 0;
			if (this._animalMC != null && this._animalMC.parent == this) {
				_loc2_ = this.getChildIndex(this._animalMC);
				removeChild(this._animalMC);
			}
			this._animalMC = cast(this._API.getMaterial("Wild_Animal_" + this._id), MovieClip);
			addChildAt(this._animalMC, _loc2_);
			this._animalMC.gotoAndStop(this._state);
			this.zoomTheAnimal();
		}
		if (this._state != "Stand") {
			this.hideWeapons();
		} else {
			this.showWeapons();
		}
	}

	// WildAnimal.as:309-312
	private function clearNick(param1:MouseEvent):Void {
		As3.clearTimeout(this._getNickTimer);
		this._API.hideTip();
	}

	// WildAnimal.as:314-346（powerTxt 时间轴具名子件 childOf → TextField
	// 通道；`.p.@by`/`.@blood` E4X 数值轴隐式窄化落 floatOf，帧号 int 化
	// 落 Std.int 截断——`100 * blood / blood上限` 原文除法后 int 赋型；
	// weapon 文本 JSON 四元组 → Rectangle 逐字）
	private function set_data(param1:Dynamic):Dynamic {
		this._data = param1;
		this._weapons = [];
		if (this._showWeapon) {
			if (this._powerBar == null) {
				this._powerBar = cast(this._API.getMaterial("WildPowerBar2"), MovieClip);
				addChild(this._powerBar);
			}
			var _loc2_:Xml = DataShell.getAnimalInfo(Std.string(Reflect.field(this._data, "type")));
			this._powerBar.x = 0;
			this._powerBar.y = attrFloat(childElem(_loc2_, "p"), "by");
			cast(As3.childOf(this._powerBar, "powerTxt"), TextField).text = Reflect.field(this._data, "blood") + "/" + attrStr(_loc2_, "blood");
			var _loc3_:Int = Std.int(100 * As3.floatOf(Reflect.field(this._data, "blood")) / attrFloat(_loc2_, "blood"));
			this._powerBar.gotoAndStop(_loc3_);
			var weaponNode:Xml = childElem(childElem(_loc2_, "p"), "weapon");
			var _loc4_:Array<Dynamic> = cast this._API.jsonDecode(weaponNode == null || weaponNode.firstChild() == null ? "" : weaponNode.firstChild().nodeValue);
			this._rect = new Rectangle(_loc4_[0], _loc4_[1], _loc4_[2], _loc4_[3]);
			if (As3.floatOf(Reflect.field(this._data, "status")) != 6) {
				this.addWeapon();
			} else {
				this.setState("Faint");
			}
		}
		return param1;
	}

	// E4X 手译小件（set_data/addWeaponOnMaterial 的属性轴/子元素轴——
	// 缺失落空串/NaN，E4X 空 XMLList 语义）
	private static function childElem(node:Xml, name:String):Xml {
		if (node == null) {
			return null;
		}
		for (e in node.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	private static function attrStr(node:Xml, name:String):String {
		if (node == null || node.get(name) == null) {
			return "";
		}
		return node.get(name);
	}

	// E4X `.@attr` 数值轴：AS3 把属性串隐式窄化进 Number——数字串直转
	// 即 floatOf。边界口径差（登记型偏差候选）：AS3 空 XMLList/空串
	// Number 化得 **0**，floatOf("") 是 NaN——实配 wild_v_37.xml 的
	// bx/by/blood 全配满（spec note 4 fixture 逐字拷贝可证），缺失形态
	// 不可达，不另造空串判支
	private static function attrFloat(node:Xml, name:String):Float {
		return As3.floatOf(attrStr(node, name));
	}

	// WildAnimal.as:348-356（attackInfo 是 Weapon 真字段——currentTarget
	// 是 Weapon 实例，cast 到真类型读写；`if(param1.currentTarget.
	// attackInfo)` 是 AS3 真值门不是 null 判——falsy 非 null（0/""）
	// 的攻击计数原版抑制提示，落 As3.truthy 保门极性）
	private function onWeaponRollOver(param1:MouseEvent):Void {
		if (As3.truthy(cast(param1.currentTarget, Weapon).attackInfo)) {
			this.isWeapon = true;
			this._API.showTip("MouseTip", cast(param1.currentTarget, Weapon).attackInfo + "造成的伤痕 ");
		}
	}

	// WildAnimal.as:358-398（isWeapon 早退原文；`issucc` 布尔直比是 JSON
	// true 字面量等价——字符串 "true" 在 AS3 也不 == true，逐字直比）
	private function onRollOver(param1:MouseEvent):Void {
		if (this.isWeapon) {
			return;
		}
		var animal:Dynamic = As3.childOf(this._animalMC, "animal");
		if (animal != null) {
			animal.gotoAndStop(2);
		}
		if (this._showWeapon) {
			this._nickInfo = this._dataShell.getNickData(Reflect.field(this._API.currentUser, "uId"), Reflect.field(this._data, "fid"));
			if (this._nickInfo != null) {
				this.showName(Reflect.field(this._nickInfo, "nick"));
			} else {
				As3.clearTimeout(this._getNickTimer);
				this._getNickTimer = As3.setTimeout(this.getnick, 300);
			}
		} else if (this._API.ISFARM == 1 || this._API.cursorName == "CursorArrow") {
			this._changeCursor = true;
			this._API.setCursor("Wild_Cursor", null, "CursorWild");
			if (this._flag == null) {
				this._flag = cast(this._API.getMaterial("FightFlag"), MovieClip);
			}
			addChild(this._flag);
			this._flag.mouseEnabled = false;
			this._flag.mouseChildren = false;
			ClipProps.set(this._flag, "enabled", false);
			var _loc2_:Xml = DataShell.getAnimalInfo(Std.string(Reflect.field(this._data, "type")));
			this._flag.x = attrFloat(childElem(_loc2_, "p"), "bx");
			this._flag.y = attrFloat(childElem(_loc2_, "p"), "by");
		}
		// filters 是 Array<BitmapFilter> 型——rollOverFilter 原文签名是
		// 无参化 Array（DataShell.as:47），Haxe 侧 cast 越界对齐（元素即
		// BitmapFilter 实例，运行时同物）
		this.filters = cast DataShell.rollOverFilter;
		param1.stopPropagation();
	}

	// WildAnimal.as:400-403
	public var showWeapon(get, never):Bool;

	private function get_showWeapon():Bool {
		return this._showWeapon;
	}

	// WildAnimal.as:405-408（事件原样转发——原文 dispatchEvent(param1) 逐字）
	private function onEnd(param1:Event):Void {
		dispatchEvent(param1);
	}

	// WildAnimal.as:410-418
	public function showBlood(param1:Bool):Void {
		if (this._powerBar != null) {
			this._powerBar.visible = param1;
		}
	}
}
