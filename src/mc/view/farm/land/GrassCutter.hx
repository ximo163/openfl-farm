package mc.view.farm.land;

import com.qzone.corelib.net.RSLManager;
import common.MaterialLib;
import mc.control.Command;
import mc.control.FarmCommand;
import mc.control.MainCommand;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ProductData;
import mc.view.farm.GetCropID;
import mc.view.farm.packBar.SelectWindow;
import mc.view.main.cursor.Cursor;
import mc.view.main.windowControl.WControl;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.land.GrassCutter —— GrassCutter.as 逐句对应（issue #91
 * implement 充真身）。牧草食槽场景件 309 loc：食料四档换装
 * （0/<100/<MAX/>=MAX → gotoAndStop 1-4）+ 牧草冒泡 mp 链 + 光标点击
 * 开 SelectWindow 加草。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/GrassCutter.as。
 *
 * PORT-NOTE(单例守卫顺序，:53-62)：原文 `_instance == null` 判在
 * super() 之前——Haxe 必须 super() 先行，守卫语义不变（重复构造
 * 仍抛错），仅语句落点移到 super 后（GameProxy/MData 同款先例）。
 * PORT-NOTE(具名子件)：`_animalFood.movie`/`.bg`（:88/:146-147 等）是
 * 素材剪辑时间轴具名子件——As3.childOf 取出后转 MovieClip 操作
 * （eval 动态反射拿不到子件，As3.hx:86）。
 * PORT-NOTE(动态属性 talkInfo，:135)：`_mpFlag.talkInfo = param1` —
 * MaoPaoFlag 是 ABC 编译类、talkInfo 是其**真实声明字段**
 * （MaoPaoFlag.hx:17-18——frame24 帧脚本读它），但素材实例经
 * getMaterial 泛型取出静态型是 MovieClip，落 Reflect.setField 等价
 * 通道（NPCView.hx:154 同款先例——同对象上 MaoPaoFlag 类字段真实
 * 存在，非 ClipProps 侧表语义）。
 * PORT-NOTE(setTimeout 承载，:140/:155)：flash.utils.setTimeout →
 * As3.setTimeout（无 …args 透传需要——两处都是无参回调直挂）；
 * timeoutId 原文 Number → Float，clearTimeout 侧经 As3.int32 回 UInt
 * 句柄（ToolCommand.timeoutId 同通道）。
 * PORT-NOTE(getDiyMP 形参，:206)：原文 `getDiyMP(this.mainData.userMCBg)`
 * ——userMCBg 是 int 字段（MainData.hx:133），getDiyMP(param1:Int)
 * 签名直配。
 * PORT-NOTE（素材缺位容忍）：Grass/GrassPointNew/MaoPaoFlag 素材在 eval
 * 无头环境取不到（恒 null）——addChild(null)/null 成员访问会抛，原文
 * 假定素材恒在（生产链同理）。空值闸跳过纯视觉挂接、不动逻辑态（食
 * 料档位数/监听链/事件派发逐字不变）；与 MainCommand 浮窗三件套
 * PORT-NOTE 同族决策（pasture-commands.md「eval 无 stage 的降级」节）。
 */
@:keep
class GrassCutter extends Sprite {
	// GrassCutter.as:31
	private static var _instance:GrassCutter;

	// GrassCutter.as:33-51（backing——私有字段族原文声明照抄：farmData/
	// mainData/lib/_mpFlag/_grassPoint/mpContainer/_animalFood/_mpTimer
	// （原文声明即 new Timer(60*1000)）/timeoutId（Number→Float）/
	// productData）
	private var farmData:FarmData;
	private var mainData:MainData;
	private var lib:MaterialLib = MaterialLib.getInstance();
	private var _mpFlag:MovieClip;
	private var _grassPoint:MovieClip;
	private var mpContainer:DisplayObjectContainer;
	private var _animalFood:MovieClip;
	private var _mpTimer:Timer = new Timer(60 * 1000);
	private var timeoutId:Float;
	private var productData:ProductData;

	// GrassCutter.as:53-62（ctor——单例守卫 + init；守卫落点见类头
	// PORT-NOTE）
	public function new() {
		super();
		if (_instance == null) {
			this.init();
			return;
		}
		throw new Error("实例化单例类出错 - GrassCutter");
	}

	// GrassCutter.as:64-71
	public static function getInstance():GrassCutter {
		if (_instance == null) {
			_instance = new GrassCutter();
		}
		return _instance;
	}

