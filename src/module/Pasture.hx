package module;

import com.greensock.TweenLite;
import com.minutes.ui.collections.SimpleCollection;
import common.LocalData;
import common.MaterialLib;
import mc.api.BeastAPI;
import mc.control.Command;
import mc.control.ViewControl;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.view.farm.AniScene;
import mc.view.farm.BBScene;
import mc.view.farm.DiyScene;
import mc.view.farm.GetCropID;
import mc.view.farm.InsectScene;
import mc.view.farm.MPScene;
import mc.view.farm.RollCollection;
import mc.view.farm.ToolBar;
import mc.view.farm.land.Pasturelands;
import mc.view.farm.packBar.PackBar;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import mc.view.farm.research.ResearchShouH;
import mc.view.farm.toolsPack.ToolsPack;
import mc.view.main.cursor.Cursor;
import mc.view.main.window.tool.WhistleToolWindow;
import mc.view.main.windowControl.WControl;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.filters.BitmapFilter;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import shim.As3;

/**
 * module.Pasture —— Pasture.as 逐句对应（issue #93）。
 * 牧场场景容器：窝棚/动物/蚊子/便便/科研层的组装（init——wildAnimalStage
 * 与 rollCollection 双 RollCollection 的尺寸/left/top/reRoll 序列与入树
 * 序逐字，ToolBar 四监听 + BeastAPI 四容器接线），背包条/工具窗的懒建
 * 开合编排（openPack/packClickHandler/toolsClickHandler——排他开合 +
 * 命中时 hideBeastPack），DIY 装饰 URL 三路推算（itemsChange 的
 * hasOwnProperty("1"/"2"/"3") 与 lv!=0 门），进野/回场切换的 TweenLite
 * 双件滑动 + 工具栏联动、首次科研引导箭头（openFirstUpdateTip 的
 * reclaimType==3 双支镜像摆位 + 十秒自摘）、DENSHED_RESEARCH 收获层
 * 挂摘。
 * legacy/decompiled/Master2_v_142/scripts/module/Pasture.as。
 *
 * 切割说明（spec/deviations.json module-activities-cut）：BeastAPI 属
 * activities 切割模块，但 src/mc/api/BeastAPI.hx 的最小编译面已含
 * hideBeastPack/showBeastPack/四容器存取（#87/#88/#93 前序依赖落地），
 * 本类引用面恰好全在其内——直调不走反射（与 stub 头注释的裁决问一致：
 * 引用面已被既有 stub 覆盖，无新增切割面）。BeastAPI 真身归 activities
 * 模块时此直调面自然并轨。
 * PORT-NOTE(filters)：`this.filters = this.updateFilter`——updateFilter
 * 落 Array<Dynamic>（原文 Array），filters 是 Array<BitmapFilter>，
 * cast 免验通道（BBScene:97/159 同款先例）。
 */
@:keep
class Pasture extends Sprite {
	// Pasture.as:42-66
	public var rollCollection:RollCollection;
	private var insectScene:InsectScene;
	private var aniScene:AniScene;
	private var toolsPack:ToolsPack;
	private var updateFilter:Array<Dynamic>;
	private var mpScene:MPScene;
	private var bbScene:BBScene;
	private var wildAnimalStage:RollCollection;
	private var packBar:PackBar;
	private var toolBar:ToolBar;
	private var diyScene:DiyScene;
	private var plands:Pasturelands;
	private var packs:Array<Dynamic> = [];

	// Pasture.as:68-72
	public function new() {
		super();
		addEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
	}

	// Pasture.as:74-77
	private function tenSec():Void {
		ViewControl.getInstance().dispatchEvent(new Event("removeFirstUpdateTip"));
	}

	// Pasture.as:79-96（openPack——排他开合：命中件入树+hideBeastPack，
	// 余者在树则摘除+visible false；`Boolean(param1)` → truthy）
	private function openPack(param1:SimpleCollection = null):Void {
		var _loc2_:Int = 0;
		while (_loc2_ < this.packs.length) {
			if (As3.truthy(param1) && this.packs[_loc2_] == param1) {
				addChild(cast(this.packs[_loc2_], openfl.display.DisplayObject));
				BeastAPI.getInstance().hideBeastPack();
			} else if (contains(cast(this.packs[_loc2_], openfl.display.DisplayObject))) {
				removeChild(cast(this.packs[_loc2_], openfl.display.DisplayObject));
				cast(this.packs[_loc2_], openfl.display.DisplayObject).visible = false;
			}
			_loc2_++;
		}
	}

	// Pasture.as:98-101
	public function updateView(param1:TimerEvent):Void {
		this.filters = cast this.updateFilter;
	}

	// Pasture.as:103-106
	private function playAni(param1:Event):Void {
		this.aniScene.playAni();
	}

