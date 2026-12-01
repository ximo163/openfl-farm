package mc.view.newicontip;

import common.MaterialLib;
import mc.view.ViewEvent;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.utils.Dictionary;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.NewIconTip.NewIconTipLayer —— NewIconTipLayer.as 逐句对应
 * （issue #93）。新功能提示显示层：监听 NewIconTipModel 的 "NewIconTip"
 * 事件，按 tipType 取内嵌 NewActivityTip 类或 "newIconTip" 素材，写
 * tipMc.tip 文本链、按 newPoint 落位，registTip 用 Dictionary 挂 Timer
 * 回收（带跟随目标 Timer(1000,6) 走 __tick 重定位，否则 Timer(5000,1)；
 * __removeTip 回帧 1、摘除、置 null 再 delete——两行冗余是原文形态）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipLayer.as。
 * PORT-NOTE(命名)：原包 `mc.view.NewIconTip` 含大写开头包段，Haxe 把大写开头
 * 的 dot-path 段解析成模块名——任一引用形态全编译红（lessons #9
 * 「大写开头的包段」条、windowControl 同例）。包段整段小写，类名/
 * 文件名不动。
 * PORT-NOTE（tipMc.tip 链）：`_loc3_.tipMc.tip.text` 两级下钻——素材
 * MovieClip 是时间轴具名子件、NewActivityTip 内嵌类是 flex 绑定的类
 * 字段，两种形态同链消费 → As3.childOf（先类字段后具名子件，两态通吃）
 * 后 cast TextField 写真属性（CLAUDE.md 禁裸写分流：具名子件支）。
 * PORT-NOTE（Dictionary）：flash.utils.Dictionary → openfl.utils.
 * Dictionary（DecorateModel 同款先例）；`delete dict[k]` → remove(k)，
 * 前置的 `dict[k] = null` 冗余写照抄。
 */
@:keep
class NewIconTipLayer extends Sprite {
	// NewIconTipLayer.as:42（static const NewActivityTip:Class）
	public static final NewActivityTip:Class<Dynamic> = NewIconTipLayer_NewActivityTip;

	// NewIconTipLayer.as:44/46
	public static final OLD_ACTIVITY_TIP:String = "oldActivityTip";
	public static final NEW_ACTIVITY_TIP:String = "newActivityTip";

	// NewIconTipLayer.as:48
	private var tipDic:Dictionary<Dynamic, Dynamic>;

	// NewIconTipLayer.as:50-54
	public function new() {
		super();
		NewIconTipModel.gi().addEventListener("NewIconTip", this.newIconTip);
	}

	// NewIconTipLayer.as:56-76（tipType 分流：`new NewActivityTip()` 的
	// 类引用实例化 → Type.createInstance；newPoint 真值门内落位+挂树，
	// 门外不挂（靠 __tick 的 parent 判定补挂））
	public function newIconTip(param1:ViewEvent):Void {
		var _loc3_:MovieClip = null;
		var _loc2_:Dynamic = param1.data;
		if (As3.eqString(Reflect.field(_loc2_, "tipType"), NEW_ACTIVITY_TIP)) {
			_loc3_ = cast Type.createInstance(NewActivityTip, []);
		} else {
			_loc3_ = cast MaterialLib.getInstance().getMaterial("newIconTip");
		}
		cast(As3.childOf(As3.childOf(_loc3_, "tipMc"), "tip"), TextField).text = Reflect.field(_loc2_, "tipTxt");
		var newPoint:Dynamic = Reflect.field(_loc2_, "newPoint");
		if (As3.truthy(newPoint)) {
			_loc3_.x = Reflect.field(newPoint, "x");
			_loc3_.y = Reflect.field(newPoint, "y");
			addChild(_loc3_);
		}
		this.registTip(_loc3_, Reflect.field(_loc2_, "tartget"));
	}

	// NewIconTipLayer.as:78-83
	private function updatePosion(param1:MovieClip, param2:DisplayObject):Void {
		var _loc3_:Point = param2.localToGlobal(new Point(param2.width / 2, param2.height));
		param1.x = _loc3_.x;
		param1.y = _loc3_.y;
	}

	// NewIconTipLayer.as:85-107（tipDic 懒建；target 真值分流 Timer
	// 参数——有跟随目标 1000x6+tick 重定位，否则 5000x1 一次性）
	private function registTip(param1:MovieClip, param2:DisplayObject):Void {
		var _loc3_:Timer = null;
		if (!As3.truthy(this.tipDic)) {
			this.tipDic = new Dictionary<Dynamic, Dynamic>();
		}
		if (As3.truthy(param2)) {
			_loc3_ = new Timer(1000, 6);
			_loc3_.addEventListener(TimerEvent.TIMER, this.__tick);
		} else {
			_loc3_ = new Timer(5000, 1);
		}
		_loc3_.addEventListener(TimerEvent.TIMER_COMPLETE, this.__removeTip);
		this.tipDic[_loc3_] = {
			"tip": param1,
			"target": param2
		};
		_loc3_.start();
	}

	// NewIconTipLayer.as:109-120（`as Timer`/`as MovieClip` → isOfType 门
	// + cast；置 null 再 delete 两行冗余照抄——delete → remove）
	private function __removeTip(param1:TimerEvent):Void {
		var _loc2_:Timer = cast(Std.isOfType(param1.target, Timer) ? param1.target : null, Timer);
		var _loc3_:MovieClip = cast(Std.isOfType(Reflect.field(this.tipDic[_loc2_], "tip"), MovieClip) ? Reflect.field(this.tipDic[_loc2_], "tip") : null, MovieClip);
		_loc3_.gotoAndStop(1);
		removeChild(_loc3_);
		_loc2_.stop();
		_loc2_.removeEventListener(TimerEvent.TIMER, this.__tick);
		_loc2_.removeEventListener(TimerEvent.TIMER_COMPLETE, this.__removeTip);
		this.tipDic[_loc2_] = null;
		this.tipDic.remove(_loc2_);
	}

	// NewIconTipLayer.as:122-133
	private function __tick(param1:TimerEvent):Void {
		var _loc2_:Timer = cast(Std.isOfType(param1.target, Timer) ? param1.target : null, Timer);
		var entry:Dynamic = this.tipDic[_loc2_];
		if (As3.truthy(Reflect.field(entry, "target"))) {
			this.updatePosion(
				cast(Std.isOfType(Reflect.field(entry, "tip"), MovieClip) ? Reflect.field(entry, "tip") : null, MovieClip),
				cast(Std.isOfType(Reflect.field(entry, "target"), DisplayObject) ? Reflect.field(entry, "target") : null, DisplayObject));
		}
		var tipMc:MovieClip = cast(Std.isOfType(Reflect.field(entry, "tip"), MovieClip) ? Reflect.field(entry, "tip") : null, MovieClip);
		if (!As3.truthy(tipMc.parent)) {
			addChild(Reflect.field(entry, "tip"));
		}
	}
}
