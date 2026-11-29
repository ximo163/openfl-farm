package mc.view.farm.research;

import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.TimerEvent;
import openfl.utils.Timer;

/**
 * mc.view.farm.Research.ResearchShouH —— ResearchShouH.as 逐句对应
 * （issue #91 implement 充真身）。科研收成连播器 66 loc：ctor 即播首只
 * （x=random*30）+ Timer(1000) 逐只添播（x=random*100），播完摘听者
 * 剥子件派 DENSHED_RESEARCH_SHOUCOMPLETE_OK。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchShouH.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 * PORT-NOTE(int 零值)：`_animalID:int`（:13）原文无初始化器——AS3 int
 * 型字段按类型恒零值（非初始化器语义），Haxe 侧补 `= 0` 对齐（ResearchWin
 * stub 的 _speedID/_hourglassID 同款先例）。
 * PORT-NOTE(动态键)：`_animals[i]["id"]/["num"]` 数组元素的动态键读经
 * Reflect.field（scan_dyn_writes 禁令——cpp 下标动态键崩）。
 */
@:keep
class ResearchShouH extends Sprite {
	// ResearchShouH.as:11-15（私有件声明逐字——_animalID 零值见类头
	// PORT-NOTE）
	private var timer:Timer;
	private var _animalID:Int = 0;
	private var _animals:Array<Dynamic>;

	// ResearchShouH.as:17-22（ctor(param1:Array)——清单落位 + init()）
	public function new(param1:Array<Dynamic>) {
		super();
		this._animals = param1;
		this.init();
	}

	// ResearchShouH.as:24-33（init——首只 ResearchProduct(id,num)
	// x=random*30 挂身、++_animalID、Timer(1000) TIMER 挂 onTimer 起播）
	private function init():Void {
		var _loc1_:ResearchProduct = new ResearchProduct(Reflect.field(this._animals[this._animalID], "id"), Reflect.field(this._animals[this._animalID], "num"));
		_loc1_.x = Math.random() * 30;
		addChild(_loc1_);
		++this._animalID;
		this.timer = new Timer(1000);
		this.timer.addEventListener(TimerEvent.TIMER, this.onTimer);
		this.timer.start();
	}

	// ResearchProduct ctor 第二参原文 int——Dynamic 直通（值域数组载荷
	// 数字；Haxe Dynamic→Int 编译期直通）
	// ResearchShouH.as:35-62（onTimer——清单未尽逐只添播 x=random*100；
	// 播尽 timer 停摘置 null、while(numChildren) 逐剥首子件、派
	// DENSHED_RESEARCH_SHOUCOMPLETE_OK——ResearchModel.gi() 为派发目标
	// 照抄）
	private function onTimer(param1:TimerEvent):Void {
		var _loc2_:ResearchProduct = null;
		var _loc3_:DisplayObject = null;
		if (this._animalID < this._animals.length) {
			// ctor 实参先落类型化本地再传——扫描分流：new 行内联
			// Reflect.field 会把类型化接收者误判成 Dynamic 生产者
			// （启发式无类型信息），hoist 后 `_loc2_.x` 归真类型通道；
			// id 原文 String、num 原文 int——As3 动态键值直通
			var _id:String = Reflect.field(this._animals[this._animalID], "id");
			var _num:Int = Reflect.field(this._animals[this._animalID], "num");
			_loc2_ = new ResearchProduct(_id, _num);
			_loc2_.x = Math.random() * 100;
			addChild(_loc2_);
			++this._animalID;
		} else {
			this.timer.stop();
			this.timer.removeEventListener(TimerEvent.TIMER, this.onTimer);
			this.timer = null;
			while (this.numChildren > 0) {
				_loc3_ = Std.isOfType(this.getChildAt(0), DisplayObject) ? cast(this.getChildAt(0), DisplayObject) : null;
				if (_loc3_ != null) {
					this.removeChild(_loc3_);
					_loc3_ = null;
				}
			}
			ResearchModel.gi().dispatchEvent(new ResearchEvent(ResearchEvent.DENSHED_RESEARCH_SHOUCOMPLETE_OK));
		}
	}
}
