package mc.view.farm;

import com.minutes.ui.collections.SimpleCollection;
import common.MaterialLib;
import mc.api.BeastAPI;
import mc.control.Command;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.OpenControl;
import mc.view.common.Tool_Wild;
import mc.view.farm.land.FarmOperateFloating;
import mc.view.farm.toolBar.ToolBase;
import mc.view.farm.toolBar.Tool_Arrow;
import mc.view.farm.toolBar.Tool_ClearBB;
import mc.view.farm.toolBar.Tool_Flapper;
import mc.view.farm.toolBar.Tool_Fly;
import mc.view.farm.toolBar.Tool_Pack;
import mc.view.farm.toolBar.Tool_ShengChan;
import mc.view.farm.toolBar.Tool_ShouHuoAll;
import mc.view.farm.toolBar.Tool_Theft;
import mc.view.farm.toolBar.Tool_Tools;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import shim.As3;

/**
 * mc.view.farm.ToolBar —— ToolBar.as 逐句对应（issue #92 implement 充真身）。
 * 主工具条：toolClick 的光标路由（箭头/生产/偷取/背包/放蚊/拍蚊/清便/
 * 更多/一键收/野兽槽）、showMe 显隐、setPosition 步进布局、
 * changeBarVisible/onHostChange 的开放闸、farmOperate 操作反馈浮动条。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/ToolBar.as。
 *
 * PORT-NOTE(全限定 Float)：`mc.view.main.floating.Float` 与 Haxe 内建
 * Float 类型同名——不 import，用点全限定调用（AnimalManager.hx:463 同款
 * 先例）。
 * PORT-NOTE(EvtAPI 顶层包)：EvtAPI 是根包类，原文与 Haxe 都不需 import，
 * 裸名直引。
 * PORT-NOTE(void 返回赋值，:312)：原文 `_loc5_ = this.aTool_Wild.
 * forbidden(true, ...) as MovieClip`——forbidden 返回 void，AVM2 下栈值
 * undefined 恒落空（分支再喂回 forbidden 时经 ToolBase 的 !_forbiddenMc
 * 闸也丢不进——_forbiddenMc 首轮已占）——Haxe 不允许 void 赋值：调用副作
 * 用保留、_loc5_ 照原文落空为 null。
 * PORT-NOTE(host 动态读)：host["yellowstatus"]/["yellowlevel"]/["flv"]
 * 字符串键动态读走 Reflect.field（LevelUpModel.hx 同款先例）；比较照原
 * 文直比。
 * PORT-NOTE(farmOperate 空指针，:243-250)：switch 只有 "package" 一个
 * case——其它 toolName 下 _loc4_ 保持 null，`localToGlobal` 空引用 AVM2
 * 抛 #1009——原文行为如此，照译不防。
 */
@:keep
class ToolBar extends SimpleCollection {
	// ToolBar.as:36-64
	private var farmData:FarmData;
	private var aTool_Flapper:Tool_Flapper;
	private var aTool_Arrow:Tool_Arrow;
	private var lib:MaterialLib;
	private var aTool_Theft:Tool_Theft;
	private var aTool_ClearBB:Tool_ClearBB;
	private var _showMe:Bool = true;
	private var aTool_ShengChan:Tool_ShengChan;
	private var aTool_Wild:Tool_Wild;
	private var aTool_Pack:Tool_Pack;
	private var aTool_ShouHuoAll:Tool_ShouHuoAll;
	private var maindata:MainData;
	private var aTool_Tools:Tool_Tools;
	private var aTool_Fly:Tool_Fly;
	private var wildOpen:Bool = false;

