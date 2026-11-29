package mc.view.main.window.diy.diy;

import com.minutes.ui.collections.LipiTile2;
import common.MaterialLib;
import mc.model.DiyData;
import mc.view.main.window.diy.DiyItem;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.diy.Diy.CurrentDiy —— CurrentDiy.as 逐句对应
 * （issue #90 implement 充真身）。「当前装饰」段：init 即 DiyData
 * .getInstance().currentDiy=true（**写 true——与 MyDiy 写 false 互斥**，
 * DiyItem.used setter 据此闸当前段不显已用图标）；LipiTile2(DiyItem,
 * 1,10,10,140,5) 单列；setLVDiy true 取 DiySubscript 素材挂 tile
 * .leftSpace/topSpace 位、false 且 _diySubscript 在时 removeChild。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/Diy/CurrentDiy.as。
 *
 * PORT-NOTE（素材消费 eval 降级）：getMaterial("DiySubscript") 在 eval
 * 无库返 null——`.x/.y` 写位与 addChild(null) 在 eval 撞错属 eval 独有
 * （生产素材恒在）。素材消费点加 null 闸（lessons #88「素材+stage 假定
 * 链」条：生产路径逐字不变）；角标视觉面归 CI 画面比对。
 * PORT-NOTE(setTimeout)：`setTimeout(this.tile.resetSize,200)`——函数
 * 引用+延时，Haxe 包一层无参闭包经 shim.As3（ShopDiyTile 同型先例）。
 */
@:keep
class CurrentDiy extends Sprite implements IDiy {
	// CurrentDiy.as:16-24
	private var _data:Array<Dynamic>;
	private var tFormat:TextFormat;
	private var tile:LipiTile2;
	private var tipTxt:TextField;
	private var _diySubscript:MovieClip;

	// CurrentDiy.as:26-30
	public function new() {
		super();
		this.init();
	}

	// CurrentDiy.as:32-44（tFormat "Verdana" 12 8999699 center；tipTxt 背景
	// 15721156、宽 478 高 18、禁选、htmlText "当前装饰"）
	private function addText():Void {
		this.tFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
		this.tipTxt = new TextField();
		this.tipTxt.backgroundColor = 15721156;
		this.tipTxt.background = true;
		this.tipTxt.width = 478;
		this.tipTxt.height = 18;
		this.tipTxt.selectable = false;
		addChild(this.tipTxt);
		this.tipTxt.defaultTextFormat = this.tFormat;
		this.tipTxt.htmlText = "当前装饰";
	}

	// CurrentDiy.as:46-56（setLVDiy——param1 真走 addSubscript 挂角标；
	// 假且 _diySubscript 在时 removeChild——**无 null 守卫对称**：true
	// 重复调重复挂，原版如此）
	public function setLVDiy(param1:Bool = false):Void {
		if (param1) {
			this.addSubscript();
		} else if (As3.truthy(this._diySubscript)) {
			removeChild(this._diySubscript);
		}
	}

	// CurrentDiy.as:58-63
	private function init():Void {
		DiyData.getInstance().currentDiy = true;
		this.addDiy();
		this.addText();
	}

	// CurrentDiy.as:65-71（addSubscript——DiySubscript 素材挂
	// tile.leftSpace / tile.topSpace+tile.y 位）
	private function addSubscript():Void {
		var _sm:Dynamic = MaterialLib.getInstance().getMaterial("DiySubscript");
		this._diySubscript = Std.isOfType(_sm, MovieClip) ? cast _sm : null;
		// PORT-NOTE（素材闸，见类头）：eval 无库 _diySubscript 为 null——
		// 生产素材恒在，逐字路径不变
		if (this._diySubscript != null) {
			this._diySubscript.x = this.tile.leftSpace;
			this._diySubscript.y = this.tile.topSpace + this.tile.y;
			addChild(this._diySubscript);
		}
	}

	// CurrentDiy.as:73-78（data setter——喂 tile.dataList 并记 _data +
	// setTimeout(tile.resetSize,200)）
	public var data(get, set):Array<Dynamic>;

	public function set_data(param1:Array<Dynamic>):Array<Dynamic> {
		this.tile.dataList = param1;
		this._data = this.tile.dataList;
		// PORT-NOTE(setTimeout)：见类头
		As3.setTimeout(function():Void {
			this.tile.resetSize();
		}, 200);
		return param1;
	}

	// CurrentDiy.as:80-83
	public function get_data():Array<Dynamic> {
		return this._data;
	}

	// CurrentDiy.as:85-93（LipiTile2(DiyItem,1,10,10,140,5) 单列——
	// y18 宽 473 高 155 bgAlpha 0）
	private function addDiy():Void {
		this.tile = new LipiTile2(DiyItem, 1, 10, 10, 140, 5);
		this.tile.y = 18;
		this.tile.width = 473;
		this.tile.height = 155;
		this.tile.bgAlpha = 0;
		addChild(this.tile);
	}
}