	// GrassCutter.as:73-76（loadGrassMpComplete——mp() 直通）
	private function loadGrassMpComplete(param1:Event):Void {
		this.mp();
	}

	// GrassCutter.as:78-98（init——MData 三模型 + LOAD_DIY_CONFIG_COMPLETE/
	// TIMER/ANIMAL_FOOD/addFoodOk/CURRENT_USER_CHANGE 监听链 + Grass
	// 素材首挂 movie.gotoAndStop(1) + GrassPointNew x50 y-70 +
	// mouseChildren=false）
	private function init():Void {
		this.farmData = MData.getInstance().farmData;
		this.productData = MData.getInstance().productData;
		this.mainData = MData.getInstance().mainData;
		this.mainData.addEventListener(MainData.LOAD_DIY_CONFIG_COMPLETE, this.loadGrassMpComplete);
		this._mpTimer.addEventListener(TimerEvent.TIMER, this.mpHandler);
		if (this._animalFood == null) {
			this._animalFood = cast this.lib.getMaterial("Grass");
			if (this._animalFood != null) {
				var movieMc:MovieClip = cast As3.childOf(this._animalFood, "movie");
				if (movieMc != null) {
					movieMc.gotoAndStop(1);
				}
			}
			if (this._animalFood != null) {
				addChild(this._animalFood);
			}
		}
		this._grassPoint = cast this.lib.getMaterial("GrassPointNew");
		if (this._animalFood != null) {
			this._animalFood.mouseChildren = false;
		}
		if (this._grassPoint != null) {
			this._grassPoint.x = 50;
			this._grassPoint.y = -70;
		}
		this.farmData.addEventListener(FarmData.ANIMAL_FOOD, this.addFood, false, 0, true);
		ViewControl.getInstance().addEventListener("addFoodOk", this.addFoodOk);
		this.mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.currentUserChange, false, 0, true);
	}

	// GrassCutter.as:100-124（setGrassSkin——换装重挂：摘旧件置 null；
	// "1" → userMCBg 定制草（缺类 → RSLManager.requestClass 回补先挂
	// 通用草），非 "1" → 通用草 + _mpTimer.stop）
	private function setGrassSkin(param1:String):Void {
		var _loc2_:String = null;
		if (this._animalFood != null && this.contains(this._animalFood)) {
			this.removeChild(this._animalFood);
		}
		this._animalFood = null;
		if (param1 == "1") {
			if (!As3.truthy(this.lib.getClass("Grass_" + this.mainData.userMCBg))) {
				_loc2_ = Reflect.field(MainCommand.getModule2Url("intel"), "url");
				RSLManager.getInstance().requestClass("Grass_" + this.mainData.userMCBg, this.setSkin, _loc2_);
				this._animalFood = cast this.lib.getMaterial("Grass");
			} else {
				this._animalFood = cast this.lib.getMaterial("Grass_" + this.mainData.userMCBg);
			}
		} else {
			this._animalFood = cast this.lib.getMaterial("Grass");
			this._mpTimer.stop();
		}
		if (this._animalFood != null) {
			this.addChild(this._animalFood);
		}
	}

	// GrassCutter.as:126-141（speak——牧草冒泡：parent.parent.parent 容器
	// 摘旧旗 + MaoPaoFlag 素材 talkInfo 写入 gotoAndPlay(2) 定位挂 +
	// setTimeout(hideMP,4000)。PORT-NOTE（上树空判）：原文无 parent 链
	// 判空——mp 链由 _mpTimer 驱动、只在场景上树后可触发（生产链 parent
	// 三层恒在）；eval 无头环境不上树，空判跳过纯视觉冒泡不动逻辑态，
	// 与素材缺位容忍同族决策）
	private function speak(param1:String):Void {
		if (this.parent == null || this.parent.parent == null || this.parent.parent.parent == null) {
			return;
		}
		this.mpContainer = this.parent.parent.parent;
		if (As3.truthy(this._mpFlag)) {
			this.mpContainer.removeChild(this._mpFlag);
			this._mpFlag = null;
		}
		this._mpFlag = cast MaterialLib.getInstance().getMaterial("MaoPaoFlag");
		if (this._mpFlag == null) {
			return;
		}
		Reflect.setField(this._mpFlag, "talkInfo", param1);
		this._mpFlag.gotoAndPlay(2);
		this._mpFlag.y = this._animalFood.y - 40;
		this._mpFlag.x = this._animalFood.x + 20;
		this.mpContainer.addChild(this._mpFlag);
		As3.setTimeout(this.hideMP, 4000);
	}

	// GrassCutter.as:143-149（onFoodTimeOk——clearTimeout + bg 显 +
	// movie.gotoAndStop(1) + grassPoint 显）
	private function onFoodTimeOk():Void {
		As3.clearTimeout(As3.int32(this.timeoutId));
		if (this._animalFood != null) {
			var bgMc:MovieClip = cast As3.childOf(this._animalFood, "bg");
			if (bgMc != null) {
				bgMc.visible = true;
			}
			var movieMc:MovieClip = cast As3.childOf(this._animalFood, "movie");
			if (movieMc != null) {
				movieMc.gotoAndStop(1);
			}
		}
		if (this._grassPoint != null) {
			this._grassPoint.visible = true;
		}
	}

	// GrassCutter.as:151-157（addFoodOk——bg 隐 + movie.gotoAndPlay(2) +
	// timeoutId=setTimeout(onFoodTimeOk,4000) + grassPoint 隐）
	private function addFoodOk(param1:Event):Void {
		if (this._animalFood != null) {
			var bgMc:MovieClip = cast As3.childOf(this._animalFood, "bg");
			if (bgMc != null) {
				bgMc.visible = false;
			}
			var movieMc:MovieClip = cast As3.childOf(this._animalFood, "movie");
			if (movieMc != null) {
				movieMc.gotoAndPlay(2);
			}
		}
		this.timeoutId = As3.setTimeout(this.onFoodTimeOk, 4000);
		if (this._grassPoint != null) {
			this._grassPoint.visible = false;
		}
	}

	// GrassCutter.as:159-193（addFood——食料四档换装：0 → 帧1+挂草点、
	// 0<x<100 → 帧2+挂草点、100<=x<MAX → 帧3、>=MAX → 帧4；name "food"
	// + OVER/OUT 监听 + _foodClick 闸 CLICK + x160 y460）
	public function addFood(param1:Event = null):Void {
		this.updateGrassCutter();
		if (this._animalFood == null) {
			return;
		}
		if (this._grassPoint != null && this._animalFood.contains(this._grassPoint)) {
			this._animalFood.removeChild(this._grassPoint);
		}
		if (this.farmData.animalFood == 0) {
			this._animalFood.gotoAndStop(1);
			if (this._grassPoint != null) {
				this._animalFood.addChild(this._grassPoint);
			}
		}
		if (this.farmData.animalFood > 0 && this.farmData.animalFood < 100) {
			this._animalFood.gotoAndStop(2);
			if (this._grassPoint != null) {
				this._animalFood.addChild(this._grassPoint);
			}
		}
		if (this.farmData.animalFood >= 100 && this.farmData.animalFood < MainData.MAX_FOOD) {
			this._animalFood.gotoAndStop(3);
		}
		if (this.farmData.animalFood >= MainData.MAX_FOOD) {
			this._animalFood.gotoAndStop(4);
		}
		this._animalFood.name = "food";
		this._animalFood.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver);
		this._animalFood.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut);
		if (ProductContainer._foodClick) {
			this._animalFood.addEventListener(MouseEvent.CLICK, this.onClick);
		}
		this._animalFood.x = 160;
		this._animalFood.y = 460;
	}

	// GrassCutter.as:195-202（hideMP——mpContainer 含旗摘除置 null）
	private function hideMP():Void {
		if (this._mpFlag != null && this.mpContainer != null && this.mpContainer.contains(this._mpFlag)) {
			this.mpContainer.removeChild(this._mpFlag);
			this._mpFlag = null;
		}
	}

	// GrassCutter.as:204-211（mpHandler——getDiyMP(userMCBg) 非空 → speak）
	private function mpHandler(param1:TimerEvent):Void {
		var _loc2_:String = GetCropID.getDiyMP(this.mainData.userMCBg);
		if (_loc2_ != null && _loc2_ != "") {
			this.speak(_loc2_);
		}
	}

	// GrassCutter.as:213-226（onMouseOut——filters 清 + TIP_HIDE 派发 +
	// animalFood>=10 且光标四族 → 摘草点）
	private function onMouseOut(param1:MouseEvent):Void {
		var _loc2_:MovieClip = cast param1.currentTarget;
		if (_loc2_ == null) {
			return;
		}
		_loc2_.filters = [];
		var _loc3_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc3_);
		if (this.farmData.animalFood >= 10 && _loc2_.name == "food"
			&& (Cursor.name == "CursorArrow" || Cursor.name == "Cursor_ShouHuoAll" || Cursor.name == "Cursor_ShengChan" || Cursor.name == "Cursor_Theft")) {
			if (this._animalFood != null && this._grassPoint != null && this._animalFood.contains(this._grassPoint)) {
				this._animalFood.removeChild(this._grassPoint);
			}
		}
	}

	// GrassCutter.as:228-259（onClick——光标空早退 + mouseE 静态暂存 +
	// TIP_HIDE + 光标四族 → SelectWindow data{ text:me "请选择给自己添加
	// 牧草的数量"/非 me "请选择赠送给【userName】的牧草数量", data:null}
	// + confirmFn + WControl.open）
	private function onClick(param1:MouseEvent):Void {
		var _loc3_:SelectWindow = null;
		var _loc4_:MainData = null;
		var _loc5_:String = null;
		if (Cursor.name == "") {
			return;
		}
		ProductContainer.mouseE = param1;
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
		if (Cursor.name == "CursorArrow" || Cursor.name == "Cursor_ShengChan" || Cursor.name == "Cursor_ShouHuoAll" || Cursor.name == "Cursor_Theft") {
			_loc3_ = new SelectWindow();
			_loc4_ = MData.getInstance().mainData;
			if (_loc4_.me) {
				_loc5_ = "请选择给自己添加牧草的数量";
			} else {
				_loc5_ = "请选择赠送给【" + Reflect.field(_loc4_.currentUser, "userName") + "】的牧草数量";
			}
			_loc3_.data = {
				"text": _loc5_,
				"data": null
			};
			_loc3_.confirmFn = this.selectMuCao;
			WControl.open(_loc3_);
		}
	}

	// GrassCutter.as:261-267（mp——grassMp=="1" → _mpTimer.start）
	private function mp():Void {
		if (this.mainData.grassMp == "1") {
			this._mpTimer.start();
		}
	}

	// GrassCutter.as:269-274（updateGrassCutter——hideMP + setGrassSkin
	// (grassSkin) + mp）
	private function updateGrassCutter():Void {
		this.hideMP();
		this.setGrassSkin(this.mainData.grassSkin);
		this.mp();
	}

	// GrassCutter.as:276-281（selectMuCao——farmCommand.addFood 直通）
	private function selectMuCao(param1:Float):Void {
		var _loc2_:FarmCommand = null;
		_loc2_ = Command.getInstance().farmCommand;
		_loc2_.addFood(As3.intOf(param1));
	}

	// GrassCutter.as:283-286（currentUserChange——onFoodTimeOk 直通）
	private function currentUserChange(param1:Event):Void {
		this.onFoodTimeOk();
	}

	// GrassCutter.as:288-300（onMouseOver——光标四族 → 挂草点 +
	// rollOverFilter；TIP_SHOW tipType "ProductInfo" tipArgument 目标件）
	private function onMouseOver(param1:MouseEvent):Void {
		var _loc2_:MovieClip = cast param1.currentTarget;
		if (Cursor.name == "CursorArrow" || Cursor.name == "Cursor_ShengChan" || Cursor.name == "Cursor_ShouHuoAll" || Cursor.name == "Cursor_Theft") {
			if (this._animalFood != null && this._grassPoint != null) {
				this._animalFood.addChild(this._grassPoint);
			}
			if (_loc2_ != null) {
				// PORT-NOTE(filters 类型收编)：rollOverFilter 原文类型 Array
				// （MainData.hx 译作 Array<Dynamic>），DisplayObject.filters 要
				// Array<BitmapFilter>——元素本来就是 GlowFilter/ColorMatrixFilter
				// 真滤镜（MainData.as:353-362），cast 收编零行为差（Hunter.hx
				// :322 同注先例）。
				_loc2_.filters = cast MainData.rollOverFilter;
			}
		}
		var _loc3_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc3_.tipType = "ProductInfo";
		_loc3_.tipArgument = _loc2_;
		ViewControl.getInstance().dispatchEvent(_loc3_);
	}

	// GrassCutter.as:302-305（setSkin——RSLManager 回补回调：addFood()
	// 直通）
	private function setSkin():Void {
		this.addFood();
	}
}
