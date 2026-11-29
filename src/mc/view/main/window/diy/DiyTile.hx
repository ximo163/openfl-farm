package mc.view.main.window.diy;

import com.minutes.ui.collections.LipiBox;
import mc.view.main.window.diy.diy.CurrentDiy;
import mc.view.main.window.diy.diy.MyDiy;
import openfl.display.Sprite;
import shim.As3;

/**
 * mc.view.main.window.diy.DiyTile —— DiyTile.as 逐句对应（issue #90
 * implement 充真身）。「装饰」页签：LipiBox 容器内上下两段——CurrentDiy
 * （status==1 的当前装扮，yellowtype>=1 时 setLVDiy(true) 挂黄钻角标）
 * + MyDiy（已购列表，yellowtype 在且==0 过滤，**滤空退而取原列**——与
 * WarehouseCubsTile 的 type==9 过滤无回落相反）；dataList setter 先
 * tile.removeAll() 再记 _data 走 init 重装两段。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/DiyTile.as。
 *
 * PORT-NOTE：AS3 for-in 扫数组得**键（数字串）**——`this._data[_loc2_]`
 * 下标回取；Haxe 直迭元素等价（for-in 值序列与数组序一致），逐字语义不变。
 * `yellowtype` 键存取/比较经 As3.hasProp/Reflect/floatOf（scan_dyn_writes
 * 禁令 + AS3 松等数值化）。
 */
@:keep
class DiyTile extends Sprite {
	// DiyTile.as:11-17
	private var _myDiy:MyDiy;
	private var tile:LipiBox;
	private var _data:Array<Dynamic>;
	private var _currentDiy:CurrentDiy;

	// DiyTile.as:19-28（LipiBox y0 宽 480 高 320 bgAlpha 0）
	public function new() {
		super();
		this.tile = new LipiBox();
		this.tile.y = 0;
		this.tile.width = 480;
		this.tile.height = 320;
		this.tile.bgAlpha = 0;
		addChild(this.tile);
	}

	// DiyTile.as:30-52（myDiy——扫 _data 集 yellowtype 键在且==0 项；
	// 滤空（_loc1_.length==0）退而取 _data 原列；喂 MyDiy.data + y178）
	private function myDiy():Void {
		this._myDiy = new MyDiy();
		this._myDiy.y = 178;
		var _loc1_:Array<Dynamic> = [];
		for (_loc2_ in this._data) {
			if (As3.hasProp(_loc2_, "yellowtype")) {
				if (As3.floatOf(Reflect.field(_loc2_, "yellowtype")) == 0) {
					_loc1_.push(_loc2_);
				}
			}
		}
		if (_loc1_.length == 0) {
			_loc1_ = this._data;
		}
		this._myDiy.data = _loc1_;
		this.tile.addChild(this._myDiy);
	}

	// DiyTile.as:54-57
	public var dataList(get, set):Array<Dynamic>;

	private function get_dataList():Array<Dynamic> {
		return this._data;
	}

	// DiyTile.as:59-63
	private function init():Void {
		this.currentDiy();
		this.myDiy();
	}

	// DiyTile.as:65-70（dataList setter——tile.removeAll()+_data 记位+
	// init() 重装 currentDiy/myDiy 两段）
	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		this.tile.removeAll();
		this._data = param1;
		this.init();
		return param1;
	}

	// DiyTile.as:72-97（currentDiy——扫 _data 取首个 status==1 项喂
	// CurrentDiy.data=[item]；yellowtype 在且>=1 时 setLVDiy(true)、在且
	// <1 时 setLVDiy(false)、缺位不调；break 出循环）
	private function currentDiy():Void {
		this._currentDiy = new CurrentDiy();
		this._currentDiy.y = 0;
		for (_loc1_ in this._data) {
			if (As3.floatOf(Reflect.field(_loc1_, "status")) == 1) {
				this._currentDiy.data = [_loc1_];
				if (As3.hasProp(_loc1_, "yellowtype")) {
					if (As3.floatOf(Reflect.field(_loc1_, "yellowtype")) >= 1) {
						this._currentDiy.setLVDiy(true);
					} else {
						this._currentDiy.setLVDiy(false);
					}
				}
				break;
			}
		}
		this.tile.addChild(this._currentDiy);
	}
}