	// Pasture.as:108-113
	private function noReg(param1:Event):Void {
		this.toolBar.mouseChildren = false;
		this.toolBar.mouseEnabled = false;
		this.toolBar.alpha = 0.5;
	}

	// Pasture.as:115-185（init 逐字——场景六件 + 双 RollCollection 尺寸/
	// left/top/reRoll/入树序、ToolBar 440x52 底部居中 + 四自定义事件监听、
	// updateView 闭包挂 LocalData、CURRENT_USER_CHANGE 弱监听、
	// updateFilter 六零 GlowFilter、EvtAPI 进野/回场双监听、BeastAPI
	// SHOW_BEAST_PACK 监听 + 四容器接线）
	private function init():Void {
		this.diyScene = new DiyScene();
		this.diyScene.addEventListener("startanimation", this.addAni);
		this.diyScene.addEventListener("endanimation", this.playAni);
		ViewControl.getInstance().addEventListener("openFirstUpdateTip", this.openFirstUpdateTip, false, 0, true);
		ResearchModel.gi().addEventListener(ResearchEvent.DENSHED_RESEARCH_SHOUCOMPLETE, this.denshedResearchShou, false, 0, true);
		ResearchModel.gi().addEventListener(ResearchEvent.DENSHED_RESEARCH_SHOUCOMPLETE_OK, this.denshedResearchShouOK, false, 0, true);
		ViewControl.getInstance().addEventListener("removeFirstUpdateTip", this.removeFirstUpdateTip, false, 0, true);
		ViewControl.getInstance().addEventListener("removeAni", this.removeAni, false, 0, true);
		var _loc1_:Dynamic = MData.getInstance().mainData.items;
		MData.getInstance().mainData.addEventListener(MainData.ITEMS, this.itemsChange);
		MData.getInstance().mainData.addEventListener("no_reg", this.noReg);
		this.aniScene = new AniScene();
		this.insectScene = new InsectScene();
		this.bbScene = new BBScene();
		this.mpScene = new MPScene();
		this.plands = new Pasturelands();
		this.wildAnimalStage = new RollCollection();
		this.wildAnimalStage.maxWidth = 1024;
		this.wildAnimalStage.maxHeight = 900;
		this.wildAnimalStage.x = -stage.stageWidth;
		this.wildAnimalStage.width = stage.stageWidth;
		this.wildAnimalStage.height = stage.stageHeight;
		this.wildAnimalStage.left = Math.floor((this.wildAnimalStage.width - stage.stageWidth) / 2) + 80;
		this.wildAnimalStage.top = 100;
		this.wildAnimalStage.reRoll();
		addChild(this.wildAnimalStage);
		this.rollCollection = new RollCollection();
		this.rollCollection.maxWidth = 1024;
		this.rollCollection.maxHeight = 768;
		this.rollCollection.width = stage.stageWidth;
		this.rollCollection.height = stage.stageHeight;
		this.rollCollection.top = 100;
		this.rollCollection.left = Math.floor((1024 - stage.stageWidth) / 2) - 10;
		this.rollCollection.reRoll();
		this.rollCollection.addChild(this.diyScene);
		this.rollCollection.addChild(this.bbScene);
		this.rollCollection.addChild(this.plands);
		this.rollCollection.addChild(this.aniScene);
		this.rollCollection.addChild(this.insectScene);
		this.rollCollection.addChild(this.mpScene);
		LocalData.rollCollection = this.rollCollection;
		LocalData.plands = this.plands;
		addChild(this.rollCollection);
		this.rollCollection.reRoll();
		this.toolBar = new ToolBar();
		this.toolBar.width = 440;
		this.toolBar.height = 52;
		this.toolBar.x = (stage.stageWidth - this.toolBar.width) / 2;
		this.toolBar.y = stage.stageHeight - this.toolBar.height;
		this.toolBar.addEventListener(MouseEvent.ROLL_OVER, this.ToolBarRollOver, false, 0, true);
		this.toolBar.addEventListener("packClick", this.packClickHandler, false, 0, true);
		this.toolBar.addEventListener("toolsClick", this.toolsClickHandler, false, 0, true);
		this.toolBar.addEventListener("beast", this.onBeast, false, 0, true);
		this.toolBar.addEventListener("hidebeast", this.onHideBeast, false, 0, true);
		addChild(this.toolBar);
		LocalData.updateView = this.updateView;
		MData.getInstance().mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.currentUserChange, false, 0, true);
		this.updateFilter = [new GlowFilter(0, 0, 0, 0, 0, 0)];
		ViewControl.getInstance().addEventListener(EvtAPI.SHOW_WILD_STAGE, this.showWildStage);
		ViewControl.getInstance().addEventListener(EvtAPI.SHOW_FARM_STAGE, this.showFarmStage);
		BeastAPI.getInstance().addEventListener(EvtAPI.SHOW_BEAST_PACK, this.hidepack);
		BeastAPI.getInstance().wildStageContainer = this.wildAnimalStage;
		BeastAPI.getInstance().animalContainer = this.rollCollection;
		BeastAPI.getInstance().wildToolBarContainer = this;
		BeastAPI.getInstance().beastPackContainer = this.toolBar;
	}

	// Pasture.as:187-191（whistleClickHandler——私有方法原文无直接调用点，
	// 经 ToolsPack 的 whistleClick 事件监听转达（toolsClickHandler 内挂），
	// 逐字保留）
	private function whistleClickHandler(param1:Event):Void {
		var _loc2_:WhistleToolWindow = new WhistleToolWindow();
		WControl.open(_loc2_);
	}

	// Pasture.as:193-204
	private function toolsClickHandler(param1:Event):Void {
		if (!As3.truthy(this.toolsPack)) {
			this.toolsPack = new ToolsPack();
			this.toolsPack.addEventListener("whistleClick", this.whistleClickHandler, false, 0, true);
			this.toolsPack.visible = false;
			this.packs.push(this.toolsPack);
		}
		this.toolsPack.changeBarVisible(this.toolBar);
		this.toolsPack.visible = !this.toolsPack.visible;
		this.openPack(this.toolsPack);
	}

	// Pasture.as:206-214
	private function createPackBar():Void {
		if (this.packBar == null) {
			this.packBar = new PackBar();
		}
		this.packBar.x = (stage.stageWidth - this.packBar.width) / 2;
		this.packBar.y = this.toolBar.y - this.packBar.height + 20;
		this.packBar.visible = false;
		this.packs.push(this.packBar);
	}

	// Pasture.as:216-246（itemsChange——DIY 三路 URL 推算：键 1 无 lv 门、
	// 键 2/3 带 lv!=0 门；_loc6_/_loc7_ 声明后未用是原文死量逐字；
	// hasOwnProperty → As3.hasProp）
	private function itemsChange(param1:ModelEvent):Void {
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc5_:String = null;
		var _loc6_:String = null;
		var _loc7_:String = null;
		var _loc2_:Dynamic = MData.getInstance().mainData.items;
		if (_loc2_ != null) {
			_loc3_ = "";
			_loc4_ = "";
			_loc5_ = "";
			_loc6_ = "";
			_loc7_ = "";
			if (As3.hasProp(_loc2_, "1")) {
				_loc3_ = GetCropID.idToDiyUrl2(1, Reflect.field(_loc2_, "1"));
			}
			if (As3.hasProp(_loc2_, "2") && As3.floatOf(Reflect.field(Reflect.field(_loc2_, "2"), "lv")) != 0) {
				_loc4_ = GetCropID.idToDiyUrl2(2, Reflect.field(_loc2_, "2"));
			}
			if (As3.hasProp(_loc2_, "3") && As3.floatOf(Reflect.field(Reflect.field(_loc2_, "3"), "lv")) != 0) {
				_loc5_ = GetCropID.idToDiyUrl2(3, Reflect.field(_loc2_, "3"));
			}
			this.diyScene.setDIYUrl(_loc3_, _loc4_, _loc5_);
		}
	}

	// Pasture.as:248-252
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.init();
	}

	// Pasture.as:254-257
	private function onHideBeast(param1:Event):Void {
		BeastAPI.getInstance().hideBeastPack();
	}

	// Pasture.as:259-273（denshedResearchShou——收获层挂：isDen false 摆
	// (200,280)、否则 (648,280)；`param1.data["animals"]` 键读）
	private function denshedResearchShou(param1:ResearchEvent):Void {
		var _loc2_:ResearchShouH = new ResearchShouH(Reflect.field(param1.data, "animals"));
		_loc2_.name = "__researchsh__";
		if (ResearchModel.gi().isDen == false) {
			_loc2_.x = 200;
			_loc2_.y = 280;
		} else {
			_loc2_.x = 648;
			_loc2_.y = 280;
		}
		this.rollCollection.addChild(_loc2_);
	}

	// Pasture.as:275-302（openFirstUpdateTip——Arrow 素材引导箭头：
	// reclaimType==3 窝支 tipMc.x 负宽自偏+bg.scaleX -1 镜像+x580，
	// 否则棚支 scaleX 1+x450——文本/坐标/镜像逐字；挂后 10s tenSec
	// 派发自摘）
	private function openFirstUpdateTip(param1:Event):Void {
		var _loc3_:TextField = null;
		var _loc2_:MovieClip = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Arrow"), MovieClip) ? MaterialLib.getInstance().getMaterial("Arrow") : null, MovieClip);
		_loc2_.name = "__Arrow__";
		if (LocalData.reclaimType == 3) {
			cast(As3.childOf(As3.childOf(_loc2_, "tipMc"), "tip"), TextField).text = "点击窝进行科研";
			cast(As3.childOf(_loc2_, "tipMc"), MovieClip).x = -1 * cast(As3.childOf(_loc2_, "tipMc"), MovieClip).width;
			cast(As3.childOf(_loc2_, "bg"), MovieClip).scaleX = -1;
			_loc2_.x = 580;
			_loc2_.y = 200;
			_loc2_.play();
		} else {
			cast(As3.childOf(As3.childOf(_loc2_, "tipMc"), "tip"), TextField).text = "点击棚进行科研";
			cast(As3.childOf(_loc2_, "bg"), MovieClip).scaleX = 1;
			_loc2_.x = 450;
			_loc2_.y = 200;
			_loc2_.play();
		}
		this.rollCollection.addChild(_loc2_);
		As3.setTimeout(this.tenSec, 10000);
	}

	// Pasture.as:304-307
	private function changeCursor():Void {
		Cursor.setAPICurosr("Cursor_Wild_Arrow", null, "CursorWildArrow");
	}

	// Pasture.as:309-316
	private function denshedResearchShouOK(param1:ResearchEvent):Void {
		var _loc2_:ResearchShouH = cast(Std.isOfType(this.rollCollection.getChildByName("__researchsh__"), ResearchShouH) ? this.rollCollection.getChildByName("__researchsh__") : null, ResearchShouH);
		if (As3.truthy(_loc2_)) {
			this.rollCollection.removeChild(_loc2_);
			_loc2_ = null;
		}
	}

	// Pasture.as:318-328
	private function currentUserChange(param1:Event):Void {
		if (As3.truthy(this.toolsPack)) {
			this.toolsPack.changeBarVisible();
		}
		if (As3.truthy(this.toolBar)) {
			this.toolBar.changeBarVisible();
		}
		this.toolBar.showMe = MData.getInstance().mainData.me;
	}

	// Pasture.as:330-333
	private function removeAni(param1:Event):Void {
		this.aniScene.removeAni();
	}

	// Pasture.as:335-338
	private function onBeast(param1:Event):Void {
		BeastAPI.getInstance().showBeastPack();
	}

	// Pasture.as:340-343（ToolBarRollOver——原文大写开头的方法名照抄）
	private function ToolBarRollOver(param1:MouseEvent):Void {
		this.plands.stopAnimalMouseMove();
	}

	// Pasture.as:345-353（showWildStage——进野：野场 0.5s 滑入 x0、场景
	// 0.5s 滑出 x=stageWidth（onComplete 换野光标）、工具栏藏）
	private function showWildStage(param1:Event):Void {
		TweenLite.to(this.wildAnimalStage, 0.5, {x: 0});
		TweenLite.to(this.rollCollection, 0.5, {
			x: stage.stageWidth,
			onComplete: this.changeCursor
		});
		this.toolBar.visible = false;
	}

	// Pasture.as:355-358
	private function hidepack(param1:Event):Void {
		this.openPack(null);
	}

	// Pasture.as:360-367
	private function removeFirstUpdateTip(param1:Event):Void {
		var _loc2_:MovieClip = cast(Std.isOfType(this.rollCollection.getChildByName("__Arrow__"), MovieClip) ? this.rollCollection.getChildByName("__Arrow__") : null, MovieClip);
		if (As3.truthy(_loc2_)) {
			this.rollCollection.removeChild(_loc2_);
			_loc2_ = null;
		}
	}

	// Pasture.as:369-379（packClickHandler——懒建背包条、visible 翻转、
	// 翻开时拉种子数据、排他开合）
	private function packClickHandler(param1:Event):Void {
		if (this.packBar == null) {
			this.createPackBar();
		}
		this.packBar.visible = !this.packBar.visible;
		if (this.packBar.visible) {
			Command.getInstance().farmCommand.getUserSeed();
		}
		this.openPack(this.packBar);
	}

	// Pasture.as:381-388（showFarmStage——回场：野场滑出 -stageWidth、
	// 场景滑回 x0、工具栏显、状态重算）
	private function showFarmStage(param1:Event):Void {
		TweenLite.to(this.wildAnimalStage, 0.5, {x: -stage.stageWidth});
		TweenLite.to(this.rollCollection, 0.5, {x: 0});
		this.toolBar.visible = true;
		Command.getInstance().mainCommand.checkStatus();
	}

	// Pasture.as:390-393
	private function addAni(param1:Event):Void {
		this.aniScene.addAni();
	}
}
