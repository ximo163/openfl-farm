package wild.com.shell.stage;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.text.TextField;
import shim.As3;
import shim.ClipProps;
import wild.com.shell.DataShell;
import wild.com.shell.command.CmdAPI;

/**
 * wild.com.Shell.stage.FarmStage —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * stage/FarmStage.as（200 行），规格 spec/modules/wild-shell-ui.json
 * 「农场景：放羊动物入口排布 + 冒泡旗标 + 数量/返回文本」。
 *
 * PORT-NOTE(素材子件通道)：mpFlag 的 `talkInfo`/`enabled` 是素材符号
 * WildMaoPaoFlag 的原版动态属性（素材库不入本端口即无人读的死写面）
 * ——ClipProps 侧表；`txt_mc.txt` 是 Wild_Animal_Num_txt 的时间轴具名
 * 子件链——As3.childOf 逐层取出再 cast TextField 写 text（CLAUDE.md
 * 三分流）。`_txtMc.x/y` 等是 openfl 真属性直写。
 * PORT-NOTE(E4X 数值轴)：`.p.@sb1` 等属性串赋进 Number 坐标是 AS3 隐式
 * 窄化（数字串直转），落 As3.floatOf——`_loc5_.p.@ss - 20` 的算术在原文
 * 即先数值化再减，同通道同效。边界口径差（登记型偏差候选）：空串/缺
 * 失属性 AS3 Number 化得 0、floatOf 是 NaN——实配 sb/sb1/ss/ss1/height
 * 全配满不可达。`.beast.info.@height` 无 [0] 的合流 XMLList 串值在实配
 * 是单一 info 的首位语义（id 序首行），首元素属性读同效；dy/dy1 的
 * JSON.decode 空串入参在原文即抛（沿用，不加防御）。
 */
@:native("wild.com.Shell.stage.FarmStage")
@:keep
class FarmStage extends Sprite {
	// FarmStage.as:16
	private static var _hasViewNum:Int;

	// FarmStage.as:18-30（字段声明面照录）
	private var _isHappyAnimals:Bool = false;
	private var _dataShell:DataShell;
	private var _txtMc:MovieClip;
	private var _pos:Array<Dynamic>;
	private var _animals:Array<Dynamic> = [];
	private var _mpFlag:MovieClip;
	private var _cmdAPI:CmdAPI;

	// FarmStage.as:32-48（ctor 原文全文——ISFARM 极性选 dy1/dy 站立位，
	// JSON.decode 直接调（com.adobe.serialization.json 移植件同名）
	public function new(param1:Bool = false) {
		this._isHappyAnimals = param1;
		super();
		this._dataShell = DataShell.getInstance();
		this._dataShell.addEventListener(DataShell.ANIMAL_CHANGE, this.onChange);
		this._cmdAPI = CmdAPI.getInstance();
		this._mpFlag = cast(this._cmdAPI.api.getMaterial("WildMaoPaoFlag"), MovieClip);
		if (CmdAPI.getInstance().api.ISFARM == 1) {
			this._pos = com.adobe.serialization.json.JSON.decode(beastAttr("dy1"));
		} else {
			this._pos = com.adobe.serialization.json.JSON.decode(beastAttr("dy"));
		}
	}

	// `InIData.beast[0].@attr` 手译：beast 首个子元素的属性（缺失落空串，
	// E4X 空 XMLList String 化）
	private static function beastAttr(name:String):String {
		if (DataShell.InIData == null) {
			return "";
		}
		for (beast in DataShell.InIData.elementsNamed("beast")) {
			var v:String = beast.get(name);
			return v == null ? "" : v;
		}
		return "";
	}

	// FarmStage.as:50-56
	private function hideFlag():Void {
		if (this._mpFlag != null && contains(this._mpFlag)) {
			removeChild(this._mpFlag);
		}
	}

	// FarmStage.as:58-61
	private function onAnimalClick(param1:MouseEvent):Void {
		this._cmdAPI.api.showWildStage();
	}

	// FarmStage.as:63-88（_hasViewNum 静态门 + "num"/"back" 两符号分支
	// 原文逐字；localToGlobal +10/-5 偏移照抄）
	public function showText(param1:Sprite, param2:String, param3:Int = 0):Void {
		if (_hasViewNum == param3 && param2 == "num") {
			return;
		}
		_hasViewNum = param3;
		if (this._txtMc != null) {
			stage.removeChild(this._txtMc);
			this._txtMc = null;
		}
		if (param2 == "num") {
			this._txtMc = cast(this._cmdAPI.api.getMaterial("Wild_Animal_Num_txt"), MovieClip);
			var txtMc:Dynamic = As3.childOf(this._txtMc, "txt_mc");
			cast(As3.childOf(txtMc, "txt"), TextField).text = Std.string(param3);
		} else if (param2 == "back") {
			this._txtMc = cast(this._cmdAPI.api.getMaterial("Wild_Animal_Back_txt"), MovieClip);
		}
		stage.addChild(this._txtMc);
		var _loc4_:Point = param1.localToGlobal(new Point(stage.x, stage.y));
		this._txtMc.x = _loc4_.x + 10;
		this._txtMc.y = _loc4_.y - 5;
	}

