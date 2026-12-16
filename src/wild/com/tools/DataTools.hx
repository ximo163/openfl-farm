package wild.com.tools;

import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import wild.com.shell.DataShell;
import wild.com.shell.command.CmdAPI;

/**
 * wild.com.Tools.DataTools —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Tools/
 * DataTools.as（158 行），规格 spec/modules/wild-shell-ui.json「工具数据
 * 单例（放养槽/士气经验/可放生数事件总线）」。
 *
 * PORT-NOTE(命名)：`wild.com.Tools` 的 Tools 段首字母大写，Haxe 包段不
 * 可大写开头（monthend 先例），落 `wild.com.tools`；@:native 把反射名
 * 钉回原文串。
 *
 * PORT-NOTE(Number↔int)：`private var _maxslotid:Number` 原文是浮点槽，
 * 但 set/get maxslotid 都是 int 签名（DataTools.as:41/:66-70/:152-155）——
 * Haxe 严格类型下在 setter/getter 边界 Std.int 截断一次（原文 Number→int
 * 是 AS3 隐式窄化，语义即截断）；canReleaseNum/moralexp 原文即 int 槽
 * 无此问题。
 */
@:native("wild.com.Tools.DataTools")
@:keep
class DataTools extends EventDispatcher {
	// DataTools.as:12
	private static var instance:DataTools;

	// DataTools.as:14（XML → Xml，E4X 消费手译，DataShell 同款）
	public static var InIData:Xml;

	// DataTools.as:16-28
	public static final SLOTID:String = "maxslotid";
	public static final SLOT_ERROR:String = "slot_error";
	public static final SLOTING:String = "sloting";
	public static final GET_SLOT:String = "get_slot";
	public static final GET_MORALEXP:String = "get_moralexp";
	public static final STATUS:Array<Dynamic> = ["无动物", "可放养", "放养中", "已返回", "休息中", "可捐赠", "昏迷"];
	public static final GET_WILDANIMALS:String = "get_wildanimals";

	// DataTools.as:30-34
	public static var MaxSlot:Int = 3;
	public static var RewardList:Array<Dynamic> = [];
	public static var SelectedSlot:Int = 0;

	// DataTools.as:36-50（字段声明面照录）
	private var _slotIng:Bool;
	private var _wildAnimals:Array<Dynamic>;
	private var _maxslotid:Float = 0;
	private var _moralexp:Int;
	private var _hasReward:String;
	private var _slotError:String;
	private var _canReleaseNum:Int;
	private var _beastSlot:Array<Dynamic>;

	// DataTools.as:52-55（ctor 原文全文）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// DataTools.as:57-64
	public static function getInstance():DataTools {
		if (instance == null) {
			instance = new DataTools();
		}
		return instance;
	}

	// DataTools.as:66-70（Number 槽 ← int 签名：隐式窄化原文，Haxe 截断
	// 见类头 PORT-NOTE）
	public var maxslotid(get, set):Int;

	private function set_maxslotid(param1:Int):Int {
		this._maxslotid = param1;
		dispatchEvent(new Event(DataTools.SLOTID));
		return param1;
	}

	// DataTools.as:152-155
	private function get_maxslotid():Int {
		return Std.int(this._maxslotid);
	}

	// DataTools.as:72-74 / :82-86
	public var slotIng(get, set):Bool;

	private function get_slotIng():Bool {
		return this._slotIng;
	}

	private function set_slotIng(param1:Bool):Bool {
		this._slotIng = param1;
		dispatchEvent(new Event(DataTools.SLOTING));
		return param1;
	}

	// DataTools.as:76-78 / :117-120
	public var slotErr(get, set):String;

	private function get_slotErr():String {
		return this._slotError;
	}

	private function set_slotErr(param1:String):String {
		this._slotError = param1;
		dispatchEvent(new Event(DataTools.SLOT_ERROR));
		return param1;
	}

	// DataTools.as:88-94
	public var moralexp(get, set):Int;

	private function get_moralexp():Int {
		return this._moralexp;
	}

	private function set_moralexp(param1:Int):Int {
		this._moralexp = param1;
		dispatchEvent(new Event(DataTools.GET_MORALEXP));
		return param1;
	}

	// DataTools.as:96-98 / :146-150
	public var beastSlot(get, set):Array<Dynamic>;

	private function get_beastSlot():Array<Dynamic> {
		return this._beastSlot;
	}

	private function set_beastSlot(param1:Array<Dynamic>):Array<Dynamic> {
		this._beastSlot = param1;
		dispatchEvent(new Event(DataTools.GET_SLOT));
		return param1;
	}

	// DataTools.as:100-102 / :122-125
	public var wildAnimals(get, set):Array<Dynamic>;

	private function get_wildAnimals():Array<Dynamic> {
		return this._wildAnimals;
	}

	private function set_wildAnimals(param1:Array<Dynamic>):Array<Dynamic> {
		this._wildAnimals = param1;
		dispatchEvent(new Event(DataTools.GET_WILDANIMALS));
		return param1;
	}

	// DataTools.as:110-115（跨类常量原文：派的是 DataShell.REWARD_CHANGE
	// ——DataShell.as:28 同值 "reward_change"，原文 quirk 照录）
	public var hasReward(get, set):String;

	private function set_hasReward(param1:String):String {
		this._hasReward = param1;
		dispatchEvent(new Event(DataShell.REWARD_CHANGE));
		return param1;
	}

	// DataTools.as:135-137
	private function get_hasReward():String {
		return this._hasReward;
	}

	// DataTools.as:127-133（CmdAPI 事件桥原文：派发目标是
	// CmdAPI.getInstance() 自身，不是 .api——原文 quirk 照录）
	public var canReleaseNum(get, set):Int;

	private function set_canReleaseNum(param1:Int):Int {
		this._canReleaseNum = param1;
		var _loc2_:EvtAPI = new EvtAPI("canReleaseNum");
		_loc2_.data = {value: param1};
		CmdAPI.getInstance().dispatchEvent(_loc2_);
		return param1;
	}

	// DataTools.as:139-141
	private function get_canReleaseNum():Int {
		return this._canReleaseNum;
	}
}
