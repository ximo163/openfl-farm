package wild.com.scene;

import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;

/**
 * wild.com.Scene.DataScene —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Scene/
 * DataScene.as（205 行），规格 spec/modules/wild-shell-ui.json「野外场景
 * 数据单例（攻击类型/武器/掉落/奖励事件总线）」。
 *
 * set addDrops/set drops 的 `if(param1)` 数组真值门：AS3 数组真值即非
 * null（空数组也 truthy），Haxe 直接写 `param1 != null` 语义逐字等价。
 * 其余存取器是「存值 + dispatchEvent」的直译。
 */
@:native("wild.com.Scene.DataScene")
@:keep
class DataScene extends EventDispatcher {
	// DataScene.as:10（XML → Xml，E4X 消费手译，DataShell 同款）
	public static var InIData:Xml;

	// DataScene.as:12
	private static var _instance:DataScene;

	// DataScene.as:14-19
	public static final ATTACK_TYPE:Dynamic = {
		"Fight": 1,
		"Dog": 2,
		"Hunter": 4,
		"Gun": 8
	};

	// DataScene.as:21-43
	public static final ANIMAL_CHANGE:String = "manimal_change";
	public static final ATTACK_ACTION:String = "attack_action";
	public static final WEAPONS_CHANGE:String = "get_weapons";
	public static final WEAPONS_LOADING:String = "weapons_loading";
	public static final WEAPONS_ERROR:String = "weapons_errror";
	public static final REWARD_CHANGE:String = "reward_change";
	public static final CRYSTAL_CHANGE:String = "crystal_change";
	public static final CRYSTAL_LOADING:String = "crystal_loading";
	public static final CRYSTAL_ERROR:String = "crystal_errror";
	public static final ATTACK_DROPS_CHANGE:String = "attack_drops_change";
	public static final ATTACK_DROPS_ADD:String = "attack_drops_add";
	public static final PICK_RETURN:String = "pick_return";

	// DataScene.as:45-49
	public static var RewardList:Array<Dynamic> = [];
	public static var attackReturnList:Array<Dynamic> = [];
	public static var loadingMaterial:Bool = true;

	// DataScene.as:51
	public var attackWeapon:Int = 0;

	// DataScene.as:53-71（字段声明面照录）
	private var _weaponsLoading:Bool;
	private var _weapons:Array<Dynamic>;
	private var _attacType:String;
	private var _farmAnimals:Array<Dynamic> = [];
	private var _hasReward:Bool = false;
	private var _attackFail:Bool = false;
	private var _weaponsErr:String;
	private var _addDrops:Array<Dynamic>;
	private var _drops:Array<Dynamic> = [];
	private var _pickReturnIndex:Int;

	// DataScene.as:73-76（ctor 原文全文）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// DataScene.as:78-85（getInstance 单例通道，原文全文）
	public static function getInstance():DataScene {
		if (_instance == null) {
			_instance = new DataScene();
		}
		return _instance;
	}

	// DataScene.as:87-93
	public var pickReturnIndex(get, set):Int;

	private function set_pickReturnIndex(param1:Int):Int {
		this._pickReturnIndex = param1;
		dispatchEvent(new Event(DataScene.PICK_RETURN));
		return param1;
	}

	private function get_pickReturnIndex():Int {
		return this._pickReturnIndex;
	}

	// DataScene.as:95-98
	public var addDrops(get, set):Array<Dynamic>;

	private function get_addDrops():Array<Dynamic> {
		return this._addDrops;
	}

	// DataScene.as:114-122（`if(param1)` 数组真值即非 null——空数组也进
	// 门，真值语义与 AS3 逐字等价）
	private function set_addDrops(param1:Array<Dynamic>):Array<Dynamic> {
		if (param1 != null) {
			this._drops = this._drops.concat(param1);
			this._addDrops = param1;
			dispatchEvent(new Event(DataScene.ATTACK_DROPS_ADD));
		}
		return param1;
	}

	// DataScene.as:100-102
	public var attackFail(get, set):Bool;

	private function get_attackFail():Bool {
		return this._attackFail;
	}

	// DataScene.as:109-112
	private function set_attackFail(param1:Bool):Bool {
		this._attackFail = param1;
		return param1;
	}

	// DataScene.as:104-107
	public var weaponsLoading(get, set):Bool;

	private function set_weaponsLoading(param1:Bool):Bool {
		this._weaponsLoading = param1;
		dispatchEvent(new Event(DataScene.WEAPONS_LOADING));
		return param1;
	}

	private function get_weaponsLoading():Bool {
		return this._weaponsLoading;
	}

	// DataScene.as:124-126
	public var weaponsErr(get, set):String;

	private function get_weaponsErr():String {
		return this._weaponsErr;
	}

	// DataScene.as:140-144
	private function set_weaponsErr(param1:String):String {
		this._weaponsErr = param1;
		dispatchEvent(new Event(DataScene.WEAPONS_ERROR));
		return param1;
	}

	// DataScene.as:132-135
	public var hasReward(get, set):Bool;

	private function set_hasReward(param1:Bool):Bool {
		this._hasReward = param1;
		dispatchEvent(new Event(DataScene.REWARD_CHANGE));
		return param1;
	}

	private function get_hasReward():Bool {
		return this._hasReward;
	}

	// DataScene.as:128-130
	public var weapons(get, set):Array<Dynamic>;

	private function get_weapons():Array<Dynamic> {
		return this._weapons;
	}

	// DataScene.as:187-191
	private function set_weapons(param1:Array<Dynamic>):Array<Dynamic> {
		this._weapons = param1;
		dispatchEvent(new Event(DataScene.WEAPONS_CHANGE));
		return param1;
	}

	// DataScene.as:146-153（数组真值门同 set addDrops）
	public var drops(get, set):Array<Dynamic>;

	private function set_drops(param1:Array<Dynamic>):Array<Dynamic> {
		if (param1 != null) {
			this._drops = param1;
			dispatchEvent(new Event(DataScene.ATTACK_DROPS_CHANGE));
		}
		return param1;
	}

	private function get_drops():Array<Dynamic> {
		return this._drops;
	}

	// DataScene.as:170-173 / :175-177
	public var attackType(get, set):String;

	private function set_attackType(param1:String):String {
		this._attacType = param1;
		dispatchEvent(new Event(DataScene.ATTACK_ACTION));
		return param1;
	}

	private function get_attackType():String {
		return this._attacType;
	}

	// DataScene.as:179-181 / :188-190
	public var animals(get, set):Array<Dynamic>;

	private function set_animals(param1:Array<Dynamic>):Array<Dynamic> {
		this._farmAnimals = param1;
		dispatchEvent(new Event(DataScene.ANIMAL_CHANGE));
		return param1;
	}

	private function get_animals():Array<Dynamic> {
		return this._farmAnimals;
	}
}