	// ToolBar.as:66-81（ctor——ToolBarBg 素材 + 十件装配 + 监听器挂链）
	public function new() {
		super();
		this.lib = MaterialLib.getInstance();
		bg = cast this.lib.getMaterial("ToolBarBg");
		bg.height = 50;
		this.addTool();
		this.setPosition();
		this.showMe = true;
		addEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage, false, 0, true);
		this.farmData = MData.getInstance().farmData;
		this.farmData.addEventListener(FarmData.FARM_OPERATE, this.farmOperate, false, 0, true);
		this.maindata = MData.getInstance().mainData;
		this.maindata.addEventListener(MainData.HOST_CHANGE, this.onHostChange);
		BeastAPI.getInstance().addEventListener(EvtAPI.REWARD_CHANGE, this.onRewardChange);
	}

	// ToolBar.as:83-161（toolClick——currentTarget 逐件身份比较的光标路
	// 由；ShengChan/Theft/Fly/Flapper 往返开关；Wild 先过 checkWildOpen
	// 闸——false 在尾段前 return；尾段恒写 autoCursor=false +
	// stopPropagation）
	private function toolClick(param1:MouseEvent):Void {
		if (param1.currentTarget == this.aTool_Arrow) {
			Cursor.setCursor("CursorArrow");
		} else if (param1.currentTarget == this.aTool_ShengChan) {
			if (Cursor.name != "Cursor_ShengChan") {
				Cursor.setCursor("Cursor_ShengChan");
			} else {
				Cursor.setCursor("CursorArrow");
			}
		} else if (param1.currentTarget == this.aTool_Theft) {
			if (Cursor.name != "Cursor_Theft") {
				Cursor.setCursor("Cursor_Theft");
			} else {
				Cursor.setCursor("CursorArrow");
			}
		} else if (param1.currentTarget == this.aTool_Pack) {
			Cursor.setCursor("CursorArrow");
			dispatchEvent(new Event("packClick"));
		} else if (param1.currentTarget == this.aTool_Fly) {
			if (Cursor.name != "Cursor_Fly") {
				Cursor.setCursor("Cursor_Fly");
			} else {
				Cursor.setCursor("CursorArrow");
			}
		} else if (param1.currentTarget == this.aTool_Flapper) {
			if (Cursor.name != "Cursor_Flapper") {
				Cursor.setCursor("Cursor_Flapper");
			} else {
				Cursor.setCursor("CursorArrow");
			}
		} else if (param1.currentTarget == this.aTool_ClearBB) {
			Cursor.setCursor("Cursor_ClearBB");
		} else if (param1.currentTarget == this.aTool_Tools) {
			dispatchEvent(new Event("toolsClick"));
		} else if (param1.currentTarget == this.aTool_ShouHuoAll) {
			Cursor.setCursor("Cursor_ShouHuoAll");
		} else if (param1.currentTarget == this.aTool_Wild) {
			if (this.checkWildOpen() == false) {
				return;
			}
			Cursor.setCursor("CursorArrow");
			dispatchEvent(new Event("beast"));
		}
		MainData.autoCursor = false;
		param1.stopPropagation();
	}

	// ToolBar.as:163-166
	private function toolRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// ToolBar.as:168-185（checkWildOpen——wildOpen 位真直返；否则按
	// expLv!=9999 分流两种拦截文案，恒返 false）
	private function checkWildOpen():Bool {
		var _loc1_:Int = As3.intOf(OpenControl.getOpenExpLv("wild"));
		var _loc2_:Int = As3.intOf(OpenControl.getOpenYellowLv("wild"));
		if (this.wildOpen) {
			return true;
		}
		if (_loc1_ != 9999) {
			Command.getInstance().mainCommand.alertWindow("error", "野生动物目前仅供农场" + _loc1_ + "级及以上用户优先体验");
		} else {
			Command.getInstance().mainCommand.alertWindow("error", "放养野生动物功能正处于内测阶段，暂供VIP" + _loc2_ + "级及以上用户优先体验，后续逐步开放，敬请期待！<a href='event:wildInfo'>点击查看详情 >></a>");
		}
		return false;
	}

	// ToolBar.as:187-190
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
	}

	// ToolBar.as:192-195
	private function toolRollOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip", cast(param1.currentTarget, ToolBase).tipText);
	}

	// ToolBar.as:197-204（showMe setter——Fly/Theft 反相、ShengChan 同相 +
	// setPosition）
	public var showMe(get, set):Bool;

	private function set_showMe(param1:Bool):Bool {
		this._showMe = param1;
		this.aTool_Fly.visible = !param1;
		this.aTool_ShengChan.visible = param1;
		this.aTool_Theft.visible = !param1;
		this.setPosition();
		return param1;
	}

	// ToolBar.as:206-230（setPosition——十件固定序、visible 件 15 起 52
	// 步进、y=5、width=+12；在台按台宽居中）
	private function setPosition():Void {
		var _loc6_:DisplayObject = null;
		var _loc1_:Int = 15;
		var _loc2_:Int = 52;
		var _loc3_:Int = 5;
		var _loc4_:Array<Dynamic> = [
			this.aTool_Arrow, this.aTool_Pack, this.aTool_Fly, this.aTool_Flapper, this.aTool_ClearBB, this.aTool_Tools, this.aTool_Wild,
			this.aTool_ShengChan, this.aTool_Theft, this.aTool_ShouHuoAll
		];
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
		if (stage != null) {
			x = Math.floor((stage.stageWidth - width) / 2);
		}
	}

	// ToolBar.as:232-252（farmOperate——type=="toolBar" 才动：开 3000ms
	// 浮动条贴 toolName 对应件；switch 仅 "package" 一个 case）
	private function farmOperate(param1:Event = null):Void {
		var _loc3_:FarmOperateFloating = null;
		var _loc4_:DisplayObject = null;
		var _loc5_:String = null;
		var _loc2_:String = Reflect.field(this.farmData.farmOperate, "type");
		if (_loc2_ == "toolBar") {
			_loc3_ = new FarmOperateFloating(3000);
			_loc3_.text = Reflect.field(this.farmData.farmOperate, "text");
			_loc5_ = Reflect.field(this.farmData.farmOperate, "toolName");
			switch (_loc5_) {
				case "package":
					_loc4_ = this.aTool_Pack;
			}
			_loc3_.x = _loc4_.localToGlobal(new Point(0, 0)).x + _loc4_.width / 2;
			_loc3_.y = _loc4_.localToGlobal(new Point(0, 0)).y + 30;
			mc.view.main.floating.Float.open(_loc3_);
		}
	}

	// ToolBar.as:254-257
	private function hideFn():Void {
		dispatchEvent(new Event("hidebeast"));
	}

	// ToolBar.as:259-262
	private function get_showMe():Bool {
		return this._showMe;
	}

	// ToolBar.as:264-289（changeBarVisible——me 双面 tip 文案 +
	// harvestall 开放闸）
	public function changeBarVisible():Void {
		if (this.maindata.me) {
			this.aTool_ShouHuoAll.tipText = "一键收获";
			this.aTool_Pack.tipText = "我的物品包";
		} else {
			this.aTool_ShouHuoAll.tipText = "一键收取";
			this.aTool_Pack.tipText = "可对好友牧场使用的物品";
		}
		if (OpenControl.open("harvestall")) {
			this.aTool_ShouHuoAll.visible = true;
		} else if (Reflect.field(this.maindata.host, "yellowstatus") >= 1 && Reflect.field(this.maindata.host, "yellowlevel") >= OpenControl.getOpenYellowLv("harvestall")) {
			this.aTool_ShouHuoAll.visible = true;
		} else {
			this.aTool_ShouHuoAll.visible = false;
		}
		this.setPosition();
	}

	// ToolBar.as:291-329（onHostChange——wild 开放三路判 + Icon_No 禁标
	// 换装 + tip 文案分流）
	private function onHostChange(param1:Event):Void {
		var _loc2_:Bool = Reflect.field(this.maindata.host, "yellowstatus") >= 1 ? true : false;
		var _loc3_:Int = As3.intOf(OpenControl.getOpenExpLv("wild"));
		var _loc4_:Int = As3.intOf(OpenControl.getOpenYellowLv("wild"));
		if (OpenControl.open("wild")) {
			this.wildOpen = true;
		} else if (_loc2_ && Reflect.field(this.maindata.host, "yellowlevel") >= _loc4_) {
			this.wildOpen = true;
		} else if (Reflect.field(this.maindata.host, "flv") >= _loc3_) {
			this.wildOpen = true;
		} else {
			this.wildOpen = false;
		}
		var _loc5_:MovieClip = null;
		this.aTool_Wild.forbidden(true, cast MaterialLib.getInstance().getMaterial("Icon_No"));
		if (this.wildOpen) {
			this.aTool_Wild.forbidden(false);
			this.aTool_Wild.tipText = "领养、放养野生动物";
		} else if (_loc3_ != 9999) {
			this.aTool_Wild.forbidden(true, _loc5_);
			this.aTool_Wild.tipText = "野生动物目前仅供农场" + _loc3_ + "级及以上用户优先体验";
		} else {
			this.aTool_Wild.forbidden(true, _loc5_);
			this.aTool_Wild.tipText = "野生动物正在内测，暂供VIP" + OpenControl.getOpenYellowLv("wild") + "级及以上用户优先体验";
		}
		this.setPosition();
	}

	// ToolBar.as:331-393（addTool——十件装配 + tip 文案 + 监听挂链）
	private function addTool():Void {
		this.aTool_Arrow = new Tool_Arrow();
		this.aTool_Arrow.tipText = "可拖动屏幕";
		this.aTool_Arrow.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Arrow.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Arrow.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Arrow);
		this.aTool_Pack = new Tool_Pack();
		this.aTool_Pack.tipText = "我的物品包";
		this.aTool_Pack.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Pack.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Pack.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Pack);
		this.aTool_ShengChan = new Tool_ShengChan();
		this.aTool_ShengChan.tipText = "1抓去生产 2收获农副产品 3收获动物";
		this.aTool_ShengChan.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_ShengChan.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_ShengChan.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_ShengChan);
		this.aTool_Theft = new Tool_Theft();
		this.aTool_Theft.tipText = "1帮好友抓去生产 2收取好友农副产品";
		this.aTool_Theft.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Theft.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Theft.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Theft);
		this.aTool_Fly = new Tool_Fly();
		this.aTool_Fly.tipText = "放蚊子";
		this.aTool_Fly.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Fly.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Fly.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Fly);
		this.aTool_Flapper = new Tool_Flapper();
		this.aTool_Flapper.tipText = "拍蚊子";
		this.aTool_Flapper.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Flapper.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Flapper.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Flapper);
		this.aTool_ShouHuoAll = new Tool_ShouHuoAll();
		this.aTool_ShouHuoAll.tipText = "一键收获";
		this.aTool_ShouHuoAll.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_ShouHuoAll.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_ShouHuoAll.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_ShouHuoAll);
		this.aTool_ClearBB = new Tool_ClearBB();
		this.aTool_ClearBB.tipText = "1清理动物的便便 2赶走动物";
		this.aTool_ClearBB.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_ClearBB.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_ClearBB.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_ClearBB);
		this.aTool_Tools = new Tool_Tools();
		this.aTool_Tools.tipText = "更多好玩";
		this.aTool_Tools.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Tools.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Tools.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Tools);
		this.aTool_Wild = new Tool_Wild();
		this.aTool_Wild.tipText = "领养、放养野生动物";
		this.aTool_Wild.addEventListener(MouseEvent.CLICK, this.toolClick);
		this.aTool_Wild.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.aTool_Wild.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.aTool_Wild);
	}

	// ToolBar.as:395-398
	private function onRewardChange(param1:EvtAPI):Void {
		this.aTool_Wild.actived = cast(param1.data, String);
	}
}