	// FarmStage.as:90-105
	public function clear():Void {
		var _loc1_:Int = 0;
		while (_loc1_ < this._animals.length) {
			removeChild(this._animals[_loc1_]);
			cast(this._animals[_loc1_], WildAnimal).clear();
			this._animals[_loc1_].removeEventListener(MouseEvent.CLICK, this.onAnimalClick);
			_loc1_++;
		}
		this._animals = [];
		if (this._mpFlag != null && contains(this._mpFlag)) {
			removeChild(this._mpFlag);
		}
	}

	// `.p.@attr` 手译：info 元素首个 p 子元素的属性（E4X `.p.@x` 无 [0]
	// 合流——实配 p 唯一）
	private static function pAttr(info:Xml, name:String):String {
		if (info == null) {
			return "";
		}
		for (p in info.elementsNamed("p")) {
			var v:String = p.get(name);
			return v == null ? "" : v;
		}
		return "";
	}

	// E4X `.beast.info.@height` 合流 XMLList 首个属性（实配 id 序首行，
	// 类头）
	private static function beastInfoHeight():String {
		if (DataShell.InIData == null) {
			return "";
		}
		for (beast in DataShell.InIData.elementsNamed("beast")) {
			for (info in beast.elementsNamed("info")) {
				var v:String = info.get("height");
				return v == null ? "" : v;
			}
			return "";
		}
		return "";
	}

	// FarmStage.as:107-187（排布三档宽度门/ISFARM 极性/+35/+240/+250 偏移
	// 与 mpFlag 定位/3 秒隐旗逐字照抄——画面保真硬需求）
	private function onChange(param1:Event):Void {
		this.clear();
		var _loc2_:Array<Dynamic> = this._dataShell.animals;
		var _loc3_:Int = 0;
		while (_loc3_ < _loc2_.length) {
			var _loc4_:WildAnimal = new WildAnimal(Reflect.field(_loc2_[_loc3_], "type"), false, true, this._cmdAPI.api.ISFARM == 0);
			_loc4_.addEventListener(MouseEvent.CLICK, this.onAnimalClick);
			_loc4_.setState("Stand");
			_loc4_.data = _loc2_[_loc3_];
			var _loc5_:Xml = DataShell.getAnimalInfo(Std.string(Reflect.field(_loc2_[_loc3_], "type")));
			if (stage.stageWidth > 900) {
				if (CmdAPI.getInstance().api.ISFARM == 1) {
					_loc4_.x = As3.floatOf(pAttr(_loc5_, "sb1"));
				} else {
					_loc4_.x = As3.floatOf(pAttr(_loc5_, "sb"));
				}
			} else if (stage.stageWidth > 800) {
				if (CmdAPI.getInstance().api.ISFARM == 1) {
					_loc4_.x = As3.floatOf(pAttr(_loc5_, "ss1")) - 20;
				} else {
					_loc4_.x = As3.floatOf(pAttr(_loc5_, "ss")) - 20;
				}
			} else if (CmdAPI.getInstance().api.ISFARM == 1) {
				_loc4_.x = As3.floatOf(pAttr(_loc5_, "ss1"));
			} else {
				_loc4_.x = As3.floatOf(pAttr(_loc5_, "ss")) - 20;
			}
			if (this._isHappyAnimals) {
				_loc4_.y = this._pos[_loc3_];
			} else {
				_loc4_.x += 35;
				if (_loc4_.id == 4) {
					_loc4_.y = this._pos[_loc3_] + 240;
				} else {
					_loc4_.y = this._pos[_loc3_] + 250;
				}
			}
			this._animals.push(_loc4_);
			addChild(_loc4_);
			_loc3_++;
		}
		if (this._animals.length > 0) {
			var _loc6_:Int = 0;
			this._mpFlag.x = cast(this._animals[_loc6_], WildAnimal).x;
			var firstAnimal:WildAnimal = cast this._animals[_loc6_];
			this._mpFlag.y = firstAnimal.y - (firstAnimal.height == 0 ? As3.floatOf(beastInfoHeight()) : firstAnimal.height) + 50;
			ClipProps.set(this._mpFlag, "talkInfo", "点我进入pk场");
			this._mpFlag.mouseEnabled = false;
			this._mpFlag.mouseChildren = false;
			ClipProps.set(this._mpFlag, "enabled", false);
			this._mpFlag.gotoAndPlay(2);
			addChild(this._mpFlag);
			As3.setTimeout(this.hideFlag, 3000);
		}
	}

	// FarmStage.as:189-196
	public function removeText():Void {
		if (this._txtMc != null) {
			stage.removeChild(this._txtMc);
			this._txtMc = null;
		}
	}
}
