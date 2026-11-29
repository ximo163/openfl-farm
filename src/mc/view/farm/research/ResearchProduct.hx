package mc.view.farm.research;

import common.CommonData;
import common.MaterialLib;
import mc.view.farm.GetCropID;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.farm.Research.ResearchProduct —— ResearchProduct.as 逐句对应
 * （issue #91 implement 充真身）。科研收成产物飞入动画件 84 loc：
 * Animal_<id>_6 素材第 4 子件 gotoAndStop(1) 挂 y40 壳 + "X"+num 红字
 * 数量标 + ENTER_FRAME 每帧 y+=(endY-y)/4 缓动归位（|Δ|<=2 钉死摘听）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchProduct.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 * PORT-NOTE(int 截断)：`this.endY = _loc1_.y - 70`（:78）——endY 原文
 * int 型，Number 赋入截断——As3.intOf 承接（y 初值 40 → endY -30 整数
 * 无差，语义通道对齐）。
 * PORT-NOTE(as)：`getMaterial(...) as MovieClip`（:68）与
 * `getChildAt(4) as MovieClip`（:69）的 as 失配-null 语义走 isOfType
 * 三元等价（lessons #7 先例）。
 */
@:keep
class ResearchProduct extends MovieClip {
	// ResearchProduct.as:15-21（私有件声明逐字——content 声明即初始化
	// new MovieClip() 照抄；endY 原文 int 无初值即 0）
	private var _num:Int;
	private var content:MovieClip = new MovieClip();
	private var _id:String;
	private var endY:Int = 0;

	// ResearchProduct.as:23-30（ctor(param1:String, param2:int)——_id/_num
	// 落位 + "Animal_"+id+"_6" 符号经 rslManager.requestClass 回补请求，
	// url 拼 getSwfUrl()+"farm/aswf/a"+id+"_1.swf"）
	public function new(param1:String, param2:Int) {
		super();
		this._id = param1;
		this._num = param2;
		var _loc3_:String = GetCropID.getSwfUrl() + "farm/aswf/a" + this._id + "_1.swf";
		CommonData.rslManager.requestClass("Animal_" + this._id + "_6", this.getMaterial, _loc3_);
	}

	// ResearchProduct.as:32-35（stop 覆写——content 直通）
	override public function stop():Void {
		this.content.stop();
	}

	// ResearchProduct.as:37-40（gotoAndPlay 覆写——content 直通；param2
	// 收下不转用照抄）
	override public function gotoAndPlay(param1:Dynamic, param2:String = null):Void {
		this.content.gotoAndPlay(param1);
	}

	// ResearchProduct.as:42-51（enterframe——每帧 y+=(endY-y)/4，
	// |endY-y|<=2 → y=endY 钉死摘 ENTER_FRAME 监听）
	private function enterframe(param1:Event):Void {
		var _loc2_:Sprite = Std.isOfType(param1.currentTarget, Sprite) ? cast(param1.currentTarget, Sprite) : null;
		_loc2_.y += (this.endY - _loc2_.y) / 4;
		if (Math.abs(this.endY - _loc2_.y) <= 2) {
			_loc2_.y = this.endY;
			_loc2_.removeEventListener(Event.ENTER_FRAME, this.enterframe);
		}
	}

	// ResearchProduct.as:53-56（gotoAndStop 覆写——content 直通）
	override public function gotoAndStop(param1:Dynamic, param2:String = null):Void {
		this.content.gotoAndStop(param1);
	}

	// ResearchProduct.as:58-61（play 覆写——content 直通）
	override public function play():Void {
		this.content.play();
	}

	// ResearchProduct.as:63-80（getMaterial——素材回补落地：y40 壳挂身、
	// content 换 Animal_<id>_6 素材取其第 4 子件 gotoAndStop(1) 入壳、
	// "X"+num Verdana 25 16711680 红字 x25 y-20 入壳、endY=壳y-70、
	// ENTER_FRAME 挂起。视觉参数逐字照抄）
	private function getMaterial():Void {
		var _loc1_:Sprite = new Sprite();
		this.addChild(_loc1_);
		_loc1_.y = 40;
		var _mat:Dynamic = MaterialLib.getInstance().getMaterial("Animal_" + this._id + "_6");
		this.content = Std.isOfType(_mat, MovieClip) ? cast _mat : null;
		var _loc2c:Dynamic = this.content.getChildAt(4);
		var _loc2_:MovieClip = Std.isOfType(_loc2c, MovieClip) ? cast _loc2c : null;
		_loc1_.addChild(_loc2_);
		_loc2_.gotoAndStop(1);
		var _loc3_:TextField = new TextField();
		_loc3_.defaultTextFormat = new TextFormat("Verdana", 25, 16711680);
		_loc3_.text = "X" + Std.string(this._num);
		_loc3_.x = 25;
		_loc3_.y = -20;
		_loc1_.addChild(_loc3_);
		this.endY = As3.intOf(_loc1_.y - 70);
		_loc1_.addEventListener(Event.ENTER_FRAME, this.enterframe);
	}
}
